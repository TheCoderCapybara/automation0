"""Verificação conservadora de proveniência; nunca modifica um sprite.
O registro só é inicializado se não existir e o ZIP da base for fornecido.
Sem evidência individual de autoria do agente, classifica como dono/protegido.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
REGISTRY = ROOT / 'docs/sprite_provenance.json'

def digest(data):
    return hashlib.sha256(data).hexdigest()

def manifest():
    result = {}
    for directory in sorted((ROOT/'sprites').iterdir()):
        if not directory.is_dir() or directory.name == '_backup':
            continue
        yy = directory / (directory.name + '.yy')
        if not yy.is_file():
            # Preserva também arquivos órfãos herdados, sem apagar ou promover a recurso.
            files = {p.relative_to(directory).as_posix(): digest(p.read_bytes()) for p in sorted(directory.rglob('*')) if p.is_file()}
            result[directory.name] = {'sha256':None,'yy_sha256':None,'frames':[],'files':files,'dimensions':None,'orphan':True}
            continue
        meta = json.loads(re.sub(r',\s*([}\]])', r'\1', yy.read_text(encoding='utf-8-sig')))
        frame_hash = hashlib.sha256()
        frames = []
        for frame in meta['frames']:
            name = frame['name'] + '.png'
            content = (directory/name).read_bytes()
            encoded = name.encode('utf8')
            frame_hash.update(len(encoded).to_bytes(8,'big') + encoded + len(content).to_bytes(8,'big') + content)
            frames.append(name)
        files = {p.relative_to(directory).as_posix(): digest(p.read_bytes()) for p in sorted(directory.rglob('*')) if p.is_file()}
        result[directory.name] = {'sha256': frame_hash.hexdigest(), 'yy_sha256': files[yy.name], 'frames': frames,
            'files': files, 'dimensions': [meta['width'],meta['height']]}
    return result

def initialize(base):
    if REGISTRY.exists():
        raise ValueError('Registro existente: não será sobrescrito.')
    actual = manifest()
    with zipfile.ZipFile(base) as archive:
        baseline = {n: digest(archive.read(n)) for n in archive.namelist() if n.startswith('sprites/') and not n.endswith('/')}
        base_ref = archive.comment.decode('ascii')
        if not re.fullmatch(r'[0-9a-f]{40}',base_ref):
            raise ValueError('ZIP sem identificação Git verificável.')
    current = {f'sprites/{name}/{rel}': value for name, record in actual.items() for rel,value in record['files'].items()}
    if any(baseline.get(path)!=value for path,value in current.items()):
        raise ValueError('Sprite atual não coincide com o snapshot; não reclassificar.')
    removed = sorted(set(baseline)-set(current))
    if any(not p.startswith(('sprites/spr_colhedora/','sprites/spr_pedreira/')) for p in removed):
        raise ValueError('Remoção não incluída na autorização anterior.')
    registry = {'algorithm':'sha256-frame-order-length-prefixed-v1','base_commit':base_ref,
        'archived_authorized_files':{p:baseline[p] for p in removed}, 'sprites':{}}
    for name,record in actual.items():
        registry['sprites'][name] = {'origem':'dono','status':'protegido','evidencia':'Snapshot original; autoria individual do agente não comprovada.', **record}
    REGISTRY.write_text(json.dumps(registry,indent=2,ensure_ascii=False)+'\n',encoding='utf8')

def verify():
    registry = json.loads(REGISTRY.read_text(encoding='utf8'))
    actual = manifest()
    expected = registry['sprites']
    errors = []
    if set(actual)!=set(expected):
        errors.append('Conjunto de recursos diverge do registro; revisar sem reclassificar automaticamente.')
    for name in set(actual)&set(expected):
        for field,value in actual[name].items():
            if expected[name].get(field)!=value:
                errors.append(f'{name}: alteração em {field}')
    if errors:
        print('\n'.join(errors)); return 1
    counts = {kind:sum(r['origem']==kind for r in expected.values()) for kind in ('dono','ia')}
    print(f"{sum(not r.get('orphan',False) for r in actual.values())} sprites e {sum(r.get('orphan',False) for r in actual.values())} diretório(s) órfão(s) verificado(s); {counts['dono']} protegidos, {counts['ia']} classificados IA; {sum(len(r['files']) for r in actual.values())} arquivos íntegros; {sum(len(r['frames'])>1 for r in actual.values())} recursos com múltiplos frames.")
    return 0

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--initialize-from',type=Path)
    args=parser.parse_args()
    if args.initialize_from:
        initialize(args.initialize_from)
    sys.exit(verify())
