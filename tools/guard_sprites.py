"""Valida os sprites contra o registro de proveniência versionado."""

from runpy import run_path
from pathlib import Path


if __name__ == "__main__":
    audit = run_path(str(Path(__file__).with_name("audit_sprites.py")))
    raise SystemExit(audit["verify"]())
