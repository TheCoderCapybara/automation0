event_inherited();
hp_max = 100;
hp = hp_max;
health_bar_duration = 120;  // Frames em que a barra de vida fica visível após um golpe (2 s a 60 FPS)
depth = 95;                  // Prioridade de desenho muito baixa: atrás de tudo no mundo (e do jogador, depth 90), só na frente do chão (depth 100)
select_start = -1;          // Instante (current_time) em que passou a ser o alvo; -1 = não está selecionado
