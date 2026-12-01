if (land_mode) exit;
if (bridge_mode) {
    var bx = floor(mouse_x/64)*64+32;
    var by = floor(mouse_y/64)*64+32;
    var valid = bridge_valid(mouse_x,mouse_y) && count_item("plank")>=BRIDGE_PLANK_COST;
    draw_sprite_ext(spr_chao_jangada,0,bx,by,1,1,0,c_white,0.6);
    draw_set_color(valid ? c_lime : c_red);
    draw_rectangle(bx-32,by-32,bx+31,by+31,true);
    draw_set_color(c_white);
    exit;
}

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

// Cobertura prevista do nó elétrico antes de confirmar a construção.
if (instance_exists(obj_game) && array_contains(["gerador","poste","painel_solar","acumulador"],placing_type)) {
    draw_set_color(c_aqua);
    draw_set_alpha(0.2);
    draw_circle(placing_x,placing_y,obj_game.power_supply_range,false);
    draw_set_alpha(0.7);
    obj_game.rebuild_power_network();
    var nodes = obj_game.power_nodes;
    for (var ni=0;ni<array_length(nodes);ni++) {
        var node = nodes[ni];
        if (instance_exists(node) && point_distance(placing_x,placing_y,node.x,node.y)<=obj_game.power_link_range) draw_line_width(placing_x,placing_y,node.x,node.y,2);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// Sprite da construção, meio transparente
var building_sprite = object_get_sprite(building_objects[$ placing_type]);
if (building_sprite != -1) {
    draw_set_alpha(0.6);
    draw_set_color(c_white);
    var visual = scr_structure_view(placing_type,placing_angle);
    if (visual == undefined) draw_sprite(building_sprite,0,placing_x,placing_y);
    else draw_sprite_ext(building_sprite,visual.frame,placing_x,placing_y,visual.flip,1,0,c_white,0.6);
}

draw_set_alpha(1);
draw_set_color(c_white);

// Direção das portas durante o posicionamento (R)
if (placing_type == "serraria" || placing_type == "replantadora" || placing_type == "poste" || placing_type == "painel_solar" || placing_type == "acumulador") exit;
var px = 0;
var py = 0;
if (placing_w == 2 && placing_h == 2) {
    px = 16;
    py = -16;
}
var ix = placing_x - px*dcos(placing_angle) + py*dsin(placing_angle);
var iy = placing_y + px*dsin(placing_angle) + py*dcos(placing_angle);
var ox = placing_x + px*dcos(placing_angle) + py*dsin(placing_angle);
var oy = placing_y - px*dsin(placing_angle) + py*dcos(placing_angle);
if (placing_type != "extrator_mineral" && placing_type != "colhedora" && placing_type != "pedreira") {
    draw_set_color(c_lime);
    draw_arrow(ix-lengthdir_x(14,placing_angle),iy-lengthdir_y(14,placing_angle),ix,iy,5);
}
var out_angle = placing_angle;
if (placing_type == "esteira_direita") out_angle -= 90;
if (placing_type == "esteira_esquerda") out_angle += 90;
if (placing_type != "sell_box" && placing_type != "gerador") {
    draw_set_color(c_yellow);
    draw_arrow(ox,oy,ox+lengthdir_x(14,out_angle),oy+lengthdir_y(14,out_angle),5);
}
draw_set_color(c_white);

if (placing_type == "divisor") {
    draw_set_color(c_yellow);
    draw_arrow(ox,oy,ox+lengthdir_x(14,placing_angle-90),oy+lengthdir_y(14,placing_angle-90),5);
}
if (placing_type == "unificador") {
    draw_set_color(c_lime);
    draw_arrow(ix-lengthdir_x(14,placing_angle+90),iy-lengthdir_y(14,placing_angle+90),ix,iy,5);
}
draw_set_color(c_white);
