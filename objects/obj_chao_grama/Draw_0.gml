// A grama original é sempre a base; biomas não substituem o desenho do autor.
if (!scr_world_visible(x+32,y+32,64)) exit;
var _row=0;
var _tone=c_white;
switch (terrain_biome) {
    case "forest": _row=1; _tone=make_color_rgb(214,237,216); break;
    case "mineral": _row=2; _tone=make_color_rgb(226,222,215); break;
    case "plants": _row=3; _tone=make_color_rgb(245,255,225); break;
    case "fauna": _row=4; _tone=make_color_rgb(255,238,208); break;
}
draw_sprite_ext(sprite_index,image_index,x,y,1,1,0,_tone,1);
// Ornamentos transparentes, espaçados, sem moldura de tile ou ruído.
var _tx=floor(x/64);
var _ty=floor(y/64);
var _hash=abs(_tx*73856093+_ty*19349663);
var _variant=(floor(_hash/17)+floor(image_index)) mod 4;
if ((_hash mod 11)<(_row==0?2:5)) {
    draw_sprite_part_ext(spr_biome_ground,0,_variant*64,_row*64,64,64,x,y,1,1,c_white,0.88);
}
