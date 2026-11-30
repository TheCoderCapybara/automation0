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
