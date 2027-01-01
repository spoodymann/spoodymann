// Ana sayfa. Günü kartlardan (RAPOR-LISTE), koşu saatlerini günün raporundan, önceki günleri arşivden okur.
// Bir şey okunamazsa düz kartlar olduğu gibi kalır.
(() => {
  const AY = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
  const el = (tag, sinif, ...ic) => { const x = document.createElement(tag); if (sinif) x.className = sinif; x.append(...ic.filter(i => i != null && i !== '' && i !== false)); return x; };
  const bag = (href, sinif, ...ic) => { const a = el('a', sinif, ...ic); a.href = href; return a; };
  const iki = n => String(n).padStart(2, '0');
  const isoYap = s => { const m = /(\d{1,2})\s+(\S+)\s+(\d{4})/.exec(s || ''), a = m ? AY.indexOf(m[2]) : -1; return a < 0 ? null : `${m[3]}-${iki(a + 1)}-${iki(m[1])}`; };
  const parca = iso => { const [y, a, g] = iso.split('-').map(Number), t = Date.UTC(y, a - 1, g), f = w => new Intl.DateTimeFormat('tr-TR', { weekday: w, timeZone: 'UTC' }).format(t); return { g, ay: AY[a - 1], ad: `${g} ${AY[a - 1]}`, yil: y, gun: f('long'), kisa: f('short'), hafta: (new Date(t).getUTCDay() + 6) % 7 }; };
  const kaydir = (iso, n) => new Date(Date.parse(iso) + n * 864e5).toISOString().slice(0, 10);
  const slug = s => s.toLocaleLowerCase('tr').replace(/[çğıöşü]/g, c => 'cgiosu'['çğıöşü'.indexOf(c)]).replace(/[^a-z]/g, '');
  const dk = s => { const [a, b] = s.split('.'); return a * 60 + +b; };
  const ok = () => el('span', 'ok');
  // Eski bir günün raporları
  const liste = g => el('div', 'eski', ...g.satir.map(s => el('div', '', el('b', '', s.ad), el('div', 'hap', ...s.l.map(([a, u]) => bag(u, '', a))))));
  const kok = document.getElementById('gunluk'), grid = document.querySelector('#raporlar .cards-grid');
  if (!kok || !grid) return;
  const kartlar = [...grid.querySelectorAll('.card')].map(k => ({
    url: k.querySelector('h3 a').getAttribute('href'), iso: k.dataset.tarih || isoYap(k.querySelector('.meta')?.textContent), etiket: k.querySelector('.tag')?.textContent || '',
    sehir: [...(k.querySelector('.desc')?.textContent.split(' koşu')[0] || '').matchAll(/([^\d,]+?)\s+(\d+)/g)].map(m => [m[1].replace(/^\s*ve\s+/, '').trim(), +m[2]])
  })).filter(k => k.iso && /rapor\/\d+-[a-z]+-\d{4}\.html$/.test(k.url)).sort((a, b) => b.iso.localeCompare(a.iso));
  const ilk = kartlar[0];
  if (!ilk) return;
  document.documentElement.classList.add('bekle');

  const sayfa = async u => { const r = await fetch(u); if (!r.ok) throw r.status; return r.text(); };
  const gunler = new Map(kartlar.slice(1).map(k => [k.iso, { url: k.url, yer: k.sehir.map(s => s[0]), sonuc: /sonuç/i.test(k.etiket) }]));
  const arsiv = async ay => {
    const d = new DOMParser().parseFromString(await sayfa(`arsiv/${ay}.html`), 'text/html');
    for (const g of d.querySelectorAll('.arsiv-gun')) {
      const iso = isoYap(g.querySelector('h3')?.textContent);
      if (!iso || iso >= ilk.iso || gunler.has(iso)) continue;
      const satir = [...g.querySelectorAll('li')].map(li => ({ ad: li.querySelector('.arsiv-sehir')?.textContent.trim() || '', l: [...li.querySelectorAll('a')].map(a => [a.textContent, a.getAttribute('href').replace(/^\.\.\//, '')]).filter(x => /^rapor\/[\w-]+\.html$/.test(x[1])) })).filter(s => s.l.length);
      if (satir.length) gunler.set(iso, /\/\d/.test(satir[0].l[0][1]) ? { url: satir[0].l[0][1], yer: satir[0].ad.split(', ') } : { satir, yer: satir.map(s => s.ad) });
    }
  };
  // Sayfadaki diziyi kapanan köşeli ayracına kadar okur; tek satır ya da çok satır olması fark etmez
  const diziOku = (s, im) => {
    const bas = s.indexOf(im) + im.length;
    if (bas < im.length) return [];
    for (let i = bas, d = 0, t = false; i < s.length; i++) {
      const c = s[i];
      if (t) { if (c === '\\') i++; else if (c === '"') t = false; }
      else if (c === '"') t = true;
      else if (c === '[') d++;
      else if (c === ']' && !--d) return JSON.parse(s.slice(bas, i + 1));
    }
    return [];
  };
  // Koşunun güncel puanı en yüksek atı: [no, ad, şans, güncel puan, …]
  const enYuksek = atlar => (Array.isArray(atlar) ? atlar : []).filter(h => h[0] > 0 && h[1] && typeof h[3] === 'number').sort((a, b) => b[3] - a[3]).map(h => ({ no: h[0], ad: h[1], puan: h[3] }))[0] || null;
  // Raporun koşu satırları: ["ANTALYA",1,"14.30",[atlar],"Maiden, 3 Yaşlı İngilizler, 1400m Sentetik", ...
  const saatler = async () => {
    const ad = Object.fromEntries(ilk.sehir.map(([s]) => [slug(s), s])), l = [];
    for (const r of diziOku(await sayfa(ilk.url), 'const D=')) {
      const k = String(r[0]).toLowerCase(), b = String(r[4] || '').split(', '), yol = b.pop();
      if (!(r[1] > 0) || !/^\d\d\.\d\d$/.test(r[2])) continue;
      l.push({ sehir: ad[k] || k, no: r[1], saat: r[2], at: Array.isArray(r[3]) ? r[3].length : null, tur: b.join(', ').replace(/ŞARTLI/g, 'Şartlı'), yol, ust: enYuksek(r[3]), url: `${ilk.url}#${k}-${r[1]}` });
    }
    return l;
  };
  const bekle = (p, yedek) => Promise.race([p.catch(() => yedek), new Promise(r => setTimeout(r, 4000, yedek))]);
  const ay = ilk.iso.slice(0, 7);
  Promise.all([bekle(saatler(), []), bekle(arsiv(ay)), bekle(arsiv(kaydir(ay + '-01', -1).slice(0, 7)))]).then(([kosu]) => {
    if (!kosu.length) kosu = ilk.sehir.flatMap(([s, n]) => Array.from({ length: n }, (_, i) => ({ sehir: s, no: i + 1, saat: '', tur: '', yol: '', url: `${ilk.url}#${slug(s)}-${i + 1}` })));
    const simdi = new Date(new Date().toLocaleString('en-US', { timeZone: 'Europe/Istanbul' })), bugun = `${simdi.getFullYear()}-${iki(simdi.getMonth() + 1)}-${iki(simdi.getDate())}`, an = simdi.getHours() * 60 + simdi.getMinutes();
    const sirali = [...kosu].sort((a, b) => a.saat && b.saat ? dk(a.saat) - dk(b.saat) : 0);
    for (const k of sirali) k.gecti = ilk.iso < bugun || (ilk.iso === bugun && k.saat && dk(k.saat) < an);
    const sehirler = [...new Set(sirali.map(k => k.sehir))].map(ad => ({ ad, l: kosu.filter(k => k.sehir === ad).sort((a, b) => a.no - b.no) }));
    const baslik = ilk.iso === bugun ? 'Bugün' : ilk.iso === kaydir(bugun, 1) ? 'Yarın' : parca(ilk.iso).ad;
    const eskiler = [...gunler].sort((a, b) => b[0].localeCompare(a[0])).map(([iso, g]) => ({ iso, ...parca(iso), ...g, yer: g.yer.join(', ') }));
    const yeni = CIZ({ el, bag, ok, liste, parca, kaydir, bugun, url: ilk.url, iso: ilk.iso, t: parca(ilk.iso), baslik, sirali, sehirler, sira: sirali.find(k => !k.gecti), eskiler });
    kok.replaceChildren(...yeni);
    document.getElementById('raporlar').remove();
  }).catch(e => console.warn(e)).finally(() => document.documentElement.classList.remove('bekle'));
  addEventListener('DOMContentLoaded', () => document.querySelectorAll('.kutular p').forEach(x => { const m = /son rapor (\d+ \S+)/.exec(x.textContent); if (m) x.textContent = m[1]; }));

  // Forma numarası renkleri rapor sayfasıyla aynı
  const Z = { 1: '#1f74bd,#fff', 2: '#fff,#111', 3: '#fff200,#111', 4: '#050505,#fff', 5: '#3f8a4c,#fff', 6: '#d71920,#fff', 7: '#ff7f27,#111', 8: '#d93269,#fff', 9: '#6f42c1,#fff', 10: '#26b6c8,#111', 11: '#9bd23c,#111', 12: '#8b5a2b,#fff', 13: '#102a56,#fff', 14: '#007878,#fff', 15: '#d63384,#fff', 16: '#6b7f22,#fff' };
  function CIZ({ el, bag, ok, liste, url, t, baslik, sira, sirali, sehirler, eskiler }) {
    const s = l => l.replace(/ ve Yukarı/, '+');
    // Telefonda yalnız koşunun cinsi, geniş ekranda tamamı
    const tur = l => { const i = l.search(/\s*[\/,]/); return i < 0 ? [l] : [l.slice(0, i), el('span', 'uz', l.slice(i))]; };
    const forma = n => { const x = el('i', 'forma', String(n)), [z, y] = (Z[n] || '#8a98a8,#111').split(','); x.style.background = z; x.style.color = y; return x; };
    const pist = y => /çim/i.test(y) ? ' cim' : /sentetik/i.test(y) ? ' sen' : /kum/i.test(y) ? ' kum' : '';
    const lider = sirali.filter(k => k.ust).sort((a, b) => b.ust.puan - a.ust.puan)[0];
    const satir = k => {
      const a = bag(k.url, 'kosu' + pist(k.yol) + (k.gecti ? ' gecti' : '') + (k === sira ? ' sira' : ''),
        el('b', 'kno', String(k.no)),
        el('span', 'ust', k.saat && el('span', 'saat', k.saat), el('strong', '', k.yol || `${k.no}. koşu`), k.tur && el('small', '', ...tur(s(k.tur)))),
        k.ust && el('span', 'kulvar', forma(k.ust.no), el('span', 'ad', k.ust.ad), el('b', 'puan', String(Math.round(k.ust.puan)))));
      if (k.ust) a.style.setProperty('--p', Math.min(100, k.ust.puan) + '%');
      return a;
    };
    return [
      el('div', 'manset',
        el('div', 'gun', el('h1', '', `${baslik === t.ad ? t.ad : baslik} ${sehirler.map(x => x.ad).join(', ').replace(/, ([^,]*)$/, ' ve $1')}`), bag(url, 'ac', 'Günün raporunu aç', ok())),
        lider && bag(lider.url, 'lider', el('b', 'puan', String(Math.round(lider.ust.puan))), el('span', 'kim', el('span', '', 'Günün en yüksek puanı'), el('strong', '', forma(lider.ust.no), lider.ust.ad), el('span', '', `${lider.sehir} ${lider.no}. koşu${lider.saat ? ', ' + lider.saat : ''}`)))),
      el('div', 'sutunlar', ...sehirler.map(c => el('section', 'sutun', el('div', 'sbas', el('h2', '', c.ad), c.l.some(k => k.ust) && el('span', '', 'En yüksek puanlı at')), ...c.l.map(satir)))),
      el('section', 'gecmis', el('h2', '', 'Geçmiş günler'), el('div', 'gunler', ...eskiler.slice(0, 8).map(g => {
        const ic = [el('b', '', g.ad), el('span', '', g.yer), ok()];
        return g.url ? bag(g.url, 'sayi', ...ic) : el('details', 'sayi', el('summary', '', ...ic), liste(g));
      })), bag('arsiv/index.html', 'tumu', 'Tüm arşiv'))];
  }
})();
