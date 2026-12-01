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
