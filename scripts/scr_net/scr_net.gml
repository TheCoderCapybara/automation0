#macro A0_MOVEMENT_LAB false
#macro MovementLab:A0_MOVEMENT_LAB true

// Canal da arena. O ticket via HTTP é consumido na primeira mensagem do socket.
function NetMovementChannel() constructor {
    socket_id = -1;

    open = function() {
        socket_id = network_create_socket(network_socket_ws);
        return socket_id >= 0 && network_connect_raw_async(socket_id, "ws://127.0.0.1:8788/movement", 8788) >= 0;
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
