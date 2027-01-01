# ============================================================
#  Hipodrom hub sayfalari
#  - hipodrom/index.html          : tum hipodromlar
#  - hipodrom/<sehir>/index.html  : sehir hub (son raporlar, aylar, tipler)
#  - og/hipodrom-<sehir>.png      : sehir OG gorseli
#  - sitemap.xml                  : eksik hub URL'lerini ekler
#  - index.html                   : spoody-hipodromlar blogunu gunceller
# ============================================================
param(
    [switch]$WhatIf,
    [switch]$Force,
    [string]$SiteKok = 'https://spoodymann.github.io/spoodymann'
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$RepoRoot = Split-Path -Parent $PSScriptRoot
$RaporDir = Join-Path $RepoRoot 'rapor'
$HipDir = Join-Path $RepoRoot 'hipodrom'
$OgDir = Join-Path $RepoRoot 'og'
$SitemapYol = Join-Path $RepoRoot 'sitemap.xml'
$IndexYol = Join-Path $RepoRoot 'index.html'
$Utf8 = New-Object System.Text.UTF8Encoding($false)

$AyNoMap = @{ ocak=1; subat=2; mart=3; nisan=4; mayis=5; haziran=6; temmuz=7; agustos=8; eylul=9; ekim=10; kasim=11; aralik=12 }
$AyAdDizi = @('', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık')
$SehirAdMap = @{
    adana='Adana'; ankara='Ankara'; antalya='Antalya'; bursa='Bursa'; diyarbakir='Diyarbakır';
    elazig='Elazığ'; istanbul='İstanbul'; izmir='İzmir'; kocaeli='Kocaeli'; sanliurfa='Şanlıurfa'
}
$TurAdMap = @{
    ''='Hız Figürü'; '-kilit-yaris'='Kilit Yarış'; '-tempo'='Tempo'; '-istatistik'='İstatistik';
    '-tek-sayfa'='Spoody figürü raporu'; '-sinif-dusme'='Sınıf Analizi'; '-degerlendirme'='Değerlendirme'; '-evaluation'='Değerlendirme'
}

function TarihMetin($t) { return "$($t.Day) $($AyAdDizi[$t.Month]) $($t.Year)" }

# ---------- 1. Tara ----------
$kayitlar = New-Object System.Collections.Generic.List[object]
foreach ($f in Get-ChildItem $RaporDir -Filter '*.html' -File) {
    if ($f.Name -like '*ayni_yuzey*') { continue }
    # Tek sayfa raporu (1 Ocak 2027'den itibaren): <gun>-<ay>-<yil>.html butun sehirleri icerir; her sehir icin bir kayit acilir.
    $tek = [regex]::Match($f.Name, '^(\d{1,2})-([a-z]+)-(\d{4})\.html$')
    if ($tek.Success -and $AyNoMap.ContainsKey($tek.Groups[2].Value)) {
        $tekTarih = [datetime]::new([int]$tek.Groups[3].Value, [int]$AyNoMap[$tek.Groups[2].Value], [int]$tek.Groups[1].Value)
        $tekBaslik = [regex]::Match([IO.File]::ReadAllText($f.FullName), '<title>([^<]*)</title>').Groups[1].Value
        foreach ($s in @($SehirAdMap.Keys | Sort-Object)) {
            if ($tekBaslik.Contains($SehirAdMap[$s])) {
                $kayitlar.Add([pscustomobject]@{
                    Dosya = $f.Name; Tarih = $tekTarih; Sehir = $s; Tur = '-tek-sayfa'; TurAd = 'Spoody figürü raporu'
                }) | Out-Null
            }
        }
        continue
    }
    $m = [regex]::Match($f.Name, '^([a-z_]+)-(\d{1,2})-([a-z]+)(-[a-z-]+)?\.html$')
    if (-not $m.Success) { continue }
    $sehir = $m.Groups[1].Value
    if ($sehir -eq 'veliefendi') { $sehir = 'istanbul' }
    if ($sehir -like 'general*') { continue }
    $ayKey = $m.Groups[3].Value
    if (-not $AyNoMap.ContainsKey($ayKey)) { continue }
    $ayNum = [int]$AyNoMap[$ayKey]
    $gun = [int]$m.Groups[2].Value
    $ref = $f.LastWriteTime.Date
    $refYil = [int]$ref.Year
    $adaylar = @()
    foreach ($y in @(($refYil - 1), $refYil, ($refYil + 1))) {
        try { $adaylar += (Get-Date -Year $y -Month $ayNum -Day $gun) } catch { }
    }
    if ($adaylar.Count -eq 0) { continue }
    $tarih = $adaylar | Sort-Object { [math]::Abs(($_ - $ref).TotalDays) } | Select-Object -First 1
    $tur = $m.Groups[4].Value
    $turAd = if ($TurAdMap.ContainsKey($tur)) { $TurAdMap[$tur] } else { $tur.TrimStart('-') }
    if ($tur -eq '' -and $tarih -ge [datetime]'2026-12-27') { $turAd = 'Spoody Figürü' }
    $kayitlar.Add([pscustomobject]@{
        Dosya = $f.Name
        Tarih = $tarih.Date
        Sehir = $sehir
        Tur = $tur
        TurAd = $turAd
    }) | Out-Null
}

$sehirler = $kayitlar | Group-Object Sehir | Sort-Object Name
if ($sehirler.Count -eq 0) { Write-Output 'BILGI: hipodrom verisi yok.'; exit 0 }

# ---------- 2. Sablon ----------
function SayfaUret {
    param([string]$Baslik, [string]$Aciklama, [string]$Kanonik, [string]$Crumb, [string]$H1, [string]$Lead, [string]$Govde, [string]$LdJson)
    $tpl = @'
<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>@@TITLE@@</title>
<meta name="description" content="@@DESC@@">
<link rel="canonical" href="@@CANON@@">
<link rel="icon" href="../../favicon.svg" type="image/svg+xml">
<link rel="icon" href="../../assets/logo.png" type="image/png">
<meta property="og:type" content="website">
<meta property="og:locale" content="tr_TR">
<meta property="og:site_name" content="Spoodyman">
<meta property="og:title" content="@@TITLE@@">
<meta property="og:description" content="@@DESC@@">
<meta property="og:url" content="@@CANON@@">
<meta property="og:image" content="@@OGIMAGE@@">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:image" content="@@OGIMAGE@@">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Hanken+Grotesk:wght@500;600&amp;family=Newsreader:ital,opsz,wght@0,6..72,400;0,6..72,500;1,6..72,400&amp;family=IBM+Plex+Mono:wght@400;500&amp;display=swap" rel="stylesheet">
<link rel="stylesheet" href="../../css/style.css">
<script type="application/ld+json">
@@LD@@
</script>
</head>
<body>
<a class="skip" href="#main">İçeriğe geç</a>
<header class="masthead">
  <div class="container masthead__top">
    <a class="wordmark" href="../../index.html" aria-label="Spoodyman ana sayfa">SPOODY<span>MAN</span></a>
    <p class="edition">Spoody figürleri ve istatistik<span>Ücretsiz günlük raporlar</span></p>
  </div>
  <div class="container masthead__nav">
    <nav aria-label="Ana menü">
      <ul class="nav-links">
        <li><a href="../../index.html">Ana Sayfa</a></li>
        <li><a href="../../raporlar.html">Raporlar</a></li>
        <li><a href="../../arsiv/index.html">Arşiv</a></li>
        <li><a href="../index.html">Hipodromlar</a></li>
        <li><a href="../../hakkinda.html">Hakkında</a></li>
      </ul>
    </nav>
  </div>
</header>

<nav class="breadcrumb container" aria-label="Sayfa yolu">
  <ol>@@CRUMB@@</ol>
</nav>

<main id="main">
  <section class="hero">
    <div class="container hero__grid">
      <h1>@@H1@@</h1>
      <p class="lead">@@LEAD@@</p>
    </div>
  </section>
  <section class="index">
    <div class="container">
@@BODY@@
    </div>
  </section>
</main>

<footer class="site-footer">
  <div class="container footer-grid">
    <p class="footer-wordmark">SPOODY<span>MAN</span></p>
    <ul class="footer-links">
      <li><a href="../../index.html">Ana Sayfa</a></li>
      <li><a href="../../raporlar.html">Raporlar</a></li>
      <li><a href="../../arsiv/index.html">Arşiv</a></li>
      <li><a href="../index.html">Hipodromlar</a></li>
      <li><a href="../../hakkinda.html">Hakkında</a></li>
      <li><a href="../../gizlilik.html">Gizlilik</a></li>
    </ul>
    <div class="footer-legal">
      <p>© 2026-2027 Spoodyman. İçerikler bilgilendirme amaçlıdır, bahis tavsiyesi değildir. 18+</p>
    </div>
  </div>
</footer>
</body>
</html>
'@
    $cikti = $tpl.Replace('@@TITLE@@', $Baslik)
    $cikti = $cikti.Replace('@@DESC@@', $Aciklama)
    $cikti = $cikti.Replace('@@CANON@@', $Kanonik)
    $cikti = $cikti.Replace('@@CRUMB@@', $Crumb)
    $cikti = $cikti.Replace('@@H1@@', $H1)
    $cikti = $cikti.Replace('@@LEAD@@', $Lead)
    $cikti = $cikti.Replace('@@BODY@@', $Govde)
    $cikti = $cikti.Replace('@@LD@@', $LdJson)
    $cikti = $cikti.Replace('@@OGIMAGE@@', "$SiteKok/assets/og.png")
    return $cikti
}

function LdYap([string]$sehirAd, [string]$url) {
    $nesne = @{
        '@context' = 'https://schema.org'
        '@graph' = @(
            @{
                '@type' = 'CollectionPage'
                '@id' = "$url#page"
                'name' = "$sehirAd at yarışı raporları"
                'url' = $url
                'inLanguage' = 'tr'
                'isPartOf' = @{ '@id' = "$SiteKok/#website" }
                'publisher' = @{ '@id' = "$SiteKok/#organization" }
                'about' = @{
                    '@type' = 'Place'
                    'name' = "$sehirAd Hipodromu"
                    'address' = @{ '@type' = 'PostalAddress'; 'addressCountry' = 'TR'; 'addressLocality' = $sehirAd }
                }
                'breadcrumb' = @{
                    '@type' = 'BreadcrumbList'
                    'itemListElement' = @(
                        @{ '@type' = 'ListItem'; 'position' = 1; 'name' = 'Ana Sayfa'; 'item' = "$SiteKok/" },
                        @{ '@type' = 'ListItem'; 'position' = 2; 'name' = 'Hipodromlar'; 'item' = "$SiteKok/hipodrom/" },
                        @{ '@type' = 'ListItem'; 'position' = 3; 'name' = $sehirAd; 'item' = $url }
                    )
                }
            }
        )
    }
    return ($nesne | ConvertTo-Json -Depth 10)
}

function LdIndex([string]$url) {
    $nesne = @{
        '@context' = 'https://schema.org'
        '@type' = 'CollectionPage'
        '@id' = "$url#page"
        'name' = 'Hipodromlar'
        'url' = $url
        'inLanguage' = 'tr'
        'isPartOf' = @{ '@id' = "$SiteKok/#website" }
        'publisher' = @{ '@id' = "$SiteKok/#organization" }
        'breadcrumb' = @{
            '@type' = 'BreadcrumbList'
            'itemListElement' = @(
                @{ '@type' = 'ListItem'; 'position' = 1; 'name' = 'Ana Sayfa'; 'item' = "$SiteKok/" },
                @{ '@type' = 'ListItem'; 'position' = 2; 'name' = 'Hipodromlar'; 'item' = $url }
            )
        }
    }
    return ($nesne | ConvertTo-Json -Depth 10)
}

# ---------- 3. Sehir OG gorseli ----------
function Renk([string]$hex) { [Drawing.ColorTranslator]::FromHtml($hex) }
function HipodromOg([string]$slug, [string]$ad) {
    $hedef = Join-Path $OgDir "hipodrom-$slug.png"
    if ((Test-Path $hedef) -and (-not $Force)) { return }
    if ($WhatIf) { Write-Output "WHATIF og/hipodrom-$slug.png"; return }

    $paper = Renk '#D9E5F3'; $ink = Renk '#161A20'; $accent = Renk '#D9B45A'; $muted = Renk '#5C6F85'; $grid = Renk '#C6D4E5'
    $bmp = New-Object Drawing.Bitmap 1200,630
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.Clear($paper)
    $gp = New-Object Drawing.Pen $grid, 1
    for ($x=60; $x -lt 1200; $x+=60) { $g.DrawLine($gp, $x, 0, $x, 630) }
    for ($y=60; $y -lt 630; $y+=60) { $g.DrawLine($gp, 0, $y, 1200, $y) }
    $gp.Dispose()
    $inkB = New-Object Drawing.SolidBrush $ink
    $g.FillRectangle($inkB, 0, 0, 18, 630)
    $mono = New-Object Drawing.Font('Consolas', 15, [Drawing.FontStyle]::Bold)
    $mutedB = New-Object Drawing.SolidBrush $muted
    $g.DrawString('HİPODROM RAPORLARI', $mono, $mutedB, 64, 52)
    $marka = New-Object Drawing.Font('Segoe UI', 20, [Drawing.FontStyle]::Bold)
    $g.DrawString('SPOODYMAN', $marka, $inkB, 960, 48)

    $boy = 78
    $f = New-Object Drawing.Font('Segoe UI', $boy, [Drawing.FontStyle]::Bold)
    while ($boy -gt 30 -and $g.MeasureString($ad.ToUpper(), $f).Width -gt 760) { $f.Dispose(); $boy -= 4; $f = New-Object Drawing.Font('Segoe UI', $boy, [Drawing.FontStyle]::Bold) }
    $g.DrawString($ad.ToUpper(), $f, $inkB, 60, 112)

    $alt = New-Object Drawing.Font('Segoe UI', 34, [Drawing.FontStyle]::Regular)
    $g.DrawString('At yarışı raporları · 2026', $alt, $inkB, 64, 250)
    $tur = New-Object Drawing.Font('Segoe UI', 30, [Drawing.FontStyle]::Bold)
    $accentB = New-Object Drawing.SolidBrush $accent
    $g.DrawString('HIZ FİGÜRÜ  ·  TEMPO  ·  KİLİT YARIŞ', $tur, $accentB, 64, 316)
    $cizgi = New-Object Drawing.Pen $ink, 3
    $g.DrawLine($cizgi, 64, 380, 720, 380)
    $cizgi.Dispose()
    $kucuk = New-Object Drawing.Font('Segoe UI', 20, [Drawing.FontStyle]::Regular)
    $g.DrawString("spoodymann.github.io/hipodrom/$slug/", $kucuk, $mutedB, 64, 430)

    $bx = 840; $by = 500; $bw = 42; $gap = 16
    $yuk = @(105, 170, 135, 215, 185)
    for ($i=0; $i -lt 5; $i++) {
        $renk = if ($i -eq 3) { $accentB } else { $inkB }
        $g.FillRectangle($renk, ($bx + $i*($bw+$gap)), ($by-$yuk[$i]), $bw, $yuk[$i])
    }
    $bar = New-Object Drawing.Pen $ink, 3
    $g.DrawLine($bar, ($bx-10), $by, ($bx + 5*($bw+$gap)), $by)
    $bar.Dispose()
    $g.DrawString('SON 5 FİGÜR', $mono, $mutedB, $bx, ($by+12))

    $g.Dispose()
    $bmp.Save($hedef, [Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    $f.Dispose(); $alt.Dispose(); $tur.Dispose(); $kucuk.Dispose(); $mono.Dispose(); $marka.Dispose()
    $inkB.Dispose(); $mutedB.Dispose(); $accentB.Dispose()
}

if (-not (Test-Path $HipDir)) { New-Item -ItemType Directory -Path $HipDir | Out-Null }
if (-not (Test-Path $OgDir)) { New-Item -ItemType Directory -Path $OgDir | Out-Null }

$hubMeta = @{}
# ---------- 4. Sehir sayfalari ----------
foreach ($sg in $sehirler) {
    $slug = $sg.Name
    $ad = if ($SehirAdMap.ContainsKey($slug)) { $SehirAdMap[$slug] } else { $slug.Substring(0,1).ToUpper() + $slug.Substring(1) }
    $raporlar = @($sg.Group | Sort-Object Tarih -Descending)
    $gunSayisi = @($raporlar.Tarih | Sort-Object -Unique).Count
    $ilk = ($raporlar.Tarih | Measure-Object -Minimum).Minimum
    $son = ($raporlar.Tarih | Measure-Object -Maximum).Maximum
    $tipGruplari = @($raporlar | Group-Object Tur | Sort-Object Name)

    HipodromOg $slug $ad

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('      <div class="section-head">')
    [void]$sb.AppendLine("        <h2>$ad hipodromu</h2>")
    [void]$sb.AppendLine("        <p class=""section-note"">$($raporlar.Count) rapor · $gunSayisi yarış günü</p>")
    [void]$sb.AppendLine('      </div>')
    [void]$sb.AppendLine("      <p class=""lead"">$ad hipodromunda $(TarihMetin $ilk) – $(TarihMetin $son) arasında $($raporlar.Count) rapor yayımlandı. Bu raporlar $gunSayisi yarış gününü kapsıyor; her günün bütün koşuları tek sayfada: Spoody figürü, kazanma şansı, tempo, galop, istatistik ve kilit yarış.</p>")

    [void]$sb.AppendLine('      <div class="band band--ink" style="margin-top:24px">')
    [void]$sb.AppendLine('        <div class="container">')
    [void]$sb.AppendLine('          <div class="facts">')
    [void]$sb.AppendLine("            <div class=""fact""><b class=""num"">$($raporlar.Count)</b><span>Toplam rapor</span></div>")
    [void]$sb.AppendLine("            <div class=""fact""><b class=""num"">$gunSayisi</b><span>Yarış günü</span></div>")
    [void]$sb.AppendLine("            <div class=""fact""><b class=""num"">$(TarihMetin $son)</b><span>Son rapor</span></div>")
    [void]$sb.AppendLine('          </div>')
    [void]$sb.AppendLine('        </div>')
    [void]$sb.AppendLine('      </div>')

    # son raporlar (6 gun)
    [void]$sb.AppendLine('      <div class="section-head" style="margin-top:32px">')
    [void]$sb.AppendLine('        <h2>Son raporlar</h2>')
    [void]$sb.AppendLine('        <p class="section-note">En yeni 6 yarış günü</p>')
    [void]$sb.AppendLine('      </div>')
    [void]$sb.AppendLine('      <div class="guide-list">')
    $sonGunler = @($raporlar.Tarih | Sort-Object -Unique -Descending | Select-Object -First 6)
    foreach ($g in $sonGunler) {
        $liste = $raporlar | Where-Object { $_.Tarih -eq $g } | Sort-Object Tur
        $linkler = ($liste | ForEach-Object { "<a href=""../../rapor/$($_.Dosya)$(if ($_.Tur -eq '-tek-sayfa') { "#$($_.Sehir)-1" })"">$($_.TurAd)</a>" }) -join ' · '
        [void]$sb.AppendLine('        <article class="guide-row">')
        [void]$sb.AppendLine("          <h3>$(TarihMetin $g)</h3>")
        [void]$sb.AppendLine("          <p>$linkler</p>")
        [void]$sb.AppendLine('        </article>')
    }
    [void]$sb.AppendLine('      </div>')

    # aylar
    [void]$sb.AppendLine('      <div class="section-head" style="margin-top:32px">')
    [void]$sb.AppendLine('        <h2>Aylara göre</h2>')
    [void]$sb.AppendLine('        <p class="section-note">Arşiv sayfaları</p>')
    [void]$sb.AppendLine('      </div>')
    [void]$sb.AppendLine('      <div class="guide-list">')
    $ayGruplari = @($raporlar | Group-Object { $_.Tarih.ToString('yyyy-MM') } | Sort-Object Name -Descending)
    foreach ($ag in $ayGruplari) {
        $parca = $ag.Name.Split('-')
        $ayAdi = "$($AyAdDizi[[int]$parca[1]]) $($parca[0])"
        [void]$sb.AppendLine('        <article class="guide-row">')
        [void]$sb.AppendLine("          <h3><a href=""../../arsiv/$($ag.Name).html"">$ayAdi</a></h3>")
        [void]$sb.AppendLine("          <p>$($ag.Count) $ad raporu</p>")
        [void]$sb.AppendLine('        </article>')
    }
    [void]$sb.AppendLine('      </div>')

    # tipler
    [void]$sb.AppendLine('      <div class="section-head" style="margin-top:32px">')
    [void]$sb.AppendLine('        <h2>Rapor tipleri</h2>')
    [void]$sb.AppendLine('        <p class="section-note">Toplam dağılım</p>')
    [void]$sb.AppendLine('      </div>')
    [void]$sb.AppendLine('      <div class="guide-list">')
    foreach ($tg in $tipGruplari) {
        $tad = if ($tg.Name -eq '') { 'Spoody Figürü' } elseif ($TurAdMap.ContainsKey($tg.Name)) { $TurAdMap[$tg.Name] } else { $tg.Name.TrimStart('-') }
        [void]$sb.AppendLine('        <article class="guide-row">')
        [void]$sb.AppendLine("          <h3>$tad</h3>")
        [void]$sb.AppendLine("          <p>$($tg.Count) rapor</p>")
        [void]$sb.AppendLine('        </article>')
    }
    [void]$sb.AppendLine('      </div>')

    # diger hipodromlar
    [void]$sb.AppendLine('      <div class="section-head" style="margin-top:32px">')
    [void]$sb.AppendLine('        <h2>Diğer hipodromlar</h2>')
    [void]$sb.AppendLine('        <p class="section-note">Tümü</p>')
    [void]$sb.AppendLine('      </div>')
    [void]$sb.AppendLine('      <p class="lead">')
    $digerleri = @()
    foreach ($d in $sehirler) {
        if ($d.Name -eq $slug) { continue }
        $dad = if ($SehirAdMap.ContainsKey($d.Name)) { $SehirAdMap[$d.Name] } else { $d.Name }
        $digerleri += "<a href=""../$($d.Name)/"">$dad</a>"
    }
    [void]$sb.AppendLine(($digerleri -join ' · '))
    [void]$sb.AppendLine('      </p>')

    # rehberler
    [void]$sb.AppendLine('      <div class="section-head" style="margin-top:32px">')
    [void]$sb.AppendLine('        <h2>Rehberler</h2>')
    [void]$sb.AppendLine('        <p class="section-note">Raporlar nasıl okunur?</p>')
    [void]$sb.AppendLine('      </div>')
    [void]$sb.AppendLine('      <p class="lead"><a href="../../rapor/hiz-figur-rehberi.html">Spoody Figürü Nedir?</a> · <a href="../../rapor/kilit-yaris-rehberi.html">Kilit Yarış Nedir?</a> · <a href="../../rapor/tempo-analizi-rehberi.html">Tempo Analizi Nedir?</a> · <a href="../../rapor/istatistik-galop-rehberi.html">İstatistik ve Galop Nedir?</a></p>')

    $kanonik = "$SiteKok/hipodrom/$slug/"
    $baslik = "$ad at yarışı raporları | Spoodyman"
    $aciklama = "$ad hipodromunda $(TarihMetin $ilk) – $(TarihMetin $son) arası $($raporlar.Count) rapor: Spoody figürü, kilit yarış, tempo, galop ve istatistik."
    $lead = "$($raporlar.Count) rapor, $gunSayisi yarış günü. En yeniden eskiye."
    $crumb = @(
        '<li><a href="../../index.html">Ana Sayfa</a></li>',
        '<li><a href="../index.html">Hipodromlar</a></li>',
        "<li aria-current=""page"">$ad</li>"
    ) -join "`n    "
    $html = SayfaUret -Baslik $baslik -Aciklama $aciklama -Kanonik $kanonik -Crumb $crumb -H1 "$ad at yarışı raporları" -Lead $lead -Govde $sb.ToString() -LdJson (LdYap $ad $kanonik)
    # sehrin kendi OG gorseli
    $html = $html.Replace("$SiteKok/assets/og.png", "$SiteKok/og/hipodrom-$slug.png")

    $hubMeta[$slug] = @{ Ad=$ad; Adet=$raporlar.Count; Gun=$gunSayisi; Son=$son }
    if ($WhatIf) {
        Write-Output "WHATIF hipodrom/$slug/index.html ($($raporlar.Count) rapor)"
    } else {
        $d = Join-Path $HipDir $slug
        if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d | Out-Null }
        [IO.File]::WriteAllText((Join-Path $d 'index.html'), $html, $Utf8)
        Write-Output "OK hipodrom/$slug/index.html ($($raporlar.Count) rapor)"
    }
}

# ---------- 5. Hipodrom indeksi ----------
$sbIdx = New-Object System.Text.StringBuilder
[void]$sbIdx.AppendLine('      <div class="section-head">')
[void]$sbIdx.AppendLine('        <h2>Hipodromlar</h2>')
[void]$sbIdx.AppendLine("        <p class=""section-note"">$($sehirler.Count) hipodrom · $($kayitlar.Count) rapor</p>")
[void]$sbIdx.AppendLine('      </div>')
[void]$sbIdx.AppendLine('      <div class="guide-list">')
foreach ($d in $sehirler) {
    $m = $hubMeta[$d.Name]
    [void]$sbIdx.AppendLine('        <article class="guide-row">')
    [void]$sbIdx.AppendLine("          <h3><a href=""$($d.Name)/"">$($m.Ad)</a></h3>")
    [void]$sbIdx.AppendLine("          <p>$($m.Adet) rapor · $($m.Gun) yarış günü · son rapor $(TarihMetin $m.Son)</p>")
    [void]$sbIdx.AppendLine('        </article>')
}
[void]$sbIdx.AppendLine('      </div>')

$idxKanonik = "$SiteKok/hipodrom/"
$idxHtml = SayfaUret -Baslik 'Hipodromlar | Spoodyman' -Aciklama "Türkiye hipodromlarına göre at yarışı raporları: $($sehirler.Count) hipodrom, $(@($kayitlar | Select-Object -ExpandProperty Dosya -Unique).Count) rapor." -Kanonik $idxKanonik -Crumb '<li><a href="../../index.html">Ana Sayfa</a></li>
    <li aria-current="page">Hipodromlar</li>' -H1 'Hipodromlar' -Lead "$($sehirler.Count) hipodrom, $($kayitlar.Count) rapor. Şehir seç, son raporları ve aylık arşivi gör." -Govde $sbIdx.ToString() -LdJson (LdIndex $idxKanonik)
$idxHtml = $idxHtml.Replace('../../favicon.svg', '../favicon.svg').Replace('../../assets/logo.png', '../assets/logo.png').Replace('../../css/style.css', '../css/style.css').Replace('../../index.html', '../index.html').Replace('../../raporlar.html', '../raporlar.html').Replace('../../arsiv/index.html', '../arsiv/index.html').Replace('../../hakkinda.html', '../hakkinda.html').Replace('../../gizlilik.html', '../gizlilik.html').Replace('../../rapor/', '../rapor/').Replace('../../arsiv/', '../arsiv/')

if ($WhatIf) {
    Write-Output "WHATIF hipodrom/index.html ($($sehirler.Count) hipodrom)"
} else {
    [IO.File]::WriteAllText((Join-Path $HipDir 'index.html'), $idxHtml, $Utf8)
    Write-Output "OK hipodrom/index.html ($($sehirler.Count) hipodrom)"
}

# ---------- 6. Ana sayfa blogu ----------
if (Test-Path $IndexYol) {
    $ic = [IO.File]::ReadAllText($IndexYol, [Text.Encoding]::UTF8)
    if ($ic -match '<!-- spoody-hipodromlar -->') {
        $rows = New-Object System.Text.StringBuilder
        foreach ($d in $sehirler) {
            $m = $hubMeta[$d.Name]
            [void]$rows.AppendLine('        <article class="guide-row">')
            [void]$rows.AppendLine("          <h3><a href=""hipodrom/$($d.Name)/"">$($m.Ad)</a></h3>")
            [void]$rows.AppendLine("          <p>$($m.Adet) rapor · $($m.Gun) yarış günü · son rapor $(TarihMetin $m.Son)</p>")
            [void]$rows.AppendLine('        </article>')
        }
        $blok = "<!-- spoody-hipodromlar -->`r`n" + $rows.ToString() + "<!-- /spoody-hipodromlar -->"
        $yeni = [regex]::Replace($ic, '(?is)<!-- spoody-hipodromlar -->.*?<!-- /spoody-hipodromlar -->', $blok)
        if ($yeni -ne $ic) {
            if (-not $WhatIf) { [IO.File]::WriteAllText($IndexYol, $yeni, $Utf8) }
            Write-Output 'OK index.html hipodrom blogu guncellendi'
        }
    }
}

# ---------- 7. Sitemap ----------
if (Test-Path $SitemapYol) {
    $sm = [IO.File]::ReadAllText($SitemapYol)
    $mevcut = New-Object System.Collections.Generic.HashSet[string]
    foreach ($mm in [regex]::Matches($sm, '<loc>([^<]+)</loc>')) { [void]$mevcut.Add($mm.Groups[1].Value) }
    $ekle = New-Object System.Collections.Generic.List[string]
    $bugun = (Get-Date).ToString('yyyy-MM-dd')
    foreach ($u in @("$SiteKok/hipodrom/") + @($sehirler | ForEach-Object { "$SiteKok/hipodrom/$($_.Name)/" })) {
        if ($mevcut.Add($u)) {
            $ekle.Add("<url>`r`n    <loc>$u</loc>`r`n    <lastmod>$bugun</lastmod>`r`n  </url>") | Out-Null
        }
    }
    if ($ekle.Count -gt 0) {
        $sm = $sm -replace '</urlset>', (($ekle -join "`r`n") + "`r`n</urlset>")
        if ($WhatIf) { Write-Output "WHATIF sitemap: $($ekle.Count) URL" }
        else { [IO.File]::WriteAllText($SitemapYol, $sm, $Utf8); Write-Output "OK sitemap: $($ekle.Count) hipodrom URL eklendi" }
    }
}
