# Rejogabilidade, especializações e game feel — 02/12/2026

## Escopo
Revisão complementar ao estudo PROGRESSION_RESEARCH.md. A meta é autonomia, diversidade de estratégias, clareza audiovisual e satisfação pelo domínio do sistema, sem técnicas de retenção compulsiva. Foram consultados resultados, trechos e páginas de referências oficiais, estudos, palestras e discussões da comunidade; não se trata de análise integral de todos os artigos ou de teste com jogadores.

## Evidências e decisões
| Referência | Aplicação |
|---|---|
| Against the Storm: blueprints e cornerstones | Oferta condicionada à utilidade e às tecnologias anteriores; caminhos diferentes sem bloquear uma partida |
| Satisfactory: receitas alternativas | Trocas de insumos, espaço, energia e vazão, em vez de uma melhoria sempre superior |
| Factorio: conquistas e qualidade | Desafios que ensinam novos métodos; limitar multiplicadores; complexidade opcional |
| shapez 2: conquistas e Manufacture Mode | Reutilizar fábricas antigas, objetivos escaláveis, feedback de produção |
| Dome Keeper: gadgets e Guild Assignments | Escolhas com funções distintas; cenários com objetivos alternativos |
| Slay the Spire: métricas de balanceamento | Comparar escolhas condicionadas à situação, não apenas taxa global de vitória |
| The Last Spell: revisão de perks | Especializações com possibilidades de combinação, sem uma sequência rígida |
| Mindustry: vazão e infraestrutura | Conquistas por produção, logística e implantação |
| Game feel: estudos e Factorio FFF-396 | Coerência entre animação, som e resultado; efeitos discretos e informativos |

## Implementação desta revisão
- 179 conquistas permanentes, incluindo as 9 originais e 33 por tecnologias, mais séries de produção, comércio, construção, sobrevivência e combinação de caminhos. Sem bônus permanente de dinheiro ou vantagens que tornem necessária a repetição de partidas. Menu paginado; notificações limitadas.
- 20 novos upgrades, no máximo 3 níveis cada. Madeira, mineração, agricultura, fauna, indústria e logística têm cartas com efeitos reais. Duas tecnologias elegíveis de ramos distintos sempre que possível; uma especialização em dias alternados. A mineração recebe oferta garantida em dias-chave, não desbloqueio automático. Índices antigos preservados.
- Bônus de receita contabilizados como crédito inteiro fracionário acumulado; a fragmentação dos lotes não altera o ganho. Saves preservam os novos campos.
- O feedback de produção mostra a quantidade efetivamente produzida perto do jogador, sem flashes de tela nem câmera tremendo.
- Os números são hipóteses de balanceamento, não garantias de equivalência. A revisão não altera o imposto ou a duração do dia.

## Próxima etapa: ampliar diversidade qualitativa
| Ramo | Nova capacidade proposta | Restrição que preserva a escolha |
|---|---|---|
| Madeira | Resíduos para carvão e tábuas, oficina de móveis | Ocupa terreno e demanda vários ciclos |
| Mineração | Lavagem/triagem de minérios superficiais e ligas alternativas | Consome energia e depende de jazidas |
| Agricultura | Cultivo de sementes, rotação de culturas, alimentos conservados | Usa espaço e depende de insumos |
| Fauna | Macacos especializados em coleta, transporte ou manutenção | Cada função exige comida e ocupa um trabalhador |
| Indústria | Receitas alternativas de circuitos e componentes usando fibras/resinas | Troca insumos, tempo de máquina e energia |
| Logística | Entrega em lote, filtros e prioridade por demanda | Requer planejamento de buffers, não cria mercadorias |
| Exploração | Novos tipos de ilha e recursos exclusivos regionais | Custo de expansão e distância |

Receitas alternativas exemplificativas, ainda não implementadas: componente com metal + resina versus metal + tecido reforçado; alimentação com trigo/cenoura versus ovos/banana; corda com algodão versus fibra vegetal recuperada. Revisar o grafo de insumos e impedir ciclos de ganho sem matéria-prima.

## Validação futura de equivalência
Em uma amostra pareada de seeds, modos e dias, registrar receitas líquidas, unidades por minuto, energia/alimento, área, investimento, número de pesquisas e capacidade de pagar impostos. Avaliar dias 5, 10, 15 e 20. Comparar cada ramo com e sem bônus e rotas híbridas. Buscar diferenças moderadas de margem e sobrevivência, condicionadas ao cenário. Não medir sucesso por horas jogadas ou frequência de retorno. A comparação só é conclusiva após playtests reais e validação no GameMaker.

## Feedback visual e sonoro
Priorizar mudança de estado, sinais de gargalo, transferência de itens visível, sons curtos e coerentes com ações, controle separado de volume e opção de reduzir movimento. Evitar efeitos repetidos quando nada relevante muda, excesso de notificações, flashes intensos ou pressão artificial. O áudio novo ainda não foi implementado.

## Fontes consultadas (25 referências distintas)
1. [Against the Storm — Blueprints](https://wiki.hoodedhorse.com/Against_the_Storm/Blueprint)
2. [Against the Storm — Cornerstones](https://wiki.hoodedhorse.com/Against_the_Storm/Cornerstones)
3. [Against the Storm — Deeds](https://wiki.hoodedhorse.com/Against_the_Storm/Deeds)
4. [Against the Storm — Tutorial](https://wiki.hoodedhorse.com/Against_the_Storm/Tutorial_Walkthrough)
5. [Eremite Games — descrição](https://eremitegames.com/game-description/)
6. [Comunidade — adaptação das escolhas](https://www.reddit.com/r/Against_the_Storm/comments/1giy2lt)
7. [Comunidade — estratégia por contexto](https://www.reddit.com/r/Against_the_Storm/comments/1c94q1h)
8. [Factorio — Achievements](https://wiki.factorio.com/Achievements)
9. [Factorio — Production statistics](https://wiki.factorio.com/Production_statistics)
10. [Factorio FFF-375 — Quality](https://factorio.com/blog/post/fff-375)
11. [Factorio FFF-396 — Sound improvements](https://direct.factorio.com/blog/post/fff-396)
12. [Comunidade Factorio — aprendizado por conquista](https://www.reddit.com/r/factorio/comments/tku5t9)
13. [Satisfactory — Alternative Recipes](https://satisfactory.wiki.gg/wiki/Alternative_Recipes)
14. [Satisfactory — Picking an alternate recipe](https://satisfactory.wiki.gg/wiki/Tutorial%3APicking_an_alternate_recipe)
15. [Satisfactory — Milestones](https://satisfactory.wiki.gg/wiki/Milestones)
16. [Comunidade Satisfactory — trade-offs de receitas](https://www.reddit.com/r/SatisfactoryGame/comments/1fekus9/alternate_recipe_ranking_10_optimizing_for/)
17. [shapez 2 — achievements e alterações de 1.0](https://store.steampowered.com/news/posts/?enddate=1772720308&feed=steam_community_announcements)
18. [shapez 2 — Manufacture Mode](https://steamdb.info/patchnotes/22785032/)
19. [Dome Keeper — Guild Assignments](https://domekeeper.wiki.gg/wiki/Guild_Assignments)
20. [Dome Keeper — A Keeper's Duty](https://steamdb.info/patchnotes/15150010/)
21. [GDC — Slay the Spire: Metrics Driven Design and Balance](https://www.gdcvault.com/play/1025731)
22. [The Last Spell — revisão de perks](https://store.steampowered.com/news/posts/?appids=1105670&enddate=1651069145&feed=steam_community_announcements)
23. [Mindustry — Achievements](https://steamcommunity.com/achievements/1127400)
24. [Designing Game Feel: A Survey](https://doi.org/10.1109/TG.2021.3072241)
25. [Xbox Accessibility Guideline 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)

## Verificações estáticas complementares
- 179 chaves efetivas de conquistas; dependências das 20 especializações existentes no catálogo de 33 tecnologias.
- 50.000 combinações de preço, quantidade e percentual verificaram equivalência matemática da venda unitária e em lote.
- 19750 ofertas simuladas em 250 sequências de 79 dias (modelo JavaScript simplificado dos filtros, sem reproduzir integralmente os pesos de GML); 250 sequências distintas nos primeiros 11 dias. Nenhuma carta duplicada, dependência inválida ou violação de limite no modelo. Não é teste de equivalência econômica nem compilação.
