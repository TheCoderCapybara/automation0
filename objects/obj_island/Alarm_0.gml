// Continuar o último jogo: recria o mundo salvo em vez de gerar uma ilha nova
var continued = false;
if (variable_global_exists("continue_game") && global.continue_game) {
    var save_data = save_read();
    if (save_data != undefined) {
        save_apply(save_data);
        // Mantém a caixa exatamente onde estava, inclusive após expansão futura.
        var box = instance_find(obj_sell_box,0);
        if (box != noone && variable_struct_exists(save_data,"sell_box") && is_struct(save_data.sell_box)) {
            box.x = save_data.sell_box.x;
            box.y = save_data.sell_box.y;
            box.depth = -box.bbox_bottom;
        } else place_sell_box();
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

    // Primeiro save do mundo, para o botão Continuar já funcionar
    save_game();
}
