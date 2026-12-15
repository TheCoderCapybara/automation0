// Com o menu de pausa aberto, a barra do inventário passa para trás do menu (que a escurece) em vez de ficar na frente das opções
depth = instance_number(obj_menu) > 1 ? -50 : -10000;

// Com o menu de pausa aberto no mundo online, o jogo por trás não reage aos cliques
if (scr_lab_paused()) exit;
if (instance_exists(obj_game) && (!obj_game.world_ready || obj_game.state != "playing" || array_length(obj_game.pending_upgrades)>0)) exit;

// A resolução pode ter mudado: reposiciona o inventário
update_layout();

// Só um novo clique pode atacar depois de posicionar uma estrutura.
if (!mouse_check_button(mb_left)) placement_attack_blocked = false;

// A fabricação continua mesmo com o inventário fechado.
var _craft_player = instance_find(obj_player,0);
update_craft_queue(_craft_player);

// A barra nunca repassa cliques ao mundo.
var hx = device_mouse_x_to_gui(0);
var hy = device_mouse_y_to_gui(0);
var hi = hotbar_hit(hx,hy);
// Um único índice de seleção, mesmo quando o slot está vazio.
var _wheel = mouse_wheel_down()-mouse_wheel_up();
if (_wheel != 0) {
    var _next = (hotbar_selected+_wheel+10) mod 10;
    if (!show_inventory && !land_mode && module_target==noone) hotbar_select(_next);
    else { hotbar_selected = _next; stop_placing(); if(module_target==noone)module_tool_equipped=false; }
}
// M abre/fecha a loja de ilhas. Fechar primeiro a mão e a máquina atual.
if (keyboard_check_pressed(ord("M"))) {
    if (land_mode) land_mode = false;
    else {
        close_inventory();
        stop_placing();
        module_tool_equipped = false;
        land_mode = true;
    }
    placement_attack_blocked = true;
    exit;
}
// Painel exclusivo: nenhum clique alcança crafting ou inventário industrial.
if (module_target!=noone) {
    if (!show_inventory || !instance_exists(module_target) || !instance_exists(obj_player)
        || count_item("upgrade_wrench")<=0 || !module_tool_equipped
        || point_distance(obj_player.x,obj_player.y,module_target.x,module_target.y)>module_target.access_range) {
        close_inventory();
        exit;
    }
    if (keyboard_check_pressed(global.settings.controls.inventory)) { close_inventory(); exit; }
    var _module_slot=module_slot_at(hx,hy);
    var _mp=module_panel_layout();
    if (mouse_check_button_pressed(mb_left)) {
        if (_module_slot>=0) module_panel_click(_module_slot,false);
        else if (point_in_rectangle(hx,hy,_mp.x+_mp.w-40,_mp.y+4,_mp.x+_mp.w-4,_mp.y+38)) close_inventory();
    }
    if (mouse_check_button_pressed(mb_right)) {
        if (_module_slot>=0) module_panel_click(_module_slot,true);
        else close_inventory();
    }
    exit;
}
if (module_tool_equipped && count_item("upgrade_wrench")<=0) module_tool_equipped=false;

if (!land_mode && hi >= 0) {
    if (mouse_check_button(mb_left)) placement_attack_blocked = true;
    if (mouse_check_button_pressed(mb_right)) {
        hotbar[hi] = "";
        if(hi==hotbar_selected){stop_placing();module_tool_equipped=false;}
        exit;
    }
    if (mouse_check_button_pressed(mb_left)) {
        if (held != undefined && (variable_struct_exists(building_objects,held.type) || held.type=="upgrade_wrench")) {
            hotbar_assign(hi,held.type);
        } else if (show_inventory && last_build_click_type != "" && count_item(last_build_click_type) > 0) {
            hotbar_assign(hi,last_build_click_type);
        } else if (!show_inventory) hotbar_select(hi);
        exit;
    }
    if (left_pick && !mouse_check_button(mb_left) && held != undefined) {
        if ((variable_struct_exists(building_objects,held.type) || held.type=="upgrade_wrench")) hotbar_assign(hi,held.type);
        else { return_held(); left_pick = false; }
        exit;
    }
    if (mouse_check_button(mb_left)) exit;
}
if (show_inventory && !instance_exists(industrial_target)) {
    var hs = get_slot_at(hx,hy);
    if (hs >= 0 && hs < array_length(inventory)) {
        var he = inventory[hs];
        if (he != undefined && (variable_struct_exists(building_objects,he.type) || he.type=="upgrade_wrench")) {
            for (var h = 0; h < 10; h++) {
                if (keyboard_check_pressed(ord(string((h+1) mod 10)))) {
                    hotbar_assign(h,he.type);
                    exit;
                }
            }
        }
    }
}
if (!show_inventory && !land_mode) {
    for (var h = 0; h < 10; h++) {
        if (keyboard_check_pressed(ord(string((h+1) mod 10)))) {
            hotbar_select(h);
            exit;
        }
    }
}
// Compra de ilhas: mapa temporário de seleção, não um painel de monitoramento.
if (land_mode) {
    if (mouse_check_button_pressed(mb_right) || keyboard_check_pressed(global.settings.controls.inventory)) {
        land_mode = false;
        placement_attack_blocked = true;
    } else if (mouse_check_button_pressed(mb_left) && !placement_attack_blocked && instance_exists(obj_game)) {
        var layout = land_screen_layout();
        var tx = floor((hx-layout.x)/layout.cell);
        var ty = floor((hy-layout.y)/layout.cell);
        var sector = obj_game.land_at(tx,ty);
        if (sector != undefined) {
            // No online o anfitrião compra pelo grupo; o pedido sai pelo canal normal
            if (scr_lab_world_active()) scr_lab_request_land(sector.col,sector.row);
            else obj_game.buy_land(sector.col,sector.row);
        }
        placement_attack_blocked = true;
    }
    exit;
}
// Alterna o inventário com a tecla configurada (padrão: E)
// No mundo online quem alterna a mochila é o LabMovement (ele também avisa o anfitrião); alternar aqui também desfaria o gesto
if (!scr_lab_world_active() && keyboard_check_pressed(global.settings.controls.inventory)) {
    show_inventory = !show_inventory;
}

// Fecha a interface industrial ao sair do alcance ou perder a construção
if (industrial_target != noone) {
    if (!instance_exists(industrial_target) || !instance_exists(obj_player)) show_inventory = false;
    else if (point_distance(obj_player.x,obj_player.y,industrial_target.x,industrial_target.y) > industrial_target.access_range) show_inventory = false;
}

// Abrir o inventário cancela o posicionamento de uma construção
if (show_inventory) {
    stop_placing();
}

// Fecha a interface antes de trocar o alvo dos slots.
if (!show_inventory && (industrial_target != noone || sell_open || held != undefined || left_pick || right_distribute)) close_inventory();
// Cancelamento tem prioridade sobre colocar estruturas ou abrir uma interface.
if (placing_type != "" && mouse_check_button_pressed(mb_right)) {
    placement_attack_blocked = true;
    stop_placing();
    exit;
}
if (placing_type != "" && placing_type != "bridge" && keyboard_check_pressed(ord("R"))) placing_angle = (placing_angle + 270) mod 360;
// Conta-gotas (Q, como no Factorio): sobre uma construção, pega o mesmo tipo e a mesma direção; Q enquanto posiciona cancela
if (keyboard_check_pressed(ord("Q")) && !scr_lab_world_active() && !show_inventory && instance_exists(obj_player) && hud_hit(hx,hy) < 0) {
    if (placing_type != "") stop_placing();
    else {
        var _pipette = scr_world_get_building_at(mouse_x,mouse_y);
        if (_pipette != noone && variable_struct_exists(building_objects,_pipette.item_type)) {
            if (count_item(_pipette.item_type) > 0) {
                start_placing(_pipette.item_type);
                placing_angle = _pipette.port_angle;
            } else if (instance_exists(obj_game)) obj_game.show_notice("Você não tem esse item no inventário");
        }
    }
}
if (!show_inventory && placing_type == "" && hud_hit(hx,hy) < 0 && mouse_check_button_pressed(mb_right) && instance_exists(obj_player)) {
    // A caixa de venda usa o mesmo clique de abertura das construções
    // Usa a célula de 16x16 sob o mouse, não apenas o pixel clicado
    var tile_left = floor(mouse_x / 16) * 16;
    var tile_top = floor(mouse_y / 16) * 16;
    var building = scr_world_get_building_at(tile_left+8,tile_top+8);
    if (building != noone && building.is_built && building.hp > 0
        && point_distance(building.x,building.y,obj_player.x,obj_player.y) <= building.access_range) {
        if (module_tool_equipped) {
            if (!open_module_panel(building) && instance_exists(obj_game)) obj_game.show_notice("Esta construção não aceita módulos");
            exit;
        }
        industrial_target = building;
        show_inventory = true;
        sell_open = building.item_type == "sell_box";
    }
    if (building==noone && instance_exists(obj_game) && obj_game.tech_has("husbandry")) {
        var _animal=noone;
        with (obj_parent_breakable) {
            if (x==floor(mouse_x/64)*64+32 && y==floor(mouse_y/64)*64+32 && scr_wild_animal(object_index)!="" && object_index!=obj_wild_monkey && hp>0) _animal=id;
        }
        if (_animal!=noone && point_distance(_animal.x,_animal.y,obj_player.x,obj_player.y)<=obj_player.range) {
            if (count_item("wheat")>=1) {
                remove_item("wheat",1);
                scr_refund_item(scr_wild_animal(_animal.object_index),1,_animal.x,_animal.y);
                instance_destroy(_animal,false);
            } else obj_game.show_notice("Use trigo para domesticar");
            exit;
        }
    }
    // O clique de abertura não manipula slots no mesmo frame
    if (instance_exists(industrial_target)) exit;
}
// Também aceita uma chave realmente na mão, ao clicar fora do painel sobre uma máquina.
if (show_inventory && held!=undefined && held.type=="upgrade_wrench"
    && mouse_check_button_pressed(mb_right) && hud_hit(hx,hy)<0 && instance_exists(obj_player)
    && !point_in_rectangle(hx,hy,panel_x,panel_y,panel_x+panel_w,panel_y+panel_h)) {
    var _wrench_target=scr_world_get_building_at(mouse_x,mouse_y);
    if (_wrench_target!=noone && _wrench_target.is_built && _wrench_target.hp>0
        && point_distance(obj_player.x,obj_player.y,_wrench_target.x,_wrench_target.y)<=_wrench_target.access_range) {
        equip_upgrade_tool();
        if (!open_module_panel(_wrench_target) && instance_exists(obj_game)) obj_game.show_notice("Esta construção não aceita módulos");
        exit;
    }
}
// Rotação e reparo no mundo, sem demolir uma linha produtiva.
if (!show_inventory && placing_type == "" && instance_exists(obj_player)) {
    var building = scr_world_get_building_at(mouse_x,mouse_y);
    if (building != noone && building.hp > 0 && point_distance(building.x,building.y,obj_player.x,obj_player.y) <= obj_player.range) {
        if (keyboard_check_pressed(ord("C"))) {
            settings_buffer = {type:building.item_type,angle:building.port_angle,mode:building.recipe_mode,
                export_enabled:building.export_enabled,filter:building.filter_type,export_filter:building.export_filter,
                reserve:building.export_reserve};
            if (instance_exists(obj_game)) obj_game.show_notice("Configuração copiada");
        }
        // No cooperativo, o convidado só pede a mudança; o anfitrião aplica e devolve o estado
        var _guest = scr_lab_guest() && variable_instance_exists(building,"lab_depot_id");
        if (keyboard_check_pressed(ord("V")) && settings_buffer != undefined && settings_buffer.type == building.item_type && _guest) {
            array_push(global.lab_machine_cmds, {op:"paste",depot:building.lab_depot_id,type:settings_buffer.type,angle:settings_buffer.angle,
                mode:clamp(settings_buffer.mode,0,9),enabled:settings_buffer.export_enabled == true,filter:settings_buffer.filter,
                export_filter:settings_buffer.export_filter,reserve:settings_buffer.reserve});
        } else if (keyboard_check_pressed(ord("V")) && settings_buffer != undefined && settings_buffer.type == building.item_type) {
            building.unregister_ports();
            building.port_angle = settings_buffer.angle;
            building.route_input = 0;
            building.route_output = 0;
            if (building.recipe_mode != settings_buffer.mode) {
                building.recipe_mode = settings_buffer.mode;
                building.active_recipe = -1;
                building.machine_timer = 0;
            }
            building.export_enabled = settings_buffer.export_enabled;
            building.filter_type = settings_buffer.filter;
            building.export_filter = settings_buffer.export_filter;
            building.export_reserve = settings_buffer.reserve;
            building.register_ports();
            if (instance_exists(obj_game)) obj_game.show_notice("Configuração aplicada");
        }
        if (keyboard_check_pressed(ord("R")) && _guest) array_push(global.lab_machine_cmds, {op:"rotate",depot:building.lab_depot_id});
        else if (keyboard_check_pressed(ord("R"))) {
            building.unregister_ports();
            building.port_angle = (building.port_angle+270) mod 360;
            building.route_input = 0;
            building.route_output = 0;
            building.register_ports();
        }
        // Reparo como no Factorio: segure o botão esquerdo sobre a construção danificada, com kits de reparo no inventário
        // Sem kit no inventário o clique continua sendo ataque/demolição, como antes
        if (mouse_check_button(mb_left) && hud_hit(hx,hy) < 0 && building.hp < building.hp_max && count_item("repair_kit") > 0) {
            repair_timer -= 1;
            if (repair_timer <= 0) {
                repair_timer = 15;
                if (_guest) array_push(global.lab_machine_cmds, {op:"repair",depot:building.lab_depot_id});
                else {
                    remove_item("repair_kit",1);
                    building.hp = min(building.hp_max,building.hp+25);
                    building.alarm[0] = building.health_bar_duration;
                }
            }
        } else repair_timer = 0;
    }
}
var mx = device_mouse_x_to_gui(0);
var my = device_mouse_y_to_gui(0);

// Clique direito sobre um pedido cancela somente a quantidade pendente.
if (show_inventory && mouse_check_button_pressed(mb_right) && array_length(craft_queue) > 0) {
    var qx = panel_x;
    var qy = min(panel_y + panel_h + 8, hotbar_y - 76) + 20;
    var qi = floor((mx-qx)/36);
    if (qi >= 0 && qi < min(array_length(craft_queue),max(1,floor((gui_w-qx-8)/36)))
        && point_in_rectangle(mx,my,qx+qi*36,qy,qx+qi*36+31,qy+31)) {
        cancel_craft_job(qi,_craft_player);
        exit;
    }
}

// Posicionando uma construção: o tile sob o mouse (no mapa) é o escolhido
if (placing_type != "") {
    var left = floor(mouse_x / placing_tile) * placing_tile;
    var top = floor(mouse_y / placing_tile) * placing_tile;
    if (placing_type == "extrator_mineral" || placing_type == "replantadora" || placing_type == "bridge") {
        left = floor(mouse_x/64)*64;
        top = floor(mouse_y/64)*64;
    }
    var right = left + placing_w * placing_tile;
    var bottom = top + placing_h * placing_tile;
    placing_x = (left + right) / 2;
    placing_y = (top + bottom) / 2;
    placing_replace=noone;
    placing_display_angle=placing_angle;
    var _candidate=scr_world_get_building_at(placing_x,placing_y);
    if (replacement_valid(_candidate,placing_type,placing_x,placing_y,placing_w,placing_h)) {
        placing_replace=_candidate;
        placing_display_angle=_candidate.port_angle;
    }

    // Toda a área precisa estar dentro da sala, em grama livre e ao alcance do jogador
    placing_valid = scr_world_build_valid(instance_find(obj_player,0),placing_type,placing_x,placing_y,placing_w,placing_h,placing_replace);

    // Aguarda soltar o clique de seleção antes de permitir qualquer colocação.
    if (placing_wait_release && !mouse_check_button(mb_left)) placing_wait_release = false;

    // Esquerdo: constrói no tile (ou cancela, se clicou no botão). Direito: cancela. (Esc cancela no obj_game)
    if (!placing_wait_release && mouse_check_button_pressed(mb_left)) {
        if (point_in_rectangle(mx, my, cancel_x, cancel_y, cancel_x + cancel_w, cancel_y + cancel_h)) {
            stop_placing();
        } else if (placing_valid && hud_hit(mx,my)<0) {
            place_building();
        }
    }
    if (placing_type != "" && !placing_wait_release && mouse_check_button(mb_left) && !mouse_check_button_pressed(mb_left) && placing_valid
        && (string_pos("esteira",placing_type) == 1 || placing_type == "divisor" || placing_type == "unificador" || placing_type == "bridge")
        && hud_hit(mx,my)<0 && !point_in_rectangle(mx,my,cancel_x,cancel_y,cancel_x+cancel_w,cancel_y+cancel_h)) {
        place_building();
    }
}

// Crafting: rolagem por famílias; atualiza hitboxes antes de processar o clique.
if (show_inventory && !instance_exists(industrial_target)) {
    var _total = array_length(get_craft_rows());
    var _limit = max(0,_total-craft_rows);
    // Clique ou arraste a barra do catálogo, sem usar a roda.
    if (_limit>0 && mouse_check_button(mb_left) && point_in_rectangle(mx,my,craft_x+craft_w-10,craft_grid_y,craft_x+craft_w,craft_grid_y+craft_rows*craft_step-3)) {
        var _track = craft_rows*craft_step-3;
        var _thumb = max(8,_track*craft_rows/_total);
        craft_scroll=clamp(round((my-craft_grid_y-_thumb/2)/max(1,_track-_thumb)*_limit),0,_limit);
        craft_buttons=build_craft_buttons();
        exit;
    }
    craft_buttons = build_craft_buttons();
    craft_hover = -1;
    for (var ci=0;ci<array_length(craft_buttons);ci++) {
        var cb = craft_buttons[ci];
        if (point_in_rectangle(mx,my,cb.x,cb.y,cb.x+cb.w-1,cb.y+cb.h-1)) {
            craft_hover = ci;
            break;
        }
    }
    if (craft_hover >= 0) {
        var selected_button = craft_buttons[craft_hover];
        if (mouse_check_button_pressed(mb_left)) {
            if (selected_button.recipe == undefined) {
                craft_tab = string_delete(selected_button.id,1,4);
                craft_scroll = 0;
                craft_buttons = build_craft_buttons();
                craft_hover = -1;
            } else {
                craft(selected_button.recipe,keyboard_check(vk_shift) ? max(1,get_max_craft(selected_button.recipe)) : 1);
                craft_buttons = build_craft_buttons();
            }
            exit;
        }
        if (mouse_check_button_pressed(mb_right) && selected_button.recipe != undefined) {
            craft(selected_button.recipe,5);
            craft_buttons = build_craft_buttons();
            exit;
        }
    }
}

// Controles de logística, sem consumir o item usado como filtro.
if (show_inventory && instance_exists(industrial_target) && mouse_check_button_pressed(mb_left)) {
    var machine = industrial_target;
    if (machine.item_type == "deposito" && point_in_rectangle(mx,my,craft_x,craft_y+104,craft_x+160,craft_y+128)) {
        machine.export_enabled = !machine.export_enabled;
        exit;
    }
    if (machine.item_type == "deposito" && point_in_rectangle(mx,my,craft_x,craft_y+132,craft_x+160,craft_y+156)) {
        machine.export_filter = held != undefined ? held.type : "";
        return_held();
        exit;
    }
    if (machine.item_type == "deposito" && point_in_rectangle(mx,my,craft_x,craft_y+160,craft_x+160,craft_y+184)) {
        machine.export_reserve = machine.export_reserve == 0 ? 10 : (machine.export_reserve == 10 ? 25 : (machine.export_reserve == 25 ? 50 : 0));
        exit;
    }
    if (machine.item_type=="cabana_extracao" && instance_exists(obj_game) && obj_game.upgrade_level("worker_roles")>0 && point_in_rectangle(mx,my,craft_x,craft_y+167,craft_x+machine.worker_count()*32,craft_y+188)) {
        var _idx=floor((mx-craft_x)/32);
        if (scr_lab_guest() && _idx>=0 && _idx<machine.worker_count()) array_push(global.lab_machine_cmds, {op:"role",depot:machine.lab_depot_id,value:_idx});
        else if (_idx>=0 && _idx<machine.worker_count()) {
            machine.worker_roles[_idx]=(machine.worker_role(_idx)+1) mod (obj_game.upgrade_level("worker_repair")>0?3:2);
            machine.worker_targets[_idx]=noone; machine.worker_clock[_idx]=0; machine.worker_task_age[_idx]=0;
        }
        exit;
    }
    if (machine.item_type=="divisor" && instance_exists(obj_game) && obj_game.upgrade_level("demand_routes")>0 && point_in_rectangle(mx,my,craft_x,craft_y+182,craft_x+176,craft_y+206)) {
        if (scr_lab_guest()) array_push(global.lab_machine_cmds, {op:"demand",depot:machine.lab_depot_id});
        else machine.demand_priority=!machine.demand_priority;
        exit;
    }
    if (machine.item_type == "divisor" && point_in_rectangle(mx,my,craft_x,craft_y+126,craft_x+176,craft_y+152)) {
        if (scr_lab_guest()) {
            array_push(global.lab_machine_cmds, {op:"dfilter",depot:machine.lab_depot_id});
            exit;
        }
        machine.filter_type = held != undefined ? held.type : "";
        return_held();
        exit;
    }
}

// Seletor de produção da prensa: troca sem consumir ingredientes.
if (show_inventory && instance_exists(industrial_target) && industrial_target.recipe_mode_count() > 0
    && mouse_check_button_pressed(mb_left)) {
    var selected_mode = -1;
    var _mode_count=industrial_target.recipe_mode_count();
    if (_mode_count>3 && point_in_rectangle(mx,my,craft_x,craft_y+76,craft_x+160,craft_y+100)) {
        for (var _offset=1;_offset<=_mode_count;_offset++) {
            var _next=(industrial_target.recipe_mode+_offset) mod _mode_count;
            if (industrial_target.recipe_mode_available(_next)) { selected_mode=_next; break; }
        }
    }
    var _mode_step=160/_mode_count;
    for (var _mi=0;_mode_count<=3 && _mi<_mode_count;_mi++) {
        var _bx=craft_x+_mi*_mode_step;
        if (point_in_rectangle(mx,my,_bx,craft_y+76,_bx+_mode_step-4,craft_y+100)) selected_mode=_mi;
    }
    if (selected_mode >= 0) {
        if (!industrial_target.recipe_mode_available(selected_mode)) {
            if (instance_exists(obj_game)) obj_game.show_notice("Receita ainda não liberada");
            exit;
        }
        if (scr_lab_guest()) {
            array_push(global.lab_machine_cmds, {op:"mode",depot:industrial_target.lab_depot_id,value:selected_mode});
            exit;
        }
        if (industrial_target.recipe_mode != selected_mode) {
            industrial_target.recipe_mode = selected_mode;
            industrial_target.active_recipe = -1;
            industrial_target.machine_timer = 0;
        }
        exit;
    }
}

// Botão esquerdo: pega a pilha inteira ou, com itens na mão, solta no slot clicado
if (show_inventory && mouse_check_button_pressed(mb_left)) {
    var clicked_slot = get_slot_at(mx, my);
    var clicked_item = read_slot(clicked_slot);
    var build_click = clicked_slot >= 0 && clicked_slot < 1000 && held == undefined && clicked_item != undefined;
    if (build_click) build_click = (variable_struct_exists(building_objects, clicked_item.type) || clicked_item.type=="upgrade_wrench") && !(keyboard_check(vk_shift) && has_other_window());
    if (!build_click) {
        last_build_click_slot = -1;
        last_build_click_type = "";
    }

    if (is_over_sell_slot(mx, my)) {
            // Clicar no espaço de venda com itens na mão vende a pilha toda
            sell_held(held == undefined ? 0 : held.qty);
        } else if (clicked_slot != -1) {
            // Duplo clique na pilha que acabou de pegar: junta nela todos os itens do mesmo tipo e continua segurando
            var is_double_click = (clicked_slot == last_click_slot && current_time - last_click_time < double_click_ms);
            last_click_time = current_time;
            last_click_slot = clicked_slot;

            if (is_double_click && held != undefined && held_from == clicked_slot) {
                gather_into_held();
                last_click_slot = -1;
            } else if (held == undefined) {
                if (read_slot(clicked_slot) != undefined) {
                    if (keyboard_check(vk_shift) && has_other_window()) {
                        // Shift + clique: move a pilha inteira para a outra janela
                        quick_transfer(clicked_slot, read_slot(clicked_slot).qty);
                    } else if (clicked_slot < 1000 && (variable_struct_exists(building_objects, read_slot(clicked_slot).type) || read_slot(clicked_slot).type=="upgrade_wrench")) {
                        // Dois cliques iniciam a construção; um clique na barra fixa o item selecionado.
                        var build_type = clicked_item.type;
                        if (last_build_click_slot == clicked_slot && last_build_click_type == build_type
                            && current_time - last_build_click_time < double_click_ms) {
                            last_build_click_slot = -1;
                            last_build_click_type = "";
                            if (build_type=="upgrade_wrench") equip_upgrade_tool(); else start_placing(build_type);
                        } else {
                            last_build_click_slot = clicked_slot;
                            last_build_click_type = build_type;
                            last_build_click_time = current_time;
                         }
                    } else {
                        // Pega a pilha inteira (segurar e arrastar também funciona: ver abaixo)
                        take_slot(clicked_slot,pack_size);
                        left_pick = true;
                    }
                }
            } else {
                place_held_at(clicked_slot);
            }
    }
}

// Soltou o botão esquerdo que pegou a pilha: se arrastou até outro slot, solta lá
if (left_pick && !mouse_check_button(mb_left)) {
    left_pick = false;

    if (held != undefined) {
        var release_slot = get_slot_at(mx, my);

        if (is_over_sell_slot(mx, my)) {
            // Arrastou até o espaço de venda: vende a pilha toda
            sell_held(held.qty);
        } else if (release_slot == held_from) {
            // Foi só um clique: continua com a pilha na mão
        } else if (release_slot != -1) {
            place_held_at(release_slot);
        } else if (variable_struct_exists(building_objects,held.type) && !point_in_rectangle(mx, my, panel_x, panel_y, panel_x + panel_w, panel_y + panel_h)
                && hud_hit(mx,my) < 0 && hotbar_hit(mx,my) < 0) {
            // Arrastou uma construção para fora da janela: fecha a interface e já começa a posicionar
            var _drag_build = held.type;
            return_held();
            if (count_item(_drag_build) > 0) start_placing(_drag_build);
        } else {
            // Arrastar até uma esteira no mundo deposita uma unidade de carga
            var belt = noone;
            if (!point_in_rectangle(mx, my, panel_x, panel_y, panel_x + panel_w, panel_y + panel_h) && instance_exists(obj_player)) {
                var candidate = scr_world_get_belt_at(mouse_x,mouse_y);
                if (candidate != noone && candidate.belt_item == "" && point_distance(candidate.x,candidate.y,obj_player.x,obj_player.y)<=candidate.access_range) belt = candidate;
            }
            if (belt != noone) {
                belt.belt_item = held.type;
                belt.belt_progress = 0;
                belt.route_input = 0;
                belt.route_output = 0;
                held.qty -= 1;
                if (held.qty <= 0) held = undefined;
            }
            return_held();
        }
    }
}

// Botão direito: sem nada na mão pega metade da pilha; com itens na mão passa 1 para o slot clicado
if (show_inventory && mouse_check_button_pressed(mb_right)) {
    last_build_click_slot = -1;
    last_build_click_type = "";
    var right_slot = get_slot_at(mx, my);

    if (is_over_sell_slot(mx, my)) {
        // No espaço de venda, o botão direito vende 1 item da mão
        sell_held(1);
    } else if (right_slot != -1) {
        var right_item = read_slot(right_slot);

        if (held == undefined) {
            if (right_item != undefined) {
                var taken = min(pack_size,ceil(right_item.qty / 2));

                if (keyboard_check(vk_shift) && has_other_window()) {
                    // Shift + clique direito: move metade da pilha para a outra janela
                    quick_transfer(right_slot, taken);
                } else {
                    // Pega metade dos itens do slot (arredondando para cima)
                    take_slot(right_slot,taken);
                }
            }
        } else {
            // Passa 1 item para o slot clicado; segurando o botão e passando por outros slots, distribui 1 em cada
            place_one_at(right_slot);
            right_distribute = true;
            right_visited = [right_slot];
        }
    }
}

// Botão direito apertado com itens na mão: cada slot novo sob o mouse recebe 1 item
if (right_distribute) {
    if (!mouse_check_button(mb_right) || held == undefined || !show_inventory) {
        right_distribute = false;
    } else {
        var over_slot = get_slot_at(mx, my);
        if (over_slot != -1 && !array_contains(right_visited, over_slot)) {
            array_push(right_visited, over_slot);
            place_one_at(over_slot);
        }
    }
}
