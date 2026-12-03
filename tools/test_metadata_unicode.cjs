'use strict';
// Compara o catálogo e as faixas estáticas da migration com as regras JS.
// Não executa SQL, nem substitui os testes PostgreSQL do laboratório.
const {test}=require('node:test');const assert=require('node:assert/strict');
const fs=require('node:fs');const path=require('node:path');
const {validName}=require('../online/private_beta.cjs');
const sql=fs.readFileSync(path.join(__dirname,'../online/migrations/001_metadata.sql'),'utf8');
const range=sql.match(/IF _cp BETWEEN[\s\S]*? THEN RETURN false; END IF;/)?.[0];
const records=sql.slice(sql.indexOf('INSERT INTO automation0.emoji_zwj_sequences(sequence) VALUES'),sql.indexOf('CREATE FUNCTION automation0.valid_display_name'));
const sequences=[...records.matchAll(/\('([^']+)'\)/g)].map(m=>m[1]);
test('catálogo SQL ZWJ: entradas distintas, RGI válidas e aceitas pelo JS',()=>{
    assert.ok(sequences.length>1000);assert.equal(new Set(sequences).size,sequences.length);
    for(const sequence of sequences){assert.match(sequence,/^\p{RGI_Emoji_ZWJ_Sequence}$/v);assert.ok(validName(sequence));assert.ok(Array.from(sequence).length<=10);}
});
test('faixas SQL de controles Unicode correspondem ao Node em todos os pontos de código válidos',()=>{
    assert.ok(range);
    const ranges=[...range.matchAll(/_cp BETWEEN (\d+) AND (\d+)|_cp=(\d+)/g)].map(m=>m[3]?[Number(m[3]),Number(m[3])]:[Number(m[1]),Number(m[2])]);
    for(let cp=1;cp<=0x10ffff;cp++){
        if(cp>=0xd800&&cp<=0xdfff)continue; // PostgreSQL UTF-8 não representa substitutos isolados.
        const blocked=ranges.some(([a,b])=>cp>=a&&cp<=b);
        const expected=/[\p{Cc}\p{Cf}]/u.test(String.fromCodePoint(cp));
        if(blocked!==expected)assert.fail(`Divergência Unicode U+${cp.toString(16).toUpperCase()}`);
    }
});
