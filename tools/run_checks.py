"""Suíte de regressão local, sem instalar dependências ou acessar serviços externos."""
from pathlib import Path
import hashlib
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]

def main():
    commands = [
        [sys.executable,'tools/validate_project.py'],
        [sys.executable,'tools/static_check.py','.'],
        [sys.executable,'tools/guard_sprites.py'],
        ['node','--test', *[str(p.relative_to(ROOT)) for p in sorted((ROOT/'online').glob('*.test.cjs'))], *[str(p.relative_to(ROOT)) for p in sorted((ROOT/'tools').glob('test_*.cjs'))]],
        ['node','tools/test_crafting.js'],
        ['node','tools/test_archipelago.js'],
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
    print('Suíte local aprovada. GameMaker e execução PostgreSQL NÃO estão incluídos.')
    return 0

if __name__=='__main__':
    sys.exit(main())
