var gui_w = display_get_gui_width();
var gui_h = display_get_gui_height();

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
    draw_text(28, 102, "Imposto de hoje: " + string(tax));
    draw_set_color(c_white);

    // Aviso temporário, com fade nos últimos 30 frames
    if (notice_timer > 0) {
        draw_set_alpha(min(1, notice_timer / 30));
        draw_set_halign(fa_center);
        draw_text_transformed(gui_w / 2, 24, notice_text, 1.5, 1.5, 0);
        draw_set_halign(fa_left);
        draw_set_alpha(1);
    }
    if (instance_exists(obj_draw_GUI) && !obj_draw_GUI.show_inventory && obj_draw_GUI.placing_type == "") {
        var gui = obj_draw_GUI;
        draw_set_color(c_black);
        draw_set_alpha(0.60);
        draw_rectangle(16,140,292,226,false);
        draw_set_alpha(1);
        draw_set_color(c_white);
        var offer = get_contract();
        if (contract_claimed_day == day) draw_text_transformed(28,148,"Contrato entregue",0.85,0.85,0);
        else {
            draw_text_transformed(28,148,"Contrato opcional [J]",0.85,0.85,0);
            draw_text_transformed(28,168,gui.item_names[$ offer.type]+": "+string(gui.count_item(offer.type))+"/"+string(offer.qty)+"  +"+string(offer.reward),0.8,0.8,0);
        }
        draw_text_transformed(28,192,"[B] Terra: "+string(land_price())+" moedas | [F2] Dados",0.8,0.8,0);
        var goals = get_milestones();
        for (var i = 0; i < array_length(goals); i++) {
            var goal = goals[i];
            if (milestones[$ goal.key] == true) continue;
            draw_text_transformed(28,210,goal.description+" "+string(min(goal.progress,goal.goal))+"/"+string(goal.goal)+"  +"+string(goal.reward),0.75,0.75,0);
            break;
        }
        if (gui.land_mode) {
            draw_set_halign(fa_center);
            draw_text(gui_w/2,56,"Comprar terreno adjacente: "+string(land_price())+" moedas");
            draw_text_transformed(gui_w/2,80,"Clique esquerdo para comprar | Direito / Esc para sair",0.85,0.85,0);
            draw_set_halign(fa_left);
        }
        if (show_statistics) {
            var sx = max(304,gui_w-328);
            draw_set_alpha(0.8);
            draw_set_color(c_black);
            draw_rectangle(sx,16,gui_w-16, min(gui_h-16,430),false);
            draw_set_alpha(1);
            draw_set_color(c_white);
            draw_text(sx+12,28,"Estatísticas da partida");
            draw_text_transformed(sx+12,58,"Receita de vendas: "+string(sales_total),0.85,0.85,0);
            draw_text_transformed(sx+12,78,"Itens vendidos: "+string(sales_units),0.85,0.85,0);
            draw_text_transformed(sx+12,98,"Contratos: "+string(contract_total),0.85,0.85,0);
            draw_text_transformed(sx+12,118,"Territórios comprados: "+string(land_purchases),0.85,0.85,0);
            var names = variable_struct_get_names(production_totals);
            draw_text(sx+12,144,"Produção total");
            for (var i = 0; i < min(12,array_length(names)); i++) {
                var key = names[i];
                draw_text_transformed(sx+12,172+i*18,gui.item_names[$ key]+": "+string(production_totals[$ key]),0.8,0.8,0);
            }
        }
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
        draw_text(bx,by-30,choice.name);
        draw_text_ext_transformed(bx,by+8,choice.description,16,cw-20,0.8,0.8,0);
        draw_text(bx,by+66,"["+string(i+1)+"]");
    }
    if (!rerolled_today) draw_text_transformed(gui_w/2,gui_h*0.82,"[T] Novas opções: "+string(reroll_price())+" moedas",0.9,0.9,0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
} else {
    // A pausa e o fim de jogo são desenhados pelo obj_menu
}

draw_set_color(c_white);
