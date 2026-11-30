port_index = {};
belt_index = {};
// Inventário
depth = -10000;          // O ghost da construção (Draw) aparece na frente de tudo no mundo (que usa depth = -y)
show_inventory = false;  // Visibilidade do inventário
slot_size = 32;          // Cada slot tem 32x32 pixels
inventory_cols = 10;
inventory_rows = 8;
pack_size = 50;          // Máximo de itens por slot

// Slots em ordem de leitura (esquerda para direita, cima para baixo).
// undefined = vazio; ocupado = { type: "log", qty: 3 }
inventory = array_create(inventory_cols * inventory_rows, undefined);

// Sprite exibido para cada tipo de item
item_sprites = {};
item_sprites[$ "log"] = spr_log;
item_sprites[$ "stone"] = spr_stone;

// Nome de cada tipo de item (usado no menu de crafting)
item_names = {};
item_names[$ "log"] = "Tronco";
item_names[$ "stone"] = "Pedra";
item_names[$ "plank"] = "Tábua";
item_sprites[$ "plank"] = spr_log;
item_names[$ "component"] = "Componente industrial";
item_sprites[$ "component"] = spr_stone;
item_names[$ "copper_wire"] = "Fio de cobre";
item_sprites[$ "copper_wire"] = spr_stone;
item_names[$ "iron_plate"] = "Chapa de ferro";
item_sprites[$ "iron_plate"] = spr_stone;
item_names[$ "block_iron"] = "Bloco de pedra";
item_sprites[$ "block_iron"] = spr_rock;
item_names[$ "ore_iron"] = "Minério de ferro";
item_sprites[$ "ore_iron"] = spr_stone;
item_names[$ "bar_iron"] = "Barra de ferro";
item_sprites[$ "bar_iron"] = spr_stone;
item_names[$ "block_copper"] = "Bloco de pedra";
item_sprites[$ "block_copper"] = spr_rock;
item_names[$ "ore_copper"] = "Minério de cobre";
item_sprites[$ "ore_copper"] = spr_stone;
item_names[$ "bar_copper"] = "Barra de cobre";
item_sprites[$ "bar_copper"] = spr_stone;
item_names[$ "block_coal"] = "Bloco de pedra";
item_sprites[$ "block_coal"] = spr_rock;
item_names[$ "ore_coal"] = "Carvão";
item_sprites[$ "ore_coal"] = spr_stone;
industrial_target = noone;
placing_angle = 0;

// Construções: itens do inventário que, ao clicados, abrem o posicionamento no mapa.
// Tipo do item -> objeto (filho de obj_parent_construcao) que é colocado. Ex.: building_objects[$ "replantadora"] = obj_replantadora;
// O ícone da construção no inventário e no crafting vem de item_sprites, como os outros itens
building_objects = {};
placing_type = "";       // Tipo da construção sendo posicionada ("" = não está posicionando)
placing_x = 0;           // Centro do tile sob o mouse
placing_y = 0;
placing_valid = false;   // true se dá para construir nesse tile
placing_tile = 32;       // Tamanho de uma célula de construção (independente do terreno)
building_sizes = {};     // Tipo -> { w, h }, em células. Sem configuração, ocupa 1x1
placing_w = 1;
placing_h = 1;

// Construções iniciais
item_sprites[$ "deposito"] = spr_deposito;
item_names[$ "deposito"] = "Depósito";
building_objects[$ "deposito"] = obj_deposito;
building_sizes[$ "deposito"] = { w: 1, h: 1 };
item_sprites[$ "serraria"] = spr_serraria;
item_names[$ "serraria"] = "Serraria";
building_objects[$ "serraria"] = obj_serraria;
building_sizes[$ "serraria"] = { w: 2, h: 2 };
item_sprites[$ "esteira"] = spr_esteira;
item_names[$ "esteira"] = "Esteira";
building_objects[$ "esteira"] = obj_esteira;
building_sizes[$ "esteira"] = { w: 1, h: 1 };


item_sprites[$ "esteira_direita"] = spr_esteira;
item_names[$ "esteira_direita"] = "Esteira à direita";
building_objects[$ "esteira_direita"] = obj_esteira_direita;
building_sizes[$ "esteira_direita"] = { w: 1, h: 1 };

item_sprites[$ "esteira_esquerda"] = spr_esteira;
item_names[$ "esteira_esquerda"] = "Esteira à esquerda";
building_objects[$ "esteira_esquerda"] = obj_esteira_esquerda;
building_sizes[$ "esteira_esquerda"] = { w: 1, h: 1 };

item_sprites[$ "divisor"] = spr_esteira;
item_names[$ "divisor"] = "Divisor";
building_objects[$ "divisor"] = obj_divisor;
building_sizes[$ "divisor"] = { w: 1, h: 1 };

item_sprites[$ "unificador"] = spr_esteira;
item_names[$ "unificador"] = "Unificador";
building_objects[$ "unificador"] = obj_unificador;
building_sizes[$ "unificador"] = { w: 1, h: 1 };

item_sprites[$ "extrator_mineral"] = spr_serraria;
item_names[$ "extrator_mineral"] = "Extrator mineral";
building_objects[$ "extrator_mineral"] = obj_extrator_mineral;
building_sizes[$ "extrator_mineral"] = { w: 2, h: 2 };

item_sprites[$ "triturador"] = spr_serraria;
item_names[$ "triturador"] = "Triturador";
building_objects[$ "triturador"] = obj_triturador;
building_sizes[$ "triturador"] = { w: 2, h: 2 };

item_sprites[$ "fundicao"] = spr_serraria;
item_names[$ "fundicao"] = "Fundição";
building_objects[$ "fundicao"] = obj_fundicao;
building_sizes[$ "fundicao"] = { w: 2, h: 2 };

item_sprites[$ "prensa"] = spr_serraria;
item_names[$ "prensa"] = "Prensa";
building_objects[$ "prensa"] = obj_prensa;
building_sizes[$ "prensa"] = { w: 2, h: 2 };

item_sprites[$ "fabrica"] = spr_serraria;
item_names[$ "fabrica"] = "Fábrica";
building_objects[$ "fabrica"] = obj_fabrica;
building_sizes[$ "fabrica"] = { w: 2, h: 2 };

// Crafting: ocupa a parte vazia à direita da grade de slots, dentro do painel do inventário
// Todas as receitas estão liberadas. Formato: { result: "tipo", name: "Nome", description: "Texto",
//   category: "tools", result_qty: 1, cost: [ { type: "log", qty: 5 } ] }. Receitas iniciais
recipes = [
    { result: "deposito", name: "Depósito", description: "Construção industrial", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 5 } ] },
    { result: "serraria", name: "Serraria", description: "Construção industrial", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 10 }, { type: "stone", qty: 5 } ] },
    { result: "esteira", name: "Esteira", description: "Construção industrial", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 2 }, { type: "stone", qty: 1 } ] },
    { result: "esteira_direita", name: "Esteira à direita", description: "Curva de 90 graus", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 2 }, { type: "stone", qty: 1 } ] },
    { result: "esteira_esquerda", name: "Esteira à esquerda", description: "Curva de 90 graus", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 2 }, { type: "stone", qty: 1 } ] },
    { result: "divisor", name: "Divisor", description: "Junção logística", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 3 }, { type: "stone", qty: 2 } ] },
    { result: "unificador", name: "Unificador", description: "Junção logística", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 3 }, { type: "stone", qty: 2 } ] },
    { result: "extrator_mineral", name: "Extrator mineral", description: "Construção industrial", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 12 }, { type: "stone", qty: 8 } ] },
    { result: "triturador", name: "Triturador", description: "Construção industrial", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 10 }, { type: "stone", qty: 8 } ] },
    { result: "fundicao", name: "Fundição", description: "Construção industrial", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 12 }, { type: "stone", qty: 10 } ] },
    { result: "prensa", name: "Prensa", description: "Construção industrial", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 15 }, { type: "stone", qty: 10 } ] },
    { result: "fabrica", name: "Fábrica", description: "Construção industrial", category: "buildings", result_qty: 1, cost: [ { type: "log", qty: 18 }, { type: "stone", qty: 12 } ] }
];
craft_categories = [
    { id: "tools", name: "Componentes" },
    { id: "buildings", name: "Construções" },
    { id: "utilities", name: "Utilitários" }
];
craft_tab = "tools";     // Categoria aberta
craft_scroll = 0;        // Primeira linha de receitas visível
craft_cols = 7;
craft_rows = 3;
craft_cell = 40;         // Tamanho de cada botão de receita
craft_step = 44;         // Distância entre os botões (tamanho + espaço)
craft_buttons = [];      // Botões do painel (refeitos todo frame)
craft_hover = -1;        // Botão sob o mouse (-1 = nenhum)

// Espaço de venda (da caixa de venda): 1 slot ao lado do inventário. O que é solto nele é vendido
sell_open = false;
sell_panel_w = sprite_get_width(spr_back_venda);
sell_panel_h = sprite_get_height(spr_back_venda);

// Outra janela com slots (baú, máquina...): array de slots como o inventário, ou undefined se não há.
// Com ela aberta, Shift + clique move pilhas do inventário para lá (a janela de venda usa sell_open)
other_slots = undefined;

// Duplo clique: momento e slot do último clique esquerdo numa posição do inventário
last_click_time = 0;
last_click_slot = -1;
double_click_ms = 300;   // Intervalo máximo entre os dois cliques, em milissegundos

// Distribuir com o botão direito apertado: slots já visitados nesse arrasto
right_distribute = false;
right_visited = [];

// Pilha na mão: { type, qty }, ou undefined se não segura nada.
// Clicar numa pilha pega ela inteira (esquerdo) ou metade (direito); clicar de novo solta
held = undefined;
held_from = -1;     // Slot de onde a pilha saiu (para ela voltar ao lugar)
left_pick = false;  // true enquanto o botão esquerdo que pegou a pilha ainda está apertado (arrastar)

// A GUI acompanha o tamanho do jogo na tela (definido em settings_apply_video)
// Painel do inventário centralizado na GUI e grade de slots, com a margem do painel
panel_w = sprite_get_width(spr_back_inventory);
panel_h = sprite_get_height(spr_back_inventory);

/// Posiciona o painel, os slots e o botão de fechar no centro da GUI atual
update_layout = function() {
    gui_w = display_get_gui_width();
    gui_h = display_get_gui_height();

    panel_x = (gui_w - panel_w) / 2;
    panel_y = (gui_h - panel_h) / 2;

    inventory_x = panel_x + 8;
    inventory_y = panel_y + 16;

    // Espaço de venda: à direita do painel do inventário, com o slot no meio
    sell_panel_x = panel_x + panel_w + 16;
    sell_panel_y = panel_y;
    sell_slot_x = sell_panel_x + (sell_panel_w - slot_size) / 2;
    sell_slot_y = sell_panel_y + 48;

    // Crafting: na parte vazia do painel, à direita da grade de slots
    craft_x = inventory_x + inventory_cols * slot_size + 8;
    craft_y = panel_y + 8;
    craft_w = panel_x + panel_w - 8 - craft_x;
    craft_h = panel_h - 16;
    craft_tabs_w = craft_w - 4;
    craft_grid_y = craft_y + 36;
    craft_detail_y = craft_grid_y + craft_rows * craft_step + 8;

    // Botão de cancelar o posicionamento, embaixo no centro
    cancel_w = 200;
    cancel_h = 48;
    cancel_x = (gui_w - cancel_w) / 2;
    cancel_y = gui_h - cancel_h - 24;
};
update_layout();

/// Devolve o índice do slot sob a posição da GUI, ou -1 se estiver fora da grade
get_slot_at = function(_x, _y) {
    var col = floor((_x - inventory_x) / slot_size);
    var row = floor((_y - inventory_y) / slot_size);

    if (col < 0 || col >= inventory_cols || row < 0 || row >= inventory_rows) {
        if (instance_exists(industrial_target)) {
            var mc = floor((_x-craft_x)/slot_size);
            var mr = floor((_y-craft_y-32)/slot_size);
            if (mc >= 0 && mc < 5 && mr >= 0) {
                var index = mc + mr*5;
                if (mr < 2 && index < array_length(industrial_target.input_slots)) return 1000 + index;
                if (mr == 3 && mc < array_length(industrial_target.output_slots)) return 2000 + mc;
            }
        }
        return -1;
    }
    return row * inventory_cols + col;
};

/// Solta a pilha da mão no slot: slot vazio recebe tudo, mesmo item soma (até o limite) e outro item troca de lugar
place_held_at = function(_slot) {
    if (!accept_slot(_slot, held.type)) return;
    var target = read_slot(_slot);

    if (target == undefined) {
        write_slot(_slot, held);
        held = undefined;
    } else if (target.type == held.type) {
        var moved_qty = min(pack_size - target.qty, held.qty);
        target.qty += moved_qty;
        held.qty -= moved_qty;
        if (held.qty <= 0) {
            held = undefined;
        }
    } else {
        // Outro item: ele vai para a mão e a pilha anterior fica no slot
        write_slot(_slot, held);
        held = target;
        held_from = _slot;
    }
};

/// Devolve a pilha da mão ao inventário: primeiro no slot de origem, o que sobrar em qualquer slot livre
return_held = function() {
    if (held == undefined) return;

    // Slot de origem (se estiver vazio ou com o mesmo item)
    if (held_from >= 0 && (held_from < array_length(inventory) || (held_from >= 1000 && instance_exists(industrial_target)))) {
        var origin = read_slot(held_from);
        // Devolver uma pilha retirada da saída não equivale a inserir itens nela.
        if (held_from >= 2000 && instance_exists(industrial_target) && held_from-2000 < array_length(industrial_target.output_slots)) {
            if (origin == undefined) {
                write_slot(held_from,held);
                held = undefined;
            } else if (origin.type == held.type) {
                var amount = min(pack_size-origin.qty,held.qty);
                origin.qty += amount;
                held.qty -= amount;
                if (held.qty <= 0) held = undefined;
            }
        } else if (accept_slot(held_from, held.type) && (origin == undefined || origin.type == held.type)) {
            place_held_at(held_from);
        }
    }

    // O resto vai item a item para qualquer lugar com espaço (o que não couber continua na mão)
    while (held != undefined && held.qty > 0) {
        if (!scr_add_to_inventory(held.type)) break;
        held.qty -= 1;
    }
    if (held != undefined && held.qty <= 0) {
        held = undefined;
    }
};

/// Diz se a posição da GUI está sobre o slot de venda (só com o espaço de venda aberto)
is_over_sell_slot = function(_x, _y) {
    return sell_open && point_in_rectangle(_x, _y, sell_slot_x, sell_slot_y, sell_slot_x + slot_size - 1, sell_slot_y + slot_size - 1);
};

/// Vende itens da pilha da mão (preço definido no obj_game); só tira da mão o que foi vendido
sell_held = function(_amount) {
    if (held == undefined) return;

    var game = instance_find(obj_game, 0);
    if (game == noone) return;

    var sold_qty = min(_amount, held.qty);
    if (game.sell_item(held.type, sold_qty) > 0) {
        held.qty -= sold_qty;
        if (held.qty <= 0) {
            held = undefined;
        }
    }
};

/// Diz se há outra janela aberta para onde mover itens com Shift + clique
has_other_window = function() {
    return sell_open || other_slots != undefined;
};

/// Move itens de um slot do inventário para a outra janela (Shift + clique)
/// Venda: vende direto. Outra janela com slots: completa pilhas do mesmo item, depois usa slots vazios,
/// e o que não couber fica na mão do personagem
quick_transfer = function(_slot, _amount) {
    var item = read_slot(_slot);
    if (item == undefined) return;

    var amount = min(_amount, item.qty);

    if (_slot >= 1000) {
        repeat (amount) {
            if (!scr_add_to_inventory(item.type)) break;
            item.qty -= 1;
        }
        if (item.qty <= 0) write_slot(_slot, undefined);
        return;
    }

    // Janela de venda: vende a quantidade
    if (sell_open) {
        var game = instance_find(obj_game, 0);
        if (game != noone && game.sell_item(item.type, amount) > 0) {
            item.qty -= amount;
            if (item.qty <= 0) {
                inventory[_slot] = undefined;
            }
        }
        return;
    }

    if (instance_exists(industrial_target)) {
        repeat (amount) {
            if (!industrial_target.put_item(item.type, false)) break;
            item.qty -= 1;
        }
        if (item.qty <= 0) inventory[_slot] = undefined;
        return;
    }

    // Outra janela com slots
    var left = amount;

    // 1) Completa as pilhas do mesmo item que ainda têm espaço
    for (var i = 0; i < array_length(other_slots) && left > 0; i++) {
        var other_item = other_slots[i];
        if (other_item != undefined && other_item.type == item.type && other_item.qty < pack_size) {
            var added_qty = min(pack_size - other_item.qty, left);
            other_item.qty += added_qty;
            left -= added_qty;
        }
    }

    // 2) Usa os slots vazios
    for (var i = 0; i < array_length(other_slots) && left > 0; i++) {
        if (other_slots[i] == undefined) {
            var new_qty = min(pack_size, left);
            other_slots[i] = { type: item.type, qty: new_qty };
            left -= new_qty;
        }
    }

    // Tira do slot de origem tudo o que foi pedido; o que não coube fica na mão
    item.qty -= amount;
    if (item.qty <= 0) {
        inventory[_slot] = undefined;
    }
    if (left > 0) {
        held = { type: item.type, qty: left };
        held_from = _slot;
    }
};

/// Passa 1 item da mão para o slot: vazio começa uma pilha, do mesmo item (não cheio) soma 1
place_one_at = function(_slot) {
    if (held == undefined) return;

    if (!accept_slot(_slot, held.type)) return;
    var target = read_slot(_slot);
    var placed = false;

    if (target == undefined) {
        write_slot(_slot, { type: held.type, qty: 1 });
        placed = true;
    } else if (target.type == held.type && target.qty < pack_size) {
        target.qty += 1;
        placed = true;
    }

    if (placed) {
        held.qty -= 1;
        if (held.qty <= 0) {
            held = undefined;
        }
    }
};

/// Junta na mão todos os itens do mesmo tipo do inventário, até o limite da pilha (continua segurando)
gather_into_held = function() {
    if (held == undefined) return;

    var indices = [];
    for (var i = 0; i < array_length(inventory); i++) array_push(indices,i);
    if (instance_exists(industrial_target)) {
        for (var i = 0; i < array_length(industrial_target.input_slots); i++) array_push(indices,1000+i);
        for (var i = 0; i < array_length(industrial_target.output_slots); i++) array_push(indices,2000+i);
    }
    for (var j = 0; j < array_length(indices); j++) {
        var i = indices[j];
        var other_item = read_slot(i);
        if (other_item != undefined && other_item.type == held.type) {
            var moved_qty = min(pack_size - held.qty, other_item.qty);
            held.qty += moved_qty;
            other_item.qty -= moved_qty;
            if (other_item.qty <= 0) {
                write_slot(i, undefined);
            }
        }
    }
};

/// Desenha um botão no mesmo estilo dos menus (mais claro sob o mouse, meio transparente se desativado)
draw_ui_button = function(_button, _hovered) {
    draw_set_alpha(_button.enabled ? 1 : 0.4);
    draw_set_color(_hovered ? make_color_rgb(70, 110, 150) : make_color_rgb(35, 60, 90));
    draw_rectangle(_button.x, _button.y, _button.x + _button.w, _button.y + _button.h, false);
    draw_set_color(c_white);
    draw_rectangle(_button.x, _button.y, _button.x + _button.w, _button.y + _button.h, true);
    draw_set_alpha(1);
};

/// Cria um botão (struct) com posição, tamanho e texto
make_button = function(_id, _label, _x, _y, _w, _h, _enabled, _recipe) {
    return { id: _id, label: _label, x: _x, y: _y, w: _w, h: _h, enabled: _enabled, recipe: _recipe };
};

/// Quantidade total de um tipo de item no inventário
count_item = function(_type) {
    var total = 0;
    for (var i = 0; i < array_length(inventory); i++) {
        var slot = inventory[i];
        if (slot != undefined && slot.type == _type) {
            total += slot.qty;
        }
    }
    return total;
};

/// Quantas vezes dá para fabricar a receita com o que há no inventário
get_max_craft = function(_recipe) {
    var max_times = 9999;
    for (var i = 0; i < array_length(_recipe.cost); i++) {
        var cost = _recipe.cost[i];
        max_times = min(max_times, count_item(cost.type) div cost.qty);
    }
    return max_times;
};

/// Quantos itens de um tipo ainda cabem no inventário
get_free_space = function(_type) {
    var space = 0;
    for (var i = 0; i < array_length(inventory); i++) {
        var slot = inventory[i];
        if (slot == undefined) {
            space += pack_size;
        } else if (slot.type == _type) {
            space += pack_size - slot.qty;
        }
    }
    return space;
};

/// Tira uma quantidade de um tipo de item do inventário
remove_item = function(_type, _qty) {
    var left = _qty;
    for (var i = 0; i < array_length(inventory) && left > 0; i++) {
        var slot = inventory[i];
        if (slot != undefined && slot.type == _type) {
            var removed = min(slot.qty, left);
            slot.qty -= removed;
            left -= removed;
            if (slot.qty <= 0) {
                inventory[i] = undefined;
            }
        }
    }
};

/// Fabrica a receita até _times vezes (instantâneo): gasta os materiais e põe o resultado no inventário
craft = function(_recipe, _times) {
    var game = instance_find(obj_game, 0);
    var crafted = 0;

    for (var t = 0; t < _times; t++) {
        if (get_max_craft(_recipe) < 1) {
            if (crafted == 0 && game != noone) game.show_notice("Faltam materiais");
            break;
        }
        if (get_free_space(_recipe.result) < _recipe.result_qty) {
            if (game != noone) game.show_notice("Inventário cheio");
            break;
        }

        for (var i = 0; i < array_length(_recipe.cost); i++) {
            remove_item(_recipe.cost[i].type, _recipe.cost[i].qty);
        }
        for (var i = 0; i < _recipe.result_qty; i++) {
            scr_add_to_inventory(_recipe.result);
        }
        crafted += 1;
    }
};

/// Receitas da categoria aberta
get_craft_recipes = function() {
    var list = [];
    for (var i = 0; i < array_length(recipes); i++) {
        if (recipes[i].category == craft_tab) {
            array_push(list, recipes[i]);
        }
    }
    return list;
};

/// Botões do painel de crafting: abas das categorias e receitas visíveis da categoria aberta
build_craft_buttons = function() {
    var list = [];

    // Abas, lado a lado no topo
    var tab_count = array_length(craft_categories);
    var tab_gap = 4;
    var tab_w = (craft_tabs_w - tab_gap * (tab_count - 1)) / tab_count;
    for (var i = 0; i < tab_count; i++) {
        var category = craft_categories[i];
        array_push(list, make_button("tab_" + category.id, category.name, craft_x + i * (tab_w + tab_gap), craft_y, tab_w, 28, true, undefined));
    }

    // Receitas: grade de botões, com a rolagem em linhas
    var visible_recipes = get_craft_recipes();
    var first = craft_scroll * craft_cols;
    for (var i = first; i < array_length(visible_recipes) && i < first + craft_cols * craft_rows; i++) {
        var local_index = i - first;
        var recipe = visible_recipes[i];
        var button_x = craft_x + (local_index mod craft_cols) * craft_step;
        var button_y = craft_grid_y + (local_index div craft_cols) * craft_step;
        array_push(list, make_button("recipe", "", button_x, button_y, craft_cell, craft_cell, get_max_craft(recipe) >= 1, recipe));
    }

    return list;
};

/// Começa a posicionar uma construção no mapa (fecha o inventário)
start_placing = function(_type) {
    placing_type = _type;
    placing_angle = 0;
    var size = variable_struct_exists(building_sizes, _type) ? building_sizes[$ _type] : { w: 1, h: 1 };
    placing_w = size.w;
    placing_h = size.h;
    show_inventory = false;
    sell_open = false;
};

/// Cancela o posicionamento
stop_placing = function() {
    placing_type = "";
};

/// Coloca a construção no tile escolhido, gasta 1 item e continua posicionando se ainda houver mais
place_building = function() {
    // Tira 1 item do inventário (se o item sumiu, para)
    if (count_item(placing_type) < 1) {
        stop_placing();
        return;
    }
    remove_item(placing_type, 1);

    // A construção nasce em obra: o jogador precisa construí-la (ver obj_parent_construcao)
    instance_create_layer(placing_x, placing_y, "Instances", building_objects[$ placing_type], { grid_w: placing_w, grid_h: placing_h, initial_angle: placing_angle });

    if (count_item(placing_type) < 1) {
        stop_placing();
    }
};

// Acesso comum aos slots do jogador e das máquinas
read_slot = function(_slot) {
    if (_slot < 0) return undefined;
    if (_slot < 1000) {
        if (_slot >= array_length(inventory)) return undefined;
        return inventory[_slot];
    }
    if (!instance_exists(industrial_target)) return undefined;
    if (_slot >= 2000) {
        if (_slot-2000 >= array_length(industrial_target.output_slots)) return undefined;
        return industrial_target.output_slots[_slot-2000];
    }
    if (_slot-1000 >= array_length(industrial_target.input_slots)) return undefined;
    return industrial_target.input_slots[_slot-1000];
};
write_slot = function(_slot, _value) {
    if (_slot < 0) return;
    if (_slot < 1000) {
        if (_slot < array_length(inventory)) inventory[_slot] = _value;
    } else if (instance_exists(industrial_target)) {
        if (_slot >= 2000) {
            if (_slot-2000 < array_length(industrial_target.output_slots)) industrial_target.output_slots[_slot-2000] = _value;
        } else if (_slot-1000 < array_length(industrial_target.input_slots)) industrial_target.input_slots[_slot-1000] = _value;
    }
};
accept_slot = function(_slot, _type) {
    if (_slot < 0) return false;
    if (_slot < 1000) return _slot < array_length(inventory);
    if (!instance_exists(industrial_target) || _slot >= 2000 || _slot-1000 >= array_length(industrial_target.input_slots)) return false;
    if (industrial_target.is_belt) return industrial_target.is_fuel(_type);
    return industrial_target.accept_input(_type);
};

/// Desenha o ícone centralizado, preservando a proporção e a resolução nativa dos sprites pequenos
draw_item_icon = function(_type, _x, _y, _size, _alpha) {
    var spr = item_sprites[$ _type];
    if (spr == undefined) return;
    var w = sprite_get_width(spr);
    var h = sprite_get_height(spr);
    var scale = min(1, (_size - 4) / max(w, h));
    var dx = _x + (sprite_get_xoffset(spr) - w / 2) * scale;
    var dy = _y + (sprite_get_yoffset(spr) - h / 2) * scale;
    var tint = c_white;
    if (string_pos("block_",_type) != 1) {
        if (string_pos("copper",_type) > 0) tint = make_color_rgb(220,135,75);
        if (_type == "ore_coal") tint = make_color_rgb(75,75,75);
        if (_type == "component") tint = make_color_rgb(105,180,125);
    }
    draw_sprite_ext(spr, 0, dx, dy, scale, scale, 0, tint, _alpha);
    if (_type == "divisor" || _type == "unificador") {
        draw_set_color(c_yellow);
        draw_set_alpha(_alpha);
        draw_arrow(_x-9,_y,_x+9,_y,4);
        if (_type == "divisor") draw_arrow(_x,_y,_x,_y+9,4);
        else draw_arrow(_x,_y+9,_x,_y,4);
        draw_set_alpha(1);
        draw_set_color(c_white);
    }
    if (_type == "esteira_direita" || _type == "esteira_esquerda") {
        var turn = 1;
        if (_type == "esteira_esquerda") turn = -1;
        draw_set_color(c_yellow);
        draw_set_alpha(_alpha);
        draw_line(_x-8, _y, _x, _y);
        draw_arrow(_x, _y, _x, _y+turn*9, 4);
        draw_set_alpha(1);
        draw_set_color(c_white);
    }
};

// Consulta a esteira pela célula de 32x32, sem depender da máscara do sprite
get_belt_at = function(_x,_y) {
    var cx = floor(_x/32)*32+16;
    var cy = floor(_y/32)*32+16;
    var key = string(cx)+":"+string(cy);
    var target = belt_index[$ key];
    if (target == undefined || !instance_exists(target)) return noone;
    if (!target.is_belt || !target.is_built || target.hp <= 0 || target.x != cx || target.y != cy) return noone;
    return target;
};
