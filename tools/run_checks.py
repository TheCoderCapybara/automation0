"""Suíte de regressão local. O npm audit consulta o registro de dependências."""
from pathlib import Path
import hashlib
import os
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]

def main():
    commands = [
        [sys.executable,'tools/validate_project.py'],
        [sys.executable,'tools/static_check.py','.'],
        [sys.executable,'tools/static_check.py','tools/net_spike'],
        [sys.executable,'tools/guard_sprites.py'],
        ['node','--test', *[str(p.relative_to(ROOT)) for p in sorted((ROOT/'online').glob('*.test.cjs'))], *[str(p.relative_to(ROOT)) for p in sorted((ROOT/'tools').glob('test_*.cjs'))]],
        ['node','tools/test_crafting.js'],
        ['node','tools/test_archipelago.js'],
        [sys.executable,'tools/check_secrets.py'],
        ['npm.cmd' if os.name=='nt' else 'npm','--prefix','online','audit','--audit-level=low'],
    ]
    checksum = (ROOT/'online/migrations/001_metadata.sha256').read_text().split()[0]
    if hashlib.sha256((ROOT/'online/migrations/001_metadata.sql').read_bytes()).hexdigest()!=checksum:
        print('Checksum SQL inválido'); return 1
    print('Checksum SQL íntegro.',flush=True)
    for cmd in commands:
        print('> '+' '.join(cmd),flush=True)
        try:
            subprocess.run(cmd,cwd=ROOT,check=True,timeout=120)
        except (OSError,subprocess.SubprocessError) as exc:
            print(f'FALHOU: {type(exc).__name__}');return 1
    print('Suíte aprovada com PostgreSQL em memória. GameMaker e serviços hospedados ficam fora da suíte.')
    return 0

if __name__=='__main__':
    sys.exit(main())
