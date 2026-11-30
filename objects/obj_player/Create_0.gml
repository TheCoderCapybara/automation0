// Movimento
spd = 5;       // Velocidade máxima (pixels por frame)
acc = 0.5;     // Aceleração ao segurar uma direção (pixels por frame²)
dec_h = 1;     // Desaceleração horizontal ao soltar as teclas (2 * acc)
dec_v = 0.5;   // Desaceleração vertical ao soltar as teclas (1 * acc)
hspd = 0;      // Velocidade horizontal atual
vspd = 0;      // Velocidade vertical atual

// Corpo: área, em volta da origem, que precisa ficar toda sobre a grama (o jogador não pisa no mar).
// Não usa a máscara de colisão, que é maior e fica deslocada em relação ao corpo desenhado
body_half_width = 10;  // Metade da largura do corpo
body_top = -26;        // Topo do corpo (acima da origem)
body_bottom = 25;      // Base do corpo (abaixo da origem)

/// Diz se o corpo, com a origem em (_x, _y), está todo sobre a grama (testa os 4 cantos do corpo)
is_on_land = function(_x, _y) {
    return position_meeting(_x - body_half_width, _y + body_top, obj_chao_grama)
        && position_meeting(_x + body_half_width, _y + body_top, obj_chao_grama)
        && position_meeting(_x - body_half_width, _y + body_bottom, obj_chao_grama)
        && position_meeting(_x + body_half_width, _y + body_bottom, obj_chao_grama);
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
