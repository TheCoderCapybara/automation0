# Inventário do single-player — referência congelada ad979b048b744a4c15ff027ae46d53d7e2a7ff34

O manifesto `SINGLE_PLAYER_SOURCE_MANIFEST.json` registra paths, SHAs e tamanhos dos recursos originais. O commit acima continua acessível, incluindo os arquivos completos. Não confundir inventário estrutural de todos os arquivos com validação funcional de cada evento no runtime.

## 1. Mundo, tempo e jogador

| Mecânica | Código de referência | Invariantes para o cooperativo |
| --- | --- | --- |
| Criação/continuação | obj_menu Create: start, slot; obj_island Alarm | mesma seed, cenários, economia, inicialização, caixa, kit 6 madeira/4 pedra por jogador; sem salas GML paralelas |
| Arquipélago | obj_game Create: land_random, land_axis, land_shape, land_generate | Park–Miller, setores, biomas, forma conectada, frames, posse, compra, requisitos de carreira, preço, pontes; escalonar apenas quantidade/área |
| Recursos | obj_spawner Create/Step, obj_island Alarm, obj_wild_*, obj_tree, obj_rock, obj_jazida | pool tecnológico, capacidade, espera, frequência, posições, reservas, prospecção, dano, drops, árvore plantada fora da população natural |
| Movimento | obj_player Create/Step/Draw | velocidade 5 px/frame, aceleração .5, desaceleração horizontal 1/vertical .5, diagonal limitada, 4 cantos da máscara, colisão por eixo, profundidade, cinco direções e espelho |
| Câmera | obj_camera Create/Step/CleanUp | seguimento, zoom .65–2.5, proporção, limites; uma câmera local por cliente |
| Coleta/ataque | obj_mouse Step, obj_parent_breakable, obj_tree/rock/wild Destroy | seleção por tile, alcance 224, dano 20, intervalo 40 frames, melhorias, barras de HP, recrutamento por banana, dano a construções prontas, proteção da replantadora |
| Itens soltos | obj_parent_drop_item Create/Step; scr_drop_item/refund | lançamento, desaceleração 40 frames, atração acelerada, esteira recolhe antes do jogador, estoque cheio interrompe atração; atribuição determinística ao jogador |
| Tempo | obj_game Begin/Step/End | oferta solar congelada no início, produção/transporte, carga de baterias, progresso, imposto por último; 120 s por dia |

## 2. Interface, controles e fabricação

| Mecânica | Referência | Invariantes |
| --- | --- | --- |
| Layout | obj_draw_GUI Create update_layout; Draw_64 | resolução nativa, painel central, 10×8 slots de 32 px, barra inferior de 10 referências (não estoque), painel de venda lateral, crafting à direita |
| Inventário | get_slot_at, read_slot, write_slot, accept_slot, place_held_at, return_held, place_one_at, gather_into_held | pilhas, limite por slot, item na mão, troca, divisão, arraste/distribuição, retorno e excedentes; cada jogador tem seu próprio contexto |
| Atalhos | hotbar_hit/select/assign, Step | 1–0, clique de construção, tecla configurável do inventário, R, Esc, botão direito; não adicionar botões artificiais |
| Fabricação | scr_craft_plan/require/expand/clone, gui craft/get_max_craft/update_craft_queue/cancel_craft_job | dependências, reserva, lotes, tempos, categorias, tooltips, Shift para máximo, cancelamento por pedido e progresso |
| Construção | start_placing/stop_placing/place_building/replacement_valid/replace_building/bridge_valid | ghost, rotação, construção em 32 px, footprint real, acesso, drag de esteira, upgrade por substituição, preservação de conteúdo |
| Interação | inspect_machine, get_building_at, get_belt_at, quick_transfer, sell_held, module_panel | abertura contextual, slots reais, Shift-transfer, combustível, receita, filtros, reservas, prioridades, seleção de ferramenta e módulo |
| Informações | obj_game Draw_64, obj_draw_GUI Draw_0/64, obj_parent_construcao Draw_0, obj_parent_breakable Draw_0 | HUD, relógio, imposto, dinheiro, metas, notificações, rede de energia, ghost, indicadores, ícones e sprites originais |
| Menus | obj_menu Create/Step/Draw; scr_settings | configurações, resolução, áudio, controles, saves, conquistas e estatísticas; manter login, lobby e listagem já existentes |

## 3. Indústria, energia, logística e biologia

Fonte principal: obj_parent_construcao Create, Step, Draw; cada objeto filho define seu tipo e configuração. Catálogo único: scr_industrial_recipes, scr_tech_catalog e os recipes de obj_draw_GUI. Nenhum catálogo online duplicado será fonte de verdade da reescrita.

- Footprint e portas: register/unregister_footprint, register/unregister_ports, get_port, route_angle, get_route, get_connection, port_key; índice espacial compartilhado, não um índice por inventário.
- Estoques industriais: input/output slots, capacidade, accept_input, has_ingredients, slot_space, consume_recipe, take_supply; consumo na conclusão, não ao começar; progresso preservado, bloqueio de saída, receitas alternativas, prioridade e seleção de modos.
- Energia: get_fuel_duration/is_fuel/put_fuel/burn_fuel/provide_power/request_power/rebuild_power_network/charge_batteries; gerador, poste, painel solar, acumulador, ordem de alocação, combustível/eletricidade, eficiência e oferta solar.
- Logística: esteiras normal, curvas, rápida, expressa, divisor, unificador, depósito e montadora logística; posição contínua de itens, alternância, filtros, exportação e reserva; entrega e retirada com portas reais, sem transporte simplificado por célula do Node.
- Extração: colhedora, pedreira, extrator, prospecção e jazida finita; consumo de recursos reais, regras de seleção, produção e reserva; carvoaria, serraria, triturador, fundição e demais linhas conforme catálogo.
- Processadores: prensa, usinadora, fábrica, forno cerâmico/elétrico, metalurgia, caldeiraria, compactadora, extrusora, química, eletrotécnica, eletrólise, fotolitografia, montadoras, laboratórios, integrador, automação, estruturas leves, fábrica de módulos, centro de dados.
- Biologia: recursos selvagens e rendimentos, domesticação, curral com alimento e animal, plantação e rotação, cozinha, tecelagem, cabana de extração, papéis dos macacos, limite, ferramenta, entrega e reabastecimento, consumo de comida; usar worker_* e food_work originais.
- Replantadora: uma árvore, crescimento base de 40 s; manutenção: desgaste, reparo e estação; demolição: devolução do conteúdo, módulo e materiais; módulos de capacidade, velocidade e eficiência, quatro níveis e requisitos por slot.

## 4. Economia, progressão, carreira

- obj_game Create: tech_has/ready/count, upgrade_level/factor, specialty_strength, tech_pick, upgrade_pick, roll_upgrades/choose_upgrade/open_upgrades, reroll_price, card layout; pool e requisitos originais. Uma oferta compartilhada, voto/re-roll coordenado, relógio congelado até decisão.
- get_tax/round_tax, get_item_price/sell_item/end_day: preços e economia originais, especializações, crédito fracionário, vendas por família, impostos e fim de jogo; escalonar imposto por vagas conforme decisão explícita.
- expedition_progress, record_production, production_count, progress_events, progression_hint, milestones, achievement_snapshot/challenge/check_progress: metas, expedições, conquistas e recompensas. Estatísticas locais e online isoladas; nunca aceitar recorde competitivo como comprovado só porque o anfitrião o enviou.
- profile_* em scr_save: requisitos de ilhas e melhorias, progresso de carreira, desbloqueios e estatísticas.

## 5. Persistência, revisão de cobertura e limites

- save_capture_world/save_apply (antes save_game): tiles, frames, pontes, posse, spawners, recursos (HP, jazidas), construções (HP, módulos, slots, receita, combustível, energia, rota, progresso), drops, economia, dia, cartas, tecnologias, objetivos; estado pessoal separado em save_capture_player/save_apply_player.
- Revisão cruzada com os quatro eventos do GUI, três eventos de game, três eventos de parent_construcao, movimento/câmera, mouse/drops, árvore/rocha/jazida, spawner, scripts de settings, JSON e save. Manifesto cobre recursos filhos e assets não detalhados individualmente aqui.
- O save atual não é um snapshot de rede por frame: recria instâncias, normaliza construções em obra, reinicia física dos drops, não salva todos os relógios transitórios e não possui IDs de rede persistentes. Não transmitir esse formato continuamente nem usá-lo para simular clientes.
- Referências a obj_player e obj_draw_GUI pressupõem um único jogador. Separar o índice de mundo do inventário/UI, resolver o jogador da ação, e executar a simulação somente no anfitrião. O protocolo e renderização de réplicas ainda não foram ligados ao jogo.
