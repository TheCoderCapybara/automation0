
// Tolera o atraso normal dos snapshots. Durante o movimento, cada ajuste é menor que um passo.
function scr_net_reconcile_movement(_actor, _x, _y) {
    var _dx = _x - _actor.x;
    var _dy = _y - _actor.y;
    var _distance = point_distance(0, 0, _dx, _dy);
    if (_distance > 128) {
        _actor.x = _x;
        _actor.y = _y;
        _actor.hspd = 0;
        _actor.vspd = 0;
    } else if (_actor.is_running) {
        if (_distance <= 40) return;
        _actor.x += _dx / _distance;
        _actor.y += _dy / _distance;
    } else if (_distance > 1) {
        _actor.x = lerp(_actor.x, _x, 0.25);
        _actor.y = lerp(_actor.y, _y, 0.25);
    } else {
        _actor.x = _x;
        _actor.y = _y;
    }
}

// Endereço do relay. Sem --a0-server, usa o laboratório local; com ele, usa o túnel gratuito do anfitrião.
function scr_lab_remote() {
    return variable_global_exists("lab_server_host") && global.lab_server_host != "";
}

function scr_lab_http_base() {
    if (scr_lab_remote()) return "https://" + global.lab_server_host;
    return "http://127.0.0.1:8788";
}

function scr_lab_ws_url() {
    if (scr_lab_remote()) return "wss://" + global.lab_server_host + "/movement?k=" + global.lab_server_key;
    return "ws://127.0.0.1:8788/movement";
}

// Canal da arena. O ticket via HTTP é consumido na primeira mensagem do socket.
function NetMovementChannel() constructor {
    socket_id = -1;

    open = function() {
        var _remote = scr_lab_remote();
        socket_id = network_create_socket(_remote ? network_socket_wss : network_socket_ws);
        return socket_id >= 0 && network_connect_raw_async(socket_id, scr_lab_ws_url(), _remote ? 443 : 8788) >= 0;
    };

    close = function() {
        if (socket_id >= 0) network_destroy(socket_id);
        socket_id = -1;
    };

    send = function(_message) {
        var _text = json_stringify(_message);
        var _length = string_byte_length(_text);
        var _buffer = buffer_create(_length + 1, buffer_fixed, 1);
        buffer_write(_buffer, buffer_string, _text);
        var _sent = network_send_raw(socket_id, _buffer, _length, network_send_text);
        buffer_delete(_buffer);
        return _sent >= 0;
    };

    receive = function(_data) {
        var _size = _data[? "size"];
        if (_size < 1 || _size > 65536 || _data[? "message_type"] != network_send_text) throw "Resposta inválida";
        var _buffer = buffer_create(_size + 1, buffer_fixed, 1);
        buffer_copy(_data[? "buffer"], 0, _size, _buffer, 0);
        buffer_poke(_buffer, _size, buffer_u8, 0);
        var _text = buffer_read(_buffer, buffer_string);
        buffer_delete(_buffer);
        return json_parse(_text);
    };
}

// --- Servidor e túnel automáticos do anfitrião ---

// Procura o lançador (online/host_launcher.cjs) ao lado do jogo ou na pasta do projeto
function scr_online_find_launcher() {
    var _candidates = [
        working_directory + "online/host_launcher.cjs",
        working_directory + "../online/host_launcher.cjs",
        working_directory + "../automation0/online/host_launcher.cjs",
        "C:/Jogos/automation0/online/host_launcher.cjs"
    ];
    for (var _i = 0; _i < array_length(_candidates); _i++) {
        if (file_exists(_candidates[_i])) return _candidates[_i];
    }
    return "";
}

function scr_online_has_launcher() {
    return os_type == os_windows && scr_online_find_launcher() != "";
}

// Node.js que acompanha o jogo (Included Files); sem ele, usa o Node instalado no computador (desenvolvimento)
function scr_online_find_node() {
    if (file_exists(working_directory + "node.exe")) return working_directory + "node.exe";
    return "node";
}

// Roda um comando do Windows pela função system() do msvcrt.dll (o GML não abre programas sozinho)
function scr_online_run(_command) {
    if (!variable_global_exists("online_system")) {
        global.online_system = external_define("msvcrt.dll", "system", dll_cdecl, ty_real, 1, ty_string);
    }
    if (global.online_system < 0) return false;
    external_call(global.online_system, _command);
    return true;
}

// Abre o lançador escondido, com o Node que acompanha o jogo. Devolve o motivo da falha, ou "" se abriu.
// O jogo grava um script curto (VBS) na pasta de dados e o executa com o wscript; o script roda o Node com a janela
// escondida e descobre sozinho a pasta de dados (assim o nome do usuário, com acentos, não entra no comando).
function scr_online_start_launcher() {
    var _script = scr_online_find_launcher();
    if (os_type != os_windows || _script == "") return "Não achei a pasta online ao lado do jogo.";
    _script = string_replace_all(_script, "/", "\\");
    var _node = string_replace_all(scr_online_find_node(), "/", "\\");
    if (file_exists("online_host.json")) file_delete("online_host.json");
    var _file = file_text_open_write("online_start.vbs");
    if (_file < 0) return "Não consegui preparar a abertura do servidor.";
    var _q = chr(34);
    file_text_write_string(_file, "Set fso = CreateObject(" + _q + "Scripting.FileSystemObject" + _q + ")");
    file_text_writeln(_file);
    file_text_write_string(_file, "folder = fso.GetParentFolderName(WScript.ScriptFullName)");
    file_text_writeln(_file);
    file_text_write_string(_file, "command = " + _q+_q+_q + _node + _q+_q + " " + _q+_q + _script + _q+_q + " " + _q+_q+_q
        + " & folder & " + _q + "\\online_host.json" + _q+_q + " " + _q+_q+_q + " & folder & " + _q + "\\online_alive.txt" + _q+_q+_q);
    file_text_writeln(_file);
    file_text_write_string(_file, "CreateObject(" + _q + "WScript.Shell" + _q + ").Run command, 0, False");
    file_text_writeln(_file);
    file_text_close(_file);
    global.online_launcher_on = true;
    scr_online_heartbeat(true);
    // O caminho do script usa %LOCALAPPDATA% para não carregar o nome do usuário no comando
    var _marker = "\\AppData\\Local\\";
    var _at = string_pos(_marker, game_save_id);
    var _vbs = _at > 0 ? "%LOCALAPPDATA%\\" + string_delete(game_save_id, 1, _at - 1 + string_length(_marker)) + "online_start.vbs" : game_save_id + "online_start.vbs";
    if (!scr_online_run("start " + chr(34) + chr(34) + " /b wscript.exe //nologo " + chr(34) + _vbs + chr(34))) {
        global.online_launcher_on = false;
        return "Não consegui abrir o servidor automático neste computador.";
    }
    return "";
}

// Estado escrito pelo lançador: {state: "starting"|"ready"|"error", key, tunnel, tunnel_note, reason}
function scr_online_launcher_state() {
    return json_file_read("online_host.json");
}

// O lançador se encerra sozinho quando este arquivo para de ser atualizado
function scr_online_heartbeat(_force) {
    if (!variable_global_exists("online_launcher_on") || !global.online_launcher_on) return;
    if (!variable_global_exists("online_beat")) global.online_beat = -100000;
    if (!_force && current_time - global.online_beat < 5000) return;
    global.online_beat = current_time;
    var _file = file_text_open_write("online_alive.txt");
    if (_file < 0) return;
    file_text_write_string(_file, string(current_time));
    file_text_close(_file);
}

// Convite que o anfitrião envia: só o código na mesma máquina; código@endereço@chave com o túnel aberto
function scr_online_invite(_room) {
    var _host = variable_global_exists("lab_invite_host") ? global.lab_invite_host : "";
    var _key = variable_global_exists("lab_invite_key") ? global.lab_invite_key : "";
    if (_host == "" || _key == "") return string(_room);
    return string(_room) + "@" + _host + "@" + _key;
}

// Lê o convite digitado. Devolve {ok, code, host, key, error}
function scr_online_parse_invite(_text) {
    var _result = {ok: false, code: "", host: "", key: "", error: ""};
    var _first = string_pos("@", _text);
    if (_first == 0) {
        _result.code = _text;
    } else {
        _result.code = string_copy(_text, 1, _first - 1);
        var _rest = string_delete(_text, 1, _first);
        var _second = string_pos("@", _rest);
        if (_second == 0) {
            _result.error = "Convite incompleto. Copie o convite inteiro de novo.";
            return _result;
        }
        _result.host = string_copy(_rest, 1, _second - 1);
        _result.key = string_delete(_rest, 1, _second);
    }
    // O código tem 5 dígitos; o endereço só aceita letras, números, ponto e hífen; a chave tem 32 caracteres hexadecimais
    if (string_length(_result.code) != 5 || string_digits(_result.code) != _result.code) {
        _result.error = "Código inválido. Ele tem 5 números.";
        return _result;
    }
    if (_first != 0) {
        var _valid = string_length(_result.host) >= 4 && string_length(_result.key) == 32;
        for (var _char = 1; _char <= string_length(_result.host) && _valid; _char++) {
            _valid = string_pos(string_char_at(_result.host, _char), "abcdefghijklmnopqrstuvwxyz0123456789.-") > 0;
        }
        for (var _char = 1; _char <= string_length(_result.key) && _valid; _char++) {
            _valid = string_pos(string_char_at(_result.key, _char), "0123456789abcdef") > 0;
        }
        if (!_valid) {
            _result.error = "Convite inválido. Copie o convite inteiro de novo.";
            return _result;
        }
    }
    _result.ok = true;
    return _result;
}

// --- Nome do jogador e regras da partida online ---

// Enquanto digita: deixa só letras, números, espaço, hífen, ponto e sublinhado (até 16 caracteres)
function scr_online_filter_name(_text) {
    var _allowed = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -_.áàâãéêíóôõúçÁÀÂÃÉÊÍÓÔÕÚÇ";
    var _name = "";
    for (var _i = 1; _i <= string_length(_text) && string_length(_name) < 16; _i++) {
        var _char = string_char_at(_text, _i);
        if (string_pos(_char, _allowed) > 0) _name += _char;
    }
    return _name;
}

// Nome final: o mesmo filtro, sem espaços nas pontas
function scr_online_clean_name(_text) {
    var _name = scr_online_filter_name(_text);
    while (string_length(_name) > 0 && string_char_at(_name, 1) == " ") _name = string_delete(_name, 1, 1);
    while (string_length(_name) > 0 && string_char_at(_name, string_length(_name)) == " ") _name = string_delete(_name, string_length(_name), 1);
    return _name;
}

// Nome usado ao entrar numa sala: o escolhido pelo jogador ou o padrão do papel dele
function scr_online_player_name(_fallback) {
    var _name = "";
    if (variable_global_exists("settings") && variable_struct_exists(global.settings, "online_name")) _name = scr_online_clean_name(global.settings.online_name);
    return _name == "" ? _fallback : _name;
}

// Ilhas iniciais e economias que o anfitrião pode escolher para a partida (chave -> nome)
function scr_online_scenarios() {
    return [
        {key: "standard", name: "Equilibrada"},
        {key: "forest", name: "Florestal"},
        {key: "stone", name: "Rochosa"},
        {key: "fertile", name: "Fértil"},
        {key: "highlands", name: "Terras altas"}
    ];
}

function scr_online_economies() {
    return [
        {key: "free", name: "Leve"},
        {key: "classic", name: "Clássico"},
        {key: "industry", name: "Industrial"}
    ];
}

// Nome mostrado de uma chave de ilha, economia ou modificador
function scr_online_rule_name(_list, _key) {
    for (var _i = 0; _i < array_length(_list); _i++) {
        if (_list[_i].key == _key) return _list[_i].name;
    }
    return string(_key);
}
