'use strict';
// Destruction and recovery in the authoritative cooperative simulation.
const D=require('./domain.cjs'),C=require('./catalog.json');
const cap=100,range=224;
function refund(f,p,k,q,x,y){
 if(!Number.isSafeInteger(q)||q<=0)return;
 const n=Math.min(q,Math.max(0,cap-(p.inventory[k]||0)));p.inventory[k]=(p.inventory[k]||0)+n;
 if(n===q)return;
 f.drops??={};const existing=Object.values(f.drops).find(v=>v.kind===k&&v.x===x&&v.y===y);
 if(existing)existing.qty+=q-n;else{const id='drop-'+f.next++;f.drops[id]={id,kind:k,qty:q-n,x,y};}
}
function collect(f,p){for(const d of Object.values(f.drops||{})){
 if(Math.hypot(d.x-p.x,d.y-p.y)>48)continue;
 const n=Math.min(d.qty,Math.max(0,cap-(p.inventory[d.kind]||0)));if(!n)continue;
 p.inventory[d.kind]=(p.inventory[d.kind]||0)+n;d.qty-=n;if(!d.qty)delete f.drops[d.id];
}}
function hit(w,p,c,now){
 const f=w.factory,k=c.machine,ms=w.machines,bs=f.belts;
 const m=typeof k==='string'&&Object.hasOwn(ms,k)?ms[k]:null,b=typeof k==='string'&&Object.hasOwn(bs,k)?bs[k]:null,o=m||b;
 if(!o||Math.hypot(p.x-o.x,p.y-o.y)>range)D.fail(409,'Construção fora de alcance.');
 if(now<(p.nextHit||0))D.fail(409,'Aguarde o próximo golpe.');
 if(m&&m.lock&&m.lock.owner!==Object.keys(w.players).find(id=>w.players[id]===p)&&m.lock.expires>now)D.fail(409,'Construção em uso por outro jogador.');
 if(m?.type==='replantadora'&&Object.values(f.resources).some(r=>r.plantedBy===m.id))D.fail(409,'Colha a árvore antes de desmontar.');
 const type=m?(m.type||'serraria'):(b.type||'esteira'),cost=o.buildCost||(m?(m.type?C.machines[type]?.cost:{log:4,stone:4}):(b.type?C.logistics[type]?.cost:{plank:2}));
 if(!cost)D.fail(409,'Construção incompatível.');
 p.nextHit=now+667;o.hp=Math.max(0,(o.hp??100)-20);
 if(o.hp>0)return m?[k]:[];
 const give=(key,qty)=>refund(f,p,key,qty,o.x,o.y);
 for(const [key,qty] of Object.entries(cost))give(key,qty);
 if(m){if(m.type){for(const store of [m.inputs,m.outputs,m.fuel])for(const [key,qty] of Object.entries(store||{}))give(key,qty);
  for(let slot=0;slot<3;slot++){const tier=m.modules?.[slot]||0;if(tier)give(['capacity','speed','efficiency'][slot]+'_module'+(tier>1?'_'+tier:''),1);}
 }else{give('log',m.input||0);give('plank',m.output||0);}
 delete ms[k];w.revision++;w.lastRemovalRevision=w.revision;
 }else{for(const item of b.items||Array(b.buffer||0).fill('plank'))give(item,1);delete bs[k];}
 return [];
}
module.exports={hit,collect,refund};
