player_near = instance_exists(obj_player)
    && point_distance(obj_player.x, obj_player.y, x, y) <= interact_range;

var gui = instance_find(obj_draw_GUI, 0);

if (gui != noone) {
    // Se o jogador se afastar, o espaço de venda e o inventário fecham juntos
    if (!player_near && gui.sell_open) {
        gui.sell_open = false;
        gui.show_inventory = false;
    }
}
