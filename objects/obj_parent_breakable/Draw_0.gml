if (!scr_world_visible(x,y,96)) { select_start=-1; exit; }
var _animal=scr_wild_animal(object_index)!="";
if (scr_fx_near(x,y)) {
    var _frame=_animal && sprite_get_number(sprite_index)>=3 ? ((floor((visual_clock+floor(x+y) mod 53)/13) mod 8)<2?1+(floor(visual_clock/9) mod 2):0) : image_index;
    var _bob=_animal?dsin((visual_clock+floor(x+y) mod 47)*6)*0.75:0;
    var _shake=visual_hit>0?dsin(visual_hit*95)*1.5:0;
    var _pop=0.87+0.13*clamp(visual_age/12,0,1);
    // Destruição: o recurso treme, encolhe e some em 16 quadros
    var _dying=dying_time>=0 ? clamp(dying_time/16,0,1) : 0;
    if (dying_time>=0) {
        _shake=dsin(dying_time*120)*2*(1-_dying);
        _pop*=1-0.55*_dying;
    }
    draw_set_color(make_color_rgb(27,39,36)); draw_set_alpha(0.18);
    draw_ellipse(x-8,y+6,x+8,y+10,false);
    draw_set_alpha(1); draw_set_color(c_white);
    draw_sprite_ext(sprite_index,_frame,x+_shake,y+_bob,image_xscale*_pop,image_yscale*_pop,image_angle,image_blend,image_alpha*(1-_dying));
    if ((object_index==obj_tree || object_index==obj_wild_banana || object_index==obj_wild_wheat || object_index==obj_wild_carrot || object_index==obj_wild_cotton) && (visual_clock+floor(x+y)) mod 180<48) {
        scr_draw_life(5,floor(visual_clock/12),x+9,y-9,0.72);
    }
    if (dying_time>=0) {
        // Fragmentos que se espalham durante a destruição
        draw_set_color(make_color_rgb(181,167,123)); draw_set_alpha(1-_dying);
        for(var _i=0;_i<6;_i++) {
            var _a=_i*60+20;
            var _px=x+lengthdir_x(6+22*_dying,_a); var _py=y-4+lengthdir_y(6+22*_dying,_a)+10*_dying*_dying;
            draw_rectangle(_px,_py,_px+2,_py+2,false);
        }
        draw_set_alpha(1); draw_set_color(c_white);
    } else if (visual_hit>0) {
        var _t=1-visual_hit/12;
        draw_set_color(make_color_rgb(181,167,123)); draw_set_alpha((1-_t)*0.55);
        for(var _i=0;_i<4;_i++) {
            var _a=_i*90+35;
            var _px=x+lengthdir_x(4+9*_t,_a); var _py=y+lengthdir_y(4+9*_t,_a);
            draw_rectangle(_px,_py,_px+2,_py+2,false);
        }
        draw_set_alpha(1); draw_set_color(c_white);
    }
} else draw_self();
if (object_index==obj_wild_monkey && instance_exists(obj_player) && point_distance(x,y,obj_player.x,obj_player.y)<=obj_player.range && floor(mouse_x/64)==floor(x/64) && floor(mouse_y/64)==floor(y/64)) {
    draw_set_halign(fa_center); draw_set_color(c_white);
    draw_text_transformed(x,y-22,"Recrutar: banana",0.75,0.75,0);
    draw_set_halign(fa_left);
}

if (object_index!=obj_wild_monkey && _animal && instance_exists(obj_game) && obj_game.tech_has("husbandry") && instance_exists(obj_player) && point_distance(x,y,obj_player.x,obj_player.y)<=obj_player.range && floor(mouse_x/64)==floor(x/64) && floor(mouse_y/64)==floor(y/64)) {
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
    var blink_alpha = scr_fx_enabled()?0.65+0.35*cos((current_time-select_start)/1250*2*pi):0.9;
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
