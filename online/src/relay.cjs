'use strict';
const {randomBytes,randomUUID,createHash}=require('node:crypto');
const {LocalTickets,fail,id,integer,shape}=require('./security.cjs');

// Limites do canal. A fila só cresce com comandos; movimento e estado são coalescidos sob atraso.
const MAX_QUEUE=64;
const IDLE=20000;            // tolera carga de sala, salvamento e arrasto de janela do anfitrião
const COALESCE_FROM=8;       // com este atraso, entradas de movimento puras passam a substituir a anterior
const BATCH_EVENTS=16;
const BATCH_BYTES=48*1024;   // o cliente GML recusa respostas acima de 64 KiB
const MAX_CLOSED=64;         // últimos motivos de fechamento guardados para diagnóstico
const digest=value=>createHash('sha256').update(value).digest('hex');

function validInventory(slots){
    if(!Array.isArray(slots)||slots.length>80)return false;
    const seen=new Set();
    for(const slot of slots){
        if(!shape(slot,['slot','type','qty'])||!integer(slot.slot,0,79)||seen.has(slot.slot)||
            typeof slot.type!=='string'||!/^[a-z][a-z0-9_]{0,63}$/.test(slot.type)||!integer(slot.qty,1,50))return false;
        seen.add(slot.slot);
    }
    return true;
}

function validCraftSummary(craft,world){
    const keys=world?['log','stone','plank','queued','depots']:['log','stone','plank','queued'];
    return shape(craft,keys)&&integer(craft.log,0,world?80:6)&&integer(craft.stone,0,world?80:4)&&
        integer(craft.plank,0,world?160:12)&&integer(craft.queued,0,world?999:1)&&(!world||integer(craft.depots,0,20));
}

function validPosition(value){
    return Number.isFinite(value.x)&&Number.isFinite(value.y)&&Math.abs(value.x)<=1e7&&Math.abs(value.y)<=1e7;
}

function validWorldInput(value){
    // 'land' leva coluna e linha da ilha em x e y
    if(shape(value,['kind','x','y'])&&value.kind==='land')return integer(value.x,0,255)&&integer(value.y,0,255);
    return (shape(value,['kind','x','y'])&&['harvest','place'].includes(value.kind)||
        shape(value,['kind','x','y','type'])&&value.kind==='place'&&validItemType(value.type)||
        shape(value,['kind','x','y','type','angle'])&&value.kind==='place'&&validItemType(value.type)&&[0,90,180,270].includes(value.angle))&&
        integer(value.x,0,3839)&&integer(value.y,0,2159);
}

// O relay não conhece o catálogo do jogo: valida só o formato do identificador do item.
const validItemType=type=>typeof type==='string'&&/^[a-z][a-z0-9_]{0,63}$/.test(type);
const validDepotKey=key=>integer(key,1,Number.MAX_SAFE_INTEGER);

function validBagInput(value){
    const op=value?.op;
    if(['close','return','cancel','build_hand'].includes(op))return shape(value,['op']);
    if(['open','export','filter','reserve'].includes(op))return shape(value,['op','depot'])&&
        (validDepotKey(value.depot)||(op==='open'&&value.depot===0));
    // Ajustes das máquinas feitos pelo convidado: o anfitrião confere alcance, tecnologia e inventário
    if(['rotate','repair','demand','dfilter'].includes(op))return shape(value,['op','depot'])&&validDepotKey(value.depot);
    if(op==='mode')return shape(value,['op','depot','value'])&&validDepotKey(value.depot)&&integer(value.value,0,9);
    if(op==='role')return shape(value,['op','depot','value'])&&validDepotKey(value.depot)&&integer(value.value,0,4);
    if(op==='module')return shape(value,['op','depot','slot','remove'])&&validDepotKey(value.depot)&&integer(value.slot,0,2)&&typeof value.remove==='boolean';
    if(op==='paste')return shape(value,['op','depot','type','angle','mode','enabled','filter','export_filter','reserve'])&&
        validDepotKey(value.depot)&&validItemType(value.type)&&[0,90,180,270].includes(value.angle)&&integer(value.mode,0,9)&&
        typeof value.enabled==='boolean'&&[value.filter,value.export_filter].every(f=>f===''||validItemType(f))&&[0,10,25,50].includes(value.reserve);
    if(op==='sell')return shape(value,['op','depot','amount'])&&validDepotKey(value.depot)&&[0,1].includes(value.amount);
    if(['select','clear'].includes(op))return shape(value,['op','slot'])&&integer(value.slot,0,9);
    if(op==='bind')return shape(value,['op','slot','source'])&&integer(value.slot,0,9)&&integer(value.source,-1,79);
    if(op==='craft')return shape(value,['op','recipe','amount'])&&
        validItemType(value.recipe)&&[1,5,999].includes(value.amount);
    const click=['left','right','gather'].includes(op);
    if(!click&&!['place','one'].includes(op))return false;
    const keys=click?['op','slot','depot','shift']:['op','slot','depot'];
    return shape(value,keys)&&(!click||typeof value.shift==='boolean')&&
        (value.depot===0||validDepotKey(value.depot))&&
        (integer(value.slot,0,79)||(validDepotKey(value.depot)&&
            (integer(value.slot,1000,1009)||integer(value.slot,2000,2004)||value.slot===3000)));
}

// Sala de espera: o anfitrião envia as regras da partida e quem já está pronto; o convidado só envia se está pronto.
// O relay confere só o formato: quem decide o que cada regra significa é o jogo.
function validLobbyHost(p){
    return shape(p,['phase','seed','scenario','economy','mods','ready'])&&['wait','start'].includes(p.phase)&&
        integer(p.seed,0,2147483647)&&validItemType(p.scenario)&&validItemType(p.economy)&&
        Array.isArray(p.mods)&&p.mods.length<=16&&p.mods.every(validItemType)&&new Set(p.mods).size===p.mods.length&&
        Array.isArray(p.ready)&&p.ready.length<=4&&p.ready.every(id)&&new Set(p.ready).size===p.ready.length;
}
const validLobbyClient=p=>shape(p,['ready'])&&typeof p.ready==='boolean';
// Regras que acompanham o HELLO de quem entra com a partida já em andamento
const validRules=r=>shape(r,['scenario','economy','mods'])&&validItemType(r.scenario)&&validItemType(r.economy)&&
    Array.isArray(r.mods)&&r.mods.length<=16&&r.mods.every(validItemType)&&new Set(r.mods).size===r.mods.length;

function validSlotList(slots,count){
    return validInventory(slots)&&slots.length<=count&&slots.every(s=>s.slot<count&&validItemType(s.type));
}

function validBagState(bag){
    const base=['slots','hand','bar','selected','jobs','target'];
    // 'busy' (um jogador) é o formato antigo; 'taken' lista as construções em uso pelos outros jogadores (até 3)
    const taken=shape(bag,[...base,'taken'])&&Array.isArray(bag.taken)&&bag.taken.length<=3&&bag.taken.every(validDepotKey);
    return (shape(bag,base)||shape(bag,[...base,'busy'])&&(bag.busy===0||validDepotKey(bag.busy))||taken)&&validSlotList(bag.slots,80)&&
        Array.isArray(bag.hand)&&bag.hand.length<=1&&bag.hand.every(s=>
            shape(s,['type','qty'])&&validItemType(s.type)&&integer(s.qty,1,50))&&
        Array.isArray(bag.bar)&&bag.bar.length===10&&bag.bar.every(s=>s===''||validItemType(s))&&
        integer(bag.selected,0,9)&&(bag.target===0||validDepotKey(bag.target))&&
        Array.isArray(bag.jobs)&&bag.jobs.length<=1&&bag.jobs.every(j=>
            shape(j,['type','qty','duration','remaining'])&&validItemType(j.type)&&
            integer(j.qty,1,999)&&integer(j.duration,1,10000)&&Number.isFinite(j.remaining)&&j.remaining>=0&&j.remaining<=j.duration);
}

// Chaves obrigatórias e opcionais do estado do mundo (o formato exato continua fechado).
const WORLD_REQUIRED=['broken','depots','nodes'];
const WORLD_OPTIONAL=['bag','bags','belts','depot_keys','belt_keys','res_slice','res_keys','clock','spawned','broken_total','sell','deposits','lands','bridges','sell_places'];
function worldKeys(value,required=WORLD_REQUIRED,optional=WORLD_OPTIONAL){
    if(!value||typeof value!=='object'||Array.isArray(value))return false;
    const keys=Object.keys(value);
    return required.every(k=>keys.includes(k))&&keys.every(k=>required.includes(k)||optional.includes(k));
}
function validClock(clock){
    const required=['day','timer','money','state','tax'];
    const optional=['options','votes','vote_left','levels','techs','achievements'];
    if(!worldKeys(clock,required,optional))return false;
    return integer(clock.day,1,100000)&&
        integer(clock.timer,0,10000000)&&integer(clock.money,-1000000000,1000000000000)&&
        ['playing','upgrades','game_over'].includes(clock.state)&&integer(clock.tax,0,1000000000000)&&
        (clock.options===undefined||Array.isArray(clock.options)&&clock.options.length<=3&&clock.options.every(validItemType))&&
        (clock.votes===undefined||Array.isArray(clock.votes)&&clock.votes.length<=3&&clock.votes.every(v=>integer(v,0,4)))&&
        (clock.vote_left===undefined||integer(clock.vote_left,0,120))&&
        (clock.levels===undefined||Array.isArray(clock.levels)&&clock.levels.length<=96&&
            clock.levels.every(l=>shape(l,['key','level'])&&validItemType(l.key)&&integer(l.level,0,1000)))&&
        (clock.techs===undefined||Array.isArray(clock.techs)&&clock.techs.length<=64&&clock.techs.every(validItemType))&&
        (clock.achievements===undefined||Array.isArray(clock.achievements)&&clock.achievements.length<=12&&clock.achievements.every(validItemType));
}
function validSpawned(list,max=128){
    return Array.isArray(list)&&list.length<=max&&list.every(item=>shape(item,['x','y','type'])&&
        validPosition(item)&&validItemType(item.type));
}

// Esteiras do mundo: posição, vida, chave, tipo, direção, item carregado e progresso (0 a 100)
// Lista completa de chaves existentes: o estado leva só uma fatia das construções por vez
function validKeyList(list,max){
    return Array.isArray(list)&&list.length<=max&&list.every(validDepotKey)&&new Set(list).size===list.length;
}

function validSmallList(list,length,max){
    return Array.isArray(list)&&list.length===length&&list.every(n=>integer(n,0,max));
}

// Posições (x*4096+y) de todos os recursos existentes, para o convidado apagar os que sumiram
function validCellKeys(list){
    return Array.isArray(list)&&list.length<=4096&&list.every(k=>integer(k,0,1<<26))&&new Set(list).size===list.length;
}

function validBelts(belts){
    return Array.isArray(belts)&&belts.length<=128&&belts.every(b=>(shape(b,['x','y','hp','key','type','a','item','p'])||
        shape(b,['x','y','hp','key','type','a','item','p','filter','demand'])&&(b.filter===''||validItemType(b.filter))&&typeof b.demand==='boolean')&&
        validPosition(b)&&Number.isFinite(b.hp)&&b.hp>0&&b.hp<=1000&&validDepotKey(b.key)&&validItemType(b.type)&&
        [0,90,180,270].includes(b.a)&&(b.item===''||validItemType(b.item))&&integer(b.p,0,100))&&
        new Set(belts.map(b=>b.key)).size===belts.length;
}

// Mochilas dos convidados, indexadas pela conta (no máximo 3 convidados)
function validBags(bags){
    if(!bags||typeof bags!=='object'||Array.isArray(bags))return false;
    const keys=Object.keys(bags);
    return keys.length<=3&&keys.every(k=>id(k)&&validBagState(bags[k]));
}

function validWorldState(value){
    const validHealth=item=>shape(item,['x','y','hp'])&&validPosition(item)&&
        Number.isFinite(item.hp)&&item.hp>0&&item.hp<=1000;
    return worldKeys(value)&&(value.bag===undefined||validBagState(value.bag))&&
        (value.bags===undefined||validBags(value.bags))&&
        (value.belts===undefined||validBelts(value.belts))&&
        (value.res_slice===undefined||validSpawned(value.res_slice,64))&&
        (value.res_keys===undefined||validCellKeys(value.res_keys))&&
        (value.depot_keys===undefined||validKeyList(value.depot_keys,1024))&&
        (value.belt_keys===undefined||validKeyList(value.belt_keys,2048))&&
        (value.clock===undefined||validClock(value.clock))&&
        (value.spawned===undefined||validSpawned(value.spawned))&&
        (value.broken_total===undefined||integer(value.broken_total,0,1000000000))&&
        (value.deposits===undefined||Array.isArray(value.deposits)&&value.deposits.length<=16&&
            value.deposits.every(d=>shape(d,['x','y','hp','reserve'])&&validPosition(d)&&integer(d.hp,0,1000)&&integer(d.reserve,1,100000)))&&
        (value.lands===undefined||Array.isArray(value.lands)&&value.lands.length<=256&&value.lands.every(n=>integer(n,0,65535)))&&
        (value.bridges===undefined||Array.isArray(value.bridges)&&value.bridges.length<=256&&value.bridges.every(b=>shape(b,['x','y'])&&integer(b.x,0,3839)&&integer(b.y,0,2159)))&&
        (value.sell_places===undefined||Array.isArray(value.sell_places)&&value.sell_places.length<=16&&value.sell_places.every(b=>shape(b,['x','y'])&&integer(b.x,0,3839)&&integer(b.y,0,2159)))&&
        (value.sell===undefined||Array.isArray(value.sell)&&value.sell.length<=16&&value.sell.every(k=>validDepotKey(k)))&&
        Array.isArray(value.broken)&&value.broken.length<=512&&
        value.broken.every(item=>shape(item,['x','y'])&&validPosition(item))&&
        Array.isArray(value.depots)&&value.depots.length<=64&&value.depots.every(d=>{
            const keys=['x','y','hp','key','slots','enabled','filter','reserve'];
            // Qualquer máquina do catálogo: o relay confere só o formato; 'angle' e 'mode' são opcionais
            const typed=[...keys,'type','output','fuel','fuel_timer','fuel_duration','recipe','timer','duration'];
            const mill=worldKeys(d,typed,['angle','mode','produced','modules','roles'])&&
                (d.produced===undefined||integer(d.produced,0,1000000000))&&
                (d.modules===undefined||validSmallList(d.modules,3,4))&&(d.roles===undefined||validSmallList(d.roles,5,2))&&
                validItemType(d.type)&&d.type!=='deposito'&&validSlotList(d.output,5)&&Array.isArray(d.fuel)&&d.fuel.length<=1&&
                d.fuel.every(s=>shape(s,['type','qty'])&&validItemType(s.type)&&integer(s.qty,1,50))&&
                (d.angle===undefined||[0,90,180,270].includes(d.angle))&&(d.mode===undefined||integer(d.mode,0,9))&&
                integer(d.recipe,-1,99)&&[d.fuel_timer,d.fuel_duration,d.timer,d.duration].every(n=>Number.isFinite(n)&&n>=0&&n<=100000);
            const plain=worldKeys(d,keys,['angle','modules'])&&(d.angle===undefined||[0,90,180,270].includes(d.angle))&&
                (d.modules===undefined||validSmallList(d.modules,3,4));
            return (plain||mill)&&validPosition(d)&&
            Number.isFinite(d.hp)&&d.hp>0&&d.hp<=1000&&validDepotKey(d.key)&&validSlotList(d.slots,10)&&
            typeof d.enabled==='boolean'&&(d.filter===''||validItemType(d.filter))&&[0,10,25,50].includes(d.reserve);
        })&&
        new Set(value.depots.map(d=>d.key)).size===value.depots.length&&
        Array.isArray(value.nodes)&&value.nodes.length<=64&&value.nodes.every(validHealth);
}

// Diagnóstico: diz qual parte do estado do mundo foi recusada (só rótulos, sem valores dos jogadores).
function worldProblem(w){
    if(!w||typeof w!=='object')return 'mundo_ausente';
    const keys=Object.keys(w).sort().join(',');
    if(!worldKeys(w))return 'campos_do_mundo:'+keys;
    if(w.clock!==undefined&&!validClock(w.clock))return 'relogio_invalido';
    if(w.spawned!==undefined&&!validSpawned(w.spawned))return 'recursos_novos_invalidos';
    if(w.broken_total!==undefined&&!integer(w.broken_total,0,1000000000))return 'total_quebrados_invalido';
    if(!Array.isArray(w.broken)||w.broken.length>512)return 'quebrados_demais:'+w.broken?.length;
    if(!w.broken.every(i=>shape(i,['x','y'])&&validPosition(i)))return 'quebrado_invalido';
    if(!Array.isArray(w.nodes)||w.nodes.length>64)return 'recursos_machucados_demais:'+w.nodes?.length;
    if(!w.nodes.every(i=>shape(i,['x','y','hp'])&&validPosition(i)&&Number.isFinite(i.hp)&&i.hp>0&&i.hp<=1000))return 'recurso_machucado_invalido';
    if(!Array.isArray(w.depots)||w.depots.length>64)return 'construcoes_demais:'+w.depots?.length;
    for(const d of w.depots){
        const k=Object.keys(d??{}).sort().join(',');
        if(!validPosition(d))return 'construcao_posicao';
        if(!(Number.isFinite(d.hp)&&d.hp>0&&d.hp<=1000))return 'construcao_vida:'+d.hp;
        if(!validDepotKey(d.key))return 'construcao_chave';
        if(!validSlotList(d.slots,10))return 'construcao_slots';
        if(typeof d.enabled!=='boolean')return 'construcao_enabled';
        if(!(d.filter===''||validItemType(d.filter)))return 'construcao_filtro';
        if(![0,10,25,50].includes(d.reserve))return 'construcao_reserva:'+d.reserve;
        if(d.type!==undefined&&!(validItemType(d.type)&&d.type!=='deposito'))return 'construcao_tipo:'+d.type;
        if(d.type!==undefined&&!worldKeys(d,['x','y','hp','key','slots','enabled','filter','reserve','type','output','fuel','fuel_timer','fuel_duration','recipe','timer','duration'],['angle','mode','produced','modules','roles']))return 'maquina_campos:'+k;
        if(d.type===undefined&&!worldKeys(d,['x','y','hp','key','slots','enabled','filter','reserve'],['angle','modules']))return 'construcao_campos:'+k;
        if(d.angle!==undefined&&![0,90,180,270].includes(d.angle))return 'construcao_angulo';
        if(d.modules!==undefined&&!validSmallList(d.modules,3,4))return 'modulos_invalidos';
        if(d.type!==undefined){
            if(d.mode!==undefined&&!integer(d.mode,0,9))return 'modo_maquina_invalido';
            if(d.produced!==undefined&&!integer(d.produced,0,1000000000))return 'producao_maquina_invalida';
            if(d.roles!==undefined&&!validSmallList(d.roles,5,2))return 'funcoes_cabana_invalidas';
            if(!validSlotList(d.output,5))return 'saida_maquina_invalida';
            if(!Array.isArray(d.fuel)||d.fuel.length>1||!d.fuel.every(s=>shape(s,['type','qty'])&&validItemType(s.type)&&integer(s.qty,1,50)))return 'combustivel_maquina_invalido';
            if(!integer(d.recipe,-1,99))return 'receita_maquina_invalida';
            if(![d.fuel_timer,d.fuel_duration,d.timer,d.duration].every(n=>Number.isFinite(n)&&n>=0&&n<=100000))return 'temporizador_maquina_invalido';
        }
    }
    if(new Set(w.depots.map(d=>d.key)).size!==w.depots.length)return 'chaves_repetidas';
    if(w.bag!==undefined&&!validBagState(w.bag))return 'mochila_invalida';
    if(w.bags!==undefined&&!validBags(w.bags))return 'mochilas_invalidas';
    if(w.res_slice!==undefined&&!validSpawned(w.res_slice,64))return 'recursos_fatia_invalida';
    if(w.res_keys!==undefined&&!validCellKeys(w.res_keys))return 'recursos_chaves_invalidas';
    if(w.depot_keys!==undefined&&!validKeyList(w.depot_keys,1024))return 'chaves_construcoes_invalidas';
    if(w.belt_keys!==undefined&&!validKeyList(w.belt_keys,2048))return 'chaves_esteiras_invalidas';
    if(w.belts!==undefined&&!validBelts(w.belts))return 'esteiras_invalidas';
    if(w.deposits!==undefined&&!(Array.isArray(w.deposits)&&w.deposits.length<=16&&
        w.deposits.every(d=>shape(d,['x','y','hp','reserve'])&&validPosition(d)&&integer(d.hp,0,1000)&&integer(d.reserve,1,100000))))return 'jazidas_invalidas';
    if(w.lands!==undefined&&!(Array.isArray(w.lands)&&w.lands.length<=256&&w.lands.every(n=>integer(n,0,65535))))return 'ilhas_invalidas';
    if(w.bridges!==undefined&&!(Array.isArray(w.bridges)&&w.bridges.length<=256&&w.bridges.every(b=>shape(b,['x','y'])&&integer(b.x,0,3839)&&integer(b.y,0,2159))))return 'pontes_invalidas';
    if(w.sell_places!==undefined&&!(Array.isArray(w.sell_places)&&w.sell_places.length<=16&&w.sell_places.every(b=>shape(b,['x','y'])&&integer(b.x,0,3839)&&integer(b.y,0,2159))))return 'posicoes_venda_invalidas';
    if(w.sell!==undefined&&!(Array.isArray(w.sell)&&w.sell.length<=16&&w.sell.every(validDepotKey)))return 'caixas_venda_invalidas';
    return 'desconhecido';
}

// Diagnóstico: mostra qual comando do convidado foi recusado (só campos de comando, nunca dados de conta).
function inputProblem(p,keys){
    if(!p||typeof p!=='object')return 'vazio';
    for(const part of ['bag','world','craft'])
        if(p[part]!==undefined&&!keys.includes(part))return part+':'+JSON.stringify(p[part]).slice(0,120);
    return 'campos:'+Object.keys(p).sort().join(',');
}

function createRelay({beta,auth,now,limiter,allowLabCraft=false}){
    const tickets=new LocalTickets({key:randomBytes(32),clock:now});
    const channels=new Map(),byAccount=new Map(),ticketContexts=new Map();
    let nextTicketEpoch=0;
    const relayId=randomUUID();
    // Motivo do fechamento: o cliente pode consultá-lo na próxima chamada, o que evita desconexões sem explicação.
    const closed=new Map();
    function closeChannel(c,hostLost=true,reason='conexao_fechada'){
        if(channels.get(c.key)!==c)return;
        closed.set(c.key,reason);
        if(closed.size>MAX_CLOSED)closed.delete(closed.keys().next().value);
        channels.delete(c.key);if(byAccount.get(c.account)===c)byAccount.delete(c.account);
        if(hostLost&&c.role==='host'){
            try{beta.disconnect(c.account,c.room);}catch{}
            for(const [account,ctx] of ticketContexts)if(ctx.room===c.room)ticketContexts.delete(account);
            // Não entregar comandos atrasados após perder a autoridade do host.
            for(const other of [...channels.values()])if(other.room===c.room)closeChannel(other,false,'host_perdido');
        }
    }
    function active(c){try{beta.user(c.account);const r=beta.room(c.room);return r.members.has(c.account)&&r.hostDeadline===null;}catch{return false;}}
    function sweep(){
        const t=now();
        for(const c of [...channels.values()]){
            if(!active(c))closeChannel(c,true,'sala_inativa');
            else if(c.last+IDLE<=t)closeChannel(c,true,'ocioso');
            else if(!auth.active(c.session))closeChannel(c,true,'sessao_expirada');
        }
        for(const [a,ctx] of ticketContexts){try{beta.user(a);if(ctx.until<=t||!beta.room(ctx.room).members.has(a))ticketContexts.delete(a);}catch{ticketContexts.delete(a);}}
    }
    function channel(s,b){
        if(!id(b.channel))fail();const c=channels.get(b.channel);
        if(!c||c.session!==s.key||c.account!==s.account||!active(c))fail(403,c?undefined:closed.get(b.channel));
        c.last=now();if(c.role==='host')beta.renew(c.account,c.room);return c;
    }
    const pureMove=event=>event.type==='INPUT'&&shape(event.payload,['x','y']);
    // STATE é um snapshot completo e INPUT puro é só a direção atual: o mais novo substitui o anterior ainda
    // não entregue, mantendo o número de entrega (o cliente exige sequência contígua) e a ordem dos comandos.
    function coalesce(c,event){
        const last=c.queue.at(-1);
        if(event.type==='STATE'||event.type==='LOBBY'){
            for(let i=c.queue.length-1;i>=0;i--){
                const old=c.queue[i];
                if(old.delivery<=c.delivered)break;
                if(old.type===event.type&&old.from===event.from){old.seq=event.seq;old.payload=event.payload;return true;}
            }
        }else if(pureMove(event)&&c.queue.length>=COALESCE_FROM&&last&&last.delivery>c.delivered&&
            last.from===event.from&&pureMove(last)){
            last.seq=event.seq;last.payload=event.payload;return true;
        }
        return false;
    }
    function append(c,event){
        if(coalesce(c,event))return true;
        if(c.queue.length>=MAX_QUEUE){closeChannel(c,true,'fila_cheia');return false;}
        c.queue.push({delivery:++c.delivery,...event});return true;
    }
    // Uma entrada que será coalescida não ocupa lugar novo na fila.
    function coalescible(peer,b,from){
        const event={type:b.type,from:from.account,payload:b.payload};
        const last=peer.queue.at(-1);
        if(b.type==='LOBBY')return peer.queue.some(old=>old.delivery>peer.delivered&&old.type==='LOBBY'&&old.from===from.account);
        return b.type==='INPUT'&&pureMove(event)&&last&&last.delivery>peer.delivered&&last.from===from.account&&pureMove(last);
    }
    function send(c,b){
        if(!integer(b.seq,1,Number.MAX_SAFE_INTEGER)||!['HELLO','INPUT','STATE','LOBBY'].includes(b.type))fail();
        const p=b.payload;
        if(b.type==='INPUT'){
            const keys=['x','y'];
            if(allowLabCraft&&p?.craft!==undefined&&['craft','cancel','depot'].includes(p.craft))keys.push('craft');
            if(allowLabCraft&&validWorldInput(p?.world))keys.push('world');
            if(allowLabCraft&&validBagInput(p?.bag))keys.push('bag');
            if(allowLabCraft&&integer(p?.vote,0,2))keys.push('vote');
            if(c.role!=='client'||!shape(p,keys)||!integer(p.x,-1,1)||!integer(p.y,-1,1))
                fail(403,c.role==='client'&&allowLabCraft?'entrada:'+inputProblem(p,keys):undefined);
        }else if(b.type==='LOBBY'){
            if(!allowLabCraft||!(c.role==='host'?validLobbyHost(p):validLobbyClient(p)))fail(403,'sala_de_espera');
            // Só convidados da própria sala podem aparecer como prontos
            if(c.role==='host'){const r=beta.room(c.room);if(!p.ready.every(a=>r.members.has(a)&&a!==c.account))fail(403,'sala_de_espera');}
        }else if(b.type==='HELLO'){
            const room=beta.room(c.room);
            const hasWorld=(shape(p,['seed','n','player_id','inventory','world'])||
                shape(p,['seed','n','player_id','inventory','world','rules'])&&validRules(p.rules))&&p.world===true;
            const hasInventory=allowLabCraft&&(shape(p,['seed','n','player_id','inventory'])||hasWorld);
            if(c.role!=='host'||(!shape(p,['seed','n','player_id'])&&!hasInventory)||
                (hasInventory&&!validInventory(p.inventory))||!integer(p.seed,0,2147483647)||
                p.n!==room.max||p.player_id===c.account||!room.members.has(p.player_id))fail(403);
        }else{
            const world=allowLabCraft&&shape(p,['players','drops','world'])&&validWorldState(p.world);
            const drops=world||allowLabCraft&&shape(p,['players','drops']);
            if(c.role!=='host'||(!shape(p,['players'])&&!drops)||!Array.isArray(p.players)||p.players.length>4)
                fail(403,c.role==='host'&&allowLabCraft&&p?.world!==undefined&&!world?'mundo:'+worldProblem(p.world):undefined);
            if(drops&&(!Array.isArray(p.drops)||p.drops.length>64||
                !p.drops.every(drop=>(shape(drop,['x','y','type'])||shape(drop,['x','y','type','id'])&&integer(drop.id,1,1000000000))&&
                    (world?validItemType(drop.type):drop.type==='plank')&&validPosition(drop))))fail();
            const r=beta.room(c.room),seen=new Set();
            for(const v of p.players){
                const craft=drops&&shape(v,['id','x','y','craft'])&&validCraftSummary(v.craft,world);
                if((!shape(v,['id','x','y'])&&!craft)||!r.members.has(v.id)||seen.has(v.id)||!validPosition(v))fail();
                seen.add(v.id);
            }
        }
        const fingerprint=digest(JSON.stringify([b.type,p]));
        if(b.seq===c.seq&&c.fingerprint===fingerprint)return {seq:c.seq,duplicate:true};
        if(b.seq!==c.seq+1)fail(409);
        const peers=[...channels.values()].filter(v=>v.room===c.room&&v!==c&&active(v)
            &&(c.role==='host'?v.role==='client':v.role==='host')&&(b.type!=='HELLO'||v.account===p.player_id));
        if(c.role==='client'&&peers.length!==1)fail(409);
        if(c.role==='client'&&peers[0].queue.length>=MAX_QUEUE&&!coalescible(peers[0],b,c)){closeChannel(peers[0],true,'fila_cheia');fail(409,'fila_cheia');}
        c.seq=b.seq;c.fingerprint=fingerprint;
        for(const peer of peers)append(peer,{v:1,room:c.room,epoch:1,from:c.account,seq:b.seq,type:b.type,payload:p});
        return {seq:c.seq,duplicate:false};
    }
    function poll(c,b){
        if(!integer(b.ack,c.ack,c.delivered))fail(409);
        c.ack=b.ack;c.queue=c.queue.filter(e=>e.delivery>b.ack);
        // Lotes limitados, repetíveis até confirmação explícita.
        // Limita por eventos e por bytes; ao menos um evento sai sempre, para não travar a fila.
        const events=[];let bytes=0;
        for(const event of c.queue){
            const size=JSON.stringify(event).length;
            if(events.length>=BATCH_EVENTS||events.length>0&&bytes+size>BATCH_BYTES)break;
            events.push(event);bytes+=size;
        }
        if(events.length)c.delivered=Math.max(c.delivered,events.at(-1).delivery);
        const room=beta.view(c.account,c.room);
        const connected=room.members.filter(({id})=>byAccount.get(id)?.room===c.room).map(({id})=>id);
        return {events,room,connected};
    }
    function tick(s,key,body){
        if(!auth.active(s.key))fail(401);
        if(!limiter.allow(s.account,120,1000))fail(429);
        const c=channel(s,{channel:key});
        if(!shape(body,['ack','action'])||!integer(body.ack,c.ack,c.delivered))fail(409);
        if(body.action!==null&&!shape(body.action,['seq','type','payload']))fail();
        const sent=body.action===null?null:send(c,body.action);
        return {...poll(c,body),sent};
    }
    async function route(s,path,b,check){
        const a=s.account;
        switch(path){
        case '/relay/ticket':{
            check(['room']);const r=beta.room(b.room);if(!r.members.has(a)||r.hostDeadline!==null&&r.host!==a)fail(403);
            if(!limiter.allow('ticket:'+a,10,60000))fail(429);
            const epoch=++nextTicketEpoch;
            ticketContexts.set(a,{room:b.room,epoch,until:now()+60000});
            return {ticket:tickets.issue({account:a,room:b.room,relay:relayId,epoch,role:r.host===a?'host':'client'})};
        }
        case '/relay/connect':{
            check(['room','ticket']);const r=beta.room(b.room);if(!r.members.has(a)||byAccount.has(a))fail(403);
            const role=r.host===a?'host':'client';if(role==='client'&&(r.hostDeadline!==null||!byAccount.has(r.host)))fail(409);
            const ctx=ticketContexts.get(a);if(!ctx||ctx.room!==b.room)fail(400);
            await tickets.consume(b.ticket,{account:a,room:b.room,relay:relayId,epoch:ctx.epoch,role});
            // Revalidar após a fronteira assíncrona: nenhum ticket antigo concede ingresso.
            sweep();const rr=beta.room(b.room);if(ticketContexts.get(a)!==ctx||!auth.active(s.key)||!rr.members.has(a)||byAccount.has(a)||(role==='client'&&(rr.hostDeadline!==null||!byAccount.has(rr.host))))fail(403);
            ticketContexts.delete(a);
            if(role==='host'&&rr.hostDeadline!==null)beta.reconnect(a,b.room);
            const c={key:randomUUID(),session:s.key,account:a,room:b.room,role,last:now(),seq:0,ack:0,delivery:0,delivered:0,queue:[]};
            channels.set(c.key,c);byAccount.set(a,c);return {channel:c.key,role,epoch:1,account:a};
        }
        case '/relay/send':check(['channel','seq','type','payload']);return send(channel(s,b),b);
        case '/relay/poll':check(['channel','ack']);return poll(channel(s,b),b);
        case '/relay/disconnect':check(['channel']);closeChannel(channel(s,b));return {};
        default:fail(404);
        }
    }
    return {
        route,tick,sweep,active,byAccount,clearTicket:a=>ticketContexts.delete(a),
        closeChannel,
        disconnect(key){
            const c=channels.get(key);
            if(c)closeChannel(c);
        },
    };
}
module.exports={createRelay};
