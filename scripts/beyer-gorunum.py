# -*- coding: utf-8 -*-
"""Beyer raporlarina satir hizalama CSS'ini baglar.

Ana beyer raporlari: <sehir>-<gun>-<ay>.html (tur eki yok).
Idempotent; her gun rapor-seo sonrasinda calisir.
"""
import io
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = sys.argv[1] if len(sys.argv) > 1 else os.path.join(REPO, 'rapor')
NAME = re.compile(r'^[a-z_]+-\d{1,2}-[a-z]+\.html$')
LINK = '<link rel="stylesheet" href="../css/rapor-beyer.css">'


def main():
    files = sorted(f for f in os.listdir(BASE) if NAME.match(f) and not f.startswith('general'))
    changed = 0
    for name in files:
        path = os.path.join(BASE, name)
        with io.open(path, encoding='utf-8', newline='') as fh:
            old = fh.read()
        if 'rapor-beyer.css' in old:
            continue
        new = old.replace('</head>', LINK + '\n</head>', 1)
        if new != old:
            with io.open(path, 'w', encoding='utf-8', newline='') as fh:
                fh.write(new)
            changed += 1
    print('beyer-gorunum: %d dosya, %d degisti' % (len(files), changed))


if __name__ == '__main__':
    main()
