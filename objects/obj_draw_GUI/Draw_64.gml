// A tela de compra representa o arquipélago real, com setores proporcionais.
if (land_mode && instance_exists(obj_game)) {
    var layout = land_screen_layout();
    var cell = layout.cell;
    var game = obj_game;
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    var hover = game.land_at(floor((mx-layout.x)/cell),floor((my-layout.y)/cell));
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(18,31,43));
    draw_rectangle(0,0,gui_w,gui_h,false);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(c_white);
    draw_text_transformed(gui_w/2,layout.y-54,"Comprar ilhas",1.7,1.7,0);
    draw_text(gui_w/2,layout.y-26,string(game.money)+" moedas");
    for (var n=0;n<array_length(game.land_sectors);n++) {
        var sector = game.land_sectors[n];
        var bx = layout.x+sector.left*cell;
        var by = layout.y+sector.top*cell;
        var ex = layout.x+sector.right*cell;
        var ey = layout.y+sector.bottom*cell;
        var can_buy = game.land_can_buy(sector.col,sector.row);
        var hot = hover != undefined && hover.col==sector.col && hover.row==sector.row;
        draw_set_color(hot && can_buy ? make_color_rgb(36,62,79) : make_color_rgb(23,40,55));
        draw_rectangle(bx+1,by+1,ex-1,ey-1,false);
        var preview = sector.owned ? sector.owned_tiles : sector.tiles;
        var _base=scr_biome_color(sector.biome);
        for (var k=0;k<array_length(preview);k++) {
            var tile = preview[k];
            draw_set_color(merge_color(_base,make_color_rgb(23,40,55),sector.owned?(tile.frame==0?0:0.13):(can_buy?0.22:0.62)));
            var tx = layout.x+tile.tx*cell;
            var ty = layout.y+tile.ty*cell;
            draw_rectangle(tx,ty,tx+cell-1,ty+cell-1,false);
        }
        draw_set_color(hot && can_buy ? c_white : make_color_rgb(66,91,106));
        draw_rectangle(bx+1,by+1,ex-1,ey-1,true);
        var _locked=!sector.owned && !profile_island_unlocked(sector.biome);
        if (sector.owned || can_buy || _locked) {
            var label = scr_biome_name(sector.biome)+" · "+(sector.owned?"Adquirida":(_locked?string(profile_island_requirement(sector.biome))+" conquistas":string(sector.price)+" moedas"));
            var scale = min(0.9,(ex-bx-12)/max(1,string_width(label)));
            var half = string_width(label)*scale/2+5;
            var label_x = (bx+ex)/2;
            var label_y = (by+ey)/2;
            draw_set_color(make_color_rgb(22,33,41));
            draw_rectangle(label_x-half,label_y-10,label_x+half,label_y+10,false);
            draw_set_color(sector.owned ? make_color_rgb(180,225,180) : (_locked?c_gray:(game.money>=sector.price?c_white:make_color_rgb(219,128,117))));
            draw_text_transformed(label_x,label_y,label,scale,scale,0);
        }
    }
    // Exibe apenas as pontes reais, nunca caminhos ainda não construídos.
    draw_set_color(make_color_rgb(179,140,91));
    with (obj_chao_jangada) {
        var px = layout.x+floor(x/64)*cell;
        var py = layout.y+floor(y/64)*cell;
        var _inset=cell>=4?1:0;
        draw_rectangle(px+_inset,py+_inset,px+cell-1-_inset,py+cell-1-_inset,false);
    }
    var detail = "Selecione uma ilha vizinha para comprar.";
    if (hover != undefined) {
        var area = hover.owned ? array_length(hover.owned_tiles) : hover.area;
        detail = scr_biome_name(hover.biome)+" | "+string(area)+" tiles | "+string(game.land_spawn_limit())+" vagas naturais";
        if (hover.biome=="fauna" && !game.tech_has("animals")) detail+=" | Requer Animais";
        if (hover.biome=="plants" && !game.tech_has("plants") && !game.tech_has("animals")) detail+=" | Requer Mais plantas ou Animais";
        if (hover.owned && hover.spawner!=undefined && instance_exists(hover.spawner)) detail+=" | "+string(hover.spawner.get_resource_count())+" ocupadas";
        if (!hover.owned) {
            if (!profile_island_unlocked(hover.biome)) detail+=" | Bloqueado: "+string(profile_achievement_count())+"/"+string(profile_island_requirement(hover.biome))+" conquistas";
            else if (game.land_can_buy(hover.col,hover.row)) detail += " | "+string(hover.price)+" moedas";
            else detail += " | Adquira uma ilha vizinha primeiro";
        }
    }
    draw_set_color(c_white);
    draw_fit_label(gui_w/2,layout.y+layout.rows*cell+20,detail,gui_w-64,1);
    draw_fit_label(gui_w/2,layout.y+layout.rows*cell+46,"Esc / botão direito: voltar",gui_w-64,0.85);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    exit;
}
// Posicionando uma construção: instruções e botão de cancelar
if (placing_type != "") {
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(c_white);
    draw_text(gui_w / 2, 40, "Clique esquerdo: construir aqui   Clique direito / Esc: cancelar");
    if (!placing_valid) {
        draw_set_color(c_red);
        draw_text(gui_w / 2, 64, placing_type == "bridge" ? "Local inválido: água livre adjacente ao alcance" : "Local inválido: precisa ser grama livre ao seu alcance");
        draw_set_color(c_white);
    }

    // Botão de cancelar, no mesmo estilo dos menus
    var cancel_button = make_button("cancel", "Cancelar", cancel_x, cancel_y, cancel_w, cancel_h, true, undefined);
    var over_cancel = point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), cancel_x, cancel_y, cancel_x + cancel_w, cancel_y + cancel_h);
    draw_ui_button(cancel_button, over_cancel);
    draw_text_transformed(cancel_x + cancel_w / 2, cancel_y + cancel_h / 2, "Cancelar", 1.25, 1.25, 0);

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

// Barra permanente, com quantidade real do inventário.
draw_set_halign(fa_left);
draw_set_valign(fa_top);
for (var h = 0; h < 10; h++) {
    var bx = hotbar_x+h*hotbar_slot;
    var by = hotbar_y;
    var kind = hotbar[h];
    draw_set_color(h==hotbar_selected ? make_color_rgb(103,85,31) : make_color_rgb(46,51,57));
    draw_rectangle(bx,by,bx+hotbar_slot-2,by+hotbar_slot-2,false);
    draw_set_color(h==hotbar_selected?c_yellow:c_gray);
    draw_rectangle(bx,by,bx+hotbar_slot-2,by+hotbar_slot-2,true);
    if(h==hotbar_selected) draw_rectangle(bx+1,by+1,bx+hotbar_slot-3,by+hotbar_slot-3,true);
    if (kind != "") {
        var qty = count_item(kind);
        draw_item_icon(kind,bx+(hotbar_slot-2)/2,by+(hotbar_slot-2)/2,hotbar_slot-2,qty>0?1:0.35);
        draw_slot_count(bx,by,hotbar_slot,qty);
    }
    draw_set_color(c_white);
    draw_text_transformed(bx+2,by+1,string((h+1) mod 10),0.65,0.65,0);
}
if (show_inventory && !instance_exists(industrial_target)) {
    draw_set_halign(fa_center);
    draw_text_transformed(gui_w/2,hotbar_y-18,"Fixe uma construção na barra para posicioná-la | Direito: limpar",0.75,0.75,0);
    draw_set_halign(fa_left);
}
if (instance_exists(module_target) && show_inventory) {
    var _mp=module_panel_layout();
    var _machine=module_target;
    var _hover=module_slot_at(device_mouse_x_to_gui(0),device_mouse_y_to_gui(0));
    draw_set_color(make_color_rgb(25,35,44));
    draw_roundrect(_mp.x,_mp.y,_mp.x+_mp.w,_mp.y+_mp.h,false);
    draw_set_color(make_color_rgb(145,166,176));
    draw_roundrect(_mp.x,_mp.y,_mp.x+_mp.w,_mp.y+_mp.h,true);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    draw_set_color(c_white);
    draw_fit_label(_mp.x+_mp.w/2,_mp.y+20,item_names[$ _machine.item_type]+" — Módulos",_mp.w-86,1);
    draw_text(_mp.x+_mp.w-22,_mp.y+20,"X");
    var _labels=["Capacidade","Velocidade","Eficiência"];
    var _roman=["","I","II","III","IV"];
    for (var _i=0;_i<3;_i++) {
        var _cx=_mp.x+(_i+0.5)*_mp.step;
        var _sx=_cx-16;
        var _sy=_mp.y+65;
        var _cap=_machine.module_cap(_i);
        var _qty=_machine.installed_modules[_i];
        var _best=module_best_available(_i,_qty);
        var _kind=scr_module_item(_i,max(1,_qty));
        draw_set_color(c_white);
        draw_fit_label(_cx,_mp.y+48,_labels[_i],_mp.step-8,0.9);
        draw_sprite(spr_inventory,0,_sx,_sy);
        draw_item_icon(_kind,_cx,_sy+16,32,_qty>0?1:0.28);
        if (_hover==_i) { draw_set_color(c_yellow); draw_rectangle(_sx,_sy,_sx+31,_sy+31,true); }
        if (_qty>0) draw_slot_count(_sx,_sy,32,1);
        draw_set_halign(fa_center); draw_set_valign(fa_middle);
        draw_set_color(_cap>0?c_white:c_gray);
        draw_fit_label(_cx,_mp.y+114,_cap>0?(_qty>0?"Nível "+_roman[_qty]+" (1/1)":"Vazio (0/1)"):"Incompatível",_mp.step-8,0.85);
        draw_fit_label(_cx,_mp.y+136,_cap>0?"+"+string(_qty*25)+"%":"—",_mp.step-8,0.73);
        draw_fit_label(_cx,_mp.y+157,_best>0?"Disponível: "+_roman[_best]+" (+"+string(_best*25)+"%)":"Sem módulo melhor",_mp.step-8,0.75);
    }
    draw_set_color(c_white);
    draw_fit_label(_mp.x+_mp.w/2,_mp.y+187,"Esquerdo: instalar/melhorar | Direito: retirar",_mp.w-16,0.8);
    draw_set_halign(fa_left); draw_set_valign(fa_top);
    exit;
}
if (!show_inventory) {
    if (module_tool_equipped) {
        draw_item_icon("upgrade_wrench",device_mouse_x_to_gui(0)+17,device_mouse_y_to_gui(0)+17,32,1);
        draw_set_halign(fa_center); draw_set_valign(fa_middle);
        draw_set_color(c_white);
        draw_fit_label(gui_w/2,hotbar_y-16,"Chave de melhoria equipada | Direito: módulos | Esc: guardar",gui_w-24,0.8);
        draw_set_halign(fa_left); draw_set_valign(fa_top);
    }
    exit;
}

draw_sprite(spr_back_inventory, 0, panel_x, panel_y);
if (!instance_exists(industrial_target)) {
    var actions = land_buttons();
    for (var bi=0;bi<array_length(actions);bi++) {
        var action = actions[bi];
        var over = point_in_rectangle(device_mouse_x_to_gui(0),device_mouse_y_to_gui(0),action.x,action.y,action.x+action.w,action.y+action.h);
        draw_set_color(over ? make_color_rgb(70,90,105) : make_color_rgb(36,54,69));
        draw_rectangle(action.x,action.y,action.x+action.w,action.y+action.h,false);
        draw_set_color(c_white);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_fit_label(action.x+action.w/2,action.y+action.h/2,action.label,action.w-12,1);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

// Espaço de venda: painel à direita com 1 slot
if (sell_open) {
    draw_sprite(spr_back_venda, 0, sell_panel_x, sell_panel_y);

    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    var caption = "VENDA";
    draw_text_transformed(sell_panel_x + sell_panel_w / 2, sell_panel_y + 18, caption, 0.8, 0.8, 0);
    draw_sprite(spr_inventory, 0, sell_slot_x, sell_slot_y);
    draw_text_transformed(sell_panel_x + sell_panel_w / 2, sell_panel_y + 88, "Solte aqui", 0.8, 0.8, 0);
}

if (instance_exists(industrial_target)) {
    var machine = industrial_target;
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    if (machine.is_belt) {
        draw_text(craft_x, craft_y, item_names[$ machine.item_type]);
        draw_text_transformed(craft_x,craft_y+34,"Transporte passivo — sem combustível",0.75,0.75,0);
    } else if (machine.item_type == "replantadora") {
        draw_text(craft_x,craft_y,"Replantadora");
        draw_text(craft_x,craft_y+32,"Crescimento base: "+string(REPLANT_SECONDS)+" s.");
        var progress = clamp(machine.machine_timer/(REPLANT_SECONDS*game_get_speed(gamespeed_fps)),0,1);
        if (machine.find_planted_tree() != noone) progress = 1;
        draw_set_color(c_gray);
        draw_rectangle(craft_x,craft_y+64,craft_x+160,craft_y+70,false);
        draw_set_color(c_lime);
        draw_rectangle(craft_x,craft_y+64,craft_x+160*progress,craft_y+70,false);
        draw_set_color(c_white);
    } else if (machine.is_power_node) {
        draw_text(craft_x,craft_y,item_names[$ machine.item_type]);
        draw_text_transformed(craft_x,craft_y+34,"Rede elétrica",0.9,0.9,0);
        draw_text_transformed(craft_x,craft_y+56,"Conexão: 128 px | Cobertura: 96 px",0.75,0.75,0);
        if (machine.item_type == "gerador") {
            var load = 0;
            if (instance_exists(obj_game) && machine.generator_epoch >= obj_game.power_frame-1) load = machine.generator_load;
            draw_text(craft_x,craft_y+92,"Carga: "+string(load)+"/"+string(machine.generator_capacity));
        }
        if (machine.item_type == "painel_solar" && instance_exists(obj_game)) {
            draw_text(craft_x,craft_y+92,"Geração: "+string(obj_game.solar_capacity())+" consumidores");
        }
        if (machine.item_type == "acumulador") {
            var energy = clamp(machine.battery_energy/max(1,machine.battery_capacity),0,1);
            draw_text(craft_x,craft_y+82,"Carga: "+string(round(100*energy))+"%");
            draw_set_color(c_gray); draw_rectangle(craft_x,craft_y+103,craft_x+160,craft_y+109,false);
            draw_set_color(c_lime); draw_rectangle(craft_x,craft_y+103,craft_x+160*energy,craft_y+109,false);
            draw_set_color(c_white);
        }
        draw_text_transformed(craft_x,craft_y+116,"Rede elétrica exibida automaticamente",0.8,0.8,0);
    } else if (machine.item_type=="cabana_extracao") {
        draw_text(craft_x,craft_y,"Cabana de extração");
        draw_fit_label(craft_x,craft_y+76,"Macacos: "+string(machine.worker_count())+"/"+string(machine.worker_limit()),164,0.85);
        draw_fit_label(craft_x,craft_y+94,machine.energy_available()?"Área: 4 × 4 tiles":"Sem alimentação",164,0.8);
        if (obj_game.tech_has("monkey_tools")) draw_fit_label(craft_x+176,craft_y+90,"2º slot: ferramenta",164,0.7);
        if (obj_game.upgrade_level("worker_roles")>0) {
            for (var _w=0;_w<machine.worker_count();_w++) {
                var _role=machine.worker_role(_w);
                var _wx=craft_x+_w*32;
                draw_set_color(_role==0?make_color_rgb(63,102,73):(_role==1?make_color_rgb(51,97,130):make_color_rgb(130,98,51)));
                draw_rectangle(_wx,craft_y+167,_wx+29,craft_y+188,false);
                draw_set_color(c_white);
                draw_fit_label(_wx+3,craft_y+169,(_role==0?"C":(_role==1?"T":"M"))+string(_w+1),25,0.8);
            }
            draw_fit_label(craft_x,craft_y+191,obj_game.upgrade_level("worker_repair")>0?"Clique: coleta / transporte / manutenção":"Clique: coleta / transporte",craft_w-8,0.7);
        }
    } else if (machine.item_type=="curral") {
        draw_text(craft_x,craft_y,"Curral");
        draw_fit_label(craft_x,craft_y+76,"Animal domesticado + ração",164,0.8);
    } else if (machine.is_harvester) {
        draw_text(craft_x,craft_y,item_names[$ machine.item_type]);
        var status = "Aguardando recurso próximo";
        if (instance_exists(machine.harvest_target)) status = "Colhendo";
        if (machine.output_space(machine.harvest_product) < machine.harvest_qty) status = "Saída cheia";
        else if (instance_exists(machine.harvest_target) && !machine.energy_available()) status = "Sem combustível";
        draw_text_transformed(craft_x,craft_y+36,status,0.8,0.8,0);
        var progress = machine.machine_timer > 0 ? 1-machine.machine_timer/machine.harvest_time : 0;
        draw_set_color(c_gray);
        draw_rectangle(craft_x,craft_y+64,craft_x+160,craft_y+70,false);
        draw_set_color(c_lime);
        draw_rectangle(craft_x,craft_y+64,craft_x+160*clamp(progress,0,1),craft_y+70,false);
        draw_set_color(c_white);
    } else if (machine.is_extractor) {
        draw_text(craft_x,craft_y,"Extrator mineral");
        var deposit = machine.deposit_target;
        if (!instance_exists(deposit)) deposit = noone;
        var reserve = 0;
        if (deposit != noone) reserve = deposit.reserve;
        var status = "Jazida esgotada";
        if (reserve > 0) {
            status = "Extraindo";
            if (machine.output_space(deposit.block_type) <= 0) status = "Saída cheia";
            else if (!machine.energy_available()) status = machine.electric_only ? "Sem energia elétrica" : "Sem combustível";
        }
        draw_fit_label(craft_x,craft_y+48,status,168,0.85);
        var rate = 60*game_get_speed(gamespeed_fps)*machine.local_speed()/machine.extraction_time;
        if (instance_exists(obj_game)) rate *= obj_game.upgrade_factor("extraction",0.2);
        draw_fit_label(craft_x,craft_y+72,"Capacidade: "+string_format(rate,0,1)+"/min",168,0.75);
        if (reserve <= 0) {
            var cost = machine.prospect_cost();
            draw_fit_label(craft_x,craft_y+90,"Prospecção: P",168,0.7);
            draw_fit_label(craft_x+176,craft_y+100,string(cost.gear)+" engr. + "+string(cost.ceramic)+" cer.",craft_w-180,0.7);
            draw_text_transformed(craft_x+176,craft_y+116,string(cost.money)+" moedas",0.7,0.7,0);
        }
    } else {
        draw_text(craft_x, craft_y, item_names[$ machine.item_type] + " - Entrada");
    }
    if (machine.electric_only) {
        draw_fit_label(craft_x+176,craft_y+33,"Rede elétrica",craft_w-180,0.85);
        draw_fit_label(craft_x+176,craft_y+50,machine.grid_powered()?"Ativa":"Aguardando energia",craft_w-180,0.75);
    }
    if (machine.has_fuel_slot) {
        var fx = craft_x + 176;
        var fy = craft_y + 32;
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        draw_text_transformed(fx, fy-18, (machine.item_type=="cabana_extracao" || machine.item_type=="curral")?"Alimentação":"Combustível", 0.8, 0.8, 0);
        draw_sprite(spr_inventory,0,fx,fy);
        if (machine.fuel_slot != undefined) {
            draw_item_icon(machine.fuel_slot.type,fx+16,fy+16,32,1);
            draw_slot_count(fx,fy,32,machine.fuel_slot.qty);
        }
        draw_set_color(c_gray);
        draw_rectangle(fx,fy+38,fx+96,fy+44,false);
        draw_set_color(c_lime);
        draw_rectangle(fx,fy+38,fx+96*clamp(machine.fuel_timer/max(1,machine.fuel_duration),0,1),fy+44,false);
        draw_set_color(c_white);
        if (machine.grid_powered()) draw_text_transformed(fx,fy+48,"Rede ativa",0.75,0.75,0);
    }
    for (var i = 0; i < array_length(machine.input_slots); i++) {
        var sx = craft_x + (i mod 5)*slot_size;
        var sy = craft_y + 32 + (i div 5)*slot_size;
        draw_sprite(spr_inventory,0,sx,sy);
        var entry = machine.input_slots[i];
        if (entry != undefined) {
            draw_item_icon(entry.type, sx + slot_size / 2, sy + slot_size / 2, slot_size, 1);
            draw_slot_count(sx,sy,slot_size,entry.qty);
        }
    }
    if (machine.item_type == "deposito") {
        draw_set_color(machine.export_enabled ? make_color_rgb(65,115,83) : make_color_rgb(52,64,76));
        draw_rectangle(craft_x,craft_y+104,craft_x+160,craft_y+128,false);
        draw_set_color(c_white);
        draw_text_transformed(craft_x+6,craft_y+108,machine.export_enabled ? "Exportação: ligada" : "Exportação: desligada",0.8,0.8,0);
        draw_set_color(make_color_rgb(52,64,76));
        draw_rectangle(craft_x,craft_y+132,craft_x+160,craft_y+156,false);
        draw_rectangle(craft_x,craft_y+160,craft_x+160,craft_y+184,false);
        draw_set_color(c_white);
        draw_fit_label(craft_x+6,craft_y+136,"Filtro: "+(machine.export_filter == "" ? "Todos" : item_names[$ machine.export_filter]),148,0.75);
        draw_text_transformed(craft_x+6,craft_y+164,"Reserva por tipo: "+string(machine.export_reserve),0.75,0.75,0);
        draw_text_transformed(craft_x,craft_y+188,"Item na mão define o filtro",0.7,0.7,0);
    }
    if (machine.item_type == "divisor") {
        draw_set_color(make_color_rgb(52,64,76));
        draw_rectangle(craft_x,craft_y+126,craft_x+176,craft_y+152,false);
        draw_set_color(c_white);
        var name = machine.filter_type == "" ? "Alternar saídas" : item_names[$ machine.filter_type];
        draw_fit_label(craft_x+6,craft_y+130,name,164,0.8);
        draw_text_transformed(craft_x,craft_y+160,"Clique com item: filtro; vazio: alternar",0.75,0.75,0);
        if (instance_exists(obj_game) && obj_game.upgrade_level("demand_routes")>0) {
            draw_set_color(make_color_rgb(52,64,76)); draw_rectangle(craft_x,craft_y+182,craft_x+176,craft_y+206,false);
            draw_set_color(c_white); draw_fit_label(craft_x+4,craft_y+185,machine.demand_priority?"Prioridade: demanda":"Prioridade: alternada",168,0.8);
        }
    }
    if (machine.item_type == "estacao_manutencao") {
        draw_fit_label(craft_x,craft_y+108,"Alcance: 112 px | 25 HP por kit",craft_w-8,0.8);
        draw_fit_label(craft_x,craft_y+128,"Recebe kits e repara estruturas automaticamente.",craft_w-8,0.75);
        var _maint_progress=instance_exists(machine.maintenance_target) ? clamp(1-machine.machine_timer/max(1,2*game_get_speed(gamespeed_fps)),0,1) : 0;
        draw_set_color(c_gray);
        draw_rectangle(craft_x,craft_y+152,craft_x+160,craft_y+158,false);
        draw_set_color(c_lime);
        draw_rectangle(craft_x,craft_y+152,craft_x+160*_maint_progress,craft_y+158,false);
        draw_set_color(c_white);
    }
    if (machine.item_type == "sell_box") {
        draw_fit_label(craft_x,craft_y+32,"Vende automaticamente o que chega pela entrada.",craft_w-8,0.75);
    }
    if (machine.recipe_mode_count() > 0) {
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        var _mode_count=machine.recipe_mode_count();
        var _mode_step=_mode_count>3 ? 160 : 160/_mode_count;
        var _available_count=0;
        for (var _mi=0;_mi<_mode_count;_mi++) if (machine.recipe_mode_available(_mi)) _available_count++;
        for (var _mi=0; _mi<(_mode_count>3?1:_mode_count); _mi++) {
            var mode=_mode_count>3 ? machine.recipe_mode : _mi;
            var bx = craft_x + _mi*_mode_step;
            var by = craft_y+76;
            draw_set_color(make_color_rgb(35,60,90));
            if (machine.recipe_mode == mode) draw_set_color(make_color_rgb(70,110,150));
            draw_rectangle(bx,by,bx+_mode_step-4,by+24,false);
            draw_set_color(machine.recipe_mode_available(mode) ? c_white : c_gray);
            draw_rectangle(bx,by,bx+_mode_step-4,by+24,true);
            var mode_name = machine.recipe_mode_name(mode);
            if (_mode_count>3) mode_name=(_available_count>1?"Trocar: ":"Receita: ")+mode_name;
            if (!machine.recipe_mode_available(mode)) mode_name += " (bloq.)";
            var label_scale = min(0.8,(_mode_step-8)/max(1,string_width(mode_name)));
            draw_text_transformed(bx+(_mode_step-4)/2,by+12,mode_name,label_scale,label_scale,0);
        }
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
    if (array_length(machine.output_slots) > 0) {
        draw_text(craft_x,craft_y+108,"Saída");
        for (var i = 0; i < array_length(machine.output_slots); i++) {
            var sx = craft_x+i*slot_size;
            var sy = craft_y+128;
            draw_sprite(spr_inventory,0,sx,sy);
            var entry = machine.output_slots[i];
            if (entry != undefined) {
                draw_item_icon(entry.type, sx + slot_size / 2, sy + slot_size / 2, slot_size, 1);
                draw_slot_count(sx,sy,slot_size,entry.qty);
            }
        }
    }
    if (machine.is_extractor) {
        var progress = 0;
        if (machine.machine_timer > 0) progress = clamp(1-machine.machine_timer/machine.extraction_time,0,1);
        draw_set_color(c_gray);
        draw_rectangle(craft_x,craft_y+184,craft_x+craft_w-8,craft_y+192,false);
        draw_set_color(c_lime);
        draw_rectangle(craft_x,craft_y+184,craft_x+(craft_w-8)*progress,craft_y+192,false);
        draw_set_color(c_white);
        draw_text(craft_x,craft_y+200,"Extraídos: "+string(machine.produced_total));
    }
    if (machine.is_belt) {
        var status = "Sem combustível";
        if (machine.energy_available()) {
            status = "Aguardando carga";
            if (machine.belt_item != "") {
                status = "Transportando";
                if (machine.belt_progress >= 1) status = "Aguardando saída";
            }
        }
        draw_text(craft_x,craft_y+94,status);
    }
    if (array_length(machine.industrial_recipes) > 0) {
        var idx = clamp(machine.active_recipe,0,array_length(machine.industrial_recipes)-1);
        var recipe = machine.industrial_recipes[idx];
        if (machine.active_recipe < 0 || !machine.recipe_allowed(recipe)) {
            for (var i = 0; i < array_length(machine.industrial_recipes); i++) {
                var candidate = machine.industrial_recipes[i];
                if (!machine.recipe_allowed(candidate)) continue;
                recipe = candidate;
                if (machine.has_ingredients(candidate)) break;
            }
        }
        var status = "Aguardando ingredientes";
        if (machine.active_recipe < 0) {
            for (var i = 0; i < array_length(machine.industrial_recipes); i++) {
                var candidate = machine.industrial_recipes[i];
                if (machine.recipe_allowed(candidate) && machine.has_ingredients(candidate) && machine.output_space(candidate.product) < candidate.qty) {
                    status = "Saída cheia";
                    break;
                }
            }
        }
        var progress = 0;
        if (machine.active_recipe >= 0) {
            status = "Produzindo";
            progress = clamp(1-machine.machine_timer/machine.production_time,0,1);
            if (machine.output_space(recipe.product) < recipe.qty) status = "Saída cheia";
        }
        if (!machine.energy_available()) status = "Sem combustível";
        draw_fit_label(craft_x,craft_y+164,recipe.name + " - " + status,craft_w-8,0.8);
        draw_set_color(c_gray);
        draw_rectangle(craft_x,craft_y+184,craft_x+craft_w-8,craft_y+192,false);
        draw_set_color(c_lime);
        draw_rectangle(craft_x,craft_y+184,craft_x+(craft_w-8)*progress,craft_y+192,false);
        draw_set_color(c_white);
        var rate = recipe.qty*60/recipe.seconds*machine.local_speed();
        if (instance_exists(obj_game)) rate*=obj_game.upgrade_factor("production",0.1);
        var actual = machine.produced_total*60*game_get_speed(gamespeed_fps)/max(1,machine.industrial_frames);
        draw_fit_label(craft_x,craft_y+198,"Capacidade: " + string_format(rate,0,1) + " | Média: " + string_format(actual,0,1) + " un/min",craft_w-8,0.75);
        if (instance_exists(obj_game)) {
            var price = obj_game.item_prices[$ recipe.product];
            if (price != undefined) {
                var cost = 0;
                var known = true;
                for (var i = 0; i < array_length(recipe.ingredients); i++) {
                    var ingredient = recipe.ingredients[i];
                    var value = obj_game.item_prices[$ ingredient.type];
                    if (value == undefined) known = false;
                    else cost += value*ingredient.qty;
                }
                draw_fit_label(craft_x,craft_y+216,"Venda: " + string(price) + "/un | Bruto: " + string_format(rate*price,0,1) + "/min",craft_w-8,0.75);
                if (known) draw_fit_label(craft_x,craft_y+234,"Margem teórica: " + string_format((price*recipe.qty-cost)*rate/recipe.qty,0,1) + "/min",craft_w-8,0.75);
            }
        }
    }
} else {
// Crafting: somente receitas pesquisadas, agrupadas por famílias e com contagem disponível.
draw_set_halign(fa_left);
draw_set_valign(fa_middle);
var visible_rows = get_craft_rows();
if (array_length(visible_rows)==0) {
    draw_set_color(make_color_rgb(194,205,213));
    draw_fit_label(craft_x+4,craft_grid_y+16,"Nenhuma receita liberada nesta categoria.",craft_w-8,0.8);
}
for (var rr=craft_scroll;rr<min(array_length(visible_rows),craft_scroll+craft_rows);rr++) {
    var yy = craft_grid_y+(rr-craft_scroll)*craft_step;
    draw_set_color(make_color_rgb(40,49,58));
    draw_rectangle(craft_x,yy,craft_x+craft_w-4,yy+craft_cell-1,false);
    draw_set_color(make_color_rgb(194,205,213));
    draw_fit_label(craft_x+4,yy+craft_cell/2,visible_rows[rr].label,craft_label_w-8,0.8);
}
draw_set_halign(fa_center);
draw_set_valign(fa_middle);
for (var ci=0;ci<array_length(craft_buttons);ci++) {
    var cb = craft_buttons[ci];
    if (cb.recipe == undefined) {
        draw_set_color(cb.id == "tab_"+craft_tab ? make_color_rgb(67,94,108) : make_color_rgb(42,52,62));
        draw_rectangle(cb.x,cb.y,cb.x+cb.w-1,cb.y+cb.h-1,false);
        draw_set_color(cb.id == "tab_"+craft_tab ? c_yellow : c_white);
        draw_fit_label(cb.x+cb.w/2,cb.y+cb.h/2,cb.label,cb.w-8,0.85);
    } else {
        draw_set_color(cb.enabled ? make_color_rgb(63,75,83) : make_color_rgb(35,42,48));
        draw_rectangle(cb.x,cb.y,cb.x+cb.w-1,cb.y+cb.h-1,false);
        draw_item_icon(cb.recipe.result,cb.x+cb.w/2,cb.y+cb.h/2,cb.w,cb.enabled ? 1 : 0.42);
        if (cb.available>0) draw_slot_count(cb.x,cb.y,cb.w,cb.available);
        draw_set_color(ci == craft_hover ? c_yellow : make_color_rgb(95,110,120));
        draw_rectangle(cb.x,cb.y,cb.x+cb.w-1,cb.y+cb.h-1,true);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
    }
}
if (array_length(visible_rows)>craft_rows) {
    var bar_x = craft_x+craft_w-10;
    var bar_h = craft_rows*craft_step-3;
    var thumb_h = max(8,bar_h*craft_rows/array_length(visible_rows));
    var thumb_y = craft_grid_y+(bar_h-thumb_h)*craft_scroll/max(1,array_length(visible_rows)-craft_rows);
    draw_set_color(make_color_rgb(30,37,44));
    draw_rectangle(bar_x,craft_grid_y,bar_x+9,craft_grid_y+bar_h,false);
    draw_set_color(make_color_rgb(150,169,180));
    draw_rectangle(bar_x,thumb_y,bar_x+9,thumb_y+thumb_h,false);
}
draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_color(c_white);
var detail_x = craft_x;
if (craft_hover >= 0 && craft_hover<array_length(craft_buttons) && craft_buttons[craft_hover].recipe != undefined) {
    var hovered_recipe = craft_buttons[craft_hover].recipe;
    draw_fit_label(detail_x,craft_detail_y,hovered_recipe.name+" | "+string(hovered_recipe.result_qty)+" un. / "+string(hovered_recipe.seconds)+" s",craft_w-4,0.85);
    draw_fit_label(detail_x,craft_detail_y+15,hovered_recipe.description,craft_w-4,0.72);
    for (var ci=0;ci<array_length(hovered_recipe.cost);ci++) {
        var cost = hovered_recipe.cost[ci];
        var owned = count_item(cost.type);
        draw_set_color(owned>=cost.qty ? c_lime : c_red);
        var col_w = craft_w/2;
        draw_fit_label(detail_x+(ci mod 2)*col_w,craft_detail_y+30+(ci div 2)*14,item_names[$ cost.type]+": "+string(owned)+"/"+string(cost.qty),col_w-6,0.72);
    }
} else {
    draw_fit_label(detail_x,craft_detail_y,"Passe o cursor sobre uma receita",craft_w-4,0.85);
    draw_fit_label(detail_x,craft_detail_y+17,"Clique: 1 | Direito: 5 | Shift: máximo",craft_w-4,0.72);
}
draw_set_color(c_white);

}

// Quantidades alinhadas ao canto inferior direito do slot
draw_set_halign(fa_right);
draw_set_valign(fa_bottom);

for (var i = 0; i < inventory_cols * inventory_rows; i++) {
    var slot_x = inventory_x + (i mod inventory_cols) * slot_size;
    var slot_y = inventory_y + (i div inventory_cols) * slot_size;
    draw_sprite(spr_inventory, 0, slot_x, slot_y);

    var slot = inventory[i];
    if (slot == undefined) continue;

    // Os sprites dos itens têm origem no centro
    draw_item_icon(slot.type, slot_x + slot_size / 2, slot_y + slot_size / 2, slot_size, 1);

    if (slot.qty > 1) {
        draw_slot_count(slot_x,slot_y,slot_size,slot.qty);
    }
}

// Fila abaixo do painel, visível também nas interfaces industriais
if (array_length(craft_queue) > 0) {
    var queue_x = panel_x;
    var queue_y = min(panel_y + panel_h + 8, hotbar_y - 76);
    var job = craft_queue[0];
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
    var status = string_format(job.remaining / game_get_speed(gamespeed_fps), 0, 1) + " s";
    if (job.remaining <= 0) status = "Concluindo";
    draw_fit_label(queue_x, queue_y, "Fila: " + string(craft_queue_qty) + " | " + item_names[$ job.type] + " - " + status + " | Direito: cancelar pedido", gui_w-queue_x-8, 1);
    var visible_jobs = min(array_length(craft_queue), max(1, floor((gui_w - queue_x - 8) / 36)));
    for (var i = 0; i < visible_jobs; i++) {
        var queued = craft_queue[i];
        var sx = queue_x + i * 36;
        var sy = queue_y + 20;
        draw_sprite(spr_inventory, 0, sx, sy);
        draw_item_icon(queued.type, sx + 16, sy + 16, 32, 1);
        draw_slot_count(sx,sy,32,queued.qty);
        if (i == 0) {
            var progress = clamp(1 - queued.remaining / queued.duration, 0, 1);
            draw_set_color(c_gray);
            draw_rectangle(sx, sy + 32, sx + 32, sy + 35, false);
            draw_set_color(c_lime);
            draw_rectangle(sx, sy + 32, sx + 32 * progress, sy + 35, false);
            draw_set_color(c_white);
        }
    }
    draw_set_halign(fa_right);
    draw_set_valign(fa_bottom);
}

// A pilha da mão acompanha o mouse, por cima de tudo
if (held != undefined) {
    var held_x = device_mouse_x_to_gui(0);
    var held_y = device_mouse_y_to_gui(0);

    draw_item_icon(held.type, held_x, held_y, slot_size, 1);
    if (held.qty > 1) draw_slot_count(held_x-16,held_y-16,32,held.qty);
}

draw_set_halign(fa_left);
draw_set_valign(fa_top);

// Tooltip de item: inventário, entradas/saídas industriais e receitas
var hover_x = device_mouse_x_to_gui(0);
var hover_y = device_mouse_y_to_gui(0);
var hover_slot = get_slot_at(hover_x,hover_y);
var hover_item = read_slot(hover_slot);
var hover_type = "";
var hover_seconds = 0;
if (hover_item != undefined) hover_type = hover_item.type;
else if (!instance_exists(industrial_target) && craft_hover >= 0 && craft_hover < array_length(craft_buttons)) {
    var button = craft_buttons[craft_hover];
    if (button.recipe != undefined && point_in_rectangle(hover_x,hover_y,button.x,button.y,button.x+button.w,button.y+button.h)) {
        hover_type = button.recipe.result;
        hover_seconds = button.recipe.seconds;
    }
}
if (held != undefined) {
    hover_type = held.type;
    hover_seconds = 0;
}
if (hover_type != "") {
    var name = item_names[$ hover_type];
    if (name == undefined) name = hover_type;
    if (hover_seconds > 0) name += " (" + string(hover_seconds) + " s)";
    if (instance_exists(obj_game)) {
        var price = obj_game.get_item_price(hover_type);
        if (price != undefined) name += " | Venda: "+string(price);
    }
    var tip_scale = min(1,(gui_w-24)/max(1,string_width(name)));
    var tip_w = string_width(name)*tip_scale+16;
    var tip_h = string_height(name)*tip_scale+10;
    var tip_x = clamp(hover_x+14,0,max(0,gui_w-tip_w));
    var tip_y = clamp(hover_y+18,0,max(0,gui_h-tip_h));
    draw_set_color(c_black);
    draw_set_alpha(0.92);
    draw_rectangle(tip_x,tip_y,tip_x+tip_w,tip_y+tip_h,false);
    draw_set_alpha(1);
    draw_set_color(c_white);
    draw_rectangle(tip_x,tip_y,tip_x+tip_w,tip_y+tip_h,true);
    draw_text_transformed(tip_x+8,tip_y+5,name,tip_scale,tip_scale,0);
}
