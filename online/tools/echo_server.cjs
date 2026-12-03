'use strict';

const http = require('node:http');
const {randomUUID} = require('node:crypto');
const {WebSocketServer} = require('ws');
const {assertLocal} = require('../src/config.cjs');

const sizes = [1024, 102400];
const maxBody = sizes[1] * 2;

function createEchoServer({env = process.env} = {}) {
    const host = '127.0.0.1';
    assertLocal(env, host);
    const pending = new Map();
    const sockets = new WebSocketServer({noServer: true, maxPayload: sizes[1], perMessageDeflate: false});
    const allowed = req => req.socket.remoteAddress === host &&
        req.headers.host === host + ':' + server.address().port && req.headers.origin === undefined;

    const server = http.createServer({requestTimeout: 5000, headersTimeout: 5000}, async (req, res) => {
        function reply(status, content, type = 'application/json; charset=utf-8') {
            const body = Buffer.isBuffer(content) ? content : Buffer.from(JSON.stringify(content));
            res.writeHead(status, {
                'Content-Type': type, 'Content-Length': body.length,
                'Cache-Control': 'no-store', Connection: 'close',
            });
            res.end(body);
        }
        try {
            if (!allowed(req)) return reply(403, {});
            const now = Date.now();
            for (const [key, entry] of pending) if (entry.until <= now) pending.delete(key);
            if (req.method === 'GET' && req.url.startsWith('/binary/')) {
                const key = req.url.slice('/binary/'.length);
                const entry = pending.get(key);
                if (!entry) return reply(404, {});
                pending.delete(key);
                return reply(200, entry.body, 'application/octet-stream');
            }
            if (req.method !== 'POST' || !['/text', '/binary'].includes(req.url)) return reply(404, {});
            let length = 0;
            const parts = [];
            for await (const part of req) {
                length += part.length;
                if (length > maxBody) {
                    req.destroy();
                    return;
                }
                parts.push(part);
            }
            const body = Buffer.concat(parts);
            if (req.url === '/binary') {
                if (!sizes.includes(body.length) || req.headers['content-type'] !== 'application/octet-stream') return reply(400, {});
                if (pending.size >= 16) return reply(429, {});
                const key = randomUUID();
                pending.set(key, {body, until: now + 20000});
                return reply(200, {key});
            }
            const {value} = JSON.parse(new TextDecoder('utf-8', {fatal: true}).decode(body));
            if (typeof value !== 'string' || !sizes.includes(Buffer.byteLength(value))) return reply(400, {});
            return reply(200, {value});
        } catch {
            if (!res.headersSent && !res.destroyed) reply(400, {});
        }
    });
    server.maxConnections = 16;
    server.setTimeout(6000, socket => socket.destroy());
    server.on('upgrade', (req, socket, head) => {
        // Aceita a raiz para runners que enviam somente o host à função de conexão.
        if (!allowed(req) || !['/', '/ws'].includes(req.url)) return socket.destroy();
        sockets.handleUpgrade(req, socket, head, client => {
            client.on('error', () => client.terminate());
            client.on('message', (body, binary) => {
                if (!sizes.includes(body.length)) {
                    client.close(1008);
                    return;
                }
                client.send(body, {binary});
            });
        });
    });
    return {
        listen(port = 8789) {
            return new Promise((resolve, reject) => {
                server.once('error', reject);
                server.listen(port, host, () => {
                    server.off('error', reject);
                    resolve(server.address());
                });
            });
        },
        close() {
            for (const socket of sockets.clients) socket.terminate();
            sockets.close();
            server.closeAllConnections();
            return new Promise(resolve => server.close(resolve));
        },
    };
}

if (require.main === module) {
    Promise.resolve().then(() => createEchoServer().listen()).then(({port}) => {
        console.log('Eco local em 127.0.0.1:' + port);
    }).catch(() => {
        console.error('Não foi possível iniciar o eco local. Confira AUTOMATION0_ENV e a porta 8789.');
        process.exitCode = 1;
    });
}

module.exports = {createEchoServer};
