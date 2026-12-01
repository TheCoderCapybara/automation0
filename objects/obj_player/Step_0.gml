// A compra de ilhas não deixa o jogador mover-se atrás da tela modal.
if (instance_exists(obj_draw_GUI) && obj_draw_GUI.land_mode) {
    hspd = 0;
    vspd = 0;
    exit;
}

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
