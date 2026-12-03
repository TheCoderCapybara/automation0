// Garante GUI e superfície corretas mesmo após a primeira criação ou troca de sala.
if (!instance_exists(obj_camera)) settings_sync_render();
// A área 1280x720 do menu fica centralizada na interface; o mouse é medido dentro dela
var ui_x = (display_get_gui_width() - gui_w) / 2;
var ui_y = (display_get_gui_height() - gui_h) / 2;
var mouse_gui_x = device_mouse_x_to_gui(0) - ui_x;
var mouse_gui_y = device_mouse_y_to_gui(0) - ui_y;
var _sync_consumed=false;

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
    sync_camera_step();
    if(is_struct(sync_factory) && !is_struct(sync_factory.vote) && !sync_factory.ended && !sync_paused && !sync_need_resume){
        var _keys=global.settings.controls;
        var _left=mouse_check_button_pressed(mb_left),_right=mouse_check_button_pressed(mb_right);
        var _hi=(mouse_gui_y>=sync_hot_y&&mouse_gui_y<sync_hot_y+36&&mouse_gui_x>=sync_hot_x&&mouse_gui_x<sync_hot_x+360)?floor((mouse_gui_x-sync_hot_x)/36):-1;
        var _wheel = mouse_wheel_down()-mouse_wheel_up();
        if(_wheel!=0){var _next=(sync_selected+_wheel+10) mod 10;if(sync_panel==""&&sync_target=="")sync_select_slot(_next);else{sync_selected=_next;sync_clear_build();}}
        if(keyboard_check_pressed(_keys.inventory)){
            if(sync_target!="")sync_queue("close",sync_target);
            else{sync_panel=sync_panel=="inventory"?"":"inventory";sync_clear_build();}
        }
        if(sync_panel=="land"){
            if(_right){sync_panel="";_sync_consumed=true;}
            if(_left){var _sector=sync_land_at(mouse_gui_x,mouse_gui_y);if(_sector!=undefined&&_sector.canBuy)sync_queue("buy_land","",_sector.id);_sync_consumed=true;}
        }else if(sync_panel=="inventory"){
            if(sync_modern()&&_left&&point_in_rectangle(mouse_gui_x,mouse_gui_y,24,140,172,170)){sync_panel="land";_sync_consumed=true;}
            var _max_row=max(0,ceil(array_length(sync_craft_list())/10)-8);
            if(_left&&point_in_rectangle(mouse_gui_x,mouse_gui_y,714,220,727,475)&&_max_row>0){sync_craft_scroll=clamp(round((mouse_gui_y-220)/255*_max_row),0,_max_row);_sync_consumed=true;}
            var _inv=sync_inventory_hit(mouse_gui_x,mouse_gui_y);
            var _cat=sync_craft_hit(mouse_gui_x,mouse_gui_y);
            var _pin=_inv!=undefined&&sync_cat(_inv.id)!=undefined?_inv.id:(_cat!=undefined&&sync_cat(_cat.id)!=undefined?_cat.id:"");
            if(_left&&_pin!="")sync_pin=_pin;
            if(_left&&_inv!=undefined&&sync_cat(_inv.id)!=undefined){
                var _slot=-1;for(var _h=0;_h<10;_h++)if(sync_hotbar[_h]==_inv.id){_slot=_h;break;}
                if(_slot<0)for(var _h=0;_h<10;_h++)if(sync_hotbar[_h]==""){sync_pin_slot(_h,_inv.id);_slot=_h;break;}
                if(_slot<0){online_notice="Libere um slot da barra rápida (botão direito).";}else{sync_panel="";sync_select_slot(_slot);_sync_consumed=true;}
            }
            for(var _h=0;_h<10;_h++)if(_pin!=""&&keyboard_check_pressed(ord(string((_h+1) mod 10))))sync_pin_slot(_h,_pin);
            if(_left&&_cat!=undefined){if(sync_modern())sync_queue("craft_enqueue",_cat.key,keyboard_check(vk_shift)?5:1);else sync_queue("craft_industry",_cat.id);}
            if(_left&&sync_modern()&&is_array(sync_factory[$ "craftQueue"])&&point_in_rectangle(mouse_gui_x,mouse_gui_y,36,535,716,571)){
                var _qi=floor((mouse_gui_x-36)/36);if(_qi<array_length(sync_factory.craftQueue))sync_queue("craft_cancel","",sync_factory.craftQueue[_qi].id);_sync_consumed=true;
            }
            if(_right&&_hi<0){sync_panel="";_sync_consumed=true;}
            if((_left||_right)&&!(mouse_gui_x>gui_w-130&&mouse_gui_y<80))_sync_consumed=true;
        }else if(sync_panel==""&&sync_target==""){
            for(var _h=0;_h<10;_h++)if(keyboard_check_pressed(ord(string((_h+1) mod 10))))sync_select_slot(_h);
            if(sync_build!=""&&keyboard_check_pressed(ord("R")))sync_dir=(sync_dir+1) mod 4;
            if(_hi<0&&mouse_gui_x>=0&&mouse_gui_x<gui_w&&mouse_gui_y>=0&&mouse_gui_y<sync_hot_y-12&&!(mouse_gui_x<292&&mouse_gui_y<140)&&!(mouse_gui_x>gui_w-130&&mouse_gui_y<80)){
                var _wx=sync_world_x(mouse_gui_x),_wy=sync_world_y(mouse_gui_y);
                if(_right&&sync_build!=""){sync_clear_build();_sync_consumed=true;}
                else if(_left&&sync_build!=""&&sync_selected>=0){
                    var _kind=sync_hotbar[sync_selected];
                    if(sync_qty(_kind)>0)sync_queue(sync_build,(sync_build=="build_industry"||sync_build=="build_logistics")?_kind:"",sync_dir,_wx,_wy);
                    else sync_clear_build();
                    _sync_consumed=true;
                }else if(_left||(mouse_check_button(mb_left)&&current_time-sync_attack_at>=667)){
                    var _rid=sync_find_target("resource",_wx,_wy);
                    if(current_time-sync_attack_at>=667){
                        if(_rid!=""){if(sync_queue("gather",_rid))sync_attack_at=current_time;}
                        else{var _target=sync_find_target("demolish",_wx,_wy);if(_target!=""&&sync_queue("demolish",_target))sync_attack_at=current_time;}
                    }
                    _sync_consumed=true;
                }else if(_right||keyboard_check_pressed(_keys.interact)){
                    var _self=sync_players[$ global.online_account.id];
                    var _sell=sync_factory.sell;
                    if(_self!=undefined&&point_distance(_wx,_wy,_sell.x,_sell.y)<=54&&point_distance(_self.x,_self.y,_sell.x,_sell.y)<=150)sync_panel="sell";
                    else{var _mid=sync_find_target("machine",_wx,_wy);if(_mid!="")sync_queue("open",_mid);else if(sync_modern()&&sync_factory.levels[$ "husbandry"]>0){var _rid=sync_find_target("resource",_wx,_wy);if(_rid!="")sync_queue("tame",_rid);}}
                    _sync_consumed=true;
                }
            }
        }
        if(_hi>=0&&(_left||_right)&&sync_target==""){
            if(_right){sync_pin_slot(_hi,"");if(sync_selected==_hi)sync_clear_build();}
            else if(sync_panel=="inventory"&&sync_pin!="")sync_pin_slot(_hi,sync_pin);
            else if(sync_panel=="")sync_select_slot(_hi);
            _sync_consumed=true;
        }
    }else if(is_struct(sync_factory)&&is_struct(sync_factory.vote)){sync_clear_build();sync_panel="";}
    if (online_request!=-1 && current_time-sync_request_started>5000) {
        online_request=-1; online_route=""; sync_retry+=1; online_notice="Conexão instável. Repetindo solicitação...";
    }
    if (sync_auto_reconnect && sync_need_resume && online_request==-1 && current_time-sync_last_poll>=2000) {
        sync_last_poll=current_time; sync_auto_reconnect=false;
        online_call("/sync/resume",{id:online_room.id,previous:sync_connection});
    }
    if(sync_exit_requested&&online_request==-1&&sync_pending==undefined){
        if(sync_need_resume||sync_connection==""){sync_exit_requested=false;sync_deferred=undefined;screen="game_type";online_room=undefined;exit;}
        online_call("/sync/disconnect",{id:online_room.id,connection:sync_connection});exit;
    }
    if (sync_connection!="" && !sync_need_resume && online_request==-1 && current_time-sync_last_poll>=200+min(1800,sync_retry*300)) {
        sync_last_poll=current_time;
        if(sync_pending==undefined&&sync_deferred!=undefined&&!sync_exit_requested){var _cmd=sync_deferred;sync_deferred=undefined;sync_queue(_cmd.kind,_cmd.machine,_cmd.qty,_cmd.dx,_cmd.dy);}
        if (sync_pending==undefined&&!sync_exit_requested) {
            if (sync_target!="" && (sync_paused || (is_struct(sync_factory) && is_struct(sync_factory.vote)))) { sync_queue("close",sync_target); }
            else if (sync_target!="" && current_time-sync_last_success<5000) {
                if (current_time-sync_last_renew>=2000) { if (sync_queue("renew",sync_target)) sync_last_renew=current_time; }
            } else if (!sync_paused && sync_panel=="" && is_struct(sync_factory) && !is_struct(sync_factory.vote) && !sync_factory.ended) {
                var _keys=global.settings.controls;
                var _dx=keyboard_check(_keys.right)-keyboard_check(_keys.left);
                var _dy=keyboard_check(_keys.down)-keyboard_check(_keys.up);
                // Send zero direction as well to bound movement after inactivity.
                if (_dx!=0 || _dy!=0) sync_queue("move","",1,_dx,_dy);
            }
        }
        online_call("/sync/exchange",{id:online_room.id,connection:sync_connection,since:sync_revision,landRevision:sync_land_rev,command:sync_pending});
    }
}
if (screen=="online_lobby" && online_request==-1 && current_time-online_last_poll>=5000 && online_room!=undefined) {
    online_last_poll=current_time;
    online_call("/lobby/status",{id:online_room.id});
}
if (screen=="online_join"&&!online_mine_mode&&online_field==""&&online_request==-1&&current_time-online_last_poll>=5000){online_last_poll=current_time;online_call("/lobbies",{});}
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

// Clique (as células da hotbar/inventário não atravessam para os botões).
if (mouse_check_button_pressed(mb_left) && !_sync_consumed) {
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
