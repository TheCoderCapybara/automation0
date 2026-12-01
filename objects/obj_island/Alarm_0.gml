// Continuar o último jogo: recria o mundo salvo em vez de gerar uma ilha nova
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
        save_apply(save_data);
        continued = true;
    }
    global.continue_game = false;
}

// Mundo novo: define a seed e gera a ilha
if (!continued) {
    // Na primeira vez do jogo (sem passar pelo menu), sorteia uma seed
    if (!variable_global_exists("world_seed")) {
        randomize();
        global.world_seed = irandom_range(1, 999999999);
    }

    // Gera a ilha com a seed do mundo
    generate_island(global.world_seed);

    // Recursos iniciais: o primeiro dia começa com madeira e pedra acessíveis.
    if (instance_exists(obj_spawner)) {
        var scenario = instance_exists(obj_game) ? obj_game.starting_scenario : "standard";
        var trees = scenario == "forest" ? 3 : (scenario == "stone" ? 1 : 2);
        repeat (trees) obj_spawner.spawn_resource(obj_tree);
        repeat (4-trees) obj_spawner.spawn_resource(obj_rock);
    }

    // Primeiro save do mundo, para o botão Continuar já funcionar
    save_game();
}
