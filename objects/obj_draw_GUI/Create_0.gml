port_index = {};
belt_index = {};
build_index = {};
// Inventário
depth = -10000;          // O ghost da construção (Draw) aparece na frente de tudo no mundo (que usa depth = -y)
show_inventory = false;  // Visibilidade do inventário
slot_size = 32;          // Cada slot tem 32x32 pixels
inventory_cols = 10;
inventory_rows = 8;
pack_size = ITEM_STACK_LIMIT;          // Máximo de itens por slot

// Slots em ordem de leitura (esquerda para direita, cima para baixo).
// undefined = vazio; ocupado = { type: "log", qty: 3 }
inventory = array_create(inventory_cols * inventory_rows, undefined);

// Barra de referências: não contém nem reserva itens.
hotbar = array_create(10, "");
hotbar_x = 0;
hotbar_y = 0;
hotbar_slot = 36;
hotbar_hit = function(_mx,_my) {
    if (_my < hotbar_y || _my >= hotbar_y+hotbar_slot || _mx < hotbar_x || _mx >= hotbar_x+10*hotbar_slot) return -1;
    return floor((_mx-hotbar_x)/hotbar_slot);
};
hotbar_select = function(_index) {
    if (_index<0 || _index>=array_length(hotbar)) return;
    var kind = hotbar[_index];
    if (kind=="upgrade_wrench" && count_item(kind)>0 && scr_craft_available(kind)) {
        if (module_tool_equipped) module_tool_equipped=false;
        else equip_upgrade_tool();
        return;
    }
    module_tool_equipped=false;
    if (kind != "" && count_item(kind)>0 && variable_struct_exists(building_objects,kind)) start_placing(kind);
};


// Fixar uma referência não move estoque; a seleção abre imediatamente a construção.
hotbar_assign = function(_index,_kind) {
    if (_index<0 || _index>=array_length(hotbar) || (!variable_struct_exists(building_objects,_kind) && _kind!="upgrade_wrench")) return false;
    hotbar[_index] = _kind;
    return_held();
    left_pick = false;
    if (_kind=="upgrade_wrench") equip_upgrade_tool();
    else hotbar_select(_index);
    return true;
};

// Sprite exibido para cada tipo de item
item_sprites = {};
item_sprites[$ "log"] = spr_log;
item_sprites[$ "stone"] = spr_stone;

// Nome de cada tipo de item (usado no menu de crafting)
item_names = {};
item_names[$ "log"] = "Tronco";
item_names[$ "stone"] = "Pedra";
item_names[$ "repair_kit"] = "Kit de reparo";
item_sprites[$ "repair_kit"] = spr_repair_kit;
item_names[$ "plank"] = "Tábua";
item_sprites[$ "plank"] = spr_plank;
item_names[$ "component"] = "Componente industrial";
item_sprites[$ "component"] = spr_component;
item_names[$ "copper_wire"] = "Fio de cobre";
item_sprites[$ "copper_wire"] = spr_copper_wire;
item_names[$ "iron_plate"] = "Chapa de ferro";
item_sprites[$ "iron_plate"] = spr_iron_plate;
item_names[$ "copper_plate"] = "Chapa de cobre";
item_sprites[$ "copper_plate"] = spr_copper_plate;
item_names[$ "iron_wire"] = "Fio de ferro";
item_sprites[$ "iron_wire"] = spr_iron_wire;
item_names[$ "block_iron"] = "Bloco de pedra";
item_sprites[$ "block_iron"] = spr_block_iron;
item_names[$ "ore_iron"] = "Minério de ferro";
item_sprites[$ "ore_iron"] = spr_ore_iron;
item_names[$ "bar_iron"] = "Barra de ferro";
item_sprites[$ "bar_iron"] = spr_bar_iron;
item_names[$ "block_copper"] = "Bloco de pedra";
item_sprites[$ "block_copper"] = spr_block_copper;
item_names[$ "ore_copper"] = "Minério de cobre";
item_sprites[$ "ore_copper"] = spr_ore_copper;
item_names[$ "bar_copper"] = "Barra de cobre";
item_sprites[$ "bar_copper"] = spr_bar_copper;
item_names[$ "block_coal"] = "Bloco de pedra";
item_sprites[$ "block_coal"] = spr_block_coal;
item_names[$ "ore_coal"] = "Carvão";
item_sprites[$ "ore_coal"] = spr_ore_coal;
industrial_target = noone;
module_target = noone;
module_tool_equipped = false;
placing_angle = 0;

// Construções: itens do inventário que, ao clicados, abrem o posicionamento no mapa.
// Tipo do item -> objeto (filho de obj_parent_construcao) que é colocado. Ex.: building_objects[$ "replantadora"] = obj_replantadora;
// O ícone da construção no inventário e no crafting vem de item_sprites, como os outros itens
building_objects = {};
placing_type = "";       // Tipo da construção sendo posicionada ("" = não está posicionando)
placing_wait_release = false; // Ignora o clique que selecionou a construção no inventário
placement_attack_blocked = false; // Bloqueia golpes até soltar o clique de construção.
land_mode = false;
settings_buffer = undefined; // Copia configuração, nunca materiais, módulos ou progresso.
placing_x = 0;           // Centro do tile sob o mouse
placing_y = 0;
placing_valid = false;   // true se dá para construir nesse tile
placing_replace = noone;
placing_display_angle = 0;
placing_tile = 32;       // Tamanho de uma célula de construção (independente do terreno)
building_sizes = {};     // Tipo -> { w, h }, em células. Sem configuração, ocupa 1x1
placing_w = 1;
placing_h = 1;

// Componentes avançados
item_sprites[$ "charcoal"] = spr_charcoal;
item_names[$ "charcoal"] = "Carvão vegetal";
item_sprites[$ "motor"] = spr_motor;
item_names[$ "motor"] = "Motor";
item_sprites[$ "circuit"] = spr_circuit;
item_names[$ "circuit"] = "Circuito";

// Tecnologia computacional
item_sprites[$ "processor"] = spr_processor;
item_names[$ "processor"] = "Processador";
item_sprites[$ "server"] = spr_server;
item_names[$ "server"] = "Servidor";
item_sprites[$ "supercomputer"] = spr_supercomputer;
item_names[$ "supercomputer"] = "Supercomputador";

item_sprites[$ "ceramic"] = spr_ceramic;
item_names[$ "ceramic"] = "Cerâmica";
item_sprites[$ "glass"] = spr_glass;
item_names[$ "glass"] = "Vidro";
item_sprites[$ "gear"] = spr_gear;
item_names[$ "gear"] = "Engrenagem";
item_sprites[$ "bearing"] = spr_bearing;
item_names[$ "bearing"] = "Rolamento";
item_sprites[$ "optical_fiber"] = spr_optical_fiber;
item_names[$ "optical_fiber"] = "Fibra óptica";
item_sprites[$ "sensor"] = spr_sensor;
item_names[$ "sensor"] = "Sensor óptico";
item_sprites[$ "memory"] = spr_memory;
item_names[$ "memory"] = "Módulo de memória";
item_sprites[$ "data_core"] = spr_data_core;
item_names[$ "data_core"] = "Núcleo de dados";

// Energia renovável
item_sprites[$ "painel_solar"] = spr_painel_solar;
item_names[$ "painel_solar"] = "Painel solar";
building_objects[$ "painel_solar"] = obj_painel_solar;
building_sizes[$ "painel_solar"] = { w: 2, h: 2 };
item_sprites[$ "acumulador"] = spr_acumulador;
item_names[$ "acumulador"] = "Acumulador";
building_objects[$ "acumulador"] = obj_acumulador;
building_sizes[$ "acumulador"] = { w: 2, h: 2 };

// Construções iniciais
item_sprites[$ "forno_ceramico"] = spr_forno_ceramico;
item_names[$ "forno_ceramico"] = "Forno cerâmico";
building_objects[$ "forno_ceramico"] = obj_forno_ceramico;
building_sizes[$ "forno_ceramico"] = { w: 2, h: 2 };
item_sprites[$ "usinadora"] = spr_usinadora;
item_names[$ "usinadora"] = "Usinadora";
building_objects[$ "usinadora"] = obj_usinadora;
building_sizes[$ "usinadora"] = { w: 2, h: 2 };
item_sprites[$ "fotolitografia"] = spr_fotolitografia;
item_names[$ "fotolitografia"] = "Fotolitografia";
building_objects[$ "fotolitografia"] = obj_fotolitografia;
building_sizes[$ "fotolitografia"] = { w: 2, h: 2 };
item_sprites[$ "centro_dados"] = spr_centro_dados;
item_names[$ "centro_dados"] = "Centro de dados";
building_objects[$ "centro_dados"] = obj_centro_dados;
building_sizes[$ "centro_dados"] = { w: 2, h: 2 };
item_sprites[$ "laboratorio"] = spr_laboratorio;
item_names[$ "laboratorio"] = "Laboratório";
building_objects[$ "laboratorio"] = obj_laboratorio;
building_sizes[$ "laboratorio"] = { w: 2, h: 2 };
item_sprites[$ "integrador"] = spr_integrador;
item_names[$ "integrador"] = "Integrador";
building_objects[$ "integrador"] = obj_integrador;
building_sizes[$ "integrador"] = { w: 2, h: 2 };
item_sprites[$ "gerador"] = spr_gerador;
item_names[$ "gerador"] = "Gerador";
building_objects[$ "gerador"] = obj_gerador;
building_sizes[$ "gerador"] = { w: 2, h: 2 };
item_sprites[$ "poste"] = spr_poste;
item_names[$ "poste"] = "Poste elétrico";
building_objects[$ "poste"] = obj_poste;
building_sizes[$ "poste"] = { w: 1, h: 1 };
item_sprites[$ "carvoaria"] = spr_carvoaria;
item_names[$ "carvoaria"] = "Carvoaria";
building_objects[$ "carvoaria"] = obj_carvoaria;
building_sizes[$ "carvoaria"] = { w: 2, h: 2 };
item_sprites[$ "colhedora"] = spr_colhedora;
item_names[$ "colhedora"] = "Colhedora";
building_objects[$ "colhedora"] = obj_colhedora;
building_sizes[$ "colhedora"] = { w: 2, h: 2 };
item_sprites[$ "pedreira"] = spr_pedreira;
item_names[$ "pedreira"] = "Pedreira";
building_objects[$ "pedreira"] = obj_pedreira;
building_sizes[$ "pedreira"] = { w: 2, h: 2 };
item_sprites[$ "montadora"] = spr_montadora;
item_names[$ "montadora"] = "Montadora";
building_objects[$ "montadora"] = obj_montadora;
building_sizes[$ "montadora"] = { w: 2, h: 2 };
item_sprites[$ "replantadora"] = spr_replantadora;
item_names[$ "replantadora"] = "Replantadora";
building_objects[$ "replantadora"] = obj_replantadora;
building_sizes[$ "replantadora"] = { w: 2, h: 2 };
item_sprites[$ "sell_box"] = spr_sell_box;
item_names[$ "sell_box"] = "Caixa de venda";
building_objects[$ "sell_box"] = obj_sell_box;
building_sizes[$ "sell_box"] = { w: 2, h: 2 };
item_sprites[$ "deposito"] = spr_deposito;
item_names[$ "deposito"] = "Depósito";
building_objects[$ "deposito"] = obj_deposito;
building_sizes[$ "deposito"] = { w: 1, h: 1 };
item_sprites[$ "serraria"] = spr_serraria;
item_names[$ "serraria"] = "Serraria";
building_objects[$ "serraria"] = obj_serraria;
building_sizes[$ "serraria"] = { w: 2, h: 2 };
item_sprites[$ "esteira"] = spr_esteira;
item_names[$ "esteira"] = "Esteira";
building_objects[$ "esteira"] = obj_esteira;
building_sizes[$ "esteira"] = { w: 1, h: 1 };


item_sprites[$ "esteira_direita"] = spr_esteira_direita;
item_names[$ "esteira_direita"] = "Esteira à direita";
building_objects[$ "esteira_direita"] = obj_esteira_direita;
building_sizes[$ "esteira_direita"] = { w: 1, h: 1 };

item_sprites[$ "esteira_esquerda"] = spr_esteira_esquerda;
item_names[$ "esteira_esquerda"] = "Esteira à esquerda";
building_objects[$ "esteira_esquerda"] = obj_esteira_esquerda;
building_sizes[$ "esteira_esquerda"] = { w: 1, h: 1 };

item_sprites[$ "divisor"] = spr_divisor;
item_names[$ "divisor"] = "Divisor";
building_objects[$ "divisor"] = obj_divisor;
building_sizes[$ "divisor"] = { w: 1, h: 1 };

item_sprites[$ "unificador"] = spr_unificador;
item_names[$ "unificador"] = "Unificador";
building_objects[$ "unificador"] = obj_unificador;
building_sizes[$ "unificador"] = { w: 1, h: 1 };

item_sprites[$ "extrator_mineral"] = spr_extrator_mineral;
item_names[$ "extrator_mineral"] = "Extrator mineral";
building_objects[$ "extrator_mineral"] = obj_extrator_mineral;
building_sizes[$ "extrator_mineral"] = { w: 2, h: 2 };

item_sprites[$ "triturador"] = spr_triturador;
item_names[$ "triturador"] = "Triturador";
building_objects[$ "triturador"] = obj_triturador;
building_sizes[$ "triturador"] = { w: 2, h: 2 };

item_sprites[$ "fundicao"] = spr_fundicao;
item_names[$ "fundicao"] = "Fundição";
building_objects[$ "fundicao"] = obj_fundicao;
building_sizes[$ "fundicao"] = { w: 2, h: 2 };

item_sprites[$ "prensa"] = spr_prensa;
item_names[$ "prensa"] = "Prensa";
building_objects[$ "prensa"] = obj_prensa;
building_sizes[$ "prensa"] = { w: 2, h: 2 };

item_sprites[$ "fabrica"] = spr_fabrica;
item_names[$ "fabrica"] = "Fábrica";
building_objects[$ "fabrica"] = obj_fabrica;
building_sizes[$ "fabrica"] = { w: 2, h: 2 };
item_names[$ "bridge"] = "Ponte de madeira";
item_sprites[$ "bridge"] = spr_chao_jangada;
building_objects[$ "bridge"] = obj_chao_jangada;
building_sizes[$ "bridge"] = {w:2,h:2};

// Crafting: ocupa a parte vazia à direita da grade de slots, dentro do painel do inventário
// Todas as receitas estão liberadas. Formato: { result: "tipo", name: "Nome", description: "Texto",
//   category: "tools", result_qty: 1, cost: [ { type: "log", qty: 5 } ] }. Receitas iniciais
item_names[$ "reinforced_plank"] = "Tábua reforçada";
item_sprites[$ "reinforced_plank"] = spr_reinforced_plank;
item_names[$ "briquette"] = "Briquete";
item_sprites[$ "briquette"] = spr_briquette;
item_names[$ "steel"] = "Aço";
item_sprites[$ "steel"] = spr_steel;
item_names[$ "alloy"] = "Liga metálica";
item_sprites[$ "alloy"] = spr_alloy;
item_names[$ "resin"] = "Resina industrial";
item_sprites[$ "resin"] = spr_resin;
item_names[$ "insulation"] = "Isolante";
item_sprites[$ "insulation"] = spr_insulation;
item_names[$ "frame"] = "Chassi";
item_sprites[$ "frame"] = spr_frame;
item_names[$ "pipe"] = "Tubo metálico";
item_sprites[$ "pipe"] = spr_pipe;
item_names[$ "coil"] = "Bobina";
item_sprites[$ "coil"] = spr_coil;
item_names[$ "battery_cell"] = "Célula de energia";
item_sprites[$ "battery_cell"] = spr_battery_cell;
item_names[$ "actuator"] = "Atuador";
item_sprites[$ "actuator"] = spr_actuator;
item_names[$ "controller"] = "Controlador";
item_sprites[$ "controller"] = spr_controller;
item_names[$ "compactadora"] = "Compactadora";
item_sprites[$ "compactadora"] = spr_compactadora;
building_objects[$ "compactadora"] = obj_compactadora;
building_sizes[$ "compactadora"] = {w:2,h:2};
item_names[$ "metalurgia"] = "Metalúrgica";
item_sprites[$ "metalurgia"] = spr_metalurgia;
building_objects[$ "metalurgia"] = obj_metalurgia;
building_sizes[$ "metalurgia"] = {w:2,h:2};
item_names[$ "extrusora"] = "Extrusora";
item_sprites[$ "extrusora"] = spr_extrusora;
building_objects[$ "extrusora"] = obj_extrusora;
building_sizes[$ "extrusora"] = {w:2,h:2};
item_names[$ "caldeiraria"] = "Caldeiraria";
item_sprites[$ "caldeiraria"] = spr_caldeiraria;
building_objects[$ "caldeiraria"] = obj_caldeiraria;
building_sizes[$ "caldeiraria"] = {w:2,h:2};
item_names[$ "eletrotecnica"] = "Oficina elétrica";
item_sprites[$ "eletrotecnica"] = spr_eletrotecnica;
building_objects[$ "eletrotecnica"] = obj_eletrotecnica;
building_sizes[$ "eletrotecnica"] = {w:2,h:2};
item_names[$ "automacao"] = "Montadora de precisão";
item_sprites[$ "automacao"] = spr_automacao;
building_objects[$ "automacao"] = obj_automacao;
building_sizes[$ "automacao"] = {w:2,h:2};
item_names[$ "esteira_rapida"] = "Esteira rápida";
item_sprites[$ "esteira_rapida"] = spr_esteira_rapida;
building_objects[$ "esteira_rapida"] = obj_esteira_rapida;
building_sizes[$ "esteira_rapida"] = {w:1,h:1};
item_names[$ "estacao_manutencao"] = "Estação de manutenção";
item_sprites[$ "estacao_manutencao"] = spr_estacao_manutencao;
building_objects[$ "estacao_manutencao"] = obj_estacao_manutencao;
building_sizes[$ "estacao_manutencao"] = {w:2,h:2};
item_names[$ "plastic"] = "Plástico";
item_sprites[$ "plastic"] = spr_plastic;
item_names[$ "rubber"] = "Borracha";
item_sprites[$ "rubber"] = spr_rubber;
item_names[$ "electrolyte"] = "Composto eletrolítico";
item_sprites[$ "electrolyte"] = spr_electrolyte;
item_names[$ "insulated_wire"] = "Cabo isolado";
item_sprites[$ "insulated_wire"] = spr_insulated_wire;
item_names[$ "advanced_circuit"] = "Circuito avançado";
item_sprites[$ "advanced_circuit"] = spr_advanced_circuit;
item_names[$ "electric_motor"] = "Motor elétrico";
item_sprites[$ "electric_motor"] = spr_electric_motor;
item_names[$ "upgrade_wrench"] = "Chave de melhoria";
item_names[$ "capacity_module_2"] = "Módulo de capacidade II";
item_sprites[$ "capacity_module_2"] = spr_capacity_module_2;
item_names[$ "capacity_module_3"] = "Módulo de capacidade III";
item_sprites[$ "capacity_module_3"] = spr_capacity_module_3;
item_names[$ "capacity_module_4"] = "Módulo de capacidade IV";
item_sprites[$ "capacity_module_4"] = spr_capacity_module_4;
item_names[$ "speed_module_2"] = "Módulo de velocidade II";
item_sprites[$ "speed_module_2"] = spr_speed_module_2;
item_names[$ "speed_module_3"] = "Módulo de velocidade III";
item_sprites[$ "speed_module_3"] = spr_speed_module_3;
item_names[$ "speed_module_4"] = "Módulo de velocidade IV";
item_sprites[$ "speed_module_4"] = spr_speed_module_4;
item_names[$ "efficiency_module_2"] = "Módulo de eficiência II";
item_sprites[$ "efficiency_module_2"] = spr_efficiency_module_2;
item_names[$ "efficiency_module_3"] = "Módulo de eficiência III";
item_sprites[$ "efficiency_module_3"] = spr_efficiency_module_3;
item_names[$ "efficiency_module_4"] = "Módulo de eficiência IV";
item_sprites[$ "efficiency_module_4"] = spr_efficiency_module_4;
item_sprites[$ "upgrade_wrench"] = spr_upgrade_wrench;
item_names[$ "capacity_module"] = "Módulo de capacidade I";
item_sprites[$ "capacity_module"] = spr_capacity_module;
item_names[$ "speed_module"] = "Módulo de velocidade I";
item_sprites[$ "speed_module"] = spr_speed_module;
item_names[$ "efficiency_module"] = "Módulo de eficiência I";
item_sprites[$ "efficiency_module"] = spr_efficiency_module;
item_names[$ "light_structure"] = "Estrutura leve";
item_sprites[$ "light_structure"] = spr_light_structure;
item_names[$ "heat_sink"] = "Dissipador";
item_sprites[$ "heat_sink"] = spr_heat_sink;
item_names[$ "processing_unit"] = "Unidade de processamento";
item_sprites[$ "processing_unit"] = spr_processing_unit;
item_names[$ "logic_board"] = "Placa lógica";
item_sprites[$ "logic_board"] = spr_logic_board;
item_names[$ "quimica"] = "Indústria química";
item_sprites[$ "quimica"] = spr_quimica;
building_objects[$ "quimica"] = obj_quimica;
building_sizes[$ "quimica"] = {w:2,h:2};
item_names[$ "eletrolise"] = "Oficina de cabos";
item_sprites[$ "eletrolise"] = spr_eletrolise;
building_objects[$ "eletrolise"] = obj_eletrolise;
building_sizes[$ "eletrolise"] = {w:2,h:2};
item_names[$ "montadora_avancada"] = "Montadora avançada";
item_sprites[$ "montadora_avancada"] = spr_montadora_avancada;
building_objects[$ "montadora_avancada"] = obj_montadora_avancada;
building_sizes[$ "montadora_avancada"] = {w:2,h:2};
item_names[$ "fabrica_modulos"] = "Fábrica de módulos";
item_sprites[$ "fabrica_modulos"] = spr_fabrica_modulos;
building_objects[$ "fabrica_modulos"] = obj_fabrica_modulos;
building_sizes[$ "fabrica_modulos"] = {w:2,h:2};
item_names[$ "estruturas_leves"] = "Prensa de estruturas leves";
item_sprites[$ "estruturas_leves"] = spr_estruturas_leves;
building_objects[$ "estruturas_leves"] = obj_estruturas_leves;
building_sizes[$ "estruturas_leves"] = {w:2,h:2};
item_names[$ "laboratorio_avancado"] = "Laboratório avançado";
item_sprites[$ "laboratorio_avancado"] = spr_laboratorio_avancado;
building_objects[$ "laboratorio_avancado"] = obj_laboratorio_avancado;
building_sizes[$ "laboratorio_avancado"] = {w:2,h:2};
item_names[$ "montadora_rapida"] = "Montadora de alto rendimento";
item_sprites[$ "montadora_rapida"] = spr_montadora_rapida;
building_objects[$ "montadora_rapida"] = obj_montadora_rapida;
building_sizes[$ "montadora_rapida"] = {w:2,h:2};
item_names[$ "esteira_expressa"] = "Esteira expressa";
item_sprites[$ "esteira_expressa"] = spr_esteira_expressa;
building_objects[$ "esteira_expressa"] = obj_esteira_expressa;
building_sizes[$ "esteira_expressa"] = {w:1,h:1};
item_names[$ "forno_eletrico"] = "Forno elétrico";
item_sprites[$ "forno_eletrico"] = spr_forno_eletrico;
building_objects[$ "forno_eletrico"] = obj_forno_eletrico;
building_sizes[$ "forno_eletrico"] = {w:2,h:2};
item_names[$ "prensa_industrial"] = "Prensa industrial";
item_sprites[$ "prensa_industrial"] = spr_prensa_industrial;
building_objects[$ "prensa_industrial"] = obj_prensa_industrial;
building_sizes[$ "prensa_industrial"] = {w:2,h:2};
item_names[$ "montadora_logistica"] = "Montadora logística";
item_sprites[$ "montadora_logistica"] = spr_montadora_logistica;
building_objects[$ "montadora_logistica"] = obj_montadora_logistica;
building_sizes[$ "montadora_logistica"] = {w:2,h:2};
item_names[$ "reinforced_gear"] = "Engrenagem reforçada";
item_sprites[$ "reinforced_gear"] = spr_reinforced_gear;
item_names[$ "busbar"] = "Barramento industrial";
item_sprites[$ "busbar"] = spr_busbar;
item_names[$ "cow"] = "Vaca";
item_sprites[$ "cow"] = spr_cow;
item_names[$ "chicken"] = "Galinha";
item_sprites[$ "chicken"] = spr_chicken;
item_names[$ "pig"] = "Porco";
item_sprites[$ "pig"] = spr_pig;
item_names[$ "monkey"] = "Macaco";
item_sprites[$ "monkey"] = spr_monkey;
item_names[$ "banana"] = "Banana";
item_sprites[$ "banana"] = spr_banana;
item_names[$ "carrot"] = "Cenoura";
item_sprites[$ "carrot"] = spr_carrot;
item_names[$ "wheat"] = "Trigo";
item_sprites[$ "wheat"] = spr_wheat;
item_names[$ "cotton"] = "Algodão";
item_sprites[$ "cotton"] = spr_cotton;
item_names[$ "meat"] = "Carne";
item_sprites[$ "meat"] = spr_meat;
item_names[$ "leather"] = "Couro";
item_sprites[$ "leather"] = spr_leather;
item_names[$ "feather"] = "Pena";
item_sprites[$ "feather"] = spr_feather;
item_names[$ "egg"] = "Ovo";
item_sprites[$ "egg"] = spr_egg;
item_names[$ "milk"] = "Leite";
item_sprites[$ "milk"] = spr_milk;
item_names[$ "animal_feed"] = "Ração";
item_sprites[$ "animal_feed"] = spr_animal_feed;
item_names[$ "meal"] = "Refeição";
item_sprites[$ "meal"] = spr_meal;
item_names[$ "bread"] = "Pão";
item_sprites[$ "bread"] = spr_bread;
item_names[$ "cheese"] = "Queijo";
item_sprites[$ "cheese"] = spr_cheese;
item_names[$ "fabric"] = "Tecido";
item_sprites[$ "fabric"] = spr_fabric;
item_names[$ "clothing"] = "Roupa";
item_sprites[$ "clothing"] = spr_clothing;
item_names[$ "rope"] = "Corda";
item_sprites[$ "rope"] = spr_rope;
item_names[$ "monkey_tool"] = "Ferramenta de coleta";
item_sprites[$ "monkey_tool"] = spr_monkey_tool;
item_names[$ "cabana_extracao"] = "Cabana de extração";
item_sprites[$ "cabana_extracao"] = spr_cabana_extracao;
building_objects[$ "cabana_extracao"] = obj_cabana_extracao;
building_sizes[$ "cabana_extracao"] = {w:2,h:2};
item_names[$ "plantacao"] = "Plantação";
item_sprites[$ "plantacao"] = spr_plantacao;
building_objects[$ "plantacao"] = obj_plantacao;
building_sizes[$ "plantacao"] = {w:2,h:2};
item_names[$ "curral"] = "Curral";
item_sprites[$ "curral"] = spr_curral;
building_objects[$ "curral"] = obj_curral;
building_sizes[$ "curral"] = {w:2,h:2};
item_names[$ "cozinha"] = "Cozinha";
item_sprites[$ "cozinha"] = spr_cozinha;
building_objects[$ "cozinha"] = obj_cozinha;
building_sizes[$ "cozinha"] = {w:2,h:2};
item_names[$ "tecelagem"] = "Tecelagem";
item_sprites[$ "tecelagem"] = spr_tecelagem;
building_objects[$ "tecelagem"] = obj_tecelagem;
building_sizes[$ "tecelagem"] = {w:2,h:2};
recipes = [
    {result:"cabana_extracao",name:"Cabana de extração",description:"Coleta com macacos e comida.",seconds:4,category:"buildings",result_qty:1,cost:[{type:"plank",qty:6},{type:"stone",qty:4}]},
    {result:"plantacao",name:"Plantação",description:"Cultiva vegetais a partir de sementes.",seconds:4,category:"buildings",result_qty:1,cost:[{type:"plank",qty:5},{type:"stone",qty:3}]},
    {result:"curral",name:"Curral",description:"Cria animais com ração.",seconds:4,category:"buildings",result_qty:1,cost:[{type:"plank",qty:8},{type:"stone",qty:4}]},
    {result:"cozinha",name:"Cozinha",description:"Prepara alimentos e ração.",seconds:4,category:"buildings",result_qty:1,cost:[{type:"plank",qty:5},{type:"stone",qty:6}]},
    {result:"tecelagem",name:"Tecelagem",description:"Produz tecidos e roupas.",seconds:4,category:"buildings",result_qty:1,cost:[{type:"plank",qty:8},{type:"stone",qty:5},{type:"gear",qty:2}]},
    {result:"monkey_tool",name:"Ferramenta de coleta",description:"Equipe a cabana para colher recursos grandes.",seconds:4,category:"tools",result_qty:1,cost:[{type:"plank",qty:2},{type:"iron_plate",qty:2}]},
    {result:"forno_eletrico",name:"Forno elétrico",description:"Fundição 2x mais rápida; precisa de rede elétrica, sem combustível local.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"fundicao",qty:1},{type:"steel",qty:4},{type:"reinforced_gear",qty:2},{type:"busbar",qty:2}]},
    {result:"prensa_industrial",name:"Prensa industrial",description:"1,5x velocidade e 3 chapas ou fios por barra, em vez de 2. Requer energia elétrica.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"prensa",qty:1},{type:"steel",qty:4},{type:"reinforced_gear",qty:2},{type:"busbar",qty:2}]},
    {result:"montadora_logistica",name:"Montadora logística",description:"Produz esteiras de todos os níveis, curvas, pontes e kits de reparo automaticamente.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"fabrica",qty:1},{type:"frame",qty:2},{type:"gear",qty:4},{type:"circuit",qty:2}]},
    {result:"upgrade_wrench",name:"Chave de melhoria",description:"Equipe na hotbar ou clique duas vezes no inventário. Direito em uma máquina abre os módulos.",seconds:4,category:"tools",result_qty:1,cost:[{type:"bar_iron",qty:2},{type:"gear",qty:1}]},
    {result:"quimica",name:"Indústria química",description:"Processa resinas em plástico e borracha.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"frame",qty:2},{type:"pipe",qty:4},{type:"glass",qty:4}]},
    {result:"eletrolise",name:"Oficina de cabos",description:"Produz composto eletrolítico e cabos isolados.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"frame",qty:2},{type:"coil",qty:2},{type:"plastic",qty:4}]},
    {result:"montadora_avancada",name:"Montadora avançada",description:"Produz circuitos avançados e motores elétricos.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"montadora",qty:1}, {type:"frame",qty:2},{type:"controller",qty:2},{type:"pipe",qty:4}]},
    {result:"fabrica_modulos",name:"Fábrica de módulos",description:"Fabrica módulos de capacidade, velocidade e eficiência.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"frame",qty:2},{type:"circuit",qty:3},{type:"gear",qty:4}]},
    {result:"estruturas_leves",name:"Prensa de estruturas leves",description:"Produz estruturas leves e dissipadores.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"caldeiraria",qty:1}, {type:"frame",qty:2},{type:"alloy",qty:6},{type:"gear",qty:4}]},
    {result:"laboratorio_avancado",name:"Laboratório avançado",description:"Produz unidades de processamento e placas lógicas.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"laboratorio",qty:1}, {type:"light_structure",qty:2},{type:"advanced_circuit",qty:3},{type:"heat_sink",qty:4}]},
    {result:"montadora_rapida",name:"Montadora de alto rendimento",description:"Produz circuitos avançados e motores elétricos em lotes, com 80% mais velocidade e 50% mais eficiência térmica.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"montadora_avancada",qty:1}, {type:"light_structure",qty:2},{type:"logic_board",qty:2},{type:"processing_unit",qty:1},{type:"speed_module",qty:2},{type:"efficiency_module",qty:2}]},
    {result:"esteira_expressa",name:"Esteira expressa",description:"Transporta itens a três vezes a velocidade base.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"esteira_rapida",qty:1}, {type:"steel",qty:1},{type:"speed_module",qty:1}]},
    {result:"compactadora",name:"Compactadora",description:"Produz tábuas reforçadas e briquetes de maior duração.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"plank",qty:8},{type:"stone",qty:6},{type:"bar_iron",qty:2}]},
    {result:"metalurgia",name:"Metalúrgica",description:"Funde aço e ligas metálicas.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"reinforced_plank",qty:6},{type:"stone",qty:8},{type:"bar_iron",qty:4}]},
    {result:"extrusora",name:"Extrusora",description:"Produz resina e isolantes.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"reinforced_plank",qty:6},{type:"steel",qty:4},{type:"gear",qty:2}]},
    {result:"caldeiraria",name:"Caldeiraria",description:"Monta chassis e tubos metálicos.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"steel",qty:6},{type:"alloy",qty:4},{type:"gear",qty:2}]},
    {result:"eletrotecnica",name:"Oficina elétrica",description:"Produz bobinas e células de energia.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"frame",qty:2},{type:"insulation",qty:4},{type:"copper_wire",qty:6}]},
    {result:"automacao",name:"Montadora de precisão",description:"Monta atuadores e controladores industriais.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"frame",qty:2},{type:"pipe",qty:4},{type:"coil",qty:4},{type:"motor",qty:2}]},
    {result:"esteira_rapida",name:"Esteira rápida",description:"Transporta itens ao dobro da velocidade base.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"esteira",qty:1}, {type:"reinforced_plank",qty:2},{type:"steel",qty:1},{type:"gear",qty:1}]},
    {result:"estacao_manutencao",name:"Estação de manutenção",description:"Repara máquinas próximas usando kits e energia.",seconds:5,category:"buildings",result_qty:1,cost:[{type:"frame",qty:2},{type:"actuator",qty:2},{type:"controller",qty:1},{type:"battery_cell",qty:2}]},
    { result: "repair_kit", name: "Kit de reparo", description: "Restaura até 25 pontos de vida de uma construção. H sobre a estrutura.", seconds: 3, category: "logistics", result_qty: 1, cost: [ { type: "plank", qty: 2 }, { type: "stone", qty: 1 } ] },
    { result: "bridge", name: "Ponte de madeira", description: "Permite atravessar água. Coloque junto a terra ou outra ponte.", seconds: 5, category: "logistics", result_qty: 1, cost: [ { type: "plank", qty: BRIDGE_PLANK_COST } ] },
    { result: "painel_solar", name: "Painel solar", description: "Gera energia durante a maior parte do dia.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "glass", qty: 8 }, { type: "ceramic", qty: 6 }, { type: "copper_wire", qty: 8 }, { type: "component", qty: 3 } ] },
    { result: "acumulador", name: "Acumulador", description: "Armazena excedentes solares para uso noturno.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "ceramic", qty: 8 }, { type: "copper_plate", qty: 8 }, { type: "bearing", qty: 4 }, { type: "sensor", qty: 2 } ] },
    { result: "forno_ceramico", name: "Forno cerâmico", description: "Transforma pedra em cerâmica ou vidro.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "plank", qty: 8 }, { type: "stone", qty: 12 }, { type: "bar_iron", qty: 2 } ] },
    { result: "usinadora", name: "Usinadora", description: "Fabrica engrenagens ou rolamentos.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "plank", qty: 10 }, { type: "stone", qty: 8 }, { type: "bar_iron", qty: 4 }, { type: "iron_plate", qty: 4 } ] },
    { result: "fotolitografia", name: "Fotolitografia", description: "Produz fibra óptica ou sensores.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "ceramic", qty: 8 }, { type: "glass", qty: 4 }, { type: "component", qty: 4 }, { type: "gear", qty: 4 } ] },
    { result: "centro_dados", name: "Centro de dados", description: "Produz módulos de memória ou núcleos de dados.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"integrador",qty:1}, { type: "ceramic", qty: 10 }, { type: "bearing", qty: 6 }, { type: "sensor", qty: 4 }, { type: "processor", qty: 4 }] },
    { result: "laboratorio", name: "Laboratório", description: "Produz processadores a partir de circuitos.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "plank", qty: 16 }, { type: "stone", qty: 16 }, { type: "circuit", qty: 4 }, { type: "motor", qty: 2 } ] },
    { result: "integrador", name: "Integrador", description: "Monta servidores e supercomputadores.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"laboratorio",qty:1}, { type: "plank", qty: 20 }, { type: "stone", qty: 20 }, { type: "processor", qty: 4 }, { type: "motor", qty: 4 }] },
    { result: "gerador", name: "Gerador", description: "Converte combustível em energia para até quatro máquinas.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "plank", qty: 12 }, { type: "stone", qty: 8 }, { type: "component", qty: 4 }, { type: "bar_iron", qty: 5 }, { type: "copper_wire", qty: 4 } ] },
    { result: "poste", name: "Poste elétrico", description: "Estende a rede elétrica a até 128 pixels.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "plank", qty: 2 }, { type: "copper_wire", qty: 2 } ] },
    { result: "carvoaria", name: "Carvoaria", description: "Transforma madeira em combustível concentrado.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 4 }, { type: "plank", qty: 8 }, { type: "stone", qty: 8 } ] },
    { result: "colhedora", name: "Colhedora", description: "Colhe árvores próximas e armazena os troncos.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"plank",qty:6},{type:"stone",qty:4}] },
    { result: "pedreira", name: "Pedreira", description: "Extrai pedras de rochas próximas.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"plank",qty:6},{type:"stone",qty:6}] },
    { result: "montadora", name: "Montadora", description: "Produz motores ou circuitos a partir de componentes.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "plank", qty: 16 }, { type: "stone", qty: 12 }, { type: "component", qty: 4 }, { type: "bar_iron", qty: 3 } ] },
    { result: "replantadora", name: "Replantadora", description: "Faz crescer uma árvore em 40 segundos, antes das melhorias.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"plank",qty:4},{type:"log",qty:3},{type:"stone",qty:3}] },
    { result: "sell_box", name: "Caixa de venda", description: "Vende itens por dinheiro.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 5 }, { type: "stone", qty: 2 } ] },
    { result: "deposito", name: "Depósito", description: "Armazena itens recebidos.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 4 }, { type: "stone", qty: 2 } ] },
    { result: "serraria", name: "Serraria", description: "Transforma troncos em tábuas.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"log",qty:6},{type:"stone",qty:3}] },
    { result: "esteira", name: "Esteira", description: "Transporta itens sem consumir combustível.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"plank",qty:1},{type:"stone",qty:1}] },
    { result: "esteira_direita", name: "Esteira à direita", description: "Desvia itens 90 graus à direita.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"esteira",qty:1}] },
    { result: "esteira_esquerda", name: "Esteira à esquerda", description: "Desvia itens 90 graus à esquerda.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"esteira",qty:1}] },
    { result: "divisor", name: "Divisor", description: "Alterna itens entre duas saídas.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"esteira",qty:1}, { type: "plank", qty: 5 }, { type: "stone", qty: 3 }] },
    { result: "unificador", name: "Unificador", description: "Reúne itens de duas entradas.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"esteira",qty:1}, { type: "plank", qty: 5 }, { type: "stone", qty: 3 }] },
    { result: "extrator_mineral", name: "Extrator mineral", description: "Extrai blocos de uma jazida.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"log",qty:4},{type:"plank",qty:6},{type:"stone",qty:6}] },
    { result: "triturador", name: "Triturador", description: "Tritura blocos em minérios.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"plank",qty:6},{type:"stone",qty:4}] },
    { result: "fundicao", name: "Fundição", description: "Produz barras de ferro ou cobre.", seconds: 5, category: "buildings", result_qty: 1, cost: [{type:"plank",qty:6},{type:"stone",qty:5}] },
    { result: "prensa", name: "Prensa", description: "Produz chapas e fios de ferro ou cobre.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "plank", qty: 12 }, { type: "stone", qty: 8 }, { type: "bar_iron", qty: 5 } ] },
    { result: "fabrica", name: "Fábrica", description: "Combina chapas e fios em componentes.", seconds: 5, category: "buildings", result_qty: 1, cost: [ { type: "plank", qty: 12 }, { type: "stone", qty: 8 }, { type: "iron_plate", qty: 6 }, { type: "copper_wire", qty: 6 } ] }
];
// Receitas manuais derivadas da fonte industrial: insumos, rendimento e tempo base.
var manual_types = ["serraria","triturador","fundicao","prensa","fabrica","carvoaria","montadora","laboratorio","integrador","forno_ceramico","usinadora","fotolitografia","centro_dados","compactadora","metalurgia","extrusora","caldeiraria","eletrotecnica","automacao","quimica","eletrolise","montadora_avancada","fabrica_modulos","estruturas_leves","laboratorio_avancado","montadora_rapida","cozinha","tecelagem"];
for (var mi = 0; mi < array_length(manual_types); mi++) {
    var industrial = scr_industrial_recipes(manual_types[mi]);
    for (var ri = 0; ri < array_length(industrial); ri++) {
        var source = industrial[ri];
        var label = item_names[$ source.product];
        array_push(recipes,{result:source.product,name:label,description:"Fabricação manual",seconds:source.seconds*2,category:"tools",result_qty:source.qty,cost:source.ingredients,recipe_key:manual_types[mi]+":"+string(ri),alt:source[$ "alt"],required_tech:source[$ "required_tech"],unlock_type:manual_types[mi]=="montadora_rapida" ? "montadora_rapida" : source.product});
    }
}
// Índice de receitas: alternativas são ordenadas pela receita manual original.
craft_recipe_index={};
for (var _ri=0;_ri<array_length(recipes);_ri++) {
    var _rec=recipes[_ri];
    var _list=craft_recipe_index[$ _rec.result];
    if (!is_array(_list)) _list=[];
    array_push(_list,_rec);
    craft_recipe_index[$ _rec.result]=_list;
}
// Cada grupo possui famílias em ordem estável, independentemente do estoque.
craft_categories = [
    {id:"logistics",name:"Logística",families:[
        {label:"Terreno",items:["bridge"]},
        {label:"Manutenção",items:["repair_kit","estacao_manutencao"]},
        {label:"Armazenar",items:["deposito","sell_box"]},
        {label:"Transporte",items:["esteira","esteira_direita","esteira_esquerda","divisor","unificador","esteira_rapida","esteira_expressa"]},
        {label:"Energia",items:["poste","gerador","painel_solar","acumulador"]}
    ]},
    {id:"production",name:"Produção",families:[
        {label:"Extração",items:["replantadora","colhedora","pedreira","extrator_mineral","cabana_extracao"]},
        {label:"Agropecuária",items:["plantacao","curral","cozinha","tecelagem"]},
        {label:"Refino",items:["serraria","triturador","fundicao","carvoaria","forno_ceramico"]},
        {label:"Montagem",items:["prensa","usinadora","fabrica","montadora"]},
        {label:"Tecnologia",items:["fotolitografia","laboratorio","integrador","centro_dados"]},
        {label:"Materiais",items:["compactadora","metalurgia","extrusora","caldeiraria"]},
        {label:"Precisão",items:["eletrotecnica","automacao"]},
        {label:"Química",items:["quimica","eletrolise","estruturas_leves"]},
        {label:"Avançadas",items:["montadora_avancada","laboratorio_avancado","fabrica_modulos","montadora_rapida"]},
        {label:"Escala industrial",items:["forno_eletrico","prensa_industrial","montadora_logistica"]}
    ]},
    {id:"tools",name:"Componentes",families:[
        {label:"Básicos",items:["plank","charcoal","ceramic","glass"]},
        {label:"Alimentos e fibras",items:["banana","carrot","wheat","cotton","animal_feed","meal","bread","cheese","fabric","clothing","rope","monkey_tool"]},
        {label:"Minérios",items:["ore_iron","ore_copper","ore_coal"]},
        {label:"Metais",items:["bar_iron","bar_copper","iron_plate","copper_plate","iron_wire","copper_wire"]},
        {label:"Mecânica",items:["gear","bearing","motor"]},
        {label:"Eletrônica",items:["component","circuit","optical_fiber","sensor"]},
        {label:"Computação",items:["processor","memory","server","supercomputer","data_core"]},
        {label:"Compostos",items:["reinforced_plank","briquette","steel","alloy","resin","insulation"]},
        {label:"Estruturas",items:["frame","pipe","coil","battery_cell","actuator","controller"]},
        {label:"Polímeros",items:["plastic","rubber","electrolyte","insulated_wire","light_structure","heat_sink"]},
        {label:"Avançados",items:["advanced_circuit","electric_motor","processing_unit","logic_board","reinforced_gear","busbar"]},
        {label:"Módulos",items:["upgrade_wrench","capacity_module","speed_module","efficiency_module","capacity_module_2","capacity_module_3","capacity_module_4","speed_module_2","speed_module_3","speed_module_4","efficiency_module_2","efficiency_module_3","efficiency_module_4"]}
    ]}
];
// Construir linhas uma vez, incluindo todas as variantes da mesma receita juntas.
craft_group_rows = {};
for (var gi=0;gi<array_length(craft_categories);gi++) {
    var group = craft_categories[gi];
    var rows = [];
    for (var fi=0;fi<array_length(group.families);fi++) {
        var family = group.families[fi];
        var members = [];
        for (var ki=0;ki<array_length(family.items);ki++) {
            for (var ri=0;ri<array_length(recipes);ri++) {
                if (recipes[ri].result == family.items[ki]) {
                    recipes[ri].category = group.id;
                    array_push(members,recipes[ri]);
                }
            }
        }
        // Seis posições por linha; famílias grandes quebram em linhas próprias.
        for (var first=0;first<array_length(members);first+=6) {
            var line_items = [];
            for (var ri=first;ri<min(first+6,array_length(members));ri++) array_push(line_items,members[ri]);
            array_push(rows,{label:family.label,items:line_items});
        }
    }
    craft_group_rows[$ group.id] = rows;
}
craft_tab = "logistics";
craft_scroll = 0;
craft_cols = 6;
craft_rows = 5;
craft_cell = 32;
craft_step = 35;
craft_label_w = 82;
craft_buttons = [];      // Botões do painel (refeitos todo frame)
craft_hover = -1;        // Botão sob o mouse (-1 = nenhum)
craft_queue = [];          // Pedidos em ordem de fabricação
craft_queue_qty = 0;
craft_orders={};
craft_next_order=1;
craft_max_cache={};
craft_max_signature="";

// Espaço de venda (da caixa de venda): 1 slot ao lado do inventário. O que é solto nele é vendido
sell_open = false;
sell_panel_w = sprite_get_width(spr_back_venda);
sell_panel_h = sprite_get_height(spr_back_venda);


// Duplo clique: momento e slot do último clique esquerdo numa posição do inventário
last_click_time = 0;
last_click_slot = -1;
last_build_click_slot = -1;
last_build_click_type = "";
last_build_click_time = 0;
double_click_ms = 300;   // Intervalo máximo entre os dois cliques, em milissegundos

// Distribuir com o botão direito apertado: slots já visitados nesse arrasto
right_distribute = false;
right_visited = [];

// Pilha na mão: { type, qty }, ou undefined se não segura nada.
// Clicar numa pilha pega ela inteira (esquerdo) ou metade (direito); clicar de novo solta
held = undefined;
held_from = -1;     // Slot de onde a pilha saiu (para ela voltar ao lugar)
left_pick = false;  // true enquanto o botão esquerdo que pegou a pilha ainda está apertado (arrastar)

// A GUI acompanha o tamanho do jogo na tela (definido em settings_apply_video)
// Painel do inventário centralizado na GUI e grade de slots, com a margem do painel
panel_w = sprite_get_width(spr_back_inventory);
panel_h = sprite_get_height(spr_back_inventory);

/// Posiciona o painel, os slots e o botão de fechar no centro da GUI atual
update_layout = function() {
    gui_w = display_get_gui_width();
    gui_h = display_get_gui_height();
    hotbar_slot = min(36,floor(gui_w/10));
    hotbar_x = floor((gui_w-10*hotbar_slot)/2);
    hotbar_y = gui_h-hotbar_slot-8;

    panel_x = (gui_w - panel_w) / 2;
    panel_y = (gui_h - panel_h) / 2;

    inventory_x = panel_x + 8;
    inventory_y = panel_y + 16;

    // Espaço de venda: à direita do painel do inventário, com o slot no meio
    sell_panel_x = panel_x + panel_w + 16;
    sell_panel_y = panel_y;
    sell_slot_x = sell_panel_x + (sell_panel_w - slot_size) / 2;
    sell_slot_y = sell_panel_y + 48;

    // Crafting: na parte vazia do painel, à direita da grade de slots
    craft_x = inventory_x + inventory_cols * slot_size + 8;
    craft_y = panel_y + 8;
    craft_w = panel_x + panel_w - 8 - craft_x;
    craft_h = panel_h - 16;
    craft_tabs_w = craft_w - 4;
    craft_grid_y = craft_y + 36;
    craft_detail_y = craft_grid_y + craft_rows * craft_step + 4;

    // Botão de cancelar o posicionamento, embaixo no centro
    cancel_w = 200;
    cancel_h = 48;
    cancel_x = (gui_w - cancel_w) / 2;
    cancel_y = hotbar_y - cancel_h - 8;
};
update_layout();

/// Devolve o índice do slot sob a posição da GUI, ou -1 se estiver fora da grade
get_slot_at = function(_x, _y) {
    var col = floor((_x - inventory_x) / slot_size);
    var row = floor((_y - inventory_y) / slot_size);

    if (col < 0 || col >= inventory_cols || row < 0 || row >= inventory_rows) {
        if (instance_exists(industrial_target)) {
            if (industrial_target.has_fuel_slot && point_in_rectangle(_x,_y,craft_x+176,craft_y+32,craft_x+207,craft_y+63)) return 3000;
            var mc = floor((_x-craft_x)/slot_size);
            var mr = floor((_y-craft_y-32)/slot_size);
            if (mc >= 0 && mc < 5 && mr >= 0) {
                var index = mc + mr*5;
                if (mr < 2 && index < array_length(industrial_target.input_slots)) return 1000 + index;
                if (_y >= craft_y+128 && _y < craft_y+128+slot_size && mc < array_length(industrial_target.output_slots)) return 2000 + mc;
            }
        }
        return -1;
    }
    return row * inventory_cols + col;
};

/// Solta a pilha da mão no slot: slot vazio recebe tudo, mesmo item soma (até o limite) e outro item troca de lugar
place_held_at = function(_slot) {
    if (held == undefined || !accept_slot(_slot, held.type)) return;
    var target = read_slot(_slot);
    var _limit=slot_stack_limit(_slot);
    if (target == undefined) {
        var _qty=min(_limit,held.qty);
        write_slot(_slot,{type:held.type,qty:_qty});
        held.qty-=_qty;
        if (held.qty<=0) held=undefined;
    } else if (target.type == held.type) {
        var moved_qty = max(0,min(_limit-target.qty,held.qty));
        target.qty += moved_qty;
        held.qty -= moved_qty;
        if (held.qty <= 0) held = undefined;
    } else if (held.qty<=_limit && target.qty<=pack_size) {
        write_slot(_slot, held);
        held = target;
        held_from = _slot;
    }
};

/// Devolve a pilha da mão ao inventário: primeiro no slot de origem, o que sobrar em qualquer slot livre
return_held = function() {
    if (held == undefined) return;

    // Slot de origem (se estiver vazio ou com o mesmo item)
    if (held_from >= 0 && (held_from < array_length(inventory) || (held_from >= 1000 && instance_exists(industrial_target)))) {
        var origin = read_slot(held_from);
        // Devolver uma pilha retirada da saída não equivale a inserir itens nela.
        if (held_from >= 2000 && instance_exists(industrial_target) && held_from-2000 < array_length(industrial_target.output_slots)) {
            if (origin == undefined) {
                write_slot(held_from,held);
                held = undefined;
            } else if (origin.type == held.type) {
                var amount = max(0,min(slot_stack_limit(held_from)-origin.qty,held.qty));
                origin.qty += amount;
                held.qty -= amount;
                if (held.qty <= 0) held = undefined;
            }
        } else if (accept_slot(held_from, held.type) && (origin == undefined || origin.type == held.type)) {
            place_held_at(held_from);
        }
    }

    // O resto vai para qualquer slot do jogador com espaço
    while (held != undefined && held.qty > 0) {
        if (!scr_add_to_inventory(held.type)) break;
        held.qty -= 1;
    }
    if (held != undefined && held.qty <= 0) {
        held = undefined;
    }
};

/// Diz se a posição da GUI está sobre o slot de venda (só com o espaço de venda aberto)
is_over_sell_slot = function(_x, _y) {
    return sell_open && point_in_rectangle(_x, _y, sell_slot_x, sell_slot_y, sell_slot_x + slot_size - 1, sell_slot_y + slot_size - 1);
};

/// Vende itens da pilha da mão (preço definido no obj_game); só tira da mão o que foi vendido
sell_held = function(_amount) {
    if (held == undefined) return;

    var game = instance_find(obj_game, 0);
    if (game == noone) return;

    var sold_qty = min(_amount, held.qty);
    if (!instance_exists(industrial_target)) return;
    var accepted = industrial_target.deposit_box(held.type,sold_qty,false);
    if (accepted > 0) {
        held.qty -= accepted;
        if (held.qty <= 0) {
            held = undefined;
        }
    }
};

/// Diz se há outra janela aberta para onde mover itens com Shift + clique
has_other_window = function() {
    return sell_open || instance_exists(industrial_target);
};

/// Move itens de um slot do inventário para a outra janela (Shift + clique)
/// Venda: vende direto. Outra janela com slots: completa pilhas do mesmo item, depois usa slots vazios,
/// e o que não couber fica na mão do personagem
quick_transfer = function(_slot, _amount) {
    var item = read_slot(_slot);
    if (item == undefined) return;

    var amount = min(_amount, item.qty);

    if (_slot >= 1000) {
        repeat (amount) {
            if (!scr_add_to_inventory(item.type)) break;
            item.qty -= 1;
        }
        if (item.qty <= 0) write_slot(_slot, undefined);
        return;
    }

    // Janela de venda: vende a quantidade
    if (sell_open) {
        var game = instance_find(obj_game, 0);
        if (!instance_exists(industrial_target)) return;
        var accepted = industrial_target.deposit_box(item.type,amount,false);
        if (accepted > 0) {
            item.qty -= accepted;
            if (item.qty <= 0) {
                inventory[_slot] = undefined;
            }
        }
        return;
    }

    if (instance_exists(industrial_target)) {
        repeat (amount) {
            if (!industrial_target.put_item(item.type, false)) break;
            item.qty -= 1;
        }
        if (item.qty <= 0) inventory[_slot] = undefined;
        return;
    }

};

/// Passa 1 item da mão para o slot: vazio começa uma pilha, do mesmo item (não cheio) soma 1
place_one_at = function(_slot) {
    if (held == undefined) return;

    if (!accept_slot(_slot, held.type)) return;
    var target = read_slot(_slot);
    var placed = false;

    if (target == undefined) {
        write_slot(_slot, { type: held.type, qty: 1 });
        placed = true;
    } else if (target.type == held.type && target.qty < slot_stack_limit(_slot)) {
        target.qty += 1;
        placed = true;
    }

    if (placed) {
        held.qty -= 1;
        if (held.qty <= 0) {
            held = undefined;
        }
    }
};

/// Junta na mão todos os itens do mesmo tipo do inventário, até o limite da pilha (continua segurando)
gather_into_held = function() {
    if (held == undefined) return;

    var indices = [];
    for (var i = 0; i < array_length(inventory); i++) array_push(indices,i);
    if (instance_exists(industrial_target)) {
        for (var i = 0; i < array_length(industrial_target.input_slots); i++) array_push(indices,1000+i);
        for (var i = 0; i < array_length(industrial_target.output_slots); i++) array_push(indices,2000+i);
        if (industrial_target.has_fuel_slot) array_push(indices,3000);
    }
    for (var j = 0; j < array_length(indices); j++) {
        var i = indices[j];
        var other_item = read_slot(i);
        if (other_item != undefined && other_item.type == held.type) {
            var moved_qty = max(0,min(pack_size - held.qty, other_item.qty));
            held.qty += moved_qty;
            other_item.qty -= moved_qty;
            if (other_item.qty <= 0) {
                write_slot(i, undefined);
            }
        }
    }
};

/// Desenha um botão no mesmo estilo dos menus (mais claro sob o mouse, meio transparente se desativado)
draw_ui_button = function(_button, _hovered) {
    draw_set_alpha(_button.enabled ? 1 : 0.4);
    draw_set_color(_hovered ? make_color_rgb(70, 110, 150) : make_color_rgb(35, 60, 90));
    draw_rectangle(_button.x, _button.y, _button.x + _button.w, _button.y + _button.h, false);
    draw_set_color(c_white);
    draw_rectangle(_button.x, _button.y, _button.x + _button.w, _button.y + _button.h, true);
    draw_set_alpha(1);
};

/// Cria um botão (struct) com posição, tamanho e texto
make_button = function(_id, _label, _x, _y, _w, _h, _enabled, _recipe) {
    return { id: _id, label: _label, x: _x, y: _y, w: _w, h: _h, enabled: _enabled, recipe: _recipe };
};

/// Quantidade total de um tipo de item no inventário
count_item = function(_type) {
    var total = 0;
    for (var i = 0; i < array_length(inventory); i++) {
        var slot = inventory[i];
        if (slot != undefined && slot.type == _type) {
            total += slot.qty;
        }
    }
    return total;
};

/// Totais de estoque para atualizar a grade inteira sem varrer todos os slots por receita.
inventory_totals = function() {
    var _totals = {};
    for (var _i=0;_i<array_length(inventory);_i++) {
        var _stack = inventory[_i];
        if (_stack == undefined) continue;
        var _previous = _totals[$ _stack.type];
        if (_previous == undefined) _previous = 0;
        _totals[$ _stack.type] = _previous+_stack.qty;
    }
    return _totals;
};

/// Quantos lotes podem ser fabricados; soma custos repetidos antes de dividir.
get_max_craft = function(_recipe,_stock = undefined) {
    if (!scr_manual_recipe_available(_recipe)) return 0;
    if (_stock==undefined) _stock=inventory_totals();
    // Cache invalidado por mudanças de estoque ou pesquisas, não a cada frame.
    var _signature=json_stringify(_stock)+(instance_exists(obj_game) ? ":"+string(obj_game.tech_count())+":"+string(obj_game.technology_legacy_day) : "");
    if (_signature!=craft_max_signature) {
        craft_max_signature=_signature;
        craft_max_cache={};
    }
    var _key=_recipe[$ "recipe_key"];
    if (_key==undefined) _key=_recipe.result;
    var _cached=craft_max_cache[$ _key];
    if (_cached!=undefined) return _cached;
    // Limite de segurança para manter a interface responsiva; busca exponencial/binária.
    if (scr_craft_plan(_recipe,1,_stock,craft_recipe_index)==undefined) {
        craft_max_cache[$ _key]=0;
        return 0;
    }
    var _lo=1;
    var _hi=2;
    while (_hi<999 && scr_craft_plan(_recipe,_hi,_stock,craft_recipe_index)!=undefined) { _lo=_hi; _hi=min(999,_hi*2); }
    while (_lo<_hi) {
        var _mid=ceil((_lo+_hi)/2);
        if (scr_craft_plan(_recipe,_mid,_stock,craft_recipe_index)!=undefined) _lo=_mid;
        else _hi=_mid-1;
    }
    craft_max_cache[$ _key]=_lo;
    return _lo;
};

/// Quantos itens de um tipo ainda cabem no inventário
get_free_space = function(_type) {
    var space = 0;
    for (var i = 0; i < array_length(inventory); i++) {
        var slot = inventory[i];
        if (slot == undefined) {
            space += pack_size;
        } else if (slot.type == _type) {
            space += pack_size - slot.qty;
        }
    }
    return space;
};

/// Tira uma quantidade de um tipo de item do inventário
remove_item = function(_type, _qty) {
    var left = _qty;
    for (var i = 0; i < array_length(inventory) && left > 0; i++) {
        var slot = inventory[i];
        if (slot != undefined && slot.type == _type) {
            var removed = min(slot.qty, left);
            slot.qty -= removed;
            left -= removed;
            if (slot.qty <= 0) {
                inventory[i] = undefined;
            }
        }
    }
};

/// Adiciona pedidos à fila e reserva os materiais imediatamente
craft = function(_recipe,_times) {
    var _amount=min(max(0,floor(_times)),get_max_craft(_recipe));
    if (_amount<=0) { if (instance_exists(obj_game)) obj_game.show_notice("Faltam recursos ou pesquisas"); return; }
    var _plan=scr_craft_plan(_recipe,_amount,inventory_totals(),craft_recipe_index);
    if (_plan==undefined) return;
    // Commit único: nada é retirado até todas as dependências terem sido resolvidas.
    var _keys=variable_struct_get_names(_plan.reserved);
    for (var _i=0;_i<array_length(_keys);_i++) {
        var _kind=_keys[_i];
        if (count_item(_kind)<_plan.reserved[$ _kind]) return;
    }
    for (var _i=0;_i<array_length(_keys);_i++) remove_item(_keys[_i],_plan.reserved[$ _keys[_i]]);
    var _id=string(craft_next_order);
    while (variable_struct_exists(craft_orders,_id)) { craft_next_order+=1; _id=string(craft_next_order); }
    craft_next_order+=1;
    craft_orders[$ _id]={pool:_plan.reserved,product:_recipe.result};
    for (var _i=0;_i<array_length(_plan.jobs);_i++) {
        var _job=_plan.jobs[_i];
        var _frames=max(1,round(_job.recipe.seconds*game_get_speed(gamespeed_fps)));
        array_push(craft_queue,{type:_job.recipe.result,qty:_job.lots,result_qty:_job.recipe.result_qty,duration:_frames,remaining:_frames,reserved_cost:_job.recipe.cost,order_id:_id});
        craft_queue_qty+=_job.lots;
    }
};
craft_return_order = function(_id) {
    var _order=craft_orders[$ _id];
    if (!is_struct(_order) || !instance_exists(obj_player)) return;
    var _keys=variable_struct_get_names(_order.pool);
    for (var _i=0;_i<array_length(_keys);_i++) {
        var _kind=_keys[_i];
        var _qty=_order.pool[$ _kind];
        if (_qty>0) scr_refund_item(_kind,_qty,obj_player.x,obj_player.y);
    }
    variable_struct_remove(craft_orders,_id);
};
update_craft_queue = function() {
    if (array_length(craft_queue)==0) return;
    var _job=craft_queue[0];
    if (_job.remaining>0) _job.remaining=max(0,_job.remaining-(instance_exists(obj_game)?obj_game.upgrade_factor("craft",0.2):1));
    if (_job.remaining>0) return;
    var _id=_job[$ "order_id"];
    if (is_string(_id)) {
        var _order=craft_orders[$ _id];
        if (!is_struct(_order)) { array_delete(craft_queue,0,1); craft_queue_qty-= _job.qty; return; }
        // Custos de cada lote são descontados exclusivamente do estoque reservado.
        var _required={};
        for (var _i=0;_i<array_length(_job.reserved_cost);_i++) {
            var _cost=_job.reserved_cost[_i];
            _required[$ _cost.type]=scr_craft_amount(_required,_cost.type)+_cost.qty;
        }
        var _keys=variable_struct_get_names(_required);
        for (var _i=0;_i<array_length(_keys);_i++) {
            var _kind=_keys[_i];
            if (scr_craft_amount(_order.pool,_kind)<_required[$ _kind]) {
                cancel_craft_job(0);
                return;
            }
        }
        for (var _i=0;_i<array_length(_keys);_i++) {
            var _kind=_keys[_i];
            _order.pool[$ _kind]-=_required[$ _kind];
        }
        _order.pool[$ _job.type]=scr_craft_amount(_order.pool,_job.type)+_job.result_qty;
    } else {
        // Filas antigas já reservaram o custo por lote; não cobrar novamente.
        if (get_free_space(_job.type)<_job.result_qty) return;
        repeat (_job.result_qty) scr_add_to_inventory(_job.type);
    }
    if (instance_exists(obj_game) && !variable_struct_exists(building_objects,_job.type)) obj_game.record_production(_job.type,_job.result_qty);
    _job.qty-=1;
    craft_queue_qty-=1;
    if (_job.qty<=0) {
        array_delete(craft_queue,0,1);
        if (is_string(_id) && (array_length(craft_queue)==0 || craft_queue[0][$ "order_id"]!=_id)) craft_return_order(_id);
    } else _job.remaining=_job.duration;
};
cancel_craft_job = function(_index) {
    if (_index<0 || _index>=array_length(craft_queue) || !instance_exists(obj_player)) return false;
    var _job=craft_queue[_index];
    var _id=_job[$ "order_id"];
    if (is_string(_id)) {
        // Cancelar qualquer dependência cancela o pedido inteiro, preservando produtos já feitos.
        for (var _i=array_length(craft_queue)-1;_i>=0;_i--) {
            if (craft_queue[_i][$ "order_id"]!=_id) continue;
            craft_queue_qty-=craft_queue[_i].qty;
            array_delete(craft_queue,_i,1);
        }
        craft_return_order(_id);
    } else {
        var _costs=_job[$ "reserved_cost"];
        if (!is_array(_costs)) {
            for (var _i=0;_i<array_length(recipes);_i++) {
                if (recipes[_i].result==_job.type) { _costs=recipes[_i].cost; break; }
            }
        }
        if (!is_array(_costs)) return false;
        array_delete(craft_queue,_index,1);
        craft_queue_qty-=_job.qty;
        for (var _i=0;_i<array_length(_costs);_i++) scr_refund_item(_costs[_i].type,_costs[_i].qty*_job.qty,obj_player.x,obj_player.y);
    }
    if (instance_exists(obj_game)) obj_game.show_notice("Pedido cancelado; estoque reservado devolvido");
    return true;
};

/// Linhas fixas da categoria, não reorganizadas quando faltam materiais.
get_craft_rows = function() {
    var _all_rows = craft_group_rows[$ craft_tab];
    if (!is_array(_all_rows)) return [];
    // Filtra antes de gerar as posições clicáveis: sem espaços reservados nem receitas ocultas clicáveis.
    var _visible = [];
    var _family = "";
    var _items = [];
    for (var _ri=0;_ri<array_length(_all_rows);_ri++) {
        var _row = _all_rows[_ri];
        if (_row.label != _family) {
            if (array_length(_items)>0) array_push(_visible,{label:_family,items:_items});
            _family=_row.label;
            _items=[];
        }
        for (var _ci=0;_ci<array_length(_row.items);_ci++) {
            var _recipe=_row.items[_ci];
            if (!scr_manual_recipe_available(_recipe)) continue;
            array_push(_items,_recipe);
            if (array_length(_items)>=craft_cols) {
                array_push(_visible,{label:_family,items:_items});
                _items=[];
            }
        }
    }
    if (array_length(_items)>0) array_push(_visible,{label:_family,items:_items});
    return _visible;
};

build_craft_buttons = function() {
    var list = [];
    var tab_count = array_length(craft_categories);
    var tab_gap = 4;
    var tab_w = (craft_tabs_w - tab_gap*(tab_count-1))/tab_count;
    for (var ti=0;ti<tab_count;ti++) {
        var category = craft_categories[ti];
        array_push(list,make_button("tab_"+category.id,category.name,craft_x+ti*(tab_w+tab_gap),craft_y,tab_w,28,true,undefined));
    }
    var rows = get_craft_rows();
    var _craft_stock = inventory_totals();
    craft_scroll = clamp(craft_scroll,0,max(0,array_length(rows)-craft_rows));
    for (var row_id=craft_scroll;row_id<min(array_length(rows),craft_scroll+craft_rows);row_id++) {
        var line_data = rows[row_id];
        var yy = craft_grid_y+(row_id-craft_scroll)*craft_step;
        for (var col_id=0;col_id<array_length(line_data.items);col_id++) {
            var recipe = line_data.items[col_id];
            var xx = craft_x+craft_label_w+col_id*craft_step;
            var available = get_max_craft(recipe,_craft_stock);
            var entry = make_button("recipe","",xx,yy,craft_cell,craft_cell,available>=1,recipe);
            entry.available = available;
            array_push(list,entry);
        }
    }
    return list;
};

/// Começa a posicionar uma construção no mapa (fecha o inventário)
start_placing = function(_type) {
    module_tool_equipped=false;
    placing_type = _type;
    placing_valid = false;
    placement_attack_blocked = true;
    placing_wait_release = mouse_check_button(mb_left);
    placing_angle = 0;
    var size = variable_struct_exists(building_sizes, _type) ? building_sizes[$ _type] : { w: 1, h: 1 };
    placing_w = size.w;
    placing_h = size.h;
    close_inventory();
};

/// Cancela o posicionamento
stop_placing = function() {
    placing_replace = noone;
    placing_type = "";
    placing_wait_release = false;
};

// Evoluções diretas de mesma área podem substituir a máquina existente.
replacement_base = function(_type) {
    switch (_type) {
        case "esteira_rapida": return "esteira";
        case "esteira_expressa": return "esteira_rapida";
        case "forno_eletrico": return "fundicao";
        case "prensa_industrial": return "prensa";
        case "montadora_avancada": return "montadora";
        case "montadora_rapida": return "montadora_avancada";
        case "laboratorio_avancado": return "laboratorio";
    }
    return "";
};
replacement_valid = function(_old) {
    return instance_exists(_old) && _old.is_built && _old.hp>0
        && _old.item_type==replacement_base(placing_type)
        && _old.x==placing_x && _old.y==placing_y
        && _old.grid_w==placing_w && _old.grid_h==placing_h;
};
replace_building = function(_old) {
    if (!replacement_valid(_old) || count_item(placing_type)<1) return false;
    var _type=placing_type;
    var _new=instance_create_layer(placing_x,placing_y,"Instances",building_objects[$ _type],{grid_w:placing_w,grid_h:placing_h,initial_angle:_old.port_angle});
    if (!instance_exists(_new)) return false;
    remove_item(_type,1);
    // Mesmo tamanho/portas; os buffers não são consumidos enquanto a máquina trabalha.
    // Excedentes e módulos incompatíveis são devolvidos, nunca descartados.
    _new.module_speed=_old.module_speed;
    _new.module_efficiency=_old.module_efficiency;
    for (var _mi=0;_mi<3;_mi++) {
        var _tier=_old.installed_modules[_mi];
        if (_tier<=0) continue;
        if (_new.module_cap(_mi)>0) _new.installed_modules[_mi]=_tier;
        else scr_refund_item(scr_module_item(_mi,_tier),1,_old.x,_old.y);
    }
    // Mantém a seleção de receita pelo produto, não pelo índice que pode ter mudado.
    if (_old.recipe_mode_count()>0 && _new.recipe_mode_count()>0) {
        var _selected="";
        for (var _ri=0;_ri<array_length(_old.industrial_recipes);_ri++) {
            if (_old.recipe_allowed(_old.industrial_recipes[_ri])) { _selected=_old.industrial_recipes[_ri].product; break; }
        }
        for (var _ri=0;_ri<array_length(_new.industrial_recipes);_ri++) {
            if (_new.industrial_recipes[_ri].product==_selected && _new.recipe_mode_available(_ri)) { _new.recipe_mode=_ri; break; }
        }
    }
    for (var _side=0;_side<2;_side++) {
        var _source=_side==0 ? _old.input_slots : _old.output_slots;
        var _dest=_side==0 ? _new.input_slots : _new.output_slots;
        for (var _j=0;_j<array_length(_source);_j++) {
            var _entry=_source[_j];
            if (_entry==undefined) continue;
            if (_j<array_length(_dest)) {
                var _qty=min(_entry.qty,_new.local_stack_limit());
                _dest[_j]={type:_entry.type,qty:_qty};
                if (_entry.qty>_qty) scr_refund_item(_entry.type,_entry.qty-_qty,_old.x,_old.y);
            } else scr_refund_item(_entry.type,_entry.qty,_old.x,_old.y);
        }
        if (_side==0) _new.input_slots=_dest; else _new.output_slots=_dest;
    }
    if (_old.fuel_slot!=undefined) {
        if (_new.has_fuel_slot) _new.fuel_slot=_old.fuel_slot;
        else scr_refund_item(_old.fuel_slot.type,_old.fuel_slot.qty,_old.x,_old.y);
    }
    if (_new.has_fuel_slot) {
        _new.fuel_timer=_old.fuel_timer;
        _new.fuel_duration=_old.fuel_duration;
    }
    if (_old.is_belt && _new.is_belt) {
        _new.belt_item=_old.belt_item;
        _new.belt_progress=_old.belt_progress;
        _new.route_input=_old.route_input;
        _new.route_output=_old.route_output;
    }
    _new.produced_total=_old.produced_total;
    _new.industrial_frames=_old.industrial_frames;
    // Desregistra a antiga (as chaves já pertencentes à nova ficam intactas).
    _old.unregister_ports();
    _old.unregister_footprint();
    _new.register_ports();
    scr_refund_item(_old.item_type,1,_old.x,_old.y);
    instance_destroy(_old,false);
    if (instance_exists(obj_game)) obj_game.feature_add("machine_upgrade");
    if (instance_exists(obj_game)) obj_game.show_notice("Máquina substituída; itens preservados");
    return true;
};

/// Coloca a construção no tile escolhido, gasta 1 item e continua posicionando se ainda houver mais
place_building = function() {
    // Tira 1 item do inventário (se o item sumiu, para)
    if (count_item(placing_type) < 1) {
        stop_placing();
        return;
    }
    if (!placing_valid || !variable_struct_exists(building_objects,placing_type)) return;
    placement_attack_blocked = true;
    if (instance_exists(placing_replace)) {
        if (replace_building(placing_replace)) {
            placing_replace=noone;
            if (count_item(placing_type)<1) stop_placing();
        }
        return;
    }
    remove_item(placing_type, 1);
    scr_fx_sound("wood",0.5);

    // A ponte é uma construção de piso: não registra portas, energia ou colisão industrial.
    if (placing_type == "bridge") {
        instance_create_layer(placing_x,placing_y,"Instances",obj_chao_jangada);
        if (instance_exists(obj_game)) obj_game.land_topology_revision += 1;
    } else {
        instance_create_layer(placing_x, placing_y, "Instances", building_objects[$ placing_type], { grid_w: placing_w, grid_h: placing_h, initial_angle: placing_angle });
    }

    if (count_item(placing_type) < 1) {
        stop_placing();
    }
};

// Acesso comum aos slots do jogador e das máquinas
read_slot = function(_slot) {
    if (_slot < 0) return undefined;
    if (_slot < 1000) {
        if (_slot >= array_length(inventory)) return undefined;
        return inventory[_slot];
    }
    if (!instance_exists(industrial_target)) return undefined;
    if (_slot == 3000) {
        if (industrial_target.has_fuel_slot) return industrial_target.fuel_slot;
        return undefined;
    }
    if (_slot >= 2000) {
        if (_slot-2000 >= array_length(industrial_target.output_slots)) return undefined;
        return industrial_target.output_slots[_slot-2000];
    }
    if (_slot-1000 >= array_length(industrial_target.input_slots)) return undefined;
    return industrial_target.input_slots[_slot-1000];
};
write_slot = function(_slot, _value) {
    if (_slot < 0) return;
    if (_slot < 1000) {
        if (_slot < array_length(inventory)) inventory[_slot] = _value;
    } else if (instance_exists(industrial_target)) {
        if (_slot == 3000) {
            if (industrial_target.has_fuel_slot) industrial_target.fuel_slot = _value;
        } else if (_slot >= 2000) {
            if (_slot-2000 < array_length(industrial_target.output_slots)) industrial_target.output_slots[_slot-2000] = _value;
        } else if (_slot-1000 < array_length(industrial_target.input_slots)) industrial_target.input_slots[_slot-1000] = _value;
    }
};
accept_slot = function(_slot, _type) {
    if (_slot < 0) return false;
    if (_slot < 1000) return _slot < array_length(inventory);
    if (!instance_exists(industrial_target)) return false;
    if (_slot == 3000) return industrial_target.has_fuel_slot && industrial_target.is_fuel(_type);
    if (_slot >= 2000 || _slot-1000 >= array_length(industrial_target.input_slots)) return false;
    if (industrial_target.item_type=="cabana_extracao") return (_slot==1000 && _type=="monkey") || (_slot==1001 && _type=="monkey_tool" && obj_game.tech_has("monkey_tools"));
    if (industrial_target.item_type=="curral") return _slot==1000 && array_contains(["cow","chicken","pig"],_type);
    return industrial_target.accept_input(_type);
};

/// Desenha o ícone centralizado, preservando a proporção e a resolução nativa dos sprites pequenos
// Ajuste horizontal comum: nenhum rótulo extrapola sua coluna.
draw_fit_label = function(_x,_y,_text,_width,_scale) {
    var fit = min(_scale, max(1,_width) / max(1,string_width(_text)));
    draw_text_transformed(_x,_y,_text,fit,fit,0);
};

// Quantidade no canto inferior direito, sem fundo. Contorno fino para legibilidade.
draw_slot_count = function(_x,_y,_size,_qty) {
    var _count_text = string(_qty);
    var _count_scale = min(0.72,max(1,_size-6)/max(1,string_width(_count_text)));
    var _count_x = _x+_size-2;
    var _count_y = _y+_size-2;
    draw_set_halign(fa_right);
    draw_set_valign(fa_bottom);
    draw_set_color(c_black);
    draw_text_transformed(_count_x-1,_count_y,_count_text,_count_scale,_count_scale,0);
    draw_text_transformed(_count_x+1,_count_y,_count_text,_count_scale,_count_scale,0);
    draw_text_transformed(_count_x,_count_y-1,_count_text,_count_scale,_count_scale,0);
    draw_text_transformed(_count_x,_count_y+1,_count_text,_count_scale,_count_scale,0);
    draw_set_color(c_white);
    draw_text_transformed(_count_x,_count_y,_count_text,_count_scale,_count_scale,0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
};

// Cache da área útil do frame 0: respeita o recorte transparente do compilador.
icon_bounds = {};
draw_item_icon = function(_type, _x, _y, _size, _alpha) {
    var _icon_sprite = item_sprites[$ _type];
    if (_icon_sprite == undefined) return;
    var _icon_box = icon_bounds[$ _type];
    if (_icon_box == undefined) {
        var _icon_w = sprite_get_width(_icon_sprite);
        var _icon_h = sprite_get_height(_icon_sprite);
        var _icon_uv = sprite_get_uvs(_icon_sprite,0);
        var _icon_left = 0;
        var _icon_top = 0;
        var _icon_visible_w = _icon_w;
        var _icon_visible_h = _icon_h;
        if (is_array(_icon_uv) && array_length(_icon_uv)>=8) {
            if (_icon_uv[6]>0 && _icon_uv[7]>0 && _icon_uv[6]<=1 && _icon_uv[7]<=1) {
                _icon_left = clamp(_icon_uv[4],0,_icon_w-1);
                _icon_top = clamp(_icon_uv[5],0,_icon_h-1);
                _icon_visible_w = clamp(round(_icon_w*_icon_uv[6]),1,_icon_w-_icon_left);
                _icon_visible_h = clamp(round(_icon_h*_icon_uv[7]),1,_icon_h-_icon_top);
            }
        }
        _icon_box = {w:_icon_visible_w,h:_icon_visible_h,
            offset_x:sprite_get_xoffset(_icon_sprite)-_icon_left-_icon_visible_w/2,
            offset_y:sprite_get_yoffset(_icon_sprite)-_icon_top-_icon_visible_h/2};
        icon_bounds[$ _type] = _icon_box;
    }
    // Uma única escala para os dois eixos. Margem de segurança de 4 px de cada lado.
    var _icon_scale = max(1,_size-8)/max(1,max(_icon_box.w,_icon_box.h));
    draw_sprite_ext(_icon_sprite,0,_x+_icon_box.offset_x*_icon_scale,_y+_icon_box.offset_y*_icon_scale,_icon_scale,_icon_scale,0,c_white,_alpha);
    var mark = min(1,max(0.05,(_size-8)/26));
    if (_type == "divisor" || _type == "unificador") {
        draw_set_color(c_yellow);
        draw_set_alpha(_alpha);
        draw_arrow(_x-9*mark,_y,_x+9*mark,_y,4*mark);
        if (_type == "divisor") draw_arrow(_x,_y,_x,_y+9*mark,4*mark);
        else draw_arrow(_x,_y+9*mark,_x,_y,4*mark);
        draw_set_alpha(1);
        draw_set_color(c_white);
    }
    if (_type == "esteira_direita" || _type == "esteira_esquerda") {
        var turn = 1;
        if (_type == "esteira_esquerda") turn = -1;
        draw_set_color(c_yellow);
        draw_set_alpha(_alpha);
        draw_line(_x-8*mark, _y, _x, _y);
        draw_arrow(_x, _y, _x, _y+turn*9*mark, 4*mark);
        draw_set_alpha(1);
        draw_set_color(c_white);
    }
};

// Consulta a esteira pela célula de 32x32, sem depender da máscara do sprite
get_belt_at = function(_x,_y) {
    var cx = floor(_x/32)*32+16;
    var cy = floor(_y/32)*32+16;
    var key = string(cx)+":"+string(cy);
    var target = belt_index[$ key];
    if (target == undefined || !instance_exists(target)) return noone;
    if (!target.is_belt || !target.is_built || target.hp <= 0 || target.x != cx || target.y != cy) return noone;
    return target;
};

// Fecha uma interface sem deixar a pilha associada a outra máquina.
close_inventory = function() {
    return_held();
    if (held != undefined && instance_exists(obj_player)) {
        repeat (held.qty) scr_drop_item(held.type,obj_player.x,obj_player.y,true);
        held = undefined;
    }
    held_from = -1;
    left_pick = false;
    right_distribute = false;
    right_visited = [];
    last_click_slot = -1;
    last_click_time = 0;
    last_build_click_slot = -1;
    last_build_click_type = "";
    last_build_click_time = 0;
    show_inventory = false;
    sell_open = false;
    industrial_target = noone;
    module_target = noone;
};

// Consulta a área ocupada sem percorrer todas as construções.
get_building_at = function(_x,_y) {
    var target = build_index[$ scr_build_cell_key(_x,_y)];
    if (target == undefined || !instance_exists(target)) return noone;
    if (_x < target.x-target.grid_w*16 || _x >= target.x+target.grid_w*16
        || _y < target.y-target.grid_h*16 || _y >= target.y+target.grid_h*16) return noone;
    return target;
};

// A interface não tem mais painéis de monitoramento. Apenas interações contextuais.
inspect_machine = function(_machine) {
    if (land_mode || placing_type != "" || !instance_exists(obj_player)) return false;
    if (!instance_exists(_machine)) return false;
    if (point_distance(obj_player.x,obj_player.y,_machine.x,_machine.y) > _machine.access_range) return false;
    if (show_inventory) return industrial_target == _machine;
    return get_building_at(mouse_x,mouse_y) == _machine;
};

hud_hit = function(_mx,_my) {
    // Evita que cliques sobre o HUD informativo atinjam o mundo.
    return point_in_rectangle(_mx,_my,16,16,292,132) ? 0 : -1;
};

land_buttons = function() {
    var bx = panel_x;
    var by = panel_y-38;
    return [
        {id:"land",label:"Comprar ilhas",x:bx,y:by,w:148,h:30}
    ];
};
land_screen_layout = function() {
    var cols = floor(room_width/64);
    var rows = floor(room_height/64);
    var cell = max(1,min(floor((gui_w-96)/max(1,cols)),floor((gui_h-192)/max(1,rows))));
    return {cols:cols,rows:rows,cell:cell,x:floor((gui_w-cols*cell)/2),y:floor((gui_h-rows*cell)/2)};
};
bridge_valid = function(_x,_y) {
    var bx = floor(_x/64)*64+32;
    var by = floor(_y/64)*64+32;
    if (!instance_exists(obj_player) || bx<32 || by<32 || bx>room_width-32 || by>room_height-32) return false;
    if (point_distance(obj_player.x,obj_player.y,bx,by)>obj_player.range) return false;
    if (position_meeting(bx,by,obj_chao_grama) || position_meeting(bx,by,obj_chao_jangada)) return false;
    if (collision_rectangle(bx-32,by-32,bx+31,by+31,obj_parent_construcao,false,true) != noone) return false;
    var dirs = [[64,0],[-64,0],[0,64],[0,-64]];
    for (var i=0;i<4;i++) {
        var xx=bx+dirs[i][0]; var yy=by+dirs[i][1];
        if (position_meeting(xx,yy,obj_chao_grama) || position_meeting(xx,yy,obj_chao_jangada)) return true;
    }
    return false;
};

// Ferramenta equipada é uma referência ao estoque, nunca uma cópia do item.
equip_upgrade_tool = function() {
    close_inventory();
    stop_placing();
    module_tool_equipped=count_item("upgrade_wrench")>0 && scr_craft_available("upgrade_wrench");
};
open_module_panel = function(_target) {
    if (!instance_exists(_target) || !_target.module_supported() || !_target.is_built || _target.hp<=0) return false;
    if (!module_tool_equipped || count_item("upgrade_wrench")<=0 || !scr_craft_available("upgrade_wrench")) return false;
    close_inventory();
    module_target=_target;
    show_inventory=true;
    placement_attack_blocked=true;
    return true;
};
module_panel_layout = function() {
    var _w=min(420,gui_w-24);
    return {x:(gui_w-_w)/2,y:(gui_h-210)/2,w:_w,h:210,step:_w/3};
};
module_slot_at = function(_mx,_my) {
    var _p=module_panel_layout();
    for (var _i=0;_i<3;_i++) {
        var _x=_p.x+(_i+0.5)*_p.step-16;
        if (point_in_rectangle(_mx,_my,_x,_p.y+65,_x+31,_p.y+96)) return _i;
    }
    return -1;
};
module_best_available = function(_slot,_minimum=0) {
    for (var _tier=4;_tier>_minimum;_tier--) {
        var _kind=scr_module_item(_slot,_tier);
        if (count_item(_kind)>0) return _tier;
    }
    return 0;
};
module_panel_click = function(_slot,_remove) {
    if (!instance_exists(module_target) || _slot<0 || _slot>2) return;
    var _machine=module_target;
    if (_machine.module_cap(_slot)==0) return;
    var _old=_machine.installed_modules[_slot];
    if (_remove) {
        if (_old<=0) return;
        if (!_machine.module_can_remove(_slot)) { if (instance_exists(obj_game)) obj_game.show_notice("Retire o excedente do armazenamento antes de remover"); return; }
        if (!scr_add_to_inventory(scr_module_item(_slot,_old))) { if (instance_exists(obj_game)) obj_game.show_notice("Inventário cheio"); return; }
        _machine.installed_modules[_slot]=0;
    } else {
        var _tier=module_best_available(_slot,_old);
        if (_tier==0) { if (instance_exists(obj_game)) obj_game.show_notice("Nenhum módulo melhor no estoque"); return; }
        var _kind=scr_module_item(_slot,_tier);
        remove_item(_kind,1);
        _machine.installed_modules[_slot]=_tier;
        if (_old>0) scr_refund_item(scr_module_item(_slot,_old),1,obj_player.x,obj_player.y);
    }
};
slot_stack_limit = function(_slot) {
    if (_slot>=1000 && instance_exists(industrial_target)) {
        if (industrial_target.item_type=="cabana_extracao") {
            if (_slot==1000) return industrial_target.worker_limit();
            if (_slot==1001) return 1;
        }
        if (industrial_target.item_type=="curral" && _slot==1000) return 1;
        return industrial_target.local_stack_limit();
    }
    return pack_size;
};
