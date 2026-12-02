'use strict';
// Directional, staged conveyor transport for archipelago worlds.
// Each tile holds one item. Incoming items are not forwarded in the same tick.
const D=require('./domain.cjs'),C=require('./catalog.json'),L=require('./land.cjs');
const dirs=[[1,0],[0,1],[-1,0],[0,-1]],own=(o,k)=>typeof k==='string'&&Object.hasOwn(o,k);
const same=(a,b)=>Math.abs(a.x-b.x)<2&&Math.abs(a.y-b.y)<2;
const step=(a,d)=>({x:a.x+dirs[d][0]*64,y:a.y+dirs[d][1]*64});
const back=(a,d)=>step(a,(d+2)%4);
const outputs=b=>b.type==='esteira_direita'?[(b.dir+1)%4]:b.type==='esteira_esquerda'?[(b.dir+3)%4]:b.type==='divisor'?[b.dir,(b.dir+1)%4]:[b.dir];
const inputs=b=>b.type==='unificador'?[b.dir,(b.dir+3)%4]:[b.dir];
const speed=b=>b.type==='esteira_expressa'?3:b.type==='esteira_rapida'?2:1;
function build(w,p,c,unlocked){const f=w.factory,k=c.machine;if(!own(C.logistics,k)||!unlocked(f,k))D.fail(409,'Logística não desbloqueada.');if(!Number.isFinite(c.dx)||!Number.isFinite(c.dy))D.fail(400,'Posição inválida.');const pt=L.center(w,c.dx,c.dy),dir=D.requireInt(c.qty,0,3);
 if(!L.onLand(w,pt.x,pt.y,24)||Math.hypot(p.x-pt.x,p.y-pt.y)>224)D.fail(409,'Construção fora de alcance.');
 const all=[...Object.values(w.machines),...Object.values(f.belts),...Object.values(f.resources),f.sell];if(all.some(o=>Math.hypot(pt.x-o.x,pt.y-o.y)<58)||Object.values(w.players).some(o=>Math.hypot(pt.x-o.x,pt.y-o.y)<48))D.fail(409,'Espaço ocupado.');if(Object.keys(f.belts).length+Object.keys(w.machines).length>=800)D.fail(409,'Limite de construções da sala.');
 if((p.inventory[k]||0)<1)D.fail(409,'Fabrique a construção primeiro.');p.inventory[k]--;const id='belt-'+f.next++;f.belts[id]={id,type:k,...pt,dir,items:[],buffer:0,progress:0,route:0};
}
function flow(w,api){const f=w.factory,bs=Object.values(f.belts),ms=Object.values(w.machines),occupied=new Set(),incoming=new Map();
 for(const b of bs){b.type??='esteira';b.items??=Array(b.buffer||0).fill('plank');b.progress??=0;b.route??=0;if(b.items.length)b.progress=Math.min(1,b.progress+.1*speed(b)*(1+.15*(f.levels.belts||0))*(1+.25*(f.levels.spec_speed_logistics||0)));else b.progress=0;if(b.items.length)occupied.add(b.id);}
 for(const b of bs){if(!b.items.length||b.progress<1)continue;const item=b.items[0],ds=outputs(b);for(let j=0;j<ds.length;j++){const ri=(b.route+j)%ds.length,dir=ds[ri],dst=step(b,dir);let moved=false;
 const next=bs.find(v=>same(v,dst));if(next){if(!occupied.has(next.id)&&!incoming.has(next.id)&&inputs(next).includes(dir)){incoming.set(next.id,item);moved=true;}}
 else if(same(dst,f.sell))moved=api.sell(f,item,1,true);
 else{const m=ms.find(v=>same(v,dst));if(m&&(m.dir??0)===dir)moved=api.receive(w,m,item);}
 if(moved){b.items.shift();b.progress=0;b.route=(ri+1)%ds.length;break;}}}
 for(const [id,item] of incoming)f.belts[id].items.push(item);
 for(const m of ms){const dir=m.dir??0,dst=step(m,dir),b=bs.find(v=>same(v,dst)&&inputs(v).includes(dir));if(!b||occupied.has(b.id)||b.items.length)continue;const item=api.takeSupply(m);if(item){b.items.push(item);w.factoryDirty=true;}}
 for(const b of bs)b.buffer=b.items.length;
}
module.exports={build,flow,outputs,inputs};
