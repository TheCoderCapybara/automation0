// Enquanto uma sala é hospedada, avisa o servidor automático de que o jogo continua aberto
if (screen == "online_wait" || (is_struct(lab_movement) && lab_movement.is_host)) scr_online_heartbeat(false);

// Garante GUI e superfície corretas mesmo após a primeira criação ou troca de sala.
if (!instance_exists(obj_camera)) settings_sync_render();
if (is_struct(lab_movement)) {
    // Com o menu de pausa aberto (outra instância deste objeto), este jogador fica parado
    lab_movement.pause_open = instance_number(obj_menu) > 1;
    var _leave = lab_movement.leave_requested;
    var _in_lobby = lab_movement.lobby && lab_movement.use_world;
    if (_in_lobby) screen = "online_lobby";
    if (keyboard_check_pressed(vk_escape) && !_leave && _in_lobby && lab_movement.lobby_visible()) {
        // Na sala de espera, Esc pede para sair (o anfitrião com gente na sala confirma antes)
        if (lobby_leave_ask) lobby_leave_ask = false;
        else run_action("lobby_leave");
    } else if (keyboard_check_pressed(vk_escape) && !_leave) {
        if (room == Room1 && instance_exists(lab_movement.world_gui)) {
            if (lab_movement.world_gui.show_inventory) {
                lab_movement.set_bag_view(false,noone);
                lab_movement.step();
                exit;
            }
            if (lab_movement.placing_building != "") {
                lab_movement.placing_building = "";
                exit;
            }
        }
        // No mundo online, Esc abre o mesmo menu de pausa do jogo solo, sem congelar o mundo dos outros
        if (room == Room1 && lab_movement.use_world) {
            if (instance_number(obj_menu) == 1 && current_time - global.lab_pause_closed > 250) {
                instance_create_depth(0, 0, -100, obj_menu, { in_game: true });
            }
            exit;
        }
        _leave = true;
    }
    if (_leave) {
        // O anfitrião guarda o mundo cooperativo ao sair da sala
        if (room == Room1 && lab_movement.use_world && lab_movement.is_host && instance_exists(obj_game)) save_game();
        lab_movement.stop();
        if (room == Room1 && lab_movement.use_world) {
            global.lab_world_seed = -1;
            global.lab_is_guest = false;
            global.lab_ref = undefined;
            persistent = false;
            instance_destroy();
            room_goto(rm_menu);
            exit;
        }
        lab_movement = undefined;
        persistent = false;
        settings_apply_video();
        // Volta à tela de Jogar; o servidor automático do anfitrião se encerra sozinho sem o aviso de vida
        global.lab_ref = undefined;
        global.online_launcher_on = false;
        lobby_leave_ask = false;
        screen = "play_menu";
        input_delay = 2;
    } else {
        lab_movement.step();
    }
    // Sala de espera: o resto deste evento trata os botões e o teclado como em qualquer tela do menu
    if (!(is_struct(lab_movement) && lab_movement.lobby && lab_movement.use_world)) exit;
}
// A área 1280x720 do menu fica centralizada na interface; o mouse é medido dentro dela
var ui_x = (display_get_gui_width() - gui_w) / 2;
var ui_y = (display_get_gui_height() - gui_h) / 2;
var mouse_gui_x = device_mouse_x_to_gui(0) - ui_x;
var mouse_gui_y = device_mouse_y_to_gui(0) - ui_y;

// Lista de resoluções aberta: a roda do mouse rola a lista
if (dropdown_open) {
    var scroll_max = max(0, array_length(get_resolution_options()) - dropdown_visible);
    dropdown_scroll = clamp(dropdown_scroll + mouse_wheel_down() - mouse_wheel_up(), 0, scroll_max);
}

// Botão temporário de voltar à resolução padrão
if (revert_timer > 0) {
    revert_timer -= 1;

    if (mouse_check_button_pressed(mb_left)) {
        if (point_in_rectangle(mouse_gui_x, mouse_gui_y, revert_x, revert_y, revert_x + revert_w, revert_y + revert_h)) {
            // Clicou no botão: volta ao padrão (e o clique não vale para mais nada)
            run_action("revert_resolution");
            exit;
        }

        // Clicou em qualquer outro lugar: o botão some e a resolução fica
        revert_timer = 0;
        exit;
    }
}

// Esperando uma tecla nova para um controle
if (waiting_key != "") {
    if (keyboard_check_pressed(vk_anykey)) {
        var new_key = keyboard_lastkey;

        // Esc cancela; as outras teclas viram o controle
        if (new_key != vk_escape) {
            // Se outra ação já usa essa tecla, as duas trocam de tecla
            var controls = global.settings.controls;
            var old_key = controls[$ waiting_key];
            for (var i = 0; i < array_length(control_actions); i++) {
                var other_action = control_actions[i];
                if (other_action != waiting_key && controls[$ other_action] == new_key) {
                    controls[$ other_action] = old_key;
                }
            }
            controls[$ waiting_key] = new_key;
            settings_save();
        }
        waiting_key = "";
        keyboard_lastkey = 0;
    }
    buttons = build_buttons();
    exit;
}

// Tela de novo jogo: só dígitos, até o limite
if (screen == "new_game") {
    seed_input = string_copy(string_digits(keyboard_string), 1, seed_max_digits);
    keyboard_string = seed_input;
}

// Telas de criar e entrar em jogo online: o teclado preenche o campo com o foco (Ctrl+V cola; Tab troca de campo)
if (screen == "online_create") text_focus = "name";
if (screen == "online_join" || screen == "online_create") {
    if (screen == "online_join" && keyboard_check_pressed(vk_tab)) {
        text_focus = text_focus == "invite" ? "name" : "invite";
        keyboard_string = text_focus == "invite" ? online_invite : online_name;
    }
    if (keyboard_check(vk_control) && keyboard_check_pressed(ord("V"))) keyboard_string = clipboard_get_text();
    if (text_focus == "invite") {
        var _typed = string_lower(keyboard_string);
        _typed = string_replace_all(_typed, " ", "");
        _typed = string_replace_all(_typed, chr(13), "");
        _typed = string_replace_all(_typed, chr(10), "");
        _typed = string_replace_all(_typed, chr(9), "");
        online_invite = string_copy(_typed, 1, online_invite_max);
        keyboard_string = online_invite;
    } else {
        online_name = scr_online_filter_name(keyboard_string);
        keyboard_string = online_name;
    }
    if (screen == "online_join" && keyboard_check_pressed(vk_enter) && kb_focus_id == "" && string_length(online_invite) >= 5) run_action("online_join_start");
}

// Esperando o servidor automático: o lançador escreve o estado num arquivo e o jogo só lê
if (screen == "online_wait") {
    var _launcher = scr_online_launcher_state();
    if (is_struct(_launcher) && variable_struct_exists(_launcher, "state")) {
        if (_launcher.state == "ready") {
            online_finish_wait(false);
        } else if (_launcher.state == "error") {
            global.online_launcher_on = false;
            online_notice = "Não consegui abrir o servidor automático. Feche outros jogos abertos e tente de novo.";
            screen = "online_create";
        }
    }
    if (screen == "online_wait" && current_time - online_wait_since > online_wait_limit) {
        global.online_launcher_on = false;
        online_notice = "O servidor não abriu. Feche o jogo, abra de novo e tente outra vez. Se persistir, reinstale o jogo.";
        screen = "online_create";
    }
}

// Atalhos de teclado (Esc fecha a lista, volta uma tela ou, na pausa, volta ao jogo)
if (input_delay > 0) {
    input_delay -= 1;
} else if (keyboard_check_pressed(vk_escape) && screen != "online_lobby") {
    if (dropdown_open) {
        dropdown_open = false;
    } else if (screen != "main") {
        run_action("back");
    } else if (in_game && !game_over) {
        run_action("resume");
        exit;
    }
}
if (keyboard_check_pressed(vk_enter) && screen == "new_game" && kb_focus_id == "") {
    run_action("start");
}

// Aba de som: clicar ou arrastar a barra muda o volume geral
if (screen == "settings" && settings_tab == "audio") {
    var over_bar = point_in_rectangle(mouse_gui_x, mouse_gui_y, volume_bar_x - 10, volume_bar_y, volume_bar_x + volume_bar_w + 10, volume_bar_y + volume_bar_h);
    if (mouse_check_button_pressed(mb_left) && over_bar) {
        dragging_volume = true;
    }

    if (dragging_volume) {
        if (mouse_check_button(mb_left)) {
            // Posição do mouse na barra vira o volume (de 0 a 1, em passos de 1%)
            var new_volume = clamp((mouse_gui_x - volume_bar_x) / volume_bar_w, 0, 1);
            global.settings.audio.master_volume = round(new_volume * 100) / 100;
            settings_apply_audio();
        } else {
            // Soltou o botão: grava
            dragging_volume = false;
            settings_save();
        }
    }
} else {
    dragging_volume = false;
}

// Botões da tela atual e qual está sob o mouse
buttons = build_buttons();
hover_index = -1;
for (var i = 0; i < array_length(buttons); i++) {
    var button = buttons[i];
    if (!button.enabled) continue;  // Botão desativado não reage

    if (point_in_rectangle(mouse_gui_x, mouse_gui_y, button.x, button.y, button.x + button.w, button.y + button.h)) {
        hover_index = i;
    }
}

// Navegação por teclado: as setas levam o foco ao botão mais próximo naquela direção
var mouse_hover = hover_index;
if (screen != last_nav_screen) {
    last_nav_screen = screen;
    kb_focus_id = "";
}
if ((mouse_gui_x != last_mouse_x || mouse_gui_y != last_mouse_y) && mouse_hover != -1) kb_focus_id = "";
last_mouse_x = mouse_gui_x;
last_mouse_y = mouse_gui_y;
var _dir_x = keyboard_check_pressed(vk_right) - keyboard_check_pressed(vk_left);
var _dir_y = keyboard_check_pressed(vk_down) - keyboard_check_pressed(vk_up);
if (_dir_x != 0 || _dir_y != 0) {
    var _from = -1;
    for (var i = 0; i < array_length(buttons); i++) {
        if (buttons[i].id == kb_focus_id && buttons[i].enabled) _from = i;
    }
    if (_from == -1) _from = mouse_hover;
    var _best = -1;
    var _best_score = 1000000;
    for (var i = 0; i < array_length(buttons); i++) {
        var _candidate = buttons[i];
        if (!_candidate.enabled || variable_struct_exists(_candidate, "field") || i == _from) continue;
        if (_from == -1) {
            // Sem foco nem mouse em cima: começa pelo primeiro botão da tela
            _best = i;
            break;
        }
        var _dx = (_candidate.x + _candidate.w / 2) - (buttons[_from].x + buttons[_from].w / 2);
        var _dy = (_candidate.y + _candidate.h / 2) - (buttons[_from].y + buttons[_from].h / 2);
        var _along = _dx * _dir_x + _dy * _dir_y;
        if (_along <= 0) continue;
        var _score = _along + 2 * (abs(_dx * _dir_y) + abs(_dy * _dir_x));
        if (_score < _best_score) {
            _best_score = _score;
            _best = i;
        }
    }
    if (_best != -1) kb_focus_id = buttons[_best].id;
}
// O foco do teclado aparece como se o mouse estivesse sobre o botão
var _focus_index = -1;
if (kb_focus_id != "") {
    for (var i = 0; i < array_length(buttons); i++) {
        if (buttons[i].id == kb_focus_id && buttons[i].enabled) _focus_index = i;
    }
    if (_focus_index == -1) kb_focus_id = "";
}
if (_focus_index != -1) hover_index = _focus_index;

// Enter ou Espaço confirmam o botão com o foco do teclado
if (_focus_index != -1 && input_delay <= 0 && (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space))) {
    run_action(buttons[_focus_index].id);
    if (instance_exists(id)) {
        buttons = build_buttons();
        hover_index = -1;
    }
    exit;
}

// Clique nos botões da tela atual (vale o botão sob o mouse, não o foco do teclado).
if (mouse_check_button_pressed(mb_left)) {
    // Com a lista de resoluções aberta, só ela e a caixa respondem; um clique fora só fecha a lista
    if (dropdown_open) {
        var clicked_id = (mouse_hover != -1) ? buttons[mouse_hover].id : "";
        if (clicked_id != "res_toggle" && string_pos("res_option_", clicked_id) != 1) {
            dropdown_open = false;
            mouse_hover = -1;
        }
    }

    if (mouse_hover != -1) {
        run_action(buttons[mouse_hover].id);
        if (instance_exists(id)) {
            buttons = build_buttons();
            hover_index = -1;
        }
    }
}
