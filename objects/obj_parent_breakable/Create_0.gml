event_inherited();
hp_max = 100;
hp = hp_max;
health_bar_duration = 120;  // Frames em que a barra de vida fica visível após um golpe (2 s a 60 FPS)
depth = -50;                 // Na frente de tudo no mundo (jogador, itens...), só atrás da interface
select_start = -1;          // Instante (current_time) em que passou a ser o alvo; -1 = não está selecionado
