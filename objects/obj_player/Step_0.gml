if (native_replica) exit;

// A compra de ilhas não deixa o jogador mover-se atrás da tela modal.
if (!native_remote_control && instance_exists(obj_draw_GUI) && obj_draw_GUI.land_mode) {
    hspd = 0;
    vspd = 0;
    native_movement_step(0,0);
    exit;
}

// Teclas de movimento (configuráveis no menu de configurações)
var controls = global.settings.controls;

// Entrada (-1, 0 ou 1 em cada eixo; teclas opostas se cancelam)
var move_x = keyboard_check(controls.right) - keyboard_check(controls.left);
var move_y = keyboard_check(controls.down) - keyboard_check(controls.up);

if (native_remote_control) {
    move_x = native_move_x;
    move_y = native_move_y;
}
native_movement_step(move_x,move_y);
