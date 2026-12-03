'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {LocalWindow,LocalTickets}=require('./security.cjs');

test('janela deslizante, limite de chaves e expiração',()=>{
    let now=1000;
    const rate=new LocalWindow({maxKeys:2,clock:()=>now});
    assert.equal(rate.allow('a',2,100),true);
    now+=50;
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

test('ticket válido, replay, alteração, expiração e escopo',()=>{
    let now=1000;
    const tickets=new LocalTickets({key:Buffer.alloc(32,7),clock:()=>now});
    const scope={account:'a',room:'r',relay:'x',epoch:1,role:'client'};
    const token=tickets.issue(scope);
    assert.throws(()=>tickets.consume(token,{...scope,room:'other'}));
    assert.throws(()=>tickets.consume(token,{...scope,epoch:2}));
    const bad=(token[0]==='A'?'B':'A')+token.slice(1);
    assert.throws(()=>tickets.consume(bad,scope));
    assert.equal(tickets.consume(token,scope).account,'a');
    assert.throws(()=>tickets.consume(token,scope));
    const later=tickets.issue(scope);
    now+=60000;
    assert.throws(()=>tickets.consume(later,scope));
});

test('cache de tickets nunca descarta replay válido para abrir vaga',()=>{
    let now=1000;
    const tickets=new LocalTickets({key:Buffer.alloc(32,7),maxUsed:1,clock:()=>now});
    const scope={account:'a',room:'r',relay:'x',epoch:1,role:'host'};
    const first=tickets.issue(scope);
    tickets.consume(first,scope);
    assert.throws(()=>tickets.consume(tickets.issue(scope),scope));
    assert.throws(()=>tickets.consume(first,scope));
    now+=60000;
    assert.equal(tickets.consume(tickets.issue(scope),scope).role,'host');
});
