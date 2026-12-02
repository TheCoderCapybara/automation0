'use strict';
// Natural resource rules ported from obj_spawner and the resource object events.
const D=require('./domain.cjs'),L=require('./land.cjs');
const speeds={standard:1,forest:1.25,stone:.8,mineral:.8,plants:1.15,fauna:1,fertile:1.1,highlands:.95};
const hp={log:100,stone:100,branch:100,pebble:100,block_iron:100,block_copper:100,block_coal:100,banana:100,carrot:100,wheat:100,cotton:100,cow:100,chicken:100,pig:100,monkey:100};
const rand=f=>{f.random=(Math.imul(f.random,1664525)+1013904223)>>>0;return f.random/4294967296;};
const cap=f=>((f.economy==='free'?6:4)+2*(f.levels.capacity||0))*f.n;
function pool(f,s){const b=s.biome,a=[];if(b==='mixed'||b==='forest'){a.push('log');if(f.levels.animals)a.push('branch');}if(b==='mixed'||b==='mineral'){a.push('stone');if(f.levels.animals)a.push('pebble');if(f.levels.small_ores)a.push('block_iron','block_copper','block_coal');}if(b==='mixed'||b==='plants'){if(f.levels.animals)a.push('banana');if(f.levels.plants)a.push('carrot','wheat','cotton');}if((b==='mixed'||b==='fauna')&&f.levels.animals)a.push('monkey','cow','chicken','pig');return a;}
function spawn(w,s,kind){const f=w.factory;if(Object.values(f.resources).filter(r=>r.sector===s.id).length>=cap(f))return false;
 const all=[...Object.values(w.machines),...Object.values(f.belts),...Object.values(f.resources),...Object.values(w.players),f.sell];for(let attempt=0;attempt<50;attempt++){const t=s.tiles[Math.floor(rand(f)*s.tiles.length)],x=t.tx*64+32,y=t.ty*64+32;if(!L.onLand(w,x,y,16)||all.some(v=>Math.hypot(v.x-x,v.y-y)<80))continue;const id='resource-'+f.next++;f.resources[id]={id,x,y,kind,sector:s.id,hp:hp[kind]||100,hpMax:hp[kind]||100};return true;}return false;}
function initial(w){const f=w.factory,s=w.land.sectors[w.land.start],trees=f.scenario==='forest'?3:f.scenario==='stone'?1:2;for(let j=0;j<trees*f.n;j++)spawn(w,s,'log');for(let j=0;j<(4-trees)*f.n;j++)spawn(w,s,'stone');}
function advance(w,ticks){const f=w.factory;for(const s of w.land.sectors){if(!s.owned)continue;const existing=Object.values(f.resources).filter(r=>r.sector===s.id);if(existing.length>=cap(f)){s.spawnTicks=0;continue;}const a=pool(f,s);if(!a.length)continue;const interval=(80+160*Math.min(1,existing.length/cap(f)))/(speeds[s.biome==='mixed'?f.scenario:s.biome]||1)/(1+.2*(f.levels.spec_renewal||0));s.spawnTicks+=ticks;if(s.spawnTicks<interval)continue;s.spawnTicks=0;
 for(let j=0;j<f.n;j++){const counts=a.map(k=>Object.values(f.resources).filter(r=>r.sector===s.id&&r.kind===k).length);let best=s.cursor%a.length;for(let q=1;q<a.length;q++){const z=(s.cursor+q)%a.length;if(counts[z]<counts[best])best=z;}s.cursor=(best+1)%a.length;if(!spawn(w,s,a[best]))break;}
 }}
function gather(w,p,id,now){const f=w.factory,r=typeof id==='string'&&Object.hasOwn(f.resources,id)?f.resources[id]:null;if(!r||Math.hypot(p.x-r.x,p.y-r.y)>224)D.fail(409,'Recurso fora de alcance.');if(now<(p.nextHit||0))D.fail(409,'Aguarde o próximo golpe.');const kind=r.kind==='branch'?'log':r.kind==='pebble'?'stone':r.kind;
 if(r.kind==='monkey'){if((p.inventory.banana||0)<1)D.fail(409,'Use uma banana para recrutar o macaco.');if((p.inventory.monkey||0)>=100)D.fail(409,'Inventário cheio.');p.inventory.banana--;p.inventory.monkey=(p.inventory.monkey||0)+1;delete f.resources[id];p.nextHit=now+667;return;}
 const damage=20*(1+.1*(f.levels.harvest||0)),next=r.hp-damage;
 if(next<=0){const q=r.kind==='log'?3+Math.floor(rand(f)*3):r.kind==='stone'?2+Math.floor(rand(f)*2):1;if((p.inventory[kind]||0)+q>100)D.fail(409,'Inventário cheio.');p.inventory[kind]=(p.inventory[kind]||0)+q;delete f.resources[id];}else r.hp=next;p.nextHit=now+667;
}
module.exports={initial,advance,gather,cap,pool};
