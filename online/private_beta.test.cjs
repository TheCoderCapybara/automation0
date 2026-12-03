'use strict';
const {test}=require('node:test');
const {PrivateBeta,createPrivateBeta}=require('./private_beta.cjs');
function checks(PrivateBeta){let n=0,now=0,count=0;const eq=(x)=>{if(!x)throw Error('assertion');count++};const no=(f)=>{let failed=false;try{f()}catch{failed=true}eq(failed)};const s=new PrivateBeta({id:()=>`r${++n}`,code:()=>String(++n).padStart(10,'0'),clock:()=>now});const a=s.register('a','Alice'),b=s.register('b','Beto'),c=s.register('c','Caio');eq(/^[0-9]{10}$/.test(a.code));no(()=>s.register('x','\u202eX'));s.request('a',b.code);no(()=>s.accept('a','b'));s.accept('b','a');s.request('a',c.code);s.accept('c','a');const r=s.create('a',2);eq(r.visibility==='private');no(()=>s.view('b',r.id));no(()=>s.join('b',r.id));s.invite('a',r.id,'b');s.invite('a',r.id,'c');eq(s.invitations('b').length===1);s.join('b',r.id);no(()=>s.join('c',r.id));no(()=>s.create('b',2));no(()=>s.kick('b',r.id,'a'));eq(!JSON.stringify(s.view('b',r.id)).includes(b.code));eq(s.report('b','a','abuse').id===s.report('b','a','abuse').id);s.block('b','a');no(()=>s.view('b',r.id));no(()=>s.invite('a',r.id,'b'));s.join('c',r.id);s.suspend('c');eq(s.view('a',r.id).members.length===1);no(()=>s.create('c',2));now=3600001;no(()=>s.view('a',r.id));const r2=s.create('a',4);eq(r2.members.length===1);s.suspend('a');eq(!s.rooms.has(r2.id));return count;}
test('private room and moderation rules',()=>checks(PrivateBeta));
test('random code',()=>{if(!/^[0-9]{10}$/.test(createPrivateBeta().register('a','Alice').code))throw Error('code');});

const assert=require('node:assert/strict');
const {validName}=require('./private_beta.cjs');
function fixture(options={}){let now=0,n=0;const s=new PrivateBeta({...options,id:()=>`id${++n}`,code:()=>String(++n).padStart(10,'0'),clock:()=>now});const a=s.register('a','Ana'),b=s.register('b','Beto'),c=s.register('c','Caio');return {s,a,b,c,advance:ms=>{now+=ms;}};}
const denied=fn=>assert.throws(fn,{message:'unavailable'});
test('recusa, cancelamento, desfazer amizade e prazo',()=>{const {s,a,b,advance}=fixture();s.request('a',b.code);denied(()=>s.decline('a','b'));s.decline('b','a');s.request('a',b.code);s.cancel('a','b');s.request('a',b.code);advance(86400000);denied(()=>s.accept('b','a'));s.request('a',b.code);s.accept('b','a');s.unfriend('b','a');assert.equal(s.friends('a','b'),false);});
test('convite expirado e fechamento do host após 30 segundos',()=>{const {s,b,advance}=fixture();s.request('a',b.code);s.accept('b','a');const room=s.create('a',4);s.invite('a',room.id,'b');advance(300000);denied(()=>s.join('b',room.id));s.invite('a',room.id,'b');s.join('b',room.id);s.disconnect('a',room.id);advance(29999);assert.equal(s.view('b',room.id).members.length,2);s.reconnect('a',room.id);s.disconnect('a',room.id);advance(30000);denied(()=>s.view('b',room.id));const notices=s.notifications('b');assert.equal(notices[0].kind,'host_disconnected');assert.deepEqual(notices.at(-1),{kind:'room_closed',room:room.id,reason:'host_timeout'});assert.equal(s.notifications('b').length,0);assert.equal(s.occupied('b'),false);});
test('contatos e relatórios têm limites por conta',()=>{const {s,b,c}=fixture({maxSeen:1,maxReports:1});s.request('a',b.code);denied(()=>s.request('a',c.code));const report=s.report('a','b','name');assert.deepEqual(s.report('a','b','name'),report);denied(()=>s.report('a','b','other'));s.decline('b','a');assert.equal(s.seen.get('a').size,1);});
test('Unicode: 23 pontos de código, ZWJ RGI e rejeição de formatos invisíveis',()=>{for(const name of ['Álvaro','👨‍👩‍👧‍👦','🧑🏽‍💻','😀'.repeat(23)])assert.equal(validName(name),true,name);for(const name of ['', ' Ana','Ana ','a\u200db','\u202eX','😀'.repeat(24),'👨‍👩‍👧‍👦‍','\ud800'])assert.equal(validName(name),false,name);for(let code=0;code<32;code++)assert.equal(validName('A'+String.fromCodePoint(code)+'B'),false);for(const code of [0x200b,0x200c,0x200d,0x202a,0x202e,0x2066,0xfeff])for(const a of ['A','😀','é'])assert.equal(validName(a+String.fromCodePoint(code)+'B'),false);});

test('convite antigo não volta a valer depois de desfazer e refazer amizade',()=>{
    const {s,a,b}=fixture();
    s.request('a',b.code);s.accept('b','a');
    const r=s.create('a',4);s.invite('a',r.id,'b');
    s.unfriend('a','b');s.request('a',b.code);s.accept('b','a');
    assert.deepEqual(s.invitations('b'),[]);denied(()=>s.join('b',r.id));
    s.invite('a',r.id,'b');assert.equal(s.join('b',r.id).members.length,2);
});
test('bloqueio por outro integrante invalida convite anterior',()=>{
    const {s,b,c}=fixture();
    s.request('a',b.code);s.accept('b','a');s.request('a',c.code);s.accept('c','a');
    s.request('b',c.code);s.accept('c','b');
    const r=s.create('a',4);s.invite('a',r.id,'b');s.join('b',r.id);s.invite('a',r.id,'c');
    s.block('b','c');s.unblock('b','c');
    assert.deepEqual(s.invitations('c'),[]);denied(()=>s.join('c',r.id));
});

test('host desconectado perto do fim da concessão conserva os 30 segundos',()=>{
    const {s,b,advance}=fixture();s.request('a',b.code);s.accept('b','a');
    const r=s.create('a',4);s.invite('a',r.id,'b');s.join('b',r.id);
    advance(3599999);s.disconnect('a',r.id);advance(29999);
    assert.equal(s.view('b',r.id).members.length,2);
    assert.equal(s.reconnect('a',r.id).members.length,2);
});
test('consulta de notificações reconcilia prazo do host sem outra requisição',()=>{
    const {s,b,advance}=fixture();s.request('a',b.code);s.accept('b','a');
    const r=s.create('a',4);s.invite('a',r.id,'b');s.join('b',r.id);
    s.disconnect('a',r.id);advance(30000);
    assert.deepEqual(s.notifications('b'),[
        {kind:'host_disconnected',room:r.id,deadline:30000},
        {kind:'room_closed',room:r.id,reason:'host_timeout'},
    ]);
    assert.equal(s.notifications('b').length,0);
});

test('convite observado como expirado não reaparece com retrocesso do relógio',()=>{
    const {s,b,advance}=fixture();s.request('a',b.code);s.accept('b','a');
    const r=s.create('a',4);s.invite('a',r.id,'b');advance(300000);
    assert.deepEqual(s.invitations('b'),[]);advance(-100000);
    assert.deepEqual(s.invitations('b'),[]);denied(()=>s.join('b',r.id));
});
