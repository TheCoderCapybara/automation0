// Reproduce only the animation atlas; terrain uses the original game sprites.
function buildAtlas(kit) {
 const {P,canvas}=kit;
 const fx=canvas(128,288);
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
 return {fx};
}
module.exports=buildAtlas(require('./visual_art_v3'));
