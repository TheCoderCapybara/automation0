// Construções usam a grade de 32x32; não centraliza no tile de terreno de 64x64
// O posicionamento já passa o centro da área ocupada e suas dimensões
if (!variable_instance_exists(id, "grid_w")) grid_w = 1;
if (!variable_instance_exists(id, "grid_h")) grid_h = 1;

// A fabricação ocorre no inventário; o posicionamento no mapa é instantâneo.
// As construções de verdade (replantadora etc.) são filhas deste objeto e só definem o sprite e o que fazem pronta.
// Ordem de desenho pela base: quanto mais embaixo na tela, mais na frente (depth = -base da máscara)
depth = -bbox_bottom;

// Construção
build_time = 5 * game_get_speed(gamespeed_fps);  // Mantido para compatibilidade com saves
build_progress = build_time;
is_built = true;
access_range = 384;      // Distância máxima para acessar o inventário
build_range = 96;        // Distância máxima do jogador para construir (o tile ao lado, contando a diagonal)
player_near = false;     // true enquanto o jogador está ao alcance

// Vida da construção
hp_max = 100;
hp = hp_max;
health_bar_duration = 120;
select_start = -1;

// Estado industrial
input_slots = array_create(0);
output_slots = array_create(0);
is_belt = string_pos("esteira", item_type) == 1 || item_type == "divisor" || item_type == "unificador";
route_next = 0;
route_input = 0;
route_output = 0;
port_owner = noone;
footprint_owner = noone;
active_recipe = -1;
recipe_mode = 0; // 0 = placas, 1 = fios (prensa)
export_enabled = false; // Depósitos podem alimentar linhas sob comando.
export_filter = "";
export_reserve = 0;
supply_cursor = 0;
module_speed = 0;
module_efficiency = 0;
module_limit = 12;
installed_modules=[0,0,0];
// Limites por tipo: [capacidade, velocidade, eficiência]. Níveis antigos ficam separados.
module_cap = function(_slot) {
    if (_slot<0 || _slot>2) return 0;
    if (item_type=="deposito") return _slot==0 ? 1 : 0;
    if (item_type=="gerador") return _slot==1 ? 0 : 1;
    if (item_type=="replantadora") return _slot==1 ? 1 : 0;
    if (item_type=="plantacao") return _slot==2 ? 0 : 1;
    if (is_belt) return _slot==1 ? 1 : 0;
    if (item_type=="estacao_manutencao" || is_extractor || is_harvester || array_length(industrial_recipes)>0) return 1;
    return 0;
};
module_supported = function() { return module_cap(0)+module_cap(1)+module_cap(2)>0; };
// Reembolso exclusivo de melhorias antigas (não converte materiais em módulos).
module_cost = function(_kind,_level) {
    var types = _kind == "speed" ? ["gear","bearing","memory","data_core"] : ["ceramic","sensor","memory","data_core"];
    return {type:types[min(3,floor(_level/3))],qty:2+(_level mod 3)};
};
local_stack_limit = function() {
    return floor(ITEM_STACK_LIMIT*(1+0.25*installed_modules[0]+(item_type=="deposito" && instance_exists(obj_game)?0.25*obj_game.upgrade_level("spec_storage"):0)));
};
module_can_remove = function(_slot) {
    if (_slot!=0 || item_type=="gerador") return true;
    var _limit=floor(ITEM_STACK_LIMIT*(1+(item_type=="deposito" && instance_exists(obj_game)?0.25*obj_game.upgrade_level("spec_storage"):0)));
    var _all=array_concat(input_slots,output_slots);
    if (fuel_slot!=undefined) array_push(_all,fuel_slot);
    for (var _i=0;_i<array_length(_all);_i++) if (_all[_i]!=undefined && _all[_i].qty>_limit) return false;
    return true;
};
specialty_family=scr_specialty_build(item_type);
specialty_speed=function() { return instance_exists(obj_game)?obj_game.upgrade_factor("spec_speed_"+specialty_family,0.25):1; };
specialty_eff=function() { return instance_exists(obj_game)?obj_game.upgrade_factor("spec_eff_"+specialty_family,0.25):1; };
local_speed = function() { return specialty_speed()*(item_type=="esteira_expressa" ? 3 : (item_type=="esteira_rapida" || item_type=="forno_eletrico" ? 2 : (item_type=="montadora_rapida" ? 1.8 : (item_type=="prensa_industrial" ? 1.5 : 1))))*(1+0.15*module_speed+0.25*installed_modules[1]); };
local_efficiency = function() { return specialty_eff()*(item_type=="montadora_rapida" ? 1.5 : 1)*(1+0.15*module_efficiency+0.25*installed_modules[2]); };

filter_type = ""; // Divisor sem filtro alterna as duas saídas.
produced_total = 0;
industrial_frames = 0;

// Receitas: ingredientes de tipos distintos, produto único e complexidade
industrial_recipes = scr_industrial_recipes(item_type);
last_crop="";
worker_roles=array_create(5,0); // 0 coleta, 1 transporte, 2 manutenção
worker_vis_x=array_create(5,x);
worker_vis_y=array_create(5,y);
worker_cargo=array_create(5,"");
worker_task_x=array_create(5,x);
worker_task_y=array_create(5,y);
worker_task_age=array_create(5,0);
worker_scan_cursor=array_create(5,0);
demand_priority=false;
alt_indices=[];
for (var _ai=0;_ai<array_length(industrial_recipes);_ai++) if (industrial_recipes[_ai][$ "alt"]!=undefined) array_push(alt_indices,_ai);
is_harvester = item_type == "colhedora" || item_type == "pedreira";
harvest_object = item_type == "colhedora" ? obj_tree : obj_rock;
harvest_product = item_type == "colhedora" ? "log" : "stone";
harvest_qty = item_type == "colhedora" ? 4 : 2;
harvest_time = 4 * game_get_speed(gamespeed_fps);
harvest_range = 112;
harvest_target = noone;
find_harvest_target = function() {
    if (instance_exists(harvest_target) && harvest_target.hp > 0
        && point_distance(x,y,harvest_target.x,harvest_target.y) <= harvest_range) return harvest_target;
    if (harvest_target != noone) machine_timer = 0;
    harvest_target = noone;
    var best = harvest_range;
    with (harvest_object) {
        var distance = point_distance(x,y,other.x,other.y);
        if (hp > 0 && distance <= best) {
            best = distance;
            other.harvest_target = id;
        }
    }
    return harvest_target;
};
is_extractor = item_type == "extrator_mineral";
deposit_target = noone;
deposit_checked = false;
deposit_last_type = "";
prospection_count = 0;
extraction_time = 3 * game_get_speed(gamespeed_fps);
belt_turn = 0;
if (item_type == "esteira_direita") belt_turn = -90;
if (item_type == "esteira_esquerda") belt_turn = 90;
// Combustível separado dos ingredientes, inclusive nas esteiras.
electric_only = item_type=="forno_eletrico" || item_type=="prensa_industrial";
has_fuel_slot = !is_belt && !electric_only && item_type != "deposito" && item_type != "sell_box" && item_type != "replantadora" && item_type != "poste" && item_type != "painel_solar" && item_type != "acumulador";
fuel_slot = undefined;
if (item_type == "deposito") input_slots = array_create(10, undefined);
if (item_type == "estacao_manutencao") input_slots = array_create(5, undefined);
if (item_type == "serraria") {
    input_slots = array_create(2, undefined);
    output_slots = array_create(2, undefined);
} else if (array_length(industrial_recipes) > 0) {
    input_slots = array_create(5, undefined);
    output_slots = array_create(5, undefined);
}
if (is_extractor || is_harvester) output_slots = array_create(5, undefined);
if (item_type=="cabana_extracao") { input_slots=array_create(2,undefined); output_slots=array_create(5,undefined); }
if (item_type=="curral") { input_slots=array_create(1,undefined); output_slots=array_create(5,undefined); }
if (item_type=="plantacao") has_fuel_slot=false;
worker_targets=array_create(5,noone);
worker_clock=array_create(5,0);
worker_retry=array_create(5,0);
worker_food_retry=0;
worker_limit=function() { return instance_exists(obj_game) && obj_game.tech_has("monkey_mastery") ? 5 : 3; };
worker_role=function(_i) {
    if (!instance_exists(obj_game) || obj_game.upgrade_level("worker_roles")<=0) return 0;
    var _role=worker_roles[_i];
    if (_role==2 && obj_game.upgrade_level("worker_repair")<=0) return 0;
    return clamp(_role,0,2);
};
worker_count=function() {
    if (item_type!="cabana_extracao" || input_slots[0]==undefined || input_slots[0].type!="monkey") return 0;
    return min(worker_limit(),input_slots[0].qty);
};
worker_tool=function() {
    return item_type=="cabana_extracao" && instance_exists(obj_game) && obj_game.tech_has("monkey_tools") && input_slots[1]!=undefined && input_slots[1].type=="monkey_tool";
};
worker_in_range=function(_x,_y) {
    var _left=(floor(x/64)-2)*64;
    var _top=(floor(y/64)-2)*64;
    return _x>=_left && _x<_left+256 && _y>=_top && _y<_top+256;
};
worker_eligible=function(_r) {
    if (!instance_exists(_r) || _r.hp<=0 || _r.object_index==obj_jazida || _r.object_index==obj_wild_monkey) return false;
    if (!worker_in_range(_r.x,_r.y)) return false;
    if (_r.object_index==obj_tree || _r.object_index==obj_rock) return worker_tool();
    if (scr_wild_animal(_r.object_index)!="") return false;
    return array_length(scr_wild_yield(_r.object_index))>0;
};
worker_target=function(_index) {
    var _target=worker_targets[_index];
    if (worker_eligible(_target)) return _target;
    if (worker_retry[_index]>0) { worker_retry[_index]-=1; return noone; }
    worker_retry[_index]=15;
    _target=noone;
    var _best=infinity;
    with (obj_parent_breakable) {
        if (!other.worker_eligible(id)) continue;
        var _assigned=false;
        for (var _j=0;_j<5;_j++) if (_j!=_index && other.worker_targets[_j]==id) _assigned=true;
        if (_assigned) continue;
        var _dist=point_distance(x,y,other.x,other.y);
        if (_dist<_best) { _best=_dist; _target=id; }
    }
    worker_targets[_index]=_target;
    worker_clock[_index]=0;
    return _target;
};
// Capacidade de lotes heterogêneos: simula as pilhas sem modificar o buffer.
worker_room=function(_loot) {
    var _free=0;
    for (var _i=0;_i<array_length(output_slots);_i++) if (output_slots[_i]==undefined) _free+=1;
    for (var _i=0;_i<array_length(_loot);_i++) {
        var _left=_loot[_i].qty;
        for (var _j=0;_j<array_length(output_slots);_j++) {
            var _entry=output_slots[_j];
            if (_entry!=undefined && _entry.type==_loot[_i].type) _left-=max(0,local_stack_limit()-_entry.qty);
        }
        _free-=ceil(max(0,_left)/local_stack_limit());
    }
    return _free>=0;
};
worker_deliver=function(_type) {
    if (instance_exists(obj_game) && obj_game.tech_has("monkey_logistics")) {
        var _advanced=obj_game.tech_has("monkey_industry");
        var _best=noone;
        var _dist=infinity;
        with (obj_parent_construcao) {
            if (id==other.id || hp<=0 || !is_built || is_belt || item_type=="sell_box" || item_type=="cabana_extracao") continue;
            if (item_type!="deposito" && !_advanced) continue;
            if (!other.worker_in_range(x,y) || !can_receive_cargo(_type)) continue;
            var _d=point_distance(x,y,other.x,other.y)+(item_type=="deposito"?256:0);
            if (_d<_dist) { _best=id; _dist=_d; }
        }
        if (_best!=noone && _best.put_item(_type,false)) {
            obj_game.feature_add(_best.item_type=="deposito"?"helper_depot":"helper_machine");
            return true;
        }
    }
    return put_item(_type,true);
};
// A especialização logística também permite abastecimento a partir da saída e de depósitos que autorizam exportação.
worker_restock=function() {
    if (fuel_timer>0 || fuel_slot!=undefined || !instance_exists(obj_game) || !obj_game.tech_has("monkey_logistics")) return;
    if (worker_food_retry>0) { worker_food_retry-=1; return; }
    worker_food_retry=30;
    for (var _i=0;_i<array_length(output_slots);_i++) {
        var _entry=output_slots[_i];
        if (_entry!=undefined && scr_worker_food(_entry.type)) {
            if (put_fuel(_entry.type)) { take_supply(_i); obj_game.feature_add("helper_food"); }
            return;
        }
    }
    var _source=noone;
    var _slot=-1;
    var _best=infinity;
    with (obj_parent_construcao) {
        if (item_type!="deposito" || !export_enabled || hp<=0 || !is_built || !other.worker_in_range(x,y)) continue;
        var _d=point_distance(x,y,other.x,other.y);
        if (_d>=_best) continue;
        for (var _j=0;_j<array_length(input_slots);_j++) {
            var _entry=input_slots[_j];
            if (_entry!=undefined && scr_worker_food(_entry.type) && supply_allowed(_j)) {
                _source=id; _slot=_j; _best=_d; break;
            }
        }
    }
    if (_source!=noone && _source.supply_allowed(_slot)) {
        var _type=_source.input_slots[_slot].type;
        if (put_fuel(_type)) { _source.take_supply(_slot); obj_game.feature_add("helper_food"); }
    }
};
// Transporta apenas estoque real autorizado; consome alimento antes da transação.
worker_service=function(_i) {
    var _role=worker_role(_i);
    if (_role==0) return;
    worker_targets[_i]=noone;
    worker_task_age[_i]=max(0,worker_task_age[_i]-1);
    if (worker_task_age[_i]>0) return;
    worker_retry[_i]=max(0,worker_retry[_i]-1);
    if (worker_retry[_i]>0) return;
    worker_retry[_i]=20;
    var _source=noone; var _target=noone; var _slot=-1; var _kind=""; var _best=infinity;
    // Uma busca por tentativa, limitada ao quadrado da cabana.
    var _sources=[]; var _targets=[];
    with (obj_parent_construcao) {
        if (id==other.id || !is_built || hp<=0 || !other.worker_in_range(x,y) || is_belt || item_type=="sell_box" || item_type=="cabana_extracao") continue;
        if (array_length(get_supply_slots())>0) array_push(_sources,id);
        if (_role==2 ? hp<hp_max : true) array_push(_targets,id);
    }
    // Limite por tentativa preserva desempenho; não modifica estoque enquanto procura.
    worker_scan_cursor[_i]=(worker_scan_cursor[_i]+17) mod max(1,array_length(_sources)*max(1,array_length(_targets)));
    for (var _s=0;_s<min(16,array_length(_sources));_s++) {
        var _src=_sources[(_s+worker_scan_cursor[_i]) mod array_length(_sources)];
        var _slots=_src.get_supply_slots();
        for (var _j=0;_j<array_length(_slots);_j++) {
            if (!_src.supply_allowed(_j)) continue;
            var _type=_slots[_j].type;
            if (_role==2 && _type!="repair_kit") continue;
            for (var _t=0;_t<min(16,array_length(_targets));_t++) {
                var _dst=_targets[(_t+floor(worker_scan_cursor[_i]/max(1,array_length(_sources)))) mod array_length(_targets)];
                if (_dst==_src || (_role==1 && (!_dst.can_receive_cargo(_type) || (_src.item_type=="deposito" && _dst.item_type=="deposito")))) continue;
                var _d=point_distance(x,y,_src.x,_src.y)+point_distance(_src.x,_src.y,_dst.x,_dst.y)+(_role==1 && _dst.item_type=="deposito"?512:0);
                if (_d<_best) { _best=_d; _source=_src; _target=_dst; _slot=_j; _kind=_type; }
            }
        }
    }
    if (_source==noone || _target==noone) return;
    worker_restock();
    // Reserva custo de uma tarefa (segundos de trabalho), sem atravessar estoque vazio.
    if (fuel_timer<=0 && !food_work(1)) return;
    var _cost=round(3*game_get_speed(gamespeed_fps)/specialty_eff());
    if (fuel_timer<_cost) { fuel_timer=0; return; }
    if (!_source.supply_allowed(_slot)) return;
    if (_role==2) {
        if (_target.hp>=_target.hp_max) return;
        if (_source.take_supply(_slot)!="repair_kit") return;
        _target.hp=min(_target.hp_max,_target.hp+25);
        _target.alarm[0]=_target.health_bar_duration;
    } else {
        if (!_target.put_item(_kind,false)) return;
        _source.take_supply(_slot);
    }
    fuel_timer-=_cost;
    obj_game.feature_add(_role==2?"helper_repair":"helper_transport");
    worker_cargo[_i]=_kind;
    worker_task_x[_i]=_target.x; worker_task_y[_i]=_target.y;
    worker_vis_x[_i]=_source.x; worker_vis_y[_i]=_source.y;
    worker_task_age[_i]=max(1,round(3*game_get_speed(gamespeed_fps)/specialty_speed()));
};
food_work=function(_workers) {
    if (fuel_timer<=0 && fuel_slot!=undefined && is_fuel(fuel_slot.type)) {
        fuel_duration=get_fuel_duration(fuel_slot.type);
        fuel_timer=fuel_duration;
        fuel_slot.qty-=1;
        if (fuel_slot.qty<=0) fuel_slot=undefined;
    }
    if (fuel_timer<=0) return false;
    fuel_timer=max(0,fuel_timer-max(1,_workers)/specialty_eff());
    return true;
};
machine_timer = 0;
// Visual only: no RNG, no simulation side effects.
visual_age=0;
visual_work=false;
visual_phase=0;
visual_transfer=0;
visual_transfer_type="";
visual_transfer_x=x;
visual_transfer_y=y;
mark_work=function() {
    if (!visual_work) visual_phase=(visual_phase+max(0.2,local_speed())) mod 3600;
    visual_work=true;
};
production_flash = 0;
production_flash_type = "";
production_flash_qty=0;
maintenance_target = noone;
maintenance_retry = 0;
find_planted_tree = function() {
    var tree = noone;
    with (obj_tree) {
        if (x == other.x && (y == other.y || y == other.y + 12)) tree = id;
    }
    return tree;
};
output_timer = 0;
production_time = 2 * game_get_speed(gamespeed_fps);
production_qty = 2;
output_interval = max(1, production_time / (production_qty * 2));
belt_item = "";
belt_progress = 0;
fuel_timer = 0;
fuel_duration = 10 * game_get_speed(gamespeed_fps);

// Tronco: 10 segundos; tábua: 5 segundos; carvão: 20 segundos.
get_fuel_duration = function(_type) {
    var seconds = 10;
    if (item_type=="cabana_extracao") return (_type=="meal"?48:(_type=="bread"?28:18))*game_get_speed(gamespeed_fps);
    if (item_type=="curral") return (_type=="animal_feed"?30:15)*game_get_speed(gamespeed_fps);
    if (_type == "plank") seconds = 5;
    if (_type == "ore_coal") seconds = 20;
    if (_type == "charcoal") seconds = 15;
    if (_type == "briquette") seconds = 24;
    if (instance_exists(obj_game)) seconds *= obj_game.upgrade_factor("fuel",0.15);
    return round(seconds * game_get_speed(gamespeed_fps));
};
port_angle = 0;
if (variable_instance_exists(id, "initial_angle")) port_angle = initial_angle;

is_fuel = function(_type) {
    if (item_type=="cabana_extracao") return scr_worker_food(_type);
    if (item_type=="curral") return scr_pen_food(_type);
    return _type == "log" || _type == "plank" || _type == "ore_coal" || _type == "charcoal" || _type == "briquette";
};

// Modos anteriores permanecem nos mesmos índices; alternativas são anexadas.
legacy_modes=function() {
    if (item_type=="prensa" || item_type=="montadora" || item_type=="integrador" || item_type=="forno_ceramico" || item_type=="usinadora" || item_type=="fotolitografia" || item_type=="centro_dados") return 2;
    return 1;
};
rotation_mode=function() { return item_type=="plantacao" && recipe_mode==array_length(industrial_recipes) && instance_exists(obj_game) && obj_game.upgrade_level("crop_rotation")>0; };
recipe_batch_qty=function(_recipe) {
    return _recipe.qty+(rotation_mode() && last_crop!="" && last_crop!=_recipe.product ? 1 : 0);
};
recipe_mode_count = function() {
    if (scr_new_processor(item_type)) return array_length(industrial_recipes)+(item_type=="plantacao" && instance_exists(obj_game) && obj_game.upgrade_level("crop_rotation")>0 ? 1:0);
    if (array_length(alt_indices)>0) return legacy_modes()+array_length(alt_indices);
    if (item_type == "prensa" || item_type == "montadora" || item_type == "integrador"
        || item_type == "forno_ceramico" || item_type == "usinadora" || item_type == "fotolitografia" || item_type == "centro_dados") return 2;
    return 0;
};
recipe_mode_available = function(_mode) {
    if (item_type=="plantacao" && _mode==array_length(industrial_recipes)) return instance_exists(obj_game) && obj_game.upgrade_level("crop_rotation")>0;
    if (scr_new_processor(item_type)) return _mode>=0 && _mode<array_length(industrial_recipes) && scr_industrial_recipe_ready(item_type,industrial_recipes[_mode]);
    if (array_length(alt_indices)>0 && _mode>=legacy_modes()) {
        var _idx=_mode-legacy_modes();
        return _idx<array_length(alt_indices) && scr_industrial_recipe_ready(item_type,industrial_recipes[alt_indices[_idx]]);
    }
    if (item_type == "integrador") return scr_recipe_available(item_type,_mode==0 ? "server" : "supercomputer");
    if (item_type == "centro_dados") return scr_recipe_available(item_type,_mode==0 ? "memory" : "data_core");
    if (scr_new_processor(item_type)) return scr_recipe_available(item_type,industrial_recipes[clamp(_mode,0,array_length(industrial_recipes)-1)].product);
    return true;
};
recipe_mode_name = function(_mode) {
    if (item_type=="plantacao" && _mode==array_length(industrial_recipes)) return "Rotação";
    if (!scr_new_processor(item_type) && array_length(alt_indices)>0) {
        if (_mode>=legacy_modes()) return industrial_recipes[alt_indices[clamp(_mode-legacy_modes(),0,array_length(alt_indices)-1)]].name;
        if (legacy_modes()==1) return "Padrão";
    }
    if (scr_new_processor(item_type)) return industrial_recipes[clamp(_mode,0,array_length(industrial_recipes)-1)].name;
    if (item_type == "prensa") return _mode == 0 ? "Placas" : "Fios";
    if (item_type == "montadora") return _mode == 0 ? "Motores" : "Circuitos";
    if (item_type == "integrador") return _mode == 0 ? "Servidores" : "Supercomp.";
    if (item_type == "forno_ceramico") return _mode == 0 ? "Cerâmica" : "Vidro";
    if (item_type == "usinadora") return _mode == 0 ? "Engrenagens" : "Rolamentos";
    if (item_type == "fotolitografia") return _mode == 0 ? "Fibra óptica" : "Sensores";
    if (item_type == "centro_dados") return _mode == 0 ? "Memória" : "Núcleo";
    return "";
};
recipe_allowed = function(_recipe) {
    if (!scr_industrial_recipe_ready(item_type,_recipe)) return false;
    if (rotation_mode()) return true;
    if (scr_new_processor(item_type)) return _recipe.name==industrial_recipes[clamp(recipe_mode,0,array_length(industrial_recipes)-1)].name;
    if (array_length(alt_indices)>0 && recipe_mode>=legacy_modes()) {
        var _idx=recipe_mode-legacy_modes();
        return _idx<array_length(alt_indices) && _recipe.name==industrial_recipes[alt_indices[_idx]].name;
    }
    if (_recipe[$ "alt"]!=undefined) return false;
    if (item_type == "forno_ceramico" || item_type == "usinadora" || item_type == "fotolitografia" || item_type == "centro_dados") {
        return _recipe.product == industrial_recipes[clamp(recipe_mode,0,1)].product;
    }
    if (item_type == "montadora") return _recipe.product == (recipe_mode == 0 ? "motor" : "circuit");
    if (item_type == "integrador") return _recipe.product == (recipe_mode == 0 ? "server" : "supercomputer");
    if (item_type != "prensa") return true;
    if (recipe_mode == 1) return string_pos("_wire", _recipe.product) > 0;
    return string_pos("_plate", _recipe.product) > 0;
};

// Consumo local sem consultar a rede: usado também pelo gerador.
burn_fuel = function() {
    if (!has_fuel_slot) return true;
    if (fuel_timer <= 0 && fuel_slot != undefined && is_fuel(fuel_slot.type)) {
        fuel_duration = get_fuel_duration(fuel_slot.type);
        fuel_slot.qty -= 1;
        if (fuel_slot.qty <= 0) fuel_slot = undefined;
        fuel_timer = fuel_duration;
    }
    if (fuel_timer <= 0) return false;
    fuel_timer = max(0,fuel_timer-1/local_efficiency());
    return true;
};

// Energia elétrica é opcional; o combustível local é a reserva.
power_revision_seen = -1;
power_candidates = [];
power_component = -1;
generator_epoch = -1;
generator_load = 0;
generator_capacity = 4;
generator_online = false;
battery_capacity = 30*game_get_speed(gamespeed_fps);
battery_energy = 0;
is_power_node = item_type == "gerador" || item_type == "poste" || item_type == "painel_solar" || item_type == "acumulador";
last_grid_frame = -100;
// Energia acumulada em unidades de trabalho de um frame (máximo de um pedido).
grid_work_credit = 0;
belt_ready = false;
provide_power = function(_frame) {
    if (item_type == "painel_solar" || item_type == "acumulador") {
        if (generator_epoch != _frame) { generator_epoch = _frame; generator_load = 0; }
        if (item_type == "painel_solar") {
            if (!instance_exists(obj_game) || generator_load >= obj_game.solar_capacity()) return false;
        } else {
            if (generator_load >= 2 || battery_energy < 1) return false;
            battery_energy -= 1;
        }
        generator_load += 1;
        return true;
    }
    if (generator_epoch != _frame) {
        generator_epoch = _frame;
        generator_load = 0;
        generator_online = burn_fuel();
    }
    if (!generator_online || generator_load >= generator_capacity) return false;
    generator_load += 1;
    return true;
};
use_fuel = function() {
    if (item_type=="cabana_extracao" || item_type=="curral") return food_work(1);
    if (!electric_only && !has_fuel_slot) return true;
    // Eficiência também reduz pedidos à rede. Um pedido bem-sucedido compra
    // até local_efficiency() frames de trabalho, sem acumular energia ociosa.
    if (item_type!="gerador" && instance_exists(obj_game)) {
        if (grid_work_credit<1 && obj_game.request_power(id)) grid_work_credit+=local_efficiency();
        if (grid_work_credit>=1) {
            grid_work_credit-=1;
            last_grid_frame=obj_game.power_frame;
            return true;
        }
    }
    if (electric_only) return false;
    return burn_fuel();
};
grid_powered = function() {
    return instance_exists(obj_game) && obj_game.power_frame-last_grid_frame <= 1;
};
energy_available = function() { if (item_type=="cabana_extracao" || item_type=="curral") return fuel_timer>0 || fuel_slot!=undefined; return electric_only ? (grid_powered() || grid_work_credit>=1) : (!has_fuel_slot || grid_powered() || grid_work_credit>=1 || fuel_timer > 0 || fuel_slot != undefined); };

// Combustível nunca participa dos ingredientes da receita.
fuel_space = function(_type) {
    if (!has_fuel_slot || !is_fuel(_type)) return 0;
    if (fuel_slot == undefined) return local_stack_limit();
    if (fuel_slot.type != _type) return 0;
    return max(0, local_stack_limit() - fuel_slot.qty);
};
put_fuel = function(_type) {
    if (fuel_space(_type) <= 0) return false;
    if (fuel_slot == undefined) fuel_slot = {type: _type, qty: 1};
    else fuel_slot.qty += 1;
    return true;
};

// Caixa de venda ou pesquisa: retorna a quantidade realmente aceita.
deposit_box = function(_type,_qty,_automated=false) {
    if (item_type != "sell_box" || !instance_exists(obj_game) || _qty <= 0) return 0;
    return obj_game.sell_item(_type,_qty,_automated) > 0 ? _qty : 0;
};

// Insere uma unidade em um inventário industrial
put_item = function(_type, _output) {
    if (!_output && (item_type=="cabana_extracao" || item_type=="curral")) {
        var _slot=-1;
        var _limit=1;
        if (item_type=="cabana_extracao") {
            if (_type=="monkey") { _slot=0; _limit=worker_limit(); }
            else if (_type=="monkey_tool" && instance_exists(obj_game) && obj_game.tech_has("monkey_tools")) _slot=1;
        } else if (array_contains(["cow","chicken","pig"],_type)) _slot=0;
        if (_slot<0) return put_fuel(_type);
        if (input_slots[_slot]==undefined) { input_slots[_slot]={type:_type,qty:1}; return true; }
        if (input_slots[_slot].type!=_type || input_slots[_slot].qty>=_limit) return false;
        input_slots[_slot].qty+=1;
        return true;
    }
    var slots = input_slots;
    if (_output) slots = output_slots;
    if (!_output && item_type == "sell_box") return deposit_box(_type,1,true) == 1;
    if (!_output && !accept_input(_type)) return put_fuel(_type);
    for (var i = 0; i < array_length(slots); i++) {
        if (slots[i] != undefined && slots[i].type == _type && slots[i].qty < local_stack_limit()) {
            slots[i].qty += 1;
            return true;
        }
    }
    for (var i = 0; i < array_length(slots); i++) {
        if (slots[i] == undefined) {
            slots[i] = { type: _type, qty: 1 };
            if (_output) output_slots = slots; else input_slots = slots;
            return true;
        }
    }
    if (!_output) return put_fuel(_type);
    return false;
};

// Cada porta ocupa exatamente uma célula da grade.
// Na direção inicial, a linha superior liga a entrada à saída.
get_port = function(_output) {
    var dir = port_angle;
    var px = 0;
    var py = 0;
    if (grid_w == 2 && grid_h == 2) {
        px = -16;
        if (_output) px = 16;
        py = -16;
    }
    return {
        x: round(x + px * dcos(dir) + py * dsin(dir)),
        y: round(y - px * dsin(dir) + py * dcos(dir))
    };
};

// A direção de saída pode diferir da entrada nas curvas
get_port_angle = function(_output) {
    if (_output) return (port_angle + belt_turn + 360) mod 360;
    return port_angle;
};

// Portas adicionais: divisor sai à direita; unificador recebe pela lateral inferior
port_count = function(_output) {
    if (item_type == "replantadora" || item_type == "poste" || item_type == "painel_solar" || item_type == "acumulador") return 0;
    if (_output && (item_type == "sell_box" || item_type == "gerador" || item_type == "estacao_manutencao")) return 0;
    if (!_output && (is_extractor || is_harvester)) return 0;
    if (_output && item_type == "divisor") return 2;
    if (!_output && item_type == "unificador") return 2;
    return 1;
};
route_angle = function(_output, _index) {
    var dir = get_port_angle(_output);
    if (_index == 1) {
        if (_output) dir -= 90;
        else dir += 90;
    }
    return (dir + 360) mod 360;
};
port_key = function(_output, _x, _y, _dir) {
    return string(_output) + ":" + string(round(_x)) + ":" + string(round(_y)) + ":" + string(_dir);
};

// Registra apenas quando a construção fica pronta ou o controlador muda
register_ports = function() {
    if (instance_exists(port_owner)) return;
    var world = instance_find(obj_game,0);
    if (world == noone) return;
    port_owner = world;
    if (is_belt) world.world_index.belt_index[$ string(round(x))+":"+string(round(y))] = id;
    for (var side = 0; side < 2; side++) {
        var out = side == 1;
        var port = get_port(out);
        for (var i = 0; i < port_count(out); i++) {
            var key = port_key(out,port.x,port.y,route_angle(out,i));
            world.world_index.port_index[$ key] = id;
        }
    }
};
unregister_ports = function() {
    if (!instance_exists(port_owner)) return;
    if (is_belt) {
        var key = string(round(x))+":"+string(round(y));
        if (port_owner.world_index.belt_index[$ key] == id) variable_struct_remove(port_owner.world_index.belt_index,key);
    }
    for (var side = 0; side < 2; side++) {
        var out = side == 1;
        var port = get_port(out);
        for (var i = 0; i < port_count(out); i++) {
            var key = port_key(out,port.x,port.y,route_angle(out,i));
            if (port_owner.world_index.port_index[$ key] == id) variable_struct_remove(port_owner.world_index.port_index,key);
        }
    }
    port_owner = noone;
};
get_route = function(_output, _index) {
    if (_index >= port_count(_output) || !instance_exists(port_owner)) return noone;
    var port = get_port(_output);
    var dir = route_angle(_output,_index);
    var dist = 32;
    if (!_output) dist = -32;
    var tx = round(port.x + lengthdir_x(dist,dir));
    var ty = round(port.y + lengthdir_y(dist,dir));
    var key = port_key(!_output,tx,ty,dir);
    var target = port_owner.world_index.port_index[$ key];
    if (target == undefined || !instance_exists(target)) return noone;
    if (!target.is_built || target.hp <= 0 || target == id) return noone;
    var candidate = target.get_port(!_output);
    if (candidate.x != tx || candidate.y != ty) return noone;
    for (var i = 0; i < target.port_count(!_output); i++) {
        if (target.route_angle(!_output,i) == dir) return target;
    }
    return noone;
};
get_connection = function(_output) { return get_route(_output,0); };

accept_input = function(_type) {
    if (item_type=="cabana_extracao") return (_type=="monkey" && worker_count()<worker_limit()) || (_type=="monkey_tool" && instance_exists(obj_game) && obj_game.tech_has("monkey_tools") && input_slots[1]==undefined);
    if (item_type=="curral") return array_contains(["cow","chicken","pig"],_type) && input_slots[0]==undefined;
    if (is_belt) return false;
    if (is_extractor || is_harvester) return false;
    if (item_type == "deposito") return true;
    if (item_type == "estacao_manutencao") return _type == "repair_kit";
    for (var i = 0; i < array_length(industrial_recipes); i++) {
        if (!recipe_allowed(industrial_recipes[i])) continue;
        var ingredients = industrial_recipes[i].ingredients;
        for (var j = 0; j < array_length(ingredients); j++) {
            if (ingredients[j].type == _type) return true;
        }
    }
    return false;
};
has_ingredients = function(_recipe) {
    for (var i = 0; i < array_length(_recipe.ingredients); i++) {
        var ingredient = _recipe.ingredients[i];
        var qty = 0;
        for (var j = 0; j < array_length(input_slots); j++) {
            var entry = input_slots[j];
            if (entry != undefined && entry.type == ingredient.type) qty += entry.qty;
        }
        if (qty < ingredient.qty) return false;
    }
    return true;
};
slot_space = function(_slots, _type) {
    var space = 0;
    for (var i = 0; i < array_length(_slots); i++) {
        var entry = _slots[i];
        if (entry == undefined) space += local_stack_limit();
        else if (entry.type == _type) space += max(0,local_stack_limit() - entry.qty);
    }
    return space;
};
output_space = function(_type) { return slot_space(output_slots,_type); };
consume_recipe = function(_recipe) {
    for (var i = 0; i < array_length(_recipe.ingredients); i++) {
        var ingredient = _recipe.ingredients[i];
        var left = ingredient.qty;
        for (var j = 0; j < array_length(input_slots) && left > 0; j++) {
            var entry = input_slots[j];
            if (entry == undefined || entry.type != ingredient.type) continue;
            var amount = min(left,entry.qty);
            entry.qty -= amount;
            left -= amount;
            if (entry.qty <= 0) input_slots[j] = undefined;
        }
    }
    var _qty=recipe_batch_qty(_recipe);
    if (instance_exists(obj_game)) {
        var _alt=_recipe[$ "alt"];
        if (_alt!=undefined) { obj_game.feature_add("alternate"); obj_game.feature_add(_alt); }
        if (electric_only) obj_game.feature_add("electric_factory");
        if (item_type=="plantacao") {
            obj_game.feature_add("crop_"+_recipe.product);
            if (_qty>_recipe.qty) obj_game.feature_add("rotation");
        }
    }
    repeat (_qty) put_item(_recipe.product,true);
    if (item_type=="plantacao") last_crop=_recipe.product;
    produced_total += _qty;
    production_flash = 24;
    production_flash_type = _recipe.product;
    production_flash_qty=_qty;
    if (instance_exists(obj_game)) obj_game.record_production(_recipe.product,_qty);
};
can_receive_cargo = function(_type) {
    if (is_belt) return belt_item == "" && (belt_ready || energy_available());
    if (item_type == "sell_box") {
        if (!instance_exists(obj_game)) return false;
        return obj_game.get_item_price(_type) != undefined;
    }
    if (accept_input(_type) && slot_space(input_slots,_type) > 0) return true;
    return fuel_space(_type) > 0;
};
choose_route = function() {
    var count = port_count(true);
    if (item_type == "divisor" && filter_type != "") {
        var idx = belt_item == filter_type ? 0 : 1;
        var target = get_route(true,idx);
        if (target != noone && target.can_receive_cargo(belt_item)) return idx;
        return -1;
    }
    if (item_type=="divisor" && demand_priority && instance_exists(obj_game) && obj_game.upgrade_level("demand_routes")>0) {
        var _best=-1; var _score=-1;
        for (var _i=0;_i<count;_i++) {
            var _idx=(route_next+_i) mod count;
            var _dst=get_route(true,_idx);
            if (_dst==noone || !_dst.can_receive_cargo(belt_item)) continue;
            var _need=0;
            if (!_dst.is_belt && _dst.item_type!="deposito" && _dst.item_type!="sell_box" && _dst.accept_input(belt_item)) {
                var _held=0;
                for (var _s=0;_s<array_length(_dst.input_slots);_s++) if (_dst.input_slots[_s]!=undefined && _dst.input_slots[_s].type==belt_item) _held+=_dst.input_slots[_s].qty;
                _need=1000/(1+_held);
            } else if (_dst.is_belt) _need=1;
            if (_need>_score) { _score=_need; _best=_idx; }
        }
        return _best;
    }
    for (var k = 0; k < count; k++) {
        var idx = (route_next+k) mod count;
        var target = get_route(true,idx);
        if (target != noone && target.can_receive_cargo(belt_item)) return idx;
    }
    return -1;
};
finish_transfer = function(_index) {
    if (instance_exists(obj_game) && belt_item!="") {
        if (item_type=="divisor") {
            if (filter_type!="") obj_game.feature_add("filter_route");
            else if (demand_priority && obj_game.upgrade_level("demand_routes")>0) obj_game.feature_add("demand_route");
        }
        if (item_type=="unificador") obj_game.feature_add("merge_route");
        if (item_type=="esteira_expressa") obj_game.feature_add("express_flow");
        if (item_type=="esteira_rapida") obj_game.feature_add("fast_flow");
        if (position_meeting(x,y,obj_chao_jangada)) obj_game.feature_add("bridge_cargo");
    }
    belt_item = "";
    belt_progress = 0;
    route_input = 0;
    route_output = 0;
    if (item_type == "divisor") route_next = (_index+1) mod port_count(true);
};

// Saída controlável de depósitos; as máquinas usam seu buffer de produtos.
get_supply_slots = function() {
    if (item_type == "deposito") return export_enabled ? input_slots : [];
    return output_slots;
};
supply_allowed = function(_index) {
    var slots = get_supply_slots();
    if (_index < 0 || _index >= array_length(slots) || slots[_index] == undefined) return false;
    if (item_type != "deposito") return true;
    var entry = slots[_index];
    if (export_filter != "" && entry.type != export_filter) return false;
    if (export_reserve <= 0) return true;
    var total = 0;
    for (var i=0; i<array_length(input_slots); i++) {
        if (input_slots[i] != undefined && input_slots[i].type == entry.type) total += input_slots[i].qty;
    }
    return total > export_reserve;
};
take_supply = function(_index) {
    if (!supply_allowed(_index)) return "";
    supply_cursor = (_index+1) mod array_length(get_supply_slots());
    if (item_type == "deposito") {
        if (!export_enabled || input_slots[_index] == undefined) return "";
        var entry = input_slots[_index];
        var type = entry.type;
        entry.qty -= 1;
        if (export_reserve>0 && instance_exists(obj_game)) obj_game.feature_add("reserve_export");
        if (entry.qty <= 0) input_slots[_index] = undefined;
        return type;
    }
    if (output_slots[_index] == undefined) return "";
    var entry = output_slots[_index];
    var type = entry.type;
    entry.qty -= 1;
    if (entry.qty <= 0) output_slots[_index] = undefined;
    return type;
};

// Prospecção profunda: conserva linhas existentes após o esgotamento natural.
prospect_cost = function() {
    return {gear:2+min(8,prospection_count),ceramic:4+min(12,prospection_count),money:30+15*prospection_count};
};
prospect_deposit = function() {
    if (!is_extractor || !instance_exists(obj_game) || !instance_exists(obj_draw_GUI)) return false;
    if (!scr_craft_available("extrator_mineral")) {
        obj_game.show_notice("Prospecção exige Mineração e fundição");
        return false;
    }
    // Não cria duas jazidas no mesmo centro, inclusive no frame do esgotamento.
    var occupied = false;
    with (obj_jazida) {
        if (x == other.x && y == other.y) occupied = true;
    }
    if (occupied) { obj_game.show_notice("A jazida ainda ocupa o extrator"); return false; }
    var cost = prospect_cost();
    if (obj_game.money < cost.money || obj_draw_GUI.count_item("gear") < cost.gear || obj_draw_GUI.count_item("ceramic") < cost.ceramic) {
        obj_game.show_notice("Prospecção: "+string(cost.gear)+" engrenagens, "+string(cost.ceramic)+" cerâmicas, "+string(cost.money)+" moedas");
        return false;
    }
    obj_game.money -= cost.money;
    obj_draw_GUI.remove_item("gear",cost.gear);
    obj_draw_GUI.remove_item("ceramic",cost.ceramic);
    var resource = instance_create_layer(x,y,"Instances",obj_jazida);
    resource.prospected = true;
    resource.natural_resource = false;
    if (deposit_last_type != "") resource.block_type = deposit_last_type;
    resource.depth = depth+1;
    deposit_target = resource;
    deposit_checked = true;
    deposit_last_type = resource.block_type;
    prospection_count += 1;
    obj_game.feature_add("prospecting");
    machine_timer = 0;
    obj_game.show_notice("Prospecção concluída: reserva renovada");
    return true;
};

// O centro é fixo; uma jazida esgotada só renasce por prospecção
find_deposit = function() {
    if (instance_exists(deposit_target)) {
        if (deposit_target.object_index == obj_jazida && deposit_target.x == x && deposit_target.y == y && deposit_target.reserve > 0) return deposit_target;
        deposit_target = noone;
    }
    if (deposit_checked) return noone;
    deposit_checked = true;
    // A jazida ocupa 64x64 mesmo se o sprite ou a máscara forem menores.
    var cx = x;
    var cy = y;
    with (obj_jazida) {
        if (x == cx && y == cy && reserve > 0) other.deposit_target = id;
    }
    if (instance_exists(deposit_target)) deposit_last_type = deposit_target.block_type;
    return deposit_target;
};

// Índice da área ocupada, inclusive construções em obra.
register_footprint = function() {
    if (instance_exists(footprint_owner)) return;
    var world = instance_find(obj_game,0);
    if (world == noone) return;
    footprint_owner = world;
    for (var gy = y-grid_h*16; gy < y+grid_h*16; gy += 32) {
        for (var gx = x-grid_w*16; gx < x+grid_w*16; gx += 32) {
            world.world_index.build_index[$ scr_build_cell_key(gx,gy)] = id;
        }
    }
};
unregister_footprint = function() {
    if (!instance_exists(footprint_owner)) return;
    for (var gy = y-grid_h*16; gy < y+grid_h*16; gy += 32) {
        for (var gx = x-grid_w*16; gx < x+grid_w*16; gx += 32) {
            var key = scr_build_cell_key(gx,gy);
            if (footprint_owner.world_index.build_index[$ key] == id) variable_struct_remove(footprint_owner.world_index.build_index,key);
        }
    }
    footprint_owner = noone;
};
register_footprint();
if (is_power_node && instance_exists(obj_game)) obj_game.power_dirty = true;
