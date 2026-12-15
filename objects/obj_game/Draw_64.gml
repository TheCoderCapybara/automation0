// No cooperativo o HUD (dia, tempo, moedas, imposto, avisos e conquistas) é o mesmo do solo; só pausa e fim de jogo ficam com o menu
if (scr_lab_world_active() && state != "upgrades" && state != "playing") exit;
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

    // Ciclo do dia: amanhecer frio nos primeiros segundos e entardecer quente que cresce até o imposto
    if (scr_fx_enabled()) {
        var _progress = clamp(1 - day_timer / day_length, 0, 1);
        if (_progress < 0.12) {
            draw_set_color(make_color_rgb(70, 110, 190));
            draw_set_alpha(0.10 * (1 - _progress / 0.12));
            draw_rectangle(0, 0, gui_w, gui_h, false);
        } else if (_progress > 0.70) {
            draw_set_color(make_color_rgb(255, 150, 60));
            draw_set_alpha(0.12 * (_progress - 0.70) / 0.30);
            draw_rectangle(0, 0, gui_w, gui_h, false);
        }
        draw_set_alpha(1);
    }

    // Painel do HUD
    draw_set_color(c_black);
    draw_set_alpha(0.55);
    draw_rectangle(16, 16, 292, 132, false);
    draw_set_alpha(1);

    draw_set_color(c_white);
    draw_text_transformed(28, 24, "Dia " + string(day), 1.5, 1.5, 0);
    draw_text(28, 58, "Tempo: " + time_text);
    // Barra fina do dia, logo abaixo do painel
    draw_set_color(make_color_rgb(49,59,63)); draw_rectangle(16,132,292,134,false);
    draw_set_color(make_color_rgb(150,190,220)); draw_rectangle(16,132,16+276*clamp(1-day_timer/day_length,0,1),134,false);
    draw_set_color(c_white);
    draw_text(28, 80, "Moedas: " + string(money));

    // Ganho recente de moedas: "+N" sobe e some ao lado do saldo (efeito desligado nas opções de efeitos)
    if (hud_money_prev == undefined) hud_money_prev = money;
    if (money > hud_money_prev) {
        hud_gain += money - hud_money_prev;
        hud_gain_timer = 75;
    }
    hud_money_prev = money;
    if (hud_gain_timer > 0) {
        hud_gain_timer -= 1;
        var _gain_t = 1 - hud_gain_timer / 75;
        draw_set_alpha(min(1, hud_gain_timer / 25));
        draw_set_color(make_color_rgb(140, 224, 160));
        draw_text(28 + string_width("Moedas: " + string(money)) + 8, 80 - (scr_fx_enabled() ? 6 * _gain_t : 0), "+" + string(hud_gain));
        draw_set_alpha(1);
        draw_set_color(c_white);
    } else hud_gain = 0;

    // Imposto de hoje: verde se já dá para pagar, vermelho se ainda falta dinheiro
    draw_set_color((money >= tax) ? c_lime : c_red);
    draw_text(28, 102, "Imposto de hoje: " + string(tax));
    draw_set_color(make_color_rgb(49,59,63)); draw_rectangle(28,123,280,127,false);
    draw_set_color(money>=tax?make_color_rgb(111,194,142):make_color_rgb(210,168,84));
    draw_rectangle(28,123,28+252*clamp(money/max(1,tax),0,1),127,false);
    draw_set_color(c_white);

    // Informação contextual, sem novo painel permanente: próxima meta e imposto.
    if (point_in_rectangle(device_mouse_x_to_gui(0),device_mouse_y_to_gui(0),16,16,292,132)) {
        var _hint=scr_lab_guest()?"Metas de produção: acompanhadas pelo anfitrião":progression_hint();
        var _tw=min(365,gui_w-32);
        draw_set_color(make_color_rgb(24,34,43));
        draw_rectangle(16,138,16+_tw,213,false);
        draw_set_color(make_color_rgb(130,152,166));
        draw_rectangle(16,138,16+_tw,213,true);
        draw_set_color(c_white);
        var _fit=min(0.88,(_tw-20)/max(1,string_width(_hint)));
        draw_text_transformed(26,149,_hint,_fit,_fit,0);
        var _next_tax="Próximo imposto: "+string(get_tax(day+1))+" moedas";
        var _tax_text=expedition_won!=""?"Expedição concluída | "+_next_tax:_next_tax;
        var _tax_fit=min(0.85,(_tw-20)/max(1,string_width(_tax_text)));
        draw_text_transformed(26,174,_tax_text,_tax_fit,_tax_fit,0);
        var _ep=scr_lab_guest()?{name:"Expedição",progress:0}:expedition_progress();
        var _et=_ep.name+": "+string(round(100*_ep.progress))+"% | dia 11+"; var _ef=min(0.75,(_tw-20)/max(1,string_width(_et))); draw_text_transformed(26,192,_et,_ef,_ef,0);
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
        var _x=gui_w-16-_w+(scr_fx_enabled()?(1-_ease)*(_w+16):0);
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
        else if (choice.rarity=="Especialização") col=make_color_rgb(120,210,185);
        else if (choice.rarity=="Épica") col=make_color_rgb(215,148,244);
        else if (choice.rarity=="Evolução") col=make_color_rgb(244,205,96);
        draw_set_color(col);
        draw_rectangle(_card.left,_card.top,_card.right,_card.bottom,true);
        var _label=choice.rarity+((choice[$ "path"]!=undefined && choice.path!="") ? " · "+choice.path : "");
        var _label_fit=min(1,(cw-16)/max(1,string_width(_label)));
        draw_text_transformed(bx,_card.top+19,_label,_label_fit,_label_fit,0);
        draw_set_color(c_white);
        var name_fit=min(1,(cw-20)/max(1,string_width(choice.name)));
        draw_text_transformed(bx,_card.top+43,choice.name,name_fit,name_fit,0);
        // Marca de categoria e níveis sem mudar a área clicável.
        var _family=choice[$ "family"];
        var _symbol=-1;
        if (_family!=undefined) {
            if (_family=="wood") _symbol=asset_get_index("spr_log");
            else if (_family=="mineral") _symbol=asset_get_index("spr_ore_iron");
            else if (_family=="farm") _symbol=asset_get_index("spr_wheat");
            else if (_family=="fauna") _symbol=asset_get_index("spr_monkey");
        }
        if (_card.bottom-_card.top>205 && _symbol>=0) {
            var _scale=24/max(sprite_get_width(_symbol),sprite_get_height(_symbol));
            draw_sprite_ext(_symbol,0,bx,by-28,_scale,_scale,0,c_white,1);
        }
        // Melhorias sem limite mostram o nível atual e o próximo
        if (_technology==undefined && choice[$ "cap"]==undefined && _card.bottom-_card.top>205) {
            draw_set_color(col);
            draw_text_transformed(bx,_card.bottom-45,"Nível "+string(upgrade_level(choice.key))+" → "+string(upgrade_level(choice.key)+1),0.8,0.8,0);
            draw_set_color(c_white);
        }
        if (_technology==undefined && choice[$ "cap"]!=undefined && _card.bottom-_card.top>205) {
            var _cap=choice.cap; var _level=upgrade_level(choice.key);
            for (var _j=0;_j<_cap;_j++) {
                var _px=bx-(_cap-1)*7+_j*14;
                draw_set_color(_j<_level?col:make_color_rgb(73,91,99));
                draw_rectangle(_px-4,_card.bottom-45,_px+4,_card.bottom-41,false);
            }
            draw_set_color(c_white);
        }
        if (_technology!=undefined) {
            var _entry=tech_by_key[$ _technology];
            var _items_text=_entry[$ "summary"];
            if (_items_text==undefined) {
                _items_text="";
                for (var _j=0;_j<min(3,array_length(_entry.items));_j++) {
                    var _label=tech_item_labels[$ _entry.items[_j]];
                    if (_label==undefined) _label=_entry.items[_j];
                    if (_j>0) _items_text+=", ";
                    _items_text+=_label;
                }
                if (array_length(_entry.items)>3) _items_text+=" e mais";
            }
            draw_text_ext_transformed(bx,by+3,_items_text,16,(cw-24)/0.85,0.85,0.85,0);
        } else {
            var _fit=min(0.9,(cw-20)/max(1,string_width(choice.description)));
            draw_text_ext_transformed(bx,by,choice.description,16,(cw-20)/max(0.7,_fit),max(0.7,_fit),max(0.7,_fit),0);
        }
        draw_set_color(_hover ? c_yellow : col);
        draw_text(bx,_card.bottom-20,_technology!=undefined ? "Pesquisar" : "Selecionar");
        if (scr_lab_world_active()) {
            // Votação em grupo: contagem de votos e destaque do voto deste jogador
            var _vote_counts=variable_global_exists("lab_vote_counts") ? global.lab_vote_counts : [];
            var _vote_total=i<array_length(_vote_counts) ? _vote_counts[i] : 0;
            draw_set_color(c_white);
            draw_text_transformed(bx,_card.bottom+16,"Votos: "+string(_vote_total),0.85,0.85,0);
            if (variable_global_exists("lab_my_vote") && global.lab_my_vote==i) {
                draw_set_color(c_yellow);
                draw_rectangle(_card.left-3,_card.top-3,_card.right+3,_card.bottom+3,true);
                draw_text_transformed(bx,_card.top-14,"Seu voto",0.85,0.85,0);
            }
        }
    }
    if (scr_lab_world_active() && variable_global_exists("lab_vote_left")) {
        draw_set_color(c_white);
        draw_text_transformed(gui_w/2,gui_h*0.27,"Votação em grupo — tempo restante: "+string(global.lab_vote_left)+" s",0.85,0.85,0);
    }
    if (!rerolled_today && !scr_lab_world_active()) {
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
