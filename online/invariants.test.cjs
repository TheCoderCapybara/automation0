'use strict';
// Sequências locais com semente fixa: testa regras sociais, não gameplay ou rede.
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {PrivateBeta}=require('./private_beta.cjs');
function run(seed) {
    let rng=seed,now=0,seq=0,accepted=0,rejected=0;
    const next=n=>{rng=(Math.imul(rng,1664525)+1013904223)>>>0;return rng%n;};
    const s=new PrivateBeta({id:()=>`r${++seq}`,code:()=>String(++seq).padStart(10,'0'),clock:()=>now,maxAccounts:12});
    const ids=Array.from({length:12},(_,i)=>`u${i}`);
    const codes=ids.map((a,i)=>s.register(a,`Pessoa ${i}`).code);
    for(let i=0;i<3000;i++){
        const a=ids[next(ids.length)], b=ids[next(ids.length)], room=s.presence.get(a)??s.presence.get(b)??'missing';
        const choice=next(19);
        try {
            switch(choice){
                case 0:s.request(a,codes[ids.indexOf(b)]);break;
                case 1:s.accept(a,b);break;
                case 2:s.decline(a,b);break;
                case 3:s.cancel(a,b);break;
                case 4:s.unfriend(a,b);break;
                case 5:s.create(a,next(4)+1);break;
                case 6:s.invite(a,room,b);break;
                case 7:s.join(a,room);break;
                case 8:s.leave(a,room);break;
                case 9:s.kick(a,room,b);break;
                case 10:s.block(a,b);break;
                case 11:s.unblock(a,b);break;
                case 12:s.disconnect(a,room);break;
                case 13:s.reconnect(a,room);break;
                case 14:s.renew(a,room);break;
                case 15:s.notifications(a);break;
                case 16:s.report(a,b,'other');break;
                case 17:s.invitations(a);break;
                case 18:now+=next(100000);s.sweep();break;
            }
            accepted++;
        } catch(e){assert.equal(e.message,'unavailable',`seed=${seed} step=${i}`);rejected++;}
        const members=new Set();
        for(const [key,r] of s.rooms){
            assert.ok(r.members.has(r.host));assert.ok(r.members.size>=1&&r.members.size<=r.max&&r.max<=4);
            for(const x of r.members){
                assert.equal(s.presence.get(x),key);assert.ok(!members.has(x));members.add(x);
                assert.ok(!s.users.get(x).suspended);
                for(const y of r.members)if(x!==y)assert.equal(s.blocked(x,y),false);
            }
        }
        assert.equal(members.size,s.presence.size);
        for(const [a,contacts] of s.seen){assert.ok(contacts.size<=s.maxSeen);for(const b of contacts)assert.ok(s.seen.get(b).has(a));}
        for(const e of s.edges.values())assert.equal(s.blocked(e.from,e.to),false);
        for(const queue of s.notices.values())assert.ok(queue.length<=s.maxNotices);
    }
    assert.ok(accepted>0&&rejected>0);
}
for(let seed=1;seed<=10;seed++)test(`domínio social — invariantes, seed ${seed}, 3000 eventos`,()=>run(seed));
