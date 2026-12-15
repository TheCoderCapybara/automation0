#macro BRIDGE_PLANK_COST 5

#macro ITEM_STACK_LIMIT 50
#macro REPLANT_SECONDS 40

function scr_inventory_starting_kit(_inventory = noone) {
    repeat (6) scr_add_to_inventory("log", _inventory);
    repeat (4) scr_add_to_inventory("stone", _inventory);
}

function scr_inventory_occupied_slots(_inventory) {
    var _slots = [];
    for (var _i = 0; _i < array_length(_inventory); _i++) {
        var _slot = _inventory[_i];
        if (_slot != undefined) array_push(_slots, {slot: _i, type: _slot.type, qty: _slot.qty});
    }
    return _slots;
}

/// @desc Adiciona 1 item ao inventário: empilha num slot do mesmo tipo ou usa o primeiro slot vazio.
/// @param {String} _item_type Tipo do item (ex.: "log", "stone")
/// @returns {Bool} true se o item foi adicionado; false se o inventário está cheio
function scr_add_to_inventory(_item_type, _target_gui = noone) {
    // Compatibilidade local: apenas chamadas antigas resolvem o GUI único.
    var gui = _target_gui;
    if (gui == noone) gui = instance_find(obj_draw_GUI, 0);
    if (!is_struct(gui) && !instance_exists(gui)) return false;

    var slot_count = array_length(gui.inventory);

    // Empilha num slot que já tenha o mesmo item e ainda tenha espaço
    for (var i = 0; i < slot_count; i++) {
        var slot = gui.inventory[i];
        if (slot != undefined && slot.type == _item_type && slot.qty < gui.pack_size) {
            slot.qty += 1;
            return true;
        }
    }

    // Senão, usa o primeiro slot vazio
    for (var i = 0; i < slot_count; i++) {
        if (gui.inventory[i] == undefined) {
            gui.inventory[i] = { type: _item_type, qty: 1 };
            return true;
        }
    }

    return false;
}

// Cria um item no chão preservando seu tipo, inclusive os minérios ocultos.
// Construções usam o drop específico; os demais itens reutilizam sprites existentes.
function scr_drop_item(_type, _x, _y, _stationary = false) {
    var drop_object = asset_get_index("obj_drop_" + _type);
    if (drop_object == -1) {
        drop_object = obj_stone;
        if (_type == "log" || _type == "plank") drop_object = obj_log;
    }
    var dropped = instance_create_layer(_x,_y,"Instances",drop_object);
    dropped.item_type = _type;
    scr_apply_item_sprite(dropped);
    if (_stationary) {
        dropped.attraction = false;
        dropped.speed = 0;
        dropped.phase = "towards";
    }
    return dropped;
}

// Devolve uma quantidade ao jogador; excesso permanece no mundo.
function scr_refund_item(_type, _qty, _x, _y, _target_gui = noone, _spill = undefined) {
    // A mesma regra de pilhas vale para qualquer destinatário explícito.
    repeat (_qty) {
        if (!scr_add_to_inventory(_type, _target_gui)) {
            if (is_undefined(_spill)) scr_drop_item(_type,_x,_y,true);
            else _spill(_type,_x,_y);
        }
    }
}

// Chave única da célula de construção (32x32).
function scr_build_cell_key(_x, _y) {
    return string(floor(_x/32)) + ":" + string(floor(_y/32));
}

// Cada tipo usa o sprite registrado. Os blocos brutos têm recursos separados,
// mas aparência igual para preservar o minério oculto.
function scr_apply_item_sprite(_drop) {
    if (!instance_exists(obj_draw_GUI)) return;
    var spr = obj_draw_GUI.item_sprites[$ _drop.item_type];
    if (spr == undefined) return;
    _drop.sprite_index = spr;
    _drop.image_index = 0;
}


// Vistas nativas da arte procedural; os sprites originais não são modificados.
// Curvas e junções preservam a quiralidade: quatro rotações, sem espelhar.
function scr_structure_view(_type,_angle) {
    var dir = (round(_angle/90)+4) mod 4;
    if (_type == "esteira_direita" || _type == "esteira_esquerda" || _type == "divisor" || _type == "unificador") {
        return {frame:dir,flip:1};
    }
    if (_type == "fundicao" || _type == "triturador" || _type == "prensa" || _type == "fabrica"
        || _type == "extrator_mineral" || _type == "carvoaria"
        || _type == "montadora" || _type == "laboratorio" || _type == "integrador" || _type == "gerador"
        || _type == "forno_ceramico" || _type == "usinadora" || _type == "fotolitografia" || _type == "centro_dados") {
        return {frame:dir == 1 ? 1 : (dir == 3 ? 2 : 0),flip:dir == 2 ? -1 : 1};
    }
    return undefined;
}

// Fonte única de receitas industriais, compartilhada pela máquina e pelo catálogo.
function scr_industrial_recipes(_type) {
    var recipes = [];
    if (_type == "serraria") {
        array_push(recipes, { name: "Tábuas", ingredients: [{type:"log",qty:1}], product:"plank", qty:2, seconds:2, complexity:1 });
    }
    if (_type == "triturador") array_push(recipes, {name:"Trituração", ingredients:[{type:"block_iron",qty:1}], product:"ore_iron", qty:2, seconds:3, complexity:1});
    if (_type == "fundicao") array_push(recipes, {name:"Barra de ferro", ingredients:[{type:"ore_iron",qty:2}], product:"bar_iron", qty:1, seconds:4, complexity:1});
    if (_type == "triturador") array_push(recipes, {name:"Trituração", ingredients:[{type:"block_copper",qty:1}], product:"ore_copper", qty:2, seconds:3, complexity:1});
    if (_type == "fundicao") array_push(recipes, {name:"Barra de cobre", ingredients:[{type:"ore_copper",qty:2}], product:"bar_copper", qty:1, seconds:4, complexity:1});
    if (_type == "triturador") array_push(recipes, {name:"Trituração", ingredients:[{type:"block_coal",qty:1}], product:"ore_coal", qty:2, seconds:3, complexity:1});
    if (_type == "prensa") array_push(recipes, {name:"Chapa de ferro", ingredients:[{type:"bar_iron",qty:1}], product:"iron_plate", qty:2, seconds:3, complexity:1});
    if (_type == "prensa") array_push(recipes, {name:"Fio de cobre", ingredients:[{type:"bar_copper",qty:1}], product:"copper_wire", qty:2, seconds:3, complexity:1});
    if (_type == "fabrica") array_push(recipes, {name:"Componente industrial", ingredients:[{type:"iron_plate",qty:1},{type:"copper_wire",qty:1}], product:"component", qty:1, seconds:5, complexity:2});
    if (_type == "prensa") array_push(recipes, {name:"Chapa de cobre", ingredients:[{type:"bar_copper",qty:1}], product:"copper_plate", qty:2, seconds:3, complexity:1});
    if (_type == "prensa") array_push(recipes, {name:"Fio de ferro", ingredients:[{type:"bar_iron",qty:1}], product:"iron_wire", qty:2, seconds:3, complexity:1});
    if (_type == "fabrica") array_push(recipes, {name:"Componente industrial", ingredients:[{type:"copper_plate",qty:1},{type:"iron_wire",qty:1}], product:"component", qty:1, seconds:5, complexity:2});
    if (_type == "carvoaria") array_push(recipes,{name:"Carvão vegetal",ingredients:[{type:"log",qty:2}],product:"charcoal",qty:1,seconds:3,complexity:1});
    if (_type == "montadora") array_push(recipes,{name:"Motor",ingredients:[{type:"component",qty:1},{type:"bar_iron",qty:1},{type:"copper_wire",qty:2}],product:"motor",qty:1,seconds:5,complexity:3});
    if (_type == "montadora") array_push(recipes,{name:"Circuito",ingredients:[{type:"component",qty:1},{type:"copper_plate",qty:2},{type:"iron_wire",qty:2}],product:"circuit",qty:1,seconds:5,complexity:3});
    if (_type == "laboratorio") array_push(recipes,{name:"Processador",ingredients:[{type:"circuit",qty:2},{type:"component",qty:1},{type:"bar_copper",qty:1}],product:"processor",qty:1,seconds:8,complexity:4});
    if (_type == "integrador") array_push(recipes,{name:"Servidor",ingredients:[{type:"processor",qty:2},{type:"motor",qty:1},{type:"component",qty:2}],product:"server",qty:1,seconds:12,complexity:5});
    if (_type == "integrador") array_push(recipes,{name:"Supercomputador",ingredients:[{type:"server",qty:4},{type:"processor",qty:6},{type:"motor",qty:4},{type:"component",qty:8}],product:"supercomputer",qty:1,seconds:30,complexity:6});
    if (_type == "forno_ceramico") array_push(recipes,{name:"Cerâmica",ingredients:[{type:"stone",qty:3}],product:"ceramic",qty:2,seconds:4,complexity:3});
    if (_type == "forno_ceramico") array_push(recipes,{name:"Vidro",ingredients:[{type:"stone",qty:2}],product:"glass",qty:1,seconds:4,complexity:3});
    if (_type == "usinadora") array_push(recipes,{name:"Engrenagem",ingredients:[{type:"bar_iron",qty:1}],product:"gear",qty:2,seconds:3,complexity:3});
    if (_type == "usinadora") array_push(recipes,{name:"Rolamento",ingredients:[{type:"gear",qty:2},{type:"copper_plate",qty:1}],product:"bearing",qty:1,seconds:5,complexity:3});
    if (_type == "fotolitografia") array_push(recipes,{name:"Fibra óptica",ingredients:[{type:"glass",qty:1},{type:"copper_wire",qty:1}],product:"optical_fiber",qty:2,seconds:5,complexity:3});
    if (_type == "fotolitografia") array_push(recipes,{name:"Sensor óptico",ingredients:[{type:"circuit",qty:1},{type:"optical_fiber",qty:2},{type:"ceramic",qty:1}],product:"sensor",qty:1,seconds:8,complexity:3});
    if (_type == "centro_dados") array_push(recipes,{name:"Módulo de memória",ingredients:[{type:"processor",qty:1},{type:"optical_fiber",qty:2},{type:"ceramic",qty:2}],product:"memory",qty:1,seconds:10,complexity:3});
    if (_type == "centro_dados") array_push(recipes,{name:"Núcleo de dados",ingredients:[{type:"supercomputer",qty:1},{type:"memory",qty:4},{type:"sensor",qty:4},{type:"bearing",qty:4}],product:"data_core",qty:1,seconds:35,complexity:3});
    if (_type == "compactadora") array_push(recipes,{name:"Tábua reforçada",ingredients:[{type:"plank",qty:3},{type:"stone",qty:1}],product:"reinforced_plank",qty:2,seconds:3,complexity:3});
    if (_type == "compactadora") array_push(recipes,{name:"Briquete",ingredients:[{type:"log",qty:2},{type:"charcoal",qty:1}],product:"briquette",qty:2,seconds:3,complexity:3});
    if (_type == "metalurgia") array_push(recipes,{name:"Aço",ingredients:[{type:"bar_iron",qty:2},{type:"ore_coal",qty:1}],product:"steel",qty:2,seconds:6,complexity:3});
    if (_type == "metalurgia") array_push(recipes,{name:"Liga metálica",ingredients:[{type:"bar_iron",qty:1},{type:"bar_copper",qty:1}],product:"alloy",qty:2,seconds:5,complexity:3});
    if (_type == "extrusora") array_push(recipes,{name:"Resina industrial",ingredients:[{type:"log",qty:2},{type:"charcoal",qty:1}],product:"resin",qty:2,seconds:4,complexity:3});
    if (_type == "extrusora") array_push(recipes,{name:"Isolante",ingredients:[{type:"resin",qty:1},{type:"glass",qty:1}],product:"insulation",qty:2,seconds:5,complexity:3});
    if (_type == "caldeiraria") array_push(recipes,{name:"Chassi",ingredients:[{type:"steel",qty:2},{type:"gear",qty:1}],product:"frame",qty:1,seconds:5,complexity:3});
    if (_type == "caldeiraria") array_push(recipes,{name:"Tubo metálico",ingredients:[{type:"steel",qty:1},{type:"alloy",qty:1}],product:"pipe",qty:2,seconds:4,complexity:3});
    if (_type == "eletrotecnica") array_push(recipes,{name:"Bobina",ingredients:[{type:"copper_wire",qty:3},{type:"insulation",qty:1}],product:"coil",qty:2,seconds:5,complexity:3});
    if (_type == "eletrotecnica") array_push(recipes,{name:"Célula de energia",ingredients:[{type:"copper_plate",qty:2},{type:"ceramic",qty:1},{type:"resin",qty:1}],product:"battery_cell",qty:2,seconds:6,complexity:3});
    if (_type == "automacao") array_push(recipes,{name:"Atuador",ingredients:[{type:"motor",qty:1},{type:"coil",qty:1},{type:"pipe",qty:1}],product:"actuator",qty:1,seconds:7,complexity:3});
    if (_type == "automacao") array_push(recipes,{name:"Controlador",ingredients:[{type:"circuit",qty:1},{type:"coil",qty:1},{type:"battery_cell",qty:1}],product:"controller",qty:1,seconds:8,complexity:3});
    if (_type == "quimica") array_push(recipes,{name:"Plástico",ingredients:[{type:"resin",qty:2},{type:"charcoal",qty:1}],product:"plastic",qty:2,seconds:4,complexity:4});
    if (_type == "quimica") array_push(recipes,{name:"Borracha",ingredients:[{type:"resin",qty:2},{type:"insulation",qty:1}],product:"rubber",qty:2,seconds:5,complexity:4});
    if (_type == "eletrolise") array_push(recipes,{name:"Composto eletrolítico",ingredients:[{type:"resin",qty:1},{type:"ceramic",qty:1}],product:"electrolyte",qty:2,seconds:5,complexity:4});
    if (_type == "eletrolise") array_push(recipes,{name:"Cabo isolado",ingredients:[{type:"copper_wire",qty:2},{type:"rubber",qty:1}],product:"insulated_wire",qty:2,seconds:4,complexity:4});
    if (_type == "montadora_avancada") array_push(recipes,{name:"Circuito avançado",ingredients:[{type:"circuit",qty:1},{type:"plastic",qty:1},{type:"insulated_wire",qty:2}],product:"advanced_circuit",qty:1,seconds:7,complexity:4});
    if (_type == "montadora_avancada") array_push(recipes,{name:"Motor elétrico",ingredients:[{type:"motor",qty:1},{type:"coil",qty:1},{type:"electrolyte",qty:1}],product:"electric_motor",qty:1,seconds:7,complexity:4});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de velocidade",ingredients:[{type:"circuit",qty:2},{type:"gear",qty:3}],product:"speed_module",qty:1,seconds:8,complexity:4});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de eficiência",ingredients:[{type:"circuit",qty:2},{type:"copper_plate",qty:3}],product:"efficiency_module",qty:1,seconds:8,complexity:4});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de capacidade",ingredients:[{type:"frame",qty:1},{type:"circuit",qty:1}],product:"capacity_module",qty:1,seconds:8,complexity:4});
    if (_type == "estruturas_leves") array_push(recipes,{name:"Estrutura leve",ingredients:[{type:"alloy",qty:2},{type:"plastic",qty:2},{type:"steel",qty:1}],product:"light_structure",qty:1,seconds:6,complexity:4});
    if (_type == "estruturas_leves") array_push(recipes,{name:"Dissipador",ingredients:[{type:"copper_plate",qty:2},{type:"alloy",qty:1}],product:"heat_sink",qty:2,seconds:5,complexity:4});
    if (_type == "laboratorio_avancado") array_push(recipes,{name:"Unidade de processamento",ingredients:[{type:"processor",qty:1},{type:"advanced_circuit",qty:2},{type:"electrolyte",qty:1}],product:"processing_unit",qty:1,seconds:10,complexity:4});
    if (_type == "laboratorio_avancado") array_push(recipes,{name:"Placa lógica",ingredients:[{type:"advanced_circuit",qty:1},{type:"insulated_wire",qty:2},{type:"heat_sink",qty:1}],product:"logic_board",qty:1,seconds:8,complexity:4});
    if (_type == "montadora_rapida") array_push(recipes,{name:"Circuito avançado em lote",ingredients:[{type:"circuit",qty:2},{type:"plastic",qty:2},{type:"insulated_wire",qty:4}],product:"advanced_circuit",qty:2,seconds:10,complexity:4});
    if (_type == "montadora_rapida") array_push(recipes,{name:"Motor elétrico em lote",ingredients:[{type:"motor",qty:2},{type:"coil",qty:2},{type:"electrolyte",qty:2}],product:"electric_motor",qty:2,seconds:10,complexity:4});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de capacidade II",ingredients:[{type:"capacity_module",qty:1},{type:"controller",qty:1},{type:"steel",qty:2}],product:"capacity_module_2",qty:1,seconds:12,complexity:5});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de capacidade III",ingredients:[{type:"capacity_module_2",qty:1},{type:"advanced_circuit",qty:2},{type:"electric_motor",qty:1}],product:"capacity_module_3",qty:1,seconds:16,complexity:6});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de capacidade IV",ingredients:[{type:"capacity_module_3",qty:1},{type:"processing_unit",qty:2},{type:"logic_board",qty:2}],product:"capacity_module_4",qty:1,seconds:20,complexity:7});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de velocidade II",ingredients:[{type:"speed_module",qty:1},{type:"controller",qty:1},{type:"steel",qty:2}],product:"speed_module_2",qty:1,seconds:12,complexity:5});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de velocidade III",ingredients:[{type:"speed_module_2",qty:1},{type:"advanced_circuit",qty:2},{type:"electric_motor",qty:1}],product:"speed_module_3",qty:1,seconds:16,complexity:6});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de velocidade IV",ingredients:[{type:"speed_module_3",qty:1},{type:"processing_unit",qty:2},{type:"logic_board",qty:2}],product:"speed_module_4",qty:1,seconds:20,complexity:7});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de eficiência II",ingredients:[{type:"efficiency_module",qty:1},{type:"controller",qty:1},{type:"steel",qty:2}],product:"efficiency_module_2",qty:1,seconds:12,complexity:5});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de eficiência III",ingredients:[{type:"efficiency_module_2",qty:1},{type:"advanced_circuit",qty:2},{type:"electric_motor",qty:1}],product:"efficiency_module_3",qty:1,seconds:16,complexity:6});
    if (_type == "fabrica_modulos") array_push(recipes,{name:"Módulo de eficiência IV",ingredients:[{type:"efficiency_module_3",qty:1},{type:"processing_unit",qty:2},{type:"logic_board",qty:2}],product:"efficiency_module_4",qty:1,seconds:20,complexity:7});
    if (_type == "forno_eletrico") array_push(recipes,{name:"Barra de ferro",ingredients:[{type:"ore_iron",qty:2}],product:"bar_iron",qty:1,seconds:4,complexity:4});
    if (_type == "forno_eletrico") array_push(recipes,{name:"Barra de cobre",ingredients:[{type:"ore_copper",qty:2}],product:"bar_copper",qty:1,seconds:4,complexity:4});
    if (_type == "metalurgia") array_push(recipes,{name:"Engrenagem reforçada",ingredients:[{type:"gear",qty:2},{type:"steel",qty:1}],product:"reinforced_gear",qty:1,seconds:5,complexity:4});
    if (_type == "prensa_industrial") array_push(recipes,{name:"Chapa de ferro",ingredients:[{type:"bar_iron",qty:1}],product:"iron_plate",qty:3,seconds:3,complexity:4});
    if (_type == "prensa_industrial") array_push(recipes,{name:"Fio de cobre",ingredients:[{type:"bar_copper",qty:1}],product:"copper_wire",qty:3,seconds:3,complexity:4});
    if (_type == "prensa_industrial") array_push(recipes,{name:"Chapa de cobre",ingredients:[{type:"bar_copper",qty:1}],product:"copper_plate",qty:3,seconds:3,complexity:4});
    if (_type == "prensa_industrial") array_push(recipes,{name:"Fio de ferro",ingredients:[{type:"bar_iron",qty:1}],product:"iron_wire",qty:3,seconds:3,complexity:4});
    if (_type == "caldeiraria") array_push(recipes,{name:"Barramento industrial",ingredients:[{type:"copper_plate",qty:2},{type:"iron_wire",qty:1}],product:"busbar",qty:1,seconds:5,complexity:4});
    if (_type == "montadora_logistica") array_push(recipes,{name:"Esteira",ingredients:[{type:"plank",qty:1},{type:"stone",qty:1}],product:"esteira",qty:1,seconds:1,complexity:4});
    if (_type == "montadora_logistica") array_push(recipes,{name:"Curva à direita",ingredients:[{type:"esteira",qty:1}],product:"esteira_direita",qty:1,seconds:1,complexity:4});
    if (_type == "montadora_logistica") array_push(recipes,{name:"Curva à esquerda",ingredients:[{type:"esteira",qty:1}],product:"esteira_esquerda",qty:1,seconds:1,complexity:4});
    if (_type == "montadora_logistica") array_push(recipes,{name:"Kit de reparo",ingredients:[{type:"plank",qty:2},{type:"stone",qty:1}],product:"repair_kit",qty:1,seconds:2,complexity:4});
    if (_type == "montadora_logistica") array_push(recipes,{name:"Ponte",ingredients:[{type:"plank",qty:BRIDGE_PLANK_COST}],product:"bridge",qty:1,seconds:2,complexity:4});
    if (_type == "montadora_logistica") array_push(recipes,{name:"Esteira rápida",ingredients:[{type:"esteira",qty:1},{type:"reinforced_plank",qty:2},{type:"steel",qty:1},{type:"gear",qty:1}],product:"esteira_rapida",qty:1,seconds:2,complexity:4});
    if (_type == "montadora_logistica") array_push(recipes,{name:"Esteira expressa",ingredients:[{type:"esteira_rapida",qty:1},{type:"steel",qty:1},{type:"speed_module",qty:1}],product:"esteira_expressa",qty:1,seconds:3,complexity:4});
    if (_type == "plantacao") array_push(recipes,{name:"Bananas",ingredients:[{type:"banana",qty:1}],product:"banana",qty:4,seconds:14,complexity:1});
    if (_type == "plantacao") array_push(recipes,{name:"Cenouras",ingredients:[{type:"carrot",qty:1}],product:"carrot",qty:4,seconds:12,complexity:1});
    if (_type == "plantacao") array_push(recipes,{name:"Trigo",ingredients:[{type:"wheat",qty:1}],product:"wheat",qty:4,seconds:12,complexity:1});
    if (_type == "plantacao") array_push(recipes,{name:"Algodão",ingredients:[{type:"cotton",qty:1}],product:"cotton",qty:4,seconds:16,complexity:1});
    if (_type == "cozinha") array_push(recipes,{name:"Ração",ingredients:[{type:"wheat",qty:1},{type:"carrot",qty:1}],product:"animal_feed",qty:3,seconds:4,complexity:1});
    if (_type == "cozinha") array_push(recipes,{name:"Pão",ingredients:[{type:"wheat",qty:2}],product:"bread",qty:1,seconds:4,complexity:1});
    if (_type == "cozinha") array_push(recipes,{name:"Queijo",ingredients:[{type:"milk",qty:2}],product:"cheese",qty:1,seconds:5,complexity:1});
    if (_type == "cozinha") array_push(recipes,{name:"Refeição",ingredients:[{type:"meat",qty:1},{type:"carrot",qty:1},{type:"wheat",qty:1}],product:"meal",qty:1,seconds:5,complexity:1});
    if (_type == "tecelagem") array_push(recipes,{name:"Tecido",ingredients:[{type:"cotton",qty:2}],product:"fabric",qty:1,seconds:5,complexity:1});
    if (_type == "tecelagem") array_push(recipes,{name:"Corda",ingredients:[{type:"cotton",qty:1},{type:"feather",qty:1}],product:"rope",qty:1,seconds:3,complexity:1});
    if (_type == "tecelagem") array_push(recipes,{name:"Roupa",ingredients:[{type:"fabric",qty:2},{type:"leather",qty:1}],product:"clothing",qty:1,seconds:6,complexity:1});
    if (_type=="serraria") array_push(recipes,{name:"Desmontar tábua reforçada",ingredients:[{type:"reinforced_plank",qty:1}],product:"plank",qty:2,seconds:3,complexity:2,alt:"recycling",required_tech:"mechanics"});
    if (_type=="carvoaria") array_push(recipes,{name:"Carvão de aparas",ingredients:[{type:"plank",qty:3}],product:"charcoal",qty:1,seconds:5,complexity:2,alt:"recycling",required_tech:""});
    if (_type=="triturador") array_push(recipes,{name:"Triagem de ferro",ingredients:[{type:"block_iron",qty:2}],product:"ore_iron",qty:5,seconds:9,complexity:2,alt:"ore_sort",required_tech:"mining"});
    if (_type=="triturador") array_push(recipes,{name:"Triagem de cobre",ingredients:[{type:"block_copper",qty:2}],product:"ore_copper",qty:5,seconds:9,complexity:2,alt:"ore_sort",required_tech:"mining"});
    if (_type=="triturador") array_push(recipes,{name:"Triagem de carvão",ingredients:[{type:"block_coal",qty:2}],product:"ore_coal",qty:5,seconds:9,complexity:2,alt:"ore_sort",required_tech:"mining"});
    if (_type=="fundicao") array_push(recipes,{name:"Ferro em lote",ingredients:[{type:"ore_iron",qty:3},{type:"charcoal",qty:1}],product:"bar_iron",qty:2,seconds:11,complexity:2,alt:"ore_sort",required_tech:"mining"});
    if (_type=="fundicao") array_push(recipes,{name:"Cobre em lote",ingredients:[{type:"ore_copper",qty:3},{type:"charcoal",qty:1}],product:"bar_copper",qty:2,seconds:11,complexity:2,alt:"ore_sort",required_tech:"mining"});
    if (_type=="fundicao") array_push(recipes,{name:"Recuperar engrenagens",ingredients:[{type:"gear",qty:2}],product:"bar_iron",qty:1,seconds:5,complexity:2,alt:"recycling",required_tech:"mechanics"});
    if (_type=="fabrica") array_push(recipes,{name:"Componente têxtil",ingredients:[{type:"iron_plate",qty:1},{type:"fabric",qty:2}],product:"component",qty:1,seconds:7,complexity:2,alt:"bio_industry",required_tech:"textile"});
    if (_type=="fabrica") array_push(recipes,{name:"Componente de resina",ingredients:[{type:"iron_plate",qty:2},{type:"resin",qty:1}],product:"component",qty:1,seconds:6,complexity:2,alt:"bio_industry",required_tech:"chemistry"});
    if (_type=="montadora") array_push(recipes,{name:"Circuito com fibra",ingredients:[{type:"component",qty:1},{type:"copper_wire",qty:2},{type:"fabric",qty:1}],product:"circuit",qty:1,seconds:8,complexity:2,alt:"bio_industry",required_tech:"textile"});
    if (_type=="cozinha") array_push(recipes,{name:"Refeição de ovos",ingredients:[{type:"egg",qty:1},{type:"banana",qty:1},{type:"carrot",qty:1}],product:"meal",qty:1,seconds:6,complexity:2,alt:"food_variety",required_tech:"husbandry"});
    if (_type=="cozinha") array_push(recipes,{name:"Pão de leite",ingredients:[{type:"wheat",qty:1},{type:"milk",qty:1}],product:"bread",qty:2,seconds:8,complexity:2,alt:"food_variety",required_tech:"husbandry"});
    if (_type=="cozinha") array_push(recipes,{name:"Ração de banana",ingredients:[{type:"banana",qty:2}],product:"animal_feed",qty:2,seconds:5,complexity:2,alt:"food_variety",required_tech:"food_processing"});
    if (_type=="tecelagem") array_push(recipes,{name:"Corda de algodão",ingredients:[{type:"cotton",qty:2}],product:"rope",qty:1,seconds:5,complexity:2,alt:"bio_industry",required_tech:"textile"});
    if (_type=="tecelagem") array_push(recipes,{name:"Tecido misto",ingredients:[{type:"cotton",qty:1},{type:"feather",qty:2}],product:"fabric",qty:1,seconds:6,complexity:2,alt:"bio_industry",required_tech:"textile"});
    if (_type=="extrusora") array_push(recipes,{name:"Resina vegetal",ingredients:[{type:"cotton",qty:2},{type:"charcoal",qty:1}],product:"resin",qty:2,seconds:6,complexity:2,alt:"bio_industry",required_tech:"plants"});
    return recipes;
}

// Rede elétrica contextual: mesmas exceções das máquinas com slot de combustível.
function scr_uses_power(_type) {
    return _type != "" && !array_contains(["cabana_extracao","plantacao","curral","deposito","sell_box","replantadora","bridge","esteira","esteira_direita","esteira_esquerda","esteira_rapida","esteira_expressa","divisor","unificador"],_type);
}

// Tecnologia determinística: o dia é a única fonte de progresso; saves não exigem novos campos.
function scr_legacy_unlock_day(_type) {
    switch (_type) {
        case "divisor":
        case "unificador":
        case "extrator_mineral":
        case "triturador":
        case "fundicao":
        case "prensa":
        case "ore_iron":
        case "ore_copper":
        case "ore_coal":
        case "bar_iron":
        case "bar_copper":
        case "iron_plate":
        case "copper_plate":
        case "iron_wire":
        case "copper_wire":
        case "compactadora":
        case "reinforced_plank":
        case "briquette": return 2;
        case "fabrica":
        case "forno_ceramico":
        case "usinadora":
        case "ceramic":
        case "glass":
        case "gear":
        case "bearing":
        case "component":
        case "metalurgia":
        case "steel":
        case "alloy": return 3;
        case "gerador":
        case "poste":
        case "montadora":
        case "motor":
        case "circuit":
        case "extrusora":
        case "caldeiraria":
        case "resin":
        case "insulation":
        case "frame":
        case "pipe":
        case "esteira_rapida": return 4;
        case "painel_solar":
        case "acumulador":
        case "laboratorio":
        case "processor":
        case "fotolitografia":
        case "optical_fiber":
        case "sensor":
        case "eletrotecnica":
        case "coil":
        case "battery_cell": return 5;
        case "integrador":
        case "server":
        case "automacao":
        case "actuator":
        case "controller":
        case "estacao_manutencao": return 6;
        case "supercomputer":
        case "centro_dados":
        case "memory": return 7;
        case "data_core": return 8;
        case "repair_kit": case "bridge": case "sell_box": case "deposito":
        case "serraria": case "replantadora": case "esteira": case "esteira_direita":
        case "esteira_esquerda": case "carvoaria": case "plank": case "charcoal": return 1;
    }
    return 999999;
}
function scr_new_processor(_type) { return array_contains(["plantacao","cozinha","tecelagem","compactadora","metalurgia","extrusora","caldeiraria","eletrotecnica","automacao","quimica","eletrolise","montadora_avancada","fabrica_modulos","estruturas_leves","laboratorio_avancado","montadora_rapida","forno_eletrico","prensa_industrial","montadora_logistica"],_type); }
function scr_new_structure(_type) { return array_contains(["cabana_extracao","plantacao","curral","cozinha","tecelagem","compactadora","metalurgia","extrusora","caldeiraria","eletrotecnica","automacao","esteira_rapida","estacao_manutencao","quimica","eletrolise","montadora_avancada","fabrica_modulos","estruturas_leves","laboratorio_avancado","montadora_rapida","esteira_expressa","forno_eletrico","prensa_industrial","montadora_logistica"],_type); }
// Catálogo de pesquisa por escolha diária. Cada produto pertence a no máximo um pacote.
// IDs estáveis: novos pacotes devem ser acrescentados ao final.
function scr_tech_catalog() {
    return [
        {key:"mining",name:"Mineração e fundição",requires:[],summary:"Extrator, triturador e fundição",items:["extrator_mineral","triturador","fundicao","ore_iron","ore_copper","ore_coal","bar_iron","bar_copper"]},
        {key:"mechanics",name:"Mecânica e compactação",requires:["mining"],summary:"Chapas, engrenagens e fios",items:["prensa","usinadora","gear","bearing","iron_plate","copper_plate","iron_wire","copper_wire","compactadora","reinforced_plank","briquette"]},
        {key:"ceramics",name:"Cerâmica e vidro",requires:["mining"],summary:"Cerâmica e vidro",items:["forno_ceramico","ceramic","glass"]},
        {key:"automation1",name:"Automação básica",requires:["mechanics"],summary:"Fábrica de componentes",items:["fabrica","component"]},
        {key:"steelwork",name:"Siderurgia e estruturas",requires:["mechanics"],summary:"Aço, ligas e estruturas",items:["metalurgia","steel","alloy","caldeiraria","frame","pipe"]},
        {key:"logistics2",name:"Logística rápida",requires:["steelwork"],summary:"Esteiras rápidas e junções",items:["divisor","unificador","esteira_rapida"]},
        {key:"power",name:"Rede elétrica",requires:["automation1"],summary:"Geração e distribuição elétrica",items:["gerador","poste"]},
        {key:"electronics",name:"Eletrônica básica",requires:["automation1"],summary:"Motores e circuitos",items:["montadora","motor","circuit"]},
        {key:"chemistry",name:"Polímeros e química",requires:["steelwork","ceramics"],summary:"Resinas, plástico e borracha",items:["extrusora","resin","insulation","quimica","plastic","rubber"]},
        {key:"electricity2",name:"Eletrotécnica",requires:["power","chemistry"],summary:"Bobinas, baterias e cabos",items:["eletrotecnica","coil","battery_cell","eletrolise","electrolyte","insulated_wire"]},
        {key:"optics",name:"Óptica e sensores",requires:["electronics","ceramics"],summary:"Sensores e fibra óptica",items:["fotolitografia","optical_fiber","sensor"]},
        {key:"solar",name:"Energia solar",requires:["power","optics"],summary:"Energia solar e armazenamento",items:["painel_solar","acumulador"]},
        {key:"computing",name:"Computação",requires:["electronics"],summary:"Processadores e servidores",items:["laboratorio","processor","integrador","server"]},
        {key:"precision",name:"Automação de precisão",requires:["electricity2","electronics"],summary:"Controle e manutenção automática",items:["automacao","actuator","controller","estacao_manutencao"]},
        {key:"advanced_electronics",name:"Eletrônica avançada",requires:["precision"],summary:"Circuitos e motores avançados",items:["montadora_avancada","advanced_circuit","electric_motor"]},
        {key:"lightweight",name:"Materiais de alto desempenho",requires:["chemistry"],summary:"Estruturas leves e dissipadores",items:["estruturas_leves","light_structure","heat_sink"]},
        {key:"processing",name:"Processamento avançado",requires:["advanced_electronics","lightweight","computing"],summary:"Unidades e placas lógicas",items:["laboratorio_avancado","processing_unit","logic_board"]},
        {key:"modules",name:"Módulos",requires:["electronics","steelwork"],summary:"Módulos para máquinas",items:["fabrica_modulos","speed_module","efficiency_module","capacity_module","upgrade_wrench"]},
        {key:"express",name:"Logística expressa e montagem rápida",requires:["modules","logistics2","processing"],summary:"Esteiras expressas e montagem rápida",items:["montadora_rapida","esteira_expressa"]},
        {key:"advanced_comp",name:"Computação de alta capacidade",requires:["computing","optics"],summary:"Supercomputadores e centros de dados",items:["supercomputer","centro_dados","memory","data_core"]},
        {key:"electric_industry",name:"Indústria elétrica",requires:["power","steelwork","electronics"],summary:"Forno e prensa de alto rendimento",items:["forno_eletrico","prensa_industrial","reinforced_gear","busbar"]},
        {key:"industrial_logistics",name:"Produção de infraestrutura",requires:["logistics2","electronics"],summary:"Fabricação de infraestrutura",items:["montadora_logistica"]},
        {key:"animals",name:"Animais",requires:[],summary:"Fauna, bananas e cabana de extração",items:["cabana_extracao","cow","chicken","pig","monkey","banana","meat","leather","feather","egg","milk"]},
        {key:"plants",name:"Mais plantas",requires:[],summary:"Trigo, cenoura e algodão",items:["carrot","wheat","cotton"]},
        {key:"small_ores",name:"Mais minérios",requires:[],summary:"Coleta direta de minérios pequenos",items:[]},
        {key:"monkey_logistics",name:"Treinamento logístico",requires:["animals"],summary:"Macacos abastecem depósitos",items:[]},
        {key:"monkey_tools",name:"Ferramentas para macacos",requires:["animals","mechanics"],summary:"Coleta de árvores e pedras",items:["monkey_tool"]},
        {key:"monkey_industry",name:"Ajudantes industriais",requires:["monkey_logistics","monkey_tools"],summary:"Entrega direta a máquinas",items:[]},
        {key:"monkey_mastery",name:"Equipe treinada",requires:["monkey_industry"],summary:"Até 5 macacos por cabana",items:[]},
        {key:"farming",name:"Plantações",requires:["plants"],summary:"Cultivo renovável",items:["plantacao"]},
        {key:"husbandry",name:"Criação de animais",requires:["animals","plants"],summary:"Currais e produtos animais",items:["curral"]},
        {key:"food_processing",name:"Alimentação",requires:["animals","plants"],summary:"Cozinha e alimentos preparados",items:["cozinha","animal_feed","meal","bread","cheese"]},
        {key:"textile",name:"Produção têxtil",requires:["plants","animals","mechanics"],summary:"Tecidos, cordas e roupas",items:["tecelagem","fabric","clothing","rope"]}
    ];
}
function scr_craft_available(_type) {
    if (!instance_exists(obj_game)) return true;
    var _tier=scr_module_tier(_type);
    if (_tier>1) return obj_game.tech_has("modules") && obj_game.tech_has(scr_module_research(_tier));
    var _tech=obj_game.tech_for_item[$ _type];
    if (_tech==undefined) return true;
    return obj_game.tech_has(_tech) || (obj_game.technology_legacy_day>0 && scr_legacy_unlock_day(_type)<=obj_game.technology_legacy_day);
}
function scr_tech_name(_type) {
    if (!instance_exists(obj_game)) return "";
    var _tier=scr_module_tier(_type);
    if (_tier>1) return "Módulos + "+obj_game.tech_by_key[$ scr_module_research(_tier)].name;
    var _tech=obj_game.tech_for_item[$ _type];
    if (_tech==undefined) return "Oficina inicial";
    return obj_game.tech_by_key[$ _tech].name;
}
function scr_recipe_available(_owner,_product) {
    if (scr_craft_available(_product)) return true;
    // Apenas saves anteriores à progressão original mantêm receitas antigas nas máquinas.
    return instance_exists(obj_game) && obj_game.legacy_technology && scr_legacy_unlock_day(_product)<999999 && !scr_new_structure(_owner);
}

// Receitas alternativas em lote também exigem a pesquisa que as introduz.
function scr_industrial_recipe_ready(_owner,_recipe) {
    if (!scr_recipe_available(_owner,_recipe.product)) return false;
    var _alt=_recipe[$ "alt"];
    if (_alt==undefined) return true;
    if (!instance_exists(obj_game) || obj_game.upgrade_level(_alt)<=0) return false;
    var _required=_recipe[$ "required_tech"];
    if (_required!="" && !obj_game.tech_has(_required)) return false;
    return true;
}
function scr_manual_recipe_available(_recipe) {
    if (!scr_craft_available(_recipe.result)) return false;
    var _alt=_recipe[$ "alt"];
    if (_alt!=undefined) {
        if (!instance_exists(obj_game) || obj_game.upgrade_level(_alt)<=0) return false;
        var _tech=_recipe[$ "required_tech"];
        if (_tech!=undefined && _tech!="" && !obj_game.tech_has(_tech)) return false;
    }
    var _required=_recipe[$ "unlock_type"];
    return _required==undefined || scr_craft_available(_required);
}

// Perfis fixos por mundo. Valores compartilhados pelo jogo e pelo tooltip.
function scr_island_rules(_kind) {
    switch (_kind) {
        case "forest": return {spawn_speed:1.25,base_capacity:4,reserve_factor:0.7,rare_weight:1,rare_guarantee:3};
        case "mineral":
        case "stone": return {spawn_speed:0.8,base_capacity:4,reserve_factor:1.5,rare_weight:2.5,rare_guarantee:2};
        case "plants": return {spawn_speed:1.15,base_capacity:4,reserve_factor:1,rare_weight:1,rare_guarantee:3};
        case "fauna": return {spawn_speed:1.0,base_capacity:4,reserve_factor:1,rare_weight:1,rare_guarantee:3};
        case "fertile": return {spawn_speed:1.1,base_capacity:4,reserve_factor:0.8,rare_weight:0.8,rare_guarantee:4};
        case "highlands": return {spawn_speed:0.95,base_capacity:4,reserve_factor:1.25,rare_weight:1.8,rare_guarantee:3};
    }
    return {spawn_speed:1,base_capacity:4,reserve_factor:1,rare_weight:1,rare_guarantee:3};
}
// Canal de geração de um recurso natural: "resource" (madeira, pedra e minério), "food" (plantas) ou "animal" (fauna)
function scr_spawn_channel(_object) {
    switch (_object) {
        case obj_wild_banana:
        case obj_wild_carrot:
        case obj_wild_wheat:
        case obj_wild_cotton:
            return "food";
        case obj_wild_monkey:
        case obj_wild_cow:
        case obj_wild_chicken:
        case obj_wild_pig:
            return "animal";
    }
    return "resource";
}

// Texto do tooltip de cada ilha inicial: título e linhas {label, tone} (tone > 0 bônus, < 0 penalidade)
function scr_island_tooltip(_kind) {
    var _rules = scr_island_rules(_kind);
    var _title = _kind == "forest" ? "Ilha florestal" : (_kind == "stone" ? "Ilha rochosa" : (_kind == "fertile" ? "Ilha fértil" : (_kind == "highlands" ? "Terras altas" : "Ilha equilibrada")));
    var _lines = [
        {label: "Geração: " + string(round(_rules.spawn_speed * 100)) + "% da padrão", tone: _rules.spawn_speed > 1 ? 1 : (_rules.spawn_speed < 1 ? -1 : 0)},
        {label: "Capacidade base: 4 vagas por ilha (Leve: 6)", tone: 0},
        {label: "Reserva por jazida: " + string(round(150 * _rules.reserve_factor)) + " blocos", tone: _rules.reserve_factor > 1 ? 1 : (_rules.reserve_factor < 1 ? -1 : 0)},
        {label: "Peso de sorteio de jazidas: " + string(round(_rules.rare_weight * 100)) + "% do padrão", tone: _rules.rare_weight > 1 ? 1 : 0}
    ];
    if (_kind == "fertile") array_push(_lines, {label: "Ilha inicial mista; geração mais rápida.", tone: 1});
    if (_kind == "highlands") array_push(_lines, {label: "Ilha inicial mista; reservas minerais maiores.", tone: 1});
    if (_kind == "standard") array_push(_lines, {label: "Sem bônus ou penalidades.", tone: 0});
    if (_kind == "stone") array_push(_lines, {label: "Jazida após 2 gerações comuns, se houver vaga.", tone: 1});
    return {title: _title, lines: _lines};
}

// Texto do tooltip de cada economia
function scr_economy_tooltip(_kind) {
    var _tax = scr_economy_rules(_kind);
    var _hard = _kind == "industry" ? -1 : 0;
    return {
        title: _kind == "free" ? "Leve" : (_kind == "industry" ? "Industrial — difícil" : "Clássico"),
        lines: [
            {label: "Imposto inicial: " + string(_tax.base) + " moedas", tone: _hard},
            {label: "Crescimento inicial: +" + string(round((_tax.growth - 1) * 100)) + "% ao dia", tone: _hard},
            {label: "Depois de " + string(_tax.percent_limit) + ": +" + string(_tax.step_a) + " moedas/dia", tone: _hard},
            {label: "Depois de " + string(_tax.step_a_limit) + ": +" + string(_tax.step_b) + " moedas/dia", tone: _hard},
            {label: "Falhar no pagamento encerra a partida.", tone: 0}
        ]
    };
}

// Modificadores de mundo que o anfitrião liga na sala de espera (chave, nome e descrição); os efeitos ficam em world_mod_active
function world_mod_catalog() {
    static _catalog=[
        {key:"rush",name:"Corrida do ouro",lines:[{label:"Vendas: +25% de receita",tone:0},{label:"Imposto: +25%",tone:0},{label:"Vale a pena automatizar a venda.",tone:0}]},
        {key:"lean",name:"Ilhas magras",lines:[{label:"Recursos, comida e animais surgem 40% mais devagar",tone:0},{label:"Vendas: +15% de receita",tone:0},{label:"Cada item importa mais.",tone:0}]},
        {key:"wild",name:"Natureza selvagem",lines:[{label:"Comida e animais surgem 35% mais rápido",tone:0},{label:"Recursos naturais surgem 30% mais devagar",tone:0},{label:"Favorece agricultura e pecuária.",tone:0}]},
        {key:"deep",name:"Veios profundos",lines:[{label:"Jazidas guardam 60% mais blocos",tone:0},{label:"Recursos naturais surgem 20% mais devagar",tone:0},{label:"Favorece mineração e indústria.",tone:0}]},
        {key:"frontier",name:"Fronteira cara",lines:[{label:"Ilhas custam +50%",tone:0},{label:"Imposto: −10%",tone:0},{label:"Cada ilha precisa ser bem aproveitada.",tone:0}]},
        {key:"agrarian",name:"Mundo agrário",lines:[{label:"Cultivos, animais e pratos: +30% de receita",tone:0},{label:"Madeira e minérios: −10% de receita",tone:0},{label:"Favorece gastronomia e pecuária.",tone:0}]}
    ];
    return _catalog;
}
/// Verdadeiro quando o modificador está ligado no mundo atual (local, salvo ou combinado na sala).
function world_mod_on(_key) {
    if (!instance_exists(obj_game)) return false;
    return array_contains(obj_game.world_mods,_key);
}
function scr_biome_name(_biome) {
    switch (_biome) {
        case "forest": return "Floresta";
        case "mineral": return "Minério";
        case "plants": return "Plantas";
        case "fauna": return "Fauna";
    }
    return "Mista";
}
function scr_biome_color(_biome) {
    switch (_biome) {
        case "forest": return make_color_rgb(54,113,71);
        case "mineral": return make_color_rgb(126,133,141);
        case "plants": return make_color_rgb(139,165,73);
        case "fauna": return make_color_rgb(175,142,82);
    }
    return make_color_rgb(75,143,120);
}
function scr_biome_rules_at(_x,_y) {
    if (instance_exists(obj_game)) {
        var _sector=obj_game.land_at(floor(_x/64),floor(_y/64));
        if (_sector!=undefined && _sector.biome!="mixed") return scr_island_rules(_sector.biome);
    }
    return scr_current_island_rules();
}
function scr_current_island_rules() {
    return scr_island_rules(instance_exists(obj_game) ? obj_game.starting_scenario : "standard");
}
function scr_economy_rules(_kind) {
    switch (_kind) {
        case "free": return {base:5,growth:1.20,percent_limit:750,step_a:125,step_a_limit:1500,step_b:250};
        case "industry": return {base:25,growth:1.60,percent_limit:2000,step_a:750,step_a_limit:4000,step_b:1500};
    }
    return {base:15,growth:1.33,percent_limit:1500,step_a:400,step_a_limit:3000,step_b:800};
}

function scr_module_item(_slot,_tier=1) {
    var _base="";
    switch (_slot) {
        case 0: _base="capacity_module"; break;
        case 1: _base="speed_module"; break;
        case 2: _base="efficiency_module"; break;
    }
    if (_base=="" || _tier<1 || _tier>4) return "";
    return _tier==1 ? _base : _base+"_"+string(_tier);
}
function scr_module_tier(_type) {
    switch (_type) {
        case "capacity_module": case "speed_module": case "efficiency_module": return 1;
        case "capacity_module_2": case "speed_module_2": case "efficiency_module_2": return 2;
        case "capacity_module_3": case "speed_module_3": case "efficiency_module_3": return 3;
        case "capacity_module_4": case "speed_module_4": case "efficiency_module_4": return 4;
    }
    return 0;
}
function scr_module_research(_tier) {
    switch (_tier) {
        case 2: return "precision";
        case 3: return "advanced_electronics";
        case 4: return "processing";
    }
    return "modules";
}
// Produção dos recursos de superfície.
function scr_wild_yield(_object) {
    switch (_object) {
        case obj_wild_cow: return [{type:"meat",qty:3},{type:"leather",qty:1}];
        case obj_wild_chicken: return [{type:"meat",qty:1},{type:"feather",qty:2},{type:"egg",qty:1}];
        case obj_wild_pig: return [{type:"meat",qty:3}];
        case obj_wild_banana: return [{type:"banana",qty:3}];
        case obj_wild_carrot: return [{type:"carrot",qty:3}];
        case obj_wild_wheat: return [{type:"wheat",qty:3}];
        case obj_wild_cotton: return [{type:"cotton",qty:3}];
        case obj_wild_iron: return [{type:"ore_iron",qty:2}];
        case obj_wild_copper: return [{type:"ore_copper",qty:2}];
        case obj_wild_coal: return [{type:"ore_coal",qty:2}];
        case obj_wild_branch: return [{type:"log",qty:2}];
        case obj_wild_pebble: return [{type:"stone",qty:2}];
        case obj_tree: return [{type:"log",qty:4}];
        case obj_rock: return [{type:"stone",qty:2}];
    }
    return [];
}
function scr_wild_drop(_object,_x,_y) {
    var _loot=scr_wild_yield(_object);
    for (var _i=0;_i<array_length(_loot);_i++) {
        var _entry=_loot[_i];
        repeat (_entry.qty) scr_drop_item(_entry.type,_x+random_range(-8,8),_y+random_range(-8,8));
    }
}
function scr_wild_animal(_obj) {
    switch (_obj) {
        case obj_wild_monkey: return "monkey";
        case obj_wild_cow: return "cow";
        case obj_wild_chicken: return "chicken";
        case obj_wild_pig: return "pig";
    }
    return "";
}
function scr_worker_food(_type) {
    return array_contains(["banana","carrot","wheat","bread","meal"],_type);
}
function scr_pen_food(_type) {
    return array_contains(["wheat","carrot","animal_feed"],_type);
}


function scr_specialty_build(_kind) {
    if (array_contains(["replantadora","serraria","carvoaria","compactadora"],_kind)) return "wood";
    if (array_contains(["extrator_mineral","triturador","fundicao","forno_eletrico","prensa","prensa_industrial","metalurgia","forno_ceramico","usinadora"],_kind)) return "mineral";
    if (array_contains(["plantacao","cozinha","tecelagem"],_kind)) return "farm";
    if (array_contains(["cabana_extracao","curral"],_kind)) return "fauna";
    if (array_contains(["fabrica","montadora","montadora_avancada","montadora_rapida","laboratorio","laboratorio_avancado","integrador","fotolitografia","centro_dados","quimica","eletrolise","eletrotecnica","automacao","caldeiraria","extrusora","fabrica_modulos","estruturas_leves","montadora_logistica"],_kind)) return "industry";
    if (string_pos("esteira",_kind)==1 || array_contains(["divisor","unificador","deposito"],_kind)) return "logistics";
    return "";
}
function scr_specialty_item(_kind) {
    if (array_contains(["log","plank","charcoal","reinforced_plank","briquette"],_kind)) return "wood";
    if (array_contains(["stone","block_iron","block_copper","block_coal","ore_iron","ore_copper","ore_coal","bar_iron","bar_copper","iron_plate","copper_plate","iron_wire","copper_wire","steel","alloy","ceramic","glass","gear","bearing","reinforced_gear"],_kind)) return "mineral";
    if (array_contains(["banana","carrot","wheat","cotton","animal_feed","meal","bread","cheese","fabric","clothing","rope"],_kind)) return "farm";
    if (array_contains(["cow","chicken","pig","meat","leather","feather","egg","milk"],_kind)) return "fauna";
    if (array_contains(["component","motor","circuit","processor","server","supercomputer","optical_fiber","sensor","memory","data_core","frame","pipe","coil","battery_cell","actuator","controller","plastic","rubber","resin","insulation","electrolyte","insulated_wire","advanced_circuit","electric_motor","light_structure","heat_sink","processing_unit","logic_board","busbar"],_kind)) return "industry";
    return "";
}
function scr_specialty_tech(_kind) {
    if (array_contains([],_kind)) return "wood";
    if (array_contains(["mining","mechanics","ceramics","steelwork","small_ores","electric_industry"],_kind)) return "mineral";
    if (array_contains(["plants","farming","food_processing","textile"],_kind)) return "farm";
    if (array_contains(["animals","monkey_logistics","monkey_tools","monkey_industry","monkey_mastery","husbandry"],_kind)) return "fauna";
    if (array_contains(["automation1","electronics","chemistry","electricity2","optics","computing","precision","advanced_electronics","lightweight","processing","modules","advanced_comp","industrial_logistics"],_kind)) return "industry";
    if (array_contains(["logistics2","express","power","solar"],_kind)) return "logistics";
    return "";
}

function scr_manual_industrial_recipe(source,_machine,ri,label) {
    return {result:source.product,name:label,description:"Fabricação manual",seconds:source.seconds*2,category:"tools",result_qty:source.qty,cost:source.ingredients,recipe_key:_machine+":"+string(ri),alt:source[$ "alt"],required_tech:source[$ "required_tech"],unlock_type:_machine=="montadora_rapida" ? "montadora_rapida" : source.product};
}

function scr_bind_crafting(_owner, _spill = undefined) {
    _owner.craft_inventory_target = _owner;
    _owner.craft_spill = _spill;
    _owner.craft_queue = [];
    _owner.craft_queue_qty = 0;
    _owner.craft_orders={};
    _owner.craft_next_order=1;
    _owner.craft_max_cache={};
    _owner.craft_max_signature="";


    /// Quantidade total de um tipo de item no inventário
    _owner.count_item = method(_owner, function(_type) {
        var total = 0;
        for (var i = 0; i < array_length(inventory); i++) {
            var slot = inventory[i];
            if (slot != undefined && slot.type == _type) {
                total += slot.qty;
            }
        }
        return total;
    });

    /// Totais de estoque para atualizar a grade inteira sem varrer todos os slots por receita.
    _owner.inventory_totals = method(_owner, function() {
        var _totals = {};
        for (var _i=0;_i<array_length(inventory);_i++) {
            var _stack = inventory[_i];
            if (_stack == undefined) continue;
            var _previous = _totals[$ _stack.type];
            if (_previous == undefined) _previous = 0;
            _totals[$ _stack.type] = _previous+_stack.qty;
        }
        return _totals;
    });

    /// Quantos lotes podem ser fabricados; soma custos repetidos antes de dividir.
    _owner.get_max_craft = method(_owner, function(_recipe,_stock = undefined) {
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
    });

    /// Quantos itens de um tipo ainda cabem no inventário
    _owner.get_free_space = method(_owner, function(_type) {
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
    });

    /// Tira uma quantidade de um tipo de item do inventário
    _owner.remove_item = method(_owner, function(_type, _qty) {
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
    });

    /// Adiciona pedidos à fila e reserva os materiais imediatamente
    _owner.craft = method(_owner, function(_recipe,_times) {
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
    });
    _owner.craft_return_order = method(_owner, function(_id,_player) {
        var _order=craft_orders[$ _id];
        if (!is_struct(_order) || !instance_exists(_player)) return;
        var _keys=variable_struct_get_names(_order.pool);
        for (var _i=0;_i<array_length(_keys);_i++) {
            var _kind=_keys[_i];
            var _qty=_order.pool[$ _kind];
            if (_qty>0) scr_refund_item(_kind,_qty,_player.x,_player.y,craft_inventory_target,craft_spill);
        }
        variable_struct_remove(craft_orders,_id);
    });
    _owner.update_craft_queue = method(_owner, function(_player) {
        if (!instance_exists(_player) || array_length(craft_queue)==0) return;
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
                    cancel_craft_job(0,_player);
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
            repeat (_job.result_qty) scr_add_to_inventory(_job.type,craft_inventory_target);
        }
        if (instance_exists(obj_game) && !scr_lab_world_active() && !variable_struct_exists(building_objects,_job.type)) obj_game.record_production(_job.type,_job.result_qty);
        _job.qty-=1;
        craft_queue_qty-=1;
        if (_job.qty<=0) {
            array_delete(craft_queue,0,1);
            if (is_string(_id) && (array_length(craft_queue)==0 || craft_queue[0][$ "order_id"]!=_id)) craft_return_order(_id,_player);
        } else _job.remaining=_job.duration;
    });
    _owner.cancel_craft_job = method(_owner, function(_index,_player) {
        if (_index<0 || _index>=array_length(craft_queue) || !instance_exists(_player)) return false;
        var _job=craft_queue[_index];
        var _id=_job[$ "order_id"];
        if (is_string(_id)) {
            // Cancelar qualquer dependência cancela o pedido inteiro, preservando produtos já feitos.
            for (var _i=array_length(craft_queue)-1;_i>=0;_i--) {
                if (craft_queue[_i][$ "order_id"]!=_id) continue;
                craft_queue_qty-=craft_queue[_i].qty;
                array_delete(craft_queue,_i,1);
            }
            craft_return_order(_id,_player);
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
            for (var _i=0;_i<array_length(_costs);_i++) scr_refund_item(_costs[_i].type,_costs[_i].qty*_job.qty,_player.x,_player.y,craft_inventory_target,craft_spill);
        }
        if (instance_exists(obj_game)) obj_game.show_notice("Pedido cancelado; estoque reservado devolvido");
        return true;
    });
}

// Planejador transacional. O estoque real não é alterado durante a busca.
// Usa materiais existentes antes de produzir, reutiliza sobras de lotes e ordena dependências.
function scr_craft_amount(_stock,_kind) {
    var _n=_stock[$ _kind];
    return _n==undefined ? 0 : _n;
}
function scr_craft_copy(_stock) {
    var _out={};
    var _keys=variable_struct_get_names(_stock);
    for (var _i=0;_i<array_length(_keys);_i++) _out[$ _keys[_i]]=_stock[$ _keys[_i]];
    return _out;
}
function scr_craft_clone(_plan) {
    var _jobs=[];
    for (var _i=0;_i<array_length(_plan.jobs);_i++) array_push(_jobs,_plan.jobs[_i]);
    return {stock:scr_craft_copy(_plan.stock),reserved:scr_craft_copy(_plan.reserved),surplus:scr_craft_copy(_plan.surplus),jobs:_jobs};
}
function scr_craft_require(_plan,_kind,_qty,_index,_path) {
    var _take=min(_qty,scr_craft_amount(_plan.stock,_kind));
    if (_take>0) {
        _plan.stock[$ _kind]-=_take;
        _plan.reserved[$ _kind]=scr_craft_amount(_plan.reserved,_kind)+_take;
        _qty-=_take;
    }
    _take=min(_qty,scr_craft_amount(_plan.surplus,_kind));
    if (_take>0) { _plan.surplus[$ _kind]-=_take; _qty-=_take; }
    if (_qty<=0) return _plan;
    if (array_contains(_path,_kind) || array_length(_path)>=48) return undefined;
    var _recipes=_index[$ _kind];
    if (!is_array(_recipes)) return undefined;
    for (var _i=0;_i<array_length(_recipes);_i++) {
        var _rec=_recipes[_i];
        if (!scr_manual_recipe_available(_rec) || _rec.result_qty<=0) continue;
        var _lots=ceil(_qty/_rec.result_qty);
        // Não copiar o plano inteiro quando há apenas uma receita possível.
        var _trial=array_length(_recipes)==1 ? _plan : scr_craft_clone(_plan);
        _trial=scr_craft_expand(_trial,_rec,_lots,_index,_path);
        if (_trial==undefined) continue;
        _trial.surplus[$ _kind]=scr_craft_amount(_trial.surplus,_kind)-_qty;
        return _trial;
    }
    return undefined;
}
function scr_craft_expand(_plan,_recipe,_lots,_index,_path) {
    if (_lots<=0 || _lots>100000 || array_length(_plan.jobs)>=2048 || !scr_manual_recipe_available(_recipe)) return undefined;
    var _next=array_concat(_path,[_recipe.result]);
    for (var _i=0;_i<array_length(_recipe.cost);_i++) {
        var _cost=_recipe.cost[_i];
        if (_cost.qty<=0) return undefined;
        _plan=scr_craft_require(_plan,_cost.type,_cost.qty*_lots,_index,_next);
        if (_plan==undefined) return undefined;
    }
    array_push(_plan.jobs,{recipe:_recipe,lots:_lots});
    _plan.surplus[$ _recipe.result]=scr_craft_amount(_plan.surplus,_recipe.result)+_recipe.result_qty*_lots;
    return _plan;
}
function scr_craft_plan(_recipe,_lots,_stock,_index) {
    if (!scr_manual_recipe_available(_recipe) || _lots<1 || _lots>999) return undefined;
    var _plan={stock:scr_craft_copy(_stock),reserved:{},surplus:{},jobs:[]};
    return scr_craft_expand(_plan,_recipe,_lots,_index,[]);
}
