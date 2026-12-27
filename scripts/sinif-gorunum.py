# -*- coding: utf-8 -*-
"""Sinif dusme/yukselme raporlarina Almanac gorunumunu uygular.

Yalnizca 6 Aralik 2026 ve sonrasi raporlara dokunur; eski arsiv degismez.
Mobil sigdirma ve zoom paneli temizligi yalnizca 27 Aralik 2026 ve sonrasi
raporlara uygulanir.
Kullanim: python scripts/sinif-gorunum.py [rapor-klasoru]
Idempotent.
"""
import io
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = sys.argv[1] if len(sys.argv) > 1 else os.path.join(REPO, 'rapor')
THRESHOLD = (2026, 12, 6)
MOBILE_THRESHOLD = (2026, 12, 27)

MONTHS = {
    'ocak': 1, 'subat': 2, 'mart': 3, 'nisan': 4, 'mayis': 5, 'haziran': 6,
    'temmuz': 7, 'agustos': 8, 'eylul': 9, 'ekim': 10, 'kasim': 11, 'aralik': 12,
}
TITLE_DATE = re.compile(r'(\d{1,2})\s+([A-Za-zÇĞİÖŞÜçğıöşü]+)\s+(\d{4})')
ZOOM_BAR = re.compile(r'[ \t]*<div class="zoom-bar"[^>]*>.*?</div>[ \t]*\n?', re.S)
ZOOM_SCRIPT = re.compile(
    r'[ \t]*<script>(?:(?!</script>).)*?getElementById\(\'zoomLabel\'\)(?:(?!</script>).)*?</script>[ \t]*\n?',
    re.S)
MOBIL_JS = '<script src="../js/istatistik-mobil.js" defer></script>'


def report_date(html):
    for m in TITLE_DATE.finditer(html[:4000]):
        month = MONTHS.get(m.group(2).lower().replace('ı', 'i').replace('ş', 's')
                           .replace('ğ', 'g').replace('ü', 'u').replace('ö', 'o')
                           .replace('ç', 'c'))
        if month:
            return (int(m.group(3)), month, int(m.group(1)))
    return None


def add_mobile_class(html):
    m = re.search(r'<body([^>]*)>', html)
    if not m:
        return html
    attrs = m.group(1)
    if 'mobil-sigdirma' in attrs:
        return html
    if re.search(r'class="', attrs):
        attrs = re.sub(r'class="([^"]*)"', r'class="\1 mobil-sigdirma"', attrs, count=1)
    else:
        attrs = attrs + ' class="mobil-sigdirma"'
    return html[:m.start()] + '<body' + attrs + '>' + html[m.end():]


def clean_block(html, cls):
    m = re.search(r'<div class="' + cls + r'">(.*?)</div>', html, re.S)
    if not m:
        return html
    inner = re.sub(r'\s+style="[^"]*"', '', m.group(1))
    return html[:m.start(1)] + inner + html[m.end(1):]


def redesign(html, mobile=False):
    if mobile:
        html = ZOOM_BAR.sub('', html)
        html = ZOOM_SCRIPT.sub('', html)
        html = add_mobile_class(html)
        if 'js/istatistik-mobil.js' not in html:
            html = html.replace('</head>', MOBIL_JS + '\n</head>')
    html = re.sub(r'<link rel="stylesheet" href="\.\./css/rapor/[0-9a-f]+\.css">\s*', '', html)
    html = re.sub(r'<link rel="stylesheet" href="\.\./css/yorum\.css">\s*', '', html)
    html = re.sub(r'<link rel="stylesheet" href="\.\./css/paylas\.css">\s*', '', html)
    if 'rapor-sinif.css' not in html:
        html = html.replace('</head>',
                            '<link rel="stylesheet" href="../css/rapor-sinif.css">\n</head>')
    # lejanttan Kirmizi / Yesil / Notr aciklamalarini kaldir
    html = re.sub(r'<b[^>]*>\s*Kırmızı:\s*</b>.*?&nbsp;\|&nbsp;', '', html, flags=re.S)
    html = re.sub(r'<b[^>]*>\s*Yeşil:\s*</b>.*?&nbsp;\|&nbsp;', '', html, flags=re.S)
    html = re.sub(r'<b[^>]*>\s*Nötr:\s*</b>.*?&nbsp;\|&nbsp;', '', html, flags=re.S)
    html = re.sub(r'<div style="[^"]*background:#eef5ff[^"]*">', '<div class="r-nav">', html)
    html = re.sub(r'<div style="[^"]*font:11px[^"]*">', '<div class="r-foot">', html)
    html = clean_block(html, 'r-nav')
    html = clean_block(html, 'r-foot')
    html = re.sub(r'\s*\u00b7\s*', ' / ', html)
    return html


def main():
    files = sorted(f for f in os.listdir(BASE) if f.endswith('sinif-dusme.html'))
    changed = 0
    skipped = 0
    for name in files:
        path = os.path.join(BASE, name)
        with io.open(path, encoding='utf-8', newline='') as fh:
            old = fh.read()
        d = report_date(old)
        if d is None or d < THRESHOLD:
            skipped += 1
            continue
        new = redesign(old, mobile=d >= MOBILE_THRESHOLD)
        if new != old:
            with io.open(path, 'w', encoding='utf-8', newline='') as fh:
                fh.write(new)
            changed += 1
    print('sinif-gorunum: %d dosya (eski arsiv atlandi: %d), %d degisti'
          % (len(files), skipped, changed))


if __name__ == '__main__':
    main()
