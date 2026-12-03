var _id = async_load[? "id"];
var _status = async_load[? "status"];
if (_status == 1) exit;
if (gate_cleanup_request >= 0 && _id == gate_cleanup_request) {
    gate_release_buffers();
    gate_cleanup_request = -1;
    exit;
}
if (gate_request < 0 || _id != gate_request) exit;
if (_status != 0 || async_load[? "http_status"] != 200) {
    gate_finish_case(false, "status HTTP ou de transporte divergente");
    exit;
}
try {
    if (gate_status == "get") {
        var _valid = gate_matches(gate_rx, real(async_load[? "result"]));
        gate_finish_case(_valid, _valid ? "" : "binário divergente");
    } else {
        var _reply = json_parse(async_load[? "result"]);
        if (gate_status == "text") {
            var _valid = is_struct(_reply) && _reply[$ "value"] == gate_text;
            gate_finish_case(_valid, _valid ? "" : "texto divergente");
        } else if (is_struct(_reply) && is_string(_reply[$ "key"]) && string_length(_reply.key) == 36) {
            gate_rx = buffer_create(gate_size, buffer_fixed, 1);
            gate_status = "get";
            gate_http("/binary/" + _reply.key, "GET", "application/octet-stream", gate_rx);
        } else gate_finish_case(false, "chave de leitura ausente");
    }
} catch (_error) {
    gate_finish_case(false, "resposta não pôde ser interpretada");
}
