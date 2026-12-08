'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const {spawn} = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const launcher = path.join(__dirname, 'host_launcher.cjs');
const wait = (ms) => new Promise(resolve => setTimeout(resolve, ms));

async function until(check, ms = 8000) {
    const end = Date.now() + ms;
    while (Date.now() < end) {
        const value = check();
        if (value) return value;
        await wait(50);
    }
    return undefined;
}

function start(env) {
    const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'a0-launcher-'));
    const statePath = path.join(folder, 'online_host.json');
    const alivePath = path.join(folder, 'online_alive.txt');
    fs.writeFileSync(alivePath, '1');
    const child = spawn(process.execPath, [launcher, statePath, alivePath], {
        env: {...process.env, ...env}, stdio: 'ignore'});
    const exited = new Promise(resolve => child.on('exit', resolve));
    const readState = () => { try { return JSON.parse(fs.readFileSync(statePath, 'utf8')); } catch { return undefined; } };
    return {child, exited, statePath, alivePath, readState, folder};
}

test('lançador sobe o relay local e informa que não há cloudflared', async () => {
    const run = start({AUTOMATION0_LAB_PORT: '18791', AUTOMATION0_CLOUDFLARED: path.join(os.tmpdir(), 'nao-existe-a0')});
    try {
        const ready = await until(() => { const s = run.readState(); return s?.state === 'ready' ? s : undefined; });
        assert.ok(ready);
        assert.match(ready.key, /^[0-9a-f]{32}$/);
        assert.equal(ready.tunnel, '');
        assert.equal(ready.tunnel_note, 'sem_cloudflared');
        const reply = await fetch('http://127.0.0.1:18791/lab/register', {method: 'POST',
            headers: {'content-type': 'application/json'}, body: JSON.stringify({name: 'Teste'})});
        assert.equal(reply.status, 200);
    } finally { run.child.kill(); await run.exited; }
});

test('lançador lê o endereço do túnel impresso pelo cloudflared', async () => {
    const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'a0-fake-'));
    const fake = path.join(folder, 'fake.cjs');
    fs.writeFileSync(fake, "console.error('INF +---- https://abc-def-1.trycloudflare.com ----+');setInterval(()=>{},1000);");
    const wrapper = path.join(folder, process.platform === 'win32' ? 'fake.cmd' : 'fake.sh');
    fs.writeFileSync(wrapper, process.platform === 'win32' ? `@"${process.execPath}" "${fake}"\r\n` : `#!/bin/sh\nexec "${process.execPath}" "${fake}"\n`, {mode: 0o755});
    const run = start({AUTOMATION0_LAB_PORT: '18792', AUTOMATION0_CLOUDFLARED: wrapper});
    try {
        const ready = await until(() => { const s = run.readState(); return s?.state === 'ready' ? s : undefined; });
        assert.ok(ready);
        assert.equal(ready.tunnel, 'abc-def-1.trycloudflare.com');
    } finally { run.child.kill(); await run.exited; }
});

test('lançador se encerra quando o jogo para de dar sinal de vida', async () => {
    const run = start({AUTOMATION0_LAB_PORT: '18793', AUTOMATION0_ALIVE_MS: '1500',
        AUTOMATION0_CLOUDFLARED: path.join(os.tmpdir(), 'nao-existe-a0')});
    const code = await Promise.race([run.exited, wait(10000).then(() => 'preso')]);
    if (code === 'preso') run.child.kill();
    assert.notEqual(code, 'preso');
});

test('segundo lançador na mesma porta avisa que o servidor já está aberto', async () => {
    const first = start({AUTOMATION0_LAB_PORT: '18794', AUTOMATION0_CLOUDFLARED: path.join(os.tmpdir(), 'nao-existe-a0')});
    try {
        await until(() => first.readState()?.state === 'ready');
        const second = start({AUTOMATION0_LAB_PORT: '18794'});
        const state = await until(() => second.readState()?.reason === 'servidor_ja_aberto' ? second.readState() : undefined);
        assert.ok(state);
        assert.equal(state.state, 'ready');
        assert.equal(state.key, '');
        second.child.kill();
    } finally { first.child.kill(); await first.exited; }
});
