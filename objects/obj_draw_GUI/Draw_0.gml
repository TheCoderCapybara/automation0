// Posicionando uma construção: o tile escolhido e o sprite da construção, no mapa
if (placing_type == "") exit;

var half_tile = placing_tile / 2;

// Verde se dá para construir ali, vermelho se não
draw_set_alpha(0.35);
draw_set_color(placing_valid ? c_lime : c_red);
draw_rectangle(placing_x - half_tile, placing_y - half_tile, placing_x + half_tile - 1, placing_y + half_tile - 1, false);

// Sprite da construção, meio transparente
var building_sprite = object_get_sprite(building_objects[$ placing_type]);
if (building_sprite != -1) {
    draw_set_alpha(0.6);
    draw_set_color(c_white);
    draw_sprite(building_sprite, 0, placing_x, placing_y);
}

draw_set_alpha(1);
draw_set_color(c_white);
