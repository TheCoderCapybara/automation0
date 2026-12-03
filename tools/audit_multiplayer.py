#!/usr/bin/env python3
"""Inventário lexical de riscos do porte nativo; não altera o projeto."""
import argparse
import hashlib
import json
from pathlib import Path
import re

PATTERNS = {
    'globais': r'\bglobal\.[A-Za-z_]\w*|\bvariable_global_\w+\s*\(',
    'jogador_gui': r'\b(?:obj_player|obj_draw_GUI)\b',
    'entrada': r'\b(?:keyboard_|mouse_|device_mouse_|gamepad_)\w+\b',
    'tempo': r'\b(?:current_time|delta_time|game_get_speed|alarm)\b',
    'rng': r'\b(?:random\w*|irandom\w*|choose)\s*\(',
    'ordem': r'\bwith\s*\(|\b(?:instance_(?:nearest|find|number|position|place|exists)|ds_list_\w+)\b',
    'pausa_sala': r'\b(?:instance_(?:deactivate|activate)_\w+|room_(?:restart|goto\w*)|show_message)\s*\(',
    'entidades': r'\b(?:instance_create_\w+|instance_destroy|event_perform|event_inherited)\s*\(',
    'persistencia': r'\b(?:save_\w+|profile_\w+|json_file_\w+)\s*\(',
}
# Atribuições em Draw são candidatas à revisão, inclusive locais e efeitos visuais.
DRAW_ASSIGN = re.compile(r'(?<![=!<>])(?:\+\+|--|\+=|-=|\*=|/=|=(?!=))')


def scan(root):
    files = []
    for path in sorted(root.rglob('*.gml')):
        rel = path.relative_to(root)
        if rel.parts[0] not in {'objects', 'scripts', 'rooms'}:
            continue
        raw = path.read_bytes()
        lines = raw.decode('utf-8-sig').splitlines()
        hits = []
        for number, line in enumerate(lines, 1):
            # Heurística deliberadamente conservadora; comentários também podem casar.
            kinds = [key for key, pattern in PATTERNS.items() if re.search(pattern, line)]
            if path.name.startswith('Draw_') and DRAW_ASSIGN.search(line):
                kinds.append('draw_mutacao_candidata')
            if kinds:
                hits.append({'line': number, 'categories': kinds, 'source': line.strip()})
        files.append({'path': rel.as_posix(), 'sha256': hashlib.sha256(raw).hexdigest(), 'lines': len(lines), 'hits': hits})
    if not files:
        raise ValueError('Nenhum arquivo GML encontrado: execute na raiz do projeto.')
    return {'files': files, 'file_count': len(files), 'candidate_lines': sum(len(f['hits']) for f in files)}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root', type=Path, default=Path(__file__).resolve().parent.parent)
    args = parser.parse_args()
    print(json.dumps(scan(args.root), ensure_ascii=False, indent=2))
