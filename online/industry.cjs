'use strict';
// Cooperative industrial catalog, derived from the local GML recipe and construction definitions.
// The server owns all quantities, costs, technology prerequisites, and production ticks.
const D=require('./domain.cjs'), C=require('./catalog.json'), P=require('./power.cjs'),E=require('./economy.cjs'),L=require('./land.cjs'),B=require('./logistics.cjs');
const relevantTech=new Set(["mining","mechanics","automation1","electronics","computing","advanced_comp","ceramics","optics","steelwork","electric_industry","chemistry","electricity2","precision","advanced_electronics","modules","processing","lightweight","express","farming","animals","plants","food_processing","textile","husbandry","power","solar","logistics2"]);
const own=(o,k)=>typeof k==='string'&&Object.hasOwn(o,k);
const near=(a,b,r=180)=>(a.x-b.x)**2+(a.y-b.y)**2<=r*r;
const sum=o=>Object.values(o).reduce((a,b)=>a+b,0);
const name=k=>C.names[k]||k;
const unlocked=(f,k)=>{const m=k.match(/^(capacity|speed|efficiency)_module(?:_([234]))?$/);if(m)return P.unlocked(f,0,Number(m[2]||1));return !C.unlock[k]||!!f.levels[C.unlock[k]];};
const costLabel=o=>Object.entries(o).map(([k,v])=>v+' '+name(k)).join(' + ');
const labels=o=>Object.entries(o).filter(([,v])=>v>0).map(([k,v])=>name(k)+': '+v).join(' | ');
function options(f){return Object.keys(C.tech).filter(k=>!f.levels[k]&&C.tech[k].requires.every(t=>f.levels[t])&&relevantTech.has(k));}
const basic={serraria:{name:'Serraria',cost:{log:6,stone:3}},esteira:{name:'Esteira',cost:{plank:1,stone:1}},bridge:{name:'Ponte de madeira',cost:{plank:5}}};
function list(f){return Object.entries({...basic,...C.machines,...C.logistics}).filter(([k])=>unlocked(f,k)).map(([id,m])=>({id,name:m.name,cost:costLabel(m.cost)}));}
function available(f,m){const rs=f.simulationVersion===2?(C.modernRecipes[m.type]||C.machines[m.type].recipes):C.machines[m.type].recipes;return rs.map((r,index)=>({r,index})).filter(o=>unlocked(f,o.r.product)&&(!o.r.alt||!!f.levels[o.r.alt])&&(!o.r.requiredTech||!!f.levels[o.r.requiredTech]));}
function selected(f,m){const rs=available(f,m);return (rs.find(o=>o.index===m.recipe)||rs[0])?.r||null;}
function pay(p,cost){for(const [k,v] of Object.entries(cost))if((p.inventory[k]||0)<v)D.fail(409,'Materiais insuficientes: '+costLabel(cost));for(const [k,v] of Object.entries(cost))p.inventory[k]-=v;}
function publicMachine(w,m){if(!m.type)return {};const r=selected(w.factory,m);return {type:m.type,name:C.machines[m.type].name,recipe:r?.name||'Sem receita desbloqueada',ingredients:r?costLabel(r.ingredients):'',inputs:labels(m.inputs),outputs:labels(m.outputs),input:sum(m.inputs),output:sum(m.outputs),progress:m.progress,recipeCount:available(w.factory,m).length,dir:m.dir??0,...P.status(m)};}
function publicState(f,p){return {catalog:list(f),moduleChoices:P.choices(f,p),technologyLabels:Object.fromEntries(Object.entries(C.tech).map(([k,t])=>[k,t.name])),inventoryLabels:Object.entries(p.inventory).filter(([,v])=>v>0).map(([k,v])=>({id:k,name:name(k),qty:v,price:unitPrice(f,k)}))};}
function build(w,p,c){const f=w.factory,k=c.machine;if(!own(C.machines,k)||!unlocked(f,k))D.fail(409,'Construção não desbloqueada.');
 if(!Number.isFinite(c.dx)||!Number.isFinite(c.dy))D.fail(400,'Posição inválida.');
 const pt=L.center(w,c.dx,c.dy);
 if((L.current(w)?!L.onLand(w,pt.x,pt.y,30):pt.x<48||pt.y<48||pt.x>w.width-48||pt.y>w.height-48)||!near(p,pt,L.current(w)?224:180))D.fail(409,'Construção fora de alcance.');
 const all=[...Object.values(w.machines),...Object.values(f.belts),...Object.values(f.resources),f.sell];
 if(all.some(o=>near(pt,o,58))||Object.values(w.players).some(o=>near(pt,o,48)))D.fail(409,'Espaço ocupado.');
 if(Object.keys(w.machines).length+Object.keys(f.belts).length>=160)D.fail(409,'Limite de construções.');
 if((p.inventory[k]||0)>0)p.inventory[k]--;else{if(L.current(w))D.fail(409,'Fabrique a construção primeiro.');pay(p,C.machines[k].cost);}
 const id='industry-'+f.next++;w.machines[id]={id,...pt,type:k,dir:D.int(c.qty,0,3)?c.qty:0,recipe:0,inputs:{},outputs:{},progress:0,lock:null};return [id];
}
function craft(w,p,k){if((!own(C.crafts,k)&&!own(basic,k))||!unlocked(w.factory,k))D.fail(409,'Fabricação não desbloqueada.');if((p.inventory[k]||0)>=100)D.fail(409,'Inventário cheio.');pay(p,own(basic,k)?basic[k].cost:C.crafts[k]);p.inventory[k]=(p.inventory[k]||0)+1;}
function transfer(src,dst,keys,limit=100){for(const k of keys){const q=Math.min(src[k]||0,limit-(dst[k]||0));if(q>0){src[k]-=q;dst[k]=(dst[k]||0)+q;}}}
function action(w,p,m,kind,qty){
 P.state(m);const r=selected(w.factory,m);
 if(kind==='fuel'){P.addFuel(m,p);return;}
 if(kind==='module_install'||kind==='module_remove'){if(L.current(w)&&!(p.inventory.upgrade_wrench>0))D.fail(409,'Equipe a chave de melhoria.');P.moduleAction(w.factory,m,p,kind,qty);return;}
 if(m.type==='deposito'){if(kind==='insert_all')transfer(p.inventory,m.inputs,Object.keys(p.inventory),100);else if(kind==='take_all'||kind==='unload')transfer(m.inputs,p.inventory,Object.keys(m.inputs));else D.fail(400,'Comando de depósito inválido.');return;}
 if(kind==='insert_all'){if(!r)D.fail(409,'Receita indisponível.');transfer(p.inventory,m.inputs,Object.keys(r.ingredients),P.cap(m));}
 else if(kind==='take_all')transfer(m.outputs,p.inventory,Object.keys(m.outputs));
 else if(kind==='unload'){transfer(m.inputs,p.inventory,Object.keys(m.inputs));transfer(m.fuel,p.inventory,Object.keys(m.fuel));}
 else if(kind==='recipe_next'){if(sum(m.inputs)>0)D.fail(409,'Retire os insumos antes de trocar a receita.');const rs=available(w.factory,m);if(rs.length<2)D.fail(409,'Nenhuma outra receita disponível.');const index=rs.findIndex(o=>o.index===m.recipe);m.recipe=rs[(Math.max(index,0)+1)%rs.length].index;m.progress=0;}
 else D.fail(400,'Comando industrial inválido.');
}
function step(w,ticks){
 const dirty=new Set();if(ticks<=0)return dirty;
 const f=w.factory,ms=Object.values(w.machines).filter(m=>m.type);for(const m of ms)P.state(m);
 const network=P.graph(w);
 for(let t=0;t<ticks;t++){
  const grid=P.beginTick(network,Math.max(0,f.dayTicks-ticks+t));
  for(const m of ms){
   if(P.isNode(m)||m.type==='deposito')continue;
   const r=selected(f,m),cap=P.cap(m);
   const can=()=>r&&Object.entries(r.ingredients).every(([k,v])=>(m.inputs[k]||0)>=v)&&(m.outputs[r.product]||0)+r.qty<=cap;
   if(!can()){if(m.progress!==0||m.powered){m.progress=0;m.powered=false;dirty.add(m.id);}continue;}
   const powered=P.noFuel.has(m.type)?false:P.request(grid,m,dirty);
   if(m.powered!==powered){m.powered=powered;dirty.add(m.id);}
   if(!powered&&!P.noFuel.has(m.type)&&(P.electric.has(m.type)||!P.burn(m,1/(1+.15*(f.levels.fuel||0)))))continue;
   m.progress+=E.production(f)*P.speed(m);dirty.add(m.id);
   while(m.progress>=r.ticks&&can()){m.progress-=r.ticks;for(const [k,v] of Object.entries(r.ingredients))m.inputs[k]-=v;m.outputs[r.product]=(m.outputs[r.product]||0)+r.qty;if(r.product==='data_core')f.goalReached=true;}
   if(!can())m.progress=0;
  }
  P.charge(grid,dirty);
 }
 return dirty;
}
const prices={log:1,stone:1,plank:3,block_iron:1,block_copper:1,block_coal:1,banana:1,carrot:1,wheat:1,cotton:1};
for(let pass=0;pass<20;pass++)for(const m of Object.values(C.machines))for(const r of m.recipes){if(own(prices,r.product)||!Object.keys(r.ingredients).length||!Object.keys(r.ingredients).every(k=>own(prices,k)))continue;prices[r.product]=Math.min(100000,Math.max(2,Math.ceil((Object.entries(r.ingredients).reduce((v,[k,q])=>v+prices[k]*q,0)*1.5+1)/r.qty)));}
function price(k,f){return E.current(f)?E.price(k):own(prices,k)?prices[k]:0;}
function unitPrice(f,k){const value=price(k,f);return value?value+(E.current(f)?0:(f.levels.market||0)):0;}
function sell(f,k,q,automated=false){const value=unitPrice(f,k);if(!value)return false;const base=q*value,credit=(f.tradeCredit||0)+(automated?base*10*(f.levels.spec_export||0):0);f.money+=base+Math.floor(credit/100);f.tradeCredit=credit%100;f.sales+=q;if(automated)f.automatedUnits=(f.automatedUnits||0)+q;return true;}
function sellAll(w,p,k,q){if(!near(p,w.factory.sell,150))D.fail(409,'Aproxime-se da caixa de venda.');if(!own(p.inventory,k)||!D.int(q,1,100)||p.inventory[k]<q||!price(k,w.factory))D.fail(409,'Item ou quantidade inválida.');sell(w.factory,k,q);p.inventory[k]-=q;}
// Convert old plank-only buffers without changing their serialized count.
function queue(b){if(!Array.isArray(b.items))b.items=Array(b.buffer||0).fill('plank');return b.items;}
function receive(w,m,item){if(m.type==='deposito'){if((m.inputs[item]||0)>=100)return false;m.inputs[item]=(m.inputs[item]||0)+1;w.factoryDirty=true;return true;}if(m.type){const r=selected(w.factory,m);if(r&&own(r.ingredients,item)&&(m.inputs[item]||0)<P.cap(m)){m.inputs[item]=(m.inputs[item]||0)+1;w.factoryDirty=true;return true;}if(P.acceptFuel(m,item)){w.factoryDirty=true;return true;}}else if(item==='log'&&m.input<100){m.input++;w.factoryDirty=true;return true;}return false;}
function takeSupply(m){if(m.type==='deposito')return null;if(m.type){const k=Object.keys(m.outputs).find(k=>m.outputs[k]>0);if(k){m.outputs[k]--;return k;}}else if(m.output>0){m.output--;return 'plank';}return null;}
function flow(w){if(L.current(w))return B.flow(w,{sell,receive,takeSupply});const f=w.factory,belts=Object.values(f.belts),machines=Object.values(w.machines),dirs=[[1,0],[0,1],[-1,0],[0,-1]];
 const ready=belts.filter(b=>queue(b).length>0),incoming=new Map();
 for(const b of ready){const item=queue(b)[0],[dx,dy]=dirs[b.dir],dest={x:b.x+dx*64,y:b.y+dy*64};
  if(near(dest,f.sell,42)&&sell(f,item,1)){queue(b).shift();continue;}
  const next=belts.find(v=>v!==b&&near(dest,v,20));if(next){const pending=incoming.get(next.id)||[];if(queue(next).length+pending.length<4){queue(b).shift();pending.push(item);incoming.set(next.id,pending);}continue;}
  const m=machines.find(v=>near(dest,v,42));if(!m)continue;
  if(m.type){const r=selected(f,m);if(r&&own(r.ingredients,item)&&(m.inputs[item]||0)<P.cap(m)){queue(b).shift();m.inputs[item]=(m.inputs[item]||0)+1;w.factoryDirty=true;}else if(P.acceptFuel(m,item)){queue(b).shift();w.factoryDirty=true;}}
  else if(item==='log'&&m.input<100){queue(b).shift();m.input++;w.factoryDirty=true;}
 }
 for(const b of belts)queue(b).push(...(incoming.get(b.id)||[]));
 for(const m of machines){const b=belts.find(v=>queue(v).length<4&&near(m,v,90)&&!near({x:v.x+dirs[v.dir][0]*64,y:v.y+dirs[v.dir][1]*64},m,40));if(!b)continue;
  const k=m.type?Object.keys(m.outputs).find(k=>m.outputs[k]>0):m.output>0?'plank':null;
  if(k){if(m.type)m.outputs[k]--;else m.output--;queue(b).push(k);w.factoryDirty=true;}
 }
 for(const b of belts)b.buffer=queue(b).length;
}
module.exports={options,list,publicMachine,publicState,build,craft,action,step,flow,sellAll,sell,price,unlocked};
