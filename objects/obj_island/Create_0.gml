// O planejamento procedural está no controlador obj_game.
// A criação de instâncias começa após a inicialização de toda a sala.
tile_size = 64;
start_tile_x = -1;
start_tile_y = -1;
alarm[0] = 1;

/// Coloca a caixa de venda no tile de terra mais próximo do centro da ilha (a média das posições dos tiles),
/// sem usar o tile onde o jogador começa. Depende só dos tiles, então dá o mesmo resultado ao continuar um jogo salvo
place_sell_box = function() {
    var box = instance_find(obj_sell_box, 0);
    var tile_total = instance_number(obj_chao_grama);
    if (box == noone || tile_total == 0) {
        return;
    }

    // Centro da ilha: média dos centros dos tiles de grama
    var sum_x = 0;
    var sum_y = 0;
    for (var i = 0; i < tile_total; i++) {
        var tile = instance_find(obj_chao_grama, i);
        sum_x += tile.x + tile_size / 2;
        sum_y += tile.y + tile_size / 2;
    }
    var island_center_x = sum_x / tile_total;
    var island_center_y = sum_y / tile_total;

    // Tile mais próximo desse centro (em empate, vale o primeiro)
    var best_distance = infinity;
    var best_x = box.x;
    var best_y = box.y;
    for (var i = 0; i < tile_total; i++) {
        var tile = instance_find(obj_chao_grama, i);

        // Pula o tile onde o jogador começa
        if (floor(tile.x / tile_size) == start_tile_x && floor(tile.y / tile_size) == start_tile_y) {
            continue;
        }

        var tile_center_x = tile.x + tile_size / 2;
        var tile_center_y = tile.y + tile_size / 2;
        var tile_distance = point_distance(tile_center_x, tile_center_y, island_center_x, island_center_y);
        if (tile_distance < best_distance) {
            best_distance = tile_distance;
            best_x = tile_center_x;
            best_y = tile_center_y;
        }
    }

    box.unregister_ports();
    box.unregister_footprint();
    box.x = best_x;
    box.y = best_y;
    box.register_footprint();
    box.depth = -box.bbox_bottom;  // A ordem de desenho acompanha a nova posição
};
