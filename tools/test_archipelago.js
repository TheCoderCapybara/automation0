// Exercita o subconjunto matemático do GML real, sem GameMaker.
// Node.js: node tools/test_archipelago.js
// Não valida sintaxe/API GML nem a criação de instâncias no runtime.
"use strict";
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const source = fs.readFileSync(path.join(__dirname, "../objects/obj_game/Create_0.gml"), "utf8");
const start = source.indexOf("land_sectors = [];");
const end = source.indexOf("// O terreno salvo é fonte de verdade.");
assert(start >= 0 && end > start, "Gerador não localizado");
const gml = source.slice(start, end)
  .replace(/\bmod\b/g, "%")
  .replace(/repeat \(5\) land_random\(rng\);/, "for (let warm=0;warm<5;warm++) land_random(rng);");
const generate = new Function(`
var room_width=3840,room_height=2160;
var land_sectors,land_cols,land_rows,land_width,land_height,land_origin_x,land_origin_y,land_start_area,land_total_area,land_topology_revision,land_start_col,land_start_row,land_random,land_axis,land_get,land_at,land_shape,land_generate;
const {floor,round,abs,min,max,sqrt,sin,PI:pi,atan2:arctan2,ceil}=Math;
const sqr=x=>x*x,clamp=(x,a,b)=>min(max(x,a),b),array_create=(n,v)=>Array(n).fill(v),array_push=(a,x)=>a.push(x),array_length=a=>a.length,point_distance=(x,y,z,w)=>Math.hypot(x-z,y-w);
${gml}
return function(seed){land_generate(seed);return {sectors:land_sectors,cols:land_cols,rows:land_rows,start:land_get(land_start_col,land_start_row)}};
`)();
let total = 0, minArea = Infinity, maxArea = 0, minPrice = Infinity, maxPrice = 0;
let minStart = Infinity, maxStart = 0, widths = new Set(), heights = new Set(), worlds = new Set();
for (let i = 0; i < 500; i++) {
  const seed = i < 250 ? i : ((i * 7919 * 104729) % 999999999);
  const world = generate(seed);
  assert.deepEqual(world, generate(seed), "Seed deve ser determinística");
  assert.equal(world.sectors.length, world.cols * world.rows);
  assert.equal(world.start.biome, "mixed");
  const neighbors = world.sectors.filter(s=>Math.abs(s.col-world.start.col)+Math.abs(s.row-world.start.row)===1);
  if (neighbors.length===4) assert.equal(new Set(neighbors.map(s=>s.biome)).size,4,"Biomas vizinhos precisam ser distintos");
  const occupied = new Set();
  for (const sector of world.sectors) {
    total++;
    widths.add(sector.right-sector.left);
    heights.add(sector.bottom-sector.top);
    const tiles = new Set(sector.tiles.map(t => t.tx + "," + t.ty));
    assert.equal(tiles.size, sector.area);
    assert(sector.area > 0);
    const queue = [sector.tiles[0]], seen = new Set([queue[0].tx + "," + queue[0].ty]);
    for (let j = 0; j < queue.length; j++) {
      const {tx, ty} = queue[j];
      for (const [dx, dy] of [[1,0],[-1,0],[0,1],[0,-1]]) {
        const key = (tx+dx)+","+(ty+dy);
        if (tiles.has(key) && !seen.has(key)) { seen.add(key); queue.push({tx:tx+dx,ty:ty+dy}); }
      }
    }
    assert.equal(seen.size, sector.area, "Ilha desconectada");
    for (const tile of sector.tiles) {
      const {tx, ty, frame} = tile, key=tx+","+ty;
      assert(!occupied.has(key), "Sobreposição de terrenos");
      assert(tx>sector.left && tx<sector.right-1 && ty>sector.top && ty<sector.bottom-1, "Margem de água inválida");
      assert(frame>=0 && frame<=3);
      occupied.add(key);
    }
    assert.equal(sector.price, Math.ceil((10+sector.area+0.8*sector.distance)/5)*5);
    minArea=Math.min(minArea,sector.area); maxArea=Math.max(maxArea,sector.area);
    if (sector !== world.start) assert(["forest","mineral","plants","fauna"].includes(sector.biome), "Bioma inválido");
    if (sector === world.start) {
      const x=Math.floor(sector.spawn_x/64), y=Math.floor(sector.spawn_y/64);
      for(let dx=-2;dx<=2;dx++) for(let dy=-2;dy<=2;dy++) assert(tiles.has((x+dx)+","+(y+dy)), "Núcleo inicial incompleto");
      minStart=Math.min(minStart,sector.area);maxStart=Math.max(maxStart,sector.area);
    } else {
      minPrice=Math.min(minPrice,sector.price);maxPrice=Math.max(maxPrice,sector.price);
    }
  }
  worlds.add(JSON.stringify(world.sectors.map(s=>s.tiles.map(t=>[t.tx,t.ty]))));
}
assert.equal(worlds.size, 500, "Mundos repetidos entre as seeds testadas");
assert(widths.size>1 && heights.size>1, "Setores não variam");
console.log(JSON.stringify({seeds:500,islands:total,area:[minArea,maxArea],starter:[minStart,maxStart],price:[minPrice,maxPrice],widths:[...widths].sort((a,b)=>a-b),heights:[...heights].sort((a,b)=>a-b)},null,2));
