// Fim de jogo ou pausa: o menu (obj_menu) cuida dos botões
if (state == "game_over" || state == "paused") {
    exit;
}

// Esc: cancela o posicionamento de uma construção, ou pausa e salva
if (keyboard_check_pressed(vk_escape)) {
    var gui = instance_find(obj_draw_GUI, 0);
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

day_timer -= 1;
if (day_timer <= 0) end_day();
