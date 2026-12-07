// Menu inicial: Continuar, Criar novo jogo e Configurações.
// Também é o menu de pausa do jogo (in_game = true): Voltar ao jogo, Configurações e Sair.
// E a tela de fim de jogo (game_over = true): Novo mundo, Digitar seed e Menu inicial.

// Dentro do jogo (pausa): o obj_game cria este objeto já com in_game = true
if (!variable_instance_exists(id, "in_game")) {
    in_game = false;
}

if (!variable_instance_exists(id, "game_over")) {
    game_over = false;
}

// Carrega as configurações (só na primeira vez) e aplica o vídeo e o som escolhidos
var _lab_launch = false;
if (A0_MOVEMENT_LAB && !in_game && !game_over && os_type == os_windows && !variable_global_exists("lab_launch_consumed")) {
    for (var _i = 1; _i <= parameter_count(); _i++) {
        var _arg_text = parameter_string(_i);
        if (_arg_text == "--a0-world-host" || _arg_text == "--a0-movement-host" ||
            string_pos("--a0-world-join=", _arg_text) == 1 || string_pos("--a0-movement-join=", _arg_text) == 1 ||
            _arg_text == "--a0-world-continue") {
            _lab_launch = true;
            break;
        }
    }
}
settings_init(!_lab_launch);
profile_init();
achievement_page=0;
selected_scenario = "standard";
selected_economy = "classic";

// O menu é montado numa área de 1280x720 que fica centralizada na interface,
// seja qual for a proporção da tela (ver ui_x e ui_y no Step e no Draw)
gui_w = BASE_WIDTH;
gui_h = BASE_HEIGHT;

// --- Título (o nome do jogo ainda vai mudar) ---
title_text = in_game ? "Pausado" : "Automation";
if (game_over) {
    title_text = "FIM DE JOGO";
}
title_y = 150;

// --- Layout dos botões ---
button_w = 360;
button_h = 64;
button_gap = 20;
first_button_y = 324;  // Y do botão mais acima do menu principal

// --- Linhas da tela de configurações (legenda à esquerda e controle à direita) ---
row_x = gui_w / 2 + 20;
row_y = 215;
row_w = 300;
row_h = 40;
row_step = 48;

// --- Barra de volume ---
volume_bar_x = row_x;
volume_bar_y = row_y;
volume_bar_w = row_w;
volume_bar_h = row_h;
dragging_volume = false;  // true enquanto o jogador arrasta a barra

// --- Botão temporário para voltar à resolução padrão (aparece após mudar a resolução) ---
revert_duration = 5 * game_get_speed(gamespeed_fps);  // 5 segundos, em frames
revert_timer = 0;   // Frames restantes do botão (0 = escondido)
revert_w = 420;
revert_h = 70;
revert_x = (gui_w - revert_w) / 2;
revert_y = (gui_h - revert_h) / 2;

// --- Estado ---
start_screen = game_over ? "game_over" : "main";  // Tela inicial (e para onde o Voltar leva)
screen = start_screen;   // "main", "game_over", "new_game", "settings" ou "quit"
settings_tab = "controls";  // "controls", "video", "audio" ou "data"
data_notice = "";
waiting_key = "";        // Ação que espera uma tecla nova (vazio = nenhuma)
buttons = [];            // Botões da tela atual (refeitos todo frame)
hover_index = -1;        // Botão sob o mouse (-1 = nenhum)
dropdown_open = false;   // Lista de resoluções aberta
dropdown_scroll = 0;     // Primeira resolução visível da lista
dropdown_visible = 10;   // Quantas resoluções cabem na lista de uma vez
dropdown_row_h = 32;     // Altura de cada resolução na lista
input_delay = 2;         // Frames sem aceitar Esc (o Esc que pausou o jogo não pode já despausar)

// --- Último jogo salvo ---
// Resumos em cache: não reler os quatro mundos a cada frame.
save_summaries = [];
selected_save_slot = save_active_slot();
delete_save_slot = -1;
slot_notice = "";
if (variable_global_exists("save_menu_error")) {
    slot_notice = global.save_menu_error;
    global.save_menu_error = "";
}
refresh_save_slots = function() {
    save_summaries = [];
    for (var i = 1; i <= SAVE_SLOT_COUNT; i++) array_push(save_summaries, save_slot_summary(i));
};
open_save_slots = function() {
    refresh_save_slots();
    screen = "save_slots";
};
prepare_new_game = function(_slot) {
    selected_save_slot = _slot;
    selected_scenario = "standard";
    selected_economy = "classic";
    seed_input = "";
    keyboard_string = "";
    slot_notice = "";
    screen = "new_game";
};
if (slot_notice != "" && !in_game) open_save_slots();


// --- Tela de novo jogo: seed digitada ---
seed_input = "";
seed_max_digits = 9;

// --- Jogo online (telas "online_create" e "online_join") ---
online_players = 2;        // Jogadores da sala que será criada (2 a 4)
online_save = 1;           // Espaço do mundo cooperativo (1 a 4)
online_continue = false;   // true = continuar o mundo cooperativo salvo no espaço
online_slot = 1;           // Posição da janela de quem entra (1 a 3)
online_code = "";          // Código da sala (5 dígitos)
online_host = "";          // Endereço do túnel do anfitrião (vazio = servidor local)
online_key = "";           // Chave do túnel (32 caracteres hexadecimais)
online_field = "code";     // Campo que recebe o teclado: "code", "host" ou "key"
online_notice = "";        // Aviso de erro na tela de entrar

// Nomes das ações de controle, na ordem em que aparecem
control_actions = ["up", "down", "left", "right", "inventory", "interact"];
control_labels = {
    up: "Mover para cima",
    down: "Mover para baixo",
    left: "Mover para esquerda",
    right: "Mover para direita",
    inventory: "Abrir inventário",
    interact: "Interagir"
};

/// Cria um botão (struct) com posição, tamanho e texto
make_button = function(_id, _label, _x, _y, _w, _enabled, _caption) {
    return { id: _id, label: _label, x: _x, y: _y, w: _w, h: button_h, enabled: _enabled, caption: _caption };
};

/// Resoluções que o jogador pode escolher: { w: 0, h: 0 } (automática) e todas as da lista
get_resolution_options = function() {
    var options = [{ w: 0, h: 0 }];
    var available = video_get_available_resolutions();
    for (var i = 0; i < array_length(available); i++) {
        array_push(options, available[i]);
    }
    return options;
};

/// Monta a lista de botões da tela atual
build_buttons = function() {
    var list = [];
    var cx = gui_w / 2;
    var left = cx - button_w / 2;
    var step = button_h + button_gap;

    if (screen == "main" && in_game) {
        // Pausa, de cima para baixo: voltar ao jogo, configurações, sair
        array_push(list, make_button("resume", "Voltar ao jogo", left, (first_button_y-step), button_w, true, ""));
        array_push(list, make_button("settings", "Configurações", left, (first_button_y-step) + step, button_w, true, ""));
        array_push(list, make_button("quit", "Sair para o menu", left, (first_button_y-step) + step * 2, button_w, true, ""));
    }

    if (screen == "main" && !in_game) {
        // De cima para baixo: jogar, configurações, conquistas, sair
        array_push(list, make_button("play", "Jogar", left, first_button_y, button_w, true, ""));
        array_push(list, make_button("settings", "Configurações", left, first_button_y + step, button_w, true, ""));
        // Dois botões independentes na mesma linha, preservando a largura total.
        var _split_gap = 8;
        var _split_w = floor((button_w - _split_gap) / 2);
        array_push(list, make_button("achievements", "Conquistas", left, first_button_y + step * 2, _split_w, true, ""));
        array_push(list, make_button("statistics", "Estatísticas", left + _split_w + _split_gap, first_button_y + step * 2, button_w - _split_w - _split_gap, true, ""));
        array_push(list, make_button("quit", "Sair do jogo", left, first_button_y + step * 3, button_w, true, ""));
    }

    // Tela do botão Jogar: entrar e criar jogo online ficam acima dos mundos
    if (screen == "play_menu") {
        array_push(list, make_button("online_join_open", "Entrar em jogo online", left, first_button_y, button_w, true, ""));
        array_push(list, make_button("online_create_open", "Criar jogo online", left, first_button_y + step, button_w, true, ""));
        array_push(list, make_button("worlds_open", "Mundos", left, first_button_y + step * 2, button_w, true, ""));
        array_push(list, make_button("back", "Voltar", left, first_button_y + step * 3, button_w, true, ""));
    }

    // Criar jogo online: jogadores, mundo novo ou salvo, espaço e confirmação
    if (screen == "online_create") {
        array_push(list, make_button("online_players", "Jogadores: " + string(online_players), left, 250, button_w, true, ""));
        array_push(list, make_button("online_continue", online_continue ? "Mundo: continuar salvo" : "Mundo: novo", left, 250 + step, button_w, true, ""));
        array_push(list, make_button("online_save", "Espaço do mundo: " + string(online_save), left, 250 + step * 2, button_w, true, ""));
        array_push(list, make_button("online_create_start", "Criar sala", left, 250 + step * 3, button_w, true, ""));
        array_push(list, make_button("back", "Voltar", left, 250 + step * 4, button_w, true, ""));
    }

    // Entrar em jogo online: três campos de texto, janela e confirmação
    if (screen == "online_join") {
        var _cursor = ((current_time div 500) mod 2 == 0) ? "_" : " ";
        array_push(list, make_button("field_code", online_code + (online_field == "code" ? _cursor : ""), cx-220, 215, 440, true, ""));
        array_push(list, make_button("field_host", online_host + (online_field == "host" ? _cursor : ""), cx-220, 215 + step, 440, true, ""));
        array_push(list, make_button("field_key", online_key + (online_field == "key" ? _cursor : ""), cx-220, 215 + step * 2, 440, true, ""));
        array_push(list, make_button("online_slot", "Posição da janela: " + string(online_slot), cx-220, 215 + step * 3, 440, true, ""));
        array_push(list, make_button("online_join_start", "Entrar", cx-220, 215 + step * 4, 440, string_length(online_code) == 5, ""));
        array_push(list, make_button("back", "Voltar", cx-220, 215 + step * 5, 440, true, ""));
    }

    if (screen == "save_slots") {
        for (var i = 1; i <= SAVE_SLOT_COUNT; i++) {
            var sy = 145 + (i-1)*116;
            var card = make_button("slot_" + string(i), "", cx-320, sy, 640, save_summaries[i-1].status != "invalid", "");
            card.h = 100;
            card.save_slot = i;
            array_push(list, card);
            if (save_summaries[i-1].status != "empty") {
                var del = make_button("delete_slot_" + string(i), "Excluir", cx+338, sy+32, 94, true, "");
                del.h = 36;
                array_push(list, del);
            }
        }
        array_push(list, make_button("back", "Voltar", left, 640, button_w, true, ""));
    }

    if (screen == "delete_save") {
        array_push(list, make_button("delete_confirm", "Excluir mundo", cx-270, 400, 250, true, ""));
        array_push(list, make_button("delete_cancel", "Cancelar", cx+20, 400, 250, true, ""));
    }

    if (screen == "achievements") {
        var _pages=max(1,ceil(array_length(profile_catalog())/10));
        array_push(list, make_button("achievement_prev","Anterior",180,640,230,achievement_page>0,""));
        array_push(list, make_button("achievement_next","Próxima",870,640,230,achievement_page<_pages-1,""));
        array_push(list, make_button("back", "Voltar", left, 640, button_w, true, ""));
    }
    if (screen == "statistics") {
        array_push(list, make_button("back", "Voltar", left, 640, button_w, true, ""));
    }

    if (screen == "game_over") {
        // Um único fluxo de criação, com seed opcional e seleção de ilha/economia.
        array_push(list, make_button("new_game", "Novo mundo", left, 370, button_w, true, ""));
        array_push(list, make_button("game_over_menu", "Menu inicial", left, 370 + step, button_w, true, ""));
    }

    if (screen == "quit") {
        // Sim e Não lado a lado, abaixo da pergunta
        var half_w = (button_w - button_gap) / 2;
        array_push(list, make_button("quit_yes", "Sim", left, 400, half_w, true, ""));
        array_push(list, make_button("quit_no", "Não", left + half_w + button_gap, 400, half_w, true, ""));
    }

    if (screen == "new_game") {
        var _scenarios=["standard","forest","stone","fertile","highlands"];
        var _labels=["Equilibrado","Florestal","Rochoso","Fértil","Terras altas"];
        var _unlocked=profile_achievement_count();
        for (var _si=0;_si<5;_si++) {
            var _need=profile_island_requirement(_scenarios[_si]);
            var _allowed=profile_island_unlocked(_scenarios[_si],_unlocked);
            var _label=(selected_scenario==_scenarios[_si]?"> ":"")+_labels[_si];
            if (!_allowed) _label+=" ("+string(_unlocked)+"/"+string(_need)+")";
            var _button=make_button("scenario_"+_scenarios[_si],_label,50,350+_si*65,245,_allowed,"");
            _button.h=52;
            array_push(list,_button);
        }
        array_push(list, make_button("economy_free", selected_economy == "free" ? "> Leve" : "Leve", 985, 370, 245, true, ""));
        array_push(list, make_button("economy_classic", selected_economy == "classic" ? "> Clássico" : "Clássico", 985, 454, 245, true, ""));
        array_push(list, make_button("economy_industry", selected_economy == "industry" ? "> Industrial" : "Industrial", 985, 538, 245, true, ""));
        array_push(list, make_button("start", "Começar", left, 400, button_w, true, ""));
        array_push(list, make_button("back", "Voltar", left, 400 + step, button_w, true, ""));
    }

    if (screen == "delete_all_data") {
        array_push(list, make_button("delete_all_confirm", "Apagar tudo", cx-270, 400, 250, !in_game, ""));
        array_push(list, make_button("delete_all_cancel", "Cancelar", cx+20, 400, 250, true, ""));
    }

    if (screen == "settings") {
        // Abas
        var tab_w = 200;
        var tab_x = cx - (tab_w * 4 + button_gap * 3) / 2;
        array_push(list, make_button("tab_controls", "Controles", tab_x, 130, tab_w, true, ""));
        array_push(list, make_button("tab_video", "Vídeo", tab_x + tab_w + button_gap, 130, tab_w, true, ""));
        array_push(list, make_button("tab_audio", "Som", tab_x + (tab_w + button_gap) * 2, 130, tab_w, true, ""));
        array_push(list, make_button("tab_data", "Dados da conta", tab_x + (tab_w + button_gap) * 3, 130, tab_w, true, ""));
        if (settings_tab == "data") {
            array_push(list,make_button("native_account_unavailable","Conta / amigos / backups",cx-220,350,440,false,"Porte nativo em desenvolvimento"));
            array_push(list, make_button("delete_all_data", "Apagar dados locais", cx-220, 430, 440, !in_game, ""));
        }

        // Linhas da aba atual: legenda à esquerda e botão à direita
        if (settings_tab == "controls") {
            for (var i = 0; i < array_length(control_actions); i++) {
                var action = control_actions[i];
                var key_text = key_get_name(global.settings.controls[$ action]);
                if (waiting_key == action) {
                    key_text = "Aperte uma tecla...";
                }
                var button = make_button("bind_" + action, key_text, row_x, row_y + row_step * i, row_w, true, control_labels[$ action]);
                button.h = row_h;
                array_push(list, button);
            }
            var reset_button = make_button("reset_controls", "Restaurar padrões", row_x, row_y + row_step * array_length(control_actions), row_w, true, "");
            reset_button.h = row_h;
            array_push(list, reset_button);
        }

        if (settings_tab == "video") {
            var video = global.settings.video;

            var fullscreen_button = make_button("toggle_fullscreen", video.fullscreen ? "Ligada" : "Desligada", row_x, row_y, row_w, true, "Tela cheia");

            // Resolução da janela: caixa com a resolução escolhida e uma setinha que abre a lista
            var resolution_button = make_button("res_toggle", video_get_resolution_text(video.window_width, video.window_height), row_x, row_y + row_step, row_w, !video.fullscreen, "Resolução da janela");
            resolution_button.has_arrow = true;

            var vsync_button = make_button("toggle_vsync", video.vsync ? "Ligado" : "Desligado", row_x, row_y + row_step * 2, row_w, true, "Vsync");
            fullscreen_button.h = row_h;
            resolution_button.h = row_h;
            vsync_button.h = row_h;
            array_push(list, fullscreen_button);
            array_push(list, resolution_button);
            if (!dropdown_open) {
                array_push(list, vsync_button);
                var _effects_button=make_button("toggle_effects",video.effects?"Ligados":"Reduzidos",row_x,row_y+row_step*3,row_w,true,"Efeitos visuais");
                _effects_button.h=row_h;
                array_push(list,_effects_button);
            }

            // Lista de resoluções aberta: entra por último, para ficar por cima dos botões de baixo
            if (dropdown_open) {
                var options = get_resolution_options();
                var last_visible = min(dropdown_scroll + dropdown_visible, array_length(options));
                for (var i = dropdown_scroll; i < last_visible; i++) {
                    var option = options[i];
                    var option_y = row_y + row_step + row_h + 2 + dropdown_row_h * (i - dropdown_scroll);
                    var option_id = "res_option_" + string(option.w) + "x" + string(option.h);
                    var option_button = make_button(option_id, video_get_resolution_text(option.w, option.h), row_x, option_y, row_w, true, "");
                    option_button.h = dropdown_row_h;
                    option_button.selected = (option.w == video.window_width && option.h == video.window_height);
                    // Indica que há mais resoluções acima ou abaixo (a roda do mouse rola a lista)
                    option_button.more_above = (i == dropdown_scroll && dropdown_scroll > 0);
                    option_button.more_below = (i == last_visible - 1 && last_visible < array_length(options));
                    array_push(list, option_button);
                }
            }
        }

        // Aba de som: o volume é uma barra desenhada e tratada à parte (ver Step e Draw)
        if (settings_tab=="audio") {
            var _sound_button=make_button("toggle_fx_audio",global.settings.audio.industrial?"Ligados":"Desligados",row_x,row_y+row_step*2,row_w,true,"Sons de ações");
            _sound_button.h=row_h;
            array_push(list,_sound_button);
        }

        array_push(list, make_button("back", "Voltar", left, 640, button_w, true, ""));
    }

    return list;
};

/// Executa a ação de um botão
run_action = function(_id) {
    var video = global.settings.video;
    // Botões de tecla: "bind_<ação>" espera a próxima tecla apertada
    if (string_pos("bind_", _id) == 1) {
        waiting_key = string_delete(_id, 1, 5);
        return;
    }

    // Itens da lista de resoluções: "res_option_<largura>x<altura>" (0x0 = automática)
    if (string_pos("res_option_", _id) == 1) {
        var size_text = string_delete(_id, 1, 11);
        var separator = string_pos("x", size_text);
        var chosen_width = real(string_copy(size_text, 1, separator - 1));
        var chosen_height = real(string_delete(size_text, 1, separator));
        dropdown_open = false;

        // Só aplica (e oferece voltar ao padrão) se a resolução mudou
        if (chosen_width != video.window_width || chosen_height != video.window_height) {
            video.window_width = chosen_width;
            video.window_height = chosen_height;
            settings_apply_video();
            settings_save();
            revert_timer = revert_duration;
        }
        return;
    }

    // Os botões de slot têm IDs dinâmicos; só este fluxo altera a seleção.
    if (screen == "save_slots" && string_pos("slot_", _id) == 1) {
        var picked = real(string_delete(_id,1,5));
        if (picked < 1 || picked > SAVE_SLOT_COUNT) return;
        var info = save_slot_summary(picked);
        if (info.status == "saved") {
            if (!save_select_slot(picked)) return;
            global.continue_game = true;
            room_goto(Room1);
        } else if (info.status == "empty") {
            prepare_new_game(picked);
        } else {
            refresh_save_slots();
            slot_notice = "Não foi possível ler este mundo.";
        }
        return;
    }
    if (screen == "save_slots" && string_pos("delete_slot_", _id) == 1) {
        delete_save_slot = real(string_delete(_id,1,12));
        if (delete_save_slot >= 1 && delete_save_slot <= SAVE_SLOT_COUNT) screen = "delete_save";
        return;
    }

    switch (_id) {
        case "economy_classic": selected_economy = "classic"; break;
        case "economy_industry": selected_economy = "industry"; break;
        case "economy_free": selected_economy = "free"; break;
        case "scenario_standard": selected_scenario = "standard"; break;
        case "scenario_forest": if (profile_island_unlocked("forest")) selected_scenario="forest"; break;
        case "scenario_stone": if (profile_island_unlocked("stone")) selected_scenario="stone"; break;
        case "scenario_fertile": if (profile_island_unlocked("fertile")) selected_scenario="fertile"; break;
        case "scenario_highlands": if (profile_island_unlocked("highlands")) selected_scenario="highlands"; break;
        case "resume":
            // Volta ao jogo e fecha este menu de pausa
            with (obj_game) {
                resume_game();
            }
            instance_destroy();
            break;

        case "play":
            slot_notice="";
            screen = "play_menu";
            break;
        case "worlds_open":
            slot_notice="";
            open_save_slots();
            break;
        case "online_create_open":
            screen = "online_create";
            break;
        case "online_join_open":
            online_notice = "";
            online_field = "code";
            keyboard_string = online_code;
            screen = "online_join";
            break;
        case "online_players":
            online_players = online_players >= 4 ? 2 : online_players + 1;
            break;
        case "online_continue":
            online_continue = !online_continue;
            break;
        case "online_save":
            online_save = online_save >= 4 ? 1 : online_save + 1;
            break;
        case "online_slot":
            online_slot = online_slot >= 3 ? 1 : online_slot + 1;
            break;
        case "field_code":
        case "field_host":
        case "field_key":
            online_field = string_delete(_id, 1, 6);
            keyboard_string = variable_instance_get(id, "online_" + online_field);
            break;
        case "online_create_start":
            global.lab_server_host = "";
            global.lab_server_key = "";
            global.lab_players = online_players;
            global.lab_save_slot = online_save;
            global.lab_continue = online_continue;
            global.lab_slot = 1;
            start_online("", true);
            break;
        case "online_join_start":
            // Sem endereço, entra no servidor local; com endereço, a chave de 32 hexadecimais é obrigatória
            var _host_ok = online_host == "" && online_key == "";
            if (online_host != "" && string_length(online_key) == 32) {
                _host_ok = string_length(online_host) >= 4;
                for (var _char = 1; _char <= string_length(online_host) && _host_ok; _char++) {
                    _host_ok = string_pos(string_char_at(online_host, _char), "abcdefghijklmnopqrstuvwxyz0123456789.-") > 0;
                }
            }
            if (!_host_ok) {
                online_notice = "Endereço ou chave inválidos (a chave tem 32 caracteres 0-9 e a-f).";
                break;
            }
            global.lab_server_host = online_host;
            global.lab_server_key = online_key;
            global.lab_players = 2;
            global.lab_save_slot = 1;
            global.lab_continue = false;
            global.lab_slot = online_slot;
            start_online(online_code, false);
            break;
        case "delete_confirm":
            if (delete_save_slot >= 1 && delete_save_slot <= SAVE_SLOT_COUNT) {
                if (save_delete(delete_save_slot)) slot_notice = "";
                else slot_notice = "Não foi possível excluir este mundo.";
            }
            delete_save_slot = -1;
            open_save_slots();
            break;

        case "delete_cancel":
            delete_save_slot = -1;
            open_save_slots();
            break;

        case "quit":
            screen = "quit";
            break;

        case "quit_yes":
            if (in_game) {
                // Na partida: volta ao menu inicial (o jogo já foi salvo ao pausar)
                with (obj_game) {
                    go_to_menu();
                }
            } else {
                game_end();
            }
            break;

        case "quit_no":
            screen = "main";
            break;

        case "new_game":
            // Atalho do fim de jogo: o slot derrotado já foi apagado.
            if (game_over) prepare_new_game(save_active_slot());
            else open_save_slots();
            break;

        case "achievements":
            profile_init();
            achievement_page=0;
            screen = "achievements";
            break;

        case "statistics":
            profile_init();
            screen="statistics";
            break;
        case "achievement_prev": achievement_page=max(0,achievement_page-1); break;
        case "achievement_next": achievement_page=min(ceil(array_length(profile_catalog())/10)-1,achievement_page+1); break;
        case "settings":
            data_notice = "";
            screen = "settings";
            settings_tab = "controls";
            waiting_key = "";
            dropdown_open = false;
            break;

        case "delete_all_data":
            if (!in_game) screen = "delete_all_data";
            break;
        case "delete_all_cancel":
            screen = "settings";
            settings_tab = "data";
            break;
        case "delete_all_confirm":
            if (screen != "delete_all_data" || in_game) break;
            if (save_delete_all()) {
                data_notice = "Todos os mundos, conquistas e recordes foram apagados.";
                selected_scenario = "standard";
                selected_economy = "classic";
                selected_save_slot = 1;
            } else data_notice = "Não foi possível apagar tudo. Alguns dados podem já ter sido excluídos.";
            refresh_save_slots();
            screen = "settings";
            settings_tab = "data";
            break;
        case "back":
            if (screen == "delete_all_data") {
                screen = "settings";
                settings_tab = "data";
                break;
            }
            if (screen == "settings") {
                settings_save();
            }
            waiting_key = "";
            dropdown_open = false;
            revert_timer = 0;
            if (screen == "online_create" || screen == "online_join") screen = "play_menu";
            else if (screen == "save_slots" && !in_game) screen = "play_menu";
            else if (screen == "new_game" && !game_over) open_save_slots();
            else if (screen == "delete_save") {
                delete_save_slot = -1;
                open_save_slots();
            } else screen = start_screen;
            break;

        case "game_over_menu":
            with (obj_game) {
                go_to_menu();
            }
            break;

        case "start":
            // Nunca sobrescreve um mundo existente, inclusive um arquivo inválido.
            if (save_slot_summary(selected_save_slot).status != "empty") {
                if (game_over) {
                    screen = "game_over";
                } else {
                    slot_notice = "Este slot não está mais vazio. Selecione outro.";
                    open_save_slots();
                }
                break;
            }
            if (!save_select_slot(selected_save_slot)) break;
            // Sem seed digitada, sorteia uma
            if (seed_input == "") {
                randomize();
                global.world_seed = irandom_range(1, 999999999);
            } else {
                global.world_seed = real(seed_input);
            }
            if (!array_contains(["standard","forest","stone","fertile","highlands"],selected_scenario) || !profile_island_unlocked(selected_scenario)) selected_scenario="standard";
            global.start_scenario = selected_scenario;
            global.start_economy = selected_economy;
            global.continue_game = false;
            if (game_over) instance_activate_all();
            room_goto(Room1);
            break;

        case "tab_controls":
            settings_tab = "controls";
            waiting_key = "";
            break;
        case "tab_video":
            settings_tab = "video";
            waiting_key = "";
            dropdown_open = false;
            break;
        case "tab_audio":
            settings_tab = "audio";
            waiting_key = "";
            dropdown_open = false;
            break;

        case "tab_data":
            settings_tab = "data";
            waiting_key = "";
            dropdown_open = false;
            break;

        case "reset_controls":
            settings_reset_controls();
            waiting_key = "";
            settings_save();
            break;

        case "toggle_fullscreen":
            video.fullscreen = !video.fullscreen;
            dropdown_open = false;
            settings_apply_video();
            settings_save();
            break;

        case "res_toggle":
            // Abre ou fecha a lista de resoluções (aberta já rolada até a resolução atual)
            dropdown_open = !dropdown_open;
            if (dropdown_open) {
                var options = get_resolution_options();
                var current_index = 0;
                for (var i = 0; i < array_length(options); i++) {
                    if (options[i].w == video.window_width && options[i].h == video.window_height) {
                        current_index = i;
                    }
                }
                dropdown_scroll = clamp(current_index - 3, 0, max(0, array_length(options) - dropdown_visible));
            }
            break;

        case "revert_resolution":
            // Volta à resolução padrão (automática)
            video.window_width = 0;
            video.window_height = 0;
            settings_apply_video();
            settings_save();
            revert_timer = 0;
            break;

        case "toggle_effects":
            global.settings.video.effects=!global.settings.video.effects;
            settings_save();
            break;
        case "toggle_fx_audio":
            global.settings.audio.industrial=!global.settings.audio.industrial;
            settings_save();
            break;
        case "toggle_vsync":
            video.vsync = !video.vsync;
            settings_apply_video();
            settings_save();
            break;
    }
};

// Abre a sala cooperativa escolhida nas telas de jogo online (anfitrião cria; convidado entra pelo código)
start_online = function(_code, _host) {
    lab_movement = new LabMovement(_code, true);
    global.lab_launch_consumed = true;
    persistent = lab_movement.use_world;
    scr_lab_layout_window(lab_movement.is_host);
    global.view_w = BASE_WIDTH;
    global.view_h = BASE_HEIGHT;
    settings_sync_render();
};

// Arena local de movimento para o desenvolvimento do cooperativo.
lab_movement = undefined;
if (A0_MOVEMENT_LAB && !in_game && !game_over && os_type == os_windows && !variable_global_exists("lab_launch_consumed")) {
    // Endereço do túnel e chave do anfitrião, usados pelo amigo que entra de outro computador
    global.lab_server_host = "";
    global.lab_server_key = "";
    var _server_host = "";
    var _server_key = "";
    for (var _arg = 1; _arg <= parameter_count(); _arg++) {
        var _option = parameter_string(_arg);
        if (string_pos("--a0-server=", _option) == 1) _server_host = string_lower(string_delete(_option, 1, 12));
        if (string_pos("--a0-key=", _option) == 1) _server_key = string_lower(string_delete(_option, 1, 9));
    }
    // O endereço só aceita letras, números, ponto e hífen; a chave tem 32 caracteres hexadecimais
    var _server_valid = string_length(_server_host) >= 4 && string_length(_server_key) == 32;
    for (var _char = 1; _char <= string_length(_server_host) && _server_valid; _char++) {
        _server_valid = string_pos(string_char_at(_server_host, _char), "abcdefghijklmnopqrstuvwxyz0123456789.-") > 0;
    }
    for (var _char = 1; _char <= string_length(_server_key) && _server_valid; _char++) {
        _server_valid = string_pos(string_char_at(_server_key, _char), "0123456789abcdef") > 0;
    }
    if (_server_valid) {
        global.lab_server_host = _server_host;
        global.lab_server_key = _server_key;
    }
    // Quantidade de jogadores da sala (2 a 4) e posição da janela do convidado (1 a 3)
    global.lab_players = 2;
    global.lab_slot = 1;
    // Mundo cooperativo salvo: espaço (1 a 4) e pedido de continuar (só o anfitrião)
    global.lab_save_slot = 1;
    global.lab_continue = false;
    for (var _arg = 1; _arg <= parameter_count(); _arg++) {
        var _option = parameter_string(_arg);
        if (string_pos("--a0-players=", _option) == 1) global.lab_players = clamp(real(string_digits(string_delete(_option, 1, 13)) + "0") div 10, 2, 4);
        if (string_pos("--a0-save=", _option) == 1) global.lab_save_slot = clamp(real(string_digits(string_delete(_option, 1, 10)) + "0") div 10, 1, 4);
        if (_option == "--a0-world-continue") global.lab_continue = true;
        if (string_pos("--a0-slot=", _option) == 1) global.lab_slot = clamp(real(string_digits(string_delete(_option, 1, 10)) + "0") div 10, 1, 3);
    }

    for (var _arg = 1; _arg <= parameter_count(); _arg++) {
        var _option = parameter_string(_arg);
        if (_option == "--a0-movement-host" || _option == "--a0-world-host" || _option == "--a0-world-continue") {
            lab_movement = new LabMovement("", _option != "--a0-movement-host");
            break;
        }
        var _world = string_pos("--a0-world-join=", _option) == 1;
        var _join_prefix = _world ? "--a0-world-join=" : "--a0-movement-join=";
        if (string_pos(_join_prefix, _option) == 1 && string_length(_option) > string_length(_join_prefix)) {
            var _code = string_delete(_option, 1, string_length(_join_prefix));
            lab_movement = new LabMovement(_code, _world);
            break;
        }
    }
}

if (is_struct(lab_movement)) {
    global.lab_launch_consumed = true;
    persistent = lab_movement.use_world;
    // O laboratório abre os dois clientes em janelas, sem gravar preferências.
    scr_lab_layout_window(lab_movement.is_host);
    global.view_w = BASE_WIDTH;
    global.view_h = BASE_HEIGHT;
    settings_sync_render();
}
