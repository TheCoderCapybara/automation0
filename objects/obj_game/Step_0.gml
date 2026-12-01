if (!world_ready) exit;

// Fim de jogo ou pausa: o menu (obj_menu) cuida dos botões
if (state == "game_over" || state == "paused") {
    exit;
}

// A escolha diária congela o mundo e o relógio, inclusive ao continuar um save.
if (state == "upgrades") {
    if (keyboard_check_pressed(ord("1"))) choose_upgrade(0);
    else if (keyboard_check_pressed(ord("2"))) choose_upgrade(1);
    else if (keyboard_check_pressed(ord("3"))) choose_upgrade(2);
    else if (keyboard_check_pressed(ord("T")) && !rerolled_today && money >= reroll_price()) {
        money -= reroll_price();
        rerolled_today = true;
        roll_upgrades();
        // Persiste o reroll sem tentar salvar instâncias congeladas.
        var snapshot = save_read();
        if (snapshot != undefined) {
            snapshot.game.money = money;
            snapshot.game.pending_upgrades = pending_upgrades;
            snapshot.game.rerolled_today = rerolled_today;
            save_write(snapshot);
        }
    }
    exit;
}
if (array_length(pending_upgrades) > 0) { open_upgrades(); exit; }
if (save_after_activation) {
    save_after_activation = false;
    save_game();
}

// Painéis opcionais acessíveis pelo HUD, sem teclas de função.
if (instance_exists(obj_draw_GUI) && mouse_check_button_pressed(mb_left)) {
    var _hud_gui = instance_find(obj_draw_GUI, 0);
    var _hud_action = _hud_gui.hud_hit(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0));
    if (_hud_action >= 0) {
        _hud_gui.placement_attack_blocked = true;
        if (_hud_action == 0) {
            _hud_gui.show_inventory = true;
        } else if (_hud_action == 1) {
            show_statistics = !show_statistics;
        } else if (_hud_action == 2) {
            show_power_network = !show_power_network;
        } else if (_hud_action == 3) {
            show_factory_status = !show_factory_status;
        } else if (_hud_action == 4) {
            show_minimap = !show_minimap;
        } else if (_hud_action == 5) {
            show_research = !show_research;
            if (show_research) {
                show_catalog = false;
                show_goals = false;
            }
        } else if (_hud_action == 6) {
            show_catalog = !show_catalog;
            if (show_catalog) {
                show_research = false;
                show_goals = false;
                rebuild_catalog();
            }
        } else if (_hud_action == 7) {
            show_goals = !show_goals;
            if (show_goals) {
                show_research = false;
                show_catalog = false;
            }
        } else if (_hud_action == 8) {
            _hud_gui.land_mode = true;
        } else if (_hud_action == 9) {
            claim_contract();
        } else if (_hud_action == 10) {
            if (contract_claimed_day != day) {
                contract_choice = (contract_choice + 1) mod 3;
            }
        }
        exit;
    }
}
if (show_goals) { show_research = false; show_catalog = false; }
if (show_goals && instance_exists(obj_draw_GUI) && !obj_draw_GUI.show_inventory) {
    if (keyboard_check_pressed(vk_pageup)) goals_page = max(0,goals_page-1);
    if (keyboard_check_pressed(vk_pagedown)) goals_page = min(max(0,ceil(array_length(get_milestones())/6)-1),goals_page+1);
}
if (show_catalog && instance_exists(obj_draw_GUI) && !obj_draw_GUI.show_inventory) {
    if (keyboard_check_pressed(vk_pageup)) catalog_page = max(0,catalog_page-1);
    if (keyboard_check_pressed(vk_pagedown)) catalog_page = min(max(0,ceil(array_length(catalog_entries)/5)-1),catalog_page+1);
}
if (instance_exists(obj_draw_GUI)) {
    var gui = obj_draw_GUI;
    if (keyboard_check_pressed(ord("B")) && !gui.show_inventory && gui.placing_type == "") {
        gui.land_mode = !gui.land_mode;
        gui.placement_attack_blocked = true;
    }
    if (show_research && !gui.show_inventory && !gui.land_mode && gui.placing_type == "") {
        if (keyboard_check_pressed(vk_pageup)) research_selected = (research_selected+array_length(research_programs)-1) mod array_length(research_programs);
        if (keyboard_check_pressed(vk_pagedown)) research_selected = (research_selected+1) mod array_length(research_programs);
        if (keyboard_check_pressed(ord("K"))) research_manual();
        // Y configura a caixa sob o cursor: programa selecionado ou venda normal.
        if (keyboard_check_pressed(ord("Y")) && instance_exists(obj_player)) {
            var box = gui.get_building_at(mouse_x,mouse_y);
            if (box != noone && box.item_type == "sell_box" && point_distance(box.x,box.y,obj_player.x,obj_player.y) <= box.access_range) {
                box.research_channel = box.research_channel == research_selected ? -1 : research_selected;
                show_notice(box.research_channel < 0 ? "Caixa: venda normal" : "Caixa: "+research_programs[box.research_channel].name);
            }
        }
    }
}

// Esc: cancela o posicionamento de uma construção, ou pausa e salva
if (keyboard_check_pressed(vk_escape)) {
    var gui = instance_find(obj_draw_GUI, 0);
    if (gui != noone && gui.land_mode) { gui.land_mode = false; gui.placement_attack_blocked = true; exit; }
    if (gui != noone && gui.placing_type != "") {
        gui.stop_placing();
        exit;
    }
    if (gui != noone && gui.show_inventory) {
        gui.show_inventory = false;
        exit;
    }
    if (show_research || show_catalog || show_goals || show_statistics || show_factory_status || show_power_network) {
        show_research = false;
        show_catalog = false;
        show_goals = false;
        show_statistics = false;
        show_factory_status = false;
        show_power_network = false;
        exit;
    }
    pause_game();
    exit;
}

if (notice_timer > 0) notice_timer -= 1;

// Relógio e salvamento diário ficam no End Step, depois da produção e do transporte.
