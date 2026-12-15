// Um controlador independente por setor adquirido, inclusive sem ponte.
frames_per_second=game_get_speed(gamespeed_fps);
tile_size=64;
sector_index=-1;
resource_max=4;
min_interval=8;
max_interval=24;
retry_delay=1;
jazidas_enabled=true;
// Três canais de geração independentes por ilha, cada um com a sua vaga, o seu relógio e o seu sorteio:
// "resource" (madeira, pedra e minério), "food" (plantas) e "animal" (fauna). O relógio do canal de recursos é spawn_timer.
spawn_timer=0;
food_timer=0;
animal_timer=0;
food_cursor=0;
animal_cursor=0;
food_max=2;
animal_max=2;
spawns_without_jazida=0;
last_spawned=noone;
wild_spawn_cursor=0;
wild_spawn_turn=true; // campo legado preservado para compatibilidade
get_sector=function() {
    if (!instance_exists(obj_game) || sector_index<0 || sector_index>=array_length(obj_game.land_sectors)) return undefined;
    return obj_game.land_sectors[sector_index];
};
owns_position=function(_x,_y) {
    var _sector=get_sector();
    if (_sector==undefined) return false;
    return _x>=_sector.left*64 && _x<_sector.right*64 && _y>=_sector.top*64 && _y<_sector.bottom*64;
};
island_rules=function() {
    var _sector=get_sector();
    return scr_island_rules(_sector==undefined || _sector.biome=="mixed"?obj_game.starting_scenario:_sector.biome);
};
can_spawn_jazida=function() {
    var _sector=get_sector();
    return _sector!=undefined && (_sector.biome=="mixed" || _sector.biome=="mineral") && jazidas_enabled && scr_craft_available("extrator_mineral");
};
// Canais que a ilha usa, pelo bioma: recursos (floresta, mineral, mista), comida (plantas, mista) e animais (fauna, mista)
channel_active=function(_channel) {
    var _sector=get_sector();
    if (_sector==undefined) return false;
    var _biome=_sector.biome;
    if (_channel=="resource") return _biome=="mixed" || _biome=="forest" || _biome=="mineral";
    if (_channel=="food") return _biome=="mixed" || _biome=="plants";
    return _biome=="mixed" || _biome=="fauna";
};
// Quantas vagas o canal tem nesta ilha
channel_max=function(_channel) {
    var _sector=get_sector();
    var _biome=_sector==undefined ? "mixed" : _sector.biome;
    if (_channel=="resource") return resource_max;
    if (_channel=="food") return obj_game.land_food_limit(_biome);
    return obj_game.land_animal_limit(_biome);
};
// Vagas ocupadas pelo canal (a jazida ocupa duas)
get_channel_count=function(_channel) {
    var _count=0;
    with (obj_parent_breakable) {
        if (natural_resource && scr_spawn_channel(object_index)==_channel && other.owns_position(x,y)) _count+=object_index==obj_jazida?2:1;
    }
    return _count;
};
get_resource_count=function() {
    return get_channel_count("resource");
};
// A ilha está cheia quando todos os canais ativos dela estão cheios
is_full=function() {
    var _names=["resource","food","animal"];
    var _any=false;
    for (var _i=0;_i<3;_i++) {
        if (!channel_active(_names[_i])) continue;
        _any=true;
        if (get_channel_count(_names[_i])<channel_max(_names[_i])) return false;
    }
    return _any;
};
// Velocidade do canal: o bônus do bioma vale só para o que ele produz (a ilha mista segue o cenário inicial)
channel_speed=function(_channel) {
    var _sector=get_sector();
    var _rules=island_rules();
    if (_channel=="resource") return _rules.spawn_speed;
    var _biome=_sector==undefined ? "mixed" : _sector.biome;
    if (_channel=="food") return (_biome=="plants" || (_biome=="mixed" && obj_game.starting_scenario=="fertile")) ? max(1,_rules.spawn_speed) : 1;
    return _biome=="fauna" ? max(1,_rules.spawn_speed) : 1;
};
mod_interval=function(_channel) {
    var _f=1;
    if (world_mod_on("lean")) _f*=1.4;
    if (world_mod_on("wild")) _f*=(_channel=="resource" ? 1.3 : 0.65);
    if (world_mod_on("deep") && _channel=="resource") _f*=1.2;
    return _f;
};
get_spawn_interval=function(_count,_channel="resource") {
    var _max=_channel=="resource" ? resource_max : channel_max(_channel);
    var _fill=clamp(_count/max(1,_max),0,1);
    if (_channel=="food") return mod_interval(_channel)*lerp(10,28,_fill)/(channel_speed(_channel)*obj_game.upgrade_factor("spec_fertility",0.2));
    if (_channel=="animal") return mod_interval(_channel)*lerp(18,45,_fill)/(channel_speed(_channel)*obj_game.upgrade_factor("spec_husbandry",0.2));
    return mod_interval(_channel)*lerp(min_interval,max_interval,_fill)/(channel_speed(_channel)*obj_game.upgrade_factor("spec_renewal",0.2));
};
island_grass=function() {
    var _sector=get_sector();
    var _result=[];
    if (_sector==undefined || !_sector.owned) return _result;
    for (var _i=0;_i<array_length(_sector.owned_tiles);_i++) {
        var _tile=_sector.owned_tiles[_i];
        array_push(_result,{px:_tile.tx*64+32,py:_tile.ty*64+32});
    }
    return _result;
};
// Sorteia o que nasce no canal: prefere as espécies menos presentes, e o cursor alterna os empates por ilha
pick_resource_object=function(_channel="resource") {
    var _sector=get_sector();
    if (_sector==undefined || !channel_active(_channel)) return noone;
    var _biome=_sector.biome;
    var _remaining=channel_max(_channel)-get_channel_count(_channel);
    if (_remaining<=0) return noone;
    var _pool=[];
    if (_channel=="resource") {
        if (_biome=="mixed" || _biome=="forest") {
            array_push(_pool,obj_tree);
            if (obj_game.tech_has("animals")) array_push(_pool,obj_wild_branch);
        }
        if (_biome=="mixed" || _biome=="mineral") {
            array_push(_pool,obj_rock);
            if (obj_game.tech_has("animals")) array_push(_pool,obj_wild_pebble);
            if (obj_game.tech_has("small_ores")) {
                array_push(_pool,obj_wild_iron); array_push(_pool,obj_wild_copper); array_push(_pool,obj_wild_coal);
            }
            // A jazida ocupa duas vagas e deve deixar pelo menos duas livres.
            // Se não houver espaço, os recursos comuns continuam sendo sorteados.
            if (_remaining>=4 && can_spawn_jazida()) {
                var _deposit_count=0;
                with (obj_jazida) { if (natural_resource && other.owns_position(x,y)) _deposit_count+=1; }
                if (_deposit_count==0 && spawns_without_jazida>=island_rules().rare_guarantee) return obj_jazida;
                if (_deposit_count==0 && random(4)<island_rules().rare_weight) array_push(_pool,obj_jazida);
            }
        }
    } else if (_channel=="food") {
        if (obj_game.tech_has("animals")) array_push(_pool,obj_wild_banana);
        if (obj_game.tech_has("plants")) {
            array_push(_pool,obj_wild_carrot); array_push(_pool,obj_wild_wheat); array_push(_pool,obj_wild_cotton);
        }
    } else if (obj_game.tech_has("animals")) {
        array_push(_pool,obj_wild_monkey); array_push(_pool,obj_wild_cow);
        array_push(_pool,obj_wild_chicken); array_push(_pool,obj_wild_pig);
    }
    if (array_length(_pool)==0) return noone;
    var _counts=array_create(array_length(_pool),0);
    with (obj_parent_breakable) {
        if (!natural_resource || !other.owns_position(x,y)) continue;
        for (var _i=0;_i<array_length(_pool);_i++) if (object_index==_pool[_i]) _counts[_i]+=1;
    }
    var _cursor=_channel=="resource" ? wild_spawn_cursor : (_channel=="food" ? food_cursor : animal_cursor);
    var _best=-1;
    for (var _i=0;_i<array_length(_pool);_i++) {
        var _idx=(_cursor+_i) mod array_length(_pool);
        if (_best<0 || _counts[_idx]<_counts[_best]) _best=_idx;
    }
    _cursor=(_best+1) mod array_length(_pool);
    if (_channel=="resource") wild_spawn_cursor=_cursor;
    else if (_channel=="food") food_cursor=_cursor;
    else animal_cursor=_cursor;
    return _pool[_best];
};

/// Verifica se o tile centrado em (_x, _y) ainda não tem recurso nem caixa de venda, nem está colado nela
is_tile_free = function(_x, _y) {
    if (instance_exists(obj_player) && point_distance(_x,_y,obj_player.x,obj_player.y) < 80) return false;
    // Verifica se já existe um recurso neste tile
    for (var i = 0; i < instance_number(obj_parent_breakable); i++) {
        var resource = instance_find(obj_parent_breakable, i);
        if (point_distance(_x, _y, resource.x, resource.y) < tile_size / 2) {
            return false;
        }
    }

    return true;
};

/// Verifica se a área desenhada da instância está completamente sobre grama
is_on_grass = function(_instance) {
    // Calcula a área do sprite com a escala aplicada
    var left = _instance.x - _instance.sprite_xoffset * _instance.image_xscale;
    var top = _instance.y - _instance.sprite_yoffset * _instance.image_yscale;
    var right = left + _instance.sprite_width - 1;
    var bottom = top + _instance.sprite_height - 1;

    if (_instance.object_index == obj_jazida) {
        left = _instance.x-32; top = _instance.y-32;
        right = _instance.x+31; bottom = _instance.y+31;
    }

    // Testa pontos a cada 16 pixels, incluindo as bordas
    var step = 16;
    for (var check_x = left; check_x < right + step; check_x += step) {
        for (var check_y = top; check_y < bottom + step; check_y += step) {
            // O último ponto de cada linha e coluna é limitado à borda
            var point_x = min(check_x, right);
            var point_y = min(check_y, bottom);

            // Basta um ponto fora da grama para recusar
            if (!position_meeting(point_x, point_y, obj_chao_grama)) {
                return false;
            }
        }
    }

    // Consulta somente as células cobertas pela área do recurso.
    if (instance_exists(obj_draw_GUI)) {
        for (var gy = floor(top/32)*32; gy <= bottom; gy += 32) {
            for (var gx = floor(left/32)*32; gx <= right; gx += 32) {
                if (scr_world_get_building_at(gx+16,gy+16) != noone) return false;
            }
        }
    } else {
        for (var i = 0; i < instance_number(obj_parent_construcao); i++) {
            var building = instance_find(obj_parent_construcao,i);
            if (left < building.x+building.grid_w*16 && right >= building.x-building.grid_w*16
                && top < building.y+building.grid_h*16 && bottom >= building.y-building.grid_h*16) return false;
        }
    }
    return true;
};


pick_jazida_type = function(_exclude) {
    var types = ["block_iron","block_copper","block_coal"];
    var counts = [0,0,0];
    with (obj_jazida) {
        if (id == _exclude || reserve <= 0 || !natural_resource) continue;
        for (var j = 0; j < array_length(types); j++) {
            if (block_type == types[j]) counts[j] += 1;
        }
    }
    var minimum = min(counts[0],counts[1],counts[2]);
    var candidates = [];
    for (var j = 0; j < array_length(types); j++) {
        if (counts[j] == minimum) array_push(candidates,types[j]);
    }
    return candidates[irandom(array_length(candidates)-1)];
};


spawn_resource = function(_object) {
    if (_object==noone) return false;
    var weight = 1;
    if (_object == obj_jazida) {
        // Proteção também para chamadas diretas, não apenas para o sorteio.
        if (!can_spawn_jazida() || resource_max-get_resource_count()<4) return false;
        weight = 2;
    }
    var _channel = scr_spawn_channel(_object);
    if (get_channel_count(_channel)+weight>channel_max(_channel)) return false;
    var candidates = island_grass();
    var total = array_length(candidates);
    if (total==0) return false;
    // Percurso aleatório sem repetir candidatos: evita falhas artificiais em ilhas pequenas.
    // Fisher-Yates parcial: cada posição é sorteada apenas uma vez.
    for (var n=0;n<total;n++) {
        var picked = irandom_range(n,total-1);
        var cell = candidates[picked];
        candidates[picked] = candidates[n];
        candidates[n] = cell;
        var tile_x = cell.px;
        var tile_y = cell.py;
        if (!is_tile_free(tile_x,tile_y)) continue;
        var resource = instance_create_layer(tile_x,tile_y,"Instances",_object);
        if (is_on_grass(resource)) {
            resource.natural_resource = true;
            var _sector=get_sector();
            if (_sector.biome!="mixed") obj_game.feature_add("spawn_"+_sector.biome);
            // A origem natural é contada exclusivamente pelo setor de criação.
            if (_object==obj_jazida) {
                resource.block_type = pick_jazida_type(resource);
                resource.reserve_max=round(150*island_rules().reserve_factor*(1+0.25*obj_game.upgrade_level("rich_vein"))*(world_mod_on("deep")?1.6:1));
                resource.reserve=resource.reserve_max;
                spawns_without_jazida = 0;
            } else if (_channel=="resource" && can_spawn_jazida()) spawns_without_jazida += 1;
            last_spawned=resource;
            return true;
        }
        instance_destroy(resource,false);
    }
    return false;
};

