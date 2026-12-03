-- 001: metadados normalizados. Não executar no Supabase real sem autorização.
-- O aplicador futuro deve executar em transação única e gravar checksum/versão.
CREATE SCHEMA IF NOT EXISTS automation0;
REVOKE ALL ON SCHEMA automation0 FROM PUBLIC;
SET LOCAL search_path TO automation0, pg_catalog;

CREATE TABLE schema_migrations (
    version integer PRIMARY KEY CHECK (version > 0),
    checksum text NOT NULL CHECK (checksum ~ '^[0-9a-f]{64}$'),
    applied_at timestamptz NOT NULL DEFAULT now()
);

-- O UUID é obtido exclusivamente do provedor de identidade verificado.
-- E-mail permanece no Auth; nomes de exibição não são únicos.
CREATE TABLE accounts (
    id uuid PRIMARY KEY,
    display_name text NOT NULL CHECK (char_length(display_name) < 24 AND display_name !~ '[[:cntrl:]]'),
    friend_code text NOT NULL UNIQUE CHECK (friend_code ~ '^[0-9]{10}$'),
    status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','suspended','deleting')),
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE sessions (
    id uuid PRIMARY KEY,
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    family_id uuid NOT NULL,
    access_hash bytea NOT NULL UNIQUE CHECK (octet_length(access_hash)=32),
    refresh_hash bytea NOT NULL UNIQUE CHECK (octet_length(refresh_hash)=32),
    access_expires_at timestamptz NOT NULL,
    refresh_expires_at timestamptz NOT NULL,
    revoked_at timestamptz,
    CHECK (access_expires_at <= refresh_expires_at)
);
CREATE INDEX sessions_account ON sessions(account_id);
CREATE INDEX sessions_expiry ON sessions(refresh_expires_at);

-- Par canônico para amizade; bloqueios direcionais independentes.
CREATE TABLE friend_edges (
    account_a uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    account_b uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    requester uuid NOT NULL,
    status text NOT NULL CHECK (status IN ('pending','accepted')),
    PRIMARY KEY(account_a,account_b),
    CHECK (account_a < account_b),
    CHECK (requester=account_a OR requester=account_b)
);
CREATE INDEX friend_edges_reverse ON friend_edges(account_b,account_a);
CREATE TABLE blocks (
    blocker uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    blocked uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    PRIMARY KEY(blocker,blocked),
    CHECK (blocker<>blocked)
);
CREATE INDEX blocks_reverse ON blocks(blocked,blocker);

CREATE TABLE worlds (
    id uuid PRIMARY KEY,
    owner_id uuid NOT NULL REFERENCES accounts(id),
    max_players smallint NOT NULL CHECK (max_players BETWEEN 1 AND 4),
    schema_version integer NOT NULL CHECK (schema_version>0),
    created_at timestamptz NOT NULL DEFAULT now(),
    archived_at timestamptz
);
CREATE INDEX worlds_owner ON worlds(owner_id);
CREATE TABLE lobbies (
    id uuid PRIMARY KEY,
    world_id uuid NOT NULL REFERENCES worlds(id),
    relay_id text,
    epoch bigint NOT NULL DEFAULT 1 CHECK (epoch>0),
    visibility text NOT NULL DEFAULT 'private' CHECK (visibility IN ('private','public')),
    password_hash text,
    status text NOT NULL CHECK (status IN ('waiting','running','closing','closed')),
    expires_at timestamptz NOT NULL
);
CREATE UNIQUE INDEX one_live_lobby_per_world ON lobbies(world_id) WHERE status<>'closed';
CREATE INDEX lobby_directory ON lobbies(status,visibility,expires_at);
CREATE TABLE lobby_members (
    lobby_id uuid NOT NULL REFERENCES lobbies(id) ON DELETE CASCADE,
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    seat smallint NOT NULL CHECK (seat BETWEEN 1 AND 4),
    PRIMARY KEY(lobby_id,account_id),
    UNIQUE(lobby_id,seat)
);
CREATE INDEX members_account ON lobby_members(account_id);
-- O ingresso futuro deve bloquear a linha da sala, verificar host, bloqueios,
-- lotação <= worlds.max_players e atribuir assento; a saída exclui a presença,
-- não o contexto do jogador salvo no mundo.

-- Metadados de objetos imutáveis; nenhum blob de gameplay no banco.
CREATE TABLE save_heads (
    id uuid PRIMARY KEY,
    account_id uuid REFERENCES accounts(id),
    world_id uuid REFERENCES worlds(id),
    slot text NOT NULL,
    latest_revision bigint,
    CHECK ((account_id IS NOT NULL AND world_id IS NULL AND slot IN ('1','2','3','4','profile'))
        OR (account_id IS NULL AND world_id IS NOT NULL AND slot='world'))
);
CREATE UNIQUE INDEX account_slots ON save_heads(account_id,slot) WHERE account_id IS NOT NULL;
CREATE UNIQUE INDEX world_slots ON save_heads(world_id,slot) WHERE world_id IS NOT NULL;
CREATE TABLE save_revisions (
    head_id uuid NOT NULL REFERENCES save_heads(id) ON DELETE CASCADE,
    revision bigint NOT NULL CHECK (revision>0),
    object_key text NOT NULL UNIQUE,
    checksum text NOT NULL CHECK (checksum ~ '^[0-9a-f]{64}$'),
    compressed_size bigint NOT NULL CHECK (compressed_size>0),
    schema_version integer NOT NULL CHECK (schema_version>0),
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY(head_id,revision)
);
ALTER TABLE save_heads ADD CONSTRAINT existing_revision
    FOREIGN KEY(id,latest_revision) REFERENCES save_revisions(head_id,revision)
    DEFERRABLE INITIALLY DEFERRED;

-- Denúncias sem chat; acesso somente por operador autorizado. Não coletar idade,
-- e-mail, IP ou texto livre nesta tabela; não executar suspensão automaticamente.
CREATE TABLE moderation_reports (
    id uuid PRIMARY KEY,
    reporter uuid REFERENCES accounts(id) ON DELETE SET NULL,
    subject uuid REFERENCES accounts(id) ON DELETE SET NULL,
    category text NOT NULL CHECK (category IN ('name','harassment','abuse','other')),
    status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','resolved','dismissed')),
    created_at timestamptz NOT NULL DEFAULT now(),
    CHECK (reporter<>subject)
);
CREATE INDEX reports_queue ON moderation_reports(status,created_at);
CREATE TABLE audit_log (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    actor uuid REFERENCES accounts(id) ON DELETE SET NULL,
    action text NOT NULL CHECK (action ~ '^[a-z_]{1,40}$'),
    outcome text NOT NULL CHECK (outcome IN ('ok','denied','failed')),
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX audit_expiry ON audit_log(created_at);
CREATE TABLE profile_stats (
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    mode text NOT NULL CHECK (mode IN ('single','cooperative')),
    days_played bigint NOT NULL DEFAULT 0 CHECK(days_played>=0),
    best_day bigint NOT NULL DEFAULT 0 CHECK(best_day>=0),
    max_money bigint NOT NULL DEFAULT 0 CHECK(max_money>=0),
    provenance text NOT NULL CHECK (provenance IN ('local','host')),
    PRIMARY KEY(account_id,mode)
);

-- Nenhuma policy de cliente: somente a futura API, com papel dedicado,
-- poderá acessar. Revisar grants da conta de serviço antes de staging.
DO $$
DECLARE table_name text;
BEGIN
    FOREACH table_name IN ARRAY ARRAY[
        'schema_migrations','accounts','sessions','friend_edges','blocks','worlds',
        'lobbies','lobby_members','save_heads','save_revisions','moderation_reports',
        'audit_log','profile_stats'
    ] LOOP
        EXECUTE format('ALTER TABLE automation0.%I ENABLE ROW LEVEL SECURITY',table_name);
        EXECUTE format('REVOKE ALL ON TABLE automation0.%I FROM PUBLIC',table_name);
    END LOOP;
END $$;
