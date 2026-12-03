'use strict';
// Static inventory of omissions, not a claim of runtime parity. No dependencies.
function analyze(gui,script,game,catalog,manual,progression,selector){
 const retired=new Set(['colhedora','pedreira']);
 const unique=a=>[...new Set(a)].sort();
 const structures=unique([...gui.matchAll(/building_objects\[\$\s*"([^"]+)"\]\s*=\s*obj_\w+;/g)].map(m=>m[1]).filter(k=>!retired.has(k)));
 const online=new Set([...Object.keys(catalog.machines),...Object.keys(catalog.logistics||{}),'bridge'].filter(k=>!retired.has(k)));
 const recipes=[...gui.matchAll(/\{\s*result\s*:\s*"([^"]+)"[^\n]*?cost\s*:\s*\[([^\]]*)\]/g)].map(m=>({id:m[1],cost:Object.fromEntries([...m[2].matchAll(/\{\s*type\s*:\s*"([^"]+)"\s*,\s*qty\s*:\s*(\d+|BRIDGE_PLANK_COST)\s*\}/g)].map(x=>[x[1],x[2]==='BRIDGE_PLANK_COST'?5:Number(x[2])]))})).filter(r=>!retired.has(r.id));
 const tech=unique([...script.split('function scr_tech_catalog()')[1].split('function scr_craft_available')[0].matchAll(/\{key:\s*"([^"]+)"/g)].map(m=>m[1]));
 const enabled=new Set([...(selector.match(/const techs=new Set\(\[([^\]]*)\]/)?.[1]||'').matchAll(/['"]([^'"]+)['"]/g)].map(m=>m[1]));
 const bonus=unique([...game.split('tech_has = function')[0].matchAll(/\{key:"([^"]+)",name:"([^"]+)",description:"([^"]+)"/g)].map(m=>m[1]));
 const directCosts=recipes.filter(r=>structures.includes(r.id)&&online.has(r.id)).flatMap(r=>{const c=catalog.machines[r.id]?.cost||catalog.logistics?.[r.id]?.cost||(r.id==='bridge'?{plank:5}:{});return JSON.stringify(Object.entries(c).sort())===JSON.stringify(Object.entries(r.cost).sort())?[]:[{id:r.id,local:r.cost,online:c}];});
 return {structures:structures.length,structuresMissing:structures.filter(k=>!online.has(k)),manualRecipesMissing:unique(recipes.filter(r=>!manual.some(q=>q.id===r.id)).map(r=>r.id)),constructionCostDifferences:directCosts,technologies:tech.length,technologiesMissingFromCatalog:tech.filter(k=>!Object.hasOwn(catalog.tech,k)),technologiesNotSelectable:tech.filter(k=>!enabled.has(k)),bonusesMissing:bonus.filter(k=>!progression.bonuses.some(b=>b.id===k))};
}
module.exports={analyze};
if(require.main===module){
 const fs=require('node:fs'),path=require('node:path'),root=path.resolve(__dirname,'..');
 const read=p=>fs.readFileSync(path.join(root,p),'utf8'),json=p=>JSON.parse(read(p));
 console.log(JSON.stringify(analyze(read('objects/obj_draw_GUI/Create_0.gml'),read('scripts/scr_add_to_inventory/scr_add_to_inventory.gml'),read('objects/obj_game/Create_0.gml'),json('online/catalog.json'),json('online/manual_recipes.json'),json('online/progression.json'),read('online/progression.cjs')),null,2));
}
