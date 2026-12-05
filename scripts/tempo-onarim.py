# -*- coding: utf-8 -*-
"""Tempo raporlarinda <th> etiketinin icine kacmis <br> parcalarini onarir.

Ornek bozuk: <th<br>scope="col"<br>class="ilk5-th"<br>title="Atin<br>bugunku...">
Ornek temiz: <th scope="col" class="ilk5-th" title="Atin bugunku ...">
Idempotent; her gun rapor-seo sonrasinda calisir.
"""
import io
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = sys.argv[1] if len(sys.argv) > 1 else os.path.join(REPO, 'rapor')

TAG = re.compile(r'<th(?=[\s>]|<br)((?:(?:<br\s*/?>)|[^<>])*)>')


def fix_tag(m):
    inner = m.group(1)
    if '<br' in inner:
        inner = re.sub(r'<br\s*/?>', ' ', inner)
        inner = re.sub(r'\s+', ' ', inner)
    return '<th' + inner + '>'


def main():
    files = sorted(f for f in os.listdir(BASE) if f.endswith('tempo.html'))
    changed = 0
    for name in files:
        path = os.path.join(BASE, name)
        with io.open(path, encoding='utf-8', newline='') as fh:
            old = fh.read()
        new = TAG.sub(fix_tag, old)
        if new != old:
            with io.open(path, 'w', encoding='utf-8', newline='') as fh:
                fh.write(new)
            changed += 1
    print('tempo-onarim: %d dosya, %d degisti' % (len(files), changed))


if __name__ == '__main__':
    main()
