# -*- coding: utf-8 -*-
"""Istatistik raporlarina Hallmark almanac gorunumunu ve mobil tablo duzenini uygular.

Kullanim: python scripts/istatistik-gorunum.py [rapor-klasoru]
Idempotent: ayni dosyaya tekrar calistirmak sonucu degistirmez.
"""
import io
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = sys.argv[1] if len(sys.argv) > 1 else os.path.join(REPO, 'rapor')

SECTION_MAP = {
    'GENEL J/A KOMBO İLK 5': 'Genel J/A kombinasyon ilk 5',
    'DİKKAT ÇEKİCİ GALOPLAR': 'Dikkat çekici galoplar',
    '61+ GÜN ARA VEREN AT': '61+ gün ara veren at',
    'NADİR J/A EŞLEŞMESİ': 'Nadir J/A eşleşmesi',
    'ARADAN SONRA 3. YARIŞ': 'Aradan sonra 3. yarış',
    'İLK DEFA KOŞAN AT - ANTRENÖR VE ANNE KARDEŞ İLK YARIŞI KAZANMA ORANLARI':
        'İlk defa koşan at, antrenör ve anne kardeş ilk yarışı kazanma oranları',
    'DİKKAT ÇEKİCİ SON 800': 'Dikkat çekici son 800',
    'BİR ÖNCEKİ YARIŞ GÜNÜ PİST EĞİLİMİ': 'Bir önceki yarış günü pist eğilimi',
    'DİKKAT ÇEKEN MESAFE GEÇİŞLERİ (SPRINT ↔ MESAFE)':
        'Dikkat çeken mesafe geçişleri (sprint ↔ mesafe)',
}

UNIT = re.compile(r'\d+\s*m:\s*\d+/\d+|\d{2,3}:\s*\d+\.\d+')
ZOOM_BAR = re.compile(r'[ \t]*<div class="zoom-bar">.*?</div>[ \t]*\n?', re.S)
ZOOM_SCRIPT = re.compile(r'[ \t]*<script>\s*\(function \(\) \{\s*var MIN = 0\.25, MAX = 3;.*?</script>[ \t]*\n?', re.S)
MOBIL_STYLE = re.compile(r'[ \t]*<style id="mobil-sigdirma">.*?</style>[ \t]*\n?', re.S)
MOBIL_SCRIPT_ESKI = re.compile(r'[ \t]*<script>\s*/\* Örnek: yalnızca bu sayfa için.*?</script>[ \t]*\n?', re.S)
MOBIL_JS = '<script src="../js/istatistik-mobil.js" defer></script>'


def tr_lower(s):
    return s.replace('İ', 'i').replace('I', 'ı').lower()


def sentence_case(s):
    s = re.sub(r'\s+', ' ', s).strip()
    if not s:
        return s
    low = tr_lower(s)
    return low[0].upper() + low[1:]


def fix_section(m):
    text = re.sub(r'<[^>]+>', '', m.group(1)).strip()
    if text in SECTION_MAP:
        new = SECTION_MAP[text]
    elif any(c.islower() for c in text):
        new = text  # already normalised
    else:
        new = sentence_case(text)
    return '<div class="section">' + new + '</div>'


def td_nw(m):
    attrs, inner = m.group(1), m.group(2)
    text = re.sub(r'<[^>]+>', '', inner)
    if UNIT.search(text) and 'class=' not in attrs:
        return '<td' + attrs + ' class="nw">' + inner + '</td>'
    return m.group(0)


def clean_block(html, cls):
    m = re.search(r'<div class="' + cls + r'">(.*?)</div>', html, re.S)
    if not m:
        return html
    inner = re.sub(r'\s+style="[^"]*"', '', m.group(1))
    return html[:m.start(1)] + inner + html[m.end(1):]


def redesign(html):
    # zoom paneli ve eski zoom scripti kaldirilir; mobil tablo duzeni ortak JS ile calisir
    html = ZOOM_BAR.sub('', html)
    html = ZOOM_SCRIPT.sub('', html)
    html = MOBIL_STYLE.sub('', html)
    html = MOBIL_SCRIPT_ESKI.sub('', html)
    # eski rapor CSS'i ve paylas/yorum CSS'leri tek dosyaya devredilir
    html = re.sub(r'<link rel="stylesheet" href="\.\./css/rapor/[0-9a-f]+\.css">\s*', '', html)
    html = re.sub(r'<link rel="stylesheet" href="\.\./css/yorum\.css">\s*', '', html)
    html = re.sub(r'<link rel="stylesheet" href="\.\./css/paylas\.css">\s*', '', html)
    if 'rapor-istatistik.css' not in html:
        html = html.replace('</head>',
                            '<link rel="stylesheet" href="../css/rapor-istatistik.css">\n</head>')
    if 'js/istatistik-mobil.js' not in html:
        html = html.replace('</head>', MOBIL_JS + '\n</head>')
    # nav/footer: inline renkleri ve orta noktalari temizle
    html = re.sub(r'<div style="[^"]*background:#eef5ff[^"]*">', '<div class="r-nav">', html)
    html = re.sub(r'<div style="[^"]*font:11px[^"]*">', '<div class="r-foot">', html)
    html = clean_block(html, 'r-nav')
    html = clean_block(html, 'r-foot')
    # icerik: bolum etiketleri, tire, ayrac, tek satirlik olcu hucreleri
    html = re.sub(r'<div class="section">(.*?)</div>', fix_section, html, flags=re.S)
    # kombo -> kombinasyon; J/A Kombo sutunu -> Kosu / Kazanc (kalici)
    html = re.sub(r'(<th[^>]*>)\s*J/A\s*Kombo\s*(</th>)', r'\1Koşu / Kazanç\2', html, flags=re.S)
    html = html.replace('J/A KOMBO', 'J/A KOMBİNASYON')
    html = html.replace('J/A Kombo', 'J/A Kombinasyon')
    html = html.replace('J/A kombo', 'J/A kombinasyon')
    html = html.replace('\u2013', ' ile ')
    html = re.sub(r'\s*\u00b7\s*', ' / ', html)
    html = re.sub(r'<td([^>]*)>(.*?)</td>', td_nw, html, flags=re.S)
    return html


def main():
    files = sorted(f for f in os.listdir(BASE) if f.endswith('istatistik.html'))
    changed = 0
    for name in files:
        path = os.path.join(BASE, name)
        with io.open(path, encoding='utf-8', newline='') as fh:
            old = fh.read()
        new = redesign(old)
        if new != old:
            with io.open(path, 'w', encoding='utf-8', newline='') as fh:
                fh.write(new)
            changed += 1
    print('istatistik-gorunum: %d dosya, %d degisti' % (len(files), changed))


if __name__ == '__main__':
    main()
