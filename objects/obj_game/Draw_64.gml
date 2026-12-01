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
    var cw = min(280,(gui_w-64)/3);
    for (var i = 0; i < array_length(pending_upgrades); i++) {
        var choice = upgrade_pool[pending_upgrades[i]];
        var bx = gui_w/2 + (i-1)*(cw+8);
        var by = gui_h/2;
        draw_set_color(make_color_rgb(49,64,77));
        draw_rectangle(bx-cw/2,by-92,bx+cw/2,by+92,false);
        var col = c_white;
        if (choice.rarity == "Rara") col = make_color_rgb(105,195,245);
        if (choice.rarity == "Épica") col = make_color_rgb(215,148,244);
        draw_set_color(col);
        draw_rectangle(bx-cw/2,by-92,bx+cw/2,by+92,true);
        draw_text(bx,by-65,choice.rarity);
        draw_set_color(c_white);
        var name_fit = min(1,(cw-24)/max(1,string_width(choice.name)));
        draw_text_transformed(bx,by-30,choice.name,name_fit,name_fit,0);
        var desc_fit = 0.8;
        var wrap_w = (cw-24)/desc_fit;
        var desc_h = string_height_ext(choice.description,16,wrap_w)*desc_fit;
        if (desc_h > 48) desc_fit *= 48/desc_h;
        draw_text_ext_transformed(bx,by+10,choice.description,16,(cw-24)/desc_fit,desc_fit,desc_fit,0);
        draw_text(bx,by+66,"["+string(i+1)+"]");
    }
    if (!rerolled_today) draw_text_transformed(gui_w/2,gui_h*0.82,"[T] Novas opções: "+string(reroll_price())+" moedas",0.9,0.9,0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
} else {
    // A pausa e o fim de jogo são desenhados pelo obj_menu
}

draw_set_color(c_white);
