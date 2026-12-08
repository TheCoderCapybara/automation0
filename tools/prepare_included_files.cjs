'use strict';
// Prepara os Included Files do jogo: servidor online, Node.js e cloudflared na pasta datafiles/.
// Rode uma vez antes de gerar o instalador:  node tools/prepare_included_files.cjs
// Os binários ficam fora do Git (datafiles/ está no .gitignore); este script os baixa e confere os hashes.
const crypto = require('node:crypto');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {execFileSync} = require('node:child_process');

const ROOT = path.resolve(__dirname, '..');
const CLOUDFLARED_TAG = '2026.12.0';
const CLOUDFLARED_SHA256 = 'd0e5ea55d46d0d28e5b55029f5a960b08751594634eb75e43652aeeb0082bcba';
const CLOUDFLARED_URL = `https://github.com/cloudflare/cloudflared/releases/download/${CLOUDFLARED_TAG}/cloudflared-windows-amd64.exe`;
const NODE_INDEX = 'https://nodejs.org/dist/latest-v22.x/';

const sha256 = (buffer) => crypto.createHash('sha256').update(buffer).digest('hex');

async function download(url) {
    const reply = await fetch(url);
    if (!reply.ok) throw Error(`Falha ao baixar ${url}: HTTP ${reply.status}`);
    return Buffer.from(await reply.arrayBuffer());
}

// Copia o servidor online (sem testes) e o pacote ws para datafiles/online
function copyOnline(root = ROOT) {
    const from = path.join(root, 'online');
    const to = path.join(root, 'datafiles', 'online');
    fs.rmSync(to, {recursive: true, force: true});
    fs.mkdirSync(path.join(to, 'src'), {recursive: true});
    for (const name of ['host_launcher.cjs', 'lab_server.cjs', 'package.json']) fs.copyFileSync(path.join(from, name), path.join(to, name));
    for (const name of fs.readdirSync(path.join(from, 'src'))) {
        if (name.endsWith('.cjs')) fs.copyFileSync(path.join(from, 'src', name), path.join(to, 'src', name));
    }
    const ws = path.join(from, 'node_modules', 'ws');
    if (!fs.existsSync(ws)) throw Error('Rode "npm --prefix online install" antes: falta online/node_modules/ws.');
    fs.cpSync(ws, path.join(to, 'node_modules', 'ws'), {recursive: true});
}

async function fetchCloudflared(root = ROOT) {
    const target = path.join(root, 'datafiles', 'cloudflared.exe');
    if (fs.existsSync(target) && sha256(fs.readFileSync(target)) === CLOUDFLARED_SHA256) return;
    const data = await download(CLOUDFLARED_URL);
    if (sha256(data) !== CLOUDFLARED_SHA256) throw Error('Hash do cloudflared não confere; arquivo descartado.');
    fs.writeFileSync(target, data);
}

async function fetchNode(root = ROOT) {
    const target = path.join(root, 'datafiles', 'node.exe');
    if (fs.existsSync(target)) return;
    const sums = (await download(NODE_INDEX + 'SHASUMS256.txt')).toString('utf8');
    const line = sums.split('\n').find(text => /node-v22\.[0-9.]+-win-x64\.zip$/.test(text.trim()));
    if (!line) throw Error('Não achei o zip do Node 22 para Windows na lista oficial.');
    const [hash, zipName] = line.trim().split(/\s+/);
    const zip = await download(NODE_INDEX + zipName);
    if (sha256(zip) !== hash) throw Error('Hash do Node não confere; arquivo descartado.');
    const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'a0-node-'));
    const zipPath = path.join(temp, zipName);
    fs.writeFileSync(zipPath, zip);
    // O tar do Windows 10 ou maior também abre arquivos zip
    execFileSync('tar', ['-xf', zipPath, '-C', temp, zipName.replace('.zip', '/node.exe')]);
    fs.copyFileSync(path.join(temp, zipName.replace('.zip', ''), 'node.exe'), target);
    fs.rmSync(temp, {recursive: true, force: true});
}

function listFiles(folder, base = folder) {
    const found = [];
    for (const entry of fs.readdirSync(folder, {withFileTypes: true})) {
        const full = path.join(folder, entry.name);
        if (entry.isDirectory()) found.push(...listFiles(full, base));
        else found.push(path.relative(base, full).split(path.sep).join('/'));
    }
    return found.sort();
}

// Regrava a lista IncludedFiles do .yyp com tudo o que está em datafiles/
function updateProject(root = ROOT) {
    const yypPath = path.join(root, 'Automation0.yyp');
    const text = fs.readFileSync(yypPath, 'utf8');
    const entries = listFiles(path.join(root, 'datafiles')).map(file => {
        const folder = path.posix.dirname(file);
        const name = path.posix.basename(file);
        const filePath = folder === '.' ? 'datafiles' : `datafiles/${folder}`;
        return `    {"$GMIncludedFile":"","%Name":"${name}","CopyToMask":-1,"filePath":"${filePath}","name":"${name}","resourceType":"GMIncludedFile","resourceVersion":"2.0",},\n`;
    });
    const pattern = /"IncludedFiles":\[[\s\S]*?\n?\s*\],?\n/;
    if (!pattern.test(text)) throw Error('Não encontrei IncludedFiles no .yyp.');
    const next = text.replace(pattern, `"IncludedFiles":[\n${entries.join('')}  ],\n`);
    fs.writeFileSync(yypPath, next);
    return entries.length;
}

async function main() {
    fs.mkdirSync(path.join(ROOT, 'datafiles'), {recursive: true});
    copyOnline();
    console.log('Servidor online copiado.');
    await fetchCloudflared();
    console.log('cloudflared pronto.');
    await fetchNode();
    console.log('node.exe pronto.');
    console.log(`${updateProject()} arquivos registrados no Automation0.yyp. Abra o projeto na IDE e confira em Included Files.`);
}

module.exports = {copyOnline, updateProject, listFiles, sha256};
if (require.main === module) main().catch(error => { console.error(error.message); process.exitCode = 1; });
