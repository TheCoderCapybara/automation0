// Destruir devolve uma unidade da própria construção
if (hp <= 0) {
    if (!scr_add_to_inventory(object_get_name(object_index) == "obj_deposito" ? "deposito" : object_get_name(object_index) == "obj_serraria" ? "serraria" : "esteira")) {
        instance_create_layer(x, y, "Instances", drop_object);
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
