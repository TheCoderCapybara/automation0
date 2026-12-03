'use strict';
// Laboratório local: transporte HTTP de movimento, não motor de gameplay.
const http=require('node:http');
const {randomBytes,randomUUID,createHash}=require('node:crypto');
const {createPrivateBeta}=require('./private_beta.cjs');
const {LocalTickets,LocalWindow,nondecreasingClock}=require('./security.cjs');
const MAX_BODY=65536, MAX_QUEUE=64, IDLE=10000, SESSION_TTL=3600000;
const fail=(status=400)=>{throw Object.assign(Error('unavailable'),{status});};
const id=v=>typeof v==='string'&&/^[A-Za-z0-9_-]{1,80}$/.test(v);
const integer=(v,min,max)=>Number.isSafeInteger(v)&&v>=min&&v<=max;
const shape=(v,keys)=>v!==null&&typeof v==='object'&&!Array.isArray(v)&&Object.keys(v).length===keys.length&&keys.every(k=>Object.hasOwn(v,k));
const digest=v=>createHash('sha256').update(v).digest('hex');
function assertLocal(env,bind){
    if(env.AUTOMATION0_ENV!=='local'||env.NODE_ENV==='production'||Object.keys(env).some(k=>k.startsWith('RAILWAY_'))||bind!=='127.0.0.1')fail();
}
function createLab({env=process.env,bind='127.0.0.1',clock=Date.now}={}){
    assertLocal(env,bind);
    const now=nondecreasingClock(clock),beta=createPrivateBeta({clock:now,maxAccounts:256}),tickets=new LocalTickets({key:randomBytes(32),clock:now}),limiter=new LocalWindow({clock:now,maxKeys:2048,maxEvents:50000});
    const sessions=new Map(),channels=new Map(),byAccount=new Map(),ticketContexts=new Map();
    const movementRooms=new Set();
    let nextTicketEpoch=0;
    const relayId=randomUUID();
    function closeChannel(c,hostLost=true){
        if(channels.get(c.key)!==c)return;
        channels.delete(c.key);if(byAccount.get(c.account)===c)byAccount.delete(c.account);
        if(hostLost&&c.role==='host'){
            movementRooms.delete(c.room);
            try{beta.disconnect(c.account,c.room);}catch{}
            for(const [account,ctx] of ticketContexts)if(ctx.room===c.room)ticketContexts.delete(account);
            // Não entregar comandos atrasados após perder a autoridade do host.
            for(const other of [...channels.values()])if(other.room===c.room)closeChannel(other,false);
        }
    }
    function active(c){try{beta.user(c.account);const r=beta.room(c.room);return r.members.has(c.account)&&r.hostDeadline===null;}catch{return false;}}
    function sweep(){
        beta.sweep();const t=now();
        for(const room of movementRooms)if(!beta.rooms.has(room))movementRooms.delete(room);
        for(const [k,s] of sessions)if(s.until<=t){sessions.delete(k);const c=byAccount.get(s.account);if(c&&c.session===k)closeChannel(c);}
        for(const c of [...channels.values()])if(!active(c)||c.last+IDLE<=t||!sessions.has(c.session))closeChannel(c);
        for(const [a,ctx] of ticketContexts){try{beta.user(a);if(ctx.until<=t||!beta.room(ctx.room).members.has(a))ticketContexts.delete(a);}catch{ticketContexts.delete(a);}}
    }
    function session(req){
        const h=req.headers.authorization;
        if(typeof h!=='string'||!/^Bearer [a-f0-9]{64}$/.test(h))fail(401);
        const key=digest(h.slice(7)),s=sessions.get(key);if(!s||s.until<=now())fail(401);
        try{beta.user(s.account);}catch{fail(401);}return {key,account:s.account};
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
        if(!integer(b.seq,1,Number.MAX_SAFE_INTEGER)||!['INPUT','STATE'].includes(b.type))fail();
        const p=b.payload;
        if(b.type==='INPUT'){
            if(c.role!=='client'||!shape(p,['x','y'])||!integer(p.x,-1,1)||!integer(p.y,-1,1))fail(403);
        }else{
            if(c.role!=='host'||!shape(p,['players'])||!Array.isArray(p.players)||p.players.length>4)fail(403);
            const r=beta.room(c.room),seen=new Set();
            for(const v of p.players){if(!shape(v,['id','x','y'])||!r.members.has(v.id)||seen.has(v.id)||!Number.isFinite(v.x)||!Number.isFinite(v.y)||Math.abs(v.x)>1e7||Math.abs(v.y)>1e7)fail();seen.add(v.id);}
        }
        const fingerprint=digest(JSON.stringify([b.type,p]));
        if(b.seq===c.seq&&c.fingerprint===fingerprint)return {seq:c.seq,duplicate:true};
        if(b.seq!==c.seq+1)fail(409);
        const peers=[...channels.values()].filter(v=>v.room===c.room&&v!==c&&active(v)&&(c.role==='host'?v.role==='client':v.role==='host'));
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
    async function route(req,path,b){
        sweep();
        if(path==='/lab/echo'&&shape(b,['value'])&&typeof b.value==='string'&&b.value.length<=16000)return {value:b.value};
        if(path==='/lab/register'&&shape(b,['name'])){
            if(!limiter.allow('register',16,60000)||sessions.size>=256)fail(429);
            const account=randomUUID(),profile=beta.register(account,b.name),token=randomBytes(32).toString('hex');
            sessions.set(digest(token),{account,until:now()+SESSION_TTL});return {account,token,...profile};
        }
        const s=session(req),a=s.account;
        if(!limiter.allow(a,120,1000))fail(429);
        const check=(keys)=>{if(!shape(b,keys))fail();};
        switch(path){
        case '/lab/movement/create':{
            check([]);
            const room=beta.create(a,2);
            movementRooms.add(room.id);
            return room;
        }
        case '/lab/movement/join':{
            check(['room']);
            if(!movementRooms.has(b.room))fail(403);
            const r=beta.room(b.room), host=byAccount.get(r.host);
            if(!host||host.room!==b.room||!active(host)||r.host===a||r.members.size>=r.max||beta.occupied(a))fail(403);
            if(!beta.friends(a,r.host)){
                beta.request(a,beta.user(r.host).code);
                beta.accept(r.host,a);
            }
            beta.invite(r.host,b.room,a);
            const room=beta.join(a,b.room);
            movementRooms.delete(b.room);
            return room;
        }
        case '/session/logout':{check([]);sessions.delete(s.key);ticketContexts.delete(a);const c=byAccount.get(a);if(c)closeChannel(c);return {};}
        case '/friends/request':check(['code']);beta.request(a,b.code);return {};
        case '/friends/accept':check(['account']);beta.accept(a,b.account);return {};
        case '/friends/decline':check(['account']);beta.decline(a,b.account);return {};
        case '/friends/cancel':check(['account']);beta.cancel(a,b.account);return {};
        case '/friends/unfriend':check(['account']);beta.unfriend(a,b.account);return {};
        case '/friends/inbox':{
            check([]);const requests=[];for(const e of beta.edges.values())if(!e.accepted&&e.to===a&&e.until>now())requests.push({account:e.from,name:beta.user(e.from).name});return {requests};
        }
        case '/moderation/block':check(['account']);beta.block(a,b.account);sweep();return {};
        case '/moderation/unblock':check(['account']);beta.unblock(a,b.account);return {};
        case '/moderation/report':check(['account','category']);return beta.report(a,b.account,b.category);
        case '/room/create':check(['max']);return beta.create(a,b.max);
        case '/room/invite':check(['room','account']);beta.invite(a,b.room,b.account);return {};
        case '/room/invitations':check([]);return {invitations:beta.invitations(a)};
        case '/room/join':{check(['room']);const room=beta.join(a,b.room);ticketContexts.delete(a);return room;}
        case '/room/view':check(['room']);return beta.view(a,b.room);
        case '/room/leave':check(['room']);beta.leave(a,b.room);sweep();return {};
        case '/room/notifications':check([]);return {notices:beta.notifications(a)};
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
            sweep();const rr=beta.room(b.room);if(ticketContexts.get(a)!==ctx||!sessions.has(s.key)||!rr.members.has(a)||byAccount.has(a)||(role==='client'&&(rr.hostDeadline!==null||!byAccount.has(rr.host))))fail(403);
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
    const server=http.createServer({maxHeaderSize:8192,requestTimeout:5000,headersTimeout:5000},async(req,res)=>{
        const respond=(status,data)=>{if(res.destroyed)return;res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});res.end(JSON.stringify(data));};
        try{
            const address=server.address();
            if(req.socket.remoteAddress!=='127.0.0.1'||req.headers.host!==`127.0.0.1:${address.port}`||req.headers.origin!==undefined||req.headers['x-forwarded-for']!==undefined||req.headers.forwarded!==undefined)fail(403);
            if(req.method==='GET'&&req.url==='/health')return respond(200,{ok:true,mode:'local-lab',gameplay:false});
            if(req.method!=='POST'||req.headers['content-type']?.split(';')[0]!=='application/json')fail(415);
            if(!limiter.allow('http',1000,1000))fail(429);
            let bytes=0;const parts=[];
            for await(const chunk of req){bytes+=chunk.length;if(bytes>MAX_BODY){req.destroy();return;}parts.push(chunk);}
            const b=JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(Buffer.concat(parts)));
            respond(200,await route(req,req.url,b));
        }catch(e){respond(e.status||400,{error:'unavailable'});}
    });
    server.maxConnections=64;server.maxHeadersCount=32;server.keepAliveTimeout=2000;
    server.setTimeout(6000,socket=>socket.destroy());
    const timer=setInterval(sweep,1000);timer.unref();server.on('close',()=>clearInterval(timer));
    return {server,listen(port=8788){return new Promise((resolve,reject)=>{server.once('error',reject);server.listen(port,bind,()=>{server.off('error',reject);resolve(server.address());});});},close(){clearInterval(timer);server.closeAllConnections();return new Promise(resolve=>server.close(resolve));}};
}
if(require.main===module){
    try{const lab=createLab();const port=Number(process.env.AUTOMATION0_LAB_PORT||8788);if(!integer(port,1024,65535))fail();lab.listen(port).then(()=>console.log(`Laboratório local: http://127.0.0.1:${port} (sem gameplay integrado)`)).catch(()=>{console.error('Não foi possível iniciar o laboratório.');process.exitCode=1;});}catch{console.error('Ambiente local obrigatório; produção bloqueada.');process.exitCode=1;}
}
module.exports={createLab,assertLocal};
