// Controlador do jogo: dia, dinheiro, imposto e fim de jogo.

// Índice único do mundo; nenhuma estrutura depende de qual jogador abriu o inventário.
world_index = {port_index:{},belt_index:{},build_index:{}};

// --- Valores ajustáveis (placeholders de balanceamento) ---
day_length_seconds = 120;  // Duração de cada dia, em segundos
// Parâmetros econômicos centralizados em scr_economy_rules.
starting_money = 0;
profile_init();
starting_scenario = variable_global_exists("start_scenario") ? global.start_scenario : "standard";
economy_mode = variable_global_exists("start_economy") ? global.start_economy : "classic";
// Modificadores de mundo escolhidos na criação (validados contra o catálogo).
world_mods = [];
if (variable_global_exists("start_mods") && is_array(global.start_mods)) {
    var _wm_catalog=world_mod_catalog();
    for (var _wm=0;_wm<array_length(_wm_catalog);_wm++) if (array_contains(global.start_mods,_wm_catalog[_wm].key)) array_push(world_mods,_wm_catalog[_wm].key);
}

// Preço de venda de cada tipo de item
item_prices = {};
item_prices[$ "cow"] = 12;
item_prices[$ "chicken"] = 8;
item_prices[$ "pig"] = 12;
item_prices[$ "banana"] = 3;
item_prices[$ "carrot"] = 3;
item_prices[$ "wheat"] = 3;
item_prices[$ "cotton"] = 3;
item_prices[$ "meat"] = 8;
item_prices[$ "leather"] = 8;
item_prices[$ "feather"] = 4;
item_prices[$ "egg"] = 5;
item_prices[$ "milk"] = 6;
item_prices[$ "animal_feed"] = 4;
item_prices[$ "meal"] = 24;
item_prices[$ "bread"] = 10;
item_prices[$ "cheese"] = 20;
item_prices[$ "fabric"] = 14;
item_prices[$ "clothing"] = 50;
item_prices[$ "rope"] = 11;
item_prices[$ "monkey_tool"] = 12;
item_prices[$ "log"] = 1;
item_prices[$ "reinforced_gear"] = 36;
item_prices[$ "busbar"] = 22;
item_prices[$ "esteira"] = 2;
item_prices[$ "esteira_direita"] = 2;
item_prices[$ "esteira_esquerda"] = 2;
item_prices[$ "bridge"] = 3;
item_prices[$ "repair_kit"] = 3;
item_prices[$ "esteira_rapida"] = 12;
item_prices[$ "esteira_expressa"] = 105;
item_prices[$ "fundicao"] = 8;
item_prices[$ "prensa"] = 30;
item_prices[$ "fabrica"] = 45;
item_prices[$ "montadora"] = 65;
item_prices[$ "montadora_avancada"] = 170;
item_prices[$ "laboratorio"] = 90;
item_prices[$ "integrador"] = 160;
item_prices[$ "caldeiraria"] = 70;
item_prices[$ "stone"] = 2;
item_prices[$ "plank"] = 2;
item_prices[$ "component"] = 32;
item_prices[$ "copper_wire"] = 6;
item_prices[$ "iron_plate"] = 6;
item_prices[$ "copper_plate"] = 6;
item_prices[$ "iron_wire"] = 6;
item_prices[$ "block_iron"] = 2;
item_prices[$ "ore_iron"] = 3;
item_prices[$ "bar_iron"] = 10;
item_prices[$ "block_copper"] = 2;
item_prices[$ "ore_copper"] = 3;
item_prices[$ "bar_copper"] = 10;
item_prices[$ "block_coal"] = 2;
item_prices[$ "ore_coal"] = 3;
item_prices[$ "charcoal"] = 7;
item_prices[$ "motor"] = 61;
item_prices[$ "circuit"] = 64;
item_prices[$ "processor"] = 192;
item_prices[$ "server"] = 600;
item_prices[$ "supercomputer"] = 4800;
item_prices[$ "ceramic"] = 5;
item_prices[$ "glass"] = 7;
item_prices[$ "gear"] = 7;
item_prices[$ "bearing"] = 24;
item_prices[$ "optical_fiber"] = 9;
item_prices[$ "sensor"] = 100;
item_prices[$ "memory"] = 260;
item_prices[$ "data_core"] = 7100;
item_prices[$ "reinforced_plank"] = 7;
item_prices[$ "briquette"] = 7;
item_prices[$ "steel"] = 15;
item_prices[$ "alloy"] = 14;
item_prices[$ "resin"] = 5;
item_prices[$ "insulation"] = 8;
item_prices[$ "frame"] = 45;
item_prices[$ "pipe"] = 18;
item_prices[$ "coil"] = 15;
item_prices[$ "battery_cell"] = 15;
item_prices[$ "actuator"] = 110;
item_prices[$ "controller"] = 110;
item_prices[$ "plastic"] = 9;
item_prices[$ "rubber"] = 11;
item_prices[$ "electrolyte"] = 12;
item_prices[$ "insulated_wire"] = 14;
item_prices[$ "advanced_circuit"] = 114;
item_prices[$ "electric_motor"] = 130;
item_prices[$ "upgrade_wrench"] = 18;
item_prices[$ "capacity_module"] = 123;
item_prices[$ "capacity_module_2"] = 400;
item_prices[$ "capacity_module_3"] = 1000;
item_prices[$ "capacity_module_4"] = 2640;
item_prices[$ "speed_module_2"] = 400;
item_prices[$ "speed_module_3"] = 1000;
item_prices[$ "speed_module_4"] = 2640;
item_prices[$ "efficiency_module_2"] = 400;
item_prices[$ "efficiency_module_3"] = 1000;
item_prices[$ "efficiency_module_4"] = 2640;
item_prices[$ "speed_module"] = 180;
item_prices[$ "efficiency_module"] = 180;
item_prices[$ "light_structure"] = 69;
item_prices[$ "heat_sink"] = 28;
item_prices[$ "processing_unit"] = 485;
item_prices[$ "logic_board"] = 192;

// --- Estado ---
state = "playing";  // "playing", "paused" ou "game_over"
legacy_technology = false;
technology_legacy_day = 0;
tech_unlocked = {};
upgrade_click_block = false;
world_ready = false;  // Só obj_island libera o mundo após geração/carregamento completo.
day = 1;
day_length = day_length_seconds * game_get_speed(gamespeed_fps);  // Em frames
day_timer = day_length;
money = starting_money;
floaters = [];  // Números flutuantes no mundo
hud_money_prev = undefined;  // Controle do "+N" do HUD
hud_gain = 0;
hud_gain_timer = 0;
days_survived = 0;  // Dias completos (preenchido no fim de jogo)
failed_tax = 0;     // Imposto que não pôde ser pago (preenchido no fim de jogo)

// Evolução da partida: bônus permanentes durante a partida, sem substituir máquinas.
upgrade_levels = {};
pending_upgrades = [];
rerolled_today = false;
upgrade_pool = [
    {key:"production",name:"Engenharia",description:"Produção +10%",rarity:"Comum",weight:6},
    {key:"fuel",name:"Eficiência térmica",description:"Combustível dura +15%",rarity:"Comum",weight:6},
    {key:"harvest",name:"Ferramentas reforçadas",description:"Dano de coleta +10%",rarity:"Comum",weight:6},
    {key:"belts",name:"Logística",description:"Esteiras +15%",rarity:"Comum",weight:6},
    {key:"nature",name:"Silvicultura",description:"Replantio +10%",rarity:"Comum",weight:6},
    {key:"capacity",name:"Abundância",description:"+2 recursos por ilha",rarity:"Rara",weight:3},
    {key:"extraction",name:"Perfuração",description:"Extração +20%",rarity:"Rara",weight:3},
    {key:"craft",name:"Oficina organizada",description:"Fabricação +20%",rarity:"Rara",weight:3},
    {key:"movement",name:"Mobilidade",description:"Movimento +10%",rarity:"Rara",weight:3},
    {key:"tax",name:"Incentivo fiscal",description:"Imposto −5%",rarity:"Épica",weight:1}
];
// A tabela de melhorias numéricas mantém seus índices originais para os saves.
tech_catalog = scr_tech_catalog();
tech_by_key = {};
tech_for_item = {};
tech_item_labels = {};
for (var _ti=0;_ti<array_length(tech_catalog);_ti++) {
    var _tech=tech_catalog[_ti];
    tech_by_key[$ _tech.key]=_tech;
    for (var _it=0;_it<array_length(_tech.items);_it++) tech_for_item[$ _tech.items[_it]]=_tech.key;
    array_push(upgrade_pool,{key:"tech_"+_tech.key,name:_tech.name,description:(_tech[$ "summary"]==undefined ? "Novas receitas" : _tech.summary),rarity:"Tecnologia",weight:1,technology:_tech.key});
}
// Acrescenta as especializações depois das tecnologias: índices antigos permanecem válidos.
var _specialties=[
{key:"spec_speed_wood",name:"Silvicultura intensiva",description:"Madeira: +25% velocidade",family:"wood",requires:"",cap:3,rarity:"Especialização",weight:3},
{key:"spec_eff_wood",name:"Aproveitamento da madeira",description:"Madeira: +25% eficiência",family:"wood",requires:"",cap:3,rarity:"Especialização",weight:3},
{key:"spec_market_wood",name:"Mercado madeireiro",description:"Madeira: +20% receita de venda",family:"wood",requires:"",cap:3,rarity:"Especialização",weight:3},
{key:"spec_speed_mineral",name:"Oficina mineral",description:"Mineração: +25% velocidade",family:"mineral",requires:"mining",cap:3,rarity:"Especialização",weight:3},
{key:"spec_eff_mineral",name:"Fornos isolados",description:"Mineração: +25% eficiência",family:"mineral",requires:"mining",cap:3,rarity:"Especialização",weight:3},
{key:"spec_market_mineral",name:"Mercado mineral",description:"Mineração: +20% receita de venda",family:"mineral",requires:"mining",cap:3,rarity:"Especialização",weight:3},
{key:"spec_speed_farm",name:"Cultivo intensivo",description:"Agricultura: +25% velocidade",family:"farm",requires:"farming",cap:3,rarity:"Especialização",weight:3},
{key:"spec_eff_farm",name:"Cozinha econômica",description:"Cozinha/tecelagem: +25% eficiência",family:"farm",requires:"food_processing",cap:3,rarity:"Especialização",weight:3},
{key:"spec_market_farm",name:"Mercado agrícola",description:"Agricultura: +20% receita de venda",family:"farm",requires:"plants",cap:3,rarity:"Especialização",weight:3},
{key:"spec_speed_fauna",name:"Equipe experiente",description:"Fauna: +25% velocidade",family:"fauna",requires:"animals",cap:3,rarity:"Especialização",weight:3},
{key:"spec_eff_fauna",name:"Nutrição eficiente",description:"Alimento dura +25%",family:"fauna",requires:"animals",cap:3,rarity:"Especialização",weight:3},
{key:"spec_market_fauna",name:"Mercado agropecuário",description:"Fauna: +20% receita de venda",family:"fauna",requires:"animals",cap:3,rarity:"Especialização",weight:3},
{key:"spec_speed_industry",name:"Produção especializada",description:"Indústria: +25% velocidade",family:"industry",requires:"automation1",cap:3,rarity:"Especialização",weight:3},
{key:"spec_eff_industry",name:"Processos eficientes",description:"Indústria: +25% eficiência",family:"industry",requires:"automation1",cap:3,rarity:"Especialização",weight:3},
{key:"spec_market_industry",name:"Exportação industrial",description:"Indústria: +20% receita de venda",family:"industry",requires:"automation1",cap:3,rarity:"Especialização",weight:3},
{key:"spec_speed_logistics",name:"Fluxo contínuo",description:"Esteiras: +25% velocidade",family:"logistics",requires:"",cap:3,rarity:"Especialização",weight:3},
{key:"spec_storage",name:"Armazéns ampliados",description:"Depósitos: +25% capacidade",family:"logistics",requires:"",cap:3,rarity:"Especialização",weight:3},
{key:"spec_export",name:"Rede comercial",description:"Vendas automáticas: +10% receita",family:"logistics",requires:"",cap:3,rarity:"Especialização",weight:3},
{key:"spec_renewal",name:"Regeneração da ilha",description:"Recursos naturais: +20% geração",family:"wood",requires:"",cap:3,rarity:"Especialização",weight:3},
{key:"spec_maintenance",name:"Manutenção de precisão",description:"Estação de manutenção: +30% velocidade",family:"industry",requires:"precision",cap:3,rarity:"Especialização",weight:3}
];
for (var _si=0;_si<array_length(_specialties);_si++) array_push(upgrade_pool,_specialties[_si]);
var _new_specialties=[
    {key:"recycling",name:"Reciclagem",description:"Recupere materiais em serraria, carvoaria e fundição",family:"wood",requires:"",cap:1,rarity:"Especialização",weight:4},
    {key:"ore_sort",name:"Triagem mineral",description:"Receitas minerais em lote",family:"mineral",requires:"mining",cap:1,rarity:"Especialização",weight:4},
    {key:"bio_industry",name:"Bioindústria",description:"Receitas com fibras e resinas",family:"industry",requires:"automation1",cap:1,rarity:"Especialização",weight:4},
    {key:"food_variety",name:"Culinária regional",description:"Novas receitas de alimento",family:"farm",requires:"food_processing",cap:1,rarity:"Especialização",weight:4},
    {key:"crop_rotation",name:"Rotação de culturas",description:"Alterne colheitas: +1 produto",family:"farm",requires:"farming",cap:1,rarity:"Especialização",weight:4},
    {key:"worker_roles",name:"Treinamento de funções",description:"Macacos coletam ou transportam",family:"fauna",requires:"monkey_logistics",cap:1,rarity:"Especialização",weight:4},
    {key:"worker_repair",name:"Ajudantes de manutenção",description:"Macacos usam kits de reparo",family:"fauna",requires:"monkey_tools",cap:1,rarity:"Especialização",weight:4},
    {key:"demand_routes",name:"Logística por demanda",description:"Divisores priorizam entradas carentes",family:"logistics",requires:"logistics2",cap:1,rarity:"Especialização",weight:4},
    {key:"bulk_transfer",name:"Transferência em lote",description:"Máquinas e depósitos entregam até 3 itens",family:"logistics",requires:"logistics2",cap:2,rarity:"Especialização",weight:4}
];
for (var _si=0;_si<array_length(_new_specialties);_si++) array_push(upgrade_pool,_new_specialties[_si]);
// Evoluções (sinergias): quando duas melhorias chegam aos níveis pedidos, surge uma carta que as turbina.
// Entram no fim da lista para os índices dos saves antigos continuarem válidos; os níveis concedidos são gravados como níveis normais.
var _evolutions=[
    {key:"evo_assembly",name:"Linha de montagem",description:"Engenharia +5 níveis e Oficina +2 níveis",rarity:"Evolução",weight:5,cap:1,evolution:true,needs:[{key:"production",level:3},{key:"craft",level:2}],grants:[{key:"production",level:5},{key:"craft",level:2}]},
    {key:"evo_network",name:"Rede logística total",description:"Logística +4 níveis e Abundância +1 nível",rarity:"Evolução",weight:5,cap:1,evolution:true,needs:[{key:"belts",level:3},{key:"capacity",level:2}],grants:[{key:"belts",level:4},{key:"capacity",level:1}]},
    {key:"evo_veteran",name:"Mão de obra veterana",description:"Ferramentas +4 níveis e Mobilidade +3 níveis",rarity:"Evolução",weight:5,cap:1,evolution:true,needs:[{key:"harvest",level:3},{key:"movement",level:3}],grants:[{key:"harvest",level:4},{key:"movement",level:3}]},
    {key:"evo_forestry",name:"Manejo sustentável",description:"Silvicultura +5 níveis e Eficiência térmica +3 níveis",rarity:"Evolução",weight:5,cap:1,evolution:true,needs:[{key:"nature",level:3},{key:"fuel",level:2}],grants:[{key:"nature",level:5},{key:"fuel",level:3}]},
    {key:"evo_fiscal",name:"Reforma tributária",description:"Incentivo fiscal +3 níveis e Perfuração +3 níveis",rarity:"Evolução",weight:5,cap:1,evolution:true,needs:[{key:"tax",level:2},{key:"extraction",level:2}],grants:[{key:"tax",level:3},{key:"extraction",level:3}]}
];
for (var _ei=0;_ei<array_length(_evolutions);_ei++) array_push(upgrade_pool,_evolutions[_ei]);
// Cartas de caminho (novas): entram depois das evoluções antigas para os índices dos saves continuarem válidos.
var _paths=[
    {key:"lumberjack",name:"Lenhadores treinados",description:"Árvores soltam +1 tronco por nível",family:"wood",requires:"",cap:3,rarity:"Especialização",weight:3},
    {key:"rich_vein",name:"Veios ricos",description:"Jazidas novas guardam +25% de blocos",family:"mineral",requires:"",cap:3,rarity:"Especialização",weight:3},
    {key:"orchard",name:"Pomares",description:"+1 vaga de comida por bioma",family:"farm",requires:"",cap:3,rarity:"Especialização",weight:3},
    {key:"ranch",name:"Pastos cercados",description:"+1 vaga de animal por bioma",family:"fauna",requires:"",cap:3,rarity:"Especialização",weight:3},
    {key:"spec_fertility",name:"Solo fértil",description:"Comida natural: +20% geração",family:"farm",requires:"",cap:3,rarity:"Especialização",weight:3},
    {key:"spec_husbandry",name:"Manejo de rebanho",description:"Animais selvagens: +20% geração",family:"fauna",requires:"",cap:3,rarity:"Especialização",weight:3},
    {key:"greenhouse",name:"Estufas",description:"Plantações: +25% velocidade",family:"farm",requires:"farming",cap:3,rarity:"Especialização",weight:3},
    {key:"pen_care",name:"Veterinária",description:"Currais: +25% velocidade",family:"fauna",requires:"animals",cap:3,rarity:"Especialização",weight:3},
    {key:"kitchen_pro",name:"Cozinha profissional",description:"Cozinhas e tecelagens: +25% velocidade",family:"farm",requires:"food_processing",cap:3,rarity:"Especialização",weight:3},
    {key:"chef",name:"Alta gastronomia",description:"Refeição, pão e queijo: +20% receita",family:"farm",requires:"food_processing",cap:3,rarity:"Especialização",weight:3},
    {key:"tailor",name:"Ateliê de moda",description:"Tecido, corda e roupa: +20% receita",family:"farm",requires:"textile",cap:3,rarity:"Especialização",weight:3},
    {key:"overclock",name:"Sobrecarga industrial",description:"Indústria: +20% velocidade, combustível dura −8%",family:"industry",requires:"automation1",cap:3,rarity:"Especialização",weight:3},
    {key:"contracts",name:"Contratos de longo prazo",description:"Todas as vendas: +5% receita",family:"logistics",requires:"",cap:4,rarity:"Especialização",weight:3},
    {key:"cartographer",name:"Cartógrafo",description:"Ilhas custam −10%",family:"logistics",requires:"",cap:4,rarity:"Especialização",weight:3}
];
for (var _si=0;_si<array_length(_paths);_si++) array_push(upgrade_pool,_paths[_si]);
var _cross=[
    {key:"evo_banquet",name:"Banquete real",description:"Alta gastronomia +1 nível e Pastos cercados +1 nível",rarity:"Evolução",weight:5,cap:1,evolution:true,needs:[{key:"chef",level:2},{key:"ranch",level:1}],grants:[{key:"chef",level:1},{key:"ranch",level:1}]},
    {key:"evo_supply",name:"Cadeia de suprimentos",description:"Veios ricos +1 nível e Rede comercial +1 nível",rarity:"Evolução",weight:5,cap:1,evolution:true,needs:[{key:"rich_vein",level:2},{key:"spec_export",level:1}],grants:[{key:"rich_vein",level:1},{key:"spec_export",level:1}]},
    {key:"evo_agro",name:"Agroindústria",description:"Estufas +1 nível e Engenharia +3 níveis",rarity:"Evolução",weight:5,cap:1,evolution:true,needs:[{key:"greenhouse",level:2},{key:"production",level:3}],grants:[{key:"greenhouse",level:1},{key:"production",level:3}]},
    {key:"evo_empire",name:"Império insular",description:"Cartógrafo +1 nível e Abundância +2 níveis",rarity:"Evolução",weight:5,cap:1,evolution:true,needs:[{key:"cartographer",level:2},{key:"capacity",level:2}],grants:[{key:"cartographer",level:1},{key:"capacity",level:2}]},
    {key:"evo_silk",name:"Rota da seda",description:"Ateliê de moda +1 nível e Contratos +1 nível",rarity:"Evolução",weight:5,cap:1,evolution:true,needs:[{key:"tailor",level:2},{key:"contracts",level:2}],grants:[{key:"tailor",level:1},{key:"contracts",level:1}]},
    {key:"evo_lumber",name:"Madeireira integrada",description:"Lenhadores +1 nível e Regeneração +1 nível",rarity:"Evolução",weight:5,cap:1,evolution:true,needs:[{key:"lumberjack",level:2},{key:"spec_renewal",level:1}],grants:[{key:"lumberjack",level:1},{key:"spec_renewal",level:1}]}
];
for (var _ei=0;_ei<array_length(_cross);_ei++) array_push(upgrade_pool,_cross[_ei]);
// Cada carta pertence a um caminho de desenvolvimento (só rótulo: nada é exclusivo).
var _path_by_key={nature:"Silvicultura",fuel:"Indústria",production:"Indústria",craft:"Indústria",harvest:"Silvicultura",belts:"Logística",capacity:"Expansão",extraction:"Mineração",movement:"Expansão",tax:"Comércio",
    spec_renewal:"Silvicultura",spec_speed_farm:"Agricultura",spec_market_farm:"Comércio",spec_eff_farm:"Gastronomia",food_variety:"Gastronomia",crop_rotation:"Agricultura",recycling:"Silvicultura",ore_sort:"Mineração",
    spec_export:"Comércio",spec_storage:"Logística",contracts:"Comércio",cartographer:"Expansão",orchard:"Agricultura",spec_fertility:"Agricultura",greenhouse:"Agricultura",
    ranch:"Pecuária",spec_husbandry:"Pecuária",pen_care:"Pecuária",kitchen_pro:"Gastronomia",chef:"Gastronomia",tailor:"Gastronomia",bio_industry:"Indústria",overclock:"Indústria"};
for (var _pi=0;_pi<array_length(upgrade_pool);_pi++) {
    var _pe=upgrade_pool[_pi];
    var _pk=_path_by_key[$ _pe.key];
    if (_pk==undefined) {
        var _pf=_pe[$ "family"];
        if (string_copy(_pe.key,1,12)=="spec_market_") _pk="Comércio";
        else if (_pf=="wood") _pk="Silvicultura";
        else if (_pf=="mineral") _pk="Mineração";
        else if (_pf=="farm") _pk="Agricultura";
        else if (_pf=="fauna") _pk="Pecuária";
        else if (_pf=="industry") _pk="Indústria";
        else if (_pf=="logistics") _pk="Logística";
        else _pk="";
    }
    _pe.path=_pk;
}
evolution_ready = function(_entry) {
    var _needs=_entry[$ "needs"];
    if (_needs==undefined) return true;
    for (var _i=0;_i<array_length(_needs);_i++) if (upgrade_level(_needs[_i].key)<_needs[_i].level) return false;
    return true;
};
tech_has = function(_key) { return tech_unlocked[$ _key]==true; };
tech_ready = function(_key) {
    if (tech_has(_key)) return false;
    var _entry=tech_by_key[$ _key];
    if (_entry==undefined) return false;
    for (var _i=0;_i<array_length(_entry.requires);_i++) if (!tech_has(_entry.requires[_i])) return false;
    return true;
};
tech_count = function() {
    var _count=0;
    for (var _i=0;_i<array_length(tech_catalog);_i++) if (tech_has(tech_catalog[_i].key)) _count++;
    return _count;
};
upgrade_level = function(_key) {
    var value = upgrade_levels[$ _key];
    return value == undefined ? 0 : value;
};
upgrade_factor = function(_key,_amount) { return 1 + _amount * upgrade_level(_key); };
specialty_strength = function(_family) {
    if (_family=="") return 0;
    var _n=upgrade_level("spec_speed_"+_family)+upgrade_level("spec_eff_"+_family)+upgrade_level("spec_market_"+_family);
    for (var _i=0;_i<array_length(tech_catalog);_i++) if (tech_has(tech_catalog[_i].key) && scr_specialty_tech(tech_catalog[_i].key)==_family) _n+=1;
    return _n;
};
tech_pick = function(_list) {
    var _weights=[];
    var _sum=0;
    for (var _i=0;_i<array_length(_list);_i++) {
        var _entry=upgrade_pool[_list[_i]];
        var _family=scr_specialty_tech(_entry.technology);
        var _weight=2+min(3,specialty_strength(_family));
        if (_entry.technology=="mining" || _entry.technology=="animals" || _entry.technology=="plants" || _entry.technology=="small_ores") _weight+=2;
        array_push(_weights,_weight);
        _sum+=_weight;
    }
    var _roll=random(_sum);
    for (var _i=0;_i<array_length(_weights);_i++) { _roll-=_weights[_i]; if (_roll<0) return _i; }
    return array_length(_list)-1;
};
// Peso de sorteio de uma melhoria: cada nível já escolhido reduz a chance, para as ofertas variarem de um dia para o outro
upgrade_weight = function(_entry) {
    return _entry.weight / (1 + 0.35 * upgrade_level(_entry.key));
};
upgrade_pick = function(_list) {
    var _weight=0;
    for (var _i=0;_i<array_length(_list);_i++) _weight+=upgrade_weight(upgrade_pool[_list[_i]]);
    var _roll=random(_weight);
    for (var _i=0;_i<array_length(_list);_i++) {
        _roll-=upgrade_weight(upgrade_pool[_list[_i]]);
        if (_roll<0) return _i;
    }
    return array_length(_list)-1;
};
roll_upgrades = function() {
    var _technologies=[];
    var _bonuses=[];
    for (var _i=0;_i<array_length(upgrade_pool);_i++) {
        var _entry=upgrade_pool[_i];
        if (!profile_upgrade_unlocked(_entry.key)) continue;
        var _key=_entry[$ "technology"];
        if (_key!=undefined) {
            if (tech_ready(_key)) array_push(_technologies,_i);
            continue;
        }
        if (_entry[$ "evolution"]==true && !evolution_ready(_entry)) continue;
        if (_entry.key=="tax" && (upgrade_level("tax")>=8)) continue;
        if (_entry.key=="movement" && upgrade_level("movement")>=10) continue;
        if (_entry[$ "cap"]!=undefined && upgrade_level(_entry.key)>=_entry.cap) continue;
        if (_entry[$ "requires"]!=undefined && _entry.requires!="" && !tech_has(_entry.requires)) continue;
        if (_entry.key=="worker_repair" && upgrade_level("worker_roles")==0) continue;
        if (_entry.key=="bio_industry" && !tech_has("textile") && !tech_has("chemistry")) continue;
        array_push(_bonuses,_i);
    }
    pending_upgrades=[];
    // Uma tecnologia de fronteira, outra de uma especialidade diferente, e uma melhoria.
    var _first_family="";
    if (array_length(_technologies)>0) {
        var _pick=tech_pick(_technologies);
        // Garante acesso industrial básico sem impor a mesma ordem nas outras escolhas.
        if (!tech_has("mining") && (day==2 || day mod 3==0)) {
            for (var _i=0;_i<array_length(_technologies);_i++) if (upgrade_pool[_technologies[_i]].technology=="mining") { _pick=_i; break; }
        }
        var _chosen=_technologies[_pick];
        _first_family=scr_specialty_tech(upgrade_pool[_chosen].technology);
        array_push(pending_upgrades,_chosen);
        array_delete(_technologies,_pick,1);
    }
    if (array_length(_technologies)>0) {
        var _other=[];
        for (var _i=0;_i<array_length(_technologies);_i++) if (scr_specialty_tech(upgrade_pool[_technologies[_i]].technology)!=_first_family) array_push(_other,_technologies[_i]);
        if (array_length(_other)==0) _other=_technologies;
        var _chosen=_other[tech_pick(_other)];
        array_push(pending_upgrades,_chosen);
    }
    // Uma evolução disponível sempre entra na oferta
    if (array_length(pending_upgrades)<3) {
        var _evo=[];
        for (var _i=0;_i<array_length(_bonuses);_i++) if (upgrade_pool[_bonuses[_i]][$ "evolution"]==true) array_push(_evo,_i);
        if (array_length(_evo)>0) {
            var _pick=_evo[irandom(array_length(_evo)-1)];
            array_push(pending_upgrades,_bonuses[_pick]);
            array_delete(_bonuses,_pick,1);
        }
    }
    // A cada 5 dias uma melhoria rara ou épica é garantida na oferta, quando houver alguma disponível
    if (day mod 5==0 && array_length(pending_upgrades)<3) {
        var _rare=[];
        for (var _i=0;_i<array_length(_bonuses);_i++) {
            var _rarity=upgrade_pool[_bonuses[_i]].rarity;
            if (_rarity=="Rara" || _rarity=="Épica") array_push(_rare,_i);
        }
        if (array_length(_rare)>0) {
            var _pick=_rare[irandom(array_length(_rare)-1)];
            array_push(pending_upgrades,_bonuses[_pick]);
            array_delete(_bonuses,_pick,1);
        }
    }
    // Pelo menos uma especialização é oferecida quando disponível em dias alternados.
    if (day mod 2==0 && array_length(pending_upgrades)<3) {
        var _special=[];
        for (var _i=0;_i<array_length(_bonuses);_i++) if (upgrade_pool[_bonuses[_i]][$ "family"]!=undefined) array_push(_special,_i);
        if (array_length(_special)>0) {
            var _pick=_special[irandom(array_length(_special)-1)];
            array_push(pending_upgrades,_bonuses[_pick]);
            array_delete(_bonuses,_pick,1);
        }
    }
    while (array_length(pending_upgrades)<3 && array_length(_bonuses)>0) {
        var _pick=upgrade_pick(_bonuses);
        array_push(pending_upgrades,_bonuses[_pick]);
        array_delete(_bonuses,_pick,1);
    }
};
choose_upgrade = function(_index) {
    if (_index<0 || _index>=array_length(pending_upgrades)) return;
    // Cartas já sorteadas em saves antigos são honradas; novas ofertas obedecem ao perfil.
    var _choice=upgrade_pool[pending_upgrades[_index]];
    var _technology=_choice[$ "technology"];
    if (_technology!=undefined) {
        if (!tech_ready(_technology)) return;
        tech_unlocked[$ _technology]=true;
    } else {
        if (_choice[$ "cap"]!=undefined && upgrade_level(_choice.key)>=_choice.cap) return;
        if (_choice[$ "requires"]!=undefined && _choice.requires!="" && !tech_has(_choice.requires)) return;
        if (_choice.key=="worker_repair" && upgrade_level("worker_roles")==0) return;
        if (_choice.key=="bio_industry" && !tech_has("textile") && !tech_has("chemistry")) return;
        if (_choice[$ "evolution"]==true) {
            if (!evolution_ready(_choice)) return;
            feature_add("evolution");
            // A evolução soma níveis às duas melhorias de origem
            for (var _g=0;_g<array_length(_choice.grants);_g++) upgrade_levels[$ _choice.grants[_g].key]=upgrade_level(_choice.grants[_g].key)+_choice.grants[_g].level;
        }
        upgrade_levels[$ _choice.key]=upgrade_level(_choice.key)+1;
    }
    pending_upgrades=[];
    upgrade_click_block=true;
    instance_activate_all();
    state="playing";
    show_notice((_technology!=undefined ? "Tecnologia liberada: " : (_choice[$ "evolution"]==true ? "Evolução: " : "Melhoria: "))+_choice.name);
    scr_fx_sound("upgrade",1);
    save_after_activation=true;
};
open_upgrades = function() {
    if (instance_exists(obj_draw_GUI)) {
        tech_item_labels=obj_draw_GUI.item_names;
        obj_draw_GUI.close_inventory();
        obj_draw_GUI.stop_placing();
        obj_draw_GUI.land_mode = false;
    }
    state = "upgrades";
    // No cooperativo o mundo não é congelado, para o relay e o convidado continuarem sincronizados
    if (!scr_lab_world_active()) instance_deactivate_all(true);
};
reroll_price = function() { return 5 + 5 * floor(day/3); };
// Mesmas áreas usadas pelo Step e Draw; funciona em GUI de qualquer proporção.
upgrade_card_rect = function(_i) {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _cw = min(280,max(64,(_gw-56)/3));
    var _cx = _gw/2+(_i-(array_length(pending_upgrades)-1)/2)*(_cw+8);
    var _half=min(136,max(92,_gh*0.23));
    return {left:_cx-_cw/2,top:_gh/2-_half,right:_cx+_cw/2,bottom:_gh/2+_half,cx:_cx,cy:_gh/2,w:_cw,half:_half};
};
upgrade_reroll_rect = function() {
    var _gw=display_get_gui_width();
    var _gh=display_get_gui_height();
    return {left:_gw/2-136,top:_gh*0.82-16,right:_gw/2+136,bottom:_gh*0.82+16};
};

// Progresso automático: estatísticas internas e recompensas de produção.
land_purchases = 0;
sales_total = 0;
sales_units = 0;
sales_by_family={};
trade_credit=0;
expedition_won="";
expedition_catalog=[{key:"wood",name:"Exportação florestal",goal:5000},{key:"mineral",name:"Polo mineral",goal:5000},{key:"farm",name:"Polo agrícola",goal:5000},{key:"fauna",name:"Reserva produtiva",goal:5000},{key:"industry",name:"Polo industrial",goal:5000}];
expedition_progress=function() {
    var _best=0; var _name=""; var _key="";
    for (var _i=0;_i<array_length(expedition_catalog);_i++) {
        var _e=expedition_catalog[_i]; var _value=sales_by_family[$ _e.key]; if (_value==undefined) _value=0;
        var _p=min(1,_value/_e.goal);
        if (_p>_best || _key=="") { _best=_p; _key=_e.key; _name=_e.name; }
    }
    var _auto=min(1,automated_units/1000,sales_total/5000);
    var _hybrid=0; var _keys=variable_struct_get_names(sales_by_family);
    for (var _i=0;_i<array_length(_keys);_i++) _hybrid+=min(2000,sales_by_family[$ _keys[_i]]);
    _hybrid=min(1,_hybrid/6000);
    if (_auto>_best) { _best=_auto; _key="logistics"; _name="Rede autônoma"; }
    if (_hybrid>_best) { _best=_hybrid; _key="hybrid"; _name="Economia diversificada"; }
    return {key:_key,name:_name,progress:_best};
};
production_totals = {};
progress_events={};
expedition_finish_day=0;
feature_count=function(_key) { var _n=progress_events[$ _key]; return _n==undefined?0:_n; };
feature_add=function(_key) { progress_events[$ _key]=1; };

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
progression_hint = function() {
    if (production_count("plank")<10) return "Oficina: produza 10 tábuas ("+string(production_count("plank"))+"/10)";
    if (tech_has("animals") && !tech_has("monkey_logistics")) return "Fauna: treine ajudantes ou expanda outra cadeia";
    if (tech_has("plants") && !tech_has("farming")) return "Agricultura: pesquise Plantações";
    if (tech_has("farming") && production_count("wheat")<25) return "Agricultura: produza 25 trigos";
    if (!tech_has("mining") && !scr_craft_available("extrator_mineral") && !tech_has("farming") && !tech_has("animals")) return "Escolha um ramo: mineração, fauna ou agricultura";
    if (!tech_has("mining") && (tech_has("animals") || tech_has("plants"))) {
        if (tech_has("animals") && tech_has("plants") && !tech_has("husbandry")) return "Fauna: pesquise Criação de animais";
        if (tech_has("animals") && tech_has("plants") && !tech_has("food_processing")) return "Alimentação: pesquise Cozinha";
        if (automated_units<100) return "Logística: venda 100 itens automaticamente";
        return "Economia local: amplie produção e exportação";
    }
    if (production_count("bar_iron")<3) return "Metalurgia: produza 3 barras de ferro";
    if (!tech_has("mechanics") && !scr_craft_available("prensa")) return "Próxima etapa: pesquise Mecânica";
    if (!tech_has("automation1") && !scr_craft_available("fabrica")) return "Próxima etapa: pesquise Automação básica";
    if (production_count("component")<3) return "Indústria: produza 3 componentes";
    if (automated_units<30) return "Logística: venda 30 itens automaticamente ("+string(automated_units)+"/30)";
    if (!scr_craft_available("gerador")) return "Próxima etapa: pesquise Rede elétrica";
    if (!tech_has("electric_industry")) return "Escala: pesquise Indústria elétrica";
    if (!tech_has("industrial_logistics")) return "Escala: pesquise Produção de infraestrutura";
    if (production_count("server")<1) return "Computação: produza um servidor";
    if (production_count("data_core")<1) return "Projeto avançado: produza um núcleo de dados";
    if (automated_units<2500) return "Exportação: venda 2500 itens automaticamente";
    return "Projeto industrial concluído — expanda no seu ritmo";
};
get_milestones = function() {
    return [
        {key:"trade",name:"Logística",description:"Vender 30 itens automaticamente",progress:automated_units,goal:30},
        {key:"trade500",name:"Centro comercial",description:"Vender 500 itens automaticamente",progress:automated_units,goal:500},
        {key:"trade2500",name:"Exportador",description:"Vender 2500 itens automaticamente",progress:automated_units,goal:2500}
    ];
};
// Notificações transitórias de carreira. Cada conquista nova ocupa um cartão da fila.
achievement_toasts = [];
achievement_toast_age = 0;
achievement_toast_duration = max(1,round(4.5*game_get_speed(gamespeed_fps)));
queue_achievement_toast = function(_key) {
    if (array_length(achievement_toasts)>=3) return;
    var _catalog=profile_catalog();
    for (var _i=0;_i<array_length(_catalog);_i++) {
        if (_catalog[_i].key!=_key) continue;
        array_push(achievement_toasts,_catalog[_i]);
        break;
    }
};
// Uma passagem por fábrica, em vez de varrer o mapa por conquista.
achievement_snapshot=function() {
    var _out={biomes:0,connected:land_connected_count(),productive_islands:0,full_islands:0,capacity:land_spawn_limit(),alt_families:0,crop_diversity:0,pen_species:0,largest_hut:0,all_roles:0,workers:0,grid_consumers:0,module_max:0,module_triple:0,module_perfect:0,productive_families:0,working:0,evolutions:0,paths_used:0,path_max:0,cards_total:0,mods_on:0};
    var _biomes=[]; var _islands=[]; var _families=[]; var _species=[];
    for (var _i=0;_i<array_length(land_sectors);_i++) {
        var _sector=land_sectors[_i];
        if (!_sector.owned) continue;
        if (_sector.biome!="mixed" && !array_contains(_biomes,_sector.biome)) array_push(_biomes,_sector.biome);
        _out[$ "owned_"+_sector.biome]=1;
        if (_sector.spawner!=undefined && instance_exists(_sector.spawner) && _sector.spawner.is_full()) _out.full_islands+=1;
    }
    _out.biomes=array_length(_biomes);
    for (var _i=0;_i<array_length(upgrade_pool);_i++) if (upgrade_pool[_i][$ "evolution"]==true && upgrade_level(upgrade_pool[_i].key)>0) _out.evolutions+=1;
    var _alts=["recycling","ore_sort","bio_industry","food_variety"];
    for (var _i=0;_i<array_length(_alts);_i++) if (feature_count(_alts[_i])>0) _out.alt_families+=1;
    var _crops=["banana","wheat","carrot","cotton"];
    for (var _i=0;_i<array_length(_crops);_i++) if (feature_count("crop_"+_crops[_i])>0) _out.crop_diversity+=1;
    with (obj_parent_construcao) {
        if (!is_built || hp<=0 || item_type=="sell_box") continue;
        var _family=scr_specialty_build(item_type);
        if (produced_total>0) {
            if (_family!="" && _family!="logistics" && !array_contains(_families,_family)) array_push(_families,_family);
            var _sector=other.land_at(floor(x/64),floor(y/64));
            if (_sector!=undefined && _sector.owned) {
                var _idx=_sector.row*other.land_cols+_sector.col;
                if (!array_contains(_islands,_idx)) array_push(_islands,_idx);
            }
        }
        if (visual_work && !is_belt && (is_extractor || array_length(industrial_recipes)>0 || item_type=="curral" || item_type=="cabana_extracao")) _out.working+=1;
        if (!is_belt && grid_powered()) _out.grid_consumers+=1;
        if (item_type=="cabana_extracao") {
            var _n=worker_count(); _out.workers+=_n; _out.largest_hut=max(_out.largest_hut,_n);
            var _roles=[];
            for (var _j=0;_j<_n;_j++) if (!array_contains(_roles,worker_role(_j))) array_push(_roles,worker_role(_j));
            if (array_length(_roles)==3) _out.all_roles=1;
        }
        if (item_type=="curral" && produced_total>0 && input_slots[0]!=undefined && !array_contains(_species,input_slots[0].type)) array_push(_species,input_slots[0].type);
        var _levels=installed_modules;
        _out.module_max=max(_out.module_max,_levels[0],_levels[1],_levels[2]);
        if (min(_levels[0],_levels[1],_levels[2])>0) _out.module_triple=1;
        if (min(_levels[0],_levels[1],_levels[2])>=4) _out.module_perfect=1;
    }
    // Caminhos de desenvolvimento: quantos têm melhorias e quão fundo vai o maior; níveis das cartas novas
    var _path_levels={};
    for (var _i=0;_i<array_length(upgrade_pool);_i++) {
        var _entry=upgrade_pool[_i];
        if (_entry[$ "technology"]!=undefined) continue;
        var _lv=upgrade_level(_entry.key);
        _out.cards_total+=_lv;
        _out[$ "up_"+_entry.key]=_lv;
        var _path=_entry[$ "path"];
        if (_lv>0 && _path!=undefined && _path!="") _path_levels[$ _path]=(_path_levels[$ _path]==undefined?0:_path_levels[$ _path])+_lv;
    }
    var _path_names=variable_struct_get_names(_path_levels);
    for (var _i=0;_i<array_length(_path_names);_i++) {
        _out.paths_used+=1;
        _out.path_max=max(_out.path_max,_path_levels[$ _path_names[_i]]);
    }
    _out.mods_on=array_length(world_mods);
    _out.pen_species=array_length(_species);
    _out.productive_islands=array_length(_islands);
    _out.productive_families=array_length(_families);
    return _out;
};
achievement_challenge=function(_key) {
    switch (_key) {
        case "no_tax": return upgrade_level("tax")==0?day-1:0;
        case "compact": return land_purchases==0?day-1:0;
        case "auto_only": return sales_units==automated_units && automated_units>=100?day-1:0;
        case "rural_win": return array_contains(["farm","fauna"],expedition_won) && !tech_has("mining")?1:0;
        case "early_win": return expedition_finish_day>=11 && expedition_finish_day<=15?1:0;
        case "hard_win": return expedition_won!="" && economy_mode=="industry"?1:0;
        case "all_research": return tech_count()==array_length(tech_catalog)?1:0;
        case "no_tech": return tech_count()==0?day-1:0;
        case "techs_15": return tech_count()>=15?1:0;
        case "one_basket":
            var _fam=["wood","mineral","farm","fauna","industry"]; var _top=0; var _rest=0;
            for (var _j=0;_j<array_length(_fam);_j++) { var _s=sales_by_family[$ _fam[_j]]; _s=(_s==undefined?0:_s); if (_s>_top) { _rest+=_top; _top=_s; } else _rest+=_s; }
            return (_top>=2000 && _rest<=_top*0.05)?1:0;
        case "tax_reserve": return money>=get_tax(day)+get_tax(day+1)+get_tax(day+2)?1:0;
        case "mod_any": return array_length(world_mods)>0?day-1:0;
        case "mod_three": return array_length(world_mods)>=3?day-1:0;
        case "mod_win": return expedition_won!="" && array_length(world_mods)>0?1:0;
        case "mod_rush": return world_mod_on("rush")?day-1:0;
        case "mod_lean": return world_mod_on("lean")?day-1:0;
        case "mod_wild": return world_mod_on("wild")?day-1:0;
        case "mod_deep": return world_mod_on("deep")?day-1:0;
        case "mod_frontier": return world_mod_on("frontier")?day-1:0;
        case "mod_agrarian": return world_mod_on("agrarian")?day-1:0;
        case "all_sectors": var _n=0; var _keys=["wood","mineral","farm","fauna","industry"]; for (var _j=0;_j<array_length(_keys);_j++) { var _v=sales_by_family[$ _keys[_j]]; if (_v!=undefined && _v>=100) _n+=1; } return _n;
    }
    return 0;
};
check_progress = function() {
    var dirty = profile_record_stats(day,money);
    var _exp=expedition_progress();
    if (expedition_won=="" && day>=11 && _exp.progress>=1) {
        expedition_won=_exp.key;
        expedition_finish_day=day;
        show_notice("Expedição concluída: "+_exp.name+" — continue expandindo");
        scr_fx_sound("upgrade",1);
        if (profile_unlock("expedition_"+_exp.key)) { dirty=true; queue_achievement_toast("expedition_"+_exp.key); }
    }
    if (economy_mode == "classic" && day > global.automation_profile.best_day) {
        global.automation_profile.best_day = day;
        dirty = true;
    }
    var achievements = [
        ["five_days",day >= 6],
        ["land",land_purchases >= 3],
        ["automation",automated_units >= 100]
    ];
    for (var i = 0; i < array_length(achievements); i++) {
        if (achievements[i][1] && profile_unlock(achievements[i][0])) {
            dirty=true;
            queue_achievement_toast(achievements[i][0]);
        }
    }
    var _catalog=profile_catalog();
    var _snapshot=achievement_snapshot();
    var _new_toasts=0;
    for (var _i=0;_i<array_length(_catalog);_i++) {
        var _goal=_catalog[_i];
        if (_goal[$ "metric"]==undefined || profile_has(_goal.key)) continue;
        var _value=0;
        switch (_goal.metric) {
            case "event": _value=feature_count(_goal.target); break;
            case "state": var _sv=_snapshot[$ _goal.target]; _value=_sv==undefined?0:_sv; break;
            case "challenge": _value=achievement_challenge(_goal.target); break;
            case "tech": _value=tech_has(_goal.target)?1:0; break;
            case "market": var _v=sales_by_family[$ _goal.target]; _value=_v==undefined?0:_v; break;
            case "survival": _value=economy_mode==_goal.target?day-1:0; break;
            case "auto": _value=automated_units; break;
            case "land": _value=land_purchases; break;
            case "build":
                var _obj=asset_get_index(_goal.target);
                if (_obj!=-1) with (_obj) { if (is_built && hp>0) _value+=1; }
                break;
            case "specialty": _value=upgrade_level("spec_speed_"+_goal.target)+upgrade_level("spec_eff_"+_goal.target)+upgrade_level("spec_market_"+_goal.target); break;
            case "diversity":
                var _keys=variable_struct_get_names(sales_by_family);
                for (var _j=0;_j<array_length(_keys);_j++) if (sales_by_family[$ _keys[_j]]>=1000) _value+=1;
                break;
            case "rural":
                var _ag=sales_by_family[$ "farm"]; var _fa=sales_by_family[$ "fauna"];
                if (!tech_has("mining") && (_ag==undefined?0:_ag)+(_fa==undefined?0:_fa)>=500) _value=day-1;
                break;
            case "auto_share": if (sales_units>0 && automated_units/sales_units>=0.9) _value=sales_units; break;
        }
        if (_value>=_goal.goal && profile_unlock(_goal.key)) {
            dirty=true;
            // Evita uma fila de dezenas de notificações; o catálogo registra todas.
            if (_new_toasts<2 && array_length(achievement_toasts)<3) { queue_achievement_toast(_goal.key); _new_toasts+=1; }
        }
    }
    if (dirty) profile_save();
    var goals = get_milestones();
    var _completed = 0;
    var _last_name = "";
    for (var i = 0; i < array_length(goals); i++) {
        var goal = goals[i];
        if (milestones[$ goal.key] == true || goal.progress < goal.goal) continue;
        milestones[$ goal.key] = true;
        _completed += 1;
        _last_name = goal.name;
    }
    if (_completed>0) show_notice(_completed==1 ? "Marco alcançado: "+_last_name : string(_completed)+" marcos alcançados");
};
// Arquipélago procedural v2: planejamento independente do RNG de drops e máquinas.
land_sectors = [];
land_cols = 0;
land_rows = 0;
land_width = floor(room_width/64);
land_height = floor(room_height/64);
land_origin_x = 0;
land_origin_y = 0;
land_start_area = 0;
land_total_area = 0;
land_topology_revision = 0;
land_start_col = 0;
land_start_row = 0;

// Park-Miller: produto máximo abaixo de 2^53, sem alteração da seed global.
land_random = function(_rng) {
    _rng.value = (_rng.value * 16807) mod 2147483647;
    return _rng.value / 2147483647;
};

// Divisões irregulares, sem perder tiles nas bordas da sala.
// Mantém setores suficientemente largos para uma ilha cercada de água.
land_axis = function(_total,_rng) {
    var count = max(1,floor(_total/10));
    if (count > 1 && count mod 2 == 0) count -= 1;
    var cuts = [0];
    for (var k=1;k<count;k++) {
        var jitter = floor(land_random(_rng)*5)-2;
        var low = cuts[k-1]+8;
        var high = _total-(count-k)*8;
        array_push(cuts,clamp(round(k*_total/count)+jitter,low,high));
    }
    array_push(cuts,_total);
    return cuts;
};

land_get = function(_col,_row) {
    if (_col<0 || _row<0 || _col>=land_cols || _row>=land_rows) return undefined;
    return land_sectors[_row*land_cols+_col];
};

land_at = function(_tx,_ty) {
    if (_tx<0 || _ty<0 || _tx>=land_width || _ty>=land_height) return undefined;
    for (var n=0;n<array_length(land_sectors);n++) {
        var sector = land_sectors[n];
        if (_tx>=sector.left && _tx<sector.right && _ty>=sector.top && _ty<sector.bottom) return sector;
    }
    return undefined;
};

// Crescimento por fronteira conectada. O campo elíptico, a orientação e
// o ruído espacial formam costas irregulares sem gerar terra isolada.
land_shape = function(_sector,_rng,_starter) {
    var _shape_iw = _sector.right-_sector.left-2;
    var _shape_ih = _sector.bottom-_sector.top-2;
    var _shape_cx = floor(_shape_iw/2);
    var _shape_cy = floor(_shape_ih/2);
    var _shape_mask = array_create(_shape_iw*_shape_ih,false);
    var _shape_scores = array_create(_shape_iw*_shape_ih,0);
    var _shape_phase = land_random(_rng)*2*pi;
    var _shape_skew = (land_random(_rng)-0.5)*0.75;
    var _shape_freq = 2+floor(land_random(_rng)*3);
    var _shape_fraction = 0.43+land_random(_rng)*0.39;
    if (_starter) _shape_fraction = max(_shape_fraction,0.72);
    var _shape_target = clamp(round(_shape_iw*_shape_ih*_shape_fraction),9,_shape_iw*_shape_ih);
    var _shape_core = _starter ? 2 : 1;
    var _shape_count = 0;
    for (var _shape_yy=0;_shape_yy<_shape_ih;_shape_yy++) {
        for (var _shape_xx=0;_shape_xx<_shape_iw;_shape_xx++) {
            var _shape_idx = _shape_yy*_shape_iw+_shape_xx;
            var _shape_dx = (_shape_xx-_shape_cx)/max(1,_shape_iw*0.5);
            var _shape_dy = (_shape_yy-_shape_cy)/max(1,_shape_ih*0.5);
            var _shape_theta = arctan2(_shape_dy,_shape_dx);
            var _shape_radius = sqrt(sqr(_shape_dx+_shape_skew*_shape_dy)+sqr(_shape_dy));
            _shape_scores[_shape_idx] = _shape_radius*(1+0.20*sin(_shape_theta*_shape_freq+_shape_phase))+0.17*land_random(_rng);
            if (abs(_shape_xx-_shape_cx)<=_shape_core && abs(_shape_yy-_shape_cy)<=_shape_core) {
                _shape_mask[_shape_idx] = true;
                _shape_count += 1;
            }
        }
    }
    _shape_target = max(_shape_count,_shape_target);
    while (_shape_count<_shape_target) {
        var _shape_best = -1;
        var _shape_best_score = 0;
        for (var _shape_yy=0;_shape_yy<_shape_ih;_shape_yy++) {
            for (var _shape_xx=0;_shape_xx<_shape_iw;_shape_xx++) {
                var _shape_idx = _shape_yy*_shape_iw+_shape_xx;
                if (_shape_mask[_shape_idx]) continue;
                var _shape_neighbor = false;
                if (_shape_xx>0 && _shape_mask[_shape_idx-1]) _shape_neighbor = true;
                if (_shape_xx+1<_shape_iw && _shape_mask[_shape_idx+1]) _shape_neighbor = true;
                if (_shape_yy>0 && _shape_mask[_shape_idx-_shape_iw]) _shape_neighbor = true;
                if (_shape_yy+1<_shape_ih && _shape_mask[_shape_idx+_shape_iw]) _shape_neighbor = true;
                if (_shape_neighbor && (_shape_best == -1 || _shape_scores[_shape_idx]<_shape_best_score)) {
                    _shape_best = _shape_idx;
                    _shape_best_score = _shape_scores[_shape_idx];
                }
            }
        }
        if (_shape_best<0) break;
        _shape_mask[_shape_best] = true;
        _shape_count += 1;
    }
    var _shape_tiles = [];
    var _shape_sx = 0;
    var _shape_sy = 0;
    for (var _shape_yy=0;_shape_yy<_shape_ih;_shape_yy++) {
        for (var _shape_xx=0;_shape_xx<_shape_iw;_shape_xx++) {
            if (!_shape_mask[_shape_yy*_shape_iw+_shape_xx]) continue;
            var _shape_tx = _sector.left+1+_shape_xx;
            var _shape_ty = _sector.top+1+_shape_yy;
            // Frame estável pela seed, independente da ordem de compra.
            var _shape_frame = 0;
            if (land_random(_rng)<0.25) _shape_frame = 1+floor(land_random(_rng)*3);
            array_push(_shape_tiles,{tx:_shape_tx,ty:_shape_ty,frame:_shape_frame});
            _shape_sx += _shape_tx+0.5;
            _shape_sy += _shape_ty+0.5;
        }
    }
    _sector.tiles = _shape_tiles;
    _sector.area = array_length(_shape_tiles);
    _sector.cx = _shape_sx/max(1,_sector.area);
    _sector.cy = _shape_sy/max(1,_sector.area);
    _sector.spawn_x = (_sector.left+1+_shape_cx)*64+32;
    _sector.spawn_y = (_sector.top+1+_shape_cy)*64+32;
};

land_generate = function(_seed) {
    land_sectors = [];
    land_total_area = 0;
    var rng = {value:1+(abs(floor(_seed)) mod 2147483646)};
    // Mistura seeds sequenciais antes de definir as divisões.
    repeat (5) land_random(rng);
    var cuts_x = land_axis(land_width,rng);
    var cuts_y = land_axis(land_height,rng);
    land_cols = array_length(cuts_x)-1;
    land_rows = array_length(cuts_y)-1;
    land_start_col = floor(land_cols/2);
    land_start_row = floor(land_rows/2);
    for (var row=0;row<land_rows;row++) {
        for (var col=0;col<land_cols;col++) {
            var sector = {col:col,row:row,left:cuts_x[col],right:cuts_x[col+1],
                top:cuts_y[row],bottom:cuts_y[row+1],tiles:[],owned_tiles:[],
                area:0,cx:0,cy:0,spawn_x:0,spawn_y:0,owned:false,price:0,distance:0,biome:"mixed",spawner:undefined};
            land_shape(sector,rng,col==land_start_col && row==land_start_row);
            array_push(land_sectors,sector);
        }
    }
    var starter = land_get(land_start_col,land_start_row);
    // Sorteio independente do relevo: vizinhos imediatos recebem biomas distintos.
    var _biome_types=["forest","mineral","plants","fauna"];
    var _biome_seed={value:1+(abs(floor(_seed*31+7919)) mod 2147483646)};
    for (var _bi=3;_bi>0;_bi--) {
        var _swap=floor(land_random(_biome_seed)*(_bi+1));
        var _temp=_biome_types[_bi]; _biome_types[_bi]=_biome_types[_swap]; _biome_types[_swap]=_temp;
    }
    var _assigned=0;
    for (var _dist=1;_dist<land_cols+land_rows;_dist++) {
        for (var _bi=0;_bi<array_length(land_sectors);_bi++) {
            var _sector=land_sectors[_bi];
            if (abs(_sector.col-land_start_col)+abs(_sector.row-land_start_row)!=_dist) continue;
            _sector.biome=_biome_types[_assigned mod 4];
            _assigned+=1;
        }
    }
    land_origin_x = starter.cx;
    land_origin_y = starter.cy;
    land_start_area = starter.area;
    for (var n=0;n<array_length(land_sectors);n++) {
        var sector = land_sectors[n];
        sector.distance = point_distance(sector.cx,sector.cy,land_origin_x,land_origin_y);
        // Área de terra real + distância euclidiana ao centro da ilha inicial.
        sector.price = ceil((10+sector.area+0.8*sector.distance)/5)*5;
    }
};

// O terreno salvo é fonte de verdade. Saves legados mantêm exatamente os
// tiles existentes; setores que contêm terra já adquirida ficam desbloqueados.
land_rebuild = function(_saved_owned = undefined) {
    land_generate(global.world_seed);
    if (is_array(_saved_owned)) {
        for (var n=0;n<array_length(_saved_owned);n++) {
            var idx = _saved_owned[n];
            if (is_real(idx) && idx>=0 && idx<array_length(land_sectors) && floor(idx)==idx) land_sectors[idx].owned = true;
        }
    }
    for (var n=0;n<instance_number(obj_chao_grama);n++) {
        var grass = instance_find(obj_chao_grama,n);
        var sector = land_at(floor(grass.x/64),floor(grass.y/64));
        if (sector == undefined) continue;
        sector.owned = true;
        grass.image_blend=merge_color(c_white,scr_biome_color(sector.biome),sector.biome=="mixed"?0:0.22);
        array_push(sector.owned_tiles,{tx:floor(grass.x/64),ty:floor(grass.y/64),frame:grass.image_index});
        land_total_area += 1;
    }
    land_topology_revision += 1;
    land_sync_spawners();
};

// Acesso físico desde a ilha inicial, com cache de topologia.
land_connect_revision=-1;
land_connect_cache=1;
land_connected_count=function() {
    if (land_connect_revision==land_topology_revision) return land_connect_cache;
    land_connect_revision=land_topology_revision;
    var _start=land_get(land_start_col,land_start_row);
    if (_start==undefined || !_start.owned) return 0;
    var _w=land_width; var _h=land_height;
    var _ground=array_create(_w*_h,0); var _sector_ids=array_create(_w*_h,-1);
    for (var _i=0;_i<array_length(land_sectors);_i++) {
        var _sector=land_sectors[_i];
        if (!_sector.owned) continue;
        for (var _j=0;_j<array_length(_sector.owned_tiles);_j++) {
            var _tile=_sector.owned_tiles[_j]; var _idx=_tile.ty*_w+_tile.tx;
            if (_idx>=0 && _idx<array_length(_ground)) { _ground[_idx]=1; _sector_ids[_idx]=_i; }
        }
    }
    with (obj_chao_jangada) {
        var _tx=floor(x/64); var _ty=floor(y/64);
        if (_tx>=0 && _tx<_w && _ty>=0 && _ty<_h) _ground[_ty*_w+_tx]=1;
    }
    var _start_idx=floor(_start.spawn_y/64)*_w+floor(_start.spawn_x/64);
    if (_ground[_start_idx]==0 && array_length(_start.owned_tiles)>0) { var _tile=_start.owned_tiles[0]; _start_idx=_tile.ty*_w+_tile.tx; }
    if (_ground[_start_idx]==0) { land_connect_cache=0; return 0; }
    var _queue=[_start_idx]; var _seen=array_create(_w*_h,false); _seen[_start_idx]=true;
    var _connected=[]; var _dirs=[[1,0],[-1,0],[0,1],[0,-1]];
    for (var _i=0;_i<array_length(_queue);_i++) {
        var _idx=_queue[_i]; var _sector_id=_sector_ids[_idx];
        if (_sector_id>=0 && !array_contains(_connected,_sector_id)) array_push(_connected,_sector_id);
        var _tx=_idx mod _w; var _ty=_idx div _w;
        for (var _d=0;_d<4;_d++) {
            var _nx=_tx+_dirs[_d][0]; var _ny=_ty+_dirs[_d][1];
            if (_nx<0 || _nx>=_w || _ny<0 || _ny>=_h) continue;
            var _ni=_ny*_w+_nx;
            if (_seen[_ni] || _ground[_ni]==0) continue;
            _seen[_ni]=true; array_push(_queue,_ni);
        }
    }
    land_connect_cache=array_length(_connected);
    return land_connect_cache;
};
land_spawn_limit=function() {
    // Clássico/Industrial: 4. Leve: 6. Cada Abundância acrescenta duas vagas a cada ilha.
    return (4+(economy_mode=="free"?2:0)+2*max(0,upgrade_level("capacity")))*scr_lab_capacity_factor();
};
// Vagas de comida e de animais por ilha, separadas das de recursos: a ilha especializada tem 4 do que produz,
// as demais 2; o modo Leve dá +1 e cada Abundância soma +1 (a Abundância dá +2 aos recursos)
land_food_limit=function(_biome="mixed") {
    return ((_biome=="plants"?4:2)+(economy_mode=="free"?1:0)+max(0,upgrade_level("capacity"))+max(0,upgrade_level("orchard")))*scr_lab_capacity_factor();
};
land_animal_limit=function(_biome="mixed") {
    return ((_biome=="fauna"?4:2)+(economy_mode=="free"?1:0)+max(0,upgrade_level("capacity"))+max(0,upgrade_level("ranch")))*scr_lab_capacity_factor();
};
land_sync_spawners=function() {
    var _starter=land_get(land_start_col,land_start_row);
    if (_starter==undefined) return;
    var _unused=noone;
    with (obj_spawner) { if (sector_index<0 && _unused==noone) _unused=id; }
    for (var _i=0;_i<array_length(land_sectors);_i++) {
        var _sector=land_sectors[_i];
        if (!_sector.owned) continue;
        var _sp=noone;
        with (obj_spawner) { if (sector_index==_i && _sp==noone) _sp=id; }
        if (_sp==noone && _sector==_starter && instance_exists(_unused)) { _sp=_unused; _unused=noone; }
        if (_sp==noone) _sp=instance_create_layer(_sector.spawn_x,_sector.spawn_y,"Instances",obj_spawner);
        _sp.sector_index=_i;
        _sp.x=_sector.spawn_x; _sp.y=_sector.spawn_y;
        _sp.resource_max=land_spawn_limit();
        _sp.food_max=land_food_limit(_sector.biome);
        _sp.animal_max=land_animal_limit(_sector.biome);
        _sector.spawner=_sp;
    }
    // Elimina apenas controladores órfãos ou duplicados, nunca recursos.
    with (obj_spawner) {
        var _valid=sector_index>=0 && sector_index<array_length(other.land_sectors);
        if (_valid) {
            var _sector=other.land_sectors[sector_index];
            _valid=_sector.owned && _sector.spawner==id;
        }
        if (!_valid) instance_destroy();
    }
};
land_save_spawners=function() {
    var _result=[];
    with (obj_spawner) {
        if (sector_index>=0) array_push(_result,{sector:sector_index,spawn_timer:spawn_timer,food_timer:food_timer,animal_timer:animal_timer,food_cursor:food_cursor,animal_cursor:animal_cursor,jazidas_enabled:jazidas_enabled,spawns_without_jazida:spawns_without_jazida,wild_spawn_cursor:wild_spawn_cursor});
    }
    return _result;
};
land_restore_spawners=function(_data) {
    var _rows=_data[$ "island_spawners"];
    if (!is_array(_rows)) {
        // Saves legados tinham um único relógio. Migra apenas para a ilha inicial.
        var _legacy=_data.spawner;
        _rows=[{sector:land_start_row*land_cols+land_start_col,spawn_timer:_legacy.spawn_timer,jazidas_enabled:_legacy[$ "jazidas_enabled"],spawns_without_jazida:_legacy[$ "spawns_without_jazida"],wild_spawn_cursor:_legacy[$ "wild_spawn_cursor"]}];
    }
    for (var _i=0;_i<array_length(_rows);_i++) {
        var _row=_rows[_i];
        if (!is_struct(_row) || !is_real(_row[$ "sector"])) continue;
        var _idx=_row.sector;
        if (floor(_idx)!=_idx || _idx<0 || _idx>=array_length(land_sectors)) continue;
        var _sp=land_sectors[_idx].spawner;
        if (_sp==undefined || !instance_exists(_sp)) continue;
        if (is_real(_row[$ "spawn_timer"])) _sp.spawn_timer=clamp(_row.spawn_timer,0,60*_sp.frames_per_second);
        if (is_real(_row[$ "food_timer"])) _sp.food_timer=clamp(_row.food_timer,0,60*_sp.frames_per_second);
        if (is_real(_row[$ "animal_timer"])) _sp.animal_timer=clamp(_row.animal_timer,0,60*_sp.frames_per_second);
        if (is_real(_row[$ "food_cursor"])) _sp.food_cursor=max(0,floor(_row.food_cursor));
        if (is_real(_row[$ "animal_cursor"])) _sp.animal_cursor=max(0,floor(_row.animal_cursor));
        if (is_real(_row[$ "spawns_without_jazida"])) _sp.spawns_without_jazida=max(0,floor(_row.spawns_without_jazida));
        if (is_real(_row[$ "wild_spawn_cursor"])) _sp.wild_spawn_cursor=max(0,floor(_row.wild_spawn_cursor));
        if (_row[$ "jazidas_enabled"]!=undefined) _sp.jazidas_enabled=_row.jazidas_enabled==true;
    }
};

land_owned_ids = function() {
    var owned = [];
    for (var n=0;n<array_length(land_sectors);n++) if (land_sectors[n].owned) array_push(owned,n);
    return owned;
};
land_has = function(_col,_row) {
    var sector = land_get(_col,_row);
    if (sector == undefined) return false;
    return sector.owned;
};
land_can_buy = function(_col,_row) {
    var sector = land_get(_col,_row);
    if (sector == undefined) return false;
    if (sector.owned || !profile_island_unlocked(sector.biome)) return false;
    return land_has(_col-1,_row) || land_has(_col+1,_row) || land_has(_col,_row-1) || land_has(_col,_row+1);
};
land_price = function(_col,_row) {
    var sector = land_get(_col,_row);
    if (sector == undefined) return 0;
    // Online o preço cresce com o número de jogadores (1 jogador não muda nada)
    var _discount=max(0.5,1-0.10*upgrade_level("cartographer"))*(world_mod_on("frontier")?1.5:1);
    if (scr_lab_world_active()) return ceil(sector.price * scr_lab_tax_factor() * _discount / 5) * 5;
    return ceil(sector.price * _discount / 5) * 5;
};
land_create = function(_col,_row) {
    var sector = land_get(_col,_row);
    if (sector == undefined) return false;
    if (sector.owned) return false;
    for (var n=0;n<array_length(sector.tiles);n++) {
        var cell = sector.tiles[n];
        var px = cell.tx*64;
        var py = cell.ty*64;
        // Pontes preexistentes continuam intactas; nunca sobrepor dois chãos.
        if (position_meeting(px+32,py+32,obj_chao_jangada)) continue;
        if (position_meeting(px+32,py+32,obj_chao_grama)) continue;
        var grass = instance_create_layer(px,py,"Instances",obj_chao_grama);
        grass.image_index = cell.frame;
        grass.image_blend=merge_color(c_white,scr_biome_color(sector.biome),sector.biome=="mixed"?0:0.22);
        array_push(sector.owned_tiles,cell);
        land_total_area += 1;
    }
    sector.owned = true;
    land_topology_revision += 1;
    land_sync_spawners();
    return true;
};
buy_land = function(_col,_row) {
    var _sector=land_get(_col,_row);
    if (_sector!=undefined && !_sector.owned && !profile_island_unlocked(_sector.biome)) {
        show_notice("Bioma bloqueado: "+string(profile_achievement_count())+"/"+string(profile_island_requirement(_sector.biome))+" conquistas");
        return false;
    }
    if (!land_can_buy(_col,_row)) return false;
    var price = land_price(_col,_row);
    if (money<price) { show_notice("Moedas insuficientes"); return false; }
    if (!land_create(_col,_row)) return false;
    money -= price;
    land_purchases += 1;
    show_notice("Ilha adquirida: "+scr_biome_name(land_get(_col,_row).biome));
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
        if (instance_exists(generator) && generator.hp > 0 && generator.provide_power(power_frame)) {
            feature_add("grid");
            if (generator.item_type=="painel_solar") feature_add("solar");
            if (generator.item_type=="acumulador" && solar_output<=0) feature_add("battery_night");
            return true;
        }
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
        if (amount>0) feature_add("battery_charge");
        spare[node.power_component] -= amount;
    }
};

// Aviso temporário na tela
notice_text = "";
notice_timer = 0;

/// Pausa o jogo: salva, congela tudo (este controlador continua ativo) e abre o menu de pausa
pause_game = function() {
    // Em caso de falha, mantém a partida disponível para evitar sair sem salvar.
    if (!save_game()) {
        show_notice("Falha ao salvar. A partida continua aberta.");
        return;
    }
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
    
    var _rules = scr_economy_rules(economy_mode);
    var tax = _rules.base;
    for (var d=2;d<=_day;d++) {
        if (tax<_rules.percent_limit) {
            tax=min(round_tax(tax*_rules.growth),_rules.percent_limit);
        } else if (tax<_rules.step_a_limit) {
            tax=min(tax+_rules.step_a,_rules.step_a_limit);
        } else {
            tax+=_rules.step_b*(_day-d+1);
            break;
        }
    }
    // No cooperativo o imposto cresce com o número de jogadores
    var _mod_tax=1+(world_mod_on("rush")?0.25:0)-(world_mod_on("frontier")?0.10:0);
    return max(5,round_tax(tax*(1-min(0.4,0.05*upgrade_level("tax")))*scr_lab_tax_factor()*_mod_tax));
};

/// Cria um número flutuante no mundo (sobe e some em ~1 segundo)
float_text = function(_x, _y, _text, _color) {
    if (!scr_fx_enabled() || array_length(floaters) >= 24) return;
    array_push(floaters, {x: _x, y: _y, text: _text, color: _color, age: 0});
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

    var _base=price*_qty;
    var _family=scr_specialty_item(_type);
    var _bonus=(_family==""?0:20*upgrade_level("spec_market_"+_family))+(_silent?10*upgrade_level("spec_export"):0)+5*upgrade_level("contracts");
    if (world_mod_on("rush")) _bonus+=25;
    if (world_mod_on("lean")) _bonus+=15;
    if (world_mod_on("agrarian")) {
        if (_family=="farm" || _family=="fauna") _bonus+=30;
        else if (_family=="wood" || _family=="mineral") _bonus-=10;
    }
    if (array_contains(["meal","bread","cheese","animal_feed"],_type)) _bonus+=20*upgrade_level("chef");
    if (array_contains(["fabric","clothing","rope"],_type)) _bonus+=20*upgrade_level("tailor");
    // Inteiro acumulado: vender uma unidade ou um lote dá a mesma receita total.
    var _credit=trade_credit+_base*_bonus;
    var total=_base+floor(_credit/100);
    trade_credit=_credit mod 100;
    if (_family!="") {
        var _old=sales_by_family[$ _family];
        sales_by_family[$ _family]=(_old==undefined?0:_old)+_base;
    }
    if (total >= 500) feature_add("big_sale");
    money += total;
    sales_total += total;
    sales_units += _qty;
    if (_silent) automated_units += _qty;
    if (!_silent) {
        show_notice("Vendido: +" + string(total) + " moedas");
        scr_fx_sound("sale",0.65);
        if (instance_exists(obj_player)) float_text(obj_player.x, obj_player.y - 24, "+" + string(total), make_color_rgb(140, 224, 160));
    }
    return total;
};

/// Cobra o imposto do dia: paga e começa o próximo dia, ou termina o jogo
end_day = function() {
    var tax = get_tax(day);
    if(profile_record_stats(day,money,true))profile_save();

    if (money >= tax) {
        // Conquistas de estilo: imposto pago por um fio ou com sobra enorme
        if (money - tax <= 1) feature_add("tax_edge");
        if (day >= 5 && money >= tax * 10) feature_add("tax_rich");
        money -= tax;
        show_notice("Dia " + string(day) + " completo - imposto pago: " + string(tax));
        day += 1;
        check_progress();
        day_timer = day_length;
        rerolled_today = false;
        roll_upgrades();
        // Nenhuma receita é concedida apenas pela passagem do dia.
        if (!save_game()) show_debug_message("Falha ao salvar o início do dia "+string(day));
    } else {
        check_progress();
        state = "game_over";
        if (!save_delete()) show_debug_message("Falha ao excluir mundo encerrado");
        failed_tax = tax;
        days_survived = day - 1;
        instance_deactivate_all(true);  // Congela o jogo (este controlador continua ativo)
        instance_create_depth(0, 0, -100, obj_menu, { in_game: true, game_over: true });  // Tela de fim de jogo
    }
};
