// Aplica o golpe ao alvo da célula. O controlador do jogador verifica o cooldown.
function scr_world_attack(_player, _gui, _x, _y) {
    if (!instance_exists(_player)) return false;

    var tile_center_x = floor(_x / 64) * 64 + 32;
    var tile_center_y = floor(_y / 64) * 64 + 32;
    var target = instance_position(tile_center_x, tile_center_y, obj_parent_breakable);
    with (obj_parent_breakable) {
        if (x == tile_center_x && y == tile_center_y && hp > 0) target = id;
    }
    with (obj_jazida) {
        if (x == tile_center_x && y == tile_center_y && reserve > 0) target = id;
    }

    if (instance_exists(_gui)) {
        var building = scr_world_get_building_at(_x,_y);
        if (building != noone) {
            if (!building.is_built) return false;
            target = building;
            // A árvore protege a replantadora inteira enquanto estiver viva.
            if (building.item_type == "replantadora") {
                var tree = building.find_planted_tree();
                if (tree != noone) {
                    if (tree.hp <= 0) return false;
                    target = tree;
                }
            }
        }
    }

    if (target == noone || point_distance(_player.x,_player.y,target.x,target.y) > _player.range) return false;
    if (target.object_index == obj_wild_monkey) {
        if (!instance_exists(_gui) || _gui.count_item("banana") < 1) {
            if (instance_exists(obj_game)) obj_game.show_notice("Use uma banana para recrutar o macaco");
            return true;
        }
        _gui.remove_item("banana",1);
        scr_refund_item("monkey",1,target.x,target.y,_gui);
        instance_destroy(target,false);
        return true;
    }

    var damage = _player.dmg;
    var is_building = object_is_ancestor(target.object_index,obj_parent_construcao);
    // Demolir é um gesto deliberado: só com Shift pressionado (um clique solto perto de uma máquina não a danifica)
    if (is_building && !keyboard_check(vk_shift)) {
        if (mouse_check_button_pressed(mb_left) && instance_exists(obj_game)) obj_game.show_notice("Segure Shift para demolir");
        return false;
    }
    if (instance_exists(obj_game) && !is_building) damage *= obj_game.upgrade_factor("harvest",0.1);
    if (is_building && target.hp > 0 && target.hp <= damage) target.demolition_gui = _gui;
    target.hp -= damage;
    target.alarm[0] = target.health_bar_duration;
    return true;
}
