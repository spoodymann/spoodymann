# Spoodymann — Yeni Kitle (Organik + AI) Tasarımı

Tarih: 2026-12-06
Kapsam deposu: `C:\Users\Monster\OneDrive\Belgeler\GitHub\spoodyman` (yalnızca TR sitesi)
Durum: onay bekliyor

## 1. Amaç ve neden

GA4 (son 28 gün): 3.649 görüntüleme, **84 kullanıcı**, 990 oturum. Trafik omurgası X
(t.co %48), direct %24, Google organik %14, ChatGPT/AI %13. Son 7 günde görüntüleme +%10,6
ama **kullanıcı 42 → 24 (−%43)**.

İstenen: **yeni insan gelmesi** (mevcut okuyucuyu daha çok okutmak değil).

Bu yüzden iş, "sayfada daha çok tıklama" değil, **yeni giriş kapıları + keşfedilebilirlik**
üzerine kuruluyor.

## 2. Mevcut durum (ölçüldü)

Var:
- `scripts/rapor-seo.ps1`: title, meta description, canonical, OG/Twitter, JSON-LD
  (Article + BreadcrumbList), 4 iç link, paylaş butonları, tablo erişilebilirliği.
  Marker tabanlı ve idempotent (`<!-- spoody-seo -->`, `<!-- spoody-ld -->`).
- `sitemap.xml` (~5.400 satır), `robots.txt`, Google doğrulama dosyası.
- `hipodrom/<sehir>/` şehir sayfaları, `arsiv/YYYY-MM.html` aylık arşivler.
- Raporda paylaş butonları (X, WhatsApp, Telegram, Facebook).

Yok / zayıf:
- `llms.txt` yok; robots'ta AI botlarına dair açık politika yok.
- IndexNow / anında indeksleme bildirimi yok (Bing organik: 4 oturum/28 gün).
- `hipodrom/<sehir>/` sayfaları raporlara tarih listesiyle bağlanmıyor → tarama derinliği düşük.
- Rapor sayfaları arasında "önceki gün / sonraki gün / aynı şehir son raporlar" yok.
- Başlıklar tür odaklı ("Hız Figürü"), arama niyeti varyantları (program, tahmin, sonuç) yok.

## 3. Kapsam dışı

- **Global site** (`spoodymann.github.io/global`, `site_uret.py`, şifre kapısı): dokunulmaz.
- CSS/tasarım sistemi, `cards-grid` yapısı, günlük rapor üretimi (`report_program.py` vb.).
- X/Telegram'a otomatik gönderim (hesap erişimi yok; ayrıca kullanıcı onayı gerekir).
- Google Search Console'a servis hesabı ekleme (kullanıcı elle işlem yapmalı — o yokken yapılmaz).

## 4. Yaklaşımlar

**A) Teknik görünürlük turu** — düşük risk, tek başıma yapılabilir.
**B) Arama niyetine göre başlık/içerik yeniden hedefleme** — yüksek etki, toplu değişiklik.
**C) Dağıtım hazırlığı** — içerik kuyruğu; gönderim insan onaylı.

Seçilen: **A + B + C** (kullanıcı onayı 2026-12-06).

## 5. A — Teknik görünürlük

1. `llms.txt`: site tanımı, kanonik URL kalıpları, günlük rapor dizini, iletişim.
2. `robots.txt`: `User-agent: *` korunur; GPTBot, OAI-SearchBot, PerplexityBot,
   ClaudeBot, Google-Extended için açık `Allow` blokları + `Sitemap` satırı.
3. **IndexNow**: `scripts/indexnow.ps1`
   - Anahtar dosyası `/<key>.txt` repoya eklenir (GitHub Pages'te erişilebilir).
   - Değişen/yeni rapor URL'leri `api.indexnow.org` (Bing/Yandex/Seznam) adresine POST edilir.
   - Günlük akıştan (`site-yukle-22-30.ps1`, 8b sonrası) çağrılır; hata akışı durdurmaz.
4. `sitemap.xml` `lastmod`: git eklenme tarihi yerine dosya mtime / commit tarihi; yeni
   sayfalar doğru tarihle bildirilir.
5. `rapor-seo.ps1`'e yeni blok (marker: `<!-- spoody-kesif -->`):
   - rapor sonunda "Aynı şehirde son 5 rapor" (dosya adından şehir eşleşmesi)
   - "Önceki gün / Sonraki gün" (aynı şehir, aynı tür)
   - 6-10 iç link; mevcut 4 linkin üzerine eklenir, tekrar etmez.
6. `hipodrom/<sehir>/index.html`: son 30 raporun tarih listesi + aylık arşiv linki
   (`scripts/hipodrom-uret.ps1` içinde üretim; elle HTML düzenlenmez).

## 6. B — Başlık/meta yeniden hedefleme

Kural seti (tür başına):
- Hız Figürü → `{Şehir} {Gün} {Ay} {Yıl} At Yarışı Programı ve Hız Figürleri`
- Kilit Yarış → `... Kilit Yarış Analizi ve Tahminleri`
- Tempo → `... Tempo Analizi (Önde Gidenler)`
- İstatistik → `... İstatistik, Galop ve Jokey Formu`
- Sınıf → `... Sınıf Düşen/Yükselen Atlar`

- Title ≤ 60 karakter hedefi, description 140-160.
- H1 tek kalır, title'dan farklı ve doğal.
- Uygulama: `rapor-seo.ps1` içinde `BaslikYap` fonksiyonu yenilenir (mevcut marker'lar
  sayesinde tekrar çalıştırma güvenli).
- Önizleme: 20 örnek sayfada eski/yeni title + description çıktısı gösterilir.
- Yedek: `git` commit + `arsiv/_yedek-seo-YYYYMMDD/` (script çalıştırmadan önce kopya).

## 7. C — Dağıtım hazırlığı

- `daily-flow/paylasim-kuyrugu.md` üretilir: her gün için 2-3 gönderi metni
  (kısa, emoji yok, link UTM'li: `?utm_source=x&utm_medium=social&utm_campaign=<tür>`).
- Şablonlar: günün öne çıkan raporu, kilit yarış, istatistik.
- Otomatik gönderim **yok**. Kullanıcı kopyala-yapıştır yapar; ileride X API ile bağlanır.

## 8. Riskler ve geri alma

| Risk | Önlem |
|---|---|
| 1.356 dosyada toplu değişiklik | Önce `-WhatIf` + 20 sayfa örnek, sonra toplu; git commit |
| Başlık değişimi sıralama kaybı | Yedek klasör + tek komutla geri alma (`git revert`) |
| Günlük otomasyonun bozulması | `cards-grid` ve `site-yukle-22-30.ps1` adım sırası korunur; ek adım sona eklenir |
| IndexNow hataları | Try/catch; akış durmaz, sadece uyarı |
| Push edilmemesi | Kullanıcı onayı olmadan push yok |

## 9. Başarı ölçütü (30 gün)

- Google organik oturum: 135 → 250+ (28 gün)
- AI Assistant oturum: 127 → 180+
- Bing organik: 4 → 40+
- İndekslenen rapor sayısı: Search Console'dan (kullanıcı dönünce) doğrulanır

## 10. Yapım sırası

1. A1-A4 (llms.txt, robots, IndexNow, sitemap) — tek commit
2. A5-A6 (iç link blokları, hipodrom listeleri) — ayrı commit
3. B (başlık/meta) — önizleme → onay → toplu uygulama
4. C (paylaşım kuyruğu)

## 11. Uygulayıcıya bırakılanlar

- Script dosya adları ve commit mesajları
- Rapor-şehir eşleştirmesinde dosya adı kalıbı dışındaki istisnaların tespiti
- IndexNow anahtarının üretimi (GUID)
