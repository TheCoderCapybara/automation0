// Continuar o mundo do slot ativo: nunca gerar uma ilha sobre um save inválido.
var continued = false;
if (variable_global_exists("continue_game") && global.continue_game) {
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
            continued = true;
        } catch (_load_error) {
            // Nunca permitir que uma reconstrução parcial substitua o arquivo.
            show_debug_message("Falha ao restaurar save: " + string(_load_error));
            continued = false;
        }
    }
    global.continue_game = false;
    if (continued && instance_exists(obj_game)) { obj_game.land_rebuild(); obj_game.world_ready = true; }
    if (!continued) {
        global.save_menu_error = "Não foi possível carregar o mundo selecionado. Nenhum arquivo foi sobrescrito.";
        room_goto(rm_menu);
        exit;
    }
}

// Mundo novo: define a seed e gera a ilha
if (!continued) {
    // Na primeira vez do jogo (sem passar pelo menu), sorteia uma seed
    if (!variable_global_exists("world_seed")) {
        randomize();
        global.world_seed = irandom_range(1, 999999999);
    }

    // Gera a ilha com a seed do mundo
    if (instance_exists(obj_game) && instance_exists(obj_player)) {
        var col = floor(obj_player.x/512);
        var row = floor(obj_player.y/512);
        obj_game.land_create(col,row);
        obj_player.x = col*512+256;
        obj_player.y = row*512+256;
        start_tile_x = floor(obj_player.x/64);
        start_tile_y = floor(obj_player.y/64);
        place_sell_box();
        if (instance_exists(obj_camera)) { obj_camera.x = obj_player.x; obj_camera.y = obj_player.y; }
    } else generate_island(global.world_seed);

    // Recursos iniciais: o primeiro dia começa com madeira e pedra acessíveis.
    if (instance_exists(obj_spawner)) {
        var scenario = instance_exists(obj_game) ? obj_game.starting_scenario : "standard";
        var trees = scenario == "forest" ? 3 : (scenario == "stone" ? 1 : 2);
        repeat (trees) obj_spawner.spawn_resource(obj_tree);
        repeat (4-trees) obj_spawner.spawn_resource(obj_rock);
    }

    // O mundo só aceita save depois que todos os elementos foram criados.
    if (instance_exists(obj_game)) obj_game.world_ready = true;
    save_game();
}
