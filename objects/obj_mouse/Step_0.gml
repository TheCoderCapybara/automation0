x = mouse_x;
y = mouse_y;

// Com o inventário aberto (ou posicionando uma construção), o clique não ataca o que está por baixo
var inventory_open = instance_exists(obj_draw_GUI) && (obj_draw_GUI.show_inventory || obj_draw_GUI.placing_type != "");

if (mouse_check_button(mb_left) && !inventory_open && alarm[0] <= 0 && instance_exists(obj_player)) {
    // O alvo é o recurso do tile sob o cursor (não importa a hitbox): testa o centro desse tile
    var tile_center_x = floor(x / 64) * 64 + 32;
    var tile_center_y = floor(y / 64) * 64 + 32;
    var target = instance_position(tile_center_x, tile_center_y, obj_parent_breakable);
    // A jazida ocupa o tile inteiro, independentemente da máscara provisória.
    with (obj_jazida) {
        if (x == tile_center_x && y == tile_center_y && reserve > 0) target = id;
    }

    // Construções usam a grade de 32x32
    var building = noone;
    with (obj_parent_construcao) {
        if (mouse_x >= x-grid_w*16 && mouse_x < x+grid_w*16
            && mouse_y >= y-grid_h*16 && mouse_y < y+grid_h*16) building = id;
    }
    if (building != noone) {
        // Construções em obra não recebem dano
        if (!building.is_built) exit;
        target = building;
    }

    if (target != noone && point_distance(obj_player.x, obj_player.y, target.x, target.y) <= obj_player.range) {
        target.hp -= obj_player.dmg;
        target.alarm[0] = target.health_bar_duration;
        alarm[0] = obj_player.attack_cooldown;
    }
}
