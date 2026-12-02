'use strict';
// Pure lobby, cloud-save and voting rules. No GameMaker simulation is trusted here.
const MAX_PLAYERS=4, VOTE_MS=30000, PRESENCE_MS=45000;
function fail(code,message){throw Object.assign(new Error(message),{code});}
function int(n,min,max){return Number.isInteger(n)&&n>=min&&n<=max;}
function requireInt(n,min,max){if(!int(n,min,max))fail(400,'Valor fora do intervalo.');return n;}
function scaleFor(players){requireInt(players,1,MAX_PLAYERS);return {players,areaFactor:players,linearFactor:Math.sqrt(players),spawnBatch:players,naturalCapacityFactor:players,taxFactor:players,daySeconds:120};}
function createLobby({id,host,maxPlayers,listed,passwordHash,seed,scenario,economy},now){
  requireInt(maxPlayers,1,4);requireInt(seed,1,999999999);
  if(!['standard','forest','stone','fertile','highlands'].includes(scenario)||!['classic','free','industry'].includes(economy))fail(400,'Configuração inválida.');
  return {id,host,maxPlayers,listed:listed===true,passwordHash:passwordHash||null,seed,scenario,economy,phase:'lobby',members:[{id:host,seen:now}],created:now,vote:null};
}
function activeMembers(l,now){return l.members.filter(m=>now-m.seen<=PRESENCE_MS);}
function member(l,id){return l.members.find(m=>m.id===id);}
function join(l,id,now,passwordOK){
  if(l.phase!=='lobby')fail(409,'Partida não aceita novos jogadores.');
  const existing=member(l,id);if(existing&&now-existing.seen<=PRESENCE_MS){existing.seen=now;return;}
  if(l.passwordHash&&!passwordOK)fail(403,'Senha inválida.');
  if(!member(l,l.host)||now-member(l,l.host).seen>PRESENCE_MS)fail(409,'Anfitrião indisponível.');
  l.members=activeMembers(l,now);
  if(l.members.length>=l.maxPlayers)fail(409,'Sala cheia.');
  l.members.push({id,seen:now});
}
function heartbeat(l,id,now){const m=member(l,id);if(!m)fail(403,'Não pertence à sala.');if(l.phase==='lobby'&&now-m.seen>PRESENCE_MS)fail(409,'Presença expirada; entre novamente na sala.');m.seen=now;}
function leave(l,id){if(id===l.host)return false;l.members=l.members.filter(m=>m.id!==id);return true;}
function view(l,now,detail=false){return {id:l.id,maxPlayers:l.maxPlayers,count:activeMembers(l,now).length,listed:l.listed,locked:!!l.passwordHash,phase:l.phase,scenario:l.scenario,economy:l.economy,scale:scaleFor(l.maxPlayers),...(detail?{seed:l.seed,members:l.members.map(m=>({id:m.id,online:now-m.seen<=PRESENCE_MS})),vote:l.vote?publicVote(l.vote,now):null}:{})};}
function openVote(l,id,day,choices,now){
 if(id!==l.host||l.phase!=='running')fail(403,'Somente a simulação anfitriã pode abrir votação.');
 requireInt(day,2,1000000);
 if(!Array.isArray(choices)||choices.length<1||choices.length>3||new Set(choices).size!==choices.length||choices.some(k=>typeof k!=='string'||!/^[a-z0-9_]{1,64}$/.test(k)))fail(400,'Cartas inválidas.');
 if(l.vote&&l.vote.day>=day)fail(409,'Dia já votado.');
 const eligible=activeMembers(l,now).map(m=>m.id);
 if(!eligible.includes(id))fail(409,'Anfitrião desconectado.');
 l.vote={day,choices:[...choices],eligible,ballots:{},deadline:now+VOTE_MS,winner:null};
 return l.vote;
}
function closeVote(v,now){
 if(v.winner!==null)return v.winner;
 const ballots=Object.values(v.ballots);
 if(now<v.deadline&&!v.eligible.every(id=>v.ballots[id]?.confirmed))return null;
 const counts=v.choices.map((_,i)=>ballots.filter(b=>b.confirmed&&b.index===i).length);
 // Tie and zero-vote rule: first tied option in the single shared shuffled offer.
 let idx=0;for(let i=1;i<counts.length;i++)if(counts[i]>counts[idx])idx=i;
 v.winner=v.choices[idx];return v.winner;
}
function cast(v,id,index,confirm,now){
 if(!v||!v.eligible.includes(id))fail(403,'Jogador fora da votação.');
 closeVote(v,now);if(v.winner!==null)fail(409,'Votação encerrada.');
 requireInt(index,0,v.choices.length-1);
 const old=v.ballots[id];
 if(old?.confirmed){if(old.index===index&&confirm===true)return;fail(409,'Voto já confirmado.');}
 // A confirmation requires the same previously highlighted option.
 if(confirm===true&&old?.index!==index)fail(409,'Selecione a opção primeiro.');
 v.ballots[id]={index,confirmed:confirm===true};
 closeVote(v,now);
}
function publicVote(v,now){closeVote(v,now);return {day:v.day,choices:v.choices,deadline:v.deadline,remainingMs:Math.max(0,v.deadline-now),eligible:v.eligible.length,confirmed:Object.values(v.ballots).filter(b=>b.confirmed).length,counts:v.choices.map((_,i)=>Object.values(v.ballots).filter(b=>b.confirmed&&b.index===i).length),winner:v.winner};}
function nextRevision(previous,expected,data){
 const revision=previous?.revision||0;
 if(expected!==revision)fail(409,'Versão diferente: baixe a cópia atual antes de substituir.');
 return {revision:revision+1,data};
}
function pair(a,b){return [a,b].sort().join(':');}
function friendRequest(state,from,to){
 if(from===to||!state.accounts[to]||!state.accounts[from])fail(400,'Código de amizade inválido.');
 const key=pair(from,to);if(state.blocks?.[key])fail(403,'Pedido indisponível.');
 if(state.friends[key])fail(409,'Pedido ou amizade existente.');
 state.friends[key]={from,to,accepted:false};
}
function friendAccept(state,id,other){const f=state.friends[pair(id,other)];if(!f||f.to!==id||f.accepted||state.blocks?.[pair(id,other)])fail(403,'Pedido inexistente.');f.accepted=true;}
module.exports={MAX_PLAYERS,VOTE_MS,PRESENCE_MS,fail,int,requireInt,scaleFor,createLobby,activeMembers,member,join,heartbeat,leave,view,openVote,closeVote,cast,publicVote,nextRevision,pair,friendRequest,friendAccept};
