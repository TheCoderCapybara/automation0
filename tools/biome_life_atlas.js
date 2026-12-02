function makeGround(kit) {
 const {P,canvas}=kit, atlas=canvas(256,320);
 // Transparent ornament strips: preserve every pixel of original terrain outside the small motifs.
 // All motif clusters hand-shaped, use broad silhouettes and short highlights, no noise pixels.
 function stone(a,x,y,s=1){let q=(i,j)=>[x+i*s,y+j*s];a.poly([q(-5,1),q(-4,-2),q(-1,-4),q(4,-3),q(6,0),q(4,3),q(-2,4)],P.D,P.M);a.poly([q(-4,0),q(-3,-2),q(0,-3),q(4,-2),q(5,0),q(2,2),q(-2,2)],P.GRAY);a.line(...q(-3,-1),...q(0,-2),P.STONE);a.line(...q(1,2),...q(4,1),P.M);}
 function tuft(a,x,y,variant=0){a.line(x,y+1,x-3,y-4,P.M,2);a.line(x,y+1,x+3,y-6,P.M,2);a.line(x,y,x,y-7,P.G,2);a.line(x,y-1,x-3,y-5,P.LEAF);a.line(x,y-2,x+2,y-6,P.LEAF);if(variant)a.px(x,y-7,P.PALE);}
 function leaf(a,x,y,flip=1){a.poly([[x-4*flip,y+2],[x-3*flip,y-2],[x+1*flip,y-3],[x+4*flip,y-1],[x+3*flip,y+2],[x,y+4]],P.B);a.poly([[x-3*flip,y+1],[x-2*flip,y-2],[x+1*flip,y-2],[x+3*flip,y-1],[x+2*flip,y+1],[x,y+3]],P.L);a.line(x-2*flip,y+1,x+2*flip,y-1,P.H);}
 function flower(a,x,y,kind=0){a.line(x,y+3,x,y+7,P.M);a.line(x,y+5,x-2,y+4,P.G);let p=kind?P.PINK:P.CREAM;a.px(x,y-2,p);a.rect(x-2,y-1,5,3,p);a.px(x,y+2,p);a.px(x,y,P.GOLD);a.px(x-1,y-1,P.MILK);}
 function fern(a,x,y){a.line(x,y+5,x,y-7,P.M,2);for(let i=0;i<3;i++){let Y=y-i*3;a.line(x,Y,x-5+i,Y-2,P.G,2);a.line(x,Y,x+5-i,Y-3,P.LEAF,2);a.px(x+4-i,Y-3,P.PALE);}a.px(x,y-7,P.LEAF);}
 function soil(a,x,y,w,h){a.ellipse(x,y,w,h,P.B);a.ellipse(x,y-1,w-1,h-1,P.W);a.line(x-w+2,y-1,x+w-3,y-2,P.L);a.px(x-2,y+1,P.B);}
 function straw(a,x,y){a.line(x-4,y+2,x+4,y-3,P.B,2);a.line(x-4,y+1,x+4,y-4,P.L);a.line(x-1,y+3,x+5,y+1,P.H);a.line(x-2,y-3,x+2,y+3,P.L);}
 const motifs=[
  // mixed: tiny clover and flowers, never replace original grass
  [[["tuft",18,20],["flower",43,44]],[["tuft",39,24],["tuft",16,42]],[["flower",21,39],["flower",27,42,1]],[["stone",42,35],["tuft",35,39]]],
  // woodland: ferns, litter, small roots, mushrooms-like clusters without false resources
  [[["fern",18,19],["leaf",43,43]],[["leaf",18,35],["leaf",25,39,-1],["fern",44,19]],[["fern",20,42],["fern",42,20],["leaf",39,45]],[["soil",26,29,8,4],["leaf",23,28],["tuft",45,43]]],
  // rocky: compact weathered flat stones, no ore-looking colored gems
  [[["stone",18,25],["stone",41,43]],[["stone",38,21,1.2],["stone",30,39,0.6],["tuft",44,29]],[["stone",19,43,1.3],["stone",44,20,0.65]],[["stone",26,24,1.25],["stone",39,42,1.1],["stone",15,45,0.5]]],
  // plant biome: flowering meadow, cultivated-earth accents (not harvestable)
  [[["flower",20,22],["flower",25,25,1],["tuft",43,42]],[["soil",23,37,7,4],["fern",43,18],["flower",26,29,1]],[["flower",19,43,1],["flower",24,40],["flower",43,20]],[["fern",20,19],["flower",44,40,1],["flower",38,43]]],
  // fauna: warm meadow, low straw, exposed earthy patches
  [[["straw",19,25],["tuft",44,40]],[["soil",34,29,8,4],["straw",39,34],["tuft",17,46]],[["straw",18,43],["straw",42,19],["flower",34,39]],[["soil",19,20,6,3],["straw",45,39],["tuft",26,25]]]
 ];
 const funcs={stone,tuft,leaf,flower,fern,soil,straw};
 for(let row=0;row<5;row++)for(let col=0;col<4;col++){
  const a=canvas(64);
  for(const [name,...args] of motifs[row][col])funcs[name](a,...args);
  for(let y=0;y<64;y++)for(let x=0;x<64;x++)atlas.px(col*64+x,row*64+y,a.b[y*64+x]);
 }
 return atlas;
}
// node: require('./biome_life_atlas') to reproduce both atlases.
function buildAtlas(kit) {
 const {P,canvas}=kit;
 const ground=makeGround(kit),fx=canvas(128,288);
 const copy=(dest,src,x,y)=>{for(let j=0;j<src.h;j++)for(let i=0;i<src.w;i++)dest.px(x+i,y+j,src.b[j*src.w+i])};
 // 9 animation strips, 4 frames each, 32x32, transparent and independent of base sprites.
 for(let row=0;row<9;row++)for(let v=0;v<4;v++){
  let a=canvas(32),q=v*Math.PI/2,dx=[0,2,0,-2][v],dy=[0,2,4,2][v];
  if(row===0){ // gear / saw
   for(let i=0;i<8;i++){let t=i*Math.PI/4+v*Math.PI/8;let x=16+Math.round(7*Math.cos(t)),y=16+Math.round(7*Math.sin(t));a.rect(x-1,y-1,3,3,P.I);a.px(x,y,P.SILVER);}
   a.ellipse(16,16,7,7,P.I);a.ellipse(16,16,6,6,P.METAL);
   for(let i=0;i<4;i++){let t=i*Math.PI/2+v*Math.PI/8;a.line(16,16,16+Math.round(5*Math.cos(t)),16+Math.round(5*Math.sin(t)),P.DEEP,2);}
   a.ellipse(16,16,2,2,P.DEEP);a.px(15,15,P.WHITE);
  }else if(row===1){ // piston
   a.rect(10,6,12,5,P.I);a.rect(11,7,10,3,P.STEEL);
   a.rect(14,10,4,5+dy,P.I);a.rect(15,10,2,4+dy,P.SILVER);
   a.rect(9,14+dy,14,5,P.I);a.rect(10,15+dy,12,2,P.COPPER);a.rect(11,15+dy,10,1,P.AMBER);
  }else if(row===2){ // furnace glow and flame
   a.rect(9,19,14,3,P.RUST);for(let i=0;i<3;i++){let x=12+i*4,h=3+((i+v)%3);a.poly([[x-2,19],[x+1,19-h],[x+2,18],[x+3,20]],P.COPPER);a.px(x+1,18,P.GOLD);}
  }else if(row===3){ // shuttle
   for(let i=0;i<5;i++)a.line(7+i*4,8,7+i*4,23,P.CREAM);
   let x=12+dx*2;a.poly([[x-4,14],[x+4,14],[x+6,16],[x+4,18],[x-4,18],[x-6,16]],P.COPPER,P.I);a.line(x-4,15,x+4,15,P.GOLD);
  }else if(row===4){ // scanner
   let y=10+v*3;a.line(8,y,24,y,P.TEAL,2);a.line(10,y,22,y,P.MINT);a.px(16,y-1,P.FOAM);
  }else if(row===5){ // foliage drifting softly
   let x=12+dx*2,y=12+dy;a.poly([[x-3,y],[x,y-3],[x+4,y-2],[x+3,y+2],[x,y+4]],P.G,P.M);a.line(x-1,y+2,x+2,y-1,P.PALE);
  }else if(row===6){ // rippling irrigation / water
   let x=8+v*3;a.line(x,16,x+8,16,P.TEAL);a.line(x+2,15,x+5,15,P.FOAM);a.line(10,20,17,20,P.MINT);
  }else if(row===7){ // drifting smoke, muted
   let x=16+dx,y=17-v*3;a.ellipse(x,y,3+v,2+Math.floor(v/2),P.GRAY);a.ellipse(x-1,y-1,2+v,2,P.STONE);
  }else{ // mineral glint, subtle, brief
   if(v!==0){let n=v===2?3:1;a.line(16-n,16,16+n,16,P.SILVER);a.line(16,16-n,16,16+n,P.CREAM);a.px(16,16,P.WHITE);}
  }
  copy(fx,a,v*32,row*32);
 }
 return {ground,fx};
}
module.exports=buildAtlas(require('./visual_art_v3'));
