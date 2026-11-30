if (reserve <= 0) {
    instance_destroy();
    exit;
}
if (hp <= 0) {
    var block = extract_block();
    if (block != "") {
        scr_drop_item(block,x,y);
    }
    hp = hp_max;
    if (reserve <= 0) instance_destroy();
}
