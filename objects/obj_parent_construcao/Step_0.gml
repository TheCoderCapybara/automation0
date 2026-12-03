// Não altera o mundo durante a transição de dia ou ao restaurar uma escolha pendente.
if (instance_exists(obj_game) && (!obj_game.world_ready || obj_game.state != "playing" || array_length(obj_game.pending_upgrades) > 0)) exit;

// Construções retiradas do jogo são desmontadas pelo caminho normal, com restituição.
var _retired_structure = scr_retired_structure(item_type);
if (_retired_structure) hp = 0;
// Destruição: devolve materiais e conteúdo sem perder tipos ou excedentes.
if (hp <= 0) {
    // Receita integral: devolve ingredientes diretos, sem aplicar desconto por desgaste.
    if (_retired_structure) {
        // Receita histórica da main d2daf31; preserve todo o investimento em saves antigos.
        scr_refund_item("plank",12,x,y);
        if (item_type == "colhedora") {
            scr_refund_item("stone",8,x,y);
            scr_refund_item("iron_plate",2,x,y);
        } else {
            scr_refund_item("stone",10,x,y);
            scr_refund_item("iron_plate",3,x,y);
        }
    }
    var gui = instance_find(obj_draw_GUI,0);
    if (gui != noone) {
        if (gui.industrial_target == id || gui.module_target==id) gui.close_inventory();
        for (var i = 0; i < array_length(gui.recipes); i++) {
            var recipe = gui.recipes[i];
            if (_retired_structure || recipe.result != item_type) continue;
            for (var j = 0; j < array_length(recipe.cost); j++) {
                var cost = recipe.cost[j];
                scr_refund_item(cost.type,cost.qty,x,y);
            }
            break;
        }
    }
    // Desmontagem devolve os materiais investidos nos módulos, sem devolver energia já consumida.
    for (var i=0; i<module_speed; i++) {
        var cost = module_cost("speed",i);
        scr_refund_item(cost.type,cost.qty,x,y);
    }
    for (var i=0; i<module_efficiency; i++) {
        var cost = module_cost("efficiency",i);
        scr_refund_item(cost.type,cost.qty,x,y);
    }
    for (var _mi=0;_mi<3;_mi++) if (installed_modules[_mi]>0) scr_refund_item(scr_module_item(_mi,installed_modules[_mi]),1,x,y);
    var contents = array_concat(input_slots,output_slots);
    if (fuel_slot != undefined) array_push(contents,fuel_slot);
    if (belt_item != "") array_push(contents,{type:belt_item,qty:1});
    for (var i = 0; i < array_length(contents); i++) {
        var entry = contents[i];
        if (entry != undefined) scr_refund_item(entry.type,entry.qty,x,y);
    }
    unregister_ports();
    unregister_footprint();
    if (is_power_node && instance_exists(obj_game)) obj_game.power_dirty = true;
    instance_destroy();
    exit;
}
visual_age=min(600,visual_age+1);
visual_work=false;
visual_transfer=max(0,visual_transfer-1);
production_flash = max(0,production_flash-1);
register_footprint();
generator_capacity = 4+module_speed+installed_modules[0];

// A consulta de conexões usa o índice de portas, sem busca global
register_ports();

// Uma árvore por replantadora, com crescimento base de 40 segundos após a colheita.
if (item_type == "replantadora") {
    var tree = find_planted_tree();
    if (tree != noone) {
        tree.natural_resource = false;
        // Atualiza também árvores de saves anteriores, sem duplicá-las.
        tree.x = x;
        tree.y = y;
        // Profundidade menor desenha a árvore sempre acima da replantadora.
        tree.depth = min(-tree.bbox_bottom, depth - 1);
        machine_timer = 0;
    } else {
        mark_work();
        machine_timer += local_speed()*(instance_exists(obj_game) ? obj_game.upgrade_factor("nature",0.1) : 1);
        if (machine_timer >= REPLANT_SECONDS * game_get_speed(gamespeed_fps)) {
            var planted = instance_create_layer(x,y,"Instances",obj_tree);
            planted.natural_resource = false;
            if (instance_exists(obj_game)) obj_game.feature_add("planted");
            // Garante o centro exato e a sobreposição após o Create.
            planted.x = x;
            planted.y = y;
            planted.depth = min(-planted.bbox_bottom, depth - 1);
            machine_timer = 0;
        }
    }
}

// Manutenção consome energia durante dois segundos de trabalho.
if (item_type == "estacao_manutencao") {
    var _kit_slot=-1;
    for (var _ki=0;_ki<array_length(input_slots);_ki++) {
        var _kit=input_slots[_ki];
        if (_kit!=undefined && _kit.type=="repair_kit" && _kit.qty>0) { _kit_slot=_ki; break; }
    }
    if (instance_exists(maintenance_target)) {
        if (maintenance_target.hp<=0 || maintenance_target.hp>=maintenance_target.hp_max
            || point_distance(x,y,maintenance_target.x,maintenance_target.y)>112) {
            maintenance_target=noone;
            machine_timer=0;
        }
    } else {
        maintenance_target=noone;
        machine_timer=0;
    }
    maintenance_retry=max(0,maintenance_retry-1);
    if (_kit_slot<0) {
        maintenance_target=noone;
        machine_timer=0;
    } else {
        if (maintenance_target==noone && maintenance_retry<=0) {
            maintenance_retry=30;
            var _near=noone;
            var _dist=112;
            with (obj_parent_construcao) {
                var _d=point_distance(x,y,other.x,other.y);
                if (id!=other.id && hp>0 && hp<hp_max && _d<=_dist) {
                    _dist=_d;
                    _near=id;
                }
            }
            maintenance_target=_near;
            if (maintenance_target!=noone) machine_timer=2*game_get_speed(gamespeed_fps);
        }
        if (instance_exists(maintenance_target) && use_fuel()) {
        mark_work();
            machine_timer=max(0,machine_timer-local_speed()*(instance_exists(obj_game)?obj_game.upgrade_factor("spec_maintenance",0.3):1));
            if (machine_timer<=0) {
                input_slots[_kit_slot].qty-=1;
                if (input_slots[_kit_slot].qty<=0) input_slots[_kit_slot]=undefined;
                maintenance_target.hp=min(maintenance_target.hp_max,maintenance_target.hp+25);
                maintenance_target.alarm[0]=maintenance_target.health_bar_duration;
                production_flash=24;
                production_flash_type="repair_kit";
                production_flash_qty=0;
                if (instance_exists(obj_game)) obj_game.feature_add("station_repair");
                maintenance_target=noone;
                maintenance_retry=0;
            }
        }
    }
}

// Esteiras passivas não queimam combustível por célula.
var belt_powered = false;
if (is_belt) {
    belt_powered = use_fuel();
    belt_ready = belt_powered;
}

// Um alvo por macaco; o golpe básico tem o dobro do intervalo de golpe do jogador.
if (item_type=="cabana_extracao") {
    var _workers=worker_count();
    var _active=0;
    for (var _i=0;_i<5;_i++) {
        if (_i>=_workers) { worker_targets[_i]=noone; worker_clock[_i]=0; worker_retry[_i]=0; continue; }
        if (worker_role(_i)!=0) { worker_service(_i); if (worker_task_age[_i]>0) mark_work(); continue; }
        var _r=worker_target(_i);
        if (_r!=noone && worker_room(scr_wild_yield(_r.object_index))) _active+=1;
    }
    if (_active>0) worker_restock();
    if (_active>0 && food_work(_active)) {
        mark_work();
        for (var _i=0;_i<_workers;_i++) {
            if (worker_role(_i)!=0) continue;
            var _r=worker_targets[_i];
            if (!worker_eligible(_r)) continue;
            var _loot=scr_wild_yield(_r.object_index);
            if (!worker_room(_loot)) continue;
            worker_clock[_i]+=specialty_speed();
            var _interval=instance_exists(obj_player)?obj_player.attack_cooldown*2:80;
            if (worker_tool()) _interval=max(1,round(_interval*0.75));
            if (instance_exists(obj_game) && obj_game.tech_has("monkey_mastery")) _interval=max(1,round(_interval*0.8));
            if (worker_clock[_i]<_interval) continue;
            worker_clock[_i]=0;
            var _hit=instance_exists(obj_player)?obj_player.dmg:20;
            if (instance_exists(obj_game)) _hit*=obj_game.upgrade_factor("harvest",0.1);
            _r.hp-=_hit;
            _r.alarm[0]=_r.health_bar_duration;
            if (_r.hp<=0) {
                if (instance_exists(obj_game)) { obj_game.feature_add("helper_gather"); if (worker_tool()) obj_game.feature_add("helper_tools"); }
                instance_destroy(_r,false);
                worker_targets[_i]=noone;
                for (var _j=0;_j<array_length(_loot);_j++) {
                    var _entry=_loot[_j];
                    repeat (_entry.qty) {
                        if (!worker_deliver(_entry.type)) scr_drop_item(_entry.type,x,y,true);
                    }
                    produced_total+=_entry.qty;
                    if (instance_exists(obj_game)) obj_game.record_production(_entry.type,_entry.qty);
                    production_flash=24;
                    production_flash_type=_entry.type;
                    production_flash_qty=_entry.qty;
                }
            }
        }
    }
    output_interval=max(1,game_get_speed(gamespeed_fps)/2);
    industrial_frames+=1;
}
// O curral mantém um animal domesticado e produz somente com alimento.
if (item_type=="curral") {
    var _animal=input_slots[0];
    if (_animal==undefined) { machine_timer=0; active_recipe=-1; }
    else {
        var _species=_animal.type=="cow"?0:(_animal.type=="chicken"?1:2);
        if (active_recipe!=_species) { active_recipe=_species; machine_timer=0; }
        var _product=_species==0?"milk":(_species==1?"egg":"meat");
        var _qty=_species==2?2:1;
        var _time=(_species==2?30:(_species==0?20:15))*game_get_speed(gamespeed_fps);
        var _loot=[{type:_product,qty:_qty}];
        if (_species==1) array_push(_loot,{type:"feather",qty:1});
        if (worker_room(_loot) && food_work(1)) {
        mark_work();
            if (machine_timer<=0) machine_timer=_time;
            machine_timer=max(0,machine_timer-specialty_speed());
            if (machine_timer<=0) {
                for (var _j=0;_j<array_length(_loot);_j++) {
                    var _entry=_loot[_j];
                    repeat (_entry.qty) put_item(_entry.type,true);
                    produced_total+=_entry.qty;
                    if (instance_exists(obj_game)) obj_game.record_production(_entry.type,_entry.qty);
                }
                production_flash=24;
                production_flash_type=_product;
                production_flash_qty=_qty;
            }
        }
    }
}
// Extrator opera exclusivamente sobre uma jazida com reserva disponível
if (is_extractor) {
    industrial_frames += 1;
    var deposit = find_deposit();
    if (deposit == noone) machine_timer = 0;
    else if (deposit.reserve <= 0) machine_timer = 0;
    else if (output_space(deposit.block_type) > 0 && use_fuel()) {
        mark_work();
        deposit_last_type = deposit.block_type;
        if (machine_timer <= 0) machine_timer = extraction_time;
        machine_timer -= local_speed()*(instance_exists(obj_game) ? obj_game.upgrade_factor("extraction",0.2) : 1);
        if (machine_timer <= 0 && put_item(deposit.block_type,true)) {
            deposit.extract_block();
            if (deposit.reserve<=0 && instance_exists(obj_game)) obj_game.feature_add("deposit_exhausted");
            produced_total += 1;
            production_flash=24;
            production_flash_type=deposit.block_type;
            production_flash_qty=1;
            if (instance_exists(obj_game)) obj_game.record_production(deposit.block_type,1);
            machine_timer = 0;
        }
    }
    output_interval = max(1,extraction_time/2);
}

// Colheita automática de árvores e rochas existentes: sem gerar itens do nada.
if (is_harvester) {
    industrial_frames += 1;
    var resource = find_harvest_target();
    if (resource == noone) machine_timer = 0;
    else if (output_space(harvest_product) >= harvest_qty && use_fuel()) {
        mark_work();
        if (machine_timer <= 0) machine_timer = harvest_time;
        machine_timer = max(0,machine_timer-local_speed()*(instance_exists(obj_game) ? obj_game.upgrade_factor("extraction",0.2) : 1));
        if (machine_timer == 0 && instance_exists(resource) && resource.hp > 0) {
            // O evento Destroy normal soltaria drops; a produção entra no buffer.
            if (resource.object_index==obj_tree && !resource.natural_resource && instance_exists(obj_game)) obj_game.feature_add("renewable_harvest");
            resource.hp = 0;
            instance_destroy(resource,false);
            repeat (harvest_qty) put_item(harvest_product,true);
            produced_total += harvest_qty;
            production_flash=24;
            production_flash_type=harvest_product;
            production_flash_qty=harvest_qty;
            if (instance_exists(obj_game)) obj_game.record_production(harvest_product,harvest_qty);
            harvest_target = noone;
        }
    }
    output_interval = max(1,harvest_time/(harvest_qty*2));
}

// Receita mais complexa executável; ingredientes consumidos somente na conclusão
if (array_length(industrial_recipes) > 0) {
    industrial_frames += 1;
    if (active_recipe >= array_length(industrial_recipes)) {
        active_recipe = -1;
        machine_timer = 0;
    }
    if (active_recipe < 0) {
        var best = -1;
        for (var i = 0; i < array_length(industrial_recipes); i++) {
            var recipe = industrial_recipes[i];
            if (!recipe_allowed(recipe) || !has_ingredients(recipe) || output_space(recipe.product) < recipe_batch_qty(recipe)) continue;
            if (best < 0) best = i;
            else if (rotation_mode() && industrial_recipes[best].product==last_crop && recipe.product!=last_crop) best=i;
            else if (!rotation_mode() && recipe.complexity > industrial_recipes[best].complexity) best = i;
        }
        if (best >= 0) {
            active_recipe = best;
            var recipe = industrial_recipes[best];
            production_time = max(1,round(recipe.seconds*game_get_speed(gamespeed_fps)));
            production_qty = recipe_batch_qty(recipe);
            output_interval = max(1,production_time/(production_qty*2));
            machine_timer = production_time;
        } else machine_timer = 0;
    }
    if (active_recipe >= 0) {
        var recipe = industrial_recipes[active_recipe];
        if (!recipe_allowed(recipe) || !has_ingredients(recipe)) {
            active_recipe = -1;
            machine_timer = 0;
        } else if (output_space(recipe.product) >= recipe_batch_qty(recipe) && use_fuel()) {
        mark_work();
            machine_timer = max(0,machine_timer-local_speed()*(instance_exists(obj_game) ? obj_game.upgrade_factor("production",0.1) : 1));
            if (machine_timer == 0) {
                consume_recipe(recipe);
                active_recipe = -1;
            }
        }
    }
}

// Som somente ao concluir um lote real, limitado globalmente e por distância.
if (production_flash==24 && instance_exists(obj_player) && point_distance(x,y,obj_player.x,obj_player.y)<=256) {
    var _family=(is_extractor || string_pos("forno",item_type)>0 || string_pos("prensa",item_type)>0)?"mineral":"wood";
    scr_fx_sound(_family=="mineral" || _family=="industry"?"metal":"wood",0.3);
}
// Limita a saída ao dobro da taxa de produção
if (output_timer > 0) output_timer = max(0, output_timer - 1);

// Saída de máquina diretamente para qualquer entrada industrial compatível
var supply = get_supply_slots();
if (array_length(supply) > 0 && output_timer <= 0) {
    var target = get_connection(true);
    if (target != noone && !target.is_belt) {
        for (var k = 0; k < array_length(supply); k++) {
            var i = (supply_cursor+k) mod array_length(supply);
            if (!supply_allowed(i)) continue;
            var entry = supply[i];
            if (target.put_item(entry.type, false)) {
                output_timer = max(1,output_interval/local_speed());
                visual_transfer_type=entry.type;
                visual_transfer_x=target.x;
                visual_transfer_y=target.y;
                visual_transfer=12;
                take_supply(i);
                if (instance_exists(obj_game)) obj_game.feature_add("direct_transfer");
                var _sent=1;
                var _extra=instance_exists(obj_game)?obj_game.upgrade_level("bulk_transfer"):0;
                repeat (_extra) {
                    if (!supply_allowed(i)) break;
                    var _more_slots=get_supply_slots();
                    var _more=_more_slots[i];
                    if (_more==undefined || !target.put_item(_more.type,false)) break;
                    take_supply(i);
                    _sent+=1;
                }
                if (_sent>=3 && instance_exists(obj_game)) obj_game.feature_add("bulk_three");
                break;
            }
        }
    }
}

// Esteiras e junções: a célula de destino puxa a carga; unificador alterna entradas
if (is_belt) {
    if (!belt_powered) exit;
    if (belt_item == "") {
        var count = port_count(false);
        for (var k = 0; k < count; k++) {
            var idx = (route_next+k) mod count;
            var source = get_route(false,idx);
            if (source == noone) continue;
            if (source.is_belt) {
                if (source.belt_item == "" || source.belt_progress < 1 || !source.belt_ready) continue;
                var chosen = source.choose_route();
                if (chosen < 0 || source.get_route(true,chosen) != id) continue;
                belt_item = source.belt_item;
                source.finish_transfer(chosen);
                if (instance_exists(obj_game)) obj_game.feature_add("belt_transfer");
            } else {
                if (source.output_timer > 0) continue;
                var source_supply = source.get_supply_slots();
                for (var j = 0; j < array_length(source_supply); j++) {
                    var i = (source.supply_cursor+j) mod array_length(source_supply);
                    if (!source.supply_allowed(i)) continue;
                    belt_item = source.take_supply(i);
                    source.output_timer = max(1,source.output_interval/source.local_speed());
                    break;
                }
            }
            if (belt_item != "") {
                route_input = idx;
                route_output = 0;
                belt_progress = 0;
                if (item_type == "unificador") route_next = (idx+1) mod count;
                break;
            }
        }
    } else {
        if (belt_progress<1) mark_work();
        belt_progress = min(1,belt_progress+local_speed()*(instance_exists(obj_game) ? obj_game.upgrade_factor("belts",0.15) : 1)/game_get_speed(gamespeed_fps));
        if (belt_progress >= 0.5) {
            var chosen = choose_route();
            if (chosen >= 0) route_output = chosen;
            if (belt_progress >= 1 && chosen >= 0) {
                var target = get_route(true,chosen);
                // A máquina/depósito recebe diretamente; outra esteira puxa em seu Step
                if (target != noone && !target.is_belt && target.put_item(belt_item,false)) finish_transfer(chosen);
            }
        }
    }
}
