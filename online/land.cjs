'use strict';
// Direct port of land_random, land_axis and land_shape from obj_game/Create_0.gml.
// For N>1 keep the same sector count and scale the dimensions by sqrt(N).
const D=require('./domain.cjs');
const clamp=(x,a,b)=>Math.max(a,Math.min(b,x)),key=(x,y)=>x+':'+y;
const current=w=>w.simulationVersion===2;
const rng=seed=>({value:1+(Math.abs(Math.floor(seed))%2147483646)});
function random(r){r.value=r.value*16807%2147483647;return r.value/2147483647;}
function axis(total,r){let n=Math.max(1,Math.floor(total/10));if(n>1&&n%2===0)n--;const cuts=[0];for(let k=1;k<n;k++)cuts.push(clamp(Math.round(k*total/n)+Math.floor(random(r)*5)-2,cuts[k-1]+8,total-(n-k)*8));cuts.push(total);return cuts;}
function shape(s,r,starter){
 const iw=s.right-s.left-2,ih=s.bottom-s.top-2,cx=Math.floor(iw/2),cy=Math.floor(ih/2),mask=Array(iw*ih).fill(false),scores=[];
 const phase=random(r)*2*Math.PI,skew=(random(r)-.5)*.75,freq=2+Math.floor(random(r)*3);let fraction=.43+random(r)*.39;
 if(starter)fraction=Math.max(fraction,.72);let target=clamp(Math.round(iw*ih*fraction),9,iw*ih),count=0,core=starter?2:1;
 for(let y=0;y<ih;y++)for(let x=0;x<iw;x++){const j=y*iw+x,dx=(x-cx)/Math.max(1,iw*.5),dy=(y-cy)/Math.max(1,ih*.5);scores[j]=Math.hypot(dx+skew*dy,dy)*(1+.20*Math.sin(Math.atan2(dy,dx)*freq+phase))+.17*random(r);if(Math.abs(x-cx)<=core&&Math.abs(y-cy)<=core){mask[j]=true;count++;}}
 target=Math.max(target,count);
 while(count<target){let best=-1;for(let y=0;y<ih;y++)for(let x=0;x<iw;x++){const j=y*iw+x;if(mask[j])continue;if((x>0&&mask[j-1]||x+1<iw&&mask[j+1]||y>0&&mask[j-iw]||y+1<ih&&mask[j+iw])&&(best<0||scores[j]<scores[best]))best=j;}if(best<0)break;mask[best]=true;count++;}
 let sx=0,sy=0;s.tiles=[];
 for(let y=0;y<ih;y++)for(let x=0;x<iw;x++){if(!mask[y*iw+x])continue;const tx=s.left+1+x,ty=s.top+1+y,frame=random(r)<.25?1+Math.floor(random(r)*3):0;s.tiles.push({tx,ty,frame});sx+=tx+.5;sy+=ty+.5;}
 s.area=s.tiles.length;s.cx=sx/s.area;s.cy=sy/s.area;s.spawn_x=(s.left+1+cx)*64+32;s.spawn_y=(s.top+1+cy)*64+32;
}
function create(seed,n){
 const r=rng(seed);for(let j=0;j<5;j++)random(r);const bx=axis(60,r),by=axis(33,r),scale=Math.sqrt(n),xs=bx.map(x=>Math.round(x*scale)),ys=by.map(y=>Math.round(y*scale));
 const cols=xs.length-1,rows=ys.length-1,sc=Math.floor(cols/2),sr=Math.floor(rows/2),sectors=[];
 for(let row=0;row<rows;row++)for(let col=0;col<cols;col++){const s={id:row*cols+col,col,row,left:xs[col],right:xs[col+1],top:ys[row],bottom:ys[row+1],owned:row===sr&&col===sc,biome:'mixed',spawnTicks:0,cursor:0};shape(s,r,s.owned);sectors.push(s);}
 const start=sectors[sr*cols+sc],types=['forest','mineral','plants','fauna'],br=rng(seed*31+7919);
 for(let j=3;j>0;j--){const k=Math.floor(random(br)*(j+1));[types[j],types[k]]=[types[k],types[j]];}
 let assigned=0;for(let dist=1;dist<cols+rows;dist++)for(const s of sectors)if(Math.abs(s.col-sc)+Math.abs(s.row-sr)===dist)s.biome=types[assigned++%4];
 for(const s of sectors)s.price=Math.ceil((10+s.area+.8*Math.hypot(s.cx-start.cx,s.cy-start.cy))/5)*5;
 const land={width:xs.at(-1),height:ys.at(-1),cols,rows,start:start.id,sectors,bridges:{},ground:{},revision:1};
 addGround(land,start);return land;
}
function addGround(l,s){for(const t of s.tiles){const k=key(t.tx,t.ty);if(!Object.hasOwn(l.bridges,k))l.ground[k]={frame:t.frame,biome:s.biome};}}
function tile(l,x,y){const k=key(x,y);return Object.hasOwn(l.bridges,k)||Object.hasOwn(l.ground,k);}
function onLand(w,x,y,margin=12){if(!current(w))return x>=18&&y>=18&&x<=w.width-18&&y<=w.height-18;const l=w.land;return [-margin,margin].every(dx=>[-margin,margin].every(dy=>tile(l,Math.floor((x+dx)/64),Math.floor((y+dy)/64))));}
function center(w,x,y){return current(w)?{x:Math.floor(x/64)*64+32,y:Math.floor(y/64)*64+32}:{x:Math.round(x/64)*64,y:Math.round(y/64)*64};}
function adjacent(l,s){return l.sectors.some(v=>v.owned&&Math.abs(v.col-s.col)+Math.abs(v.row-s.row)===1);}
function buy(w,id){const l=w.land,f=w.factory;if(!current(w)||!D.int(id,0,l.sectors.length-1))D.fail(400,'Ilha inválida.');const s=l.sectors[id];if(s.owned||!adjacent(l,s))D.fail(409,'Adquira primeiro uma ilha vizinha.');if(f.money<s.price)D.fail(409,'Moedas insuficientes.');f.money-=s.price;s.owned=true;addGround(l,s);l.revision++;return s;}
function bridge(w,p,x,y){if(!current(w)||!Number.isFinite(x)||!Number.isFinite(y))D.fail(400,'Posição inválida.');const l=w.land,tx=Math.floor(x/64),ty=Math.floor(y/64),k=key(tx,ty);
 if(tx<0||ty<0||tx>=l.width||ty>=l.height||Math.hypot(p.x-(tx*64+32),p.y-(ty*64+32))>224||tile(l,tx,ty)||![[1,0],[-1,0],[0,1],[0,-1]].some(([dx,dy])=>tile(l,tx+dx,ty+dy)))D.fail(409,'Ponte exige água livre adjacente ao alcance.');
 if((p.inventory.bridge||0)<1)D.fail(409,'Fabrique uma ponte primeiro.');p.inventory.bridge--;l.bridges[k]=true;l.revision++;
}
function publicLand(w){if(!current(w))return null;const l=w.land;return {revision:l.revision,width:l.width,height:l.height,sectors:l.sectors.map(s=>({id:s.id,col:s.col,row:s.row,left:s.left,right:s.right,top:s.top,bottom:s.bottom,biome:s.biome,owned:s.owned,area:s.area,price:s.price,canBuy:!s.owned&&adjacent(l,s),tiles:s.tiles})),bridges:Object.keys(l.bridges)};}
function blocked(w,x,y){const f=w.factory;const a=[...Object.values(w.machines),...Object.values(f.resources),f.sell];return a.some(m=>Math.abs(x-m.x)<32&&Math.abs(y-m.y)<32);}
module.exports={current,create,onLand,center,buy,bridge,publicLand,blocked};
