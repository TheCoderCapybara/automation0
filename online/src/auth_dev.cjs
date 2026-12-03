'use strict';

const {createHash, randomBytes, randomUUID} = require('node:crypto');
const {assertLocal} = require('./config.cjs');
const {createSessionStore} = require('./store.cjs');
const {fail} = require('./security.cjs');

const digest = token => createHash('sha256').update(token).digest('hex');

function createDevAuth({now, env, bind}) {
    assertLocal(env, bind);
    const store = createSessionStore(now, 256);
    return {
        register(name, beta) {
            const account = randomUUID();
            const token = randomBytes(32).toString('hex');
            const profile = beta.register(account, name);
            if (!store.put(digest(token), {account, until: now() + 3600000})) fail(429);
            return {account, token, ...profile};
        },
        authenticate(header) {
            if (typeof header !== 'string' || !/^Bearer [a-f0-9]{64}$/.test(header)) fail(401);
            const key = digest(header.slice(7));
            const session = store.get(key);
            if (!session || session.revoked) fail(401);
            return {key, account: session.account};
        },
        active: store.active,
        revoke(key) {
            const session = store.get(key);
            if (session) session.revoked = true;
        },
        sweep: store.sweep,
    };
}

module.exports = {createDevAuth};
