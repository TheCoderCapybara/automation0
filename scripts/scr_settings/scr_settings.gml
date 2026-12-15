// Configurações do jogo: controles, vídeo e som.
// Ficam em global.settings e são gravadas em settings.json (na pasta de dados do jogo).

#macro SETTINGS_FILE "settings.json"

// Resolução base do jogo: a visão tem sempre 720 de altura (16:9 ou mais largo) ou 1280 de largura (mais alto)
#macro BASE_WIDTH 1280
#macro BASE_HEIGHT 720

/// @desc Devolve as configurações padrão.
function settings_get_defaults() {
    return {
        // Código de tecla de cada ação
        controls: {
            up: ord("W"),
            down: ord("S"),
            left: ord("A"),
            right: ord("D"),
            inventory: ord("E"),   // Como no Factorio: E abre o inventário
            interact: ord("F")     // Como no Factorio: F interage / pega
        },
        video: {
            fullscreen: true,  // O projeto já começa em tela cheia
            window_width: 0,   // Resolução da janela; 0 x 0 = automática
            window_height: 0,
            vsync: true,
            effects: true
        },
        audio: {
            master_volume: 1,
            industrial: true
        },
        // Nome mostrado aos amigos na sala de espera (vazio = nome padrão)
        online_name: ""
    };
}

/// @desc Carrega e aplica as configurações. Só faz algo na primeira chamada.
function settings_init(_apply_video = true) {
    if (variable_global_exists("settings")) {
        return;
    }

    // Estado do vsync que o jogo já tem ao abrir (igual à opção do projeto)
    global.applied_vsync = false;

    global.settings = settings_get_defaults();
    settings_load();
    if (_apply_video) settings_apply_video();
    settings_apply_audio();

    // Fonte padrão de todos os textos do jogo (Pixelify Sans). O recurso fnt_pixelify é criado no editor do GameMaker
    // a partir de fonts/fnt_pixelify/PixelifySans-Regular.ttf, com os caracteres de 32 a 255 (inclui os acentos)
    draw_set_font(fnt_pixelify);
}

/// @desc Lê settings.json e troca os valores padrão pelos salvos (ignora o que for inválido).
function settings_load() {
    var saved = json_file_read(json_file_profile_path(SETTINGS_FILE));
    if (saved == undefined) {
        return;
    }

    // Controles: só as ações que existem, com um número (código da tecla)
    var saved_controls = saved[$ "controls"];
    if (is_struct(saved_controls)) {
        var actions = variable_struct_get_names(global.settings.controls);
        for (var i = 0; i < array_length(actions); i++) {
            var key_code = saved_controls[$ actions[i]];
            if (is_real(key_code)) {
                global.settings.controls[$ actions[i]] = key_code;
            }
        }
        // Quem nunca mudou as teclas antigas (Q inventário, E interagir) recebe as novas, no padrão do Factorio
        if (saved_controls[$ "inventory"] == ord("Q") && saved_controls[$ "interact"] == ord("E")) {
            global.settings.controls.inventory = ord("E");
            global.settings.controls.interact = ord("F");
        }
    }

    // Vídeo
    var saved_video = saved[$ "video"];
    if (is_struct(saved_video)) {
        var fullscreen = saved_video[$ "fullscreen"];
        if (is_bool(fullscreen) || is_real(fullscreen)) {
            global.settings.video.fullscreen = (fullscreen != 0);
        }

        // Só aceita a automática (0 x 0) ou uma das resoluções da lista
        var window_width = saved_video[$ "window_width"];
        var window_height = saved_video[$ "window_height"];
        if (is_real(window_width) && is_real(window_height)) {
            if ((window_width == 0 && window_height == 0) || video_resolution_exists(window_width, window_height)) {
                global.settings.video.window_width = window_width;
                global.settings.video.window_height = window_height;
            }
        }

        var _effects=saved_video[$ "effects"];
        if (is_bool(_effects) || is_real(_effects)) global.settings.video.effects=(_effects!=0);
        var vsync = saved_video[$ "vsync"];
        if (is_bool(vsync) || is_real(vsync)) {
            global.settings.video.vsync = (vsync != 0);
        }
    }

    // Nome do jogador nas salas online
    var _saved_name = saved[$ "online_name"];
    if (is_string(_saved_name)) global.settings.online_name = scr_online_clean_name(_saved_name);

    // Som
    var saved_audio = saved[$ "audio"];
    if (is_struct(saved_audio)) {
        var _industrial=saved_audio[$ "industrial"];
        if (is_bool(_industrial) || is_real(_industrial)) global.settings.audio.industrial=(_industrial!=0);
        var master_volume = saved_audio[$ "master_volume"];
        if (is_real(master_volume)) {
            global.settings.audio.master_volume = clamp(master_volume, 0, 1);
        }
    }
}

/// @desc Grava as configurações atuais em settings.json.
function settings_save() {
    json_file_write(json_file_profile_path(SETTINGS_FILE), global.settings);
}

/// @desc Volta os controles ao padrão (não mexe em vídeo nem som).
function settings_reset_controls() {
    global.settings.controls = settings_get_defaults().controls;
}

/// @desc Resoluções padrão, agrupadas por proporção, da menor para a maior em cada grupo.
/// @returns {Array<Struct>} Lista de { w, h, ratio }
function video_get_resolutions() {
    return [
        { w: 1280, h: 720, ratio: "16:9" },
        { w: 1366, h: 768, ratio: "16:9" },
        { w: 1600, h: 900, ratio: "16:9" },
        { w: 1920, h: 1080, ratio: "16:9" },
        { w: 2560, h: 1440, ratio: "16:9" },
        { w: 3840, h: 2160, ratio: "16:9" },
        { w: 1280, h: 800, ratio: "16:10" },
        { w: 1440, h: 900, ratio: "16:10" },
        { w: 1680, h: 1050, ratio: "16:10" },
        { w: 1920, h: 1200, ratio: "16:10" },
        { w: 2560, h: 1600, ratio: "16:10" },
        { w: 2560, h: 1080, ratio: "21:9" },
        { w: 3440, h: 1440, ratio: "21:9" },
        { w: 3840, h: 1600, ratio: "21:9" },
        { w: 3840, h: 1080, ratio: "32:9" },
        { w: 5120, h: 1440, ratio: "32:9" }
    ];
}

/// @desc Diz se a resolução está na lista de resoluções padrão.
function video_resolution_exists(_width, _height) {
    var resolutions = video_get_resolutions();
    for (var i = 0; i < array_length(resolutions); i++) {
        if (resolutions[i].w == _width && resolutions[i].h == _height) {
            return true;
        }
    }
    return false;
}

/// @desc Tamanho do monitor em que a janela está (com vários monitores, o display_get_width pode devolver o principal).
/// @returns {Struct} { w, h }
function video_get_screen_size() {
    // Monitores que a janela ocupa: 8 valores cada (área da janela nele e posição do monitor)
    var window_x = window_get_x();
    var window_y = window_get_y();
    var rects = window_get_visible_rects(window_x, window_y, window_x + window_get_width(), window_y + window_get_height());

    // Escolhe o monitor onde a janela ocupa a maior área
    var best_index = -1;
    var best_area = 0;
    for (var i = 0; i + 7 < array_length(rects); i += 8) {
        var area = (rects[i + 2] - rects[i]) * (rects[i + 3] - rects[i + 1]);
        if (area > best_area) {
            best_area = area;
            best_index = i;
        }
    }

    // Janela fora de todos os monitores: usa o tamanho padrão do sistema
    if (best_index == -1) {
        return { w: display_get_width(), h: display_get_height() };
    }
    return { w: rects[best_index + 6] - rects[best_index + 4], h: rects[best_index + 7] - rects[best_index + 5] };
}

/// @desc Resoluções de janela que o jogador pode escolher: todas as da lista.
/// Uma maior que a tela é desenhada nessa resolução e reduzida para caber na janela.
function video_get_available_resolutions() {
    return video_get_resolutions();
}

/// @desc Texto de uma resolução, com a proporção (0 x 0 = automática).
function video_get_resolution_text(_width, _height) {
    if (_width == 0) {
        return "Automática";
    }

    var resolutions = video_get_resolutions();
    for (var i = 0; i < array_length(resolutions); i++) {
        if (resolutions[i].w == _width && resolutions[i].h == _height) {
            return string(_width) + " x " + string(_height) + " (" + resolutions[i].ratio + ")";
        }
    }
    return string(_width) + " x " + string(_height);
}

/// @desc Tamanho do jogo na tela.
/// Tela cheia: a tela inteira. Janela: a resolução escolhida (automática = a maior 16:9 que cabe no monitor).
/// @param {Bool} _fullscreen Se está em tela cheia
/// @returns {Struct} { w, h }
function video_get_size(_fullscreen) {
    // Tela cheia: o jogo ocupa a tela inteira, seja qual for a proporção
    if (_fullscreen) {
        return video_get_screen_size();
    }

    // Janela: a resolução escolhida, se ainda cabe na tela
    var available = video_get_available_resolutions();
    var chosen_width = global.settings.video.window_width;
    var chosen_height = global.settings.video.window_height;
    for (var i = 0; i < array_length(available); i++) {
        if (chosen_width != 0 && available[i].w == chosen_width && available[i].h == chosen_height) {
            return { w: chosen_width, h: chosen_height };
        }
    }

    // Automática: a maior janela 16:9 que cabe no monitor (com folga para a barra de título e a de tarefas)
    var screen = video_get_screen_size();
    var fit = min(screen.w / BASE_WIDTH, (screen.h - 80) / BASE_HEIGHT);
    return { w: floor(BASE_WIDTH * fit), h: floor(BASE_HEIGHT * fit) };
}

/// @desc Tamanho da visão do jogo (em pixels do mundo) para uma tela com a proporção dada.
/// Telas mais largas que 16:9 mostram mais mapa nas laterais; mais altas, mais mapa em cima e embaixo.
/// @returns {Struct} { w, h }
function video_get_view_size(_screen_width, _screen_height) {
    var aspect = _screen_width / _screen_height;

    if (aspect >= BASE_WIDTH / BASE_HEIGHT) {
        return { w: round(BASE_HEIGHT * aspect), h: BASE_HEIGHT };
    }
    return { w: BASE_WIDTH, h: round(BASE_WIDTH / aspect) };
}

/// @desc Aplica tela cheia ou janela, resolução, visão, interface (GUI), superfície da aplicação e vsync.
function settings_apply_video() {
    var video = global.settings.video;

    // Alterna entre tela cheia e janela só se for diferente do estado atual
    if (window_get_fullscreen() != video.fullscreen) {
        window_set_fullscreen(video.fullscreen);
    }

    // Tamanho do jogo na tela
    var size = video_get_size(video.fullscreen);
    global.screen_w = size.w;
    global.screen_h = size.h;

    // Em janela, ajusta o tamanho e centraliza (em tela cheia o sistema cuida da janela).
    // Uma resolução maior que a tela é reduzida, mantendo a proporção, para a janela caber
    if (!video.fullscreen) {
        var screen = video_get_screen_size();
        var fit = min(1, screen.w / size.w, (screen.h - 80) / size.h);
        window_set_size(max(1, round(size.w * fit)), max(1, round(size.h * fit)));
        window_center();
    }

    // A visão e a interface têm a proporção da tela (a câmera lê global.view_w e global.view_h)
    var view_size = video_get_view_size(size.w, size.h);
    global.view_w = view_size.w;
    global.view_h = view_size.h;
    display_set_gui_size(view_size.w, view_size.h);

    // O vsync só é reaplicado quando muda (o display_reset recria a tela)
    if (global.applied_vsync != video.vsync) {
        display_reset(0, video.vsync);
        global.applied_vsync = video.vsync;
    }
    settings_sync_render();
}

// Também chamado depois de entrar na room e durante Step: a application_surface
// pode ainda não existir no Create ou ser recriada pelo display_reset.
function settings_sync_render() {
    if (!variable_global_exists("screen_w") || !variable_global_exists("view_w")) return;
    if (display_get_gui_width()!=global.view_w || display_get_gui_height()!=global.view_h)
        display_set_gui_size(global.view_w,global.view_h);
    if (surface_exists(application_surface)) {
        if (surface_get_width(application_surface)!=global.screen_w || surface_get_height(application_surface)!=global.screen_h)
            surface_resize(application_surface,global.screen_w,global.screen_h);
    }
}

/// @desc Aplica o volume geral.
function settings_apply_audio() {
    audio_set_master_gain(0, global.settings.audio.master_volume);
}

/// @desc Nome legível de uma tecla.
/// @param {Real} _key Código da tecla
function key_get_name(_key) {
    // Letras e números têm o mesmo código do caractere
    if ((_key >= ord("A") && _key <= ord("Z")) || (_key >= ord("0") && _key <= ord("9"))) {
        return chr(_key);
    }

    // Teclado numérico e teclas de função
    if (_key >= vk_numpad0 && _key <= vk_numpad9) {
        return "Num " + string(_key - vk_numpad0);
    }
    if (_key >= vk_f1 && _key <= vk_f12) {
        return "F" + string(_key - vk_f1 + 1);
    }

    // Teclas especiais
    switch (_key) {
        case vk_space: return "Espaco";
        case vk_enter: return "Enter";
        case vk_tab: return "Tab";
        case vk_backspace: return "Backspace";
        case vk_shift: return "Shift";
        case vk_lshift: return "Shift esq.";
        case vk_rshift: return "Shift dir.";
        case vk_control: return "Ctrl";
        case vk_lcontrol: return "Ctrl esq.";
        case vk_rcontrol: return "Ctrl dir.";
        case vk_alt: return "Alt";
        case vk_lalt: return "Alt esq.";
        case vk_ralt: return "Alt dir.";
        case vk_up: return "Seta cima";
        case vk_down: return "Seta baixo";
        case vk_left: return "Seta esquerda";
        case vk_right: return "Seta direita";
        case vk_insert: return "Insert";
        case vk_delete: return "Delete";
        case vk_home: return "Home";
        case vk_end: return "End";
        case vk_pageup: return "Page Up";
        case vk_pagedown: return "Page Down";
    }

    // Qualquer outra tecla aparece pelo código
    return "Tecla " + string(_key);
}

// FX respeitam preferências e distância; estado visual jamais altera RNG.
function scr_fx_enabled() {
    return variable_global_exists("settings") && global.settings.video.effects;
}
function scr_world_visible(_x,_y,_margin=96) {
    if (!instance_exists(obj_camera)) return true;
    var _cam=obj_camera.camera;
    var _left=camera_get_view_x(_cam);
    var _top=camera_get_view_y(_cam);
    return _x>=_left-_margin && _x<=_left+obj_camera.view_w+_margin
        && _y>=_top-_margin && _y<=_top+obj_camera.view_h+_margin;
}
function scr_fx_near(_x,_y) {
    return scr_fx_enabled() && instance_exists(obj_player) && sqr(_x-obj_player.x)+sqr(_y-obj_player.y)<=409600;
}
// PCM original e curto. Buffers mantidos durante a sessão, sem alocações por evento.
function scr_fx_sound(_kind,_gain=0.5) {
    if (!variable_global_exists("settings") || !global.settings.audio.industrial || global.settings.audio.master_volume<=0) return;
    if (!variable_global_exists("fx_audio_cache")) {
        global.fx_audio_cache={}; global.fx_audio_buffers=[]; global.fx_last_sound=-1000;
    }
    if (current_time-global.fx_last_sound<135) return;
    var _snd=global.fx_audio_cache[$ _kind];
    if (_snd==undefined) {
        var _buf=-1;
        try {
            var _rate=22050; var _duration=(_kind=="upgrade"?0.20:0.09);
            var _n=round(_duration*_rate); _buf=buffer_create(_n*2,buffer_fixed,1);
            for(var _i=0;_i<_n;_i++) {
                var _t=_i/_rate; var _q=_i/max(1,_n-1);
                var _freq=(_kind=="metal"?220:(_kind=="sale"?660:(_kind=="upgrade"?440:(_kind=="pickup"?540:170))));
                if (_kind=="upgrade" && _q>0.48) _freq*=1.5;
                var _env=min(1,_t/0.006)*power(1-_q,2);
                var _wave=sin(2*pi*_freq*_t)+0.22*sin(2*pi*_freq*2.01*_t);
                buffer_write(_buf,buffer_s16,round(clamp(_wave*_env*3400,-32760,32760)));
            }
            _snd=audio_create_buffer_sound(_buf,buffer_s16,_rate,0,_n*2,audio_mono);
            if (_snd<0) { buffer_delete(_buf); _snd=-1; }
            else array_push(global.fx_audio_buffers,_buf);
        } catch (_error) {
            if (_buf>=0 && buffer_exists(_buf)) buffer_delete(_buf);
            _snd=-1;
        }
        global.fx_audio_cache[$ _kind]=_snd;
    }
    if (_snd<0) return;
    var _voice=audio_play_sound(_snd,1,false);
    if (_voice>=0) audio_sound_gain(_voice,clamp(_gain,0,1),0);
    global.fx_last_sound=current_time;
}

// Atlas de animações: cada célula é independente do sprite-base, da máscara e do save.
function scr_draw_life(_row,_frame,_x,_y,_alpha=1) {
    draw_sprite_part_ext(spr_life_fx,0,(floor(_frame) mod 4)*32,_row*32,32,32,round(_x)-16,round(_y)-16,1,1,c_white,clamp(_alpha,0,1));
}
