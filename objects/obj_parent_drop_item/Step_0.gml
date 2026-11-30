// Uma esteira livre recolhe o item que cair sobre sua célula
var belt = noone;
var cell_x = floor(x/32)*32+16;
var cell_y = floor(y/32)*32+16;
var candidate = instance_position(cell_x,cell_y,obj_parent_construcao);
if (candidate != noone && candidate.is_belt && candidate.is_built && candidate.belt_item == ""
    && candidate.x == cell_x && candidate.y == cell_y) belt = candidate;
if (belt != noone) {
    belt.belt_item = item_type;
    belt.belt_progress = 0;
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
        instance_destroy();
    } else {
        // Inventário cheio: o item fica no chão até haver espaço
        attraction = false;
        speed = 0;
    }
}

// O item se move: a ordem de desenho acompanha
depth = -bbox_bottom;
