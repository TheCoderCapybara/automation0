# Auditoria detalhada — paridade nativa cooperativa

Referências verificadas: `6c9f6c15333aa5928f4770d193716f5575e7a5cc` (versão de teste) e `3e2bebcb1c375797edfee0d539b11aa9f68b34b6` (reescrita). A branch nativa ainda não executa o Room1 em coop; apenas extrai captura/restauração de jogador e mundo e entrada de movimento. O motor Node continua ativo nas duas branches. Não confundir dados equivalentes com mecânica equivalente.

## Comparação automatizada de catálogos

Execute `node online/audit_native.cjs` a cada mudança. O resultado abaixo usa extração estática de declarações literais GML, não um parser completo nem um teste visual.

```json
{
  "structures": 51,
  "structuresMissing": [
    "estacao_manutencao",
    "sell_box"
  ],
  "manualRecipesMissing": [
    "estacao_manutencao",
    "sell_box"
  ],
  "constructionCostDifferences": [],
  "technologies": 33,
  "technologiesMissingFromCatalog": [],
  "technologiesNotSelectable": [
    "monkey_industry",
    "monkey_logistics",
    "monkey_mastery"
  ],
  "bonusesMissing": [
    "bulk_transfer",
    "crop_rotation",
    "demand_routes",
    "spec_maintenance",
    "worker_repair",
    "worker_roles"
  ]
}
```

## Checklist de mecânicas e critérios de aceitação

P0 = bloqueia uso do Room1 compartilhado; P1 = altera gameplay; P2 = interface, sensação ou qualidade. Nenhum item parcial é considerado equivalente até teste comparativo de 1, 2, 3 e 4 jogadores. As diferenças de escala são aceitáveis somente onde planejadas (área, recursos, impostos, participantes, voto, estado pessoal).

| Prioridade | Sistema | Original / referência GML | Situação online e trabalho faltante | Aceitação |
|---|---|---|---|---|
| P0 | Motor único | Room1, objetos filhos e eventos | obj_menu simula interface e Node reimplementa regras; reescrita ainda não conectada | Entrar no Room1, executar os mesmos eventos uma vez, sem duplicação de máquinas |
| P0 | Identidade das instâncias | IDs GameMaker locais | IDs de rede independentes do save; restaurar recria objetos | IDs persistentes para entidades, relações, drops, remoção, delta e reconexão |
| P0 | Jogadores | obj_player, obj_camera, obj_mouse | movimento a 10 Hz, aceleração e máscaras distintas; referências ao primeiro jogador | Cada ator recebe sua entrada e percorre a mesma trajetória com colisão original |
| P0 | Inventário | 80 slots, 50 por pilha; held, held_from | quantidades por tipo até 100 | Pilhas, troca, metade, distribuição, arraste, duplo clique, retorno, excedente; isolamento por conta |
| P0 | Índice espacial | port_index, belt_index, build_index no GUI | pertence à interface de um jogador; Node usa posição em 64 px | Índice único de mundo; footprint original de 32 px, sem sobreposição |
| P0 | Simulação e relógio | Begin/Step/End, frames e pausa | ticks de 100ms, ordem aproximada, limite de catch-up | Uma simulação autoritativa, sem trabalho duplicado, congelamento nas escolhas, reconexão consistente |
| P1 | Construção | start_placing, place_building, replacement_valid | posicionamento imediato, células uniformes e sem fase de obra | Ghost, rotação, arraste de esteiras, área real, tempo de obra, upgrades por substituição e preservação dos estoques |
| P1 | Arquipélago | land_generate, land_rebuild, land_sync_spawners | portado com diferenças na inicialização/ordem aleatória e desbloqueios de carreira | Mesma seed e perfil dão mapa equivalente antes da escala |
| P1 | Ilhas | land_can_buy, profile_island_unlocked | adjacência e moeda; ausência de pré-requisitos de conquistas e conectividade completa | Bloqueios, compra, mapa, preço, conectividade e spawners originais |
| P1 | Pontes | bridge_valid, obj_chao_jangada | tiles e rede simplificados; sem eventos de carga/expedição | Mesma validação, sprite, travessia, instalação e interação com automação |
| P1 | Recursos | obj_spawner, obj_jazida, wild_*, Destroy | HP/estoque portados, RNG, pesos, regras de spawn e drop diferentes | Mesma composição por bioma, tempo, densidade, reservas, dano e loot |
| P1 | Coleta | obj_mouse, obj_parent_breakable, drop Step | entrega direta, cooldown de 667ms, alvos por distância | Mesma seleção por tile, barra, ataque, loot, movimento de drops e atração |
| P1 | Drops | scr_drop_item, scr_refund_item | agregados por posição; coleta em raio; sem física, esteira antes do jogador ou limites por slot | Queda, atração, disputa determinística, armazenamento e transporte originais |
| P1 | Fabricação | scr_craft_plan, craft/get_max_craft/update_craft_queue/cancel_craft_job | dependências e reserva presentes; 20 lotes, 20 pedidos, limites e categorias divergentes | Mesmos tempos, receitas, seleção de dependências, Shift para máximo, cancelamento e excedentes |
| P1 | Máquinas | input_slots, output_slots, fuel_slot, recipe_mode | agregados por tipo, inserir/retirar tudo, receitas simplificadas | Slots, limites, filtros, seleção, bloqueio de saída, progresso e consumo iguais |
| P1 | Esteiras | get_port, route_angle, choose_route, finish_transfer | 64 px, um item por célula, movimento discretizado | Portas de 32 px, velocidade contínua, curvas, divisores/unificadores, transferências por lote |
| P1 | Depósitos | supply_allowed, get_supply_slots, demand_priority | inserir/retirar, sem exportação e reserva completas | Filtros, estoque reservado, entrega, prioridade e automação |
| P1 | Caixa de venda | obj_sell_box, sell_held, deposit_box | uma caixa fixa; receita e caixas adicionais ausentes | Construir outras caixas e vender por slot ou esteira com mesmos preços |
| P1 | Energia | rebuild_power_network, request_power, charge_batteries, provide_power | rede aproximada, 96 px, capacidade e prioridades simplificadas | Consumo e distribuição original, prioridade, solar, acumuladores, módulos, sem energia fictícia |
| P1 | Combustível | get_fuel_duration, is_fuel, burn_fuel | seleção e créditos agregados | Combustível escolhido, tempos, eficiência, bloqueios e restituição iguais |
| P1 | Extração | prospect_deposit, find_deposit | jazida finita, sem prospecção | Prospecção, custos, reserva, seleção e bloqueio equivalentes |
| P1 | Replantadora | find_planted_tree, REPLANT_SECONDS | 400 ticks, uma árvore; diferenças de seleção e bônus/visual | 40s base, barra, árvore protege máquina, corte e novo ciclo |
| P1 | Plantações | rotation_mode, recipe_batch_qty, last_crop | receitas básicas, sem alternância e bônus de culturas | Modo de plantio, sementes, rendimentos e rotação originais |
| P1 | Curral | food_work, pen rules | alimento, animal e produção básica; slots e condições diferentes | Espécie, alimento, duração, rendimento e capacidade originais |
| P1 | Macacos | worker_role/target/deliver/restock/service, food_work | coleta básica, sem transporte, abastecimento, funções, manutenção, maestria | Papéis 0/1/2, logística, ferramentas, 3→5 trabalhadores, entregas e consumo original |
| P1 | Manutenção | estacao_manutencao, repair_kit, H | estação ausente, reparo manual e desgaste ausentes | Kits +25 HP, estação 2s, alcance 112, energia, seleção de alvo, especialização |
| P1 | Demolição | hp, módulos, receita, conteúdos | 5 golpes e refund presentes; custo legado/ponte/slots e física incompletos | Ingredientes integrais, conteúdo, combustível não consumido, módulos, excedente, remoção em todos clientes |
| P1 | Módulos | module_cap, module_best_available, module_panel_click | níveis básicos; diferenças de slots, seleção e UX | Uma melhoria por slot permitido, 25–100%, requisitos, capacidade, remoção segura |
| P1 | Tecnologias | scr_tech_catalog, tech_ready, tech_pick | catálogo presente, seleção omite tecnologias de macacos | Todas disponíveis quando requisitos reais forem atendidos, sem tecnologias sem efeito |
| P1 | Melhorias diárias | roll_upgrades, choose_upgrade, reroll_price | voto e cartas parcialmente portados, sem reroll e recompensas de carreira | Mesma lista, pesos, caps e condições, custo de reroll, voto coordenado |
| P1 | Economia | get_item_price, sell_item, get_tax | preços e imposto portados; contabilidade por família parcial | Mesmo saldo por sequência, crédito fracionário, modos e escalonamento planejado |
| P1 | Produção e metas | record_production, progression_hint, milestones | data_core marca objetivo; contagem de produção incompleta | Histórico de produção e eventos, metas, sugestões, todos finais de expedição |
| P1 | Conquistas | achievement_snapshot/challenge/check_progress, profile_* | estatísticas apenas; conquistas online não integradas | Mesmas condições e desbloqueios com registros por conta, sem confiar em cliente editável |
| P1 | Saves | save_game/apply, profile_* | modelo de estado Node diferente; sem conversão de mundos antigos | Versão e migração explícitas, mundo + estado pessoal, preservar fila, progresso, drops, módulos, perfil e decisões |
| P2 | Hotbar | hotbar_select/assign, wheel, highlight | highlight e rotação por roda recentes; associações e estado pessoal simplificados | Começa no 1; 1–0; roda circular; destaque vazio; sem zoom; sem botões extras |
| P2 | UI crafting | layout, craft_group_rows, get_craft_rows | grade plana sem famílias/estados de disponibilidade completos | Mesma organização, tooltips, barra clicável, fila e mensagens |
| P2 | UI máquinas | obj_draw_GUI Draw/Step | texto agregado e botões; faltam slots e painéis contextuais | Mesma abertura por clique, energia, receitas, módulo, indicadores e transferências |
| P2 | UI mundo | camera, Draw_0/64, sprites | zoom fixo recente, interpolação aproximada, camada paralela | Mesma escala, resolução, profundidade, máscaras, animação de trabalho e sprites |
| P2 | UI economia | obj_game Draw_64, milestones, toast | HUD adaptado, faltam metas, notificações, feedback | Layout e feedback visual iguais, exceto indicadores de outros jogadores |
| P2 | Menus online | obj_menu, server, discovery | login, host, senha, amigos, lista, reconexão presentes; deploy e testes reais pendentes | Usuário não usa terminal/DNS; lista atualiza, conta salva, senha e amigos funcionam |
| P2 | Estatísticas | profile_record_stats, /stats | registros separados presentes; falta validação de percurso real e migração | Dias, recordes e saldo persistem; sem misturar local e online |
| P0 | Segurança da autoridade | server.cjs, autenticação, transações | motor Node é autoritativo; mover simulação para anfitrião cliente exige nova confiança e proteção de resultados | Não aceitar alterações arbitrárias de inventário/saldo, preservar autorização e consistência; não publicar sem teste |

## Ordem de implementação nativa

1. IDs estáveis, isolamento de jogador/UI/entrada, índice de mundo único, save versionado e adaptador de eventos. Não duplicar receitas em JavaScript.
2. Sessão de Room1 autoritativa, renderização por cliente, replicação de spawn/despawn, movimento, ações e correção de estado. Portar semântica de pausa, inventário e construção primeiro.
3. Reutilizar os eventos de máquinas, energia, logística, biologia e progresso, depois UI, conquistas e estatísticas. Desativar o simulador antigo apenas após migração e validação de mundos.
4. Testes de equivalência: seed controlada, comandos gravados, comparação de estado normalizado e tempos; testes concorrentes de 2/3/4 jogadores, desconexão e reinício. Comparação visual de cada painel em resoluções diferentes.

## Correção aplicada nesta auditoria

A fila online agora usa a mesma semântica de restituição do GML: produtos e insumos excedentes são depositados no mundo ao concluir/cancelar, em vez de bloquear todos os pedidos seguintes. Usa o mecanismo de drops já existente. A capacidade por tipo continua sendo limitação do motor legado. Teste `node online/test_craft_overflow.cjs`.

Compilação GameMaker, SQLite/Railway e execução real multi-cliente não foram realizadas nesta auditoria. O relatório é uma revisão estática de fontes centrais e catálogos, não inspeção dinâmica de todos os eventos e sprites.
