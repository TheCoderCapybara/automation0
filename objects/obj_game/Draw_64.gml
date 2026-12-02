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

    // Aviso temporário, com fade nos últimos 30 frames
    if (notice_timer > 0) {
        draw_set_alpha(min(1, notice_timer / 30));
        draw_set_halign(fa_center);
        var right_limit = gui_w-16;
        var notice_left = 304;
        var notice_fit = min(1.1,max(1,right_limit-notice_left-24)/max(1,string_width(notice_text)));
        draw_text_transformed((notice_left+right_limit)/2, 24, notice_text, notice_fit, notice_fit, 0);
        draw_set_halign(fa_left);
        draw_set_alpha(1);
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
