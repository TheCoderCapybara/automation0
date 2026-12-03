# Plano de testes do porte — rascunho

Nenhum caso abaixo está aprovado sem evidência de execução; registrar commit, configuração, duração, resultado e log sem dados pessoais. Usar apenas dados sintéticos e instâncias locais, sem custos.

| ID | Caso | Aceitação |
|---|---|---|
| SP-01 | N=1, seeds fixas, cenário/economia, save legado | Hash mapa, contagens, relógio, receitas e regras iguais à baseline aprovada |
| SP-02 | Hotbar, inventário, replantadora, remoção de máquinas retiradas | Slot 1, roda circular, 40s, receita integral e drop excedente |
| MP-01 | 1/2/3/4 vagas com menos ativos e entrada tardia | N fixo, kit individual, área/lote/capacidade/imposto/preço de ilha N, sem duplicação |
| MP-02 | Dois jogadores tentam pegar o mesmo drop, golpear, vender, construir, transferir | Vencedor definido, saldo e estoques conservados; golpe final recebe refund; obra soma contribuições |
| MP-03 | Pilhas 50, 80 slots, mão, crafting, cancelamento, reservas | Isolamento e restituição, mesmas regras GML |
| MP-04 | M abre loja; segundo jogador pressiona M; compra concorrente | Lease único, produção segue, débito e posse uma vez; lease liberado ao sair/pausar/desconectar |
| MP-05 | Máquinas, filtros, módulos, portas, energia, biologia, todas as receitas | Cada máquina/slot/tempo/fluxo igual ao original, nenhuma produção duplicada |
| MP-06 | Esc local, todos pausados, retorno de um, desconexão | Só congela mundo quando todos conectados pausam; crafting conectado continua se mundo ativo; desconectado congela |
| MP-07 | Voto diário 1/2 cliques, trocar antes de confirmar, prazo, empate/zero, reroll, ingresso tardio | Voto selecionado conta no prazo, confirmação definitiva, uma aplicação/cobrança, highlight e atenuação |
| MP-08 | Queda do host 29/31s, reconexão de cliente, comando duplicado/antigo | 30s tolerância, estado confirmado, novo epoch, nenhum duplo gasto |
| MP-09 | Save a cada 30s/crítico, falha de escrita, conflito revisão, checksum | Último save válido, 5 anteriores, backup local; recuperar sem misturar N/contextos |
| MP-10 | Tab, nomes com até 23 caracteres, UI em diferentes resoluções | Roster somente segurando, nome literal, nenhum e-mail/token, sem chat |
| MP-11 | Contratos e pesquisas | Contratos ausentes; pesquisa dependente de aprovação, não simular regra nova |
| INF-01 | Scanner de fontes, benchmark legado | Relatório reproduzível local; distinguir microbenchmark de HTTP |
| INF-02 | Migração SQLite fixture, repetição, perda de conexão, objeto órfão | Idempotência, contagens, checksum, rollback e nenhum dado real |
| INF-03 | API duas réplicas, Redis, Postgres e storage compartilhados | Sem memória local autoritativa, rate limit distribuído, exclusividade de vagas |
| INF-04 | 100/1000/10000 contas sintéticas, 1000 logins/min mock | Medir req/s, latência p50/95/99, CPU/RAM; sem enviar OTP real |
| INF-05 | 500 salas x 4, 20Hz, replay, payload grande, cliente lento, host/relay reiniciado | Medir bytes/s, RAM, CPU; meta 300 salas/2vCPU e p95 local <50ms, não promessa |
| INF-06 | Backup diário/restore limpo, exportação/exclusão | 30 dias, checksum, anonimização contexto de terceiros; nenhuma PII em logs |
| INF-07 | Segurança e moderação | Gates de publicação: política aprovada, TLS, validação, quotas, denúncia/bloqueio/suspensão conforme aprovação, sem exposição de menores ou dados |
| INF-08 | Orçamento zero e falha de dependências | Não provisionar/cobrar/publicar; readiness fecha quando faltar dependência; mock só em dev |
| UI-01 | Comparação visual dos painéis e atalhos da referência revisada | Não acrescentar botão/mecânica sem aprovação; M e Tab são diferenças solicitadas |

Status: somente INF-01 em parte medido (microbenchmark e fixture do scanner). Restante pendente. Compilação, tests GameMaker, Postgres/Redis real, relay e testes de carga ainda não executados.
