// Async HTTP do menu. Respostas não são confundidas com saves nem com estado de jogo.
if (async_load[? "id"]!=online_request) exit;
var _status=async_load[? "status"];
if (_status>0) exit;
var _route=online_route;
online_request=-1;
online_route="";
if (_status<0 && _route=="/sync/disconnect"){sync_exit_requested=false;sync_connection="";sync_pending=undefined;sync_deferred=undefined;online_room=undefined;screen="game_type";online_notice="Conexão encerrada localmente; o mundo mantém o último estado confirmado.";exit;}
if (_status<0) { if (_route=="/sync/exchange") sync_retry+=1; online_notice=_route=="/auth/logout"?"Conta desconectada neste dispositivo. Sessão não revogada no servidor.":"Servidor indisponível."; exit; }
var _http=async_load[? "http_status"];
if (_http==502 || _http==503 || _http==504) { online_notice="Hospedagem indisponível (HTTP "+string(_http)+")."; if(_route=="/sync/exchange")sync_retry+=1; exit; }
var _data=undefined;
try { _data=json_parse(async_load[? "result"]); } catch (_err) { online_notice=_http==404?"Endpoint não encontrado (404). Confira o endereço.":"Resposta inválida do servidor (HTTP "+string(_http)+")."; exit; }
if (!is_struct(_data)) { online_notice="Resposta inválida."; exit; }
if (_data[$ "error"]!=undefined) {
    online_notice=string(_data.error);
    var _http=async_load[? "http_status"];
    if (_http==401 && _route!="/auth/verify" && _route!="/auth/send") {
        online_forget_session();
        online_password=""; online_show_password=false; online_room=undefined;
        screen="online_account"; online_return="game_type";
    } else if (_route=="/sync/exchange" && (_http==409 || _http==403 || _http==404)) {
        sync_need_resume=true; sync_target=""; sync_pending=undefined;sync_deferred=undefined;
        sync_auto_reconnect=(_http==409);
    } else if (_http==404 && (_route=="/lobby/status" || _route=="/lobby/leave")) {
        online_room=undefined; online_password=""; online_show_password=false; screen="game_type";
    } else if (_http==409 && _route=="/cloud/put") {
        online_cloud_revision=-1; online_cloud_data=undefined; online_cloud_confirm=false;
    }
    exit;
}
if (_route!="/sync/exchange") online_notice="";
switch (_route) {
    case "/stats": if(is_struct(_data[$ "stats"]))online_statistics=_data.stats; break;
    case "/health": online_notice=(_data[$ "ok"]==true && _data[$ "protocol"]==1 && _data[$ "cooperativeBetaReady"]==true)?"Servidor cooperativo conectado.":"Servidor incompatível com esta versão."; break;
    case "/auth/send": online_notice="Código enviado. Confira seu e-mail."; break;
    case "/auth/verify":
        if (!online_token_valid(_data[$ "session"]) || !is_struct(_data[$ "account"])) { online_notice="Sessão inválida."; break; }
        global.online_session=_data.session; global.online_account=_data.account;
        online_store_session(global.online_session);
        online_code=""; online_email="";
        if (online_return=="online_create" || online_return=="online_join") online_enter(online_return);
        else online_notice="Conta conectada.";
        break;
    case "/account":
        // A conta vem do servidor, nunca do arquivo local.
        if (!online_token_valid(online_saved_session) || !is_string(_data[$ "id"]) || !is_string(_data[$ "email"]) || !is_string(_data[$ "friendCode"]) || !is_string(_data[$ "alias"])) {
            online_notice="Não foi possível restaurar a sessão."; break;
        }
        global.online_session=online_saved_session; global.online_account=_data; global.online_session_url=online_url;
        online_code=""; online_email="";
        if (online_return=="online_create" || online_return=="online_join") online_enter(online_return);
        else if(screen=="statistics") online_call("/stats",{});
        else online_notice="Conta reconectada.";
        break;
    case "/auth/logout":
        online_forget_session(); online_notice="Conta desconectada."; break;
    case "/lobby/mine":
    case "/lobbies":
        if(_data[$ "publicEnabled"]!=undefined)online_public_enabled=_data.publicEnabled;
        if (is_array(_data[$ "rooms"])) {online_rooms=_data.rooms;online_room_page=min(online_room_page,max(0,ceil(array_length(online_rooms)/4)-1));}
        break;
    case "/lobby/create":
    case "/lobby/join":
        if (!is_string(_data[$ "id"])) { online_notice="Sala inválida."; break; }
        online_room=_data; online_last_poll=current_time; online_show_password=false; screen="online_lobby";
        if(_route=="/lobby/create"&&online_listed&&!online_room.listed)online_notice="Listagem pública indisponível neste servidor; sala privada criada.";
        if (online_room.phase=="sync_test") online_call("/sync/resume",{id:online_room.id});
        break;
    case "/lobby/status":
        online_room=_data;
        if (online_room.phase=="sync_test") online_call("/sync/resume",{id:online_room.id});
        break;
    case "/sync/start":
        online_room=_data; online_call("/sync/resume",{id:online_room.id}); break;
    case "/sync/resume":
        if (!is_string(_data[$ "connection"])) { online_notice="Resposta de reconexão inválida."; break; }
        sync_deferred=undefined;sync_exit_requested=false;sync_connection=_data.connection; sync_seq=0; sync_revision=-1; sync_target=""; sync_pending=undefined; sync_build="";
        sync_need_resume=false; sync_auto_reconnect=false; sync_last_renew=current_time;
        sync_visual={}; sync_paused=false; sync_panel=""; sync_selected=-1; sync_pin=""; sync_land_rev=-1;
        if (sync_apply(_data)) { screen="online_sync"; sync_last_poll=current_time; }
        else { sync_need_resume=true; online_notice="Snapshot inválido."; }
        break;
    case "/sync/exchange":
        if (!sync_apply(_data)) online_notice="Requisitando snapshot completo.";
        break;
    case "/sync/disconnect":
        sync_exit_requested=false;sync_deferred=undefined;sync_auto_reconnect=false;
        sync_connection=""; sync_target=""; sync_pending=undefined; sync_need_resume=false; online_room=undefined; online_password=""; online_show_password=false; screen="game_type"; break;
    case "/lobby/leave": online_room=undefined; online_password=""; online_show_password=false; screen="game_type"; break;
    case "/friends":
        if (is_array(_data[$ "friends"])) { online_friends=_data.friends; online_page=min(online_page,max(0,ceil(array_length(online_friends)/3)-1)); }
        break;
    case "/friends/request":
    case "/friends/accept":
    case "/friends/remove":
    case "/friends/block": online_friend_code=""; online_call("/friends",{}); break;
    case "/cloud/get":
        online_cloud_revision=_data.revision; online_cloud_data=_data[$ "data"];
        online_notice=online_cloud_revision==0?"Ainda não existe backup neste slot.":"Backup encontrado.";
        break;
    case "/cloud/put": online_cloud_revision=-1; online_cloud_data=undefined; online_cloud_confirm=false; online_notice="Backup enviado. Consulte novamente para restaurar."; break;
}
