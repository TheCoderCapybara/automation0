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
    var blink_alpha = 0.5 + 0.5 * cos((current_time - select_start) / 1250 * 2 * pi);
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
    var entry_port = get_port(false);
    var exit_port = get_port(true);
    // Setas somente na estrutura sob o cursor; evita poluir linhas densas.
    var inspect_ports = instance_exists(obj_draw_GUI) && !obj_draw_GUI.show_inventory && obj_draw_GUI.placing_type == "" && obj_draw_GUI.get_building_at(mouse_x,mouse_y) == id;
    if (inspect_ports && port_count(false) > 0) {
        draw_set_color(c_lime);
        draw_arrow(entry_port.x-lengthdir_x(14,port_angle),entry_port.y-lengthdir_y(14,port_angle),entry_port.x,entry_port.y,5);
    }
    var out_angle = get_port_angle(true);
    if (inspect_ports && port_count(true) > 0) {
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
    if (belt_item != "" && instance_exists(obj_draw_GUI)) {
        var offset = (belt_progress-0.5)*32;
        var dir = route_angle(false,route_input);
        if (offset >= 0) dir = route_angle(true,route_output);
        obj_draw_GUI.draw_item_icon(belt_item,x+lengthdir_x(offset,dir),y+lengthdir_y(offset,dir),20,1);
    }
}


// Diagnóstico opcional da fábrica: verde operando, âmbar aguardando, vermelho sem energia.
if (is_built && instance_exists(obj_game) && instance_exists(obj_draw_GUI) && obj_draw_GUI.inspect_machine(id)) {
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
        else if (machine_timer > 0) state_color = c_lime;
        draw_set_color(c_black);
        draw_circle(x+grid_w*16-5,y+grid_h*16-5,4,false);
        draw_set_color(state_color);
        draw_circle(x+grid_w*16-5,y+grid_h*16-5,2.5,false);
        draw_set_color(c_white);
    }
}

// Detalhe do módulo sob o cursor, sem sobrecarregar o mapa inteiro.
if (module_supported() && instance_exists(obj_draw_GUI) && obj_draw_GUI.module_tool_equipped
    && !obj_draw_GUI.show_inventory && obj_draw_GUI.inspect_machine(id)) {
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
    if (!is_belt && machine_timer>0 && (active_recipe>=0 || is_extractor || is_harvester) && energy_available()) {
        var _work_phase=(current_time mod 900)/900;
        var _work_alpha=0.45+0.45*dsin(_work_phase*360);
        draw_set_color(make_color_rgb(113,223,152));
        draw_set_alpha(_work_alpha);
        draw_circle(x+grid_w*16-8,y+grid_h*16-8,3,false);
        draw_set_alpha(1);
    }
    if (item_type=="estacao_manutencao" && instance_exists(maintenance_target) && machine_timer>0 && energy_available()) {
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
            var _fy=y-grid_h*16-6-14*_flash_t;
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
if (item_type=="cabana_extracao" && hp>0) {
    for (var _i=0;_i<worker_count();_i++) {
        var _target=worker_targets[_i];
        var _px=x-20+_i*10;
        var _py=y+24;
        if (worker_eligible(_target) && energy_available() && instance_exists(obj_player)) {
            var _progress=clamp(worker_clock[_i]/max(1,obj_player.attack_cooldown*2),0,1);
            var _phase=sin(_progress*pi);
            _px=lerp(_px,_target.x,_phase);
            _py=lerp(_py,_target.y,_phase);
        }
        draw_sprite_ext(spr_monkey,0,_px,_py,0.75,0.75,0,c_white,1);
    }
    if (instance_exists(obj_draw_GUI) && obj_draw_GUI.inspect_machine(id)) {
        draw_set_color(c_lime); draw_set_alpha(0.3);
        var _left=(floor(x/64)-2)*64;
        var _top=(floor(y/64)-2)*64;
        draw_rectangle(_left,_top,_left+256,_top+256,true);
        draw_set_alpha(1); draw_set_color(c_white);
    }
}
