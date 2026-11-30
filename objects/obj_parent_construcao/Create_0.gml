// Construções usam a grade de 32x32; não centraliza no tile de terreno de 64x64
// O posicionamento já passa o centro da área ocupada e suas dimensões
if (!variable_instance_exists(id, "grid_w")) grid_w = 1;
if (!variable_instance_exists(id, "grid_h")) grid_h = 1;

// Ajusta sprite e máscara de colisão à área da construção
image_xscale = grid_w * 32 / sprite_width;
image_yscale = grid_h * 32 / sprite_height;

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

// Vida da construção
hp_max = 100;
hp = hp_max;
health_bar_duration = 120;
select_start = -1;
