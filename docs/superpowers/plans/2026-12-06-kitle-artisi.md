# Spoodymann Yeni Kitle (A+B+C) Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** TR sitesinde yeni ziyaretçi getirecek teknik görünürlük (llms.txt, robots AI izinleri, IndexNow), rapor içi keşif linkleri ve arama niyetine uygun başlık/meta üretimi; ayrıca insan onaylı paylaşım kuyruğu.

**Architecture:** Mevcut marker tabanlı `scripts/rapor-seo.ps1` akışı genişletilir (yeni `spoody-kesif` bloğu + başlık/description kuralları). Yeni iki script eklenir: `scripts/indexnow.ps1` (arama motoru bildirimi) ve `scripts/paylasim-kuyrugu.ps1` (içerik kuyruğu). Günlük otomasyon (`site-yukle-22-30.ps1`) yalnızca sonuna, hata toleranslı bir IndexNow çağrısı eklenerek değişir.

**Tech Stack:** Windows PowerShell 5.1, Git, GitHub Pages, IndexNow API, Python 3.13 (yalnızca GA raporu için, bu plana dahil değil).

**Spec:** `docs/superpowers/specs/2026-12-06-kitle-artisi-design.md`

## Global Constraints

- Yalnızca `C:\Users\Monster\OneDrive\Belgeler\GitHub\spoodyman` deposu. **Global site** (`global`, `site_uret.py`, şifre kapısı) dokunulmaz.
- `index.html` / `raporlar.html` içindeki `<div class="cards-grid">` yapısına dokunulmaz.
- Push **yok**; yalnızca lokal commit. Yayın kullanıcı onayıyla.
- Dosya kodlaması: UTF-8; BOM durumu korunur (BOM'lu dosya BOM'lu yazılır).
- PowerShell 5.1 uyumluluğu (Windows PowerShell). `pwsh` 7'ye özgü sözdizimi kullanılmaz.
- Tüm HTML enjeksiyonları marker tabanlı ve idempotent olmalı: `<!-- spoody-kesif --> ... <!-- /spoody-kesif -->`, tekrar çalıştırmada önce silinir sonra eklenir.
- Rapor URL kalıbı: `rapor/<sehir>-<gun>-<ay>[-<tur>].html`; türler: `` (hız figürü), `-kilit-yaris`, `-tempo`, `-istatistik`, `-sinif-dusme`, `-degerlendirme`, `-evaluation`.
- Title hedefi `≤ 65` karakter (sonunda `| Spoodyman`), description `140-160` karakter.
- Türkçe karakterler bozulmamalı: `İstanbul`, `Şanlıurfa`, `Ç`, `ş`, `ğ`, `ı`.

**Kapsam düzeltmesi (uygulama öncesi ölçüm):** Tasarımdaki A4 (sitemap `lastmod`) ve A6 (hipodrom şehir sayfalarına rapor listesi) zaten mevcut — `arsiv-uret.ps1` sitemap'e rapor tarihini `lastmod` olarak yazıyor, `hipodrom/*/index.html` "Son raporlar" bölümünde 34 rapor linki var. Bu iki madde plana task olarak alınmadı; doğrulaması Task 5 Step 4'te yapılıyor.

## Review Focus

- **Kodlama bozulması:** Yanlış encoding ile yazılan sayfada `İzmir` → `Ä°zmir` olur. Kontrol: işlem sonrası `İzmir` dosyası içinde `Ä°` geçmemeli.
- **BOM kaybı:** BOM'lu kaynak BOM'suz yazılırsa diff tüm dosyayı kaplar. Kontrol: işlem öncesi/sonrası ilk 3 bayt aynı.
- **Marker çoğalması:** Aynı sayfada iki `spoody-kesif` bloğu → mükerrer link listesi. Kontrol: dosya başına marker sayısı 1.
- **Şehir/tür karışması:** `istanbul-5-aralik-kilit-yaris` ile `istanbul-5-aralik` aynı gruba girmemeli. Kontrol: kilit yarış sayfasında yalnız `-kilit-yaris` linkleri.
- **Kırık iç link:** Silinmiş/yeniden adlandırılmış rapora link → 404. Kontrol: üretilen her `href` için `Test-Path` doğrulaması.
- **IndexNow'ın günlük akışı durdurması:** API 4xx dönerse akış devam etmeli. Kontrol: try/catch + çıkış kodu 0.

---

### Task 1: llms.txt ve robots.txt AI politikası

**Files:**
- Create: `llms.txt`
- Modify: `robots.txt`

**Interfaces:**
- Consumes: yok
- Produces: `https://spoodymann.github.io/spoodymann/llms.txt`; robots'ta AI bot grupları.

- [ ] **Step 1: `llms.txt` dosyasını yaz**

Kök dizinde, aşağıdaki içerikle (UTF-8, BOM'suz):

```markdown
# Spoodyman

> Türkiye at yarışı programları için günlük, ücretsiz hız figürü, kilit yarış, tempo,
> istatistik ve sınıf analizi raporları.

## Nedir
Her yarış günü ve her hipodrom için ayrı rapor sayfası üretilir. Sayfalar tablo hâlinde
erken/kapanış hız figürleri, son 3 ortalama, jokey/antrenör formu ve pist istatistikleri içerir.

## Kanonik yapı
- Ana sayfa: https://spoodymann.github.io/spoodymann/
- Tüm raporlar: https://spoodymann.github.io/spoodymann/raporlar.html
- Arşiv: https://spoodymann.github.io/spoodymann/arsiv/
- Hipodrom sayfaları: https://spoodymann.github.io/spoodymann/hipodrom/<sehir>/
- Rapor sayfası: https://spoodymann.github.io/spoodymann/rapor/<sehir>-<gun>-<ay>[-<tur>].html

## Rapor türleri
- (ek yok): Hız Figürü
- -kilit-yaris: Kilit Yarış Analizi
- -tempo: Tempo / önde giden analizi
- -istatistik: İstatistik ve galop
- -sinif-dusme: Sınıf düşme/yükselme
- -degerlendirme: Sonuç değerlendirmesi

## Güncelleme
Raporlar her gün 22:00-22:30 (TSİ) arasında eklenir; sitemap.xml ve IndexNow ile bildirilir.

## Alıntılama
Sayfa içeriği kaynak gösterilerek alıntılanabilir. Kaynak: Spoodyman, <sayfa URL'si>.
İletişim: spoodymann@gmail.com
```

- [ ] **Step 2: `robots.txt`'i genişlet**

Mevcut iki satır korunur, sonuna AI bot grupları ve llms.txt yorumu eklenir:

```
User-agent: *
Allow: /

User-agent: GPTBot
Allow: /

User-agent: OAI-SearchBot
Allow: /

User-agent: ChatGPT-User
Allow: /

User-agent: PerplexityBot
Allow: /

User-agent: ClaudeBot
Allow: /

User-agent: Google-Extended
Allow: /

Sitemap: https://spoodymann.github.io/spoodymann/sitemap.xml
```

- [ ] **Step 3: Doğrula**

```powershell
Test-Path llms.txt                       # True
(Select-String robots.txt -Pattern '^User-agent:').Count   # 7
Select-String robots.txt -Pattern 'Sitemap:' -Quoteless   # 1 satır
```

- [ ] **Step 4: Commit**

```bash
git add llms.txt robots.txt
git commit -m "feat(seo): llms.txt ve AI bot izinleri"
```

---

### Task 2: IndexNow bildirimi

**Files:**
- Create: `scripts/indexnow.ps1`
- Create: `indexnow-<32hex>.txt` (anahtar dosyası, kök dizin)
- Modify: `scripts/site-yukle-22-30.ps1` (8c sonrası, dosya sonuna yakın)

**Interfaces:**
- Consumes: `rapor/*.html` dosya adları
- Produces: `Submit-IndexNow -Urls <string[]> -WhatIf` davranışı; günlük akışta `& scripts\indexnow.ps1 -Son 20` çağrısı.

- [ ] **Step 1: Anahtar üret ve dosyayı oluştur**

```powershell
$key = -join ((1..32) | ForEach-Object { '{0:x}' -f (Get-Random -Max 16) })
Set-Content -Path "indexnow-$key.txt" -Value $key -Encoding ascii -NoNewline
"indexnow-$key.txt"
```
Dosya adı ve içeriği aynı anahtar olmalı; bu dosya GitHub Pages'te yayınlanır.

- [ ] **Step 2: `scripts/indexnow.ps1` yaz**

Parametreler: `-Son <int>` (en yeni N rapor, varsayılan 20), `-Tum` (tüm raporlar), `-WhatIf`.
Davranış:
1. `$RepoRoot` = script'in bir üst dizini; `$SiteKok = 'https://spoodymann.github.io/spoodymann'`.
2. Anahtar dosyasını `indexnow-*.txt` glob'uyla bul; içeriğini oku; yoksa uyarı verip `exit 0`.
3. Rapor listesi: dosya adından tarih çıkar (`<gun>-<ay>` + yıl varsayılanı 2026), tarihe göre azalan sırala, `-Son` ise ilk N'i al.
4. Gövde: `@{ host='spoodymann.github.io'; key=$key; keyLocation="$SiteKok/indexnow-$key.txt"; urlList=@($urls) } | ConvertTo-Json -Depth 4`.
5. `Invoke-RestMethod -Uri 'https://api.indexnow.org/indexnow' -Method Post -ContentType 'application/json; charset=utf-8' -Body $body -TimeoutSec 30`.
6. Tüm çağrı `try/catch` içinde; hata `Write-Warning` ile yazılır, script `exit 0`.
7. `-WhatIf` ise yalnız `"WHATIF: N URL"` yazar, istek atmaz.

- [ ] **Step 3: Günlük akışa bağla**

`scripts/site-yukle-22-30.ps1` içinde, Pages deploy doğrulaması (8c) bittikten sonra, dosya sonundaki özet yazımından **önce**:

```powershell
try {
    & (Join-Path $RepoRoot 'scripts\indexnow.ps1') -Son 20 | Out-Null
    Write-Output 'OK indexnow: yeni raporlar bildirildi'
} catch {
    Write-Output "UYARI: indexnow basarisiz ($($_.Exception.Message))"
}
```
`$RepoRoot` bu dosyada tanımlı değilse mevcut değişken adı (ör. `$kok`, `$RepoRoot`) kullanılır.

- [ ] **Step 4: Doğrula**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\indexnow.ps1 -Son 5 -WhatIf
# Beklenen: "WHATIF: 5 URL" ve hiç istek atılmaması
```

- [ ] **Step 5: Commit**

```bash
git add scripts/indexnow.ps1 indexnow-*.txt scripts/site-yukle-22-30.ps1
git commit -m "feat(seo): IndexNow bildirimi ve gunluk akis entegrasyonu"
```

---

### Task 3: Rapor içi keşif blokları (`spoody-kesif`)

**Files:**
- Modify: `scripts/rapor-seo.ps1` (fonksiyon eklenecek + çıktıya enjeksiyon)

**Interfaces:**
- Consumes: Task 1-2'den bağımsız; `$RaporDir`, `$AyNo`, `$SehirAd`, `$KisaTur` mevcut değişkenleri.
- Produces: her raporda `<!-- spoody-kesif -->` bloğu; `function KesifBloku([string]$dosyaAdi) -> [string]`.

- [ ] **Step 1: Dosya adı ayrıştırıcı ekle**

`function DosyaCoz([string]$ad)` → `@{ Sehir; Gun; Ay; Tur; Tarih }`.
Regex: `^(?<sehir>[a-z]+)-(?<gun>\d{1,2})-(?<ay>[a-z]+)(?<tur>-(?:kilit-yaris|tempo|istatistik|sinif-dusme|degerlendirme|evaluation))?\.html$`
`Tarih` = `[datetime]` (yıl: dosya git geçmişinden yoksa 2026).

- [ ] **Step 2: Blok üreticisini ekle**

`function KesifBloku([string]$ad)`:
- Tüm `rapor/*.html` dosyalarını `DosyaCoz` ile çöz; çözülemeyenleri atla.
- Grup: aynı `Sehir` **ve** aynı `Tur`.
- `Onceki` = tarihi küçük en yakın, `Sonraki` = tarihi büyük en yakın.
- `Son5` = aynı grupta tarihe göre azalan ilk 5 (kendisi hariç).
- HTML (mevcut nav ile aynı inline stil):
```html
<!-- spoody-kesif -->
<div style="margin:14px 0 0;padding:8px 10px;background:#f7f9fc;border:1px solid #c3d2e6;border-radius:4px;font:12px/1.7 Arial,sans-serif;color:#1c2c3f">
<div style="font-weight:700;margin-bottom:4px">Aynı hipodromda diğer raporlar</div>
<a href="X" style="color:#1f4e9c;font-weight:700;text-decoration:none">Önceki gün</a> ·
<a href="Y" style="color:#1f4e9c;font-weight:700;text-decoration:none">Sonraki gün</a>
<ul style="margin:6px 0 0;padding-left:18px">
  <li><a href="Z" style="color:#1f4e9c;text-decoration:none">Başlık</a></li>  <!-- 5 adet -->
</ul>
</div>
<!-- /spoody-kesif -->
```
- Link hedefleri **yalnız** `Test-Path` ile doğrulanmış dosyalar olmalı; var olmayan dosya linklenmez.
- Önceki/sonraki yoksa o satır hiç yazılmaz.

- [ ] **Step 3: Enjeksiyonu bağla**

Ana döngüde, `spoody-seo` / `spoody-ld` temizliğinin yanına `$c = [regex]::Replace($c, '(?is)<!-- spoody-kesif -->.*?<!-- /spoody-kesif -->\s*', '')` ekle; blok, `<!-- spoody-nav -->` div'inin **hemen ardına** yerleştirilir (yoksa `</body>` öncesi).

- [ ] **Step 4: Tek dosyada dene**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\rapor-seo.ps1 -Files izmir-6-aralik.html -WhatIf
# Sonra gerçek:
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\rapor-seo.ps1 -Files izmir-6-aralik.html
Select-String rapor\izmir-6-aralik.html -Pattern 'spoody-kesif' | Measure-Object | % Count   # 2 (aç+kap)
```

- [ ] **Step 5: Idempotanlığı doğrula**

Aynı komutu ikinci kez çalıştır; `spoody-kesif` sayısı **hâlâ 2** olmalı (4 değil).

- [ ] **Step 6: Commit**

```bash
git add scripts/rapor-seo.ps1 rapor/izmir-6-aralik.html
git commit -m "feat(seo): raporlarda onceki/sonraki gun ve ayni hipodrom kesif blogu"
```

---

### Task 4: Başlık ve description niyet kuralları

**Files:**
- Modify: `scripts/rapor-seo.ps1` (`$KisaTur`, `AciklamaYap`, title satırı ~190)

**Interfaces:**
- Consumes: Task 3'teki `DosyaCoz` (tür bilgisi için kullanılabilir)
- Produces: `KisaTur` haritası yeni değerlerle; `AciklamaYap` yeni metinler.

- [ ] **Step 1: `$KisaTur` değerlerini güncelle**

| tür | yeni değer |
|---|---|
| `` | `Hız Figürleri ve Tahmin` |
| `-kilit-yaris` | `Kilit Yarış Analizi ve Tahmin` |
| `-tempo` | `Tempo Analizi` |
| `-istatistik` | `İstatistik ve Galop Analizi` |
| `-sinif-dusme` | `Sınıf Düşme Analizi` |
| `-degerlendirme` / `-evaluation` | `Sonuç Değerlendirmesi` |

- [ ] **Step 2: `AciklamaYap` metinlerini güncelle**

Her metin 140-160 karakter, tür adı + "tahmin/analiz" + "ücretsiz" içerir. Örnek (ek yok):
`"{Şehir} {tarih} at yarışı programı: koşu bazında erken ve kapanış hız figürleri, son 3 ortalama, jokey formu. Ücretsiz günlük tahmin raporu."`

Diğer türler aynı kalıpla (kilit/tempo/istatistik/sınıf/değerlendirme) yeniden yazılır.

- [ ] **Step 3: 20 örnek sayfada önizleme üret**

```powershell
$ornek = Get-ChildItem rapor\*.html | Sort-Object LastWriteTime -Descending |
         Select-Object -First 20 -ExpandProperty Name
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\rapor-seo.ps1 -Files $ornek -WhatIf
```
`-WhatIf` çıktısında her dosya için `TITLE: ... (n karakter)` ve `DESC: ... (n karakter)` yazdırılır (bu çıktı `-WhatIf` dalına eklenir).

- [ ] **Step 4: Uzunluk ve karakter kontrolü**

```powershell
# 65 karakteri aşan başlık sayısı
$asiri = Select-String rapor\*.html -Pattern '<title>(.{66,})</title>' | Measure-Object
$asiri.Count   # hedef: 0 (birkaç istisna kabul, elle listelenir)
```

- [ ] **Step 5: Commit**

```bash
git add scripts/rapor-seo.ps1
git commit -m "feat(seo): baslik ve description arama niyetine gore guncellendi"
```

---

### Task 5: Toplu uygulama ve doğrulama

**Files:**
- Modify: tüm `rapor/*.html` (1.356 dosya, script ile)

**Interfaces:**
- Consumes: Task 3 + Task 4 çıktıları
- Produces: güncellenmiş rapor sayfaları; doğrulama çıktısı.

- [ ] **Step 1: Depo dışına yedek al**

```powershell
$y = 'C:\Users\Monster\ga-rapor\yedek\rapor-20261206'
New-Item -ItemType Directory -Path $y -Force | Out-Null
Copy-Item rapor\*.html $y -Force
(Get-ChildItem $y | Measure-Object).Count   # 1356
```

- [ ] **Step 2: Temiz git durumu doğrula**

```bash
git status --short
```
Beklenen: yalnız Task 1-4 commit'lerinden sonra boş olması (`git status` temiz).

- [ ] **Step 3: Toplu çalıştır**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\rapor-seo.ps1 -Tum
```

- [ ] **Step 4: Bütünlük kontrolleri**

```powershell
$f = Get-ChildItem rapor\*.html
"dosya: $($f.Count)"
"kesif blogu eksik: " + ($f | Where-Object { -not (Select-String $_.FullName -Pattern 'spoody-kesif' -Quiet) }).Count   # 0
"marker cifti: " + ($f | Where-Object { (Select-String $_.FullName -Pattern 'spoody-kesif' -AllMatches).Matches.Count -ne 2 }).Count   # 0
"bozuk kodlama: " + ($f | Where-Object { (Get-Content $_.FullName -Raw) -match 'Ä°|Ã¼|ÅŸ' }).Count                  # 0
"kirik link: " + ($f | ForEach-Object { $d=$_.DirectoryName; [regex]::Matches((Get-Content $_.FullName -Raw),'href="([^"#]+\.html)"') | ForEach-Object { $p=Join-Path $d $_.Groups[1].Value; if(-not (Test-Path $p)){ "$($_.Value)" } } } | Measure-Object).Count  # 0
```

- [ ] **Step 5: Örneklem görsel kontrolü**
Rastgele 5 raporu tarayıcıda aç (`rapor/<dosya>`), şunları gözle doğrula:
başlık satırı doğru, "Aynı hipodromda diğer raporlar" bloğu görünür, önceki/sonraki linkler çalışır, Türkçe karakterler bozulmamış.

- [ ] **Step 6: Commit**

```bash
git add rapor/
git commit -m "feat(seo): tum raporlarda baslik, description ve kesif bloklari"
```

---

### Task 6: Paylaşım kuyruğu (C)

**Files:**
- Create: `scripts/paylasim-kuyrugu.ps1`
- Produces: `daily-flow/paylasim-kuyrugu.md`

**Interfaces:**
- Consumes: `rapor/*.html` (o günün dosyaları)
- Produces: Markdown dosyası; her gönderi 240 karakter altı, UTM'li link.

- [ ] **Step 1: Script iskeleti**

Parametre: `-Tarih 'dd/MM/yyyy'` (varsayılan bugün), `-Gun 7` (kaç gün için üretileceği).
Çıktı bölümü: her gün için `## <tarih>` ve 3 gönderi:
1. Günün öne çıkan raporu (en çok koşu içeren şehir).
2. Kilit yarış raporu (varsa).
3. İstatistik/tempo raporu (varsa).
Link biçimi: `https://spoodymann.github.io/spoodymann/rapor/<dosya>?utm_source=x&utm_medium=social&utm_campaign=<tur>`
Metin kalıbı: `"{Şehir} {gün} {ay}: {tür} hazır. {tek cümle özet}"` — emoji yok, 240 karakter sınırı.

- [ ] **Step 2: Üret ve kontrol et**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\paylasim-kuyrugu.ps1 -Gun 7
Get-Content daily-flow\paylasim-kuyrugu.md -TotalCount 25
```
Beklenen: 7 gün × 3 gönderi, her linkte `utm_source=x`.

- [ ] **Step 3: Commit**

```bash
git add scripts/paylasim-kuyrugu.ps1 daily-flow/paylasim-kuyrugu.md
git commit -m "feat(dagitim): UTM'li paylasim kuyrugu ureteci"
```

---

## Kapanış

- [ ] `git log --oneline -8` ile 6 commit görünür.
- [ ] `git status` temiz.
- [ ] Kullanıcı dönünce: `git push` (onayıyla) → GitHub Pages yayını → 24 saat sonra IndexNow/Search Console kontrolü.
