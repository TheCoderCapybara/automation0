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
            json_file_write(SAVE_FILE,snapshot);
        }
    }
    exit;
}
if (array_length(pending_upgrades) > 0) { open_upgrades(); exit; }
if (save_after_activation) {
    save_after_activation = false;
    save_game();
}

if (keyboard_check_pressed(vk_f2)) show_statistics = !show_statistics;
if (keyboard_check_pressed(vk_f3)) show_power_network = !show_power_network;
if (keyboard_check_pressed(vk_f4)) show_factory_status = !show_factory_status;
if (keyboard_check_pressed(vk_f5)) show_minimap = !show_minimap;
if (instance_exists(obj_draw_GUI)) {
    var gui = obj_draw_GUI;
    if (keyboard_check_pressed(ord("B")) && !gui.show_inventory && gui.placing_type == "") {
        gui.land_mode = !gui.land_mode;
        gui.placement_attack_blocked = true;
    }
    if (keyboard_check_pressed(ord("J")) && !gui.show_inventory && !gui.land_mode && gui.placing_type == "") claim_contract();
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
    pause_game();
    exit;
}

if (notice_timer > 0) notice_timer -= 1;

progress_check_timer += 1;
if (progress_check_timer >= game_get_speed(gamespeed_fps) || day_timer <= 1) {
    progress_check_timer = 0;
    check_progress();
}
day_timer -= 1;
if (day_timer <= 0) end_day();
