// Solta os troncos no primeiro quadro da animação de queda, sem esperar o fim dela
// (os itens herdam o dono do golpe, no cooperativo; a réplica do convidado não solta nada)
if (hp <= 0 && !drops_done && !lab_replica) {
    drops_done = true;
    global.lab_drop_owner = lab_breaker;
    // Solta de 3 a 5 troncos em posições aleatórias num raio de 32 pixels
    var _extra = instance_exists(obj_game) ? obj_game.upgrade_level("lumberjack") : 0;
    repeat (irandom_range(3, 5) + _extra) {
        var angle = random(360);
        var dist = random(32);
        instance_create_layer(x + lengthdir_x(dist, angle), y + lengthdir_y(dist, angle), "Instances", obj_log);
    }
    global.lab_drop_owner = "";
}
event_inherited();