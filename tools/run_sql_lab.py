"""Cria PostgreSQL descartável local via socket privado, sem conexão externa.
Requer binários PostgreSQL já instalados, usuário não root e ambiente POSIX.
Código 77 = não executado por dependência ausente. Não instala nem contrata nada.
"""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SQL = ROOT / 'online/migrations/001_metadata.sql'
CHECKSUM = SQL.with_suffix('.sha256')

def main():
    digest = hashlib.sha256(SQL.read_bytes()).hexdigest()
    if CHECKSUM.read_text().split()[0] != digest:
        raise SystemExit('Checksum da migration inválido')
    env = {k: v for k, v in os.environ.items() if not k.startswith('PG')}
    bin_dir = None
    if shutil.which('pg_config'):
        bin_dir = Path(subprocess.check_output(['pg_config', '--bindir'], env=env, text=True).strip())
    tools = {}
    for name in ('initdb', 'pg_ctl', 'psql', 'postgres'):
        candidate = bin_dir / name if bin_dir else None
        tools[name] = str(candidate) if candidate and candidate.is_file() else shutil.which(name)
    if os.name != 'posix' or os.geteuid() == 0 or not all(tools.values()):
        print('NÃO EXECUTADO: PostgreSQL local completo e usuário POSIX não root necessários.')
        return 77
    with tempfile.TemporaryDirectory(prefix='a0-pg-') as tmp:
        root = Path(tmp)
        data = root / 'data'
        sock = root / 'socket'
        sock.mkdir(mode=0o700)
        def run(args, timeout=90):
            subprocess.run(args, env=env, check=True, timeout=timeout)
        run([tools['initdb'], '-D', str(data), '-A', 'trust', '--no-locale', '-E', 'UTF8', '-U', 'a0_lab'])
        started = False
        try:
            run([tools['pg_ctl'], '-D', str(data), '-l', str(root/'postgres.log'), '-o', f"-F -k '{sock}' -c listen_addresses='' -p 55432", '-w', 'start'])
            started = True
            psql = [tools['psql'], '-X', '-w', '-h', str(sock), '-p', '55432', '-U', 'a0_lab', '-d', 'postgres', '-v', 'ON_ERROR_STOP=1']
            run(psql + ['-c', 'CREATE ROLE anon NOLOGIN; CREATE ROLE authenticated NOLOGIN; CREATE ROLE service_role NOLOGIN BYPASSRLS;'])
            apply = root/'apply.sql'
            apply.write_text(f"INSERT INTO automation0.schema_migrations(version,checksum) VALUES (1,'{digest}');\n", encoding='utf8')
            run(psql + ['-1', '-f', str(SQL), '-f', str(apply), '-f', str(ROOT/'tools/test_metadata.sql')])
            print('PASSOU: migration, checksum, Unicode, privilégio, presença, cascata, fila e expiração.')
        finally:
            if started:
                run([tools['pg_ctl'], '-D', str(data), '-m', 'fast', '-w', 'stop'])
    return 0

if __name__ == '__main__':
    sys.exit(main())
