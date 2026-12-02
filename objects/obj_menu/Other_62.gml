// Async HTTP do menu. Respostas não são confundidas com saves nem com estado de jogo.
if (async_load[? "id"]!=online_request) exit;
var _status=async_load[? "status"];
if (_status>0) exit;
var _route=online_route;
online_request=-1;
online_route="";
if (_status<0) { online_notice="Servidor indisponível."; exit; }
var _data=undefined;
try { _data=json_parse(async_load[? "result"]); } catch (_err) { online_notice="Resposta inválida."; exit; }
if (!is_struct(_data)) { online_notice="Resposta inválida."; exit; }
if (_data[$ "error"]!=undefined) {
    online_notice=string(_data.error);
    var _http=async_load[? "http_status"];
    if (_http==401 && _route!="/auth/verify" && _route!="/auth/send") {
        global.online_session=""; global.online_account=undefined;
        online_password=""; online_show_password=false; online_room=undefined;
        screen="online_account"; online_return="game_type";
    } else if (_http==404 && (_route=="/lobby/status" || _route=="/lobby/leave")) {
        online_room=undefined; online_password=""; online_show_password=false; screen="game_type";
    } else if (_http==409 && _route=="/cloud/put") {
        online_cloud_revision=-1; online_cloud_data=undefined; online_cloud_confirm=false;
    }
    exit;
}
online_notice="";
switch (_route) {
    case "/auth/send": online_notice="Código enviado. Confira seu e-mail."; break;
    case "/auth/verify":
        if (!is_string(_data[$ "session"]) || !is_struct(_data[$ "account"])) { online_notice="Sessão inválida."; break; }
        global.online_session=_data.session; global.online_account=_data.account;
        online_code=""; online_email="";
        if (online_return=="online_create" || online_return=="online_join") online_enter(online_return);
        else online_notice="Conta conectada.";
        break;
    case "/auth/logout":
        global.online_session=""; global.online_account=undefined; online_notice="Conta desconectada."; break;
    case "/lobbies":
        if (is_array(_data[$ "rooms"])) online_rooms=_data.rooms;
        break;
    case "/lobby/create":
    case "/lobby/join":
        if (!is_string(_data[$ "id"])) { online_notice="Sala inválida."; break; }
        online_room=_data; online_last_poll=current_time; online_show_password=false; screen="online_lobby"; break;
    case "/lobby/status": online_room=_data; break;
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
