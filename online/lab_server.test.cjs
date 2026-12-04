'use strict';
const test=require('node:test');const assert=require('node:assert/strict');
const {createLab,assertLocal}=require('./lab_server.cjs');
const vectors=require('./test/vectors/relay_v1.json');
const {once}=require('node:events');
const {setTimeout:delay}=require('node:timers/promises');
const WebSocket=require('ws');

test('WebSocket consome os ingressos, entrega HELLO, movimento e encerra com o host', {timeout: 10000}, async t=>{
    const {req,register,ticket,base}=await setup(t);
    const host=await register('Anfitrião');
    const guest=await register('Convidado');
    const room=(await req('/lab/movement/create',{},host)).id;

    async function socket() {
        const ws=new WebSocket(base.replace('http:','ws:')+'/movement');
        t.after(()=>ws.terminate());
        await once(ws,'open');
        return ws;
    }
    async function rpc(ws,body){
        const result=once(ws,'message');
        ws.send(JSON.stringify(body));
        const [bytes]=await result;
        return JSON.parse(bytes);
    }
    const open=(ws,user,value)=>rpc(ws,{op:'connect',room,token:user.token,ticket:value});
    const tick=(ws,ack,action=null)=>rpc(ws,{op:'tick',ack,action});
    const {ticket: hostTicket}=await ticket(host,room);
    const h=await socket();
    const hostConnection=(await open(h,host,hostTicket)).data;
    assert.equal(hostConnection.role,'host');
    const reuse=await socket();
    assert.equal((await open(reuse,host,hostTicket)).op,'error');
    await req('/lab/movement/join',{room},guest);
    const {ticket: guestTicket}=await ticket(guest,room);
    const g=await socket();
    assert.equal((await open(g,guest,guestTicket)).data.role,'client');
    assert.deepEqual((await tick(h,0)).data.connected,[host.account,guest.account]);
    const hello={seed:1,n:2,player_id:guest.account,world:true,inventory:[
        {slot:0,type:'log',qty:6},{slot:1,type:'stone',qty:4},
    ]};
    const input={x:1,y:-1,bag:{op:'right',slot:1000,depot:1,shift:true}};
    const players=[
        {id:host.account,x:520,y:400,craft:{log:6,stone:4,plank:0,queued:0,depots:0}},
        {id:guest.account,x:761,y:399,craft:{log:5,stone:4,plank:0,queued:0,depots:0}},
    ];
    const payload={players,drops:[{x:761,y:399,type:'log'}],world:{
        broken:[{x:752,y:400}],depots:[{x:528,y:432,hp:50,key:1,slots:[{slot:0,type:'log',qty:1}],
            enabled:false,filter:'',reserve:0}],nodes:[],
        bag:{slots:[{slot:0,type:'log',qty:5}],hand:[],bar:Array(10).fill(''),selected:0,jobs:[],target:1},
    }};
    for(const inventory of [
        [{slot:80,type:'log',qty:1}],
        [{slot:0,type:'log',qty:51}],
        [{slot:0,type:'log',qty:1},{slot:0,type:'stone',qty:1}],
    ]){
        await req('/relay/send',{channel:hostConnection.channel,seq:1,type:'HELLO',
            payload:{...hello,inventory}},host,403);
    }
    await tick(h,0,{seq:1,type:'HELLO',payload:hello});
    const guestReply=await tick(g,0,{seq:1,type:'INPUT',payload:input});
    assert.equal(guestReply.data.events[0].type,'HELLO');
    assert.deepEqual(guestReply.data.events[0].payload,hello);
    const hostReply=await tick(h,0,{seq:2,type:'STATE',payload});
    assert.equal(hostReply.data.events[0].from,guest.account);
    assert.deepEqual(hostReply.data.events[0].payload,input);
    const state=await tick(g,1);
    assert.equal(state.data.events[0].type,'STATE');
    assert.deepEqual(state.data.events[0].payload,payload);
    assert.deepEqual((await tick(g,2)).data.events,[]);
    const hClosed=once(h,'close');
    h.close();
    await hClosed;
    // O fechamento chega a cada extremidade em momentos distintos.
    let ended=false;
    for(let attempt=0;attempt<20;attempt++){
        if((await tick(g,2)).op==='error'){ended=true;break;}
        await delay(10);
    }
    assert.equal(ended,true);
});

test('vetores v1 e fuzz de 256 cargas inválidas preservam sequência e fila', async t => {
    const {req, make, advance} = await setup(t);
    const {host, h, peers: [{u, c}]} = await make();
    let next = 1;
    for (const {payload, status} of vectors.clientInputs) {
        await req('/relay/send', {channel: c.channel, seq: next, type: 'INPUT', payload}, u, status);
        if (status === 200) next++;
    }
    let seed = 713;
    for (let index = 0; index < 256; index++) {
        if (index % 32 === 0) advance(500);
        seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
        const invalid = [
            {x: seed + 2, y: 0}, {x: 0, y: [seed]}, {x: null, y: 0}, [{x: 1, y: 0}],
            {x: 1, y: 0, extra: seed}, seed, {y: 0}, 'invalid',
        ];
        await req('/relay/send', {channel: c.channel, seq: next, type: 'INPUT', payload: invalid[(seed >>> 16) % invalid.length]}, u, 403);
    }
    await req('/relay/send', {channel: c.channel, seq: next, type: 'INPUT', payload: {x: 0, y: 1}}, u);
    const {events} = await req('/relay/poll', {channel: h.channel, ack: 0}, host);
    assert.deepEqual(events.map(event => event.seq), [1, 2, 3]);
});

test('convidado recusa, anfitrião cancela e terceiros não podem revogar', async t => {
    const {req, register, friend} = await setup(t);
    const host = await register('Host');
    const client = await register('Cliente');
    const other = await register('Outro');
    await friend(host, client);
    const {id: room} = await req('/room/create', {max: 4}, host);
    await req('/room/invite', {room, account: client.account}, host);
    await req('/room/invite/cancel', {room, account: client.account}, other, 400);
    await req('/room/invite/decline', {room}, client);
    await req('/room/join', {room}, client, 400);
    await req('/room/invite', {room, account: client.account}, host);
    await req('/room/invite/cancel', {room, account: client.account}, host);
    await req('/room/join', {room}, client, 400);
});
const env={AUTOMATION0_ENV:'local'};
async function setup(t){let clock=1000000;const lab=createLab({env,clock:()=>clock});const {port}=await lab.listen(0);t.after(()=>lab.close());
    const base=`http://127.0.0.1:${port}`;
    async function req(path,b={},u,expected=200){const r=await fetch(base+path,{method:'POST',headers:{'Content-Type':'application/json',...(u?{Authorization:`Bearer ${u.token}`}:{})},body:JSON.stringify(b)});assert.equal(r.status,expected,`${path}: ${await r.clone().text()}`);return r.json();}
    const register=name=>req('/lab/register',{name});
    const friend=async(a,b)=>{await req('/friends/request',{code:b.code},a);const inbox=await req('/friends/inbox',{},b);assert(inbox.requests.some(v=>v.account===a.account));await req('/friends/accept',{account:a.account},b);};
    const ticket=(u,room)=>req('/relay/ticket',{room},u);
    const connect=async(u,room)=>{const {ticket:tk}=await ticket(u,room);return req('/relay/connect',{room,ticket:tk},u);};
    const make=async(n=2)=>{const host=await register('Host');const room=(await req('/room/create',{max:4},host)).id;const h=await connect(host,room);const peers=[];for(let i=1;i<n;i++){const u=await register('Jogador '+i);await friend(host,u);await req('/room/invite',{room,account:u.account},host);await req('/room/join',{room},u);peers.push({u,c:await connect(u,room)});}return {host,room,h,peers};};
    return {req,register,friend,ticket,connect,make,advance:ms=>{clock+=ms;},base};}
test('laboratório só inicia em loopback e nunca em produção',()=>{assert.doesNotThrow(()=>assertLocal(env,'127.0.0.1'));for(const [e,b] of [[{},'127.0.0.1'],[env,'0.0.0.0'],[{...env,NODE_ENV:'production'},'127.0.0.1'],[{...env,RAILWAY_PROJECT_ID:'x'},'127.0.0.1']])assert.throws(()=>assertLocal(e,b));});
test('HTTP real: eco UTF-8, identidade sintética, sessão e origem restrita',async t=>{const {req,register,base}=await setup(t);assert.equal((await req('/lab/echo',{value:'á'.repeat(1024)})).value.length,1024);const u=await register('Teste');assert.match(u.code,/^\d{10}$/);await req('/room/create',{max:4},undefined,401);const r=await fetch(base+'/lab/echo',{method:'POST',headers:{'Content-Type':'application/json',Origin:'https://example.invalid'},body:'{"value":"x"}'});assert.equal(r.status,403);await req('/session/logout',{},u);await req('/room/create',{max:4},u,401);});
test('quatro clientes HTTP: isolamento, papéis, ordem, deduplicação e ACK',async t=>{const {req,register,make,ticket}=await setup(t);const {host,room,h,peers}=await make(4);const stranger=await register('Visitante');await req('/room/view',{room},stranger,400);await req('/relay/ticket',{room},stranger,403);const {u,c}=peers[0];const msg={channel:c.channel,seq:1,type:'INPUT',payload:{x:1,y:0}};await req('/relay/send',msg,u);assert.equal((await req('/relay/send',msg,u)).duplicate,true);await req('/relay/send',{...msg,seq:3},u,409);await req('/relay/send',{...msg,payload:{x:-1,y:0}},u,409);await req('/relay/send',{...msg,type:'STATE',payload:{players:[]}},u,403);await req('/relay/poll',{channel:h.channel,ack:0},u,403);const poll=()=>req('/relay/poll',{channel:h.channel,ack:0},host);const events=(await poll()).events;assert.equal(events.length,1);assert.equal(events[0].from,u.account);assert.deepEqual((await poll()).events,events);await req('/relay/poll',{channel:h.channel,ack:2},host,409);assert.deepEqual((await req('/relay/poll',{channel:h.channel,ack:1},host)).events,[]);const state={players:peers.map(({u},i)=>({id:u.account,x:i,y:3}))};await req('/relay/send',{channel:h.channel,seq:1,type:'STATE',payload:state},host);for(const {u,c} of peers){const e=(await req('/relay/poll',{channel:c.channel,ack:0},u)).events;assert.equal(e.length,1);assert.deepEqual(e[0].payload,state);}const {ticket:tk}=await ticket(u,room);await req('/relay/connect',{room,ticket:tk},stranger,403);});
test('host perde conexão: filas antigas invalidadas, graça de 30s e ticket único',async t=>{const {req,make,ticket,connect,advance}=await setup(t);const {host,room,h,peers:[{u,c}]}=await make();await req('/relay/disconnect',{channel:h.channel},host);await req('/relay/poll',{channel:c.channel,ack:0},u,403);advance(29000);const {ticket:tk}=await ticket(host,room);const h2=await req('/relay/connect',{room,ticket:tk},host);assert.notEqual(h.channel,h2.channel);await connect(u,room);await req('/relay/disconnect',{channel:h2.channel},host);await req('/relay/connect',{room,ticket:tk},host,400);advance(30000);await req('/relay/ticket',{room},host,400);assert.equal((await req('/room/notifications',{},u)).notices.at(-1).reason,'host_timeout');});
test('bloqueio revoga canal imediatamente; suspensão não tem rota pública',async t=>{const {req,make}=await setup(t);const {host,room,peers:[{u,c}]}=await make();await req('/moderation/block',{account:u.account},host);await req('/relay/poll',{channel:c.channel,ack:0},u,403);await req('/relay/ticket',{room},u,403);await req('/moderation/suspend',{account:host.account},u,404);});
test('fila cheia desconecta consumidor lento sem aceitar comando novo',async t=>{const {req,make}=await setup(t);const {host,h,peers:[{u,c}]}=await make();for(let seq=1;seq<=64;seq++)await req('/relay/send',{channel:c.channel,seq,type:'INPUT',payload:{x:1,y:0}},u);await req('/relay/send',{channel:c.channel,seq:65,type:'INPUT',payload:{x:1,y:0}},u,409);await req('/relay/poll',{channel:h.channel,ack:0},host,403);});
test('timeout sem heartbeat encerra canais e mantém prazo de reconexão',async t=>{const {req,make,advance,connect}=await setup(t);const {host,room,h}=await make();advance(10000);await req('/relay/poll',{channel:h.channel,ack:0},host,403);advance(29000);assert.equal((await connect(host,room)).role,'host');});
test('ticket anterior revogado ao emitir outro ou sair e voltar à sala',async t=>{const {req,make,ticket}=await setup(t);const {host,room,peers:[{u,c}]}=await make();await req('/relay/disconnect',{channel:c.channel},u);const old=(await ticket(u,room)).ticket;const newer=(await ticket(u,room)).ticket;await req('/relay/connect',{room,ticket:old},u,400);await req('/room/leave',{room},u);await req('/room/invite',{room,account:u.account},host);await req('/room/join',{room},u);await req('/relay/connect',{room,ticket:newer},u,400);const fresh=(await ticket(u,room)).ticket;assert.equal((await req('/relay/connect',{room,ticket:fresh},u)).role,'client');});
test('duas salas: estado não é encaminhado entre mundos',async t=>{const {req,make}=await setup(t);const a=await make(),b=await make();const {u,c}=a.peers[0];await req('/relay/send',{channel:c.channel,seq:1,type:'INPUT',payload:{x:0,y:1}},u);assert.equal((await req('/relay/poll',{channel:b.h.channel,ack:0},b.host)).events.length,0);assert.equal((await req('/relay/poll',{channel:a.h.channel,ack:0},a.host)).events.length,1);});
test('duas conexões simultâneas não reutilizam ticket',async t=>{const {req,register,ticket,base}=await setup(t);const u=await register('Host');const room=(await req('/room/create',{max:4},u)).id;const tk=(await ticket(u,room)).ticket;const connect=()=>fetch(base+'/relay/connect',{method:'POST',headers:{'Content-Type':'application/json',Authorization:`Bearer ${u.token}`},body:JSON.stringify({room,ticket:tk})});const r=await Promise.all([connect(),connect()]);assert.equal(r.filter(v=>v.status===200).length,1);assert.equal(r.filter(v=>v.status>=400).length,1);await Promise.all(r.map(v=>v.text()));});
test('arena de movimento: código de uso único, entrada, posição e saída', async t=>{
    const {req,register,connect}=await setup(t);
    const host=await register('Anfitrião'), client=await register('Convidado'), other=await register('Outro');
    const room=(await req('/lab/movement/create',{},host)).id;
    await req('/lab/movement/join',{room},client,403);
    const h=await connect(host,room);
    assert.equal((await req('/lab/movement/join',{room},client)).host,host.account);
    await req('/lab/movement/join',{room},other,403);
    const c=await connect(client,room);
    const input={x:1,y:-1};
    await req('/relay/send',{channel:c.channel,seq:1,type:'INPUT',payload:input},client);
    const poll=()=>req('/relay/poll',{channel:h.channel,ack:0},host);
    const first=await poll();
    assert.deepEqual(first.connected,[host.account,client.account]);
    assert.deepEqual(first.events[0].payload,input);
    const state={players:[{id:host.account,x:520,y:400},{id:client.account,x:761,y:399}]};
    await req('/relay/send',{channel:h.channel,seq:1,type:'STATE',payload:state},host);
    const snapshot=await req('/relay/poll',{channel:c.channel,ack:0},client);
    assert.deepEqual(snapshot.events[0].payload,state);
    await req('/session/logout',{},client);
    assert.deepEqual((await poll()).connected,[host.account]);
});
test('mensagens inválidas e tentativa de assumir identidade rejeitadas',async t=>{const {req,make,base}=await setup(t);const {host,h,peers:[{u,c}]}=await make();const msg={channel:c.channel,seq:1,type:'INPUT',payload:{x:0,y:1}};for(const bad of [{...msg,seq:-1},{...msg,payload:{x:0.5,y:0}},{...msg,payload:{x:0,y:1,from:host.account}},{...msg,from:host.account},{...msg,type:'CHAT'}]){const r=await fetch(base+'/relay/send',{method:'POST',headers:{'Content-Type':'application/json',Authorization:`Bearer ${u.token}`},body:JSON.stringify(bad)});assert(r.status>=400);await r.text();}await req('/relay/send',msg,u);await req('/relay/send',{channel:h.channel,seq:1,type:'STATE',payload:{players:[{id:'outsider',x:0,y:0}]}},host,400);await req('/relay/send',{channel:h.channel,seq:1,type:'STATE',payload:{players:[{id:u.account,x:1e20,y:0}]}},host,400);const r=await fetch(base+'/relay/send',{method:'POST',headers:{'Content-Type':'application/json',Authorization:`Bearer ${u.token}`},body:'{'});assert.equal(r.status,400);});
test('limite de mensagem encerra requisição acima de 64 KiB',async t=>{const {base}=await setup(t);await assert.rejects(fetch(base+'/lab/echo',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({value:'a'.repeat(70000)})}));});
