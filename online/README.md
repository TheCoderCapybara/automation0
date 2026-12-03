# Infraestrutura experimental — apenas laboratório local

O gameplay continua no motor GML. Existe agora um relay HTTP experimental restrito a loopback (`lab_server.cjs`), com identidades sintéticas; não há autenticação OTP nem transporte integrado ao gameplay. O motor paralelo em Node não deve ser reimportado. O menu cooperativo permanece desativado.

- `security.cjs`: janela deslizante limitada, ticket HMAC de 60 s vinculado a conta/sala/relay/epoch/papel e armazenamento local de consumo único. Redis compartilhado é obrigatório antes de produção; a memória local não protege replays após reinício.
- `private_beta.cjs`: domínio local de contas sintéticas, amizades, convites, salas privadas, bloqueio, denúncia, suspensão e fechamento após saída/timeout do host. Convites revogados não são reativados por desbloqueio ou nova amizade. Não representa autenticação nem execução de gameplay; nenhum chat.
- `migrations/001_metadata.sql`: proposta de esquema qualificado, RLS, privilégios, exclusão em cascata de mundos próprios e metadados, fila de limpeza de objetos privados. A fila não é um worker; exclusão real de Auth, Storage e backups ainda não foi implementada. Não aplicar a migration em produção.
- `python tools/run_sql_lab.py`: inicializa banco isolado por socket privado, registra checksum, testa schema, privilégios, cascata, fila e expiração. Precisa de PostgreSQL local completo; sai com código 77 se não puder executar. Não aponta para serviços externos.
- `node --test online/*.test.cjs tools/test_*.cjs`: testes de domínio e subconjuntos GML adaptados, sem rede real. Consulte `../docs/review/TEST_MATRIX.md` para resultados atuais e lacunas.

R$ 0 adicional. Nenhum deploy, envio de e-mail, alteração de DNS, produção ou credencial. O serviço online atual de produção não faz parte deste laboratório.

## Novo laboratório HTTP

`$env:AUTOMATION0_ENV="local"; node online/lab_server.cjs` (PowerShell). Não usar em produção ou rede externa. Consulte `../docs/TESTABILIDADE.md` e `../docs/ROTEIRO_TESTE_REAL.md`. Brevo já está configurado segundo o proprietário; não alteramos SMTP.
