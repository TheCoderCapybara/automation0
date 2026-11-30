// Desenha o sprite da caixa
draw_self();

// Destaca a caixa pela mesma célula de 16x16 usada para abrir a venda
var tile_left = floor(mouse_x / 16) * 16;
var tile_top = floor(mouse_y / 16) * 16;
if (instance_exists(obj_player)
    && point_distance(obj_player.x, obj_player.y, x, y) <= interact_range
    && collision_rectangle(tile_left, tile_top, tile_left + 15, tile_top + 15, id, false, false) != noone) {
    if (select_start == -1) select_start = current_time;
    var blink_alpha = 0.5 + 0.5 * cos((current_time - select_start) / 1250 * 2 * pi);
    draw_sprite_ext(spr_select, 0, x, y, 1, 1, 0, c_white, blink_alpha);
} else {
    select_start = -1;
}
