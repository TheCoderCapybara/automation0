'use strict';
const C=require('./catalog.json'),R=require('./progression.json');
const techs=new Set(['mining','mechanics','automation1','electronics','computing','advanced_comp','ceramics','optics','steelwork','electric_industry','chemistry','electricity2','precision','advanced_electronics','modules','processing','lightweight','express','farming','animals','plants','food_processing','textile','husbandry','power','solar','logistics2','small_ores','industrial_logistics','monkey_tools']);
const family=(type,k)=>R.family[type][k]||'';
const factor=(f,k,v)=>1+v*(f.levels[k]||0);
function eligibleTech(f){return Object.keys(C.tech).filter(k=>techs.has(k)&&!f.levels[k]&&C.tech[k].requires.every(q=>f.levels[q]));}
function eligibleBonus(f){return R.bonuses.filter(b=>(b.cap===undefined||(f.levels[b.id]||0)<b.cap)&&(!b.requires||f.levels[b.requires])&&(b.id!=='bio_industry'||f.levels.textile||f.levels.chemistry));}
function weighted(list,weight,rand){let roll=rand()*list.reduce((n,k)=>n+weight(k),0);for(const k of list){roll-=weight(k);if(roll<0)return k;}return list.at(-1);}
function strength(f,k){return (f.levels['spec_speed_'+k]||0)+(f.levels['spec_eff_'+k]||0)+(f.levels['spec_market_'+k]||0)+Object.keys(C.tech).filter(q=>f.levels[q]&&family('tech',q)===k).length;}
function choices(f,rand){let tech=eligibleTech(f),bonus=eligibleBonus(f),out=[];const weight=k=>2+Math.min(3,strength(f,family('tech',k)))+(['mining','animals','plants','small_ores'].includes(k)?2:0);
 if(tech.length){const first=(!f.levels.mining&&(f.day===2||f.day%3===0)&&tech.includes('mining'))?'mining':weighted(tech,weight,rand);out.push(first);tech=tech.filter(k=>k!==first);if(tech.length){const other=tech.filter(k=>family('tech',k)!==family('tech',first));out.push(weighted(other.length?other:tech,weight,rand));}}
 if(f.day%2===0&&out.length<3){const special=bonus.filter(b=>b.family);if(special.length){const b=weighted(special,()=>1,rand);out.push(b.id);bonus=bonus.filter(q=>q!==b);}}
 while(out.length<3&&bonus.length){const b=weighted(bonus,x=>x.weight,rand);out.push(b.id);bonus=bonus.filter(q=>q!==b);}
 return out;
}
const labels=Object.fromEntries(R.bonuses.map(b=>[b.id,b.name+' — '+b.description]));
module.exports={choices,labels,family,factor,eligibleTech,eligibleBonus};
