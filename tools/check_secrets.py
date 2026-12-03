"""Busca formatos conhecidos de credenciais sem imprimir o conteúdo encontrado."""

from pathlib import Path
import re
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[1]
TEXT = {".cjs", ".gml", ".ini", ".js", ".json", ".md", ".ps1", ".py", ".sql", ".toml", ".txt", ".yaml", ".yml", ".yy", ".yyp"}
RULES = {
    "chave privada PEM": re.compile(r"-----BEGIN (?:[A-Z0-9 ]+ )?PRIVATE KEY-----"),
    "token GitHub": re.compile(r"\b(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{50,})\b"),
    "chave secreta Supabase": re.compile(r"\bsb_secret_[A-Za-z0-9_-]{20,}\b"),
    "JWT literal": re.compile(r"(?<![\w-])eyJ[A-Za-z0-9_-]{12,}\.eyJ[A-Za-z0-9_-]{12,}\.[A-Za-z0-9_-]{20,}"),
    "credenciais em URL PostgreSQL": re.compile(r"postgres(?:ql)?://[^\s/:@]+:[^\s/@]+@"),
}
CLIENT_PROD = re.compile(r"https?://[^\s/\"']+\.(?:supabase\.co|up\.railway\.app|railway\.app)(?=[/\s\"']|$)", re.I)


def main():
    paths = subprocess.check_output(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"], cwd=ROOT,
    ).decode("utf-8").split("\0")
    failed = False
    for name in sorted(set(paths) - {""}):
        file = ROOT / name
        if not file.is_file() or file.is_symlink():
            continue
        if file.suffix.lower() not in TEXT and not file.name.lower().startswith(".env"):
            continue
        if file.stat().st_size > 8 * 1024 * 1024:
            print(f"{name}: arquivo de texto excede limite de verificação")
            failed = True
            continue
        data = file.read_text(encoding="utf-8", errors="replace")
        for label, rule in RULES.items():
            if rule.search(data):
                print(f"{name}: formato de {label}")
                failed = True
        if file.suffix.lower() == ".gml" and CLIENT_PROD.search(data):
            print(f"{name}: URL de produção no cliente")
            failed = True

    if not failed:
        print("Varredura de formatos conhecidos concluída sem ocorrências.")
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
