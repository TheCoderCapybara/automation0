// Destruir devolve os materiais da receita de crafting
if (hp <= 0) {
    var gui = instance_find(obj_draw_GUI, 0);
    if (gui != noone) {
        for (var i = 0; i < array_length(gui.recipes); i++) {
            var recipe = gui.recipes[i];
            if (recipe.result != item_type) continue;

            for (var j = 0; j < array_length(recipe.cost); j++) {
                var cost = recipe.cost[j];
                repeat (cost.qty) {
                    if (!scr_add_to_inventory(cost.type)) {
                        // O que não couber no inventário fica no chão
                        var resource_object = noone;
                        switch (cost.type) {
                            case "log": resource_object = obj_log; break;
                            case "stone": resource_object = obj_stone; break;
                        }
                        if (resource_object != noone) {
                            instance_create_layer(x, y, "Instances", resource_object);
                        }
                    }
                }
            }
            break;
        }
    }
    // Recupera também o conteúdo industrial
    var contents = array_concat(input_slots, output_slots);
    if (belt_item != "") array_push(contents, {type: belt_item, qty: 1});
    for (var k = 0; k < array_length(contents); k++) {
        var entry = contents[k];
        if (entry == undefined) continue;
        repeat (entry.qty) {
            if (!scr_add_to_inventory(entry.type)) {
                var drop_kind = noone;
                switch (entry.type) {
                    case "log": drop_kind = obj_log; break;
                    case "stone": drop_kind = obj_stone; break;
                    case "plank": drop_kind = obj_log; break;
                    default:
                        if (instance_exists(obj_draw_GUI) && variable_struct_exists(obj_draw_GUI.building_objects, entry.type)) {
                            drop_kind = asset_get_index("obj_drop_" + entry.type);
                        }
                }
                if (drop_kind != noone && drop_kind != -1) {
                    var dropped = instance_create_layer(x, y, "Instances", drop_kind);
                    dropped.item_type = entry.type;
                }
            }
        }
    }
    instance_destroy();
    exit;
}

// Jogador ao alcance para construir
player_near = instance_exists(obj_player)
    && point_distance(obj_player.x, obj_player.y, x, y) <= build_range;

// Segurar a tecla de interação (padrão: E) ao lado da construção enche a barra
if (!is_built && player_near && keyboard_check(global.settings.controls.interact)) {
    build_progress += 1;

    if (build_progress >= build_time) {
        build_progress = build_time;
        is_built = true;
    }
}

if (!is_built) exit;

// Serraria: mantém o ingrediente na entrada até concluir a produção
if (item_type == "serraria") {
    var log_slot = -1;
    for (var i = 0; i < array_length(input_slots); i++) {
        if (input_slots[i] != undefined && input_slots[i].type == "log" && input_slots[i].qty > 0) {
            log_slot = i;
            break;
        }
    }

    if (log_slot == -1) {
        machine_timer = 0;
    } else if (machine_timer == 0) {
        machine_timer = production_time;
    } else if (machine_timer > 1) {
        machine_timer -= 1;
    } else {
        var space = 0;
        for (var i = 0; i < array_length(output_slots); i++) {
            if (output_slots[i] == undefined) space += 50;
            else if (output_slots[i].type == "plank") space += 50 - output_slots[i].qty;
        }
        if (space >= 2) {
            input_slots[log_slot].qty -= 1;
            if (input_slots[log_slot].qty <= 0) input_slots[log_slot] = undefined;
            put_item("plank", true);
            put_item("plank", true);
            machine_timer = 0;
        }
    }
}

// Limita a saída ao dobro da taxa de produção
if (output_timer > 0) output_timer = max(0, output_timer - 1);

// Saída de máquina diretamente para um depósito conectado
if (array_length(output_slots) > 0 && output_timer <= 0) {
    var target = get_connection(true);
    if (target != noone && target.item_type == "deposito") {
        for (var i = 0; i < array_length(output_slots); i++) {
            var entry = output_slots[i];
            if (entry == undefined) continue;
            if (target.put_item(entry.type, false)) {
                output_timer = output_interval;
                entry.qty -= 1;
                if (entry.qty <= 0) output_slots[i] = undefined;
            }
            break;
        }
    }
}

// Esteiras transportam uma unidade por célula, com bloqueio na saída
if (item_type == "esteira") {
    if (fuel_timer > 0) fuel_timer = max(0, fuel_timer - 1);
    if (fuel_timer <= 0 && input_slots[0] != undefined && is_fuel(input_slots[0].type)) {
        input_slots[0].qty -= 1;
        if (input_slots[0].qty <= 0) input_slots[0] = undefined;
        fuel_timer = fuel_duration;
    }
    if (fuel_timer <= 0) exit;
    if (belt_item == "") {
        var source = get_connection(false);
        if (source != noone && source.item_type != "esteira" && source.output_timer <= 0) {
            var slots = source.output_slots;
            if (source.item_type == "deposito") slots = source.input_slots;
            for (var i = 0; i < array_length(slots); i++) {
                if (slots[i] == undefined) continue;
                belt_item = slots[i].type;
                if (source.item_type != "deposito") source.output_timer = source.output_interval;
                slots[i].qty -= 1;
                if (slots[i].qty <= 0) slots[i] = undefined;
                if (source.item_type == "deposito") source.input_slots = slots; else source.output_slots = slots;
                belt_progress = 0;
                break;
            }
        }
    } else {
        belt_progress = min(1, belt_progress + 1 / game_get_speed(gamespeed_fps));
        if (belt_progress >= 1) {
            var target = get_connection(true);
            if (target != noone) {
                var moved = false;
                if (target.item_type == "esteira") {
                    if (target.belt_item == "") {
                        target.belt_item = belt_item;
                        target.belt_progress = 0;
                        moved = true;
                    }
                } else {
                    moved = target.put_item(belt_item, false);
                }
                if (moved) { belt_item = ""; belt_progress = 0; }
            }
        }
    }
}
