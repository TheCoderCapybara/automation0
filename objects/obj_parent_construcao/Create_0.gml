// Construções usam a grade de 32x32; não centraliza no tile de terreno de 64x64
// O posicionamento já passa o centro da área ocupada e suas dimensões
if (!variable_instance_exists(id, "grid_w")) grid_w = 1;
if (!variable_instance_exists(id, "grid_h")) grid_h = 1;

// Construção: depois de posicionada no mapa, o jogador a constrói segurando a tecla de interação ao lado dela.
// As construções de verdade (replantadora etc.) são filhas deste objeto e só definem o sprite e o que fazem pronta.
// Ordem de desenho pela base: quanto mais embaixo na tela, mais na frente (depth = -base da máscara)
depth = -bbox_bottom;

// Construção
build_time = 5 * game_get_speed(gamespeed_fps);  // Tempo para construir: 5 segundos, em frames
build_progress = 0;      // Frames de construção já feitos
is_built = false;        // true quando a construção termina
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
is_belt = string_pos("esteira", item_type) == 1;
belt_turn = 0;
if (item_type == "esteira_direita") belt_turn = -90;
if (item_type == "esteira_esquerda") belt_turn = 90;
if (is_belt) input_slots = array_create(1, undefined);
if (item_type == "deposito") input_slots = array_create(10, undefined);
if (item_type == "serraria") {
    input_slots = array_create(2, undefined);
    output_slots = array_create(2, undefined);
}
machine_timer = 0;
output_timer = 0;
production_time = 2 * game_get_speed(gamespeed_fps);
production_qty = 2;
output_interval = max(1, production_time / (production_qty * 2));
belt_item = "";
belt_progress = 0;
fuel_timer = 0;
fuel_duration = 10 * game_get_speed(gamespeed_fps);
port_angle = 0;
if (variable_instance_exists(id, "initial_angle")) port_angle = initial_angle;

is_fuel = function(_type) {
    return _type == "log" || _type == "plank";
};

// Insere uma unidade em um inventário industrial
put_item = function(_type, _output) {
    if (!_output && is_belt && !is_fuel(_type)) return false;
    var slots = input_slots;
    if (_output) slots = output_slots;
    if (!_output && item_type == "serraria" && _type != "log") return false;
    for (var i = 0; i < array_length(slots); i++) {
        if (slots[i] != undefined && slots[i].type == _type && slots[i].qty < 50) {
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

// Só conecta portas vizinhas, com direção compatível
get_connection = function(_output) {
    if (_output && item_type == "deposito") return noone;
    var port = get_port(_output);
    var dir = get_port_angle(_output);
    var dist = 32;
    if (!_output) dist = -32;
    var tx = round(port.x + lengthdir_x(dist, dir));
    var ty = round(port.y + lengthdir_y(dist, dir));
    var found = noone;
    with (obj_parent_construcao) {
        if (id != other.id && is_built && (_output || item_type != "deposito") && get_port_angle(!_output) == dir) {
            var candidate = get_port(!_output);
            if (candidate.x == tx && candidate.y == ty) found = id;
        }
    }
    return found;
};
