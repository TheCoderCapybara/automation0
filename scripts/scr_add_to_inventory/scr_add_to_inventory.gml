#macro ITEM_STACK_LIMIT 50

/// @desc Adiciona 1 item ao inventário: empilha num slot do mesmo tipo ou usa o primeiro slot vazio.
/// @param {String} _item_type Tipo do item (ex.: "log", "stone")
/// @returns {Bool} true se o item foi adicionado; false se o inventário está cheio
function scr_add_to_inventory(_item_type) {
    var gui = instance_find(obj_draw_GUI, 0);
    if (gui == noone) return false;

    var slot_count = array_length(gui.inventory);

    // Empilha num slot que já tenha o mesmo item e ainda tenha espaço
    for (var i = 0; i < slot_count; i++) {
        var slot = gui.inventory[i];
        if (slot != undefined && slot.type == _item_type && slot.qty < gui.pack_size) {
            slot.qty += 1;
            return true;
        }
    }

    // Senão, usa o primeiro slot vazio
    for (var i = 0; i < slot_count; i++) {
        if (gui.inventory[i] == undefined) {
            gui.inventory[i] = { type: _item_type, qty: 1 };
            return true;
        }
    }

    return false;
}

// Cria um item no chão preservando seu tipo, inclusive os minérios ocultos.
// Construções usam o drop específico; os demais itens reutilizam sprites existentes.
function scr_drop_item(_type, _x, _y, _stationary = false) {
    var drop_object = asset_get_index("obj_drop_" + _type);
    if (drop_object == -1) {
        drop_object = obj_stone;
        if (_type == "log" || _type == "plank") drop_object = obj_log;
    }
    var dropped = instance_create_layer(_x,_y,"Instances",drop_object);
    dropped.item_type = _type;
    scr_apply_item_sprite(dropped);
    if (_stationary) {
        dropped.attraction = false;
        dropped.speed = 0;
        dropped.phase = "towards";
    }
    return dropped;
}

// Devolve uma quantidade ao jogador; excesso permanece no mundo.
function scr_refund_item(_type, _qty, _x, _y) {
    repeat (_qty) {
        if (!scr_add_to_inventory(_type)) scr_drop_item(_type,_x,_y,true);
    }
}

// Chave única da célula de construção (32x32).
function scr_build_cell_key(_x, _y) {
    return string(floor(_x/32)) + ":" + string(floor(_y/32));
}

// Cada tipo usa o sprite registrado. Os blocos brutos têm recursos separados,
// mas aparência igual para preservar o minério oculto.
function scr_apply_item_sprite(_drop) {
    if (!instance_exists(obj_draw_GUI)) return;
    var spr = obj_draw_GUI.item_sprites[$ _drop.item_type];
    if (spr == undefined) return;
    _drop.sprite_index = spr;
    _drop.image_index = 0;
}


// Vistas nativas da arte procedural; os sprites originais não são modificados.
// Curvas e junções preservam a quiralidade: quatro rotações, sem espelhar.
function scr_structure_view(_type,_angle) {
    var dir = (round(_angle/90)+4) mod 4;
    if (_type == "esteira_direita" || _type == "esteira_esquerda" || _type == "divisor" || _type == "unificador") {
        return {frame:dir,flip:1};
    }
    if (_type == "fundicao" || _type == "triturador" || _type == "prensa" || _type == "fabrica"
        || _type == "extrator_mineral" || _type == "colhedora" || _type == "pedreira" || _type == "carvoaria"
        || _type == "montadora" || _type == "laboratorio" || _type == "integrador" || _type == "gerador"
        || _type == "forno_ceramico" || _type == "usinadora" || _type == "fotolitografia" || _type == "centro_dados") {
        return {frame:dir == 1 ? 1 : (dir == 3 ? 2 : 0),flip:dir == 2 ? -1 : 1};
    }
    return undefined;
}
