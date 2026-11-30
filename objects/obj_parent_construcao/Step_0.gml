// Destruição: devolve materiais e conteúdo sem perder tipos ou excedentes.
if (hp <= 0) {
    var gui = instance_find(obj_draw_GUI,0);
    if (gui != noone) {
        if (gui.industrial_target == id) gui.close_inventory();
        for (var i = 0; i < array_length(gui.recipes); i++) {
            var recipe = gui.recipes[i];
            if (recipe.result != item_type) continue;
            for (var j = 0; j < array_length(recipe.cost); j++) {
                var cost = recipe.cost[j];
                scr_refund_item(cost.type,cost.qty,x,y);
            }
            break;
        }
    }
    var contents = array_concat(input_slots,output_slots);
    if (belt_item != "") array_push(contents,{type:belt_item,qty:1});
    for (var i = 0; i < array_length(contents); i++) {
        var entry = contents[i];
        if (entry != undefined) scr_refund_item(entry.type,entry.qty,x,y);
    }
    unregister_ports();
    unregister_footprint();
    instance_destroy();
    exit;
}
register_footprint();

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

// A consulta de conexões usa o índice de portas, sem busca global
register_ports();

// Extrator opera exclusivamente sobre uma jazida com reserva disponível
if (is_extractor) {
    industrial_frames += 1;
    var deposit = find_deposit();
    if (deposit == noone) machine_timer = 0;
    else if (deposit.reserve <= 0) machine_timer = 0;
    else if (output_space(deposit.block_type) > 0) {
        if (machine_timer <= 0) machine_timer = extraction_time;
        else if (machine_timer > 1) machine_timer -= 1;
        else if (put_item(deposit.block_type,true)) {
            deposit.extract_block();
            produced_total += 1;
            machine_timer = 0;
        }
    }
    output_interval = max(1,extraction_time/2);
}

// Receita mais complexa executável; ingredientes consumidos somente na conclusão
if (array_length(industrial_recipes) > 0) {
    industrial_frames += 1;
    if (active_recipe >= array_length(industrial_recipes)) {
        active_recipe = -1;
        machine_timer = 0;
    }
    if (active_recipe < 0) {
        var best = -1;
        for (var i = 0; i < array_length(industrial_recipes); i++) {
            var recipe = industrial_recipes[i];
            if (!has_ingredients(recipe) || output_space(recipe.product) < recipe.qty) continue;
            if (best < 0) best = i;
            else if (recipe.complexity > industrial_recipes[best].complexity) best = i;
        }
        if (best >= 0) {
            active_recipe = best;
            var recipe = industrial_recipes[best];
            production_time = max(1,round(recipe.seconds*game_get_speed(gamespeed_fps)));
            production_qty = recipe.qty;
            output_interval = max(1,production_time/(production_qty*2));
            machine_timer = production_time;
        } else machine_timer = 0;
    } else {
        var recipe = industrial_recipes[active_recipe];
        if (!has_ingredients(recipe)) {
            active_recipe = -1;
            machine_timer = 0;
        } else if (machine_timer > 1) machine_timer -= 1;
        else if (output_space(recipe.product) >= recipe.qty) {
            consume_recipe(recipe);
            machine_timer = 0;
            active_recipe = -1;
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
                break;
            }
        }
    }
}

// Esteiras e junções: a célula de destino puxa a carga; unificador alterna entradas
if (is_belt) {
    if (fuel_timer > 0) fuel_timer = max(0,fuel_timer-1);
    if (fuel_timer <= 0 && input_slots[0] != undefined && is_fuel(input_slots[0].type)) {
        input_slots[0].qty -= 1;
        if (input_slots[0].qty <= 0) input_slots[0] = undefined;
        fuel_timer = fuel_duration;
    }
    if (fuel_timer <= 0) exit;
    if (belt_item == "") {
        var count = port_count(false);
        for (var k = 0; k < count; k++) {
            var idx = (route_next+k) mod count;
            var source = get_route(false,idx);
            if (source == noone || source.item_type == "deposito") continue;
            if (source.is_belt) {
                if (source.belt_item == "" || source.belt_progress < 1 || source.fuel_timer <= 0) continue;
                var chosen = source.choose_route();
                if (chosen < 0 || source.get_route(true,chosen) != id) continue;
                belt_item = source.belt_item;
                source.finish_transfer(chosen);
            } else {
                if (source.output_timer > 0) continue;
                for (var i = 0; i < array_length(source.output_slots); i++) {
                    var entry = source.output_slots[i];
                    if (entry == undefined) continue;
                    belt_item = entry.type;
                    entry.qty -= 1;
                    if (entry.qty <= 0) source.output_slots[i] = undefined;
                    source.output_timer = source.output_interval;
                    break;
                }
            }
            if (belt_item != "") {
                route_input = idx;
                route_output = 0;
                belt_progress = 0;
                if (item_type == "unificador") route_next = (idx+1) mod count;
                break;
            }
        }
    } else {
        belt_progress = min(1,belt_progress+1/game_get_speed(gamespeed_fps));
        if (belt_progress >= 0.5) {
            var chosen = choose_route();
            if (chosen >= 0) route_output = chosen;
            if (belt_progress >= 1 && chosen >= 0) {
                var target = get_route(true,chosen);
                // A máquina/depósito recebe diretamente; outra esteira puxa em seu Step
                if (target != noone && !target.is_belt && target.put_item(belt_item,false)) finish_transfer(chosen);
            }
        }
    }
}
