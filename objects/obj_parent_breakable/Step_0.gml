visual_age=min(600,visual_age+1);
visual_clock=(visual_clock+1) mod 28080;
visual_hit=max(0,visual_hit-1);
if (hp<visual_last_hp) visual_hit=12;
visual_last_hp=hp;
if (hp <= 0){
	// Toca a animação de destruição e só depois remove o recurso (a réplica do convidado não executa o Destroy, para não duplicar itens)
	if (dying_time < 0) dying_time = 0;
	dying_time += 1;
	if (dying_time >= 16) {
		// Os itens soltos no Destroy herdam o dono (cooperativo)
		global.lab_drop_owner = lab_breaker;
		instance_destroy(id, !lab_replica);
		global.lab_drop_owner = "";
	}
}