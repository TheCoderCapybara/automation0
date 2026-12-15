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
settings_init(true);
profile_init();
achievement_page=0;
selected_scenario = "standard";
selected_economy = "classic";
selected_mods = [];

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
    selected_mods = [];
    seed_input = "";
    keyboard_string = "";
    slot_notice = "";
    screen = "new_game";
};
if (slot_notice != "" && !in_game) open_save_slots();


// --- Tela de novo jogo: seed digitada ---
seed_input = "";
seed_max_digits = 9;

// --- Navegação por teclado: o foco anda entre os botões com as setas; Enter ou Espaço confirmam ---
kb_focus_id = "";          // Botão com o foco do teclado ("" = o mouse manda)
last_nav_screen = "";      // Tela da última navegação (o foco volta ao começo ao trocar de tela)
last_mouse_x = -1;
last_mouse_y = -1;
copy_notice_until = 0;     // Até quando o botão da pausa mostra "Convite copiado!"
if (!variable_global_exists("lab_pause_closed")) global.lab_pause_closed = -1000;

// --- Jogo online (telas "play_menu", "online_create", "online_join" e "online_wait") ---
online_players = 2;        // Jogadores da sala que será criada (2 a 4)
online_save = 1;           // Espaço do mundo cooperativo (1 a 4)
online_continue = false;   // true = continuar o mundo cooperativo salvo no espaço
online_invite = "";        // Convite digitado ou colado por quem entra (código, ou código@endereço@chave)
online_notice = "";        // Aviso de erro nas telas online
online_wait_since = 0;     // Momento em que o servidor automático foi pedido
online_wait_limit = 40000; // Tempo máximo de espera pelo servidor automático, em milissegundos
online_invite_max = 120;
online_name = global.settings.online_name;  // Nome mostrado aos amigos (editado nas telas de criar e entrar)
online_name_max = 16;
text_focus = "invite";     // Campo que recebe o teclado nas telas online: "invite" ou "name"
lobby_leave_ask = false;   // Pergunta de saída da sala de espera aberta
lobby_copy_until = 0;      // Até quando o botão da sala de espera mostra "Convite copiado!"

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
        // Pausa, de cima para baixo: voltar ao jogo, (convite, só o anfitrião online), configurações, sair
        // No mundo online é o mesmo menu do jogo solo, com a saída chamada "Sair da sala"
        var _session = scr_lab_session();
        var _online = is_struct(_session) && scr_lab_world_active();
        var _pause_y = first_button_y - step + (_online ? 28 : 0);
        array_push(list, make_button("resume", "Voltar ao jogo", left, _pause_y, button_w, true, ""));
        if (_online && _session.is_host) {
            array_push(list, make_button("copy_invite", current_time < copy_notice_until ? "Convite copiado!" : "Copiar convite", left, _pause_y + step, button_w, true, ""));
            _pause_y += step;
        }
        array_push(list, make_button("settings", "Configurações", left, _pause_y + step, button_w, true, ""));
        array_push(list, make_button("quit", _online ? "Sair da sala" : "Sair para o menu", left, _pause_y + step * 2, button_w, true, ""));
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

    // Tela do botão Jogar: três cartões, com entrar e criar jogo online acima dos mundos
    if (screen == "play_menu") {
        var _card_w = 560;
        var _card_x = cx - _card_w / 2;
        var _names = ["online_join_open", "online_create_open", "worlds_open"];
        var _titles = ["Entrar em jogo online", "Criar jogo online", "Mundos"];
        var _subs = ["Cole o convite que um amigo enviou", "Você é o anfitrião: o servidor abre sozinho", "Jogue sozinho em um dos seus mundos salvos"];
        var _icons = ["join", "create", "worlds"];
        for (var _c = 0; _c < 3; _c++) {
            var _card = make_button(_names[_c], _titles[_c], _card_x, 190 + _c * 120, _card_w, true, "");
            _card.h = 100;
            _card.sub = _subs[_c];
            _card.icon = _icons[_c];
            array_push(list, _card);
        }
        array_push(list, make_button("back", "Voltar", left, 580, button_w, true, ""));
    }

    // Criar jogo online: três escolhas curtas e um botão grande
    if (screen == "online_create") {
        var _row_w = 300;
        var _row_x = cx + 20;
        var _name_card = make_button("field_name", "", cx - 280, 205, 560, true, "");
        _name_card.field = true;
        _name_card.field_kind = "name";
        array_push(list, _name_card);
        var _rows = [
            make_button("online_players", string(online_players) + " jogadores", _row_x, 285, _row_w, true, "Jogadores"),
            make_button("online_continue", online_continue ? "Continuar salvo" : "Mundo novo", _row_x, 349, _row_w, true, "Mundo"),
            make_button("online_save", "Espaço " + string(online_save), _row_x, 413, _row_w, true, "Onde salvar")
        ];
        for (var _r = 0; _r < array_length(_rows); _r++) {
            _rows[_r].h = 52;
            array_push(list, _rows[_r]);
        }
        array_push(list, make_button("online_create_start", "Criar sala", left, 490, button_w, true, ""));
        array_push(list, make_button("back", "Voltar", left, 574, button_w, true, ""));
    }

    // Entrar em jogo online: um só campo para o convite
    if (screen == "online_join") {
        var _invite_card = make_button("field_invite", "", cx - 280, 215, 560, true, "");
        _invite_card.field = true;
        _invite_card.field_kind = "invite";
        array_push(list, _invite_card);
        var _join_name_card = make_button("field_name", "", cx - 280, 299, 560, true, "");
        _join_name_card.field = true;
        _join_name_card.field_kind = "name";
        array_push(list, _join_name_card);
        array_push(list, make_button("online_join_start", "Entrar", left, 410, button_w, string_length(online_invite) >= 5, ""));
        array_push(list, make_button("back", "Voltar", left, 494, button_w, true, ""));
    }

    // Sala de espera: jogadores à esquerda, regras da partida à direita e a ação principal embaixo
    if (screen == "online_lobby" && is_struct(lab_movement)) {
        var _room = lab_movement;
        if (_room.failed || !_room.connected) {
            // Conectando, reconectando ou com falha: só dá para voltar
            array_push(list, make_button("lobby_leave", _room.failed ? "Voltar" : "Cancelar", left, 560, button_w, true, ""));
        } else if (lobby_leave_ask) {
            var _half = (button_w - button_gap) / 2;
            array_push(list, make_button("lobby_leave_yes", "Sair", left, 420, _half, true, ""));
            array_push(list, make_button("lobby_leave_no", "Ficar", left + _half + button_gap, 420, _half, true, ""));
        } else {
            var _editable = _room.lobby_editable();
            // Regras: só o anfitrião de um mundo novo tem botões; os demais veem os valores desenhados
            if (_editable) {
                var _arrows = [["lobby_scenario_prev", "<", 660, 222], ["lobby_scenario_next", ">", 1162, 222],
                    ["lobby_economy_prev", "<", 660, 282], ["lobby_economy_next", ">", 1162, 282]];
                for (var _a = 0; _a < array_length(_arrows); _a++) {
                    var _arrow = make_button(_arrows[_a][0], _arrows[_a][1], _arrows[_a][2], _arrows[_a][3], 48, true, "");
                    _arrow.h = 52;
                    array_push(list, _arrow);
                }
                var _roll = make_button("lobby_seed", "Sortear", 1070, 342, 140, true, "");
                _roll.h = 52;
                array_push(list, _roll);
                // Modificadores do mundo: botões de ligar e desligar, em duas colunas
                var _mods = world_mod_catalog();
                for (var _m = 0; _m < array_length(_mods); _m++) {
                    var _chip = make_button("lobby_mod_" + _mods[_m].key, _mods[_m].name, 660 + (_m mod 2) * 281, 424 + (_m div 2) * 42, 269, true, "");
                    _chip.h = 36;
                    _chip.selected = array_contains(_room.lobby_rules.mods, _mods[_m].key);
                    _chip.mod_index = _m;
                    array_push(list, _chip);
                }
            }
            if (_room.is_host) {
                var _copy = make_button("lobby_copy", current_time < lobby_copy_until ? "Copiado!" : "Copiar convite", 456, 548, 150, true, "");
                _copy.h = 40;
                array_push(list, _copy);
                var _counts = _room.lobby_counts();
                var _start_label = _counts.guests == 0 ? "Começar sem esperar" : (_counts.ready >= _counts.guests ? "Começar partida" : "Começar mesmo assim");
                if (_room.lobby_start) _start_label = "Abrindo o mundo...";
                array_push(list, make_button("lobby_start", _start_label, cx - 190, 626, 380, !_room.lobby_start, ""));
            } else {
                array_push(list, make_button("lobby_ready", _room.lobby_my_ready ? "Cancelar pronto" : "Estou pronto", cx - 190, 626, 380, true, ""));
            }
            array_push(list, make_button("lobby_leave", "Sair da sala", 60, 626, 240, true, ""));
        }
    }

    // Esperando o servidor automático abrir
    if (screen == "online_wait") {
        var _wait_state = scr_online_launcher_state();
        var _server_up = is_struct(_wait_state) && variable_struct_exists(_wait_state, "key") && _wait_state.key != "";
        array_push(list, make_button("online_skip_tunnel", "Jogar sem túnel (só neste computador)", cx - 280, 400, 560, _server_up, ""));
        array_push(list, make_button("online_wait_cancel", "Cancelar", left, 400 + step, button_w, true, ""));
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
        if (scr_lab_world_active()) {
            // Online: o mundo é do grupo, então só dá para sair da sala
            array_push(list, make_button("game_over_menu", "Sair da sala", left, 370, button_w, true, ""));
        } else {
            array_push(list, make_button("new_game", "Novo mundo", left, 370, button_w, true, ""));
            array_push(list, make_button("game_over_menu", "Menu inicial", left, 370 + step, button_w, true, ""));
        }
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
            var _label=_labels[_si];
            if (!_allowed) _label+=" ("+string(_unlocked)+"/"+string(_need)+")";
            var _button=make_button("scenario_"+_scenarios[_si],_label,50,350+_si*65,245,_allowed,"");
            _button.h=52;
            _button.selected = selected_scenario == _scenarios[_si];
            array_push(list,_button);
        }
        var _economies = ["free", "classic", "industry"];
        var _economy_labels = ["Leve", "Clássico", "Industrial"];
        for (var _ei = 0; _ei < 3; _ei++) {
            var _economy_button = make_button("economy_" + _economies[_ei], _economy_labels[_ei], 985, 370 + _ei * 84, 245, true, "");
            _economy_button.selected = selected_economy == _economies[_ei];
            array_push(list, _economy_button);
        }
        // Modificadores opcionais do mundo: seis botões de ligar e desligar, em duas fileiras
        var _new_mods = world_mod_catalog();
        for (var _nm = 0; _nm < array_length(_new_mods); _nm++) {
            var _mod_chip = make_button("mod_" + _new_mods[_nm].key, _new_mods[_nm].name, 338 + (_nm mod 3) * 204, 592 + (_nm div 3) * 44, 196, true, "");
            _mod_chip.h = 36;
            _mod_chip.selected = array_contains(selected_mods, _new_mods[_nm].key);
            array_push(list, _mod_chip);
        }
        array_push(list, make_button("start", "Começar mundo", left, 400, button_w, true, ""));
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

/// Cabeçalho das telas: título grande com o divisor em losango e uma linha de ajuda embaixo
draw_header = function(_text, _help) {
    var _cx = gui_w / 2;
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(make_color_rgb(207, 215, 222));
    draw_text_transformed(_cx, 76, _text, 2.6, 2.6, 0);
    draw_set_color(make_color_rgb(119, 142, 156));
    draw_line(_cx-260,110,_cx-25,110);
    draw_line(_cx+25,110,_cx+260,110);
    draw_line(_cx,103,_cx+7,110);
    draw_line(_cx+7,110,_cx,117);
    draw_line(_cx,117,_cx-7,110);
    draw_line(_cx-7,110,_cx,103);
    if (_help != "") {
        draw_set_color(make_color_rgb(165, 190, 203));
        draw_text_transformed(_cx, 150, _help, 1.1, 1.1, 0);
    }
    draw_set_color(c_white);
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

    // Modificadores do novo mundo solo: "mod_<chave>"
    if (screen == "new_game" && string_pos("mod_", _id) == 1) {
        var _mod_key = string_delete(_id, 1, 4);
        var _mod_known = world_mod_catalog();
        for (var _mk = 0; _mk < array_length(_mod_known); _mk++) {
            if (_mod_known[_mk].key != _mod_key) continue;
            var _mod_at = array_get_index(selected_mods, _mod_key);
            if (_mod_at >= 0) array_delete(selected_mods, _mod_at, 1);
            else array_push(selected_mods, _mod_key);
        }
        return;
    }
    // Modificadores da sala de espera: "lobby_mod_<chave>"
    if (string_pos("lobby_mod_", _id) == 1) {
        if (is_struct(lab_movement)) lab_movement.lobby_toggle_mod(string_delete(_id, 1, 10));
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
            global.lab_pause_closed = current_time;
            with (obj_game) {
                resume_game();
            }
            instance_destroy();
            break;

        case "copy_invite":
            var _copy_session = scr_lab_session();
            if (is_struct(_copy_session)) {
                clipboard_set_text(scr_online_invite(_copy_session.room_code));
                copy_notice_until = current_time + 3000;
            }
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
            online_notice = "";
            text_focus = "name";
            keyboard_string = online_name;
            screen = "online_create";
            break;
        case "online_join_open":
            online_notice = "";
            text_focus = "invite";
            keyboard_string = online_invite;
            screen = "online_join";
            break;
        case "field_invite":
            text_focus = "invite";
            keyboard_string = online_invite;
            break;
        case "field_name":
            text_focus = "name";
            keyboard_string = online_name;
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
        case "online_create_start":
            // Prepara o servidor automático; sem a pasta online ao lado do jogo, tenta o servidor aberto à mão
            online_notice = "";
            global.lab_server_host = "";
            global.lab_server_key = "";
            global.lab_invite_host = "";
            global.lab_invite_key = "";
            online_save_name();
            global.lab_players = online_players;
            global.lab_save_slot = online_save;
            global.lab_continue = online_continue;
            if (!scr_online_has_launcher()) {
                start_online("", true);
            } else {
                var _problem = scr_online_start_launcher();
                if (_problem != "") {
                    online_notice = _problem;
                } else {
                    online_wait_since = current_time;
                    screen = "online_wait";
                }
            }
            break;
        case "online_skip_tunnel":
            online_finish_wait(true);
            break;
        case "online_wait_cancel":
            global.online_launcher_on = false;
            online_notice = "";
            screen = "online_create";
            break;
        case "lobby_start":
            if (is_struct(lab_movement)) lab_movement.lobby_request_start();
            break;
        case "lobby_ready":
            if (is_struct(lab_movement)) lab_movement.lobby_toggle_ready();
            break;
        case "lobby_copy":
            if (is_struct(lab_movement)) {
                clipboard_set_text(scr_online_invite(lab_movement.room_code));
                lobby_copy_until = current_time + 3000;
            }
            break;
        case "lobby_scenario_prev": if (is_struct(lab_movement)) lab_movement.lobby_change_scenario(-1); break;
        case "lobby_scenario_next": if (is_struct(lab_movement)) lab_movement.lobby_change_scenario(1); break;
        case "lobby_economy_prev": if (is_struct(lab_movement)) lab_movement.lobby_change_economy(-1); break;
        case "lobby_economy_next": if (is_struct(lab_movement)) lab_movement.lobby_change_economy(1); break;
        case "lobby_seed": if (is_struct(lab_movement)) lab_movement.lobby_roll_seed(); break;
        case "lobby_leave":
            // Anfitrião com gente na sala confirma antes: sair encerra a sala para todos
            if (is_struct(lab_movement) && lab_movement.lobby_visible() && lab_movement.is_host && lab_movement.lobby_counts().guests > 0) lobby_leave_ask = true;
            else if (is_struct(lab_movement)) lab_movement.leave_requested = true;
            break;
        case "lobby_leave_yes":
            if (is_struct(lab_movement)) lab_movement.leave_requested = true;
            lobby_leave_ask = false;
            break;
        case "lobby_leave_no":
            lobby_leave_ask = false;
            break;
        case "online_join_start":
            var _invite = scr_online_parse_invite(online_invite);
            if (!_invite.ok) {
                online_notice = _invite.error;
                break;
            }
            online_save_name();
            global.lab_server_host = _invite.host;
            global.lab_server_key = _invite.key;
            global.lab_players = 2;
            global.lab_save_slot = 1;
            global.lab_continue = false;
            start_online(_invite.code, false);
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
                var _leave_session = scr_lab_session();
                if (is_struct(_leave_session) && scr_lab_world_active()) {
                    // No mundo online: o menu persistente guarda o mundo (anfitrião) e sai da sala
                    _leave_session.leave_requested = true;
                    global.lab_pause_closed = current_time;
                    instance_destroy();
                } else {
                    // Na partida: volta ao menu inicial (o jogo já foi salvo ao pausar)
                    with (obj_game) {
                        go_to_menu();
                    }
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
            if (screen == "online_wait") run_action("online_wait_cancel");
            else if (screen == "online_create" || screen == "online_join" || screen == "play_menu") screen = screen == "play_menu" ? start_screen : "play_menu";
            else if (screen == "save_slots" && !in_game) screen = "play_menu";
            else if (screen == "new_game" && !game_over) open_save_slots();
            else if (screen == "delete_save") {
                delete_save_slot = -1;
                open_save_slots();
            } else screen = start_screen;
            break;

        case "game_over_menu":
            var _over_session = scr_lab_session();
            if (is_struct(_over_session) && scr_lab_world_active()) {
                // Online: sai da sala pelo mesmo caminho do menu de pausa
                _over_session.leave_requested = true;
                global.lab_pause_closed = current_time;
                instance_activate_all();
                instance_destroy();
            } else {
                with (obj_game) {
                    go_to_menu();
                }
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
            global.start_mods = selected_mods;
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

// Guarda o nome digitado nas configurações (vazio = nome padrão do papel)
online_save_name = function() {
    online_name = scr_online_clean_name(online_name);
    global.settings.online_name = online_name;
    settings_save();
};

// Abre a sala cooperativa escolhida nas telas de jogo online (anfitrião cria; convidado entra pelo código)
start_online = function(_code, _host) {
    lab_movement = new LabMovement(_code, true);
    global.lab_ref = lab_movement;
    persistent = lab_movement.use_world;
    settings_sync_render();
};

// Servidor automático pronto (ou o jogador pulou o túnel): guarda o endereço do convite e abre a sala
online_finish_wait = function(_skip_tunnel) {
    var _state = scr_online_launcher_state();
    if (!is_struct(_state)) return;
    var _has_tunnel = !_skip_tunnel && variable_struct_exists(_state, "tunnel") && _state.tunnel != "" && _state.key != "";
    global.lab_invite_host = _has_tunnel ? _state.tunnel : "";
    global.lab_invite_key = _has_tunnel ? _state.key : "";
    start_online("", true);
};

// Sala online em andamento (indefinida enquanto o menu está no modo normal)
lab_movement = undefined;
