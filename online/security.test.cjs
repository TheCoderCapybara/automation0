'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {LocalWindow,LocalTickets,LocalTicketStore}=require('./security.cjs');

test('balde de tokens, recarga gradual e expiração das chaves',()=>{
    let now=1000;
    const rate=new LocalWindow({maxKeys:2,clock:()=>now});
    assert.equal(rate.allow('a',2,100),true);
    assert.equal(rate.allow('a',2,100),true);
    assert.equal(rate.allow('a',2,100),false);
    assert.equal(rate.allow('b',1,100),true);
    assert.equal(rate.allow('c',1,100),false);
    now+=50;
    assert.equal(rate.allow('a',2,100),true);
    assert.equal(rate.allow('a',2,100),false);
    now+=100;
    assert.equal(rate.allow('c',1,100),true);
});

test('ticket válido, replay, alteração, expiração e escopo',async()=>{
    let now=1000;
    const tickets=new LocalTickets({key:Buffer.alloc(32,7),clock:()=>now});
    const scope={account:'a',room:'r',relay:'x',epoch:1,role:'client'};
    const token=tickets.issue(scope);
    await assert.rejects(()=>tickets.consume(token,{...scope,room:'other'}));
    await assert.rejects(()=>tickets.consume(token,{...scope,epoch:2}));
    await assert.rejects(()=>tickets.consume(token,{...scope,account:"b"}),{message:"unavailable"});
    await assert.rejects(()=>tickets.consume(token,{...scope,role:"host"}),{message:"unavailable"});
    const bad=(token[0]==='A'?'B':'A')+token.slice(1);
    await assert.rejects(()=>tickets.consume(bad,scope));
    assert.equal((await tickets.consume(token,scope)).account,'a');
    await assert.rejects(()=>tickets.consume(token,scope));
    const later=tickets.issue(scope);
    now+=60000;
    await assert.rejects(()=>tickets.consume(later,scope));
});

test('cache de tickets nunca descarta replay válido para abrir vaga',async()=>{
    let now=1000;
    const tickets=new LocalTickets({key:Buffer.alloc(32,7),maxUsed:1,clock:()=>now});
    const scope={account:'a',room:'r',relay:'x',epoch:1,role:'host'};
    const first=tickets.issue(scope);
    await tickets.consume(first,scope);
    await assert.rejects(()=>tickets.consume(tickets.issue(scope),scope));
    await assert.rejects(()=>tickets.consume(first,scope));
    now+=60000;
    assert.equal((await tickets.consume(tickets.issue(scope),scope)).role,'host');
});

test('políticas independentes e limite global de chaves',()=>{
    let now=1000; const rate=new LocalWindow({maxKeys:3,clock:()=>now});
    assert.equal(rate.allow('route',2,100),true);
    assert.equal(rate.allow('route',1,200),true);
    assert.equal(rate.allow('other',5,100),true);
    assert.equal(rate.allow('third',1,100),false);
    assert.equal(rate.allow('route',2,100),true);
    assert.equal(rate.allow('route',2,100),false);
    now+=100; assert.equal(rate.allow('route',2,100),true);
    assert.ok(rate.entries.size<=3);
});
test('replay compartilhado por duas instâncias e consumo concorrente',async()=>{
    const clock=()=>1000,store=new LocalTicketStore({clock});
    const a=new LocalTickets({key:Buffer.alloc(32,3),clock,store}),b=new LocalTickets({key:Buffer.alloc(32,3),clock,store});
    const scope={account:'a',room:'r',relay:'x',epoch:1,role:'client'},ticket=a.issue(scope);
    const results=await Promise.allSettled([a.consume(ticket,scope),b.consume(ticket,scope)]);
    assert.equal(results.filter(x=>x.status==='fulfilled').length,1);
    assert.equal(results.filter(x=>x.status==='rejected').length,1);
});

test('relógio retrocedendo não ressuscita ticket já consumido e expirado',async()=>{
    let now=1000;const tickets=new LocalTickets({key:Buffer.alloc(32,8),clock:()=>now});
    const scope={account:'a',room:'r',relay:'x',epoch:1,role:'client'};
    const first=tickets.issue(scope);await tickets.consume(first,scope);
    now+=60000;await tickets.consume(tickets.issue(scope),scope);
    now=1000;await assert.rejects(()=>tickets.consume(first,scope),{message:'unavailable'});
});
