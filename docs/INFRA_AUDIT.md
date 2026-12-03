# Auditoria de infraestrutura — primeira passagem
Fonte f09dc2a0e57beca021554082090cf919a4cc4fcb, main d2daf3123a89c0e15fb9118e2edc3a3e533ab918; ux b81cef72a462734811da0ff1f07363456551ff0a. Inspeção estática do backend, não acesso à produção.

| Evidência | Diagnóstico |
|---|---|
| online/server.cjs:23–26 | DatabaseSync/WAL, uma linha state(id=1,body), BEGIN IMMEDIATE + SELECT/parse/stringify/UPDATE/COMMIT em toda operação |
| server.cjs:61–64 | leitura autenticada também regrava JSON e varre lobbies; custo O(tamanho total) |
| server.cjs:33–36 | scryptSync e SQLite síncrono bloqueiam event loop; auth tem timeout 10s; rate Map local |
| server.cjs:46–47,51–54,62 | checagem proto atrás de proxy e remoteAddress; rate pode agregar todos; limite fixo, reinício perde estado |
| server.cjs:29–39,57–59,68 | hash de token forte e expiração 30d, revogação individual; falta refresh/rotação/logout geral |
| server.cjs:69–76 | lista e busca de amizades por varredura; saves objetos dentro do mesmo JSON; revisão otimista existente |
| server.cjs:77–87, sync.cjs:4–7,43–47,133–159 | polling, simulador Node, histórico e estado completo na persistência global; lobby e fase sync_test misturados |
| online/discovery.cjs | varredura todas as salas e amigos, limite 100; bloqueios simétricos; amigos privados em execução podem aparecer sem conseguir entrar |
| online/friend_codes.cjs | RNG criptográfico, código 10 dígitos; alocação varre contas; UNIQUE no novo DB |
| server.cjs:39,69–73 | alias/e-mail próprio no accountView; outros recebem alias; há bloqueio, mas rota de denúncia não identificada no switch, confirmar antes de alegar |
| server.cjs:42,50,93–95 | limites de body/timeouts presentes; faltam schema detalhado, /ready, desligamento gracioso, métricas e logs estruturados |
| railway.json | numReplicas 1; healthcheck /health; DB_PATH default arquivo local; volume real desconhecido |
| package.json | Node22, start/test; sem dependências; não há CI identificada na árvore consultada |
| online/test_all.cjs | 20 suítes listadas, não execução comprovada nesta etapa |

## Microbenchmark medido
Node 22.16.0, node:sqlite, WAL em arquivo temporário local. Estrutura sintética: n contas (id/e-mail fictício, friendCode/alias), n sessões hash fictício, n/2 amizades, zero saves/salas. 10 aquecimentos; 200 operações para 100/1000, 60 para 10000; mesmo padrão SQL do mutate em server.cjs:26 (SELECT, parse, acesso, stringify, UPDATE, COMMIT), execução sequencial. Taxa = operações / soma tempos. Sem HTTP, OTP, rede, scrypt, worlds ou carga concorrente; não é req/s do serviço. Ambiente não é 2 vCPU Railway comprovado.

| n | bytes JSON | transações/s | p50 ms | p95 ms | p99 ms |
|---:|---:|---:|---:|---:|---:|
| 100 | 27965 | 6192 | 0.136 | 0.262 | 0.482 |
| 1000 | 279965 | 425 | 2.022 | 5.294 | 5.498 |
| 10000 | 2808965 | 37 | 25.085 | 38.389 | 59.245 |

Conclusão: serialização global cresce com contas mesmo sem mundos. Taxa caiu ~99,4%. Reproduzir com fixture acima e transação original. Benchmark HTTP original, carga/caos, restore, réplicas e validação de volume ainda pendentes: clone local falhou por DNS, produção não acessada. Não disparar OTP real em carga; mock em staging. Não extrair dados reais.

## Itens pendentes antes de implementar
Escolha de Postgres/objeto/Redis, orçamento e SMTP, retenção/exclusão e moderação, política de nomes/privacidade, detalhes de voto. Consultar o dono sobre escolhas que geram custos. Sem deploy, provisionamento, alteração de variáveis ou migração de dados nesta etapa.
