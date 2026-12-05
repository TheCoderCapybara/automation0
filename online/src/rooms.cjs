'use strict';
const {randomUUID,randomInt}=require('node:crypto');
const {nondecreasingClock}=require('./security.cjs');
const validId=value=>typeof value==='string'&&/^[A-Za-z0-9_-]{1,80}$/.test(value);
const NAME_LIMIT=23,REQUEST_TTL=86400000,INVITE_TTL=300000,ROOM_TTL=3600000,HOST_GRACE=30000,MAX_INVITES=32;
// Node 22 reconhece sequências RGI oficiais; ZWJ isolado, controles e formatos invisíveis não passam.
function validName(name) {
    return typeof name==='string'&&name.length>0&&name.length<=2*NAME_LIMIT&&name.trim()===name&&Array.from(name).length<=NAME_LIMIT
        &&!/[\p{Cc}\p{Cf}\p{Cs}]/u.test(name.replace(/\p{RGI_Emoji_ZWJ_Sequence}/gv,''));
}
// Desenvolvimento local: nenhum transporte, autenticação real, persistência ou chat.
class PrivateBeta {
    constructor({id,code,clock=Date.now,maxAccounts=10000,maxSeen=128,maxReports=64,maxNotices=32}) {
        if(typeof id!=='function'||typeof code!=='function'||![maxAccounts,maxSeen,maxReports,maxNotices].every(n=>Number.isSafeInteger(n)&&n>0)) throw Error('unavailable');
        Object.assign(this,{id,code,clock:nondecreasingClock(clock),maxAccounts,maxSeen,maxReports,maxNotices});
        this.users=new Map(); this.codes=new Map(); this.edges=new Map(); this.blocks=new Set();
        this.rooms=new Map(); this.presence=new Map(); this.reports=new Map(); this.reportCounts=new Map();
        this.seen=new Map(); this.notices=new Map();
    }
    deny(){throw Error('unavailable');}
    user(a){const u=this.users.get(a);if(!u||u.suspended)this.deny();return u;}
    pair(a,b){return JSON.stringify([a,b].sort());}
    direction(a,b){return JSON.stringify([a,b]);}
    blocked(a,b){return this.blocks.has(this.direction(a,b))||this.blocks.has(this.direction(b,a));}
    friends(a,b){return !this.blocked(a,b)&&this.edges.get(this.pair(a,b))?.accepted===true;}
    register(a,name){
        if(!validId(a)||this.users.has(a)||this.users.size>=this.maxAccounts||!validName(name)) this.deny();
        for(let i=0;i<32;i++){
            const code=this.code();if(typeof code!=='string'||!/^[0-9]{10}$/.test(code)||this.codes.has(code))continue;
            this.users.set(a,{name,code,suspended:false});this.codes.set(code,a);this.seen.set(a,new Set());return {name,code};
        }
        this.deny();
    }
    // Reserva os contatos de ambos os lados antes de mudar uma sala ou pedido.
    canSee(a,others){
        const contacts=this.seen.get(a),fresh=others.filter(b=>!contacts.has(b));
        if(contacts.size+fresh.length>this.maxSeen) this.deny();
        for(const b of fresh){const peer=this.seen.get(b);if(!peer||peer.size>=this.maxSeen)this.deny();}
        return fresh;
    }
    recordSeen(a,others){for(const b of this.canSee(a,others)){this.seen.get(a).add(b);this.seen.get(b).add(a);}}
    edge(a,b){const k=this.pair(a,b),e=this.edges.get(k);if(e&&!e.accepted&&e.until<=this.clock()){this.edges.delete(k);return undefined;}return e;}
    request(a,code){
        this.user(a);if(typeof code!=='string'||!/^[0-9]{10}$/.test(code))this.deny();
        const b=this.codes.get(code);this.user(b);if(a===b||this.blocked(a,b)||this.edge(a,b))this.deny();
        this.recordSeen(a,[b]);this.edges.set(this.pair(a,b),{from:a,to:b,accepted:false,until:this.clock()+REQUEST_TTL});
    }
    accept(a,b){this.user(a);this.user(b);const e=this.edge(a,b);if(!e||e.to!==a||e.from!==b||e.accepted||this.blocked(a,b))this.deny();e.accepted=true;delete e.until;}
    decline(a,b){this.user(a);this.user(b);const e=this.edge(a,b);if(!e||e.accepted||e.to!==a)this.deny();this.edges.delete(this.pair(a,b));}
    cancel(a,b){this.user(a);this.user(b);const e=this.edge(a,b);if(!e||e.accepted||e.from!==a)this.deny();this.edges.delete(this.pair(a,b));}
    unfriend(a,b){this.user(a);this.user(b);if(!this.friends(a,b))this.deny();this.edges.delete(this.pair(a,b));this.invalidateInvites(a,b);}
    // Revogação definitiva: refazer amizade ou desbloquear não reativa convite antigo.
    invalidateInvites(a,b){
        for(const [member,peer] of [[a,b],[b,a]]){
            const r=this.rooms.get(this.presence.get(member));
            if(r&&r.members.has(member))r.invites.delete(peer);
        }
    }
    notify(a,notice){let q=this.notices.get(a);if(!q){q=[];this.notices.set(a,q);}if(q.length>=this.maxNotices)q.shift();q.push(Object.freeze(notice));}
    notifications(a){this.user(a);this.occupied(a);const result=this.notices.get(a)||[];this.notices.delete(a);return result;}
    // O relay futuro deve preservar o último save antes de fechar; este módulo só encerra metadados locais.
    close(id,r,reason){for(const a of r.members){if(this.presence.get(a)===id)this.presence.delete(a);this.notify(a,{kind:'room_closed',room:id,reason});}this.rooms.delete(id);}
    expired(id,r,now=this.clock()){
        // A tolerância da reconexão tem prioridade sobre o lease anterior.
        if(r.hostDeadline!==null){if(r.hostDeadline<=now){this.close(id,r,'host_timeout');return true;}return false;}
        if(r.until<=now){this.close(id,r,'expired');return true;}return false;
    }
    sweep(){const now=this.clock();for(const [id,r] of this.rooms)this.expired(id,r,now);}
    room(id){const r=this.rooms.get(id);if(!r||this.expired(id,r))this.deny();return r;}
    occupied(a){const id=this.presence.get(a);if(id===undefined)return false;const r=this.rooms.get(id);if(!r||this.expired(id,r)){this.presence.delete(a);return false;}return true;}
    create(a,max){
        this.user(a);if(!Number.isInteger(max)||max<1||max>4||this.occupied(a))this.deny();
        const id=this.id();if(!validId(id)||this.rooms.has(id))this.deny();
        this.rooms.set(id,{host:a,max,members:new Set([a]),invites:new Map(),until:this.clock()+ROOM_TTL,hostDeadline:null});
        this.presence.set(a,id);return this.view(a,id);
    }
    renew(a,id){this.user(a);const r=this.room(id);if(r.host!==a||r.hostDeadline!==null)this.deny();r.until=this.clock()+ROOM_TTL;}
    disconnect(a,id){
        this.user(a);
        const r=this.room(id);
        if(r.host!==a)this.deny();
        if(r.hostDeadline!==null)return;
        r.hostDeadline=this.clock()+HOST_GRACE;
        for(const member of r.members) {
            this.notify(member,{kind:'host_disconnected',room:id,deadline:r.hostDeadline});
        }
    }
    reconnect(a,id){
        this.user(a);
        const r=this.room(id);
        if(r.host!==a||r.hostDeadline===null)this.deny();
        r.hostDeadline=null;
        r.until=this.clock()+ROOM_TTL;
        for(const member of r.members) this.notify(member,{kind:'host_reconnected',room:id});
        return this.view(a,id);
    }
    view(a,id){this.user(a);const r=this.room(id);if(!r.members.has(a))this.deny();return {id,host:r.host,visibility:'private',max:r.max,members:[...r.members].map(id=>({id,name:this.user(id).name}))};}
    invite(a,id,b){
        this.user(a);this.user(b);const r=this.room(id);
        if(r.host!==a||r.hostDeadline!==null||!this.friends(a,b)||r.members.has(b)||r.members.size>=r.max||[...r.members].some(m=>this.blocked(m,b)))this.deny();
        const now=this.clock();
        for(const [peer,until] of r.invites) if(until<=now)r.invites.delete(peer);
        if(!r.invites.has(b)&&r.invites.size>=MAX_INVITES)this.deny();
        r.invites.set(b,Math.min(r.until,now+INVITE_TTL));
    }
    revokeInvite(a,id,b){
        this.user(a);
        const r=this.room(id);
        if((a!==r.host&&a!==b)||!(r.invites.get(b)>this.clock()))this.deny();
        r.invites.delete(b);
    }
    invitations(a){this.user(a);this.sweep();return [...this.rooms].filter(([,r])=>r.hostDeadline===null&&r.invites.get(a)>this.clock()&&this.friends(r.host,a)&&[...r.members].every(m=>!this.blocked(m,a))).map(([id,r])=>({id,hostName:this.user(r.host).name}));}
    join(a,id){
        this.user(a);const r=this.room(id);
        if(this.occupied(a)||r.hostDeadline!==null||!(r.invites.get(a)>this.clock())||!this.friends(r.host,a)||r.members.size>=r.max||[...r.members].some(m=>this.blocked(m,a)))this.deny();
        this.recordSeen(a,[...r.members]);r.invites.delete(a);r.members.add(a);this.presence.set(a,id);return this.view(a,id);
    }
    remove(id,r,a,reason='host_left'){if(a===r.host)this.close(id,r,reason);else{r.members.delete(a);if(this.presence.get(a)===id)this.presence.delete(a);}}
    leave(a,id){this.user(a);const r=this.room(id);if(!r.members.has(a))this.deny();this.remove(id,r,a);}
    kick(a,id,b){this.user(a);const r=this.room(id);if(a!==r.host||a===b||!r.members.has(b))this.deny();this.remove(id,r,b);}
    block(a,b){
        this.user(a);if(a===b||!this.users.has(b)||!this.seen.get(a).has(b))this.deny();
        this.blocks.add(this.direction(a,b));this.edges.delete(this.pair(a,b));this.invalidateInvites(a,b);
        // Somente as salas dos dois envolvidos podem precisar de atualização.
        const ids=new Set([this.presence.get(a),this.presence.get(b)]);
        for(const id of ids){const r=this.rooms.get(id);if(!r||this.expired(id,r))continue;if(r.host===a)r.invites.delete(b);if(r.host===b)r.invites.delete(a);if(r.members.has(a)&&r.members.has(b))this.remove(id,r,r.host===a?b:a);}
    }
    unblock(a,b){this.user(a);this.blocks.delete(this.direction(a,b));}
    report(a,b,category){
        this.user(a);if(a===b||!this.users.has(b)||!this.seen.get(a).has(b)||!['name','harassment','abuse','other'].includes(category))this.deny();
        const k=JSON.stringify([a,b,category]),existing=this.reports.get(k);
        if(existing)return {id:existing.id};
        const count=this.reportCounts.get(a)||0;if(count>=this.maxReports)this.deny();
        const report={id:this.id(),reporter:a,subject:b,category,status:'open',createdAt:this.clock()};
        this.reports.set(k,report);this.reportCounts.set(a,count+1);return {id:report.id};
    }
    // Operador de confiança; não expor por rota de cliente.
    suspend(b){const u=this.users.get(b);if(!u)this.deny();u.suspended=true;for(const a of this.seen.get(b))this.edges.delete(this.pair(a,b));for(const [id,r] of this.rooms){r.invites.delete(b);if(r.members.has(b))this.remove(id,r,b,'host_suspended');}}
}
function createPrivateBeta(options={}){return new PrivateBeta({...options,id:options.id??randomUUID,code:()=>String(randomInt(10000000000)).padStart(10,'0')});}
module.exports={PrivateBeta,createPrivateBeta,validName};
