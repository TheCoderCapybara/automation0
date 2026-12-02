draw_self();
if (object_index==obj_wild_monkey && instance_exists(obj_player) && point_distance(x,y,obj_player.x,obj_player.y)<=obj_player.range && floor(mouse_x/64)==floor(x/64) && floor(mouse_y/64)==floor(y/64)) {
    draw_set_halign(fa_center); draw_set_color(c_white);
    draw_text_transformed(x,y-22,"Recrutar: banana",0.75,0.75,0);
    draw_set_halign(fa_left);
}

if (object_index!=obj_wild_monkey && scr_wild_animal(object_index)!="" && instance_exists(obj_game) && obj_game.tech_has("husbandry") && instance_exists(obj_player) && point_distance(x,y,obj_player.x,obj_player.y)<=obj_player.range && floor(mouse_x/64)==floor(x/64) && floor(mouse_y/64)==floor(y/64)) {
    draw_set_halign(fa_center); draw_set_color(c_white);
    draw_text_transformed(x,y-22,"Direito: domesticar",0.75,0.75,0);
    draw_set_halign(fa_left);
}

// Destaca o objeto cujo tile está sob o cursor (não importa a hitbox) quando o jogador está ao alcance
// (x e y já estão centralizados no tile de 64x64, ver obj_parent_centralize)
if (instance_exists(obj_player)
    && floor(mouse_x / 64) == floor(x / 64)
    && floor(mouse_y / 64) == floor(y / 64)
    && point_distance(obj_player.x, obj_player.y, x, y) <= obj_player.range) {
    // Ao virar o alvo, marca o início da seleção para a piscada recomeçar
    if (select_start == -1) {
        select_start = current_time;
    }

    // Pisca: a opacidade oscila entre 0 e 1 (um ciclo a cada 1,25 s) e começa em 100%
    var blink_alpha = 0.5 + 0.5 * cos((current_time - select_start) / 1250 * 2 * pi);
    draw_sprite_ext(spr_select, 0, x, y, 1, 1, 0, c_white, blink_alpha);
} else {
    // Deixou de ser o alvo (ou ficou fora de alcance)
    select_start = -1;
}

// Barra de vida, visível enquanto o alarm[0] estiver ativo
if (alarm[0] > 0) {
    var bar_w = min(sprite_get_width(spr_health_bar), max(16,sprite_width-4));
    var bar_h = sprite_get_height(spr_health_bar);
    var fill_h = sprite_get_height(spr_health);

    // Centralizada acima do sprite
    var bar_x = x - sprite_xoffset + sprite_width / 2 - bar_w / 2;
    var bar_y = y - sprite_yoffset - 6;

    draw_sprite_stretched(spr_health_bar, 0, bar_x, bar_y, bar_w, bar_h);

    // Preenchimento proporcional à vida, centralizado verticalmente na borda
    var fill_w = clamp(hp / hp_max, 0, 1) * bar_w;
    draw_sprite_stretched(spr_health, 0, bar_x, bar_y + (bar_h - fill_h) / 2, fill_w, fill_h);
}
