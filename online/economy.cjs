'use strict';
// Base economy mirrors the single-player GML. Old saves keep their historical rules.
const R=require('./singleplayer_rules.json');
const current=f=>f?.rulesVersion===2;
const roundTax=n=>Math.ceil(n/5)*5;
function tax(f){
 if(!current(f)){if(f.economy==='free')return 0;return Math.min(1000000,Math.ceil(15*f.n*Math.pow(f.economy==='industry'?1.48:1.42,f.day-1)));}
 const r=R.economy[f.economy]||R.economy.classic;let n=r.base;
 for(let d=2;d<=f.day;d++){
  if(n<r.percent_limit)n=Math.min(roundTax(n*r.growth),r.percent_limit);
  else if(n<r.step_a_limit)n=Math.min(n+r.step_a,r.step_a_limit);
  else{n+=r.step_b*(f.day-d+1);break;}
 }
 return Math.max(5,roundTax(n*(1-Math.min(.4,.05*(f.levels.tax||0)))))*f.n;
}
const price=k=>typeof k==='string'&&Object.hasOwn(R.prices,k)?R.prices[k]:0;
const production=f=>1+(current(f)?.10:.25)*(f.levels.production||0);
module.exports={current,tax,price,production,startingMoney:R.startingMoney};
