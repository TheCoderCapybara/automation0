// Controlador do jogo: dia, dinheiro, imposto e fim de jogo.

// --- Valores ajustáveis (placeholders de balanceamento) ---
day_length_seconds = 120;  // Duração de cada dia, em segundos
tax_base = 10;             // Imposto cobrado no fim do dia 1
tax_growth = 1.5;          // Multiplicador do imposto a cada dia até tax_percent_limit (1.5 = +50%)
tax_percent_limit = 1000;  // A partir daqui o imposto deixa de crescer em porcentagem
tax_step_a = 500;          // Aumento por dia depois do limite, até tax_step_a_limit
tax_step_a_limit = 2000;   // A partir daqui o aumento passa a ser tax_step_b
tax_step_b = 1000;         // Aumento por dia depois de tax_step_a_limit
starting_money = 0;
profile_init();
starting_scenario = variable_global_exists("start_scenario") ? global.start_scenario : "standard";
economy_mode = variable_global_exists("start_economy") ? global.start_economy : "classic";

// Preço de venda de cada tipo de item
item_prices = {};
item_prices[$ "log"] = 1;
item_prices[$ "stone"] = 2;
item_prices[$ "plank"] = 1;
item_prices[$ "component"] = 32;
item_prices[$ "copper_wire"] = 5;
item_prices[$ "iron_plate"] = 5;
item_prices[$ "copper_plate"] = 5;
item_prices[$ "iron_wire"] = 5;
item_prices[$ "block_iron"] = 2;
item_prices[$ "ore_iron"] = 3;
item_prices[$ "bar_iron"] = 10;
item_prices[$ "block_copper"] = 2;
item_prices[$ "ore_copper"] = 3;
item_prices[$ "bar_copper"] = 10;
item_prices[$ "block_coal"] = 2;
item_prices[$ "ore_coal"] = 3;
item_prices[$ "charcoal"] = 4;
item_prices[$ "motor"] = 60;
item_prices[$ "circuit"] = 60;
item_prices[$ "processor"] = 190;
item_prices[$ "server"] = 600;
item_prices[$ "supercomputer"] = 4800;
item_prices[$ "ceramic"] = 5;
item_prices[$ "glass"] = 7;
item_prices[$ "gear"] = 7;
item_prices[$ "bearing"] = 24;
item_prices[$ "optical_fiber"] = 9;
item_prices[$ "sensor"] = 100;
item_prices[$ "memory"] = 260;
item_prices[$ "data_core"] = 7000;

// --- Estado ---
state = "playing";  // "playing", "paused" ou "game_over"
world_ready = false;  // Só obj_island libera o mundo após geração/carregamento completo.
day = 1;
day_length = day_length_seconds * game_get_speed(gamespeed_fps);  // Em frames
day_timer = day_length;
money = starting_money;
days_survived = 0;  // Dias completos (preenchido no fim de jogo)
failed_tax = 0;     // Imposto que não pôde ser pago (preenchido no fim de jogo)

// Evolução da partida: bônus permanentes durante a partida, sem substituir máquinas.
upgrade_levels = {};
pending_upgrades = [];
rerolled_today = false;
upgrade_pool = [
    {key:"production",name:"Engenharia",description:"+10% velocidade de processamento",rarity:"Comum",weight:6},
    {key:"fuel",name:"Eficiência térmica",description:"+15% duração dos combustíveis",rarity:"Comum",weight:6},
    {key:"harvest",name:"Ferramentas reforçadas",description:"+10% dano a recursos",rarity:"Comum",weight:6},
    {key:"belts",name:"Logística",description:"+15% velocidade das esteiras",rarity:"Comum",weight:6},
    {key:"nature",name:"Silvicultura",description:"+10% velocidade de replantio",rarity:"Comum",weight:6},
    {key:"capacity",name:"Abundância",description:"+2 vagas de recursos naturais",rarity:"Rara",weight:3},
    {key:"extraction",name:"Perfuração",description:"+20% velocidade de extração",rarity:"Rara",weight:3},
    {key:"craft",name:"Oficina organizada",description:"+20% velocidade de crafting",rarity:"Rara",weight:3},
    {key:"movement",name:"Mobilidade",description:"+10% velocidade de movimento",rarity:"Rara",weight:3},
    {key:"tax",name:"Incentivo fiscal",description:"-5% imposto, até -40%",rarity:"Épica",weight:1}
];
upgrade_level = function(_key) {
    var value = upgrade_levels[$ _key];
    return value == undefined ? 0 : value;
};
upgrade_factor = function(_key,_amount) {
        return 1 + _amount * upgrade_level(_key);
};
roll_upgrades = function() {
    var candidates = [];
    for (var i = 0; i < array_length(upgrade_pool); i++) {
        if (upgrade_pool[i].key == "tax" && (economy_mode == "free" || upgrade_level("tax") >= 8)) continue;
        if (upgrade_pool[i].key == "movement" && upgrade_level("movement") >= 10) continue;
        array_push(candidates,i);
    }
    pending_upgrades = [];
    repeat (3) {
        var weight = 0;
        for (var i = 0; i < array_length(candidates); i++) weight += upgrade_pool[candidates[i]].weight;
        var roll = random(weight);
        var selected = array_length(candidates)-1;
        for (var i = 0; i < array_length(candidates); i++) {
            roll -= upgrade_pool[candidates[i]].weight;
            if (roll < 0) { selected = i; break; }
        }
        array_push(pending_upgrades,candidates[selected]);
        array_delete(candidates,selected,1);
    }
};
choose_upgrade = function(_index) {
    if (_index < 0 || _index >= array_length(pending_upgrades)) return;
    var choice = upgrade_pool[pending_upgrades[_index]];
    upgrade_levels[$ choice.key] = upgrade_level(choice.key)+1;
    pending_upgrades = [];
    instance_activate_all();
    state = "playing";
    show_notice("Melhoria: "+choice.name);
    // As instâncias só voltam a estar ativas ao fim deste evento.
    save_after_activation = true;
};
open_upgrades = function() {
    if (instance_exists(obj_draw_GUI)) {
        obj_draw_GUI.close_inventory();
        obj_draw_GUI.stop_placing();
        obj_draw_GUI.land_mode = false;
        obj_draw_GUI.bridge_mode = false;
    }
    state = "upgrades";
    instance_deactivate_all(true);
};
reroll_price = function() { return 5 + 5 * floor(day/3); };

// Contratos opcionais: objetivos menores para orientar o início e a indústria.
land_purchases = 0;
sales_total = 0;
sales_units = 0;
production_totals = {};
automated_units = 0;
milestones = {};
progress_check_timer = 0;
save_after_activation = false;
record_production = function(_type,_qty) {
    var previous = production_totals[$ _type];
    if (previous == undefined) previous = 0;
    production_totals[$ _type] = previous + _qty;
};
// Objetivos de progresso da partida e conquistas permanentes.
production_count = function(_key) {
    var amount = production_totals[$ _key];
    return amount == undefined ? 0 : amount;
};
get_milestones = function() {
    return [
        {key:"workshop",name:"Oficina",description:"Produzir 10 tábuas",progress:production_count("plank"),goal:10,reward:15},
        {key:"metal",name:"Metalurgia",description:"Produzir 3 barras de ferro",progress:production_count("bar_iron"),goal:3,reward:25},
        {key:"industry",name:"Indústria",description:"Produzir 3 componentes",progress:production_count("component"),goal:3,reward:50},
        {key:"trade",name:"Logística",description:"Vender 30 itens automaticamente",progress:automated_units,goal:30,reward:35},
        {key:"computer",name:"Computação",description:"Produzir 1 servidor",progress:production_count("server"),goal:1,reward:120},
        {key:"advanced",name:"Supercomputador",description:"Produzir 1 supercomputador",progress:production_count("supercomputer"),goal:1,reward:500},
        {key:"ceramics",name:"Materiais",description:"Produzir 20 cerâmicas",progress:production_count("ceramic"),goal:20,reward:45},
        {key:"precision",name:"Precisão",description:"Produzir 20 rolamentos",progress:production_count("bearing"),goal:20,reward:120},
        {key:"optics",name:"Fotônica",description:"Produzir 20 sensores",progress:production_count("sensor"),goal:20,reward:450},
        {key:"memory",name:"Armazenamento digital",description:"Produzir 20 módulos de memória",progress:production_count("memory"),goal:20,reward:850},
        {key:"datacore",name:"Computação distribuída",description:"Produzir 1 núcleo de dados",progress:production_count("data_core"),goal:1,reward:1200},
        {key:"wood100",name:"Rede de madeira",description:"Produzir 100 tábuas",progress:production_count("plank"),goal:100,reward:100},
        {key:"metal100",name:"Metalurgia em escala",description:"Produzir 100 barras de ferro",progress:production_count("bar_iron"),goal:100,reward:350},
        {key:"copper100",name:"Indústria de cobre",description:"Produzir 100 barras de cobre",progress:production_count("bar_copper"),goal:100,reward:350},
        {key:"trade500",name:"Centro comercial",description:"Vender 500 itens automaticamente",progress:automated_units,goal:500,reward:250},
        {key:"trade2500",name:"Exportador",description:"Vender 2500 itens automaticamente",progress:automated_units,goal:2500,reward:1000},
        {key:"component100",name:"Produção em série",description:"Produzir 100 componentes",progress:production_count("component"),goal:100,reward:1000},
        {key:"server20",name:"Polo tecnológico",description:"Produzir 20 servidores",progress:production_count("server"),goal:20,reward:3000},
        {key:"core10",name:"Rede de computação",description:"Produzir 10 núcleos de dados",progress:production_count("data_core"),goal:10,reward:15000}
    ];
};
check_progress = function() {
    var dirty = false;
    if (economy_mode == "classic" && day > global.automation_profile.best_day) {
        global.automation_profile.best_day = day;
        dirty = true;
    }
    var achievements = [
        ["first_plank",production_count("plank") >= 1],
        ["first_iron",production_count("bar_iron") >= 1],
        ["first_component",production_count("component") >= 1],
        ["first_motor",production_count("motor") >= 1],
        ["first_server",production_count("server") >= 1],
        ["first_supercomputer",production_count("supercomputer") >= 1],
        ["five_days",day >= 6],
        ["land",land_purchases >= 3],
        ["automation",automated_units >= 100]
    ];
    for (var i = 0; i < array_length(achievements); i++) {
        if (achievements[i][1] && profile_unlock(achievements[i][0])) dirty = true;
    }
    if (dirty) profile_save();
    var goals = get_milestones();
    var bonus = 0;
    for (var i = 0; i < array_length(goals); i++) {
        var goal = goals[i];
        if (milestones[$ goal.key] == true || goal.progress < goal.goal) continue;
        milestones[$ goal.key] = true;
        bonus += goal.reward;
    }
    if (bonus > 0) {
        money += bonus;
        show_notice("Objetivo de progresso: +" + string(bonus) + " moedas");
    }
};
// Ilhas compráveis em setores fixos de 8x8 tiles, separados por água.
land_owned = {};
land_key = function(_col,_row) { return string(_col)+":"+string(_row); };
land_rebuild = function() {
    land_owned = {};
    with (obj_chao_grama) {
        var key = other.land_key(floor(x/512),floor(y/512));
        other.land_owned[$ key] = true;
    }
};
land_has = function(_col,_row) {
    return land_owned[$ land_key(_col,_row)] == true;
};
land_can_buy = function(_col,_row) {
    if (_col<0 || _row<0 || _col>=floor(room_width/512) || _row>=floor(room_height/512)) return false;
    if (land_has(_col,_row)) return false;
    return land_has(_col-1,_row) || land_has(_col+1,_row) || land_has(_col,_row-1) || land_has(_col,_row+1);
};
land_price = function() { return 20 + land_purchases*15; };
land_create = function(_col,_row) {
    for (var yy=1;yy<=6;yy++) {
        for (var xx=1;xx<=6;xx++) {
            // Varia os cantos por seed e setor sem alterar a conexão central.
            if ((xx==1 || xx==6) && (yy==1 || yy==6)) {
                var corner = (xx==6 ? 1 : 0)+(yy==6 ? 2 : 0);
                var variant = abs(floor(global.world_seed)+_col*31+_row*17+corner*13) mod 5;
                if (variant != 0) continue;
            }
            var tx=_col*512+xx*64;
            var ty=_row*512+yy*64;
            if (!position_meeting(tx+32,ty+32,obj_chao_grama) && !position_meeting(tx+32,ty+32,obj_chao_jangada)) instance_create_layer(tx,ty,"Instances",obj_chao_grama);
        }
    }
    land_owned[$ land_key(_col,_row)] = true;
};
buy_land = function(_col,_row) {
    if (!land_can_buy(_col,_row)) return false;
    var price = land_price();
    if (money < price) { show_notice("Moedas insuficientes"); return false; }
    money -= price;
    land_purchases += 1;
    land_create(_col,_row);
    show_notice("Ilha adquirida");
    return true;
};

// Rede elétrica: componentes conectados por alcance; cache invalida apenas ao construir/destruir.
// Cada máquina solicita uma unidade por frame de trabalho. O gerador só queima
// combustível quando atende pelo menos uma máquina, e pode atender quatro simultâneas.
power_frame = 0;
power_revision = 0;
power_dirty = true;
power_nodes = [];
power_group_count = 0;
// Uma unidade de energia sustenta um consumidor por um frame.
solar_output = 0;
solar_capacity = function() { return solar_output; };
power_link_range = 128;
power_supply_range = 96;
show_power_network = false;
rebuild_power_network = function() {
    if (!power_dirty) return;
    power_dirty = false;
    power_revision += 1;
    power_nodes = [];
    // Ordem de atendimento: sol, energia armazenada, combustível.
    with (obj_painel_solar) {
        if (hp > 0) { power_component = -1; array_push(other.power_nodes,id); }
    }
    with (obj_acumulador) {
        if (hp > 0) { power_component = -1; array_push(other.power_nodes,id); }
    }
    with (obj_gerador) {
        if (hp > 0) {
            power_component = -1;
            array_push(other.power_nodes,id);
        }
    }
    with (obj_poste) {
        if (hp > 0) {
            power_component = -1;
            array_push(other.power_nodes,id);
        }
    }
    var group = 0;
    for (var i = 0; i < array_length(power_nodes); i++) {
        var node = power_nodes[i];
        if (node.power_component >= 0) continue;
        node.power_component = group;
        var queue = [node];
        for (var j = 0; j < array_length(queue); j++) {
            var current = queue[j];
            for (var k = 0; k < array_length(power_nodes); k++) {
                var candidate = power_nodes[k];
                if (candidate.power_component >= 0) continue;
                if (point_distance(current.x,current.y,candidate.x,candidate.y) <= power_link_range) {
                    candidate.power_component = group;
                    array_push(queue,candidate);
                }
            }
        }
        group += 1;
    }
    power_group_count = group;
};
request_power = function(_machine) {
    rebuild_power_network();
    if (_machine.power_revision_seen != power_revision) {
        _machine.power_revision_seen = power_revision;
        _machine.power_candidates = [];
        var groups = [];
        for (var i = 0; i < array_length(power_nodes); i++) {
            var node = power_nodes[i];
            if (!instance_exists(node)) continue;
            if (point_distance(_machine.x,_machine.y,node.x,node.y) <= power_supply_range) {
                if (!array_contains(groups,node.power_component)) array_push(groups,node.power_component);
            }
        }
        for (var i = 0; i < array_length(power_nodes); i++) {
            var node = power_nodes[i];
            if (instance_exists(node) && node.item_type != "poste" && array_contains(groups,node.power_component)) {
                array_push(_machine.power_candidates,node);
            }
        }
    }
    for (var i = 0; i < array_length(_machine.power_candidates); i++) {
        var generator = _machine.power_candidates[i];
        if (instance_exists(generator) && generator.hp > 0 && generator.provide_power(power_frame)) return true;
    }
    return false;
};

// No End Step, os consumidores já utilizaram a energia disponível.
charge_batteries = function() {
    if (solar_output <= 0 || instance_number(obj_acumulador) == 0 || instance_number(obj_painel_solar) == 0) return;
    rebuild_power_network();
    var spare = array_create(power_group_count,0);
    var capacity = solar_capacity();
    if (capacity <= 0) return;
    for (var i=0; i<array_length(power_nodes); i++) {
        var node = power_nodes[i];
        if (!instance_exists(node) || node.hp <= 0 || node.item_type != "painel_solar") continue;
        var used = node.generator_epoch == power_frame ? node.generator_load : 0;
        spare[node.power_component] += max(0,capacity-used);
    }
    for (var i=0; i<array_length(power_nodes); i++) {
        var node = power_nodes[i];
        if (!instance_exists(node) || node.hp <= 0 || node.item_type != "acumulador") continue;
        // Não carrega e descarrega no mesmo frame.
        if (node.generator_epoch == power_frame && node.generator_load > 0) continue;
        var available = spare[node.power_component];
        var amount = max(0,min(2,available,node.battery_capacity-node.battery_energy));
        node.battery_energy += amount;
        spare[node.power_component] -= amount;
    }
};

// Aviso temporário na tela
notice_text = "";
notice_timer = 0;

/// Pausa o jogo: salva, congela tudo (este controlador continua ativo) e abre o menu de pausa
pause_game = function() {
    save_game();
    state = "paused";
    instance_deactivate_all(true);
    instance_create_depth(0, 0, -100, obj_menu, { in_game: true });
};

/// Despausa o jogo (o menu de pausa se fecha sozinho)
resume_game = function() {
    instance_activate_all();
    state = "playing";
};

/// Volta ao menu inicial (usado na tela de fim de jogo; o save foi apagado ao morrer)
go_to_menu = function() {
    instance_activate_all();
    room_goto(rm_menu);
};

/// Arredonda um imposto: de 0 a 5 (exclusive) vai para 5; de 5 a 10 (exclusive) vai para a dezena de cima
round_tax = function(_raw_tax) {
    // Arredonda pelo último dígito: de 0 a 5 (exclusive) vai para 5; de 5 a 10 (exclusive) vai para a dezena de cima
    return ceil(_raw_tax / 5) * 5;
};

/// Imposto cobrado no fim do dia informado
get_tax = function(_day) {
    if (economy_mode == "free") return 0;
    if (economy_mode == "industry") return max(5,round_tax((10+5*max(0,_day-1)*power(_day,0.65))*(1-min(0.4,0.05*upgrade_level("tax")))));
    var tax = tax_base;

    // Calcula dia a dia a partir do primeiro
    for (var d = 2; d <= _day; d++) {
        if (tax < tax_percent_limit) {
            // +50% por dia, sem passar do limite
            tax = min(round_tax(tax * tax_growth), tax_percent_limit);
        } else if (tax < tax_step_a_limit) {
            // +500 por dia, sem passar de 2000
            tax = min(tax + tax_step_a, tax_step_a_limit);
        } else {
            // +1000 por dia, constante
            tax += tax_step_b*(_day-d+1);
            break;
        }
    }
    return max(5,round_tax(tax*(1-min(0.4,0.05*upgrade_level("tax")))));
};

/// Mostra um aviso por 3 segundos
show_notice = function(_text) {
    notice_text = _text;
    notice_timer = 3 * game_get_speed(gamespeed_fps);
};

// Preço de construção = metade do valor dos materiais, arredondada para cima.
get_item_price = function(_type) {
    var price = item_prices[$ _type];
    if (price != undefined) return price;
    if (!instance_exists(obj_draw_GUI)) return undefined;
    var recipes = obj_draw_GUI.recipes;
    for (var i = 0; i < array_length(recipes); i++) {
        var recipe = recipes[i];
        if (recipe.result != _type) continue;
        var total = 0;
        for (var j = 0; j < array_length(recipe.cost); j++) {
            var cost = recipe.cost[j];
            var value = item_prices[$ cost.type];
            if (value == undefined) return undefined;
            total += value * cost.qty;
        }
        return ceil(total / (2 * recipe.result_qty));
    }
    return undefined;
};

/// Vende uma quantidade de um tipo de item (arrastado para o espaço da caixa de venda). Retorna o total ganho.
sell_item = function(_type, _qty, _silent = false) {
    if (_qty <= 0) return 0;
    var price = get_item_price(_type);

    // Item sem preço não é vendido
    if (price == undefined) {
        show_notice("Esse item não pode ser vendido");
        return 0;
    }

    var total = price * _qty;
    money += total;
    sales_total += total;
    sales_units += _qty;
    if (_silent) automated_units += _qty;
    if (!_silent) show_notice("Vendido: +" + string(total) + " moedas");
    return total;
};

/// Cobra o imposto do dia: paga e começa o próximo dia, ou termina o jogo
end_day = function() {
    var tax = get_tax(day);

    if (money >= tax) {
        money -= tax;
        show_notice("Dia " + string(day) + " completo - imposto pago: " + string(tax));
        day += 1;
        check_progress();
        day_timer = day_length;
        rerolled_today = false;
        roll_upgrades();
        save_game();  // Salva automaticamente no começo de cada dia
    } else {
        check_progress();
        state = "game_over";
        save_delete();  // Quem morre não pode continuar aquele jogo
        failed_tax = tax;
        days_survived = day - 1;
        instance_deactivate_all(true);  // Congela o jogo (este controlador continua ativo)
        instance_create_depth(0, 0, -100, obj_menu, { in_game: true, game_over: true });  // Tela de fim de jogo
    }
};
