visual_age=min(600,visual_age+1);
visual_clock=(visual_clock+1) mod 28080;
visual_hit=max(0,visual_hit-1);
if (hp<visual_last_hp) visual_hit=12;
visual_last_hp=hp;
if (hp <= 0){
	// Sem animação de morte: o recurso some no mesmo quadro (a réplica do convidado não executa o Destroy, para não duplicar itens)
	// Os itens soltos no Destroy herdam o dono (cooperativo)
	global.lab_drop_owner = lab_breaker;
	instance_destroy(id, !lab_replica);
	global.lab_drop_owner = "";
}
