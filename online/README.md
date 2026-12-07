# Infraestrutura experimental — apenas laboratório local

O motor GML é responsável pelo gameplay. A arena M1 usa HTTP para sala e emissão do ticket e WebSocket para movimento. O relay escuta apenas em `127.0.0.1`. A integração à fábrica permanece pendente.

No canal `/movement`, a primeira mensagem apresenta token, sala e ticket. As mensagens seguintes confirmam a última entrega e podem carregar uma ação. O host envia `HELLO` com `seed`, `n` e `player_id` para o convidado e publica `STATE`. O convidado envia `INPUT`. A sessão e o papel ficam vinculados ao socket. O relay valida o formato, encaminha os dados e invalida o canal ao fechar. O modo online está no jogo normal (Jogar → Criar/Entrar em jogo online). Veja `../docs/ROTEIRO_TESTE_REAL.md`.

- `src/security.cjs`: balde de tokens com recarga gradual, ticket HMAC de 60 s vinculado à conta, sala, relay, época e papel, e consumo único em memória. A chave e os tickets do processo são descartados ao reiniciar.
- `src/rooms.cjs`: contas em memória, amigos, convites revogáveis, salas privadas, bloqueio, denúncia e suspensão. A perda do host gera um aviso com 30 s de tolerância. A recuperação gera outro aviso e a expiração encerra a sala.
- `migrations/001_metadata.sql`: proposta de esquema qualificado, RLS, privilégios, exclusão em cascata de mundos próprios e metadados, fila de limpeza de objetos privados. A fila não é um worker; exclusão real de Auth, Storage e backups ainda não foi implementada. Não aplicar a migration em produção.
- `python tools/run_sql_lab.py`: inicializa banco isolado por socket privado, registra checksum, testa schema, privilégios, cascata, fila e expiração. Precisa de PostgreSQL local completo; sai com código 77 se não puder executar. Não aponta para serviços externos.
- `npm ci --prefix online` instala a versão fixada do PGlite. `npm test --prefix online` executa testes HTTP em loopback e a migração em PostgreSQL/WASM descartável. `python tools/run_checks.py` também roda as verificações GML, a varredura de credenciais conhecidas e o `npm audit`. A auditoria consulta o registro npm.

R$ 0 adicional. Nenhum deploy, envio de e-mail, alteração de DNS, produção ou credencial. O serviço online atual de produção não faz parte deste laboratório.

## Novo laboratório HTTP

`$env:AUTOMATION0_ENV="local"; node online/lab_server.cjs` (PowerShell). A autenticação dev exige loopback e recusa `NODE_ENV=production` ou variáveis `RAILWAY_*`. Consulte `../docs/TESTABILIDADE.md` e `../docs/ROTEIRO_TESTE_REAL.md`.

## Contrato da autenticação

O fluxo futuro obtém o token diretamente no Supabase Auth pelo cliente. O relay recebe apenas `Authorization: Bearer <token>`. O modo `AUTOMATION0_AUTH=jwt` valida assinatura assimétrica ES256 ou RS256 pelas chaves públicas fornecidas em `AUTOMATION0_JWT_JWKS`. `AUTOMATION0_JWT_ISSUER` define o emissor exato com caminho `/auth/v1`. O relay confere emissor, audiência, papel, conta, sessão e validade. Emissão de token, OTP e renovação pertencem ao provedor de identidade. [Documentação oficial de JWT](https://supabase.com/docs/guides/auth/jwts)

Os testes geram chaves descartáveis e iniciam o modo JWT em loopback. O conjunto de chaves é carregado no início do processo. Rotação operacional, revogação do provedor, persistência das contas e transporte autenticado entre duas redes seguem pendentes. Logout invalida a sessão apenas na instância local durante a janela documentada no código.

PGlite executa SQL, privilégios de `anon`, `authenticated` e `service_role`, RLS sem políticas públicas, validação de nomes, cascatas, fila de exclusão e expiração. O teste usa papéis criados localmente. Configuração do Supabase, Data API, armazenamento, concorrência entre processos PostgreSQL e envio de e-mail ficaram fora do teste.
