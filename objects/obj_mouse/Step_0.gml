if (scr_lab_world_active()) exit;
x = mouse_x;
y = mouse_y;

// Com o inventário aberto (ou posicionando uma construção), o clique não ataca o que está por baixo
var inventory_open = instance_exists(obj_draw_GUI) && (obj_draw_GUI.show_inventory || obj_draw_GUI.placing_type != "" || obj_draw_GUI.placement_attack_blocked || obj_draw_GUI.land_mode || obj_draw_GUI.repair_hover() || obj_draw_GUI.hotbar_hit(device_mouse_x_to_gui(0),device_mouse_y_to_gui(0)) >= 0 || obj_draw_GUI.hud_hit(device_mouse_x_to_gui(0),device_mouse_y_to_gui(0)) >= 0);

if (mouse_check_button(mb_left) && (!instance_exists(obj_game) || !obj_game.upgrade_click_block) && !inventory_open && alarm[0] <= 0 && instance_exists(obj_player)) {
    var gui = instance_find(obj_draw_GUI,0);
    if (scr_world_attack(instance_find(obj_player,0),gui,x,y)) alarm[0] = obj_player.attack_cooldown;
}
