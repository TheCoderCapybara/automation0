// Original pixel-art fauna and animation frames.
function faunaKit(){
 const C=["#000000","#252a2b","#3d3b32","#654a36","#8c6143","#b88755","#e1b278","#f4d4a0","#485848","#62855b","#81aa66","#afc981","#314b54","#506d76","#849ca0","#c1d0ca","#e7ebe0","#514144","#835755","#b97b71","#eaa59a","#8e4734","#c56a40","#efad56","#f6d878","#6e8d99","#32474e","#36635b","#5a9b8b","#a0d2ba","#6c6b65","#a59e90","#dbd0b6","#f5edd6","#3f2b2c","#b35244","#e3a93a","#fbe38b","#8a6048","#dca57b"];
 function canvas(w,h=w){let b=new Uint8Array(w*h);function p(x,y,c){x=Math.round(x);y=Math.round(y);if(x>=0&&x<w&&y>=0&&y<h)b[y*w+x]=c}function r(x,y,W,H,c){for(let i=Math.round(x);i<x+W;i++)for(let j=Math.round(y);j<y+H;j++)p(i,j,c)}function l(x,y,X,Y,c,s=1){let n=Math.max(Math.abs(X-x),Math.abs(Y-y),1);for(let i=0;i<=n;i++)r(Math.round(x+(X-x)*i/n)-Math.floor(s/2),Math.round(y+(Y-y)*i/n)-Math.floor(s/2),s,s,c)}function e(x,y,rx,ry,c){for(let i=-rx;i<=rx;i++)for(let j=-ry;j<=ry;j++)if((i/Math.max(1,rx))**2+(j/Math.max(1,ry))**2<=1)p(x+i,y+j,c)}return {w,h,b,p,r,l,e}}
 function animal(n,f){let a=canvas(24),{p,r,l,e}=a;let stride=f===1?1:f===2?-1:0,blink=f===2;
 if(n==="cow"){
  l(4,12,2,8+(f%2),1,2);p(2,7+(f%2),3);
  for(let [x,y,s] of [[5,15,stride],[10,15,-stride],[15,15,-stride]]){l(x,y,x+s,20,1,3);l(x,y,x+s,18,31,2);r(x+s-1,19,3,2,1)}
  e(10,12,8,6,1);e(10,11,7,5,32);e(9,10,6,4,33);e(6,11,3,3,2);e(12,14,3,2,30);e(14,9,2,2,2);r(9,8,2,1,16);
  e(18,9,5,6,1);e(18,9,4,5,33);e(16,6,2,2,30);e(21,6,2,2,32);l(15,4,14,2,32,2);l(20,4,21,2,32,2);e(18,13,4,3,1);e(18,13,3,2,20);p(17,13,17);p(20,13,17);if(!blink){p(17,8,1);p(20,8,1)}else l(16,8,18,8,30);p(17,6,16);
 }else if(n==="pig"){
  l(4,12,1,10,1,2);l(1,10,2,7,18);p(3,8,20);
  for(let [x,s] of [[6,stride],[12,-stride],[16,stride]]){l(x,15,x+s,20,1,3);l(x,15,x+s,18,19,2);r(x+s-1,19,3,2,17)}
  e(10,12,8,6,1);e(10,12,7,5,19);e(9,10,6,3,20);e(8,8,3,1,39);
  e(18,11,5,5,1);e(18,11,4,4,20);e(15,5,3,3,1);e(15,5,2,2,19);e(21,6,2,3,1);e(21,6,1,2,19);
  e(20,14,4,3,1);e(20,14,3,2,19);p(19,14,17);p(22,14,17);if(!blink)p(18,10,1);else l(17,10,19,10,18);
 }else if(n==="chicken"){
  l(7,16,6+stride,21,1,2);l(6,20,4+stride,21,23);l(6,20,8+stride,21,23);l(12,16,13-stride,20,1,2);l(13-stride,20,15-stride,20,23,2);
  l(5,12,2,7,1,4);l(5,12,2,8,32,2);l(5,12,1,11,16,2);e(10,12,7,6,1);e(10,12,6,5,32);e(10,11,5,4,33);e(8,13,4,3,31);e(8,12,3,2,16);
  e(16,7+(blink?2:0),5,5,1);e(16,7+(blink?2:0),4,4,33);r(14,2,2,3,35);r(17,1,2,4,35);p(20,3,35);l(20,8+(blink?2:0),23,10+(blink?2:0),1,3);l(20,9+(blink?2:0),22,10+(blink?2:0),23,2);p(17,6+(blink?2:0),1);p(16,5,16);r(16,11,2,2,35);
 }else if(n==="monkey"){
  l(8,15,3,16+stride,1,3);l(3,16+stride,2,11,1,3);l(2,11,4,8+stride,1,3);l(8,15,3,16+stride,38,1);l(3,16+stride,2,11,38,1);l(2,11,4,8+stride,38,1);
  l(10,15,8+stride,21,1,4);l(14,15,16-stride,21,1,4);l(10,15,8+stride,20,38,2);l(14,15,16-stride,20,38,2);
  e(12,13,5,7,1);e(12,13,4,6,38);e(12,14,3,4,39);l(9,10,5,15+stride,1,4);l(9,10,5,15+stride,38,2);l(16,10,20,15-stride,1,4);l(16,10,20,15-stride,38,2);e(5,15+stride,2,2,39);e(20,15-stride,2,2,39);
  e(6,6,3,3,1);e(19,6,3,3,1);e(6,6,2,2,39);e(19,6,2,2,39);e(12,7,7,6,1);e(12,6,6,5,38);e(12,8,5,4,39);e(10,6,2,2,39);e(15,6,2,2,39);if(blink){l(9,6,11,6,17);l(14,6,16,6,17)}else{p(10,6,1);p(15,6,1);p(10,5,16)}r(11,9,3,1,3);p(12,11,34);p(10,3,5);
 }return a}
 function png(a){let u=n=>[(n>>>24)&255,(n>>>16)&255,(n>>>8)&255,n&255];function c(n,d){let q=[...n].map(x=>x.charCodeAt(0)).concat(Array.from(d)),v=0xffffffff;for(let b of q){v^=b;for(let j=0;j<8;j++)v=(v>>>1)^((v&1)?0xedb88320:0)}return [...u(d.length),...q,...u((v^0xffffffff)>>>0)]}let raw=[];for(let y=0;y<a.h;y++)raw.push(0,...a.b.slice(y*a.w,(y+1)*a.w));let z=[0x78,1],k=raw.length;z.push(1,k&255,k>>8,(~k)&255,((~k)>>8)&255,...raw);let x=1,y=0;for(let v of raw){x=(x+v)%65521;y=(y+x)%65521}z.push(...u((y<<16)|x));let pal=C.flatMap(v=>{let n=parseInt(v.slice(1),16);return [n>>16,(n>>8)&255,n&255]});let bytes=[137,80,78,71,13,10,26,10,...c("IHDR",[...u(a.w),...u(a.h),8,3,0,0,0]),...c("PLTE",pal),...c("tRNS",[0]),...c("IDAT",z),...c("IEND",[])];const A="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";let out="";for(let i=0;i<bytes.length;i+=3){let v=(bytes[i]<<16)|((bytes[i+1]||0)<<8)|(bytes[i+2]||0);out+=A[v>>18]+A[(v>>12)&63]+(i+1<bytes.length?A[(v>>6)&63]:"=")+(i+2<bytes.length?A[v&63]:"=")}return out}
 return{animal,png,canvas};
}
if (typeof module!=='undefined') module.exports=faunaKit();
