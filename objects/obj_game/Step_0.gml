if (!world_ready) exit;
if (upgrade_click_block && !mouse_check_button(mb_left)) upgrade_click_block = false;

// Fim de jogo ou pausa: o menu (obj_menu) cuida dos botões
if (state == "game_over" || state == "paused") {
    exit;
}

// A escolha diária congela o mundo e o relógio, inclusive ao continuar um save.
if (state == "upgrades") {
    if (!mouse_check_button_pressed(mb_left)) exit;
    var _upgrade_mx=device_mouse_x_to_gui(0);
    var _upgrade_my=device_mouse_y_to_gui(0);
    for (var _ui=0;_ui<array_length(pending_upgrades);_ui++) {
        var _card=upgrade_card_rect(_ui);
        if (point_in_rectangle(_upgrade_mx,_upgrade_my,_card.left,_card.top,_card.right,_card.bottom)) {
            // No cooperativo o clique vira voto; o anfitrião aplica o vencedor
            if (scr_lab_world_active()) global.lab_vote_choice=_ui;
            else choose_upgrade(_ui);
            exit;
        }
    }
    var _reroll=upgrade_reroll_rect();
    if (!rerolled_today && !scr_lab_world_active() && money >= reroll_price() && point_in_rectangle(_upgrade_mx,_upgrade_my,_reroll.left,_reroll.top,_reroll.right,_reroll.bottom)) {
        money -= reroll_price();
        rerolled_today = true;
        roll_upgrades();
        // Persiste o reroll sem tentar salvar instâncias congeladas.
        var snapshot = save_read();
        if (snapshot != undefined) {
            snapshot.game.money = money;
            snapshot.game.pending_upgrades = pending_upgrades;
            snapshot.game.rerolled_today = rerolled_today;
            if (!save_write(snapshot)) show_debug_message("Falha ao persistir reroll");
        }
    }
    exit;
}
if (array_length(pending_upgrades) > 0) { open_upgrades(); exit; }
if (save_after_activation) {
    save_after_activation = false;
    if (!save_game() && !scr_lab_world_active()) show_notice("Falha ao salvar. Tente novamente ao pausar.");
}

// A rede aparece somente durante posicionamento ou inspeção de uma máquina.
show_power_network = false;
if (instance_exists(obj_draw_GUI)) {
    var gui = obj_draw_GUI;
    if (!gui.land_mode) {
        if (gui.placing_type != "") show_power_network = scr_uses_power(gui.placing_type);
        else if (instance_exists(gui.industrial_target)) show_power_network = scr_uses_power(gui.industrial_target.item_type);
        else if (gui.held != undefined && variable_struct_exists(gui.building_objects,gui.held.type)) show_power_network = scr_uses_power(gui.held.type);
    }
}

// Esc: cancela o posicionamento de uma construção, ou pausa e salva
if (keyboard_check_pressed(vk_escape)) {
    var gui = instance_find(obj_draw_GUI, 0);
    if (gui != noone && gui.land_mode) { gui.land_mode = false; gui.placement_attack_blocked = true; exit; }
    if (gui != noone && gui.placing_type != "") {
        gui.stop_placing();
        gui.placement_attack_blocked = true;
        exit;
    }
    if (gui != noone && gui.show_inventory) {
        gui.show_inventory = false;
        exit;
    }
    if (gui != noone && gui.module_tool_equipped) { gui.module_tool_equipped=false; exit; }
    // No mundo online o menu de pausa é aberto pelo obj_menu, sem congelar o mundo dos outros jogadores
    if (scr_lab_world_active()) exit;
    pause_game();
    exit;
}

if (notice_timer > 0) notice_timer -= 1;
// O temporizador só avança durante a partida; outras conquistas aguardam na fila.
if (array_length(achievement_toasts)>0) {
    achievement_toast_age+=1;
    if (achievement_toast_age>=achievement_toast_duration) {
        array_delete(achievement_toasts,0,1);
        achievement_toast_age=0;
    }
}

// Relógio e salvamento diário ficam no End Step, depois da produção e do transporte.
