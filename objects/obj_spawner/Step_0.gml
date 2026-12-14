// No cooperativo, só o anfitrião gera recursos; o convidado recebe os novos pelo estado do mundo
if (scr_lab_guest()) exit;
if (!instance_exists(obj_game) || !obj_game.world_ready || obj_game.state!="playing" || array_length(obj_game.pending_upgrades)>0) exit;
var _sector=get_sector();
if (_sector==undefined || !_sector.owned) exit;
resource_max=obj_game.land_spawn_limit();
// Cada canal (recursos, comida e animais) tem vaga, relógio e sorteio próprios
var _channels=["resource","food","animal"];
var _timer_names=["spawn_timer","food_timer","animal_timer"];
for (var _c=0;_c<3;_c++) {
    var _channel=_channels[_c];
    if (!channel_active(_channel)) continue;
    var _count=get_channel_count(_channel);
    if (_count>=channel_max(_channel)) { variable_instance_set(id,_timer_names[_c],0); continue; }
    var _timer=variable_instance_get(id,_timer_names[_c])+1;
    var _needed=get_spawn_interval(_count,_channel)*frames_per_second;
    if (_timer>=_needed) {
        if (spawn_resource(pick_resource_object(_channel))) {
            _timer=0;
            // Marca o recurso para o estado do mundo enviar ao convidado
            if (scr_lab_world_active() && instance_exists(last_spawned)) last_spawned.lab_spawned=true;
        } else {
            _timer=max(0,_needed-retry_delay*frames_per_second);
        }
    }
    variable_instance_set(id,_timer_names[_c],_timer);
}
