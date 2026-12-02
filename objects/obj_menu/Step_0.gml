// Garante GUI e superfície corretas mesmo após a primeira criação ou troca de sala.
if (!instance_exists(obj_camera)) settings_sync_render();
// A área 1280x720 do menu fica centralizada na interface; o mouse é medido dentro dela
var ui_x = (display_get_gui_width() - gui_w) / 2;
var ui_y = (display_get_gui_height() - gui_h) / 2;
var mouse_gui_x = device_mouse_x_to_gui(0) - ui_x;
var mouse_gui_y = device_mouse_y_to_gui(0) - ui_y;

// Lista de resoluções aberta: a roda do mouse rola a lista
if (dropdown_open) {
    var scroll_max = max(0, array_length(get_resolution_options()) - dropdown_visible);
    dropdown_scroll = clamp(dropdown_scroll + mouse_wheel_down() - mouse_wheel_up(), 0, scroll_max);
}

// Botão temporário de voltar à resolução padrão
if (revert_timer > 0) {
    revert_timer -= 1;

    if (mouse_check_button_pressed(mb_left)) {
        if (point_in_rectangle(mouse_gui_x, mouse_gui_y, revert_x, revert_y, revert_x + revert_w, revert_y + revert_h)) {
            // Clicou no botão: volta ao padrão (e o clique não vale para mais nada)
            run_action("revert_resolution");
            exit;
        }

        // Clicou em qualquer outro lugar: o botão some e a resolução fica
        revert_timer = 0;
        exit;
    }
}

// Esperando uma tecla nova para um controle
if (waiting_key != "") {
    if (keyboard_check_pressed(vk_anykey)) {
        var new_key = keyboard_lastkey;

        // Esc cancela; as outras teclas viram o controle
        if (new_key != vk_escape) {
            // Se outra ação já usa essa tecla, as duas trocam de tecla
            var controls = global.settings.controls;
            var old_key = controls[$ waiting_key];
            for (var i = 0; i < array_length(control_actions); i++) {
                var other_action = control_actions[i];
                if (other_action != waiting_key && controls[$ other_action] == new_key) {
                    controls[$ other_action] = old_key;
                }
            }
            controls[$ waiting_key] = new_key;
            settings_save();
        }
        waiting_key = "";
        keyboard_lastkey = 0;
    }
    buttons = build_buttons();
    exit;
}

// Entrada dedicada para os menus online; nunca grava senha ou código no disco.
if (online_field!="") {
    var _value=string_copy(keyboard_string,1,(online_field=="email" || online_field=="url")?254:(online_field=="code"?12:(online_field=="password"?64:(online_field=="friend"?10:32))));
    switch (online_field) {
        case "url": online_url_input=_value; break;
        case "email": online_email=_value; break;
        case "code": online_code=string_digits(_value); _value=online_code; break;
        case "password": online_password=_value; break;
        case "room": online_room_id=_value; break;
        case "friend": online_friend_code=string_digits(_value); _value=online_friend_code; break;
    }
    keyboard_string=_value;
    if (keyboard_check_pressed(vk_enter)) online_clear_field();
}
if (screen!="online_sync" && online_request!=-1 && current_time-sync_request_started>20000) { online_notice=online_route=="/auth/logout"?"Conta desconectada neste dispositivo. Não foi possível confirmar a revogação no servidor.":"Tempo de conexão excedido. Tente novamente."; online_request=-1; online_route=""; }
if (screen=="online_sync") {
    if (sync_build!="" && sync_target=="" && is_struct(sync_factory) && !is_struct(sync_factory.vote) && !sync_factory.ended && mouse_check_button_pressed(mb_left) && point_in_rectangle(mouse_gui_x,mouse_gui_y,72,225,864,543)) {
        var _p=sync_players[$ global.online_account.id];
        if (_p!=undefined) { var _cat=sync_catalog_pick(); if(sync_build!="build_industry" || _cat!=undefined) sync_queue(sync_build,sync_build=="build_industry"?_cat.id:"",sync_dir,mouse_gui_x-470+_p.x,mouse_gui_y-385+_p.y); }
    }
    if (online_request!=-1 && current_time-sync_request_started>5000) {
        online_request=-1; online_route=""; sync_retry+=1; online_notice="Conexão instável. Repetindo solicitação...";
    }
    if (sync_auto_reconnect && sync_need_resume && online_request==-1 && current_time-sync_last_poll>=2000) {
        sync_last_poll=current_time; sync_auto_reconnect=false;
        online_call("/sync/resume",{id:online_room.id,previous:sync_connection});
    }
    if (sync_connection!="" && !sync_need_resume && online_request==-1 && current_time-sync_last_poll>=200+min(1800,sync_retry*300)) {
        sync_last_poll=current_time;
        if (sync_pending==undefined) {
            if (sync_target!="" && current_time-sync_last_success<5000) {
                if (current_time-sync_last_renew>=2000) { if (sync_queue("renew",sync_target)) sync_last_renew=current_time; }
            } else {
                var _keys=global.settings.controls;
                var _dx=keyboard_check(_keys.right)-keyboard_check(_keys.left);
                var _dy=keyboard_check(_keys.down)-keyboard_check(_keys.up);
                // Send zero direction as well to bound movement after inactivity.
                if (_dx!=0 || _dy!=0) sync_queue("move","",1,_dx,_dy);
            }
        }
        online_call("/sync/exchange",{id:online_room.id,connection:sync_connection,since:sync_revision,command:sync_pending});
    }
}
if (screen=="online_lobby" && online_request==-1 && current_time-online_last_poll>=5000 && online_room!=undefined) {
    online_last_poll=current_time;
    online_call("/lobby/status",{id:online_room.id});
}
// Tela de novo jogo: só dígitos, até o limite
if (screen == "new_game") {
    seed_input = string_copy(string_digits(keyboard_string), 1, seed_max_digits);
    keyboard_string = seed_input;
}

// Atalhos de teclado (Esc fecha a lista, volta uma tela ou, na pausa, volta ao jogo)
if (input_delay > 0) {
    input_delay -= 1;
} else if (keyboard_check_pressed(vk_escape)) {
    if (dropdown_open) {
        dropdown_open = false;
    } else if (screen != "main") {
        run_action("back");
    } else if (in_game && !game_over) {
        run_action("resume");
        exit;
    }
}
if (keyboard_check_pressed(vk_enter) && screen == "new_game") {
    run_action("start");
}

// Aba de som: clicar ou arrastar a barra muda o volume geral
if (screen == "settings" && settings_tab == "audio") {
    var over_bar = point_in_rectangle(mouse_gui_x, mouse_gui_y, volume_bar_x - 10, volume_bar_y, volume_bar_x + volume_bar_w + 10, volume_bar_y + volume_bar_h);
    if (mouse_check_button_pressed(mb_left) && over_bar) {
        dragging_volume = true;
    }

    if (dragging_volume) {
        if (mouse_check_button(mb_left)) {
            // Posição do mouse na barra vira o volume (de 0 a 1, em passos de 1%)
            var new_volume = clamp((mouse_gui_x - volume_bar_x) / volume_bar_w, 0, 1);
            global.settings.audio.master_volume = round(new_volume * 100) / 100;
            settings_apply_audio();
        } else {
            // Soltou o botão: grava
            dragging_volume = false;
            settings_save();
        }
    }
} else {
    dragging_volume = false;
}

// Botões da tela atual e qual está sob o mouse
buttons = build_buttons();
hover_index = -1;
for (var i = 0; i < array_length(buttons); i++) {
    var button = buttons[i];
    if (!button.enabled) continue;  // Botão desativado não reage

    if (point_in_rectangle(mouse_gui_x, mouse_gui_y, button.x, button.y, button.x + button.w, button.y + button.h)) {
        hover_index = i;
    }
}

// Clique
if (mouse_check_button_pressed(mb_left)) {
    // Com a lista de resoluções aberta, só ela e a caixa respondem; um clique fora só fecha a lista
    if (dropdown_open) {
        var clicked_id = (hover_index != -1) ? buttons[hover_index].id : "";
        if (clicked_id != "res_toggle" && string_pos("res_option_", clicked_id) != 1) {
            dropdown_open = false;
            hover_index = -1;
        }
    }

    if (hover_index != -1) {
        run_action(buttons[hover_index].id);
        if (instance_exists(id)) {
            buttons = build_buttons();
            hover_index = -1;
        }
    }
}
