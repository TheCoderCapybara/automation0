// Só omite desenho fora da visão; o Step continua funcionando em todo o arquipélago.
if (!scr_world_visible(x,y,256)) { select_start=-1; exit; }
var _fx=scr_fx_enabled();
var _near_fx=scr_fx_near(x,y);
var _inspected=instance_exists(obj_draw_GUI) && obj_draw_GUI.inspect_machine(id);
// Cabos visíveis na visão da rede. A ligação é determinada pela distância, não por rotação.
if (is_power_node && instance_exists(obj_game) && obj_game.show_power_network) {
    obj_game.rebuild_power_network();
    draw_set_alpha(0.20);
    draw_set_color(c_aqua);
    draw_circle(x,y,obj_game.power_supply_range,false);
    draw_set_alpha(0.85);
    var nodes = obj_game.power_nodes;
    for (var i = 0; i < array_length(nodes); i++) {
        var node = nodes[i];
        if (instance_exists(node) && (node.x > x || (node.x == x && node.y > y)) && point_distance(x,y,node.x,node.y) <= obj_game.power_link_range) draw_line_width(x,y-12,node.x,node.y-12,2);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}
if (is_built && _near_fx && !is_belt) {
    draw_set_color(make_color_rgb(28,35,35)); draw_set_alpha(0.22);
    draw_ellipse(x-grid_w*15,y+grid_h*9-6,x+grid_w*15,y+grid_h*15+4,false);
    draw_set_alpha(1); draw_set_color(c_white);
}
if (is_built) {
    var visual = scr_structure_view(item_type,port_angle);
    if (scr_new_structure(item_type)) draw_sprite_ext(sprite_index,0,x,y,1,1,port_angle,c_white,1);
    else if (visual == undefined) draw_self();
    else draw_sprite_ext(sprite_index,visual.frame,x,y,visual.flip,1,0,c_white,1);
} else {
    // Em obra: o sprite aparece meio transparente
    if (sprite_index != -1) {
        draw_sprite_ext(sprite_index, image_index, x, y, image_xscale, image_yscale, 0, c_white, 0.5);
    }

    // Barra de construção, centralizada acima do sprite (mesmo posicionamento da barra de vida)
    var bar_w = min(sprite_get_width(spr_health_bar), grid_w*32-4);
    var bar_h = sprite_get_height(spr_health_bar);
    var fill_h = sprite_get_height(spr_build_progress);
    var bar_x = x - bar_w / 2;
    var bar_y = y - grid_h * 16 - 6;

    draw_sprite_stretched(spr_health_bar, 0, bar_x, bar_y, bar_w, bar_h);

    // Preenchimento proporcional ao progresso: começa vazio e enche
    var fill_w = clamp(build_progress / build_time, 0, 1) * bar_w;
    draw_sprite_stretched(spr_build_progress, 0, bar_x, bar_y + (bar_h - fill_h) / 2, fill_w, fill_h);

    // Dica da tecla
    if (player_near && instance_exists(obj_draw_GUI) && obj_draw_GUI.get_building_at(mouse_x,mouse_y) == id) {
        draw_set_halign(fa_center);
        draw_set_valign(fa_bottom);
        draw_text(x, bar_y - 4, "[" + key_get_name(global.settings.controls.interact) + "] Construir");
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
}

// A seleção de construções prontas acompanha a célula de acesso de 16x16.
var tile_left = floor(mouse_x/16)*16;
var tile_top = floor(mouse_y/16)*16;
var select_range = build_range;
if (instance_exists(obj_player)) {
    select_range = obj_player.range;
    if (is_built) select_range = access_range;
}
if (instance_exists(obj_player)
    && tile_left < x + grid_w*16 && tile_left+16 > x-grid_w*16
    && tile_top < y + grid_h*16 && tile_top+16 > y-grid_h*16
    && point_distance(obj_player.x,obj_player.y,x,y) <= select_range) {
    if (select_start == -1) select_start = current_time;
    var blink_alpha = _fx ? 0.65 + 0.35*cos((current_time-select_start)/1250*2*pi) : 0.9;
    draw_sprite_ext(spr_select, 0, x, y, grid_w / 2, grid_h / 2, 0, c_white, blink_alpha);
} else {
    select_start = -1;
}

// Barra de vida, somente após concluir a construção e receber dano
if (is_built && alarm[0] > 0) {
    var bar_w = min(sprite_get_width(spr_health_bar), grid_w*32-4);
    var bar_h = sprite_get_height(spr_health_bar);
    var fill_h = sprite_get_height(spr_health);

    // Centralizada acima do sprite
    var bar_x = x - bar_w / 2;
    var bar_y = y - grid_h * 16 - 6;

    draw_sprite_stretched(spr_health_bar, 0, bar_x, bar_y, bar_w, bar_h);

    // Preenchimento proporcional à vida, centralizado verticalmente na borda
    var fill_w = clamp(hp / hp_max, 0, 1) * bar_w;
    draw_sprite_stretched(spr_health, 0, bar_x, bar_y + (bar_h - fill_h) / 2, fill_w, fill_h);
}

if (is_built) {
    draw_set_color(c_white);
    // As posições das portas só são calculadas quando serão desenhadas.
    // Setas somente na estrutura sob o cursor; evita poluir linhas densas.
    var inspect_ports = instance_exists(obj_draw_GUI) && !obj_draw_GUI.show_inventory && obj_draw_GUI.placing_type == "" && obj_draw_GUI.get_building_at(mouse_x,mouse_y) == id;
    if (inspect_ports && port_count(false) > 0) {
        var entry_port=get_port(false);
        draw_set_color(c_lime);
        draw_arrow(entry_port.x-lengthdir_x(14,port_angle),entry_port.y-lengthdir_y(14,port_angle),entry_port.x,entry_port.y,5);
    }
    if (inspect_ports && port_count(true) > 0) {
        var exit_port=get_port(true);
        var out_angle=get_port_angle(true);
        draw_set_color(c_yellow);
        draw_arrow(exit_port.x,exit_port.y,exit_port.x+lengthdir_x(14,out_angle),exit_port.y+lengthdir_y(14,out_angle),5);
    }
    if (inspect_ports && item_type == "divisor") {
        draw_set_color(c_yellow);
        var dir = route_angle(true,1);
        draw_arrow(x,y,x+lengthdir_x(14,dir),y+lengthdir_y(14,dir),5);
    }
    if (inspect_ports && item_type == "unificador") {
        draw_set_color(c_lime);
        var dir = route_angle(false,1);
        draw_arrow(x-lengthdir_x(14,dir),y-lengthdir_y(14,dir),x,y,5);
    }
    draw_set_color(c_white);
    // Marcações de fluxo seguem a rota real da carga.
    if (is_belt && visual_work && _near_fx) {
        draw_set_color(make_color_rgb(178,204,197)); draw_set_alpha(0.48);
        for (var _bi=0;_bi<3;_bi++) {
            var _off=((visual_phase*0.65+_bi*11) mod 32)-16;
            var _ba=_off<0?route_angle(false,route_input):route_angle(true,route_output);
            var _bx=x+lengthdir_x(_off,_ba); var _by=y+lengthdir_y(_off,_ba);
            draw_line_width(_bx+lengthdir_x(5,_ba+90),_by+lengthdir_y(5,_ba+90),_bx+lengthdir_x(5,_ba-90),_by+lengthdir_y(5,_ba-90),1);
        }
        draw_set_alpha(1); draw_set_color(c_white);
    }
    if (belt_item != "" && instance_exists(obj_draw_GUI)) {
        var offset = (belt_progress-0.5)*32;
        var dir = route_angle(false,route_input);
        if (offset >= 0) dir = route_angle(true,route_output);
        obj_draw_GUI.draw_item_icon(belt_item,x+lengthdir_x(offset,dir),y+lengthdir_y(offset,dir),20,1);
    }
}


// Diagnóstico opcional da fábrica: verde operando, âmbar aguardando, vermelho sem energia.
if (is_built && instance_exists(obj_game) && instance_exists(obj_draw_GUI) && _inspected) {
    var production_machine = is_extractor || is_harvester || array_length(industrial_recipes) > 0;
    if (is_belt || production_machine || item_type == "gerador") {
        var state_color = c_yellow;
        if (is_belt) {
            if (!energy_available()) state_color = c_red;
            else if (belt_item != "" && belt_progress < 1) state_color = c_lime;
        } else if (item_type == "gerador") {
            if (generator_epoch >= obj_game.power_frame-1 && generator_load > 0) state_color = c_lime;
            else if (!energy_available()) state_color = c_red;
        } else if (!energy_available()) state_color = c_red;
        else if (visual_work) state_color = c_lime;
        draw_set_color(c_black);
        draw_circle(x+grid_w*16-5,y+grid_h*16-5,4,false);
        draw_set_color(state_color);
        draw_circle(x+grid_w*16-5,y+grid_h*16-5,2.5,false);
        draw_set_color(c_white);
    }
}

// Detalhe do módulo sob o cursor, sem sobrecarregar o mapa inteiro.
if (module_supported() && instance_exists(obj_draw_GUI) && obj_draw_GUI.module_tool_equipped
    && !obj_draw_GUI.show_inventory && _inspected) {
    draw_set_halign(fa_center); draw_set_valign(fa_bottom);
    draw_set_color(c_white);
    draw_text_transformed(x,y-grid_h*16-10,"Direito: módulos",0.8,0.8,0);
    draw_set_halign(fa_left); draw_set_valign(fa_top);
}

// Dica de manutenção apenas sobre uma construção danificada ao alcance.
if (is_built && hp>0 && hp<hp_max && instance_exists(obj_draw_GUI) && instance_exists(obj_player)
    && !obj_draw_GUI.show_inventory && obj_draw_GUI.placing_type=="" && !obj_draw_GUI.land_mode
    && obj_draw_GUI.get_building_at(mouse_x,mouse_y)==id
    && point_distance(x,y,obj_player.x,obj_player.y)<=obj_player.range) {
    var _repair_count = obj_draw_GUI.count_item("repair_kit");
    var _repair_text = "H: reparar ("+string(_repair_count)+" kits)";
    var _repair_w = string_width(_repair_text)*0.75+12;
    var _repair_y = y-grid_h*16-58;
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(c_black);
    draw_rectangle(x-_repair_w/2,_repair_y-9,x+_repair_w/2,_repair_y+9,false);
    draw_set_color(_repair_count>0 ? c_white : c_red);
    draw_text_transformed(x,_repair_y,_repair_text,0.75,0.75,0);
    draw_set_color(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

// Indicadores diegéticos de produção: nenhum objeto/partícula persistente por lote.
if (is_built && hp>0 && instance_exists(obj_draw_GUI)) {
    if (!is_belt && visual_work && _near_fx) {
        var _work_phase=(visual_phase mod 60)/60;
        var _work_alpha=0.45+0.45*dsin(_work_phase*360);
        draw_set_color(make_color_rgb(113,223,152));
        draw_set_alpha(_work_alpha);
        draw_circle(x+grid_w*16-8,y+grid_h*16-8,3,false);
        draw_set_alpha(1);
    }
    if (item_type=="estacao_manutencao" && _near_fx && instance_exists(maintenance_target) && visual_work) {
        var _pulse=(current_time mod 600)/600;
        draw_set_color(make_color_rgb(115,230,160));
        draw_set_alpha(0.35);
        draw_line_width(x,y,maintenance_target.x,maintenance_target.y,2);
        draw_set_alpha(0.9);
        draw_circle(lerp(x,maintenance_target.x,_pulse),lerp(y,maintenance_target.y,_pulse),2,false);
        draw_set_alpha(1);
    }
    if (production_flash>0 && production_flash_type!="") {
        var _flash_t=1-production_flash/24;
        // Um lote real, não uma recompensa decorativa. Mostra apenas perto do jogador.
        if (instance_exists(obj_player) && point_distance(x,y,obj_player.x,obj_player.y)<=384) {
            var _fy=y-grid_h*16-6-(_fx?14*_flash_t:0);
            obj_draw_GUI.draw_item_icon(production_flash_type,x,_fy,22,1-_flash_t);
            if (production_flash_qty>0) {
                draw_set_alpha(1-_flash_t);
                draw_set_color(c_white);
                draw_text_transformed(x+12,_fy-6,"+"+string(production_flash_qty),0.7,0.7,0);
                draw_set_alpha(1);
            }
        }
    }
    draw_set_color(c_white);
    draw_set_alpha(1);
}

// Representação visual dos ajudantes, sem instâncias de navegação por tarefa.
if (is_built && item_type=="cabana_extracao" && hp>0) {
    for (var _i=0;_i<worker_count();_i++) {
        var _target=worker_targets[_i];
        var _px=x-20+_i*10;
        var _py=y+24;
        var _walking=false;
        if (_fx && worker_role(_i)!=0 && worker_task_age[_i]>0) {
            var _duration=max(1,round(3*game_get_speed(gamespeed_fps)/specialty_speed()));
            var _t=clamp(1-worker_task_age[_i]/_duration,0,1);
            if (_t<0.65) {
                _px=lerp(worker_vis_x[_i],worker_task_x[_i],_t/0.65);
                _py=lerp(worker_vis_y[_i],worker_task_y[_i],_t/0.65);
                if (instance_exists(obj_draw_GUI)) obj_draw_GUI.draw_item_icon(worker_cargo[_i],_px,_py-13,13,1);
            } else {
                _px=lerp(worker_task_x[_i],_px,(_t-0.65)/0.35);
                _py=lerp(worker_task_y[_i],_py,(_t-0.65)/0.35);
            }
            _walking=true;
        } else if (_fx && worker_role(_i)==0 && worker_eligible(_target) && energy_available() && instance_exists(obj_player)) {
            _walking=true;
            var _progress=clamp(worker_clock[_i]/max(1,obj_player.attack_cooldown*2),0,1);
            var _phase=sin(_progress*pi);
            _px=lerp(_px,_target.x,_phase);
            _py=lerp(_py,_target.y,_phase);
        }
        if (_near_fx) {
            draw_set_color(make_color_rgb(31,37,36)); draw_set_alpha(0.22);
            draw_ellipse(_px-7,_py+5,_px+7,_py+10,false);
            draw_set_alpha(1); draw_set_color(c_white);
        }
        var _frame=(_walking && _near_fx)?1+(floor(visual_phase/5) mod 2):0;
        draw_sprite_ext(spr_monkey,_frame,_px,_py,0.75,0.75,0,c_white,1);
    }
    if (instance_exists(obj_draw_GUI) && _inspected) {
        draw_set_color(c_lime); draw_set_alpha(0.3);
        var _left=(floor(x/64)-2)*64;
        var _top=(floor(y/64)-2)*64;
        draw_rectangle(_left,_top,_left+256,_top+256,true);
        draw_set_alpha(1); draw_set_color(c_white);
    }
}

// Ateliê visual: animação local, sem criar instâncias ou alterar a produção.
if (is_built && hp>0) {
    var _phase=visual_phase*8;
    var _kind=item_type;
    var _metal=make_color_rgb(128,153,153);
    var _gold=make_color_rgb(231,174,79);
    var _green=make_color_rgb(100,192,122);
    var _wx=x+lengthdir_x(7,port_angle);
    var _wy=y+lengthdir_y(7,port_angle);
    if (visual_work && !is_belt && _near_fx) {
        if (is_extractor || string_pos("tritur",_kind)>0 || string_pos("serr",_kind)>0) {
            // Disco de corte/roda dentada: rotação vinculada ao trabalho.
            var _r=7;
            draw_set_color(make_color_rgb(38,47,49)); draw_circle(_wx,_wy,_r+1,false);
            draw_set_color(_metal); draw_circle(_wx,_wy,_r,false);
            for (var _i=0;_i<6;_i++) {
                var _a=_phase+_i*60;
                draw_line_width(_wx+lengthdir_x(3,_a),_wy+lengthdir_y(3,_a),_wx+lengthdir_x(_r+2,_a),_wy+lengthdir_y(_r+2,_a),2);
            }
            draw_set_color(make_color_rgb(40,48,48)); draw_circle(_wx,_wy,3,false);
        } else if (string_pos("prensa",_kind)>0 || string_pos("montadora",_kind)>0) {
            // Pistão e trilho com recuo progressivo.
            var _stroke=3+5*(0.5+0.5*dsin(_phase));
            draw_set_color(make_color_rgb(39,50,52)); draw_rectangle(x-7,y-12,x+7,y-2,false);
            draw_set_color(_metal); draw_rectangle(x-3,y-10,x+3,y-10+_stroke,false);
            draw_set_color(_gold); draw_rectangle(x-7,y-10+_stroke,x+7,y-8+_stroke,false);
        } else if (string_pos("forno",_kind)>0 || string_pos("fundicao",_kind)>0 || string_pos("carvoaria",_kind)>0 || _kind=="cozinha") {
            // Calor e fumaça de baixa intensidade.
            draw_set_color(_gold); draw_set_alpha(0.55); draw_rectangle(x-6,y+4,x+6,y+7,false);
            for (var _i=0;_i<3;_i++) {
                var _t=((visual_phase+_i*13) mod 39)/39;
                var _sx=x+5+dsin(_phase+_i*95)*3; var _sy=y-12-_t*19;
                draw_set_color(make_color_rgb(176,181,171)); draw_set_alpha((1-_t)*0.22);
                draw_circle(_sx,_sy,2+3*_t,false);
            }
            draw_set_alpha(1);
        } else if (_kind=="tecelagem") {
            var _shuttle=dsin(_phase)*7;
            draw_set_color(make_color_rgb(226,215,182));
            for(var _j=0;_j<4;_j++) draw_line(x-10+_j*5,y-9,x-10+_j*5,y+8);
            draw_set_color(_gold); draw_rectangle(x-3+_shuttle,y-1,x+3+_shuttle,y+2,false);
        } else if (_kind!="plantacao" && _kind!="curral" && _kind!="cabana_extracao") {
            draw_set_color(_green); draw_set_alpha(0.65);
            var _scan=-8+(visual_phase mod 20)*0.8;
            draw_line_width(x-7,y+_scan,x+7,y+_scan,2); draw_set_alpha(1);
        }
    }
    // Reserva de módulos em cores distintas; permanece visível com máquina ociosa.
    if (module_supported()) {
        for (var _mi=0;_mi<array_length(installed_modules);_mi++) {
            if (installed_modules[_mi]<=0) continue;
            var _mx=x-grid_w*16+5+_mi*6; var _my=y+grid_h*16-5;
            draw_set_color(make_color_rgb(32,40,43)); draw_rectangle(_mx-1,_my-1,_mx+4,_my+4,false);
            draw_set_color(_mi==0?_green:(_mi==1?_gold:_metal)); draw_rectangle(_mx,_my,_mx+3,_my+3,false);
        }
    }
    if (_kind=="plantacao" && instance_exists(obj_draw_GUI) && active_recipe>=0 && active_recipe<array_length(industrial_recipes)) {
        var _recipe=industrial_recipes[active_recipe];
        var _growth=clamp(1-machine_timer/max(1,production_time),0,1);
        for (var _ci=0;_ci<3;_ci++) {
            var _sz=7+8*_growth;
            obj_draw_GUI.draw_item_icon(_recipe.product,x-12+_ci*12,y+6+(_near_fx?dsin(_phase+_ci*70)*0.8:0),_sz,1);
        }
    }
    if (_kind=="curral" && array_length(input_slots)>0 && input_slots[0]!=undefined) {
        var _pet=input_slots[0].type;
        var _pet_spr=_pet=="cow"?spr_cow:(_pet=="chicken"?spr_chicken:spr_pig);
        var _pet_f=visual_work && _near_fx?floor(visual_phase/15) mod 3:0;
        draw_sprite_ext(_pet_spr,_pet_f,x+6,y+8,0.72,0.72,0,c_white,1);
    }
    if (_near_fx && production_flash>0 && production_flash_type!="") {
        // Pequeno anel de conclusão, sem flashes de tela.
        var _t=1-production_flash/24;
        draw_set_color(_gold); draw_set_alpha((1-_t)*0.50);
        for(var _i=0;_i<5;_i++) {
            var _a=_i*72+(floor(x+y) mod 31);
            draw_rectangle(x+lengthdir_x(8+12*_t,_a),y+lengthdir_y(8+12*_t,_a),x+lengthdir_x(8+12*_t,_a)+2,y+lengthdir_y(8+12*_t,_a)+2,false);
        }
        draw_set_alpha(1);
    }
    if (_near_fx && visual_transfer>0 && visual_transfer_type!="" && instance_exists(obj_draw_GUI)) {
        var _t=1-visual_transfer/12;
        obj_draw_GUI.draw_item_icon(visual_transfer_type,lerp(x,visual_transfer_x,_t),lerp(y,visual_transfer_y,_t)-sin(_t*pi)*7,12,1-_t*0.4);
    }
    if (_near_fx && visual_age<15) {
        var _t=visual_age/15;
        draw_set_alpha((1-_t)*0.5); draw_set_color(_metal);
        for(var _i=0;_i<4;_i++) {
            var _a=45+_i*90; var _dist=10+_t*17;
            draw_rectangle(x+lengthdir_x(_dist,_a)-1,y+lengthdir_y(_dist,_a)-1,x+lengthdir_x(_dist,_a)+1,y+lengthdir_y(_dist,_a)+1,false);
        }
    }
    draw_set_alpha(1); draw_set_color(c_white);
}
// Diagnóstico contextual: distingue trabalho real de relógio parado.
if (is_built && instance_exists(obj_draw_GUI) && !obj_draw_GUI.show_inventory && _inspected && !obj_draw_GUI.module_tool_equipped) {
    var _label="";
    if (visual_work) _label="Operando";
    else if (is_belt && belt_item!="") _label="Aguardando saída";
    else if ((item_type=="cabana_extracao" || item_type=="curral") && !energy_available()) _label="Sem alimentação";
    else if (item_type=="cabana_extracao" && worker_count()==0) _label="Sem ajudantes";
    else if (item_type=="curral" && input_slots[0]==undefined) _label="Sem animal";
    else if (active_recipe>=0 && active_recipe<array_length(industrial_recipes)) {
        var _r=industrial_recipes[active_recipe];
        if (output_space(_r.product)<recipe_batch_qty(_r)) _label="Saída cheia";
        else if (!energy_available()) _label="Sem energia";
        else _label="Aguardando insumo";
    } else if (is_extractor) _label="Aguardando jazida";
    else if (is_harvester) _label="Aguardando recurso";
    else if (array_length(industrial_recipes)>0) _label="Aguardando insumo";
    if (_label!="") {
        var _w=string_width(_label)*0.70+12;
        draw_set_alpha(0.85); draw_set_color(make_color_rgb(35,42,43));
        draw_rectangle(x-_w/2,y+grid_h*16+4,x+_w/2,y+grid_h*16+18,false);
        draw_set_alpha(1); draw_set_color(visual_work?make_color_rgb(157,226,174):c_white);
        draw_set_halign(fa_center); draw_text_transformed(x,y+grid_h*16+6,_label,0.70,0.70,0);
        draw_set_halign(fa_left); draw_set_color(c_white);
    }
}
