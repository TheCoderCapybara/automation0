# Ferramentas locais

Execute na raiz do projeto; nenhuma ferramenta de teste exige serviço externo.

| Comando | Escopo |
|---|---|
| `python tools/run_checks.py` | Executa a suíte estática, proteção de sprites e testes Node; falha com código não zero. Não inclui runtime ou SQL real. |
| `python tools/validate_project.py` | Recursos, PNGs, catálogos, referências e regras estáticas; não compila GML. |
| `python tools/audit_sprites.py` | Compara hashes de frames, metadados e demais arquivos, incluindo órfãos protegidos. Não grava sprites. |
| `python tools/guard_sprites.py` | Gate de sprites. Executa a comparação de proveniência sem opções de escrita. |
| `python tools/check_secrets.py` | Varre formatos conhecidos de credenciais e URLs de produção em GML. Informa só o caminho e a regra acionada. |
| `node --test online/*.test.cjs tools/test_*.cjs` | Tickets, domínio social, validação/migração de saves e falhas de I/O em subconjuntos adaptados, paridade estática Unicode. |
| `node tools/test_crafting.js` | 375 combinações e regressões de crafting. |
| `node tools/test_archipelago.js` | 500 seeds e 7.500 ilhas simuladas. |
| `python tools/run_sql_lab.py` | Teste SQL real em cluster descartável POSIX, PostgreSQL instalado e usuário não root. Código 77 indica dependência ausente; nunca utiliza banco remoto. |
| `python tools/audit_multiplayer.py` | Auditoria histórica; revisar hipóteses antes de usar contra a base atual. |
| `node tools/benchmark_legacy_sqlite.cjs` | Benchmark histórico do modelo SQLite, não mede o GML atual. |

Geradores `pixel_art_generator.js`, `visual_art_v3.js`, `biome_life_atlas.js`, `fauna_art_v3.js` são legados. Não executá-los em lote sobre assets ativos: não têm comprovação de elegibilidade nem o guardião de hashes exigido no protocolo. Preservados para auditoria; novos assets devem seguir a proveniência, backup e comparação de previews.


- `node tools/audit_economy.cjs`: JSON com 105 receitas industriais, 54 receitas manuais, grafo de 33 tecnologias e curva fiscal. Preços de insumos são custo de oportunidade; margens não incluem energia, transporte, mão de obra ou desbloqueio. Não é simulação de partida.
- `python tools/audit_sprite_pixels.py`: decodifica PNGs e enumera transparência/frames duplicados em leitura. Requer Pillow previamente disponível. Não modifica arquivos.
- `node --test online/invariants.test.cjs`: 10 seeds, 30.000 operações de domínio social, com invariantes de presença, tamanho, bloqueio e limites. Não usa rede.
