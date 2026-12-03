function LabMovement(_join_code) constructor {
    is_host = _join_code == "";
    room_code = _join_code;
    token = "";
    account = "";
    host_account = "";
    peer_account = "";
    channel = new NetMovementChannel();
    ticket = "";
    waiting = false;
    hello_pending = false;
    hello_received = false;
    seed = 1;
    players_count = 2;
    request_id = -1;
    route = "";
    deadline = 0;
    next_poll = 0;
    seq = 0;
    ack = 0;
    last_input = 0;
    connected = false;
    failed = false;
    host_actor = noone;
    guest_actor = noone;
    status_text = "Conectando ao laboratório local...";

    stop = function() {
        if (instance_exists(host_actor)) instance_destroy(host_actor);
        if (instance_exists(guest_actor)) instance_destroy(guest_actor);
        host_actor = noone;
        guest_actor = noone;
        connected = false;
        channel.close();
        if (token != "") post("/session/logout", {});
        token = "";
        request_id = -1;
    };

    fail = function() {
        var _failed_route = route;
        stop();
        failed = true;
        status_text = "Conexão encerrada em " + _failed_route + ".";
    };

    post = function(_route, _body) {
        route = _route;
        var _headers = ds_map_create();
        _headers[? "Content-Type"] = "application/json";
        if (token != "") _headers[? "Authorization"] = "Bearer " + token;
        request_id = http_request("http://127.0.0.1:8788" + route, "POST", _headers, json_stringify(_body));
        ds_map_destroy(_headers);
        deadline = current_time + 3000;
    };

    create_actor = function(_x, _y) {
        var _actor = instance_create_depth(_x, _y, 0, obj_player);
        _actor.native_replica = !is_host;
        _actor.native_remote_control = true;
        _actor.lab_target_x = _x;
        _actor.lab_target_y = _y;
        _actor.is_on_land = method(_actor, function(_px, _py) {
            return _px >= 100 && _px <= room_width - 100
                && _py >= 175 && _py <= room_height - 100;
        });
        return _actor;
    };

    apply_poll = function(_reply) {
        if (is_host) {
            var _peer = "";
            for (var _i = 0; _i < array_length(_reply.connected); _i++) {
                if (_reply.connected[_i] != account) _peer = _reply.connected[_i];
            }
            if (_peer != peer_account) {
                if (instance_exists(guest_actor)) instance_destroy(guest_actor);
                guest_actor = noone;
                peer_account = _peer;
                last_input = 0;
                hello_pending = _peer != "";
                if (hello_pending) guest_actor = create_actor(760, 400);
            }
        }
        for (var _i = 0; _i < array_length(_reply.events); _i++) {
            var _event = _reply.events[_i];
            if (_event.delivery != ack + 1 || _event.room != room_code || _event.v != 1 || _event.epoch != 1) {
                throw "Envelope inválido";
            }
            if (is_host && _event.type == "INPUT" && _event.from == peer_account && instance_exists(guest_actor)) {
                guest_actor.native_set_input(_event.payload.x, _event.payload.y);
                last_input = current_time;
            }
            if (!is_host && _event.type == "HELLO" && _event.from == host_account) {
                if (_event.payload.player_id != account || _event.payload.n != players_count) throw "HELLO inválido";
                seed = _event.payload.seed;
                hello_received = true;
            }
            if (!is_host && _event.type == "STATE" && _event.from == host_account) {
                var _players = _event.payload.players;
                for (var _j = 0; _j < array_length(_players); _j++) {
                    var _player = _players[_j];
                    var _actor = noone;
                    if (_player.id == host_account) {
                        if (!instance_exists(host_actor)) host_actor = create_actor(_player.x, _player.y);
                        _actor = host_actor;
                    }
                    if (_player.id == account && hello_received) {
                        if (!instance_exists(guest_actor)) {
                            guest_actor = create_actor(_player.x, _player.y);
                            guest_actor.native_replica = false;
                            guest_actor.native_remote_control = false;
                        } else {
                            var _distance = point_distance(guest_actor.x, guest_actor.y, _player.x, _player.y);
                            if (_distance > 80) {
                                guest_actor.x = _player.x;
                                guest_actor.y = _player.y;
                                guest_actor.hspd = 0;
                                guest_actor.vspd = 0;
                            } else if (_distance > 8 || !guest_actor.is_running) {
                                guest_actor.x = lerp(guest_actor.x, _player.x, 0.25);
                                guest_actor.y = lerp(guest_actor.y, _player.y, 0.25);
                            }
                        }
                        _actor = guest_actor;
                    }
                    if (instance_exists(_actor)) {
                        _actor.lab_target_x = _player.x;
                        _actor.lab_target_y = _player.y;
                    }
                }
            }
            ack = _event.delivery;
        }
    };

    response = function(_data) {
        if (request_id == -1 || _data[? "id"] != request_id || _data[? "status"] == 1) return;
        request_id = -1;
        if (_data[? "status"] != 0 || !ds_map_exists(_data, "http_status") || _data[? "http_status"] != 200) {
            fail();
            return;
        }
        try {
            var _reply = json_parse(_data[? "result"]);
            switch (route) {
                case "/lab/register":
                    account = _reply.account;
                    token = _reply.token;
                    if (is_host) post("/lab/movement/create", {});
                    else post("/lab/movement/join", {room: room_code});
                    break;
                case "/lab/movement/create":
                case "/lab/movement/join":
                    room_code = _reply.id;
                    host_account = _reply.host;
                    post("/relay/ticket", {room: room_code});
                    break;
                case "/relay/ticket":
                    ticket = _reply.ticket;
                    route = "WebSocket";
                    deadline = current_time + 3000;
                    if (!channel.open()) fail();
                    break;
            }
        } catch (_error) {
            fail();
        }
    };

    // Consome o ticket e confere a identidade antes de aceitar eventos de movimento.
    network_event = function(_data) {
        if (failed || channel.socket_id < 0 || _data[? "id"] != channel.socket_id) return;
        try {
            switch (_data[? "type"]) {
                case network_type_non_blocking_connect:
                    if (_data[? "succeeded"] != 1 ||
                        !channel.send({op: "connect", token: token, room: room_code, ticket: ticket})) fail();
                    ticket = "";
                    break;
                case network_type_disconnect:
                    fail();
                    break;
                case network_type_data:
                    var _message = channel.receive(_data);
                    var _reply = _message.data;
                    if (_message.op == "connected" && !connected) {
                        if (_reply.account != account || _reply.role != (is_host ? "host" : "client") || _reply.epoch != 1) {
                            throw "Canal inválido";
                        }
                        connected = true;
                        next_poll = current_time;
                        if (is_host) {
                            host_actor = create_actor(520, 400);
                            show_debug_message("A0 MOVEMENT JOIN " + room_code);
                        }
                    } else if (_message.op == "tick" && connected && waiting) {
                        if (_reply.sent.seq != seq + 1) throw "Sequência inválida";
                        seq = _reply.sent.seq;
                        waiting = false;
                        apply_poll(_reply);
                    } else fail();
                    break;
            }
        } catch (_error) {
            fail();
        }
    };

    interpolate_actor = function(_actor) {
        if (!instance_exists(_actor)) return;
        var _dx = _actor.lab_target_x - _actor.x;
        var _dy = _actor.lab_target_y - _actor.y;
        _actor.native_animate(abs(_dx) > 1 ? sign(_dx) : 0, abs(_dy) > 1 ? sign(_dy) : 0);
        _actor.x = abs(_dx) > 1 ? lerp(_actor.x, _actor.lab_target_x, 0.35) : _actor.lab_target_x;
        _actor.y = abs(_dy) > 1 ? lerp(_actor.y, _actor.lab_target_y, 0.35) : _actor.lab_target_y;
        _actor.depth = -_actor.bbox_bottom;
    };

    step = function() {
        if (failed) return;
        if ((request_id != -1 || waiting || !connected) && current_time >= deadline) {
            fail();
            return;
        }
        if (!connected) return;

        var _controls = global.settings.controls;
        var _dx = keyboard_check(_controls.right) - keyboard_check(_controls.left);
        var _dy = keyboard_check(_controls.down) - keyboard_check(_controls.up);
        if (is_host) {
            host_actor.native_set_input(_dx, _dy);
            if (instance_exists(guest_actor) && current_time - last_input >= 350) guest_actor.native_set_input(0, 0);
        } else {
            interpolate_actor(host_actor);
        }
        // Agenda mensagens a 20 Hz e limita a uma resposta em voo.
        if (waiting || current_time < next_poll) return;
        next_poll = max(current_time, next_poll + 50);
        var _action = {seq: seq + 1, type: "INPUT", payload: {x: _dx, y: _dy}};
        if (is_host) {
            if (hello_pending) {
                _action = {seq: seq + 1, type: "HELLO", payload: {seed: seed, n: players_count, player_id: peer_account}};
                hello_pending = false;
            } else {
                var _players = [{id: account, x: host_actor.x, y: host_actor.y}];
                if (instance_exists(guest_actor)) {
                    array_push(_players, {id: peer_account, x: guest_actor.x, y: guest_actor.y});
                }
                _action = {seq: seq + 1, type: "STATE", payload: {players: _players}};
            }
        }
        waiting = true;
        deadline = current_time + 3000;
        if (!channel.send({op: "tick", ack: ack, action: _action})) fail();
    };

    draw_status = function() {
        var _message = status_text;
        if (connected) {
            if (is_host) {
                _message = instance_exists(guest_actor) ? "Anfitrião (esquerda)   |   Convidado (direita)"
                    : "Aguardando convidado   |   Código: " + room_code;
            } else {
                _message = "Convidado   |   Seu personagem começa à direita";
            }
        }
        draw_set_color(c_white);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_text(display_get_gui_width() / 2, 52, _message);
        draw_text(display_get_gui_width() / 2, 85, "Esc para voltar ao menu");
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    };

    post("/lab/register", {name: is_host ? "Anfitrião local" : "Convidado local"});
}
