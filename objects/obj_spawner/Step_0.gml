// No cooperativo, só o anfitrião gera recursos; o convidado recebe os novos pelo estado do mundo
if (scr_lab_guest()) exit;
if (!instance_exists(obj_game) || !obj_game.world_ready || obj_game.state!="playing" || array_length(obj_game.pending_upgrades)>0) exit;
var _sector=get_sector();
if (_sector==undefined || !_sector.owned) exit;
resource_max=obj_game.land_spawn_limit();
var _count=get_resource_count();
if (_count>=resource_max) { spawn_timer=0; exit; }
spawn_timer+=1;
var _needed=get_spawn_interval(_count)*frames_per_second;
if (spawn_timer>=_needed) {
    if (spawn_resource(pick_resource_object())) {
        spawn_timer=0;
        // Marca o recurso para o estado do mundo enviar ao convidado
        if (scr_lab_world_active() && instance_exists(last_spawned)) last_spawned.lab_spawned=true;
    }
    else spawn_timer=max(0,_needed-retry_delay*frames_per_second);
}
