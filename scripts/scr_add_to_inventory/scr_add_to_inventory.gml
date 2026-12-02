#macro BRIDGE_PLANK_COST 5

#macro ITEM_STACK_LIMIT 50

/// @desc Adiciona 1 item ao inventário: empilha num slot do mesmo tipo ou usa o primeiro slot vazio.
/// @param {String} _item_type Tipo do item (ex.: "log", "stone")
/// @returns {Bool} true se o item foi adicionado; false se o inventário está cheio
function scr_add_to_inventory(_item_type) {
    var gui = instance_find(obj_draw_GUI, 0);
    if (gui == noone) return false;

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
function scr_refund_item(_type, _qty, _x, _y) {
    repeat (_qty) {
        if (!scr_add_to_inventory(_type)) scr_drop_item(_type,_x,_y,true);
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
        || _type == "extrator_mineral" || _type == "colhedora" || _type == "pedreira" || _type == "carvoaria"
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
    return recipes;
}

// Rede elétrica contextual: mesmas exceções das máquinas com slot de combustível.
function scr_uses_power(_type) {
    return _type != "" && !array_contains(["deposito","sell_box","replantadora","bridge"],_type);
}

// Tecnologia determinística: o dia é a única fonte de progresso; saves não exigem novos campos.
function scr_unlock_day(_type) {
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
        case "colhedora":
        case "pedreira":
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
    }
    return 1;
}
function scr_new_processor(_type) { return array_contains(["compactadora","metalurgia","extrusora","caldeiraria","eletrotecnica","automacao"],_type); }
function scr_new_structure(_type) { return array_contains(["compactadora","metalurgia","extrusora","caldeiraria","eletrotecnica","automacao","esteira_rapida","estacao_manutencao"],_type); }
function scr_tech_stage(_day) {
    var _stages = ["Oficina inicial","Metalurgia básica","Materiais industriais","Automação elétrica","Eletrônica","Precisão e manutenção","Computação avançada","Indústria completa"];
    return _stages[clamp(floor(_day)-1,0,array_length(_stages)-1)];
}

// A fabricação manual é sempre limitada pelo dia; máquinas legadas mantêm as receitas antigas.
function scr_recipe_available(_owner,_product) {
    if (!instance_exists(obj_game)) return true;
    if (obj_game.day >= scr_unlock_day(_product)) return true;
    return obj_game.legacy_technology && !scr_new_structure(_owner);
}
function scr_tech_description(_day) {
    var _labels=["Madeira, carvão vegetal, esteiras e reparos","Minérios, fundição, prensa e compactadora","Aço, ligas, vidro, engrenagens e componentes","Energia elétrica, estruturas e esteiras rápidas","Processadores, bobinas, sensores e energia solar","Servidores, controladores e manutenção automática","Memória e supercomputadores","Núcleos de dados"];
    if (_day>8) return "Todas as tecnologias disponíveis.";
    return _labels[clamp(floor(_day)-1,0,7)];
}
