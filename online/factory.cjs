'use strict';
// Independent cooperative factory rules. No client-supplied inventory or money.
const D=require('./domain.cjs');
const near=(a,b,r=112)=>(a.x-b.x)**2+(a.y-b.y)**2<=r*r;
const dirs=[[1,0],[0,1],[-1,0],[0,-1]];
const cards=['production','market','renewal'];
const invCap=100;
function init(w,l){
 if(w.factory)return;
 const n=l.maxPlayers;
 w.factory={n,seed:l.seed,random:l.seed,next:1,spawnSerial:0,money:15*n,day:1,dayTicks:0,spawnTicks:0,resources:{},belts:{},sales:0,levels:{production:0,market:0,renewal:0},vote:null,ended:false,sell:{x:w.width/2,y:w.height/2+200}};
 for(const p of Object.values(w.players))p.inventory.stone??=4;
 spawn(w,4*n,true);
}
function rand(f){f.random=(Math.imul(f.random,1664525)+1013904223)>>>0;return f.random/4294967296;}
function all(w){return [...Object.values(w.machines),...Object.values(w.factory.belts),...Object.values(w.factory.resources),w.factory.sell];}
function spawn(w,count,initial=false){
 const f=w.factory;
 for(let i=0;i<count&&Object.keys(f.resources).length<4*f.n;i++){
  for(let a=0;a<50;a++){
   const x=initial?Math.max(40,Math.min(w.width-40,w.width/2+(rand(f)-.5)*680)):40+rand(f)*(w.width-80);
   const y=initial?Math.max(40,Math.min(w.height-40,w.height/2+(rand(f)-.5)*480)):40+rand(f)*(w.height-80);
   const pt={x:Math.round(x),y:Math.round(y)};
   if(all(w).some(o=>near(pt,o,66))||Object.values(w.players).some(o=>near(pt,o,64)))continue;
   const id='resource-'+f.next++;f.spawnSerial??=0;
   f.resources[id]={id,...pt,kind:f.spawnSerial++%2===0?'log':'stone'};break;
  }
 }
}
function tax(f){return Math.min(1000000,Math.ceil(15*f.n*Math.pow(1.42,f.day-1)));}
function sale(f,q){f.money+=q*(3+f.levels.market);f.sales+=q;}
function publicState(w,id,now){
 const f=w.factory;if(!f)return null;
 return {day:f.day,seconds:Math.max(0,Math.ceil((1200-f.dayTicks)/10)),money:f.money,tax:tax(f),sales:f.sales,ended:f.ended,levels:f.levels,resources:Object.values(f.resources),belts:Object.values(f.belts),sell:f.sell,vote:f.vote?{...D.publicVote(f.vote,now),selected:f.vote.ballots[id]?.index??-1,ownConfirmed:!!f.vote.ballots[id]?.confirmed}:null};
}
function finishVote(f,now){
 if(!f.vote)return false;
 const winner=D.closeVote(f.vote,now);
 if(winner===null)return false;
 f.levels[winner]++;f.vote=null;return true;
}
function advance(w,ticks,active,now){
 const f=w.factory;if(!f)return ticks;
 if(f.ended)return 0;
 if(f.vote){finishVote(f,now);return 0;}
 if(!active.length||ticks<=0)return 0;
 const usable=Math.min(ticks,1200-f.dayTicks);
 f.dayTicks+=usable;f.spawnTicks+=usable;
 if(f.spawnTicks>=Math.max(20,80-10*f.levels.renewal)){f.spawnTicks=0;spawn(w,f.n);}
 // Stable staged flow: an item advances at most one belt per simulation step.
 for(let t=0;t<usable;t++){
  if((w.tick+t)%5!==0)continue;
  const belts=Object.values(f.belts);
  const ready=belts.filter(b=>b.buffer>0);
  const reserved=new Map();
  for(const b of ready){
   const [dx,dy]=dirs[b.dir],dest={x:b.x+dx*64,y:b.y+dy*64};
   if(near(dest,f.sell,42)){b.buffer--;sale(f,1);continue;}
   const next=belts.find(v=>v!==b&&near(dest,v,20));
   if(next&&next.buffer+(reserved.get(next.id)||0)<4){b.buffer--;reserved.set(next.id,(reserved.get(next.id)||0)+1);}
  }
  for(const b of belts)b.buffer+=reserved.get(b.id)||0;
  for(const m of Object.values(w.machines)){
   const b=belts.find(v=>v.buffer<4&&near(m,v,90)&&!near({x:v.x+dirs[v.dir][0]*64,y:v.y+dirs[v.dir][1]*64},m,40));
   if(b&&m.output>0){m.output--;b.buffer++;w.factoryDirty=true;}
  }
 }
 if(f.dayTicks>=1200){
  const due=tax(f);
  if(f.money<due){f.ended=true;return usable;}
  f.money-=due;f.day++;f.dayTicks=0;
  const choices=[...cards];for(let i=choices.length-1;i>0;i--){const j=Math.floor(rand(f)*(i+1));[choices[i],choices[j]]=[choices[j],choices[i]];}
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
 if(c.kind==='gather'){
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
  const pt={x:Math.round(c.dx/64)*64,y:Math.round(c.dy/64)*64};
  if(pt.x<48||pt.y<48||pt.x>w.width-48||pt.y>w.height-48||!near(p,pt,180))D.fail(409,'Construção fora de alcance.');
  if(all(w).some(o=>near(pt,o,58))||Object.values(w.players).some(o=>near(pt,o,48)))D.fail(409,'Espaço ocupado.');
  const saw=c.kind==='build_saw';
  if(Object.keys(w.machines).length+Object.keys(f.belts).length>=96)D.fail(409,'Limite de construções da versão cooperativa.');
  const cost=saw?{log:4,stone:4}:{plank:2};
  const dir=saw?0:D.requireInt(c.qty,0,3);
  for(const [k,v] of Object.entries(cost))if((p.inventory[k]||0)<v)D.fail(409,'Materiais insuficientes.');
  for(const [k,v] of Object.entries(cost))p.inventory[k]-=v;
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
const kinds=['vote','gather','sell','build_saw','build_belt','rotate'];
module.exports={init,advance,apply,publicState,kinds,tax};
