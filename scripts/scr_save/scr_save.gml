// Quatro mundos independentes. O slot 1 conserva o nome legado para não perder saves antigos.
#macro SAVE_SLOT_COUNT 4
#macro SAVE_VERSION 2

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
    // O mundo cooperativo grava em arquivos próprios, sem tocar nos saves do jogo solo
    if (scr_lab_world_active()) return json_file_profile_path("coop_save_" + string(scr_lab_save_slot()) + ".json");
    return json_file_profile_path(_slot == 1 ? "save.json" : "save_" + string(_slot) + ".json");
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
    return is_struct(_entry) && is_string(_entry[$ "type"]) && is_real(_entry[$ "qty"]) && _entry.qty > 0 && _entry.qty <= 100000 && floor(_entry.qty) == _entry.qty;
}

// Nomes antigos e atuais das esteiras que devolvem combustível no carregamento.
function save_legacy_belt(_kind) {
    return _kind=="obj_esteira" || _kind=="obj_esteira_rapida" || _kind=="obj_esteira_expressa" || _kind=="obj_esteira_direita" || _kind=="obj_esteira_esquerda" || _kind=="obj_divisor" || _kind=="obj_unificador";
}

// Campos opcionais de versões anteriores só são verificados quando presentes.
function save_optional_types(_value,_keys,_kind) {
    for (var _i=0;_i<array_length(_keys);_i++) {
        var _key=_keys[_i];
        if (!variable_struct_exists(_value,_key)) continue;
        var _entry=_value[$ _key];
        if (_kind=="number" && !is_real(_entry)) return false;
        if (_kind=="string" && !is_string(_entry)) return false;
        if (_kind=="struct" && !is_struct(_entry)) return false;
    }
    return true;
}

// Contadores usados em aritmética não podem conter strings, structs ou valores negativos.
function save_nonnegative_map(_value,_integer=false) {
    if (!is_struct(_value)) return false;
    var _keys=variable_struct_get_names(_value);
    for (var _i=0;_i<array_length(_keys);_i++) {
        var _n=_value[$ _keys[_i]];
        if (!is_real(_n) || _n<0 || (_integer && floor(_n)!=_n)) return false;
    }
    return true;
}

// Recusa dados excessivos antes de qualquer criação de instâncias.
function save_shape_bounded(_value,_budget,_depth=0) {
    _budget.left-=1;
    if (_budget.left<0 || _depth>32) return false;
    if (_value==undefined || is_bool(_value)) return true;
    if (is_real(_value)) return _value==_value && abs(_value)<=1000000000000000;
    if (is_string(_value)) return string_byte_length(_value)<=4096;
    if (is_array(_value)) {
        if (array_length(_value)>100000) return false;
        for (var _i=0;_i<array_length(_value);_i++) if (!save_shape_bounded(_value[_i],_budget,_depth+1)) return false;
        return true;
    }
    if (!is_struct(_value)) return false;
    var _keys=variable_struct_get_names(_value);
    if (array_length(_keys)>4096) return false;
    for (var _i=0;_i<array_length(_keys);_i++) {
        if (string_byte_length(_keys[_i])>256 || !save_shape_bounded(_value[$ _keys[_i]],_budget,_depth+1)) return false;
    }
    return true;
}

function save_read_candidate(_path) {
    try {
        return save_validate_data(json_file_read_exact(_path));
    } catch (_error) {
        return undefined;
    }
}

/// Lê exclusivamente o slot indicado, recuperando a última cópia válida.
function save_read(_slot = -1) {
    var _path=save_slot_path(_slot);
    var _data=save_read_candidate(_path);
    if (_data!=undefined) return _data;
    return save_read_candidate(_path+".bak");
}

// Também valida backups remotos antes de instalar qualquer arquivo.
function save_validate_data(data) {
    if (!is_struct(data) || !save_shape_bounded(data,{left:1000000})) return undefined;
    if (data[$ "version"] != 1 && data[$ "version"] != SAVE_VERSION) return undefined;
    var required = ["seed", "tiles", "player", "game", "spawner", "inventory", "resources", "drops"];
    for (var i = 0; i < array_length(required); i++) {
        if (!variable_struct_exists(data, required[i])) return undefined;
    }
    if (!is_struct(data.game) || !is_struct(data.player) || !is_struct(data.spawner)) return undefined;
    if (!is_array(data.tiles) || !is_array(data.inventory) || !is_array(data.resources) || !is_array(data.drops)) return undefined;
    if (!save_has_numbers(data.game,["day","money","day_timer"])) return undefined;
    if (data.game.day < 1 || floor(data.game.day)!=data.game.day || data.game.day_timer < 0 || !is_real(data.seed)) return undefined;
    if (!save_has_numbers(data.player,["x","y","facing"]) || !save_has_numbers(data.spawner,["spawn_timer"])) return undefined;
    if (variable_struct_exists(data,"bridges")) {
        if (!is_array(data.bridges) || array_length(data.bridges) mod 2 != 0) return undefined;
        for (var i=0;i<array_length(data.bridges);i++) if (!is_real(data.bridges[i])) return undefined;
    }
    if (array_length(data.tiles) == 0 || array_length(data.tiles) mod 2 != 0) return undefined;
    for (var i=0;i<array_length(data.tiles);i++) {
        if (!is_real(data.tiles[i])) return undefined;
    }
    // Valores usados diretamente em índices, aritmética e tabelas de progresso.
    if (!save_optional_types(data.player,["frame"],"number")) return undefined;
    if (!save_optional_types(data.game,["upgrade_levels","sales_by_family","progress_events","production_totals","milestones","tech_unlocked"],"struct")) return undefined;
    if (variable_struct_exists(data.game,"upgrade_levels") && !save_nonnegative_map(data.game.upgrade_levels,true)) return undefined;
    var _counter_fields=["sales_by_family","progress_events","production_totals"];
    for (var _ci=0;_ci<array_length(_counter_fields);_ci++) {
        var _field=_counter_fields[_ci];
        if (variable_struct_exists(data.game,_field) && !save_nonnegative_map(data.game[$ _field])) return undefined;
    }
    if (!save_optional_types(data.game,["land_purchases","sales_total","sales_units","trade_credit","expedition_finish_day","automated_units","technology_legacy_day"],"number")) return undefined;
    var _used_slots = {};
    var _refund_budget=100000;
    for (var i=0;i<array_length(data.inventory);i++) {
        var entry = data.inventory[i];
        if (!save_valid_stack(entry) || !is_real(entry[$ "slot"])) return undefined;
        if (entry.slot < 0 || entry.slot >= 80 || floor(entry.slot) != entry.slot || entry.qty > ITEM_STACK_LIMIT) return undefined;
        var _slot_key = string(entry.slot);
        if (variable_struct_exists(_used_slots,_slot_key)) return undefined;
        _used_slots[$ _slot_key] = true;
    }
    for (var i=0;i<array_length(data.resources);i++) {
        var entry = data.resources[i];
        if (!save_has_numbers(entry,["x","y","hp"]) || !is_string(entry[$ "kind"])) return undefined;
        if (!save_optional_types(entry,["frame","reserve","reserve_max"],"number")) return undefined;
        if (!save_optional_types(entry,["block_type"],"string")) return undefined;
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
            if (!save_optional_types(entry,["hp","machine_timer","output_timer","fuel_timer","fuel_duration","active_recipe","recipe_mode","export_reserve","supply_cursor","module_speed","module_efficiency","battery_energy","prospection_count","route_next","route_input","route_output","production_time","production_qty","output_interval","produced_total","industrial_frames","belt_progress","port_angle"],"number")) return undefined;
            if (!save_optional_types(entry,["last_crop","export_filter","deposit_last_type","filter_type","belt_item"],"string")) return undefined;
            if (variable_struct_exists(entry,"fuel_slot") && entry.fuel_slot!=undefined) {
                if (!save_valid_stack(entry.fuel_slot)) return undefined;
                // Combustível legado da esteira é devolvido durante a carga.
                if (save_legacy_belt(entry.kind)) _refund_budget-=entry.fuel_slot.qty;
            }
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
                    if (slots[k] == undefined) continue;
                    if (!save_valid_stack(slots[k])) return undefined;
                    // A carga de combustível antigo executa uma iteração por unidade.
                    if (slot_fields[j]=="input_slots" && (save_legacy_belt(entry.kind) || (entry.kind=="obj_fundicao" && slots[k].type=="ore_coal") || (entry.kind=="obj_cabana_extracao" && k==0 && slots[k].qty>5))) _refund_budget-=slots[k].qty;
                }
            }
        }
    }
    if (_refund_budget<0) return undefined;
    if (variable_struct_exists(data,"held") && data.held != undefined && !save_valid_stack(data.held)) return undefined;
    if (variable_struct_exists(data,"land_owned_ids") && !is_array(data.land_owned_ids)) return undefined;
    if (variable_struct_exists(data,"island_spawners") && !is_array(data.island_spawners)) return undefined;
    if (variable_struct_exists(data,"tile_frames")) {
        if (!is_array(data.tile_frames)) return undefined;
        for (var _fi=0;_fi<array_length(data.tile_frames);_fi++) if (!is_real(data.tile_frames[_fi])) return undefined;
    }
    if (variable_struct_exists(data.game,"pending_upgrades") && !is_array(data.game.pending_upgrades)) return undefined;
    if (variable_struct_exists(data,"craft_orders")) {
        if (!is_struct(data.craft_orders)) return undefined;
        var _ids=variable_struct_get_names(data.craft_orders);
        for (var _oi=0;_oi<array_length(_ids);_oi++) {
            var _order=data.craft_orders[$ _ids[_oi]];
            if (!is_struct(_order) || !is_struct(_order[$ "pool"])) return undefined;
            var _keys=variable_struct_get_names(_order.pool);
            var _order_total=0;
            for (var _ki=0;_ki<array_length(_keys);_ki++) {
                var _amount=_order.pool[$ _keys[_ki]];
                if (!is_real(_amount) || _amount<0 || _amount>100000 || floor(_amount)!=_amount) return undefined;
                _order_total+=_amount;
                if (_order_total>100000) return undefined;
            }
        }
    }
    if (variable_struct_exists(data,"craft_queue")) {
        if (!is_array(data.craft_queue)) return undefined;
        for (var i=0;i<array_length(data.craft_queue);i++) {
            var job = data.craft_queue[i];
            if (!save_valid_stack(job) || !save_has_numbers(job,["duration","remaining","result_qty"])) return undefined;
            if (job.duration <= 0 || job.result_qty <= 0 || job.result_qty > 100000 || floor(job.result_qty) != job.result_qty || job.remaining < 0 || job.remaining > job.duration) return undefined;
            if (variable_struct_exists(job,"order_id")) {
                if (!is_string(job.order_id) || !is_struct(data[$ "craft_orders"]) || !is_struct(data.craft_orders[$ job.order_id]) || !is_array(job[$ "reserved_cost"])) return undefined;
            }
            if (variable_struct_exists(job,"reserved_cost")) {
                if (!is_array(job.reserved_cost)) return undefined;
                var _legacy_cost=0;
                for (var j=0;j<array_length(job.reserved_cost);j++) {
                    if (!save_valid_stack(job.reserved_cost[j])) return undefined;
                    if (!variable_struct_exists(job,"order_id")) _legacy_cost+=job.reserved_cost[j].qty*job.qty;
                }
                if (_legacy_cost>100000) return undefined;
            }
        }
    }
    // O resultado da migração precisa obedecer aos mesmos limites do formato atual.
    if (data.version==1) {
        var _migrated=save_migrate(data);
        if (_migrated==undefined || _migrated.version!=SAVE_VERSION) return undefined;
        return save_validate_data(_migrated);
    }
    return data;
}

// Migração v1 -> v2: restitui máquinas aposentadas sem depender dos recursos removidos.
function save_retired_recipe(_type) {
    if (_type == "colhedora") return [{type:"plank",qty:12},{type:"stone",qty:8},{type:"iron_plate",qty:2}];
    if (_type == "pedreira") return [{type:"plank",qty:12},{type:"stone",qty:10},{type:"iron_plate",qty:3}];
    return undefined;
}

// Acumula reembolsos em pilhas, com limite para rejeitar saves corrompidos sem apagar o original.
function save_migration_credit(_refund,_type,_qty) {
    if (!is_string(_type) || !is_real(_qty) || _qty<0 || _qty>100000 || floor(_qty)!=_qty) return false;
    if (_qty==0) return true;
    var _recipe=save_retired_recipe(_type);
    if (is_array(_recipe)) {
        _refund.changed=true;
        for (var _i=0;_i<array_length(_recipe);_i++) {
            if (!save_migration_credit(_refund,_recipe[_i].type,_recipe[_i].qty*_qty)) return false;
        }
        return true;
    }
    _refund.total+=_qty;
    if (_refund.total>100000) return false;
    var _old=_refund.items[$ _type];
    _refund.items[$ _type]=(is_real(_old)?_old:0)+_qty;
    return true;
}

function save_migration_stack(_refund,_entry) {
    if (_entry==undefined) return true;
    if (!save_valid_stack(_entry)) return false;
    return save_migration_credit(_refund,_entry.type,_entry.qty);
}

function save_migrate(_data) {
    if (_data.version==SAVE_VERSION) return _data;
    if (_data.version!=1) return undefined;
    // Uma migração rejeitada deixa o snapshot recebido intacto.
    _data=variable_clone(_data);
    var _refund={items:{},total:0,changed:false};

    // Inventário e mão representam itens físicos; a hotbar contém somente atalhos.
    for (var _i=array_length(_data.inventory)-1;_i>=0;_i--) {
        var _entry=_data.inventory[_i];
        if (!is_array(save_retired_recipe(_entry.type))) continue;
        if (!save_migration_stack(_refund,_entry)) return undefined;
        array_delete(_data.inventory,_i,1);
    }
    if (is_struct(_data[$ "held"]) && is_array(save_retired_recipe(_data.held.type))) {
        if (!save_migration_stack(_refund,_data.held)) return undefined;
        _data.held=undefined;
    }
    if (is_array(_data[$ "hotbar"])) {
        for (var _i=0;_i<array_length(_data.hotbar);_i++) {
            if (is_array(save_retired_recipe(_data.hotbar[_i]))) {
                _data.hotbar[_i]="";
                _refund.changed=true;
            }
        }
    }

    // Restitui a construção, seus estoques, combustível e módulos; limpa itens obsoletos das máquinas restantes.
    if (is_array(_data[$ "buildings"])) {
        for (var _i=array_length(_data.buildings)-1;_i>=0;_i--) {
            var _machine=_data.buildings[_i];
            var _kind=string_delete(_machine.kind,1,4);
            var _retired=is_array(save_retired_recipe(_kind));
            if (_retired && !save_migration_credit(_refund,_kind,1)) return undefined;
            var _fields=["input_slots","output_slots"];
            for (var _j=0;_j<array_length(_fields);_j++) {
                var _slots=_machine[$ _fields[_j]];
                if (!is_array(_slots)) continue;
                for (var _k=0;_k<array_length(_slots);_k++) {
                    var _entry=_slots[_k];
                    if (_entry==undefined) continue;
                    if (_retired || is_array(save_retired_recipe(_entry.type))) {
                        if (!save_migration_stack(_refund,_entry)) return undefined;
                        _slots[_k]=undefined;
                    }
                }
                _machine[$ _fields[_j]]=_slots;
            }
            var _fuel=_machine[$ "fuel_slot"];
            if (is_struct(_fuel) && (_retired || is_array(save_retired_recipe(_fuel.type)))) {
                if (!save_migration_stack(_refund,_fuel)) return undefined;
                _machine.fuel_slot=undefined;
            }
            var _belt=_machine[$ "belt_item"];
            if (is_string(_belt) && _belt!="" && (_retired || is_array(save_retired_recipe(_belt)))) {
                if (!save_migration_credit(_refund,_belt,1)) return undefined;
                _machine.belt_item="";
            }
            if (_retired) {
                // Usa a mesma tabela histórica da desmontagem de módulos antigos.
                var _levels=["module_speed","module_efficiency"];
                var _materials=[["gear","bearing","memory","data_core"],["ceramic","sensor","memory","data_core"]];
                for (var _j=0;_j<2;_j++) {
                    var _level=_machine[$ _levels[_j]];
                    if (_level==undefined) continue;
                    if (!is_real(_level) || _level<0 || _level>12 || floor(_level)!=_level) return undefined;
                    for (var _k=0;_k<_level;_k++) {
                        if (!save_migration_credit(_refund,_materials[_j][floor(_k/3)],2+(_k mod 3))) return undefined;
                    }
                }
                if (is_array(_machine[$ "installed_modules"])) {
                    for (var _j=0;_j<array_length(_machine.installed_modules);_j++) {
                        var _tier=_machine.installed_modules[_j];
                        if (_tier>0 && !save_migration_credit(_refund,scr_module_item(_j,_tier),1)) return undefined;
                    }
                }
                array_delete(_data.buildings,_i,1);
            } else {
                var _filters=["filter_type","export_filter","deposit_last_type","last_crop"];
                for (var _j=0;_j<array_length(_filters);_j++) {
                    if (is_array(save_retired_recipe(_machine[$ _filters[_j]]))) _machine[$ _filters[_j]]="";
                }
            }
        }
    }

    // Drops antigos guardam o tipo do item e, em alguns saves, apenas o nome do objeto.
    for (var _i=array_length(_data.drops)-1;_i>=0;_i--) {
        var _drop=_data.drops[_i];
        var _type=_drop[$ "item_type"];
        if (!is_array(save_retired_recipe(_type))) _type=string_delete(_drop.kind,1,9);
        if (!is_array(save_retired_recipe(_type))) continue;
        if (!save_migration_credit(_refund,_type,1)) return undefined;
        array_delete(_data.drops,_i,1);
    }

    // Cancela pedidos inteiros que envolvem máquinas retiradas, devolvendo o pool uma única vez.
    var _orders=_data[$ "craft_orders"];
    var _queue=_data[$ "craft_queue"];
    var _cancel={};
    if (is_struct(_orders)) {
        var _ids=variable_struct_get_names(_orders);
        for (var _i=0;_i<array_length(_ids);_i++) {
            var _order=_orders[$ _ids[_i]];
            if (is_array(save_retired_recipe(_order[$ "product"]))) _cancel[$ _ids[_i]]=true;
            var _keys=variable_struct_get_names(_order.pool);
            for (var _j=0;_j<array_length(_keys);_j++) {
                if (is_array(save_retired_recipe(_keys[_j]))) _cancel[$ _ids[_i]]=true;
            }
        }
    }
    if (is_array(_queue)) {
        for (var _i=0;_i<array_length(_queue);_i++) {
            var _job=_queue[_i];
            var _order_id=_job[$ "order_id"];
            var _affected=is_array(save_retired_recipe(_job.type));
            if (is_array(_job[$ "reserved_cost"])) {
                for (var _j=0;_j<array_length(_job.reserved_cost);_j++) {
                    if (is_array(save_retired_recipe(_job.reserved_cost[_j].type))) _affected=true;
                }
            }
            if (_affected && is_string(_order_id)) _cancel[$ _order_id]=true;
        }
        for (var _i=array_length(_queue)-1;_i>=0;_i--) {
            var _job=_queue[_i];
            var _order_id=_job[$ "order_id"];
            if (is_string(_order_id)) {
                if (_cancel[$ _order_id]==true) array_delete(_queue,_i,1);
                continue;
            }
            var _affected=is_array(save_retired_recipe(_job.type));
            var _costs=_job[$ "reserved_cost"];
            if (is_array(_costs)) {
                for (var _j=0;_j<array_length(_costs);_j++) {
                    if (is_array(save_retired_recipe(_costs[_j].type))) _affected=true;
                }
            }
            if (!_affected) continue;
            if (!is_array(_costs)) _costs=save_retired_recipe(_job.type);
            if (!is_array(_costs)) return undefined;
            for (var _j=0;_j<array_length(_costs);_j++) {
                if (!save_migration_credit(_refund,_costs[_j].type,_costs[_j].qty*_job.qty)) return undefined;
            }
            _refund.changed=true;
            array_delete(_queue,_i,1);
        }
        _data.craft_queue=_queue;
    }
    if (is_struct(_orders)) {
        var _ids=variable_struct_get_names(_cancel);
        for (var _i=0;_i<array_length(_ids);_i++) {
            var _order=_orders[$ _ids[_i]];
            if (!is_struct(_order)) return undefined;
            var _keys=variable_struct_get_names(_order.pool);
            for (var _j=0;_j<array_length(_keys);_j++) {
                if (!save_migration_credit(_refund,_keys[_j],_order.pool[$ _keys[_j]])) return undefined;
            }
            variable_struct_remove(_orders,_ids[_i]);
            _refund.changed=true;
        }
        _data.craft_orders=_orders;
    }

    // Pesquisa histórica: somente entregas parciais, pois etapas e contratos concluídos já pagaram moedas.
    var _game=_data[$ "game"];
    if (is_struct(_game) && is_struct(_game[$ "research_delivered"])) {
        var _programs=[
            {key:"production",items:["plank","iron_plate","component","motor","processor","server","supercomputer","sensor","memory","data_core"]},
            {key:"fuel",items:["charcoal","ore_coal","copper_wire","circuit","processor","server","supercomputer","sensor","memory","data_core"]},
            {key:"belts",items:["stone","iron_wire","copper_plate","motor","circuit","server","supercomputer","sensor","memory","data_core"]},
            {key:"extraction",items:["stone","bar_iron","bar_copper","component","motor","processor","supercomputer","sensor","memory","data_core"]},
            {key:"craft",items:["log","plank","iron_plate","component","circuit","server","supercomputer","sensor","memory","data_core"]},
            {key:"nature",items:["log","plank","charcoal","copper_plate","motor","processor","supercomputer","sensor","memory","data_core"]}
        ];
        for (var _i=0;_i<array_length(_programs);_i++) {
            var _program=_programs[_i];
            var _qty=_game.research_delivered[$ _program.key];
            if (_qty==undefined || _qty==0) continue;
            var _levels=_game[$ "research_levels"];
            var _level=is_struct(_levels)?_levels[$ _program.key]:undefined;
            if (_level==undefined) _level=0;
            if (!is_real(_level) || _level<0 || floor(_level)!=_level) return undefined;
            var _phase=min(_level,array_length(_program.items)-1);
            if (!save_migration_credit(_refund,_program.items[_phase],_qty)) return undefined;
            _data.retired_research_notice=true;
        }
        variable_struct_remove(_game,"research_delivered");
        variable_struct_remove(_game,"research_levels");
    }

    // Preenche pilhas e slots livres; cada excedente vira um drop junto do jogador.
    var _occupied=array_create(80,false);
    for (var _i=0;_i<array_length(_data.inventory);_i++) {
        var _slot=_data.inventory[_i].slot;
        if (_slot<0 || _slot>=80) return undefined;
        _occupied[_slot]=true;
    }
    var _keys=variable_struct_get_names(_refund.items);
    for (var _i=0;_i<array_length(_keys);_i++) {
        var _type=_keys[_i];
        var _left=_refund.items[$ _type];
        for (var _j=0;_j<array_length(_data.inventory) && _left>0;_j++) {
            var _entry=_data.inventory[_j];
            if (_entry.type!=_type) continue;
            var _amount=min(_left,ITEM_STACK_LIMIT-_entry.qty);
            _entry.qty+=_amount;
            _left-=_amount;
        }
        for (var _j=0;_j<80 && _left>0;_j++) {
            if (_occupied[_j]) continue;
            var _amount=min(_left,ITEM_STACK_LIMIT);
            array_push(_data.inventory,{slot:_j,type:_type,qty:_amount});
            _occupied[_j]=true;
            _left-=_amount;
        }
        for (var _j=0;_j<_left;_j++) {
            var _object_kind=(_type=="log" || _type=="plank")?"obj_log":"obj_stone";
            array_push(_data.drops,{kind:_object_kind,item_type:_type,x:_data.player.x,y:_data.player.y,attraction:false});
        }
    }
    _data.version=2;
    if (_refund.changed) _data.retired_machines_notice=true;
    return _data;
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
    var _validated=save_validate_data(_data);
    if (_validated==undefined) return false;
    var _path=save_slot_path();
    // Se o principal estiver corrompido, não o promova a backup sobre a cópia válida.
    var _preserve=file_exists(_path) && save_read_candidate(_path)==undefined && save_read_candidate(_path+".bak")!=undefined;
    return json_file_write(_path,_validated,_preserve);
}

/// Apaga somente o mundo ativo (fim de jogo) ou o slot explicitamente confirmado.
function save_delete(_slot = -1) {
    return json_file_delete(save_slot_path(_slot));
}

/// @desc Salva o jogo atual. Só funciona com o jogo rodando (não pausado nem em fim de jogo).
/// @returns {Bool} true se salvou
function save_game() {
    // Só o anfitrião salva o mundo cooperativo; o gancho guarda também os inventários dos convidados
    if (scr_lab_guest()) return false;
    var snapshot = save_capture_world();
    if (snapshot == undefined) return false;
    var _saved = save_write(snapshot);
    if (_saved && scr_lab_world_active() && variable_global_exists("lab_save_hook") && is_method(global.lab_save_hook)) global.lab_save_hook();
    return _saved;
}

// Captura somente o jogador indicado e copia as estruturas mutáveis do inventário.
function save_capture_personal(player, gui) {
    if (!instance_exists(player) || !instance_exists(gui)) return undefined;
    return variable_clone({
        player: { x: player.x, y: player.y, facing: player.image_xscale, frame: player.facing_frame },
        inventory: scr_inventory_occupied_slots(gui.inventory),
        hotbar: gui.hotbar,
        craft_queue: gui.craft_queue,
        craft_orders: gui.craft_orders,
        craft_next_order: gui.craft_next_order,
        held: gui.held
    });
}

// Captura sem escrita em disco. O formato v2 não inclui máquinas aposentadas.
function save_capture_world(_player = noone, _gui = noone) {
    var game = instance_find(obj_game, 0);
    var player = _player;
    var gui = _gui;
    if (player == noone) player = instance_find(obj_player, 0);
    if (gui == noone) gui = instance_find(obj_draw_GUI, 0);
    var spawner = noone;
    if (game!=noone) { var _starter=game.land_get(game.land_start_col,game.land_start_row); if (_starter!=undefined && _starter.spawner!=undefined) spawner=_starter.spawner; }

    // Precisa de todas as partes do jogo presentes
    if (!instance_exists(game) || !instance_exists(player) || !instance_exists(gui) || !instance_exists(spawner)) {
        return undefined;
    }

    // Não salva depois do fim de jogo nem com o mundo congelado (pausa)
    if (!game.world_ready || game.state != "playing") {
        return undefined;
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

    var personal = save_capture_personal(player, gui);
    if (personal == undefined) return undefined;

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
        island_spawners: game.land_save_spawners(),
        tiles: tiles,
        tile_frames: tile_frames,
        bridges: bridges,
        player: personal.player,
        game: { day: game.day, day_timer: game.day_timer, money: game.money, upgrade_levels:game.upgrade_levels, pending_upgrades:game.pending_upgrades, rerolled_today:game.rerolled_today, land_purchases:game.land_purchases, sales_total:game.sales_total, sales_units:game.sales_units, sales_by_family:game.sales_by_family, trade_credit:game.trade_credit, expedition_won:game.expedition_won, expedition_finish_day:game.expedition_finish_day, progress_events:game.progress_events, production_totals:game.production_totals, automated_units:game.automated_units, milestones:game.milestones, starting_scenario:game.starting_scenario, economy_mode:game.economy_mode, world_mods:game.world_mods, legacy_technology:game.legacy_technology, technology_legacy_day:game.technology_legacy_day, tech_unlocked:game.tech_unlocked },
        spawner: { spawn_timer: spawner.spawn_timer, jazidas_enabled: spawner.jazidas_enabled, spawns_without_jazida:spawner.spawns_without_jazida, wild_spawn_turn:spawner.wild_spawn_turn, wild_spawn_cursor:spawner.wild_spawn_cursor },
        inventory: personal.inventory,
        hotbar: personal.hotbar,
        craft_queue: personal.craft_queue,
        craft_orders: personal.craft_orders,
        craft_next_order: personal.craft_next_order,
        held: personal.held,
        sell_boxes_in_buildings: true,
        resources: resources,
        buildings: buildings,
        drops: drops
    };

    return variable_clone(data);
}

/// @desc Recria o mundo salvo: ilha, jogador, inventário, dia, dinheiro, recursos e itens.
/// Deve ser chamado com a sala já criada (o obj_island chama 1 frame depois do início).
/// @param {Struct} _data Dados lidos por save_read()
// Funções de restauração pessoal não criam recursos, máquinas nem terreno.
function save_apply_avatar(_data, player, _follow_camera = false) {
    if (instance_exists(player)) {
        player.x = _data.player.x;
        player.y = _data.player.y;
        player.image_xscale = _data.player.facing;
        if (variable_struct_exists(_data.player, "frame")) {
            player.facing_frame = _data.player.frame;
            player.image_index = _data.player.frame;
        }
    }

    if (_follow_camera) {
        // A câmera já começa no jogador, sem deslizar desde o ponto inicial
        var camera_object = instance_find(obj_camera, 0);
        if (instance_exists(camera_object) && instance_exists(player)) {
            camera_object.x = player.x;
            camera_object.y = player.y;
        }
    }
}

function save_apply_inventory(_data, gui) {
    if (instance_exists(gui)) {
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


}

function save_apply(_data) {
    // As estruturas entregues ao mundo passam a ser mutáveis durante a partida.
    _data = variable_clone(_data);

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

    // Jogador e câmera local, sem reconstrução adicional do mundo.
    var player = instance_find(obj_player, 0);
    save_apply_avatar(_data, player, true);

    // Dia, tempo restante do dia e dinheiro
    var game = instance_find(obj_game, 0);
    if (game != noone) {
        game.day = _data.game.day;
        game.day_timer = clamp(_data.game.day_timer,0,game.day_length);
        game.money = _data.game.money;
        // Saves anteriores à seleção de modo conservam a economia clássica.
        game.economy_mode = "classic";
        game.starting_scenario = "standard";
        game.world_mods = [];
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
        var fields = ["upgrade_levels","pending_upgrades","rerolled_today","land_purchases","sales_total","sales_units","sales_by_family","trade_credit","expedition_won","expedition_finish_day","progress_events","production_totals","automated_units","milestones","starting_scenario","economy_mode"];
        for (var j = 0; j < array_length(fields); j++) {
            if (variable_struct_exists(_data.game,fields[j])) variable_instance_set(game,fields[j],_data.game[$ fields[j]]);
        }
        if (!is_struct(game.sales_by_family)) game.sales_by_family={};
        if (!is_struct(game.progress_events)) game.progress_events={};
        if (!is_real(game.expedition_finish_day)) game.expedition_finish_day=0;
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
        // Modificadores de mundo: só chaves conhecidas, sem repetição.
        var _saved_mods=_data.game[$ "world_mods"];
        game.world_mods=[];
        if (is_array(_saved_mods)) {
            var _known=world_mod_catalog();
            for (var _k=0;_k<array_length(_known);_k++) if (array_contains(_saved_mods,_known[_k].key)) array_push(game.world_mods,_known[_k].key);
        }
    }

    var gui = instance_find(obj_draw_GUI, 0);
    save_apply_inventory(_data, gui);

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
            if (building.item_type=="cabana_extracao" && array_length(building.input_slots)>0 && building.input_slots[0]!=undefined && building.input_slots[0].qty>building.worker_limit()) {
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
    if (_data[$ "retired_machines_notice"]==true && instance_exists(game)) {
        game.show_notice(_data[$ "retired_research_notice"]==true?"Máquinas aposentadas e pesquisas foram devolvidas como materiais.":"Máquinas aposentadas foram devolvidas como materiais.");
    } else if (_data[$ "retired_research_notice"]==true && instance_exists(game)) {
        game.show_notice("Materiais de pesquisas antigas devolvidos.");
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
        if (!json_file_delete(json_file_profile_path(PROFILE_FILE))) return false;
    } catch (_delete_error) { return false; }
    global.automation_profile={best_day:1,achievements:{},statistics:{days_played:0,best_day:0,max_money:0},coop_statistics:{days_played:0,best_day:0,max_money:0}};
    global.active_save_slot=1;
    global.continue_game=false;
    global.save_menu_error="";
    global.start_scenario="standard";
    global.start_economy="classic";
    global.start_mods=[];
    return true;
}
function profile_init() {
    if (variable_global_exists("automation_profile")) return;
    global.automation_profile = {best_day:1,achievements:{},statistics:{days_played:0,best_day:0,max_money:0},coop_statistics:{days_played:0,best_day:0,max_money:0}};
    var data = json_file_read(json_file_profile_path(PROFILE_FILE));
    if (!is_struct(data)) return;
    if (is_real(data[$ "best_day"])) global.automation_profile.best_day = max(1,data.best_day);
    if (is_struct(data[$ "achievements"])) global.automation_profile.achievements = data.achievements;
    var _stats=data[$ "statistics"];
    if(is_struct(_stats)){
        var _keys=["days_played","best_day","max_money"];
        for(var _j=0;_j<array_length(_keys);_j++){var _n=_stats[$ _keys[_j]];if(is_real(_n)&&_n>=0)global.automation_profile.statistics[$ _keys[_j]]=floor(_n);}
    }
    // Recordes das partidas online, separados dos recordes do jogo solo
    var _coop=data[$ "coop_statistics"];
    if(is_struct(_coop)){
        var _coop_keys=["days_played","best_day","max_money"];
        for(var _j=0;_j<array_length(_coop_keys);_j++){var _c=_coop[$ _coop_keys[_j]];if(is_real(_c)&&_c>=0)global.automation_profile.coop_statistics[$ _coop_keys[_j]]=floor(_c);}
    }
    global.automation_profile.statistics.best_day=max(global.automation_profile.statistics.best_day,global.automation_profile.best_day);
    // Retira conquistas antigas de produção por item; demais conquistas continuam intactas.
    var _achievements=global.automation_profile.achievements;
    var _keys=variable_struct_get_names(_achievements);
    for (var _i=0;_i<array_length(_keys);_i++) {
        var _key=_keys[_i];
        if (string_pos("prod_",_key)==1 || array_contains(["first_plank","first_iron","first_component","first_motor","first_server","first_supercomputer","biological"],_key)) {
            variable_struct_remove(_achievements,_key);
        }
    }
}
function profile_record_stats(_day,_money,_completed=false) {
    profile_init();
    // Em partida online os recordes vão para a coluna do multiplayer
    var _s=scr_lab_world_active()?global.automation_profile.coop_statistics:global.automation_profile.statistics;
    var _changed=_day>_s.best_day||_money>_s.max_money||_completed;
    _s.best_day=max(_s.best_day,_day);_s.max_money=max(_s.max_money,_money);
    if(_completed)_s.days_played+=1;
    return _changed;
}
function profile_save() {
    profile_init();
    json_file_write(json_file_profile_path(PROFILE_FILE),global.automation_profile);
}
function profile_has(_key) {
    profile_init();
    return global.automation_profile.achievements[$ _key] == true;
}
function profile_unlock(_key) {
    profile_init();
    if (profile_has(_key)) return false;
    global.automation_profile.achievements[$ _key] = true;
    // No online o anfitrião repassa o que desbloqueou aos convidados
    if (variable_global_exists("lab_session_unlocks") && is_array(global.lab_session_unlocks)) array_push(global.lab_session_unlocks, _key);
    return true;
}
// Metaprogressão de perfil: contagem apenas das conquistas que existem no catálogo.
function profile_achievement_count() {
    profile_init();
    var _catalog=profile_catalog();
    var _count=0;
    for (var _i=0;_i<array_length(_catalog);_i++) if (global.automation_profile.achievements[$ _catalog[_i].key]==true) _count++;
    return _count;
}
// Os mesmos patamares valem para as opções iniciais equivalentes e os biomas adquiridos.
function profile_island_requirement(_kind) {
    switch (_kind) {
        case "forest": return 10;
        case "stone":
        case "mineral": return 25;
        case "fertile":
        case "plants": return 50;
        case "fauna": return 75;
        case "highlands": return 100;
    }
    return 0; // standard e mixed
}
function profile_island_unlocked(_kind,_count=undefined) {
    var _need=profile_island_requirement(_kind);
    if (_need==0) return true;
    if (_count==undefined) _count=profile_achievement_count();
    return _count>=_need;
}
// Só desbloqueia a possibilidade de sorteio; requisitos tecnológicos e limites continuam.
function profile_upgrade_rewards() {
    static _rules=[
        {upgrade:"spec_eff_wood",achievement:"planted",name:"Aproveitamento da madeira"},
        {upgrade:"spec_market_wood",achievement:"market_wood_100",name:"Mercado madeireiro"},
        {upgrade:"spec_eff_mineral",achievement:"deposit_exhausted",name:"Fornos isolados"},
        {upgrade:"spec_market_mineral",achievement:"market_mineral_100",name:"Mercado mineral"},
        {upgrade:"spec_market_farm",achievement:"market_farm_100",name:"Mercado agrícola"},
        {upgrade:"spec_eff_fauna",achievement:"helper_food",name:"Nutrição eficiente"},
        {upgrade:"spec_market_fauna",achievement:"market_fauna_100",name:"Mercado agropecuário"},
        {upgrade:"spec_eff_industry",achievement:"grid_first",name:"Processos eficientes"},
        {upgrade:"spec_market_industry",achievement:"market_industry_100",name:"Exportação industrial"},
        {upgrade:"spec_storage",achievement:"reserve_export",name:"Armazéns ampliados"},
        {upgrade:"spec_export",achievement:"automation",name:"Rede comercial"},
        {upgrade:"spec_maintenance",achievement:"station_repair",name:"Manutenção de precisão"},
        {upgrade:"recycling",achievement:"research_mechanics",name:"Reciclagem"},
        {upgrade:"ore_sort",achievement:"market_mineral_100",name:"Triagem mineral"},
        {upgrade:"crop_rotation",achievement:"crop_diversity",name:"Rotação de culturas"},
        {upgrade:"worker_roles",achievement:"helper_gather",name:"Treinamento de funções"},
        {upgrade:"worker_repair",achievement:"helper_transport",name:"Ajudantes de manutenção"},
        {upgrade:"demand_routes",achievement:"filter_route",name:"Logística por demanda"},
        {upgrade:"bulk_transfer",achievement:"direct_transfer",name:"Transferência em lote"}
    ];
    return _rules;
}
function profile_upgrade_unlocked(_key) {
    var _rules=profile_upgrade_rewards();
    for (var _i=0;_i<array_length(_rules);_i++) if (_rules[_i].upgrade==_key) return profile_has(_rules[_i].achievement);
    return true;
}
function profile_reward_text(_achievement) {
    var _rules=profile_upgrade_rewards();
    var _text="";
    for (var _i=0;_i<array_length(_rules);_i++) {
        if (_rules[_i].achievement!=_achievement) continue;
        _text+=(_text==""?"":" / ")+_rules[_i].name;
    }
    return _text;
}

function profile_catalog() {
    static _catalog=undefined;
    if (_catalog!=undefined) return _catalog;
    _catalog=[
        // Conquistas de estilo de jogo: surpresas e restrições em vez de listas de tarefas ("secret" mostra só uma pista até desbloquear)
        {key:"tax_edge",name:"Na corda bamba",hint:"Pagar um imposto sobrando 1 moeda ou menos",clue:"Alguns impostos são pagos com muito pouca folga.",secret:true,category:"Estilo",metric:"event",target:"tax_edge",goal:1},
        {key:"tax_rich",name:"Banco central",hint:"Pagar um imposto com dez vezes o valor no cofre (a partir do dia 5)",category:"Estilo",metric:"event",target:"tax_rich",goal:1},
        {key:"big_sale",name:"Queima de estoque",hint:"Vender 500 moedas ou mais de uma só vez",clue:"Uma venda grande chama atenção.",secret:true,category:"Estilo",metric:"event",target:"big_sale",goal:1},
        {key:"no_tech",name:"Idade da pedra",hint:"Completar 8 dias sem pesquisar nenhuma tecnologia",clue:"Dá para viver sem a ciência. Por um tempo.",secret:true,category:"Estilo",metric:"challenge",target:"no_tech",goal:8},
        {key:"one_basket",name:"Todos os ovos na mesma cesta",hint:"Vender 2000 moedas em um só setor e quase nada nos outros",clue:"Especialização extrema rende uma história.",secret:true,category:"Estilo",metric:"challenge",target:"one_basket",goal:1},
        {key:"noodles",name:"Macarrão logístico",hint:"Ter 100 esteiras no mundo ao mesmo tempo",category:"Estilo",metric:"build",target:"obj_esteira",goal:100},
        {key:"evolution_first",name:"Mais que a soma das partes",hint:"Escolher uma evolução (combine melhorias até ela aparecer)",category:"Estilo",metric:"event",target:"evolution",goal:1},
        {key:"evolution_three",name:"Sinergia total",hint:"Ter três evoluções na mesma partida",category:"Estilo",metric:"state",target:"evolutions",goal:3},
        {key:"techs_15",name:"Biblioteca da ilha",hint:"Pesquisar 15 tecnologias na mesma partida",category:"Estilo",metric:"challenge",target:"techs_15",goal:1},
        {key:"survive_classic30",name:"Veterano da ilha",hint:"Completar 30 dias no modo Clássico",category:"Estilo",metric:"survival",target:"classic",goal:30},
        {key:"five_days",name:"Colônia estável",hint:"Completar cinco dias"},
        {key:"land",name:"Explorador",hint:"Comprar três lotes"},
        {key:"automation",name:"Comércio automático",hint:"Vender 100 itens automaticamente"},
{key:"market_wood_100",name:"Comércio: Madeira I",hint:"Vender 100 moedas em madeira (valor base)",category:"Madeira",metric:"market",target:"wood",goal:100},
{key:"market_wood_1000",name:"Comércio: Madeira II",hint:"Vender 1000 moedas em madeira (valor base)",category:"Madeira",metric:"market",target:"wood",goal:1000},
{key:"market_wood_5000",name:"Comércio: Madeira III",hint:"Vender 5000 moedas em madeira (valor base)",category:"Madeira",metric:"market",target:"wood",goal:5000},
{key:"market_mineral_100",name:"Comércio: Mineração I",hint:"Vender 100 moedas em mineração (valor base)",category:"Mineração",metric:"market",target:"mineral",goal:100},
{key:"market_mineral_1000",name:"Comércio: Mineração II",hint:"Vender 1000 moedas em mineração (valor base)",category:"Mineração",metric:"market",target:"mineral",goal:1000},
{key:"market_mineral_5000",name:"Comércio: Mineração III",hint:"Vender 5000 moedas em mineração (valor base)",category:"Mineração",metric:"market",target:"mineral",goal:5000},
{key:"market_farm_100",name:"Comércio: Agricultura I",hint:"Vender 100 moedas em agricultura (valor base)",category:"Agricultura",metric:"market",target:"farm",goal:100},
{key:"market_farm_1000",name:"Comércio: Agricultura II",hint:"Vender 1000 moedas em agricultura (valor base)",category:"Agricultura",metric:"market",target:"farm",goal:1000},
{key:"market_farm_5000",name:"Comércio: Agricultura III",hint:"Vender 5000 moedas em agricultura (valor base)",category:"Agricultura",metric:"market",target:"farm",goal:5000},
{key:"market_fauna_100",name:"Comércio: Fauna I",hint:"Vender 100 moedas em fauna (valor base)",category:"Fauna",metric:"market",target:"fauna",goal:100},
{key:"market_fauna_1000",name:"Comércio: Fauna II",hint:"Vender 1000 moedas em fauna (valor base)",category:"Fauna",metric:"market",target:"fauna",goal:1000},
{key:"market_fauna_5000",name:"Comércio: Fauna III",hint:"Vender 5000 moedas em fauna (valor base)",category:"Fauna",metric:"market",target:"fauna",goal:5000},
{key:"market_industry_100",name:"Comércio: Indústria I",hint:"Vender 100 moedas em indústria (valor base)",category:"Indústria",metric:"market",target:"industry",goal:100},
{key:"market_industry_1000",name:"Comércio: Indústria II",hint:"Vender 1000 moedas em indústria (valor base)",category:"Indústria",metric:"market",target:"industry",goal:1000},
{key:"market_industry_5000",name:"Comércio: Indústria III",hint:"Vender 5000 moedas em indústria (valor base)",category:"Indústria",metric:"market",target:"industry",goal:5000},
{key:"survive_light",name:"Sobrevivente Leve I",hint:"Completar 10 dias no modo Leve",category:"Expedição",metric:"survival",target:"free",goal:10},
{key:"survive_classic",name:"Sobrevivente Clássico I",hint:"Completar 10 dias no modo Clássico",category:"Expedição",metric:"survival",target:"classic",goal:10},
{key:"survive_industry",name:"Sobrevivente Industrial I",hint:"Completar 10 dias no modo Industrial",category:"Expedição",metric:"survival",target:"industry",goal:10},
{key:"survive_light20",name:"Sobrevivente Leve II",hint:"Completar 20 dias no modo Leve",category:"Expedição",metric:"survival",target:"free",goal:20},
{key:"survive_classic20",name:"Sobrevivente Clássico II",hint:"Completar 20 dias no modo Clássico",category:"Expedição",metric:"survival",target:"classic",goal:20},
{key:"survive_industry20",name:"Sobrevivente Industrial II",hint:"Completar 20 dias no modo Industrial",category:"Expedição",metric:"survival",target:"industry",goal:20},
{key:"auto_250",name:"Exportador I",hint:"Vender 250 itens automaticamente",category:"Logística",metric:"auto",target:"",goal:250},
{key:"auto_1000",name:"Exportador II",hint:"Vender 1000 itens automaticamente",category:"Logística",metric:"auto",target:"",goal:1000},
{key:"auto_5000",name:"Exportador III",hint:"Vender 5000 itens automaticamente",category:"Logística",metric:"auto",target:"",goal:5000},
{key:"territory_5",name:"Arquipélago I",hint:"Comprar 5 lotes",category:"Expedição",metric:"land",target:"",goal:5},
{key:"territory_10",name:"Arquipélago II",hint:"Comprar 10 lotes",category:"Expedição",metric:"land",target:"",goal:10},
{key:"territory_20",name:"Arquipélago III",hint:"Comprar 20 lotes",category:"Expedição",metric:"land",target:"",goal:20},
{key:"built_workers",name:"Colônia de ajudantes",hint:"Manter 3 cabanas no mundo",category:"Construção",metric:"build",target:"obj_cabana_extracao",goal:3},
{key:"built_farms",name:"Vale cultivado",hint:"Manter 5 plantações no mundo",category:"Construção",metric:"build",target:"obj_plantacao",goal:5},
{key:"built_pens",name:"Fazenda estabelecida",hint:"Manter 3 currais no mundo",category:"Construção",metric:"build",target:"obj_curral",goal:3},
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
{key:"no_industry",name:"Economia rural",hint:"Completar 8 dias, vender 500 em agricultura/fauna, sem Mineração",category:"Especialização",metric:"rural",target:"",goal:8},
{key:"autonomous",name:"Exportação autônoma",hint:"Vender 1000 itens; pelo menos 90% automaticamente",category:"Logística",metric:"auto_share",target:"",goal:1000}
,
{key:"biome_forest",name:"Entre copas",hint:"Adquirir uma ilha de floresta",category:"Exploração",metric:"state",target:"owned_forest",goal:1},
{key:"biome_mineral",name:"Sob a superfície",hint:"Adquirir uma ilha mineral",category:"Exploração",metric:"state",target:"owned_mineral",goal:1},
{key:"biome_plants",name:"Terra fértil",hint:"Adquirir uma ilha de plantas",category:"Exploração",metric:"state",target:"owned_plants",goal:1},
{key:"biome_fauna",name:"Santuário insular",hint:"Adquirir uma ilha de fauna",category:"Exploração",metric:"state",target:"owned_fauna",goal:1},
{key:"biomes_all",name:"Quatro horizontes",hint:"Possuir os quatro biomas especializados",category:"Exploração",metric:"state",target:"biomes",goal:4},
{key:"bridge_first",name:"Além da margem",hint:"Conectar a ilha inicial a outra por pontes",category:"Exploração",metric:"state",target:"connected",goal:2},
{key:"bridge_network",name:"Arquipélago unido I",hint:"Conectar quatro ilhas à inicial",category:"Exploração",metric:"state",target:"connected",goal:4},
{key:"bridge_network2",name:"Arquipélago unido II",hint:"Conectar oito ilhas à inicial",category:"Exploração",metric:"state",target:"connected",goal:8},
{key:"factory_islands",name:"Além da oficina",hint:"Ter produzido em máquinas de duas ilhas",category:"Exploração",metric:"state",target:"productive_islands",goal:2},
{key:"factory_islands2",name:"Economia insular",hint:"Ter produzido em máquinas de quatro ilhas",category:"Exploração",metric:"state",target:"productive_islands",goal:4},
{key:"full_biomes",name:"A natureza tem espaço",hint:"Ocupar todas as vagas naturais em três ilhas",category:"Exploração",metric:"state",target:"full_islands",goal:3},
{key:"abundance",name:"Terra abundante",hint:"Alcançar oito vagas naturais por ilha",category:"Exploração",metric:"state",target:"capacity",goal:8},
{key:"spawn_forest",name:"Renovação florestal",hint:"Gerar recurso natural em uma floresta",category:"Exploração",metric:"event",target:"spawn_forest",goal:1},
{key:"spawn_mineral",name:"Riqueza subterrânea",hint:"Gerar recurso natural em ilha mineral",category:"Exploração",metric:"event",target:"spawn_mineral",goal:1},
{key:"spawn_plants",name:"Solo vivo",hint:"Gerar recurso natural em ilha de plantas",category:"Exploração",metric:"event",target:"spawn_plants",goal:1},
{key:"spawn_fauna",name:"Refúgio selvagem",hint:"Gerar fauna em ilha especializada",category:"Exploração",metric:"event",target:"spawn_fauna",goal:1},
{key:"planted",name:"Raízes do futuro",hint:"Replantar automaticamente uma árvore",category:"Madeira",metric:"event",target:"planted",goal:1},
{key:"renewable_harvest",name:"Ciclo fechado",hint:"Colher automaticamente uma árvore replantada",category:"Madeira",metric:"event",target:"renewable_harvest",goal:1},
{key:"prospecting",name:"Segunda vida da jazida",hint:"Renovar uma jazida por prospecção",category:"Mineração",metric:"event",target:"prospecting",goal:1},
{key:"deposit_exhausted",name:"Até a última reserva",hint:"Esgotar uma jazida com um extrator",category:"Mineração",metric:"event",target:"deposit_exhausted",goal:1},
{key:"alt_first",name:"Pensar diferente",hint:"Concluir uma receita alternativa",category:"Engenharia",metric:"event",target:"alternate",goal:1},
{key:"alt_recycle",name:"Nada se perde",hint:"Concluir uma receita de reciclagem",category:"Engenharia",metric:"event",target:"recycling",goal:1},
{key:"alt_sort",name:"Mineração inteligente",hint:"Concluir receita de triagem ou fundição em lote",category:"Engenharia",metric:"event",target:"ore_sort",goal:1},
{key:"alt_bio",name:"Entre dois mundos",hint:"Concluir uma receita de bioindústria",category:"Engenharia",metric:"event",target:"bio_industry",goal:1},
{key:"station_repair",name:"Fábrica que se cuida",hint:"Realizar reparo com estação de manutenção",category:"Engenharia",metric:"event",target:"station_repair",goal:1},
{key:"machine_upgrade",name:"Evolução sem demolição",hint:"Substituir uma máquina por outra superior",category:"Engenharia",metric:"event",target:"machine_upgrade",goal:1},
{key:"alt_all",name:"Engenheiro versátil",hint:"Usar quatro famílias de receitas alternativas",category:"Engenharia",metric:"state",target:"alt_families",goal:4},
{key:"module_first",name:"Personalização",hint:"Instalar um módulo em uma máquina",category:"Engenharia",metric:"state",target:"module_max",goal:1},
{key:"module_maxed",name:"Obra-prima mecânica",hint:"Instalar um módulo de nível IV",category:"Engenharia",metric:"state",target:"module_max",goal:4},
{key:"module_triple",name:"Máquina sob medida",hint:"Equipar os três tipos de módulos na mesma máquina",category:"Engenharia",metric:"state",target:"module_triple",goal:1},
{key:"module_perfect",name:"Engenharia de excelência",hint:"Equipar três módulos de nível IV na mesma máquina",category:"Engenharia",metric:"state",target:"module_perfect",goal:1},
{key:"factory_diverse",name:"Complexo integrado",hint:"Ter máquinas produtivas em quatro setores",category:"Engenharia",metric:"state",target:"productive_families",goal:4},
{key:"factory_all",name:"Economia completa",hint:"Ter máquinas produtivas nos cinco setores",category:"Engenharia",metric:"state",target:"productive_families",goal:5},
{key:"factory_parallel",name:"Fábrica em marcha I",hint:"Manter cinco máquinas produtivas em operação simultânea",category:"Engenharia",metric:"state",target:"working",goal:5},
{key:"factory_parallel2",name:"Fábrica em marcha II",hint:"Manter quinze máquinas produtivas em operação simultânea",category:"Engenharia",metric:"state",target:"working",goal:15},
{key:"alt_food",name:"Sabores da ilha",hint:"Concluir uma receita culinária alternativa",category:"Agricultura",metric:"event",target:"food_variety",goal:1},
{key:"rotation",name:"Terra em equilíbrio",hint:"Colher uma cultura com bônus de rotação",category:"Agricultura",metric:"event",target:"rotation",goal:1},
{key:"crop_diversity",name:"Policultura",hint:"Colher três tipos de cultura diferentes",category:"Agricultura",metric:"state",target:"crop_diversity",goal:3},
{key:"helper_gather",name:"Mãos que ajudam",hint:"Concluir uma coleta com macacos",category:"Fauna",metric:"event",target:"helper_gather",goal:1},
{key:"helper_tools",name:"Aprendizado prático",hint:"Coletar com macaco equipado com ferramenta",category:"Fauna",metric:"event",target:"helper_tools",goal:1},
{key:"helper_depot",name:"Entrega organizada",hint:"Macaco entrega recurso diretamente a depósito",category:"Fauna",metric:"event",target:"helper_depot",goal:1},
{key:"helper_machine",name:"Parceiro de fábrica",hint:"Macaco entrega recurso diretamente a máquina",category:"Fauna",metric:"event",target:"helper_machine",goal:1},
{key:"helper_food",name:"Equipe autossuficiente",hint:"Uma cabana busca alimento automaticamente",category:"Fauna",metric:"event",target:"helper_food",goal:1},
{key:"helper_transport",name:"Divisão de trabalho",hint:"Macaco transporta carga entre construções",category:"Fauna",metric:"event",target:"helper_transport",goal:1},
{key:"helper_repair",name:"Mãos habilidosas",hint:"Macaco executa um reparo",category:"Fauna",metric:"event",target:"helper_repair",goal:1},
{key:"pen_diversity",name:"Fazenda integrada",hint:"Manter três espécies em currais que já produziram",category:"Fauna",metric:"state",target:"pen_species",goal:3},
{key:"helper_full",name:"A equipe completa",hint:"Manter uma cabana com cinco ajudantes",category:"Fauna",metric:"state",target:"largest_hut",goal:5},
{key:"helper_specialists",name:"Especialistas em ação",hint:"Manter as três funções em uma cabana",category:"Fauna",metric:"state",target:"all_roles",goal:1},
{key:"helper_colony",name:"A força da comunidade",hint:"Manter dez macacos distribuídos por cabanas",category:"Fauna",metric:"state",target:"workers",goal:10},
{key:"belt_transfer",name:"Primeiro fluxo",hint:"Transportar carga entre esteiras",category:"Logística",metric:"event",target:"belt_transfer",goal:1},
{key:"direct_transfer",name:"Sem intermediários",hint:"Realizar transferência direta entre construções",category:"Logística",metric:"event",target:"direct_transfer",goal:1},
{key:"bridge_cargo",name:"Ponte comercial",hint:"Transportar carga em uma esteira sobre ponte",category:"Logística",metric:"event",target:"bridge_cargo",goal:1},
{key:"filter_route",name:"Cada coisa em seu lugar",hint:"Transportar carga por divisor com filtro",category:"Logística",metric:"event",target:"filter_route",goal:1},
{key:"demand_route",name:"Ajuste fino",hint:"Transportar carga por divisor em modo demanda",category:"Logística",metric:"event",target:"demand_route",goal:1},
{key:"merge_route",name:"Rios que convergem",hint:"Transportar carga por um unificador",category:"Logística",metric:"event",target:"merge_route",goal:1},
{key:"reserve_export",name:"Estoque protegido",hint:"Exportar de depósito com reserva configurada",category:"Logística",metric:"event",target:"reserve_export",goal:1},
{key:"bulk_delivery",name:"Carga consolidada",hint:"Transferir três itens em uma mesma operação",category:"Logística",metric:"event",target:"bulk_three",goal:1},
{key:"express_flow",name:"Via expressa",hint:"Transportar carga em esteira expressa",category:"Logística",metric:"event",target:"express_flow",goal:1},
{key:"fast_flow",name:"Fluxo acelerado",hint:"Transportar carga em esteira rápida",category:"Logística",metric:"event",target:"fast_flow",goal:1},
{key:"grid_first",name:"Acenda a fábrica",hint:"Abastecer uma máquina pela rede elétrica",category:"Energia",metric:"event",target:"grid",goal:1},
{key:"solar_first",name:"Energia do céu",hint:"Abastecer uma máquina com energia solar",category:"Energia",metric:"event",target:"solar",goal:1},
{key:"battery_charge",name:"Guardar o sol",hint:"Armazenar energia solar em acumulador",category:"Energia",metric:"event",target:"battery_charge",goal:1},
{key:"battery_use",name:"Depois do pôr do sol",hint:"Usar acumulador quando não há geração solar",category:"Energia",metric:"event",target:"battery_night",goal:1},
{key:"electric_factory",name:"Era elétrica",hint:"Concluir ciclo em máquina exclusivamente elétrica",category:"Energia",metric:"event",target:"electric_factory",goal:1},
{key:"grid_four",name:"Rede em expansão",hint:"Alimentar quatro máquinas pela rede simultaneamente",category:"Energia",metric:"state",target:"grid_consumers",goal:4},
{key:"grid_eight",name:"Energize o arquipélago",hint:"Alimentar oito máquinas pela rede simultaneamente",category:"Energia",metric:"state",target:"grid_consumers",goal:8},
{key:"tax_own",name:"Sem incentivos",hint:"Completar dez dias sem redução tributária",category:"Desafio",metric:"challenge",target:"no_tax",goal:10},
{key:"compact_colony",name:"Pequena ilha, grande economia",hint:"Completar oito dias sem comprar ilhas",category:"Desafio",metric:"challenge",target:"compact",goal:8},
{key:"auto_only",name:"Mãos livres",hint:"Completar cinco dias sem vendas manuais, com 100 vendas automáticas",category:"Desafio",metric:"challenge",target:"auto_only",goal:5},
{key:"rural_victory",name:"Outra revolução",hint:"Concluir expedição agrícola ou de fauna sem Mineração",category:"Desafio",metric:"challenge",target:"rural_win",goal:1},
{key:"early_victory",name:"Uma nova fronteira",hint:"Concluir expedição até o dia XV",category:"Desafio",metric:"challenge",target:"early_win",goal:1},
{key:"industry_victory",name:"Industrialização sob pressão",hint:"Concluir uma expedição no modo Industrial",category:"Desafio",metric:"challenge",target:"hard_win",goal:1},
{key:"all_research",name:"Mestre das tecnologias",hint:"Pesquisar todas as tecnologias da partida",category:"Desafio",metric:"challenge",target:"all_research",goal:1},
{key:"rich_colony",name:"Reserva estratégica",hint:"Ter dinheiro para pagar os próximos três impostos",category:"Desafio",metric:"challenge",target:"tax_reserve",goal:1},
{key:"all_sectors",name:"Mercado universal",hint:"Vender pelo menos 100 moedas em cada setor",category:"Desafio",metric:"challenge",target:"all_sectors",goal:5},
{key:"path_three",name:"Três frentes",hint:"Ter melhorias em três caminhos de desenvolvimento",category:"Caminhos",metric:"state",target:"paths_used",goal:3},
{key:"path_five",name:"Polímata",hint:"Ter melhorias em cinco caminhos de desenvolvimento",category:"Caminhos",metric:"state",target:"paths_used",goal:5},
{key:"path_eight",name:"Renascença insular",hint:"Ter melhorias em oito caminhos de desenvolvimento",category:"Caminhos",metric:"state",target:"paths_used",goal:8},
{key:"path_deep",name:"Mestre de ofício",hint:"Somar 8 níveis em um único caminho",category:"Caminhos",metric:"state",target:"path_max",goal:8},
{key:"path_deep2",name:"Lenda de um ofício",hint:"Somar 15 níveis em um único caminho",category:"Caminhos",metric:"state",target:"path_max",goal:15},
{key:"cards_30",name:"Colecionador de ideias",hint:"Acumular 30 níveis de melhorias na mesma partida",category:"Caminhos",metric:"state",target:"cards_total",goal:30},
{key:"cards_60",name:"Enciclopédia viva",hint:"Acumular 60 níveis de melhorias na mesma partida",category:"Caminhos",metric:"state",target:"cards_total",goal:60},
{key:"evo_five",name:"Árvore de sinergias",hint:"Ter cinco evoluções na mesma partida",category:"Caminhos",metric:"state",target:"evolutions",goal:5},
{key:"up_chef",name:"Estrela gastronômica",hint:"Levar Alta gastronomia ao nível 3",category:"Caminhos",metric:"state",target:"up_chef",goal:3},
{key:"up_tailor",name:"Alta costura",hint:"Levar Ateliê de moda ao nível 3",category:"Caminhos",metric:"state",target:"up_tailor",goal:3},
{key:"up_lumberjack",name:"Machado afiado",hint:"Levar Lenhadores treinados ao nível 3",category:"Caminhos",metric:"state",target:"up_lumberjack",goal:3},
{key:"up_rich_vein",name:"Veios dourados",hint:"Levar Veios ricos ao nível 3",category:"Caminhos",metric:"state",target:"up_rich_vein",goal:3},
{key:"up_greenhouse",name:"Primavera eterna",hint:"Levar Estufas ao nível 3",category:"Caminhos",metric:"state",target:"up_greenhouse",goal:3},
{key:"up_ranch",name:"Fartura nos pastos",hint:"Levar Pastos cercados ao nível 3",category:"Caminhos",metric:"state",target:"up_ranch",goal:3},
{key:"up_orchard",name:"Pomar sem fim",hint:"Levar Pomares ao nível 3",category:"Caminhos",metric:"state",target:"up_orchard",goal:3},
{key:"up_overclock",name:"No limite da máquina",hint:"Levar Sobrecarga industrial ao nível 3",category:"Caminhos",metric:"state",target:"up_overclock",goal:3},
{key:"up_contracts",name:"Rei dos contratos",hint:"Levar Contratos de longo prazo ao nível 4",category:"Caminhos",metric:"state",target:"up_contracts",goal:4},
{key:"up_cartographer",name:"Mapa-múndi",hint:"Levar Cartógrafo ao nível 4",category:"Caminhos",metric:"state",target:"up_cartographer",goal:4},
{key:"mod_first",name:"Regras da casa",hint:"Completar 5 dias com um modificador de mundo",category:"Mundo",metric:"challenge",target:"mod_any",goal:5},
{key:"mod_three",name:"Mundo hostil",hint:"Completar 8 dias com três modificadores ligados",category:"Mundo",metric:"challenge",target:"mod_three",goal:8},
{key:"mod_win",name:"Expedição sob regras",hint:"Concluir uma expedição com algum modificador de mundo",category:"Mundo",metric:"challenge",target:"mod_win",goal:1},
{key:"mod_rush",name:"Febre do ouro",hint:"Completar 12 dias em Corrida do ouro",category:"Mundo",metric:"challenge",target:"mod_rush",goal:12},
{key:"mod_lean",name:"Com o que tem",hint:"Completar 12 dias em Ilhas magras",category:"Mundo",metric:"challenge",target:"mod_lean",goal:12},
{key:"mod_wild",name:"Filho da natureza",hint:"Completar 12 dias em Natureza selvagem",category:"Mundo",metric:"challenge",target:"mod_wild",goal:12},
{key:"mod_deep",name:"Rei do subsolo",hint:"Completar 12 dias em Veios profundos",category:"Mundo",metric:"challenge",target:"mod_deep",goal:12},
{key:"mod_frontier",name:"Colono pão-duro",hint:"Completar 12 dias em Fronteira cara",category:"Mundo",metric:"challenge",target:"mod_frontier",goal:12},
{key:"mod_agrarian",name:"Fazendeiro de coração",hint:"Completar 12 dias em Mundo agrário",category:"Mundo",metric:"challenge",target:"mod_agrarian",goal:12}
    ];
    var _exp_names=["Exportação florestal","Polo mineral","Polo agrícola","Reserva produtiva","Polo industrial","Rede autônoma","Economia diversificada"];
    var _exp_keys=["wood","mineral","farm","fauna","industry","logistics","hybrid"];
    var _exp_hints=["Vender 5.000 em madeira","Vender 5.000 em mineração","Vender 5.000 em agricultura","Vender 5.000 em fauna","Vender 5.000 em indústria","Vender 1.000 itens automaticamente e 5.000 moedas","Vender 6.000 moedas, até 2.000 por setor"];
    for (var _ei=0;_ei<array_length(_exp_keys);_ei++) array_push(_catalog,{key:"expedition_"+_exp_keys[_ei],name:_exp_names[_ei],hint:_exp_hints[_ei]+"; a partir do dia XI",category:"Expedição"});
    var _techs=scr_tech_catalog();
    for (var _i=0;_i<array_length(_techs);_i++) {
        var _t=_techs[_i];
        array_push(_catalog,{key:"research_"+_t.key,name:_t.name,hint:"Pesquisar "+_t.name,category:"Pesquisa",metric:"tech",target:_t.key,goal:1});
    }
    return _catalog;
}
