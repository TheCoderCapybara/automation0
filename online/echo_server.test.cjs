'use strict';

const {test} = require('node:test');
const assert = require('node:assert/strict');
const {once} = require('node:events');
const WebSocket = require('ws');
const {createEchoServer} = require('./tools/echo_server.cjs');

test('servidor Gate 0 devolve texto e binário de 1 e 100 KiB em duas conexões', async t => {
    const server = createEchoServer({env: {AUTOMATION0_ENV: 'local'}});
    const {port} = await server.listen(0);
    t.after(() => server.close());
    const base = '127.0.0.1:' + port;
    for (let round = 0; round < 2; round++) {
        const socket = new WebSocket('ws://' + base + '/ws');
        try {
            await once(socket, 'open');
            for (const size of [1024, 102400]) {
                const value = 'á' + (round ? 'b' : 'a').repeat(size - 2);
                const binary = Buffer.from(Array.from({length: size}, (_, index) => (index * 31 + round * 13) % 256));
                for (const [data, isBinary] of [[value, false], [binary, true]]) {
                    socket.send(data, {binary: isBinary});
                    const [received, actualType] = await once(socket, 'message');
                    assert.equal(actualType, isBinary);
                    assert.deepEqual(received, Buffer.from(data));
                }
                const text = await fetch('http://' + base + '/text', {
                    method: 'POST',
                    headers: {'Content-Type': 'application/json'},
                    body: JSON.stringify({value}),
                });
                assert.equal(text.headers.get('connection'), 'close');
                assert.deepEqual(await text.json(), {value});
                const upload = await fetch('http://' + base + '/binary', {
                    method: 'POST',
                    headers: {'Content-Type': 'application/octet-stream'},
                    body: binary,
                });
                assert.equal(upload.status, 200);
                const {key} = await upload.json();
                const download = await fetch('http://' + base + '/binary/' + key);
                assert.equal(download.headers.get('content-type'), 'application/octet-stream');
                assert.deepEqual(Buffer.from(await download.arrayBuffer()), binary);
                const replay = await fetch('http://' + base + '/binary/' + key);
                assert.equal(replay.status, 404);
                await replay.text();
            }
        } finally {
            socket.close();
            await once(socket, 'close');
        }
    }
});
