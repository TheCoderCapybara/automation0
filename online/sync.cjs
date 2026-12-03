'use strict';
// Authoritative synchronization sandbox, deliberately separate from the GML factory.
// All methods execute inside the server's SQLite transaction.
const D=require('./domain.cjs');
const F=require('./factory.cjs');
const I=require('./industry.cjs'),E=require('./economy.cjs'),L=require('./land.cjs');
const LEASE_MS=8000, LIVE_MS=12000, TICK_MS=100, HISTORY=128;
const fail=D.fail;
const own=(o,k)=>Object.prototype.hasOwnProperty.call(o,k);
const copy=x=>JSON.parse(JSON.stringify(x));
function start(l,id,now,simulationVersion=2){
 if(l.host!==id||l.phase!=='lobby')fail(403,'Somente o anfitrião pode iniciar.');
 // Public visibility is authorized at the server boundary, not by client data.
 l.members=D.activeMembers(l,now);
 const n=l.maxPlayers,land=simulationVersion===2?L.create(l.seed,n):null,width=land?land.width*64:Math.ceil(1024*Math.sqrt(n)),height=land?land.height*64:Math.ceil(576*Math.sqrt(n));
 const w={version:1,simulationVersion,revision:0,tick:0,lastTick:now,width,height,players:{},machines:{},history:[]};if(land)w.land=land;
 const start=land?.sectors[land.start];l.members.forEach((m,i)=>{w.players[m.id]={x:start?start.spawn_x-20+i*13:width/2-70+i*40,y:start?start.spawn_y:height/2+110,inventory:{log:6,plank:0},seen:0,connection:null,lastSeq:0,lastResult:null};});
 if(!land)for(let i=0;i<n;i++)w.machines['saw-'+i]={id:'saw-'+i,x:width/2+(i-(n-1)/2)*120,y:height/2,input:0,output:0,progress:0,lock:null};
 F.init(w,l);l.sync=w;l.phase='sync_test';return w;
}
function joinRunning(l,id,now,passwordOK){
 const w=world(l);if(D.member(l,id))return;
 if(!l.listed||!L.current(w)||w.factory.ended||!Object.values(w.players).some(p=>online(p,now)))fail(409,'Partida indisponível.');
 if(l.passwordHash&&!passwordOK)fail(403,'Senha inválida.');
 if(l.members.length>=l.maxPlayers)fail(409,'Sala cheia.');
 const start=w.land.sectors[w.land.start],tiles=start.tiles.filter(t=>L.onLand(w,t.tx*64+32,t.ty*64+32,12)&&!L.blocked(w,t.tx*64+32,t.ty*64+32));
 if(!tiles.length)fail(409,'Não há espaço livre para entrar.');
 tiles.sort((a,b)=>Math.hypot(a.tx*64+32-start.spawn_x,a.ty*64+32-start.spawn_y)-Math.hypot(b.tx*64+32-start.spawn_x,b.ty*64+32-start.spawn_y));
 const t=tiles[0];w.players[id]={x:t.tx*64+32,y:t.ty*64+32,inventory:{log:6,stone:4,plank:0},seen:0,connection:null,lastSeq:0,lastResult:null};l.members.push({id,seen:now});change(w,[id],[],now);
}
function world(l){if(l.phase!=='sync_test'||!l.sync)fail(409,'Ambiente de sincronização indisponível.');return l.sync;}
function player(w,id){if(!own(w.players,id))fail(403,'Jogador não pertence à partida.');return w.players[id];}
function online(p,now){return p.connection!==null&&now-p.seen<LIVE_MS;}
function near(p,m){return (p.x-m.x)**2+(p.y-m.y)**2<=180**2;}
function change(w,ids,ms,now){
 w.revision++;
 const entry={revision:w.revision,tick:w.tick,players:ids.map(id=>publicPlayer(id,w.players[id],now)),machines:ms.map(id=>publicMachine(w.machines[id],now,w))};
 w.history.push(entry);if(w.history.length>HISTORY)w.history.shift();
}
function publicPlayer(id,p,now){return {id,x:p.x,y:p.y,online:online(p,now)};}
function publicMachine(m,now,w){return {id:m.id,x:m.x,y:m.y,input:m.input,output:m.output,progress:m.progress,hp:m.hp??100,hpMax:100,lockedBy:m.lock&&m.lock.expires>now?m.lock.owner:null,...I.publicMachine(w,m)};}
function release(w,id){const changed=[];for(const m of Object.values(w.machines))if(m.lock?.owner===id){m.lock=null;changed.push(m.id);}return changed;}
function advance(w,now){
 // No simulation catch-up after downtime. Time is derived exclusively from server clock.
 const active=Object.entries(w.players).filter(([,p])=>online(p,now));
 const elapsed=Math.max(0,now-w.lastTick), ticks=Math.min(10,Math.floor(elapsed/TICK_MS));
 if(ticks>0)w.lastTick=now-(elapsed%TICK_MS);
 const dirty=new Set(),people=[];
 const productionTicks=F.advance(w,ticks,active,now);
 if(active.length&&!L.current(w))for(const id of I.step(w,productionTicks))dirty.add(id);
 for(const id of w.productionDirty||[])dirty.add(id);delete w.productionDirty;
 for(const [id,p] of Object.entries(w.players)){
  if(p.connection!==null&&!online(p,now)){p.previousConnection=p.connection;p.connection=null;people.push(id);for(const m of release(w,id))dirty.add(m);}
 }
 for(const m of Object.values(w.machines)){
  if(m.lock&&(m.lock.expires<=now||!online(w.players[m.lock.owner],now)||!near(w.players[m.lock.owner],m))){m.lock=null;dirty.add(m.id);}
  // Automation does not stop because a person is looking at the UI.
  if(m.type)continue;
  if(active.length&&productionTicks>0&&m.input>0&&m.output<=98){
   m.progress+=productionTicks*E.production(w.factory);dirty.add(m.id);
   while(m.progress>=20&&m.input>0&&m.output<=98){m.progress-=20;m.input--;m.output+=2;}
   if(m.input===0||m.output>98)m.progress=0;
  }
 }
 if(w.factoryDirty){for(const id of Object.keys(w.machines))dirty.add(id);delete w.factoryDirty;}
 if(active.length)w.tick+=ticks;
 if(dirty.size||people.length)change(w,people,[...dirty],now);
}
function resume(l,id,connection,now,previous){
 const w=world(l),p=player(w,id);F.init(w,l);advance(w,now);
 if(previous!==undefined && (typeof previous!=='string'||(p.connection!==null?p.connection!==previous:p.previousConnection!==previous)))fail(409,'Conexão substituída em outro dispositivo.');
 // Explicit takeover after login. Fences old devices; never inherits old UI locks.
 const dirty=release(w,id);
 p.previousConnection=null;p.connection=connection;p.seen=now;p.lastSeq=0;p.lastResult=null;p.lastMoveAt=now;
 D.heartbeat(l,id,now);change(w,[id],dirty,now);
 return {connection,ack:0,...snapshot(w,id,now)};
}
function snapshot(w,id,now){
 return {full:true,revision:w.revision,tick:w.tick,width:w.width,height:w.height,
 players:Object.entries(w.players).map(([k,p])=>publicPlayer(k,p,now)),
 machines:Object.values(w.machines).map(m=>publicMachine(m,now,w)),
 inventory:copy(player(w,id).inventory),factory:F.publicState(w,id,now),ack:player(w,id).lastSeq};
}
function getMachine(w,id){if(typeof id!=='string'||!own(w.machines,id))fail(404,'Máquina não encontrada.');return w.machines[id];}
function apply(w,id,p,c,now){
 const changed=[],people=[];let result={ok:true};
 if(!c||typeof c!=='object')fail(400,'Comando inválido.');
 if(F.kinds.includes(c.kind)){
  if(p.connection===null)fail(409,'Conexão expirada.');
  changed.push(...F.apply(w,id,p,c,now));
 }else if(c.kind==='move'){
  if(w.factory?.ended||w.factory?.vote)fail(409,'Partida pausada ou encerrada.');
  if(!D.int(c.dx,-1,1)||!D.int(c.dy,-1,1))fail(400,'Direção inválida.');
  const dt=Math.min(250,Math.max(0,now-p.lastMoveAt));p.lastMoveAt=now;
  const norm=Math.max(1,Math.hypot(c.dx,c.dy)),dist=(L.current(w)?Math.min(600,300*(1+.1*(w.factory.levels.movement||0))):220)*dt/1000;
  const x=Math.max(18,Math.min(w.width-18,p.x+c.dx/norm*dist));
  const y=Math.max(18,Math.min(w.height-18,p.y+c.dy/norm*dist));
  const blocked=(xx,yy)=>L.current(w)?L.blocked(w,xx,yy):Object.values(w.machines).some(m=>Math.abs(m.x-xx)<36&&Math.abs(m.y-yy)<36);
  // Substeps prevent tunnelling through water or a machine at low polling rates.
  if(L.current(w)){const count=Math.max(1,Math.ceil(Math.hypot(x-p.x,y-p.y)/8)),dx=(x-p.x)/count,dy=(y-p.y)/count;for(let j=0;j<count;j++){if(L.onLand(w,p.x+dx,p.y)&&(!blocked(p.x+dx,p.y)||blocked(p.x,p.y)))p.x+=dx;if(L.onLand(w,p.x,p.y+dy)&&(!blocked(p.x,p.y+dy)||blocked(p.x,p.y)))p.y+=dy;}}
  else{if(!blocked(x,p.y))p.x=x;if(!blocked(p.x,y))p.y=y;}
  people.push(id);
  for(const m of Object.values(w.machines))if(m.lock?.owner===id&&!near(p,m)){m.lock=null;changed.push(m.id);}
 }else{
  if(w.factory?.ended||w.factory?.vote){if(c.kind!=='close'&&c.kind!=='renew')fail(409,'Partida pausada ou encerrada.');}
  const m=getMachine(w,c.machine);
  if(c.kind==='close'){
   if(m.lock?.owner===id){m.lock=null;changed.push(m.id);}
  }else{
   if(!near(p,m))fail(409,'Aproxime-se da máquina.');
   if(c.kind==='open'){
    if(m.lock&&m.lock.owner!==id)fail(409,'Máquina em uso por outro jogador.');
    for(const k of release(w,id))changed.push(k);
    m.lock={owner:id,expires:now+LEASE_MS};changed.push(m.id);
   }else{
    if(m.lock?.owner!==id||m.lock.expires<=now)fail(409,'Interface não autorizada.');
    if(c.kind==='renew'){m.lock.expires=now+LEASE_MS;}
    else if(m.type){I.action(w,p,m,c.kind,c.qty);}
    else if(c.kind==='insert'){
     if(!D.int(c.qty,1,100)||p.inventory.log<c.qty||m.input+c.qty>100)fail(409,'Estoque ou capacidade insuficiente.');
     p.inventory.log-=c.qty;m.input+=c.qty;
    }else if(c.kind==='take'){
     if(!D.int(c.qty,1,100)||m.output<c.qty||p.inventory.plank+c.qty>100)fail(409,'Estoque ou capacidade insuficiente.');
     m.output-=c.qty;p.inventory.plank+=c.qty;
    }else fail(400,'Comando não suportado.');
    changed.push(m.id);
   }
  }
 }
 if(people.length||changed.length)change(w,people,[...new Set(changed)],now);
 return result;
}
function exchange(l,id,b,now){
 const w=world(l),p=player(w,id);
 // Old connection is fenced even after new login/reconnect.
 if(typeof b.connection!=='string'||p.connection!==b.connection||!online(p,now))fail(409,'Conexão expirada. Reconecte à partida.');
 advance(w,now);p.seen=now;D.heartbeat(l,id,now);
 let result=null;
 if(b.command!==undefined&&b.command!==null){
  const c=b.command;D.requireInt(c.seq,1,Number.MAX_SAFE_INTEGER);
  if(c.seq===p.lastSeq)result=p.lastResult;
  else if(c.seq!==p.lastSeq+1)fail(409,'Sequência fora de ordem. Reconecte à partida.');
  else{
   try{result=apply(w,id,p,c,now);}catch(e){if(!Number.isInteger(e.code)||e.code>=500)throw e;result={ok:false,error:e.message};}
   p.lastSeq=c.seq;p.lastResult=result;
  }
 }
 let state;
 // Full snapshot on reconnect, invalid base, or history gap.
 if(!D.int(b.since,0,w.revision)||b.since<(w.lastRemovalRevision||0)||b.since<(w.history[0]?.revision??w.revision)-1)state=snapshot(w,id,now);
 else{
  const entries=w.history.filter(e=>e.revision>b.since);
  const ps={},ms={};
  for(const e of entries){for(const a of e.players)ps[a.id]=a;for(const a of e.machines)ms[a.id]=a;}
  state={full:false,base:b.since,revision:w.revision,tick:w.tick,players:Object.values(ps),machines:Object.values(ms),inventory:copy(p.inventory),factory:F.publicState(w,id,now,b.landRevision),ack:p.lastSeq};
 }
 return {...state,result};
}
function disconnect(l,id,connection,now){
 const w=world(l),p=player(w,id);if(p.connection!==connection)fail(409,'Conexão substituída.');
 p.previousConnection=null;p.connection=null;p.seen=0;change(w,[id],release(w,id),now);return {ok:true};
}
module.exports={start,joinRunning,world,resume,exchange,disconnect,advance,snapshot,LEASE_MS,LIVE_MS};
