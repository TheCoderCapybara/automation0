# Infraestrutura-alvo — proposta para aprovação

## Topologia
Cliente GML -> API HTTPS stateless (Railway, 2 réplicas em validação) -> PostgreSQL (metadados) + storage privado (saves) + Redis (presença/limites/leases do transporte).
Cliente e host GML -> relay WSS regional Railway (stateful, uma sala por processo); API emite ticket de entrada de 60 s, escopo sala/conta/papel/relay/epoch/jti, assinatura e consumo único; relay verifica, sela remetente e destino, limita tamanho, não interpreta gameplay.
Proposta de baixo custo: Postgres e storage no Supabase existente, staging isolado; Redis compartilhado antes de múltiplas réplicas; sem P2P/headless; custos/provisionamento pendentes. Redis fora do caminho de cada delta; heartbeat periódico, locks e rate limits atômicos. Redis falhou: fail closed em novas admissões/ações sensíveis, sessões existentes com janela curta e fechamento controlado.

## Esquema lógico
| Tabela | Chaves e restrições propostas |
|---|---|
| accounts | uuid ligado ao auth, display_name texto <24 caracteres, friend_code char(10) UNIQUE, created, status; e-mail não replicar se Auth já é fonte |
| sessions | id, account FK, token_hash UNIQUE, refresh_family, expires, revoked, device_label opcional; índices account/expires |
| friend_edges | par canônico UNIQUE, requester, status, created; índices nos dois sentidos |
| blocks | blocker, blocked PK, sem autobloqueio, índices |
| worlds | id, owner FK, fixed_max_players CHECK 1..4, schema_version, latest_revision, created/updated, status |
| lobbies | id, world FK, host, relay_id, epoch, visibility, password_hash, status, expires; índice visibility/status |
| lobby_members | lobby + account PK, role, membership/status; vagas ativas separadas de contexto salvo; transação/lock de linha ao ingressar |
| cloud_saves | owner/world/slot, revision, object_key UNIQUE, checksum, compressed_size, schema_version, created; ponteiro CAS na world/slot; nenhum mundo JSON no DB |
| profile_stats | account PK, dados de carreira/contadores por modo; contribuições do host não competitivas; eventos idempotentes |
| audit_log | id, actor pseudônimo, ação, resultado, timestamp; sem token, OTP, senha ou e-mail; retenção a definir |
| schema_migrations | version PK, checksum, applied_at |

Storage: objetos privados, upload autorizado por host com limite comprimido e descomprimido, checksum SHA-256, gzip inicial, commit de metadados após verificar objeto e CAS revision, idempotência, limpeza de órfãos, backup local e retenção de versões. API não interpreta regras. Upload/autosave 30s ou evento crítico, manter latest confirmado; deduplicar conteúdo igual. Exclusão/exportação: confirmação por conta, revogação, remoção de relações e PII, tratar contexto pessoal em mundos de terceiros e retenção backup conforme política aprovada; anonimização e expiração em backup, evitar destruir progresso alheio.

## API e transporte
/auth/send, /auth/verify, /auth/refresh, /auth/logout, /auth/logout-all; /account, /account/name, /account/export, /account/delete; /friends e operações, /blocks, denúncia/suspensão (definir moderação); /lobbies listagem paginada com índice e visibilidade, /lobby/create/join/leave/status/kick, /world/list/open/close; /relay/ticket; /cloud/list/get/upload/commit; /health liveness, /ready readiness. Tickets nunca em logs/URL query se possível; primeiro frame TLS autenticado. Opaque room ID e identidade de sessão, sem e-mail em roster. Rate por IP real apenas via proxy confiável, por conta/rota e global, OTP resposta uniforme e limits por destino, senha scrypt assíncrono fora de transação e revalidar versão antes de join. Sessão access curta e refresh rotativo, hash em repouso, detecção de reutilização e revogação. Nome exibido literalmente, sem exigir unicidade, sem controle invisível abusivo; política de denúncia antes de público. Sem chat, ranking ou mensagens privadas novas. CORS restrito, validar payload/schema, headers e TLS, privilégios mínimos, credenciais fora do Git, limites por conta e por sala, isolamento por epoch e role. Sem encaminhamento entre salas.
Relay: heartbeat proposto 5s / timeout 15s, buffer limitado por bytes e tempo, limite de frame e chunks (valores calibrados em staging), backpressure, host grace proposto 30s, sem host migration. Dois réplicas API não dependem de memória; relays registrados via presença TTL. Drenar novas salas ao desligar e avisar host; checkpoint é último save confirmado. Nada de fanout a conta fora da sala. Sessão privada por padrão, amigos podem descobrir conforme regras; abrir público somente após validação.
 
## Operação, migração e gates
1. Backup SQLite consistente, checksum, read-only durante cutover, staging com dados sintéticos. Migração versionada/idempotente por conta e revisão; copiar objetos, verificar checksum e contagens/relacionamentos, arquivar mundos Node sem conversão falsa. Reverter ponteiro/versão sem apagar legado. Nenhuma migração de produção agora.
2. SQL/módulos API; transações por linha, pool com limite, Redis e teste de réplicas. Relay WSS com tickets, clientes simulados e testes de replay/limites/slow consumers.
3. Logs JSON sem PII; métricas cardinalidade limitada: latência p50/p95/p99, erros por rota, salas, bytes/s, mensagens/s, backlog, tamanho saves; alertas e runbook. Backups diários e teste de restauração, RPO/RTO a medir. Dev/staging/prod isolados, CI/lint/testes, rollback, rotação, incidentes; sem alterar secrets agora.
4. Carga local controlada: 100/1000/10000 contas, 1000 logins/min com mock OTP, 500 salas x 4 a 20 Hz; variar payload, perdas, reinícios, replay, DB lento, storage/email indisponível. Meta 300 salas/2 vCPU p95 relay local <50ms, não resultado medido. Medir CPU, RAM, banda e latência; degradar com segurança e não testar spam no provedor real. Verificar backup restaurado em ambiente limpo, exportação e exclusão, independência de réplicas; aprovação antes de liberação pública.
 
## Custos: cenários, não orçamento contratado
Railway referência 2026-12-02: https://docs.railway.com/pricing — CPU US$20/vCPU-mês, RAM US$10/GB-mês, egress US$0,05/GB, mínimo Hobby US$5 e Pro US$20 contabilizado no uso. Supabase https://supabase.com/pricing — Free com quotas, Pro US$25/mês com 7 dias backup DB (storage exige backup próprio). Redis https://upstash.com/pricing/redis — custo por comando ou plano fixo; preferir estimar memória/ops em staging. R2 alternativa https://developers.cloudflare.com/r2/pricing/ — egress direto sem tarifa, operações/storage cobrados; não contratar sem aprovação.
Hipótese: contas ativas mensais, 10h de jogo por conta/mês, salas cheias de 4 (75% horas de clientes remotos), 20 deltas/s, 2KiB/delta por cliente e 128B input por cliente/sampling, overhead 20%. Egress relay GB = A*10*3600*.75*20*(2048+128)*1.2/1e9, não inclui snapshots e cloud. CPU/RAM médias ilustrativas agregadas API+relay+Redis, não dimensionamento medido. DB/Storage/email/logs/backup dependem de quotas; não prometer gratuidade.
| MAU | CPU média / RAM GB | compute Railway | relay GB/mês | banda | Supabase | subtotal ilustrativo |
|---:|---:|---:|---:|---:|---:|---:|
|100|0,3 / 0,75|13,50|141|7,05|0 Free (dev)|20,55|
|1000|0,8 / 2|36|1410|70,50|25 Pro|131,50|
|10000|3,5 / 6|130|14100|705|25 Pro base|860|
Subtotal US$/mês, excludes excedentes storage/DB, backup, snapshots, SMTP, observabilidade, domínios e impostos; Redis incluído na premissa compute se hospedado no Railway (não Upstash). 100 contas com Pro: +25. Exemplo save 1MiB, 100 contas com 250 horas host, 30000 checkpoints/mês se todos alterados, ~31,5GB upload, custo de operações e backup precisa medir. 300 salas cheias com 2KiB a 20Hz: ~47MB/s de egress incluindo comandos/overhead, ~169GB/h, ~$8,45/h só banda. Não inferir carga permanente a partir de MAU. Limitar orçamento e capacidade; manter beta privado; otimizar deltas por mudança e compactação sem alterar regra de jogo.

## Decisões pendentes (consultar)
Postgres (mesmo Supabase com staging isolado vs Railway), object storage (Supabase privado vs R2), Redis desde primeira versão escalável ou adaptador instância única em dev, teto mensal em reais/dólares e responsável pela autorização de pagamentos, SMTP/domínio e contingência sem burlar quotas, retenção de revisões/logs/backups/exclusão, política de menores/moderação/denúncias e segurança de nomes, regras de voto de compra/pesquisa e perda/retomada do host. O dono descartou P2P e dedicado nesta etapa pelo modelo relay+host. Não criar recursos externos, gastar, publicar, ou iniciar implementação dependente antes de aprovação.
