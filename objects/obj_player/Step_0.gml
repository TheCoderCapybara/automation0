// Teclas de movimento (configuráveis no menu de configurações)
var controls = global.settings.controls;

// Entrada (-1, 0 ou 1 em cada eixo; teclas opostas se cancelam)
var move_x = keyboard_check(controls.right) - keyboard_check(controls.left);
var move_y = keyboard_check(controls.down) - keyboard_check(controls.up);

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

// Acelera até a velocidade desejada; sem entrada, o alvo é 0 (desacelera)
hspd = approach(hspd, move_x * spd, (move_x != 0) ? acc : dec_h);
vspd = approach(vspd, move_y * spd, (move_y != 0) ? acc : dec_v);

// Na diagonal, limita a velocidade total para não passar de spd
var total_spd = point_distance(0, 0, hspd, vspd);
if (total_spd > spd) {
    hspd *= spd / total_spd;
    vspd *= spd / total_spd;
}

// Não pisa no mar: o ponto dos pés (centro da base da máscara) precisa ficar sobre grama.
// Cada eixo é testado separado, então o jogador desliza pela borda da ilha em vez de travar
var feet_offset_x = (bbox_left + bbox_right) / 2 - x;
var feet_offset_y = bbox_bottom - 4 - y;

if (position_meeting(x + hspd + feet_offset_x, y + feet_offset_y, obj_chao_grama)) {
    x += hspd;
} else {
    hspd = 0;
}

if (position_meeting(x + feet_offset_x, y + vspd + feet_offset_y, obj_chao_grama)) {
    y += vspd;
} else {
    vspd = 0;
}

// Mantém o jogador dentro da sala
x = clamp(x, 0, room_width);
y = clamp(y, 0, room_height);
