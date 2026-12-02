// A expansão e as melhorias sustentam mais recursos naturais.
resource_max = scr_current_island_rules().base_capacity;
wild_capacity=0;
if (instance_exists(obj_game)) {
    if (!obj_game.world_ready) exit;
    // Recalcula a área acessível apenas quando uma ilha ou ponte muda a topologia.
    if (reachable_revision != obj_game.land_topology_revision) {
        reachable_area = array_length(reachable_grass());
        reachable_revision = obj_game.land_topology_revision;
    }
    resource_max += floor(max(0,reachable_area-obj_game.land_start_area)/16) + obj_game.upgrade_level("capacity")*2;
    if (obj_game.tech_has("animals")) wild_capacity += obj_game.starting_scenario=="fertile"?12:9;
    if (obj_game.tech_has("plants")) wild_capacity += obj_game.starting_scenario=="fertile"?6:3;
    if (obj_game.tech_has("small_ores")) wild_capacity += obj_game.starting_scenario=="highlands"?6:3;
    resource_max+=wild_capacity;
}

// Quantos recursos existem agora (todos os tipos juntos)
var resource_count = get_resource_count();

if (resource_count < resource_max) {
    // Conta o tempo desde o último recurso gerado
    spawn_timer += 1;

    // O intervalo é recalculado todo frame, então acompanha o número de recursos
    var needed_frames = get_spawn_interval(resource_count) * frames_per_second;

    // Quando o tempo passa do necessário, sorteia o tipo e tenta gerar
    if (spawn_timer >= needed_frames) {
        if (spawn_resource(pick_resource_object())) {
            spawn_timer = 0;
        } else {
            // Sem tile livre: tenta de novo em instantes
            spawn_timer = needed_frames - retry_delay * frames_per_second;
        }
    }
} else {
    // Ilha cheia: o contador recomeça quando faltar um recurso
    spawn_timer = 0;
}
