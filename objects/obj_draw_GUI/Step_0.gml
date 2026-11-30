// A resolução pode ter mudado: reposiciona o inventário
update_layout();

// Alterna o inventário com a tecla configurada (padrão: Q)
if (keyboard_check_pressed(global.settings.controls.inventory)) {
    show_inventory = !show_inventory;
}

// Abrir o inventário cancela o posicionamento de uma construção
if (show_inventory) {
    stop_placing();
}

// Fechar o inventário devolve o que está na mão e fecha o espaço de venda
if (!show_inventory) {
    sell_open = false;
    left_pick = false;
    return_held();
}

var mx = device_mouse_x_to_gui(0);
var my = device_mouse_y_to_gui(0);

// Posicionando uma construção: o tile sob o mouse (no mapa) é o escolhido
if (placing_type != "") {
    placing_x = floor(mouse_x / placing_tile) * placing_tile + placing_tile / 2;
    placing_y = floor(mouse_y / placing_tile) * placing_tile + placing_tile / 2;

    // Só dá para construir em grama livre e ao alcance do jogador
    placing_valid = instance_exists(obj_player)
        && instance_position(placing_x, placing_y, obj_chao_grama) != noone
        && instance_position(placing_x, placing_y, obj_parent_breakable) == noone
        && instance_position(placing_x, placing_y, obj_parent_construcao) == noone
        && instance_position(placing_x, placing_y, obj_sell_box) == noone
        && point_distance(obj_player.x, obj_player.y, placing_x, placing_y) <= obj_player.range;

    // Esquerdo: constrói no tile (ou cancela, se clicou no botão). Direito: cancela. (Esc cancela no obj_game)
    if (mouse_check_button_pressed(mb_left)) {
        if (point_in_rectangle(mx, my, cancel_x, cancel_y, cancel_x + cancel_w, cancel_y + cancel_h)) {
            stop_placing();
        } else if (placing_valid) {
            place_building();
        }
    }
    if (mouse_check_button_pressed(mb_right)) {
        stop_placing();
    }
}

// Crafting: abas, receitas e rolagem da lista
if (show_inventory) {
    craft_buttons = build_craft_buttons();
    craft_hover = -1;
    for (var i = 0; i < array_length(craft_buttons); i++) {
        var craft_button = craft_buttons[i];
        if (point_in_rectangle(mx, my, craft_button.x, craft_button.y, craft_button.x + craft_button.w, craft_button.y + craft_button.h)) {
            craft_hover = i;
        }
    }

    // A roda do mouse sobre o painel rola as receitas
    if (point_in_rectangle(mx, my, craft_x, craft_y, craft_x + craft_w, craft_y + craft_h)) {
        var recipe_rows = ceil(array_length(get_craft_recipes()) / craft_cols);
        craft_scroll = clamp(craft_scroll + mouse_wheel_down() - mouse_wheel_up(), 0, max(0, recipe_rows - craft_rows));
    }

    if (craft_hover != -1) {
        var hovered_button = craft_buttons[craft_hover];

        if (mouse_check_button_pressed(mb_left)) {
            if (hovered_button.recipe == undefined) {
                // Aba: troca de categoria
                craft_tab = string_delete(hovered_button.id, 1, 4);
                craft_scroll = 0;
            } else if (keyboard_check(vk_shift)) {
                // Shift: fabrica o máximo possível
                craft(hovered_button.recipe, max(1, get_max_craft(hovered_button.recipe)));
            } else {
                craft(hovered_button.recipe, 1);
            }
        }

        // Botão direito: fabrica 5
        if (mouse_check_button_pressed(mb_right) && hovered_button.recipe != undefined) {
            craft(hovered_button.recipe, 5);
        }
    }
}

// Botão esquerdo: pega a pilha inteira ou, com itens na mão, solta no slot clicado
if (show_inventory && mouse_check_button_pressed(mb_left)) {
    // Fecha o inventário ao clicar no botão de fechar
    if (point_in_rectangle(mx, my, close_x, close_y, close_x + close_w, close_y + close_h)) {
        show_inventory = false;
    } else {
        var clicked_slot = get_slot_at(mx, my);

        if (is_over_sell_slot(mx, my)) {
            // Clicar no espaço de venda com itens na mão vende a pilha toda
            sell_held(held == undefined ? 0 : held.qty);
        } else if (clicked_slot != -1) {
            // Duplo clique na pilha que acabou de pegar: junta nela todos os itens do mesmo tipo e continua segurando
            var is_double_click = (clicked_slot == last_click_slot && current_time - last_click_time < double_click_ms);
            last_click_time = current_time;
            last_click_slot = clicked_slot;

            if (is_double_click && held != undefined && held_from == clicked_slot) {
                gather_into_held();
                last_click_slot = -1;
            } else if (held == undefined) {
                if (inventory[clicked_slot] != undefined) {
                    if (keyboard_check(vk_shift) && has_other_window()) {
                        // Shift + clique: move a pilha inteira para a outra janela
                        quick_transfer(clicked_slot, inventory[clicked_slot].qty);
                    } else if (variable_struct_exists(building_objects, inventory[clicked_slot].type)) {
                        // Construção: clicar abre o posicionamento no mapa (para mover a pilha, use o botão direito)
                        start_placing(inventory[clicked_slot].type);
                    } else {
                        // Pega a pilha inteira (segurar e arrastar também funciona: ver abaixo)
                        held = inventory[clicked_slot];
                        inventory[clicked_slot] = undefined;
                        held_from = clicked_slot;
                        left_pick = true;
                    }
                }
            } else {
                place_held_at(clicked_slot);
            }
        }
    }
}

// Soltou o botão esquerdo que pegou a pilha: se arrastou até outro slot, solta lá
if (left_pick && !mouse_check_button(mb_left)) {
    left_pick = false;

    if (held != undefined) {
        var release_slot = get_slot_at(mx, my);

        if (is_over_sell_slot(mx, my)) {
            // Arrastou até o espaço de venda: vende a pilha toda
            sell_held(held.qty);
        } else if (release_slot == held_from) {
            // Foi só um clique: continua com a pilha na mão
        } else if (release_slot != -1) {
            place_held_at(release_slot);
        } else {
            // Solto fora da grade: a pilha volta ao lugar
            return_held();
        }
    }
}

// Botão direito: sem nada na mão pega metade da pilha; com itens na mão passa 1 para o slot clicado
if (show_inventory && mouse_check_button_pressed(mb_right)) {
    var right_slot = get_slot_at(mx, my);

    if (is_over_sell_slot(mx, my)) {
        // No espaço de venda, o botão direito vende 1 item da mão
        sell_held(1);
    } else if (right_slot != -1) {
        var right_item = inventory[right_slot];

        if (held == undefined) {
            if (right_item != undefined) {
                var taken = ceil(right_item.qty / 2);

                if (keyboard_check(vk_shift) && has_other_window()) {
                    // Shift + clique direito: move metade da pilha para a outra janela
                    quick_transfer(right_slot, taken);
                } else {
                    // Pega metade dos itens do slot (arredondando para cima)
                    held = { type: right_item.type, qty: taken };
                    held_from = right_slot;
                    right_item.qty -= taken;
                    if (right_item.qty <= 0) {
                        inventory[right_slot] = undefined;
                    }
                }
            }
        } else {
            // Passa 1 item para o slot clicado; segurando o botão e passando por outros slots, distribui 1 em cada
            place_one_at(right_slot);
            right_distribute = true;
            right_visited = [right_slot];
        }
    }
}

// Botão direito apertado com itens na mão: cada slot novo sob o mouse recebe 1 item
if (right_distribute) {
    if (!mouse_check_button(mb_right) || held == undefined || !show_inventory) {
        right_distribute = false;
    } else {
        var over_slot = get_slot_at(mx, my);
        if (over_slot != -1 && !array_contains(right_visited, over_slot)) {
            array_push(right_visited, over_slot);
            place_one_at(over_slot);
        }
    }
}
