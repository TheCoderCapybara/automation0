'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {copyOnline, updateProject, listFiles} = require('./prepare_included_files.cjs');

test('copia o servidor online e registra os arquivos no .yyp sem duplicar', () => {
    const root = fs.mkdtempSync(path.join(os.tmpdir(), 'a0-prepare-'));
    const real = path.resolve(__dirname, '..');
    fs.cpSync(path.join(real, 'online'), path.join(root, 'online'), {recursive: true,
        filter: source => !source.includes(`${path.sep}node_modules${path.sep}`) || source.includes(`${path.sep}ws${path.sep}`) || source.endsWith(`${path.sep}ws`)});
    fs.writeFileSync(path.join(root, 'Automation0.yyp'), '{\n  "ForcedPrefabProjectReferences":[],\n  "IncludedFiles":[],\n  "isEcma":false,\n}\n');
    copyOnline(root);
    fs.writeFileSync(path.join(root, 'datafiles', 'node.exe'), 'x');
    const files = listFiles(path.join(root, 'datafiles'));
    assert.ok(files.includes('online/host_launcher.cjs'));
    assert.ok(files.includes('online/src/relay.cjs'));
    assert.ok(files.includes('online/node_modules/ws/package.json'));
    assert.ok(!files.some(file => file.endsWith('.test.cjs')));
    const first = updateProject(root);
    const text1 = fs.readFileSync(path.join(root, 'Automation0.yyp'), 'utf8');
    const second = updateProject(root);
    const text2 = fs.readFileSync(path.join(root, 'Automation0.yyp'), 'utf8');
    assert.equal(first, files.length);
    assert.equal(second, first);
    assert.equal(text1, text2);
    assert.match(text1, /"%Name":"node.exe","CopyToMask":-1,"filePath":"datafiles"/);
    assert.match(text1, /"filePath":"datafiles\/online\/src"/);
    assert.match(text1, /"isEcma":false/);
});
