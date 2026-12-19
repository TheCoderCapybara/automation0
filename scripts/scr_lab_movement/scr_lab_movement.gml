function scr_lab_world_active() {
    return room == Room1 && variable_global_exists("lab_world_seed") && global.lab_world_seed >= 0;
}

// Sessão online em andamento (indefinida fora dela); o menu de pausa a usa para copiar o convite e sair da sala
function scr_lab_session() {
    return (variable_global_exists("lab_ref") && is_struct(global.lab_ref)) ? global.lab_ref : undefined;
}

// Menu de pausa aberto no mundo online: o mundo segue para os outros, mas este jogador fica parado
function scr_lab_paused() {
    return scr_lab_world_active() && instance_number(obj_menu) > 1;
}

// O convidado não simula o mundo: relógio, imposto e geração de recursos pertencem ao anfitrião.
function scr_lab_guest() {
    return scr_lab_world_active() && variable_global_exists("lab_is_guest") && global.lab_is_guest;
}

// Recursos naturais que os jogadores podem destruir no cooperativo (nome usado na rede e objeto do jogo).
// Construções do catálogo que o jogador pode posicionar no mundo cooperativo (todo o catálogo de construções)
function scr_lab_placeable(_type) {
    var _gui = instance_find(obj_draw_GUI, 0);
    if (!instance_exists(_gui) || !is_string(_type) || !variable_struct_exists(_gui.building_objects, _type)) return false;
    return true;
}

// Pedido de compra de ilha: confere o que o jogador já enxerga e guarda o pedido para a próxima entrada
function scr_lab_request_land(_col, _row) {
    if (!instance_exists(obj_game)) return;
    var _sector = obj_game.land_get(_col, _row);
    if (_sector == undefined || _sector.owned) return;
    if (!profile_island_unlocked(_sector.biome)) {
        obj_game.show_notice("Bioma bloqueado: " + string(profile_achievement_count()) + "/" + string(profile_island_requirement(_sector.biome)) + " conquistas");
        return;
    }
    if (!obj_game.land_can_buy(_col, _row)) return;
    if (obj_game.money < obj_game.land_price(_col, _row)) {
        obj_game.show_notice("Moedas insuficientes");
        return;
    }
    global.lab_land_cmd = {col: _col, row: _row};
}

// Escala do mundo pelo número de jogadores da sala (valores iniciais, a balancear): o imposto cresce 60% por jogador extra e a capacidade de recursos por ilha multiplica pelo total
function scr_lab_player_count() {
    if (!scr_lab_world_active() || !variable_global_exists("lab_players")) return 1;
    return clamp(global.lab_players, 1, 4);
}

function scr_lab_tax_factor() {
    return 1 + 0.6 * (scr_lab_player_count() - 1);
}

function scr_lab_capacity_factor() {
    return scr_lab_player_count();
}

// Espaço (1 a 4) do mundo cooperativo salvo; os arquivos ficam separados dos saves do jogo solo
function scr_lab_save_slot() {
    return variable_global_exists("lab_save_slot") ? clamp(global.lab_save_slot, 1, 4) : 1;
}

function scr_lab_resource_objects() {
    return {tree:obj_tree, rock:obj_rock, branch:obj_wild_branch, pebble:obj_wild_pebble, iron:obj_wild_iron,
        copper:obj_wild_copper, coal:obj_wild_coal, banana:obj_wild_banana, wheat:obj_wild_wheat,
        carrot:obj_wild_carrot, cotton:obj_wild_cotton, jazida:obj_jazida, cow:obj_wild_cow, pig:obj_wild_pig, chicken:obj_wild_chicken, monkey:obj_wild_monkey};
}

function scr_lab_resource_name(_object) {
    var _objects = scr_lab_resource_objects();
    var _names = variable_struct_get_names(_objects);
    for (var _i = 0; _i < array_length(_names); _i++) {
        if (_objects[$ _names[_i]] == _object) return _names[_i];
    }
    return "";
}

function LabMovement(_join_code, _world = false) constructor {
    is_host = _join_code == "";
    use_world = _world;
    world_avatar = noone;
    room_code = _join_code;
    token = "";
    account = "";
    host_account = "";
    // Anfitrião: um item por convidado conectado {account, actor, hello, last_input, vote}
    peers = [];
    // Convidado: réplicas dos outros convidados, indexadas pela conta
    others = {};
    player_inventory = {};
    local_craft = undefined;
    craft_input = "";
    craft_drops = [];
    broken_nodes = [];
    broken_total = 0;
    broken_seen = 0;
    clock_state = "playing";
    // Convidado: construções e esteiras já criadas (chave -> posição). Anfitrião: onde o rodízio do estado parou.
    // Continuação de mundo salvo (anfitrião): inventários salvos dos convidados, em ordem de chegada
    continue_world = false;
    // Pausa local: só abre o menu do jogador, o mundo segue para os demais
    pause_open = false;
    place_after_return = ""; // Construção arrastada para fora da mochila: começa a posicionar quando voltar ao inventário
    place_after_until = 0;
    place_after_drag = false;
    place_after_hotbar = -1;
    solo_start = false;       // Anfitrião que começou sem esperar: sem faixa de espera e sem escala de jogadores até alguém entrar
    invite_notice_until = 0;  // Até quando mostrar o aviso de convite copiado
    leave_requested = false;
    // Reconexão do convidado depois de uma queda de rede
    was_connected = false;
    reconnecting = false;
    reconnect_tries = 0;
    loaded_players = [];
    joined_count = 0;
    adopted = false;
    res_cursor = 0;
    res_tick = 0;
    known_depots = {};
    known_belts = {};
    depot_cursor = 0;
    belt_cursor = 0;
    global.lab_broken_extra = [];
    global.lab_machine_cmds = [];
    global.lab_land_cmd = undefined;
    global.lab_session_unlocks = [];
    register_retries = 0;
    sent_lands = -1;
    sent_bridges = -1;
    snapshot_count = 0;
    applied_count = 0;
    game_over_shown = false;
    next_depot_id = 1;
    world_gui = noone;
    bag_commands = [];
    other_busy = [];
    busy_notice = 0;
    world_cache = undefined;
    world_cache_time = 0;
    next_drop_id = 1;
    drop_view = {};
    // Votação dos upgrades do dia
    vote_active = false;
    vote_host = -1;
    vote_deadline = 0;
    vote_input = -1;
    global.lab_vote_choice = -1;
    global.lab_my_vote = -1;
    global.lab_vote_counts = [];
    global.lab_vote_left = 0;
    bag_drag_slot = -1;
    bag_right_slots = [];
    bag_right_drag = false;
    bag_drag_type = "";
    world_input = undefined;
    placing_building = "";
    depot_recipe = undefined;
    plank_recipe = scr_manual_industrial_recipe(scr_industrial_recipes("serraria")[0], "serraria", 0, "Tábua");
    channel = new NetMovementChannel();
    ticket = "";
    waiting = false;
    hello_received = false;
    seed = 1;
    players_count = variable_global_exists("lab_players") ? global.lab_players : 2;
    request_id = -1;
    route = "";
    deadline = 0;
    next_poll = 0;
    seq = 0;
    ack = 0;
    connected = false;
    failed = false;
    host_actor = noone;
    guest_actor = noone;
    status_text = "Conectando à sala...";

    // Sala de espera: todos ficam no menu até o anfitrião começar a partida (só no mundo cooperativo)
    lobby = _world;
    lobby_members = [];        // [{id, name, host, me, connected, ready}] na ordem da sala
    lobby_ready = {};          // conta -> true para quem marcou "pronto"
    lobby_my_ready = false;    // convidado: este jogador marcou "pronto"
    lobby_start = false;       // anfitrião: começar pedido
    lobby_start_sent = false;  // anfitrião: o aviso de início já foi enviado ao relay
    lobby_enter = false;       // convidado: o início chegou, falta abrir o mundo
    lobby_saved = undefined;   // anfitrião: resumo do mundo salvo que será continuado
    lobby_rules = {seed: 1, scenario: "standard", economy: "classic", mods: []};

    // A sala de espera só aparece com o canal aberto e sem falha
    lobby_visible = function() {
        return lobby && use_world && connected && !failed;
    };

    // Só o anfitrião muda as regras, e só de um mundo novo e antes de começar
    lobby_editable = function() {
        return lobby_visible() && is_host && !continue_world && !lobby_start;
    };

    // Lista de quem está na sala, com nome, conexão e "pronto" (nomes repetidos ganham um número)
    lobby_build = function(_reply) {
        var _list = [];
        var _members = _reply.room.members;
        var _used = {};
        for (var _i = 0; _i < array_length(_members); _i++) {
            var _id = _members[_i].id;
            var _name = string(_members[_i].name);
            var _times = variable_struct_exists(_used, _name) ? _used[$ _name] + 1 : 1;
            _used[$ _name] = _times;
            if (_times > 1) _name += " (" + string(_times) + ")";
            var _is_host = _id == _reply.room.host;
            var _online = array_contains(_reply.connected, _id);
            array_push(_list, {
                id: _id, name: _name, host: _is_host, me: _id == account, connected: _online,
                ready: _is_host || (_online && lobby_ready[$ _id] == true)
            });
        }
        lobby_members = _list;
        if (!is_host) players_count = clamp(_reply.room.max, 2, 4);
    };

    // Quantos convidados estão conectados e quantos já marcaram "pronto"
    lobby_counts = function() {
        var _connected = 0;
        var _ready = 0;
        for (var _i = 0; _i < array_length(lobby_members); _i++) {
            if (lobby_members[_i].host || !lobby_members[_i].connected) continue;
            _connected += 1;
            if (lobby_members[_i].ready) _ready += 1;
        }
        return {guests: _connected, ready: _ready};
    };

    lobby_request_start = function() {
        if (!lobby_visible() || !is_host || lobby_start) return;
        lobby_start = true;
    };

    lobby_toggle_ready = function() {
        if (!lobby_visible() || is_host) return;
        lobby_my_ready = !lobby_my_ready;
    };

    // Regras da partida (anfitrião): trocar a ilha, a economia, sortear a seed e ligar modificadores
    lobby_cycle = function(_list, _current, _direction, _only_unlocked) {
        var _index = 0;
        for (var _i = 0; _i < array_length(_list); _i++) {
            if (_list[_i].key == _current) _index = _i;
        }
        for (var _step = 1; _step <= array_length(_list); _step++) {
            var _next = (_index + _direction * _step + array_length(_list) * 4) mod array_length(_list);
            if (!_only_unlocked || profile_island_unlocked(_list[_next].key)) return _list[_next].key;
        }
        return _current;
    };

    lobby_change_scenario = function(_direction) {
        if (!lobby_editable()) return;
        lobby_rules.scenario = lobby_cycle(scr_online_scenarios(), lobby_rules.scenario, _direction, true);
    };

    lobby_change_economy = function(_direction) {
        if (!lobby_editable()) return;
        lobby_rules.economy = lobby_cycle(scr_online_economies(), lobby_rules.economy, _direction, false);
    };

    lobby_roll_seed = function() {
        if (!lobby_editable()) return;
        randomize();
        lobby_rules.seed = irandom_range(1, 999999999);
        seed = lobby_rules.seed;
    };

    lobby_toggle_mod = function(_key) {
        if (!lobby_editable()) return;
        var _at = -1;
        for (var _i = 0; _i < array_length(lobby_rules.mods); _i++) {
            if (lobby_rules.mods[_i] == _key) _at = _i;
        }
        if (_at >= 0) array_delete(lobby_rules.mods, _at, 1);
        else if (array_length(lobby_rules.mods) < 16) array_push(lobby_rules.mods, _key);
    };

    // Sai da sala de espera e abre o mundo: o anfitrião depois da confirmação do relay, o convidado ao receber o início
    enter_world = function() {
        if (!lobby) return;
        lobby = false;
        lobby_enter = false;
        seed = lobby_rules.seed;
        global.lab_world_seed = seed;
        global.lab_is_guest = !is_host;
        global.lab_players = players_count;
        // "Começar sem esperar": o mundo corre como o solo (imposto e capacidade de 1 jogador) até um amigo entrar
        solo_start = is_host && lobby_counts().guests == 0;
        if (solo_start) global.lab_players = 1;
        global.start_scenario = lobby_rules.scenario;
        global.start_economy = lobby_rules.economy;
        global.lab_mods = lobby_rules.mods;
        if (continue_world) global.continue_game = true;
        room_goto(Room1);
    };

    // Um envio da sala de espera: o anfitrião manda as regras e quem está pronto; o convidado só se está pronto
    lobby_step = function() {
        if (waiting || current_time < next_poll) return;
        next_poll = current_time + 150;
        var _action;
        if (is_host) {
            var _ready = [];
            for (var _i = 0; _i < array_length(lobby_members); _i++) {
                if (!lobby_members[_i].host && lobby_members[_i].connected && lobby_members[_i].ready) array_push(_ready, lobby_members[_i].id);
            }
            _action = {seq: seq + 1, type: "LOBBY", payload: {
                phase: lobby_start ? "start" : "wait", seed: lobby_rules.seed, scenario: lobby_rules.scenario,
                economy: lobby_rules.economy, mods: lobby_rules.mods, ready: _ready
            }};
            if (lobby_start) lobby_start_sent = true;
        } else {
            _action = {seq: seq + 1, type: "LOBBY", payload: {ready: lobby_my_ready}};
        }
        waiting = true;
        deadline = current_time + 3000;
        if (!channel.send({op: "tick", ack: ack, action: _action})) fail("falha ao enviar o tick");
    };

    stop = function() {
        if (instance_exists(host_actor)) instance_destroy(host_actor);
        if (instance_exists(guest_actor)) instance_destroy(guest_actor);
        for (var _i = 0; _i < array_length(peers); _i++) {
            if (instance_exists(peers[_i].actor)) instance_destroy(peers[_i].actor);
        }
        var _others = variable_struct_get_names(others);
        for (var _i = 0; _i < array_length(_others); _i++) {
            if (instance_exists(others[$ _others[_i]])) instance_destroy(others[$ _others[_i]]);
        }
        peers = [];
        others = {};
        host_actor = noone;
        guest_actor = noone;
        connected = false;
        player_inventory = {};
        local_craft = undefined;
        craft_drops = [];
        broken_nodes = [];
        broken_total = 0;
        broken_seen = 0;
        known_depots = {};
        known_belts = {};
        bag_commands = [];
        channel.close();
        if (token != "") post("/session/logout", {});
        token = "";
        request_id = -1;
    };

    // Encerra a sessão e guarda o motivo, que aparece na tela e no Output para diagnosticar desconexões.
    // Convidado em partida: tenta reabrir o canal (até 5 vezes) antes de desistir; o anfitrião devolve o inventário ao reconhecer a conta
    try_reconnect = function(_reason) {
        if (is_host || !use_world || !was_connected || reconnect_tries >= 5 || token == "") return false;
        var _recoverable = ["sem resposta do relay em 3 s","socket fechado pelo servidor","falha ao enviar o tick",
            "tempo esgotado para conectar","falha ao conectar o socket","não abriu o WebSocket"];
        if (!array_contains(_recoverable, _reason) && string_pos("HTTP", _reason) != 1) return false;
        reconnect_tries += 1;
        reconnecting = true;
        connected = false;
        waiting = false;
        request_id = -1;
        channel.close();
        channel = new NetMovementChannel();
        ack = 0;
        seq = 0;
        status_text = "Reconectando (" + string(reconnect_tries) + "/5)...";
        show_debug_message("A0 NET RECONEXAO tentativa=" + string(reconnect_tries) + " motivo=" + _reason);
        post("/relay/ticket", {room: room_code});
        return true;
    };

    fail = function(_reason = "motivo não informado") {
        if (try_reconnect(_reason)) return;
        var _failed_route = route;
        stop();
        failed = true;
        var _friendly = "A conexão com a sala foi encerrada.";
        if (_failed_route == "/lab/register") _friendly = "Não encontrei o servidor do anfitrião. Confira o convite e se a sala está aberta.";
        if (_failed_route == "/lab/movement/join") _friendly = "Sala não encontrada ou já cheia. Confira o convite.";
        status_text = _friendly + "   (" + _failed_route + ": " + _reason + ")   Esc para voltar ao menu.";
        show_debug_message("A0 NET FALHA rota=" + _failed_route + " motivo=" + _reason);
    };

    post = function(_route, _body) {
        route = _route;
        var _headers = ds_map_create();
        _headers[? "Content-Type"] = "application/json";
        // Pede resposta sem compressão: o túnel pode devolver gzip/brotli e o HTTP do GameMaker não lê isso (aparece como "HTTP 200, estado -1")
        _headers[? "Accept-Encoding"] = "identity";
        if (token != "") _headers[? "Authorization"] = "Bearer " + token;
        if (scr_lab_remote()) _headers[? "X-A0-Key"] = global.lab_server_key;
        request_id = http_request(scr_lab_http_base() + route, "POST", _headers, json_stringify(_body));
        ds_map_destroy(_headers);
        deadline = current_time + 3000;
    };

    create_actor = function(_x, _y) {
        var _actor = instance_create_depth(_x, _y, 0, obj_player);
        _actor.native_replica = !is_host;
        _actor.native_remote_control = true;
        _actor.lab_target_x = _x;
        _actor.lab_target_y = _y;
        if (!use_world) {
            _actor.is_on_land = method(_actor, function(_px, _py) {
                return _px >= 100 && _px <= room_width - 100
                    && _py >= 175 && _py <= room_height - 100;
            });
        }
        return _actor;
    };

    spawn_guest = function() {
        if (!use_world) return create_actor(760, 400);
        var _actor = create_actor(host_actor.x, host_actor.y);
        for (var _angle = 0; _angle < 360; _angle += 45) {
            var _x = host_actor.x + lengthdir_x(48, _angle);
            var _y = host_actor.y + lengthdir_y(48, _angle);
            if (_actor.is_on_land(_x, _y) && !_actor.is_blocked(_x, _y)) {
                _actor.x = _x;
                _actor.y = _y;
                break;
            }
        }
        return _actor;
    };

    bind_world_avatar = function() {
        world_avatar = instance_find(obj_player, 0);
        world_gui = instance_find(obj_draw_GUI, 0);
        world_avatar.native_remote_control = true;
        obj_camera.obj_target = world_avatar;
        var _recipes = world_gui.craft_recipe_index[$ "deposito"];
        depot_recipe = _recipes[0];
        if (is_host) {
            host_actor = world_avatar;
            bind_inventory(host_actor, account);
            show_debug_message("A0 MOVEMENT JOIN " + room_code);
        }
    };

    // Inventários dos convidados guardados junto do mundo salvo, na ordem em que entraram
    save_players = function() {
        var _list = [];
        for (var _i = 0; _i < array_length(peers); _i++) {
            if (!instance_exists(peers[_i].actor)) continue;
            var _personal = save_capture_personal(peers[_i].actor, peers[_i].actor.lab_inventory);
            if (_personal != undefined) array_push(_list, _personal);
        }
        json_file_write(json_file_profile_path("coop_players_" + string(scr_lab_save_slot()) + ".json"), {version: 1, players: _list}, false);
    };

    // Mundo restaurado: as construções do save ganham identificador e passam a rodar no anfitrião
    adopt_loaded_world = function() {
        with (obj_parent_construcao) {
            if (variable_instance_exists(id,"lab_depot_id") || item_type == "sell_box") continue;
            lab_depot_id = other.next_depot_id++;
            lab_machine_host = true;
        }
    };

    // Conta de um avatar e avatar de uma conta
    account_of = function(_actor) {
        for (var _i = 0; _i < array_length(peers); _i++) {
            if (peers[_i].actor == _actor) return peers[_i].account;
        }
        return account;
    };

    actor_of = function(_account) {
        var _actor = noone;
        if (_account == account) _actor = host_actor;
        for (var _i = 0; _i < array_length(peers); _i++) {
            if (peers[_i].account == _account) _actor = peers[_i].actor;
        }
        return instance_exists(_actor) ? _actor : noone;
    };

    // Índice do convidado conectado com esta conta (-1 se não houver)
    peer_index = function(_account) {
        for (var _i = 0; _i < array_length(peers); _i++) {
            if (peers[_i].account == _account) return _i;
        }
        return -1;
    };

    // Todos os avatares que o anfitrião controla: o dele e o de cada convidado
    all_actors = function() {
        var _list = [];
        if (instance_exists(host_actor)) array_push(_list, host_actor);
        for (var _i = 0; _i < array_length(peers); _i++) {
            if (instance_exists(peers[_i].actor)) array_push(_list, peers[_i].actor);
        }
        return _list;
    };

    // Item solto no chão. Com dono, ele é lançado para longe e volta só para o inventário desse jogador.
    spill_craft = function(_type, _x, _y, _owner = "") {
        var _drop = {id: next_drop_id++, x: _x, y: _y, type: _type, owner: "", phase: "ground", timer: 0, dir: 0, spd: 0};
        var _actor = _owner == "" ? noone : actor_of(_owner);
        if (instance_exists(_actor)) {
            _drop.owner = _owner;
            _drop.phase = "away";
            _drop.dir = point_distance(_actor.x, _actor.y, _x, _y) < 1 ? random(360) : point_direction(_actor.x, _actor.y, _x, _y);
            _drop.spd = 12.5;
        }
        array_push(craft_drops, _drop);
    };

    // Itens soltos que vão no estado do mundo: posição e tipo, no máximo 64
    net_drops = function() {
        var _list = [];
        for (var _i = 0; _i < min(64, array_length(craft_drops)); _i++) {
            var _drop = craft_drops[_i];
            array_push(_list, {x: floor(_drop.x), y: floor(_drop.y), type: _drop.type, id: _drop.id});
        }
        return _list;
    };

    bind_inventory = function(_actor, _account) {
        // O anfitrião já tem uma mochila na sala. A tabela por conta guarda as dos convidados.
        if (use_world && _actor == world_avatar) {
            if (!variable_instance_exists(_actor, "lab_inventory")) scr_inventory_starting_kit(world_gui);
            world_gui.craft_spill = spill_craft;
            _actor.lab_inventory = world_gui;
            _actor.lab_next_hit = 0;
            _actor.lab_bag_open = false;
            return;
        }

        var _stock = player_inventory[$ _account];
        if (_stock == undefined) {
            if (use_world) {
                _stock = instance_create_layer(0, 0, "Instances", obj_draw_GUI, {lab_headless:true});
                _stock.craft_spill = spill_craft;
            } else {
                var _slots = use_world || _account == account ? 80 : 2;
                _stock = {
                    inventory: array_create(_slots, undefined), pack_size: ITEM_STACK_LIMIT,
                    recipes: [plank_recipe], building_objects: {}, craft_recipe_index: {plank: [plank_recipe]}
                };
                scr_bind_crafting(_stock, spill_craft);
            }
            scr_inventory_starting_kit(_stock);
            player_inventory[$ _account] = _stock;
        }
        _actor.lab_inventory = _stock;
        _actor.lab_next_hit = 0;
        _actor.lab_bag_open = false;
    };

    depot_by_id = function(_id) {
        var _target = noone;
        if (_id <= 0) return _target;
        with (obj_parent_construcao) {
            if (variable_instance_exists(id,"lab_depot_id") && lab_depot_id == _id && hp > 0) _target = id;
        }
        return _target;
    };

    depot_accessible = function(_actor, _target) {
        return instance_exists(_target) &&
            point_distance(_actor.x, _actor.y, _target.x, _target.y) <= _target.access_range;
    };

    // Uma interface de construção só pode ser usada por um jogador por vez.
    depot_in_use_by_other = function(_actor, _target) {
        var _list = all_actors();
        for (var _i = 0; _i < array_length(_list); _i++) {
            var _other = _list[_i];
            if (_other != _actor && _other.lab_bag_open && _other.lab_inventory.industrial_target == _target) return true;
        }
        return false;
    };

    close_bag = function(_actor) {
        _actor.lab_inventory.close_inventory(_actor, spill_craft);
        _actor.lab_bag_open = false;
    };

    // Ajustes de máquina pedidos pelo convidado (modo de receita, giro, reparo, papéis, filtros e módulos): quem decide é o anfitrião
    apply_machine_op = function(_actor, _cmd) {
        var _machine = depot_by_id(_cmd.depot);
        if (!instance_exists(_machine) || !depot_accessible(_actor, _machine)) return;
        var _stock = _actor.lab_inventory;
        switch (_cmd.op) {
            case "mode":
                if (_machine.recipe_mode_count() > 0 && _cmd.value < _machine.recipe_mode_count() &&
                    _machine.recipe_mode_available(_cmd.value) && _machine.recipe_mode != _cmd.value) {
                    _machine.recipe_mode = _cmd.value;
                    _machine.active_recipe = -1;
                    _machine.machine_timer = 0;
                }
                break;
            case "rotate":
                _machine.unregister_ports();
                _machine.port_angle = (_machine.port_angle + 270) mod 360;
                _machine.route_input = 0;
                _machine.route_output = 0;
                _machine.register_ports();
                break;
            case "repair":
                if (_machine.hp < _machine.hp_max && _stock.count_item("repair_kit") > 0) {
                    _stock.remove_item("repair_kit", 1);
                    _machine.hp = min(_machine.hp_max, _machine.hp + 25);
                    _machine.alarm[0] = _machine.health_bar_duration;
                }
                break;
            case "paste":
                if (_machine.item_type != _cmd.type) break;
                _machine.unregister_ports();
                _machine.port_angle = _cmd.angle;
                _machine.route_input = 0;
                _machine.route_output = 0;
                if (_cmd.mode < max(1, _machine.recipe_mode_count()) && _machine.recipe_mode != _cmd.mode) {
                    _machine.recipe_mode = _cmd.mode;
                    _machine.active_recipe = -1;
                    _machine.machine_timer = 0;
                }
                _machine.export_enabled = _cmd.enabled;
                _machine.filter_type = _cmd.filter;
                _machine.export_filter = _cmd.export_filter;
                _machine.export_reserve = _cmd.reserve;
                _machine.register_ports();
                break;
            case "role":
                if (_machine.item_type == "cabana_extracao" && instance_exists(obj_game) && obj_game.upgrade_level("worker_roles") > 0 &&
                    _cmd.value < _machine.worker_count()) {
                    _machine.worker_roles[_cmd.value] = (_machine.worker_role(_cmd.value) + 1) mod (obj_game.upgrade_level("worker_repair") > 0 ? 3 : 2);
                    _machine.worker_targets[_cmd.value] = noone;
                    _machine.worker_clock[_cmd.value] = 0;
                    _machine.worker_task_age[_cmd.value] = 0;
                }
                break;
            case "demand":
                if (_machine.item_type == "divisor" && instance_exists(obj_game) && obj_game.upgrade_level("demand_routes") > 0) {
                    _machine.demand_priority = !_machine.demand_priority;
                }
                break;
            case "dfilter":
                if (_machine.item_type == "divisor") {
                    _machine.filter_type = _stock.held != undefined ? _stock.held.type : "";
                    _stock.return_held();
                }
                break;
            case "module":
                // O painel de módulos é o do próprio inventário do jogador e exige a chave de upgrade
                if (_stock.count_item("upgrade_wrench") <= 0 || !_machine.module_supported() || !_machine.is_built) break;
                _stock.module_target = _machine;
                _stock.module_panel_click(_cmd.slot, _cmd.remove);
                _stock.module_target = noone;
                break;
        }
    };

    apply_bag = function(_actor, _cmd) {
        if (!use_world || !is_struct(_cmd)) return;
        var _stock = _actor.lab_inventory;
        if (array_contains(["mode","rotate","repair","paste","role","demand","dfilter","module"], _cmd.op)) {
            apply_machine_op(_actor, _cmd);
            return;
        }
        if (_cmd.op == "close") {
            if (_stock == world_gui) _stock.sell_open = false;
            close_bag(_actor);
            return;
        }
        if (_cmd.op == "open") {
            var _target = depot_by_id(_cmd.depot);
            if (_cmd.depot != 0 && (!depot_accessible(_actor, _target) || _target.is_belt)) return;
            // Se o outro jogador já usa esta construção, a abertura é recusada (só acontece se os dois pedirem no mesmo instante)
            if (_cmd.depot != 0 && depot_in_use_by_other(_actor, _target)) {
                if (_actor == host_actor) {
                    close_bag(_actor);
                    _stock.show_inventory = false;
                    _stock.industrial_target = noone;
                    busy_notice = current_time + 2500;
                }
                return;
            }
            if (_stock.industrial_target != _target) close_bag(_actor);
            _stock.industrial_target = _target;
            _actor.lab_bag_open = true;
            if (_stock == world_gui) {
                _stock.show_inventory = true;
                _stock.sell_open = instance_exists(_target) && _target.item_type == "sell_box";
            }
            return;
        }
        switch (_cmd.op) {
            case "select":
                _stock.hotbar_selected = _cmd.slot;
                return;
            case "clear":
                _stock.hotbar[_cmd.slot] = "";
                return;
            case "bind":
                var _item = _cmd.source < 0 ? _stock.held : _stock.read_slot(_cmd.source);
                var _owned_slot = _cmd.source >= 0 && _cmd.source < array_length(_stock.inventory);
                if ((_actor.lab_bag_open || _owned_slot) && _item != undefined && variable_struct_exists(_stock.item_sprites, _item.type)) {
                    _stock.hotbar[_cmd.slot] = _item.type;
                    _stock.hotbar_selected = _cmd.slot;
                    _stock.return_held();
                }
                return;
        }
        var _depot = _stock.industrial_target;
        if (_depot != noone && !depot_accessible(_actor, _depot)) {
            close_bag(_actor);
            return;
        }
        if (!_actor.lab_bag_open) return;
        if (_cmd.op == "cancel") {
            _stock.cancel_craft_job(0, _actor);
            return;
        }
        if (_cmd.op == "sell") {
            // Vende o item na mão e o dinheiro vai para a caixa do grupo
            if (instance_exists(_depot) && _depot.item_type == "sell_box" && _cmd.depot == _depot.lab_depot_id && _stock.held != undefined) {
                var _sold = _cmd.amount == 0 ? _stock.held.qty : 1;
                var _accepted = _depot.deposit_box(_stock.held.type, min(_sold, _stock.held.qty), false);
                if (_accepted > 0) {
                    _stock.held.qty -= _accepted;
                    if (_stock.held.qty <= 0) _stock.held = undefined;
                }
            }
            return;
        }
        if (_cmd.op == "craft") {
            if (_depot == noone && _stock.craft_queue_qty == 0) {
                var _recipes = _stock.craft_recipe_index[$ _cmd.recipe];
                if (is_array(_recipes)) _stock.craft(_recipes[0], _cmd.amount);
            }
            return;
        }
        if (instance_exists(_depot) && _depot.item_type == "deposito" && _cmd[$ "depot"] == _depot.lab_depot_id) {
            switch (_cmd.op) {
                case "export":
                    _depot.export_enabled = !_depot.export_enabled;
                    return;
                case "filter":
                    _depot.export_filter = _stock.held == undefined ? "" : _stock.held.type;
                    _stock.return_held();
                    return;
                case "reserve":
                    var _reserve = _depot.export_reserve;
                    _depot.export_reserve = _reserve == 0 ? 10 : (_reserve == 10 ? 25 : (_reserve == 25 ? 50 : 0));
                    return;
            }
        }
        if (_cmd.op == "build_hand") {
            if (_stock.held != undefined && scr_lab_placeable(_stock.held.type)) _stock.restore_held_for_placement();
            return;
        }
        if (_cmd.op == "return") {
            _stock.return_held();
            return;
        }
        if (!variable_struct_exists(_cmd,"slot")) return;
        var _slot = _cmd.slot;
        if (_cmd[$ "shift"] == true && instance_exists(_depot) && _depot.lab_depot_id != _cmd.depot) return;
        if (_slot >= 1000 && (!instance_exists(_depot) || _depot.lab_depot_id != _cmd.depot)) return;
        if (_cmd.op == "place") {
            _stock.place_held_at(_slot);
            return;
        }
        if (_cmd.op == "one") {
            _stock.place_one_at(_slot);
            return;
        }
        var _item = _stock.read_slot(_slot);
        if (_stock.held != undefined) {
            if (_cmd.op == "gather" && _stock.held_from == _slot) _stock.gather_into_held();
            else if (_cmd.op == "right") _stock.place_one_at(_slot);
            else _stock.place_held_at(_slot);
        } else if (_item != undefined) {
            var _amount = _cmd.op == "right" ? ceil(_item.qty / 2) : _item.qty;
            if (_cmd.shift && instance_exists(_depot)) _stock.quick_transfer(_slot, _amount);
            else _stock.take_slot(_slot, _amount);
        }
    };

    apply_craft = function(_actor, _action) {
        var _stock = _actor.lab_inventory;
        switch (_action) {
            case "craft":
                if (_stock.craft_queue_qty == 0) _stock.craft(plank_recipe, 1);
                break;
            case "depot":
                if (use_world && _stock.craft_queue_qty == 0) _stock.craft(depot_recipe, 1);
                break;
            case "cancel":
                _stock.cancel_craft_job(0, _actor);
                break;
        }
    };

    apply_world = function(_actor, _command) {
        if (!use_world || !is_struct(_command)) return;
        var _stock = _actor.lab_inventory;
        if (_command.kind == "land") {
            // Compra de ilha: o anfitrião confere bioma, vizinhança e dinheiro do grupo
            if (instance_exists(obj_game)) obj_game.buy_land(_command.x, _command.y);
            return;
        }
        if (_command.kind == "place") {
            var _type = _command[$ "type"];
            if (_type == undefined) _type = "deposito";
            if (!scr_lab_placeable(_type)) return;
            var _size = world_gui.building_sizes[$ _type];
            // O extrator só encaixa na grade de 64 da jazida
            var _align = (_type == "extrator_mineral" || _type == "bridge" || _type == "replantadora") ? 64 : 32;
            var _cx = floor(_command.x / _align) * _align + _size.w * 16;
            var _cy = floor(_command.y / _align) * _align + _size.h * 16;
            if (_stock.count_item(_type) < 1 ||
                !scr_world_build_valid(_actor, _type, _cx, _cy, _size.w, _size.h, noone)) return;
            var _angle = _command[$ "angle"];
            if (_angle == undefined || !array_contains([0,90,180,270], _angle)) _angle = 0;
            var _building = scr_world_create_building(_type, world_gui.building_objects[$ _type], _cx, _cy, _size, _angle);
            if (!instance_exists(_building)) return;
            // Ponte é só chão e a caixa de venda recebe o identificador pela posição (igual nas duas pontas)
            if (_type != "bridge" && _type != "sell_box") {
                _building.lab_depot_id = next_depot_id++;
                _building.lab_machine_host = true;
            }
            _stock.remove_item(_type, 1);
            return;
        }
        if (_command.kind != "harvest" || current_time < _actor.lab_next_hit) return;
        var _depot = scr_world_get_building_at(_command.x, _command.y);
        // Como no solo, a árvore viva protege a replantadora inteira: o golpe vai na árvore
        var _protected_tree = noone;
        if (instance_exists(_depot) && _depot.item_type == "replantadora") {
            var _planted = _depot.find_planted_tree();
            if (_planted != noone) {
                if (_planted.hp <= 0) return;
                _protected_tree = _planted;
            }
        }
        if (instance_exists(_depot) && variable_instance_exists(_depot,"lab_depot_id") && _protected_tree == noone) {
            if (point_distance(_actor.x, _actor.y, _depot.x, _depot.y) > _actor.range) return;
            // Construção com a interface aberta por alguém não pode ser quebrada
            var _watchers = all_actors();
            for (var _w = 0; _w < array_length(_watchers); _w++) {
                if (_watchers[_w].lab_inventory.industrial_target == _depot) return;
            }
            _actor.lab_next_hit = current_time + _actor.attack_cooldown * 1000 / game_get_speed(gamespeed_fps);
            _depot.hp -= _actor.dmg;
            _depot.alarm[0] = _depot.health_bar_duration;
            scr_world_demolish(_depot, _stock, spill_craft);
            return;
        }
        var _target = _protected_tree != noone ? _protected_tree : instance_position(_command.x, _command.y, obj_parent_breakable);
        if (!instance_exists(_target) || scr_lab_resource_name(_target.object_index) == "" ||
            _target.hp <= 0 || point_distance(_actor.x, _actor.y, _target.x, _target.y) > _actor.range) return;
        _actor.lab_next_hit = current_time + _actor.attack_cooldown * 1000 / game_get_speed(gamespeed_fps);
        // Macaco selvagem: gasta uma banana do recrutador e o macaco vai só para o inventário dele
        if (_target.object_index == obj_wild_monkey) {
            if (_stock.count_item("banana") < 1) return;
            _stock.remove_item("banana", 1);
            spill_craft("monkey", _target.x, _target.y, account_of(_actor));
            array_push(broken_nodes, {x: _target.x, y: _target.y});
            broken_total += 1;
            if (array_length(broken_nodes) > 64) array_delete(broken_nodes, 0, 1);
            instance_destroy(_target, false);
            return;
        }
        _target.hp -= _actor.dmg * obj_game.upgrade_factor("harvest", 0.1);
        _target.lab_breaker = account_of(_actor);
        _target.alarm[0] = _target.health_bar_duration;
        if (_target.hp <= 0 && _target.object_index != obj_jazida) {
            // O recurso toca a animação de destruição, solta os itens no fim dela e o convidado recebe o aviso
            array_push(broken_nodes, {x: _target.x, y: _target.y});
            broken_total += 1;
            if (array_length(broken_nodes) > 64) array_delete(broken_nodes, 0, 1);
        }
    };

    collect_world = function() {
        // Recursos que os macacos das cabanas derrubaram também viram aviso de quebra para os convidados
        for (var _i = 0; _i < array_length(global.lab_broken_extra); _i++) {
            array_push(broken_nodes, global.lab_broken_extra[_i]);
            broken_total += 1;
            if (array_length(broken_nodes) > 64) array_delete(broken_nodes, 0, 1);
        }
        global.lab_broken_extra = [];
        // Os drops emitidos pelas árvores e rochas usam o mesmo estoque compartilhado do excedente.
        for (var _i = instance_number(obj_parent_drop_item) - 1; _i >= 0; _i--) {
            var _item = instance_find(obj_parent_drop_item, _i);
            spill_craft(_item.item_type, _item.x, _item.y, _item.lab_owner);
            instance_destroy(_item, false);
        }
        for (var _i = array_length(craft_drops) - 1; _i >= 0; _i--) {
            var _drop = craft_drops[_i];
            var _target = noone;
            var _owner_actor = _drop.owner == "" ? noone : actor_of(_drop.owner);
            if (_drop.owner != "" && !instance_exists(_owner_actor)) _drop.owner = "";
            if (_drop.owner != "") {
                // Item de quem quebrou o recurso: afasta, depois volta atraído só para esse jogador
                if (_drop.phase == "away") {
                    _drop.x += lengthdir_x(_drop.spd, _drop.dir);
                    _drop.y += lengthdir_y(_drop.spd, _drop.dir);
                    _drop.spd *= 0.9;
                    _drop.timer += 1;
                    if (_drop.timer >= 40) {
                        _drop.phase = "towards";
                        _drop.spd = max(1, point_distance(_drop.x, _drop.y, _owner_actor.x, _owner_actor.y) / 80);
                    }
                } else if (_drop.phase == "towards") {
                    _drop.dir = point_direction(_drop.x, _drop.y, _owner_actor.x, _owner_actor.y);
                    _drop.spd *= 1.05;
                    _drop.x += lengthdir_x(_drop.spd, _drop.dir);
                    _drop.y += lengthdir_y(_drop.spd, _drop.dir);
                }
                var _reach = _drop.phase == "ground" ? 22 : 14;
                if (_drop.phase != "away" && point_distance(_owner_actor.x, _owner_actor.y, _drop.x, _drop.y) <= _reach) _target = _owner_actor;
            } else {
                // Item sem dono vai para o jogador mais próximo, se estiver ao alcance
                var _nearest = 22;
                var _candidates = all_actors();
                for (var _c = 0; _c < array_length(_candidates); _c++) {
                    var _dist = point_distance(_candidates[_c].x, _candidates[_c].y, _drop.x, _drop.y);
                    if (_dist <= _nearest) {
                        _nearest = _dist;
                        _target = _candidates[_c];
                    }
                }
            }
            if (instance_exists(_target)) {
                if (scr_add_to_inventory(_drop.type, _target.lab_inventory)) {
                    array_delete(craft_drops, _i, 1);
                } else if (_drop.owner != "") {
                    // Inventário cheio: o item fica no chão até haver espaço
                    _drop.phase = "ground";
                    _drop.spd = 0;
                }
            }
        }
    };

    apply_world_snapshot = function(_state) {
        if (!use_world || !is_struct(_state)) return;
        // Recursos novos gerados pelo anfitrião
        var _objects = scr_lab_resource_objects();
        var _spawned = [];
        var _recent = _state[$ "spawned"];
        for (var _i = 0; is_array(_recent) && _i < array_length(_recent); _i++) array_push(_spawned, _recent[_i]);
        var _slice = _state[$ "res_slice"];
        for (var _i = 0; is_array(_slice) && _i < array_length(_slice); _i++) array_push(_spawned, _slice[_i]);
        for (var _i = 0; _i < array_length(_spawned); _i++) {
            var _entry = _spawned[_i];
            var _object = _objects[$ _entry.type];
            if (_object == undefined) continue;
            var _exists = false;
            with (obj_parent_breakable) {
                if (x == _entry.x && y == _entry.y && object_index == _object && hp > 0) _exists = true;
            }
            if (_exists) continue;
            var _replica = instance_create_layer(_entry.x, _entry.y, "Instances", _object);
            _replica.natural_resource = true;
            _replica.lab_replica = true;
        }
        // Lista completa de posições: o convidado apaga, sem animação nem itens, os recursos que o anfitrião não tem mais
        var _res_keys = _state[$ "res_keys"];
        if (is_array(_res_keys)) {
            var _present = {};
            for (var _i = 0; _i < array_length(_res_keys); _i++) _present[$ string(_res_keys[_i])] = true;
            with (obj_parent_breakable) {
                if (scr_lab_resource_name(object_index) == "" || hp <= 0) continue;
                if (_present[$ string(floor(x) * 4096 + floor(y))] != true) instance_destroy(id, false);
            }
        }
        // Recursos destruídos desde o último estado: a réplica toca a mesma animação e some sem soltar itens
        var _total = _state[$ "broken_total"];
        if (_total == undefined) _total = array_length(_state.broken);
        var _news = min(_total - broken_seen, array_length(_state.broken));
        for (var _i = array_length(_state.broken) - _news; _i < array_length(_state.broken); _i++) {
            var _node = _state.broken[_i];
            with (obj_parent_breakable) {
                if (x == _node.x && y == _node.y && scr_lab_resource_name(object_index) != "" && hp > 0) {
                    lab_replica = true;
                    hp = 0;
                }
            }
        }
        broken_seen = max(broken_seen, _total);
        var _deposits = _state[$ "deposits"];
        if (is_array(_deposits)) {
            for (var _i = 0; _i < array_length(_deposits); _i++) {
                var _deposit = _deposits[_i];
                with (obj_jazida) {
                    if (x == _deposit.x && y == _deposit.y) {
                        reserve = _deposit.reserve;
                        if (hp != _deposit.hp) {
                            hp = _deposit.hp;
                            alarm[0] = health_bar_duration;
                        }
                    }
                }
            }
            // Jazida que o convidado ainda não tem: cria a réplica
            for (var _i = 0; _i < array_length(_deposits); _i++) {
                var _wanted = _deposits[_i];
                var _found = false;
                with (obj_jazida) {
                    if (x == _wanted.x && y == _wanted.y) _found = true;
                }
                if (!_found) {
                    var _fresh = instance_create_layer(_wanted.x, _wanted.y, "Instances", obj_jazida);
                    _fresh.natural_resource = false;
                    _fresh.reserve = _wanted.reserve;
                }
            }
            if (array_length(_deposits) < 16) {
                with (obj_jazida) {
                    var _listed = false;
                    for (var _j = 0; _j < array_length(_deposits); _j++) {
                        if (_deposits[_j].x == x && _deposits[_j].y == y) _listed = true;
                    }
                    if (!_listed) instance_destroy(id, false);
                }
            }
        }
        // Ilhas compradas pelo grupo
        var _lands = _state[$ "lands"];
        if (is_array(_lands) && instance_exists(obj_game)) {
            for (var _i = 0; _i < array_length(_lands); _i++) {
                var _sector = _lands[_i] < array_length(obj_game.land_sectors) ? obj_game.land_sectors[_lands[_i]] : undefined;
                if (_sector == undefined || _sector.owned) continue;
                obj_game.land_create(_sector.col, _sector.row);
                obj_game.land_purchases += 1;
                if (applied_count > 0) obj_game.show_notice("Ilha adquirida: " + scr_biome_name(_sector.biome));
            }
        }
        // Pontes construídas pelo grupo
        var _bridges = _state[$ "bridges"];
        if (is_array(_bridges) && instance_exists(obj_game)) {
            for (var _i = 0; _i < array_length(_bridges); _i++) {
                if (position_meeting(_bridges[_i].x, _bridges[_i].y, obj_chao_jangada)) continue;
                scr_world_create_building("bridge", obj_chao_jangada, _bridges[_i].x, _bridges[_i].y, {w: 2, h: 2}, 0);
            }
        }
        // Caixas de venda novas: o identificador sai da posição, como no anfitrião
        var _sell_places = _state[$ "sell_places"];
        for (var _i = 0; is_array(_sell_places) && _i < array_length(_sell_places); _i++) {
            var _place = _sell_places[_i];
            var _present = false;
            with (obj_sell_box) {
                if (x == _place.x && y == _place.y) _present = true;
            }
            if (_present) continue;
            var _box = scr_world_create_building("sell_box", obj_sell_box, _place.x, _place.y, {w: 2, h: 2}, 0);
            if (instance_exists(_box)) _box.lab_depot_id = 1000000 + floor(_box.x / 32) * 1000 + floor(_box.y / 32);
        }
        var _sell = _state[$ "sell"];
        if (is_array(_sell)) {
            with (obj_sell_box) {
                if (variable_instance_exists(id, "lab_depot_id") && !array_contains(_sell, lab_depot_id)) {
                    unregister_ports();
                    unregister_footprint();
                    instance_destroy(id, false);
                }
            }
        }
        // Relógio e caixa do grupo vêm do anfitrião
        var _clock = _state[$ "clock"];
        if (is_struct(_clock) && instance_exists(obj_game)) {
            // Cada dia concluído pelo grupo conta nos recordes online do convidado
            if (_clock.day > obj_game.day && applied_count > 0) {
                if (profile_record_stats(_clock.day, _clock.money, true)) profile_save();
                // Mesmo aviso do solo: o imposto do dia que acabou foi pago pelo grupo
                obj_game.show_notice("Imposto pago: " + string(obj_game.get_tax(obj_game.day)) + " moedas");
            }
            obj_game.day = _clock.day;
            obj_game.day_timer = _clock.timer;
            obj_game.money = _clock.money;
            clock_state = _clock.state;
            // Conquistas desbloqueadas pelo grupo valem para todos
            var _unlocked = _clock[$ "achievements"];
            var _new_achievement = false;
            for (var _a = 0; is_array(_unlocked) && _a < array_length(_unlocked); _a++) {
                if (profile_unlock(_unlocked[_a])) {
                    _new_achievement = true;
                    obj_game.queue_achievement_toast(_unlocked[_a]);
                }
            }
            if (_new_achievement) profile_save();
            // Fim de jogo decidido pelo anfitrião: o convidado vê a mesma tela de fim de jogo, sem congelar o mundo
            if (clock_state == "game_over" && !game_over_shown && !is_host) {
                game_over_shown = true;
                obj_game.failed_tax = _clock.tax;
                obj_game.days_survived = _clock.day - 1;
                instance_create_depth(0, 0, -100, obj_menu, { in_game: true, game_over: true });
            }
            // Níveis de melhoria e tecnologias do grupo
            var _levels = {};
            var _level_list = _clock[$ "levels"];
            for (var _i = 0; is_array(_level_list) && _i < array_length(_level_list); _i++) _levels[$ _level_list[_i].key] = _level_list[_i].level;
            obj_game.upgrade_levels = _levels;
            var _techs = {};
            var _tech_list = _clock[$ "techs"];
            for (var _i = 0; is_array(_tech_list) && _i < array_length(_tech_list); _i++) _techs[$ _tech_list[_i]] = true;
            obj_game.tech_unlocked = _techs;
            // Votação do dia: mostra as mesmas cartas do anfitrião
            var _options = _clock[$ "options"];
            if (clock_state == "upgrades" && is_array(_options) && array_length(_options) > 0) {
                var _indices = [];
                for (var _i = 0; _i < array_length(_options); _i++) {
                    for (var _j = 0; _j < array_length(obj_game.upgrade_pool); _j++) {
                        if (obj_game.upgrade_pool[_j].key == _options[_i]) {
                            array_push(_indices, _j);
                            break;
                        }
                    }
                }
                obj_game.pending_upgrades = _indices;
                if (obj_game.state == "playing") obj_game.open_upgrades();
                global.lab_vote_counts = _clock[$ "votes"] == undefined ? [] : _clock.votes;
                global.lab_vote_left = _clock[$ "vote_left"] == undefined ? 0 : _clock.vote_left;
            } else if (obj_game.state == "upgrades") {
                obj_game.pending_upgrades = [];
                obj_game.state = "playing";
                obj_game.upgrade_click_block = true;
                global.lab_my_vote = -1;
                global.lab_vote_counts = [];
                vote_input = -1;
            }
        }
        // Remove as construções que sumiram: a lista de chaves traz todas as existentes (sem ela, o próprio estado é a lista completa)
        var _depot_keys = _state[$ "depot_keys"];
        if (!is_array(_depot_keys)) {
            _depot_keys = [];
            for (var _j = 0; _j < array_length(_state.depots); _j++) array_push(_depot_keys, _state.depots[_j].key);
        }
        var _depot_alive = {};
        for (var _j = 0; _j < array_length(_depot_keys); _j++) _depot_alive[$ string(_depot_keys[_j])] = true;
        var _known_names = variable_struct_get_names(known_depots);
        for (var _j = 0; _j < array_length(_known_names); _j++) {
            if (_depot_alive[$ _known_names[_j]] == true) continue;
            var _old = known_depots[$ _known_names[_j]];
            variable_struct_remove(known_depots, _known_names[_j]);
            var _removed = scr_world_get_building_at(_old.x, _old.y);
            if (!instance_exists(_removed) || !variable_instance_exists(_removed,"lab_depot_id")) continue;
            _removed.unregister_ports();
            _removed.unregister_footprint();
            instance_destroy(_removed, false);
        }
        for (var _i = 0; _i < array_length(_state.depots); _i++) {
            var _depot = _state.depots[_i];
            var _replica = scr_world_get_building_at(_depot.x, _depot.y);
            if (!instance_exists(_replica)) {
                var _type = _depot[$ "type"];
                if (_type == undefined) _type = "deposito";
                _replica = scr_world_create_building(_type, world_gui.building_objects[$ _type],
                    _depot.x, _depot.y, world_gui.building_sizes[$ _type], _depot[$ "angle"] == undefined ? 0 : _depot.angle);
                _replica.lab_depot_id = _depot.key;
            }
            _replica.input_slots = decode_slots(_depot.slots, array_length(_replica.input_slots));
            if (_replica.item_type != "deposito") {
                _replica.output_slots = decode_slots(_depot.output, array_length(_replica.output_slots));
                _replica.fuel_slot = array_length(_depot.fuel) == 0 ? undefined : _depot.fuel[0];
                _replica.fuel_timer = _depot.fuel_timer;
                _replica.fuel_duration = _depot.fuel_duration;
                _replica.active_recipe = _depot.recipe;
                _replica.machine_timer = _depot.timer;
                _replica.production_time = _depot.duration;
                if (_depot[$ "mode"] != undefined) _replica.recipe_mode = _depot.mode;
                // O extrator do convidado usa a duração enviada e reencontra a jazida sob ele
                if (_replica.is_extractor) {
                    _replica.extraction_time = max(1, _depot.duration);
                    _replica.deposit_checked = false;
                    _replica.find_deposit();
                }
            }
            known_depots[$ string(_depot.key)] = {x: _depot.x, y: _depot.y};
            if (is_array(_depot[$ "modules"])) _replica.installed_modules = _depot.modules;
            if (_depot[$ "produced"] != undefined) _replica.produced_total = _depot.produced;
            if (is_array(_depot[$ "roles"])) _replica.worker_roles = _depot.roles;
            _replica.export_enabled = _depot.enabled;
            _replica.export_filter = _depot.filter;
            _replica.export_reserve = _depot.reserve;
            if (instance_exists(_replica) && _replica.hp != _depot.hp) {
                _replica.hp = _depot.hp;
                _replica.alarm[0] = _replica.health_bar_duration;
            }
        }
        // Esteiras: remove as que sumiram, cria as novas e copia direção, carga e vida
        var _belts = _state[$ "belts"];
        if (!is_array(_belts)) _belts = [];
        var _belt_keys = _state[$ "belt_keys"];
        if (!is_array(_belt_keys)) {
            _belt_keys = [];
            for (var _j = 0; _j < array_length(_belts); _j++) array_push(_belt_keys, _belts[_j].key);
        }
        var _belt_alive = {};
        for (var _j = 0; _j < array_length(_belt_keys); _j++) _belt_alive[$ string(_belt_keys[_j])] = true;
        var _belt_names = variable_struct_get_names(known_belts);
        for (var _j = 0; _j < array_length(_belt_names); _j++) {
            if (_belt_alive[$ _belt_names[_j]] == true) continue;
            var _old_belt = known_belts[$ _belt_names[_j]];
            variable_struct_remove(known_belts, _belt_names[_j]);
            var _gone = scr_world_get_building_at(_old_belt.x, _old_belt.y);
            if (!instance_exists(_gone) || !variable_instance_exists(_gone,"lab_depot_id")) continue;
            _gone.unregister_ports();
            _gone.unregister_footprint();
            instance_destroy(_gone, false);
        }
        for (var _i = 0; _i < array_length(_belts); _i++) {
            var _belt = _belts[_i];
            var _belt_replica = scr_world_get_building_at(_belt.x, _belt.y);
            if (!instance_exists(_belt_replica)) {
                _belt_replica = scr_world_create_building(_belt.type, world_gui.building_objects[$ _belt.type],
                    _belt.x, _belt.y, world_gui.building_sizes[$ _belt.type], _belt.a);
                _belt_replica.lab_depot_id = _belt.key;
            }
            known_belts[$ string(_belt.key)] = {x: _belt.x, y: _belt.y};
            if (_belt[$ "filter"] != undefined) {
                _belt_replica.filter_type = _belt.filter;
                _belt_replica.demand_priority = _belt.demand;
            }
            _belt_replica.belt_item = _belt.item;
            _belt_replica.belt_progress = _belt.p / 100;
            if (_belt_replica.hp != _belt.hp) {
                _belt_replica.hp = _belt.hp;
                _belt_replica.alarm[0] = _belt_replica.health_bar_duration;
            }
        }
        for (var _i = 0; _i < array_length(_state.nodes); _i++) {
            var _node = _state.nodes[_i];
            with (obj_parent_breakable) {
                if (x == _node.x && y == _node.y && hp != _node.hp) {
                    hp = _node.hp;
                    alarm[0] = health_bar_duration;
                }
            }
        }
        applied_count += 1;
    };

    decode_slots = function(_entries, _count) {
        var _slots = array_create(_count, undefined);
        for (var _i = 0; _i < array_length(_entries); _i++) {
            var _item = _entries[_i];
            _slots[_item.slot] = {type:_item.type,qty:_item.qty};
        }
        return _slots;
    };

    apply_bag_snapshot = function(_bag) {
        if (!is_struct(_bag)) return;
        world_gui.inventory = decode_slots(_bag.slots, 80);
        world_gui.held = array_length(_bag.hand) == 0 ? undefined : _bag.hand[0];
        world_gui.hotbar = _bag.bar;
        world_gui.hotbar_selected = _bag.selected;
        world_gui.craft_queue = _bag.jobs;
        world_gui.craft_queue_qty = array_length(_bag.jobs) == 0 ? 0 : _bag.jobs[0].qty;
        // O estado traz as construções em uso pelos outros jogadores: o convidado não as abre e fecha a dele se coincidir
        var _taken = _bag[$ "taken"];
        other_busy = _taken == undefined ? [] : _taken;
        if (world_gui.show_inventory && instance_exists(world_gui.industrial_target) &&
            array_contains(other_busy, world_gui.industrial_target.lab_depot_id)) {
            set_bag_view(false, noone);
            busy_notice = current_time + 2500;
            return;
        }
        if (!instance_exists(world_gui.industrial_target) && _bag.target != 0 && world_gui.show_inventory) {
            world_gui.industrial_target = depot_by_id(_bag.target);
        }
    };

    // Construções abertas pelos outros jogadores (no máximo 3), para o jogador não tentar abri-las
    bag_taken = function(_actor) {
        var _taken = [];
        var _list = all_actors();
        for (var _i = 0; _i < array_length(_list); _i++) {
            var _other = _list[_i];
            if (_other != _actor && _other.lab_bag_open && instance_exists(_other.lab_inventory.industrial_target) &&
                array_length(_taken) < 3) {
                array_push(_taken, _other.lab_inventory.industrial_target.lab_depot_id);
            }
        }
        return _taken;
    };

    bag_snapshot = function(_actor) {
        var _stock = _actor.lab_inventory;
        var _jobs = [];
        if (array_length(_stock.craft_queue) > 0) {
            var _job = _stock.craft_queue[0];
            array_push(_jobs, {type:_job.type,qty:_job.qty,duration:_job.duration,remaining:_job.remaining});
        }
        // O estado em cache precisa conservar as quantidades do momento da captura.
        var _hand = [];
        if (_stock.held != undefined) array_push(_hand, {type:_stock.held.type, qty:_stock.held.qty});
        var _bar = array_create(array_length(_stock.hotbar));
        array_copy(_bar, 0, _stock.hotbar, 0, array_length(_bar));
        return {
            slots:scr_inventory_occupied_slots(_stock.inventory), hand:_hand,
            bar:_bar, selected:_stock.hotbar_selected, jobs:_jobs,
            target:instance_exists(_stock.industrial_target) ? _stock.industrial_target.lab_depot_id : 0,
            taken:bag_taken(_actor)
        };
    };

    queue_bag = function(_command) {
        if (array_length(bag_commands) < 64) array_push(bag_commands, _command);
    };

    set_bag_view = function(_open, _target) {
        world_gui.show_inventory = _open;
        if (!is_host) world_gui.industrial_target = _target;
        world_gui.stop_placing();
        placing_building = "";
        bag_drag_slot = -1;
        bag_right_drag = false;
        bag_drag_type = "";
        place_after_return = "";
        place_after_drag = false;
        place_after_hotbar = -1;
        world_gui.last_click_slot = -1;
        world_gui.sell_open = _open && instance_exists(_target) && _target.item_type == "sell_box";
        if (_open) queue_bag({op:"open",depot:instance_exists(_target) ? _target.lab_depot_id : 0});
        else queue_bag({op:"close"});
    };

    hotbar_input = function(_index) {
        var _gui = world_gui;
        queue_bag({op:"select",slot:_index});
        if (_gui.held != undefined) return;
        var _type = _gui.hotbar[_index];
        placing_building = "";
        _gui.module_tool_equipped = false;
        if (_type == "upgrade_wrench" && _gui.count_item(_type) > 0 && scr_craft_available(_type)) {
            if (_gui.show_inventory) set_bag_view(false, noone);
            _gui.module_tool_equipped = true;
        } else if (scr_lab_placeable(_type) && _gui.count_item(_type) > 0) {
            if (_gui.show_inventory) set_bag_view(false, noone);
            placing_building = _type;
            _gui.placing_angle = 0;
            _gui.placing_wait_release = mouse_check_button(mb_left);
        }
    };

    bind_dragged_building = function(_index, _type) {
        for (var _i = 0; _i < array_length(world_gui.inventory); _i++) {
            var _item = world_gui.inventory[_i];
            if (_item != undefined && _item.type == _type) {
                queue_bag({op:"bind",slot:_index,source:_i});
                return;
            }
        }
    };

    request_held_placement = function(_type, _dragging = false) {
        queue_bag({op:"build_hand"});
        place_after_return = _type;
        place_after_until = current_time + 2500;
        place_after_drag = _dragging;
        place_after_hotbar = -1;
        bag_drag_slot = -1;
        world_gui.last_click_slot = -1;
    };

    bag_ui_step = function(_actor) {
        var _gui = world_gui;
        _gui.update_layout();
        var _mx = device_mouse_x_to_gui(0);
        var _my = device_mouse_y_to_gui(0);
        var _left = mouse_check_button_pressed(mb_left);
        var _right = mouse_check_button_pressed(mb_right);
        var _target = _gui.industrial_target;
        if ((_target != noone && !depot_accessible(_actor, _target)) ||
            keyboard_check_pressed(global.settings.controls.inventory)) {
            set_bag_view(!_gui.show_inventory, noone);
            return true;
        }
        if (_gui.land_mode || _gui.module_target != noone) return true;

        var _slot = _gui.get_slot_at(_mx, _my);
        var _hot = _gui.hotbar_hit(_mx, _my);
        var _left_down = mouse_check_button(mb_left);
        if (place_after_return != "") {
            if (place_after_drag && !_left_down) {
                place_after_drag = false;
                place_after_hotbar = _hot;
            }
            return true;
        }
        if (_gui.placing_from_drag && !_left_down) {
            _gui.placing_from_drag = false;
            if (_hot >= 0) {
                bind_dragged_building(_hot, placing_building);
                placing_building = "";
                return true;
            }
        }

        var _wheel = mouse_wheel_down() - mouse_wheel_up();
        if (_wheel != 0) {
            var _selection = (_gui.hotbar_selected + _wheel + 10) mod 10;
            if (_gui.show_inventory) queue_bag({op:"select",slot:_selection});
            else hotbar_input(_selection);
        }
        for (var _h = 0; _h < 10; _h++) {
            if (keyboard_check_pressed(ord(string((_h + 1) mod 10)))) {
                if (_gui.show_inventory && _slot >= 0 && _slot < array_length(_gui.inventory) && _gui.read_slot(_slot) != undefined) {
                    queue_bag({op:"bind",slot:_h,source:_slot});
                } else hotbar_input(_h);
                break;
            }
        }
        var _release = bag_drag_slot >= 0 && !_left_down;
        if (_hot >= 0) {
            if (_release || (_right && _gui.held != undefined)) {
                queue_bag({op:"bind",slot:_hot,source:-1});
                bag_drag_slot = -1;
                bag_right_drag = false;
                _gui.last_click_slot = -1;
                return true;
            }
            if (_right) {
                if (_gui.placing_from_hand) {
                    bind_dragged_building(_hot, placing_building);
                    placing_building = "";
                    return true;
                }
                queue_bag({op:"clear",slot:_hot});
                if (_gui.hotbar_selected == _hot) {
                    placing_building = "";
                    _gui.module_tool_equipped = false;
                }
                return true;
            }
            if (_left) {
                hotbar_input(_hot);
                return true;
            }
        }
        if (_right && !_gui.show_inventory && !_gui.module_tool_equipped && _gui.hud_hit(_mx, _my) < 0) {
            if (placing_building != "") {
                placing_building = "";
                return true;
            }
            var _clicked = scr_world_get_building_at(mouse_x, mouse_y);
            if (depot_accessible(_actor, _clicked) && variable_instance_exists(_clicked,"lab_depot_id") && !_clicked.is_belt) {
                // Se o outro jogador já usa esta construção, nem abre a interface
                var _taken = is_host ? depot_in_use_by_other(_actor, _clicked) : array_contains(other_busy, _clicked.lab_depot_id);
                if (_taken) {
                    busy_notice = current_time + 2500;
                    return true;
                }
                set_bag_view(true, _clicked);
                return true;
            }
        }
        if (!_gui.show_inventory) return _hot >= 0;
        var _depot_id = instance_exists(_target) ? _target.lab_depot_id : 0;
        var _shift = keyboard_check(vk_shift);
        // Espaço de venda da caixa: soltar a pilha vende tudo; clicar com a direita vende uma unidade
        if (_gui.sell_open && _gui.is_over_sell_slot(_mx, _my)) {
            if (_release || (_left && _gui.held != undefined)) {
                queue_bag({op:"sell",depot:_depot_id,amount:0});
                bag_drag_slot = -1;
                return true;
            }
            if (_right && _gui.held != undefined) {
                queue_bag({op:"sell",depot:_depot_id,amount:1});
                return true;
            }
        }
        if (_left && _slot < 0 && _depot_id > 0 && _target.item_type == "deposito" && _mx >= _gui.craft_x && _mx < _gui.craft_x + 160) {
            var _dy = _my - _gui.craft_y;
            if (_dy >= 104 && _dy <= 184) {
                if (_dy <= 128) queue_bag({op:"export",depot:_depot_id});
                else if (_dy >= 132 && _dy <= 156) queue_bag({op:"filter",depot:_depot_id});
                else if (_dy >= 160) queue_bag({op:"reserve",depot:_depot_id});
                return true;
            }
        }
        var _carried = _gui.held != undefined ? _gui.held.type : (bag_drag_slot >= 0 ? bag_drag_type : "");
        if (_slot < 0 && _hot < 0 && scr_lab_placeable(_carried) && !_gui.is_over_inventory_ui(_mx, _my)) {
            request_held_placement(_carried, _left_down);
            return true;
        }
        if (_release) {
            if (_slot < 0) queue_bag({op:"return"});
            else if (_slot != bag_drag_slot) queue_bag({op:"place",slot:_slot,depot:_depot_id});
            bag_drag_slot = -1;
        }
        if (_slot >= 0 && (_left || _right)) {
            var _item = _gui.read_slot(_slot);
            var _double = _gui.last_click_slot == _slot && current_time - _gui.last_click_time < _gui.double_click_ms;
            if (_left && !_shift && _double && _slot < array_length(_gui.inventory) && scr_lab_placeable(bag_drag_type)) {
                request_held_placement(bag_drag_type);
                return true;
            }
            _gui.last_click_slot = _right ? -1 : _slot;
            _gui.last_click_time = current_time;
            if (_left && !_shift && _gui.held == undefined && _item != undefined) {
                bag_drag_slot = _slot;
                bag_drag_type = _item.type;
            } else bag_drag_type = "";
            if (_right && _gui.held != undefined) {
                bag_right_drag = true;
                bag_right_slots = [_slot];
            }
            queue_bag({op:_right ? "right" : (_double ? "gather" : "left"),
                slot:_slot,depot:_depot_id,shift:_shift != 0});
            return true;
        }
        if (!mouse_check_button(mb_right)) bag_right_drag = false;
        else if (bag_right_drag && _slot >= 0 && !array_contains(bag_right_slots, _slot)) {
            array_push(bag_right_slots, _slot);
            queue_bag({op:"one",slot:_slot,depot:_depot_id});
        }
        if (_right && array_length(_gui.craft_queue) > 0) {
            var _qy = min(_gui.panel_y + _gui.panel_h + 8, _gui.hotbar_y - 76) + 20;
            if (point_in_rectangle(_mx,_my,_gui.panel_x,_qy,_gui.panel_x+31,_qy+31)) {
                queue_bag({op:"cancel"});
                return true;
            }
        }
        if (!instance_exists(_target)) {
            _gui.craft_buttons = _gui.build_craft_buttons();
            _gui.craft_hover = -1;
            for (var _i = 0; _i < array_length(_gui.craft_buttons); _i++) {
                var _button = _gui.craft_buttons[_i];
                if (!point_in_rectangle(_mx,_my,_button.x,_button.y,_button.x+_button.w-1,_button.y+_button.h-1)) continue;
                _gui.craft_hover = _i;
                if (_button.recipe == undefined && _left) {
                    _gui.craft_tab = string_delete(_button.id, 1, 4);
                    _gui.craft_scroll = 0;
                    _gui.craft_hover = -1;
                } else if (_button.recipe != undefined && (_left || _right)) {
                    queue_bag({op:"craft",recipe:_button.recipe.result,amount:_right ? 5 : (_shift ? 999 : 1)});
                }
                break;
            }
        }
        return true;
    };

    // Anfitrião: conta os votos dos jogadores e aplica o upgrade vencedor (empate sorteia, 30 s de limite)
    vote_step = function() {
        if (!use_world || !instance_exists(obj_game)) return;
        var _voting = obj_game.state == "upgrades" && array_length(obj_game.pending_upgrades) > 0;
        if (!_voting) {
            vote_active = false;
            vote_host = -1;
            for (var _p = 0; _p < array_length(peers); _p++) peers[_p].vote = -1;
            global.lab_vote_choice = -1;
            global.lab_my_vote = -1;
            global.lab_vote_counts = [];
            return;
        }
        if (!vote_active) {
            vote_active = true;
            vote_host = -1;
            for (var _p = 0; _p < array_length(peers); _p++) peers[_p].vote = -1;
            vote_deadline = current_time + 30000;
            global.lab_vote_choice = -1;
        }
        if (global.lab_vote_choice >= 0) {
            vote_host = global.lab_vote_choice;
            global.lab_vote_choice = -1;
        }
        var _count = array_length(obj_game.pending_upgrades);
        var _counts = array_create(_count, 0);
        if (vote_host >= 0 && vote_host < _count) _counts[vote_host] += 1;
        var _everyone = vote_host >= 0;
        for (var _p = 0; _p < array_length(peers); _p++) {
            var _peer_vote = peers[_p].vote;
            if (_peer_vote >= 0 && _peer_vote < _count) _counts[_peer_vote] += 1;
            if (_peer_vote < 0) _everyone = false;
        }
        global.lab_my_vote = vote_host;
        global.lab_vote_counts = _counts;
        global.lab_vote_left = max(0, ceil((vote_deadline - current_time) / 1000));
        if (!_everyone && current_time < vote_deadline) return;
        var _best = 0;
        for (var _i = 0; _i < _count; _i++) _best = max(_best, _counts[_i]);
        var _ties = [];
        for (var _i = 0; _i < _count; _i++) {
            if (_counts[_i] == _best) array_push(_ties, _i);
        }
        // Em empate, vale o voto do anfitrião; se ele não estiver entre os empatados, sorteia
        var _winner = array_contains(_ties, vote_host) ? vote_host : _ties[irandom(array_length(_ties) - 1)];
        obj_game.choose_upgrade(_winner);
        // Se a opção vencedora não puder ser aplicada, tenta as demais
        for (var _i = 0; _i < _count && obj_game.state == "upgrades"; _i++) obj_game.choose_upgrade(_i);
        vote_active = false;
        vote_host = -1;
        for (var _p = 0; _p < array_length(peers); _p++) peers[_p].vote = -1;
    };

    // Convidado: o clique na carta vira o voto enviado ao anfitrião
    vote_guest_step = function() {
        if (global.lab_vote_choice >= 0) {
            vote_input = global.lab_vote_choice;
            global.lab_my_vote = vote_input;
            global.lab_vote_choice = -1;
        }
    };

    // Dados do relógio e dos upgrades que o anfitrião envia
    clock_snapshot = function() {
        var _game = obj_game;
        var _clock = {day: _game.day, timer: floor(_game.day_timer), money: floor(_game.money),
            state: _game.state, tax: _game.get_tax(_game.day)};
        var _options = [];
        if (_game.state == "upgrades") {
            for (var _i = 0; _i < array_length(_game.pending_upgrades); _i++) {
                array_push(_options, _game.upgrade_pool[_game.pending_upgrades[_i]].key);
            }
            _clock.options = _options;
            _clock.votes = global.lab_vote_counts;
            _clock.vote_left = global.lab_vote_left;
        }
        var _levels = [];
        var _level_keys = variable_struct_get_names(_game.upgrade_levels);
        for (var _i = 0; _i < min(96, array_length(_level_keys)); _i++) {
            array_push(_levels, {key: _level_keys[_i], level: _game.upgrade_levels[$ _level_keys[_i]]});
        }
        _clock.levels = _levels;
        // Conquistas do perfil do anfitrião nesta sessão (as mais recentes), repassadas aos convidados
        var _earned = [];
        var _catalog = profile_catalog();
        for (var _c = array_length(_catalog) - 1; _c >= 0 && array_length(_earned) < 12; _c--) {
            if (array_contains(global.lab_session_unlocks, _catalog[_c].key)) array_push(_earned, _catalog[_c].key);
        }
        _clock.achievements = _earned;
        var _techs = [];
        var _tech_keys = variable_struct_get_names(_game.tech_unlocked);
        for (var _i = 0; _i < min(64, array_length(_tech_keys)); _i++) {
            if (_game.tech_unlocked[$ _tech_keys[_i]] == true) array_push(_techs, _tech_keys[_i]);
        }
        _clock.techs = _techs;
        return _clock;
    };

    world_snapshot = function() {
        var _nodes = [];
        with (obj_parent_breakable) {
            // Só os recursos machucados vão no estado; os demais seguem com a vida cheia nas duas pontas.
            if (scr_lab_resource_name(object_index) != "" && object_index != obj_jazida && hp > 0 && hp < hp_max) {
                array_push(_nodes, {x: x, y: y, hp: hp});
            }
        }
        // Construções: o estado leva 16 por vez em rodízio, mais as que algum jogador está usando; a lista de chaves diz quais existem
        var _machine_ids = [];
        with (obj_parent_construcao) {
            if (variable_instance_exists(id,"lab_depot_id") && item_type != "sell_box" && !is_belt && hp > 0) array_push(_machine_ids, id);
        }
        var _depot_keys = [];
        var _chosen = {};
        var _machine_count = array_length(_machine_ids);
        for (var _i = 0; _i < min(1024, _machine_count); _i++) array_push(_depot_keys, _machine_ids[_i].lab_depot_id);
        var _users = all_actors();
        for (var _i = 0; _i < array_length(_users); _i++) {
            var _in_use = _users[_i].lab_inventory.industrial_target;
            if (instance_exists(_in_use) && variable_instance_exists(_in_use,"lab_depot_id") && !_in_use.is_belt && _in_use.hp > 0) {
                _chosen[$ string(_in_use.lab_depot_id)] = _in_use.id;
            }
        }
        if (depot_cursor >= _machine_count) depot_cursor = 0;
        for (var _i = 0; _i < min(16, _machine_count); _i++) {
            var _pick = _machine_ids[(depot_cursor + _i) mod _machine_count];
            _chosen[$ string(_pick.lab_depot_id)] = _pick.id;
        }
        depot_cursor = _machine_count == 0 ? 0 : (depot_cursor + 16) mod _machine_count;
        var _chosen_keys = variable_struct_get_names(_chosen);
        var _depots = [];
        for (var _c = 0; _c < min(64, array_length(_chosen_keys)); _c++) with (_chosen[$ _chosen_keys[_c]]) {
            var _entry = {x:x,y:y,hp:hp,key:lab_depot_id,slots:scr_inventory_occupied_slots(input_slots),
                enabled:export_enabled,filter:export_filter,reserve:export_reserve};
            _entry.angle = port_angle;
            _entry.modules = [clamp(installed_modules[0],0,4), clamp(installed_modules[1],0,4), clamp(installed_modules[2],0,4)];
            if (item_type != "deposito") {
                _entry.type = item_type;
                _entry.output = scr_inventory_occupied_slots(output_slots);
                _entry.fuel = fuel_slot == undefined ? [] : [fuel_slot];
                _entry.fuel_timer = fuel_timer;
                _entry.fuel_duration = fuel_duration;
                _entry.recipe = active_recipe;
                _entry.timer = machine_timer;
                _entry.duration = is_extractor ? extraction_time : production_time;
                _entry.mode = clamp(recipe_mode, 0, 9);
                _entry.produced = clamp(produced_total, 0, 1000000000);
                if (item_type == "cabana_extracao") {
                    _entry.roles = [clamp(worker_roles[0],0,2), clamp(worker_roles[1],0,2), clamp(worker_roles[2],0,2), clamp(worker_roles[3],0,2), clamp(worker_roles[4],0,2)];
                }
            }
            array_push(_depots, _entry);
        }
        // Esteiras: 96 por vez em rodízio (direção, carga e progresso); a lista de chaves diz quais existem
        var _belt_ids = [];
        with (obj_parent_construcao) {
            if (is_belt && variable_instance_exists(id,"lab_depot_id") && hp > 0) array_push(_belt_ids, id);
        }
        var _belt_keys = [];
        var _belt_count = array_length(_belt_ids);
        for (var _i = 0; _i < min(2048, _belt_count); _i++) array_push(_belt_keys, _belt_ids[_i].lab_depot_id);
        if (belt_cursor >= _belt_count) belt_cursor = 0;
        var _belts = [];
        for (var _i = 0; _i < min(96, _belt_count); _i++) with (_belt_ids[(belt_cursor + _i) mod _belt_count]) {
            var _belt_entry = {x:x, y:y, hp:hp, key:lab_depot_id, type:item_type, a:port_angle,
                item:belt_item, p:clamp(round(belt_progress * 100), 0, 100)};
            if (item_type == "divisor") {
                _belt_entry.filter = filter_type;
                _belt_entry.demand = demand_priority;
            }
            array_push(_belts, _belt_entry);
        }
        belt_cursor = _belt_count == 0 ? 0 : (belt_cursor + 96) mod _belt_count;
        // Recursos gerados depois do início do mundo e ainda de pé
        var _spawned = [];
        with (obj_parent_breakable) {
            if (variable_instance_exists(id, "lab_spawned") && hp > 0 && scr_lab_resource_name(object_index) != "" && array_length(_spawned) < 128) {
                array_push(_spawned, {x: x, y: y, type: scr_lab_resource_name(object_index)});
            }
        }
        // Todos os recursos: 48 por vez em rodízio (cria o que falta no convidado) e, a cada segundo, a lista de posições existentes
        var _res_ids = [];
        with (obj_parent_breakable) {
            if (scr_lab_resource_name(object_index) != "" && hp > 0) array_push(_res_ids, id);
        }
        var _res_count = array_length(_res_ids);
        if (res_cursor >= _res_count) res_cursor = 0;
        var _res_slice = [];
        for (var _i = 0; _i < min(48, _res_count); _i++) {
            var _res = _res_ids[(res_cursor + _i) mod _res_count];
            array_push(_res_slice, {x: _res.x, y: _res.y, type: scr_lab_resource_name(_res.object_index)});
        }
        res_cursor = _res_count == 0 ? 0 : (res_cursor + 48) mod _res_count;
        res_tick += 1;
        var _res_keys = undefined;
        if (res_tick >= 15) {
            res_tick = 0;
            _res_keys = [];
            for (var _i = 0; _i < min(4096, _res_count); _i++) array_push(_res_keys, floor(_res_ids[_i].x) * 4096 + floor(_res_ids[_i].y));
        }
        // Jazidas: vida e reserva restantes (a jazida esgotada some da lista e do convidado)
        var _deposits = [];
        with (obj_jazida) {
            if (reserve > 0 && array_length(_deposits) < 16) array_push(_deposits, {x: x, y: y, hp: max(0, floor(hp)), reserve: reserve});
        }
        // Caixas de venda ainda de pé: o convidado remove a réplica das que sumiram
        var _sell = [];
        with (obj_sell_box) {
            if (variable_instance_exists(id, "lab_depot_id") && hp > 0 && array_length(_sell) < 16) array_push(_sell, lab_depot_id);
        }
        // Ilhas e pontes só crescem: a lista completa sai quando muda e de tempos em tempos
        snapshot_count += 1;
        var _lands = [];
        if (instance_exists(obj_game)) {
            for (var _l = 0; _l < array_length(obj_game.land_sectors); _l++) {
                if (obj_game.land_sectors[_l].owned) array_push(_lands, _l);
            }
        }
        var _bridges = [];
        with (obj_chao_jangada) {
            if (array_length(_bridges) < 256) array_push(_bridges, {x: x, y: y});
        }
        var _sell_places = [];
        with (obj_sell_box) {
            if (hp > 0 && array_length(_sell_places) < 16) array_push(_sell_places, {x: x, y: y});
        }
        var _state = {res_slice: _res_slice, broken: broken_nodes, broken_total: broken_total, depots: _depots, depot_keys: _depot_keys, belts: _belts, belt_keys: _belt_keys, nodes: _nodes, spawned: _spawned, sell: _sell, deposits: _deposits};
        if (_res_keys != undefined) _state.res_keys = _res_keys;
        _state.sell_places = _sell_places;
        if (array_length(_lands) != sent_lands || snapshot_count mod 60 == 0) {
            _state.lands = _lands;
            sent_lands = array_length(_lands);
        }
        if (array_length(_bridges) != sent_bridges || snapshot_count mod 60 == 0) {
            _state.bridges = _bridges;
            sent_bridges = array_length(_bridges);
        }
        if (instance_exists(obj_game)) _state.clock = clock_snapshot();
        // Cada convidado recebe a própria mochila, indexada pela conta
        if (array_length(peers) > 0) {
            _state.bags = {};
            for (var _p = 0; _p < array_length(peers); _p++) {
                if (instance_exists(peers[_p].actor)) _state.bags[$ peers[_p].account] = bag_snapshot(peers[_p].actor);
            }
        }
        return _state;
    };

    player_state = function(_account, _actor) {
        var _stock = _actor.lab_inventory;
        var _state = {id: _account, x: _actor.x, y: _actor.y, craft: {
            log: _stock.count_item("log"), stone: _stock.count_item("stone"),
            plank: _stock.count_item("plank"), queued: _stock.craft_queue_qty
        }};
        if (use_world) _state.craft.depots = _stock.count_item("deposito");
        return _state;
    };

    apply_poll = function(_reply) {
        if (lobby) {
            // Na sala de espera só a lista de jogadores muda; os avatares nascem quando o mundo abrir
            if (is_host) {
                var _gone = variable_struct_get_names(lobby_ready);
                for (var _g = 0; _g < array_length(_gone); _g++) {
                    if (!array_contains(_reply.connected, _gone[_g])) variable_struct_remove(lobby_ready, _gone[_g]);
                }
            }
            lobby_build(_reply);
        }
        if (is_host && !lobby) {
            // Convidados conectados agora (todos menos o anfitrião, até o limite da sala)
            var _present = [];
            for (var _i = 0; _i < array_length(_reply.connected); _i++) {
                if (_reply.connected[_i] != account && array_length(_present) < players_count - 1) array_push(_present, _reply.connected[_i]);
            }
            var _changed = false;
            // Remove quem saiu: fecha a interface, apaga o avatar e libera o inventário de quem deixou a sala
            for (var _i = array_length(peers) - 1; _i >= 0; _i--) {
                if (array_contains(_present, peers[_i].account)) continue;
                if (use_world && instance_exists(peers[_i].actor)) close_bag(peers[_i].actor);
                if (instance_exists(peers[_i].actor)) instance_destroy(peers[_i].actor);
                array_delete(peers, _i, 1);
                _changed = true;
            }
            if (_changed) {
                var _members = _reply.room.members;
                var _owners = variable_struct_get_names(player_inventory);
                for (var _j = 0; _j < array_length(_owners); _j++) {
                    var _owner = _owners[_j];
                    var _in_room = false;
                    for (var _k = 0; _k < array_length(_members); _k++) {
                        if (_members[_k].id == _owner) {
                            _in_room = true;
                            break;
                        }
                    }
                    if (!_in_room) {
                        if (use_world) instance_destroy(player_inventory[$ _owner], false);
                        variable_struct_remove(player_inventory, _owner);
                    }
                }
            }
            // Novos convidados entram ao lado do anfitrião e recebem o HELLO
            for (var _i = 0; _i < array_length(_present); _i++) {
                if (peer_index(_present[_i]) >= 0) continue;
                var _new_actor = spawn_guest();
                var _had_stock = variable_struct_exists(player_inventory, _present[_i]);
                bind_inventory(_new_actor, _present[_i]);
                // Em mundo salvo, quem chega recebe o inventário guardado do próximo lugar
                if (!_had_stock) {
                    if (use_world && joined_count < array_length(loaded_players)) save_apply_inventory(loaded_players[joined_count], _new_actor.lab_inventory);
                    joined_count += 1;
                }
                array_push(peers, {account: _present[_i], actor: _new_actor, hello: true, last_input: 0, vote: -1});
            }
        }
        for (var _i = 0; _i < array_length(_reply.events); _i++) {
            var _event = _reply.events[_i];
            if (_event.delivery != ack + 1 || _event.room != room_code || _event.v != 1 || _event.epoch != 1) {
                throw "Envelope inválido";
            }
            // O mundo ainda não abriu: os estados que chegam antes disso são descartados (os próximos trazem tudo de novo)
            if (!is_host && _event.type == "STATE" && (lobby || room != Room1)) {
                ack = _event.delivery;
                continue;
            }
            if (_event.type == "LOBBY") {
                var _lobby_payload = _event.payload;
                if (is_host && lobby && peer_index_in_lobby(_event.from) >= 0) {
                    lobby_ready[$ _event.from] = _lobby_payload[$ "ready"] == true;
                }
                if (!is_host && lobby && _event.from == host_account && is_array(_lobby_payload[$ "ready"])) {
                    lobby_rules = {seed: _lobby_payload.seed, scenario: _lobby_payload.scenario, economy: _lobby_payload.economy, mods: _lobby_payload.mods};
                    lobby_ready = {};
                    for (var _k = 0; _k < array_length(_lobby_payload.ready); _k++) lobby_ready[$ _lobby_payload.ready[_k]] = true;
                    if (_lobby_payload.phase == "start") lobby_enter = true;
                }
                ack = _event.delivery;
                continue;
            }
            var _from_peer = is_host && _event.type == "INPUT" ? peer_index(_event.from) : -1;
            if (_from_peer >= 0 && instance_exists(peers[_from_peer].actor)) {
                var _peer_actor = peers[_from_peer].actor;
                _peer_actor.native_set_input(_event.payload.x, _event.payload.y);
                apply_craft(_peer_actor, _event.payload[$ "craft"]);
                apply_bag(_peer_actor, _event.payload[$ "bag"]);
                var _guest_vote = _event.payload[$ "vote"];
                if (_guest_vote != undefined && vote_active) peers[_from_peer].vote = _guest_vote;
                apply_world(_peer_actor, _event.payload[$ "world"]);
                peers[_from_peer].last_input = current_time;
            }
            if (!is_host && _event.type == "HELLO" && _event.from == host_account) {
                if (_event.payload.player_id != account || _event.payload.n < 2 || _event.payload.n > 4) throw "HELLO inválido";
                players_count = _event.payload.n;
                global.lab_players = players_count;
                var _world = _event.payload[$ "world"];
                if ((_world == true) != use_world) throw "Cenário incompatível";
                if (lobby) {
                    // Quem chega com a partida em andamento recebe as regras junto do HELLO e abre o mundo direto
                    var _hello_rules = _event.payload[$ "rules"];
                    lobby_rules = {seed: _event.payload.seed, scenario: "standard", economy: "classic", mods: []};
                    if (is_struct(_hello_rules)) lobby_rules = {seed: _event.payload.seed, scenario: _hello_rules.scenario, economy: _hello_rules.economy, mods: _hello_rules.mods};
                    lobby_enter = true;
                } else if (use_world && _event.payload.seed != seed) {
                    throw "Cenário incompatível";
                }
                seed = _event.payload.seed;
                hello_received = true;
            }
            if (!is_host && _event.type == "STATE" && _event.from == host_account) {
                var _players = _event.payload.players;
                var _seen = {};
                var _drops = _event.payload[$ "drops"];
                if (is_array(_drops)) craft_drops = _drops;
                var _world = _event.payload[$ "world"];
                apply_world_snapshot(_world);
                if (use_world && is_struct(_world)) {
                    var _bags = _world[$ "bags"];
                    if (is_struct(_bags)) apply_bag_snapshot(_bags[$ account]);
                }
                for (var _j = 0; _j < array_length(_players); _j++) {
                    var _player = _players[_j];
                    var _actor = noone;
                    if (_player.id == host_account) {
                        if (!instance_exists(host_actor)) host_actor = create_actor(_player.x, _player.y);
                        _actor = host_actor;
                    }
                    if (_player.id == account && hello_received) {
                        local_craft = _player[$ "craft"];
                        if (!instance_exists(guest_actor)) {
                            guest_actor = use_world ? world_avatar : create_actor(_player.x, _player.y);
                            guest_actor.x = _player.x;
                            guest_actor.y = _player.y;
                            guest_actor.native_replica = false;
                            guest_actor.native_remote_control = false;
                        } else {
                            scr_net_reconcile_movement(guest_actor, _player.x, _player.y);
                        }
                        _actor = guest_actor;
                    }
                    // Outro convidado: cria a réplica na primeira vez que aparece
                    if (_player.id != host_account && _player.id != account) {
                        if (!variable_struct_exists(others, _player.id) || !instance_exists(others[$ _player.id])) others[$ _player.id] = create_actor(_player.x, _player.y);
                        _actor = others[$ _player.id];
                        _seen[$ _player.id] = true;
                    }
                    if (instance_exists(_actor)) {
                        _actor.lab_target_x = _player.x;
                        _actor.lab_target_y = _player.y;
                    }
                }
            }
            // Convidado: remove as réplicas de quem saiu
            if (!is_host && _event.type == "STATE" && _event.from == host_account) {
                var _known = variable_struct_get_names(others);
                for (var _j = 0; _j < array_length(_known); _j++) {
                    if (_seen[$ _known[_j]] != true) {
                        if (instance_exists(others[$ _known[_j]])) instance_destroy(others[$ _known[_j]]);
                        variable_struct_remove(others, _known[_j]);
                    }
                }
            }
            ack = _event.delivery;
        }
        // O anfitrião abre o mundo depois que o relay confirmou o aviso de início; o convidado ao receber o início
        if (lobby && ((is_host && lobby_start_sent) || (!is_host && lobby_enter))) enter_world();
    };

    // A conta está na lista da sala de espera (o relay já garante que ela é da sala)
    peer_index_in_lobby = function(_account) {
        for (var _i = 0; _i < array_length(lobby_members); _i++) {
            if (lobby_members[_i].id == _account) return _i;
        }
        return -1;
    };

    response = function(_data) {
        if (request_id == -1 || _data[? "id"] != request_id || _data[? "status"] == 1) return;
        request_id = -1;
        // Resposta 200 com corpo é aceita mesmo que o estado da requisição venha diferente de 0
        var _http_ok = ds_map_exists(_data, "http_status") && _data[? "http_status"] == 200;
        var _has_body = ds_map_exists(_data, "result") && is_string(_data[? "result"]) && _data[? "result"] != "";
        if (!_http_ok || (_data[? "status"] != 0 && !_has_body)) {
            // O cadastro é seguro de repetir: se a resposta vier sem corpo, tenta de novo até 2 vezes antes de falhar
            if (route == "/lab/register" && register_retries < 2) {
                register_retries += 1;
                post("/lab/register", {name: scr_online_player_name(is_host ? "Anfitrião" : "Convidado")});
                return;
            }
            var _http = ds_map_exists(_data, "http_status") ? string(_data[? "http_status"]) : "sem resposta";
            // Inclui o estado da requisição para diferenciar erro de rede de resposta incompleta
            // Cabeçalhos da resposta na própria mensagem, para o convidado poder fotografar a tela (não há log no instalador)
            var _diag = "";
            if (ds_map_exists(_data, "response_headers")) {
                var _headers = _data[? "response_headers"];
                if (ds_exists(_headers, ds_type_map)) {
                    var _names = ["Content-Encoding", "Content-Type", "Content-Length", "Transfer-Encoding", "Server"];
                    for (var _h = 0; _h < array_length(_names); _h++) {
                        if (ds_map_exists(_headers, _names[_h])) _diag += " " + _names[_h] + "=" + string(_headers[? _names[_h]]);
                    }
                }
            }
            if (ds_map_exists(_data, "size_downloaded")) _diag += " baixado=" + string(_data[? "size_downloaded"]);
            fail("HTTP " + _http + " (estado " + string(_data[? "status"]) + ")" + _diag);
            return;
        }
        if (_data[? "status"] != 0) show_debug_message("A0 NET HTTP estado=" + string(_data[? "status"]) + " rota=" + route);
        try {
            var _reply = json_parse(_data[? "result"]);
            switch (route) {
                case "/lab/register":
                    account = _reply.account;
                    token = _reply.token;
                    if (is_host) post("/lab/movement/create", {max: players_count});
                    else post("/lab/movement/join", {room: room_code});
                    break;
                case "/lab/movement/create":
                case "/lab/movement/join":
                    room_code = _reply.id;
                    host_account = _reply.host;
                    // O anfitrião recebe o convite já copiado: é só colar para o amigo
                    if (is_host) {
                        clipboard_set_text(scr_online_invite(room_code));
                        invite_notice_until = current_time + 8000;
                    }
                    post("/relay/ticket", {room: room_code});
                    break;
                case "/relay/ticket":
                    ticket = _reply.ticket;
                    route = "WebSocket";
                    deadline = current_time + 3000;
                    if (!channel.open()) fail("não abriu o WebSocket");
                    break;
            }
        } catch (_error) {
            fail(is_string(_error) ? _error : "resposta HTTP inválida");
        }
    };

    // Consome o ticket e confere a identidade antes de aceitar eventos de movimento.
    network_event = function(_data) {
        if (failed || channel.socket_id < 0 || _data[? "id"] != channel.socket_id) return;
        try {
            switch (_data[? "type"]) {
                case network_type_non_blocking_connect:
                    if (_data[? "succeeded"] != 1 ||
                        !channel.send({op: "connect", token: token, room: room_code, ticket: ticket})) fail("falha ao conectar o socket");
                    ticket = "";
                    break;
                case network_type_disconnect:
                    fail("socket fechado pelo servidor");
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
                        // Reconexão: o mundo já está carregado, só retoma a troca de mensagens
                        if (reconnecting) {
                            reconnecting = false;
                            reconnect_tries = 0;
                            return;
                        }
                        was_connected = true;
                        if (use_world) {
                            // O mundo só abre quando o anfitrião começar a partida (ver enter_world)
                            status_text = "Na sala de espera";
                        } else if (is_host) {
                            host_actor = create_actor(520, 400);
                            bind_inventory(host_actor, account);
                            show_debug_message("A0 MOVEMENT JOIN " + room_code);
                        }
                    } else if (_message.op == "tick" && connected && waiting) {
                        if (_reply.sent.seq != seq + 1) throw "Sequência inválida";
                        seq = _reply.sent.seq;
                        waiting = false;
                        apply_poll(_reply);
                    } else {
                        // O relay informa o motivo ao recusar um canal (fila cheia, ocioso, host perdido...).
                        var _why = "resposta inesperada do relay (" + string(_message.op) + ")";
                        if (_message.op == "error" && is_struct(_reply)) {
                            _why = "relay recusou com " + string(_reply.status);
                            if (variable_struct_exists(_reply, "reason")) _why += ", " + string(_reply.reason);
                        }
                        fail(_why);
                    }
                    break;
            }
        } catch (_error) {
            fail(is_string(_error) ? _error : "mensagem inválida do relay");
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
        // A caixa de venda abre pela mesma interface das construções, com um identificador reservado
        if (use_world) {
            with (obj_sell_box) {
                if (!variable_instance_exists(id, "lab_depot_id")) lab_depot_id = 1000000 + floor(x / 32) * 1000 + floor(y / 32);
            }
        }
        if ((request_id != -1 || waiting || !connected) && current_time >= deadline) {
            fail(waiting ? "sem resposta do relay em 3 s" : "tempo esgotado para conectar");
            return;
        }
        if (!connected) return;
        if (lobby) {
            lobby_step();
            return;
        }
        if (use_world && !instance_exists(world_avatar)) {
            if (room != Room1 || !instance_exists(obj_island) || obj_island.start_tile_x < 0) return;
            bind_world_avatar();
        }
        if (use_world && is_host && continue_world && !adopted && instance_exists(world_avatar)) {
            adopt_loaded_world();
            adopted = true;
        }

        var _local_actor = is_host ? host_actor : guest_actor;
        var _gui_consumed = pause_open || (use_world && instance_exists(_local_actor) && bag_ui_step(_local_actor));
        // Mapa de ilhas aberto: o clique é do mapa, não do mundo
        if (instance_exists(world_gui) && (world_gui.land_mode || world_gui.repair_hover())) _gui_consumed = true;
        if (use_world && is_struct(global.lab_land_cmd) && !is_struct(world_input)) {
            world_input = {kind: "land", x: global.lab_land_cmd.col, y: global.lab_land_cmd.row};
            global.lab_land_cmd = undefined;
        }
        // Conta-gotas (Q): sobre uma construção pega o mesmo tipo e direção; Q enquanto posiciona cancela
        if (use_world && instance_exists(_local_actor) && !pause_open && !_gui_consumed && !world_gui.show_inventory && keyboard_check_pressed(ord("Q"))) {
            if (placing_building != "") placing_building = "";
            else {
                var _pipette = scr_world_get_building_at(mouse_x, mouse_y);
                if (_pipette != noone && scr_lab_placeable(_pipette.item_type) && world_gui.count_item(_pipette.item_type) > 0) {
                    placing_building = _pipette.item_type;
                    world_gui.placing_angle = _pipette.port_angle;
                }
            }
        }
        if (use_world && instance_exists(_local_actor)) {
            if (place_after_return != "") {
                if (world_gui.held == undefined && world_gui.count_item(place_after_return) > 0) {
                    var _drag_build = place_after_return;
                    var _left_down = mouse_check_button(mb_left);
                    var _dragging = place_after_drag && _left_down;
                    var _shortcut = place_after_hotbar;
                    set_bag_view(false, noone);
                    if (_shortcut >= 0) {
                        bind_dragged_building(_shortcut, _drag_build);
                    } else {
                        placing_building = _drag_build;
                        world_gui.placing_angle = 0;
                        world_gui.placing_wait_release = _left_down;
                        world_gui.placing_from_drag = _dragging;
                        world_gui.placing_from_hand = true;
                    }
                }
                else if (current_time > place_after_until) place_after_return = "";
            }
            if (placing_building != "" && world_gui.count_item(placing_building) <= 0) placing_building = "";
            if (!mouse_check_button(mb_left)) world_gui.placing_wait_release = false;
            if (placing_building != "") {
                world_gui.placing_type = placing_building;
                var _size = world_gui.building_sizes[$ placing_building];
                var _align = (placing_building == "extrator_mineral" || placing_building == "replantadora" || placing_building == "bridge") ? 64 : 32;
                world_gui.placing_x = floor(mouse_x / _align) * _align + _size.w * 16;
                world_gui.placing_y = floor(mouse_y / _align) * _align + _size.h * 16;
                world_gui.placing_w = _size.w;
                world_gui.placing_h = _size.h;
                world_gui.placing_tile = 32;
                world_gui.placing_valid = scr_world_build_valid(_local_actor, placing_building,
                    world_gui.placing_x, world_gui.placing_y, _size.w, _size.h, noone);
                if (mouse_check_button_pressed(mb_left) && point_in_rectangle(device_mouse_x_to_gui(0),device_mouse_y_to_gui(0),
                    world_gui.cancel_x,world_gui.cancel_y,world_gui.cancel_x+world_gui.cancel_w,world_gui.cancel_y+world_gui.cancel_h)) {
                    placing_building = "";
                    _gui_consumed = true;
                }
            }
            if (placing_building == "") world_gui.stop_placing();
        }
        if (instance_exists(_local_actor) && !_gui_consumed && mouse_check_button(mb_left)) {
            var _mx = device_mouse_x_to_gui(0) - display_get_gui_width() / 2;
            var _my = device_mouse_y_to_gui(0);
            var _pressed = mouse_check_button_pressed(mb_left);
            if (use_world) {
                var _line_build = string_pos("esteira", placing_building) == 1 || placing_building == "divisor"
                    || placing_building == "unificador" || placing_building == "bridge";
                var _can_place = !world_gui.placing_wait_release && (_pressed || (_line_build && world_gui.placing_valid));
                if ((placing_building == "" || _can_place) && mouse_x >= 0 && mouse_x < room_width && mouse_y >= 0 && mouse_y < room_height) {
                    // Demolir exige Shift: sem ele o clique sobre uma construção não vira golpe (a replantadora protege a árvore e segue valendo)
                    var _hit_building = placing_building == "" ? scr_world_get_building_at(mouse_x, mouse_y) : noone;
                    var _plain_click = _hit_building != noone && _hit_building.item_type != "replantadora" && !keyboard_check(vk_shift);
                    if (_plain_click && _pressed && instance_exists(obj_game)) obj_game.show_notice("Segure Shift para demolir");
                    if (!is_struct(world_input) && !_plain_click) world_input = {
                        kind: placing_building != "" ? "place" : "harvest", x: floor(mouse_x), y: floor(mouse_y)
                    };
                    // Como no solo: macaco selvagem sem banana na bolsa avisa o que falta
                    if (placing_building == "" && _pressed && instance_exists(instance_position(mouse_x, mouse_y, obj_wild_monkey))
                        && _local_actor.lab_inventory.count_item("banana") < 1 && instance_exists(obj_game)) {
                        obj_game.show_notice("Use uma banana para recrutar o macaco");
                    }
                    if (placing_building != "") {
                        world_gui.placing_from_hand = false;
                        world_input.type = placing_building;
                        // Toda construção segue a direção escolhida com R
                        world_input.angle = world_gui.placing_angle;
                    }
                }
            } else if (_pressed) {
                if (point_in_rectangle(_mx, _my, -196, 138, 35, 167)) craft_input = "craft";
                if (point_in_rectangle(_mx, _my, 44, 138, 196, 167)) craft_input = "cancel";
            }
        }

        // Pedidos de máquina feitos na interface do convidado entram na fila de comandos
        for (var _m = 0; _m < array_length(global.lab_machine_cmds); _m++) queue_bag(global.lab_machine_cmds[_m]);
        global.lab_machine_cmds = [];

        var _controls = global.settings.controls;
        var _dx = pause_open ? 0 : keyboard_check(_controls.right) - keyboard_check(_controls.left);
        var _dy = pause_open ? 0 : keyboard_check(_controls.down) - keyboard_check(_controls.up);
        if (is_host) {
            host_actor.native_set_input(_dx, _dy);
            if (use_world) {
                if (array_length(bag_commands) > 0) {
                    apply_bag(host_actor, bag_commands[0]);
                    array_delete(bag_commands, 0, 1);
                }
                // Convidado que se afastou da construção tem a interface fechada
                for (var _p = 0; _p < array_length(peers); _p++) {
                    if (!instance_exists(peers[_p].actor)) continue;
                    var _depot = peers[_p].actor.lab_inventory.industrial_target;
                    if (_depot != noone && !depot_accessible(peers[_p].actor, _depot)) close_bag(peers[_p].actor);
                }
            }
            apply_craft(host_actor, craft_input);
            craft_input = "";
            apply_world(host_actor, world_input);
            world_input = undefined;
            host_actor.lab_inventory.update_craft_queue(host_actor);
            for (var _p = 0; _p < array_length(peers); _p++) {
                if (!instance_exists(peers[_p].actor)) continue;
                peers[_p].actor.lab_inventory.update_craft_queue(peers[_p].actor);
                // Sem entrada recente do convidado, o avatar para
                if (current_time - peers[_p].last_input >= 350) peers[_p].actor.native_set_input(0, 0);
            }
            if (use_world) {
                collect_world();
                vote_step();
            }
        } else {
            interpolate_actor(host_actor);
            var _replicas = variable_struct_get_names(others);
            for (var _r = 0; _r < array_length(_replicas); _r++) interpolate_actor(others[$ _replicas[_r]]);
        }
        // Agenda mensagens a 20 Hz e limita a uma resposta em voo.
        if (waiting || current_time < next_poll) return;
        // Uma troca por quadro no computador local (60 por segundo) e 30 por segundo pelo túnel
        next_poll = max(current_time, next_poll + (scr_lab_remote() ? 33 : 16));
        var _action = {seq: seq + 1, type: "INPUT", payload: {x: _dx, y: _dy}};
        if (!is_host && use_world) vote_guest_step();
        if (!is_host && vote_input >= 0) {
            _action.payload.vote = vote_input;
            vote_input = -1;
        }
        if (!is_host && craft_input != "") {
            _action.payload.craft = craft_input;
            craft_input = "";
        }
        if (!is_host && is_struct(world_input)) {
            _action.payload.world = world_input;
            world_input = undefined;
        }
        if (!is_host && array_length(bag_commands) > 0) {
            _action.payload.bag = bag_commands[0];
            array_delete(bag_commands, 0, 1);
        }
        if (is_host) {
            // Cada convidado novo recebe o seu HELLO, um por troca, antes de o estado seguir
            var _hello_peer = -1;
            for (var _p = 0; _p < array_length(peers) && _hello_peer < 0; _p++) {
                if (peers[_p].hello && instance_exists(peers[_p].actor)) _hello_peer = _p;
            }
            if (_hello_peer >= 0) {
                // Chegou alguém: a sala passa a valer como cooperativa, com a escala do tamanho dela
                if (solo_start) {
                    solo_start = false;
                    global.lab_players = players_count;
                }
                _action = {seq: seq + 1, type: "HELLO", payload: {
                    seed: seed, n: players_count, player_id: peers[_hello_peer].account,
                    inventory: scr_inventory_occupied_slots(peers[_hello_peer].actor.lab_inventory.inventory)
                }};
                if (use_world) {
                    _action.payload.world = true;
                    // As regras seguem no HELLO para quem entrar depois do início da partida
                    _action.payload.rules = {scenario: lobby_rules.scenario, economy: lobby_rules.economy, mods: lobby_rules.mods};
                }
                peers[_hello_peer].hello = false;
            } else {
                var _players = [player_state(account, host_actor)];
                for (var _p = 0; _p < array_length(peers); _p++) {
                    if (instance_exists(peers[_p].actor)) array_push(_players, player_state(peers[_p].account, peers[_p].actor));
                }
                _action = {seq: seq + 1, type: "STATE", payload: {players: _players, drops: net_drops()}};
                if (use_world) {
                    // O mundo é remontado no máximo a cada 66 ms; a posição dos jogadores sai em todo quadro
                    if (current_time - world_cache_time >= 66 || !is_struct(world_cache)) {
                        world_cache = world_snapshot();
                        world_cache_time = current_time;
                    }
                    _action.payload.world = world_cache;
                }
            }
        }
        waiting = true;
        deadline = current_time + 3000;
        if (!channel.send({op: "tick", ack: ack, action: _action})) fail("falha ao enviar o tick");
    };

    draw_status = function() {
        var _message = status_text;
        if (connected && (!use_world || instance_exists(world_avatar))) {
            if (is_host) {
                _message = array_length(peers) >= players_count - 1 ? "Anfitrião   |   " + string(players_count) + " jogadores"
                    : "Aguardando jogadores (" + string(array_length(peers) + 1) + "/" + string(players_count) + ")   |   Código: " + room_code;
                if (array_length(peers) < players_count - 1 && current_time < invite_notice_until) _message = "Convite copiado! Cole (Ctrl+V) para o amigo   |   Código: " + room_code;
                // Sem túnel, só quem está neste computador consegue entrar
                if (array_length(peers) < players_count - 1 && variable_global_exists("lab_invite_host") && global.lab_invite_host == "") _message += "   (sem túnel: só neste computador)";
            } else {
                _message = "Convidado   |   Sala de " + string(players_count) + " jogadores";
            }
        }
        if (current_time < busy_notice) _message = "Esta interface está em uso por outro jogador.";
        draw_set_color(c_white);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        var _cx = display_get_gui_width() / 2;
        if (!use_world) {
            draw_text(_cx, 52, _message);
            draw_text(_cx, 85, "Esc para voltar ao menu");
            var _craft = local_craft;
            if (is_host && instance_exists(host_actor)) _craft = player_state(account, host_actor).craft;
            if (is_struct(_craft)) {
                draw_text(_cx, 118, "Madeira " + string(_craft.log) + "   Pedra " + string(_craft.stone)
                    + "   Tábuas " + string(_craft.plank) + "   Na fila " + string(_craft.queued));
                draw_set_color(make_color_rgb(44, 67, 78));
                draw_rectangle(_cx - 196, 138, _cx + 35, 167, false);
                draw_rectangle(_cx + 44, 138, _cx + 196, 167, false);
                draw_set_color(c_white);
                draw_text(_cx - 80, 152, "Fabricar 2 tábuas");
                draw_text(_cx + 120, 152, "Cancelar");
            }
        } else if (!instance_exists(world_gui) || (!world_gui.show_inventory && placing_building == "")) {
            // Como no jogo solo, a faixa de status só aparece quando há algo a avisar
            var _waiting = is_host && !solo_start && array_length(peers) < players_count - 1;
            if (!connected || failed || reconnecting || _waiting || current_time < busy_notice) {
                var _half = max(241, string_width(_message) / 2 + 24);
                draw_set_color(make_color_rgb(18, 34, 43));
                draw_rectangle(_cx - _half, 24, _cx + _half, 58, false);
                draw_set_color(c_white);
                draw_text(_cx, 41, _message);
            }
        }
        var _left = 0, _top = 0, _width = room_width, _height = room_height;
        if (use_world && instance_exists(obj_camera)) {
            _left = camera_get_view_x(obj_camera.camera);
            _top = camera_get_view_y(obj_camera.camera);
            _width = obj_camera.view_w;
            _height = obj_camera.view_h;
        }
        var _views = {};
        for (var _i = 0; _i < array_length(craft_drops); _i++) {
            var _drop = craft_drops[_i];
            var _sprite = spr_plank;
            if (use_world && instance_exists(obj_draw_GUI)) _sprite = obj_draw_GUI.item_sprites[$ _drop.type];
            var _scale = use_world ? display_get_gui_width() / _width : 1;
            var _drop_x = _drop.x;
            var _drop_y = _drop.y;
            if (!is_host && is_real(_drop[$ "id"])) {
                // O convidado suaviza o movimento dos itens entre um estado e o seguinte
                var _key = string(_drop.id);
                var _view = drop_view[$ _key];
                if (_view == undefined) _view = {x: _drop.x, y: _drop.y};
                _view.x = lerp(_view.x, _drop.x, 0.4);
                _view.y = lerp(_view.y, _drop.y, 0.4);
                _drop_x = _view.x;
                _drop_y = _view.y;
                _views[$ _key] = _view;
            }
            draw_sprite_ext(_sprite, 0, (_drop_x - _left) * display_get_gui_width() / _width + (!use_world ? (_i mod 2) * 12 : 0),
                (_drop_y - _top) * display_get_gui_height() / _height, _scale, _scale, 0, c_white, 1);
        }
        drop_view = _views;
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    };

    // Continuar o mundo cooperativo salvo: a seed vem do arquivo e os convidados recebem os inventários guardados
    var _saved = undefined;
    if (is_host && use_world && variable_global_exists("lab_continue") && global.lab_continue) {
        _saved = save_read_candidate(json_file_profile_path("coop_save_" + string(scr_lab_save_slot()) + ".json"));
        if (_saved == undefined) _saved = save_read_candidate(json_file_profile_path("coop_save_" + string(scr_lab_save_slot()) + ".json") + ".bak");
        if (_saved == undefined) {
            failed = true;
            status_text = "Não há mundo cooperativo salvo no espaço " + string(scr_lab_save_slot()) + ".";
        } else {
            continue_world = true;
            seed = clamp(floor(_saved.seed), 0, 2147483647);
            var _players_file = json_file_read(json_file_profile_path("coop_players_" + string(scr_lab_save_slot()) + ".json"));
            if (is_struct(_players_file) && is_array(_players_file[$ "players"])) loaded_players = _players_file.players;
        }
    }
    if (use_world && is_host) global.lab_save_hook = save_players;
    // Regras iniciais da partida: mundo novo sorteia a seed; mundo salvo usa a seed, a ilha e a economia do arquivo
    if (use_world && is_host) {
        if (!continue_world) {
            randomize();
            seed = irandom_range(1, 999999999);
        } else {
            lobby_saved = {day: 1, money: 0};
            if (is_struct(_saved) && is_struct(_saved[$ "game"])) {
                lobby_saved.day = is_real(_saved.game[$ "day"]) ? _saved.game.day : 1;
                lobby_saved.money = is_real(_saved.game[$ "money"]) ? _saved.game.money : 0;
                if (is_string(_saved.game[$ "starting_scenario"])) lobby_rules.scenario = _saved.game.starting_scenario;
                if (is_string(_saved.game[$ "economy_mode"])) lobby_rules.economy = _saved.game.economy_mode;
            }
        }
        lobby_rules.seed = seed;
    }
    if (!failed) post("/lab/register", {name: scr_online_player_name(is_host ? "Anfitrião" : "Convidado")});
}
