if (scr_lab_world_active()) exit;
// Uma esteira livre recolhe o item que cair sobre sua célula
var belt = noone;
if (instance_exists(obj_draw_GUI)) {
    var candidate = scr_world_get_belt_at(x,y);
    if (candidate != noone && candidate.belt_item == "") belt = candidate;
}
if (belt != noone) {
    belt.belt_item = item_type;
    belt.belt_progress = 0;
    belt.route_input = 0;
    belt.route_output = 0;
    instance_destroy();
    exit;
}

if (attraction && instance_exists(obj_player)) {
    timer += 1;

    if (phase == "away") {
        // Perde velocidade por 40 frames; depois muda para a fase de volta
        speed *= 0.9;
        if (timer >= 40) {
            phase = "towards";
            speed = point_distance(x, y, obj_player.x, obj_player.y) / 80;
        }
    } else {
        speed *= 1.05;
    }

    if (phase == "towards") {
        direction = point_direction(x, y, obj_player.x, obj_player.y);
    }
}

if (place_meeting(x, y, obj_player)) {
    if (scr_add_to_inventory(item_type)) {
        scr_fx_sound("pickup",0.35);
        instance_destroy();
    } else {
        // Inventário cheio: o item fica no chão até haver espaço
        attraction = false;
        speed = 0;
    }
}

// O item se move: a ordem de desenho acompanha
depth = -bbox_bottom;
