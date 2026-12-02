'use strict';
// Node 22+. One instance; TLS terminated by an authenticated reverse proxy.
// Public access is NOT supported until authoritative gameplay and safety review are complete.
const http=require('node:http');
const https=require('node:https');
const fs=require('node:fs');
const crypto=require('node:crypto');
const {DatabaseSync}=require('node:sqlite');
const D=require('./domain.cjs');
const S=require('./sync.cjs');
const F=require('./friend_codes.cjs');
const Directory=require('./discovery.cjs');
const remote=process.env.ONLINE_PRIVATE_TLS==='1';
const proxy=process.env.ONLINE_RAILWAY_PROXY==='1';
const publicEnabled=proxy&&process.env.ONLINE_PUBLIC_LOBBIES==='1';
if(proxy&&remote)throw Error('Escolha apenas um modo de transporte.');
const allowedEmails=new Set((process.env.AUTH_ALLOWED_EMAILS||'').split(',').map(v=>v.trim().toLowerCase()).filter(Boolean));
const permitted=email=>!allowedEmails.size||allowedEmails.has(String(email).trim().toLowerCase());
if(remote&&(!allowedEmails.size||!process.env.ONLINE_TLS_CERT||!process.env.ONLINE_TLS_KEY||!process.env.ONLINE_BIND_HOST))throw Error('TLS privado exige lista de e-mails, certificado, chave e endereço de bind explícito.');
if(proxy&&((!allowedEmails.size&&!publicEnabled)||!process.env.RAILWAY_SERVICE_ID))throw Error('Proxy Railway exige serviço Railway e lista de convidados.');
const cfg={host:proxy?'0.0.0.0':remote?process.env.ONLINE_BIND_HOST:'127.0.0.1',port:Number(process.env.PORT||8787),supabase:process.env.AUTH_URL||'',key:process.env.AUTH_PUBLIC_KEY||'',db:process.env.DB_PATH||'automation-online.sqlite'};
if(!/^https:\/\/[a-z0-9.-]+$/i.test(cfg.supabase)||!cfg.key)throw Error('Configure AUTH_URL (HTTPS) e AUTH_PUBLIC_KEY. Nenhuma autenticação simulada.');
const db=new DatabaseSync(cfg.db);db.exec('PRAGMA journal_mode=WAL; CREATE TABLE IF NOT EXISTS state (id INTEGER PRIMARY KEY CHECK(id=1), body TEXT NOT NULL);');
const initial={accounts:{},sessions:{},friends:{},blocks:{},saves:{},lobbies:{}};
db.prepare('INSERT OR IGNORE INTO state(id,body) VALUES(1,?)').run(JSON.stringify(initial));
function mutate(fn){db.exec('BEGIN IMMEDIATE');try{const s=JSON.parse(db.prepare('SELECT body FROM state WHERE id=1').get().body);const result=fn(s);db.prepare('UPDATE state SET body=? WHERE id=1').run(JSON.stringify(s));db.exec('COMMIT');return result;}catch(e){db.exec('ROLLBACK');throw e;}}
// Migrate identifiers transactionally; relationships remain keyed by account ID.
mutate(s=>F.migrate(s.accounts));
// Absolute expiration; logout revokes the token immediately. No OTP is stored by the game.
const SESSION_TTL_MS=30*24*3600000;
const token=()=>crypto.randomBytes(32).toString('hex'),digest=s=>crypto.createHash('sha256').update(s).digest('hex');
const emailOK=e=>typeof e==='string'&&e.length<=254&&/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(e);
function pwHash(p){if(typeof p!=='string'||p.length>64)D.fail(400,'Senha inválida.');if(!p)return null;const salt=crypto.randomBytes(16).toString('hex');return salt+':'+crypto.scryptSync(p,salt,32).toString('hex');}
function pwCheck(p,h){if(!h)return true;if(typeof p!=='string'||p.length>64)return false;const [salt,hash]=h.split(':');return crypto.timingSafeEqual(Buffer.from(hash,'hex'),crypto.scryptSync(p,salt,32));}
async function auth(path,body,bearer){const r=await fetch(cfg.supabase+'/auth/v1/'+path,{method:body?'POST':'GET',headers:{apikey:cfg.key,'Content-Type':'application/json',...(bearer?{Authorization:'Bearer '+bearer}:{})},body:body?JSON.stringify(body):undefined,signal:AbortSignal.timeout(10000)});if(!r.ok)D.fail(r.status===429?429:401,'Não foi possível autenticar. Confira o código e tente novamente.');return r.json();}
const rate=new Map();function limit(key,max=40,ms=60000){const now=Date.now(),v=rate.get(key)||{n:0,until:0};if(v.until<=now){v.n=0;v.until=now+ms;}v.n++;rate.set(key,v);if(v.n>max)D.fail(429,'Muitas solicitações. Tente novamente mais tarde.');}
setInterval(()=>{const now=Date.now();for(const [k,v] of rate)if(v.until<now)rate.delete(k);},60000).unref();
function identity(s,req,now){const raw=(req.headers.authorization||'').replace(/^Bearer /,'');if(!/^[a-f0-9]{64}$/.test(raw))D.fail(401,'Entre na conta.');const session=s.sessions[digest(raw)];if(!session||session.expires<now||!Object.hasOwn(s.accounts,session.id)||!permitted(s.accounts[session.id].email))D.fail(401,'Sessão expirada.');return session.id;}
function accountView(s,id){const a=s.accounts[id];return {id,email:a.email,friendCode:a.friendCode,alias:a.alias};}
function lobby(s,id){if(typeof id!=='string'||!Object.hasOwn(s.lobbies,id))D.fail(404,'Sala não encontrada.');return s.lobbies[id];}
function access(s,id,l){if(!D.member(l,id))D.fail(403,'Não pertence à sala.');}
function body(req,maxBytes=4*1024*1024){return new Promise((resolve,reject)=>{let size=0,parts=[];req.on('data',c=>{size+=c.length;if(size>maxBytes){reject(Object.assign(Error('Dados grandes demais.'),{code:413}));req.destroy();}else parts.push(c);});req.on('end',()=>{try{const b=parts.length?JSON.parse(Buffer.concat(parts).toString('utf8')):{};if(!b||typeof b!=='object'||Array.isArray(b))D.fail(400,'JSON inválido.');resolve(b);}catch{reject(Object.assign(Error('JSON inválido.'),{code:400}));}});req.on('error',reject);});}
const handler=async(req,res)=>{
 const send=(status,data)=>{res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});res.end(JSON.stringify(data));};
 try{
  if(proxy && req.url!=='/health' && req.headers['x-forwarded-proto']!=='https')D.fail(403,'HTTPS obrigatório.');
  const route=req.url;const now=Date.now();limit((req.socket.remoteAddress||'unknown')+':'+(route==='/sync/exchange'?'sync':'api'),route==='/sync/exchange'?2400:(proxy?1200:120));
  if(req.method==='GET'&&route==='/health')return send(200,{ok:true,protocol:1,gameplayReady:false,syncLabReady:true,cooperativeBetaReady:true,industrialBetaReady:true,publicLobbies:publicEnabled,privateTls:remote||proxy});
  if(req.method!=='POST')D.fail(405,'Método inválido.');
  const b=await body(req,route==='/cloud/put'?4*1024*1024:16*1024);
  if(route==='/auth/send'){limit('auth-ip:'+(req.socket.remoteAddress||'unknown'),proxy?120:20);if(!emailOK(b.email))D.fail(400,'E-mail inválido.');if(!permitted(b.email))D.fail(403,'Conta não autorizada neste servidor.');limit('otp:'+digest(b.email.toLowerCase()),3);await auth('otp',{email:b.email,create_user:true});return send(200,{ok:true});}
  if(route==='/auth/verify'){
   if(!emailOK(b.email)||typeof b.code!=='string'||!/^\d{6,12}$/.test(b.code))D.fail(400,'Código inválido.');
   if(!permitted(b.email))D.fail(403,'Conta não autorizada neste servidor.');limit('verify:'+digest(b.email.toLowerCase()),8);
   const a=await auth('verify',{email:b.email,token:b.code,type:'email'});const u=a.user;
   if(!u||!u.id||!u.email||!u.email_confirmed_at||u.email.toLowerCase()!==b.email.toLowerCase()||!permitted(u.email))D.fail(401,'E-mail não confirmado.');
   const raw=token();const answer=mutate(s=>{const id=u.id;for(const [k,v] of Object.entries(s.sessions))if(v.expires<now)delete s.sessions[k];
    if(!s.accounts[id])s.accounts[id]={email:u.email,friendCode:F.allocate(s.accounts),alias:'Colono-'+crypto.randomBytes(5).toString('hex')};
    s.accounts[id].email=u.email;s.sessions[digest(raw)]={id,expires:now+SESSION_TTL_MS};return {session:raw,account:accountView(s,id)};});return send(200,answer);
  }
  const result=mutate(s=>{
   const id=identity(s,req,now);limit('account:'+id+':'+(route==='/sync/exchange'?'sync':'api'),route==='/sync/exchange'?600:90);
   // Delete stale lobbies; no password or email ever returned in a listing.
   for(const [k,l] of Object.entries(s.lobbies))if(l.phase==='lobby'&&!D.activeMembers(l,now).some(m=>m.id===l.host))delete s.lobbies[k];
   switch(route){
    case '/account':return accountView(s,id);
    case '/stats':return {stats:require('./stats.cjs').account(s,id)};
    case '/auth/logout':delete s.sessions[digest(req.headers.authorization.slice(7))];return {ok:true};
    case '/friends':return {friends:Object.values(s.friends).filter(f=>f.from===id||f.to===id).map(f=>{const other=f.from===id?f.to:f.from;return {id:other,alias:s.accounts[other].alias,accepted:f.accepted,incoming:f.to===id};})};
    case '/friends/request':{if(!F.valid(b.code))D.fail(400,'O código de amizade deve ter exatamente 10 dígitos.');const other=Object.keys(s.accounts).find(k=>s.accounts[k].friendCode===b.code);D.friendRequest(s,id,other);return {ok:true};}
    case '/friends/accept':D.friendAccept(s,id,b.id);return {ok:true};
    case '/friends/remove':delete s.friends[D.pair(id,b.id)];return {ok:true};
    case '/friends/block':if(!s.accounts[b.id]||b.id===id)D.fail(400,'Conta inválida.');s.blocks[D.pair(id,b.id)]=true;delete s.friends[D.pair(id,b.id)];return {ok:true};
    case '/cloud/list':return {slots:Object.entries(s.saves[id]||{}).map(([slot,v])=>({slot,revision:v.revision}))};
    case '/cloud/get':{if(!['1','2','3','4','profile'].includes(b.slot))D.fail(400,'Slot inválido.');return s.saves[id]?.[b.slot]||{revision:0,data:null};}
    case '/cloud/put':{if(!['1','2','3','4','profile'].includes(b.slot)||!Number.isInteger(b.revision)||!b.data||typeof b.data!=='object'||Array.isArray(b.data))D.fail(400,'Backup inválido.');if(b.slot!=='profile'&&b.data.version!==1)D.fail(400,'Versão de save incompatível.');s.saves[id]??={};const v=D.nextRevision(s.saves[id][b.slot],b.revision,b.data);s.saves[id][b.slot]=v;return {revision:v.revision};}
    case '/lobby/mine':return {rooms:Object.values(s.lobbies).filter(l=>l.phase==='sync_test'&&D.member(l,id)).map(l=>D.view(l,now))};
    case '/lobbies':return {rooms:Directory.rooms(s,id,now,publicEnabled),publicEnabled};
    case '/lobby/create':{if(Object.values(s.lobbies).filter(l=>l.host===id&&l.phase==='sync_test'&&!l.sync?.factory?.ended).length>=8)D.fail(409,'Limite de mundos ativos da conta.');if(Object.values(s.lobbies).some(l=>l.phase==='lobby'&&D.activeMembers(l,now).some(m=>m.id===id)))D.fail(409,'Saia da sala anterior.');limit('create:'+id,6);const key=crypto.randomBytes(8).toString('hex');const l=D.createLobby({id:key,host:id,maxPlayers:b.maxPlayers,listed:publicEnabled&&b.listed===true,passwordHash:pwHash(b.password??''),seed:b.seed,scenario:b.scenario,economy:b.economy},now);s.lobbies[key]=l;return {...D.view(l,now,true),host:l.host};}
    case '/lobby/join':{const l=lobby(s,b.id);if(Directory.blocked(s,id,l))D.fail(403,'Sala indisponível.');if(l.phase==='sync_test'&&D.member(l,id))return {...D.view(l,now,true),host:l.host};limit('join:'+id,12);if(Object.values(s.lobbies).some(x=>x.phase==='lobby'&&x.id!==l.id&&D.activeMembers(x,now).some(m=>m.id===id)))D.fail(409,'Saia da sala anterior.');const passwordOK=pwCheck(b.password??'',l.passwordHash);if(l.phase==='sync_test'){if(!publicEnabled)D.fail(409,'Partida indisponível.');S.joinRunning(l,id,now,passwordOK);}else D.join(l,id,now,passwordOK);return {...D.view(l,now,true),host:l.host};}
    case '/lobby/status':{const l=lobby(s,b.id);access(s,id,l);D.heartbeat(l,id,now);return {...D.view(l,now,true),host:l.host};}
    case '/lobby/leave':{const l=lobby(s,b.id);access(s,id,l);if(l.phase==='sync_test')D.fail(409,'Use a saída do ambiente de sincronização.');if(!D.leave(l,id))delete s.lobbies[l.id];return {ok:true};}
    // Private authoritative test environment, never a full factory or a certified run.
    case '/sync/start':{const l=lobby(s,b.id);access(s,id,l);if(!publicEnabled)l.listed=false;S.start(l,id,now);return {...D.view(l,now,true),host:l.host};}
    case '/sync/resume':{const l=lobby(s,b.id);access(s,id,l);if(Directory.blocked(s,id,l))D.fail(403,'Sala indisponível.');return S.resume(l,id,token(),now,b.previous);}
    case '/sync/exchange':{const l=lobby(s,b.id);access(s,id,l);if(Directory.blocked(s,id,l))D.fail(403,'Sala indisponível.');return S.exchange(l,id,b,now);}
    case '/sync/disconnect':{const l=lobby(s,b.id);access(s,id,l);return S.disconnect(l,id,b.connection,now);}
    default:D.fail(404,'Operação não disponível.');
   }
  });send(200,result);
 }catch(e){if(!res.headersSent)send(Number.isInteger(e.code)&&e.code>=400&&e.code<600?e.code:500,{error:Number.isInteger(e.code)?e.message:'Erro interno.'});}
};
const server=remote?https.createServer({cert:fs.readFileSync(process.env.ONLINE_TLS_CERT),key:fs.readFileSync(process.env.ONLINE_TLS_KEY),minVersion:'TLSv1.2'},handler):http.createServer(handler);
server.requestTimeout=15000;server.headersTimeout=10000;
server.listen(cfg.port,cfg.host,()=>console.log(remote?'Automation0 private TLS beta listening; invited accounts only':'Automation0 loopback beta listening; industrial cooperative enabled'));
