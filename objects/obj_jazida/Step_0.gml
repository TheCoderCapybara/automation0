if (reserve <= 0) {
    instance_destroy();
    exit;
}
if (hp <= 0) {
    var block = extract_block();
    if (block != "") {
        var dropped = instance_create_layer(x,y,"Instances",obj_stone);
        dropped.item_type = block;
    }
    hp = hp_max;
    if (reserve <= 0) instance_destroy();
}
