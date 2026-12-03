'use strict';

function createSessionStore(now, limit) {
    const sessions = new Map();
    return {
        get(key) {
            const session = sessions.get(key);
            return session?.until > now() ? session : undefined;
        },
        active(key) {
            const session = sessions.get(key);
            return Boolean(session && !session.revoked && session.until > now());
        },
        put(key, session) {
            if (!sessions.has(key) && sessions.size >= limit) return false;
            sessions.set(key, session);
            return true;
        },
        sweep() {
            const time = now();
            for (const [key, session] of sessions) {
                if (session.until <= time) sessions.delete(key);
            }
        },
    };
}

module.exports = {createSessionStore};
