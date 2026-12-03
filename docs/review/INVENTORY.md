# Inventário de recursos e subsistemas

Inventário estrutural automatizado; não implica revisão semântica de cada evento.

| Categoria | Recursos registrados |
|---|---:|
| fonts | 1 |
| objects | 109 |
| rooms | 3 |
| scripts | 5 |
| sprites | 164 |

## Subsistemas

| Subsistema | Caminhos principais | Situação |
|---|---|---|
| Gameplay, economia, tecnologias e ciclo | objects/obj_game; scripts/scr_add_to_inventory | Inspeção parcial |
| Ator, movimento, câmera | objects/obj_player; objetos de câmera | Compilação pendente |
| Inventário, hotbar, crafting, HUD | objects/obj_draw_GUI; scripts/scr_add_to_inventory | Testes de crafting simulados |
| Logística, máquinas, energia, biologia | objects/obj_parent_construcao; objetos filhos | Auditoria de interações pendente |
| Ilhas, recursos, terrenos | objects/obj_island; objects/obj_spawner; rooms | 500 seeds simuladas |
| Menus e configuração | objects/obj_menu; scripts/scr_settings | Online desativado |
| Persistência | scripts/scr_save; scripts/scr_json_file | Subconjuntos testados; I/O real pendente |
| Identidade, moderação e tickets | online/private_beta.cjs; online/security.cjs | Local, sem API |
| Banco e Storage | online/migrations | Não aplicado; SQL pendente |
| Arte e metadados | sprites; fonts; options | Hashes preservados; inspeção visual individual pendente |

## Recursos registrados (lista completa)

### fonts

- `fonts/fnt_pixelify/fnt_pixelify.yy`

### objects

- `objects/obj_wild_pebble/obj_wild_pebble.yy`
- `objects/obj_wild_branch/obj_wild_branch.yy`
- `objects/obj_wild_cow/obj_wild_cow.yy`
- `objects/obj_wild_chicken/obj_wild_chicken.yy`
- `objects/obj_wild_pig/obj_wild_pig.yy`
- `objects/obj_wild_monkey/obj_wild_monkey.yy`
- `objects/obj_wild_banana/obj_wild_banana.yy`
- `objects/obj_wild_carrot/obj_wild_carrot.yy`
- `objects/obj_wild_wheat/obj_wild_wheat.yy`
- `objects/obj_wild_cotton/obj_wild_cotton.yy`
- `objects/obj_wild_iron/obj_wild_iron.yy`
- `objects/obj_wild_copper/obj_wild_copper.yy`
- `objects/obj_wild_coal/obj_wild_coal.yy`
- `objects/obj_cabana_extracao/obj_cabana_extracao.yy`
- `objects/obj_plantacao/obj_plantacao.yy`
- `objects/obj_curral/obj_curral.yy`
- `objects/obj_cozinha/obj_cozinha.yy`
- `objects/obj_tecelagem/obj_tecelagem.yy`
- `objects/obj_drop_acumulador/obj_drop_acumulador.yy`
- `objects/obj_acumulador/obj_acumulador.yy`
- `objects/obj_drop_painel_solar/obj_drop_painel_solar.yy`
- `objects/obj_painel_solar/obj_painel_solar.yy`
- `objects/obj_drop_centro_dados/obj_drop_centro_dados.yy`
- `objects/obj_centro_dados/obj_centro_dados.yy`
- `objects/obj_drop_fotolitografia/obj_drop_fotolitografia.yy`
- `objects/obj_fotolitografia/obj_fotolitografia.yy`
- `objects/obj_drop_usinadora/obj_drop_usinadora.yy`
- `objects/obj_usinadora/obj_usinadora.yy`
- `objects/obj_drop_forno_ceramico/obj_drop_forno_ceramico.yy`
- `objects/obj_forno_ceramico/obj_forno_ceramico.yy`
- `objects/obj_drop_poste/obj_drop_poste.yy`
- `objects/obj_poste/obj_poste.yy`
- `objects/obj_drop_gerador/obj_drop_gerador.yy`
- `objects/obj_gerador/obj_gerador.yy`
- `objects/obj_drop_integrador/obj_drop_integrador.yy`
- `objects/obj_integrador/obj_integrador.yy`
- `objects/obj_drop_laboratorio/obj_drop_laboratorio.yy`
- `objects/obj_laboratorio/obj_laboratorio.yy`
- `objects/obj_drop_montadora/obj_drop_montadora.yy`
- `objects/obj_montadora/obj_montadora.yy`
- `objects/obj_drop_carvoaria/obj_drop_carvoaria.yy`
- `objects/obj_carvoaria/obj_carvoaria.yy`
- `objects/obj_camera/obj_camera.yy`
- `objects/obj_chao_grama/obj_chao_grama.yy`
- `objects/obj_chao_jangada/obj_chao_jangada.yy`
- `objects/obj_deposito/obj_deposito.yy`
- `objects/obj_divisor/obj_divisor.yy`
- `objects/obj_draw_GUI/obj_draw_GUI.yy`
- `objects/obj_drop_deposito/obj_drop_deposito.yy`
- `objects/obj_drop_sell_box/obj_drop_sell_box.yy`
- `objects/obj_drop_divisor/obj_drop_divisor.yy`
- `objects/obj_drop_esteira_direita/obj_drop_esteira_direita.yy`
- `objects/obj_drop_esteira_esquerda/obj_drop_esteira_esquerda.yy`
- `objects/obj_drop_esteira/obj_drop_esteira.yy`
- `objects/obj_drop_extrator_mineral/obj_drop_extrator_mineral.yy`
- `objects/obj_drop_fabrica/obj_drop_fabrica.yy`
- `objects/obj_drop_fundicao/obj_drop_fundicao.yy`
- `objects/obj_drop_prensa/obj_drop_prensa.yy`
- `objects/obj_drop_serraria/obj_drop_serraria.yy`
- `objects/obj_drop_replantadora/obj_drop_replantadora.yy`
- `objects/obj_drop_triturador/obj_drop_triturador.yy`
- `objects/obj_drop_unificador/obj_drop_unificador.yy`
- `objects/obj_esteira_direita/obj_esteira_direita.yy`
- `objects/obj_esteira_esquerda/obj_esteira_esquerda.yy`
- `objects/obj_esteira/obj_esteira.yy`
- `objects/obj_extrator_mineral/obj_extrator_mineral.yy`
- `objects/obj_fabrica/obj_fabrica.yy`
- `objects/obj_fundicao/obj_fundicao.yy`
- `objects/obj_game/obj_game.yy`
- `objects/obj_island/obj_island.yy`
- `objects/obj_jazida/obj_jazida.yy`
- `objects/obj_log/obj_log.yy`
- `objects/obj_menu/obj_menu.yy`
- `objects/obj_mouse/obj_mouse.yy`
- `objects/obj_parent_breakable/obj_parent_breakable.yy`
- `objects/obj_parent_centralize/obj_parent_centralize.yy`
- `objects/obj_parent_chaos/obj_parent_chaos.yy`
- `objects/obj_parent_construcao/obj_parent_construcao.yy`
- `objects/obj_parent_drop_item/obj_parent_drop_item.yy`
- `objects/obj_player/obj_player.yy`
- `objects/obj_prensa/obj_prensa.yy`
- `objects/obj_rock/obj_rock.yy`
- `objects/obj_sell_box/obj_sell_box.yy`
- `objects/obj_serraria/obj_serraria.yy`
- `objects/obj_replantadora/obj_replantadora.yy`
- `objects/obj_spawner/obj_spawner.yy`
- `objects/obj_stone/obj_stone.yy`
- `objects/obj_tree/obj_tree.yy`
- `objects/obj_triturador/obj_triturador.yy`
- `objects/obj_unificador/obj_unificador.yy`
- `objects/obj_forno_eletrico/obj_forno_eletrico.yy`
- `objects/obj_prensa_industrial/obj_prensa_industrial.yy`
- `objects/obj_montadora_logistica/obj_montadora_logistica.yy`
- `objects/obj_quimica/obj_quimica.yy`
- `objects/obj_eletrolise/obj_eletrolise.yy`
- `objects/obj_montadora_avancada/obj_montadora_avancada.yy`
- `objects/obj_fabrica_modulos/obj_fabrica_modulos.yy`
- `objects/obj_estruturas_leves/obj_estruturas_leves.yy`
- `objects/obj_laboratorio_avancado/obj_laboratorio_avancado.yy`
- `objects/obj_montadora_rapida/obj_montadora_rapida.yy`
- `objects/obj_esteira_expressa/obj_esteira_expressa.yy`
- `objects/obj_compactadora/obj_compactadora.yy`
- `objects/obj_metalurgia/obj_metalurgia.yy`
- `objects/obj_extrusora/obj_extrusora.yy`
- `objects/obj_caldeiraria/obj_caldeiraria.yy`
- `objects/obj_eletrotecnica/obj_eletrotecnica.yy`
- `objects/obj_automacao/obj_automacao.yy`
- `objects/obj_esteira_rapida/obj_esteira_rapida.yy`
- `objects/obj_estacao_manutencao/obj_estacao_manutencao.yy`

### rooms

- `rooms/rm_menu/rm_menu.yy`
- `rooms/Room1/Room1.yy`
- `rooms/Room2/Room2.yy`

### scripts

- `scripts/approach/approach.yy`
- `scripts/scr_add_to_inventory/scr_add_to_inventory.yy`
- `scripts/scr_json_file/scr_json_file.yy`
- `scripts/scr_save/scr_save.yy`
- `scripts/scr_settings/scr_settings.yy`

### sprites

- `sprites/spr_life_fx/spr_life_fx.yy`
- `sprites/spr_cow/spr_cow.yy`
- `sprites/spr_chicken/spr_chicken.yy`
- `sprites/spr_pig/spr_pig.yy`
- `sprites/spr_monkey/spr_monkey.yy`
- `sprites/spr_banana/spr_banana.yy`
- `sprites/spr_carrot/spr_carrot.yy`
- `sprites/spr_wheat/spr_wheat.yy`
- `sprites/spr_cotton/spr_cotton.yy`
- `sprites/spr_meat/spr_meat.yy`
- `sprites/spr_leather/spr_leather.yy`
- `sprites/spr_feather/spr_feather.yy`
- `sprites/spr_egg/spr_egg.yy`
- `sprites/spr_milk/spr_milk.yy`
- `sprites/spr_animal_feed/spr_animal_feed.yy`
- `sprites/spr_meal/spr_meal.yy`
- `sprites/spr_bread/spr_bread.yy`
- `sprites/spr_cheese/spr_cheese.yy`
- `sprites/spr_fabric/spr_fabric.yy`
- `sprites/spr_clothing/spr_clothing.yy`
- `sprites/spr_rope/spr_rope.yy`
- `sprites/spr_monkey_tool/spr_monkey_tool.yy`
- `sprites/spr_iron/spr_iron.yy`
- `sprites/spr_copper/spr_copper.yy`
- `sprites/spr_coal/spr_coal.yy`
- `sprites/spr_cabana_extracao/spr_cabana_extracao.yy`
- `sprites/spr_plantacao/spr_plantacao.yy`
- `sprites/spr_curral/spr_curral.yy`
- `sprites/spr_cozinha/spr_cozinha.yy`
- `sprites/spr_tecelagem/spr_tecelagem.yy`
- `sprites/spr_acumulador/spr_acumulador.yy`
- `sprites/spr_painel_solar/spr_painel_solar.yy`
- `sprites/spr_data_core/spr_data_core.yy`
- `sprites/spr_memory/spr_memory.yy`
- `sprites/spr_sensor/spr_sensor.yy`
- `sprites/spr_optical_fiber/spr_optical_fiber.yy`
- `sprites/spr_centro_dados/spr_centro_dados.yy`
- `sprites/spr_fotolitografia/spr_fotolitografia.yy`
- `sprites/spr_bearing/spr_bearing.yy`
- `sprites/spr_gear/spr_gear.yy`
- `sprites/spr_glass/spr_glass.yy`
- `sprites/spr_ceramic/spr_ceramic.yy`
- `sprites/spr_usinadora/spr_usinadora.yy`
- `sprites/spr_forno_ceramico/spr_forno_ceramico.yy`
- `sprites/spr_supercomputer/spr_supercomputer.yy`
- `sprites/spr_server/spr_server.yy`
- `sprites/spr_processor/spr_processor.yy`
- `sprites/spr_poste/spr_poste.yy`
- `sprites/spr_gerador/spr_gerador.yy`
- `sprites/spr_integrador/spr_integrador.yy`
- `sprites/spr_laboratorio/spr_laboratorio.yy`
- `sprites/spr_circuit/spr_circuit.yy`
- `sprites/spr_motor/spr_motor.yy`
- `sprites/spr_charcoal/spr_charcoal.yy`
- `sprites/spr_montadora/spr_montadora.yy`
- `sprites/spr_carvoaria/spr_carvoaria.yy`
- `sprites/spr_arvore/spr_arvore.yy`
- `sprites/spr_back_inventory/spr_back_inventory.yy`
- `sprites/spr_back_venda/spr_back_venda.yy`
- `sprites/spr_bar_copper/spr_bar_copper.yy`
- `sprites/spr_bar_iron/spr_bar_iron.yy`
- `sprites/spr_block_coal/spr_block_coal.yy`
- `sprites/spr_block_copper/spr_block_copper.yy`
- `sprites/spr_block_iron/spr_block_iron.yy`
- `sprites/spr_build_progress/spr_build_progress.yy`
- `sprites/spr_chao_grama/spr_chao_grama.yy`
- `sprites/spr_chao_jangada/spr_chao_jangada.yy`
- `sprites/spr_component/spr_component.yy`
- `sprites/spr_repair_kit/spr_repair_kit.yy`
- `sprites/spr_forno_eletrico/spr_forno_eletrico.yy`
- `sprites/spr_prensa_industrial/spr_prensa_industrial.yy`
- `sprites/spr_montadora_logistica/spr_montadora_logistica.yy`
- `sprites/spr_reinforced_gear/spr_reinforced_gear.yy`
- `sprites/spr_busbar/spr_busbar.yy`
- `sprites/spr_capacity_module_2/spr_capacity_module_2.yy`
- `sprites/spr_capacity_module_3/spr_capacity_module_3.yy`
- `sprites/spr_capacity_module_4/spr_capacity_module_4.yy`
- `sprites/spr_speed_module_2/spr_speed_module_2.yy`
- `sprites/spr_speed_module_3/spr_speed_module_3.yy`
- `sprites/spr_speed_module_4/spr_speed_module_4.yy`
- `sprites/spr_efficiency_module_2/spr_efficiency_module_2.yy`
- `sprites/spr_efficiency_module_3/spr_efficiency_module_3.yy`
- `sprites/spr_efficiency_module_4/spr_efficiency_module_4.yy`
- `sprites/spr_upgrade_wrench/spr_upgrade_wrench.yy`
- `sprites/spr_capacity_module/spr_capacity_module.yy`
- `sprites/spr_plastic/spr_plastic.yy`
- `sprites/spr_rubber/spr_rubber.yy`
- `sprites/spr_electrolyte/spr_electrolyte.yy`
- `sprites/spr_insulated_wire/spr_insulated_wire.yy`
- `sprites/spr_advanced_circuit/spr_advanced_circuit.yy`
- `sprites/spr_electric_motor/spr_electric_motor.yy`
- `sprites/spr_speed_module/spr_speed_module.yy`
- `sprites/spr_efficiency_module/spr_efficiency_module.yy`
- `sprites/spr_light_structure/spr_light_structure.yy`
- `sprites/spr_heat_sink/spr_heat_sink.yy`
- `sprites/spr_processing_unit/spr_processing_unit.yy`
- `sprites/spr_logic_board/spr_logic_board.yy`
- `sprites/spr_quimica/spr_quimica.yy`
- `sprites/spr_eletrolise/spr_eletrolise.yy`
- `sprites/spr_montadora_avancada/spr_montadora_avancada.yy`
- `sprites/spr_fabrica_modulos/spr_fabrica_modulos.yy`
- `sprites/spr_estruturas_leves/spr_estruturas_leves.yy`
- `sprites/spr_laboratorio_avancado/spr_laboratorio_avancado.yy`
- `sprites/spr_montadora_rapida/spr_montadora_rapida.yy`
- `sprites/spr_esteira_expressa/spr_esteira_expressa.yy`
- `sprites/spr_reinforced_plank/spr_reinforced_plank.yy`
- `sprites/spr_briquette/spr_briquette.yy`
- `sprites/spr_steel/spr_steel.yy`
- `sprites/spr_alloy/spr_alloy.yy`
- `sprites/spr_resin/spr_resin.yy`
- `sprites/spr_insulation/spr_insulation.yy`
- `sprites/spr_frame/spr_frame.yy`
- `sprites/spr_pipe/spr_pipe.yy`
- `sprites/spr_coil/spr_coil.yy`
- `sprites/spr_battery_cell/spr_battery_cell.yy`
- `sprites/spr_actuator/spr_actuator.yy`
- `sprites/spr_controller/spr_controller.yy`
- `sprites/spr_compactadora/spr_compactadora.yy`
- `sprites/spr_metalurgia/spr_metalurgia.yy`
- `sprites/spr_extrusora/spr_extrusora.yy`
- `sprites/spr_caldeiraria/spr_caldeiraria.yy`
- `sprites/spr_eletrotecnica/spr_eletrotecnica.yy`
- `sprites/spr_automacao/spr_automacao.yy`
- `sprites/spr_esteira_rapida/spr_esteira_rapida.yy`
- `sprites/spr_estacao_manutencao/spr_estacao_manutencao.yy`
- `sprites/spr_copper_plate/spr_copper_plate.yy`
- `sprites/spr_copper_wire/spr_copper_wire.yy`
- `sprites/spr_deposito/spr_deposito.yy`
- `sprites/spr_divisor/spr_divisor.yy`
- `sprites/spr_esteira_direita/spr_esteira_direita.yy`
- `sprites/spr_esteira_esquerda/spr_esteira_esquerda.yy`
- `sprites/spr_esteira/spr_esteira.yy`
- `sprites/spr_extrator_mineral/spr_extrator_mineral.yy`
- `sprites/spr_fabrica/spr_fabrica.yy`
- `sprites/spr_fundicao/spr_fundicao.yy`
- `sprites/spr_health_bar/spr_health_bar.yy`
- `sprites/spr_health/spr_health.yy`
- `sprites/spr_inventory/spr_inventory.yy`
- `sprites/spr_iron_plate/spr_iron_plate.yy`
- `sprites/spr_iron_wire/spr_iron_wire.yy`
- `sprites/spr_jazida/spr_jazida.yy`
- `sprites/spr_log/spr_log.yy`
- `sprites/spr_mouse/spr_mouse.yy`
- `sprites/spr_oceano/spr_oceano.yy`
- `sprites/spr_ore_coal/spr_ore_coal.yy`
- `sprites/spr_ore_copper/spr_ore_copper.yy`
- `sprites/spr_ore_iron/spr_ore_iron.yy`
- `sprites/spr_plank/spr_plank.yy`
- `sprites/spr_player_running1/spr_player_running1.yy`
- `sprites/spr_player_running2/spr_player_running2.yy`
- `sprites/spr_player_running3/spr_player_running3.yy`
- `sprites/spr_player_running4/spr_player_running4.yy`
- `sprites/spr_player_running5/spr_player_running5.yy`
- `sprites/spr_player/spr_player.yy`
- `sprites/spr_prensa/spr_prensa.yy`
- `sprites/spr_rock/spr_rock.yy`
- `sprites/spr_select/spr_select.yy`
- `sprites/spr_sell_box/spr_sell_box.yy`
- `sprites/spr_serraria/spr_serraria.yy`
- `sprites/spr_replantadora/spr_replantadora.yy`
- `sprites/spr_stone/spr_stone.yy`
- `sprites/spr_tileset_natureza/spr_tileset_natureza.yy`
- `sprites/spr_triturador/spr_triturador.yy`
- `sprites/spr_unificador/spr_unificador.yy`
