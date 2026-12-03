// Movimento
spd = 5;       // Velocidade máxima (pixels por frame)
acc = 0.5;     // Aceleração ao segurar uma direção (pixels por frame²)
dec_h = 1;     // Desaceleração horizontal ao soltar as teclas (2 * acc)
dec_v = 0.5;   // Desaceleração vertical ao soltar as teclas (1 * acc)
hspd = 0;      // Velocidade horizontal atual
vspd = 0;      // Velocidade vertical atual

/// Diz se a máscara de colisão, com a origem em (_x, _y), está toda sobre a grama (testa os 4 cantos da máscara).
/// Assim o jogador não sai da ilha nem pisa no mar
is_on_land = function(_x, _y) {
    // Cantos da máscara em relação à origem
    var left = bbox_left - x;
    var right = bbox_right - x;
    var top = bbox_top - y;
    var bottom = bbox_bottom - y;

    return (position_meeting(_x + left, _y + top, obj_chao_grama) || position_meeting(_x + left, _y + top, obj_chao_jangada))
        && (position_meeting(_x + right, _y + top, obj_chao_grama) || position_meeting(_x + right, _y + top, obj_chao_jangada))
        && (position_meeting(_x + left, _y + bottom, obj_chao_grama) || position_meeting(_x + left, _y + bottom, obj_chao_jangada))
        && (position_meeting(_x + right, _y + bottom, obj_chao_grama) || position_meeting(_x + right, _y + bottom, obj_chao_jangada));
};

/// Diz se a máscara de colisão, com a origem em (_x, _y), bate em uma construção, na caixa de venda ou em um recurso
is_blocked = function(_x, _y) {
    return place_meeting(_x, _y, obj_parent_construcao)
        || place_meeting(_x, _y, obj_sell_box)
        || place_meeting(_x, _y, obj_parent_breakable);
};

// Combate (usado por obj_mouse)
dmg = 20;              // Dano por golpe
range = 224;           // Alcance do golpe em pixels
attack_cooldown = 40;  // Frames entre golpes

// Animação: 5 direções (a esquerda é o espelho da direita)
// 0 = baixo, 1 = diagonal direita baixo, 2 = direita, 3 = diagonal direita cima, 4 = cima
// Parado usa o spr_player (um frame por direção); andando usa o spr_player_running da direção
running_sprites = [spr_player_running1, spr_player_running2, spr_player_running3, spr_player_running4, spr_player_running5];
facing_frame = 0;   // Direção para onde o jogador olha
is_running = false; // true enquanto o jogador aperta uma tecla de movimento
mask_index = spr_player;  // A colisão não muda com o sprite de corrida
image_speed = 0;
image_index = 0;

// Entrada normalizada do ator. A rede poderá preencher estes eixos sem copiar a física.
native_remote_control = false;
native_replica = false;
native_move_x = 0;
native_move_y = 0;
native_set_input = function(_dx,_dy) {
    native_move_x = clamp(round(_dx),-1,1);
    native_move_y = clamp(round(_dy),-1,1);
};
native_animate = function(move_x,move_y) {
    // Espelha o sprite conforme a direção horizontal
    if (move_x != 0) {
        image_xscale = move_x;
    }

    // Direção para onde o jogador olha (parado, continua olhando para onde estava)
    if (move_x != 0 || move_y != 0) {
        if (move_x == 0) {
            facing_frame = (move_y > 0) ? 0 : 4;  // Baixo ou cima
        } else if (move_y == 0) {
            facing_frame = 2;                      // Direita (ou esquerda, espelhada)
        } else {
            facing_frame = (move_y > 0) ? 1 : 3;  // Diagonal baixo ou cima
        }
    }

    // Corre enquanto aperta uma tecla de movimento; parado, mostra o frame da direção
    var is_pressing = (move_x != 0 || move_y != 0);
    if (is_pressing) {
        sprite_index = running_sprites[facing_frame];
        image_speed = 1;
        if (!is_running) {
            image_index = 0;  // Começa a corrida do primeiro frame
        }
    } else {
        sprite_index = spr_player;
        image_speed = 0;
        image_index = facing_frame;
    }
    is_running = is_pressing;
};

native_movement_step = function(move_x,move_y) {
    native_animate(move_x,move_y);
    // Acelera até a velocidade desejada; sem entrada, o alvo é 0 (desacelera)
    var max_spd = spd;
    if (instance_exists(obj_game)) max_spd = min(10,spd*obj_game.upgrade_factor("movement",0.1));
    hspd = approach(hspd, move_x * max_spd, (move_x != 0) ? acc : dec_h);
    vspd = approach(vspd, move_y * max_spd, (move_y != 0) ? acc : dec_v);

    // Na diagonal, limita a velocidade total para não passar de spd
    var total_spd = point_distance(0, 0, hspd, vspd);
    if (total_spd > max_spd) {
        hspd *= max_spd / total_spd;
        vspd *= max_spd / total_spd;
    }

    // Não sai da ilha (a máscara inteira fica sobre grama) e não atravessa construções, a caixa de venda nem recursos.
    // Cada eixo é testado separado, então o jogador desliza pela borda e pelas paredes em vez de travar.
    // Se algo foi colocado em cima do jogador, ele pode sair de dentro dele
    var inside_building = is_blocked(x, y);

    if (is_on_land(x + hspd, y) && (inside_building || !is_blocked(x + hspd, y))) {
        x += hspd;
    } else {
        hspd = 0;
    }

    if (is_on_land(x, y + vspd) && (inside_building || !is_blocked(x, y + vspd))) {
        y += vspd;
    } else {
        vspd = 0;
    }

    // Mantém o jogador dentro da sala
    x = clamp(x, 0, room_width);
    y = clamp(y, 0, room_height);

    // Ordem de desenho pela base: quanto mais embaixo na tela, mais na frente (depth = -base da máscara)
    depth = -bbox_bottom;

};
