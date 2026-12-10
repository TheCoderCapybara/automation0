'use strict';
const http=require('node:http');
const {timingSafeEqual,randomInt,randomUUID}=require('node:crypto');
const {LocalWindow,nondecreasingClock,fail,integer,shape}=require('./security.cjs');
const {createPrivateBeta}=require('./rooms.cjs');
const {createRelay}=require('./relay.cjs');
const {readConfig}=require('./config.cjs');
const {createDevAuth}=require('./auth_dev.cjs');
const {createJwtAuth}=require('./auth_jwt.cjs');
const {attachChannel}=require('./ws_channel.cjs');

const MAX_BODY=65536;

function createServer({env=process.env,bind='127.0.0.1',clock=Date.now,tunnelKey,log=()=>{}}={}){
    if(tunnelKey!==undefined&&!/^[a-f0-9]{32}$/.test(tunnelKey))throw Error('chave do túnel inválida');
    const config=readConfig(env,bind);
    const {dev}=config;
    const now=nondecreasingClock(clock);
    // No laboratório local, o código da sala tem 5 dígitos para ser fácil de ler e digitar.
    let beta;
    const shortId=()=>{
        for(let i=0;i<100;i++){const id=String(randomInt(10000,100000));if(!beta.rooms.has(id))return id;}
        return randomUUID();
    };
    beta=createPrivateBeta({clock:now,maxAccounts:256,...(dev?{id:shortId}:{})});
    const auth=dev?createDevAuth({now,env,bind}):createJwtAuth({...config,now});
    const limiter=new LocalWindow({clock:now,maxKeys:2048});
    const relay=createRelay({beta,auth,now,limiter,allowLabCraft:dev});
    const {active,byAccount,closeChannel}=relay;
    const movementRooms=new Set();
    // Com túnel (cloudflared), o pedido chega do próprio 127.0.0.1 mas com cabeçalhos de proxy; nesse caso a chave é obrigatória.
    const viaTunnel=req=>req.headers['x-forwarded-for']!==undefined||req.headers['cf-connecting-ip']!==undefined||req.headers.forwarded!==undefined;
    const keyOk=given=>{
        if(tunnelKey===undefined||typeof given!=='string'||given.length!==tunnelKey.length)return false;
        return timingSafeEqual(Buffer.from(given),Buffer.from(tunnelKey));
    };
    // Diagnóstico local: informa a rota e a linha do servidor que recusou (sem dados de jogadores).
    const origin=e=>String(e?.stack??'').split('\n').find(l=>/src[\\\/][a-z_]+\.cjs/.test(l)&&!/security\.cjs/.test(l))?.trim().replace(/^at\s+/,'').replace(/^.*[\\\/](src[\\\/])/,'$1')??'';
    const allowed=req=>{
        if(req.socket.remoteAddress!=='127.0.0.1'||req.headers.origin!==undefined)return false;
        if(!viaTunnel(req))return req.headers.host===`127.0.0.1:${server.address().port}`;
        let given=req.headers['x-a0-key'];
        if(given===undefined){try{given=new URL(req.url,'http://relay.invalid').searchParams.get('k');}catch{return false;}}
        return keyOk(given);
    };

    function sweep(){
        beta.sweep();
        auth.sweep();
        relay.sweep();
        for(const id of movementRooms){
            if(!beta.rooms.has(id) || beta.rooms.get(id).hostDeadline!==null) movementRooms.delete(id);
        }
    }
    async function route(req,path,b){
        sweep();
        if(dev && path==='/lab/echo' && shape(b,['value']) && typeof b.value==='string' && b.value.length<=16000) return {value:b.value};
        if(dev && path==='/lab/register' && shape(b,['name'])){
            if(!limiter.allow('register',16,60000))fail(429);
            return auth.register(b.name,beta);
        }
        const s=auth.authenticate(req.headers.authorization),a=s.account;
        if(!limiter.allow(a,120,1000))fail(429);
        if (!dev && path==='/account/profile' && shape(b,['name'])) {
            if (!beta.users.has(a)) return beta.register(a,b.name);
            const {name,code}=beta.user(a);
            return {name,code};
        }
        try { beta.user(a); } catch { fail(401); }
        const check=(keys)=>{if(!shape(b,keys))fail();};
        switch(path){
        case '/lab/movement/create':{
            // O corpo é opcional: {max} define quantos jogadores a sala aceita (2 a 4)
            if(Object.keys(b).length)check(['max']);
            if(!dev)fail(404);
            if(b.max!==undefined&&!(Number.isInteger(b.max)&&b.max>=2&&b.max<=4))fail();
            const room=beta.create(a,b.max??2);
            movementRooms.add(room.id);
            return room;
        }
        case '/lab/movement/join':{
            check(['room']);
            if(!dev || !movementRooms.has(b.room))fail(403);
            const r=beta.room(b.room), host=byAccount.get(r.host);
            if(!host||host.room!==b.room||!active(host)||r.host===a||r.members.size>=r.max||beta.occupied(a))fail(403);
            if(!beta.friends(a,r.host)){
                beta.request(a,beta.user(r.host).code);
                beta.accept(r.host,a);
            }
            beta.invite(r.host,b.room,a);
            const room=beta.join(a,b.room);
            // A sala só deixa de aceitar entradas quando todas as vagas foram preenchidas
            if(r.members.size>=r.max)movementRooms.delete(b.room);
            return room;
        }
        case '/session/logout':{check([]);auth.revoke(s.key);relay.clearTicket(a);const c=byAccount.get(a);if(c?.session===s.key)closeChannel(c);return {};}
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
        case '/room/invite/decline':check(['room']);beta.revokeInvite(a,b.room,a);return {};
        case '/room/invite/cancel':check(['room','account']);beta.revokeInvite(a,b.room,b.account);return {};
        case '/room/invitations':check([]);return {invitations:beta.invitations(a)};
        case '/room/join':{check(['room']);const room=beta.join(a,b.room);relay.clearTicket(a);return room;}
        case '/room/view':check(['room']);return beta.view(a,b.room);
        case '/room/leave':check(['room']);beta.leave(a,b.room);sweep();return {};
        case '/room/notifications':check([]);return {notices:beta.notifications(a)};
        default:return relay.route(s,path,b,check);
        }
    }
    const server=http.createServer({maxHeaderSize:8192,requestTimeout:5000,headersTimeout:5000},async(req,res)=>{
        // Content-Length explícito evita a resposta em partes (chunked), que o HTTP do GameMaker no Windows entrega como "HTTP 200 sem corpo"
    const respond=(status,data)=>{if(res.destroyed)return;const body=Buffer.from(JSON.stringify(data),'utf8');res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Content-Length':body.length,'Cache-Control':'no-store, no-transform','X-Content-Type-Options':'nosniff'});res.end(body);};
        try{
            if(!allowed(req))fail(403);
            if(req.method==='GET'&&req.url==='/health')return respond(200,{ok:true,mode:dev?'local-lab':'jwt',gameplay:false});
            if(req.method!=='POST'||req.headers['content-type']?.split(';')[0]!=='application/json')fail(415);
            if(!limiter.allow('http',1000,1000))fail(429);
            let bytes=0;const parts=[];
            for await(const chunk of req){bytes+=chunk.length;if(bytes>MAX_BODY){req.destroy();return;}parts.push(chunk);}
            const b=JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(Buffer.concat(parts)));
            respond(200,await route(req,req.url,b));
        }catch(e){log(`HTTP ${e.status||400} ${req.method} ${String(req.url).split('?')[0]} ${e.reason??''} ${origin(e)}`);respond(e.status||400,{error:'unavailable',...(typeof e.reason==='string'?{reason:e.reason}:{})});}
    });
    server.maxConnections=64;server.maxHeadersCount=32;server.keepAliveTimeout=2000;
    server.setTimeout(6000,socket=>socket.destroy());
    const closeSockets=attachChannel(server,{
        allowed,log:(op,e)=>log(`WS ${e.status||400} ${op} ${e.reason??''} ${origin(e)}`),authenticate:auth.authenticate,
        connect(session,body){
            sweep();
            if(!limiter.allow(session.account,120,1000))fail(429);
            return relay.route(session,'/relay/connect',body,()=>{});
        },
        tick:relay.tick,disconnect:relay.disconnect,
    });
    const timer=setInterval(sweep,1000);timer.unref();server.on('close',()=>clearInterval(timer));
    return {server,listen(port=8788){return new Promise((resolve,reject)=>{server.once('error',reject);server.listen(port,bind,()=>{server.off('error',reject);resolve(server.address());});});},close(){clearInterval(timer);closeSockets();server.closeAllConnections();return new Promise(resolve=>server.close(resolve));}};
}
module.exports={createServer};

if(require.main===module){
    async function main(){
        const port=Number(process.env.AUTOMATION0_LAB_PORT??8788);
        if(!integer(port,1024,65535))fail();
        const api=createServer();
        const address=await api.listen(port);
        console.log(`Relay local: http://127.0.0.1:${address.port}`);
    }
    main().catch(()=>{
        console.error('Não foi possível iniciar o relay local. Revise o modo de autenticação e a porta.');
        process.exitCode=1;
    });
}
