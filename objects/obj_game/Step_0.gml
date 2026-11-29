// Fim de jogo ou pausa: o menu (obj_menu) cuida dos botões
if (state == "game_over" || state == "paused") {
    exit;
}

// Esc: pausa e salva
if (keyboard_check_pressed(vk_escape)) {
    pause_game();
    exit;
}

if (notice_timer > 0) notice_timer -= 1;

day_timer -= 1;
if (day_timer <= 0) end_day();
