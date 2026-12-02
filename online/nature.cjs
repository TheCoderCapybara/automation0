'use strict';
// Natural resource rules ported from obj_spawner and the resource object events.
const D=require('./domain.cjs'),L=require('./land.cjs');
const speeds={standard:1,forest:1.25,stone:.8,mineral:.8,plants:1.15,fauna:1,fertile:1.1,highlands:.95};
const hp={log:100,stone:100,branch:40,pebble:40,block_iron:60,block_copper:60,block_coal:40,banana:40,carrot:40,wheat:40,cotton:40,cow:100,chicken:40,pig:80,monkey:40,jazida:200};
const yields={branch:{log:2},pebble:{stone:2},block_iron:{ore_iron:2},block_copper:{ore_copper:2},block_coal:{ore_coal:2},banana:{banana:3},carrot:{carrot:3},wheat:{wheat:3},cotton:{cotton:3},cow:{meat:3,leather:1},chicken:{meat:1,feather:2,egg:1},pig:{meat:3}};
const weight=r=>r.kind==='jazida'?2:1;
const count=(f,s)=>Object.values(f.resources).filter(r=>r.sector===s.id&&!r.plantedBy).reduce((n,r)=>n+weight(r),0);
const reserves={forest:.7,stone:1.5,mineral:1.5,fertile:.8,highlands:1.25};
const rand=f=>{f.random=(Math.imul(f.random,1664525)+1013904223)>>>0;return f.random/4294967296;};
const cap=f=>((f.economy==='free'?6:4)+2*(f.levels.capacity||0))*f.n;
function pool(f,s){const b=s.biome,a=[];if(b==='mixed'||b==='forest'){a.push('log');if(f.levels.animals)a.push('branch');}if(b==='mixed'||b==='mineral'){a.push('stone');if(f.levels.animals)a.push('pebble');if(f.levels.small_ores)a.push('block_iron','block_copper','block_coal');}if(b==='mixed'||b==='plants'){if(f.levels.animals)a.push('banana');if(f.levels.plants)a.push('carrot','wheat','cotton');}if((b==='mixed'||b==='fauna')&&f.levels.animals)a.push('monkey','cow','chicken','pig');return a;}
function spawn(w,s,kind){const f=w.factory;if(count(f,s)+(kind==='jazida'?2:1)>cap(f))return false;
 const all=[...Object.values(w.machines),...Object.values(f.belts),...Object.values(f.resources),...Object.values(w.players),f.sell];for(let attempt=0;attempt<50;attempt++){const t=s.tiles[Math.floor(rand(f)*s.tiles.length)],x=t.tx*64+32,y=t.ty*64+32;if(!L.onLand(w,x,y,16)||all.some(v=>Math.hypot(v.x-x,v.y-y)<80))continue;const id='resource-'+f.next++;f.resources[id]={id,x,y,kind,sector:s.id,hp:hp[kind]||100,hpMax:hp[kind]||100};if(kind==='jazida'){const r=f.resources[id];r.blockType=['block_iron','block_copper','block_coal'][Math.floor(rand(f)*3)];r.reserve=r.reserveMax=Math.round(150*(reserves[s.biome==='mixed'?f.scenario:s.biome]||1));}return true;}return false;}
function initial(w){const f=w.factory,s=w.land.sectors[w.land.start],trees=f.scenario==='forest'?3:f.scenario==='stone'?1:2;for(let j=0;j<trees*f.n;j++)spawn(w,s,'log');for(let j=0;j<(4-trees)*f.n;j++)spawn(w,s,'stone');}
function advance(w,ticks){const f=w.factory;for(const s of w.land.sectors){if(!s.owned)continue;const existing=Object.values(f.resources).filter(r=>r.sector===s.id);if(count(f,s)>=cap(f)){s.spawnTicks=0;continue;}const a=pool(f,s);if(!a.length)continue;const interval=(80+160*Math.min(1,count(f,s)/cap(f)))/(speeds[s.biome==='mixed'?f.scenario:s.biome]||1)/(1+.2*(f.levels.spec_renewal||0));s.spawnTicks+=ticks;if(s.spawnTicks<interval)continue;s.spawnTicks=0;
 for(let j=0;j<f.n;j++){const counts=a.map(k=>Object.values(f.resources).filter(r=>r.sector===s.id&&r.kind===k).length);let best=s.cursor%a.length;for(let q=1;q<a.length;q++){const z=(s.cursor+q)%a.length;if(counts[z]<counts[best])best=z;}s.cursor=(best+1)%a.length;let kind=a[best];const rare=f.levels.mining&&['mixed','mineral'].includes(s.biome)&&cap(f)-count(f,s)>=4&&!Object.values(f.resources).some(r=>r.sector===s.id&&r.kind==='jazida');s.sinceDeposit??=0;if(rare&&(s.sinceDeposit>=3||rand(f)<.25))kind='jazida';if(!spawn(w,s,kind))break;if(kind==='jazida')s.sinceDeposit=0;else if(f.levels.mining)s.sinceDeposit++;}
 }}
function gather(w,p,id,now){const f=w.factory,r=typeof id==='string'&&Object.hasOwn(f.resources,id)?f.resources[id]:null;if(!r||Math.hypot(p.x-r.x,p.y-r.y)>224)D.fail(409,'Recurso fora de alcance.');if(now<(p.nextHit||0))D.fail(409,'Aguarde o próximo golpe.');const kind=r.kind==='branch'?'log':r.kind==='pebble'?'stone':r.kind;
 if(r.kind==='monkey'){if((p.inventory.banana||0)<1)D.fail(409,'Use uma banana para recrutar o macaco.');if((p.inventory.monkey||0)>=100)D.fail(409,'Inventário cheio.');p.inventory.banana--;p.inventory.monkey=(p.inventory.monkey||0)+1;delete f.resources[id];p.nextHit=now+667;return;}
 const damage=20*(1+.1*(f.levels.harvest||0)),next=r.hp-damage;
 if(next<=0){const loot=r.kind==='log'?{log:3+Math.floor(rand(f)*3)}:r.kind==='stone'?{stone:2+Math.floor(rand(f)*2)}:r.kind==='jazida'?{[r.blockType]:1}:yields[r.kind]||{[kind]:1};if(Object.entries(loot).some(([k,q])=>(p.inventory[k]||0)+q>100))D.fail(409,'Inventário cheio.');for(const [k,q] of Object.entries(loot))p.inventory[k]=(p.inventory[k]||0)+q;if(r.kind==='jazida'&&--r.reserve>0)r.hp=r.hpMax;else delete f.resources[id];}else r.hp=next;p.nextHit=now+667;
}
function workerLoot(kind){return kind==='log'?{log:4}:kind==='stone'?{stone:2}:yields[kind]||{};}
module.exports={initial,advance,gather,cap,pool,spawn,workerLoot};
