// Gerador de recursos: faz nascer árvores, pedras e o que mais existir,
// sempre em tiles de grama livres (nunca sobre o mar).
// O ritmo depende de quantos recursos já existem (todos os tipos juntos) e
// o tipo de cada novo recurso é sorteado por porcentagem, conforme a qualidade.

// Configurações gerais
frames_per_second = game_get_speed(gamespeed_fps); // Frames por segundo do jogo
tile_size = 64;       // Tamanho de cada tile da ilha (pixels)
reachable_revision = -1;
reachable_area = 0;
retry_delay = 1;      // Segundos para tentar de novo quando não há tile livre

// Quantidade e ritmo (somando todos os tipos de recurso)
wild_capacity = 0;
resource_max = 8;     // Máximo de recursos na ilha ao mesmo tempo
min_interval = 8;     // Segundos até o próximo recurso com a ilha vazia
max_interval = 24;    // Segundos até o próximo recurso com a ilha cheia (a curva é linear)
jazidas_enabled = true; // Controle adicional para futuras evoluções diárias

// Jazidas entram na geração após pesquisar mineração.
can_spawn_jazida = function() {
    return jazidas_enabled && instance_exists(obj_game) && scr_craft_available("extrator_mineral");
};
spawn_timer = 0;      // Frames desde o último recurso gerado
spawns_without_jazida = 0;
wild_spawn_turn = true;
wild_spawn_cursor = 0;

// Tipos de recurso
// Quanto maior a qualidade, melhor é o recurso e menor a chance de ele nascer
resource_types = [
    { resource_object: obj_tree, quality: 1 },
    { resource_object: obj_rock, quality: 2 },
    { resource_object: obj_jazida, quality: 15 }
];

// Jazidas herdam obj_parent_breakable: a segunda contagem representa a vaga extra.
get_resource_count = function() {
    var count = 0;
    with (obj_parent_breakable) {
        if (natural_resource) count += object_index == obj_jazida ? 2 : 1;
    }
    return count;
};

/// Segundos até o próximo recurso, de acordo com quantos já existem
/// Quanto mais cheia a ilha, mais devagar nasce o próximo
get_spawn_interval = function(_resource_count) {
    // Proporção da ilha já ocupada (0 = vazia, 1 = cheia)
    var fill = clamp(_resource_count / max(1,resource_max),0,1);

    // Vai do menor ao maior intervalo conforme a ilha enche
    var _rules=scr_current_island_rules();
    return lerp(min_interval, max_interval, fill)/(_rules.spawn_speed*(instance_exists(obj_game)?obj_game.upgrade_factor("spec_renewal",0.2):1));
};

/// Sorteia o tipo do próximo recurso de acordo com a chance (%) de cada um
pick_resource_object = function() {
    var remaining = resource_max - get_resource_count();
    // As novas espécies têm vagas próprias; árvores comuns não podem ocupá-las.
    var _ordinary=0;
    with (obj_parent_breakable) {
        if (natural_resource && (object_index==obj_tree || object_index==obj_rock || object_index==obj_jazida)) _ordinary += object_index==obj_jazida?2:1;
    }
    var _ordinary_remaining=max(0,resource_max-wild_capacity-_ordinary);
    var _wild=[];
    if (instance_exists(obj_game)) {
        if (obj_game.tech_has("animals")) {
            if (instance_number(obj_wild_banana)<2) array_push(_wild,obj_wild_banana);
            if (instance_number(obj_wild_monkey)<2) array_push(_wild,obj_wild_monkey);
            if (instance_number(obj_wild_cow)<(obj_game.starting_scenario=="fertile"?2:1)) array_push(_wild,obj_wild_cow);
            if (instance_number(obj_wild_chicken)<(obj_game.starting_scenario=="fertile"?2:1)) array_push(_wild,obj_wild_chicken);
            if (instance_number(obj_wild_pig)<(obj_game.starting_scenario=="fertile"?2:1)) array_push(_wild,obj_wild_pig);
            if (instance_number(obj_wild_branch)<1) array_push(_wild,obj_wild_branch);
            if (instance_number(obj_wild_pebble)<1) array_push(_wild,obj_wild_pebble);
        }
        if (obj_game.tech_has("plants")) {
            if (instance_number(obj_wild_carrot)<(obj_game.starting_scenario=="fertile"?2:1)) array_push(_wild,obj_wild_carrot);
            if (instance_number(obj_wild_wheat)<(obj_game.starting_scenario=="fertile"?2:1)) array_push(_wild,obj_wild_wheat);
            if (instance_number(obj_wild_cotton)<(obj_game.starting_scenario=="fertile"?2:1)) array_push(_wild,obj_wild_cotton);
        }
        if (obj_game.tech_has("small_ores")) {
            if (instance_number(obj_wild_iron)<(obj_game.starting_scenario=="highlands"?2:1)) array_push(_wild,obj_wild_iron);
            if (instance_number(obj_wild_copper)<(obj_game.starting_scenario=="highlands"?2:1)) array_push(_wild,obj_wild_copper);
            if (instance_number(obj_wild_coal)<(obj_game.starting_scenario=="highlands"?2:1)) array_push(_wild,obj_wild_coal);
        }
    }
    if (array_length(_wild)>0 && (wild_spawn_turn || _ordinary_remaining<=0)) {
        var _picked=_wild[wild_spawn_cursor mod array_length(_wild)];
        wild_spawn_cursor+=1;
        return _picked;
    }
    remaining=min(remaining,_ordinary_remaining);
    // Preserva a oferta de jazidas no ramo industrial.
    var natural_deposits=0;
    with (obj_jazida) { if (natural_resource) natural_deposits+=1; }
    var _rules=scr_current_island_rules();
    if (can_spawn_jazida() && remaining>=2 && spawns_without_jazida>=_rules.rare_guarantee && natural_deposits<3) return obj_jazida;
    var total_weight = 0;
    for (var i = 0; i < array_length(resource_types); i++) {
        var resource = resource_types[i];
        if (resource.resource_object == obj_jazida && (!can_spawn_jazida() || remaining < 2)) continue;
        total_weight += (resource.resource_object==obj_jazida ? _rules.rare_weight : 1) / resource.quality;
    }
    var roll = random(total_weight);
    var accumulated = 0;
    for (var i = 0; i < array_length(resource_types); i++) {
        var resource = resource_types[i];
        if (resource.resource_object == obj_jazida && (!can_spawn_jazida() || remaining < 2)) continue;
        accumulated += (resource.resource_object==obj_jazida ? _rules.rare_weight : 1) / resource.quality;
        if (roll < accumulated) return resource.resource_object;
    }
    return obj_tree;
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
                if (obj_draw_GUI.get_building_at(gx+16,gy+16) != noone) return false;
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

// Sorteia somente entre os minerais menos presentes no mapa.
pick_jazida_type = function(_exclude) {
    var types = ["block_iron","block_copper","block_coal"];
    var counts = [0,0,0];
    with (obj_jazida) {
        if (id == _exclude || reserve <= 0) continue;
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

// Busca somente terra alcançável pela rede de grama e pontes do jogador.
// A busca acontece no momento de gerar recursos, não a cada frame.
reachable_grass = function() {
    var result = [];
    if (!instance_exists(obj_player)) return result;
    var cols = floor(room_width/64);
    var rows = floor(room_height/64);
    var total = cols*rows;
    var ground = array_create(total,0);
    var seen = array_create(total,false);
    for (var n=0;n<instance_number(obj_chao_grama);n++) {
        var grass = instance_find(obj_chao_grama,n);
        var tx = floor(grass.x/64);
        var ty = floor(grass.y/64);
        if (tx>=0 && tx<cols && ty>=0 && ty<rows) ground[ty*cols+tx] = 1;
    }
    for (var n=0;n<instance_number(obj_chao_jangada);n++) {
        var bridge = instance_find(obj_chao_jangada,n);
        var tx = floor(bridge.x/64);
        var ty = floor(bridge.y/64);
        if (tx>=0 && tx<cols && ty>=0 && ty<rows) ground[ty*cols+tx] = 2;
    }
    var px = floor(obj_player.x/64);
    var py = floor(obj_player.y/64);
    if (px<0 || px>=cols || py<0 || py>=rows) return result;
    var start = py*cols+px;
    if (ground[start]==0) return result;
    var pending = [start];
    seen[start] = true;
    var dirs = [[1,0],[-1,0],[0,1],[0,-1]];
    for (var n=0;n<array_length(pending);n++) {
        var idx = pending[n];
        var tx = idx mod cols;
        var ty = idx div cols;
        if (ground[idx]==1) array_push(result,{px:tx*64+32,py:ty*64+32});
        for (var d=0;d<4;d++) {
            var xx = tx+dirs[d][0];
            var yy = ty+dirs[d][1];
            if (xx<0 || xx>=cols || yy<0 || yy>=rows) continue;
            var next = yy*cols+xx;
            if (seen[next] || ground[next]==0) continue;
            seen[next] = true;
            array_push(pending,next);
        }
    }
    return result;
};

/// Cria um recurso (_object) em terra alcançável e livre.
spawn_resource = function(_object) {
    var weight = 1;
    if (_object == obj_jazida) {
        if (!can_spawn_jazida()) return false;
        weight = 2;
    }
    if (get_resource_count()+weight>resource_max) return false;
    var candidates = reachable_grass();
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
            wild_spawn_turn = !wild_spawn_turn;
            if (_object==obj_jazida) {
                resource.block_type = pick_jazida_type(resource);
                spawns_without_jazida = 0;
            } else if (can_spawn_jazida()) spawns_without_jazida += 1;
            return true;
        }
        instance_destroy(resource,false);
    }
    return false;
};
