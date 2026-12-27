# -*- coding: utf-8 -*-
"""Kilit yaris raporlarina Hallmark almanac gorunumunu uygular.

Yalnizca 6 Aralik 2026 ve sonrasi raporlara dokunur; eski arsiv degismez.
Mobil sigdirma ve zoom paneli temizligi yalnizca 27 Aralik 2026 ve sonrasi
raporlara uygulanir.
Kullanim: python scripts/kilit-gorunum.py [rapor-klasoru]
Idempotent: ayni dosyaya tekrar calistirmak sonucu degistirmez.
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
    r'[ \t]*<script>(?:(?!</script>).)*?kilitYarisZoom(?:(?!</script>).)*?</script>[ \t]*\n?',
    re.S)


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


def dedupe_race_heads(html):
    seen = set()

    def repl(m):
        text = m.group(1)
        key = re.sub(r'\s+', ' ', re.sub(r'<[^>]+>', '', text)).strip()
        if re.match(r'^[A-ZÇĞİÖŞÜ]+\s+KOŞU\s+\d+$', key):
            if key in seen:
                return ''
            seen.add(key)
        return m.group(0)

    return re.sub(r'<h2>(.*?)</h2>', repl, html, flags=re.S)


ROW_RE = re.compile(r'<tr>.*?</tr>', re.S)
PLACE_RE = re.compile(r'(\d+)\s*oldu')
TABLE_RE = re.compile(r'<table>.*?</table>', re.S)


def _ref_place(row):
    """Satirdaki 'Ref. sıra' hucresinden sayiyi cikarir ('5 oldu' -> 5)."""
    cells = re.findall(r'<td[^>]*>(.*?)</td>', row, re.S)
    if len(cells) < 2:
        return 10 ** 6
    m = PLACE_RE.search(re.sub(r'<[^>]+>', ' ', cells[1]))
    return int(m.group(1)) if m else 10 ** 6


def order_ref_rows(html):
    """'Ref. sıra' tablolarini bitis sirasina gore dizer.

    Uretici, henuz kosmamis ati (orn. '6 Aralık'ta koşacak') bazi surumlerde
    tablonun sonuna ekliyordu; boylece '5 oldu' satiri en sonda gorunuyordu.
    Siralama kararli (stable) oldugu icin ayni dereceyi paylasan satirlar
    kendi aralarinda mevcut sirayi korur. Idempotent.
    """
    def fix_table(m):
        table = m.group(0)
        if 'Ref. sıra' not in table:
            return table
        start = table.find('<tbody>')
        end = table.find('</tbody>')
        if start < 0 or end < 0:
            return table
        body = table[start + len('<tbody>'):end]
        prefix = re.match(r'\s*', body).group(0)
        rest = body[len(prefix):]
        rows = ROW_RE.findall(rest)
        if len(rows) < 2:
            return table
        first_end = rest.find('</tr>') + len('</tr>')
        sep = re.match(r'\s*', rest[first_end:]).group(0)
        ordered = sorted(rows, key=_ref_place)
        return (table[:start + len('<tbody>')] + prefix + sep.join(ordered)
                + table[end:])

    return TABLE_RE.sub(fix_table, html)


def redesign(html, mobile=False):
    if mobile:
        html = ZOOM_BAR.sub('', html)
        html = ZOOM_SCRIPT.sub('', html)
        html = add_mobile_class(html)
    html = order_ref_rows(html)
    html = re.sub(r'<link rel="stylesheet" href="\.\./css/rapor/[0-9a-f]+\.css">\s*', '', html)
    html = re.sub(r'<link rel="stylesheet" href="\.\./css/yorum\.css">\s*', '', html)
    html = re.sub(r'<link rel="stylesheet" href="\.\./css/paylas\.css">\s*', '', html)
    if 'rapor-kilit.css' not in html:
        html = html.replace('</head>',
                            '<link rel="stylesheet" href="../css/rapor-kilit.css">\n</head>')

    html = re.sub(r'<div style="[^"]*background:#eef5ff[^"]*">', '<div class="r-nav">', html)
    html = re.sub(r'<div style="[^"]*font:11px[^"]*">', '<div class="r-foot">', html)
    html = clean_block(html, 'r-nav')
    html = clean_block(html, 'r-foot')

    m = re.search(r'<h1[^>]*>(.*?)</h1>', html, re.S)
    title = m.group(1).strip() if m else ''
    if m:
        html = html[:m.start()] + html[m.end():]
    page_open = re.search(r'<div class="page"[^>]*>', html)
    if page_open and title:
        html = (html[:page_open.end()] + '<h1 class="kilit-title">' + title + '</h1>'
                + html[page_open.end():])

    html = dedupe_race_heads(html)
    html = re.sub(r'<div class="race-head">.*?</div>\s*', '', html, flags=re.S)
    html = html.replace('let zoom = readStoredZoom();', 'let zoom = 1;')
    html = html.replace('\u2013', ' ile ')
    html = html.replace('<td class="fig-cell">\u2014</td>', '<td class="fig-cell">@@figdash@@</td>')
    html = html.replace('\u2014', ' / ')
    html = html.replace('@@figdash@@', '\u2014')
    html = re.sub(r'\s*\u00b7\s*', ' / ', html)

    # okunusu bozan ASCII kaliplari duzelt
    html = html.replace('Kilit yaris yok', 'Kilit yarış yok')
    html = html.replace('Secilen kosu', 'Seçilen koşu')
    html = html.replace('Referans kosu no', 'Referans koşu no')
    return html


def main():
    files = sorted(f for f in os.listdir(BASE) if f.endswith('kilit-yaris.html'))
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
    print('kilit-gorunum: %d dosya (eski arsiv atlandi: %d), %d degisti'
          % (len(files), skipped, changed))


if __name__ == '__main__':
    main()
