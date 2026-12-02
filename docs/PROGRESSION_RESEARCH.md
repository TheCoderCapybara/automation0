# Progressão e balanceamento — 02/12/2026

## Método e escopo

Revisão de design a partir de 29 páginas sobre jogos de automação, opiniões de jogadores e design de progressão, seguida de 20 referências específicas de Factorio. São páginas/fontes distintas, não 49 domínios independentes. As referências centrais (especialmente Friday Facts 275, 327, 376, 305, 255; wiki de módulos e esteiras; avaliações de Satisfactory; devlog de shapez) foram abertas e analisadas. Outras foram consultadas por resultados indexados e trechos; algumas páginas bloquearam o acesso integral. Comentários de jogadores são evidência qualitativa, não amostra representativa.

Objetivo: profundidade, autonomia, legibilidade, redução de tarefas manuais repetitivas e metas claras. Não usar mecanismos de retenção compulsiva, recompensas aleatórias monetizadas ou pressão artificial sobre o tempo real do jogador.

## Síntese comparativa

| Referência | Princípio aplicado | Decisão em Automation |
|---|---|---|
| Satisfactory, Factory Town | Marcos e peças intermediárias transformam uma pequena oficina em indústria | Manter cartões diários, tornar seu caminho legível e introduzir fabricação de infraestrutura |
| shapez e shapez 2 | Desafios crescentes sem penalizar experimentação; montagem rápida | Esteiras passivas e substituição de máquinas no local |
| Dyson Sphere Program | Mudança de escala e redução de trabalho anterior | Automação inicial de madeira/pedra; eletrificação e multiplicação de rendimento |
| Techtonica / Forager | Espera e reconstrução repetitiva podem ser obstáculos ao fluxo | Reduzir custo inicial e tornar replantio mais rápido; manter escolha da ilha |
| Design de economia | Comparar curvas de custo e capacidade, não apenas quantidades de itens | Teste explícito de impostos e margens; custos de infraestrutura tratados como investimento |
| Factorio FFF-327, 266 e 376 | Apresentar primeiro a tarefa manual, depois o instrumento que a elimina | Oficina inicial já oferece coleta automática; mineração, mecânica, automação e rede ganham prioridade na oferta |
| Factorio FFF-275 e 305 | Equilibrar custo e complexidade separadamente; introduzir gargalos aos poucos | Preservar matérias-primas e receitas anteriores; remover ciclos industriais; ampliar cadeias sem multiplicar a carga inicial |
| Factorio FFF-255 e upgrade planner | Reutilizar infraestrutura e reduzir retrabalho | Troca direta da máquina predecessora preservando portas, itens e módulos |
| Factorio módulos, produtividade e máquinas | Novos equipamentos mudam capacidades reais | Fundição elétrica 2x; prensa industrial 1,5x e 3 saídas por barra; eficiência elétrica reduz pedidos à rede |

## Diagnóstico quantitativo

Estado anterior: dias de 120 s, imposto clássico com crescimento inicial nominal de 50%, industrial 65%; no dia 20 a cobrança era 8.000 e 15.000 respectivamente. Como 20 pesquisas já competiam com melhorias numéricas e parte das máquinas exigia várias escolhas, o ritmo econômico podia ultrapassar a abertura da indústria. As máquinas iniciais tinham custos relativamente altos considerando que uma árvore fornece em média quatro troncos e uma pedra 2,5 unidades. As esteiras tinham consumo contínuo de combustível mesmo vazias, multiplicando abastecimento e consumo por célula, não por produção.

Agora dias de 180 s, imposto clássico de 10 com fator 1,18 e industrial de 20 com fator 1,30; arredondamento para múltiplos de 5 mantido. Limites e incrementos posteriores são definidos em scr_economy_rules. O teste do código efetivo comparou dias 1–1000 e descontos 0–8: 9.000 comparações, sem inversão das dificuldades.

| Dia | Clássico anterior | Clássico revisado | Industrial anterior | Industrial revisado |
|---:|---:|---:|---:|---:|
| 1 | 10 | 10 | 20 | 20 |
| 5 | 60 | 30 | 165 | 75 |
| 10 | 465 | 90 | 1500 | 295 |
| 15 | 3000 | 220 | 7500 | 1120 |
| 20 | 8000 | 520 | 15000 | 2250 |
| 25 | 13000 | 1120 | 22500 | 4000 |
| 30 | 18000 | 1720 | 30000 | 6500 |

Os valores de venda de 19 intermediários foram alterados com base em custos de insumos, de forma que cada receita de material tenha margem bruta positiva. Isso não garante lucro líquido: energia, tempo, estoque, gargalos e investimento continuam sendo custos. Infraestrutura não é mercadoria principal e pode ser vendida abaixo do custo.

Exemplos de custo: serraria 10 troncos + 5 pedras → 6 + 3; replantadora 8 tábuas + 6 troncos + 6 pedras → 4 + 3 + 3; esteira 2 tábuas + 1 pedra → 1 + 1. As duas curvas passam a custar uma esteira, sem cobrança adicional por alterar direção. Kit inicial: 6 troncos e 4 pedras, apenas em mundos novos, não moedas. Replantio 30 → 20 s.

## Alterações industriais

- Colhedora e pedreira passam à oficina inicial. Não é necessário esperar mecânica e automação básica para colher os recursos necessários à expansão.
- Esteiras de todos os níveis e junções não exigem combustível local. A velocidade dos módulos continua válida; eficiência não é aplicável a esses equipamentos. Saves antigos devolvem combustível e módulos incompatíveis.
- Pesquisa Indústria elétrica: exige Rede elétrica, Siderurgia e Eletrônica básica. Forno elétrico e prensa industrial consomem energia de rede; a primeira duplica a velocidade, a segunda produz três chapas/fios por barra a 1,5x velocidade (2,25x vazão da prensa comum antes de outros bônus). Engrenagem reforçada e barramento são preparados pela metalúrgica e caldeiraria.
- Pesquisa Produção de infraestrutura: exige Logística rápida e Eletrônica básica. Montadora logística fabrica sete tipos de infraestrutura, inclusive esteiras de níveis superiores quando desbloqueadas, kit de reparo e ponte. Custos são equivalentes aos manuais, mas produção de esteira comum leva 1 s em vez de 5 s e não usa a fila manual.
- Níveis de eficiência reduzem o número de solicitações de energia com um crédito limitado de trabalho; não geram energia nem substituem a rede. O saldo de crédito é transitório.
- A substituição direta de sete pares de equipamentos mantém localização, orientação, buffers, módulos compatíveis, itens sobre a esteira e histórico de produção. O predecessor é devolvido como item; o upgrade previamente fabricado é consumido. Progresso parcial do ciclo reinicia, sem perda de ingredientes. O combustível incompatível é devolvido.
- A dica de progressão só aparece ao passar o mouse sobre o HUD, junto do imposto seguinte. Marcos não premiam moedas, conforme decisão anterior.
- As duas pesquisas novas são acrescentadas ao final do catálogo: não deslocam IDs existentes. Pesquisas diárias continuam sendo escolhas, não concessões automáticas.

## Validação e limites

Os testes do planejador extraído do GML executam combinações de receitas, predecessores, reservas, sobras, ciclos e serialização. O teste econômico usa a função get_tax efetiva adaptada às primitivas JavaScript. A validação de dependências verifica se os recursos básicos chegam aos produtos por máquinas já acessíveis. Não é teste de uma partida completa, nem substitui o compilador GameMaker. Não há telemetria de tempo real, distribuição de falhas por seed, medições de taxa de abandono, nem opinião de jogadores do próprio Automation nesta revisão. Os números são hipóteses revisáveis. Testar sessões curtas e médias, em todos os modos, sem exigir que o jogador permaneça conectado.

## Fontes gerais (29)

1. [PC Gamer — Satisfactory review](https://www.pcgamer.com/games/sim/satisfactory-review/) — cadeias e objetivos de grande escala.
2. [Shacknews — Satisfactory review](https://www.shacknews.com/article/141372/satisfactory-reivew-score) — atrito inicial e retorno dos marcos.
3. [FullCleared — Automation Domination](https://fullcleared.com/reviews/satisfactory-review/) — fabricação manual opcional e componentes reaproveitados.
4. [In An Age — Satisfactory](https://inanage.com/2024/11/14/review-satisfactory/) — volume, complexidade e espera.
5. [PC Gamer — Satisfactory tips](https://www.pcgamer.com/games/sim/satisfactory-game-tips-getting-started-guide/) — criatividade e organização.
6. [Satisfactory Wiki — Milestones](https://satisfactory.wiki.gg/wiki/Milestones) — tiers, custos e recompensas; trecho indexado.
7. [shapez 2 — Steam](https://store.steampowered.com/app/2162800/shapez_2_Factory/) — construção sem custo e experimentação.
8. [shapez devlog 010](https://store.steampowered.com/news/posts/?appids=1318690&enddate=1703171090&feed=steam_community_announcements) — dicas e cópia de fábricas.
9. [Gaming Outlaw — shapez 2 review](https://gamingoutlaw.com/shapez-2-early-access-review-splendid-abstract-factory-building-with-room-for-a-few-more-surprises/) — lógica e metas de escala.
10. [Puzzle Genome Atlas — shapez 2](https://puzzlegenome.org/en/games/shapez-2/) — decomposição de desafios produtivos.
11. [Metacritic — shapez 2](https://www.metacritic.com/game/shapez-2-factory/) — agregação de avaliações.
12. [r/shapezio — entrada no gênero](https://www.reddit.com/r/shapezio/comments/1ewywj3/shapez_2_might_be_the_new_best_entry_point_into/) — relato de curva acessível e reconstrução sem fricção.
13. [Dyson Sphere Program — Steam](https://store.steampowered.com/app/1366540/Dyson_Sphere_Program/) — progressão e logística.
14. [Dyson Sphere Program — Steam Community](https://steamcommunity.com/app/1366540) — relatos de escala interplanetária.
15. [r/Dyson_Sphere_Program — experiência de diferentes jogos](https://www.reddit.com/r/Dyson_Sphere_Program/comments/1ti8j75/i_think_half_of_this_dyson_sphere_program/) — opiniões sobre blueprints e mudanças de escala.
16. [r/Dyson_Sphere_Program — comparação](https://www.reddit.com/r/Dyson_Sphere_Program/comments/urbsrp) — repetição de conexões manuais e preferências.
17. [r/AutomationGames — comparações](https://www.reddit.com/r/AutomationGames/comments/1qm6ah8/my_very_brief_review_of_several_automation_games/) — diferenças de QoL entre jogos.
18. [Ishvii Reviews — Factory Town](https://ishvii.reviews/factory-town) — necessidades da cidade e cadeias de transporte.
19. [Factory Town — FAQ de desenvolvimento](https://steamcommunity.com/app/860890/discussions/0/1727575977559490913/) — progressão de transporte e base.
20. [Factory Town — avaliações](https://steamcommunity.com/app/860890/reviews/?l=english) — importância de facilidade de uso.
21. [AVForums — Techtonica review](https://www.avforums.com/reviews/techtonica-pc-review.20991/) — estrutura da progressão.
22. [r/Techtonica — discussão de progressão](https://www.reddit.com/r/Techtonica/comments/1cw3yt5) — reconstrução e logística; trecho indexado.
23. [PCWorld — Forager review](https://www.pcworld.com/article/397440/forager-review.html) — coleta e evolução.
24. [Just Another Game Review — Forager](https://jagreview.com/2023/02/10/forager-2019-review/) — automação e atrito tardio.
25. [Forager — Steam](https://store.steampowered.com/app/751780/Forager/) — relatos de crafting e repetição.
26. [Game Developer — The Math of Idle Games I](https://www.gamedeveloper.com/design/the-math-of-idle-games-part-i) — modelagem de curvas, não reprodução de sistemas de monetização.
27. [Pathways to Mastery](https://www.intechopen.com/chapters/1221745) — taxonomia de progressão e motivação.
28. [Video Game Design for Learning to Learn](https://doi.org/10.1080/10447318.2022.2110684) — autonomia, feedback e competência.
29. [How gamification motivates](https://www.sciencedirect.com/science/article/pii/S074756321630855X) — função do feedback e autonomia.

## Referências específicas de Factorio (20)

1. [FFF-327 — 2020 Vision](https://www.factorio.com/blog/post/fff-327) — ordem de aprendizagem e automação.
2. [FFF-275 — 0.17 Science changes](https://www.factorio.com/blog/post/fff-275) — custo agregado e equilíbrio da ciência.
3. [FFF-376 — Research and Technology](https://www.factorio.com/blog/post/fff-376) — gatilhos e simplificação.
4. [FFF-266 — Cleanup of mechanics](https://www.factorio.com/blog/post/fff-266) — remover restrições de baixo valor.
5. [FFF-305 — The Oil Changes](https://updater.factorio.com/blog/post/fff-305) — progressão gradual de processamento.
6. [FFF-245 — Campaign concept](https://factorio.com/blog/post/fff-245) — clareza de tecnologias.
7. [FFF-255 — Construction tools](https://cf-www.factorio.com/blog/post/fff-255) — substituição e preservação de estoque.
8. [FFF-375 — Quality](https://www.factorio.com/blog/post/fff-375) — crescimento vertical versus horizontal.
9. [Wiki — Research](https://wiki.factorio.com/Research) — ciência como demanda produtiva.
10. [Wiki — Science pack](https://wiki.factorio.com/Science_pack) — complexidade gradual.
11. [Wiki — Transport belt](https://wiki.factorio.com/Transport_belt) — capacidade de transporte.
12. [Wiki — Fast transport belt](https://wiki.factorio.com/Fast_transport_belt) — tier logístico.
13. [Wiki — Express transport belt](https://wiki.factorio.com/index.php?title=Express+transport+belt) — velocidade tripla.
14. [Wiki — Assembling machine 2](https://wiki.factorio.com/Assembling_machine_2) — capacidades qualitativas e direção preservada.
15. [Wiki — Module](https://wiki.factorio.com/Module) — modificadores e trade-offs.
16. [Wiki — Logistic network](https://wiki.factorio.com/Logistic_network) — nova forma de logística e limites de carga.
17. [Wiki — Upgrade planner](https://wiki.factorio.com/Upgrade_planner) — retrofit.
18. [PC Gamer — Factorio review](https://www.pcgamer.com/factorio-review/) — automação como núcleo do jogo.
19. [PC Gamer — Space Age review](https://www.pcgamer.com/games/sim/factorio-space-age-review/) — reinvenção do desafio por escala.
20. [r/factorio — grind e ritmo](https://www.reddit.com/r/factorio/comments/1is9ngv) — perspectiva de jogador.
