'use strict';
// Microbenchmark isolado: nenhuma rede, credencial ou dado real.
const {DatabaseSync}=require('node:sqlite');
const {performance}=require('node:perf_hooks');
const fs=require('node:fs');
const os=require('node:os');
const path=require('node:path');
const crypto=require('node:crypto');
const dir=fs.mkdtempSync(path.join(os.tmpdir(),'automation0-audit-'));
try {
  for(const n of [100,1000,10000]){
    const state={accounts:{},sessions:{},friends:{},blocks:{},saves:{},lobbies:{}};
    for(let i=0;i<n;i++){
      const id='synthetic-'+String(i).padStart(6,'0');
      state.accounts[id]={email:id+'@example.invalid',friendCode:String(1000000000+i),alias:'Colono-'+i};
      state.sessions[crypto.createHash('sha256').update(id).digest('hex')]={id,expires:2000000000000};
      if(i%2===1){const previous='synthetic-'+String(i-1).padStart(6,'0');state.friends[previous+':'+id]={from:previous,to:id,accepted:true};}
    }
    const db=new DatabaseSync(path.join(dir,n+'.sqlite'));
    db.exec('PRAGMA journal_mode=WAL; CREATE TABLE state(id INTEGER PRIMARY KEY CHECK(id=1),body TEXT NOT NULL);');
    const serialized=JSON.stringify(state);
    db.prepare('INSERT INTO state VALUES(1,?)').run(serialized);
    // Reproduz o padrão de transação global do backend legado, inclusive para consulta.
    function operation(){
      db.exec('BEGIN IMMEDIATE');
      try{
        const s=JSON.parse(db.prepare('SELECT body FROM state WHERE id=1').get().body);
        const result=s.accounts['synthetic-000000'].alias;
        db.prepare('UPDATE state SET body=? WHERE id=1').run(JSON.stringify(s));
        db.exec('COMMIT');
        return result;
      }catch(e){db.exec('ROLLBACK');throw e;}
    }
    for(let i=0;i<10;i++)operation();
    const samples=[];const count=n===10000?60:200;
    for(let i=0;i<count;i++){const start=performance.now();operation();samples.push(performance.now()-start);}
    const total=samples.reduce((a,b)=>a+b,0);samples.sort((a,b)=>a-b);const q=p=>Number(samples[Math.ceil(p*samples.length)-1].toFixed(3));
    console.log(JSON.stringify({accounts:n,bytes:Buffer.byteLength(serialized),samples:count,transactionsPerSecond:Math.round(count*1000/total),p50:q(.5),p95:q(.95),p99:q(.99)}));
    db.close();
  }
}finally{fs.rmSync(dir,{recursive:true,force:true});}
