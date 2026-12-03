'use strict';
const {createHmac,randomBytes,timingSafeEqual}=require('node:crypto');

// Janela deslizante limitada a chaves e eventos. Somente desenvolvimento local.
class LocalWindow {
    constructor({maxKeys=10000,clock=Date.now}={}) {
        if(!Number.isSafeInteger(maxKeys)||maxKeys<1) throw Error('Limite inválido');
        this.clock=clock;
        this.maxKeys=maxKeys;
        this.entries=new Map();
    }
    sweep(now=this.clock()) {
        for(const [key,entry] of this.entries) if(entry.until<=now) this.entries.delete(key);
    }
    allow(key,limit,ms) {
        if(typeof key!=='string'||key.length>256||!Number.isSafeInteger(limit)||limit<1||limit>10000||!Number.isSafeInteger(ms)||ms<1) throw Error('Janela inválida');
        const now=this.clock();
        let entry=this.entries.get(key);
        if(entry&&(entry.limit!==limit||entry.ms!==ms)) throw Error('Política mudou para a mesma chave');
        if(!entry){
            if(this.entries.size>=this.maxKeys) this.sweep(now);
            if(this.entries.size>=this.maxKeys) return false;
            entry={limit,ms,times:[],until:now+ms};
            this.entries.set(key,entry);
        }
        while(entry.times.length&&entry.times[0]<=now-ms) entry.times.shift();
        if(entry.times.length>=limit) return false;
        entry.times.push(now);
        entry.until=now+ms;
        return true;
    }
}

// Ticket assinado, curto, de uso único. O armazenamento compartilhado é obrigatório em produção.
const validId=value=>typeof value==='string'&&/^[A-Za-z0-9_-]{1,80}$/.test(value);
class LocalTickets {
    constructor({key,clock=Date.now,maxUsed=10000}) {
        if(!Buffer.isBuffer(key)||key.length<32||!Number.isSafeInteger(maxUsed)||maxUsed<1) throw Error('Configuração inválida');
        this.key=Buffer.from(key);
        this.clock=clock;
        this.maxUsed=maxUsed;
        this.used=new Map();
    }
    sign(body) {return createHmac('sha256',this.key).update(body).digest();}
    issue({account,room,relay,epoch,role}) {
        if(![account,room,relay].every(validId)||!Number.isSafeInteger(epoch)||epoch<1||!['host','client'].includes(role)) throw Error('Escopo inválido');
        const body=Buffer.from(JSON.stringify({v:1,account,room,relay,epoch,role,exp:this.clock()+60000,jti:randomBytes(16).toString('hex')})).toString('base64url');
        return body+'.'+this.sign(body).toString('base64url');
    }
    consume(ticket,{relay,room,epoch}) {
        if(typeof ticket!=='string'||ticket.length>2048||!/^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]{43}$/.test(ticket)) throw Error('Ticket inválido');
        const [body,signature]=ticket.split('.');
        const actual=Buffer.from(signature,'base64url');
        const expected=this.sign(body);
        if(actual.length!==expected.length||!timingSafeEqual(actual,expected)) throw Error('Ticket inválido');
        const value=JSON.parse(Buffer.from(body,'base64url').toString('utf8'));
        const now=this.clock();
        if(value.v!==1||![value.account,value.room,value.relay].every(validId)||!['host','client'].includes(value.role)||!Number.isSafeInteger(value.epoch)||value.epoch<1||!Number.isSafeInteger(value.exp)||value.exp<=now||value.exp>now+60000||!/^[a-f0-9]{32}$/.test(value.jti)||value.relay!==relay||value.room!==room||value.epoch!==epoch) throw Error('Ticket inválido ou expirado');
        for(const [id,expiry] of this.used) if(expiry<=now) this.used.delete(id);
        if(this.used.has(value.jti)||this.used.size>=this.maxUsed) throw Error('Ticket indisponível');
        this.used.set(value.jti,value.exp);
        return Object.freeze(value);
    }
}
module.exports={LocalWindow,LocalTickets};
