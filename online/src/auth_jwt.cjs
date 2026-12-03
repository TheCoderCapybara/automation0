'use strict';

const {createHash, createPublicKey, verify} = require('node:crypto');
const {createSessionStore} = require('./store.cjs');
const {fail} = require('./security.cjs');

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const MAX_LIFETIME = 3600;

function keyring(jwks) {
    if (!Array.isArray(jwks?.keys) || jwks.keys.length < 1 || jwks.keys.length > 16) throw Error('JWKS inválido');
    const keys = new Map();
    for (const jwk of jwks.keys) {
        const alg = jwk?.kty === 'EC' && jwk.crv === 'P-256' ? 'ES256' :
            jwk?.kty === 'RSA' ? 'RS256' : undefined;
        if (!alg || (jwk.alg && jwk.alg !== alg) || (jwk.use && jwk.use !== 'sig') ||
            jwk.d !== undefined || typeof jwk.kid !== 'string' || !jwk.kid ||
            jwk.kid.length > 128 || keys.has(jwk.kid)) throw Error('chave pública inválida');
        const key = createPublicKey({key: jwk, format: 'jwk'});
        if (alg === 'RS256' && key.asymmetricKeyDetails.modulusLength < 2048) throw Error('chave RSA insuficiente');
        keys.set(jwk.kid, {alg, key: alg === 'ES256' ? {key, dsaEncoding: 'ieee-p1363'} : key});
    }
    return keys;
}

function createJwtAuth({issuer, jwks, now}) {
    const url = new URL(issuer);
    if (url.protocol !== 'https:' || url.username || url.password || url.search || url.hash ||
        url.pathname !== '/auth/v1' || url.href !== issuer) throw Error('emissor JWT inválido');
    const keys = keyring(jwks);
    const store = createSessionStore(now, 2048);

    function authenticate(header) {
        try {
            if (typeof header !== 'string' || header.length > 6144 ||
                !/^Bearer [\w-]+\.[\w-]+\.[\w-]+$/.test(header)) fail(401);
            const token = header.slice(7);
            const [encodedHeader, encodedClaims, encodedSignature] = token.split('.');
            const meta = JSON.parse(Buffer.from(encodedHeader, 'base64url'));
            const chosen = keys.get(meta.kid);
            const signature = Buffer.from(encodedSignature, 'base64url');
            if (!chosen || meta.alg !== chosen.alg || meta.crit !== undefined ||
                signature.toString('base64url') !== encodedSignature ||
                !verify('sha256', Buffer.from(encodedHeader + '.' + encodedClaims), chosen.key, signature)) fail(401);
            const claims = JSON.parse(Buffer.from(encodedClaims, 'base64url'));
            const time = Math.floor(now() / 1000);
            if (claims.iss !== issuer || claims.aud !== 'authenticated' || claims.role !== 'authenticated' ||
                claims.is_anonymous !== false || typeof claims.sub !== 'string' || !uuid.test(claims.sub) ||
                typeof claims.session_id !== 'string' || !uuid.test(claims.session_id) ||
                !Number.isSafeInteger(claims.iat) || !Number.isSafeInteger(claims.exp) ||
                claims.iat > time || claims.exp <= time || claims.exp - claims.iat > MAX_LIFETIME ||
                (claims.nbf !== undefined && (!Number.isSafeInteger(claims.nbf) || claims.nbf > time))) fail(401);
            const key = createHash('sha256').update(claims.sub + ':' + claims.session_id).digest('hex');
            const previous = store.get(key);
            if (previous?.revoked) fail(401);
            const until = Math.max(previous?.until ?? 0, claims.exp * 1000);
            if (!store.put(key, {until})) fail(429);
            return {key, account: claims.sub};
        } catch (error) {
            fail(error?.status === 429 ? 429 : 401);
        }
    }

    return {
        authenticate,
        active: store.active,
        revoke(key) {
            return store.put(key, {revoked: true, until: now() + MAX_LIFETIME * 1000});
        },
        sweep: store.sweep,
    };
}

module.exports = {createJwtAuth};
