'use strict';
const {randomUUID,randomInt}=require('node:crypto');
// Development only; no transport, authentication or persistent storage.
class PrivateBeta {
 constructor({id,code,clock=Date.now}){this.id=id;this.code=code;this.clock=clock;this.users=new Map();this.codes=new Map();this.edges=new Map();this.blocks=new Set();this.rooms=new Map();this.reports=new Map();this.seen=new Set();}
 deny(){throw Error('unavailable');}
 user(a){const u=this.users.get(a);if(!u||u.suspended)this.deny();return u;}
 pair(a,b){return JSON.stringify([a,b].sort());}
 direction(a,b){return JSON.stringify([a,b]);}
 blocked(a,b){return this.blocks.has(this.direction(a,b))||this.blocks.has(this.direction(b,a));}
 friends(a,b){return !this.blocked(a,b)&&this.edges.get(this.pair(a,b))?.accepted===true;}
 register(a,name){if(typeof a!=='string'||!a||this.users.has(a)||typeof name!=='string'||!name||name.trim()!==name||Array.from(name).length>23||/[\p{Cc}\p{Cf}]/u.test(name))this.deny();for(let i=0;i<32;i++){const code=this.code();if(typeof code!=='string'||!/^[0-9]{10}$/.test(code)||this.codes.has(code))continue;this.users.set(a,{name,code,suspended:false});this.codes.set(code,a);return {name,code};}this.deny();}
 request(a,code){this.user(a);if(typeof code!=='string'||!/^[0-9]{10}$/.test(code))this.deny();const b=this.codes.get(code);this.user(b);const k=this.pair(a,b);if(a===b||this.blocked(a,b)||this.edges.has(k))this.deny();this.edges.set(k,{from:a,to:b,accepted:false});this.seen.add(k);}
 accept(a,b){this.user(a);this.user(b);const e=this.edges.get(this.pair(a,b));if(!e||e.to!==a||e.from!==b||e.accepted||this.blocked(a,b))this.deny();e.accepted=true;}
 sweep(){for(const [id,r] of this.rooms)if(r.until<=this.clock())this.rooms.delete(id);}
 room(id){this.sweep();const r=this.rooms.get(id);if(!r)this.deny();return r;}
 occupied(a){this.sweep();return [...this.rooms.values()].some(r=>r.members.has(a));}
 create(a,max){this.user(a);if(!Number.isInteger(max)||max<1||max>4||this.occupied(a))this.deny();const id=this.id();if(this.rooms.has(id))this.deny();this.rooms.set(id,{host:a,max,members:new Set([a]),invites:new Map(),until:this.clock()+3600000});return this.view(a,id);}
 renew(a,id){this.user(a);const r=this.room(id);if(r.host!==a)this.deny();r.until=this.clock()+3600000;}
 view(a,id){this.user(a);const r=this.room(id);if(!r.members.has(a))this.deny();return {id,host:r.host,visibility:'private',max:r.max,members:[...r.members].map(id=>({id,name:this.user(id).name}))};}
 invite(a,id,b){this.user(a);this.user(b);const r=this.room(id);if(r.host!==a||!this.friends(a,b)||r.members.has(b)||r.members.size>=r.max||[...r.members].some(m=>this.blocked(m,b)))this.deny();r.invites.set(b,Math.min(r.until,this.clock()+300000));}
 invitations(a){this.user(a);this.sweep();return [...this.rooms].filter(([,r])=>r.invites.get(a)>this.clock()&&this.friends(r.host,a)&&[...r.members].every(m=>!this.blocked(m,a))).map(([id,r])=>({id,hostName:this.user(r.host).name}));}
 join(a,id){this.user(a);const r=this.room(id);if(this.occupied(a)||!(r.invites.get(a)>this.clock())||!this.friends(r.host,a)||r.members.size>=r.max||[...r.members].some(m=>this.blocked(m,a)))this.deny();for(const m of r.members)this.seen.add(this.pair(m,a));r.invites.delete(a);r.members.add(a);return this.view(a,id);}
 remove(id,r,a){if(a===r.host)this.rooms.delete(id);else r.members.delete(a);}
 leave(a,id){this.user(a);const r=this.room(id);if(!r.members.has(a))this.deny();this.remove(id,r,a);}
 kick(a,id,b){this.user(a);const r=this.room(id);if(a!==r.host||a===b||!r.members.has(b))this.deny();this.remove(id,r,b);}
 block(a,b){this.user(a);if(a===b||!this.users.has(b)||!this.seen.has(this.pair(a,b)))this.deny();this.blocks.add(this.direction(a,b));this.edges.delete(this.pair(a,b));for(const [id,r] of this.rooms){if(r.host===a)r.invites.delete(b);if(r.host===b)r.invites.delete(a);if(r.members.has(a)&&r.members.has(b))this.remove(id,r,r.host===a?b:a);}}
 unblock(a,b){this.user(a);this.blocks.delete(this.direction(a,b));}
 report(a,b,category){this.user(a);if(a===b||!this.users.has(b)||!this.seen.has(this.pair(a,b))||!['name','harassment','abuse','other'].includes(category))this.deny();const k=JSON.stringify([a,b,category]);if(!this.reports.has(k))this.reports.set(k,{id:this.id(),reporter:a,subject:b,category,status:'open',createdAt:this.clock()});return {id:this.reports.get(k).id};}
 // Trusted operator only. No client route may call this method.
 suspend(b){const u=this.users.get(b);if(!u)this.deny();u.suspended=true;for(const [k,e] of this.edges)if(e.from===b||e.to===b)this.edges.delete(k);for(const [id,r] of this.rooms){r.invites.delete(b);if(r.members.has(b))this.remove(id,r,b);}}
}
function createPrivateBeta(){return new PrivateBeta({id:randomUUID,code:()=>String(randomInt(10000000000)).padStart(10,'0')});}
module.exports={PrivateBeta,createPrivateBeta};
