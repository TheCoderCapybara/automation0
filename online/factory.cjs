'use strict';
// Independent cooperative factory rules. No client-supplied inventory or money.
const D=require('./domain.cjs');
const I=require('./industry.cjs'),E=require('./economy.cjs'),L=require('./land.cjs'),N=require('./nature.cjs'),Q=require('./craft.cjs'),B=require('./logistics.cjs'),G=require('./progression.cjs'),Bio=require('./biology.cjs'),Demol=require('./demolition.cjs');
const near=(a,b,r=112)=>(a.x-b.x)**2+(a.y-b.y)**2<=r*r;
const dirs=[[1,0],[0,1],[-1,0],[0,-1]];
const cards=['production','market','renewal'];
const invCap=100;
function init(w,l){
 if(w.factory){w.factory.scenario??=l.scenario;w.factory.economy??=l.economy;w.factory.simulationVersion=w.simulationVersion||1;return;}
 const n=l.maxPlayers;
 w.factory={rulesVersion:2,simulationVersion:w.simulationVersion||1,n,scenario:l.scenario,economy:l.economy,seed:l.seed,random:l.seed,next:1,spawnSerial:0,money:E.startingMoney,day:1,dayTicks:0,spawnTicks:0,resources:{},belts:{},sales:0,levels:{production:0,market:0,renewal:0,tax:0,capacity:0},vote:null,ended:false,sell:{x:w.width/2,y:w.height/2+200}};
 for(const p of Object.values(w.players))p.inventory.stone??=4;
 if(L.current(w)){const start=w.land.sectors[w.land.start];const candidates=start.tiles.filter(t=>Math.hypot(t.tx*64+32-start.spawn_x,t.ty*64+32-start.spawn_y)>=64);candidates.sort((a,b)=>Math.hypot(a.tx+.5-start.cx,a.ty+.5-start.cy)-Math.hypot(b.tx+.5-start.cx,b.ty+.5-start.cy));const t=candidates[0];w.factory.sell={x:t.tx*64+32,y:t.ty*64+32};N.initial(w);}else spawn(w,4*n,true);
}
function rand(f){f.random=(Math.imul(f.random,1664525)+1013904223)>>>0;return f.random/4294967296;}
function all(w){return [...Object.values(w.machines),...Object.values(w.factory.belts),...Object.values(w.factory.resources),w.factory.sell];}
function spawn(w,count,initial=false){
 const f=w.factory;
 for(let i=0;i<count&&Object.keys(f.resources).length<(E.current(f)?((f.economy==='free'?6:4)+2*(f.levels.capacity||0))*f.n:4*f.n);i++){
  for(let a=0;a<50;a++){
   const x=initial?Math.max(40,Math.min(w.width-40,w.width/2+(rand(f)-.5)*680)):40+rand(f)*(w.width-80);
   const y=initial?Math.max(40,Math.min(w.height-40,w.height/2+(rand(f)-.5)*480)):40+rand(f)*(w.height-80);
   const pt={x:Math.round(x),y:Math.round(y)};
   if(all(w).some(o=>near(pt,o,66))||Object.values(w.players).some(o=>near(pt,o,64)))continue;
   const id='resource-'+f.next++;f.spawnSerial??=0;
   const types=['log','stone','log','stone','block_iron','log','block_copper','stone','block_coal','log','banana','stone','carrot','wheat','cotton'];
   if(f.scenario==='forest')types.push('log','log','log');if(f.scenario==='stone'||f.scenario==='highlands')types.push('stone','block_iron','block_copper');if(f.scenario==='fertile')types.push('banana','carrot','wheat','cotton');
   f.resources[id]={id,...pt,kind:types[f.spawnSerial++%types.length]};break;
  }
 }
}
const tax=E.tax;
function sale(f,q){return I.sell(f,'plank',q);}
function publicState(w,id,now,knownLandRevision=-1){
 const f=w.factory;if(!f)return null;
 return {simulationVersion:w.simulationVersion||1,landRevision:w.land?.revision||0,land:(!L.current(w)||knownLandRevision!==w.land.revision)?L.publicLand(w):null,rulesVersion:f.rulesVersion||1,day:f.day,seconds:Math.max(0,Math.ceil((1200-f.dayTicks)/10)),money:f.money,tax:tax(f),sales:f.sales,ended:f.ended,goalReached:!!f.goalReached,levels:f.levels,resources:Object.values(f.resources),belts:Object.values(f.belts),drops:Object.values(f.drops||{}),sell:f.sell,...I.publicState(f,w.players[id]),...(L.current(w)?{...Q.publicState(f,w.players[id]),upgradeLabels:G.labels}:{}),vote:f.vote?{...D.publicVote(f.vote,now),selected:f.vote.ballots[id]?.index??-1,ownConfirmed:!!f.vote.ballots[id]?.confirmed,canVote:f.vote.eligible.includes(id)}:null};
}
function finishVote(f,now){
 if(!f.vote)return false;
 const winner=D.closeVote(f.vote,now);
 if(winner===null)return false;
 f.levels[winner]=(f.levels[winner]||0)+1;f.vote=null;return true;
}
function advance(w,ticks,active,now){
 const f=w.factory;if(!f)return ticks;
 if(f.ended)return 0;
 if(f.vote){finishVote(f,now);return 0;}
 if(!active.length||ticks<=0)return 0;
 for(const [,p] of active)Demol.collect(f,p);
 const usable=Math.min(ticks,1200-f.dayTicks);
 const Stats=require('./stats.cjs');Stats.record(w,active,false);
 if(L.current(w)){
  const changed=new Set();for(let t=0;t<usable;t++){f.dayTicks++;f.spawnTicks++;N.advance(w,1);for(const [,p] of active)Q.advance(f,p,1);for(const id of I.step(w,1))changed.add(id);I.flow(w);Stats.record(w,active,false);}
  w.productionDirty=[...changed];
 }else{
  f.dayTicks+=usable;f.spawnTicks+=usable;if(f.spawnTicks>=Math.max(20,80-10*f.levels.renewal)){f.spawnTicks=0;spawn(w,f.n);}
  for(let t=0;t<usable;t++)if((w.tick+t)%5===0)I.flow(w);
 }
 if(f.dayTicks>=1200){
  Stats.record(w,active,true);
  const due=tax(f);
  if(f.money<due){f.ended=true;return usable;}
  f.money-=due;f.day++;f.dayTicks=0;
  const next=I.options(f);const choices=L.current(w)?G.choices(f,()=>rand(f)):(E.current(f)?['production','capacity',(f.levels.tax||0)<8?'tax':'renewal']:[...cards]);if(!L.current(w)&&next.length)choices.splice(Math.floor(rand(f)*choices.length),1,next[Math.floor(rand(f)*next.length)]);for(let i=choices.length-1;i>0;i--){const j=Math.floor(rand(f)*(i+1));[choices[i],choices[j]]=[choices[j],choices[i]];}
  f.vote={day:f.day,choices,eligible:active.map(([id])=>id),ballots:{},deadline:now+D.VOTE_MS,winner:null};
 }
 return usable;
}
function apply(w,id,p,c,now){
 const f=w.factory;
 if(!f)D.fail(409,'Mundo incompatível.');
 if(c.kind==='vote'){
  if(!f.vote)D.fail(409,'Nenhuma votação aberta.');
  const index=D.requireInt(c.qty,0,2),old=f.vote.ballots[id];
  D.cast(f.vote,id,index,old?.index===index,now);finishVote(f,now);return [];
 }
 if(f.ended)D.fail(409,'Expedição encerrada por falta de imposto.');
 if(f.vote)D.fail(409,'Aguarde a votação diária.');
 if(c.kind==='build_industry')return I.build(w,p,c);
 if(c.kind==='build_logistics'){if(!L.current(w))D.fail(409,'Mundo legado.');B.build(w,p,c,I.unlocked);return [];}
 if(L.current(w)&&c.kind==='build_saw')return I.build(w,p,{...c,machine:'serraria'});
 if(L.current(w)&&c.kind==='build_belt'){B.build(w,p,{...c,machine:'esteira'},I.unlocked);return [];}
 if(c.kind==='craft_industry'){if(L.current(w))D.fail(409,'Use a fila de fabricação.');I.craft(w,p,c.machine);return [];}
 if(c.kind==='craft_enqueue'){if(!L.current(w))D.fail(409,'Mundo legado.');Q.enqueue(f,p,c.machine,c.qty);return [];}
 if(c.kind==='craft_cancel'){if(!L.current(w))D.fail(409,'Mundo legado.');Q.cancel(p,c.qty,f);return [];}
 if(c.kind==='sell_all'){I.sellAll(w,p,c.machine,c.qty);return [];}
 if(c.kind==='tame'){if(!L.current(w))D.fail(409,'Mundo legado.');Bio.tame(w,p,c.machine);return [];}
 if(c.kind==='buy_land'){L.buy(w,c.qty);return [];}
 if(c.kind==='build_bridge'){L.bridge(w,p,c.dx,c.dy);return [];}
 if(c.kind==='demolish')return Demol.hit(w,p,c,now);
 if(c.kind==='gather'){
  if(L.current(w)){N.gather(w,p,c.machine,now);return [];}
  if(typeof c.machine!=='string')D.fail(400,'Alvo inválido.');
  const r=f.resources[c.machine];
  if(!Object.hasOwn(f.resources,c.machine)||!r||!near(p,r))D.fail(409,'Recurso fora de alcance.');
  const q=Math.min(3,invCap-(p.inventory[r.kind]||0));
  if(q<=0)D.fail(409,'Inventário cheio.');
  p.inventory[r.kind]=(p.inventory[r.kind]||0)+q;delete f.resources[r.id];return [];
 }
 if(c.kind==='sell'){
  if(!near(p,f.sell,150))D.fail(409,'Aproxime-se da caixa de venda.');
  const q=D.requireInt(c.qty,1,100);
  if(p.inventory.plank<q)D.fail(409,'Tábuas insuficientes.');
  p.inventory.plank-=q;sale(f,q);return [];
 }
 if(c.kind==='build_saw'||c.kind==='build_belt'){
  if(!Number.isFinite(c.dx)||!Number.isFinite(c.dy))D.fail(400,'Posição inválida.');
  const pt=L.center(w,c.dx,c.dy);
  if((L.current(w)?!L.onLand(w,pt.x,pt.y,30):pt.x<48||pt.y<48||pt.x>w.width-48||pt.y>w.height-48)||!near(p,pt,L.current(w)?224:180))D.fail(409,'Construção fora de alcance.');
  if(all(w).some(o=>near(pt,o,58))||Object.values(w.players).some(o=>near(pt,o,48)))D.fail(409,'Espaço ocupado.');
  const saw=c.kind==='build_saw';
  if(Object.keys(w.machines).length+Object.keys(f.belts).length>=96)D.fail(409,'Limite de construções da versão cooperativa.');
  const cost=saw?{log:4,stone:4}:{plank:2};
  const dir=saw?0:D.requireInt(c.qty,0,3);
  const item=saw?'serraria':'esteira';
  if((p.inventory[item]||0)>0)p.inventory[item]--;
  else {if(L.current(w))D.fail(409,'Fabrique a construção primeiro.');for(const [k,v] of Object.entries(cost))if((p.inventory[k]||0)<v)D.fail(409,'Materiais insuficientes.');
  for(const [k,v] of Object.entries(cost))p.inventory[k]-=v;}
  const key=(saw?'saw-':'belt-')+f.next++;
  if(saw){w.machines[key]={id:key,...pt,input:0,output:0,progress:0,lock:null};return [key];}
  f.belts[key]={id:key,...pt,dir,buffer:0};return [];
 }
 if(c.kind==='rotate'){
  const b=f.belts[c.machine];if(!Object.hasOwn(f.belts,c.machine)||!b||!near(p,b))D.fail(409,'Esteira fora de alcance.');
  b.dir=(b.dir+1)%4;return [];
 }
 D.fail(400,'Comando desconhecido.');
}
const kinds=['vote','gather','sell','build_saw','build_belt','rotate','build_industry','craft_industry','sell_all','buy_land','build_bridge','craft_enqueue','craft_cancel','build_logistics','tame','demolish'];
module.exports={init,advance,apply,publicState,kinds,tax};
