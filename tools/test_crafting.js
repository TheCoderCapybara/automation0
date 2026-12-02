// Execute: node tools/test_crafting.js
// Extrai o planejador real do GML e adapta apenas acessores e primitivas de array/struct.
const fs=require("node:fs");
const path=require("node:path");
const assert=require("node:assert/strict");
const root=path.join(__dirname,"..");
const gui=fs.readFileSync(path.join(root,"objects/obj_draw_GUI/Create_0.gml"),"utf8");
const script=fs.readFileSync(path.join(root,"scripts/scr_add_to_inventory/scr_add_to_inventory.gml"),"utf8");
function ingredients(str) {
    return [...str.replaceAll("BRIDGE_PLANK_COST","5").matchAll(/type:\s*"([^"]+)"\s*,\s*qty:\s*(\d+)/g)].map(m=>({type:m[1],qty:+m[2]}));
}
const recipes=[...gui.matchAll(/\{\s*result:\s*"([^"]+)".*?cost:\s*\[(.*?)\]/g)].map(m=>({result:m[1],cost:ingredients(m[2]),result_qty:1}));
recipes.push(...[...script.matchAll(/if \(_type == "([^"]+)"\) array_push\(recipes,\s*\{.*?ingredients:\s*\[(.*?)\].*?product:\s*"([^"]+)"\s*,\s*qty:\s*(\d+)/g)].map(m=>({owner:m[1],result:m[3],cost:ingredients(m[2]),result_qty:+m[4]})));
// Excluir variantes exclusivamente industriais (rendimento/custos distintos).
for(let i=recipes.length-1;i>=0;i--) {
    const rec=recipes[i];
    if(["montadora_logistica","forno_eletrico","prensa_industrial","plantacao"].includes(rec.owner)) recipes.splice(i,1);
}
recipes.push({owner:"serraria",result:"plank",cost:[{type:"log",qty:1}],result_qty:2});
const index={};
for(const rec of recipes) (index[rec.result]??=[]).push(rec);
const src=script.slice(script.indexOf("function scr_craft_amount")).replace(/\[\$\s*/g,"[");
const plan=new Function("min","ceil","array_contains","array_length","variable_struct_get_names","array_push","array_concat","scr_manual_recipe_available","is_array",src+"\nreturn scr_craft_plan;")(Math.min,Math.ceil,(a,k)=>a.includes(k),a=>a.length,Object.keys,(a,x)=>a.push(x),(a,b)=>a.concat(b),r=>!r.locked,Array.isArray);
const raw={log:100000,stone:100000,block_iron:100000,block_copper:100000,block_coal:100000,banana:100000,carrot:100000,wheat:100000,cotton:100000,meat:100000,leather:100000,feather:100000,egg:100000,milk:100000};
function simulate(p,steps=Infinity) {
    let pool={...p.reserved};
    for(const j of p.jobs.slice(0,steps)) {
        for(const c of j.recipe.cost) {
            pool[c.type]=(pool[c.type]||0)-c.qty*j.lots;
            assert(pool[c.type]>=0,"Estoque reservado negativo: "+c.type);
        }
        pool[j.recipe.result]=(pool[j.recipe.result]||0)+j.lots*j.recipe.result_qty;
    }
    return pool;
}
let checked=0;
for(const rec of recipes) for(const qty of [1,5,20]) {
    const p=plan(rec,qty,raw,index);
    assert(p,rec.result);
    assert.equal(simulate(p)[rec.result],qty*rec.result_qty);
    checked++;
}
const existing=plan(index.esteira_rapida[0],1,{...raw,esteira:1},index);
assert.equal(existing.reserved.esteira,1);
assert(!existing.jobs.some(j=>j.recipe.result==="esteira"));
const missing=plan(index.speed_module_4[0],1,{log:1},index);
assert.equal(missing,undefined);
const tier=plan(index.speed_module_4[0],1,raw,index);
assert.deepEqual(tier.jobs.filter(j=>j.recipe.result.startsWith("speed_module")).map(j=>j.recipe.result),["speed_module","speed_module_2","speed_module_3","speed_module_4"]);
const prev=plan(index.speed_module_4[0],1,{...raw,speed_module_3:1},index);
assert.equal(prev.reserved.speed_module_3,1);
assert(!prev.jobs.some(j=>j.recipe.result==="speed_module_3"));
const serialized=JSON.parse(JSON.stringify(tier));
assert.deepEqual(simulate(tier),simulate(serialized));
for(let step=0;step<=tier.jobs.length;step++) {
    const pool=simulate(tier,step);
    assert(Object.values(pool).every(n=>n>=0));
}
const toy={result:"target",result_qty:1,cost:[{type:"part",qty:1},{type:"part",qty:1}]};
const toyIndex={part:[{result:"part",result_qty:2,cost:[{type:"raw",qty:1}]}]};
const surplus=plan(toy,1,{raw:1},toyIndex);
assert.equal(surplus.reserved.raw,1);
assert.equal(surplus.jobs.length,2);
assert.equal(simulate(surplus).target,1);
const cycle={result:"a",result_qty:1,cost:[{type:"b",qty:1}]};
assert.equal(plan(cycle,1,{}, {a:[cycle],b:[{result:"b",result_qty:1,cost:[{type:"a",qty:1}]}]}),undefined);
const locked={result:"part",result_qty:2,cost:[{type:"raw",qty:1}],locked:true};
assert.equal(plan(toy,1,{raw:1},{part:[locked]}),undefined);
console.log(checked+" combinações de receitas; testes de estoque, predecessores, sobras, cancelamento, serialização, ciclos e pesquisa aprovados.");
