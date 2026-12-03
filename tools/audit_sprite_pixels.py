"""Audita PNGs em leitura; Pillow deve já estar disponível. Não altera assets."""
from collections import Counter, defaultdict
from pathlib import Path
import hashlib
import json
import sys
from PIL import Image

base = Path(__file__).resolve().parents[1] / 'sprites'
count = 0
errors = []
dim = Counter()
semitrans = []
empty = []
duplicates = defaultdict(list)
for p in sorted(base.rglob('*.png')):
    rel = p.relative_to(base.parent).as_posix()
    try:
        with Image.open(p) as im:
            im.verify()
        with Image.open(p) as im:
            rgba = im.convert('RGBA')
            rgba.load()
            alpha = rgba.getchannel('A').histogram()
            count += 1
            dim[rgba.size] += 1
            if sum(alpha[1:255]):
                semitrans.append(rel)
            if alpha[0] == rgba.width * rgba.height:
                empty.append(rel)
            if p.parent.parent == base:
                duplicates[(rgba.size, hashlib.sha256(rgba.tobytes()).hexdigest())].append(rel)
    except Exception as exc:
        errors.append((rel, str(exc)))
report = {'decoded_pngs': count, 'errors': errors,
          'dimensions': {f'{w}x{h}': n for (w, h), n in sorted(dim.items())},
          'semi_transparent_pngs': semitrans, 'fully_transparent_pngs': empty,
          'identical_frame_groups': [v for v in duplicates.values() if len(v) > 1]}
print(json.dumps(report, indent=2, ensure_ascii=False))
sys.exit(bool(errors))
