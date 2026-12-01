// Automation0 — arte procedural original, com paleta própria e resolução nativa.
// As funções são independentes de GameMaker. O exportador retorna PNG RGBA.
const C={ink:"#20242a",edge:"#32363e",shadow:"#454a52",dark:"#545e68",metal:"#74818c",steel:"#9daeb4",light:"#cbd4d3",white:"#e8e6d6",bronze:"#815139",copper:"#bc7850",gold:"#e3ae62",glint:"#f6d69a",red:"#aa483c",orange:"#e76f3d",fire:"#f1b956",soil:"#684832",soil2:"#95663e",wood:"#b48250",wood2:"#d4a56b",grass:"#6e9763",green:"#47785e",mint:"#93c3a3",teal:"#397e89",cyan:"#72bcc2",glass:"#305664",coal:"#343941"};
function canvas(n){
 const b=new Uint8Array(n*n*4);
 const px=(x,y,col)=>{x=Math.round(x);y=Math.round(y);if(x<0||y<0||x>=n||y>=n)return;let v=parseInt(col.slice(1),16);b.set([v>>16,(v>>8)&255,v&255,255],4*(y*n+x))};
 const rect=(x,y,w,h,col)=>{for(let j=Math.ceil(y);j<y+h;j++)for(let i=Math.ceil(x);i<x+w;i++)px(i,j,col)};
 const line=(x,y,X,Y,col,w=1)=>{let len=Math.max(Math.abs(X-x),Math.abs(Y-y),1);for(let i=0;i<=len;i++)rect(Math.round(x+(X-x)*i/len)-Math.floor((w-1)/2),Math.round(y+(Y-y)*i/len)-Math.floor((w-1)/2),w,w,col)};
 const poly=(pts,col,outline=null)=>{let ymin=Math.floor(Math.min(...pts.map(p=>p[1]))),ymax=Math.ceil(Math.max(...pts.map(p=>p[1])));for(let y=ymin;y<=ymax;y++){let xs=[];for(let i=0;i<pts.length;i++){let a=pts[i],b=pts[(i+1)%pts.length];if((a[1]<=y&&b[1]>y)||(b[1]<=y&&a[1]>y))xs.push(a[0]+(y-a[1])*(b[0]-a[0])/(b[1]-a[1]));}xs.sort((a,b)=>a-b);for(let i=0;i+1<xs.length;i+=2)rect(Math.ceil(xs[i]),y,Math.floor(xs[i+1])-Math.ceil(xs[i])+1,1,col)}if(outline)for(let i=0;i<pts.length;i++)line(...pts[i],...pts[(i+1)%pts.length],outline)};
 const ellipse=(x,y,rx,ry,col)=>{for(let j=-ry;j<=ry;j++)for(let i=-rx;i<=rx;i++)if((i/rx)**2+(j/ry)**2<=1)px(x+i,y+j,col)};
 return {n,b,px,rect,line,poly,ellipse};
}
function panel(a,x,y,w,h,col=C.dark,highlight=C.steel){a.rect(x,y,w,h,C.ink);a.rect(x+1,y+1,w-2,h-2,col);a.rect(x+2,y+1,w-4,1,highlight);a.rect(x+2,y+h-2,w-4,1,C.shadow);for(let X of [x+2,x+w-3])for(let Y of [y+2,y+h-3])a.px(X,Y,C.light)}
function prism(a,x,y,w,d,h,top=C.metal,front=C.dark,side=C.shadow){let A=[x,y],B=[x+w,y-4],D=[x+d,y+d],E=[x+w+d,y+d-4];a.poly([D,E,[E[0],E[1]+h],[D[0],D[1]+h]],front,C.ink);a.poly([B,E,[E[0],E[1]+h],[B[0],B[1]+h]],side,C.ink);a.poly([A,B,E,D],top,C.ink);a.line(...A,...B,C.steel);a.line(D[0]+1,D[1]+1,E[0]-1,E[1]+1,C.metal);return{A,B,D,E}}
function foundation(a){a.poly([[3,40],[43,32],[61,46],[22,60]],C.ink);prism(a,4,37,39,15,5,C.dark,C.shadow,C.edge);for(let x of [19,28,37,46]){a.line(x,52-Math.floor((x-19)/4),x+3,51-Math.floor((x-19)/4),C.gold,2)}a.line(5,37,44,33,C.steel)}
function bolt(a,x,y){a.rect(x,y,3,3,C.ink);a.px(x+1,y+1,C.steel);a.px(x+1,y,C.light)}
function vent(a,x,y,w,h){panel(a,x,y,w,h,C.edge,C.metal);for(let j=2;j<h-2;j+=3)a.line(x+2,y+j,x+w-3,y+j,C.ink);a.px(x+2,y+2,C.steel)}
function tube(a,x,y,X,Y,col=C.copper){a.line(x,y,X,Y,C.ink,5);a.line(x,y,X,Y,col,3);a.line(x-1,y-1,X-1,Y-1,C.gold,1)}
function dial(a,x,y,r){a.ellipse(x,y,r,r,C.ink);a.ellipse(x,y,r-1,r-1,C.steel);a.ellipse(x,y,r-3,r-3,C.edge);a.line(x,y,x+Math.floor(r/2),y-Math.floor(r/2),C.gold);a.px(x,y,C.light)}
function wheel(a,x,y,r,col=C.metal){a.ellipse(x,y,r+1,r+1,C.ink);for(let k=0;k<8;k++){let t=k*Math.PI/4;a.rect(x+Math.round(Math.cos(t)*r)-1,y+Math.round(Math.sin(t)*r)-1,3,3,C.ink)}a.ellipse(x,y,r-1,r-1,col);for(let k=0;k<6;k++){let t=k*Math.PI/3;a.line(x,y,x+Math.round(Math.cos(t)*(r-2)),y+Math.round(Math.sin(t)*(r-2)),C.shadow,2)}a.ellipse(x,y,3,3,C.ink);a.ellipse(x,y,2,2,C.light)}
function lamp(a,x,y,on=C.mint){a.rect(x,y,5,4,C.ink);a.rect(x+1,y+1,3,2,on);a.px(x+1,y+1,C.white)}
function port(a,view){if(view===0){prism(a,43,36,9,6,5,C.steel,C.dark,C.edge);a.line(51,40,56,43,C.gold,2)}else if(view===1){prism(a,11,27,12,5,4,C.steel,C.dark,C.edge);a.line(14,28,22,27,C.gold,2)}else if(view===2){prism(a,21,47,10,7,5,C.steel,C.dark,C.edge);a.line(27,50,33,49,C.gold,2)}}
function planter(){const a=canvas(64);a.poly([[3,39],[43,30],[61,43],[23,60]],C.edge);prism(a,4,29,38,15,11,C.wood,C.bronze,C.soil);a.poly([[9,30],[41,26],[54,38],[22,43]],C.ink);a.poly([[11,31],[41,28],[51,38],[22,41]],C.soil);for(let y=29;y<42;y++){for(let x=11;x<52;x++){if(x<12+(y-29)*0.8||x>41+(y-29)*0.8)continue;if((x*13+y*17)%19===0)a.px(x,y,C.soil2)}}a.line(9,29,41,25,C.wood2);a.line(22,44,55,39,C.wood2);for(let j=0;j<3;j++)a.line(20,47+j*3,57,42+j*3,j===0?C.wood:C.soil);for(let p of [[8,31],[42,27],[55,39],[22,44]])bolt(a,...p);for(let i=0;i<5;i++){a.px(22+i*3,37+(i%2),C.soil2);a.px(29+i*2,33+(i%3),C.wood)}return a}
function pole(){const a=canvas(32);prism(a,5,21,14,7,3,C.metal,C.dark,C.edge);a.poly([[13,24],[13,3],[17,2],[19,4],[19,23]],C.dark,C.ink);a.line(14,4,14,22,C.steel);a.rect(8,5,17,4,C.ink);a.rect(9,6,15,1,C.steel);for(let x of [9,21]){a.rect(x,3,4,4,C.bronze);a.rect(x+1,2,2,3,C.gold);a.px(x+1,2,C.glint)}a.rect(14,9,5,3,C.copper);a.px(15,9,C.gold);return a}
function machine(name,view=0){
 if(name==="replantadora")return planter();if(name==="poste")return pole();
 const a=canvas(64);const {rect:R,line:L,poly:P,ellipse:E}=a;foundation(a);
 const v=view===0?0:view===1?1:2;
 if(name==="fundicao"||name==="carvoaria"){
  const wood=name==="carvoaria";prism(a,11,19,29,13,22,wood?C.soil2:C.metal,wood?C.bronze:C.dark,C.edge);
  const fx=v===0?25:v===1?16:24,fy=v===1?24:34;panel(a,fx,fy,21,17,C.edge,C.steel);R(fx+4,fy+4,13,10,C.red);R(fx+6,fy+5,9,8,C.orange);R(fx+8,fy+6,5,7,C.fire);R(fx+10,fy+8,3,4,C.glint);L(fx+2,fy+15,fx+18,fy+15,C.ink,2);
  let sx=v===0?39:14;prism(a,sx,5,9,6,19,C.steel,C.dark,C.edge);E(sx+7,8,6,4,C.ink);E(sx+7,7,4,2,C.shadow);L(sx+1,11,sx+1,23,C.steel);tube(a,14,27,10,38);lamp(a,46,48,C.fire);if(wood){for(let i=0;i<3;i++){L(5+i*4,42,13+i*4,39,C.wood2,3)}}
 }else if(name==="triturador"){
  prism(a,9,20,33,12,22,C.metal,C.dark,C.edge);P([[13,23],[39,17],[51,27],[25,34]],C.ink,C.steel);P([[16,24],[39,20],[47,27],[25,31]],C.edge);
  for(let k=0;k<2;k++){let x=22+k*13,y=25-k*3;E(x,y,9,5,C.ink);E(x,y,8,4,C.metal);for(let i=0;i<4;i++)L(x-6+i*4,y-3,x-6+i*4,y+3,C.light,2)}
  vent(a,25,37,20,10);tube(a,12,32,8,43);dial(a,49,36,5);lamp(a,46,48,C.gold);
 }else if(name==="prensa"){
  prism(a,13,32,28,12,12,C.dark,C.shadow,C.edge);panel(a,25,44,19,9,C.edge,C.steel);for(let x of [15,42]){prism(a,x,9,5,6,29,C.steel,C.dark,C.edge);L(x+1,15,x+1,39,C.light)}
  prism(a,10,5,34,12,8,C.metal,C.dark,C.edge);R(28,19,9,12,C.ink);R(30,19,5,12,C.steel);prism(a,22,30,20,9,4,C.gold,C.bronze,C.edge);vent(a,46,33,10,10);lamp(a,26,47,C.mint);
 }else if(name==="extrator_mineral"||name==="pedreira"){
  prism(a,9,29,32,13,15,C.metal,C.dark,C.edge);vent(a,27,42,19,10);let x=v===0?42:v===1?23:28;let y=v===0?28:v===1?20:37;
  tube(a,17,33,17,11,C.metal);prism(a,12,8,11,6,7,C.steel,C.dark,C.edge);L(21,13,x,Math.max(8,y-14),C.ink,8);L(21,13,x,Math.max(8,y-14),C.gold,5);L(21,11,x,Math.max(6,y-16),C.glint,1);wheel(a,20,13,5);L(x,Math.max(8,y-14),x,y+7,C.ink,8);L(x,Math.max(8,y-14),x,y+5,C.steel,5);
  for(let j=0;j<5;j++)L(x-5+j%2,y-3+j*3,x+5-j%2,y-1+j*3,C.ink,2);P([[x-3,y+10],[x+3,y+10],[x,y+15]],C.light,C.ink);lamp(a,49,47,C.gold);
 }else if(name==="colhedora"){
  prism(a,9,27,30,13,16,C.soil2,C.dark,C.edge);panel(a,25,42,18,10,C.edge,C.steel);let x=v===0?45:v===1?21:32,y=v===0?26:v===1?13:37;wheel(a,22,25,8,C.bronze);L(22,25,x,y,C.ink,9);L(22,25,x,y,C.gold,5);L(22,23,x,y-2,C.glint,1);wheel(a,x,y,10,C.steel);E(x,y,4,4,C.dark);lamp(a,46,47,C.mint);
 }else if(name==="fabrica"||name==="montadora"){
  prism(a,9,23,31,13,20,C.metal,C.dark,C.edge);P([[13,25],[38,20],[48,29],[23,34]],C.edge,C.ink);P([[17,26],[32,23],[39,29],[24,32]],name==="montadora"?C.green:C.bronze,C.ink);for(let i=0;i<5;i++)L(20+i*3,28-Math.floor(i/2),22+i*3,28-Math.floor(i/2),C.gold);
  let x=v===0?45:v===1?18:35,y=v===0?14:v===1?9:28;wheel(a,19,22,5,C.bronze);L(19,22,26,8,C.ink,7);L(19,22,26,8,C.gold,4);wheel(a,26,8,4,C.dark);L(26,8,x,y,C.ink,7);L(26,8,x,y,C.gold,4);L(x,y,x,y+8,C.steel,4);L(x-4,y+8,x+4,y+8,C.ink,2);vent(a,26,39,19,10);lamp(a,48,46,C.mint);
 }else if(name==="laboratorio"){
  prism(a,9,22,33,13,20,C.steel,C.dark,C.edge);P([[12,23],[39,18],[50,29],[23,34]],C.glass,C.ink);L(13,23,39,19,C.cyan);P([[19,24],[33,22],[41,29],[27,31]],C.teal,C.cyan);
  for(let j=0;j<2;j++){let x=j?45:13,y=j?14:10;prism(a,x,y,6,5,14,C.cyan,C.glass,C.teal);R(x+5,y+6,3,9,C.teal);R(x+6,y+9,2,5,C.mint);tube(a,x+4,y+14,x+4,y+21,C.metal)}
  panel(a,25,40,21,12,C.edge,C.steel);R(28,43,11,5,C.teal);R(29,43,9,1,C.cyan);lamp(a,40,44,C.mint);
 }else if(name==="integrador"){
  prism(a,10,13,32,13,31,C.dark,C.edge,C.shadow);
  if(v===1){vent(a,24,29,20,18);tube(a,13,24,13,44,C.metal)}else{for(let j=0;j<4;j++){let y=27+j*6;panel(a,24,y,21,5,C.dark,C.steel);R(27,y+2,11,1,C.ink);lamp(a,39,y+1,j%2?C.gold:C.mint)}}
  P([[13,15],[39,11],[48,19],[23,24]],C.metal,C.ink);for(let i=0;i<5;i++)L(18+i*4,17,24+i*4,22,C.edge);R(12,22,4,23,C.shadow);L(12,22,12,44,C.steel);lamp(a,48,48,C.cyan);
 }else if(name==="gerador"){
  prism(a,10,23,30,13,19,C.dark,C.edge,C.shadow);for(let j=0;j<3;j++){let x=18+j*8,y=24-j*2;E(x,y,8,7,C.ink);E(x,y,6,5,C.copper);for(let k=-4;k<=4;k+=3)L(x+k,y-3,x+k,y+3,C.gold);E(x,y,2,2,C.ink)}tube(a,12,27,12,10,C.metal);prism(a,9,6,7,5,12,C.steel,C.dark,C.edge);
  wheel(a,43,37,11,C.metal);dial(a,43,37,6);panel(a,23,42,12,9,C.edge,C.steel);lamp(a,25,45,C.gold);L(48,25,55,31,C.ink,4);L(48,25,55,31,C.copper,2);
 }
 port(a,v);for(const [x,y] of [[20,49],[40,45],[13,39]])bolt(a,x,y);return a;
}
function belt(name,view=0){
 const a=canvas(32);
 const R=a.rect,L=a.line;
 function path(points){for(let i=0;i+1<points.length;i++){let p=points[i],q=points[i+1];L(...p,...q,C.ink,17);L(...p,...q,C.dark,13);L(...p,...q,C.shadow,9)}for(let i=0;i+1<points.length;i++){let p=points[i],q=points[i+1],d=Math.max(Math.abs(q[0]-p[0]),Math.abs(q[1]-p[1]));for(let k=1;k<d;k+=4){let x=p[0]+(q[0]-p[0])*k/d,y=p[1]+(q[1]-p[1])*k/d;if(Math.abs(q[0]-p[0])>0)L(x,y-4,x,y+4,C.metal,1);else L(x-4,y,x+4,y,C.metal,1)}}}
 let pts=[[-1,16],[16,16],[33,16]];
 if(name==="esteira_direita")pts=[[-1,16],[16,16],[16,33]];
 if(name==="esteira_esquerda")pts=[[-1,16],[16,16],[16,-1]];
 path(pts);
 if(name==="divisor")path([[16,16],[16,33]]);
 if(name==="unificador")path([[16,-1],[16,16]]);
 const ends=[pts[0],pts[pts.length-1]];if(name==="divisor")ends.push([16,33]);if(name==="unificador")ends.push([16,-1]);
 for(const p of ends){if(p[0]<0||p[0]>31){let x=p[0]<0?0:29;R(x,8,3,17,C.edge);R(x+1,9,1,15,C.gold)}else{let y=p[1]<0?0:29;R(8,y,17,3,C.edge);R(9,y+1,15,1,C.gold)}}
 if(name==="divisor"||name==="unificador"){panel(a,11,11,11,11,C.dark,C.steel);lamp(a,14,14,C.gold)}
 // Rotaciona a imagem inteira, preservando a quiralidade das curvas.
 let out=a;for(let k=0;k<view;k++){let b=canvas(32);for(let y=0;y<32;y++)for(let x=0;x<32;x++){let i=4*(y*32+x);b.b.set(out.b.slice(i,i+4),4*((31-x)*32+y))}out=b}return out;
}
function item(name){
 const a=canvas(24);const {rect:R,line:L,poly:P,ellipse:E}=a;
 const copper=name.includes("copper"),metal=copper?C.copper:C.steel,bright=copper?C.gold:C.light;
 if(name==="plank"){
  for(let j=0;j<3;j++){let x=3+j*2,y=11-j*3;P([[x,y],[x+14,y-4],[x+18,y],[x+4,y+5]],C.wood2,C.ink);P([[x+4,y+5],[x+18,y],[x+18,y+3],[x+4,y+8]],C.wood,C.ink);P([[x,y],[x+4,y+5],[x+4,y+8],[x,y+3]],C.bronze,C.ink);L(x+4,y+2,x+15,y-1,C.soil2);a.px(x+7,y+1,C.glint)}
 }else if(name.startsWith("block_")){
  P([[3,8],[10,3],[18,5],[22,12],[18,20],[8,22],[2,16]],C.dark,C.ink);P([[3,8],[10,3],[18,5],[18,12],[11,15],[5,12]],C.metal,C.edge);P([[11,15],[18,12],[22,12],[18,20],[8,22]],C.shadow,C.edge);L(5,8,10,5,C.steel);L(11,15,13,19,C.edge);a.px(16,7,C.light);
 }else if(name.startsWith("ore_")||name==="charcoal"){
  let shade=name.includes("coal")?C.coal:name==="charcoal"?C.edge:metal;let shine=name.includes("coal")||name==="charcoal"?C.metal:bright;
  for(const [x,y,s] of [[2,9,8],[10,4,11],[13,13,8]]){P([[x,y+2],[x+3,y],[x+s-2,y+1],[x+s,y+5],[x+s-3,y+8],[x+2,y+7]],C.ink);P([[x+1,y+2],[x+3,y+1],[x+s-3,y+2],[x+s-1,y+5],[x+s-4,y+7],[x+2,y+6]],shade);L(x+3,y+2,x+s-3,y+3,shine);a.px(x+4,y+1,C.light)}
  if(name==="charcoal")L(5,13,9,12,C.wood);
 }else if(name.startsWith("bar_")||name.includes("_plate")){
  let plate=name.includes("_plate"),h=plate?2:4;
  for(let j=0;j<2;j++){let x=2+j*3,y=11-j*5;P([[x,y],[x+14,y-4],[x+20,y],[x+6,y+5]],metal,C.ink);P([[x+6,y+5],[x+20,y],[x+20,y+h],[x+6,y+5+h]],copper?C.bronze:C.dark,C.ink);P([[x,y],[x+6,y+5],[x+6,y+5+h],[x,y+h]],copper?C.copper:C.metal,C.ink);L(x+2,y,x+14,y-3,bright);L(x+7,y+4,x+18,y+1,bright)}
 }else if(name.includes("_wire")){
  E(12,13,10,8,C.ink);E(12,12,9,7,metal);E(12,12,5,4,C.ink);E(12,12,3,2,C.edge);for(let i=0;i<3;i++){E(12,10-i,8-i,5-i,C.ink);E(12,10-i,7-i,4-i,metal)}E(12,8,3,2,C.ink);L(4,16,7,18,bright);L(18,15,21,17,metal,2);a.px(21,16,bright);
 }else if(name==="component"||name==="circuit"||name==="processor"){
  let col=name==="component"?C.bronze:C.green;P([[2,5],[19,3],[22,7],[22,19],[5,22],[2,18]],C.ink);P([[3,6],[18,4],[21,8],[21,18],[5,21],[3,17]],col);for(let j=0;j<4;j++){R(4,7+j*3,3,1,C.gold);R(17,6+j*3,4,1,C.gold);L(6,7+j*3,10,9+j*2,C.copper)}panel(a,8,8,9,10,C.edge,C.steel);R(10,10,5,5,name==="processor"?C.teal:name==="circuit"?C.mint:C.gold);L(11,11,14,11,C.light);if(name==="processor"){for(let j=0;j<4;j++){R(7+j*3,6,1,2,C.light);R(7+j*3,18,1,2,C.light)}}else if(name==="component"){lamp(a,5,15,C.glint)}
 }else if(name==="motor"){
  P([[3,9],[7,4],[18,5],[21,9],[21,17],[16,21],[6,19]],C.ink);P([[7,5],[18,6],[20,10],[19,16],[15,19],[7,17]],C.copper,C.edge);for(let i=0;i<4;i++)L(8+i*3,7,8+i*3,16,C.gold,1);E(6,13,5,6,C.ink);E(6,13,4,5,C.metal);E(6,13,2,3,C.edge);R(1,12,5,3,C.steel);R(18,10,5,4,C.metal);R(10,3,6,3,C.dark);
 }else if(name==="server"||name==="supercomputer"){
  prism(a,4,3,12,4,16,C.metal,C.dark,C.edge);for(let j=0;j<4;j++){R(9,8+j*3,11,2,C.ink);R(10,8+j*3,6,1,C.steel);a.px(18,8+j*3,j%2?C.gold:C.mint)}if(name==="supercomputer"){R(2,5,4,15,C.teal);R(19,5,4,15,C.teal);R(3,6,1,13,C.cyan);R(20,6,1,13,C.cyan);R(8,4,8,2,C.gold)}
 }return a;
}
function paint_base(name,view=0){if(["esteira_direita","esteira_esquerda","divisor","unificador"].includes(name))return belt(name,view);if(["fundicao","triturador","prensa","fabrica","extrator_mineral","replantadora","carvoaria","colhedora","pedreira","montadora","laboratorio","integrador","gerador","poste"].includes(name))return machine(name,view);return item(name)}
function encodePNG(a){const u32=n=>[(n>>>24)&255,(n>>>16)&255,(n>>>8)&255,n&255];function chunk(name,data){let q=[...name].map(c=>c.charCodeAt(0)).concat(data),c=0xffffffff;for(const b of q){c^=b;for(let i=0;i<8;i++)c=(c>>>1)^((c&1)?0xedb88320:0)}return [...u32(data.length),...q,...u32((c^0xffffffff)>>>0)]}
 let raw=[];for(let i=0;i<a.n;i++)raw.push(0,...a.b.slice(i*a.n*4,(i+1)*a.n*4));let z=[0x78,0x01];for(let off=0;off<raw.length;off+=60000){let len=Math.min(60000,raw.length-off);z.push(off+len===raw.length?1:0,len&255,len>>8,(~len)&255,((~len)>>8)&255,...raw.slice(off,off+len))}let x=1,y=0;for(const v of raw){x=(x+v)%65521;y=(y+x)%65521}z.push(...u32((y<<16)|x));const bytes=[137,80,78,71,13,10,26,10,...chunk("IHDR",[...u32(a.n),...u32(a.n),8,6,0,0,0]),...chunk("IDAT",z),...chunk("IEND",[])];const abc="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";let s="";for(let i=0;i<bytes.length;i+=3){let v=(bytes[i]<<16)|((bytes[i+1]||0)<<8)|(bytes[i+2]||0);s+=abc[v>>18]+abc[(v>>12)&63]+(i+1<bytes.length?abc[(v>>6)&63]:"=")+(i+2<bytes.length?abc[v&63]:"=")}return s;
}


// Segunda expansão: cerâmica, mecânica fina, fotônica e computação distribuída.
// Mantém a paleta industrial; silhuetas próprias e detalhes de funcionamento.
function industrial2(name,view){
 const a=canvas(64),{rect:R,line:L,poly:P,ellipse:E}=a;foundation(a);
 const v=view===0?0:view===1?1:2;
 const base=prism(a,8,25,33,14,18,C.dark,C.edge,C.shadow);
 if(name==="forno_ceramico"){
  prism(a,12,13,27,13,25,C.bronze,C.soil,C.edge);
  for(let j=0;j<4;j++){let y=29+j*5;L(26,y,49,y-4,C.soil2);for(let k=0;k<3;k++)L(30+k*8+(j%2)*3,y-4,30+k*8+(j%2)*3,y,C.ink)}
  let x=v===1?16:28,y=v===2?37:29;panel(a,x,y,19,17,C.edge,C.copper);
  E(x+9,y+8,7,6,C.red);E(x+9,y+8,5,4,C.orange);E(x+9,y+8,3,2,C.glint);
  let sx=v===0?38:14;prism(a,sx,3,9,6,17,C.steel,C.dark,C.edge);E(sx+7,6,6,3,C.ink);E(sx+7,5,4,2,C.shadow);
  tube(a,12,24,8,36,C.copper);lamp(a,46,46,C.gold);
 }else if(name==="usinadora"){
  prism(a,10,18,32,13,21,C.metal,C.dark,C.edge);
  P([[13,20],[40,16],[50,26],[24,30]],C.edge,C.ink);
  let x=v===0?37:v===1?22:32,y=v===2?30:23;
  wheel(a,x,y,10,C.steel);E(x,y,4,4,C.ink);E(x,y,2,2,C.copper);
  tube(a,15,31,15,13,C.metal);L(15,13,x-4,y-8,C.ink,6);L(15,13,x-4,y-8,C.gold,3);
  panel(a,24,38,23,12,C.edge,C.steel);for(let i=0;i<3;i++)L(28+i*5,41,28+i*5,47,C.metal,2);lamp(a,42,43,C.mint);
 }else if(name==="fotolitografia"){
  prism(a,10,16,32,13,23,C.steel,C.dark,C.edge);
  P([[13,18],[39,14],[50,24],[24,29]],C.glass,C.ink);
  P([[16,19],[35,16],[45,23],[25,26]],C.teal,C.cyan);
  let x=v===0?36:v===1?20:29,y=v===2?29:18;
  E(x,y,9,7,C.ink);E(x,y,7,5,C.metal);E(x,y,5,4,C.cyan);E(x,y,2,2,C.white);
  for(let i=0;i<3;i++){L(x-9+i*3,y+7,x-9+i*3,y+13,C.cyan);a.px(x-9+i*3,y+14,C.white)}
  prism(a,9,6,8,5,17,C.dark,C.edge,C.shadow);lamp(a,14,10,C.mint);
  panel(a,25,38,22,13,C.edge,C.steel);R(28,41,11,6,C.teal);L(29,42,37,42,C.cyan);lamp(a,41,43,C.mint);
 }else if(name==="centro_dados"){
  prism(a,10,11,32,13,33,C.dark,C.edge,C.shadow);
  if(v===1){vent(a,24,27,22,20);for(let i=0;i<4;i++)L(13,24+i*5,20,25+i*5,C.metal)}
  else for(let i=0;i<5;i++){let y=23+i*5;panel(a,24,y,23,5,C.dark,C.steel);R(27,y+2,12,1,C.ink);lamp(a,41,y+1,i%2?C.cyan:C.mint)}
  P([[13,13],[39,9],[48,17],[23,22]],C.steel,C.ink);
  for(let i=0;i<3;i++){E(21+i*9,15-i,4,3,C.ink);E(21+i*9,15-i,2,1,C.cyan)}
  tube(a,12,28,12,44,C.copper);lamp(a,47,47,C.gold);
 }
 port(a,v);
 for(const [x,y] of [[20,49],[40,45],[13,39]])bolt(a,x,y);
 // Pequenos rebites e brilho nas bordas: detalhes localizados, sem ruído aleatório.
 L(10,39,19,46,C.steel);L(25,53,49,48,C.metal);
 return a;
}
function item2(name){
 const a=canvas(24),{rect:R,line:L,poly:P,ellipse:E}=a;
 if(name==="ceramic"){
  for(let i=0;i<2;i++){let x=3+i*3,y=11-i*5;P([[x,y],[x+13,y-3],[x+17,y+1],[x+5,y+5]],C.white,C.ink);P([[x+5,y+5],[x+17,y+1],[x+17,y+4],[x+5,y+8]],C.wood2,C.ink);L(x+3,y,x+12,y-2,C.glint)}
 }else if(name==="glass"){
  P([[3,7],[16,3],[21,7],[21,17],[8,22],[3,18]],C.ink);
  P([[4,8],[16,4],[20,8],[20,16],[8,20],[4,17]],C.teal);
  P([[5,9],[16,5],[19,8],[8,12]],C.cyan);L(5,9,16,5,C.white);L(8,12,8,19,C.light);L(10,16,18,9,C.mint);
 }else if(name==="gear"){wheel(a,12,12,9,C.steel);E(12,12,4,4,C.ink);E(12,12,2,2,C.dark);L(7,5,11,4,C.light)}
 else if(name==="bearing"){E(12,12,10,9,C.ink);E(12,11,9,8,C.metal);E(12,11,6,5,C.ink);for(let i=0;i<8;i++){let t=i*Math.PI/4;E(Math.round(12+7*Math.cos(t)),Math.round(11+6*Math.sin(t)),2,2,C.light)}E(12,11,4,3,C.dark);E(12,11,3,2,C.ink)}
 else if(name==="optical_fiber"){E(12,12,10,8,C.ink);E(12,11,9,7,C.glass);E(12,11,7,5,C.cyan);E(12,11,4,3,C.ink);L(4,16,8,18,C.cyan,2);L(18,15,22,18,C.teal,2);a.px(22,18,C.white);L(6,7,13,5,C.white)}
 else if(name==="sensor"){P([[3,6],[17,3],[21,7],[21,18],[6,21],[3,17]],C.ink);P([[4,7],[17,4],[20,8],[20,17],[6,20],[4,16]],C.dark);E(12,11,7,6,C.ink);E(12,11,5,4,C.teal);E(12,11,3,3,C.cyan);a.px(11,9,C.white);for(let j=0;j<3;j++)R(7+j*4,18,2,2,C.gold)}
 else if(name==="memory"){P([[2,5],[20,3],[22,6],[22,17],[3,21],[2,18]],C.ink);P([[3,6],[19,4],[21,7],[21,16],[4,19],[3,17]],C.green);for(let i=0;i<3;i++)panel(a,5+i*5,8,5,7,C.edge,C.steel);for(let i=0;i<6;i++)R(5+i*2,17-i%2,1,2,C.gold)}
 else if(name==="data_core"){P([[4,6],[12,2],[21,6],[23,14],[17,21],[7,22],[1,15]],C.ink);P([[5,7],[12,3],[20,7],[21,14],[16,20],[8,21],[3,15]],C.dark);E(12,12,8,8,C.glass);E(12,12,6,6,C.cyan);E(12,12,4,4,C.teal);E(12,12,2,2,C.white);for(let i=0;i<4;i++){let t=i*Math.PI/2;L(12+Math.round(5*Math.cos(t)),12+Math.round(5*Math.sin(t)),12+Math.round(9*Math.cos(t)),12+Math.round(9*Math.sin(t)),C.gold)}}
 return a;
}
function paint_expansion(name,view=0){
 if(["forno_ceramico","usinadora","fotolitografia","centro_dados"].includes(name))return industrial2(name,view);
 if(["ceramic","glass","gear","bearing","optical_fiber","sensor","memory","data_core"].includes(name))return item2(name);
 return paint_base(name,view);
}

function power_art(name){
 const a=canvas(64),{rect:R,line:L,poly:P,ellipse:E}=a;foundation(a);
 if(name==="painel_solar"){
  for(const [x,y] of [[15,35],[39,31]]){L(x,y,x,y+13,C.ink,5);L(x,y,x,y+12,C.steel,3)}
  P([[7,19],[40,11],[57,30],[24,40]],C.ink);
  P([[9,20],[40,13],[54,30],[24,37]],C.steel);
  P([[12,21],[39,15],[51,29],[25,35]],C.glass);
  for(let i=1;i<5;i++)L(12+i*5,21-i,25+i*5,35-i,C.steel);
  for(let j=1;j<4;j++)L(12+j*3,21+j*3,39+j*3,15+j*4,C.teal);
  L(12,21,39,15,C.cyan);L(25,35,51,29,C.light);
  L(24,40,57,30,C.dark,2);tube(a,39,45,49,40,C.copper);
  panel(a,25,46,13,8,C.edge,C.steel);lamp(a,29,48,C.mint);
 }else{
  prism(a,10,18,32,13,23,C.dark,C.edge,C.shadow);
  P([[12,19],[39,15],[50,25],[24,30]],C.steel,C.ink);
  for(let i=0;i<3;i++){
   let x=17+i*9,y=20-i;E(x,y,5,4,C.ink);E(x,y,4,3,C.metal);E(x,y,2,1,C.gold);
  }
  for(let i=0;i<3;i++){let x=25+i*7;panel(a,x,34,6,13,C.glass,C.steel);R(x+2,36,2,9,C.mint)}
  tube(a,13,23,13,39,C.copper);tube(a,45,27,51,31,C.metal);lamp(a,45,47,C.gold);
  for(const [x,y] of [[13,39],[20,49],[40,46]])bolt(a,x,y);
 }return a;
}
// Silhuetas dos componentes digitais refeitas: legibilidade em 24 pixels.
function electronics_art(name){
 const a=canvas(24),{rect:R,line:L,poly:P,ellipse:E}=a;
 if(name==="component"){
  P([[3,9],[12,4],[21,8],[21,16],[12,21],[3,17]],C.ink);
  P([[4,9],[12,5],[20,8],[12,13]],C.copper,C.edge);
  P([[4,10],[12,14],[12,20],[4,16]],C.bronze,C.ink);
  P([[13,14],[20,9],[20,16],[13,20]],C.dark,C.ink);
  E(12,9,4,3,C.ink);E(12,9,3,2,C.gold);E(12,9,1,1,C.edge);
  for(let i=0;i<3;i++)L(4+i*2,17+i,4+i*2,20+i,C.steel);
 }else if(name==="circuit"){
  P([[2,5],[20,3],[22,6],[22,18],[3,21],[2,18]],C.ink);
  P([[3,6],[19,4],[21,7],[21,17],[4,20],[3,17]],C.green);
  for(let i=0;i<3;i++){L(4,8+i*4,9,8+i*4,C.gold);L(15,7+i*4,20,7+i*4,C.gold)}
  panel(a,9,8,7,9,C.edge,C.steel);R(11,10,3,5,C.ink);
  lamp(a,4,14,C.mint);R(18,9,2,3,C.bronze);a.px(18,9,C.gold);
 }else if(name==="processor"){
  R(4,4,16,16,C.ink);R(5,5,14,14,C.bronze);R(7,7,10,10,C.steel);R(8,8,8,8,C.dark);
  R(9,9,6,6,C.teal);R(10,10,4,4,C.cyan);a.px(10,10,C.white);
  for(let i=0;i<5;i++){let p=6+i*3;R(p,2,1,3,C.gold);R(p,19,1,3,C.gold);R(2,p,3,1,C.gold);R(19,p,3,1,C.gold)}
 }else if(name==="server"){
  prism(a,5,3,11,4,17,C.steel,C.dark,C.edge);
  for(let i=0;i<4;i++){R(10,9+i*3,9,2,C.ink);R(11,9+i*3,5,1,C.metal);a.px(17,9+i*3,i%2?C.gold:C.mint)}
 }else if(name==="supercomputer"){
  P([[1,5],[8,2],[15,4],[23,3],[23,20],[16,22],[8,20],[1,22]],C.ink);
  R(2,6,6,14,C.dark);R(9,5,6,15,C.glass);R(16,6,6,14,C.dark);
  for(let i=0;i<4;i++){R(3,8+i*3,4,2,C.metal);R(17,8+i*3,4,2,C.metal);a.px(6,8+i*3,C.mint);a.px(20,8+i*3,C.gold)}
  E(12,12,3,6,C.cyan);E(12,12,2,4,C.teal);R(11,10,2,4,C.white);
 }return a;
}
function paint(name,view=0){
 if(["painel_solar","acumulador"].includes(name))return power_art(name);
 if(["component","circuit","processor","server","supercomputer"].includes(name))return electronics_art(name);
 return paint_expansion(name,view);
}
if (typeof module !== 'undefined') module.exports = {paint,encodePNG};
