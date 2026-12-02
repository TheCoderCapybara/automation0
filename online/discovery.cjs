'use strict';
// Authenticated directory. Expose only opaque room IDs and generated display aliases.
const D=require('./domain.cjs'),S=require('./sync.cjs');
function blocked(s,id,l){return l.members.some(m=>m.id!==id&&!!s.blocks[D.pair(id,m.id)]);}
function friend(s,id,l){return l.members.some(m=>m.id!==id&&s.friends[D.pair(id,m.id)]?.accepted===true);}
function room(s,id,l,now){const running=l.phase==='sync_test',online=running?Object.values(l.sync.players).filter(p=>p.connection!==null&&now-p.seen<S.LIVE_MS).length:D.activeMembers(l,now).length;const count=running?l.members.length:online;
 return {id:l.id,alias:s.accounts[l.host]?.alias||'Colono',friend:friend(s,id,l),own:!!D.member(l,id),locked:!!l.passwordHash,phase:l.phase,count,online,maxPlayers:l.maxPlayers,scenario:l.scenario,economy:l.economy,joinable:!!D.member(l,id)||count<l.maxPlayers&&(!running||l.listed)};}
function rooms(s,id,now,publicEnabled){return Object.values(s.lobbies).filter(l=>!blocked(s,id,l)&&(l.phase==='lobby'||l.phase==='sync_test'&&l.sync&&!l.sync.factory.ended)&&((publicEnabled&&l.listed)||D.member(l,id)||friend(s,id,l))).map(l=>room(s,id,l,now)).filter(l=>l.online>0&&(l.joinable||l.friend)).sort((a,b)=>Number(b.friend)-Number(a.friend)||Number(b.own)-Number(a.own)||a.alias.localeCompare(b.alias)||a.id.localeCompare(b.id)).slice(0,100);}
module.exports={blocked,friend,room,rooms};
