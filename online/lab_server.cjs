'use strict';
const {createServer}=require('./src/http_api.cjs');
const {assertLocal}=require('./src/config.cjs');
const {integer,fail}=require('./src/security.cjs');

function createLab(options={}){
    assertLocal(options.env??process.env,options.bind??'127.0.0.1');
    return createServer(options);
}

if(require.main===module){
    try{const lab=createLab();const port=Number(process.env.AUTOMATION0_LAB_PORT||8788);if(!integer(port,1024,65535))fail();lab.listen(port).then(()=>console.log(`Laboratório local: http://127.0.0.1:${port} (sem gameplay integrado)`)).catch(()=>{console.error('Não foi possível iniciar o laboratório.');process.exitCode=1;});}catch{console.error('Ambiente local obrigatório; produção bloqueada.');process.exitCode=1;}
}
module.exports={createLab,assertLocal};
