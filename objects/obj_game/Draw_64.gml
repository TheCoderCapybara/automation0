var gui_w = display_get_gui_width();
var gui_h = display_get_gui_height();
draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_color(c_white);
draw_set_alpha(1);

if (state == "playing") {
    var tax = get_tax(day);
    var seconds_left = ceil(day_timer / game_get_speed(gamespeed_fps));
    var secs = seconds_left mod 60;
    var time_text = string(seconds_left div 60) + ":" + ((secs < 10) ? "0" : "") + string(secs);

    // Painel do HUD
    draw_set_color(c_black);
    draw_set_alpha(0.55);
    draw_rectangle(16, 16, 292, 132, false);
    draw_set_alpha(1);

    draw_set_color(c_white);
    draw_text_transformed(28, 24, "Dia " + string(day), 1.5, 1.5, 0);
    draw_text(28, 58, "Tempo: " + time_text);
    draw_text(28, 80, "Moedas: " + string(money));

    // Imposto de hoje: verde se já dá para pagar, vermelho se ainda falta dinheiro
    draw_set_color((money >= tax) ? c_lime : c_red);
    draw_text(28, 102, economy_mode == "free" ? "Modo livre: sem imposto" : "Imposto de hoje: " + string(tax));
    draw_set_color(c_white);

    // Informação contextual, sem novo painel permanente: próxima meta e imposto.
    if (point_in_rectangle(device_mouse_x_to_gui(0),device_mouse_y_to_gui(0),16,16,292,132)) {
        var _hint=progression_hint();
        var _tw=min(365,gui_w-32);
        draw_set_color(make_color_rgb(24,34,43));
        draw_rectangle(16,138,16+_tw,213,false);
        draw_set_color(make_color_rgb(130,152,166));
        draw_rectangle(16,138,16+_tw,213,true);
        draw_set_color(c_white);
        var _fit=min(0.88,(_tw-20)/max(1,string_width(_hint)));
        draw_text_transformed(26,149,_hint,_fit,_fit,0);
        var _next_tax=economy_mode=="free" ? "Modo livre: sem imposto" : "Próximo imposto: "+string(get_tax(day+1))+" moedas";
        draw_text_transformed(26,174,_next_tax,0.85,0.85,0);
    }
    // Aviso temporário, com fade nos últimos 30 frames
    if (notice_timer > 0) {
        draw_set_alpha(min(1, notice_timer / 30));
        draw_set_halign(fa_center);
        var right_limit = gui_w-16;
        if (array_length(achievement_toasts)>0) right_limit-=min(340,gui_w*0.30)+12;
        var notice_left = 304;
        var notice_fit = min(1.1,max(1,right_limit-notice_left-24)/max(1,string_width(notice_text)));
        draw_text_transformed((notice_left+right_limit)/2, 24, notice_text, notice_fit, notice_fit, 0);
        draw_set_halign(fa_left);
        draw_set_alpha(1);
    }
    // Cartão de conquista: desliza da direita e desaparece suavemente.
    if (array_length(achievement_toasts)>0) {
        var _toast=achievement_toasts[0];
        var _anim=max(1,round(0.25*game_get_speed(gamespeed_fps)));
        var _enter=clamp(achievement_toast_age/_anim,0,1);
        var _leave=clamp((achievement_toast_duration-achievement_toast_age)/_anim,0,1);
        var _visibility=min(_enter,_leave);
        var _ease=1-power(1-_visibility,3);
        var _w=min(340,gui_w*0.30);
        var _h=90;
        var _x=gui_w-16-_w+(1-_ease)*(_w+16);
        var _y=16;
        draw_set_alpha(_visibility);
        draw_set_color(make_color_rgb(25,36,44));
        draw_roundrect(_x,_y,_x+_w,_y+_h,false);
        draw_set_color(make_color_rgb(205,169,81));
        draw_roundrect(_x,_y,_x+_w,_y+_h,true);
        // Medalha geométrica, sem depender de novos sprites.
        var _medal_x=_x+27;
        var _medal_y=_y+42;
        draw_triangle(_medal_x-9,_medal_y+7,_medal_x-10,_medal_y+24,_medal_x,_medal_y+17,false);
        draw_triangle(_medal_x+9,_medal_y+7,_medal_x+10,_medal_y+24,_medal_x,_medal_y+17,false);
        draw_circle(_medal_x,_medal_y,14,false);
        draw_set_color(make_color_rgb(25,36,44));
        draw_line_width(_medal_x-6,_medal_y,_medal_x-1,_medal_y+5,3);
        draw_line_width(_medal_x-1,_medal_y+5,_medal_x+7,_medal_y-5,3);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        var _text_x=_x+51;
        var _space=max(1,_w-63);
        var _heading="CONQUISTA DESBLOQUEADA";
        var _fit=min(0.73,_space/max(1,string_width(_heading)));
        draw_set_color(make_color_rgb(230,193,104));
        draw_text_transformed(_text_x,_y+12,_heading,_fit,_fit,0);
        draw_set_color(c_white);
        _fit=min(1.03,_space/max(1,string_width(_toast.name)));
        draw_text_transformed(_text_x,_y+34,_toast.name,_fit,_fit,0);
        draw_set_color(make_color_rgb(183,198,205));
        _fit=min(0.77,_space/max(1,string_width(_toast.hint)));
        draw_text_transformed(_text_x,_y+59,_toast.hint,_fit,_fit,0);
        draw_set_alpha(1);
        draw_set_color(c_white);
    }
} else if (state == "upgrades") {
    draw_set_color(make_color_rgb(23,31,39));
    draw_rectangle(0,0,gui_w,gui_h,false);
    draw_set_color(c_white);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text_transformed(gui_w/2,gui_h*0.15,"Dia "+string(day)+" — Escolha uma melhoria",1.5,1.5,0);
    draw_text_transformed(gui_w/2,gui_h*0.21,"Tecnologias pesquisadas: "+string(tech_count())+"/"+string(array_length(tech_catalog)),0.85,0.85,0);
    var _mx=device_mouse_x_to_gui(0);
    var _my=device_mouse_y_to_gui(0);
    for (var i = 0; i < array_length(pending_upgrades); i++) {
        var choice = upgrade_pool[pending_upgrades[i]];
        var _card=upgrade_card_rect(i);
        var cw=_card.w;
        var bx=_card.cx;
        var by=_card.cy;
        var _hover=point_in_rectangle(_mx,_my,_card.left,_card.top,_card.right,_card.bottom);
        draw_set_color(_hover ? make_color_rgb(68,88,102) : make_color_rgb(49,64,77));
        draw_rectangle(_card.left,_card.top,_card.right,_card.bottom,false);
        var _technology=choice[$ "technology"];
        var col=c_white;
        if (_technology!=undefined) col=make_color_rgb(132,218,171);
        else if (choice.rarity=="Rara") col=make_color_rgb(105,195,245);
        else if (choice.rarity=="Épica") col=make_color_rgb(215,148,244);
        draw_set_color(col);
        draw_rectangle(_card.left,_card.top,_card.right,_card.bottom,true);
        draw_text(bx,_card.top+19,choice.rarity);
        draw_set_color(c_white);
        var name_fit=min(1,(cw-20)/max(1,string_width(choice.name)));
        draw_text_transformed(bx,_card.top+43,choice.name,name_fit,name_fit,0);
        if (_technology!=undefined) {
            var _entry=tech_by_key[$ _technology];
            var _items_text="";
            // A GUI está desativada neste estado; os rótulos foram armazenados antes da pausa.
            for (var _j=0;_j<array_length(_entry.items);_j++) {
                var _label=tech_item_labels[$ _entry.items[_j]];
                if (_label==undefined) _label=_entry.items[_j];
                if (_j>0) _items_text+=", ";
                _items_text+=_label;
            }
            // Níveis superiores aparecem como consequência das pesquisas industriais, nunca como cartão próprio.
            var _module_tiers=["","I","II","III","IV"];
            for (var _tier=2;_tier<=4;_tier++) {
                var _require=scr_module_research(_tier);
                if ((_technology==_require && tech_has("modules")) || (_technology=="modules" && tech_has(_require))) {
                    _items_text+=", módulos "+_module_tiers[_tier]+" (+"+string(_tier*25)+"%)";
                }
            }
            var _space=max(24,_card.bottom-_card.top-96);
            var _fit=0.8;
            var _text_height=string_height_ext(_items_text,14,(cw-20)/_fit)*_fit;
            if (_text_height>_space) _fit=max(0.5,_fit*_space/_text_height);
            draw_text_ext_transformed(bx,by+3,_items_text,14,(cw-20)/_fit,_fit,_fit,0);
        } else {
            var _fit=min(0.9,(cw-20)/max(1,string_width(choice.description)));
            draw_text_ext_transformed(bx,by,choice.description,16,(cw-20)/max(0.7,_fit),max(0.7,_fit),max(0.7,_fit),0);
        }
        draw_set_color(_hover ? c_yellow : col);
        draw_text(bx,_card.bottom-20,_technology!=undefined ? "Pesquisar" : "Selecionar");
    }
    if (!rerolled_today) {
        var _rr=upgrade_reroll_rect();
        var _can=money>=reroll_price();
        var _over=point_in_rectangle(_mx,_my,_rr.left,_rr.top,_rr.right,_rr.bottom);
        draw_set_color(_can && _over ? make_color_rgb(75,95,109) : make_color_rgb(43,55,65));
        draw_rectangle(_rr.left,_rr.top,_rr.right,_rr.bottom,false);
        draw_set_color(_can ? c_white : c_gray);
        draw_text_transformed(gui_w/2,gui_h*0.82,"Novas opções: "+string(reroll_price())+" moedas",0.85,0.85,0);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
} else {
    // A pausa e o fim de jogo são desenhados pelo obj_menu
}

draw_set_color(c_white);
