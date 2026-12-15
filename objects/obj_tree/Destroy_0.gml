// Se a árvore sumiu sem cair (os troncos ainda não foram soltos), solta agora
if (!drops_done) {
    // Solta de 3 a 5 troncos em posições aleatórias num raio de 32 pixels
    var _extra = instance_exists(obj_game) ? obj_game.upgrade_level("lumberjack") : 0;
    repeat (irandom_range(3, 5)+_extra) {
        var angle = random(360);
        var dist = random(32);
        instance_create_layer(x + lengthdir_x(dist, angle), y + lengthdir_y(dist, angle), "Instances", obj_log);
    }
}
