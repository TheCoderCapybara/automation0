'use strict';
// Lançador do anfitrião: o jogo abre este arquivo escondido ao criar uma sala online.
// Sobe o relay local, tenta abrir o túnel gratuito (cloudflared) e conta o resultado ao jogo num arquivo JSON.
// Uso: node host_launcher.cjs <arquivo-de-estado.json> <arquivo-de-batimento.txt>
// O jogo atualiza o arquivo de batimento enquanto está aberto; sem batimento por 30 s, tudo se encerra.
const {spawn} = require('node:child_process');
const {randomBytes} = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');

const statePath = process.argv[2];
const alivePath = process.argv[3];
if (!statePath || !alivePath) process.exit(2);

// Só o ambiente local é aceito; o relay não sobe fora dele
process.env.AUTOMATION0_ENV = 'local';
const port = Number(process.env.AUTOMATION0_LAB_PORT || 8788);
const key = randomBytes(16).toString('hex');
const aliveLimit = Number(process.env.AUTOMATION0_ALIVE_MS || 30000);
const tunnelLimit = Number(process.env.AUTOMATION0_TUNNEL_MS || 25000);

let tunnelProcess = null;
let lab = null;
let state = {state: 'starting', port, key: '', tunnel: '', tunnel_note: '', reason: ''};

// Grava o estado de forma atômica para o jogo nunca ler um arquivo pela metade
function publish(changes) {
    state = {...state, ...changes};
    const temp = statePath + '.tmp';
    fs.writeFileSync(temp, JSON.stringify(state));
    fs.renameSync(temp, statePath);
}

function shutdown(code = 0) {
    try { tunnelProcess?.kill(); } catch {}
    const done = () => process.exit(code);
    if (lab) lab.close().then(done, done); else done();
    setTimeout(done, 1500).unref();
}

// Procura o cloudflared no PATH e em pastas comuns ao lado do jogo
function cloudflaredCommand() {
    if (process.env.AUTOMATION0_CLOUDFLARED) return process.env.AUTOMATION0_CLOUDFLARED;
    const names = process.platform === 'win32' ? ['cloudflared.exe'] : ['cloudflared'];
    const folders = [path.dirname(process.argv[1]), path.join(path.dirname(process.argv[1]), '..'), 'C:\\Jogos'];
    for (const folder of folders) {
        for (const name of names) {
            const candidate = path.join(folder, name);
            if (fs.existsSync(candidate)) return candidate;
        }
    }
    return names[0];
}

function openTunnel() {
    let finished = false;
    const finish = (changes) => {
        if (finished) return;
        finished = true;
        publish({state: 'ready', ...changes});
    };
    try {
        tunnelProcess = spawn(cloudflaredCommand(), ['tunnel', '--no-autoupdate', '--url', `http://127.0.0.1:${port}`],
            {stdio: ['ignore', 'ignore', 'pipe'], windowsHide: true});
    } catch {
        finish({tunnel_note: 'sem_cloudflared'});
        return;
    }
    tunnelProcess.on('error', () => finish({tunnel_note: 'sem_cloudflared'}));
    tunnelProcess.on('exit', () => finish({tunnel_note: 'tunel_fechou'}));
    let text = '';
    tunnelProcess.stderr.on('data', (chunk) => {
        text = (text + chunk.toString()).slice(-4000);
        const found = /https:\/\/([a-z0-9-]+(?:\.[a-z0-9-]+)*\.trycloudflare\.com)/.exec(text);
        if (found) finish({tunnel: found[1]});
    });
    setTimeout(() => finish({tunnel_note: 'tunel_demorou'}), tunnelLimit).unref();
}

async function main() {
    const {createLab} = require('./lab_server.cjs');
    try {
        lab = createLab({tunnelKey: key, log: () => {}});
        await lab.listen(port);
    } catch (error) {
        // Porta ocupada: já existe um servidor aberto (por exemplo o manual); o jogo segue sem túnel automático
        lab = null;
        publish({state: error?.code === 'EADDRINUSE' ? 'ready' : 'error', key: '',
            reason: error?.code === 'EADDRINUSE' ? 'servidor_ja_aberto' : 'servidor_falhou'});
        if (error?.code !== 'EADDRINUSE') process.exit(1);
        return;
    }
    publish({key});
    openTunnel();
    // Sem batimento do jogo, encerra o túnel e o servidor
    const startedAt = Date.now();
    setInterval(() => {
        let last = startedAt;
        try { last = Math.max(last, fs.statSync(alivePath).mtimeMs); } catch {}
        if (Date.now() - last > aliveLimit) shutdown(0);
    }, 2000);
}

process.on('SIGTERM', () => shutdown(0));
process.on('SIGINT', () => shutdown(0));
main().catch(() => { publish({state: 'error', reason: 'servidor_falhou'}); process.exit(1); });
