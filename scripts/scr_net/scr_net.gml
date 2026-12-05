#macro A0_MOVEMENT_LAB false
#macro MovementLab:A0_MOVEMENT_LAB true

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
