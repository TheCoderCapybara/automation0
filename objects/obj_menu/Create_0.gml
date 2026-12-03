// Menu inicial: Continuar, Criar novo jogo e Configurações.
// Também é o menu de pausa do jogo (in_game = true): Voltar ao jogo, Configurações e Sair.
// E a tela de fim de jogo (game_over = true): Novo mundo, Digitar seed e Menu inicial.

// Dentro do jogo (pausa): o obj_game cria este objeto já com in_game = true
if (!variable_instance_exists(id, "in_game")) {
    in_game = false;
}
if (!variable_instance_exists(id, "game_over")) {
    game_over = false;
}

// Carrega as configurações (só na primeira vez) e aplica o vídeo e o som escolhidos
settings_init();
profile_init();
achievement_page=0;
online_statistics=undefined;
selected_scenario = "standard";
selected_economy = "classic";

// O menu é montado numa área de 1280x720 que fica centralizada na interface,
// seja qual for a proporção da tela (ver ui_x e ui_y no Step e no Draw)
gui_w = BASE_WIDTH;
gui_h = BASE_HEIGHT;

// --- Título (o nome do jogo ainda vai mudar) ---
title_text = in_game ? "Pausado" : "Automation";
if (game_over) {
    title_text = "FIM DE JOGO";
}
title_y = 150;

// --- Layout dos botões ---
button_w = 360;
button_h = 64;
button_gap = 20;
first_button_y = 324;  // Y do botão mais acima do menu principal

// --- Linhas da tela de configurações (legenda à esquerda e controle à direita) ---
row_x = gui_w / 2 + 20;
row_y = 215;
row_w = 300;
row_h = 40;
row_step = 48;

// --- Barra de volume ---
volume_bar_x = row_x;
volume_bar_y = row_y;
volume_bar_w = row_w;
volume_bar_h = row_h;
dragging_volume = false;  // true enquanto o jogador arrasta a barra

// --- Botão temporário para voltar à resolução padrão (aparece após mudar a resolução) ---
revert_duration = 5 * game_get_speed(gamespeed_fps);  // 5 segundos, em frames
revert_timer = 0;   // Frames restantes do botão (0 = escondido)
revert_w = 420;
revert_h = 70;
revert_x = (gui_w - revert_w) / 2;
revert_y = (gui_h - revert_h) / 2;

// --- Estado ---
start_screen = game_over ? "game_over" : "main";  // Tela inicial (e para onde o Voltar leva)
screen = start_screen;   // "main", "game_over", "new_game", "settings" ou "quit"
settings_tab = "controls";  // "controls", "video", "audio" ou "data"
data_notice = "";
waiting_key = "";        // Ação que espera uma tecla nova (vazio = nenhuma)
buttons = [];            // Botões da tela atual (refeitos todo frame)
hover_index = -1;        // Botão sob o mouse (-1 = nenhum)
dropdown_open = false;   // Lista de resoluções aberta
dropdown_scroll = 0;     // Primeira resolução visível da lista
dropdown_visible = 10;   // Quantas resoluções cabem na lista de uma vez
dropdown_row_h = 32;     // Altura de cada resolução na lista
input_delay = 2;         // Frames sem aceitar Esc (o Esc que pausou o jogo não pode já despausar)

// --- Último jogo salvo ---
// Resumos em cache: não reler os quatro mundos a cada frame.
save_summaries = [];
selected_save_slot = save_active_slot();
delete_save_slot = -1;
slot_notice = "";
if (variable_global_exists("save_menu_error")) {
    slot_notice = global.save_menu_error;
    global.save_menu_error = "";
}
refresh_save_slots = function() {
    save_summaries = [];
    for (var i = 1; i <= SAVE_SLOT_COUNT; i++) array_push(save_summaries, save_slot_summary(i));
};
open_save_slots = function() {
    refresh_save_slots();
    screen = "save_slots";
};
prepare_new_game = function(_slot) {
    selected_save_slot = _slot;
    selected_scenario = "standard";
    selected_economy = "classic";
    seed_input = "";
    keyboard_string = "";
    slot_notice = "";
    screen = "new_game";
};
if (slot_notice != "" && !in_game) open_save_slots();


// Infraestrutura online experimental, isolada do mundo local.
if (!variable_global_exists("online_session")) global.online_session="";
if (!variable_global_exists("online_account")) global.online_account=undefined;
if (!variable_global_exists("online_session_url")) global.online_session_url="";
online_url=environment_get_variable("AUTOMATION_ONLINE_URL");
if (online_url=="") { ini_open("online.ini"); online_url=ini_read_string("server","url","https://automation0-production.up.railway.app"); ini_close(); }
while (string_length(online_url)>0 && string_char_at(online_url,string_length(online_url))=="/") online_url=string_delete(online_url,string_length(online_url),1);
online_url_input=online_url;
online_allowed=string_pos("https://",online_url)==1 || online_url=="http://127.0.0.1:8787";
// Sessão local, separada dos mundos e dos backups privados. Nunca grave OTPs.
online_saved_session="";
online_token_valid=function(_token) {
    if (!is_string(_token) || string_length(_token)!=64) return false;
    for (var _i=1;_i<=64;_i++) {
        if (string_pos(string_char_at(_token,_i),"0123456789abcdef")==0) return false;
    }
    return true;
};
online_forget_session=function() {
    global.online_session=""; global.online_account=undefined; global.online_session_url="";
    online_saved_session="";
    if (file_exists("online_session.ini")) file_delete("online_session.ini");
};
online_store_session=function(_token) {
    if (!online_allowed || !online_token_valid(_token)) return;
    online_saved_session=_token;
    global.online_session_url=online_url;
    ini_open("online_session.ini");
    ini_write_string("session","server",online_url);
    ini_write_string("session","token",_token);
    ini_close();
};
// Não reutilizar credenciais de outro servidor, mesmo após recriar o menu.
if (global.online_session!="" && (global.online_session_url!=online_url || !online_allowed)) {
    global.online_session=""; global.online_account=undefined; global.online_session_url="";
}
if (file_exists("online_session.ini")) {
    ini_open("online_session.ini");
    var _saved_server=ini_read_string("session","server","");
    var _saved_token=ini_read_string("session","token","");
    ini_close();
    if (online_allowed && _saved_server==online_url && online_token_valid(_saved_token)) {
        online_saved_session=_saved_token;
    }
}
online_request=-1;
online_route="";
online_notice="";
online_email="";
online_code="";
online_field="";
online_password="";
online_room_id="";
online_friend_code="";
online_members=2;
online_listed=false;
online_room_page=0; online_mine_mode=false; online_public_enabled=undefined;
online_economy="classic";
online_scenario="standard";
online_rooms=[];
online_room=undefined;
online_friends=[];
online_page=0;
online_return="game_type";
online_last_poll=0;
online_show_password=false;
online_cloud_slot=1;
online_cloud_revision=-1;
online_cloud_data=undefined;
online_cloud_confirm=false;
sync_connection="";
sync_revision=-1;
sync_seq=0;
sync_players={};
sync_machines={};
sync_inventory={log:0,plank:0,stone:0};
sync_factory=undefined;
sync_build="";
sync_dir=0;
sync_catalog_index=0;
sync_sell_index=0;
sync_module_index=0;
sync_module_pick=function(){if(!is_struct(sync_factory)||!is_array(sync_factory[$ "moduleChoices"])||array_length(sync_factory.moduleChoices)==0)return undefined;sync_module_index=clamp(sync_module_index,0,array_length(sync_factory.moduleChoices)-1);return sync_factory.moduleChoices[sync_module_index];};
sync_sell_pick=function(){if(!is_struct(sync_factory)||!is_array(sync_factory[$ "inventoryLabels"]))return undefined;var _items=[];for(var _j=0;_j<array_length(sync_factory.inventoryLabels);_j++){var _item=sync_factory.inventoryLabels[_j];if(_item.price>0)array_push(_items,_item);}if(array_length(_items)==0)return undefined;sync_sell_index=clamp(sync_sell_index,0,array_length(_items)-1);return _items[sync_sell_index];};
sync_catalog_pick=function(){if(!is_struct(sync_factory)||!is_array(sync_factory[$ "catalog"])||array_length(sync_factory.catalog)==0)return undefined;sync_catalog_index=clamp(sync_catalog_index,0,array_length(sync_factory.catalog)-1);return sync_factory.catalog[sync_catalog_index];};
sync_pending=undefined;
sync_deferred=undefined; sync_exit_requested=false;
sync_target="";
sync_last_poll=0;
sync_last_success=0;
sync_request_started=0;
sync_retry=0;
sync_auto_reconnect=false;
sync_last_renew=0;
sync_need_resume=false;
sync_paused=false;
sync_panel="";
sync_zoom=1.5;
sync_cam_x=0; sync_cam_y=0;
sync_visual={};
sync_hotbar=array_create(10,"");
sync_selected=0;
sync_craft_scroll=0;
sync_pin="";
sync_hot_x=floor((gui_w-360)/2);
sync_hot_y=gui_h-44;
ini_open("online_hotbar.ini");
for(var _h=0;_h<10;_h++) sync_hotbar[_h]=ini_read_string("hotbar",string(_h),"");
ini_close();
sync_pin_slot=function(_h,_kind) {
    if(_h<0 || _h>=10) return;
    sync_hotbar[_h]=_kind;
    ini_open("online_hotbar.ini"); ini_write_string("hotbar",string(_h),_kind); ini_close();
};
sync_qty=function(_kind) { var _q=sync_inventory[$ _kind]; return is_real(_q)?_q:0; };
sync_land_cells={}; sync_land_rev=-1; sync_attack_at=-1000;
sync_land_layout=function(){var _l=sync_factory.land;var _cell=max(1,min(floor((gui_w-96)/_l.width),floor((gui_h-192)/_l.height)));return {cell:_cell,x:floor((gui_w-_l.width*_cell)/2),y:floor((gui_h-_l.height*_cell)/2)};};
sync_land_at=function(_x,_y){var _l=sync_factory.land,_p=sync_land_layout(),_tx=floor((_x-_p.x)/_p.cell),_ty=floor((_y-_p.y)/_p.cell);for(var _j=0;_j<array_length(_l.sectors);_j++){var _s=_l.sectors[_j];if(_tx>=_s.left&&_tx<_s.right&&_ty>=_s.top&&_ty<_s.bottom)return _s;}return undefined;};
sync_modern=function(){return is_struct(sync_factory)&&sync_factory[$ "simulationVersion"]==2;};
sync_icon=function(_kind,_x,_y,_size,_alpha=1) {
    var _spr=_kind=="bridge"?spr_chao_jangada:asset_get_index("spr_"+_kind);
    if(_spr<0) return;
    var _w=sprite_get_width(_spr), _h=sprite_get_height(_spr);
    var _z=min((_size-6)/max(1,_w),(_size-6)/max(1,_h));
    draw_sprite_ext(_spr,0,_x+(sprite_get_xoffset(_spr)-_w/2)*_z,_y+(sprite_get_yoffset(_spr)-_h/2)*_z,_z,_z,0,c_white,_alpha);
};
sync_cat=function(_kind) {
    if(!is_struct(sync_factory)||!is_array(sync_factory[$ "catalog"])) return undefined;
    for(var _j=0;_j<array_length(sync_factory.catalog);_j++) if(sync_factory.catalog[_j].id==_kind) return sync_factory.catalog[_j];
    return undefined;
};
sync_select_slot=function(_h) {
    if(_h<0||_h>=10) return;
    sync_build=""; sync_selected=_h;
    var _kind=sync_hotbar[_h];
    if(_kind=="" || sync_qty(_kind)<=0 || sync_cat(_kind)==undefined) return;
    sync_build=_kind=="bridge"?"build_bridge":(sync_modern()&&(string_pos("esteira",_kind)==1||_kind=="divisor"||_kind=="unificador")?"build_logistics":(_kind=="serraria"?"build_saw":(_kind=="esteira"?"build_belt":"build_industry")));
};
sync_clear_build=function(){sync_build="";};
sync_world_x=function(_x){return sync_cam_x+(_x-gui_w/2)/sync_zoom;};
sync_world_y=function(_y){return sync_cam_y+(_y-gui_h/2)/sync_zoom;};
sync_screen_x=function(_x){return gui_w/2+(_x-sync_cam_x)*sync_zoom;};
sync_screen_y=function(_y){return gui_h/2+(_y-sync_cam_y)*sync_zoom;};
sync_visible=function(_x,_y){return _x>=-96&&_x<=gui_w+96&&_y>=-96&&_y<=gui_h+96;};
sync_camera_step=function(){
    var _ids=variable_struct_get_names(sync_players);
    for(var _j=0;_j<array_length(_ids);_j++){
        var _p=sync_players[$ _ids[_j]],_v=sync_visual[$ _ids[_j]];
        if(_v==undefined){_v={x:_p.x,y:_p.y,frame:0,flip:1,moving:false};sync_visual[$ _ids[_j]]=_v;}
        var _dx=_p.x-_v.x,_dy=_p.y-_v.y;
        _v.moving=point_distance(_v.x,_v.y,_p.x,_p.y)>1;
        if(_v.moving){if(abs(_dx)>1)_v.flip=sign(_dx);_v.frame=abs(_dx)<1?(_dy>0?0:4):(abs(_dy)<1?2:(_dy>0?1:3));}
        _v.x=lerp(_v.x,_p.x,0.25); _v.y=lerp(_v.y,_p.y,0.25);
    }
    var _self=sync_visual[$ global.online_account.id];
    if(_self!=undefined){sync_cam_x=_self.x;sync_cam_y=_self.y;}
};
sync_find_target = function(_kind, _wx, _wy) {
    var _self=sync_players[$ global.online_account.id];
    if(_self==undefined||!is_struct(sync_factory))return "";
    var _best = "";
    var _dist = 1000000000;
    if(_kind=="resource"){
        for(var _j=0;_j<array_length(sync_factory.resources);_j++){
            var _r=sync_factory.resources[_j],_dd=point_distance(_wx,_wy,_r.x,_r.y);
            if(_dd<=42&&_dd<_dist&&point_distance(_self.x,_self.y,_r.x,_r.y)<=(sync_modern()?224:112)){_best=_r.id;_dist=_dd;}
        }
    }else{
        var _ids=variable_struct_get_names(sync_machines);
        for(var _j=0;_j<array_length(_ids);_j++){
            var _m=sync_machines[$ _ids[_j]],_dd=point_distance(_wx,_wy,_m.x,_m.y);
            if(_dd<=54&&_dd<_dist&&point_distance(_self.x,_self.y,_m.x,_m.y)<=(_kind=="demolish"?224:180)){_best=_m.id;_dist=_dd;}
        }
    }
    if(_kind=="demolish")for(var _j=0;_j<array_length(sync_factory.belts);_j++){
        var _b=sync_factory.belts[_j],_dd=point_distance(_wx,_wy,_b.x,_b.y);
        if(_dd<=42&&_dd<_dist&&point_distance(_self.x,_self.y,_b.x,_b.y)<=224){_best=_b.id;_dist=_dd;}
    }
    return _best;
};
sync_inventory_hit=function(_x,_y){
    if(_x<36||_x>=356||_y<220||_y>=476)return undefined;
    var _j=floor((_x-36)/32)+10*floor((_y-220)/32);
    if(!is_struct(sync_factory)||!is_array(sync_factory[$ "inventoryLabels"])||_j>=array_length(sync_factory.inventoryLabels))return undefined;
    return sync_factory.inventoryLabels[_j];
};
sync_craft_list=function(){if(!is_struct(sync_factory))return [];return is_array(sync_factory[$ "craftCatalog"])?sync_factory.craftCatalog:sync_factory.catalog;};
sync_craft_hit=function(_x,_y){
    if(_x<392||_x>=712||_y<220||_y>=476)return undefined;
    var _list=sync_craft_list(),_j=sync_craft_scroll*10+floor((_x-392)/32)+10*floor((_y-220)/32);
    return _j<array_length(_list)?_list[_j]:undefined;
};
sync_world_w=1024;
sync_world_h=576;
sync_apply=function(_data) {
    if (!is_array(_data[$ "players"]) || !is_array(_data[$ "machines"]) || !is_struct(_data[$ "inventory"]) || !is_real(_data[$ "revision"])) {
        sync_revision=-1; return false;
    }
    if (_data.full) {
        sync_players={}; sync_machines={};
        sync_world_w=_data.width; sync_world_h=_data.height;
    } else if (_data.base!=sync_revision || _data.revision<sync_revision) { sync_revision=-1; return false; }
    for (var _i=0;_i<array_length(_data.players);_i++) {
        var _p=_data.players[_i]; sync_players[$ _p.id]=_p;
    }
    for (var _i=0;_i<array_length(_data.machines);_i++) {
        var _m=_data.machines[_i]; sync_machines[$ _m.id]=_m;
    }
    var _incoming=_data[$ "factory"];
    if(!is_struct(_incoming)){sync_revision=-1;return false;}
    if(_incoming[$ "simulationVersion"]==2&&!is_struct(_incoming[$ "land"])){
        if(!is_struct(sync_factory)||!is_struct(sync_factory[$ "land"])||sync_land_rev!=_incoming[$ "landRevision"]){sync_revision=-1;return false;}
        _incoming.land=sync_factory.land;
    }
    sync_inventory=_data.inventory; sync_factory=_incoming; sync_revision=_data.revision;
    if(sync_modern()&&is_struct(sync_factory.land)&&(sync_land_rev!=sync_factory.land.revision||_data.full)){
        sync_land_cells={};sync_land_rev=sync_factory.land.revision;
        for(var _j=0;_j<array_length(sync_factory.land.sectors);_j++){var _s=sync_factory.land.sectors[_j];if(!_s.owned)continue;for(var _k=0;_k<array_length(_s.tiles);_k++){var _t=_s.tiles[_k];sync_land_cells[$ string(_t.tx)+":"+string(_t.ty)]={frame:_t.frame,biome:_s.biome,bridge:false};}}
        for(var _j=0;_j<array_length(sync_factory.land.bridges);_j++)sync_land_cells[$ sync_factory.land.bridges[_j]]={frame:0,biome:"mixed",bridge:true};
    }
    if (sync_target!="") {
        var _m=sync_machines[$ sync_target];
        if (_m==undefined || _m.lockedBy!=global.online_account.id) sync_target="";
    }
    if (is_real(_data[$ "ack"])) {
        sync_seq=max(sync_seq,_data.ack);
        if (sync_pending!=undefined && _data.ack>=sync_pending.seq) {
            if (is_struct(_data[$ "result"]) && !_data.result.ok) online_notice=_data.result.error;
            else if(sync_pending.kind=="craft_enqueue")online_notice="Pedido adicionado à fila de fabricação.";
            else if (sync_pending.kind=="open") { sync_target=sync_pending.machine; sync_clear_build(); sync_panel=""; }
            else if (sync_pending.kind=="build_saw" || sync_pending.kind=="build_belt" || sync_pending.kind=="build_industry" || sync_pending.kind=="build_logistics" || sync_pending.kind=="build_bridge") online_notice="Construção realizada.";
            sync_pending=undefined;
        }
    }
    if (sync_retry>0 && _data[$ "result"]==undefined) online_notice="";
    sync_last_success=current_time; sync_retry=0;
    return true;
};
sync_queue=function(_kind,_machine="",_qty=1,_dx=0,_dy=0) {
    if (sync_connection=="" || sync_need_resume || sync_exit_requested) return false;
    if(sync_pending!=undefined){
        if(_kind!="move"&&_kind!="renew"&&sync_deferred==undefined&&(sync_pending.kind=="move"||sync_pending.kind=="renew")){sync_deferred={kind:_kind,machine:_machine,qty:_qty,dx:_dx,dy:_dy};return true;}
        return false;
    }
    sync_seq+=1;
    sync_pending={kind:_kind,machine:_machine,qty:_qty,dx:_dx,dy:_dy,seq:sync_seq};
    return true;
};
sync_resource_near=function() {
    if (!is_struct(sync_factory)) return "";
    var _p=sync_players[$ global.online_account.id]; if (_p==undefined) return "";
    var _best=""; var _dist=112.001;
    for(var _i=0;_i<array_length(sync_factory.resources);_i++) { var _r=sync_factory.resources[_i]; var _d=point_distance(_p.x,_p.y,_r.x,_r.y); if (_d<_dist) { _dist=_d; _best=_r.id; } }
    return _best;
};
sync_nearest=function() {
    var _p=sync_players[$ global.online_account.id]; if (_p==undefined) return "";
    var _keys=variable_struct_get_names(sync_machines); var _best=""; var _dist=180.001;
    for(var _i=0;_i<array_length(_keys);_i++) {
        var _m=sync_machines[$ _keys[_i]]; var _d=point_distance(_m.x,_m.y,_p.x,_p.y);
        if (_d<_dist) { _dist=_d; _best=_m.id; }
    }
    return _best;
};
online_clear_field=function() { online_field=""; keyboard_string=""; };
online_focus=function(_field,_value) { online_field=_field; keyboard_string=_value; };
online_call=function(_route,_body) {
    // O porte nativo ainda não implementa transporte. Não acessar o servidor legado nem emitir OTP.
    online_notice="Multiplayer nativo em desenvolvimento nesta branch.";
    return;
    if (online_request!=-1) return;
    if (!online_allowed) { online_notice="Endereço de serviço inválido."; return; }
    online_clear_field();
    var _headers=ds_map_create();
    _headers[? "Content-Type"]="application/json";
    var _bearer=global.online_session;
    if (_route=="/account" && _bearer=="") _bearer=online_saved_session;
    if (_route!="/health" && _bearer!="") _headers[? "Authorization"]="Bearer "+_bearer;
    online_route=_route;
    sync_request_started=current_time;
    online_request=http_request(online_url+_route,_route=="/health"?"GET":"POST",_headers,_route=="/health"?"":json_stringify(_body));
    ds_map_destroy(_headers);
    if (online_request<0) { online_request=-1; online_notice="Não foi possível iniciar a conexão."; }
    else if (_route!="/sync/exchange") online_notice="Conectando...";
};
online_restore=function() {
    if (global.online_session=="" && online_saved_session!="" && online_request==-1) online_call("/account",{});
};
online_enter=function(_target) {
    online_clear_field();
    online_notice="";
    if (global.online_session=="") { online_return=_target; screen="online_account"; online_restore(); }
    else { screen=_target; if (_target=="online_join") {online_mine_mode=false;online_room_page=0;online_last_poll=current_time;online_call("/lobbies",{});} }
};
online_button=function(_id,_text,_x,_yy,_w,_ok=true) {
    var _poll=(screen=="online_sync"&&online_route=="/sync/exchange");
    var _b=make_button(_id,_text,_x,_yy,_w,_ok && (online_request==-1||_poll),"");
    _b.h=44;
    return _b;
};

// --- Tela de novo jogo: seed digitada ---
seed_input = "";
seed_max_digits = 9;

// Nomes das ações de controle, na ordem em que aparecem
control_actions = ["up", "down", "left", "right", "inventory", "interact"];
control_labels = {
    up: "Mover para cima",
    down: "Mover para baixo",
    left: "Mover para esquerda",
    right: "Mover para direita",
    inventory: "Abrir inventário",
    interact: "Interagir"
};

/// Cria um botão (struct) com posição, tamanho e texto
make_button = function(_id, _label, _x, _y, _w, _enabled, _caption) {
    return { id: _id, label: _label, x: _x, y: _y, w: _w, h: button_h, enabled: _enabled, caption: _caption };
};

/// Resoluções que o jogador pode escolher: { w: 0, h: 0 } (automática) e todas as da lista
get_resolution_options = function() {
    var options = [{ w: 0, h: 0 }];
    var available = video_get_available_resolutions();
    for (var i = 0; i < array_length(available); i++) {
        array_push(options, available[i]);
    }
    return options;
};

/// Monta a lista de botões da tela atual
build_buttons = function() {
    var list = [];
    var cx = gui_w / 2;
    var left = cx - button_w / 2;
    var step = button_h + button_gap;

    if (screen == "main" && in_game) {
        // Pausa, de cima para baixo: voltar ao jogo, configurações, sair
        array_push(list, make_button("resume", "Voltar ao jogo", left, (first_button_y-step), button_w, true, ""));
        array_push(list, make_button("settings", "Configurações", left, (first_button_y-step) + step, button_w, true, ""));
        array_push(list, make_button("quit", "Sair para o menu", left, (first_button_y-step) + step * 2, button_w, true, ""));
    }

    if (screen == "main" && !in_game) {
        // De cima para baixo: jogar, configurações, conquistas, sair
        array_push(list, make_button("play", "Jogar", left, first_button_y, button_w, true, ""));
        array_push(list, make_button("settings", "Configurações", left, first_button_y + step, button_w, true, ""));
        // Dois botões independentes na mesma linha, preservando a largura total.
        var _split_gap = 8;
        var _split_w = floor((button_w - _split_gap) / 2);
        array_push(list, make_button("achievements", "Conquistas", left, first_button_y + step * 2, _split_w, true, ""));
        array_push(list, make_button("statistics", "Estatísticas", left + _split_w + _split_gap, first_button_y + step * 2, button_w - _split_w - _split_gap, true, ""));
        array_push(list, make_button("quit", "Sair do jogo", left, first_button_y + step * 3, button_w, true, ""));
    }

    if (screen=="game_type") {
        array_push(list,make_button("local_worlds","Criar jogo / continuar",left,300,button_w,true,""));
        array_push(list,make_button("online_join_open","Encontrar partidas online",left,384,button_w,false,"Porte nativo em desenvolvimento"));
        array_push(list,make_button("online_create_open","Hostear partida",left,468,button_w,false,"Porte nativo em desenvolvimento"));
        array_push(list,online_button("online_account_open","Minha conta e amigos",left,552,button_w,false));
        array_push(list,make_button("back","Voltar",left,640,button_w,true,""));
    }
    if (screen=="online_server") {
        array_push(list,online_button("online_server_edit",online_url_input,cx-420,270,840));
        array_push(list,online_button("online_server_save","Salvar e testar conexão",cx-240,340,480));
        array_push(list,online_button("back","Voltar",left,640,button_w));
    }
    if (screen=="online_account") {
        if (global.online_session=="") {
            array_push(list,online_button("online_email",online_email==""?"Digitar e-mail":online_email,cx-240,270,480));
            array_push(list,online_button("online_send","Enviar código por e-mail",cx-240,326,480,online_email!=""));
            array_push(list,online_button("online_code",online_code==""?"Código (6 a 12 dígitos)":string_repeat("*",string_length(online_code)),cx-240,382,480));
            array_push(list,online_button("online_verify","Confirmar e entrar",cx-240,438,480,online_email!="" && string_length(online_code)>=6 && string_length(online_code)<=12));
            if (online_saved_session!="") array_push(list,online_button("online_restore","Restaurar sessão salva",cx-240,494,480));
        } else {
            array_push(list,online_button("online_friends_open","Amigos",cx-220,310,440));
            array_push(list,online_button("online_cloud_open","Backups privados",cx-220,366,440,!in_game));
            array_push(list,online_button("online_logout","Sair da conta",cx-220,422,440));
        }
        array_push(list,online_button("back","Voltar",left,640,button_w));
    }
    if (screen=="online_create") {
        array_push(list,online_button("online_players","Máximo: "+string(online_members)+" jogadores",cx-240,270,480));
        array_push(list,online_button("online_economy",online_economy=="free"?"Economia: leve":(online_economy=="industry"?"Economia: industrial":"Economia: clássica"),cx-240,326,480));
        array_push(list,online_button("online_password","Senha opcional: "+(online_password==""?"nenhuma":string_repeat("*",min(24,string_length(online_password)))),cx-240,382,480));
        array_push(list,online_button("online_create","Hostear partida",cx-240,438,480));
        array_push(list,online_button("online_visibility",online_listed?"Visibilidade: pública (se disponível)":"Visibilidade: privada",cx-240,550,480));
        array_push(list,online_button("online_scenario","Cenário: "+(online_scenario=="forest"?"Floresta":(online_scenario=="stone"?"Mineral":(online_scenario=="fertile"?"Fértil":(online_scenario=="highlands"?"Montanhas":"Padrão")))),cx-240,494,480));
        array_push(list,online_button("back","Voltar",left,640,button_w));
    }
    if (screen=="online_join") {
        array_push(list,online_button("online_room_id",online_room_id==""?"Código da sala":online_room_id,cx-240,228,480));
        array_push(list,online_button("online_password","Senha: "+(online_password==""?"nenhuma":string_repeat("*",min(24,string_length(online_password)))),cx-240,280,480));
        array_push(list,online_button("online_join","Entrar na sala",cx-240,332,230,online_room_id!=""));
        array_push(list,online_button("online_refresh","Atualizar lista",cx+10,332,230));
        array_push(list,online_button("sync_mine","Minhas sessões",cx+255,332,190));
        for (var _i=online_room_page*4;_i<min(online_room_page*4+4,array_length(online_rooms));_i++) {
            var _room=online_rooms[_i]; var _alias=is_string(_room[$ "alias"])?_room.alias:_room.id;
            var _label=(_room[$ "friend"]==true?"Amigo · ":"")+_alias+" · "+string(_room.count)+"/"+string(_room.maxPlayers)+(_room.locked?" · Senha":"")+(_room.phase=="sync_test"?" · Em jogo":"");
            array_push(list,online_button("online_pick_"+string(_i),_label,cx-340,390+(_i mod 4)*48,680,_room[$ "joinable"]!=false));
        }
        array_push(list,online_button("online_room_prev","Anterior",180,640,190,online_room_page>0));
        array_push(list,online_button("online_room_next","Próxima",910,640,190,(online_room_page+1)*4<array_length(online_rooms)));
        array_push(list,online_button("back","Voltar",left,640,button_w));
    }
    if (screen=="online_lobby") {
        if (online_room!=undefined && online_room.phase=="sync_test") array_push(list,online_button("sync_resume","Reconectar à partida",cx-220,365,440));
        else if (online_room!=undefined && online_room[$ "host"]==global.online_account.id ) array_push(list,online_button("sync_start","Iniciar partida",cx-220,365,440));
        array_push(list,online_button("online_leave","Sair da sala",cx-220,520,440));
        if (online_password!="") array_push(list,online_button("online_reveal",online_show_password?"Ocultar senha":"Mostrar senha",cx-220,465,440));
    }
    if (screen=="online_sync") {
        var _ready=sync_connection!="" && !sync_need_resume && current_time-sync_last_success<5000;
        var _idle=_ready && !sync_exit_requested && (sync_pending==undefined || (sync_deferred==undefined && (sync_pending.kind=="move"||sync_pending.kind=="renew")));
        var _m=sync_target==""?undefined:sync_machines[$ sync_target];
        var _f=is_struct(sync_factory);
        var _vote=_f && is_struct(sync_factory.vote);
        var _ended=_f && sync_factory.ended;
        var _play=_idle && !_vote && !_ended && !sync_paused;
        if (_vote && !sync_need_resume) {
            for(var _i=0;_i<array_length(sync_factory.vote.choices);_i++) {
                var _key=sync_factory.vote.choices[_i];
                // Resolve the label explicitly; avoid chained ternaries in GML.
                var _label = string(_key);
                if (sync_modern() && is_struct(sync_factory[$ "upgradeLabels"])) {
                    var _upgrade_label = sync_factory.upgradeLabels[$ _key];
                    if (is_string(_upgrade_label)) _label = _upgrade_label;
                }
                if (_label == _key) {
                    switch (_key) {
                        case "production":
                            if (sync_factory[$ "rulesVersion"] == 2) _label = "Engenharia: +10%";
                            else _label = "Produção +25%";
                            break;
                        case "market": _label = "Venda +1 moeda"; break;
                        case "renewal": _label = "Recursos mais rápidos"; break;
                        case "tax": _label = "Incentivo fiscal: -5%"; break;
                        case "capacity": _label = "Abundância: +2 recursos"; break;
                        default:
                            if (is_struct(sync_factory[$ "technologyLabels"])) {
                                var _tech_label = sync_factory.technologyLabels[$ _key];
                                if (is_string(_tech_label)) _label = _tech_label;
                            }
                            break;
                    }
                }
                var _chosen=sync_factory.vote.selected==_i;
                var _b=make_button("sync_vote_"+string(_i),(_chosen?" > ":"")+_label+" ("+string(sync_factory.vote.counts[_i])+")",185+_i*305,330,300,_idle && !sync_factory.vote.ownConfirmed && sync_factory.vote[$ "canVote"]!=false,""); _b.h=110; array_push(list,_b);
            }
        } else if (_ended || sync_paused || sync_need_resume) {
            if(sync_need_resume) array_push(list,online_button("sync_resume","Reconectar à partida",gui_w/2-160,295,320));
            else if(!_ended) array_push(list,online_button("sync_unpause","Continuar",gui_w/2-160,295,320));
            array_push(list,online_button("sync_exit","Salvar e voltar ao menu",gui_w/2-160,355,320));
        } else if (_m!=undefined) {
            if (_m[$ "type"]!=undefined) {
                array_push(list,online_button("sync_ind_insert","Inserir insumos",935,294,310,_play));
                array_push(list,online_button("sync_ind_take","Retirar produtos",935,342,310,_play));
                array_push(list,online_button("sync_ind_unload","Retirar insumos / combustível",935,390,310,_play));
                array_push(list,online_button("sync_ind_recipe","Próxima receita",935,438,310,_play && _m.recipeCount>1));
                if(_m.canFuel)array_push(list,online_button("sync_ind_fuel",(_m.type=="curral"||_m.type=="cabana_extracao"?"Inserir alimento":"Abastecer combustível"),935,486,310,_play));
                var _mod=sync_module_pick();
                if(_mod!=undefined){
                    array_push(list,online_button("sync_mod_prev","<",935,540,36,_play));
                    array_push(list,online_button("sync_mod_next",">",1209,540,36,_play));
                    array_push(list,online_button("sync_mod_install","Instalar "+_mod.name,975,540,230,_play && _mod.owned>0));
                    array_push(list,online_button("sync_mod_remove","Remover módulo",935,588,310,_play));
                }
            } else {
                array_push(list,online_button("sync_insert","Inserir madeira",935,294,310,_play && sync_qty("log")>0 && _m.input<100));
                array_push(list,online_button("sync_take","Retirar tábuas",935,342,310,_play && _m.output>0 && sync_qty("plank")<100));
            }
            array_push(list,online_button("sync_close","Fechar",935,638,310,_idle));
        } else if(sync_panel=="sell") {
            var _sale=sync_sell_pick();
            array_push(list,online_button("sync_sell_prev","<",935,330,38,_play && _sale!=undefined));
            array_push(list,online_button("sync_sell_all",_sale==undefined?"Sem produto vendável":"Vender "+_sale.name+" ("+string(_sale.qty)+")",977,330,226,_play && _sale!=undefined));
            array_push(list,online_button("sync_sell_next",">",1207,330,38,_play && _sale!=undefined));
            array_push(list,online_button("sync_panel_close","Fechar",935,390,310));
        }
        if(!_vote&&!_ended&&!sync_paused&&!sync_need_resume){
            array_push(list,online_button("sync_pause","Pausa",gui_w-116,16,100));
        }
    }
    if (screen=="online_friends") {
        array_push(list,online_button("online_friend_code",online_friend_code==""?"Código de amizade (10 dígitos)":online_friend_code,cx-240,220,480));
        array_push(list,online_button("online_friend_request","Enviar pedido",cx-240,272,230,string_length(online_friend_code)==10));
        array_push(list,online_button("online_friend_refresh","Atualizar",cx+10,272,230));
        var _first=online_page*3;
        for (var _i=_first;_i<min(_first+3,array_length(online_friends));_i++) {
            var _friend=online_friends[_i]; var _yy=332+(_i-_first)*76;
            array_push(list,online_button("online_accept_"+string(_i),_friend.accepted?_friend.alias:(_friend.incoming?"Aceitar "+_friend.alias:"Pedido enviado"),cx-370,_yy,370,!_friend.accepted && _friend.incoming));
            array_push(list,online_button("online_remove_"+string(_i),"Remover",cx+10,_yy,125));
            array_push(list,online_button("online_block_"+string(_i),"Bloquear",cx+145,_yy,125));
        }
        array_push(list,online_button("online_friends_prev","Anterior",cx-240,570,230,online_page>0));
        array_push(list,online_button("online_friends_next","Próxima",cx+10,570,230,(online_page+1)*3<array_length(online_friends)));
        array_push(list,online_button("back","Voltar",left,640,button_w));
    }
    if (screen=="online_cloud") {
        array_push(list,online_button("online_cloud_slot","Backup: "+(online_cloud_slot==5?"Conquistas":("Mundo "+string(online_cloud_slot))),cx-240,245,480));
        array_push(list,online_button("online_cloud_get","Consultar backup na conta",cx-240,300,480));
        array_push(list,online_button("online_cloud_put",online_cloud_revision>0?(online_cloud_confirm?"Confirmar atualização do backup":"Atualizar backup com cópia local"):"Enviar cópia local",cx-240,355,480,online_cloud_revision>=0));
        array_push(list,online_button("online_cloud_restore","Restaurar em slot local vazio / unir conquistas",cx-240,410,480,online_cloud_revision>0 && online_cloud_data!=undefined));
        array_push(list,online_button("back","Voltar",left,640,button_w));
    }

    if (screen == "save_slots") {
        for (var i = 1; i <= SAVE_SLOT_COUNT; i++) {
            var sy = 145 + (i-1)*116;
            var card = make_button("slot_" + string(i), "", cx-320, sy, 640, save_summaries[i-1].status != "invalid", "");
            card.h = 100;
            card.save_slot = i;
            array_push(list, card);
            if (save_summaries[i-1].status != "empty") {
                var del = make_button("delete_slot_" + string(i), "Excluir", cx+338, sy+32, 94, true, "");
                del.h = 36;
                array_push(list, del);
            }
        }
        array_push(list, make_button("back", "Voltar", left, 640, button_w, true, ""));
    }

    if (screen == "delete_save") {
        array_push(list, make_button("delete_confirm", "Excluir mundo", cx-270, 400, 250, true, ""));
        array_push(list, make_button("delete_cancel", "Cancelar", cx+20, 400, 250, true, ""));
    }

    if (screen == "achievements") {
        var _pages=max(1,ceil(array_length(profile_catalog())/10));
        array_push(list, make_button("achievement_prev","Anterior",180,640,230,achievement_page>0,""));
        array_push(list, make_button("achievement_next","Próxima",870,640,230,achievement_page<_pages-1,""));
        array_push(list, make_button("back", "Voltar", left, 640, button_w, true, ""));
    }
    if (screen == "statistics") {
        if(global.online_session!="" || online_saved_session!="")array_push(list,online_button("stats_refresh","Atualizar online",870,640,230));
        array_push(list, make_button("back", "Voltar", left, 640, button_w, true, ""));
    }

    if (screen == "game_over") {
        // Um único fluxo de criação, com seed opcional e seleção de ilha/economia.
        array_push(list, make_button("new_game", "Novo mundo", left, 370, button_w, true, ""));
        array_push(list, make_button("game_over_menu", "Menu inicial", left, 370 + step, button_w, true, ""));
    }

    if (screen == "quit") {
        // Sim e Não lado a lado, abaixo da pergunta
        var half_w = (button_w - button_gap) / 2;
        array_push(list, make_button("quit_yes", "Sim", left, 400, half_w, true, ""));
        array_push(list, make_button("quit_no", "Não", left + half_w + button_gap, 400, half_w, true, ""));
    }

    if (screen == "new_game") {
        var _scenarios=["standard","forest","stone","fertile","highlands"];
        var _labels=["Equilibrado","Florestal","Rochoso","Fértil","Terras altas"];
        var _unlocked=profile_achievement_count();
        for (var _si=0;_si<5;_si++) {
            var _need=profile_island_requirement(_scenarios[_si]);
            var _allowed=profile_island_unlocked(_scenarios[_si],_unlocked);
            var _label=(selected_scenario==_scenarios[_si]?"> ":"")+_labels[_si];
            if (!_allowed) _label+=" ("+string(_unlocked)+"/"+string(_need)+")";
            var _button=make_button("scenario_"+_scenarios[_si],_label,50,350+_si*65,245,_allowed,"");
            _button.h=52;
            array_push(list,_button);
        }
        array_push(list, make_button("economy_free", selected_economy == "free" ? "> Leve" : "Leve", 985, 370, 245, true, ""));
        array_push(list, make_button("economy_classic", selected_economy == "classic" ? "> Clássico" : "Clássico", 985, 454, 245, true, ""));
        array_push(list, make_button("economy_industry", selected_economy == "industry" ? "> Industrial" : "Industrial", 985, 538, 245, true, ""));
        array_push(list, make_button("start", "Começar", left, 400, button_w, true, ""));
        array_push(list, make_button("back", "Voltar", left, 400 + step, button_w, true, ""));
    }

    if (screen == "delete_all_data") {
        array_push(list, make_button("delete_all_confirm", "Apagar tudo", cx-270, 400, 250, !in_game, ""));
        array_push(list, make_button("delete_all_cancel", "Cancelar", cx+20, 400, 250, true, ""));
    }

    if (screen == "settings") {
        // Abas
        var tab_w = 200;
        var tab_x = cx - (tab_w * 4 + button_gap * 3) / 2;
        array_push(list, make_button("tab_controls", "Controles", tab_x, 130, tab_w, true, ""));
        array_push(list, make_button("tab_video", "Vídeo", tab_x + tab_w + button_gap, 130, tab_w, true, ""));
        array_push(list, make_button("tab_audio", "Som", tab_x + (tab_w + button_gap) * 2, 130, tab_w, true, ""));
        array_push(list, make_button("tab_data", "Dados da conta", tab_x + (tab_w + button_gap) * 3, 130, tab_w, true, ""));
        if (settings_tab == "data") {
            array_push(list,make_button("online_account_open","Conta / amigos / backups",cx-220,350,440,!in_game,""));
            array_push(list, make_button("delete_all_data", "Apagar dados locais", cx-220, 430, 440, !in_game, ""));
        }

        // Linhas da aba atual: legenda à esquerda e botão à direita
        if (settings_tab == "controls") {
            for (var i = 0; i < array_length(control_actions); i++) {
                var action = control_actions[i];
                var key_text = key_get_name(global.settings.controls[$ action]);
                if (waiting_key == action) {
                    key_text = "Aperte uma tecla...";
                }
                var button = make_button("bind_" + action, key_text, row_x, row_y + row_step * i, row_w, true, control_labels[$ action]);
                button.h = row_h;
                array_push(list, button);
            }
            var reset_button = make_button("reset_controls", "Restaurar padrões", row_x, row_y + row_step * array_length(control_actions), row_w, true, "");
            reset_button.h = row_h;
            array_push(list, reset_button);
        }

        if (settings_tab == "video") {
            var video = global.settings.video;

            var fullscreen_button = make_button("toggle_fullscreen", video.fullscreen ? "Ligada" : "Desligada", row_x, row_y, row_w, true, "Tela cheia");

            // Resolução da janela: caixa com a resolução escolhida e uma setinha que abre a lista
            var resolution_button = make_button("res_toggle", video_get_resolution_text(video.window_width, video.window_height), row_x, row_y + row_step, row_w, !video.fullscreen, "Resolução da janela");
            resolution_button.has_arrow = true;

            var vsync_button = make_button("toggle_vsync", video.vsync ? "Ligado" : "Desligado", row_x, row_y + row_step * 2, row_w, true, "Vsync");
            fullscreen_button.h = row_h;
            resolution_button.h = row_h;
            vsync_button.h = row_h;
            array_push(list, fullscreen_button);
            array_push(list, resolution_button);
            if (!dropdown_open) {
                array_push(list, vsync_button);
                var _effects_button=make_button("toggle_effects",video.effects?"Ligados":"Reduzidos",row_x,row_y+row_step*3,row_w,true,"Efeitos visuais");
                _effects_button.h=row_h;
                array_push(list,_effects_button);
            }

            // Lista de resoluções aberta: entra por último, para ficar por cima dos botões de baixo
            if (dropdown_open) {
                var options = get_resolution_options();
                var last_visible = min(dropdown_scroll + dropdown_visible, array_length(options));
                for (var i = dropdown_scroll; i < last_visible; i++) {
                    var option = options[i];
                    var option_y = row_y + row_step + row_h + 2 + dropdown_row_h * (i - dropdown_scroll);
                    var option_id = "res_option_" + string(option.w) + "x" + string(option.h);
                    var option_button = make_button(option_id, video_get_resolution_text(option.w, option.h), row_x, option_y, row_w, true, "");
                    option_button.h = dropdown_row_h;
                    option_button.selected = (option.w == video.window_width && option.h == video.window_height);
                    // Indica que há mais resoluções acima ou abaixo (a roda do mouse rola a lista)
                    option_button.more_above = (i == dropdown_scroll && dropdown_scroll > 0);
                    option_button.more_below = (i == last_visible - 1 && last_visible < array_length(options));
                    array_push(list, option_button);
                }
            }
        }

        // Aba de som: o volume é uma barra desenhada e tratada à parte (ver Step e Draw)
        if (settings_tab=="audio") {
            var _sound_button=make_button("toggle_fx_audio",global.settings.audio.industrial?"Ligados":"Desligados",row_x,row_y+row_step*2,row_w,true,"Sons de ações");
            _sound_button.h=row_h;
            array_push(list,_sound_button);
        }

        array_push(list, make_button("back", "Voltar", left, 640, button_w, true, ""));
    }

    return list;
};

/// Executa a ação de um botão
run_action = function(_id) {
    var video = global.settings.video;
    // Ações dos menus online nunca são usadas pelo controlador da partida local.
    if (string_pos("online_pick_",_id)==1) {
        var _i=real(string_delete(_id,1,12));
        if (_i>=0 && _i<array_length(online_rooms)) {
            var _room=online_rooms[_i]; online_room_id=_room.id; online_password="";
            if(_room.locked&&_room[$ "own"]!=true&&!online_mine_mode)online_focus("password","");
            else online_call("/lobby/join",{id:online_room_id,password:""});
        }
        return;
    }
    if (string_pos("online_accept_",_id)==1 || string_pos("online_remove_",_id)==1 || string_pos("online_block_",_id)==1) {
        var _prefix=string_pos("online_block_",_id)==1?13:14;
        var _i=real(string_delete(_id,1,_prefix));
        if (_i>=0 && _i<array_length(online_friends)) {
            var _route=string_pos("online_accept_",_id)==1?"/friends/accept":(string_pos("online_remove_",_id)==1?"/friends/remove":"/friends/block");
            online_call(_route,{id:online_friends[_i].id});
        }
        return;
    }


    // Botões de tecla: "bind_<ação>" espera a próxima tecla apertada
    if (string_pos("bind_", _id) == 1) {
        waiting_key = string_delete(_id, 1, 5);
        return;
    }

    // Itens da lista de resoluções: "res_option_<largura>x<altura>" (0x0 = automática)
    if (string_pos("res_option_", _id) == 1) {
        var size_text = string_delete(_id, 1, 11);
        var separator = string_pos("x", size_text);
        var chosen_width = real(string_copy(size_text, 1, separator - 1));
        var chosen_height = real(string_delete(size_text, 1, separator));
        dropdown_open = false;

        // Só aplica (e oferece voltar ao padrão) se a resolução mudou
        if (chosen_width != video.window_width || chosen_height != video.window_height) {
            video.window_width = chosen_width;
            video.window_height = chosen_height;
            settings_apply_video();
            settings_save();
            revert_timer = revert_duration;
        }
        return;
    }

    // Os botões de slot têm IDs dinâmicos; só este fluxo altera a seleção.
    if (screen == "save_slots" && string_pos("slot_", _id) == 1) {
        var picked = real(string_delete(_id,1,5));
        if (picked < 1 || picked > SAVE_SLOT_COUNT) return;
        var info = save_slot_summary(picked);
        if (info.status == "saved") {
            if (!save_select_slot(picked)) return;
            global.continue_game = true;
            room_goto(Room1);
        } else if (info.status == "empty") {
            prepare_new_game(picked);
        } else {
            refresh_save_slots();
            slot_notice = "Não foi possível ler este mundo.";
        }
        return;
    }
    if (screen == "save_slots" && string_pos("delete_slot_", _id) == 1) {
        delete_save_slot = real(string_delete(_id,1,12));
        if (delete_save_slot >= 1 && delete_save_slot <= SAVE_SLOT_COUNT) screen = "delete_save";
        return;
    }

    switch (_id) {
        case "economy_classic": selected_economy = "classic"; break;
        case "economy_industry": selected_economy = "industry"; break;
        case "economy_free": selected_economy = "free"; break;
        case "scenario_standard": selected_scenario = "standard"; break;
        case "scenario_forest": if (profile_island_unlocked("forest")) selected_scenario="forest"; break;
        case "scenario_stone": if (profile_island_unlocked("stone")) selected_scenario="stone"; break;
        case "scenario_fertile": if (profile_island_unlocked("fertile")) selected_scenario="fertile"; break;
        case "scenario_highlands": if (profile_island_unlocked("highlands")) selected_scenario="highlands"; break;
        case "resume":
            // Volta ao jogo e fecha este menu de pausa
            with (obj_game) {
                resume_game();
            }
            instance_destroy();
            break;

        case "play":
            slot_notice="";
            screen="game_type";
            break;
        case "local_worlds": open_save_slots(); break;
        case "online_account_open": online_return=screen=="game_type"?"game_type":"settings";screen="online_account"; online_restore(); break;
        case "online_join_open": online_enter("online_join"); break;
        case "online_create_open": online_enter("online_create"); break;
        case "online_server_open": online_url_input=online_url; screen="online_server"; online_notice=""; break;
        case "online_server_edit": online_focus("url",online_url_input); break;
        case "online_server_save":
            online_clear_field();
            var _url=string_trim(online_url_input);
            while (string_length(_url)>0 && string_char_at(_url,string_length(_url))=="/") _url=string_delete(_url,string_length(_url),1);
            var _valid=_url=="http://127.0.0.1:8787";
            if (string_pos("https://",_url)==1) {
                var _host=string_delete(_url,1,8); _valid=string_length(_host)>0;
                for(var _i=1;_i<=string_length(_host);_i++) if(string_pos(string_char_at(_host,_i),"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-:")==0) _valid=false;
            }
            if (!_valid) { online_notice="Use o endereço HTTPS do servidor, sem /health."; break; }
            if (_url!=online_url) { online_forget_session(); online_room=undefined; sync_connection=""; sync_pending=undefined; online_friends=[]; online_rooms=[]; }
            online_url=_url; online_url_input=_url; online_allowed=true;
            ini_open("online.ini"); ini_write_string("server","url",_url); ini_close();
            online_call("/health",{}); break;
        case "online_email": online_focus("email",online_email); break;
        case "online_code": online_focus("code",online_code); break;
        case "online_send": online_call("/auth/send",{email:online_email}); break;
        case "online_verify": online_call("/auth/verify",{email:online_email,code:online_code}); online_code=""; break;
        case "online_restore": online_restore(); break;
        case "online_logout":
            online_statistics=undefined;
            online_call("/auth/logout",{});
            online_forget_session();
            online_friends=[]; online_rooms=[]; online_room=undefined;
            if (online_request==-1) online_notice="Conta desconectada neste dispositivo. Sessão não revogada no servidor.";
            break;
        case "online_visibility": online_listed=!online_listed; break;
        case "online_room_prev": online_room_page=max(0,online_room_page-1); break;
        case "online_room_next": online_room_page+=1; break;
        case "online_players": online_members=1+(online_members mod 4); break;
        case "online_economy": online_economy=online_economy=="classic"?"free":(online_economy=="free"?"industry":"classic"); break;
        case "online_scenario": var _sc=["standard","forest","stone","fertile","highlands"]; var _idx=0; for(var _j=0;_j<array_length(_sc);_j++)if(_sc[_j]==online_scenario)_idx=_j; online_scenario=_sc[(_idx+1) mod array_length(_sc)]; break;
        case "online_password": online_focus("password",online_password); break;
        case "online_room_id": online_focus("room",online_room_id); break;
        case "online_create":
            online_call("/lobby/create",{maxPlayers:online_members,listed:online_listed,password:online_password,seed:irandom_range(1,999999999),scenario:online_scenario,economy:online_economy});
            break;
        case "online_refresh": online_mine_mode=false; online_room_page=0; online_call("/lobbies",{}); break;
        case "sync_mine": online_mine_mode=true; online_room_page=0; online_call("/lobby/mine",{}); break;
        case "sync_start": if (online_room!=undefined) online_call("/sync/start",{id:online_room.id}); break;
        case "sync_resume":
            sync_auto_reconnect=false;
            if (online_room!=undefined) online_call("/sync/resume",{id:online_room.id});
            break;
        case "sync_pause": sync_clear_build(); sync_panel=""; if(sync_target!="")sync_queue("close",sync_target); sync_paused=true; break;
        case "sync_unpause": sync_paused=false; break;
        case "sync_panel_close": sync_panel=""; break;
        case "sync_open": sync_queue("open",sync_nearest()); break;
        case "sync_insert": var _insert_m=sync_machines[$ sync_target]; if (_insert_m!=undefined) sync_queue("insert",sync_target,min(10,min(sync_inventory.log,100-_insert_m.input))); break;
        case "sync_take": var _take_m=sync_machines[$ sync_target]; if (_take_m!=undefined) sync_queue("take",sync_target,min(10,min(_take_m.output,100-sync_inventory.plank))); break;
        case "sync_gather": sync_queue("gather",sync_resource_near()); break;
        case "sync_sell": sync_queue("sell","",sync_inventory.plank); break;
        case "sync_sell_all": var _sale=sync_sell_pick(); if(_sale!=undefined)sync_queue("sell_all",_sale.id,_sale.qty); break;
        case "sync_sell_prev": sync_sell_index=max(0,sync_sell_index-1); break;
        case "sync_sell_next": sync_sell_index+=1; sync_sell_pick(); break;
        case "sync_catalog_prev": sync_catalog_index=max(0,sync_catalog_index-1); sync_build=""; break;
        case "sync_catalog_next": sync_catalog_index+=1; sync_catalog_pick(); sync_build=""; break;
        case "sync_ind_build": sync_build=sync_build=="build_industry"?"":"build_industry"; break;
        case "sync_ind_craft": var _cat=sync_catalog_pick(); if(_cat!=undefined) sync_queue("craft_industry",_cat.id); break;
        case "sync_ind_insert": sync_queue("insert_all",sync_target); break;
        case "sync_ind_take": sync_queue("take_all",sync_target); break;
        case "sync_ind_unload": sync_queue("unload",sync_target); break;
        case "sync_ind_recipe": sync_queue("recipe_next",sync_target); break;
        case "sync_ind_fuel": sync_queue("fuel",sync_target); break;
        case "sync_mod_prev": sync_module_index=max(0,sync_module_index-1); break;
        case "sync_mod_next": sync_module_index+=1; sync_module_pick(); break;
        case "sync_mod_install": var _mod=sync_module_pick(); if(_mod!=undefined)sync_queue("module_install",sync_target,_mod.code); break;
        case "sync_mod_remove": var _mod=sync_module_pick(); if(_mod!=undefined)sync_queue("module_remove",sync_target,_mod.code); break;
        case "sync_saw": sync_build=sync_build=="build_saw"?"":"build_saw"; break;
        case "sync_belt": sync_build=sync_build=="build_belt"?"":"build_belt"; break;
        case "sync_vote_0": sync_queue("vote","",0); break;
        case "sync_vote_1": sync_queue("vote","",1); break;
        case "sync_vote_2": sync_queue("vote","",2); break;
        case "sync_close": sync_queue("close",sync_target); break;
        case "sync_exit":
            if (online_room!=undefined && sync_connection!="" && !sync_need_resume) {sync_exit_requested=true;sync_deferred=undefined;online_notice="Salvando e saindo da partida...";}
            else { screen="game_type"; online_room=undefined; sync_connection=""; sync_pending=undefined; sync_target=""; sync_need_resume=false; sync_auto_reconnect=false; }
            break;
        case "online_join": online_call("/lobby/join",{id:online_room_id,password:online_password}); break;
        case "online_leave":
            if (online_room!=undefined && online_room.phase=="sync_test") { screen="game_type"; online_room=undefined; }
            else if (online_room!=undefined) online_call("/lobby/leave",{id:online_room.id});
            break;
        case "online_reveal": online_show_password=!online_show_password; break;
        case "online_friends_open": screen="online_friends"; online_page=0; online_call("/friends",{}); break;
        case "online_friend_code": online_focus("friend",online_friend_code); break;
        case "online_friend_request": if(string_length(online_friend_code)!=10)break; online_call("/friends/request",{code:online_friend_code}); break;
        case "online_friend_refresh": online_call("/friends",{}); break;
        case "online_friends_prev": online_page=max(0,online_page-1); break;
        case "online_friends_next": online_page+=1; break;
        case "online_cloud_open": screen="online_cloud"; online_cloud_revision=-1; online_cloud_data=undefined; online_cloud_confirm=false; break;
        case "online_cloud_slot": online_cloud_slot=1+(online_cloud_slot mod 5); online_cloud_revision=-1; online_cloud_data=undefined; online_cloud_confirm=false; break;
        case "online_cloud_get":
            online_cloud_confirm=false;
            online_call("/cloud/get",{slot:online_cloud_slot==5?"profile":string(online_cloud_slot)});
            break;
        case "online_cloud_put":
            if (online_cloud_revision<0 || in_game) break;
            if (online_cloud_revision>0 && !online_cloud_confirm) { online_cloud_confirm=true; online_notice="A próxima confirmação substitui o backup remoto desta revisão."; break; }
            online_cloud_confirm=false;
            var _data=online_cloud_slot==5?global.automation_profile:save_read(online_cloud_slot);
            if (_data==undefined) { online_notice="Não há backup local válido neste slot."; break; }
            online_call("/cloud/put",{slot:online_cloud_slot==5?"profile":string(online_cloud_slot),revision:online_cloud_revision,data:_data});
            break;
        case "online_cloud_restore":
            if (in_game || online_cloud_data==undefined || online_cloud_revision<=0) break;
            if (online_cloud_slot==5) {
                var _catalog=profile_catalog();
                var _ach=online_cloud_data[$ "achievements"];
                if (!is_struct(_ach)) { online_notice="Perfil inválido."; break; }
                for (var _i=0;_i<array_length(_catalog);_i++) if (_ach[$ _catalog[_i].key]==true) profile_unlock(_catalog[_i].key);
                if (is_real(online_cloud_data[$ "best_day"])) global.automation_profile.best_day=max(global.automation_profile.best_day,online_cloud_data.best_day);
                profile_save();
                online_notice="Conquistas locais unidas ao backup.";
            } else if (save_slot_summary(online_cloud_slot).status=="empty" && save_validate_data(online_cloud_data)!=undefined) {
                online_notice=json_file_write(save_slot_path(online_cloud_slot),online_cloud_data)?"Backup restaurado.":"Falha ao gravar backup.";
            } else online_notice="O slot precisa estar vazio e o backup deve ser válido.";
            break;

        case "delete_confirm":
            if (delete_save_slot >= 1 && delete_save_slot <= SAVE_SLOT_COUNT) {
                if (save_delete(delete_save_slot)) slot_notice = "";
                else slot_notice = "Não foi possível excluir este mundo.";
            }
            delete_save_slot = -1;
            open_save_slots();
            break;

        case "delete_cancel":
            delete_save_slot = -1;
            open_save_slots();
            break;

        case "quit":
            screen = "quit";
            break;

        case "quit_yes":
            if (in_game) {
                // Na partida: volta ao menu inicial (o jogo já foi salvo ao pausar)
                with (obj_game) {
                    go_to_menu();
                }
            } else {
                game_end();
            }
            break;

        case "quit_no":
            screen = "main";
            break;

        case "new_game":
            // Atalho do fim de jogo: o slot derrotado já foi apagado.
            if (game_over) prepare_new_game(save_active_slot());
            else open_save_slots();
            break;

        case "achievements":
            profile_init();
            achievement_page=0;
            screen = "achievements";
            break;

        case "statistics":
            profile_init();
            online_statistics=undefined;
            online_notice="";
            screen="statistics";
            online_return="statistics";
            if(global.online_session!="")online_call("/stats",{});
            else online_restore();
            break;
        case "stats_refresh":
            if(global.online_session!="")online_call("/stats",{});
            else online_restore();
            break;
        case "achievement_prev": achievement_page=max(0,achievement_page-1); break;
        case "achievement_next": achievement_page=min(ceil(array_length(profile_catalog())/10)-1,achievement_page+1); break;
        case "settings":
            data_notice = "";
            screen = "settings";
            settings_tab = "controls";
            waiting_key = "";
            dropdown_open = false;
            break;

        case "delete_all_data":
            if (!in_game) screen = "delete_all_data";
            break;
        case "delete_all_cancel":
            screen = "settings";
            settings_tab = "data";
            break;
        case "delete_all_confirm":
            if (screen != "delete_all_data" || in_game) break;
            if (save_delete_all()) {
                data_notice = "Todos os mundos, conquistas e recordes foram apagados.";
                selected_scenario = "standard";
                selected_economy = "classic";
                selected_save_slot = 1;
            } else data_notice = "Não foi possível apagar tudo. Alguns dados podem já ter sido excluídos.";
            refresh_save_slots();
            screen = "settings";
            settings_tab = "data";
            break;
        case "back":
            if (screen=="online_server") { if(online_request==-1){online_clear_field(); screen="game_type"; online_notice="";} break; }
            if (online_field!="") { online_clear_field(); break; }
            if (online_request!=-1 && !(screen=="online_sync"&&online_route=="/sync/exchange")) break;
            if (screen=="online_sync") { if (sync_build!="") sync_clear_build(); else if (sync_target!="") sync_queue("close",sync_target); else if(sync_panel!="")sync_panel=""; else sync_paused=!sync_paused; break; }
            if (screen=="online_lobby") { if (online_room!=undefined && online_room.phase=="sync_test") { screen="game_type"; online_room=undefined; } else run_action("online_leave"); break; }
            if (screen=="online_friends" || screen=="online_cloud") { screen="online_account"; online_notice=""; break; }
            if (screen=="online_account") { screen=online_return=="settings"?"settings":"game_type"; online_notice=""; break; }
            if (screen=="online_join" || screen=="online_create" || screen=="save_slots") { screen="game_type"; online_password=""; online_notice=""; break; }
            if (screen == "delete_all_data") {
                screen = "settings";
                settings_tab = "data";
                break;
            }
            if (screen == "settings") {
                settings_save();
            }
            waiting_key = "";
            dropdown_open = false;
            revert_timer = 0;
            if (screen == "new_game" && !game_over) open_save_slots();
            else if (screen == "delete_save") {
                delete_save_slot = -1;
                open_save_slots();
            } else screen = start_screen;
            break;

        case "game_over_menu":
            with (obj_game) {
                go_to_menu();
            }
            break;

        case "start":
            // Nunca sobrescreve um mundo existente, inclusive um arquivo inválido.
            if (save_slot_summary(selected_save_slot).status != "empty") {
                if (game_over) {
                    screen = "game_over";
                } else {
                    slot_notice = "Este slot não está mais vazio. Selecione outro.";
                    open_save_slots();
                }
                break;
            }
            if (!save_select_slot(selected_save_slot)) break;
            // Sem seed digitada, sorteia uma
            if (seed_input == "") {
                randomize();
                global.world_seed = irandom_range(1, 999999999);
            } else {
                global.world_seed = real(seed_input);
            }
            if (!array_contains(["standard","forest","stone","fertile","highlands"],selected_scenario) || !profile_island_unlocked(selected_scenario)) selected_scenario="standard";
            global.start_scenario = selected_scenario;
            global.start_economy = selected_economy;
            global.continue_game = false;
            if (game_over) instance_activate_all();
            room_goto(Room1);
            break;

        case "tab_controls":
            settings_tab = "controls";
            waiting_key = "";
            break;
        case "tab_video":
            settings_tab = "video";
            waiting_key = "";
            dropdown_open = false;
            break;
        case "tab_audio":
            settings_tab = "audio";
            waiting_key = "";
            dropdown_open = false;
            break;

        case "tab_data":
            settings_tab = "data";
            waiting_key = "";
            dropdown_open = false;
            break;

        case "reset_controls":
            settings_reset_controls();
            waiting_key = "";
            settings_save();
            break;

        case "toggle_fullscreen":
            video.fullscreen = !video.fullscreen;
            dropdown_open = false;
            settings_apply_video();
            settings_save();
            break;

        case "res_toggle":
            // Abre ou fecha a lista de resoluções (aberta já rolada até a resolução atual)
            dropdown_open = !dropdown_open;
            if (dropdown_open) {
                var options = get_resolution_options();
                var current_index = 0;
                for (var i = 0; i < array_length(options); i++) {
                    if (options[i].w == video.window_width && options[i].h == video.window_height) {
                        current_index = i;
                    }
                }
                dropdown_scroll = clamp(current_index - 3, 0, max(0, array_length(options) - dropdown_visible));
            }
            break;

        case "revert_resolution":
            // Volta à resolução padrão (automática)
            video.window_width = 0;
            video.window_height = 0;
            settings_apply_video();
            settings_save();
            revert_timer = 0;
            break;

        case "toggle_effects":
            global.settings.video.effects=!global.settings.video.effects;
            settings_save();
            break;
        case "toggle_fx_audio":
            global.settings.audio.industrial=!global.settings.audio.industrial;
            settings_save();
            break;
        case "toggle_vsync":
            video.vsync = !video.vsync;
            settings_apply_video();
            settings_save();
            break;
    }
};
