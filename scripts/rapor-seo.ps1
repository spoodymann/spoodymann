# ============================================================
#  Rapor SEO duzeltici
#  - title:  "{Sehir} {Gun} {Ay} {Yil} {KisaTur} | Spoodyman"
#  - H1:     "{Sehir} {Gun} {Ay} {Yil} {UzunTur}" (tek H1)
#  - meta description, canonical, OG/Twitter
#  - her rapora 4 ic link (Ana Sayfa / Arsiv / Raporlar / Rehber) + alt link
#
#  Kullanim:
#    powershell -File .\scripts\rapor-seo.ps1 -Tum
#    powershell -File .\scripts\rapor-seo.ps1 -Files adana-6-aralik.html,...
# ============================================================
param(
    [string[]]$Files = @(),
    [switch]$Tum,
    [switch]$WhatIf,
    [string]$SiteKok = 'https://spoodymann.github.io/spoodymann'
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$RaporDir = Join-Path $RepoRoot 'rapor'

$AyNo = @{ ocak=1; subat=2; mart=3; nisan=4; mayis=5; haziran=6; temmuz=7; agustos=8; eylul=9; ekim=10; kasim=11; aralik=12 }
$AyAd = @{ ocak='Ocak'; subat='Şubat'; mart='Mart'; nisan='Nisan'; mayis='Mayıs'; haziran='Haziran'; temmuz='Temmuz'; agustos='Ağustos'; eylul='Eylül'; ekim='Ekim'; kasim='Kasım'; aralik='Aralık' }
$SehirAd = @{
    adana='Adana'; ankara='Ankara'; antalya='Antalya'; bursa='Bursa'; diyarbakir='Diyarbakır';
    elazig='Elazığ'; istanbul='İstanbul'; izmir='İzmir'; kocaeli='Kocaeli'; sanliurfa='Şanlıurfa';
    veliefendi='Veliefendi'
}
$KisaTur = @{
    ''='Hız Figürü'; '-kilit-yaris'='Kilit Yarış'; '-tempo'='Tempo'; '-istatistik'='İstatistik';
    '-sinif-dusme'='Sınıf Analizi'; '-degerlendirme'='Sonuç Değerlendirmesi'; '-evaluation'='Sonuç Değerlendirmesi'
}
$UzunTur = @{
    ''='Hız Figürü Raporu'; '-kilit-yaris'='Kilit Yarış Analizi'; '-tempo'='Tempo Analizi';
    '-istatistik'='İstatistik ve Galoplar'; '-sinif-dusme'='Sınıf Düşme/Yükselme Analizi';
    '-degerlendirme'='Sonuç Değerlendirmesi'; '-evaluation'='Sonuç Değerlendirmesi'
}

function SehirGoster([string]$s) {
    if ($SehirAd.ContainsKey($s)) { return $SehirAd[$s] }
    if ($s.Length -eq 0) { return $s }
    return $s.Substring(0,1).ToUpper() + $s.Substring(1)
}

function AciklamaYap([string]$tur, [string]$sehir, [string]$tarih, [bool]$spoody = $false) {
    $fig = if ($spoody) { 'Spoody figürü' } else { 'hız figürü' }
    $figler = if ($spoody) { 'Spoody figürleri' } else { 'hız figürleri' }
    switch ($tur) {
        '' { return "$sehir $tarih programındaki koşular için erken/kapanış $figler, son 3 ortalama ve form analizi. Ücretsiz günlük rapor." }
        '-kilit-yaris' { return "$sehir $tarih programında sıcak form ve referans grup karşılaştırmalarıyla kilit yarış tespitleri. Ücretsiz günlük rapor." }
        '-tempo' { return "$sehir $tarih koşuları için tempo analizi: önde giden figürleri, erken hız top-3 ve frontrunner güven seviyeleri." }
        '-istatistik' { return "$sehir $tarih programı için pist eğilimi, dikkat çekici galoplar, jokey/antrenör ve ara veren at istatistikleri." }
        '-sinif-dusme' { return "$sehir $tarih koşularında sınıf düşen, yükselen ve nötr atların 1.lik ikramiyesi karşılaştırması." }
        default { return "$sehir $tarih yarış sonuçlarının $fig metrikleriyle değerlendirmesi (Erken/Kapanış/Son 3 Ort./Son Hız)." }
    }
}

function RenkDuzenle([string]$html) {
    $map = @{
        '#b07d10' = '#7a5a00'
        '#7a8797' = '#4f5b68'
        '#168a25' = '#0f6e1e'
        '#008f00' = '#007000'
        '#5c6f85' = '#45566a'
    }
    foreach ($k in $map.Keys) {
        $html = [regex]::Replace($html, [regex]::Escape($k), $map[$k], [Text.RegularExpressions.RegexOptions]::IgnoreCase)
    }
    return $html
}

function RankBaslik([string]$html) {
    if ($html -notmatch '<table class="rank') { return $html }
    return [regex]::Replace($html, '(?is)<table class="rank[^"]*"[^>]*>.*?</table>', {
        param($tm)
        $t = $tm.Value

        # eski split (At + tam metin) -> colspan
        $t = [regex]::Replace($t, '(?is)<thead>\s*<tr>\s*<th[^>]*>\s*At\s*</th>\s*<th[^>]*>(.*?)</th>\s*</tr>\s*</thead>', '<thead><tr><th scope="colgroup" colspan="2">$1</th></tr></thead>', 1)
        # 3 sutun eski split -> colspan
        $t = [regex]::Replace($t, '(?is)<thead>\s*<tr>\s*<th[^>]*>\s*At\s*</th>\s*<th[^>]*>\s*Son Hız\s*</th>\s*<th[^>]*>\s*J/A Form\s*</th>\s*</tr>\s*</thead>', '<thead><tr><th scope="colgroup" colspan="3">Son Hız — J/A Form</th></tr></thead>', 1)

        # 2 sutun colspan -> iki satirli baslik
        $t = [regex]::Replace($t, '(?is)<thead>\s*<tr>\s*<th[^>]*colspan="2"[^>]*>(.*?)</th>\s*</tr>\s*</thead>', {
            param($hm)
            $parts = ($hm.Groups[1].Value.Trim() -split '\s+')
            $iki = $parts -join '<br>'
            return "<thead><tr><th scope=""col"">At<br>No</th><th scope=""col"">$iki</th></tr></thead>"
        }, 1)

        # 3 sutun colspan -> iki satirli baslik
        $t = [regex]::Replace($t, '(?is)<thead>\s*<tr>\s*<th[^>]*colspan="3"[^>]*>.*?</th>\s*</tr>\s*</thead>', '<thead><tr><th scope="col">At<br>No</th><th scope="col">Son<br>Hız</th><th scope="col">J/A<br>Form</th></tr></thead>', 1)

        return $t
    })
}

function MainEkle([string]$html) {
    if ($html -match 'role="main"') { return $html }
    if ($html -match '<main[\s>]') { return $html }
    if ($html -match '<div class="page"') {
        return [regex]::Replace($html, '<div class="page"', '<div class="page" role="main"', 1)
    }
    return $html
}

function Erisilebilirlik([string]$html) {
    if ($html -notmatch '<table') { return $html }
    $headingMatches = [regex]::Matches($html, '(?is)<h[23][^>]*>(.*?)</h[23]>')
    $hi = 0
    $headingText = 'Koşu verileri'
    $sb = New-Object System.Text.StringBuilder
    $cursor = 0
    foreach ($m in [regex]::Matches($html, '(?is)<table[^>]*>')) {
        [void]$sb.Append($html.Substring($cursor, $m.Index - $cursor))
        [void]$sb.Append($m.Value)

        while ($hi -lt $headingMatches.Count -and $headingMatches[$hi].Index -lt $m.Index) {
            $raw = [regex]::Replace($headingMatches[$hi].Groups[1].Value, '<[^>]+>', ' ')
            $raw = [System.Net.WebUtility]::HtmlDecode($raw)
            $raw = ($raw -replace '\s+', ' ').Trim()
            if ($raw -ne '') { $headingText = $raw }
            $hi++
        }

        $after = $m.Index + $m.Length
        $kalan = $html.Substring($after, [Math]::Min(40, $html.Length - $after))
        if ($kalan -notmatch '^\s*<caption') {
            $cap = $headingText
            if ($cap.Length -gt 110) { $cap = $cap.Substring(0, 110).Trim() + '…' }
            $cap = [System.Net.WebUtility]::HtmlEncode($cap)
            [void]$sb.Append("<caption style=""position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%);white-space:nowrap"">$cap</caption>")
        }
        $cursor = $after
    }
    [void]$sb.Append($html.Substring($cursor))
    $sonuc = $sb.ToString()
    $sonuc = [regex]::Replace($sonuc, '(?i)<th(?=[\s>])(?![^>]*\bscope=)', '<th scope="col"')
    return $sonuc
}

# ---------- yil haritasi (git eklenme tarihi) ----------
$gitTarih = @{}
try {
    $raw = & git -C $RepoRoot log --diff-filter=A --name-only --format="C:%ad" --date=short -- "rapor/*.html" 2>$null
    $curDate = $null
    foreach ($line in $raw) {
        if ($line -like 'C:*') { $curDate = $line.Substring(2).Trim() }
        elseif ($line.Trim() -ne '') { $gitTarih[$line.Trim()] = $curDate }
    }
} catch { }

# ---------- dosya listesi ----------
if ($Tum) {
    $hedef = Get-ChildItem $RaporDir -Filter '*.html' -File
} else {
    $hedef = @()
    foreach ($n in $Files) {
        $p = Join-Path $RaporDir $n
        if (Test-Path $p) { $hedef += (Get-Item $p) }
    }
}

$islenen = 0; $atlanan = 0
foreach ($f in $hedef) {
    if ($f.Name -like '*ayni_yuzey*') { $atlanan++; continue }
    $m = [regex]::Match($f.Name, '^([a-z_]+)-(\d{1,2})-([a-z]+)(-[a-z-]+)?\.html$')
    if (-not $m.Success) { $atlanan++; continue }
    $sehirSlug = $m.Groups[1].Value
    if ($sehirSlug -like 'general*') { $atlanan++; continue }
    $ayKey = $m.Groups[3].Value
    if (-not $AyNo.ContainsKey($ayKey)) { $atlanan++; continue }
    $gun = [int]$m.Groups[2].Value
    $tur = $m.Groups[4].Value

    # yil: git eklenme tarihine en yakin yil
    $refStr = $gitTarih["rapor/$($f.Name)"]
    if (-not $refStr) { $refStr = $f.LastWriteTime.ToString('yyyy-MM-dd') }
    $ref = [datetime]::ParseExact($refStr, 'yyyy-MM-dd', $null)
    $adaylar = @()
    foreach ($y in @(($ref.Year - 1), $ref.Year, ($ref.Year + 1))) {
        try { $adaylar += (Get-Date -Year $y -Month $AyNo[$ayKey] -Day $gun) } catch { }
    }
    if ($adaylar.Count -eq 0) { $atlanan++; continue }
    $tarih = $adaylar | Sort-Object { [math]::Abs(($_ - $ref).TotalDays) } | Select-Object -First 1

    $sehir = SehirGoster $sehirSlug
    $tarihMetin = "$gun $($AyAd[$ayKey]) $($tarih.Year)"
    $spoodyAd = ($tarih -ge [datetime]'2026-12-27')
    if ($tur -eq '' -and $spoodyAd) {
        $kisa = 'Spoody Figürü'
        $uzun = 'Spoody Figürü Raporu'
    } else {
        $kisa = if ($KisaTur.ContainsKey($tur)) { $KisaTur[$tur] } else { $tur.TrimStart('-') }
        $uzun = if ($UzunTur.ContainsKey($tur)) { $UzunTur[$tur] } else { $tur.TrimStart('-') }
    }
    $title = "$sehir $tarihMetin $kisa | Spoodyman"
    $h1Text = "$sehir $tarihMetin $uzun"
    $desc = AciklamaYap $tur $sehir $tarihMetin $spoodyAd
    $rehberMetin = if ($spoodyAd) { 'Spoody Figürü Nedir?' } else { 'Hız Figürü Nedir?' }
    $canonical = "$SiteKok/rapor/$($f.Name)"
    $ogImage = "$SiteKok/og/$([IO.Path]::GetFileNameWithoutExtension($f.Name)).png"

    $c = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8)
    if ($spoodyAd) {
        $c = $c -replace '>Hız Figürü Nedir\?</a>', '>Spoody Figürü Nedir?</a>'
    }
    $bom = $false
    $bytes = [IO.File]::ReadAllBytes($f.FullName)
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { $bom = $true }

    # lang
    $c = [regex]::Replace($c, '<html(?![^>]*\blang=)([^>]*)>', '<html lang="tr"$1>', 1)

    # title
    if ($c -match '(?is)<title>.*?</title>') {
        $c = [regex]::Replace($c, '(?is)<title>.*?</title>', "<title>$title</title>", 1)
    } else {
        $c = $c -replace '</head>', "<title>$title</title>`r`n</head>"
    }

    # eski yonetilen etiketleri temizle
    $c = [regex]::Replace($c, '(?is)<meta\s+name="description"[^>]*>\s*', '')
    $c = [regex]::Replace($c, '(?is)<link\s+rel="canonical"[^>]*>\s*', '')
    $c = [regex]::Replace($c, '(?is)<meta\s+(?:property="og:[^"]+"|name="twitter:[^"]+")[^>]*>\s*', '')
    $c = [regex]::Replace($c, '(?is)<!-- spoody-seo -->.*?<!-- /spoody-seo -->\s*', '')
    $c = [regex]::Replace($c, '(?is)<!-- spoody-ld -->.*?<!-- /spoody-ld -->\s*', '')

    # Article + BreadcrumbList JSON-LD
    $tarihIso = $tarih.ToString('yyyy-MM-dd')
    $ldNesne = @{
        '@context' = 'https://schema.org'
        '@graph' = @(
            @{
                '@type' = 'Article'
                '@id' = "$canonical#article"
                'headline' = $h1Text
                'description' = $desc
                'image' = $ogImage
                'inLanguage' = 'tr'
                'datePublished' = "$($tarihIso)T06:00:00+03:00"
                'dateModified' = "$($tarihIso)T06:00:00+03:00"
                'author' = @{ '@id' = "$SiteKok/hakkinda.html#yazar" }
                'publisher' = @{ '@id' = "$SiteKok/#organization" }
                'mainEntityOfPage' = @{ '@type' = 'WebPage'; '@id' = $canonical }
                'about' = @{
                    '@type' = 'Place'
                    'name' = "$sehir Hipodromu"
                    'address' = @{ '@type' = 'PostalAddress'; 'addressCountry' = 'TR'; 'addressLocality' = $sehir }
                }
                'isPartOf' = @{ '@id' = "$SiteKok/#website" }
            },
            @{
                '@type' = 'BreadcrumbList'
                'itemListElement' = @(
                    @{ '@type' = 'ListItem'; 'position' = 1; 'name' = 'Ana Sayfa'; 'item' = "$SiteKok/" },
                    @{ '@type' = 'ListItem'; 'position' = 2; 'name' = 'Raporlar'; 'item' = "$SiteKok/raporlar.html" },
                    @{ '@type' = 'ListItem'; 'position' = 3; 'name' = 'Arşiv'; 'item' = "$SiteKok/arsiv/" },
                    @{ '@type' = 'ListItem'; 'position' = 4; 'name' = $h1Text; 'item' = $canonical }
                )
            }
        )
    }
    $ldJson = ($ldNesne | ConvertTo-Json -Depth 10)

    $headBlok = @"
<!-- spoody-seo -->
<meta name="description" content="$desc">
<link rel="canonical" href="$canonical">
<link rel="icon" href="../favicon.svg" type="image/svg+xml">
<link rel="icon" href="../assets/logo.png" type="image/png">
<link rel="stylesheet" href="../css/yorum.css">
<link rel="stylesheet" href="../css/paylas.css">
<meta property="og:type" content="article">
<meta property="og:locale" content="tr_TR">
<meta property="og:site_name" content="Spoodyman">
<meta property="og:title" content="$sehir $tarihMetin $kisa">
<meta property="og:description" content="$desc">
<meta property="og:url" content="$canonical">
<meta property="og:image" content="$ogImage">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="$h1Text">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:image" content="$ogImage">
<!-- /spoody-seo -->
<!-- spoody-ld -->
<script type="application/ld+json">
$ldJson
</script>
<!-- /spoody-ld -->
</head>
"@
    $c = $c -replace '</head>', $headBlok.TrimStart()

    # H1: coklu ise hepsini H2'ye indir, tek H1 ekle
    $h1ler = [regex]::Matches($c, '(?is)<h1[^>]*>.*?</h1>')
    $h1Ekle = $false
    if ($h1ler.Count -gt 1) {
        $c = [regex]::Replace($c, '<h1', '<h2')
        $c = [regex]::Replace($c, '</h1>', '</h2>')
        $h1Ekle = $true
    } elseif ($h1ler.Count -eq 1) {
        $c = [regex]::Replace($c, '(?is)<h1[^>]*>.*?</h1>', "<h1>$h1Text</h1>", 1)
    } else {
        $h1Ekle = $true
    }

    # ust gezinme + gerekirse H1
    if ($c -notmatch '<!-- spoody-nav -->') {
        $nav = @"
<!-- spoody-nav -->
<div style="margin:0 0 10px;padding:7px 10px;background:#eef5ff;border:1px solid #9bb7db;border-radius:4px;font:12px/1.6 Arial,sans-serif;color:#1c2c3f">
<a href="../index.html" style="color:#1f4e9c;font-weight:700;text-decoration:none">Ana Sayfa</a>
<span style="color:#8aa0b8"> · </span>
<a href="../arsiv/" style="color:#1f4e9c;font-weight:700;text-decoration:none">Rapor Arşivi</a>
<span style="color:#8aa0b8"> · </span>
<a href="../raporlar.html" style="color:#1f4e9c;font-weight:700;text-decoration:none">Raporlar</a>
<span style="color:#8aa0b8"> · </span>
<a href="../hipodrom/$sehirSlug/" style="color:#1f4e9c;font-weight:700;text-decoration:none">$sehir</a>
<span style="color:#8aa0b8"> · </span>
<a href="hiz-figur-rehberi.html" style="color:#1f4e9c;font-weight:700;text-decoration:none">$rehberMetin</a>
</div>
"@
        if ($h1Ekle) {
            $nav += "`r`n<h1 style=""font:700 20px/1.25 Arial,sans-serif;margin:0 0 10px;padding:0;color:#161a20"">$h1Text</h1>"
            $h1Ekle = $false
        }
        $c = [regex]::Replace($c, '<body[^>]*>', { param($mm) $mm.Value + "`r`n" + $nav }, 1)
    } elseif ($h1Ekle) {
        $h1Html = "<h1 style=""font:700 20px/1.25 Arial,sans-serif;margin:0 0 10px;padding:0;color:#161a20"">$h1Text</h1>"
        $c = [regex]::Replace($c, '<body[^>]*>', { param($mm) $mm.Value + "`r`n" + $h1Html }, 1)
    }

    # mevcut nav'a sehir hub linki ekle (onceki surumlerde yoktu)
    $hipHref = "../hipodrom/$sehirSlug/"
    if ($c -notmatch [regex]::Escape("href=""$hipHref""")) {
        $hipLink = "<a href=""$hipHref"" style=""color:#1f4e9c;font-weight:700;text-decoration:none"">$sehir</a>`r`n<span style=""color:#8aa0b8""> · </span>`r`n"
        $c = [regex]::Replace($c, '(?m)^<a href="hiz-figur-rehberi\.html"', ($hipLink + '<a href="hiz-figur-rehberi.html"'), 1)
    }

    # paylasim cubugu (yorumlarin ustunde)
    $encUrl = [uri]::EscapeDataString($canonical)
    $encTitle = [uri]::EscapeDataString($h1Text)
    if ($c -notmatch '<!-- spoody-paylas -->') {
        $paylas = @"
<!-- spoody-paylas -->
<div class="spoody-paylas" aria-label="Bu raporu paylaş">
  <span class="spoody-paylas__etiket">Paylaş</span>
  <a href="https://twitter.com/intent/tweet?text=$encTitle&amp;url=$encUrl" target="_blank" rel="noopener">X</a>
  <a href="https://wa.me/?text=$encTitle%20$encUrl" target="_blank" rel="noopener">WhatsApp</a>
  <a href="https://t.me/share/url?url=$encUrl&amp;text=$encTitle" target="_blank" rel="noopener">Telegram</a>
  <a href="https://www.facebook.com/sharer/sharer.php?u=$encUrl" target="_blank" rel="noopener">Facebook</a>
  <button type="button" class="spoody-paylas__kopyala" data-url="$canonical">Bağlantıyı kopyala</button>
</div>
<script src="../js/paylas.js" defer></script>
<!-- /spoody-paylas -->
"@
        if ($c -match '<!-- spoody-yorum -->') {
            $c = $c -replace '<!-- spoody-yorum -->', ($paylas + "`r`n<!-- spoody-yorum -->")
        } elseif ($c -match '<!-- spoody-foot -->') {
            $c = $c -replace '<!-- spoody-foot -->', ($paylas + "`r`n<!-- spoody-foot -->")
        } else {
            $c = $c -replace '</body>', ($paylas + "`r`n</body>")
        }
    }

    # yorum bolumu (alt linkin ustunde)
    if ($c -notmatch '<!-- spoody-yorum -->') {
        $yorum = @"
<!-- spoody-yorum -->
<section class="spoody-yorum" id="yorumlar" aria-labelledby="yorumlar-baslik">
  <h2 id="yorumlar-baslik">Yorumlar</h2>
  <p class="spoody-yorum__not">Görüşünü yaz; sorularına buradan cevap veriyorum. Yorumlar Telegram hesabıyla gönderilir.</p>
  <div id="spoody-yorum-alan" class="spoody-yorum__alan" data-sayfa="$canonical" data-baslik="$h1Text"></div>
  <noscript><p class="spoody-yorum__not">Yorumlar için JavaScript gerekiyor. Görüşünü <a href="mailto:spoodymann@gmail.com">e-posta ile</a> gönderebilirsin.</p></noscript>
</section>
<script src="../js/yorum-config.js" defer></script>
<script src="../js/yorum.js" defer></script>
<!-- /spoody-yorum -->
"@
        if ($c -match '<!-- spoody-foot -->') {
            $c = $c -replace '<!-- spoody-foot -->', ($yorum + "`r`n<!-- spoody-foot -->")
        } else {
            $c = $c -replace '</body>', ($yorum + "`r`n</body>")
        }
    }

    # alt link
    if ($c -notmatch '<!-- spoody-foot -->') {
        $foot = @"
<!-- spoody-foot -->
<div style="margin:14px 0 4px;padding-top:8px;border-top:1px solid #b8cdee;font:11px/1.6 Arial,sans-serif;color:#5c6f85">
<a href="../index.html" style="color:#1f4e9c;text-decoration:none">Ana Sayfa</a> ·
<a href="../arsiv/" style="color:#1f4e9c;text-decoration:none">Rapor Arşivi</a> ·
<a href="../raporlar.html" style="color:#1f4e9c;text-decoration:none">Tüm raporlar</a>
</div>
</body>
"@
        $c = $c -replace '</body>', $foot.TrimStart()
    }

    # erisilebilirlik: renk kontrasti, rank basligi, main landmark, caption/scope
    $c = RenkDuzenle $c
    $c = RankBaslik $c
    $c = MainEkle $c
    $c = Erisilebilirlik $c

    if ($WhatIf) {
        Write-Output "WHATIF: $($f.Name) -> $title"
    } else {
        [IO.File]::WriteAllText($f.FullName, $c, (New-Object Text.UTF8Encoding($bom)))
    }
    $islenen++
}

Write-Output "OK rapor-seo: $islenen dosya islendi, $atlanan atlandi"

# 5. Istatistik raporlarina almanac gorunumu (CSS + temiz markup). Idempotent.
$istGorunum = Join-Path $PSScriptRoot 'istatistik-gorunum.py'
if ((Test-Path $istGorunum) -and -not $WhatIf) {
    try {
        & python $istGorunum (Join-Path (Split-Path $PSScriptRoot -Parent) 'rapor') | Out-Null
    } catch {
        Write-Output "UYARI: istatistik-gorunum basarisiz ($($_.Exception.Message))"
    }
}

# 5b. Kilit yaris raporlari: yalnizca 6 Aralik 2026 ve sonrasi. Idempotent.
$kilitGorunum = Join-Path $PSScriptRoot 'kilit-gorunum.py'
if ((Test-Path $kilitGorunum) -and -not $WhatIf) {
    try {
        & python $kilitGorunum (Join-Path (Split-Path $PSScriptRoot -Parent) 'rapor') | Out-Null
    } catch {
        Write-Output "UYARI: kilit-gorunum basarisiz ($($_.Exception.Message))"
    }
}

# 5c. Tum raporlarda <th> icine kacmis <br> parcalarini temizle. Idempotent.
$thOnarim = Join-Path $PSScriptRoot 'th-onarim.py'
if ((Test-Path $thOnarim) -and -not $WhatIf) {
    try {
        & python $thOnarim (Join-Path (Split-Path $PSScriptRoot -Parent) 'rapor') | Out-Null
    } catch {
        Write-Output "UYARI: th-onarim basarisiz ($($_.Exception.Message))"
    }
}

# 5d. Sinif dusme raporlari: yalnizca 6 Aralik 2026 ve sonrasi. Idempotent.
$sinifGorunum = Join-Path $PSScriptRoot 'sinif-gorunum.py'
if ((Test-Path $sinifGorunum) -and -not $WhatIf) {
    try {
        & python $sinifGorunum (Join-Path (Split-Path $PSScriptRoot -Parent) 'rapor') | Out-Null
    } catch {
        Write-Output "UYARI: sinif-gorunum basarisiz ($($_.Exception.Message))"
    }
}

# 5e. Beyer raporlari: baslik/satir cizgi hizasi CSS'i. Idempotent.
$beyerGorunum = Join-Path $PSScriptRoot 'beyer-gorunum.py'
if ((Test-Path $beyerGorunum) -and -not $WhatIf) {
    try {
        & python $beyerGorunum (Join-Path (Split-Path $PSScriptRoot -Parent) 'rapor') | Out-Null
    } catch {
        Write-Output "UYARI: beyer-gorunum basarisiz ($($_.Exception.Message))"
    }
}
