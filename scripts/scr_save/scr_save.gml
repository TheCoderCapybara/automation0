// Quatro mundos independentes. O slot 1 conserva o nome legado para não perder saves antigos.
#macro SAVE_SLOT_COUNT 4
#macro SAVE_VERSION 1

function save_active_slot() {
    if (!variable_global_exists("active_save_slot")) global.active_save_slot = 1;
    return clamp(floor(global.active_save_slot),1,SAVE_SLOT_COUNT);
}

function save_select_slot(_slot) {
    if (!is_real(_slot) || _slot < 1 || _slot > SAVE_SLOT_COUNT || floor(_slot) != _slot) return false;
    global.active_save_slot = _slot;
    return true;
}

function save_slot_path(_slot = -1) {
    if (_slot == -1) _slot = save_active_slot();
    if (_slot == 1) return "save.json";
    return "save_" + string(_slot) + ".json";
}

// Validação de campos obrigatórios de saves antigos e novos.
function save_has_numbers(_value,_keys) {
    if (!is_struct(_value)) return false;
    for (var i=0;i<array_length(_keys);i++) {
        if (!is_real(_value[$ _keys[i]])) return false;
    }
    return true;
}

function save_valid_stack(_entry) {
    return is_struct(_entry) && is_string(_entry[$ "type"]) && is_real(_entry[$ "qty"]) && _entry.qty > 0 && floor(_entry.qty) == _entry.qty;
}

/// Lê exclusivamente o slot indicado (ou o ativo).
function save_read(_slot = -1) {
    var data = json_file_read(save_slot_path(_slot));
    if (!is_struct(data)) return undefined;
    if (data[$ "version"] != SAVE_VERSION) return undefined;
    var required = ["seed", "tiles", "player", "game", "spawner", "inventory", "resources", "drops"];
    for (var i = 0; i < array_length(required); i++) {
        if (!variable_struct_exists(data, required[i])) return undefined;
    }
    if (!is_struct(data.game) || !is_struct(data.player) || !is_struct(data.spawner)) return undefined;
    if (!is_array(data.tiles) || !is_array(data.inventory) || !is_array(data.resources) || !is_array(data.drops)) return undefined;
    if (!save_has_numbers(data.game,["day","money","day_timer"])) return undefined;
    if (data.game.day < 1 || data.game.day_timer < 0 || !is_real(data.seed)) return undefined;
    if (!save_has_numbers(data.player,["x","y","facing"]) || !save_has_numbers(data.spawner,["spawn_timer"])) return undefined;
    if (variable_struct_exists(data,"bridges")) {
        if (!is_array(data.bridges) || array_length(data.bridges) mod 2 != 0) return undefined;
        for (var i=0;i<array_length(data.bridges);i++) if (!is_real(data.bridges[i])) return undefined;
    }
    if (array_length(data.tiles) == 0 || array_length(data.tiles) mod 2 != 0) return undefined;
    for (var i=0;i<array_length(data.tiles);i++) {
        if (!is_real(data.tiles[i])) return undefined;
    }
    var _used_slots = {};
    for (var i=0;i<array_length(data.inventory);i++) {
        var entry = data.inventory[i];
        if (!save_valid_stack(entry) || !is_real(entry[$ "slot"])) return undefined;
        if (entry.slot < 0 || floor(entry.slot) != entry.slot || entry.qty > ITEM_STACK_LIMIT) return undefined;
        var _slot_key = string(entry.slot);
        if (variable_struct_exists(_used_slots,_slot_key)) return undefined;
        _used_slots[$ _slot_key] = true;
    }
    for (var i=0;i<array_length(data.resources);i++) {
        var entry = data.resources[i];
        if (!save_has_numbers(entry,["x","y","hp"]) || !is_string(entry[$ "kind"])) return undefined;
    }
    for (var i=0;i<array_length(data.drops);i++) {
        var entry = data.drops[i];
        if (!save_has_numbers(entry,["x","y"]) || !is_string(entry[$ "kind"])) return undefined;
        if (!variable_struct_exists(entry,"attraction")) return undefined;
    }
    if (variable_struct_exists(data,"buildings")) {
        if (!is_array(data.buildings)) return undefined;
        for (var i=0;i<array_length(data.buildings);i++) {
            var entry = data.buildings[i];
            if (!save_has_numbers(entry,["x","y"]) || !is_string(entry[$ "kind"])) return undefined;
            if (variable_struct_exists(entry,"installed_modules")) {
                if (!is_array(entry.installed_modules) || array_length(entry.installed_modules)!=3) return undefined;
                for (var _mi=0;_mi<3;_mi++) {
                    var _qty=entry.installed_modules[_mi];
                    if (!is_real(_qty) || floor(_qty)!=_qty || _qty<0 || _qty>4) return undefined;
                }
            }
            var slot_fields = ["input_slots","output_slots"];
            for (var j=0;j<array_length(slot_fields);j++) {
                if (!variable_struct_exists(entry,slot_fields[j])) continue;
                var slots = entry[$ slot_fields[j]];
                if (!is_array(slots)) return undefined;
                for (var k=0;k<array_length(slots);k++) {
                    if (slots[k] != undefined && !save_valid_stack(slots[k])) return undefined;
                }
            }
        }
    }
    if (variable_struct_exists(data,"held") && data.held != undefined && !save_valid_stack(data.held)) return undefined;
    if (variable_struct_exists(data,"land_owned_ids") && !is_array(data.land_owned_ids)) return undefined;
    if (variable_struct_exists(data,"tile_frames") && !is_array(data.tile_frames)) return undefined;
    if (variable_struct_exists(data.game,"pending_upgrades") && !is_array(data.game.pending_upgrades)) return undefined;
    if (variable_struct_exists(data,"craft_orders")) {
        if (!is_struct(data.craft_orders)) return undefined;
        var _ids=variable_struct_get_names(data.craft_orders);
        for (var _oi=0;_oi<array_length(_ids);_oi++) {
            var _order=data.craft_orders[$ _ids[_oi]];
            if (!is_struct(_order) || !is_struct(_order[$ "pool"])) return undefined;
            var _keys=variable_struct_get_names(_order.pool);
            for (var _ki=0;_ki<array_length(_keys);_ki++) {
                var _amount=_order.pool[$ _keys[_ki]];
                if (!is_real(_amount) || _amount<0 || floor(_amount)!=_amount) return undefined;
            }
        }
    }
    if (variable_struct_exists(data,"craft_queue")) {
        if (!is_array(data.craft_queue)) return undefined;
        for (var i=0;i<array_length(data.craft_queue);i++) {
            var job = data.craft_queue[i];
            if (!save_valid_stack(job) || !save_has_numbers(job,["duration","remaining","result_qty"])) return undefined;
            if (job.duration <= 0 || job.result_qty <= 0 || floor(job.result_qty) != job.result_qty || job.remaining < 0 || job.remaining > job.duration) return undefined;
            if (variable_struct_exists(job,"order_id")) {
                if (!is_string(job.order_id) || !is_struct(data[$ "craft_orders"]) || !is_struct(data.craft_orders[$ job.order_id]) || !is_array(job[$ "reserved_cost"])) return undefined;
            }
            if (variable_struct_exists(job,"reserved_cost")) {
                if (!is_array(job.reserved_cost)) return undefined;
                for (var j=0;j<array_length(job.reserved_cost);j++) if (!save_valid_stack(job.reserved_cost[j])) return undefined;
            }
        }
    }
    return data;
}

/// Resumo leve para o menu: um arquivo inválido nunca aparece como vazio.
function save_slot_summary(_slot) {
    var exists = json_file_exists(save_slot_path(_slot));
    var data = save_read(_slot);
    if (data == undefined) return {status: exists ? "invalid" : "empty", day:0, money:0, economy:""};
    var economy = data.game[$ "economy_mode"];
    if (!is_string(economy)) economy = "classic";
    return {status:"saved", day:data.game.day, money:data.game.money, economy:economy};
}

/// Escreve somente no mundo ativo.
function save_write(_data) {
    return json_file_write(save_slot_path(),_data);
}

/// Apaga somente o mundo ativo (fim de jogo) ou o slot explicitamente confirmado.
function save_delete(_slot = -1) {
    return json_file_delete(save_slot_path(_slot));
}

/// @desc Salva o jogo atual. Só funciona com o jogo rodando (não pausado nem em fim de jogo).
/// @returns {Bool} true se salvou
function save_game() {
    var game = instance_find(obj_game, 0);
    var player = instance_find(obj_player, 0);
    var gui = instance_find(obj_draw_GUI, 0);
    var spawner = instance_find(obj_spawner, 0);

    // Precisa de todas as partes do jogo presentes
    if (game == noone || player == noone || gui == noone || spawner == noone) {
        return false;
    }

    // Não salva depois do fim de jogo nem com o mundo congelado (pausa)
    if (!game.world_ready || game.state != "playing") {
        return false;
    }

    // A pilha na mão é registrada separadamente: autosave não altera a interface.

    // Tiles da ilha: x e y de cada tile de grama, um depois do outro, e o frame sorteado de cada um
    var tiles = [];
    var tile_frames = [];
    for (var i = 0; i < instance_number(obj_chao_grama); i++) {
        var tile = instance_find(obj_chao_grama, i);
        array_push(tiles, tile.x);
        array_push(tiles, tile.y);
        array_push(tile_frames, tile.image_index);
    }

    var bridges = [];
    with (obj_chao_jangada) {
        array_push(bridges,x);
        array_push(bridges,y);
    }

    // Inventário: só os slots ocupados
    var inventory = [];
    for (var i = 0; i < array_length(gui.inventory); i++) {
        var slot = gui.inventory[i];
        if (slot != undefined) {
            array_push(inventory, { slot: i, type: slot.type, qty: slot.qty });
        }
    }

    // Recursos (árvores, pedras...): tipo, posição, vida e frame sorteado
    var resources = [];
    for (var i = 0; i < instance_number(obj_parent_breakable); i++) {
        var resource = instance_find(obj_parent_breakable, i);
        var reserve = 0;
        var _reserve_max = 0;
        var block_type = "";
        var prospected = false;
        if (resource.object_index == obj_jazida) {
            reserve = resource.reserve;
            _reserve_max = resource.reserve_max;
            block_type = resource.block_type;
            prospected = resource.prospected;
        }
        array_push(resources, {
            kind: object_get_name(resource.object_index),
            x: resource.x,
            y: resource.y,
            hp: resource.hp,
            frame: resource.image_index,
            reserve: reserve,
            reserve_max: _reserve_max,
            block_type: block_type,
            prospected: prospected,
            natural_resource: resource.natural_resource
        });
    }

    // Construções: tipo, posição, progresso da obra e se já terminaram
    var buildings = [];
    for (var i = 0; i < instance_number(obj_parent_construcao); i++) {
        var building = instance_find(obj_parent_construcao, i);
        array_push(buildings, {
            kind: object_get_name(building.object_index),
            x: building.x,
            y: building.y,
            progress: building.build_progress,
            built: building.is_built,
            hp: building.hp,
            input_slots: building.input_slots,
            output_slots: building.output_slots,
            machine_timer: building.machine_timer,
            output_timer: building.output_timer,
            consume_on_finish: true,
            belt_item: building.belt_item,
            active_recipe: building.active_recipe,
            recipe_mode: building.recipe_mode,
            last_crop:building.last_crop,worker_roles:building.worker_roles,demand_priority:building.demand_priority,
            export_enabled: building.export_enabled,
            export_filter: building.export_filter,
            export_reserve: building.export_reserve,
            supply_cursor: building.supply_cursor,
            installed_modules: building.installed_modules,
            module_slots_version:2,
            module_speed: building.module_speed,
            module_efficiency: building.module_efficiency,
            battery_energy: building.battery_energy,
            deposit_last_type: building.deposit_last_type,
            prospection_count: building.prospection_count,
            filter_type: building.filter_type,
            route_next: building.route_next,
            route_input: building.route_input,
            route_output: building.route_output,
            production_time: building.production_time,
            production_qty: building.production_qty,
            output_interval: building.output_interval,
            produced_total: building.produced_total,
            industrial_frames: building.industrial_frames,
            fuel_timer: building.fuel_timer,
            fuel_slot: building.fuel_slot,
            fuel_duration: building.fuel_duration,
            belt_progress: building.belt_progress,
            port_angle: building.port_angle
        });
    }

    // Itens soltos no chão (troncos, pedras...)
    var drops = [];
    for (var i = 0; i < instance_number(obj_parent_drop_item); i++) {
        var drop = instance_find(obj_parent_drop_item, i);
        array_push(drops, {
            kind: object_get_name(drop.object_index),
            x: drop.x,
            y: drop.y,
            attraction: drop.attraction,
            item_type: drop.item_type
        });
    }

    var data = {
        version: SAVE_VERSION,
        seed: global.world_seed,
        land_layout_version: 2,
        land_owned_ids: game.land_owned_ids(),
        tiles: tiles,
        tile_frames: tile_frames,
        bridges: bridges,
        player: { x: player.x, y: player.y, facing: player.image_xscale, frame: player.facing_frame },
        game: { day: game.day, day_timer: game.day_timer, money: game.money, upgrade_levels:game.upgrade_levels, pending_upgrades:game.pending_upgrades, rerolled_today:game.rerolled_today, land_purchases:game.land_purchases, sales_total:game.sales_total, sales_units:game.sales_units, sales_by_family:game.sales_by_family, trade_credit:game.trade_credit, expedition_won:game.expedition_won, production_totals:game.production_totals, automated_units:game.automated_units, milestones:game.milestones, starting_scenario:game.starting_scenario, economy_mode:game.economy_mode, legacy_technology:game.legacy_technology, technology_legacy_day:game.technology_legacy_day, tech_unlocked:game.tech_unlocked },
        spawner: { spawn_timer: spawner.spawn_timer, jazidas_enabled: spawner.jazidas_enabled, spawns_without_jazida:spawner.spawns_without_jazida, wild_spawn_turn:spawner.wild_spawn_turn, wild_spawn_cursor:spawner.wild_spawn_cursor },
        inventory: inventory,
        hotbar: gui.hotbar,
        craft_queue: gui.craft_queue,
        craft_orders: gui.craft_orders,
        craft_next_order: gui.craft_next_order,
        held: gui.held,
        sell_boxes_in_buildings: true,
        resources: resources,
        buildings: buildings,
        drops: drops
    };

    return save_write(data);
}

/// @desc Recria o mundo salvo: ilha, jogador, inventário, dia, dinheiro, recursos e itens.
/// Deve ser chamado com a sala já criada (o obj_island chama 1 frame depois do início).
/// @param {Struct} _data Dados lidos por save_read()
function save_apply(_data) {
    // Seed do mundo (mostrada na tela de fim de jogo)
    global.world_seed = _data.seed;

    // Ilha: um tile de grama para cada par x, y salvo, com o mesmo frame de antes
    // (saves antigos não têm os frames: ficam com o sorteio novo)
    var has_frames = variable_struct_exists(_data, "tile_frames");
    for (var i = 0; i + 1 < array_length(_data.tiles); i += 2) {
        var grass = instance_create_layer(_data.tiles[i], _data.tiles[i + 1], "Instances", obj_chao_grama);
        if (has_frames && i div 2 < array_length(_data.tile_frames)) {
            grass.image_index = _data.tile_frames[i div 2];
        }
    }

    // Pontes usam posições centrais, ao contrário dos tiles de grama.
    if (variable_struct_exists(_data,"bridges") && is_array(_data.bridges)) {
        for (var i=0;i+1<array_length(_data.bridges);i+=2) {
            instance_create_layer(_data.bridges[i],_data.bridges[i+1],"Instances",obj_chao_jangada);
        }
    }

    // Jogador
    var player = instance_find(obj_player, 0);
    if (player != noone) {
        player.x = _data.player.x;
        player.y = _data.player.y;
        player.image_xscale = _data.player.facing;
        if (variable_struct_exists(_data.player, "frame")) {
            player.facing_frame = _data.player.frame;
            player.image_index = _data.player.frame;
        }
    }

    // A câmera já começa no jogador, sem deslizar desde o ponto inicial
    var camera_object = instance_find(obj_camera, 0);
    if (camera_object != noone && player != noone) {
        camera_object.x = player.x;
        camera_object.y = player.y;
    }

    // Dia, tempo restante do dia e dinheiro
    var game = instance_find(obj_game, 0);
    if (game != noone) {
        game.day = _data.game.day;
        game.day_timer = clamp(_data.game.day_timer,0,game.day_length);
        game.money = _data.game.money;
        // Saves anteriores à seleção de modo conservam a economia clássica.
        game.economy_mode = "classic";
        game.starting_scenario = "standard";
        game.legacy_technology = !variable_struct_exists(_data.game,"legacy_technology") || _data.game[$ "legacy_technology"] == true;
        if (is_struct(_data.game[$ "tech_unlocked"])) {
            game.tech_unlocked=_data.game.tech_unlocked;
            var _legacy_day=_data.game[$ "technology_legacy_day"];
            game.technology_legacy_day=is_real(_legacy_day) ? clamp(floor(_legacy_day),0,8) : 0;
        } else {
            // Preserva receitas que já estavam disponíveis pelo dia no sistema anterior.
            game.technology_legacy_day=clamp(floor(game.day),1,8);
            game.tech_unlocked={};
            // Só marca pacotes totalmente cobertos por desbloqueios antigos.
            var _changed=true;
            while (_changed) {
                _changed=false;
                for (var _ti=0;_ti<array_length(game.tech_catalog);_ti++) {
                    var _tech=game.tech_catalog[_ti];
                    if (!game.tech_ready(_tech.key) || array_length(_tech.items)==0) continue;
                    var _complete=true;
                    for (var _it=0;_it<array_length(_tech.items);_it++) {
                        if (scr_legacy_unlock_day(_tech.items[_it])>game.technology_legacy_day) { _complete=false; break; }
                    }
                    if (_complete) { game.tech_unlocked[$ _tech.key]=true; _changed=true; }
                }
            }
        }
        var fields = ["upgrade_levels","pending_upgrades","rerolled_today","land_purchases","sales_total","sales_units","sales_by_family","trade_credit","expedition_won","production_totals","automated_units","milestones","starting_scenario","economy_mode"];
        for (var j = 0; j < array_length(fields); j++) {
            if (variable_struct_exists(_data.game,fields[j])) variable_instance_set(game,fields[j],_data.game[$ fields[j]]);
        }
        if (!is_struct(game.sales_by_family)) game.sales_by_family={};
        if (!is_real(game.trade_credit)) game.trade_credit=0;
        game.trade_credit=clamp(floor(game.trade_credit),0,99);
        var restored_upgrades = [];
        for (var i=0;i<array_length(game.pending_upgrades);i++) {
            var upgrade_id = game.pending_upgrades[i];
            if (is_real(upgrade_id) && floor(upgrade_id) == upgrade_id && upgrade_id >= 0 && upgrade_id < array_length(game.upgrade_pool)) {
                if (!array_contains(restored_upgrades,upgrade_id) && array_length(restored_upgrades) < 3) array_push(restored_upgrades,upgrade_id);
            }
        }
        game.pending_upgrades = restored_upgrades;
        if (!array_contains(["classic","industry","free"],game.economy_mode)) game.economy_mode = "classic";
        if (!array_contains(["standard","forest","stone","fertile","highlands"],game.starting_scenario)) game.starting_scenario="standard";
    }

    // Contador do gerador de recursos
    var spawner = instance_find(obj_spawner, 0);
    if (spawner != noone) {
        spawner.spawn_timer = _data.spawner.spawn_timer;
        if (variable_struct_exists(_data.spawner,"spawns_without_jazida")) spawner.spawns_without_jazida = _data.spawner.spawns_without_jazida;
        if (variable_struct_exists(_data.spawner,"wild_spawn_turn")) spawner.wild_spawn_turn=_data.spawner.wild_spawn_turn==true;
        if (is_real(_data.spawner[$ "wild_spawn_cursor"])) spawner.wild_spawn_cursor=max(0,floor(_data.spawner.wild_spawn_cursor));
        // A evolução diária poderá liberar jazidas sem perder a escolha ao carregar.
        if (variable_struct_exists(_data.spawner,"jazidas_enabled")) spawner.jazidas_enabled = _data.spawner.jazidas_enabled;
    }

    // Inventário: esvazia todos os slots e preenche os salvos
    var gui = instance_find(obj_draw_GUI, 0);
    if (gui != noone) {
        for (var i = 0; i < array_length(gui.inventory); i++) {
            gui.inventory[i] = undefined;
        }
        gui.held = undefined;
        gui.held_from = -1;
        gui.hotbar = array_create(10, "");
        if (variable_struct_exists(_data,"hotbar") && is_array(_data.hotbar)) {
            for (var h = 0; h < min(10,array_length(_data.hotbar)); h++) {
                var kind = _data.hotbar[h];
                if (is_string(kind) && (variable_struct_exists(gui.building_objects,kind) || kind=="upgrade_wrench")) gui.hotbar[h] = kind;
            }
        }
        gui.craft_queue = [];
        gui.craft_queue_qty = 0;
        gui.craft_orders = is_struct(_data[$ "craft_orders"]) ? _data.craft_orders : {};
        gui.craft_next_order = is_real(_data[$ "craft_next_order"]) ? max(1,floor(_data.craft_next_order)) : 1;
        if (variable_struct_exists(_data,"craft_queue") && is_array(_data.craft_queue)) {
            gui.craft_queue = _data.craft_queue;
            for (var j = 0; j < array_length(gui.craft_queue); j++) gui.craft_queue_qty += gui.craft_queue[j].qty;
        }
        if (variable_struct_exists(_data,"held") && is_struct(_data.held)) gui.held = _data.held;
        for (var i = 0; i < array_length(_data.inventory); i++) {
            var saved_slot = _data.inventory[i];
            if (saved_slot.slot >= 0 && saved_slot.slot < array_length(gui.inventory)) {
                gui.inventory[saved_slot.slot] = { type: saved_slot.type, qty: saved_slot.qty };
            }
        }
    }

    // Recursos: recria cada um com a vida que tinha
    for (var i = 0; i < array_length(_data.resources); i++) {
        var saved_resource = _data.resources[i];
        var resource_object = asset_get_index(saved_resource.kind);

        // Ignora tipos que não existem mais
        if (resource_object == -1 || !object_exists(resource_object) || !object_is_ancestor(resource_object,obj_parent_breakable)) {
            continue;
        }

        var resource = instance_create_layer(saved_resource.x, saved_resource.y, "Instances", resource_object);
        // Preserva a posição deslocada das árvores de replantadoras.
        if (resource.object_index == obj_tree) {
            resource.x = saved_resource.x;
            resource.y = saved_resource.y;
            resource.depth = -resource.bbox_bottom;
        }
        resource.hp = saved_resource.hp;
        resource.natural_resource = variable_struct_exists(saved_resource,"natural_resource") ? saved_resource.natural_resource == true : saved_resource[$ "prospected"] != true;
        if (resource.object_index == obj_jazida) {
            if (variable_struct_exists(saved_resource,"reserve")) resource.reserve = saved_resource.reserve;
            // Reservas existentes não são reduzidas ao migrar um save antigo.
            var _saved_max=saved_resource[$ "reserve_max"];
            if (is_real(_saved_max) && _saved_max>0) resource.reserve_max=max(resource.reserve,_saved_max);
            else resource.reserve_max=max(resource.reserve,resource.reserve_max);
            if (variable_struct_exists(saved_resource,"block_type")) resource.block_type = saved_resource.block_type;
            if (variable_struct_exists(saved_resource,"prospected")) resource.prospected = saved_resource.prospected;
        }

        // Mesmo visual de antes (saves antigos não têm o frame: ficam com o sorteio novo)
        if (variable_struct_exists(saved_resource, "frame")) {
            resource.image_index = saved_resource.frame;
        }
    }

    // Construções (saves antigos não têm): recria cada uma com o progresso que tinha
    if (variable_struct_exists(_data, "buildings")) {
        for (var i = 0; i < array_length(_data.buildings); i++) {
            var saved_building = _data.buildings[i];
            var building_object = asset_get_index(saved_building.kind);

            // Ignora tipos que não existem mais
            if (building_object == -1 || !object_exists(building_object) || !object_is_ancestor(building_object,obj_parent_construcao)) {
                continue;
            }

            var building = instance_create_layer(saved_building.x, saved_building.y, "Instances", building_object);
            // Construções antigas em obra passam a ficar prontas.
            building.build_progress = building.build_time;
            building.is_built = true;
            if (variable_struct_exists(saved_building, "hp")) building.hp = saved_building.hp;
            var fields = ["input_slots","output_slots","machine_timer","output_timer","fuel_timer","fuel_duration","active_recipe","recipe_mode","last_crop","worker_roles","demand_priority","export_enabled","export_filter","export_reserve","supply_cursor","module_speed","module_efficiency","battery_energy","deposit_last_type","prospection_count","filter_type","route_next","route_input","route_output","production_time","production_qty","output_interval","produced_total","industrial_frames","belt_item","belt_progress","port_angle"];
            for (var j = 0; j < array_length(fields); j++) {
                if (variable_struct_exists(saved_building, fields[j])) variable_instance_set(building, fields[j], saved_building[$ fields[j]]);
            }
            if (!is_array(building.worker_roles) || array_length(building.worker_roles)!=5) building.worker_roles=array_create(5,0);
            var _installed=saved_building[$ "installed_modules"];
            if (is_array(_installed)) {
                for (var _mi=0;_mi<min(3,array_length(_installed));_mi++) {
                    if (is_real(_installed[_mi])) building.installed_modules[_mi]=(building.module_cap(_mi)>0 ? clamp(floor(_installed[_mi]),0,4) : 0);
                }
            }
            building.module_speed = clamp(floor(building.module_speed),0,building.module_limit);
            building.module_efficiency = clamp(floor(building.module_efficiency),0,building.module_limit);
            building.battery_energy = clamp(building.battery_energy,0,building.battery_capacity);
            building.generator_capacity = 4+building.module_speed+building.installed_modules[0];
            if (building.item_type == "prensa" && !variable_struct_exists(saved_building,"recipe_mode") && building.active_recipe >= 0 && building.active_recipe < array_length(building.industrial_recipes)) {
                if (string_pos("_wire",building.industrial_recipes[building.active_recipe].product) > 0) building.recipe_mode = 1;
            }
            building.register_footprint();
            if (building.is_built) building.register_ports();
            // Migra combustível de saves anteriores sem perder itens.
            if (variable_struct_exists(saved_building,"fuel_slot")) {
                if (is_struct(saved_building.fuel_slot)) building.fuel_slot = saved_building.fuel_slot;
            }
            if (building.is_belt) {
                // Esteiras antigas eram abastecidas individualmente; devolve combustível e módulo de eficiência.
                if (building.fuel_slot!=undefined) { scr_refund_item(building.fuel_slot.type,building.fuel_slot.qty,building.x,building.y); building.fuel_slot=undefined; }
                building.fuel_timer=0;
                // Níveis legados de eficiência das esteiras também deixam de ter efeito.
                for (var _li=0;_li<building.module_efficiency;_li++) {
                    var _old_cost=building.module_cost("efficiency",_li);
                    scr_refund_item(_old_cost.type,_old_cost.qty,building.x,building.y);
                }
                building.module_efficiency=0;
                var _old_modules=saved_building[$ "installed_modules"];
                if (is_array(_old_modules) && array_length(_old_modules)==3 && _old_modules[2]>0) scr_refund_item(scr_module_item(2,_old_modules[2]),1,building.x,building.y);
                for (var k = 0; k < array_length(building.input_slots); k++) {
                    var old_fuel = building.input_slots[k];
                    if (!is_struct(old_fuel)) continue;
                    repeat (old_fuel.qty) {
                        if (!building.put_fuel(old_fuel.type)) scr_refund_item(old_fuel.type,1,building.x,building.y);
                    }
                }
                building.input_slots = [];
            } else if (building.item_type == "fundicao") {
                for (var k = 0; k < array_length(building.input_slots); k++) {
                    var old_fuel = building.input_slots[k];
                    if (!is_struct(old_fuel) || old_fuel.type != "ore_coal") continue;
                    repeat (old_fuel.qty) {
                        if (!building.put_fuel(old_fuel.type)) scr_refund_item(old_fuel.type,1,building.x,building.y);
                    }
                    building.input_slots[k] = undefined;
                }
            }
            if (building.item_type=="cabana_extracao" && building.input_slots[0]!=undefined && building.input_slots[0].qty>building.worker_limit()) {
                var _overflow=building.input_slots[0].qty-building.worker_limit();
                building.input_slots[0].qty=building.worker_limit();
                scr_refund_item("monkey",_overflow,building.x,building.y);
            }
            // Saves anteriores reservavam o tronco no início do ciclo
            if (building.item_type == "serraria" && building.machine_timer > 0 && !variable_struct_exists(saved_building, "consume_on_finish")) {
                if (!building.put_item("log", false)) {
                    if (!scr_add_to_inventory("log")) instance_create_layer(building.x, building.y, "Instances", obj_log);
                    building.machine_timer = 0;
                }
            }
            if (!variable_struct_exists(saved_building,"active_recipe") && building.item_type == "serraria" && building.machine_timer > 0) building.active_recipe = 0;
        }
    }

    // Migra árvores de replantadoras anteriores ao registro de origem.
    with (obj_parent_construcao) {
        if (item_type == "replantadora") {
            var _tree = find_planted_tree();
            if (_tree != noone) _tree.natural_resource = false;
        }
    }

    // Saves antigos guardavam a caixa separadamente das demais construções.
    if (!variable_struct_exists(_data,"sell_boxes_in_buildings")) {
        if (variable_struct_exists(_data,"sell_box") && is_struct(_data.sell_box)) {
            instance_create_layer(_data.sell_box.x,_data.sell_box.y,"Instances",obj_sell_box);
        } else if (instance_exists(obj_island)) {
            instance_create_layer(obj_player.x,obj_player.y,"Instances",obj_sell_box);
            obj_island.place_sell_box();
        }
    }

    // Itens no chão: recria parados e logo voltam a ser atraídos até o jogador
    for (var i = 0; i < array_length(_data.drops); i++) {
        var saved_drop = _data.drops[i];
        var drop_object = asset_get_index(saved_drop.kind);

        // Ignora tipos que não existem mais
        if (drop_object == -1 || !object_exists(drop_object) || (drop_object!=obj_parent_drop_item && !object_is_ancestor(drop_object,obj_parent_drop_item))) {
            continue;
        }

        var drop = instance_create_layer(saved_drop.x, saved_drop.y, "Instances", drop_object);
        if (variable_struct_exists(saved_drop, "item_type")) drop.item_type = saved_drop.item_type;
        scr_apply_item_sprite(drop);
        drop.phase = "towards";                  // Pula a fase de ser lançado e já volta para o jogador
        drop.timer = 40;
        drop.attraction = saved_drop.attraction; // false = inventário estava cheio (fica parado)
        drop.speed = saved_drop.attraction ? 2 : 0;
    }
}


// Progresso de carreira separado do mundo: não é apagado no fim de jogo.
#macro PROFILE_FILE "automation_profile.json"

// Só o menu inicial chama esta função: nenhum mundo ativo pode recriar o save.
function save_delete_all() {
    var _ok=true;
    for (var _slot=1;_slot<=SAVE_SLOT_COUNT;_slot++) {
        try {
            if (!save_delete(_slot)) _ok=false;
        } catch (_delete_error) { _ok=false; }
    }
    if (!_ok) return false;
    try {
        if (!json_file_delete(PROFILE_FILE)) return false;
    } catch (_delete_error) { return false; }
    global.automation_profile={best_day:1,achievements:{}};
    global.active_save_slot=1;
    global.continue_game=false;
    global.save_menu_error="";
    global.start_scenario="standard";
    global.start_economy="classic";
    return true;
}
function profile_init() {
    if (variable_global_exists("automation_profile")) return;
    global.automation_profile = {best_day:1,achievements:{}};
    var data = json_file_read(PROFILE_FILE);
    if (!is_struct(data)) return;
    if (is_real(data[$ "best_day"])) global.automation_profile.best_day = max(1,data.best_day);
    if (is_struct(data[$ "achievements"])) global.automation_profile.achievements = data.achievements;
}
function profile_save() {
    profile_init();
    json_file_write(PROFILE_FILE,global.automation_profile);
}
function profile_has(_key) {
    profile_init();
    return global.automation_profile.achievements[$ _key] == true;
}
function profile_unlock(_key) {
    profile_init();
    if (profile_has(_key)) return false;
    global.automation_profile.achievements[$ _key] = true;
    return true;
}
function profile_catalog() {
    static _catalog=undefined;
    if (_catalog!=undefined) return _catalog;
    _catalog=[
        {key:"first_plank",name:"Primeira oficina",hint:"Produzir a primeira tábua"},
        {key:"first_iron",name:"Metalurgia",hint:"Produzir a primeira barra de ferro"},
        {key:"first_component",name:"Industrialização",hint:"Produzir um componente"},
        {key:"first_motor",name:"Engenharia de precisão",hint:"Produzir um motor"},
        {key:"first_server",name:"Era digital",hint:"Produzir um servidor"},
        {key:"first_supercomputer",name:"Computação avançada",hint:"Produzir um supercomputador"},
        {key:"five_days",name:"Colônia estável",hint:"Completar cinco dias"},
        {key:"land",name:"Explorador",hint:"Comprar três lotes"},
        {key:"automation",name:"Comércio automático",hint:"Vender 100 itens automaticamente"},
{key:"prod_plank_1",name:"Tábuas I",hint:"Produzir 25 tábuas",category:"Madeira",metric:"production",target:"plank",goal:25},
{key:"prod_plank_2",name:"Tábuas II",hint:"Produzir 100 tábuas",category:"Madeira",metric:"production",target:"plank",goal:100},
{key:"prod_plank_3",name:"Tábuas III",hint:"Produzir 500 tábuas",category:"Madeira",metric:"production",target:"plank",goal:500},
{key:"prod_log_1",name:"Troncos I",hint:"Produzir 20 troncos",category:"Madeira",metric:"production",target:"log",goal:20},
{key:"prod_log_2",name:"Troncos II",hint:"Produzir 100 troncos",category:"Madeira",metric:"production",target:"log",goal:100},
{key:"prod_log_3",name:"Troncos III",hint:"Produzir 500 troncos",category:"Madeira",metric:"production",target:"log",goal:500},
{key:"prod_charcoal_1",name:"Carvão vegetal I",hint:"Produzir 10 carvão vegetal",category:"Madeira",metric:"production",target:"charcoal",goal:10},
{key:"prod_charcoal_2",name:"Carvão vegetal II",hint:"Produzir 50 carvão vegetal",category:"Madeira",metric:"production",target:"charcoal",goal:50},
{key:"prod_charcoal_3",name:"Carvão vegetal III",hint:"Produzir 250 carvão vegetal",category:"Madeira",metric:"production",target:"charcoal",goal:250},
{key:"prod_reinforced_plank_1",name:"Madeira reforçada I",hint:"Produzir 1 madeira reforçada",category:"Madeira",metric:"production",target:"reinforced_plank",goal:1},
{key:"prod_reinforced_plank_2",name:"Madeira reforçada II",hint:"Produzir 25 madeira reforçada",category:"Madeira",metric:"production",target:"reinforced_plank",goal:25},
{key:"prod_reinforced_plank_3",name:"Madeira reforçada III",hint:"Produzir 100 madeira reforçada",category:"Madeira",metric:"production",target:"reinforced_plank",goal:100},
{key:"prod_stone_1",name:"Pedra I",hint:"Produzir 20 pedra",category:"Mineração",metric:"production",target:"stone",goal:20},
{key:"prod_stone_2",name:"Pedra II",hint:"Produzir 100 pedra",category:"Mineração",metric:"production",target:"stone",goal:100},
{key:"prod_stone_3",name:"Pedra III",hint:"Produzir 500 pedra",category:"Mineração",metric:"production",target:"stone",goal:500},
{key:"prod_ore_iron_1",name:"Minério de ferro I",hint:"Produzir 10 minério de ferro",category:"Mineração",metric:"production",target:"ore_iron",goal:10},
{key:"prod_ore_iron_2",name:"Minério de ferro II",hint:"Produzir 50 minério de ferro",category:"Mineração",metric:"production",target:"ore_iron",goal:50},
{key:"prod_ore_iron_3",name:"Minério de ferro III",hint:"Produzir 250 minério de ferro",category:"Mineração",metric:"production",target:"ore_iron",goal:250},
{key:"prod_ore_copper_1",name:"Minério de cobre I",hint:"Produzir 10 minério de cobre",category:"Mineração",metric:"production",target:"ore_copper",goal:10},
{key:"prod_ore_copper_2",name:"Minério de cobre II",hint:"Produzir 50 minério de cobre",category:"Mineração",metric:"production",target:"ore_copper",goal:50},
{key:"prod_ore_copper_3",name:"Minério de cobre III",hint:"Produzir 250 minério de cobre",category:"Mineração",metric:"production",target:"ore_copper",goal:250},
{key:"prod_bar_iron_1",name:"Barras de ferro I",hint:"Produzir 10 barras de ferro",category:"Mineração",metric:"production",target:"bar_iron",goal:10},
{key:"prod_bar_iron_2",name:"Barras de ferro II",hint:"Produzir 50 barras de ferro",category:"Mineração",metric:"production",target:"bar_iron",goal:50},
{key:"prod_bar_iron_3",name:"Barras de ferro III",hint:"Produzir 250 barras de ferro",category:"Mineração",metric:"production",target:"bar_iron",goal:250},
{key:"prod_bar_copper_1",name:"Barras de cobre I",hint:"Produzir 1 barras de cobre",category:"Mineração",metric:"production",target:"bar_copper",goal:1},
{key:"prod_bar_copper_2",name:"Barras de cobre II",hint:"Produzir 25 barras de cobre",category:"Mineração",metric:"production",target:"bar_copper",goal:25},
{key:"prod_bar_copper_3",name:"Barras de cobre III",hint:"Produzir 100 barras de cobre",category:"Mineração",metric:"production",target:"bar_copper",goal:100},
{key:"prod_steel_1",name:"Aço I",hint:"Produzir 1 aço",category:"Mineração",metric:"production",target:"steel",goal:1},
{key:"prod_steel_2",name:"Aço II",hint:"Produzir 25 aço",category:"Mineração",metric:"production",target:"steel",goal:25},
{key:"prod_steel_3",name:"Aço III",hint:"Produzir 100 aço",category:"Mineração",metric:"production",target:"steel",goal:100},
{key:"prod_gear_1",name:"Engrenagens I",hint:"Produzir 1 engrenagens",category:"Mineração",metric:"production",target:"gear",goal:1},
{key:"prod_gear_2",name:"Engrenagens II",hint:"Produzir 25 engrenagens",category:"Mineração",metric:"production",target:"gear",goal:25},
{key:"prod_gear_3",name:"Engrenagens III",hint:"Produzir 100 engrenagens",category:"Mineração",metric:"production",target:"gear",goal:100},
{key:"prod_ceramic_1",name:"Cerâmica I",hint:"Produzir 1 cerâmica",category:"Mineração",metric:"production",target:"ceramic",goal:1},
{key:"prod_ceramic_2",name:"Cerâmica II",hint:"Produzir 25 cerâmica",category:"Mineração",metric:"production",target:"ceramic",goal:25},
{key:"prod_ceramic_3",name:"Cerâmica III",hint:"Produzir 100 cerâmica",category:"Mineração",metric:"production",target:"ceramic",goal:100},
{key:"prod_banana_1",name:"Bananas I",hint:"Produzir 10 bananas",category:"Agricultura",metric:"production",target:"banana",goal:10},
{key:"prod_banana_2",name:"Bananas II",hint:"Produzir 50 bananas",category:"Agricultura",metric:"production",target:"banana",goal:50},
{key:"prod_banana_3",name:"Bananas III",hint:"Produzir 250 bananas",category:"Agricultura",metric:"production",target:"banana",goal:250},
{key:"prod_wheat_1",name:"Trigo I",hint:"Produzir 10 trigo",category:"Agricultura",metric:"production",target:"wheat",goal:10},
{key:"prod_wheat_2",name:"Trigo II",hint:"Produzir 50 trigo",category:"Agricultura",metric:"production",target:"wheat",goal:50},
{key:"prod_wheat_3",name:"Trigo III",hint:"Produzir 250 trigo",category:"Agricultura",metric:"production",target:"wheat",goal:250},
{key:"prod_carrot_1",name:"Cenouras I",hint:"Produzir 10 cenouras",category:"Agricultura",metric:"production",target:"carrot",goal:10},
{key:"prod_carrot_2",name:"Cenouras II",hint:"Produzir 50 cenouras",category:"Agricultura",metric:"production",target:"carrot",goal:50},
{key:"prod_carrot_3",name:"Cenouras III",hint:"Produzir 250 cenouras",category:"Agricultura",metric:"production",target:"carrot",goal:250},
{key:"prod_cotton_1",name:"Algodão I",hint:"Produzir 10 algodão",category:"Agricultura",metric:"production",target:"cotton",goal:10},
{key:"prod_cotton_2",name:"Algodão II",hint:"Produzir 50 algodão",category:"Agricultura",metric:"production",target:"cotton",goal:50},
{key:"prod_cotton_3",name:"Algodão III",hint:"Produzir 250 algodão",category:"Agricultura",metric:"production",target:"cotton",goal:250},
{key:"prod_meal_1",name:"Refeições I",hint:"Produzir 1 refeições",category:"Agricultura",metric:"production",target:"meal",goal:1},
{key:"prod_meal_2",name:"Refeições II",hint:"Produzir 25 refeições",category:"Agricultura",metric:"production",target:"meal",goal:25},
{key:"prod_meal_3",name:"Refeições III",hint:"Produzir 100 refeições",category:"Agricultura",metric:"production",target:"meal",goal:100},
{key:"prod_bread_1",name:"Pães I",hint:"Produzir 1 pães",category:"Agricultura",metric:"production",target:"bread",goal:1},
{key:"prod_bread_2",name:"Pães II",hint:"Produzir 25 pães",category:"Agricultura",metric:"production",target:"bread",goal:25},
{key:"prod_bread_3",name:"Pães III",hint:"Produzir 100 pães",category:"Agricultura",metric:"production",target:"bread",goal:100},
{key:"prod_fabric_1",name:"Tecidos I",hint:"Produzir 1 tecidos",category:"Agricultura",metric:"production",target:"fabric",goal:1},
{key:"prod_fabric_2",name:"Tecidos II",hint:"Produzir 25 tecidos",category:"Agricultura",metric:"production",target:"fabric",goal:25},
{key:"prod_fabric_3",name:"Tecidos III",hint:"Produzir 100 tecidos",category:"Agricultura",metric:"production",target:"fabric",goal:100},
{key:"prod_clothing_1",name:"Roupas I",hint:"Produzir 1 roupas",category:"Agricultura",metric:"production",target:"clothing",goal:1},
{key:"prod_clothing_2",name:"Roupas II",hint:"Produzir 10 roupas",category:"Agricultura",metric:"production",target:"clothing",goal:10},
{key:"prod_clothing_3",name:"Roupas III",hint:"Produzir 50 roupas",category:"Agricultura",metric:"production",target:"clothing",goal:50},
{key:"prod_egg_1",name:"Ovos I",hint:"Produzir 1 ovos",category:"Fauna",metric:"production",target:"egg",goal:1},
{key:"prod_egg_2",name:"Ovos II",hint:"Produzir 25 ovos",category:"Fauna",metric:"production",target:"egg",goal:25},
{key:"prod_egg_3",name:"Ovos III",hint:"Produzir 100 ovos",category:"Fauna",metric:"production",target:"egg",goal:100},
{key:"prod_milk_1",name:"Leite I",hint:"Produzir 1 leite",category:"Fauna",metric:"production",target:"milk",goal:1},
{key:"prod_milk_2",name:"Leite II",hint:"Produzir 25 leite",category:"Fauna",metric:"production",target:"milk",goal:25},
{key:"prod_milk_3",name:"Leite III",hint:"Produzir 100 leite",category:"Fauna",metric:"production",target:"milk",goal:100},
{key:"prod_feather_1",name:"Penas I",hint:"Produzir 1 penas",category:"Fauna",metric:"production",target:"feather",goal:1},
{key:"prod_feather_2",name:"Penas II",hint:"Produzir 25 penas",category:"Fauna",metric:"production",target:"feather",goal:25},
{key:"prod_feather_3",name:"Penas III",hint:"Produzir 100 penas",category:"Fauna",metric:"production",target:"feather",goal:100},
{key:"prod_meat_1",name:"Carne I",hint:"Produzir 1 carne",category:"Fauna",metric:"production",target:"meat",goal:1},
{key:"prod_meat_2",name:"Carne II",hint:"Produzir 25 carne",category:"Fauna",metric:"production",target:"meat",goal:25},
{key:"prod_meat_3",name:"Carne III",hint:"Produzir 100 carne",category:"Fauna",metric:"production",target:"meat",goal:100},
{key:"prod_component_1",name:"Componentes I",hint:"Produzir 10 componentes",category:"Indústria",metric:"production",target:"component",goal:10},
{key:"prod_component_2",name:"Componentes II",hint:"Produzir 50 componentes",category:"Indústria",metric:"production",target:"component",goal:50},
{key:"prod_component_3",name:"Componentes III",hint:"Produzir 250 componentes",category:"Indústria",metric:"production",target:"component",goal:250},
{key:"prod_motor_1",name:"Motores I",hint:"Produzir 10 motores",category:"Indústria",metric:"production",target:"motor",goal:10},
{key:"prod_motor_2",name:"Motores II",hint:"Produzir 50 motores",category:"Indústria",metric:"production",target:"motor",goal:50},
{key:"prod_motor_3",name:"Motores III",hint:"Produzir 250 motores",category:"Indústria",metric:"production",target:"motor",goal:250},
{key:"prod_circuit_1",name:"Circuitos I",hint:"Produzir 1 circuitos",category:"Indústria",metric:"production",target:"circuit",goal:1},
{key:"prod_circuit_2",name:"Circuitos II",hint:"Produzir 25 circuitos",category:"Indústria",metric:"production",target:"circuit",goal:25},
{key:"prod_circuit_3",name:"Circuitos III",hint:"Produzir 100 circuitos",category:"Indústria",metric:"production",target:"circuit",goal:100},
{key:"prod_sensor_1",name:"Sensores I",hint:"Produzir 1 sensores",category:"Indústria",metric:"production",target:"sensor",goal:1},
{key:"prod_sensor_2",name:"Sensores II",hint:"Produzir 10 sensores",category:"Indústria",metric:"production",target:"sensor",goal:10},
{key:"prod_sensor_3",name:"Sensores III",hint:"Produzir 50 sensores",category:"Indústria",metric:"production",target:"sensor",goal:50},
{key:"prod_server_1",name:"Servidores I",hint:"Produzir 5 servidores",category:"Indústria",metric:"production",target:"server",goal:5},
{key:"prod_server_2",name:"Servidores II",hint:"Produzir 20 servidores",category:"Indústria",metric:"production",target:"server",goal:20},
{key:"prod_server_3",name:"Servidores III",hint:"Produzir 100 servidores",category:"Indústria",metric:"production",target:"server",goal:100},
{key:"prod_data_core_1",name:"Núcleos de dados I",hint:"Produzir 1 núcleos de dados",category:"Indústria",metric:"production",target:"data_core",goal:1},
{key:"prod_data_core_2",name:"Núcleos de dados II",hint:"Produzir 5 núcleos de dados",category:"Indústria",metric:"production",target:"data_core",goal:5},
{key:"prod_data_core_3",name:"Núcleos de dados III",hint:"Produzir 20 núcleos de dados",category:"Indústria",metric:"production",target:"data_core",goal:20},
{key:"prod_supercomputer_1",name:"Supercomputadores I",hint:"Produzir 2 supercomputadores",category:"Indústria",metric:"production",target:"supercomputer",goal:2},
{key:"prod_supercomputer_2",name:"Supercomputadores II",hint:"Produzir 5 supercomputadores",category:"Indústria",metric:"production",target:"supercomputer",goal:5},
{key:"prod_supercomputer_3",name:"Supercomputadores III",hint:"Produzir 20 supercomputadores",category:"Indústria",metric:"production",target:"supercomputer",goal:20},
{key:"market_wood_100",name:"Comércio: Madeira 100",hint:"Vender 100 moedas em madeira (valor base)",category:"Madeira",metric:"market",target:"wood",goal:100},
{key:"market_wood_1000",name:"Comércio: Madeira 1000",hint:"Vender 1000 moedas em madeira (valor base)",category:"Madeira",metric:"market",target:"wood",goal:1000},
{key:"market_wood_5000",name:"Comércio: Madeira 5000",hint:"Vender 5000 moedas em madeira (valor base)",category:"Madeira",metric:"market",target:"wood",goal:5000},
{key:"market_mineral_100",name:"Comércio: Mineração 100",hint:"Vender 100 moedas em mineração (valor base)",category:"Mineração",metric:"market",target:"mineral",goal:100},
{key:"market_mineral_1000",name:"Comércio: Mineração 1000",hint:"Vender 1000 moedas em mineração (valor base)",category:"Mineração",metric:"market",target:"mineral",goal:1000},
{key:"market_mineral_5000",name:"Comércio: Mineração 5000",hint:"Vender 5000 moedas em mineração (valor base)",category:"Mineração",metric:"market",target:"mineral",goal:5000},
{key:"market_farm_100",name:"Comércio: Agricultura 100",hint:"Vender 100 moedas em agricultura (valor base)",category:"Agricultura",metric:"market",target:"farm",goal:100},
{key:"market_farm_1000",name:"Comércio: Agricultura 1000",hint:"Vender 1000 moedas em agricultura (valor base)",category:"Agricultura",metric:"market",target:"farm",goal:1000},
{key:"market_farm_5000",name:"Comércio: Agricultura 5000",hint:"Vender 5000 moedas em agricultura (valor base)",category:"Agricultura",metric:"market",target:"farm",goal:5000},
{key:"market_fauna_100",name:"Comércio: Fauna 100",hint:"Vender 100 moedas em fauna (valor base)",category:"Fauna",metric:"market",target:"fauna",goal:100},
{key:"market_fauna_1000",name:"Comércio: Fauna 1000",hint:"Vender 1000 moedas em fauna (valor base)",category:"Fauna",metric:"market",target:"fauna",goal:1000},
{key:"market_fauna_5000",name:"Comércio: Fauna 5000",hint:"Vender 5000 moedas em fauna (valor base)",category:"Fauna",metric:"market",target:"fauna",goal:5000},
{key:"market_industry_100",name:"Comércio: Indústria 100",hint:"Vender 100 moedas em indústria (valor base)",category:"Indústria",metric:"market",target:"industry",goal:100},
{key:"market_industry_1000",name:"Comércio: Indústria 1000",hint:"Vender 1000 moedas em indústria (valor base)",category:"Indústria",metric:"market",target:"industry",goal:1000},
{key:"market_industry_5000",name:"Comércio: Indústria 5000",hint:"Vender 5000 moedas em indústria (valor base)",category:"Indústria",metric:"market",target:"industry",goal:5000},
{key:"survive_light",name:"Leve: dia 10",hint:"Completar 10 dias no modo Leve",category:"Expedição",metric:"survival",target:"free",goal:10},
{key:"survive_classic",name:"Clássico: dia 10",hint:"Completar 10 dias no modo Clássico",category:"Expedição",metric:"survival",target:"classic",goal:10},
{key:"survive_industry",name:"Industrial: dia 10",hint:"Completar 10 dias no modo Industrial",category:"Expedição",metric:"survival",target:"industry",goal:10},
{key:"survive_light20",name:"Leve: dia 20",hint:"Completar 20 dias no modo Leve",category:"Expedição",metric:"survival",target:"free",goal:20},
{key:"survive_classic20",name:"Clássico: dia 20",hint:"Completar 20 dias no modo Clássico",category:"Expedição",metric:"survival",target:"classic",goal:20},
{key:"survive_industry20",name:"Industrial: dia 20",hint:"Completar 20 dias no modo Industrial",category:"Expedição",metric:"survival",target:"industry",goal:20},
{key:"auto_250",name:"Exportador 250",hint:"Vender 250 itens automaticamente",category:"Logística",metric:"auto",target:"",goal:250},
{key:"auto_1000",name:"Exportador 1000",hint:"Vender 1000 itens automaticamente",category:"Logística",metric:"auto",target:"",goal:1000},
{key:"auto_5000",name:"Exportador 5000",hint:"Vender 5000 itens automaticamente",category:"Logística",metric:"auto",target:"",goal:5000},
{key:"territory_5",name:"Arquipélago 5",hint:"Comprar 5 lotes",category:"Expedição",metric:"land",target:"",goal:5},
{key:"territory_10",name:"Arquipélago 10",hint:"Comprar 10 lotes",category:"Expedição",metric:"land",target:"",goal:10},
{key:"territory_20",name:"Arquipélago 20",hint:"Comprar 20 lotes",category:"Expedição",metric:"land",target:"",goal:20},
{key:"built_workers",name:"Colônia de ajudantes",hint:"Manter 3 cabanas no mundo",category:"Construção",metric:"build",target:"obj_cabana_extracao",goal:3},
{key:"built_farms",name:"Vale cultivado",hint:"Manter 5 plantações no mundo",category:"Construção",metric:"build",target:"obj_plantacao",goal:5},
{key:"built_pens",name:"Fazenda diversificada",hint:"Manter 3 currais no mundo",category:"Construção",metric:"build",target:"obj_curral",goal:3},
{key:"built_workshops",name:"Rede de oficinas",hint:"Manter 5 serrarias no mundo",category:"Construção",metric:"build",target:"obj_serraria",goal:5},
{key:"built_mines",name:"Complexo mineral",hint:"Manter 3 extratores no mundo",category:"Construção",metric:"build",target:"obj_extrator_mineral",goal:3},
{key:"built_power",name:"Rede elétrica",hint:"Manter 3 geradores no mundo",category:"Construção",metric:"build",target:"obj_gerador",goal:3},
{key:"built_textiles",name:"Polo têxtil",hint:"Manter 3 tecelagens no mundo",category:"Construção",metric:"build",target:"obj_tecelagem",goal:3},
{key:"built_depot",name:"Centro de distribuição",hint:"Manter 8 depósitos no mundo",category:"Construção",metric:"build",target:"obj_deposito",goal:8},
{key:"specialist_wood",name:"Especialista: Madeira",hint:"Obter 5 melhorias em madeira",category:"Especialização",metric:"specialty",target:"wood",goal:5},
{key:"specialist_mineral",name:"Especialista: Mineração",hint:"Obter 5 melhorias em mineração",category:"Especialização",metric:"specialty",target:"mineral",goal:5},
{key:"specialist_farm",name:"Especialista: Agricultura",hint:"Obter 5 melhorias em agricultura",category:"Especialização",metric:"specialty",target:"farm",goal:5},
{key:"specialist_fauna",name:"Especialista: Fauna",hint:"Obter 5 melhorias em fauna",category:"Especialização",metric:"specialty",target:"fauna",goal:5},
{key:"specialist_industry",name:"Especialista: Indústria",hint:"Obter 5 melhorias em indústria",category:"Especialização",metric:"specialty",target:"industry",goal:5},
{key:"hybrid",name:"Economia diversificada",hint:"Vender 1000 moedas base em três setores",category:"Especialização",metric:"diversity",target:"",goal:3},
{key:"biological",name:"Ecossistema produtivo",hint:"Produzir 25 refeições e 25 ovos",category:"Fauna",metric:"hybrid_food",target:"",goal:25},
{key:"no_industry",name:"Economia rural",hint:"Completar 8 dias, vender 500 em agricultura/fauna, sem Mineração",category:"Especialização",metric:"rural",target:"",goal:8},
{key:"autonomous",name:"Exportação autônoma",hint:"Vender 1000 itens; pelo menos 90% automaticamente",category:"Logística",metric:"auto_share",target:"",goal:1000}
    ];
    var _exp_names=["Exportação florestal","Polo mineral","Polo agrícola","Reserva produtiva","Polo industrial","Rede autônoma","Economia diversificada"];
    var _exp_keys=["wood","mineral","farm","fauna","industry","logistics","hybrid"];
    for (var _ei=0;_ei<array_length(_exp_keys);_ei++) array_push(_catalog,{key:"expedition_"+_exp_keys[_ei],name:_exp_names[_ei],hint:"Concluir a expedição no dia 11 ou depois",category:"Expedição"});
    var _techs=scr_tech_catalog();
    for (var _i=0;_i<array_length(_techs);_i++) {
        var _t=_techs[_i];
        array_push(_catalog,{key:"research_"+_t.key,name:_t.name,hint:"Pesquisar "+_t.name,category:"Pesquisa",metric:"tech",target:_t.key,goal:1});
    }
    return _catalog;
}
