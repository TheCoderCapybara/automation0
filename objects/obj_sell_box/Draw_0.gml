// Desenha o sprite da caixa
draw_self();

draw_set_halign(fa_center);
draw_set_valign(fa_bottom);
if (player_near) {
    draw_text(x, y - 28, "[" + key_get_name(global.settings.controls.interact) + "] Vender");
}
draw_set_halign(fa_left);
draw_set_valign(fa_top);
