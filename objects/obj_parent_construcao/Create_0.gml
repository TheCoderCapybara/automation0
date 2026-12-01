// Construções usam a grade de 32x32; não centraliza no tile de terreno de 64x64
// O posicionamento já passa o centro da área ocupada e suas dimensões
if (!variable_instance_exists(id, "grid_w")) grid_w = 1;
if (!variable_instance_exists(id, "grid_h")) grid_h = 1;

// A fabricação ocorre no inventário; o posicionamento no mapa é instantâneo.
// As construções de verdade (replantadora etc.) são filhas deste objeto e só definem o sprite e o que fazem pronta.
// Ordem de desenho pela base: quanto mais embaixo na tela, mais na frente (depth = -base da máscara)
depth = -bbox_bottom;

// Construção
build_time = 5 * game_get_speed(gamespeed_fps);  // Mantido para compatibilidade com saves
build_progress = build_time;
is_built = true;
access_range = 384;      // Distância máxima para acessar o inventário
build_range = 96;        // Distância máxima do jogador para construir (o tile ao lado, contando a diagonal)
player_near = false;     // true enquanto o jogador está ao alcance

// Vida da construção
hp_max = 100;
hp = hp_max;
health_bar_duration = 120;
select_start = -1;

// Estado industrial
input_slots = array_create(0);
output_slots = array_create(0);
is_belt = string_pos("esteira", item_type) == 1 || item_type == "divisor" || item_type == "unificador";
route_next = 0;
route_input = 0;
route_output = 0;
port_owner = noone;
footprint_owner = noone;
active_recipe = -1;
recipe_mode = 0; // 0 = placas, 1 = fios (prensa)
export_enabled = false; // Depósitos podem alimentar linhas sob comando.
research_channel = -1; // Caixa de venda: -1 comercial, demais programas de pesquisa.
export_filter = "";
export_reserve = 0;
supply_cursor = 0;
module_speed = 0;
module_efficiency = 0;
module_limit = 12;
module_supported = function() {
    return is_belt || is_extractor || is_harvester || array_length(industrial_recipes) > 0 || item_type == "gerador";
};
module_cost = function(_kind,_level) {
    var types = _kind == "speed" ? ["gear","bearing","memory","data_core"] : ["ceramic","sensor","memory","data_core"];
    return {type:types[min(3,floor(_level/3))],qty:2+(_level mod 3)};
};
module_upgrade = function(_kind) {
    if (!module_supported() || !instance_exists(obj_draw_GUI) || !instance_exists(obj_game)) return false;
    var level = _kind == "speed" ? module_speed : module_efficiency;
    if (level >= module_limit) { obj_game.show_notice("Módulo no nível máximo"); return false; }
    var cost = module_cost(_kind,level);
    if (obj_draw_GUI.count_item(cost.type) < cost.qty) {
        obj_game.show_notice("Necessário: "+string(cost.qty)+" "+obj_draw_GUI.item_names[$ cost.type]);
        return false;
    }
    obj_draw_GUI.remove_item(cost.type,cost.qty);
    if (_kind == "speed") module_speed += 1; else module_efficiency += 1;
    generator_capacity = 4+module_speed;
    obj_game.show_notice("Módulo "+(_kind == "speed" ? "de velocidade" : "de eficiência")+" N"+string(level+1));
    return true;
};
local_speed = function() { return 1+0.15*module_speed; };
local_efficiency = function() { return 1+0.15*module_efficiency; };

filter_type = ""; // Divisor sem filtro alterna as duas saídas.
produced_total = 0;
industrial_frames = 0;

// Receitas: ingredientes de tipos distintos, produto único e complexidade
industrial_recipes = [];
if (item_type == "serraria") {
    array_push(industrial_recipes, { name: "Tábuas", ingredients: [{type:"log",qty:1}], product:"plank", qty:2, seconds:2, complexity:1 });
}
if (item_type == "triturador") array_push(industrial_recipes, {name:"Trituração", ingredients:[{type:"block_iron",qty:1}], product:"ore_iron", qty:2, seconds:3, complexity:1});
if (item_type == "fundicao") array_push(industrial_recipes, {name:"Barra de ferro", ingredients:[{type:"ore_iron",qty:2}], product:"bar_iron", qty:1, seconds:4, complexity:1});
if (item_type == "triturador") array_push(industrial_recipes, {name:"Trituração", ingredients:[{type:"block_copper",qty:1}], product:"ore_copper", qty:2, seconds:3, complexity:1});
if (item_type == "fundicao") array_push(industrial_recipes, {name:"Barra de cobre", ingredients:[{type:"ore_copper",qty:2}], product:"bar_copper", qty:1, seconds:4, complexity:1});
if (item_type == "triturador") array_push(industrial_recipes, {name:"Trituração", ingredients:[{type:"block_coal",qty:1}], product:"ore_coal", qty:2, seconds:3, complexity:1});
if (item_type == "prensa") array_push(industrial_recipes, {name:"Chapa de ferro", ingredients:[{type:"bar_iron",qty:1}], product:"iron_plate", qty:2, seconds:3, complexity:1});
if (item_type == "prensa") array_push(industrial_recipes, {name:"Fio de cobre", ingredients:[{type:"bar_copper",qty:1}], product:"copper_wire", qty:2, seconds:3, complexity:1});
if (item_type == "fabrica") array_push(industrial_recipes, {name:"Componente industrial", ingredients:[{type:"iron_plate",qty:1},{type:"copper_wire",qty:1}], product:"component", qty:1, seconds:5, complexity:2});
if (item_type == "prensa") array_push(industrial_recipes, {name:"Chapa de cobre", ingredients:[{type:"bar_copper",qty:1}], product:"copper_plate", qty:2, seconds:3, complexity:1});
if (item_type == "prensa") array_push(industrial_recipes, {name:"Fio de ferro", ingredients:[{type:"bar_iron",qty:1}], product:"iron_wire", qty:2, seconds:3, complexity:1});
if (item_type == "fabrica") array_push(industrial_recipes, {name:"Componente industrial", ingredients:[{type:"copper_plate",qty:1},{type:"iron_wire",qty:1}], product:"component", qty:1, seconds:5, complexity:2});
if (item_type == "carvoaria") array_push(industrial_recipes,{name:"Carvão vegetal",ingredients:[{type:"log",qty:2}],product:"charcoal",qty:1,seconds:3,complexity:1});
if (item_type == "montadora") array_push(industrial_recipes,{name:"Motor",ingredients:[{type:"component",qty:1},{type:"bar_iron",qty:1},{type:"copper_wire",qty:2}],product:"motor",qty:1,seconds:5,complexity:3});
if (item_type == "montadora") array_push(industrial_recipes,{name:"Circuito",ingredients:[{type:"component",qty:1},{type:"copper_plate",qty:2},{type:"iron_wire",qty:2}],product:"circuit",qty:1,seconds:5,complexity:3});
if (item_type == "laboratorio") array_push(industrial_recipes,{name:"Processador",ingredients:[{type:"circuit",qty:2},{type:"component",qty:1},{type:"bar_copper",qty:1}],product:"processor",qty:1,seconds:8,complexity:4});
if (item_type == "integrador") array_push(industrial_recipes,{name:"Servidor",ingredients:[{type:"processor",qty:2},{type:"motor",qty:1},{type:"component",qty:2}],product:"server",qty:1,seconds:12,complexity:5});
if (item_type == "integrador") array_push(industrial_recipes,{name:"Supercomputador",ingredients:[{type:"server",qty:4},{type:"processor",qty:6},{type:"motor",qty:4},{type:"component",qty:8}],product:"supercomputer",qty:1,seconds:30,complexity:6});
if (item_type == "forno_ceramico") array_push(industrial_recipes,{name:"Cerâmica",ingredients:[{type:"stone",qty:3}],product:"ceramic",qty:2,seconds:4,complexity:3});
if (item_type == "forno_ceramico") array_push(industrial_recipes,{name:"Vidro",ingredients:[{type:"stone",qty:2}],product:"glass",qty:1,seconds:4,complexity:3});
if (item_type == "usinadora") array_push(industrial_recipes,{name:"Engrenagem",ingredients:[{type:"bar_iron",qty:1}],product:"gear",qty:2,seconds:3,complexity:3});
if (item_type == "usinadora") array_push(industrial_recipes,{name:"Rolamento",ingredients:[{type:"gear",qty:2},{type:"copper_plate",qty:1}],product:"bearing",qty:1,seconds:5,complexity:3});
if (item_type == "fotolitografia") array_push(industrial_recipes,{name:"Fibra óptica",ingredients:[{type:"glass",qty:1},{type:"copper_wire",qty:1}],product:"optical_fiber",qty:2,seconds:5,complexity:3});
if (item_type == "fotolitografia") array_push(industrial_recipes,{name:"Sensor óptico",ingredients:[{type:"circuit",qty:1},{type:"optical_fiber",qty:2},{type:"ceramic",qty:1}],product:"sensor",qty:1,seconds:8,complexity:3});
if (item_type == "centro_dados") array_push(industrial_recipes,{name:"Módulo de memória",ingredients:[{type:"processor",qty:1},{type:"optical_fiber",qty:2},{type:"ceramic",qty:2}],product:"memory",qty:1,seconds:10,complexity:3});
if (item_type == "centro_dados") array_push(industrial_recipes,{name:"Núcleo de dados",ingredients:[{type:"supercomputer",qty:1},{type:"memory",qty:4},{type:"sensor",qty:4},{type:"bearing",qty:4}],product:"data_core",qty:1,seconds:35,complexity:3});
is_harvester = item_type == "colhedora" || item_type == "pedreira";
harvest_object = item_type == "colhedora" ? obj_tree : obj_rock;
harvest_product = item_type == "colhedora" ? "log" : "stone";
harvest_qty = item_type == "colhedora" ? 4 : 2;
harvest_time = 4 * game_get_speed(gamespeed_fps);
harvest_range = 112;
harvest_target = noone;
find_harvest_target = function() {
    if (instance_exists(harvest_target) && harvest_target.hp > 0
        && point_distance(x,y,harvest_target.x,harvest_target.y) <= harvest_range) return harvest_target;
    if (harvest_target != noone) machine_timer = 0;
    harvest_target = noone;
    var best = harvest_range;
    with (harvest_object) {
        var distance = point_distance(x,y,other.x,other.y);
        if (hp > 0 && distance <= best) {
            best = distance;
            other.harvest_target = id;
        }
    }
    return harvest_target;
};
is_extractor = item_type == "extrator_mineral";
deposit_target = noone;
deposit_checked = false;
extraction_time = 3 * game_get_speed(gamespeed_fps);
belt_turn = 0;
if (item_type == "esteira_direita") belt_turn = -90;
if (item_type == "esteira_esquerda") belt_turn = 90;
// Combustível separado dos ingredientes, inclusive nas esteiras.
has_fuel_slot = item_type != "deposito" && item_type != "sell_box" && item_type != "replantadora" && item_type != "poste";
fuel_slot = undefined;
if (item_type == "deposito") input_slots = array_create(10, undefined);
if (item_type == "serraria") {
    input_slots = array_create(2, undefined);
    output_slots = array_create(2, undefined);
} else if (array_length(industrial_recipes) > 0) {
    input_slots = array_create(5, undefined);
    output_slots = array_create(5, undefined);
}
if (is_extractor || is_harvester) output_slots = array_create(5, undefined);
machine_timer = 0;
find_planted_tree = function() {
    var tree = noone;
    with (obj_tree) {
        if (x == other.x && (y == other.y || y == other.y + 12)) tree = id;
    }
    return tree;
};
output_timer = 0;
production_time = 2 * game_get_speed(gamespeed_fps);
production_qty = 2;
output_interval = max(1, production_time / (production_qty * 2));
belt_item = "";
belt_progress = 0;
fuel_timer = 0;
fuel_duration = 10 * game_get_speed(gamespeed_fps);

// Tronco: 10 segundos; tábua: 5 segundos; carvão: 20 segundos.
get_fuel_duration = function(_type) {
    var seconds = 10;
    if (_type == "plank") seconds = 5;
    if (_type == "ore_coal") seconds = 20;
    if (_type == "charcoal") seconds = 15;
    if (instance_exists(obj_game)) seconds *= obj_game.upgrade_factor("fuel",0.15);
    return round(seconds * game_get_speed(gamespeed_fps));
};
port_angle = 0;
if (variable_instance_exists(id, "initial_angle")) port_angle = initial_angle;

is_fuel = function(_type) {
    return _type == "log" || _type == "plank" || _type == "ore_coal" || _type == "charcoal";
};

// Modos de produção: famílias existentes e seletores de duas receitas.
recipe_mode_count = function() {
    if (item_type == "prensa" || item_type == "montadora" || item_type == "integrador"
        || item_type == "forno_ceramico" || item_type == "usinadora" || item_type == "fotolitografia" || item_type == "centro_dados") return 2;
    return 0;
};
recipe_mode_name = function(_mode) {
    if (item_type == "prensa") return _mode == 0 ? "Placas" : "Fios";
    if (item_type == "montadora") return _mode == 0 ? "Motores" : "Circuitos";
    if (item_type == "integrador") return _mode == 0 ? "Servidores" : "Supercomp.";
    if (item_type == "forno_ceramico") return _mode == 0 ? "Cerâmica" : "Vidro";
    if (item_type == "usinadora") return _mode == 0 ? "Engrenagens" : "Rolamentos";
    if (item_type == "fotolitografia") return _mode == 0 ? "Fibra óptica" : "Sensores";
    if (item_type == "centro_dados") return _mode == 0 ? "Memória" : "Núcleo";
    return "";
};
recipe_allowed = function(_recipe) {
    if (item_type == "forno_ceramico" || item_type == "usinadora" || item_type == "fotolitografia" || item_type == "centro_dados") {
        return _recipe.product == industrial_recipes[clamp(recipe_mode,0,1)].product;
    }
    if (item_type == "montadora") return _recipe.product == (recipe_mode == 0 ? "motor" : "circuit");
    if (item_type == "integrador") return _recipe.product == (recipe_mode == 0 ? "server" : "supercomputer");
    if (item_type != "prensa") return true;
    if (recipe_mode == 1) return string_pos("_wire", _recipe.product) > 0;
    return string_pos("_plate", _recipe.product) > 0;
};

// Consumo local sem consultar a rede: usado também pelo gerador.
burn_fuel = function() {
    if (!has_fuel_slot) return true;
    if (fuel_timer <= 0 && fuel_slot != undefined && is_fuel(fuel_slot.type)) {
        fuel_duration = get_fuel_duration(fuel_slot.type);
        fuel_slot.qty -= 1;
        if (fuel_slot.qty <= 0) fuel_slot = undefined;
        fuel_timer = fuel_duration;
    }
    if (fuel_timer <= 0) return false;
    fuel_timer = max(0,fuel_timer-1/local_efficiency());
    return true;
};

// Energia elétrica é opcional; o combustível local é a reserva.
power_revision_seen = -1;
power_candidates = [];
power_component = -1;
generator_epoch = -1;
generator_load = 0;
generator_capacity = 4;
generator_online = false;
last_grid_frame = -100;
belt_ready = false;
provide_power = function(_frame) {
    if (generator_epoch != _frame) {
        generator_epoch = _frame;
        generator_load = 0;
        generator_online = burn_fuel();
    }
    if (!generator_online || generator_load >= generator_capacity) return false;
    generator_load += 1;
    return true;
};
use_fuel = function() {
    if (!has_fuel_slot) return true;
    if (item_type != "gerador" && instance_exists(obj_game) && obj_game.request_power(id)) {
        last_grid_frame = obj_game.power_frame;
        return true;
    }
    return burn_fuel();
};
grid_powered = function() {
    return instance_exists(obj_game) && obj_game.power_frame-last_grid_frame <= 1;
};
energy_available = function() { return grid_powered() || fuel_timer > 0 || fuel_slot != undefined; };

// Combustível nunca participa dos ingredientes da receita.
fuel_space = function(_type) {
    if (!has_fuel_slot || !is_fuel(_type)) return 0;
    if (fuel_slot == undefined) return ITEM_STACK_LIMIT;
    if (fuel_slot.type != _type) return 0;
    return max(0, ITEM_STACK_LIMIT - fuel_slot.qty);
};
put_fuel = function(_type) {
    if (fuel_space(_type) <= 0) return false;
    if (fuel_slot == undefined) fuel_slot = {type: _type, qty: 1};
    else fuel_slot.qty += 1;
    return true;
};

// Insere uma unidade em um inventário industrial
put_item = function(_type, _output) {
    var slots = input_slots;
    if (_output) slots = output_slots;
    if (!_output && item_type == "sell_box") {
        if (!instance_exists(obj_game)) return false;
        if (research_channel >= 0) return obj_game.research_submit(research_channel,_type,1) == 1;
        return obj_game.sell_item(_type,1,true) > 0;
    }
    if (!_output && !accept_input(_type)) return put_fuel(_type);
    for (var i = 0; i < array_length(slots); i++) {
        if (slots[i] != undefined && slots[i].type == _type && slots[i].qty < ITEM_STACK_LIMIT) {
            slots[i].qty += 1;
            return true;
        }
    }
    for (var i = 0; i < array_length(slots); i++) {
        if (slots[i] == undefined) {
            slots[i] = { type: _type, qty: 1 };
            if (_output) output_slots = slots; else input_slots = slots;
            return true;
        }
    }
    if (!_output) return put_fuel(_type);
    return false;
};

// Cada porta ocupa exatamente uma célula da grade.
// Na direção inicial, a linha superior liga a entrada à saída.
get_port = function(_output) {
    var dir = port_angle;
    var px = 0;
    var py = 0;
    if (grid_w == 2 && grid_h == 2) {
        px = -16;
        if (_output) px = 16;
        py = -16;
    }
    return {
        x: round(x + px * dcos(dir) + py * dsin(dir)),
        y: round(y - px * dsin(dir) + py * dcos(dir))
    };
};

// A direção de saída pode diferir da entrada nas curvas
get_port_angle = function(_output) {
    if (_output) return (port_angle + belt_turn + 360) mod 360;
    return port_angle;
};

// Portas adicionais: divisor sai à direita; unificador recebe pela lateral inferior
port_count = function(_output) {
    if (item_type == "serraria" || item_type == "replantadora" || item_type == "poste") return 0;
    if (_output && (item_type == "sell_box" || item_type == "gerador")) return 0;
    if (!_output && (is_extractor || is_harvester)) return 0;
    if (_output && item_type == "divisor") return 2;
    if (!_output && item_type == "unificador") return 2;
    return 1;
};
route_angle = function(_output, _index) {
    var dir = get_port_angle(_output);
    if (_index == 1) {
        if (_output) dir -= 90;
        else dir += 90;
    }
    return (dir + 360) mod 360;
};
port_key = function(_output, _x, _y, _dir) {
    return string(_output) + ":" + string(round(_x)) + ":" + string(round(_y)) + ":" + string(_dir);
};

// Registra apenas quando a construção fica pronta ou o controlador muda
register_ports = function() {
    if (instance_exists(port_owner)) return;
    var gui = instance_find(obj_draw_GUI,0);
    if (gui == noone) return;
    port_owner = gui;
    if (is_belt) gui.belt_index[$ string(round(x))+":"+string(round(y))] = id;
    for (var side = 0; side < 2; side++) {
        var out = side == 1;
        var port = get_port(out);
        for (var i = 0; i < port_count(out); i++) {
            var key = port_key(out,port.x,port.y,route_angle(out,i));
            gui.port_index[$ key] = id;
        }
    }
};
unregister_ports = function() {
    if (!instance_exists(port_owner)) return;
    if (is_belt) {
        var key = string(round(x))+":"+string(round(y));
        if (port_owner.belt_index[$ key] == id) variable_struct_remove(port_owner.belt_index,key);
    }
    for (var side = 0; side < 2; side++) {
        var out = side == 1;
        var port = get_port(out);
        for (var i = 0; i < port_count(out); i++) {
            var key = port_key(out,port.x,port.y,route_angle(out,i));
            if (port_owner.port_index[$ key] == id) variable_struct_remove(port_owner.port_index,key);
        }
    }
    port_owner = noone;
};
get_route = function(_output, _index) {
    if (_index >= port_count(_output) || !instance_exists(port_owner)) return noone;
    var port = get_port(_output);
    var dir = route_angle(_output,_index);
    var dist = 32;
    if (!_output) dist = -32;
    var tx = round(port.x + lengthdir_x(dist,dir));
    var ty = round(port.y + lengthdir_y(dist,dir));
    var key = port_key(!_output,tx,ty,dir);
    var target = port_owner.port_index[$ key];
    if (target == undefined || !instance_exists(target)) return noone;
    if (!target.is_built || target.hp <= 0 || target == id) return noone;
    var candidate = target.get_port(!_output);
    if (candidate.x != tx || candidate.y != ty) return noone;
    for (var i = 0; i < target.port_count(!_output); i++) {
        if (target.route_angle(!_output,i) == dir) return target;
    }
    return noone;
};
get_connection = function(_output) { return get_route(_output,0); };

accept_input = function(_type) {
    if (is_belt) return false;
    if (is_extractor || is_harvester) return false;
    if (item_type == "deposito") return true;
    for (var i = 0; i < array_length(industrial_recipes); i++) {
        if (!recipe_allowed(industrial_recipes[i])) continue;
        var ingredients = industrial_recipes[i].ingredients;
        for (var j = 0; j < array_length(ingredients); j++) {
            if (ingredients[j].type == _type) return true;
        }
    }
    return false;
};
has_ingredients = function(_recipe) {
    for (var i = 0; i < array_length(_recipe.ingredients); i++) {
        var ingredient = _recipe.ingredients[i];
        var qty = 0;
        for (var j = 0; j < array_length(input_slots); j++) {
            var entry = input_slots[j];
            if (entry != undefined && entry.type == ingredient.type) qty += entry.qty;
        }
        if (qty < ingredient.qty) return false;
    }
    return true;
};
slot_space = function(_slots, _type) {
    var space = 0;
    for (var i = 0; i < array_length(_slots); i++) {
        var entry = _slots[i];
        if (entry == undefined) space += ITEM_STACK_LIMIT;
        else if (entry.type == _type) space += ITEM_STACK_LIMIT - entry.qty;
    }
    return space;
};
output_space = function(_type) { return slot_space(output_slots,_type); };
consume_recipe = function(_recipe) {
    for (var i = 0; i < array_length(_recipe.ingredients); i++) {
        var ingredient = _recipe.ingredients[i];
        var left = ingredient.qty;
        for (var j = 0; j < array_length(input_slots) && left > 0; j++) {
            var entry = input_slots[j];
            if (entry == undefined || entry.type != ingredient.type) continue;
            var amount = min(left,entry.qty);
            entry.qty -= amount;
            left -= amount;
            if (entry.qty <= 0) input_slots[j] = undefined;
        }
    }
    repeat (_recipe.qty) put_item(_recipe.product,true);
    produced_total += _recipe.qty;
    if (instance_exists(obj_game)) obj_game.record_production(_recipe.product,_recipe.qty);
};
can_receive_cargo = function(_type) {
    if (is_belt) return belt_item == "" && (belt_ready || energy_available());
    if (item_type == "sell_box") {
        if (!instance_exists(obj_game)) return false;
        if (research_channel >= 0) return obj_game.research_accept(research_channel,_type);
        return obj_game.get_item_price(_type) != undefined;
    }
    if (accept_input(_type) && slot_space(input_slots,_type) > 0) return true;
    return fuel_space(_type) > 0;
};
choose_route = function() {
    var count = port_count(true);
    if (item_type == "divisor" && filter_type != "") {
        var idx = belt_item == filter_type ? 0 : 1;
        var target = get_route(true,idx);
        if (target != noone && target.can_receive_cargo(belt_item)) return idx;
        return -1;
    }
    for (var k = 0; k < count; k++) {
        var idx = (route_next+k) mod count;
        var target = get_route(true,idx);
        if (target != noone && target.can_receive_cargo(belt_item)) return idx;
    }
    return -1;
};
finish_transfer = function(_index) {
    belt_item = "";
    belt_progress = 0;
    route_input = 0;
    route_output = 0;
    if (item_type == "divisor") route_next = (_index+1) mod port_count(true);
};

// Saída controlável de depósitos; as máquinas usam seu buffer de produtos.
get_supply_slots = function() {
    if (item_type == "deposito") return export_enabled ? input_slots : [];
    return output_slots;
};
supply_allowed = function(_index) {
    var slots = get_supply_slots();
    if (_index < 0 || _index >= array_length(slots) || slots[_index] == undefined) return false;
    if (item_type != "deposito") return true;
    var entry = slots[_index];
    if (export_filter != "" && entry.type != export_filter) return false;
    if (export_reserve <= 0) return true;
    var total = 0;
    for (var i=0; i<array_length(input_slots); i++) {
        if (input_slots[i] != undefined && input_slots[i].type == entry.type) total += input_slots[i].qty;
    }
    return total > export_reserve;
};
take_supply = function(_index) {
    if (!supply_allowed(_index)) return "";
    supply_cursor = (_index+1) mod array_length(get_supply_slots());
    if (item_type == "deposito") {
        if (!export_enabled || input_slots[_index] == undefined) return "";
        var entry = input_slots[_index];
        var type = entry.type;
        entry.qty -= 1;
        if (entry.qty <= 0) input_slots[_index] = undefined;
        return type;
    }
    if (output_slots[_index] == undefined) return "";
    var entry = output_slots[_index];
    var type = entry.type;
    entry.qty -= 1;
    if (entry.qty <= 0) output_slots[_index] = undefined;
    return type;
};

// O centro é fixo; uma jazida esgotada não renasce sob o extrator
find_deposit = function() {
    if (instance_exists(deposit_target)) {
        if (deposit_target.object_index == obj_jazida && deposit_target.x == x && deposit_target.y == y && deposit_target.reserve > 0) return deposit_target;
        deposit_target = noone;
    }
    if (deposit_checked) return noone;
    deposit_checked = true;
    // A jazida ocupa 64x64 mesmo se o sprite ou a máscara forem menores.
    var cx = x;
    var cy = y;
    with (obj_jazida) {
        if (x == cx && y == cy && reserve > 0) other.deposit_target = id;
    }
    return deposit_target;
};

// Índice da área ocupada, inclusive construções em obra.
register_footprint = function() {
    if (instance_exists(footprint_owner)) return;
    var gui = instance_find(obj_draw_GUI,0);
    if (gui == noone) return;
    footprint_owner = gui;
    for (var gy = y-grid_h*16; gy < y+grid_h*16; gy += 32) {
        for (var gx = x-grid_w*16; gx < x+grid_w*16; gx += 32) {
            gui.build_index[$ scr_build_cell_key(gx,gy)] = id;
        }
    }
};
unregister_footprint = function() {
    if (!instance_exists(footprint_owner)) return;
    for (var gy = y-grid_h*16; gy < y+grid_h*16; gy += 32) {
        for (var gx = x-grid_w*16; gx < x+grid_w*16; gx += 32) {
            var key = scr_build_cell_key(gx,gy);
            if (footprint_owner.build_index[$ key] == id) variable_struct_remove(footprint_owner.build_index,key);
        }
    }
    footprint_owner = noone;
};
register_footprint();
if ((item_type == "gerador" || item_type == "poste") && instance_exists(obj_game)) obj_game.power_dirty = true;
