'use strict';

const {test} = require('node:test');
const assert = require('node:assert/strict');
const {generateKeyPairSync, sign, randomUUID} = require('node:crypto');
const {spawnSync} = require('node:child_process');
const path = require('node:path');
const {createServer} = require('./src/http_api.cjs');

const issuer = 'https://issuer.example.invalid/auth/v1';
const {publicKey, privateKey} = generateKeyPairSync('ec', {namedCurve: 'prime256v1'});
const jwk = {...publicKey.export({format: 'jwk'}), kid: 'fixture', alg: 'ES256'};
const env = {
    NODE_ENV: 'production',
    AUTOMATION0_AUTH: 'jwt',
    AUTOMATION0_JWT_ISSUER: issuer,
    AUTOMATION0_JWT_JWKS: JSON.stringify({keys: [jwk]}),
};
const start = 1700000000;
const encode = data => Buffer.from(JSON.stringify(data)).toString('base64url');

function identity(changes = {}, meta = {}) {
    const claims = {
        sub: randomUUID(), session_id: randomUUID(), iss: issuer,
        aud: 'authenticated', role: 'authenticated', is_anonymous: false,
        iat: start, exp: start + 900, ...changes,
    };
    const content = encode({kid: 'fixture', alg: 'ES256', ...meta}) + '.' + encode(claims);
    const signature = sign('sha256', Buffer.from(content), {key: privateKey, dsaEncoding: 'ieee-p1363'});
    return {id: claims.sub, session: claims.session_id, token: content + '.' + signature.toString('base64url')};
}

async function fixture(t) {
    let now = start * 1000;
    const api = createServer({env, clock: () => now});
    const {port} = await api.listen(0);
    t.after(() => api.close());
    async function request(route, body, user, status = 200) {
        const response = await fetch(`http://127.0.0.1:${port}` + route, {
            method: 'POST',
            headers: {'Content-Type': 'application/json', Authorization: 'Bearer ' + user.token},
            body: JSON.stringify(body),
        });
        const result = await response.json();
        assert.equal(response.status, status, route);
        return result;
    }
    return {request, advance: ms => { now += ms; }};
}

test('processo falha com auth dev em produção, Railway ou bind externo', () => {
    for (const settings of [
        {AUTOMATION0_ENV: 'local', AUTOMATION0_AUTH: 'dev', NODE_ENV: 'production'},
        {AUTOMATION0_ENV: 'local', AUTOMATION0_AUTH: 'dev', RAILWAY_PROJECT_ID: 'fixture'},
    ]) {
        const cli = path.join(__dirname, 'src/http_api.cjs');
        const result = spawnSync(process.execPath, [cli], {
            env: {...process.env, ...settings}, encoding: 'utf8', timeout: 3000,
        });
        assert.equal(result.status, 1, result.stderr);
    }
    assert.throws(() => createServer({env: {AUTOMATION0_ENV: 'local'}, bind: '0.0.0.0'}));
});

test('JWT assinado valida as claims e mantém auth dev e arena fechadas em modo JWT', async t => {
    const {request, advance} = await fixture(t);
    const user = identity();
    assert.deepEqual(Object.keys(await request('/account/profile', {name: 'Teste'}, user)).sort(), ['code', 'name']);
    assert.equal((await request('/room/create', {max: 4}, user)).host, user.id);
    for (const changes of [
        {iss: 'https://other.example.invalid/auth/v1'}, {aud: 'anon'}, {role: 'service_role'},
        {exp: start}, {exp: start + 3601}, {nbf: start + 60}, {is_anonymous: true}, {session_id: 'invalid'},
    ]) {
        await request('/account/profile', {name: 'Fixture'}, identity(changes), 401);
    }
    for (const meta of [{alg: 'none'}, {alg: 'HS256'}, {kid: 'other'}]) {
        await request('/account/profile', {name: 'Fixture'}, identity({}, meta), 401);
    }
    const parts = user.token.split('.');
    parts[2] = 'A'.repeat(86);
    await request('/account/profile', {name: 'Fixture'}, {token: parts.join('.')}, 401);
    await request('/lab/register', {name: 'Fixture'}, {token: 'a'.repeat(64)}, 401);
    await request('/lab/movement/create', {}, user, 404);
    await request('/session/logout', {}, user);
    await request('/room/create', {max: 4}, identity({sub: user.id, session_id: user.session}), 401);
    advance(900000);
    await request('/account/profile', {name: 'Fixture'}, user, 401);
});

test('50 salas simultâneas com 200 jogadores, entrega isolada, ACK e tickets de uso único', async t => {
    const {request, advance} = await fixture(t);
    const rooms = [];
    async function register() {
        const user = identity();
        const {code} = await request('/account/profile', {name: 'Jogador'}, user);
        return {...user, code};
    }
    async function connect(room, user) {
        const {ticket} = await request('/relay/ticket', {room}, user);
        const {channel} = await request('/relay/connect', {room, ticket}, user);
        return {...user, channel, ticket};
    }
    for (let index = 0; index < 50; index++) {
        const user = await register();
        const {id: room} = await request('/room/create', {max: 4}, user);
        const host = await connect(room, user);
        const clients = [];
        for (let seat = 0; seat < 3; seat++) {
            const peer = await register();
            await request('/friends/request', {code: peer.code}, host);
            await request('/friends/accept', {account: host.id}, peer);
            await request('/room/invite', {room, account: peer.id}, host);
            await request('/room/join', {room}, peer);
            clients.push(await connect(room, peer));
        }
        rooms.push({room, host, clients});
        advance(30);
    }
    for (const {room, host, clients} of rooms) {
        for (const client of clients) {
            await request('/relay/send', {channel: client.channel, seq: 1, type: 'INPUT', payload: {x: 1, y: 0}}, client);
        }
        const {events, connected} = await request('/relay/poll', {channel: host.channel, ack: 0}, host);
        assert.equal(connected.length, 4);
        assert.deepEqual(events.map(event => event.from), clients.map(client => client.id));
        assert.ok(events.every(event => event.room === room && event.type === 'INPUT'));
        assert.equal((await request('/relay/poll', {channel: host.channel, ack: 3}, host)).events.length, 0);
        const players = connected.map((id, x) => ({id, x, y: 0}));
        await request('/relay/send', {channel: host.channel, seq: 1, type: 'STATE', payload: {players}}, host);
        for (const client of clients) {
            const result = await request('/relay/poll', {channel: client.channel, ack: 0}, client);
            assert.deepEqual(result.events.map(event => event.payload.players), [players]);
        }
    }
    const {room, clients: [first, other]} = rooms[0];
    await request('/relay/disconnect', {channel: first.channel}, first);
    await request('/relay/disconnect', {channel: other.channel}, other);
    await request('/relay/connect', {room, ticket: first.ticket}, first, 400);
    const {ticket} = await request('/relay/ticket', {room}, first);
    await request('/relay/ticket', {room}, other);
    await request('/relay/connect', {room, ticket}, other, 400);
    await request('/relay/connect', {room, ticket: 'invalid'}, first, 400);
    await request('/relay/connect', {room, ticket}, first);
});
