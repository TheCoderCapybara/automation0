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
test('fila cheia de comandos desconecta consumidor lento e informa o motivo',async t=>{
    const {req,make,base}=await setup(t);
    const {host,h,peers:[{u,c}]}=await make();
    // Comandos não são coalescidos: cada um ocupa um lugar na fila do anfitrião.
    const command={x:1,y:0,bag:{op:'close'}};
    for(let seq=1;seq<=64;seq++)await req('/relay/send',{channel:c.channel,seq,type:'INPUT',payload:command},u);
    await req('/relay/send',{channel:c.channel,seq:65,type:'INPUT',payload:command},u,409);
    const reply=await fetch(base+'/relay/poll',{method:'POST',headers:{'Content-Type':'application/json',Authorization:`Bearer ${host.token}`},
        body:JSON.stringify({channel:h.channel,ack:0})});
    assert.equal(reply.status,403);
    assert.equal((await reply.json()).reason,'fila_cheia');
});
test('timeout sem heartbeat encerra canais e mantém prazo de reconexão',async t=>{const {req,make,advance,connect}=await setup(t);const {host,room,h}=await make();advance(20000);await req('/relay/poll',{channel:h.channel,ack:0},host,403);advance(29000);assert.equal((await connect(host,room)).role,'host');});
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

// Estado de mundo grande e válido para o relay: 32 depósitos com 10 pilhas cheias (cerca de 17 KB).
function bigWorld(){
    const slots=Array.from({length:10},(_,slot)=>({slot,type:'plank',qty:50}));
    const depots=Array.from({length:32},(_,i)=>({x:100+i,y:200,hp:100,key:i+1,slots,enabled:true,filter:'',reserve:0}));
    return {broken:[],depots,nodes:[]};
}

test('atraso do anfitrião: movimento puro é coalescido e o canal sobrevive',async t=>{
    const {req,make}=await setup(t);
    const {host,h,peers:[{u,c}]}=await make();
    // 100 entradas em 100 ticks sem o anfitrião consultar: antes, a fila enchia aos 64 e derrubava a sessão.
    for(let seq=1;seq<=100;seq++)await req('/relay/send',{channel:c.channel,seq,type:'INPUT',payload:{x:seq%2?1:-1,y:0}},u);
    const {events}=await req('/relay/poll',{channel:h.channel,ack:0},host);
    assert(events.length<=9,'fila deve ficar curta, tinha '+events.length);
    assert.deepEqual(events.map(e=>e.delivery),events.map((_,i)=>i+1),'entrega contígua');
    assert.equal(events.at(-1).seq,100);
    assert.equal(events.at(-1).payload.x,-1);
});

test('STATE antigo não entregue é substituído pelo mais novo, com entrega contígua',async t=>{
    const {req,make}=await setup(t);
    const {host,h,peers:[{u,c}]}=await make();
    for(let seq=1;seq<=5;seq++)await req('/relay/send',{channel:h.channel,seq,type:'STATE',payload:{players:[{id:host.account,x:seq*10,y:5}]}},host);
    const first=await req('/relay/poll',{channel:c.channel,ack:0},u);
    assert.equal(first.events.length,1);
    assert.equal(first.events[0].payload.players[0].x,50);
    assert.equal(first.events[0].delivery,1);
    // Depois da confirmação, o próximo STATE entra com o número seguinte.
    await req('/relay/send',{channel:h.channel,seq:6,type:'STATE',payload:{players:[{id:host.account,x:60,y:5}]}},host);
    const next=await req('/relay/poll',{channel:c.channel,ack:1},u);
    assert.deepEqual(next.events.map(e=>e.delivery),[2]);
});

test('resposta do relay nunca passa de 64 KiB mesmo com snapshots grandes acumulados',async t=>{
    const {req,make}=await setup(t);
    const {host,h,peers:[{u,c}]}=await make();
    const payload=()=>({players:[{id:host.account,x:1,y:1}],drops:[],world:bigWorld()});
    for(let seq=1;seq<=20;seq++)await req('/relay/send',{channel:h.channel,seq,type:'STATE',payload:payload()},host);
    const reply=await req('/relay/poll',{channel:c.channel,ack:0},u);
    assert.equal(reply.events.length,1);
    assert(JSON.stringify(reply).length<65536,'resposta com '+JSON.stringify(reply).length+' bytes');
});

test('canal ocioso informa o motivo na chamada seguinte',async t=>{
    const {req,make,advance,base}=await setup(t);
    const {host,h}=await make();
    advance(20000);
    const reply=await fetch(base+'/relay/poll',{method:'POST',headers:{'Content-Type':'application/json',Authorization:`Bearer ${host.token}`},
        body:JSON.stringify({channel:h.channel,ack:0})});
    assert.equal(reply.status,403);
    assert.equal((await reply.json()).reason,'ocioso');
});

test('modo túnel: pedido com cabeçalho de proxy exige a chave; acesso local direto segue sem chave', {timeout: 10000}, async t=>{
    const key='0123456789abcdef0123456789abcdef';
    assert.throws(()=>createLab({env,tunnelKey:'curta'}));
    const lab=createLab({env,tunnelKey:key});
    const {port}=await lab.listen(0);
    t.after(()=>lab.close());
    const base=`http://127.0.0.1:${port}`;
    const proxy={'X-Forwarded-For':'203.0.113.9','Content-Type':'application/json'};
    const call=headers=>fetch(base+'/lab/register',{method:'POST',headers,body:JSON.stringify({name:'Amigo'})});
    assert.equal((await call({'Content-Type':'application/json'})).status,200);
    assert.equal((await call(proxy)).status,403);
    assert.equal((await call({...proxy,'X-A0-Key':'f'.repeat(32)})).status,403);
    assert.equal((await call({...proxy,'X-A0-Key':key})).status,200);
    const wsOk=url=>new Promise(resolve=>{
        const ws=new WebSocket(url,{headers:{'X-Forwarded-For':'203.0.113.9'}});
        ws.once('open',()=>{ws.terminate();resolve(true);});
        ws.once('error',()=>resolve(false));
    });
    assert.equal(await wsOk(`ws://127.0.0.1:${port}/movement`),false);
    assert.equal(await wsOk(`ws://127.0.0.1:${port}/movement?k=${'f'.repeat(32)}`),false);
    assert.equal(await wsOk(`ws://127.0.0.1:${port}/movement?k=${key}`),true);
});

test('sem túnel configurado, qualquer cabeçalho de proxy continua recusado', async t=>{
    const {base}=await setup(t);
    const r=await fetch(base+'/lab/register',{method:'POST',headers:{'Content-Type':'application/json','X-Forwarded-For':'203.0.113.9','X-A0-Key':'a'.repeat(32)},body:'{"name":"x"}'});
    assert.equal(r.status,403);
});

test('mundo real: centenas de recursos quebrados e machucados passam; acima do limite é recusado',async t=>{
    const {req,make}=await setup(t);
    const {host,h}=await make();
    const world=(broken,nodes)=>({players:[{id:host.account,x:1,y:1}],drops:[],world:{
        broken:Array.from({length:broken},(_,i)=>({x:i,y:7})),depots:[],
        nodes:Array.from({length:nodes},(_,i)=>({x:i,y:9,hp:10}))}});
    await req('/relay/send',{channel:h.channel,seq:1,type:'STATE',payload:world(500,60)},host);
    await req('/relay/send',{channel:h.channel,seq:2,type:'STATE',payload:world(513,0)},host,403);
});

test('recusa do estado do mundo informa qual parte falhou',async t=>{
    const {req,make}=await setup(t);
    const {host,h}=await make();
    const depot={x:1,y:1,hp:100,key:1,slots:[],enabled:true,filter:'',reserve:33};
    const body={channel:h.channel,seq:1,type:'STATE',payload:{players:[{id:host.account,x:1,y:1}],drops:[],world:{broken:[],depots:[depot],nodes:[]}}};
    const res=await req('/relay/send',body,host,403);
    assert.equal(res.reason,'mundo:construcao_reserva:33');
});

test('laboratório gera código de sala com 5 dígitos, sem repetir salas ativas',async t=>{
    const {req,register}=await setup(t);
    const ids=new Set();
    for(let i=0;i<8;i++){
        const u=await register('Anfitrião '+i);
        const room=await req('/lab/movement/create',{},u);
        assert.match(room.id,/^[1-9]\d{4}$/);
        ids.add(room.id);
    }
    assert.equal(ids.size,8);
});

test('convidado: receita de qualquer item do catálogo é aceita; comando inválido informa o motivo',async t=>{
    const {req,make}=await setup(t);
    const {h,peers:[{u,c}]}=await make();
    await req('/relay/send',{channel:c.channel,seq:1,type:'INPUT',payload:{x:0,y:0,bag:{op:'craft',recipe:'tabua_polida',amount:5}}},u);
    const bad=await req('/relay/send',{channel:c.channel,seq:2,type:'INPUT',payload:{x:0,y:0,bag:{op:'craft',recipe:'Receita Inválida',amount:5}}},u,403);
    assert.match(bad.reason,/^entrada:bag:/);
    void h;
});

test('estado da mochila aceita o aviso de construção em uso e recusa valor inválido',async t=>{
    const {req,make}=await setup(t);
    const {host,h}=await make();
    const bag=busy=>({slots:[],hand:[],bar:Array(10).fill(''),selected:0,jobs:[],target:0,...(busy===undefined?{}:{busy})});
    const state=(seq,b)=>({channel:h.channel,seq,type:'STATE',payload:{players:[{id:host.account,x:1,y:1}],drops:[],world:{broken:[],depots:[],nodes:[],bag:b}}});
    await req('/relay/send',state(1,bag()),host);
    await req('/relay/send',state(2,bag(0)),host);
    await req('/relay/send',state(3,bag(7)),host);
    await req('/relay/send',state(4,bag(-3)),host,403);
});

test('convidado pede para posicionar a construção que está na mão',async t=>{
    const {req,make}=await setup(t);
    const {peers:[{u,c}]}=await make();
    const input=(seq,bag)=>({channel:c.channel,seq,type:'INPUT',payload:{x:0,y:0,bag}});
    await req('/relay/send',input(1,{op:'build_hand'}),u);
    await req('/relay/send',input(2,{op:'build_hand',type:'esteira'}),u,403);
});

test('comando de clique do convidado exige shift booleano',async t=>{
    const {req,make}=await setup(t);
    const {peers:[{u,c}]}=await make();
    const click=(seq,shift)=>({channel:c.channel,seq,type:'INPUT',payload:{x:0,y:0,bag:{op:'left',slot:1000,depot:1,shift}}});
    await req('/relay/send',click(1,false),u);
    await req('/relay/send',click(2,0),u,403);
});

test('estado do mundo: relógio, caixa do grupo e recursos novos são aceitos; valores inválidos recusados',async t=>{
    const {req,make}=await setup(t);
    const {host,h}=await make();
    const clock={day:3,timer:4100,money:250,state:'playing',tax:60};
    const world=extra=>({broken:[{x:64,y:64}],broken_total:900,depots:[],nodes:[{x:96,y:32,hp:40}],
        spawned:[{x:32,y:32,type:'coal'},{x:96,y:96,type:'tree'}],clock,...extra});
    const send=(seq,w,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'STATE',
        payload:{players:[{id:host.account,x:1,y:1}],drops:[],world:w}},host,expected);
    await send(1,world());
    await send(2,world({clock:{...clock,state:'upgrades'}}));
    const bad=await send(3,world({clock:{...clock,state:'outro'}}),403);
    assert.equal(bad.reason,'mundo:relogio_invalido');
    assert.equal((await send(4,world({spawned:[{x:1,y:1,type:'Árvore'}]}),403)).reason,'mundo:recursos_novos_invalidos');
    await send(5,world({extra:1}),403);
});

test('votação do dia: voto do convidado, venda na caixa e relógio com opções são aceitos',async t=>{
    const {req,make}=await setup(t);
    const {host,h,peers:[{u,c}]}=await make();
    // Convidado vota e vende
    await req('/relay/send',{channel:c.channel,seq:1,type:'INPUT',payload:{x:0,y:0,vote:2}},u);
    await req('/relay/send',{channel:c.channel,seq:2,type:'INPUT',payload:{x:0,y:0,bag:{op:'sell',depot:1000000,amount:0}}},u);
    await req('/relay/send',{channel:c.channel,seq:3,type:'INPUT',payload:{x:0,y:0,bag:{op:'sell',depot:1000000,amount:1}}},u);
    await req('/relay/send',{channel:c.channel,seq:4,type:'INPUT',payload:{x:0,y:0,vote:3}},u,403);
    await req('/relay/send',{channel:c.channel,seq:4,type:'INPUT',payload:{x:0,y:0,bag:{op:'sell',depot:1000000,amount:7}}},u,403);
    // Anfitrião envia relógio com cartas, votos e níveis
    const clock={day:2,timer:100,money:40,state:'upgrades',tax:30,options:['harvest','tech_mining','spec_speed_wood'],
        votes:[0,1,0],vote_left:25,levels:[{key:'harvest',level:2}],techs:['mining']};
    const state=(seq,cl)=>({channel:h.channel,seq,type:'STATE',payload:{players:[{id:host.account,x:1,y:1}],drops:[{x:5,y:6,type:'log'}],
        world:{broken:[],depots:[],nodes:[],clock:cl}}});
    await req('/relay/send',state(1,clock),host);
    assert.equal((await req('/relay/send',state(2,{...clock,options:['a','b','c','d']}),host,403)).reason,'mundo:relogio_invalido');
    await req('/relay/send',state(3,{...clock,votes:[9]}),host,403);
});

test('estado do mundo: caixas de venda de pé e itens soltos com identificador são aceitos',async t=>{
    const {req,make}=await setup(t);
    const {host,h}=await make();
    const send=(seq,world,drops,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'STATE',
        payload:{players:[{id:host.account,x:1,y:1}],drops,world}},host,expected);
    const world=extra=>({broken:[],depots:[],nodes:[],...extra});
    await send(1,world({sell:[1057012]}),[{x:5,y:6,type:'log',id:12}]);
    await send(2,world({sell:[]}),[{x:5,y:6,type:'log'}]);
    await send(3,world({sell:[0]}),[],403);
    await send(4,world({sell:Array.from({length:17},(_,i)=>i+1)}),[],403);
    await send(5,world(),[{x:5,y:6,type:'log',id:0}],400);
});

test('estado do mundo: jazidas com vida e reserva são aceitas; reserva zerada é recusada',async t=>{
    const {req,make}=await setup(t);
    const {host,h}=await make();
    const send=(seq,deposits,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'STATE',
        payload:{players:[{id:host.account,x:1,y:1}],drops:[],world:{broken:[],depots:[],nodes:[],deposits,
            spawned:[{x:64,y:64,type:'jazida'},{x:96,y:64,type:'cow'}]}}},host,expected);
    await send(1,[{x:64,y:64,hp:120,reserve:149}]);
    await send(2,[{x:64,y:64,hp:0,reserve:1}]);
    await send(3,[{x:64,y:64,hp:120,reserve:0}],403);
    await send(4,Array.from({length:17},(_,i)=>({x:i,y:0,hp:1,reserve:1})),403);
});

test('mundo cooperativo para 4: sala aceita 3 convidados, mochilas por conta e construções em uso',async t=>{
    const {req,register,connect}=await setup(t);
    const host=await register('Anfitrião');
    await req('/lab/movement/create',{max:5},host,400);
    await req('/lab/movement/create',{max:1},host,400);
    const room=(await req('/lab/movement/create',{max:4},host)).id;
    const h=await connect(host,room);
    const guests=[];
    for(const name of ['A','B','C']){
        const user=await register(name);
        await req('/lab/movement/join',{room},user);
        guests.push({user,c:await connect(user,room)});
    }
    // Sala cheia: o quarto convidado não entra
    await req('/lab/movement/join',{room},await register('D'),403);
    const poll=await req('/relay/poll',{channel:h.channel,ack:0},host);
    assert.equal(poll.connected.length,4);
    const bag=taken=>({slots:[],hand:[],bar:Array(10).fill(''),selected:0,jobs:[],target:0,taken});
    const bags=Object.fromEntries(guests.map((g,i)=>[g.user.account,bag([i+1])]));
    const state=(seq,world,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'STATE',
        payload:{players:[{id:host.account,x:1,y:1},...guests.map(g=>({id:g.user.account,x:2,y:2}))],drops:[],
            world:{broken:[],depots:[],nodes:[],...world}}},host,expected);
    await state(1,{bags});
    await state(2,{bags:{...bags,x1:bag([]),x2:bag([])}},403);
    await state(3,{bags:{[guests[0].user.account]:bag([1,2,3,4])}},403);
    await state(4,{bags:{[guests[0].user.account]:bag([0])}},403);
    // Cada convidado recebe o HELLO destinado a ele
    for(const [i,g] of guests.entries()){
        await req('/relay/send',{channel:h.channel,seq:2+i,type:'HELLO',
            payload:{seed:1,n:4,player_id:g.user.account,world:true,inventory:[]}},host);
    }
    for(const g of guests){
        const hellos=(await req('/relay/poll',{channel:g.c.channel,ack:0},g.user)).events.filter(e=>e.type==='HELLO');
        assert.equal(hellos.length,1);
        assert.equal(hellos[0].payload.player_id,g.user.account);
    }
});

test('estado do mundo: extrator mineral com 5 saídas e combustível mineral é aceito; tipo desconhecido é recusado',async t=>{
    const {req,make}=await setup(t);
    const {host,h}=await make();
    const machine=(type,output,fuel)=>({x:64,y:64,hp:50,key:3,slots:[],enabled:false,filter:'',reserve:0,type,output,
        fuel,fuel_timer:0,fuel_duration:0,recipe:-1,timer:30,duration:180});
    const send=(seq,depot,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'STATE',
        payload:{players:[{id:host.account,x:1,y:1}],drops:[],world:{broken:[],depots:[depot],nodes:[]}}},host,expected);
    const out=n=>Array.from({length:n},(_,i)=>({slot:i,type:'ore_iron',qty:2}));
    await send(1,machine('extrator_mineral',out(5),[{type:'ore_coal',qty:3}]));
    await send(2,machine('cabana_extracao',out(5),[{type:'banana',qty:2}]));
    await send(2,machine('extrator_mineral',out(6),[]),403);
    await send(3,machine('serraria',out(6),[]),403);
    await send(4,machine('Forno!',[],[]),403);
    // Comandos do convidado nos slots de saída do extrator
});

test('esteiras: estado com até 128 esteiras e comando de posicionar com direção',async t=>{
    const {req,make}=await setup(t);
    const {host,h,peers:[{u,c}]}=await make();
    const belt=(i,extra={})=>({x:16+32*i,y:16,hp:40,key:10+i,type:'esteira',a:90,item:'',p:0,...extra});
    const send=(seq,belts,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'STATE',
        payload:{players:[{id:host.account,x:1,y:1}],drops:[],world:{broken:[],depots:[],nodes:[],belts}}},host,expected);
    await send(1,[belt(0,{item:'ore_iron',p:55}),belt(1,{type:'esteira_direita',a:270})]);
    await send(2,[belt(0,{a:45})],403);
    await send(3,[belt(0,{p:101})],403);
    await send(4,[belt(0,{type:'Forno!'})],403);
    await send(5,[belt(0),belt(1,{key:10})],403);
    await send(6,Array.from({length:129},(_,i)=>belt(i)),403);
    const place=(seq,world,expected=200)=>req('/relay/send',{channel:c.channel,seq,type:'INPUT',payload:{x:0,y:0,world}},u,expected);
    await place(1,{kind:'place',x:100,y:100,type:'esteira',angle:90});
    await place(2,{kind:'place',x:100,y:100,type:'esteira',angle:45},403);
    await place(3,{kind:'place',x:100,y:100,type:'Forno!',angle:0},403);
});

test('macaco: cabana de extração pode ser posicionada e o macaco selvagem aparece no estado',async t=>{
    const {req,make}=await setup(t);
    const {host,h,peers:[{u,c}]}=await make();
    await req('/relay/send',{channel:h.channel,seq:1,type:'STATE',payload:{players:[{id:host.account,x:1,y:1}],drops:[],
        world:{broken:[],depots:[],nodes:[],spawned:[{x:96,y:96,type:'monkey'}]}}},host);
    await req('/relay/send',{channel:c.channel,seq:1,type:'INPUT',payload:{x:0,y:0,world:{kind:'place',x:200,y:200,type:'cabana_extracao'}}},u);
});

test('energia: gerador, poste, painel solar e acumulador entram no estado e podem ser posicionados',async t=>{
    const {req,make}=await setup(t);
    const {host,h,peers:[{u,c}]}=await make();
    const node=(type,key)=>({x:64*key,y:64,hp:50,key,slots:[],enabled:false,filter:'',reserve:0,type,output:[],
        fuel:type==='gerador'?[{type:'log',qty:4}]:[],fuel_timer:0,fuel_duration:0,recipe:-1,timer:0,duration:0});
    await req('/relay/send',{channel:h.channel,seq:1,type:'STATE',payload:{players:[{id:host.account,x:1,y:1}],drops:[],
        world:{broken:[],depots:['gerador','poste','painel_solar','acumulador'].map((t2,i)=>node(t2,i+1)),nodes:[]}}},host);
    let seq=1;
    for(const type of ['gerador','poste','painel_solar','acumulador'])
        await req('/relay/send',{channel:c.channel,seq:seq++,type:'INPUT',payload:{x:0,y:0,world:{kind:'place',x:200,y:200,type}}},u);
});

test('catálogo completo: qualquer máquina com direção e modo é aceita; formato inválido é recusado',async t=>{
    const {req,make}=await setup(t);
    const {host,h}=await make();
    const machine=(type,extra={})=>({x:64,y:64,hp:50,key:3,slots:[{slot:0,type:'ore_iron',qty:3}],enabled:false,filter:'',reserve:0,type,
        output:[{slot:0,type:'iron_plate',qty:1}],fuel:[{type:'charcoal',qty:2}],fuel_timer:5,fuel_duration:90,recipe:7,timer:12,duration:90,...extra});
    const send=(seq,depot,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'STATE',
        payload:{players:[{id:host.account,x:1,y:1}],drops:[],world:{broken:[],depots:[depot],nodes:[]}}},host,expected);
    await send(1,machine('fundicao',{angle:270,mode:1}));
    await send(2,machine('fundicao',{angle:45}),403);
    await send(3,machine('fundicao',{mode:10}),403);
    await send(4,machine('fundicao',{recipe:100}),403);
    await send(5,machine('deposito'),403);
    await send(6,{...machine('fundicao'),extra:1},403);
});

test('sem limites fixos: fatias de construções e esteiras com listas de chaves, extras e ajustes do convidado',async t=>{
    const {req,make}=await setup(t);
    const {host,h,peers:[{u,c}]}=await make();
    const depot=(key,extra={})=>({x:32*key,y:32,hp:50,key,slots:[],enabled:false,filter:'',reserve:0,...extra});
    const machine=(key,extra={})=>depot(key,{type:'fundicao',output:[],fuel:[],fuel_timer:0,fuel_duration:0,recipe:-1,timer:0,duration:0,
        angle:90,mode:1,produced:12,modules:[1,0,4],...extra});
    const send=(seq,world,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'STATE',
        payload:{players:[{id:host.account,x:1,y:1}],drops:[],world:{broken:[],depots:[],nodes:[],...world}}},host,expected);
    const keys=n=>Array.from({length:n},(_,i)=>i+1);
    // Fatia pequena + lista com 300 chaves
    await send(1,{depots:[depot(1,{angle:180,modules:[0,0,2]}),machine(2)],depot_keys:keys(300),
        belts:[{x:16,y:16,hp:40,key:900,type:'divisor',a:0,item:'',p:0,filter:'log',demand:true}],belt_keys:keys(600)});
    await send(2,{depots:[machine(2,{modules:[5,0,0]})]},403);
    await send(3,{depots:[machine(2,{roles:[0,1,2,3]})]},403);
    await send(4,{depot_keys:[1,1]},403);
    await send(5,{depot_keys:keys(1025)},403);
    await send(6,{belts:[],belt_keys:keys(2049)},403);
    await send(7,{depots:Array.from({length:65},(_,i)=>depot(i+1))},403);
    await send(8,{belts:[{x:16,y:16,hp:40,key:9,type:'divisor',a:0,item:'',p:0,filter:'log'}]},403);
    // Ajustes de máquina pedidos pelo convidado
    let seq=1;
    const bag=b=>req('/relay/send',{channel:c.channel,seq:seq,type:'INPUT',payload:{x:0,y:0,bag:b}},u,200).then(()=>seq++);
    const bad=b=>req('/relay/send',{channel:c.channel,seq:seq,type:'INPUT',payload:{x:0,y:0,bag:b}},u,403);
    await bag({op:'mode',depot:2,value:1});
    await bag({op:'rotate',depot:2});
    await bag({op:'repair',depot:2});
    await bag({op:'role',depot:2,value:4});
    await bag({op:'demand',depot:2});
    await bag({op:'dfilter',depot:2});
    await bag({op:'module',depot:2,slot:2,remove:false});
    await bag({op:'paste',depot:2,type:'fundicao',angle:270,mode:0,enabled:true,filter:'',export_filter:'log',reserve:25});
    await bad({op:'mode',depot:2,value:10});
    await bad({op:'role',depot:2,value:5});
    await bad({op:'module',depot:2,slot:3,remove:false});
    await bad({op:'paste',depot:2,type:'fundicao',angle:45,mode:0,enabled:true,filter:'',export_filter:'',reserve:0});
    await bad({op:'rotate',depot:0});
});

test('mundo salvo: fatia de recursos e lista de posições são aceitas; excesso é recusado',async t=>{
    const {req,make}=await setup(t);
    const {host,h}=await make();
    const send=(seq,world,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'STATE',
        payload:{players:[{id:host.account,x:1,y:1}],drops:[],world:{broken:[],depots:[],nodes:[],...world}}},host,expected);
    const slice=n=>Array.from({length:n},(_,i)=>({x:32+64*i,y:96,type:i%2?'rock':'tree'}));
    await send(1,{res_slice:slice(64),res_keys:[1,2,3,4095*4096+4095]});
    await send(2,{res_slice:slice(65)},403);
    await send(3,{res_keys:[1,1]},403);
    await send(4,{res_keys:[-1]},403);
    await send(5,{res_keys:Array.from({length:4097},(_,i)=>i)},403);
});

test('ilhas, pontes e caixas de venda: pedido de compra e listas no estado do mundo',async t=>{
    const {req,make}=await setup(t);
    const {host,h,peers:[{u,c}]}=await make();
    const state=(seq,extra,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'STATE',
        payload:{players:[{id:host.account,x:1,y:1}],drops:[],world:{broken:[],depots:[],nodes:[],...extra}}},host,expected);
    await state(1,{lands:[0,3,7],bridges:[{x:96,y:96}],sell_places:[{x:128,y:128}]});
    await state(2,{lands:[0,-1]},403);
    await state(2,{bridges:[{x:99999,y:96}]},403);
    await state(2,{sell_places:Array.from({length:17},(_,i)=>({x:32*i,y:32}))},403);
    const input=(seq,world,expected=200)=>req('/relay/send',{channel:c.channel,seq,type:'INPUT',payload:{x:0,y:0,world}},u,expected);
    await input(1,{kind:'land',x:2,y:3});
    await input(2,{kind:'land',x:300,y:3},403);
    await input(3,{kind:'land',x:2,y:3,type:'x'},403);
    await input(2,{kind:'place',x:200,y:200,type:'bridge',angle:0});
    await input(3,{kind:'place',x:200,y:200,type:'sell_box',angle:0});
});

test('respostas HTTP levem Content-Length (sem chunked) para o cliente do GameMaker',async t=>{
    const {base}=await setup(t);
    const res=await fetch(base+'/lab/register',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({name:'Teste'})});
    const text=await res.text();
    assert.equal(res.headers.get('content-length'),String(Buffer.byteLength(text)));
    assert.equal(res.headers.get('transfer-encoding'),null);
    assert.match(res.headers.get('cache-control'),/no-transform/);
});

test('conquistas no relógio do estado e pedido de prospecção removido',async t=>{
    const {req,make}=await setup(t);
    const {host,h,peers:[{u,c}]}=await make();
    const clock=(extra)=>({day:3,timer:100,money:50,state:'playing',tax:30,...extra});
    const state=(seq,c2,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'STATE',
        payload:{players:[{id:host.account,x:1,y:1}],drops:[],world:{broken:[],depots:[],nodes:[],clock:c2}}},host,expected);
    await state(1,clock({achievements:['tax_edge','big_sale']}));
    await state(2,clock({achievements:['Inválida!']}),403);
    await state(2,clock({achievements:Array.from({length:13},(_,i)=>'a'+i)}),403);
    const input=(seq,world,expected=200)=>req('/relay/send',{channel:c.channel,seq,type:'INPUT',payload:{x:0,y:0,world}},u,expected);
    // A prospecção foi removida do jogo: o relay recusa esse tipo de pedido
    await input(1,{kind:'prospect',x:640,y:480},403);
});

test('sala de espera: regras do anfitrião, "pronto" do convidado, coalescência e entradas inválidas',async t=>{
    const {req,make}=await setup(t);
    const {host,h,peers:[{u,c},{u:u2,c:c2}]}=await make(3);
    const rules=(over={})=>({phase:'wait',seed:123,scenario:'standard',economy:'classic',mods:[],ready:[],...over});
    const sendHost=(seq,payload,expected=200)=>req('/relay/send',{channel:h.channel,seq,type:'LOBBY',payload},host,expected);
    await sendHost(1,rules());
    await sendHost(2,rules({ready:[u.account]}));
    // O segundo LOBBY substitui o primeiro (ainda não entregue) e a entrega continua contígua
    const first=await req('/relay/poll',{channel:c.channel,ack:0},u);
    assert.equal(first.events.length,1);
    assert.equal(first.events[0].type,'LOBBY');
    assert.deepEqual(first.events[0].payload.ready,[u.account]);
    // Início da partida
    await sendHost(3,rules({phase:'start',seed:777,scenario:'forest',economy:'industry',mods:['rain','boom'],ready:[u.account,u2.account]}));
    const start=await req('/relay/poll',{channel:c2.channel,ack:0},u2);
    assert.equal(start.events.at(-1).payload.phase,'start');
    assert.equal(start.events.at(-1).payload.seed,777);
    // Convidado informa que está pronto; o anfitrião recebe só do remetente
    await req('/relay/send',{channel:c.channel,seq:1,type:'LOBBY',payload:{ready:true}},u);
    await req('/relay/send',{channel:c.channel,seq:2,type:'LOBBY',payload:{ready:false}},u);
    const got=await req('/relay/poll',{channel:h.channel,ack:0},host);
    const lobby=got.events.filter(e=>e.type==='LOBBY');
    assert.equal(lobby.length,1,'o mais novo substitui o anterior ainda não entregue');
    assert.equal(lobby[0].from,u.account);
    assert.equal(lobby[0].payload.ready,false);
    // Entradas inválidas
    await sendHost(4,rules({phase:'jogando'}),403);
    await sendHost(4,rules({seed:-1}),403);
    await sendHost(4,rules({seed:1.5}),403);
    await sendHost(4,rules({scenario:'Floresta'}),403);
    await sendHost(4,rules({mods:['a','a']}),403);
    await sendHost(4,rules({mods:new Array(17).fill(0).map((_,i)=>'m'+i)}),403);
    await sendHost(4,rules({ready:[host.account]}),403);
    await sendHost(4,rules({ready:['intruso']}),403);
    await sendHost(4,{...rules(),extra:1},403);
    await req('/relay/send',{channel:c.channel,seq:3,type:'LOBBY',payload:{ready:'sim'}},u,403);
    await req('/relay/send',{channel:c.channel,seq:3,type:'LOBBY',payload:rules()},u,403);
    // Convidado não envia regras e o anfitrião não envia "pronto"
    await req('/relay/send',{channel:h.channel,seq:4,type:'LOBBY',payload:{ready:true}},host,403);
    // Depois dos recusados a sequência continua do último aceito
    await sendHost(4,rules({phase:'wait'}));
});
