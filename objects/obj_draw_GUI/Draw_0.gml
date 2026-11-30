// Posicionando uma construção: o tile escolhido e o sprite da construção, no mapa
if (placing_type == "") exit;

var half_w = placing_w * placing_tile / 2;
var half_h = placing_h * placing_tile / 2;

// Verde se dá para construir ali, vermelho se não
draw_set_alpha(0.35);
draw_set_color(placing_valid ? c_lime : c_red);
draw_rectangle(placing_x - half_w, placing_y - half_h, placing_x + half_w - 1, placing_y + half_h - 1, false);

// Marca cada célula ocupada com o sprite de seleção, ajustado à grade
draw_set_alpha(1);
for (var gy = placing_y - half_h; gy < placing_y + half_h; gy += placing_tile) {
    for (var gx = placing_x - half_w; gx < placing_x + half_w; gx += placing_tile) {
        draw_sprite_stretched(spr_select, 0, gx, gy, placing_tile, placing_tile);
    }
}

// Sprite da construção, meio transparente
var building_sprite = object_get_sprite(building_objects[$ placing_type]);
if (building_sprite != -1) {
    draw_set_alpha(0.6);
    draw_set_color(c_white);
    draw_sprite(building_sprite, 0, placing_x, placing_y);
}

draw_set_alpha(1);
draw_set_color(c_white);

// Direção das portas durante o posicionamento (R)
draw_arrow(placing_x,placing_y,placing_x+lengthdir_x(14,placing_angle),placing_y+lengthdir_y(14,placing_angle),5);
