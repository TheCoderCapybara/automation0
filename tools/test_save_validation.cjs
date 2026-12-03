// Executa somente o subconjunto puro do GML traduzido para JS; não é compilação GameMaker.
'use strict';
const {test}=require('node:test');const assert=require('node:assert/strict');
const fs=require('node:fs');const path=require('node:path');
const source=fs.readFileSync(path.join(__dirname,'../scripts/scr_save/scr_save.gml'),'utf8');
const translate=s=>s.replace(/\[\$\s*/g,'[').replace(/\bmod\b/g,'%');
const helpers=source.slice(source.indexOf('function save_has_numbers'),source.indexOf('/// Lê exclusivamente'));
const validation=source.slice(source.indexOf('function save_validate_data'),source.indexOf('// Migração v1'));
const validate=new Function(`
const ITEM_STACK_LIMIT=50,SAVE_VERSION=2;
const is_string=x=>typeof x==='string',is_real=x=>typeof x==='number',is_bool=x=>typeof x==='boolean',is_array=Array.isArray,is_struct=x=>x!==null&&typeof x==='object'&&!Array.isArray(x);
const {floor,min,abs}=Math;
const array_length=a=>a.length,variable_struct_get_names=Object.keys,variable_struct_exists=(a,k)=>Object.hasOwn(a,k),string=String,string_byte_length=s=>Buffer.byteLength(s);
const save_migrate=x=>({...x,version:2});
${translate(helpers+validation)}
return save_validate_data;`)();
function valid(){return {version:2,seed:1,tiles:[32,32],tile_frames:[0],player:{x:32,y:32,facing:1,frame:0},game:{day:1,money:10,day_timer:0,upgrade_levels:{},pending_upgrades:[]},spawner:{spawn_timer:0},inventory:[],resources:[],drops:[],buildings:[],craft_queue:[],craft_orders:{}};}
test('save normal, opcional legado e duplicação de slot',()=>{assert.ok(validate(valid()));const d=valid();delete d.tile_frames;assert.ok(validate(d));d.inventory=[{slot:0,type:'log',qty:1},{slot:0,type:'log',qty:1}];assert.equal(validate(d),undefined);});
test('rejeita campos aritméticos e structs incompatíveis antes de carregar',()=>{for(const mutate of [d=>d.game.upgrade_levels='x',d=>d.player.frame='x',d=>d.tile_frames=[{}],d=>d.buildings=[{kind:'obj_deposito',x:32,y:32,port_angle:'x'}],d=>d.buildings=[{kind:'obj_fundicao',x:32,y:32,fuel_slot:{type:'ore_coal',qty:-2}}]]){const d=valid();mutate(d);assert.equal(validate(d),undefined);}});
test('rejeita quantidades que poderiam provocar reembolso ilimitado',()=>{for(const mutate of [d=>d.buildings=[{kind:'obj_fundicao',x:32,y:32,input_slots:[{type:'ore_coal',qty:1e12}]}],d=>d.craft_orders={a:{pool:{log:1e12},product:'plank'}},d=>d.craft_queue=[{type:'plank',qty:100000,duration:1,remaining:1,result_qty:1,reserved_cost:[{type:'log',qty:100000}]}]]){const d=valid();mutate(d);assert.equal(validate(d),undefined);}});

test('orçamento agregado limita combustível legado de todas as esteiras',()=>{const d=valid();d.buildings=['obj_esteira_rapida','obj_esteira_expressa'].map(kind=>({kind,x:32,y:32,fuel_slot:{type:'ore_coal',qty:60000}}));assert.equal(validate(d),undefined);});
test('pilhas reais com melhoria de capacidade e formato anterior continuam válidos',()=>{const d=valid();d.version=1;d.buildings=[{kind:'obj_deposito',x:32,y:32,input_slots:[{type:'stone',qty:137}],installed_modules:[4,0,0]}];assert.equal(validate(d).version,2);});
test('perfil/configuração recupera backup mesmo com principal corrompido',()=>{
    const code=fs.readFileSync(path.join(__dirname,'../scripts/scr_json_file/scr_json_file.gml'),'utf8');
    const fn=code.slice(code.indexOf('function json_file_read(_path)'),code.indexOf('function json_file_read_exact'));
    const read=new Function('json_file_read_exact',`${fn}\nreturn json_file_read;`)(p=>p.endsWith('.bak')?{settings:true}:undefined);
    assert.deepEqual(read('fixture.json'),{settings:true});
});

test('contadores de progresso não aceitam strings, negativos ou níveis fracionários',()=>{
    for(const mutate of [d=>d.game.upgrade_levels={craft:'x'},d=>d.game.upgrade_levels={production:-2},d=>d.game.upgrade_levels={fuel:0.5},d=>d.game.sales_by_family={wood:'x'},d=>d.game.progress_events={a:-1},d=>d.game.production_totals={log:{}},d=>d.game.day=1.5]){
        const d=valid();mutate(d);assert.equal(validate(d),undefined);
    }
});
test('contadores legítimos e mapas de versões anteriores permanecem válidos',()=>{
    const d=valid();Object.assign(d.game,{day:42,upgrade_levels:{craft:5},sales_by_family:{wood:123},progress_events:{built:4},production_totals:{plank:47}});assert.ok(validate(d));
});
