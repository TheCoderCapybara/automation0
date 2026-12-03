x = mouse_x;
y = mouse_y;

// Com o inventário aberto (ou posicionando uma construção), o clique não ataca o que está por baixo
var inventory_open = instance_exists(obj_draw_GUI) && (obj_draw_GUI.show_inventory || obj_draw_GUI.placing_type != "" || obj_draw_GUI.placement_attack_blocked || obj_draw_GUI.land_mode || obj_draw_GUI.hotbar_hit(device_mouse_x_to_gui(0),device_mouse_y_to_gui(0)) >= 0 || obj_draw_GUI.hud_hit(device_mouse_x_to_gui(0),device_mouse_y_to_gui(0)) >= 0);

if (mouse_check_button(mb_left) && (!instance_exists(obj_game) || !obj_game.upgrade_click_block) && !inventory_open && alarm[0] <= 0 && instance_exists(obj_player)) {
    // O alvo é o recurso do tile sob o cursor (não importa a hitbox): testa o centro desse tile
    var tile_center_x = floor(x / 64) * 64 + 32;
    var tile_center_y = floor(y / 64) * 64 + 32;
    var target = instance_position(tile_center_x, tile_center_y, obj_parent_breakable);
    with (obj_parent_breakable) {
        if (x==tile_center_x && y==tile_center_y && hp>0) target=id;
    }
    // A jazida ocupa o tile inteiro, independentemente da máscara provisória.
    with (obj_jazida) {
        if (x == tile_center_x && y == tile_center_y && reserve > 0) target = id;
    }

    // Usa o mesmo índice da interface e do posicionamento.
    var building = noone;
    if (instance_exists(obj_draw_GUI)) building = obj_draw_GUI.get_building_at(x,y);
    if (building != noone) {
        // Construções em obra não recebem dano
        if (!building.is_built) exit;
        // A árvore protege a replantadora inteira enquanto estiver viva.
        target = building;
        if (building.item_type == "replantadora") {
            var tree = building.find_planted_tree();
            if (tree != noone) {
                if (tree.hp <= 0) exit;
                target = tree;
            }
        }
    }

    if (target != noone && point_distance(obj_player.x, obj_player.y, target.x, target.y) <= obj_player.range) {
        if (target.object_index==obj_wild_monkey) {
            if (!instance_exists(obj_draw_GUI) || obj_draw_GUI.count_item("banana")<1) {
                if (instance_exists(obj_game)) obj_game.show_notice("Use uma banana para recrutar o macaco");
                alarm[0]=obj_player.attack_cooldown;
                exit;
            }
            obj_draw_GUI.remove_item("banana",1);
            scr_refund_item("monkey",1,target.x,target.y);
            instance_destroy(target,false);
            alarm[0]=obj_player.attack_cooldown;
            exit;
        }
        var damage = obj_player.dmg;
        if (instance_exists(obj_game) && !object_is_ancestor(target.object_index,obj_parent_construcao)) damage *= obj_game.upgrade_factor("harvest",0.1);
        target.hp -= damage;
        target.alarm[0] = target.health_bar_duration;
        alarm[0] = obj_player.attack_cooldown;
    }
}
