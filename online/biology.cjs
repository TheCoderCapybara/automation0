'use strict';
// Local GML food durations, worker hit cadence and pen output; no production without animals.
const D=require('./domain.cjs'),N=require('./nature.cjs'),G=require('./progression.cjs'),P=require('./power.cjs');
const animals=['cow','chicken','pig'],workerFoods={banana:180,carrot:180,wheat:180,bread:280,meal:480},penFoods={wheat:150,carrot:150,animal_feed:300};
const isBio=m=>m.type==='cabana_extracao'||m.type==='curral';
const foods=m=>m.type==='cabana_extracao'?workerFoods:penFoods;
const count=(o,k)=>o[k]||0;
const tool=(f,m)=>!!f.levels.monkey_tools&&count(m.inputs,'monkey_tool')>0;
const workerLimit=f=>f.levels.monkey_mastery?5:3;
function insert(f,m,src,k,limit){const q=Math.min(count(src,k),Math.max(0,limit-count(m.inputs,k)));if(q){src[k]-=q;m.inputs[k]=count(m.inputs,k)+q;}return q;}
function insertAll(f,m,p){if(m.type==='cabana_extracao'){insert(f,m,p.inventory,'monkey',workerLimit(f));if(f.levels.monkey_tools)insert(f,m,p.inventory,'monkey_tool',1);}else if(!animals.some(k=>count(m.inputs,k)))for(const k of animals)if(insert(f,m,p.inventory,k,1))break;}
function feed(m,p){const map=foods(m);const current=Object.keys(m.fuel).find(k=>m.fuel[k]>0);const k=current||Object.keys(map).filter(k=>count(p.inventory,k)>0).sort((a,b)=>map[b]-map[a])[0];if(!k||!Object.hasOwn(map,k)||!count(p.inventory,k))D.fail(409,'Sem alimento adequado.');const q=Math.min(50-count(m.fuel,k),count(p.inventory,k));if(q<=0)D.fail(409,'Espaço de alimento cheio.');p.inventory[k]-=q;m.fuel[k]=count(m.fuel,k)+q;}
function accept(f,m,k){if(Object.hasOwn(foods(m),k)){if(Object.keys(m.fuel).some(q=>q!==k&&m.fuel[q]>0)||count(m.fuel,k)>=50)return false;m.fuel[k]=count(m.fuel,k)+1;return true;}let cap=0;if(m.type==='cabana_extracao'){if(k==='monkey')cap=workerLimit(f);if(k==='monkey_tool'&&f.levels.monkey_tools)cap=1;}else if(animals.includes(k)&&!animals.some(q=>count(m.inputs,q)))cap=1;if(!cap||count(m.inputs,k)>=cap)return false;m.inputs[k]=count(m.inputs,k)+1;return true;}
function eat(f,m,workers){const map=foods(m);if(m.fuelCredit<=0){const k=Object.keys(map).find(k=>count(m.fuel,k)>0);if(!k)return false;m.fuel[k]--;m.fuelCredit=map[k];}m.fuelCredit=Math.max(0,m.fuelCredit-workers/G.factor(f,'spec_eff_fauna',.25));return true;}
function room(m,loot){return Object.entries(loot).every(([k,q])=>count(m.outputs,k)+q<=P.cap(m));}
function put(m,loot){for(const [k,q] of Object.entries(loot))m.outputs[k]=count(m.outputs,k)+q;}
function range(m,r){const left=(Math.floor(m.x/64)-2)*64,top=(Math.floor(m.y/64)-2)*64;return r.x>=left&&r.x<left+256&&r.y>=top&&r.y<top+256;}
function step(w,m){const f=w.factory;
 if(m.type==='curral'){const species=animals.find(k=>count(m.inputs,k));if(!species){m.progress=0;return;}if(m.species!==species){m.species=species;m.progress=0;}const loot=species==='cow'?{milk:1}:species==='chicken'?{egg:1,feather:1}:{meat:2};const duration=species==='cow'?200:species==='chicken'?150:300;if(!room(m,loot)||!eat(f,m,1))return;m.progress+=G.factor(f,'spec_speed_fauna',.25);if(m.progress>=duration){m.progress=0;put(m,loot);}return;}
 const workers=Math.min(workerLimit(f),count(m.inputs,'monkey'));if(!workers)return;
 const candidates=Object.values(f.resources).filter(r=>r.hp>0&&range(m,r)&&!animals.includes(r.kind)&&r.kind!=='monkey'&&r.kind!=='jazida'&&(r.kind!=='log'&&r.kind!=='stone'||tool(f,m))&&room(m,N.workerLoot(r.kind))).sort((a,b)=>Math.hypot(a.x-m.x,a.y-m.y)-Math.hypot(b.x-m.x,b.y-m.y));
 m.workerClocks??={};const targets=candidates.slice(0,workers);for(const k of Object.keys(m.workerClocks))if(!targets.some(r=>r.id===k))delete m.workerClocks[k];if(!targets.length||!eat(f,m,targets.length))return;
 const interval=80/6*(tool(f,m)?.75:1)*(f.levels.monkey_mastery?.8:1);
 for(const r of targets){if(!Object.hasOwn(f.resources,r.id)||!room(m,N.workerLoot(r.kind)))continue;m.workerClocks[r.id]=(m.workerClocks[r.id]||0)+G.factor(f,'spec_speed_fauna',.25);if(m.workerClocks[r.id]<interval)continue;m.workerClocks[r.id]=0;r.hp-=20*G.factor(f,'harvest',.1);if(r.hp<=0){put(m,N.workerLoot(r.kind));delete f.resources[r.id];delete m.workerClocks[r.id];}}
 for(const k of Object.keys(m.workerClocks))if(!Object.hasOwn(f.resources,k))delete m.workerClocks[k];
}
function tame(w,p,id){const r=typeof id==='string'&&Object.hasOwn(w.factory.resources,id)?w.factory.resources[id]:null;if(!r||!animals.includes(r.kind)||!w.factory.levels.husbandry||Math.hypot(p.x-r.x,p.y-r.y)>224)D.fail(409,'Animal indisponível para domesticação.');if(count(p.inventory,'wheat')<1||count(p.inventory,r.kind)>=100)D.fail(409,'Use trigo e tenha espaço no inventário.');p.inventory.wheat--;p.inventory[r.kind]=count(p.inventory,r.kind)+1;delete w.factory.resources[id];}
module.exports={isBio,insertAll,feed,accept,step,tame};
