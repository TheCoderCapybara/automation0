'use strict';
const {randomBytes}=require('node:crypto');
const {createServer}=require('./src/http_api.cjs');
const {assertLocal}=require('./src/config.cjs');
const {integer,fail}=require('./src/security.cjs');

function createLab(options={}){
    assertLocal(options.env??process.env,options.bind??'127.0.0.1');
    return createServer(options);
}

if(require.main===module){
    try{
        // Modo túnel: o anfitrião expõe o relay local por um túnel gratuito; só quem tem a chave entra.
        const tunnel=process.env.AUTOMATION0_LAB_TUNNEL==='1';
        const tunnelKey=tunnel?(process.env.AUTOMATION0_LAB_KEY||randomBytes(16).toString('hex')):undefined;
        const lab=createLab({tunnelKey,log:line=>console.log(`[recusa] ${line}`)});
        const port=Number(process.env.AUTOMATION0_LAB_PORT||8788);
        if(!integer(port,1024,65535))fail();
        lab.listen(port).then(()=>{
            console.log(`Laboratório local: http://127.0.0.1:${port} (sem gameplay integrado)`);
            if(tunnel)console.log(`Modo túnel ativo. Chave dos amigos: ${tunnelKey}`);
        }).catch(()=>{console.error('Não foi possível iniciar o laboratório.');process.exitCode=1;});
    }catch{console.error('Ambiente local obrigatório; produção bloqueada.');process.exitCode=1;}
}
module.exports={createLab,assertLocal};
