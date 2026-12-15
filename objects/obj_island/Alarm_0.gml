// Continuar o mundo do slot ativo: nunca gerar uma ilha sobre um save inválido.
var continued = false;
var _lab_world = scr_lab_world_active();
// No cooperativo, só o anfitrião continua um mundo salvo (global.lab_continue)
var _continue_lab = _lab_world && variable_global_exists("lab_continue") && global.lab_continue;
if ((!_lab_world || _continue_lab) && variable_global_exists("continue_game") && global.continue_game) {
    var save_data = save_read();
    if (save_data != undefined) {
        // Remove a caixa inicial da sala; o save é a fonte de verdade.
        with (obj_sell_box) {
            unregister_ports();
            unregister_footprint();
            instance_destroy();
        }
        try {
            save_apply(save_data);
            if (instance_exists(obj_game)) {
                var saved_owned = undefined;
                if (save_data[$ "land_layout_version"] == 2) saved_owned = save_data[$ "land_owned_ids"];
                obj_game.land_rebuild(saved_owned);
                obj_game.land_restore_spawners(save_data);
                obj_game.world_ready = true;
                continued = true;
            }
        } catch (_load_error) {
            // Nunca permitir que uma reconstrução parcial substitua o arquivo.
            show_debug_message("Falha ao restaurar save: " + string(_load_error));
            continued = false;
        }
    }
    global.continue_game = false;
    // O laboratório espera o ponto inicial para ligar o avatar ao jogador restaurado
    if (continued && _lab_world && instance_exists(obj_player)) {
        start_tile_x = floor(obj_player.x/64);
        start_tile_y = floor(obj_player.y/64);
    }
    if (!continued) {
        global.save_menu_error = "Não foi possível carregar o mundo selecionado. Nenhum arquivo foi sobrescrito.";
        room_goto(rm_menu);
        exit;
    }
}

// Mundo novo: define a seed e gera a ilha
if (!continued) {
    // Na primeira vez do jogo (sem passar pelo menu), sorteia uma seed
    if (!_lab_world && !variable_global_exists("world_seed")) {
        randomize();
        global.world_seed = irandom_range(1, 999999999);
    }

    // Gera o arquipélago inteiro como dados; instancia apenas a ilha inicial.
    if (!instance_exists(obj_game) || !instance_exists(obj_player)) exit;
    // O mundo online também registra a seed em world_seed: o save e a tela de fim de jogo leem essa variável
    if (_lab_world) global.world_seed = global.lab_world_seed;
    var _seed = _lab_world ? global.lab_world_seed : global.world_seed;
    obj_game.land_generate(_seed);
    var starter = obj_game.land_get(obj_game.land_start_col,obj_game.land_start_row);
    obj_game.land_create(starter.col,starter.row);
    obj_player.x = starter.spawn_x;
    obj_player.y = starter.spawn_y;
    start_tile_x = floor(obj_player.x/64);
    start_tile_y = floor(obj_player.y/64);
    place_sell_box();
    if (instance_exists(obj_camera)) {
        obj_camera.x = obj_player.x;
        obj_camera.y = obj_player.y;
    }

    // Distribuição inicial reprodutível; eventos futuros usam RNG normal.
    random_set_seed(1+(abs(floor(_seed)) mod 2147483646));
    // Recursos iniciais: o primeiro dia começa com madeira e pedra acessíveis.
    if (starter.spawner!=undefined && instance_exists(starter.spawner)) {
        var _starter_spawner=starter.spawner;
        var scenario = instance_exists(obj_game) ? obj_game.starting_scenario : "standard";
        var trees = scenario == "forest" ? 3 : (scenario == "stone" ? 1 : 2);
        repeat (trees) _starter_spawner.spawn_resource(obj_tree);
        repeat (4-trees) _starter_spawner.spawn_resource(obj_rock);
    }

    // A sessão de teste usa o terreno e a colisão normais, com o relógio e os saves desativados.
    if (_lab_world) {
        randomize();
        // Mundo novo online: libera relógio, geração natural e máquinas (o salvamento é do cooperativo)
        if (instance_exists(obj_game)) obj_game.world_ready = true;
        exit;
    }

    // Kit inicial material (não dinheiro): acelera a primeira linha sem alterar a escolha da ilha.
    scr_inventory_starting_kit();
    randomize();

    // O mundo só aceita save depois que todos os elementos foram criados.
    if (instance_exists(obj_game)) obj_game.world_ready = true;
    if (!save_game() && instance_exists(obj_game)) obj_game.show_notice("Não foi possível salvar o mundo");
}
