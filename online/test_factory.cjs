'use strict';
const D=require('./domain.cjs'),F=require('./factory.cjs'),S=require('./sync.cjs'),assert=require('node:assert/strict');
let checks=0;function ok(v,m){assert.ok(v,m);checks++;}
function make(n){const l=D.createLobby({id:'private',host:'p0',maxPlayers:n,listed:false,seed:15,scenario:'standard',economy:'classic'},1000);for(let i=1;i<n;i++)D.join(l,'p'+i,1000,true);const w=S.start(l,'p0',1000,1);w.factory.rulesVersion=1;w.factory.money=15*n;const clients=[];for(let i=0;i<n;i++){const id='p'+i,connection='c'+i;clients.push({id,connection,seq:0,since:S.resume(l,id,connection,1000).revision});}return {l,w,f:w.factory,clients};}
function call(l,c,t,cmd){const r=S.exchange(l,c.id,{connection:c.connection,since:c.since,command:cmd?{...cmd,seq:++c.seq}:null},t);c.since=r.revision;return r;}
for(let n=1;n<=4;n++){
 const {l,w,f,clients}=make(n);
 ok(f.money===15*n);ok(F.tax(f)===15*n);ok(Object.keys(f.resources).length<=4*n);ok(Object.keys(f.resources).length>0);
 const c=clients[0],p=w.players[c.id];const r=Object.values(f.resources)[0];p.x=r.x;p.y=r.y;
 const before=p.inventory[r.kind]||0;
 ok(call(l,c,1100,{kind:'gather',machine:r.id}).result.ok);
 ok(p.inventory[r.kind]===before+3&&!f.resources[r.id]);
 const duplicate=S.exchange(l,c.id,{connection:c.connection,since:c.since,command:{seq:c.seq,kind:'gather',machine:r.id}},1101);ok(duplicate.result.ok&&p.inventory[r.kind]===before+3);
 if(n>1){const b=clients[1];w.players[b.id].x=r.x;w.players[b.id].y=r.y;ok(!call(l,b,1102,{kind:'gather',machine:r.id}).result.ok);}
 p.x=f.sell.x;p.y=f.sell.y-70;p.inventory.plank=5;
 ok(call(l,c,1200,{kind:'sell',qty:5}).result.ok);ok(p.inventory.plank===0&&f.money===15*n+15);
 ok(!call(l,c,1201,{kind:'sell',qty:1}).result.ok);
 let pt;for(let x=64;x<w.width-48&&!pt;x+=64)for(let y=64;y<w.height-48&&!pt;y+=64){const all=[...Object.values(w.machines),...Object.values(f.resources),f.sell,...Object.values(w.players)];if(all.every(o=>Math.hypot(o.x-x,o.y-y)>150))pt={x,y};}
 ok(pt,'free grid');p.x=pt.x;p.y=pt.y+70;p.inventory.log=4;p.inventory.stone=4;
 const old=Object.keys(w.machines).length;
 ok(call(l,c,1300,{kind:'build_saw',dx:pt.x,dy:pt.y}).result.ok);ok(Object.keys(w.machines).length===old+1&&p.inventory.log===0&&p.inventory.stone===0);
 ok(!call(l,c,1301,{kind:'build_saw',dx:pt.x,dy:pt.y}).result.ok);
 f.dayTicks=1199;const money=f.money;call(l,c,1500,null);
 ok(f.day===2&&f.money===money-15*n&&f.vote!==null);
 const winner=f.vote.choices[1];for(const a of clients){ok(call(l,a,1600,{kind:'vote',qty:1}).result.ok);ok(call(l,a,1601,{kind:'vote',qty:1}).result.ok);}
 ok(f.vote===null&&f.levels[winner]===1);
 ok(!call(l,c,1602,{kind:'vote',qty:1}).result.ok);ok(f.levels[winner]===1);
 f.money=0;f.dayTicks=1199;call(l,c,1800,null);ok(f.ended);
 ok(!call(l,c,1801,{kind:'gather',machine:'fake'}).result.ok);
 const restored=JSON.parse(JSON.stringify(l));const snapshot=S.resume(restored,c.id,'new',1900);ok(snapshot.factory.ended&&snapshot.factory.day===2&&snapshot.inventory.log===0);
}
{
 const {l,w,f,clients:[c]}=make(1);const m=w.machines['saw-0'];
 f.resources={};m.x=128;m.y=128;m.output=3;
 f.belts={a:{id:'a',x:192,y:128,dir:0,buffer:0},b:{id:'b',x:256,y:128,dir:0,buffer:0}};
 f.sell={x:320,y:128};const initial=f.money;
 for(let t=1100;t<=5100;t+=100)call(l,c,t,null);
 ok(m.output===0&&f.belts.a.buffer===0&&f.belts.b.buffer===0);ok(f.money===initial+9&&f.sales===3);
}
{
 const {l,f,clients:[a]}=make(2);
 f.dayTicks=1199;call(l,a,1200,null);const first=f.vote.choices[0];
 call(l,a,1300,{kind:'vote',qty:2});
 for(let t=2000;t<=32000;t+=1000)call(l,a,t,null);
 ok(f.vote===null&&f.levels[first]===1);
}
console.log(checks+' cooperative factory checks passed');
