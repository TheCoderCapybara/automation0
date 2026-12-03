-- Somente banco descartável criado por run_sql_lab.py, com IDs sintéticos.
-- A migration e este arquivo são executados em uma transação pelo psql -1.
DO $$ BEGIN
    IF NOT automation0.valid_display_name('Ana') OR NOT automation0.valid_display_name('👩‍💻')
       OR automation0.valid_display_name('') OR automation0.valid_display_name(' Ana')
       OR automation0.valid_display_name('a' || chr(8205) || 'b') THEN
        RAISE EXCEPTION 'validação de nome divergente';
    END IF;
    IF has_schema_privilege('anon','automation0','USAGE')
       OR has_schema_privilege('authenticated','automation0','USAGE')
       OR has_table_privilege('anon','automation0.accounts','SELECT')
       OR has_table_privilege('authenticated','automation0.accounts','SELECT')
       OR has_function_privilege('anon','automation0.delete_account(uuid)','EXECUTE')
       OR has_function_privilege('authenticated','automation0.delete_account(uuid)','EXECUTE') THEN
        RAISE EXCEPTION 'privilégios de cliente indevidos';
    END IF;
END $$;
SET ROLE anon;
DO $$ BEGIN
    BEGIN
        PERFORM 1 FROM automation0.accounts;
        RAISE EXCEPTION 'anon conseguiu ler tabela';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET ROLE;
INSERT INTO automation0.accounts(id,display_name,friend_code) VALUES
 ('00000000-0000-4000-8000-000000000001','Ana','0000000001'),
 ('00000000-0000-4000-8000-000000000002','Beto','0000000002'),
 ('00000000-0000-4000-8000-000000000003','Caio','0000000003');
-- Mesmo com leitura concedida para este teste, RLS impede acesso às linhas.
GRANT USAGE ON SCHEMA automation0 TO authenticated;
GRANT SELECT ON automation0.accounts TO authenticated;
SET ROLE authenticated;
DO $$ BEGIN
    IF EXISTS (SELECT 1 FROM automation0.accounts) THEN
        RAISE EXCEPTION 'RLS expôs contas ao cliente';
    END IF;
END $$;
RESET ROLE;
REVOKE ALL ON automation0.accounts FROM authenticated;
REVOKE ALL ON SCHEMA automation0 FROM authenticated;
SET ROLE service_role;
DO $$ BEGIN
    IF (SELECT count(*) FROM automation0.accounts) <> 3 THEN
        RAISE EXCEPTION 'papel de serviço sem acesso às contas';
    END IF;
END $$;
RESET ROLE;
INSERT INTO automation0.worlds(id,owner_id,max_players,schema_version) VALUES
 ('10000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000001',2,2),
 ('10000000-0000-4000-8000-000000000002','00000000-0000-4000-8000-000000000002',2,2);
INSERT INTO automation0.lobbies(id,world_id,status,expires_at) VALUES
 ('20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','waiting',now()+interval '1 hour'),
 ('20000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000002','waiting',now()+interval '1 hour');
INSERT INTO automation0.lobby_members(lobby_id,account_id,seat) VALUES
 ('20000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000001',1),
 ('20000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000002',2);
DO $$ BEGIN
    BEGIN
        INSERT INTO automation0.lobby_members(lobby_id,account_id,seat) VALUES
        ('20000000-0000-4000-8000-000000000002','00000000-0000-4000-8000-000000000002',1);
        RAISE EXCEPTION 'presença duplicada aceita';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO automation0.lobby_members(lobby_id,account_id,seat) VALUES
        ('20000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000003',3);
        RAISE EXCEPTION 'assento indevido aceito';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> 'unavailable' THEN RAISE; END IF;
    END;
END $$;
INSERT INTO automation0.save_heads(id,world_id,slot) VALUES
 ('30000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','world'),
 ('30000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000002','world');
INSERT INTO automation0.save_revisions(head_id,revision,object_key,checksum,compressed_size,schema_version) VALUES
 ('30000000-0000-4000-8000-000000000001',1,'fixture/a/1',repeat('a',64),1,2),
 ('30000000-0000-4000-8000-000000000002',1,'fixture/b/1',repeat('b',64),1,2);
UPDATE automation0.save_heads SET latest_revision=1;
INSERT INTO automation0.moderation_reports(id,reporter,subject,category) VALUES
 ('40000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000002','00000000-0000-4000-8000-000000000001','other');
-- A decisão vigente elimina mundos próprios mesmo quando compartilhados.
SET ROLE service_role;
DO $$ BEGIN
    IF NOT automation0.delete_account('00000000-0000-4000-8000-000000000001') THEN RAISE EXCEPTION 'exclusão não executada'; END IF;
    IF automation0.delete_account('00000000-0000-4000-8000-000000000001') THEN RAISE EXCEPTION 'exclusão não idempotente'; END IF;
    IF EXISTS (SELECT 1 FROM automation0.worlds WHERE owner_id='00000000-0000-4000-8000-000000000001')
       OR EXISTS (SELECT 1 FROM automation0.lobbies WHERE id='20000000-0000-4000-8000-000000000001')
       OR EXISTS (SELECT 1 FROM automation0.save_heads WHERE id='30000000-0000-4000-8000-000000000001')
       OR EXISTS (SELECT 1 FROM automation0.save_revisions WHERE object_key='fixture/a/1')
       OR NOT EXISTS (SELECT 1 FROM automation0.storage_delete_queue WHERE object_key='fixture/a/1')
       OR NOT EXISTS (SELECT 1 FROM automation0.save_revisions WHERE object_key='fixture/b/1')
       OR NOT EXISTS (SELECT 1 FROM automation0.moderation_reports WHERE subject IS NULL AND reporter IS NOT NULL) THEN
        RAISE EXCEPTION 'cascata ou isolamento de mundo incorreto';
    END IF;
END $$;
RESET ROLE;
SET CONSTRAINTS ALL IMMEDIATE;
-- Encerrar sala expirada e liberar presença.
INSERT INTO automation0.lobby_members(lobby_id,account_id,seat) VALUES
 ('20000000-0000-4000-8000-000000000002','00000000-0000-4000-8000-000000000002',1);
UPDATE automation0.lobbies SET expires_at=now()-interval '1 second' WHERE id='20000000-0000-4000-8000-000000000002';
SELECT automation0.cleanup_metadata(now());
DO $$ BEGIN
    IF EXISTS (SELECT 1 FROM automation0.lobby_members) OR EXISTS (SELECT 1 FROM automation0.lobbies WHERE status<>'closed') THEN
        RAISE EXCEPTION 'limpeza não encerrou sala expirada';
    END IF;
END $$;
