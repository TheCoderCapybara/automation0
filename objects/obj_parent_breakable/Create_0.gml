event_inherited();
natural_resource = false;
hp_max = 100;
hp = hp_max;
health_bar_duration = 120;  // Frames em que a barra de vida fica visível após um golpe (2 s a 60 FPS)
// Ordem de desenho pela base: quanto mais embaixo na tela, mais na frente (depth = -base da máscara)
depth = -bbox_bottom;
select_start = -1;          // Instante (current_time) em que passou a ser o alvo; -1 = não está selecionado

visual_age=0;
visual_clock=0;
visual_last_hp=hp;
visual_hit=0;

// Animação de destruição: contador em quadros (-1 = vivo) e marca de réplica do convidado (não solta itens)
dying_time=-1;
lab_replica=false;
lab_breaker="";  // Conta do jogador que quebrou o recurso (cooperativo): só ele recebe os itens
