# Alterações por lote

- Base remota exportada `a8e662c9440ac5c51613a42e011bcdadb721f5bd`, histórico local reconstruído (`e30bc15`).
- `d549cf4`: remove máquinas aposentadas e migra saves v1 (fase 1 anterior).
- `c5f0a42`: revisão de saves, segurança, metadados e proteção explícita do personagem e da caixa de venda (fase 2 anterior, parcial).
- `1f4a26d`: revoga convites de forma definitiva, valida campos e limita quantidades de save, fallback de leitura e seis novos testes de validação, além de dois testes de amizade.
- `083941a`: preserva backup legível durante falhas de escrita; cinco novos testes com I/O sintético.
- Lote de governança: registro de decisões, inventário estrutural, guardião de proveniência, runner de testes, laboratório SQL ainda não executado, dois testes Unicode e documentação ativa/histórica reconciliada.

Nenhum sprite atual modificado, nenhuma funcionalidade de jogo adicionada, nenhuma nova tecla, nenhum gasto ou deploy.


## Contra-auditoria
- Corrige prazo/aviso de encerramento, monotonicidade do relógio para tickets e convites, pré-limite de nomes e contadores de save.
- Adiciona regressões e 30 mil eventos com invariantes, auditorias econômicas e PNG em leitura, sem alterações de assets, teclas, mecânicas ou preços.
