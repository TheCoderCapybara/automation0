'use strict';
const {createHmac,randomBytes,timingSafeEqual}=require('node:crypto');
const deny=()=>{throw Error('unavailable');};
// Relógio local não pode retroceder após expirar eventos ou nonces.
function nondecreasingClock(clock) {
    if(typeof clock!=='function') deny();
    let last=0;
    return ()=>{
        const now=clock();
        if(!Number.isSafeInteger(now)||now<0||now>Number.MAX_SAFE_INTEGER-86400000) deny();
        last=Math.max(last,now);
        return last;
    };
}

// Janela deslizante exata: fila com cursor (sem shift), limite global de eventos e limpeza incremental.
class LocalWindow {
    constructor({maxKeys=10000,maxEvents=100000,clock=Date.now}={}) {
        if(!Number.isSafeInteger(maxKeys)||maxKeys<1||!Number.isSafeInteger(maxEvents)||maxEvents<1) deny();
        this.clock=nondecreasingClock(clock); this.maxKeys=maxKeys; this.maxEvents=maxEvents;
        this.entries=new Map(); this.events=0; this.cursor=null;
    }
    purge(key,entry,now) {
        while(entry.head<entry.times.length&&entry.times[entry.head]<=now-entry.ms) {
            entry.head++; this.events--;
        }
        if(entry.head===entry.times.length) { this.entries.delete(key); return false; }
        if(entry.head>=64&&entry.head*2>=entry.times.length) {
            entry.times=entry.times.slice(entry.head); entry.head=0;
        }
        return true;
    }
    sweep(now=this.clock()) {
        for(const [key,entry] of this.entries) this.purge(key,entry,now);
        this.cursor=null;
    }
    sweepSome(now,budget=16) {
        if(!this.cursor) this.cursor=this.entries.entries();
        for(let i=0;i<budget;i++) {
            const next=this.cursor.next();
            if(next.done) { this.cursor=null; break; }
            this.purge(next.value[0],next.value[1],now);
        }
    }
    allow(key,limit,ms) {
        if(typeof key!=='string'||key.length>256||!Number.isSafeInteger(limit)||limit<1||limit>10000||!Number.isSafeInteger(ms)||ms<1) deny();
        const now=this.clock();
        const policy=JSON.stringify([key,limit,ms]);
        this.sweepSome(now);
        let entry=this.entries.get(policy);
        if(entry&&!this.purge(policy,entry,now)) entry=undefined;
        if(entry&&entry.times.length-entry.head>=limit) return false;
        if(this.events>=this.maxEvents||(!entry&&this.entries.size>=this.maxKeys)) return false;
        if(!entry) { entry={ms,times:[],head:0}; this.entries.set(policy,entry); }
        entry.times.push(now); this.events++;
        return true;
    }
}

// Store local: heap por expiração para não varrer todos os tickets a cada consumo.
// Contrato TicketStore: consumeOnce(jti, exp) retorna boolean ou Promise<boolean>,
// de forma atômica e compartilhada por todos os processos, com TTL até exp.
// Redis em produção: SET <namespace:jti> 1 NX PXAT <exp>. Nunca expulsar um nonce vivo.
class LocalTicketStore {
    constructor({clock=Date.now,maxUsed=10000}={}) {
        if(!Number.isSafeInteger(maxUsed)||maxUsed<1) deny();
        this.clock=nondecreasingClock(clock); this.maxUsed=maxUsed; this.used=new Map(); this.heap=[];
    }
    pop() {
        const heap=this.heap, first=heap[0], last=heap.pop();
        if(heap.length) {
            let i=0;
            while(i*2+1<heap.length) {
                let c=i*2+1;
                if(c+1<heap.length&&heap[c+1].exp<heap[c].exp) c++;
                if(heap[c].exp>=last.exp) break;
                heap[i]=heap[c]; i=c;
            }
            heap[i]=last;
        }
        return first;
    }
    consumeOnce(jti,exp) {
        const now=this.clock();
        while(this.heap.length&&this.heap[0].exp<=now) this.used.delete(this.pop().jti);
        if(!Number.isSafeInteger(exp)||exp<=now||this.used.has(jti)||this.used.size>=this.maxUsed) return false;
        this.used.set(jti,exp);
        const value={jti,exp},heap=this.heap;
        let i=heap.length; heap.push(value);
        while(i>0) {
            const p=(i-1)>>1;
            if(heap[p].exp<=value.exp) break;
            heap[i]=heap[p]; i=p;
        }
        heap[i]=value;
        return true;
    }
}

const validId=value=>typeof value==='string'&&/^[A-Za-z0-9_-]{1,80}$/.test(value);
class LocalTickets {
    constructor({key,clock=Date.now,maxUsed=10000,store}={}) {
        if(!Buffer.isBuffer(key)||key.length<32) deny();
        this.key=Buffer.from(key); this.clock=nondecreasingClock(clock);
        this.store=store??new LocalTicketStore({clock,maxUsed});
        if(typeof this.store.consumeOnce!=='function') deny();
    }
    sign(body) { return createHmac('sha256',this.key).update(body).digest(); }
    issue({account,room,relay,epoch,role}) {
        if(![account,room,relay].every(validId)||!Number.isSafeInteger(epoch)||epoch<1||!['host','client'].includes(role)) deny();
        const body=Buffer.from(JSON.stringify({v:1,account,room,relay,epoch,role,exp:this.clock()+60000,jti:randomBytes(16).toString('hex')})).toString('base64url');
        return body+'.'+this.sign(body).toString('base64url');
    }
    async consume(ticket,{account,relay,room,epoch,role}={}) {
        try {
            if(!validId(account)||typeof ticket!=='string'||ticket.length>2048||!/^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]{43}$/.test(ticket)) deny();
            const [body,signature]=ticket.split('.');
            const actual=Buffer.from(signature,'base64url'),expected=this.sign(body);
            if(actual.length!==expected.length||!timingSafeEqual(actual,expected)) deny();
            const value=JSON.parse(Buffer.from(body,'base64url').toString('utf8')),now=this.clock();
            if(value.v!==1||![value.account,value.room,value.relay].every(validId)||!['host','client'].includes(value.role)||!Number.isSafeInteger(value.epoch)||value.epoch<1||!Number.isSafeInteger(value.exp)||value.exp<=now||value.exp>now+60000||!/^[a-f0-9]{32}$/.test(value.jti)||value.account!==account||value.relay!==relay||value.room!==room||value.epoch!==epoch||(role!==undefined&&value.role!==role)) deny();
            if(await this.store.consumeOnce(value.jti,value.exp)!==true) deny();
            return Object.freeze(value);
        } catch { deny(); }
    }
}
module.exports={LocalWindow,LocalTickets,LocalTicketStore,nondecreasingClock};
