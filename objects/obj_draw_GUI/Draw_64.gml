// Posicionando uma construção: instruções e botão de cancelar
if (placing_type != "") {
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(c_white);
    draw_text(gui_w / 2, 40, "Clique esquerdo: construir aqui   Clique direito / Esc: cancelar");
    if (!placing_valid) {
        draw_set_color(c_red);
        draw_text(gui_w / 2, 64, "Local inválido: precisa ser grama livre ao seu alcance");
        draw_set_color(c_white);
    }

    // Botão de cancelar, no mesmo estilo dos menus
    var cancel_button = make_button("cancel", "Cancelar", cancel_x, cancel_y, cancel_w, cancel_h, true, undefined);
    var over_cancel = point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), cancel_x, cancel_y, cancel_x + cancel_w, cancel_y + cancel_h);
    draw_ui_button(cancel_button, over_cancel);
    draw_text_transformed(cancel_x + cancel_w / 2, cancel_y + cancel_h / 2, "Cancelar", 1.25, 1.25, 0);

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

if (!show_inventory) exit;

draw_sprite(spr_back_inventory, 0, panel_x, panel_y);

// Espaço de venda: painel à direita com 1 slot
if (sell_open) {
    draw_sprite(spr_back_venda, 0, sell_panel_x, sell_panel_y);

    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text_transformed(sell_panel_x + sell_panel_w / 2, sell_panel_y + 18, "VENDA", 0.8, 0.8, 0);
    draw_sprite(spr_inventory, 0, sell_slot_x, sell_slot_y);
    draw_text_transformed(sell_panel_x + sell_panel_w / 2, sell_panel_y + 88, "Solte aqui", 0.8, 0.8, 0);
}

if (instance_exists(industrial_target)) {
    var machine = industrial_target;
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    if (machine.item_type == "esteira") {
        draw_text(craft_x, craft_y, "Esteira - Combustível");
        draw_text(craft_x, craft_y + 72, "Energia: " + string_format(machine.fuel_timer / game_get_speed(gamespeed_fps), 0, 1) + " s");
    } else {
        draw_text(craft_x, craft_y, item_names[$ machine.item_type] + " - Entrada");
    }
    for (var i = 0; i < array_length(machine.input_slots); i++) {
        var sx = craft_x + (i mod 5)*slot_size;
        var sy = craft_y + 32 + (i div 5)*slot_size;
        draw_sprite(spr_inventory,0,sx,sy);
        var entry = machine.input_slots[i];
        if (entry != undefined) {
            draw_item_icon(entry.type, sx + slot_size / 2, sy + slot_size / 2, slot_size, 1);
            draw_text(sx+16,sy+16,string(entry.qty));
        }
    }
    if (machine.item_type == "serraria") {
        draw_text(craft_x,craft_y+108,"Saída");
        for (var i = 0; i < array_length(machine.output_slots); i++) {
            var sx = craft_x+i*slot_size;
            var sy = craft_y+128;
            draw_sprite(spr_inventory,0,sx,sy);
            var entry = machine.output_slots[i];
            if (entry != undefined) {
                draw_item_icon(entry.type, sx + slot_size / 2, sy + slot_size / 2, slot_size, 1);
                draw_text(sx+16,sy+16,string(entry.qty));
            }
        }
    }
} else {
// Crafting (na parte vazia do painel): abas, grade de receitas e detalhes da receita sob o mouse

draw_set_halign(fa_center);
draw_set_valign(fa_middle);
for (var i = 0; i < array_length(craft_buttons); i++) {
    var craft_button = craft_buttons[i];
    draw_ui_button(craft_button, i == craft_hover);

    if (craft_button.recipe == undefined) {
        // Aba: a categoria aberta fica em amarelo
        draw_set_color((craft_button.id == "tab_" + craft_tab) ? c_yellow : c_white);
        draw_text_transformed(craft_button.x + craft_button.w / 2, craft_button.y + craft_button.h / 2, craft_button.label, 0.8, 0.8, 0);
        draw_set_color(c_white);
    } else {
        // Receita: o ícone do item, o mesmo do inventário
        draw_item_icon(craft_button.recipe.result, craft_button.x + craft_cell / 2, craft_button.y + craft_cell / 2, craft_cell, craft_button.enabled ? 1 : 0.4);
    }
}

draw_set_halign(fa_left);
draw_set_valign(fa_top);
var detail_x = craft_x;
if (craft_hover != -1 && craft_buttons[craft_hover].recipe != undefined) {
    var hovered_recipe = craft_buttons[craft_hover].recipe;

    draw_text_transformed(detail_x, craft_detail_y, hovered_recipe.name, 1, 1, 0);
    draw_text_transformed(detail_x, craft_detail_y + 20, hovered_recipe.description, 0.8, 0.8, 0);

    // Materiais: verde se tem o bastante, vermelho se falta
    for (var i = 0; i < array_length(hovered_recipe.cost); i++) {
        var cost = hovered_recipe.cost[i];
        var owned = count_item(cost.type);
        draw_set_color((owned >= cost.qty) ? c_lime : c_red);
        draw_text_transformed(detail_x, craft_detail_y + 40 + i * 16, item_names[$ cost.type] + ": " + string(owned) + "/" + string(cost.qty), 0.8, 0.8, 0);
    }
    draw_set_color(c_white);
    draw_text_transformed(detail_x, craft_detail_y + 90, "Esq: 1   Dir: 5   Shift: máximo", 0.8, 0.8, 0);
} else if (array_length(get_craft_recipes()) == 0) {
    draw_text_transformed(detail_x, craft_detail_y, "Nenhuma receita ainda", 0.8, 0.8, 0);
}

}

// Quantidades alinhadas ao canto inferior direito do slot
draw_set_halign(fa_right);
draw_set_valign(fa_bottom);

for (var i = 0; i < inventory_cols * inventory_rows; i++) {
    var slot_x = inventory_x + (i mod inventory_cols) * slot_size;
    var slot_y = inventory_y + (i div inventory_cols) * slot_size;
    draw_sprite(spr_inventory, 0, slot_x, slot_y);

    var slot = inventory[i];
    if (slot == undefined) continue;

    // Os sprites dos itens têm origem no centro
    draw_item_icon(slot.type, slot_x + slot_size / 2, slot_y + slot_size / 2, slot_size, 1);

    if (slot.qty > 1) {
        draw_text_transformed(slot_x + 30, slot_y + 31, string(slot.qty), 0.8, 0.8, 0);
    }
}

// A pilha da mão acompanha o mouse, por cima de tudo
if (held != undefined) {
    var held_x = device_mouse_x_to_gui(0);
    var held_y = device_mouse_y_to_gui(0);

    draw_item_icon(held.type, held_x, held_y, slot_size, 1);
    if (held.qty > 1) {
        draw_text_transformed(held_x + 14, held_y + 15, string(held.qty), 0.8, 0.8, 0);
    }
}

draw_set_halign(fa_left);
draw_set_valign(fa_top);
