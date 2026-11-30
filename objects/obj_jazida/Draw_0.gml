// Uma única jazida, centralizada no tile e sem ampliar o sprite
var draw_x = x + sprite_get_xoffset(sprite_index) - sprite_get_width(sprite_index) / 2;
var draw_y = y + sprite_get_yoffset(sprite_index) - sprite_get_height(sprite_index) / 2;
draw_sprite(sprite_index, image_index, draw_x, draw_y);
if (instance_exists(obj_player) && floor(mouse_x/64) == floor(x/64) && floor(mouse_y/64) == floor(y/64)
    && point_distance(x,y,obj_player.x,obj_player.y) <= obj_player.range) {
    if (select_start == -1) select_start = current_time;
    var blink_alpha = 0.5 + 0.5*cos((current_time-select_start)/1250*2*pi);
    draw_sprite_ext(spr_select,0,x,y,1,1,0,c_white,blink_alpha);
    draw_set_halign(fa_center);
    draw_set_valign(fa_bottom);
    draw_text(x,y-34,"Jazida: "+string(reserve)+"/"+string(reserve_max));
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
} else select_start = -1;
if (alarm[0] > 0) {
    var bw = sprite_get_width(spr_health_bar);
    var bh = sprite_get_height(spr_health_bar);
    var fh = sprite_get_height(spr_health);
    draw_sprite(spr_health_bar,0,x-bw/2,y-46);
    draw_sprite_stretched(spr_health,0,x-bw/2,y-46+(bh-fh)/2,clamp(hp/hp_max,0,1)*bw,fh);
}
