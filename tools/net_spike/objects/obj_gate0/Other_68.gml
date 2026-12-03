if (gate_mode != 0 || gate_socket < 0 || async_load[? "id"] != gate_socket) exit;
var _event = async_load[? "type"];
if (gate_status == "connect" && _event == network_type_non_blocking_connect) {
    if (async_load[? "succeeded"] == 1) {
        gate_log("conexão OK " + string(current_time - gate_connect_started) + " ms");
        gate_status = "send";
    } else {
        gate_log("FALHA conexão recusada");
        gate_finish_transport();
    }
} else if (gate_status == "ws" && _event == network_type_data) {
    var _format = gate_binary ? network_send_binary : network_send_text;
    var _valid = async_load[? "message_type"] == _format
        && gate_matches(async_load[? "buffer"], async_load[? "size"]);
    gate_finish_case(_valid, _valid ? "" : "tamanho, formato ou conteúdo divergente");
}
