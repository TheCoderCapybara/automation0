// Executa cada tamanho e formato antes e depois de abrir uma nova conexão.
gate_mode = 0;
gate_round = 0;
gate_case = 0;
gate_status = "start";
gate_results = [];
gate_base = "http://127.0.0.1:8789";
gate_socket = -1;
gate_request = -1;
gate_tx = -1;
gate_rx = -1;
gate_cleanup_request = -1;
gate_started = 0;
gate_connect_started = 0;
gate_size = 0;
gate_binary = false;
gate_text = "";

gate_log = function(_detail) {
    var _line = "A0 GATE0 " + (gate_mode == 0 ? "T1 WS" : "T2 HTTP") + " rodada " + string(gate_round + 1) + " " + _detail;
    array_push(gate_results, _line);
    show_debug_message(_line);
};

gate_close_socket = function() {
    if (gate_socket >= 0) network_destroy(gate_socket);
    gate_socket = -1;
};

gate_release_buffers = function() {
    if (gate_tx >= 0) buffer_delete(gate_tx);
    if (gate_rx >= 0) buffer_delete(gate_rx);
    gate_tx = -1;
    gate_rx = -1;
};

gate_finish_transport = function() {
    gate_close_socket();
    gate_round = 0;
    gate_case = 0;
    gate_mode += 1;
    gate_status = gate_mode == 2 ? "done" : "start";
    if (gate_mode == 2) show_debug_message("A0 GATE0 FIM");
};

gate_finish_case = function(_ok, _detail) {
    var _label = (gate_binary ? "binário " : "texto ") + string(gate_size) + " bytes";
    gate_log(_label + (_ok ? " OK " : " FALHA ") + string(current_time - gate_started) + " ms " + _detail);
    gate_release_buffers();
    gate_request = -1;
    gate_case += 1;
    gate_status = "send";
    if (gate_case < 4) return;
    gate_case = 0;
    gate_round += 1;
    gate_close_socket();
    if (gate_round == 2) gate_finish_transport();
    else gate_status = "start";
};

// Compara todos os bytes, inclusive zeros no padrão binário.
gate_matches = function(_buffer, _length) {
    if (_length != gate_size) return false;
    for (var _i = 0; _i < gate_size; _i++) {
        if (buffer_peek(_buffer, _i, buffer_u8) != buffer_peek(gate_tx, _i, buffer_u8)) return false;
    }
    return true;
};

gate_http = function(_path, _verb, _mime, _body) {
    var _headers = ds_map_create();
    _headers[? "Content-Type"] = _mime;
    gate_request = http_request(gate_base + _path, _verb, _headers, _body);
    ds_map_destroy(_headers);
    if (gate_request < 0) gate_finish_case(false, "requisição não iniciada");
};

gate_send = function() {
    gate_binary = gate_case >= 2;
    gate_size = (gate_case mod 2 == 0) ? 1024 : 102400;
    gate_started = current_time;
    gate_tx = buffer_create(gate_size + 1, buffer_fixed, 1);
    if (gate_binary) {
        for (var _i = 0; _i < gate_size; _i++) buffer_write(gate_tx, buffer_u8, (_i * 31 + gate_round * 13) mod 256);
    } else {
        gate_text = "á" + string_repeat(gate_round == 0 ? "a" : "b", gate_size - 2);
        buffer_write(gate_tx, buffer_string, gate_text);
    }
    if (gate_mode == 0) {
        gate_status = "ws";
        var _format = gate_binary ? network_send_binary : network_send_text;
        if (network_send_raw(gate_socket, gate_tx, gate_size, _format) < 0) gate_finish_case(false, "envio recusado");
    } else if (gate_binary) {
        gate_status = "post";
        buffer_set_used_size(gate_tx, gate_size);
        gate_http("/binary", "POST", "application/octet-stream", gate_tx);
    } else {
        gate_status = "text";
        gate_http("/text", "POST", "application/json", json_stringify({value: gate_text}));
    }
};
