'use strict';
// Análise estática dos dados reais e execução da fórmula pura de imposto GML em JS.
// Não simula disponibilidade de insumos, combustível, logística, sorteio ou tempo de reação.
const fs=require('node:fs');const path=require('node:path');const assert=require('node:assert/strict');
const root=path.join(__dirname,'..');const read=p=>fs.readFileSync(path.join(root,p),'utf8');
const game=read('objects/obj_game/Create_0.gml'),script=read('scripts/scr_add_to_inventory/scr_add_to_inventory.gml'),gui=read('objects/obj_draw_GUI/Create_0.gml');
const prices=Object.fromEntries([...game.matchAll(/item_prices\[\$\s*"([^"]+)"\]\s*=\s*(\d+);/g)].map(m=>[m[1],+m[2]]));
const ingredients=s=>[...s.replaceAll('BRIDGE_PLANK_COST','5').matchAll(/type:\s*"([^"]+)"\s*,\s*qty:\s*(\d+)/g)].map(m=>({type:m[1],qty:+m[2]}));
const buildings=[...gui.matchAll(/\{\s*result:\s*"([^"]+)"[^\n]*?seconds:\s*(\d+(?:\.\d+)?)[^\n]*?result_qty:\s*(\d+)[^\n]*?cost:\s*\[(.*?)\]/g)].map(m=>({product:m[1],seconds:+m[2],qty:+m[3],cost:ingredients(m[4])}));
const recipes=[];let owner;
for(const line of script.split('\n')) {
    const o=line.match(/if\s*\(_type\s*==\s*"([^"]+)"\)/);if(o)owner=o[1];
    const m=line.match(/array_push\(recipes,\s*\{.*?ingredients:\s*\[(.*?)\].*?product:\s*"([^"]+)"\s*,\s*qty:\s*(\d+)\s*,\s*seconds:\s*(\d+(?:\.\d+)?)/);
    if(m) recipes.push({owner,product:m[2],qty:+m[3],seconds:+m[4],cost:ingredients(m[1])});
}
assert.equal(recipes.length,105,'cobertura das receitas industriais deve ser revisada após alteração de formato');
assert.equal(buildings.length,54,'cobertura das receitas de construção/utilitárias');
const baseCost=cost=>cost.every(c=>Number.isFinite(prices[c.type]))?cost.reduce((sum,c)=>sum+prices[c.type]*c.qty,0):null;
const fallbacks=Object.fromEntries(buildings.filter(b=>prices[b.product]===undefined&&baseCost(b.cost)!==null).map(b=>[b.product,Math.ceil(baseCost(b.cost)/(2*b.qty))]));
Object.assign(prices,fallbacks);
const rows=recipes.map(r=>{const input=baseCost(r.cost),output=Number.isFinite(prices[r.product])?prices[r.product]*r.qty:null;const margin=input===null||output===null?null:output-input;const machine=buildings.find(b=>b.product===r.owner);const capital=machine?baseCost(machine.cost):null;return {...r,input,output,margin,marginPerMinute:margin===null?null:margin*60/r.seconds,capital,paybackSeconds:capital!==null&&margin>0?capital/margin*r.seconds:null};});
const getSection=(s,start,end)=>s.slice(s.indexOf(start),s.indexOf(end,s.indexOf(start)));
const tech=new Function(getSection(script,'function scr_tech_catalog()','function scr_craft_available')+'\nreturn scr_tech_catalog();')();
const tmap=new Map(tech.map(t=>[t.key,t]));assert.equal(tmap.size,tech.length);
const closure=(key,stack=new Set())=>{assert.ok(tmap.has(key),`tecnologia desconhecida ${key}`);assert.ok(!stack.has(key),`ciclo tecnológico ${key}`);const result=new Set([key]);for(const r of tmap.get(key).requires)for(const k of closure(r,new Set([...stack,key])))result.add(k);return result;};
const techRows=tech.map(t=>({key:t.key,requires:t.requires,minChoices:closure(t.key).size,items:t.items}));
const taxCode=getSection(game,'round_tax = function','/// Mostra um aviso');
const rulesCode=getSection(script,'function scr_economy_rules','function scr_module_item');
const tax=new Function('economy_mode','level',`const {ceil,min,max}=Math;const upgrade_level=()=>level;const scr_lab_tax_factor=()=>1;${rulesCode}\nvar ${taxCode.replace('get_tax = function','var get_tax = function')}\nreturn get_tax;`);
const modes=['free','classic','industry'];const dayLength=+game.match(/day_length_seconds\s*=\s*(\d+)/)[1];
const taxRows=[];for(const mode of modes){for(const level of [0,8]){const fn=tax(mode,level);let prev=0,sum=0;for(let day=1;day<=270;day++){const n=fn(day);assert.ok(Number.isSafeInteger(n)&&n>=prev&&n%5===0);prev=n;sum+=n;if([1,5,10,20,30,45,60,90,135,270].includes(day))taxRows.push({mode,level,day,activeMinutes:day*dayLength/60,tax:n,cumulative:sum,requiredPerMinute:n*60/dayLength});}}}
const moduleRows=[];for(const kind of ['capacity','speed','efficiency'])for(let tier=1;tier<=4;tier++){const key=kind+'_module'+(tier===1?'':'_'+tier);const row=rows.find(r=>r.product===key);assert.ok(row,`receita módulo ${key}`);moduleRows.push({key,bonus:25*tier,sale:prices[key],input:row.input,seconds:row.seconds,requires:tier===1?'modules': ['precision','advanced_electronics','processing'][tier-2]});}
console.log(JSON.stringify({dayLength,recipes:rows,construction:buildings.map(b=>({...b,costValue:baseCost(b.cost)})),tech:techRows,taxes:taxRows,modules:moduleRows},null,2));
