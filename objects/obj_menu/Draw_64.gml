if (is_struct(lab_movement) && !(lab_movement.lobby && lab_movement.use_world)) {
    lab_movement.draw_status();
    exit;
}

var cx = gui_w / 2;

draw_set_halign(fa_center);
draw_set_valign(fa_middle);

// Na pausa, escurece o fundo inteiro
if (in_game) {
    draw_set_color(c_black);
    draw_set_alpha(0.7);
    draw_rectangle(0, 0, display_get_gui_width(), display_get_gui_height(), false);
    draw_set_alpha(1);
}

// A área 1280x720 do menu fica centralizada na interface (qualquer proporção de tela)
var ui_x = (display_get_gui_width() - gui_w) / 2;
var ui_y = (display_get_gui_height() - gui_h) / 2;
matrix_set(matrix_world, matrix_build(ui_x, ui_y, 0, 0, 0, 0, 1, 1, 1));

// Configurações, conquistas e estatísticas usam o mesmo fundo escuro das demais telas
if (screen == "settings" || screen == "achievements" || screen == "statistics") {
    draw_set_color(make_color_rgb(13, 21, 31));
    draw_rectangle(0, 0, gui_w, gui_h, false);
    draw_set_color(c_white);
}

// Título do jogo (fica escondido nas configurações)
draw_set_color(game_over ? c_red : c_white);
if (screen != "settings" && screen != "achievements" && screen != "statistics" && screen != "save_slots" && screen != "new_game" && screen != "online_join" && screen != "online_create" && screen != "online_wait" && screen != "online_lobby" && screen != "play_menu" && screen != "delete_save" && screen != "delete_all_data") {
    var title_scale = min(5, (gui_w-100)/max(1,string_width(title_text)));
    draw_text_transformed(cx, title_y, title_text, title_scale, title_scale, 0);
}
draw_set_color(c_white);

// Novo mundo: fundo e cabeçalho no mesmo estilo do seletor de mundos
if (screen == "new_game") {
    draw_set_color(make_color_rgb(13, 21, 31));
    draw_rectangle(0, 0, gui_w, gui_h, false);
    draw_header("Novo mundo", "Mundo " + string(selected_save_slot) + ": escolha o tipo de ilha e a economia");
}

// Menu principal e pausa: painel translúcido atrás dos botões, para o texto ler bem sobre qualquer fundo
if (screen == "main" || screen == "quit") {
    draw_set_alpha(0.55);
    draw_set_color(make_color_rgb(8, 13, 20));
    draw_rectangle(cx - 240, title_y - 70, cx + 240, 660, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(102, 125, 141));
    draw_rectangle(cx - 240, title_y - 70, cx + 240, 660, true);
    draw_set_color(c_white);
}

// Pausa no mundo online: lembra que o jogo segue para os outros jogadores
if (screen == "main" && in_game && is_struct(scr_lab_session()) && scr_lab_world_active()) {
    draw_set_color(make_color_rgb(165, 190, 203));
    draw_text_transformed(cx, 230, "O jogo continua para os outros jogadores", 1, 1, 0);
    draw_set_color(c_white);
}

// Tela de fim de jogo: o que aconteceu (dados guardados pelo obj_game)
if (screen == "game_over") {
    draw_text_transformed(cx, 225, "Sem dinheiro para o imposto do dia " + string(obj_game.day), 1.5, 1.5, 0);
    draw_text_transformed(cx, 255, "Imposto: " + string(obj_game.failed_tax) + "   Moedas: " + string(obj_game.money), 1.5, 1.5, 0);
    draw_text_transformed(cx, 285, "Dias sobrevividos: " + string(obj_game.days_survived), 1.5, 1.5, 0);
    // Seed do mundo que acabou, para o jogador poder repeti-la depois
    draw_text_transformed(cx, 315, "Seed deste mundo: " + string(global.world_seed), 1.5, 1.5, 0);
}

// Seletor de mundos: quatro linhas, com molduras discretas e fundo apenas nos saves ocupados.
if (screen == "save_slots" || screen == "delete_save") {
    draw_set_color(make_color_rgb(13, 21, 31));
    draw_rectangle(0, 0, gui_w, gui_h, false);
    draw_set_color(make_color_rgb(207, 215, 222));
    draw_text_transformed(cx, 76, screen == "save_slots" ? "Selecionar mundo" : "Excluir mundo", 2.6, 2.6, 0);
    draw_set_color(make_color_rgb(119, 142, 156));
    draw_line(cx-260,110,cx-25,110);
    draw_line(cx+25,110,cx+260,110);
    draw_line(cx,103,cx+7,110);
    draw_line(cx+7,110,cx,117);
    draw_line(cx,117,cx-7,110);
    draw_line(cx-7,110,cx,103);
    if (screen == "save_slots") {
        if (slot_notice != "") {
            draw_set_color(c_yellow);
            draw_text_transformed(cx, 124, slot_notice, 0.8, 0.8, 0);
        }
    } else {
        draw_set_color(c_white);
        draw_text_transformed(cx, 270, "Excluir o mundo " + string(delete_save_slot) + "?", 1.7, 1.7, 0);
        draw_text(cx, 320, "O progresso deste mundo será perdido. As conquistas permanecem.");
        draw_text(cx, 350, "Esta ação não pode ser desfeita.");
    }
    draw_set_color(c_white);
}

// Conquistas de carreira: dados persistentes, separados dos marcos de cada mundo.
if (screen == "statistics") {
    draw_set_halign(fa_center);draw_set_color(c_white);draw_text_transformed(cx,88,"Estatísticas de carreira",2.1,2.1,0);
    draw_text(cx,135,"Dias jogados = ciclos de 120 segundos concluídos");
    var _local=global.automation_profile.statistics;
    var _labels=["Dias jogados","Maior dia alcançado","Maior saldo de moedas"];
    var _keys=["days_played","best_day","max_money"];
    for(var _side=0;_side<2;_side++){
        var _x=180+_side*470;var _data=_side==0?_local:global.automation_profile.coop_statistics;
        draw_set_color(make_color_rgb(38,47,58));draw_rectangle(_x,192,_x+450,550,false);
        draw_set_color(c_white);draw_text_transformed(_x+225,220,_side==0?"Single-player":"Multiplayer",1.5,1.5,0);
        for(var _j=0;_j<3;_j++){
            var _y=290+_j*78;draw_set_color(c_silver);draw_text(_x+225,_y,_labels[_j]);
            draw_set_color(c_white);draw_text_transformed(_x+225,_y+30,is_struct(_data)?string(_data[$ _keys[_j]]):"—",1.45,1.45,0);
        }
    }
    draw_set_color(c_silver);
    var _stats_status = "Multiplayer: recordes das partidas online jogadas neste computador.";
    draw_text_transformed(cx,585,_stats_status,min(1,1100/max(1,string_width(_stats_status))),min(1,1100/max(1,string_width(_stats_status))),0);
} else if (screen == "achievements") {
    var catalog = profile_catalog();
    var unlocked = 0;
    for (var i = 0; i < array_length(catalog); i++) {
        if (profile_has(catalog[i].key)) unlocked += 1;
    }
    draw_text_transformed(cx, 72, "Conquistas", 2.5, 2.5, 0);
    draw_text(cx, 114, string(unlocked) + " / " + string(array_length(catalog)) + " desbloqueadas");
    var _next_island=0;
    var _island_types=["forest","mineral","plants","fauna","highlands"];
    for (var _j=0;_j<array_length(_island_types);_j++) {
        var _need=profile_island_requirement(_island_types[_j]);
        if (_need>unlocked && (_next_island==0 || _need<_next_island)) _next_island=_need;
    }
    draw_text(cx,140,"Recorde clássico: dia "+string(global.automation_profile.best_day)+" | "+(_next_island>0?"Próxima ilha: "+string(unlocked)+"/"+string(_next_island)+" conquistas":"Todos os tipos liberados"));
    draw_set_color(make_color_rgb(42, 52, 62));
    draw_rectangle(180, 162, 1100, 174, false);
    draw_set_color(c_lime);
    draw_rectangle(180, 162, 180 + 920 * unlocked / max(1, array_length(catalog)), 174, false);
    var _first=achievement_page*10;
    for (var i = _first; i < min(_first+10,array_length(catalog)); i++) {
        var goal = catalog[i];
        var done = profile_has(goal.key);
        var _local=i-_first;
        var bx = 180 + (_local mod 2) * 470;
        var by = 190 + (_local div 2) * 83;
        draw_set_color(done ? make_color_rgb(38, 72, 56) : make_color_rgb(38, 47, 58));
        draw_rectangle(bx, by, bx + 450, by + 72, false);
        draw_set_color(done ? c_lime : c_gray);
        draw_rectangle(bx, by, bx + 450, by + 72, true);
        draw_set_halign(fa_left);
        var heading = goal.name;
        var fit = min(1.15, 420 / max(1, string_width(heading)));
        draw_text_transformed(bx + 14, by + 15, heading, fit, fit, 0);
        draw_set_color(c_white);
        // Conquistas secretas só mostram a pista até serem desbloqueadas
        var _hint_text = (goal[$ "secret"] == true && !done) ? goal.clue : goal.hint;
        fit = min(0.85, 420 / max(1, string_width(_hint_text)));
        draw_text_transformed(bx + 14, by + 35, _hint_text, fit, fit, 0);
        draw_set_color(done ? c_lime : c_silver);
        var _cat=goal[$ "category"];
        var _reward=profile_reward_text(goal.key);
        var _status=_reward!=""?(done?"Liberou: ":"Libera: ")+_reward:(done?"DESBLOQUEADA":"BLOQUEADA")+(_cat==undefined?"":" · "+_cat);
        var _fit=min(0.72,420/max(1,string_width(_status)));
        draw_text_transformed(bx+14,by+55,_status,_fit,_fit,0);
    }
    draw_set_halign(fa_center);
    draw_set_color(c_white);
    draw_text(cx,612,"Página "+string(achievement_page+1)+" / "+string(ceil(array_length(catalog)/10)));
}
if (screen == "new_game") {
    draw_text(172,328,"Tipo de ilha (conquistas: "+string(profile_achievement_count())+")");
    draw_text(1107,328,"Economia");
    draw_text(cx,574,"Modificadores do mundo (opcionais)");
}
if (screen == "settings") {
    draw_text_transformed(cx, 80, "Configurações", 2, 2, 0);
}

if (screen == "settings" && settings_tab == "data") {
    draw_set_color(c_white);
    draw_text_transformed(cx,245,"Dados da conta e progresso local",1.45,1.45,0);
    draw_text(cx,285,"Todos os quatro mundos, conquistas, recordes e desbloqueios.");
    draw_text(cx,310,"As preferências de vídeo, som e controles serão mantidas.");
    if (in_game) {
        draw_set_color(c_yellow);
        draw_text(cx,450,"Volte ao menu inicial para apagar os dados com segurança.");
    }
    if (data_notice != "") {
        draw_set_color(c_yellow);
        var _data_scale=min(0.9,1000/max(1,string_width(data_notice)));
        draw_text_transformed(cx,535,data_notice,_data_scale,_data_scale,0);
    }
    draw_set_color(c_white);
}
if (screen == "delete_all_data") {
    draw_set_color(make_color_rgb(19,27,36));
    draw_rectangle(0,0,gui_w,gui_h,false);
    draw_set_color(c_red);
    draw_text_transformed(cx,245,"Apagar todos os dados?",1.8,1.8,0);
    draw_set_color(c_white);
    draw_text(cx,300,"Todos os mundos, cópias de recuperação, conquistas e recordes serão excluídos.");
    draw_text(cx,330,"As preferências do jogo permanecem. Esta ação não pode ser desfeita.");
}

// Tela de saída: pergunta de confirmação
if (screen == "quit") {
    if (in_game && is_struct(scr_lab_session()) && scr_lab_world_active()) {
        draw_text_transformed(cx, 320, "Tem certeza que deseja sair da sala?", 2, 2, 0);
        draw_text(cx, 365, scr_lab_session().is_host ? "Como anfitrião, sair encerra a sala para todos. O mundo é salvo." : "Os outros jogadores continuam na sala.");
    } else if (in_game) {
        draw_text_transformed(cx, 320, "Tem certeza que deseja sair para o menu?", 2, 2, 0);
        draw_text(cx, 365, "O jogo já está salvo");
    } else {
        draw_text_transformed(cx, 320, "Tem certeza que deseja sair do jogo?", 2, 2, 0);
    }
}

// Telas de jogo online: fundo, cabeçalho e aviso de erro
if (screen == "play_menu" || screen == "online_create" || screen == "online_join" || screen == "online_wait" || screen == "online_lobby") {
    draw_set_color(make_color_rgb(13, 21, 31));
    draw_rectangle(0, 0, gui_w, gui_h, false);
    var _head = "Jogar";
    var _help = "Escolha como você quer jogar";
    if (screen == "online_create") { _head = "Criar jogo online"; _help = "O servidor abre sozinho. Amigos de outras redes entram com o convite."; }
    if (screen == "online_join") { _head = "Entrar em jogo online"; _help = "Cole o convite que o anfitrião enviou (Ctrl+V)."; }
    if (screen == "online_wait") { _head = "Preparando a sala"; _help = "Abrindo o servidor e o túnel para os amigos..."; }
    if (screen == "online_lobby" && is_struct(lab_movement)) {
        _head = "Sala de espera";
        if (lab_movement.failed) _head = "Sem conexão";
        else if (!lab_movement.connected) _head = "Conectando";
        _help = lab_movement.is_host ? "Você é o anfitrião: ajuste as regras e comece quando todos estiverem prontos." : "O anfitrião escolhe as regras e começa a partida. Marque que está pronto.";
        if (lab_movement.failed || !lab_movement.connected) _help = "";
    }
    draw_header(_head, _help);
    // Aviso de erro, em vermelho claro, logo abaixo da ajuda
    if (online_notice != "") {
        draw_set_color(make_color_rgb(255, 128, 128));
        draw_text_transformed(cx, 185, online_notice, 1, 1, 0);
    }
    draw_set_color(c_white);
}

// Tela de criar: resumo do que será aberto
if (screen == "online_create") {
    draw_set_color(make_color_rgb(119, 142, 156));
    draw_text_transformed(cx, 590, "Tudo já vem com o jogo. Amigos de outras redes entram com o convite.", 0.9, 0.9, 0);
    draw_set_color(c_white);
}

// Sala de espera: jogadores, regras da partida e o estado da conexão
if (screen == "online_lobby" && is_struct(lab_movement)) {
    var _room = lab_movement;
    var _gold = make_color_rgb(239, 207, 136);
    var _green = make_color_rgb(127, 222, 159);
    var _dim = make_color_rgb(119, 142, 156);
    var _soft = make_color_rgb(165, 190, 203);
    var _edge = make_color_rgb(102, 125, 141);
    var _dots = string_copy("...", 1, (current_time div 400) mod 4);
    if (_room.failed || !_room.connected) {
        // Conectando, reconectando ou falha: mensagem central (o texto da falha pode ser longo)
        draw_set_color(_room.failed ? make_color_rgb(255, 128, 128) : c_white);
        var _line = _room.failed ? "Não foi possível entrar na sala" : (_room.reconnecting ? "Reconectando" : "Conectando à sala") + _dots;
        draw_text_transformed(cx, 300, _line, 1.6, 1.6, 0);
        draw_set_color(_soft);
        draw_text_ext_transformed(cx, 370, _room.status_text, 26, 1000, 0.95, 0.95, 0);
    } else {
        var _count = clamp(_room.players_count, 2, 4);
        var _slot_colors = [_gold, _green, make_color_rgb(126, 190, 240), make_color_rgb(238, 145, 134)];
        // Painel dos jogadores
        draw_set_color(make_color_rgb(23, 36, 49));
        draw_rectangle(60, 190, 620, 596, false);
        draw_set_color(_edge);
        draw_rectangle(60, 190, 620, 596, true);
        draw_set_halign(fa_left);
        draw_set_color(c_white);
        draw_text_transformed(76, 206, "Jogadores", 1.2, 1.2, 0);
        draw_set_halign(fa_right);
        draw_set_color(_soft);
        draw_text_transformed(604, 206, string(array_length(_room.lobby_members)) + " / " + string(_count), 1.1, 1.1, 0);
        for (var _i = 0; _i < _count; _i++) {
            var _sy = 222 + _i * 82;
            var _has = _i < array_length(_room.lobby_members);
            var _member = _has ? _room.lobby_members[_i] : undefined;
            draw_set_color(_has ? make_color_rgb(30, 48, 62) : make_color_rgb(18, 28, 38));
            draw_rectangle(74, _sy, 606, _sy + 70, false);
            draw_set_color(_has && _member.me ? _gold : (_has ? _edge : make_color_rgb(58, 74, 88)));
            draw_rectangle(74, _sy, 606, _sy + 70, true);
            // Avatar: quadro na cor do jogador com o personagem dentro
            draw_set_color(make_color_rgb(13, 21, 31));
            draw_rectangle(88, _sy + 7, 144, _sy + 63, false);
            draw_set_color(_has ? _slot_colors[_i] : make_color_rgb(58, 74, 88));
            draw_rectangle(88, _sy + 7, 144, _sy + 63, true);
            if (_has) {
                var _sprite_scale = 44 / max(1, max(sprite_get_width(spr_player), sprite_get_height(spr_player)));
                draw_sprite_ext(spr_player, 0, 116 - (sprite_get_width(spr_player) / 2 - sprite_get_xoffset(spr_player)) * _sprite_scale,
                    _sy + 35 - (sprite_get_height(spr_player) / 2 - sprite_get_yoffset(spr_player)) * _sprite_scale,
                    _sprite_scale, _sprite_scale, 0, c_white, _member.connected ? 1 : 0.4);
            }
            draw_set_halign(fa_left);
            draw_set_valign(fa_middle);
            if (_has) {
                draw_set_color(_member.connected ? c_white : _dim);
                var _name_scale = min(1.3, 250 / max(1, string_width(_member.name)));
                draw_text_transformed(160, _sy + 24, _member.name, _name_scale, _name_scale, 0);
                draw_set_color(_dim);
                draw_text_transformed(160, _sy + 50, (_member.host ? "Anfitrião" : "Convidado") + (_member.me ? " · você" : ""), 0.85, 0.85, 0);
                // Etiqueta de estado, à direita
                var _tag = "Aguardando";
                var _tag_color = make_color_rgb(70, 86, 100);
                var _tag_text = c_white;
                if (_member.host) { _tag = "Anfitrião"; _tag_color = make_color_rgb(92, 78, 40); _tag_text = _gold; }
                else if (!_member.connected) { _tag = "Conectando" + _dots; _tag_color = make_color_rgb(84, 70, 30); _tag_text = c_yellow; }
                else if (_member.ready) { _tag = "Pronto"; _tag_color = make_color_rgb(38, 88, 58); _tag_text = _green; }
                draw_set_color(_tag_color);
                draw_rectangle(466, _sy + 21, 592, _sy + 49, false);
                draw_set_halign(fa_center);
                draw_set_color(_tag_text);
                draw_text_transformed(529, _sy + 35, _tag, 0.9, 0.9, 0);
            } else {
                draw_set_color(make_color_rgb(70, 86, 100));
                draw_text_transformed(160, _sy + 35, "Aguardando jogador" + _dots, 1, 1, 0);
            }
        }
        // Convite
        draw_set_halign(fa_left);
        draw_set_valign(fa_middle);
        draw_set_color(_soft);
        draw_text_transformed(76, 568, "Código da sala", 0.8, 0.8, 0);
        draw_set_color(c_white);
        draw_text_transformed(190, 568, string(_room.room_code), 1.5, 1.5, 0);
        if (_room.is_host && variable_global_exists("lab_invite_host") && global.lab_invite_host == "") {
            draw_set_color(_dim);
            draw_text_transformed(300, 568, "sem túnel", 0.8, 0.8, 0);
        }

        // Painel das regras
        draw_set_color(make_color_rgb(23, 36, 49));
        draw_rectangle(650, 190, 1220, 596, false);
        draw_set_color(_edge);
        draw_rectangle(650, 190, 1220, 596, true);
        draw_set_halign(fa_left);
        draw_set_color(c_white);
        draw_text_transformed(666, 206, "Regras da partida", 1.2, 1.2, 0);
        var _rule_names = [scr_online_rule_name(scr_online_scenarios(), _room.lobby_rules.scenario),
            scr_online_rule_name(scr_online_economies(), _room.lobby_rules.economy), string(_room.lobby_rules.seed)];
        var _rule_labels = ["Ilha inicial", "Economia", "Semente do mundo"];
        var _editable = _room.lobby_editable();
        for (var _r = 0; _r < 3; _r++) {
            var _ry = 222 + _r * 60;
            draw_set_color(make_color_rgb(30, 48, 62));
            draw_rectangle(660, _ry, 1210, _ry + 52, false);
            draw_set_color(make_color_rgb(58, 74, 88));
            draw_rectangle(660, _ry, 1210, _ry + 52, true);
            draw_set_halign(fa_center);
            draw_set_valign(fa_middle);
            draw_set_color(_dim);
            var _center = _r == 2 ? 860 : 935;
            draw_text_transformed(_center, _ry + 13, _rule_labels[_r], 0.75, 0.75, 0);
            draw_set_color(_editable ? _gold : c_white);
            draw_text_transformed(_center, _ry + 34, _rule_names[_r], 1.3, 1.3, 0);
        }
        // Mundo salvo: as regras vêm do arquivo e nada muda
        if (_room.continue_world) {
            draw_set_halign(fa_left);
            draw_set_color(_soft);
            var _day = is_struct(_room.lobby_saved) ? _room.lobby_saved.day : 1;
            draw_text_transformed(666, 424, "Mundo salvo no espaço " + string(scr_lab_save_slot()) + " · dia " + string(_day), 1, 1, 0);
            draw_set_color(_dim);
            draw_text_transformed(666, 452, "As regras deste mundo já estão definidas.", 0.85, 0.85, 0);
        } else {
            var _mods = world_mod_catalog();
            draw_set_halign(fa_left);
            draw_set_valign(fa_middle);
            draw_set_color(_soft);
            draw_text_transformed(666, 410, "Modificadores", 1, 1, 0);
            if (array_length(_mods) == 0) {
                draw_set_color(_dim);
                draw_text_transformed(666, 440, "Nenhum modificador disponível.", 0.85, 0.85, 0);
            } else if (!_editable) {
                // Quem não edita vê os modificadores desenhados, sem botão
                for (var _m = 0; _m < array_length(_mods); _m++) {
                    var _on_mod = array_contains(_room.lobby_rules.mods, _mods[_m].key);
                    var _mx = 660 + (_m mod 2) * 281;
                    var _my = 424 + (_m div 2) * 42;
                    draw_set_color(_on_mod ? make_color_rgb(40, 64, 84) : make_color_rgb(20, 32, 44));
                    draw_rectangle(_mx, _my, _mx + 269, _my + 36, false);
                    draw_set_color(_on_mod ? _gold : make_color_rgb(58, 74, 88));
                    draw_rectangle(_mx, _my, _mx + 269, _my + 36, true);
                    draw_set_halign(fa_center);
                    draw_set_color(_on_mod ? _gold : _dim);
                    draw_text_transformed(_mx + 134, _my + 18, _mods[_m].name, 0.95, 0.95, 0);
                }
            }
        }
        // Linha de estado, acima dos botões
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        var _counts = _room.lobby_counts();
        var _status = "";
        var _status_color = _soft;
        if (_room.is_host) {
            if (_room.lobby_start) _status = "Começando a partida" + _dots;
            else if (_counts.guests == 0) _status = "Envie o convite aos amigos. Você pode começar agora: quem chegar depois entra com a partida em andamento.";
            else if (_counts.ready >= _counts.guests) { _status = "Todos prontos!"; _status_color = _green; }
            else _status = string(_counts.ready) + " de " + string(_counts.guests) + " convidados prontos";
        } else {
            _status = _room.lobby_my_ready ? "Você está pronto. Aguardando o anfitrião começar" + _dots : "Marque que está pronto e aguarde o anfitrião começar.";
            if (_room.lobby_my_ready) _status_color = _green;
        }
        draw_set_color(_status_color);
        var _status_scale = min(0.95, 1150 / max(1, string_width(_status)));
        draw_text_transformed(cx, 608, _status, _status_scale, _status_scale, 0);
        // Pergunta de saída do anfitrião: escurece tudo e mostra a caixa
        if (lobby_leave_ask) {
            draw_set_alpha(0.75);
            draw_set_color(c_black);
            draw_rectangle(0, 0, gui_w, gui_h, false);
            draw_set_alpha(1);
            draw_set_color(make_color_rgb(23, 36, 49));
            draw_rectangle(cx - 300, 300, cx + 300, 520, false);
            draw_set_color(_edge);
            draw_rectangle(cx - 300, 300, cx + 300, 520, true);
            draw_set_color(c_white);
            draw_text_transformed(cx, 340, "Sair da sala?", 1.7, 1.7, 0);
            draw_set_color(_soft);
            draw_text_transformed(cx, 385, "Como anfitrião, sair encerra a sala para todos.", 1, 1, 0);
        }
    }
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(c_white);
}

// Tela de espera: pontinhos animados e o passo atual
if (screen == "online_wait") {
    var _dots = string_copy("...", 1, (current_time div 400) mod 4);
    var _wait = scr_online_launcher_state();
    var _step_text = "Iniciando o servidor" + _dots;
    if (is_struct(_wait) && variable_struct_exists(_wait, "key") && _wait.key != "") _step_text = "Servidor pronto. Abrindo o túnel" + _dots;
    draw_set_color(c_white);
    draw_text_transformed(cx, 300, _step_text, 1.5, 1.5, 0);
    draw_set_color(make_color_rgb(119, 142, 156));
    draw_text_transformed(cx, 340, "Sem túnel, só quem está neste computador consegue entrar.", 0.9, 0.9, 0);
    draw_set_color(c_white);
}

// Tela de novo jogo: campo da seed
if (screen == "new_game") {
    var cursor = ((current_time div 500) mod 2 == 0) ? "_" : " ";
    draw_text_transformed(cx, 310, "Seed do mundo (opcional: deixe vazio para sortear)", 1.25, 1.25, 0);
    draw_set_color(c_black);
    draw_rectangle(cx - 180, 340, cx + 180, 385, false);
    draw_set_color(c_white);
    draw_rectangle(cx - 180, 340, cx + 180, 385, true);
    draw_text_transformed(cx, 363, seed_input + cursor, 1.25, 1.25, 0);

}

// Aba de controles: nota das teclas fixas, na coluna das legendas, logo abaixo da última linha
if (screen == "settings" && settings_tab == "controls") {
    var note_x = row_x - 20;
    var note_y = row_y + row_step * (array_length(control_actions) + 1) + 4;
    draw_set_halign(fa_right);
    draw_text(note_x, note_y, "Teclas fixas:");
    draw_text(note_x, note_y + 20, "Esc - pausar");
    draw_text(note_x, note_y + 40, "Direito - interagir / cancelar");
    draw_text(note_x, note_y + 60, "Clique esquerdo - atacar");
    draw_set_halign(fa_center);
}

// Aba de som: legenda e barra do volume geral
if (screen == "settings" && settings_tab == "audio") {
    var volume = global.settings.audio.master_volume;
    var bar_center_y = volume_bar_y + volume_bar_h / 2;

    // Legenda à esquerda
    draw_set_halign(fa_right);
    draw_text_transformed(volume_bar_x - 20, bar_center_y, "Volume geral", 1.5, 1.5, 0);

    // Trilho, parte preenchida e botão deslizante
    draw_set_color(make_color_rgb(35, 60, 90));
    draw_rectangle(volume_bar_x, bar_center_y - 6, volume_bar_x + volume_bar_w, bar_center_y + 6, false);
    draw_set_color(make_color_rgb(70, 110, 150));
    draw_rectangle(volume_bar_x, bar_center_y - 6, volume_bar_x + volume_bar_w * volume, bar_center_y + 6, false);
    draw_set_color(c_white);
    draw_rectangle(volume_bar_x, bar_center_y - 6, volume_bar_x + volume_bar_w, bar_center_y + 6, true);
    draw_rectangle(volume_bar_x + volume_bar_w * volume - 6, bar_center_y - 14, volume_bar_x + volume_bar_w * volume + 6, bar_center_y + 14, false);

    // Porcentagem à direita da barra
    draw_set_halign(fa_left);
    draw_text_transformed(volume_bar_x + volume_bar_w + 20, bar_center_y, string(round(volume * 100)) + "%", 1.5, 1.5, 0);
    draw_set_halign(fa_center);
}

// Botões
for (var i = 0; i < array_length(buttons); i++) {
    var button = buttons[i];

    if (variable_struct_exists(button,"save_slot")) {
        var info = save_summaries[button.save_slot-1];
        var card_x = button.x;
        var card_y = button.y;
        var card_w = button.w;
        var card_h = button.h;
        var hot = i == hover_index;
        var edge = hot ? make_color_rgb(220, 229, 232) : make_color_rgb(102, 125, 141);

        if (info.status != "empty") {
            draw_set_color(info.status == "invalid" ? make_color_rgb(55, 39, 45) : make_color_rgb(35, 53, 66));
            draw_rectangle(card_x,card_y,card_x+card_w,card_y+card_h,false);
        } else if (hot) {
            draw_set_alpha(0.15);
            draw_set_color(make_color_rgb(126, 157, 174));
            draw_rectangle(card_x,card_y,card_x+card_w,card_y+card_h,false);
            draw_set_alpha(1);
        }
        draw_set_color(edge);
        draw_rectangle(card_x,card_y,card_x+card_w,card_y+card_h,true);
        draw_line(card_x+8,card_y+8,card_x+card_w-8,card_y+8);
        draw_line(card_x+8,card_y+card_h-8,card_x+card_w-8,card_y+card_h-8);
        var mid_y = card_y+card_h/2;
        draw_triangle(card_x,mid_y-6,card_x+6,mid_y,card_x,mid_y+6,false);
        draw_triangle(card_x,mid_y-6,card_x-6,mid_y,card_x,mid_y+6,false);
        var end_x = card_x+card_w;
        draw_triangle(end_x,mid_y-6,end_x+6,mid_y,end_x,mid_y+6,false);
        draw_triangle(end_x,mid_y-6,end_x-6,mid_y,end_x,mid_y+6,false);

        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_set_color(info.status == "empty" ? make_color_rgb(140,160,172) : c_white);
        draw_text_transformed(card_x+58,card_y+card_h/2,string(button.save_slot),2.1,2.1,0);
        draw_set_color(edge);
        draw_line(card_x+108,card_y+18,card_x+108,card_y+card_h-18);
        draw_set_halign(fa_left);
        if (info.status == "saved") {
            draw_set_color(c_white);
            draw_text_transformed(card_x+132,card_y+29,"Mundo " + string(button.save_slot),1.35,1.35,0);
            draw_set_color(make_color_rgb(194, 208, 219));
            var mode_text = "Clássico";
            if (info.economy == "industry") mode_text = "Industrial";
            if (info.economy == "free") mode_text = "Leve";
            draw_text_transformed(card_x+132,card_y+67,mode_text,0.9,0.9,0);
            draw_set_halign(fa_right);
            draw_set_color(c_white);
            var day_text = "Dia " + string(info.day);
            var day_scale = min(1.15,230/max(1,string_width(day_text)));
            draw_text_transformed(card_x+card_w-24,card_y+29,day_text,day_scale,day_scale,0);
            draw_set_color(make_color_rgb(239, 207, 136));
            var money_text = string(info.money) + " moedas";
            var money_scale = min(1.05,230/max(1,string_width(money_text)));
            draw_text_transformed(card_x+card_w-24,card_y+67,money_text,money_scale,money_scale,0);
        } else {
            draw_set_color(info.status == "invalid" ? c_yellow : make_color_rgb(185, 201, 211));
            draw_text_transformed(card_x+132,card_y+card_h/2,info.status == "invalid" ? "Save inválido" : "Novo jogo",1.25,1.25,0);
        }
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_set_alpha(1);
        draw_set_color(c_white);
        continue;
    }

    // Cartões da tela Jogar: ícone, título e uma linha de explicação
    if (variable_struct_exists(button, "sub")) {
        var _hot = i == hover_index;
        var _edge = _hot ? make_color_rgb(220, 229, 232) : make_color_rgb(102, 125, 141);
        draw_set_color(_hot ? make_color_rgb(44, 70, 90) : make_color_rgb(30, 48, 62));
        draw_rectangle(button.x, button.y, button.x + button.w, button.y + button.h, false);
        draw_set_color(_edge);
        draw_rectangle(button.x, button.y, button.x + button.w, button.y + button.h, true);
        // Ícone desenhado com formas simples, dentro de um quadro à esquerda
        var _ix = button.x + 52;
        var _iy = button.y + button.h / 2;
        draw_rectangle(_ix - 28, _iy - 28, _ix + 28, _iy + 28, true);
        draw_set_color(c_white);
        if (button.icon == "join") {
            draw_triangle(_ix - 6, _iy - 14, _ix - 6, _iy + 14, _ix + 14, _iy, false);
            draw_rectangle(_ix - 18, _iy - 4, _ix - 6, _iy + 4, false);
        } else if (button.icon == "create") {
            draw_rectangle(_ix - 4, _iy - 16, _ix + 4, _iy + 16, false);
            draw_rectangle(_ix - 16, _iy - 4, _ix + 16, _iy + 4, false);
        } else {
            draw_rectangle(_ix - 16, _iy - 16, _ix - 2, _iy - 2, false);
            draw_rectangle(_ix + 2, _iy - 16, _ix + 16, _iy - 2, false);
            draw_rectangle(_ix - 16, _iy + 2, _ix - 2, _iy + 16, false);
            draw_rectangle(_ix + 2, _iy + 2, _ix + 16, _iy + 16, false);
        }
        draw_set_halign(fa_left);
        draw_set_valign(fa_middle);
        draw_set_color(c_white);
        draw_text_transformed(button.x + 104, button.y + 34, button.label, 1.5, 1.5, 0);
        draw_set_color(make_color_rgb(165, 190, 203));
        draw_text_transformed(button.x + 104, button.y + 70, button.sub, 1, 1, 0);
        draw_set_halign(fa_center);
        draw_set_color(c_white);
        continue;
    }

    // Campos de texto (convite e nome): caixa escura com borda; o campo com o foco do teclado ganha borda dourada
    if (variable_struct_exists(button, "field")) {
        var _is_name = button.field_kind == "name";
        var _focused = (screen == "online_create") || text_focus == button.field_kind;
        draw_set_color(make_color_rgb(8, 13, 20));
        draw_rectangle(button.x, button.y, button.x + button.w, button.y + button.h, false);
        draw_set_color(_focused ? make_color_rgb(239, 207, 136) : make_color_rgb(102, 125, 141));
        draw_rectangle(button.x, button.y, button.x + button.w, button.y + button.h, true);
        draw_set_halign(fa_left);
        draw_set_color(make_color_rgb(119, 142, 156));
        draw_text_transformed(button.x + 14, button.y + 12, _is_name ? "Seu nome" : "Convite do anfitrião", 0.75, 0.75, 0);
        draw_set_halign(fa_center);
        var _cursor = (_focused && (current_time div 500) mod 2 == 0) ? "_" : " ";
        var _shown = _is_name ? online_name : online_invite;
        var _at = string_pos("@", online_invite);
        if (!_is_name && _at > 0) _shown = "Convite colado (código " + string_copy(online_invite, 1, _at - 1) + ")";
        draw_set_color(c_white);
        draw_text_transformed(button.x + button.w / 2, button.y + button.h / 2 + 8, _shown + ((_is_name || _at == 0) ? _cursor : ""), 1.25, 1.25, 0);
        if ((_is_name && online_name == "") || (!_is_name && online_invite == "")) {
            draw_set_color(make_color_rgb(119, 142, 156));
            draw_text_transformed(button.x + button.w / 2, button.y + button.h / 2 + 8, _is_name ? (_focused ? "" : "Jogador") : "ex.: 48213", 0.9, 0.9, 0);
        }
        draw_set_color(c_white);
        continue;
    }

    // Botão desativado fica meio transparente
    draw_set_alpha(button.enabled ? 1 : 0.4);

    // Fundo, borda e faixa dourada no botão sob o mouse ou com o foco do teclado (mesmo estilo dos cartões)
    var _on = (i == hover_index);
    var _chosen = variable_struct_exists(button, "selected") && button.selected;
    draw_set_color(_on ? make_color_rgb(50, 82, 112) : (_chosen ? make_color_rgb(40, 64, 84) : make_color_rgb(26, 42, 58)));
    draw_rectangle(button.x, button.y, button.x + button.w, button.y + button.h, false);
    draw_set_color(_on ? make_color_rgb(220, 229, 232) : make_color_rgb(102, 125, 141));
    draw_rectangle(button.x, button.y, button.x + button.w, button.y + button.h, true);
    if (button.h >= 40) draw_line(button.x + 8, button.y + 6, button.x + button.w - 8, button.y + 6);
    if (_on || _chosen) {
        draw_set_color(make_color_rgb(239, 207, 136));
        draw_rectangle(button.x, button.y, button.x + 4, button.y + button.h, false);
    }
    draw_set_color(c_white);

    // Texto do botão (em amarelo: tecla esperando ou resolução escolhida na lista)
    var is_waiting = (string_pos("bind_", button.id) == 1 && waiting_key != "" && button.id == "bind_" + waiting_key);
    var is_selected = (variable_struct_exists(button, "selected") && button.selected);
    if (is_waiting || is_selected) draw_set_color(c_yellow);
    var label_pad = variable_struct_exists(button, "has_arrow") || string_pos("res_option_", button.id) == 1 ? 66 : 20;
    var label_scale = min(1.25, min((button.w - label_pad) / max(1, string_width(button.label)), (button.h - 10) / max(1, string_height(button.label))));
    draw_text_transformed(button.x + button.w / 2, button.y + button.h / 2, button.label, label_scale, label_scale, 0);
    draw_set_color(c_white);

    // Legenda à esquerda do botão (linhas das configurações)
    if (button.caption != "") {
        draw_set_halign(fa_right);
        draw_text_transformed(button.x - 20, button.y + button.h / 2, button.caption, 1.25, 1.25, 0);
        draw_set_halign(fa_center);
    }

    // Setas pequenas nas pontas da lista de resoluções quando há mais itens para rolar
    if (variable_struct_exists(button, "more_above") && button.more_above) {
        draw_triangle(button.x + button.w - 32, button.y + 24, button.x + button.w - 16, button.y + 24, button.x + button.w - 24, button.y + 14, false);
    }
    if (variable_struct_exists(button, "more_below") && button.more_below) {
        draw_triangle(button.x + button.w - 32, button.y + 16, button.x + button.w - 16, button.y + 16, button.x + button.w - 24, button.y + 26, false);
    }

    // Setinha à direita da caixa de resolução (aponta para cima com a lista aberta)
    if (variable_struct_exists(button, "has_arrow")) {
        var arrow_x = button.x + button.w - 24;
        var arrow_y = button.y + button.h / 2;
        if (dropdown_open) {
            draw_triangle(arrow_x - 8, arrow_y + 4, arrow_x + 8, arrow_y + 4, arrow_x, arrow_y - 6, false);
        } else {
            draw_triangle(arrow_x - 8, arrow_y - 4, arrow_x + 8, arrow_y - 4, arrow_x, arrow_y + 6, false);
        }
    }
}

// Tooltip sobre as opções disponíveis, desenhado por último sobre o menu (novo mundo e sala de espera).
if ((screen=="new_game" || screen=="online_lobby") && hover_index>=0 && hover_index<array_length(buttons)) {
    var _tip_button=buttons[hover_index];
    var _tip_id=_tip_button.id;
    var _tip_lines=[];
    var _tip_title="";
    var _tip_island=screen=="new_game" && string_pos("scenario_",_tip_id)==1;
    if (_tip_button.enabled && _tip_island) {
        var _island_tip=scr_island_tooltip(string_delete(_tip_id,1,9));
        _tip_title=_island_tip.title;
        _tip_lines=_island_tip.lines;
    } else if (_tip_button.enabled && screen=="new_game" && string_pos("economy_",_tip_id)==1) {
        var _economy_tip=scr_economy_tooltip(string_delete(_tip_id,1,8));
        _tip_title=_economy_tip.title;
        _tip_lines=_economy_tip.lines;
    } else if (screen=="new_game" && string_pos("mod_",_tip_id)==1) {
        var _solo_mods=world_mod_catalog();
        for (var _sm=0;_sm<array_length(_solo_mods);_sm++) if ("mod_"+_solo_mods[_sm].key==_tip_id) { _tip_title=_solo_mods[_sm].name; _tip_lines=_solo_mods[_sm].lines; }
    } else if (screen=="online_lobby" && is_struct(lab_movement)) {
        // Sala de espera: o tooltip descreve a regra escolhida, ou o modificador sob o mouse
        if (string_pos("lobby_scenario_",_tip_id)==1) {
            var _lobby_island=scr_island_tooltip(lab_movement.lobby_rules.scenario);
            _tip_title=_lobby_island.title;
            _tip_lines=_lobby_island.lines;
        } else if (string_pos("lobby_economy_",_tip_id)==1) {
            var _lobby_economy=scr_economy_tooltip(lab_movement.lobby_rules.economy);
            _tip_title=_lobby_economy.title;
            _tip_lines=_lobby_economy.lines;
        } else if (string_pos("lobby_mod_",_tip_id)==1) {
            var _lobby_mod=world_mod_catalog()[_tip_button.mod_index];
            _tip_title=_lobby_mod.name;
            _tip_lines=_lobby_mod.lines;
        }
    }
    if (array_length(_tip_lines)>0) {
        var _tw=375;
        var _th=48+array_length(_tip_lines)*24;
        var _tx=clamp(_tip_island?_tip_button.x+_tip_button.w+12:_tip_button.x-_tw-12,12,max(12,gui_w-_tw-12));
        var _ty=clamp(_tip_button.y+_tip_button.h/2-_th/2,12,gui_h-_th-12);
        draw_set_color(make_color_rgb(17,26,35));
        draw_rectangle(_tx,_ty,_tx+_tw,_ty+_th,false);
        draw_set_color(make_color_rgb(112,143,163));
        draw_rectangle(_tx,_ty,_tx+_tw,_ty+_th,true);
        draw_set_halign(fa_left);
        draw_set_valign(fa_middle);
        draw_set_color(c_white);
        draw_text_transformed(_tx+14,_ty+20,_tip_title,1,1,0);
        for (var _i=0;_i<array_length(_tip_lines);_i++) {
            var _line=_tip_lines[_i];
            draw_set_color(_line.tone>0?make_color_rgb(127,222,159):(_line.tone<0?make_color_rgb(238,145,134):c_white));
            var _fit=min(0.82,(_tw-28)/max(1,string_width(_line.label)));
            draw_text_transformed(_tx+14,_ty+48+_i*24,_line.label,_fit,_fit,0);
        }
        draw_set_color(c_white);
        draw_set_halign(fa_center);
    }
}

// Botão temporário para voltar à resolução padrão, no meio da janela
if (revert_timer > 0) {
    draw_set_color(c_black);
    draw_set_alpha(0.65);
    draw_rectangle(0, 0, gui_w, gui_h, false);
    draw_set_alpha(1);
    var seconds_left = ceil(revert_timer / game_get_speed(gamespeed_fps));
    draw_set_color(make_color_rgb(35, 60, 90));
    draw_rectangle(revert_x, revert_y, revert_x + revert_w, revert_y + revert_h, false);
    draw_set_color(c_white);
    draw_rectangle(revert_x, revert_y, revert_x + revert_w, revert_y + revert_h, true);
    draw_text_transformed(revert_x + revert_w / 2, revert_y + revert_h / 2, "Voltar à resolução padrão (" + string(seconds_left) + ")", 1.25, 1.25, 0);
}

// Restaura o estado do desenho
matrix_set(matrix_world, matrix_build_identity());
draw_set_alpha(1);
draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
