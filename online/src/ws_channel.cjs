'use strict';

const {WebSocketServer, WebSocket} = require('ws');
const {fail,shape} = require('./security.cjs');

function attachChannel(server,{allowed,authenticate,connect,tick,disconnect,log=()=>{}}){
    const sockets=new WebSocketServer({noServer:true,maxPayload:8192,perMessageDeflate:false});
    server.on('upgrade',(req,socket,head)=>{
        if(req.url.split('?')[0]!=='/movement'||!allowed(req))return socket.destroy();
        sockets.handleUpgrade(req,socket,head,client=>{
            let session, key, busy=false;
            const deadline=setTimeout(()=>client.terminate(),3000);
            deadline.unref();
            const reply=(op,data)=>{
                if(client.readyState!==WebSocket.OPEN)return;
                if(client.bufferedAmount>65536)client.terminate();
                else client.send(JSON.stringify({op,data}));
            };
            client.on('error',()=>client.terminate());
            client.once('close',()=>{
                clearTimeout(deadline);
                if(key)disconnect(key);
            });
            client.on('message',async (bytes,binary)=>{
                if(binary||busy)return client.terminate();
                busy=true;
                try{
                    const body=JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(bytes));
                    if(!key){
                        if(!shape(body,['op','token','room','ticket'])||body.op!=='connect'||typeof body.token!=='string')fail();
                        session=authenticate('Bearer '+body.token);
                        const data=await connect(session,{room:body.room,ticket:body.ticket});
                        key=data.channel;
                        if(client.readyState!==WebSocket.OPEN){disconnect(key);return;}
                        clearTimeout(deadline);
                        reply('connected',data);
                    }else{
                        if(!shape(body,['op','ack','action'])||body.op!=='tick')fail();
                        reply('tick',tick(session,key,{ack:body.ack,action:body.action}));
                    }
                }catch(error){
                    log(key?'tick':'connect',error);
                    reply('error',{status:error.status??400,...(typeof error.reason==='string'?{reason:error.reason}:{})});
                    client.close(1008);
                }finally{busy=false;}
            });
        });
    });
    return ()=>{
        for(const client of sockets.clients)client.terminate();
        sockets.close();
    };
}

module.exports={attachChannel};
