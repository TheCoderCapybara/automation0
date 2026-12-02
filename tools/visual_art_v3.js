// Original pixel art; native sizes, reproducible indexed PNGs.
function visualKit(){
 const colors=["#000000","#252a2b","#3d3b32","#654a36","#8c6143","#b88755","#e1b278","#f4d4a0","#485848","#62855b","#81aa66","#afc981","#314b54","#506d76","#849ca0","#c1d0ca","#e7ebe0","#514144","#835755","#b97b71","#eaa59a","#8e4734","#c56a40","#efad56","#f6d878","#6e8d99","#32474e","#36635b","#5a9b8b","#a0d2ba","#6c6b65","#a59e90","#dbd0b6","#f5edd6","#3f2b2c","#b35244","#e3a93a","#fbe38b","#8a6048","#dca57b"];
 const P=Object.fromEntries(["T","I","D","B","W","L","H","SUN","M","G","LEAF","PALE","BLUE","STEEL","METAL","SILVER","WHITE","PLUM","ROSE","PINK","LIGHTPINK","RUST","COPPER","AMBER","GOLD","SKY","DEEP","TEAL","MINT","FOAM","GRAY","STONE","CREAM","MILK","DARK","RED","YELLOW","LEMON","FUR","FACE"].map((x,i)=>[x,i]));
 function canvas(w,h=w){let b=new Uint8Array(w*h);const px=(x,y,c)=>{x=Math.round(x);y=Math.round(y);if(x>=0&&x<w&&y>=0&&y<h)b[y*w+x]=c};
 const rect=(x,y,W,H,c)=>{for(let i=Math.round(x);i<x+W;i++)for(let j=Math.round(y);j<y+H;j++)px(i,j,c)};
 const line=(x,y,X,Y,c,s=1)=>{let n=Math.max(Math.abs(X-x),Math.abs(Y-y),1);for(let i=0;i<=n;i++)rect(Math.round(x+(X-x)*i/n)-Math.floor(s/2),Math.round(y+(Y-y)*i/n)-Math.floor(s/2),s,s,c)};
 const poly=(pts,c,stroke)=>{for(let y=Math.floor(Math.min(...pts.map(v=>v[1])));y<=Math.ceil(Math.max(...pts.map(v=>v[1])));y++){let z=[];for(let i=0;i<pts.length;i++){let a=pts[i],d=pts[(i+1)%pts.length];if((a[1]<=y&&d[1]>y)||(d[1]<=y&&a[1]>y))z.push(a[0]+(y-a[1])*(d[0]-a[0])/(d[1]-a[1]))}z.sort((a,b)=>a-b);for(let i=0;i+1<z.length;i+=2)rect(Math.ceil(z[i]),y,Math.floor(z[i+1])-Math.ceil(z[i])+1,1,c)}if(stroke!=null)for(let i=0;i<pts.length;i++)line(...pts[i],...pts[(i+1)%pts.length],stroke)};
 const ellipse=(x,y,rx,ry,c)=>{for(let i=-rx;i<=rx;i++)for(let j=-ry;j<=ry;j++)if((i/Math.max(1,rx))**2+(j/Math.max(1,ry))**2<=1)px(x+i,y+j,c)};
 return {w,h,b,px,rect,line,poly,ellipse}}
 function base(a,soil=false){let {poly:q,line:l,px}=a;q([[3,39],[42,32],[60,44],[58,49],[23,60],[3,45]],P.I);q([[4,39],[42,32],[59,44],[23,55]],soil?P.W:P.M,P.I);q([[4,40],[23,55],[23,59],[4,44]],P.D,P.I);q([[23,55],[59,44],[58,48],[23,59]],P.B,P.I);l(6,39,42,33,soil?P.H:P.METAL);l(24,54,57,44,soil?P.L:P.G);for(let i=0;i<5;i++)px(25+i*6,53-Math.floor(i*1.7),P.H)}
 function block(a,x,y,w,d,h,top=P.METAL,front=P.STEEL,side=P.DEEP){let {poly:q,line:l}=a;const A=[x,y],B=[x+w,y-3],D=[x+d,y+d],E=[x+w+d,y+d-3];q([D,E,[E[0],E[1]+h],[D[0],D[1]+h]],front,P.I);q([B,E,[E[0],E[1]+h],[B[0],B[1]+h]],side,P.I);q([A,B,E,D],top,P.I);l(...A,...B,P.SILVER);l(D[0]+1,D[1],E[0]-1,E[1],P.GRAY)}
 function panel(a,x,y,w,h,c=P.DEEP){let{rect:r,px}=a;r(x,y,w,h,P.I);r(x+1,y+1,w-2,h-2,c);r(x+2,y+1,w-4,1,P.METAL);for(let X of [x+2,x+w-3])for(let Y of [y+2,y+h-3])px(X,Y,P.SILVER)}
 function rail(a,x,y,X,Y,col=P.H){let{line:l}=a;l(x,y,X,Y,P.I,4);l(x,y,X,Y,col,2);l(x,y-1,X,Y-1,P.SUN)}
 function pipe(a,x,y,X,Y){let{line:l}=a;l(x,y,X,Y,P.I,5);l(x,y,X,Y,P.COPPER,3);l(x-1,y-1,X-1,Y-1,P.AMBER)}
 function leaf(a,x,y,stage=1){let{line:l,ellipse:e,px}=a;l(x,y,x,y-7*stage,P.M,2);e(x-2,y-4*stage,3,2,P.LEAF);e(x+3,y-6*stage,3,2,P.G);px(x-3,y-5*stage,P.PALE)}
 function building(n){const a=canvas(64),{rect:r,line:l,poly:q,ellipse:e,px}=a;base(a,true);
 if(n==="cabana_extracao"){
  // Varanda sombreada, telhado de palha, depósito lateral e bebedouro.
  q([[9,25],[33,19],[49,29],[49,45],[28,52],[9,39]],P.I);
  q([[10,25],[28,36],[28,50],[10,38]],P.W,P.I);q([[28,36],[48,30],[48,44],[28,50]],P.L,P.I);
  for(let k=0;k<4;k++){l(11,28+k*3,27,38+k*3,P.B);l(29,38+k*3,47,32+k*3,P.W)}
  q([[7,24],[24,10],[43,9],[57,25],[34,39],[3,30]],P.I);
  q([[7,24],[24,11],[42,10],[34,33],[4,29]],P.H,P.I);q([[42,10],[56,25],[34,37],[34,33]],P.W,P.I);
  for(let k=0;k<7;k++){l(8+k*4,25-k*1.6,4+k*4,30-k*.3,k%2?P.L:P.SUN);l(40+k*2,15+k*1.6,34+k*3,32-k*.7,k%2?P.B:P.L)}
  l(24,11,42,10,P.SUN,2);l(4,30,34,39,P.B,2);l(34,39,56,25,P.B,2);
  q([[31,40],[39,37],[39,47],[31,50]],P.D,P.I);q([[32,41],[37,39],[37,46],[32,48]],P.DARK);
  q([[40,37],[46,35],[46,40],[40,42]],P.BLUE,P.I);l(42,37,44,36,P.SKY);
  for(let X of [9,26,49])rail(a,X,32,X,46,P.B);
  block(a,44,42,9,5,6,P.H,P.W,P.B);l(47,45,56,43,P.B);e(16,46,5,3,P.I);e(16,45,4,2,P.TEAL);px(14,44,P.FOAM);
  r(21,40,4,5,P.D);r(22,41,2,3,P.AMBER);
 }else if(n==="plantacao"){
  q([[7,31],[41,24],[56,37],[23,50]],P.I);
  q([[9,31],[41,26],[54,37],[23,47]],P.B,P.W);
  for(let i=0;i<4;i++){let x=12+i*7,y=32-i*1.5;l(x,y,x+13,y+11,P.D,3);l(x+1,y-1,x+13,y+9,P.W)}
  for(let i=0;i<4;i++){let x=12+i*8,y=34-i*1.5;for(let j=0;j<3;j++)leaf(a,x+j*5,y+j*4,1)}
  for(let p of [[7,31],[41,24],[56,37],[23,50]]){rail(a,p[0],p[1]-3,p[0],p[1]+3,P.H)}
  rail(a,7,31,23,50,P.L);rail(a,23,50,56,37,P.H);
  block(a,43,15,8,5,8,P.STEEL,P.BLUE,P.DEEP);pipe(a,48,25,48,31);e(48,31,3,2,P.TEAL);px(47,30,P.FOAM);
 }else if(n==="curral"){
  q([[6,30],[40,22],[58,37],[23,52]],P.G,P.I);
  q([[9,31],[40,25],[54,37],[23,49]],P.LEAF);
  for(let i=0;i<8;i++){let x=10+i*5,y=30-Math.floor(i*1.1);r(x,y,2,1,P.PALE);r(x+8,y+12,2,1,P.M)}
  for(const [x,y,X,Y] of [[6,30,40,22],[40,22,58,37],[6,30,23,52],[23,52,35,48],[45,44,58,37]]){rail(a,x,y-7,X,Y-7,P.L);rail(a,x,y-2,X,Y-2,P.W);for(let k=0;k<=3;k++){let u=k/3;rail(a,x+(X-x)*u,y+(Y-y)*u-10,x+(X-x)*u,y+(Y-y)*u+1,P.B)}}
  block(a,29,15,12,7,10,P.L,P.W,P.B);q([[27,15],[36,7],[48,10],[51,20],[37,25]],P.RUST,P.I);l(36,7,48,10,P.COPPER,2);q([[37,25],[44,22],[44,31],[37,34]],P.DARK,P.I);
  block(a,8,33,8,4,3,P.H,P.W,P.B);r(13,35,5,1,P.GOLD);e(48,37,5,3,P.I);e(48,36,4,2,P.TEAL);px(46,35,P.FOAM);
 }else if(n==="cozinha"){
  block(a,8,25,31,12,16,P.METAL,P.BLUE,P.DEEP);
  block(a,11,15,15,7,12,P.CREAM,P.STEEL,P.GRAY);
  panel(a,20,32,15,14,P.DARK);r(23,36,9,7,P.RUST);r(24,37,7,3,P.AMBER);r(25,38,5,2,P.GOLD);
  block(a,37,14,9,7,16,P.STEEL,P.BLUE,P.DEEP);pipe(a,44,17,51,17);r(48,11,7,5,P.I);r(49,10,5,3,P.METAL);
  q([[28,20],[43,17],[50,22],[34,28]],P.I);q([[29,20],[43,18],[48,22],[34,26]],P.GRAY);
  e(34,21,5,3,P.I);e(34,20,4,2,P.STEEL);e(43,21,4,3,P.I);e(43,20,3,2,P.COPPER);
  for(let i=0;i<4;i++)r(40+i*3,39-i,2,4,P.H);
  panel(a,13,34,7,8,P.TEAL);r(15,37,3,2,P.FOAM);block(a,39,43,12,5,4,P.H,P.W,P.B);
 }else if(n==="tecelagem"){
  block(a,7,28,32,13,9,P.STEEL,P.BLUE,P.DEEP);for(let p of [[12,29],[24,40],[43,24],[55,35]])rail(a,p[0],p[1]-19,p[0],p[1]+7,P.H);
  rail(a,12,10,43,5,P.L);rail(a,24,21,55,16,P.H);rail(a,12,10,24,21,P.W);rail(a,43,5,55,16,P.W);
  for(let i=0;i<9;i++){let x=14+i*3;l(x,12-i*.5,x+13,38-i*.5,i%2?P.CREAM:P.SUN)}
  q([[18,24],[44,19],[51,28],[27,36]],P.TEAL,P.I);for(let j=0;j<5;j++)l(20+j*2,25+j*2,44+j,21+j*2,j%2?P.MINT:P.FOAM);
  rail(a,23,36,54,28,P.B);e(47,41,8,5,P.I);e(47,40,7,4,P.SILVER);e(47,40,4,2,P.TEAL);pipe(a,47,41,56,35);
  for(let i=0;i<3;i++){block(a,8+i*4,43-i,4,4,6,i%2?P.CREAM:P.MINT,P.W,P.B)}
 }
 return a;}
 function crop(n){let a=canvas(24),{rect:r,line:l,poly:q,ellipse:e,px}=a;
 if(n==="banana"){for(let i=0;i<3;i++){let x=3+i*3,y=8-i*2;q([[x,y],[x+3,y-2],[x+3,y+4],[x+7,y+8],[x+13,y+5],[x+14,y+8],[x+7,y+12],[x+2,y+9]],P.YELLOW,P.I);l(x+2,y+1,x+3,y+7,P.LEMON);l(x+3,y+8,x+7,y+10,P.AMBER);px(x+13,y+7,P.B)}r(7,3,4,3,P.G);px(7,3,P.LEAF)}
 else if(n==="carrot"){q([[7,8],[14,6],[18,10],[16,14],[5,22],[4,19]],P.COPPER,P.I);q([[7,9],[12,8],[14,11],[5,20]],P.AMBER);l(9,11,13,12,P.RUST);l(7,15,10,16,P.RUST);for(let p of [[13,7,11,2],[13,7,16,1],[15,7,21,3]])l(...p,P.G,3);l(16,2,15,6,P.PALE);px(7,11,P.GOLD)}
 else if(n==="wheat"){for(let i=0;i<3;i++){let x=7+i*5,y=4+(i%2)*3;l(x,21,x+1,y,P.B,2);l(x,21,x+1,y,P.H);for(let j=0;j<4;j++){let Y=y+j*3;let d=j%2?1:-1;q([[x+1,Y],[x+1+d*4,Y-2],[x+1+d*3,Y+2],[x+1,Y+3]],j%2?P.AMBER:P.GOLD,P.B);px(x+1+d*2,Y,P.LEMON)}}l(4,16,19,15,P.COPPER,2);l(4,17,19,16,P.B)}
 else{l(12,21,12,5,P.G,2);l(12,17,5,11,P.G,2);l(12,15,19,9,P.G,2);for(let [x,y] of [[6,9],[12,5],[19,8]]){e(x,y,5,5,P.I);e(x-1,y-1,4,4,P.CREAM);e(x+1,y-1,3,4,P.MILK);e(x,y+2,3,2,P.STONE);px(x-2,y-2,P.WHITE);q([[x-3,y+4],[x,y+6],[x+3,y+4],[x,y+2]],P.G,P.M)}q([[12,17],[6,16],[3,12],[10,13]],P.LEAF,P.M);q([[13,18],[19,16],[21,12],[15,13]],P.G,P.M)}
 return a;}
 function encode(a){const u=n=>[(n>>>24)&255,(n>>>16)&255,(n>>>8)&255,n&255];const chunk=(name,data)=>{let q=[...name].map(c=>c.charCodeAt(0)).concat(Array.from(data)),c=0xffffffff;for(let b of q){c^=b;for(let j=0;j<8;j++)c=(c>>>1)^((c&1)?0xedb88320:0)}return [...u(data.length),...q,...u((c^0xffffffff)>>>0)]};const raw=[];for(let y=0;y<a.h;y++)raw.push(0,...a.b.slice(y*a.w,(y+1)*a.w));let z=[0x78,1];for(let off=0;off<raw.length;off+=60000){let len=Math.min(60000,raw.length-off);z.push(off+len===raw.length?1:0,len&255,len>>8,(~len)&255,((~len)>>8)&255,...raw.slice(off,off+len))}let x=1,y=0;for(let v of raw){x=(x+v)%65521;y=(y+x)%65521}z.push(...u((y<<16)|x));let palette=colors.flatMap(s=>{let v=parseInt(s.slice(1),16);return [v>>16,(v>>8)&255,v&255]});let bytes=[137,80,78,71,13,10,26,10,...chunk("IHDR",[...u(a.w),...u(a.h),8,3,0,0,0]),...chunk("PLTE",palette),...chunk("tRNS",[0]),...chunk("IDAT",z),...chunk("IEND",[])];const abc="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";let b64="";for(let i=0;i<bytes.length;i+=3){let v=(bytes[i]<<16)|((bytes[i+1]||0)<<8)|(bytes[i+2]||0);b64+=abc[v>>18]+abc[(v>>12)&63]+(i+1<bytes.length?abc[(v>>6)&63]:"=")+(i+2<bytes.length?abc[v&63]:"=")}return b64}
 return {P,canvas,building,crop,encode};
}
if (typeof module !== 'undefined') module.exports=visualKit();
