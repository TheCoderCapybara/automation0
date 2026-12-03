// Testa o algoritmo GML real num subconjunto adaptado ao Node; não substitui teste no GameMaker.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const source=fs.readFileSync(path.join(__dirname,'../scripts/scr_save/scr_save.gml'),'utf8');
const moduleSource=fs.readFileSync(path.join(__dirname,'../scripts/scr_add_to_inventory/scr_add_to_inventory.gml'),'utf8');
const translate=s=>s.replace(/\[\$\s*/g,'[').replace(/\bmod\b/g,'%');
const helpers=source.slice(source.indexOf('function save_valid_stack'),source.indexOf('/// Lê exclusivamente'));
const migration=source.slice(source.indexOf('function save_retired_recipe'),source.indexOf('/// Resumo leve'));
const moduleItem=moduleSource.slice(moduleSource.indexOf('function scr_module_item'),moduleSource.indexOf('function scr_module_tier'));
const migrate=new Function(`
const ITEM_STACK_LIMIT=50,SAVE_VERSION=2;
const variable_clone=structuredClone;
const is_string=x=>typeof x==='string',is_real=x=>typeof x==='number'&&Number.isFinite(x),is_array=Array.isArray,is_struct=x=>x!==null&&typeof x==='object'&&!Array.isArray(x);
const {floor,min}=Math;
const array_length=a=>a.length,array_create=(n,x)=>Array(n).fill(x),array_push=(a,x)=>a.push(x),array_delete=(a,i,n)=>a.splice(i,n);
const variable_struct_get_names=Object.keys,variable_struct_remove=(a,k)=>delete a[k],string_delete=(s,i,n)=>s.slice(0,i-1)+s.slice(i-1+n),string=String;
${translate(helpers+moduleItem+migration)}
return save_migrate;`)();
const empty=()=>({version:1,player:{x:20,y:30},inventory:[],drops:[],buildings:[],hotbar:[],craft_queue:[],craft_orders:{}});
const stack=(type,qty)=>({type,qty});
const totals=data=>{const sums={};for(const {type,qty} of data.inventory)sums[type]=(sums[type]||0)+qty;for(const d of data.drops)sums[d.item_type]=(sums[d.item_type]||0)+1;return sums;};
const job=(type,qty,extra={})=>({type,qty,result_qty:1,duration:5,remaining:1,...extra});
const check=(name,fn)=>{fn();console.log('OK: '+name);};
check('save sem máquinas: v1 para v2 sem alterar bens',()=>{let d=empty();d.inventory=[{slot:2,...stack('stone',7)}];d=migrate(d);assert.equal(d.version,2);assert.deepEqual(totals(d),{stone:7});assert.equal(d.retired_machines_notice,undefined);});
check('máquinas, mão e atalhos: sem duplicação',()=>{let d=empty();d.inventory=[{slot:2,...stack('colhedora',2)}];d.held=stack('pedreira',1);d.hotbar=['colhedora','pedreira','deposito'];d=migrate(d);assert.deepEqual(totals(d),{plank:36,stone:26,iron_plate:7});assert.equal(d.held,undefined);assert.deepEqual(d.hotbar,['','','deposito']);assert.equal(d.retired_machines_notice,true);let before=JSON.stringify(d);d=migrate(d);assert.equal(JSON.stringify(d),before);});
check('construção, conteúdos, módulos, outras máquinas e drops',()=>{let d=empty();d.buildings=[{kind:'obj_pedreira',input_slots:[stack('log',7)],output_slots:[stack('stone',5)],fuel_slot:stack('coal',2),belt_item:'plank',module_speed:1,module_efficiency:1,installed_modules:[2,0,1]},{kind:'obj_deposito',input_slots:[stack('colhedora',1),stack('log',3)],filter_type:'pedreira'}];d.drops=[{kind:'obj_drop_pedreira',x:1,y:2},{kind:'obj_stone',item_type:'colhedora',x:3,y:4}];d=migrate(d);assert.equal(d.buildings.length,1);assert.equal(d.buildings[0].input_slots[0],undefined);assert.deepEqual(d.buildings[0].input_slots[1],stack('log',3));assert.equal(d.buildings[0].filter_type,'');assert.deepEqual(totals(d),{plank:49,stone:41,iron_plate:10,log:7,coal:2,gear:2,ceramic:2,capacity_module_2:1,efficiency_module:1});});
check('fila antiga, reserva de pedido moderno e produtos intermediários',()=>{let d=empty();d.craft_queue=[job('pedreira',2),job('plank',3,{order_id:'a',reserved_cost:[stack('log',1)]}),job('colhedora',1,{order_id:'a',reserved_cost:[stack('plank',12)]}),job('gear',1,{order_id:'b',reserved_cost:[stack('iron_plate',1)]})];d.craft_orders={a:{pool:{log:4,plank:5,colhedora:1},product:'colhedora'},b:{pool:{iron_plate:1},product:'gear'}};d=migrate(d);assert.deepEqual(totals(d),{plank:41,stone:28,iron_plate:8,log:4});assert.equal(d.craft_queue.length,1);assert.equal(d.craft_queue[0].type,'gear');assert.deepEqual(Object.keys(d.craft_orders),['b']);});
check('inventário cheio: excedente vira drop perto do jogador',()=>{let d=empty();d.inventory=Array.from({length:80},(_,slot)=>({slot,...stack('log',50)}));d.buildings=[{kind:'obj_colhedora'}];d=migrate(d);assert.equal(d.inventory.length,80);assert.equal(d.drops.length,22);assert.ok(d.drops.every(x=>x.x===20&&x.y===30&&x.attraction===false));assert.deepEqual(totals(d),{log:4000,plank:12,stone:8,iron_plate:2});});
check('rejeita quantidades absurdas e versão desconhecida',()=>{let d=empty();d.buildings=[{kind:'obj_pedreira',input_slots:[stack('stone',100001)]}];assert.equal(migrate(d),undefined);assert.equal(migrate({version:3}),undefined);});

check('pesquisas antigas parcialmente pagas: restituição única sem reembolsar contratos concluídos',()=>{let d=empty();d.game={research_levels:{production:2,fuel:0,nature:40},research_delivered:{production:3,fuel:5,nature:2},contract_total:5,money:200};d=migrate(d);assert.deepEqual(totals(d),{component:3,charcoal:5,data_core:2});assert.equal(d.game.money,200);assert.equal(d.retired_research_notice,true);assert.equal(d.game.research_delivered,undefined);let before=JSON.stringify(d);d=migrate(d);assert.equal(JSON.stringify(d),before);});

check('migração inválida após remover um item preserva a entrada', () => {
    const save = empty();
    save.inventory = [stack('pedreira', 100001), stack('colhedora', 1)];
    const before = structuredClone(save);
    assert.equal(migrate(save), undefined);
    assert.deepEqual(save, before);
});
