event_inherited();

// Construção: depois de posicionada no mapa, o jogador a constrói segurando a tecla de interação ao lado dela.
// As construções de verdade (replantadora etc.) são filhas deste objeto e só definem o sprite e o que fazem pronta.
// Ordem de desenho pela base: quanto mais embaixo na tela, mais na frente (depth = -base da máscara)
depth = -bbox_bottom;

// Construção
build_time = 5 * game_get_speed(gamespeed_fps);  // Tempo para construir: 5 segundos, em frames
build_progress = 0;      // Frames de construção já feitos
is_built = false;        // true quando a construção termina
build_range = 96;        // Distância máxima do jogador para construir (o tile ao lado, contando a diagonal)
player_near = false;     // true enquanto o jogador está ao alcance
