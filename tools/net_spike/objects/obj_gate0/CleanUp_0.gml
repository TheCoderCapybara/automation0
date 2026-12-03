gate_close_socket();
// Se a janela for fechada durante HTTP, o runner encerra junto com os buffers.
if (gate_request < 0 && gate_cleanup_request < 0) gate_release_buffers();
