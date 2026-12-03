'use strict';
const {randomBytes,randomUUID,createHash}=require('node:crypto');
const {LocalTickets,fail,id,integer,shape}=require('./security.cjs');

const MAX_QUEUE=64, IDLE=10000;
const digest=value=>createHash('sha256').update(value).digest('hex');

function createRelay({beta,auth,now,limiter}){
    const tickets=new LocalTickets({key:randomBytes(32),clock:now});
    const channels=new Map(),byAccount=new Map(),ticketContexts=new Map();
    let nextTicketEpoch=0;
    const relayId=randomUUID();
    function closeChannel(c,hostLost=true){
        if(channels.get(c.key)!==c)return;
        channels.delete(c.key);if(byAccount.get(c.account)===c)byAccount.delete(c.account);
        if(hostLost&&c.role==='host'){
            try{beta.disconnect(c.account,c.room);}catch{}
            for(const [account,ctx] of ticketContexts)if(ctx.room===c.room)ticketContexts.delete(account);
            // Não entregar comandos atrasados após perder a autoridade do host.
            for(const other of [...channels.values()])if(other.room===c.room)closeChannel(other,false);
        }
    }
    function active(c){try{beta.user(c.account);const r=beta.room(c.room);return r.members.has(c.account)&&r.hostDeadline===null;}catch{return false;}}
    function sweep(){
        const t=now();
        for(const c of [...channels.values()])if(!active(c)||c.last+IDLE<=t||!auth.active(c.session))closeChannel(c);
        for(const [a,ctx] of ticketContexts){try{beta.user(a);if(ctx.until<=t||!beta.room(ctx.room).members.has(a))ticketContexts.delete(a);}catch{ticketContexts.delete(a);}}
    }
    function channel(s,b){
        if(!id(b.channel))fail();const c=channels.get(b.channel);
        if(!c||c.session!==s.key||c.account!==s.account||!active(c))fail(403);
        c.last=now();if(c.role==='host')beta.renew(c.account,c.room);return c;
    }
    function append(c,event){
        if(c.queue.length>=MAX_QUEUE){closeChannel(c);return false;}
        c.queue.push({delivery:++c.delivery,...event});return true;
    }
    function send(c,b){
        if(!integer(b.seq,1,Number.MAX_SAFE_INTEGER)||!['HELLO','INPUT','STATE'].includes(b.type))fail();
        const p=b.payload;
        if(b.type==='INPUT'){
            if(c.role!=='client'||!shape(p,['x','y'])||!integer(p.x,-1,1)||!integer(p.y,-1,1))fail(403);
        }else if(b.type==='HELLO'){
            const room=beta.room(c.room);
            if(c.role!=='host'||!shape(p,['seed','n','player_id'])||!integer(p.seed,0,2147483647)||
                p.n!==room.max||p.player_id===c.account||!room.members.has(p.player_id))fail(403);
        }else{
            if(c.role!=='host'||!shape(p,['players'])||!Array.isArray(p.players)||p.players.length>4)fail(403);
            const r=beta.room(c.room),seen=new Set();
            for(const v of p.players){if(!shape(v,['id','x','y'])||!r.members.has(v.id)||seen.has(v.id)||!Number.isFinite(v.x)||!Number.isFinite(v.y)||Math.abs(v.x)>1e7||Math.abs(v.y)>1e7)fail();seen.add(v.id);}
        }
        const fingerprint=digest(JSON.stringify([b.type,p]));
        if(b.seq===c.seq&&c.fingerprint===fingerprint)return {seq:c.seq,duplicate:true};
        if(b.seq!==c.seq+1)fail(409);
        const peers=[...channels.values()].filter(v=>v.room===c.room&&v!==c&&active(v)
            &&(c.role==='host'?v.role==='client':v.role==='host')&&(b.type!=='HELLO'||v.account===p.player_id));
        if(c.role==='client'&&peers.length!==1)fail(409);
        if(c.role==='client'&&peers[0].queue.length>=MAX_QUEUE){closeChannel(peers[0]);fail(409);}
        c.seq=b.seq;c.fingerprint=fingerprint;
        for(const peer of peers)append(peer,{v:1,room:c.room,epoch:1,from:c.account,seq:b.seq,type:b.type,payload:p});
        return {seq:c.seq,duplicate:false};
    }
    function poll(c,b){
        if(!integer(b.ack,c.ack,c.delivered))fail(409);
        c.ack=b.ack;c.queue=c.queue.filter(e=>e.delivery>b.ack);
        // Lotes limitados, repetíveis até confirmação explícita.
        const events=c.queue.slice(0,16);if(events.length)c.delivered=Math.max(c.delivered,events.at(-1).delivery);
        const room=beta.view(c.account,c.room);
        const connected=room.members.filter(({id})=>byAccount.get(id)?.room===c.room).map(({id})=>id);
        return {events,room,connected};
    }
    function tick(s,key,body){
        if(!auth.active(s.key))fail(401);
        if(!limiter.allow(s.account,120,1000))fail(429);
        const c=channel(s,{channel:key});
        if(!shape(body,['ack','action'])||!integer(body.ack,c.ack,c.delivered))fail(409);
        if(body.action!==null&&!shape(body.action,['seq','type','payload']))fail();
        const sent=body.action===null?null:send(c,body.action);
        return {...poll(c,body),sent};
    }
    async function route(s,path,b,check){
        const a=s.account;
        switch(path){
        case '/relay/ticket':{
            check(['room']);const r=beta.room(b.room);if(!r.members.has(a)||r.hostDeadline!==null&&r.host!==a)fail(403);
            if(!limiter.allow('ticket:'+a,10,60000))fail(429);
            const epoch=++nextTicketEpoch;
            ticketContexts.set(a,{room:b.room,epoch,until:now()+60000});
            return {ticket:tickets.issue({account:a,room:b.room,relay:relayId,epoch,role:r.host===a?'host':'client'})};
        }
        case '/relay/connect':{
            check(['room','ticket']);const r=beta.room(b.room);if(!r.members.has(a)||byAccount.has(a))fail(403);
            const role=r.host===a?'host':'client';if(role==='client'&&(r.hostDeadline!==null||!byAccount.has(r.host)))fail(409);
            const ctx=ticketContexts.get(a);if(!ctx||ctx.room!==b.room)fail(400);
            await tickets.consume(b.ticket,{account:a,room:b.room,relay:relayId,epoch:ctx.epoch,role});
            // Revalidar após a fronteira assíncrona: nenhum ticket antigo concede ingresso.
            sweep();const rr=beta.room(b.room);if(ticketContexts.get(a)!==ctx||!auth.active(s.key)||!rr.members.has(a)||byAccount.has(a)||(role==='client'&&(rr.hostDeadline!==null||!byAccount.has(rr.host))))fail(403);
            ticketContexts.delete(a);
            if(role==='host'&&rr.hostDeadline!==null)beta.reconnect(a,b.room);
            const c={key:randomUUID(),session:s.key,account:a,room:b.room,role,last:now(),seq:0,ack:0,delivery:0,delivered:0,queue:[]};
            channels.set(c.key,c);byAccount.set(a,c);return {channel:c.key,role,epoch:1,account:a};
        }
        case '/relay/send':check(['channel','seq','type','payload']);return send(channel(s,b),b);
        case '/relay/poll':check(['channel','ack']);return poll(channel(s,b),b);
        case '/relay/disconnect':check(['channel']);closeChannel(channel(s,b));return {};
        default:fail(404);
        }
    }
    return {
        route,tick,sweep,active,byAccount,clearTicket:a=>ticketContexts.delete(a),
        closeChannel,
        disconnect(key){
            const c=channels.get(key);
            if(c)closeChannel(c);
        },
    };
}
module.exports={createRelay};
