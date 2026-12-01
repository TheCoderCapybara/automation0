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
        if (show_catalog) right_limit = gui_w-560;
        else if (show_goals) right_limit = gui_w-470;
        else if (show_research) right_limit = gui_w-420;
        else if (show_statistics) right_limit = gui_w-328;
        var notice_left = 304;
        var notice_fit = min(1.1,max(1,right_limit-notice_left-24)/max(1,string_width(notice_text)));
        draw_text_transformed((notice_left+right_limit)/2, 24, notice_text, notice_fit, notice_fit, 0);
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
        var buttons = gui.hud_buttons();
        for (var n=0;n<array_length(buttons);n++) {
            var btn=buttons[n];
            var hover=gui.hud_hit(device_mouse_x_to_gui(0),device_mouse_y_to_gui(0)) == btn.id;
            draw_set_color(hover ? make_color_rgb(70,90,105) : make_color_rgb(40,48,55));
            draw_rectangle(btn.x,btn.y,btn.x+btn.w,btn.y+btn.h,false);
            draw_set_color(c_white);
            gui.draw_fit_label(btn.x+5,btn.y+4,btn.label,btn.w-10,0.75);
        }
        var offer = get_contract();
        if (contract_claimed_day == day) draw_text_transformed(28,148,"Contrato entregue",0.85,0.85,0);
        else {
            draw_text_transformed(28,148,"Contrato "+string(contract_choice+1)+"/3",0.8,0.8,0);
            gui.draw_fit_label(28,168,gui.item_names[$ offer.type]+": "+string(gui.count_item(offer.type))+"/"+string(offer.qty)+"  +"+string(offer.reward),252,0.8);
        }
        draw_text_transformed(28,192,"Terreno: "+string(land_price())+" moedas",0.8,0.8,0);
        var goals = get_milestones();
        for (var i = 0; i < array_length(goals); i++) {
            var goal = goals[i];
            if (milestones[$ goal.key] == true) continue;
            gui.draw_fit_label(28,210,goal.description+" "+string(min(goal.progress,goal.goal))+"/"+string(goal.goal)+"  +"+string(goal.reward),252,0.75);
            break;
        }
        if (gui.land_mode) {
            draw_set_halign(fa_center);
            draw_text(gui_w/2,56,"Comprar terreno adjacente: "+string(land_price())+" moedas");
            draw_text_transformed(gui_w/2,80,"Clique esquerdo para comprar | Direito / Esc para sair",0.85,0.85,0);
            draw_set_halign(fa_left);
        }
        if (show_factory_status) {
            draw_set_color(c_black);
            draw_set_alpha(0.65);
            draw_rectangle(16,234,292,279,false);
            draw_set_alpha(1);
            draw_set_color(c_white);
            draw_text_transformed(28,242,"Diagnóstico",0.85,0.85,0);
            draw_set_color(c_lime); draw_text_transformed(28,260,"Ativo",0.8,0.8,0);
            draw_set_color(c_yellow); draw_text_transformed(91,260,"Espera",0.8,0.8,0);
            draw_set_color(c_red); draw_text_transformed(162,260,"Sem energia",0.8,0.8,0);
            draw_set_color(c_white);
        }
        if (show_research) {
            var rx = max(304,gui_w-420);
            var ry = 16;
            draw_set_color(c_black);
            draw_set_alpha(0.88);
            draw_rectangle(rx,ry,gui_w-16,ry+380,false);
            draw_set_alpha(1);
            draw_set_color(c_white);
            draw_text(rx+12,ry+10,"Programas industriais");
            draw_text_transformed(rx+12,ry+34,"PgUp/PgDn: selecionar | K: entregar",0.85,0.85,0);
            for (var i=0; i<array_length(research_programs); i++) {
                var goal = research_goal(i);
                var yy = ry+61+i*46;
                if (i == research_selected) {
                    draw_set_color(make_color_rgb(46,76,90));
                    draw_rectangle(rx+6,yy-3,gui_w-22,yy+39,false);
                }
                draw_set_color(c_white);
                draw_text_transformed(rx+12,yy,research_programs[i].name+" | Nível "+string(goal.level),0.85,0.85,0);
                draw_text_transformed(rx+12,yy+18,gui.item_names[$ goal.type]+" "+string(goal.delivered)+"/"+string(goal.qty)+" | +"+string(goal.reward),0.75,0.75,0);
                draw_set_color(c_gray);
                draw_rectangle(rx+12,yy+35,gui_w-28,yy+38,false);
                draw_set_color(c_lime);
                draw_rectangle(rx+12,yy+35,rx+12+(gui_w-40-rx)*goal.delivered/goal.qty,yy+38,false);
            }
            draw_set_color(c_white);
            draw_text_transformed(rx+12,ry+344,"Y sobre caixa: vincular/desvincular pesquisa",0.75,0.75,0);
            draw_text_transformed(rx+12,ry+360,"Bônus atual: +"+string_format(research_bonus(research_programs[research_selected].key)*100,0,0)+"%",0.8,0.8,0);
        }
        if (show_catalog) {
            var cx = max(304,gui_w-560);
            var cy = 16;
            draw_set_color(c_black); draw_set_alpha(0.9);
            draw_rectangle(cx,cy,gui_w-16,cy+460,false);
            draw_set_alpha(1); draw_set_color(c_white);
            draw_text(cx+12,cy+10,"Catálogo industrial");
            draw_text_transformed(cx+12,cy+35,"PgUp/PgDn | Página "+string(catalog_page+1)+"/"+string(max(1,ceil(array_length(catalog_entries)/5))),0.85,0.85,0);
            for (var i=catalog_page*5; i<min(array_length(catalog_entries),catalog_page*5+5); i++) {
                var entry = catalog_entries[i];
                var recipe = entry.recipe;
                var yy = cy+60+(i mod 5)*78;
                gui.draw_item_icon(recipe.product,cx+28,yy+18,32,1);
                draw_set_color(c_white);
                gui.draw_fit_label(cx+50,yy,gui.item_names[$ recipe.product]+" x"+string(recipe.qty)+" | "+string(recipe.seconds)+" s",gui_w-cx-78,0.9);
                draw_text_transformed(cx+50,yy+17,gui.item_names[$ entry.machine],0.8,0.8,0);
                var input_value = 0;
                var input_text = "";
                for (var j=0; j<array_length(recipe.ingredients); j++) {
                    var ingredient = recipe.ingredients[j];
                    if (j>0) input_text += " + ";
                    input_text += string(ingredient.qty)+" "+gui.item_names[$ ingredient.type];
                    input_value += get_item_price(ingredient.type)*ingredient.qty;
                }
                gui.draw_fit_label(cx+12,yy+38,input_text,gui_w-cx-40,0.7);
                var profit = get_item_price(recipe.product)*recipe.qty-input_value;
                draw_set_color(profit>=0 ? c_lime : c_yellow);
                draw_text_transformed(cx+12,yy+61,"Margem de materiais: "+string(profit)+" moedas/ciclo (sem energia)",0.72,0.72,0);
                draw_set_color(c_gray); draw_line(cx+10,yy+76,gui_w-26,yy+76);
            }
            draw_set_color(c_white);
        }
        if (show_goals) {
            var gx = max(304,gui_w-470);
            var gy = 16;
            var goals = get_milestones();
            draw_set_color(c_black); draw_set_alpha(0.9);
            draw_rectangle(gx,gy,gui_w-16,gy+380,false);
            draw_set_alpha(1); draw_set_color(c_white);
            draw_text(gx+12,gy+10,"Marcos industriais");
            draw_text_transformed(gx+12,gy+34,"PgUp/PgDn | Página "+string(goals_page+1)+"/"+string(ceil(array_length(goals)/6)),0.8,0.8,0);
            for (var i=goals_page*6; i<min(array_length(goals),goals_page*6+6); i++) {
                var goal = goals[i];
                var yy = gy+60+(i mod 6)*50;
                var done = milestones[$ goal.key] == true;
                draw_set_color(done ? c_lime : c_white);
                draw_text_transformed(gx+12,yy,goal.name+(done ? " | Concluído" : ""),0.85,0.85,0);
                gui.draw_fit_label(gx+12,yy+18,goal.description+" | "+string(min(goal.progress,goal.goal))+"/"+string(goal.goal),gui_w-gx-40,0.72);
                draw_text_transformed(gx+12,yy+32,"Recompensa: "+string(goal.reward),0.72,0.72,0);
            }
            draw_set_color(c_white);
        }
        if (show_statistics && !show_research && !show_catalog && !show_goals) {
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
                gui.draw_fit_label(sx+12,172+i*18,gui.item_names[$ key]+": "+string(production_totals[$ key]),gui_w-sx-40,0.8);
            }
        }
        if (show_minimap && !show_catalog && !show_research && !show_goals) {
            // Mapa em escala da sala; minérios continuam sem revelar o tipo.
            var mw = min(260,gui_w*0.26);
            var max_mh = show_statistics ? max(32,gui_h-466) : max(32,gui_h-100);
            mw = min(mw,max_mh*room_width/max(1,room_height));
            var mh = mw*room_height/max(1,room_width);
            var mx = gui_w-mw-18;
            var my = gui_h-mh-18;
            var scale = mw/max(1,room_width);
            draw_set_color(make_color_rgb(20,34,49));
            draw_set_alpha(0.92);
            draw_rectangle(mx-5,my-24,mx+mw+5,my+mh+5,false);
            draw_set_alpha(1);
            draw_set_color(c_white);
            draw_text_transformed(mx,my-20,"Mapa",0.8,0.8,0);
            draw_set_color(make_color_rgb(65,115,67));
            with (obj_chao_grama) draw_rectangle(mx+x*scale,my+y*scale,mx+(x+64)*scale,my+(y+64)*scale,false);
            draw_set_color(make_color_rgb(168,174,182));
            with (obj_parent_breakable) draw_circle(mx+x*scale,my+y*scale,1.8,false);
            draw_set_color(make_color_rgb(210,172,93));
            with (obj_parent_construcao) {
                if (is_belt) draw_set_color(make_color_rgb(115,139,158)); else draw_set_color(make_color_rgb(210,172,93));
                draw_rectangle(mx+(x-grid_w*16)*scale,my+(y-grid_h*16)*scale,mx+(x+grid_w*16)*scale,my+(y+grid_h*16)*scale,false);
            }
            if (instance_exists(obj_camera)) {
                var view = obj_camera.camera;
                draw_set_color(c_white);
                draw_rectangle(mx+camera_get_view_x(view)*scale,my+camera_get_view_y(view)*scale,
                    mx+(camera_get_view_x(view)+camera_get_view_width(view))*scale,
                    my+(camera_get_view_y(view)+camera_get_view_height(view))*scale,true);
            }
            if (instance_exists(obj_player)) {
                draw_set_color(c_aqua);
                draw_circle(mx+obj_player.x*scale,my+obj_player.y*scale,3,false);
            }
            draw_set_color(c_white);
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
