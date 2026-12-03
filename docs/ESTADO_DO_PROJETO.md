# Estado do projeto — checkpoint local de 2026-12-03

Origem do ZIP: `multiplayer-port`, commit remoto `a8e662c9440ac5c51613a42e011bcdadb721f5bd`. O histórico local foi reconstruído a partir do ZIP, sem vínculo Git com o histórico remoto. A tag local `archive/multiplayer-port-20261203` preserva a base exportada; não é uma tag remota. Nenhum push, merge, deploy, alteração em serviços reais ou exclusão de branch foi realizado nesta revisão.

## Fase 1

Máquinas aposentadas removidas do catálogo ativo e dos recursos. Migração v1→v2 restitui receitas, estoques, módulos e reservas; remove atalhos sem duplicar itens. O validador foi corrigido para reconhecer `owns_position` com parâmetros. Testes de lógica em Node não substituem o GameMaker.

## Fase 2 — parcial, ainda não aprovada para integração

- Movimento interrompido na loja de ilhas. Caminho HTTP legado do menu e endpoint removidos; entradas cooperativas desativadas. O multiplayer real ainda não está implementado.
- Captura pessoal com `variable_clone`, leitura limitada, recuperação de backup e escrita temporária. A migração restitui pesquisas parcialmente entregues usando o catálogo histórico; contratos concluídos não são reembolsados em duplicidade.
- Node: limites de rate limit e domínio social, tickets vinculados à conta, armazenamento de consumo único compartilhável, pedidos de amizade, expiração, nomes Unicode e encerramento por ausência do host após 30 s. Redis real continua pendente.
- SQL: schema qualificado, relacionamentos, fila de exclusão de objetos privados, exclusão de mundos do proprietário, RLS e privilégios. A fila de exclusão não é um worker e não apaga arquivos reais; a exclusão de Auth, Storage e backups precisa de implementação da API e testes. Migração não aplicada; SHA-256 registrado em `online/migrations/001_metadata.sha256`, verificável com `sha256sum -c` a partir da raiz.
- Sprites do personagem e `spr_sell_box` mantidos integralmente, comprovado por `git diff e30bc15 --exit-code -- 'sprites/spr_player*' 'sprites/spr_sell_box*'` neste clone local.

## Verificações executadas

- `python tools/validate_project.py`: 0 erros; 282 recursos, 328 frames, 140 tipos de item; 51 receitas de construção, 3 utilitárias e 105 industriais.
- `node --test online/*.test.cjs`: 11/11.
- `node tools/test_save_migration.cjs`: 7 cenários aprovados (subconjunto GML adaptado ao Node).
- `node tools/test_crafting.js`: 375 combinações, aprovado.
- `node tools/test_archipelago.js`: 500 seeds, 7500 ilhas, aprovado.
- `git diff --check`: sem erros de whitespace.

## Bloqueios e próximos passos

Não há servidor PostgreSQL nem parser PostgreSQL disponível no ambiente. Validar o SQL em banco descartável, testar isolamento, cascatas, privilégios, aplicação/checksum, limpeza e concorrência. GameMaker indisponível: testar compilação, mudanças de snapshot, slots, corrupção, backup e recuperação, animação na loja, carregamento e migração de saves reais. Documentação histórica ainda precisa de revisão e arquivamento, sem apagar referências necessárias. Atualizar a documentação de controles. A Fase 2 não está verde de ponta a ponta. Fases 3 e 4 não iniciadas: perfis, paridade e benchmarks antes/depois, integração seletiva e PR para main apenas após cumprir as etapas anteriores. Não excluir branches nem tocar produção.

## Atualização do protocolo mestre — contra-auditoria local

Checkpoint anterior preservado. Corrigidos convites antigos reativados após mudança de amizade/bloqueio, tipos e quantidades inválidos em saves, fallback e preservação de backup. O registro de proveniência protege 164 sprites e um diretório órfão; todos os 841 arquivos atuais coincidem byte a byte com o ZIP original. Nenhum sprite atual ou tecla nova alterados. Três documentos antigos arquivados em `docs/arquivo/`, e `PLAYTEST.md` atualizado. A suíte central `python tools/run_checks.py` executa 27 testes/subarquivos Node aprovados, 7 cenários internos de migração, 375 combinações de crafting e 500 seeds/7.500 ilhas; o validador continua sem erros. `python tools/run_sql_lab.py` retorna 77 no ambiente atual; GameMaker indisponível. Nenhuma execução de SQL remoto. Fase 2 continua parcial; fases 3–4 e aceite online não iniciados. Fonte única de estado detalhado: `review/STATUS.md`, `review/TEST_MATRIX.md` e `review/RELEASE_GATES.md`. Histórico local reconstruído; não fazer merge do bundle como se fosse o histórico remoto.

## Contra-auditoria aprofundada
43 testes Node/subarquivos aprovados, incluindo 10 seeds de 3.000 eventos do domínio social. Corrigidos prazos de reconexão, avisos de encerramento, reativação por retrocesso de relógio e contadores de save inválidos. Auditoria fiscal e de cadeia produtiva em `review/ECONOMIA.md`, 677 PNGs decodificados sem erros, todos os 841 arquivos de sprites preservados. Nenhuma fase superior aprovada; não há gameplay online integrado. Consulte `review/STATUS.md` e `review/FINDINGS.md`.
