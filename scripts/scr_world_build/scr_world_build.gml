function scr_world_create_building(_type,_object,_x,_y,_size,_angle) {
    if (_type == "bridge") {
        var _bridge = instance_create_layer(_x,_y,"Instances",obj_chao_jangada);
        if (instance_exists(_bridge) && instance_exists(obj_game)) obj_game.land_topology_revision += 1;
        return _bridge;
    }
    return instance_create_layer(_x,_y,"Instances",_object,{grid_w:_size.w,grid_h:_size.h,initial_angle:_angle});
}

function scr_world_get_building_at(_x,_y) {
    if (!instance_exists(obj_game)) return noone;
    var target = obj_game.world_index.build_index[$ scr_build_cell_key(_x,_y)];
    if (target == undefined || !instance_exists(target)) return noone;
    if (_x < target.x-target.grid_w*16 || _x >= target.x+target.grid_w*16
        || _y < target.y-target.grid_h*16 || _y >= target.y+target.grid_h*16) return noone;
    return target;
}

function scr_world_get_belt_at(_x,_y) {
    var cx = floor(_x/32)*32+16;
    var cy = floor(_y/32)*32+16;
    var key = string(cx)+":"+string(cy);
    if (!instance_exists(obj_game)) return noone;
    var target = obj_game.world_index.belt_index[$ key];
    if (target == undefined || !instance_exists(target)) return noone;
    if (!target.is_belt || !target.is_built || target.hp <= 0 || target.x != cx || target.y != cy) return noone;
    return target;
}

function scr_world_bridge_valid(_player,_x,_y) {
    var bx = floor(_x/64)*64+32;
    var by = floor(_y/64)*64+32;
    if (!instance_exists(_player) || bx<32 || by<32 || bx>room_width-32 || by>room_height-32) return false;
    if (point_distance(_player.x,_player.y,bx,by)>_player.range) return false;
    if (position_meeting(bx,by,obj_chao_grama) || position_meeting(bx,by,obj_chao_jangada)) return false;
    if (collision_rectangle(bx-32,by-32,bx+31,by+31,obj_parent_construcao,false,true) != noone) return false;
    var dirs = [[64,0],[-64,0],[0,64],[0,-64]];
    for (var i=0;i<4;i++) {
        var xx=bx+dirs[i][0]; var yy=by+dirs[i][1];
        if (position_meeting(xx,yy,obj_chao_grama) || position_meeting(xx,yy,obj_chao_jangada)) return true;
    }
    return false;
}

// A mesma regra verifica a celula na previa e no momento de construir.
function scr_world_build_valid(_player,_kind,_x,_y,_width,_height,_replace) {
    if (_kind == "bridge") return scr_world_bridge_valid(_player,_x,_y);
    if (!instance_exists(_player) || point_distance(_player.x,_player.y,_x,_y) > _player.range) return false;

    var _left = _x-_width*16;
    var _top = _y-_height*16;
    var _right = _x+_width*16;
    var _bottom = _y+_height*16;
    if (_left < 0 || _top < 0 || _right > room_width || _bottom > room_height) return false;

    var _deposit = false;
    if (_kind == "extrator_mineral") {
        with (obj_jazida) {
            if (x == _x && y == _y && reserve > 0) _deposit = true;
        }
        if (!_deposit) return false;
    } else {
        if (collision_rectangle(_left,_top,_right-1,_bottom-1,obj_parent_breakable,false,true) != noone) return false;
        with (obj_jazida) {
            if (_left < x+32 && _right > x-32 && _top < y+32 && _bottom > y-32) _deposit = true;
        }
        if (_deposit) return false;
    }

    for (var gy=_top+16; gy<_bottom; gy+=32) {
        for (var gx=_left+16; gx<_right; gx+=32) {
            if (instance_position(gx,gy,obj_chao_grama) == noone) return false;
            var _occupant = scr_world_get_building_at(gx,gy);
            if (_occupant != noone && _occupant != _replace) return false;
        }
    }
    return true;
}

// Restitui materiais, módulos e estoques da construção ao destinatário do golpe final.
function scr_world_demolish(_building, _recipient, _spill = undefined) {
    if (!instance_exists(_building) || _building.hp > 0) return false;
    with (_building) {
        // Receita integral: devolve ingredientes diretos, sem aplicar desconto por desgaste.
        var gui = instance_find(obj_draw_GUI,0);
        if (gui != noone) {
            if (gui.industrial_target == id || gui.module_target==id) gui.close_inventory();
            for (var i = 0; i < array_length(gui.recipes); i++) {
                var recipe = gui.recipes[i];
                if (recipe.result != item_type) continue;
                for (var j = 0; j < array_length(recipe.cost); j++) {
                    var cost = recipe.cost[j];
                    scr_refund_item(cost.type,cost.qty,x,y,_recipient,_spill);
                }
                break;
            }
        }
        // Desmontagem devolve os materiais investidos nos módulos, sem devolver energia já consumida.
        for (var i=0; i<module_speed; i++) {
            var cost = module_cost("speed",i);
            scr_refund_item(cost.type,cost.qty,x,y,_recipient,_spill);
        }
        for (var i=0; i<module_efficiency; i++) {
            var cost = module_cost("efficiency",i);
            scr_refund_item(cost.type,cost.qty,x,y,_recipient,_spill);
        }
        for (var _mi=0;_mi<3;_mi++) if (installed_modules[_mi]>0) scr_refund_item(scr_module_item(_mi,installed_modules[_mi]),1,x,y,_recipient,_spill);
        var contents = array_concat(input_slots,output_slots);
        if (fuel_slot != undefined) array_push(contents,fuel_slot);
        if (belt_item != "") array_push(contents,{type:belt_item,qty:1});
        for (var i = 0; i < array_length(contents); i++) {
            var entry = contents[i];
            if (entry != undefined) scr_refund_item(entry.type,entry.qty,x,y,_recipient,_spill);
        }
        unregister_ports();
        unregister_footprint();
        if (is_power_node && instance_exists(obj_game)) obj_game.power_dirty = true;
        instance_destroy();
    }
    return true;
}

// Extrator opera exclusivamente sobre uma jazida com reserva disponível
function scr_world_step_extraction(_machine) {
    with (_machine) {
        if (!is_extractor) exit;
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
}

function scr_world_step_production(_machine) {
    with (_machine) {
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
    }
}
