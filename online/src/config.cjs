'use strict';

function assertLocal(env, bind) {
    if (bind !== '127.0.0.1' || env.AUTOMATION0_ENV !== 'local' ||
        env.NODE_ENV?.toLowerCase() === 'production' ||
        Object.keys(env).some(name => /^RAILWAY_/i.test(name))) {
        throw Error('ambiente de desenvolvimento local obrigatório');
    }
}

function readConfig(env, bind) {
    if (bind !== '127.0.0.1') throw Error('bind loopback obrigatório');
    const mode = env.AUTOMATION0_AUTH ?? 'dev';
    if (mode === 'dev') {
        assertLocal(env, bind);
        return {dev: true};
    }
    if (mode !== 'jwt') throw Error('modo de autenticação inválido');
    return {
        dev: false,
        issuer: env.AUTOMATION0_JWT_ISSUER,
        jwks: JSON.parse(env.AUTOMATION0_JWT_JWKS ?? 'null'),
    };
}

module.exports = {assertLocal, readConfig};
