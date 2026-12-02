# Revisão de mecânicas e sistemas visuais — 2026-12-02

## Implementação
- 17 receitas alternativas e nove cartas diárias. Novas opções de produção preservam a ordem anterior; possuem requisitos de tecnologia e melhoria.
- Rotação de plantação concede +1 somente quando muda o cultivo. Usa os próprios produtos como insumos.
- Coleta, transporte e manutenção por macacos. Transferência usa estoque e capacidade reais; reparo consome kit. Busca local limitada e rotativa, depósitos como alternativa, sem transferência entre dois depósitos. Caminhada é representação visual de transações, não navegação independente.
- Divisores priorizam demanda do destino imediatamente conectado; filtros têm precedência. Transferência direta de máquinas/depósitos de até três itens, preservando esteiras unitárias.
- Ilhas fértil e de terras altas: maior presença de recursos existentes após desbloqueio. Não há IDs exclusivos de itens regionais novos.
- Sete objetivos de expedição, após dia 10: cinco setores com 5.000 em vendas base; diversificação com 6.000, limitada a 2.000 por setor; logística com 1.000 unidades automáticas e 5.000 em vendas totais. Impostos continuam depois da vitória.
- Cinco construções e quatro cultivos redesenhados; quatro animais com três frames cada. 21 frames compostos, 21 imagens de camada, 13 sprites. Arte original, resolução nativa, metadados existentes mantidos; fontes dos geradores em tools.
- Rodas dentadas, pistões, fumaça, calor, lançadeira, scanner, marcas de esteiras, indicadores de módulos, crescimento das plantas, animais em currais, macacos com carga, partículas de produção e construção, sombras, impacto, trajetória de transferências, diagnóstico contextual, barra de cobertura tributária e níveis nos cartões.
- Sons PCM originais de produção próxima, construção, coleta, venda e melhoria; cache e intervalo global de 135 ms. Controles de efeitos visuais e sons.

## Referências consultadas
Páginas e trechos de busca informaram as escolhas; não implica leitura integral de todas as fontes. Não foram copiados sprites ou áudios de terceiros.

1. [Satisfactory recipes](https://satisfactory.wiki.gg/wiki/Recipes) — cadeias alternativas.
2. [Satisfactory hard drives](https://satisfactory.wiki.gg/wiki/Hard_Drive) — pré-requisitos.
3. [Escolha de receitas alternativas](https://satisfactory.wiki.gg/wiki/Tutorial%3APicking_an_alternate_recipe) — custo de oportunidade.
4. [Against the Storm biomes](https://wiki.hoodedhorse.com/Against_the_Storm/Biomes) — diferenças regionais.
5. [Against the Storm cornerstones](https://wiki.hoodedhorse.com/Against_the_Storm/Cornerstones) — estratégias combináveis.
6. [Against the Storm tutorial](https://wiki.hoodedhorse.com/Against_the_Storm/Tutorial_Walkthrough) — escolhas legíveis.
7. [Against the Storm world map](https://wiki.hoodedhorse.com/Against_the_Storm/World_Map) — seleção de bioma.
8. [Oxygen Not Included auto-sweeper](https://oxygennotincluded.wiki.gg/wiki/Auto-Sweeper) — transporte local.
9. [Oxygen Not Included priority](https://oxygennotincluded.wiki.gg/wiki/Priority_Overlay) — prioridades.
10. [Oxygen Not Included tidy](https://oxygennotincluded.wiki.gg/wiki/Tidy) — funções de manutenção.
11. [Factorio FFF 396](https://www.factorio.com/blog/post/fff-396) — sons vinculados a etapas das máquinas.
12. [Factorio FFF 443](https://www.factorio.com/blog/post/fff-443) — animação localizada econômica.
13. [shapez 2 devlogs](https://steamcommunity.com/app/2162800/allnews/) — clareza de transporte.
14. [shapez 2 release notes](https://steamdb.info/patchnotes/22785032/) — escalabilidade e feedback.
15. [Xbox accessibility guideline 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117) — controle de movimento visual.

## Verificações
- cardsAdded: 9
- oldExplicitCardDefinitions: 30
- alternateRecipes: 17
- rotationCases: 800
- transferCases: 5043
- gmlFiles: 11
- spriteResources: 13
- pngFiles: 42
Casos de rotação e transferência são modelos matemáticos independentes, não execução GML. Delimitadores não substituem compilação. Pranchas de sprites inspecionadas durante a geração. Ordem das cartas antigas verificada. Compatibilidade de save, reprodução de áudio, renderização, equilíbrio econômico e desempenho ainda exigem testes no GameMaker.

## Playtest
1. Carregar save anterior com escolha diária pendente; selecionar cada um dos cinco tipos de ilha.
2. Alternar receitas com entradas e saídas ocupadas; testar rotação com uma e várias culturas.
3. Verificar alimento, kits, reservas, filtros, capacidade e ausência de perdas em transferências.
4. Inspecionar animações em máquinas paradas, operando e giradas; testar opções de redução de efeitos e áudio.
5. Testar todos os objetivos, impostos após vitória, save/reload e fábrica grande.
