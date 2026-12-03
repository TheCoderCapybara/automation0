if (gate_status == "start") {
    if (gate_mode == 0) {
        gate_socket = network_create_socket(network_socket_ws);
        gate_connect_started = current_time;
        if (gate_socket < 0 || network_connect_raw_async(gate_socket, "ws://127.0.0.1:8789/ws", 8789) < 0) {
            gate_log("FALHA ao iniciar conexão");
            gate_finish_transport();
        } else gate_status = "connect";
    } else gate_status = "send";
} else if (gate_status == "send") {
    gate_send();
} else if (gate_status == "connect" && current_time - gate_connect_started >= 10000) {
    gate_log("FALHA timeout na conexão");
    gate_finish_transport();
} else if (gate_status == "ws" && current_time - gate_started >= 10000) {
    gate_log("FALHA timeout no eco de " + string(gate_size) + " bytes");
    gate_release_buffers();
    gate_finish_transport();
} else if (gate_request >= 0 && current_time - gate_started >= 10000) {
    // A requisição assíncrona ainda pode usar os buffers até seu callback final.
    gate_log("FALHA timeout HTTP de " + string(gate_size) + " bytes");
    gate_cleanup_request = gate_request;
    gate_request = -1;
    gate_finish_transport();
}
