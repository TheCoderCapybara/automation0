'use strict';
// GML-derived recipe data. Transactional recursive planning and per-player reserved orders.
const D=require('./domain.cjs'),C=require('./catalog.json'),R=require('./manual_recipes.json'),P=require('./power.cjs'),Refund=require('./demolition.cjs');
const own=(o,k)=>typeof k==='string'&&Object.hasOwn(o,k),num=(o,k)=>own(o,k)?o[k]:0,clone=x=>JSON.parse(JSON.stringify(x));
const groups=new Map();for(const r of R){if(!groups.has(r.id))groups.set(r.id,[]);groups.get(r.id).push(r);}
function unlocked(f,k){if(k==='colhedora'||k==='pedreira')return false;const m=k.match(/^(capacity|speed|efficiency)_module(?:_([234]))?$/);if(m)return P.unlocked(f,0,Number(m[2]||1));return !C.unlock[k]||!!f.levels[C.unlock[k]];}
function ready(f,r){return unlocked(f,r.id)&&(!r.unlockType||unlocked(f,r.unlockType))&&(!r.alt||!!f.levels[r.alt])&&(!r.requiredTech||!!f.levels[r.requiredTech]);}
function ensure(p){p.craftOrders??=[];p.craftNext??=1;}
function plan(f,p,r,lots){let budget=1000;
 function expand(q,r,lots,path){if(--budget<0||lots<1||lots>100||q.jobs.length>=128||path.includes(r.id)||!ready(f,r))return null;const next=[...path,r.id];
 for(const [k,count] of Object.entries(r.cost)){let need=count*lots;const take=Math.min(need,num(q.stock,k));if(take){q.stock[k]-=take;q.reserved[k]=num(q.reserved,k)+take;need-=take;}const made=Math.min(need,num(q.surplus,k));if(made){q.surplus[k]-=made;need-=made;}if(need){let found=null;for(const dep of groups.get(k)||[]){if(!ready(f,dep))continue;const trial=expand(clone(q),dep,Math.ceil(need/dep.qty),next);if(trial){trial.surplus[k]-=need;found=trial;break;}}if(!found)return null;q=found;}}
 q.jobs.push({key:r.key,type:r.id,cost:r.cost,qty:r.qty,lots,duration:r.ticks,remaining:r.ticks});q.surplus[r.id]=num(q.surplus,r.id)+r.qty*lots;return q;}
 return expand({stock:{...p.inventory},reserved:{},surplus:{},jobs:[]},r,lots,[]);
}
function recipes(f){return R.filter(r=>ready(f,r));}
function enqueue(f,p,key,lots=1){ensure(p);if(typeof key!=='string'||!D.int(lots,1,20)||p.craftOrders.length>=20)D.fail(409,'Fila cheia ou pedido inválido.');const r=R.find(v=>v.key===key);if(!r||!ready(f,r))D.fail(409,'Receita não desbloqueada.');const q=plan(f,p,r,lots);if(!q)D.fail(409,'Faltam recursos ou pesquisas.');if(q.jobs.reduce((n,j)=>n+j.lots,0)>256)D.fail(409,'Pedido grande demais.');for(const [k,v] of Object.entries(q.reserved))p.inventory[k]-=v;p.craftOrders.push({id:p.craftNext++,type:r.id,pool:q.reserved,jobs:q.jobs,cancelled:false});}
// Match native craft_return_order: return all remaining stock, dropping overflow.
function give(f,p,o){for(const [k,v] of Object.entries(o.pool)){if(v>0)Refund.refund(f,p,k,v,p.x,p.y);o.pool[k]=0;}return true;}
function cancel(p,id,f){ensure(p);const j=p.craftOrders.findIndex(o=>o.id===id);if(j<0)D.fail(404,'Pedido não encontrado.');const o=p.craftOrders[j];o.jobs=[];o.cancelled=true;if(give(f,p,o))p.craftOrders.splice(j,1);}
function advance(f,p,ticks){ensure(p);for(let t=0;t<ticks;t++){const o=p.craftOrders[0];if(!o)break;const j=o.jobs[0];if(!j){if(give(f,p,o))p.craftOrders.shift();continue;}j.remaining=Math.max(0,j.remaining-(1+.2*(f.levels.craft||0)));if(j.remaining>0)continue;if(Object.entries(j.cost).some(([k,v])=>num(o.pool,k)<v)){o.jobs=[];o.cancelled=true;continue;}for(const [k,v] of Object.entries(j.cost))o.pool[k]-=v;o.pool[j.type]=num(o.pool,j.type)+j.qty;j.lots--;if(!j.lots)o.jobs.shift();else j.remaining=j.duration;if(!o.jobs.length&&give(f,p,o))p.craftOrders.shift();}}
function publicState(f,p){ensure(p);return {craftCatalog:recipes(f).map(r=>({id:r.id,key:r.key,name:r.name,cost:Object.entries(r.cost).map(([k,v])=>v+' '+(C.names[k]||k)).join(' + '),seconds:r.ticks/10,qty:r.qty,category:r.category})),craftQueue:p.craftOrders.map(o=>({id:o.id,type:o.type,product:o.jobs[0]?.type||o.type,remaining:o.jobs[0]?.remaining||0,duration:o.jobs[0]?.duration||1,lots:o.jobs.reduce((n,j)=>n+j.lots,0),waiting:!o.jobs.length}))};}
module.exports={plan,enqueue,cancel,advance,publicState,ready,recipes};
