'use strict';
// Executa a rotina GML de escrita no subconjunto JS, com filesystem/buffer em memória.
// Verifica decisões de recuperação; não comprova atomicidade do filesystem ou do GameMaker.
const {test}=require('node:test');const assert=require('node:assert/strict');
const fs=require('node:fs');const path=require('node:path');
const source=fs.readFileSync(path.join(__dirname,'../scripts/scr_json_file/scr_json_file.gml'),'utf8');
const writer=source.slice(source.indexOf('function json_file_write'),source.indexOf('// Apaga principal'));
const reader=source.slice(source.indexOf('function json_file_read(_path)'),source.indexOf('function json_file_read_exact'));
function fixture(initial,fail={}){
    const files=new Map(Object.entries(initial));const buffers=new Map();let next=0;
    const file_exists=p=>files.has(p);
    const file_delete=p=>fail.delete===p?false:files.delete(p);
    const file_rename=(from,to)=>{if(fail.rename===from||!files.has(from)||files.has(to))return false;files.set(to,fail.corruptInstall===from?'!':files.get(from));files.delete(from);return true;};
    const json_file_read_text=p=>files.get(p);
    const json_file_read_exact=p=>{try{const d=JSON.parse(files.get(p));return d&&typeof d==='object'&&!Array.isArray(d)?d:undefined;}catch{return undefined;}};
    const buffer_create=()=>{const id=next++;buffers.set(id,'');return id;};
    const buffer_write=(id,kind,text)=>buffers.set(id,text);
    const buffer_save=(id,p)=>files.set(p,fail.corruptTemp?'!':buffers.get(id));
    const buffer_delete=id=>buffers.delete(id);
    const names={file_exists,file_delete,file_rename,json_file_read_text,json_file_read_exact,buffer_create,buffer_write,buffer_save,buffer_delete,buffer_exists:id=>buffers.has(id),buffer_fixed:0,buffer_string:0,json_stringify:JSON.stringify,string_byte_length:s=>Buffer.byteLength(s)};
    const api=new Function(...Object.keys(names),`${writer}\n${reader}\nreturn {write:json_file_write,read:json_file_read};`)(...Object.values(names));
    return {...api,files,buffers};
}
test('escrita mantém principal anterior no backup',()=>{const f=fixture({'save.json':'{"day":1}','save.json.bak':'{"day":0}'});assert.equal(f.write('save.json',{day:2}),true);assert.deepEqual(f.read('save.json'),{day:2});assert.equal(f.files.get('save.json.bak'),'{"day":1}');assert.equal(f.buffers.size,0);assert.equal(f.files.has('save.json.tmp'),false);});
test('falha de instalação restaura a última versão íntegra',()=>{const f=fixture({'save.json':'{"day":1}'},{rename:'save.json.tmp'});assert.equal(f.write('save.json',{day:2}),false);assert.deepEqual(f.read('save.json'),{day:1});assert.equal(f.buffers.size,0);});
test('temporário inválido não substitui principal nem backup',()=>{const f=fixture({'save.json':'{"day":1}','save.json.bak':'{"day":0}'},{corruptTemp:true});assert.equal(f.write('save.json',{day:2}),false);assert.equal(f.files.get('save.json'),'{"day":1}');assert.equal(f.files.get('save.json.bak'),'{"day":0}');});
test('perfil corrompido com backup válido não perde recuperação numa falha de escrita',()=>{const f=fixture({'profile.json':'!','profile.json.bak':'{"day":1}'},{rename:'profile.json.tmp'});assert.equal(f.write('profile.json',{day:2}),false);assert.deepEqual(f.read('profile.json'),{day:1});});
test('falha ao apagar backup não apaga principal',()=>{const f=fixture({'save.json':'{"day":1}','save.json.bak':'{"day":0}'},{delete:'save.json.bak'});assert.equal(f.write('save.json',{day:2}),false);assert.deepEqual(f.read('save.json'),{day:1});});

test('primeiro save corrompido na instalação deixa o slot vazio', () => {
    const f = fixture({}, {corruptInstall: 'save.json.tmp'});
    assert.equal(f.write('save.json', {day: 1}), false);
    assert.equal(f.files.size, 0);
    assert.equal(f.buffers.size, 0);
});
