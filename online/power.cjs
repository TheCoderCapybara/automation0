'use strict';
// Fixed-step electrical simulation. All energy, fuel and module inventory live on the server.
const D=require('./domain.cjs');
const nodes=new Set(['gerador','poste','painel_solar','acumulador']);
const electric=new Set(['forno_eletrico','prensa_industrial']);
const noFuel=new Set(['plantacao','curral','deposito','replantadora']);
const fuels={briquette:240,charcoal:150,ore_coal:200,log:100,plank:50};
const moduleKinds=['capacity','speed','efficiency'];
const moduleNames=['Capacidade','Velocidade','Eficiência'];
const research=['modules','precision','advanced_electronics','processing'];
const own=(o,k)=>Object.hasOwn(o,k);
const near=(a,b,r)=>(a.x-b.x)**2+(a.y-b.y)**2<=r*r;
const modType=(slot,tier)=>moduleKinds[slot]+'_module'+(tier===1?'':'_'+tier);
function state(m){m.modules??=[0,0,0];m.fuel??={};m.fuelCredit??=0;m.energy??=0;m.powered??=false;}
function isNode(m){return nodes.has(m.type);}
function canFuel(m){return m.type==='gerador'||(!isNode(m)&&!electric.has(m.type)&&!noFuel.has(m.type));}
function cap(m){state(m);return Math.floor(100*(1+0.25*m.modules[0]));}
function efficiency(m){state(m);return (1+0.25*m.modules[2])*(m.type==='montadora_rapida'?1.5:1);}
function speed(m){state(m);return (1+0.25*m.modules[1])*(m.type==='forno_eletrico'?2:m.type==='prensa_industrial'?1.5:m.type==='montadora_rapida'?1.8:1);}
function fuelAvailable(m){state(m);return m.fuelCredit>0||Object.keys(fuels).some(k=>(m.fuel[k]||0)>0);}
function burn(m,amount=1){state(m);if(m.fuelCredit<=0){const k=Object.keys(fuels).find(k=>(m.fuel[k]||0)>0);if(!k)return false;m.fuel[k]--;m.fuelCredit=fuels[k];}m.fuelCredit=Math.max(0,m.fuelCredit-amount/efficiency(m));return true;}
function addFuel(m,p){if(!canFuel(m))D.fail(409,'Esta construção não utiliza combustível local.');state(m);const k=Object.keys(fuels).find(k=>(p.inventory[k]||0)>0&&(m.fuel[k]||0)<cap(m));if(!k)D.fail(409,'Sem combustível disponível.');const qty=Math.min(10,p.inventory[k],cap(m)-(m.fuel[k]||0));p.inventory[k]-=qty;m.fuel[k]=(m.fuel[k]||0)+qty;}
function acceptFuel(m,k){if(!canFuel(m)||!own(fuels,k))return false;state(m);if((m.fuel[k]||0)>=cap(m))return false;m.fuel[k]=(m.fuel[k]||0)+1;return true;}
function unlocked(f,slot,tier){return !!f.levels.modules&&(tier===1||!!f.levels[research[tier-1]]);}
function choices(f,p){const result=[];for(let slot=0;slot<3;slot++)for(let tier=1;tier<=4;tier++)if(unlocked(f,slot,tier)){const id=modType(slot,tier);result.push({id,code:slot*4+tier-1,name:moduleNames[slot]+' +'+(tier*25)+'%',owned:p.inventory[id]||0});}return result;}
function moduleAction(f,m,p,kind,code){state(m);if(!D.int(code,0,11))D.fail(400,'Módulo inválido.');const slot=Math.floor(code/4),tier=code%4+1,old=m.modules[slot]||0;
 if(isNode(m)&&m.type!=='gerador')D.fail(409,'Construção sem suporte a módulos.');
 if(m.type==='gerador'&&slot===1)D.fail(409,'Gerador não possui slot de velocidade.');
 if(f.simulationVersion===2&&((m.type==='deposito'&&slot!==0)||(m.type==='replantadora'&&slot!==1)||(m.type==='plantacao'&&slot===2)||m.type==='cabana_extracao'||m.type==='curral'))D.fail(409,'Esta construção não aceita esse módulo.');
 const next=kind==='module_install'?tier:0;
 if(kind==='module_install'&&(!unlocked(f,slot,tier)||!(p.inventory[modType(slot,tier)]>0)))D.fail(409,'Módulo não disponível.');
 if(kind==='module_remove'&&!old)D.fail(409,'Slot vazio.');
 if(old===next)D.fail(409,'Este módulo já está instalado.');
 if(old&&(p.inventory[modType(slot,old)]||0)>=100)D.fail(409,'Sem espaço para devolver o módulo anterior.');
 if(slot===0){const limit=Math.floor(100*(1+0.25*next));if([m.inputs,m.outputs,m.fuel].some(o=>Object.values(o||{}).some(q=>q>limit)))D.fail(409,'Retire o excesso de itens antes de reduzir a capacidade.');}
 if(next)p.inventory[modType(slot,next)]--;if(old)p.inventory[modType(slot,old)]=(p.inventory[modType(slot,old)]||0)+1;m.modules[slot]=next;
}
function summary(m){state(m);return m.modules.map((tier,slot)=>moduleNames[slot]+' '+(tier*25)+'%').join(' | ');}
function graph(w){const all=Object.values(w.machines).filter(m=>m.type&&isNode(m));const groups=[],visited=new Set();
 for(const root of all){if(visited.has(root.id))continue;const group=[root];visited.add(root.id);for(let j=0;j<group.length;j++)for(const n of all)if(!visited.has(n.id)&&near(group[j],n,128)){visited.add(n.id);group.push(n);}groups.push(group);}
 const assignment={};for(const m of Object.values(w.machines))if(m.type&&!isNode(m)){const group=groups.findIndex(g=>g.some(n=>near(n,m,96)));if(group>=0)assignment[m.id]=group;}return {groups,assignment};}
function beginTick(g,dayTicks){const groups=g.groups.map(nodes=>{const solar=dayTicks<900?nodes.filter(m=>m.type==='painel_solar').length*3:0;const batteries=nodes.filter(m=>m.type==='acumulador').map(m=>({m,left:Math.min(2,m.energy)}));const generators=nodes.filter(m=>m.type==='gerador').map(m=>({m,left:4,started:false,ready:fuelAvailable(m)}));return {solar,batteries,generators};});return {groups,assignment:g.assignment};}
function request(t,m,dirty){const idx=t.assignment[m.id];if(idx===undefined)return false;const g=t.groups[idx],need=1/efficiency(m);let left=need;
 const supply=g.solar+g.batteries.reduce((n,b)=>n+b.left,0)+g.generators.reduce((n,b)=>n+(b.ready?b.left:0),0);if(supply+1e-9<need)return false;
 const fromSolar=Math.min(left,g.solar);g.solar-=fromSolar;left-=fromSolar;
 for(const b of g.batteries){if(left<=1e-9)break;const q=Math.min(left,b.left);b.left-=q;b.m.energy=Math.max(0,b.m.energy-q);left-=q;if(q>0)dirty.add(b.m.id);}
 for(const gen of g.generators){if(left<=1e-9)break;if(!gen.ready||gen.left<=0)continue;if(!gen.started){if(!burn(gen.m)){gen.ready=false;continue;}gen.started=true;dirty.add(gen.m.id);}const q=Math.min(left,gen.left);gen.left-=q;left-=q;}
 return left<=1e-9;
}
function charge(t,dirty){for(const g of t.groups)for(const b of g.batteries){const q=Math.min(2,g.solar,300-b.m.energy);if(q>0){b.m.energy+=q;g.solar-=q;dirty.add(b.m.id);}}}
function status(m){state(m);return {canFuel:canFuel(m),powerNode:isNode(m),electricOnly:electric.has(m.type),fuelLabel:Object.entries(m.fuel).filter(([,q])=>q>0).map(([k,q])=>k+': '+q).join(' | '),fuelSeconds:Math.ceil(m.fuelCredit/10),powerStatus:m.type==='acumulador'?'Carga: '+Math.floor(m.energy/3)+'%':m.type==='painel_solar'?'Energia solar':m.type==='poste'?'Distribuição elétrica':m.type==='gerador'?'Gerador: '+Math.ceil(m.fuelCredit/10)+'s':(m.powered?'Rede elétrica':(noFuel.has(m.type)?'Sem combustível':'Combustível local')),moduleSummary:summary(m)};}
module.exports={state,isNode,canFuel,cap,efficiency,speed,burn,addFuel,acceptFuel,choices,moduleAction,graph,beginTick,request,charge,status,electric,noFuel,unlocked};
