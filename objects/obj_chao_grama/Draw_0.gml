// O sprite e frame originais continuam sendo a máscara e a identidade do save.
if (!scr_world_visible(x+32,y+32,64)) exit;
var _row=0;
switch (terrain_biome) {
    case "forest": _row=1; break;
    case "mineral": _row=2; break;
    case "plants": _row=3; break;
    case "fauna": _row=4; break;
}
// Variação determinística, sem usar RNG da simulação nem alterar o frame salvo.
var _hash=abs(floor(x/64)*73856093+floor(y/64)*19349663);
var _variant=(floor(_hash/17)+floor(image_index)) mod 4;
if (_row==0 && (_hash mod 5)!=0) draw_self();
else draw_sprite_part(spr_biome_ground,0,_variant*64,_row*64,64,64,x,y);
