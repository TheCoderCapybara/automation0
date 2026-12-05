if (reserve <= 0) {
    instance_destroy();
    exit;
}
if (hp <= 0) {
    var block = extract_block();
    if (block != "") {
        // O bloco é de quem deu o golpe final (cooperativo)
        global.lab_drop_owner = lab_breaker;
        scr_drop_item(block,x,y);
        global.lab_drop_owner = "";
    }
    hp = hp_max;
    if (reserve <= 0) instance_destroy();
}
