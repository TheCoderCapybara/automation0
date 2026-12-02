if (!instance_exists(obj_game) || !obj_game.world_ready || obj_game.state!="playing" || array_length(obj_game.pending_upgrades)>0) exit;
var _sector=get_sector();
if (_sector==undefined || !_sector.owned) exit;
resource_max=obj_game.land_spawn_limit();
var _count=get_resource_count();
if (_count>=resource_max) { spawn_timer=0; exit; }
spawn_timer+=1;
var _needed=get_spawn_interval(_count)*frames_per_second;
if (spawn_timer>=_needed) {
    if (spawn_resource(pick_resource_object())) spawn_timer=0;
    else spawn_timer=max(0,_needed-retry_delay*frames_per_second);
}
