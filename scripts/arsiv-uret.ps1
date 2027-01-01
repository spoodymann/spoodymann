# ============================================================
#  Arsiv uretici — rapor/ klasorunden ay bazli arsiv sayfalari
#  - arsiv/index.html      : ay listesi
#  - arsiv/YYYY-MM.html    : ayin tum raporlari (gun + sehir + tur)
#  - sitemap.xml           : eksik rapor/arsiv URL'lerini <lastmod> ile ekler
#
#  Kullanim: powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\arsiv-uret.ps1 [-WhatIf]
#  Gunluk akista site-yukle-22-30.ps1 tarafindan otomatik cagrilir.
# ============================================================
param(
    [switch]$WhatIf,
    [string]$SiteKok = 'https://spoodymann.github.io/spoodymann'
)

$ErrorActionPreference = 'Stop'
$RepoRoot   = Split-Path -Parent $PSScriptRoot
$RaporDir   = Join-Path $RepoRoot 'rapor'
$ArsivDir   = Join-Path $RepoRoot 'arsiv'
$SitemapYol = Join-Path $RepoRoot 'sitemap.xml'
$Utf8       = New-Object System.Text.UTF8Encoding($false)

$AyNo = @{ ocak=1; subat=2; mart=3; nisan=4; mayis=5; haziran=6; temmuz=7; agustos=8; eylul=9; ekim=10; kasim=11; aralik=12 }
$AyAd = @{ ocak='Ocak'; subat='Şubat'; mart='Mart'; nisan='Nisan'; mayis='Mayıs'; haziran='Haziran'; temmuz='Temmuz'; agustos='Ağustos'; eylul='Eylül'; ekim='Ekim'; kasim='Kasım'; aralik='Aralık' }
$SehirAd = @{
    adana='Adana'; ankara='Ankara'; antalya='Antalya'; bursa='Bursa'; diyarbakir='Diyarbakır';
    elazig='Elazığ'; istanbul='İstanbul'; izmir='İzmir'; kocaeli='Kocaeli'; sanliurfa='Şanlıurfa'
}
$TurAdMap = @{
    ''='Hız Figürü'; '-kilit-yaris'='Kilit Yarış'; '-tempo'='Tempo';
    '-istatistik'='İstatistik'; '-sinif-dusme'='Sınıf Düşme'; '-degerlendirme'='Değerlendirme'; '-evaluation'='Değerlendirme'
}
$TurSira = @{ ''=0; '-kilit-yaris'=1; '-tempo'=2; '-istatistik'=3; '-sinif-dusme'=4; '-degerlendirme'=5; '-evaluation'=5 }

function BaslikYap([string]$slug) {
    if ($SehirAd.ContainsKey($slug)) { return $SehirAd[$slug] }
    if ($slug.Length -eq 0) { return $slug }
    return $slug.Substring(0,1).ToUpper() + $slug.Substring(1)
}

# ---------- 1. Dosyalari tara ----------
$kayitlar = New-Object System.Collections.Generic.List[object]
foreach ($f in Get-ChildItem $RaporDir -Filter '*.html' -File) {
    if ($f.Name -like '*ayni_yuzey*') { continue }
    # Tek sayfa raporu (1 Ocak 2027'den itibaren): <gun>-<ay>-<yil>.html butun sehirleri icerir; her sehir icin bir kayit acilir.
    $tek = [regex]::Match($f.Name, '^(\d{1,2})-([a-z]+)-(\d{4})\.html$')
    if ($tek.Success -and $AyNo.ContainsKey($tek.Groups[2].Value)) {
        $tekTarih = [datetime]::new([int]$tek.Groups[3].Value, [int]$AyNo[$tek.Groups[2].Value], [int]$tek.Groups[1].Value)
        $tekBaslik = [regex]::Match([IO.File]::ReadAllText($f.FullName), '<title>([^<]*)</title>').Groups[1].Value
        foreach ($s in @($SehirAd.Keys | Sort-Object)) {
            if ($tekBaslik.Contains($SehirAd[$s])) {
                $kayitlar.Add([pscustomobject]@{
                    Dosya = $f.Name; Tarih = $tekTarih; AyKey = $tekTarih.ToString('yyyy-MM'); Sehir = $s; SehirAd = $SehirAd[$s]
                    Tur = '-tek-sayfa'; TurAd = 'Spoody figürü raporu'; TurSira = 0
                }) | Out-Null
            }
        }
        continue
    }
    $m = [regex]::Match($f.Name, '^([a-z_]+)-(\d{1,2})-([a-z]+)(-[a-z-]+)?\.html$')
    if (-not $m.Success) { continue }
    if ($m.Groups[1].Value -like 'general*') { continue }
    $ayKey = $m.Groups[3].Value
    if (-not $AyNo.ContainsKey($ayKey)) { continue }
    $gun = [int]$m.Groups[2].Value
    if ($gun -lt 1 -or $gun -gt 31) { continue }

    $ref = $f.LastWriteTime.Date
    $adaylar = @()
    foreach ($y in @(($ref.Year - 1), $ref.Year, ($ref.Year + 1))) {
        try { $adaylar += (Get-Date -Year $y -Month $AyNo[$ayKey] -Day $gun) } catch { }
    }
    if ($adaylar.Count -eq 0) { continue }
    $tarih = $adaylar | Sort-Object { [math]::Abs(($_ - $ref).TotalDays) } | Select-Object -First 1

    $tur = $m.Groups[4].Value
    if ($tur -eq '') { $tur = '' }
    $turAd = if ($TurAdMap.ContainsKey($tur)) { $TurAdMap[$tur] } else { $tur.TrimStart('-') }
    if ($tur -eq '' -and $tarih -ge [datetime]'2026-12-27') { $turAd = 'Spoody Figürü' }
    $sehirSlug = $m.Groups[1].Value
    if ($sehirSlug -eq 'veliefendi') { $sehirSlug = 'istanbul' }

    $kayitlar.Add([pscustomobject]@{
        Dosya    = $f.Name
        Tarih    = $tarih.Date
        AyKey    = $tarih.ToString('yyyy-MM')
        Sehir    = $sehirSlug
        SehirAd  = (BaslikYap $sehirSlug)
        Tur      = $tur
        TurAd    = $turAd
        TurSira  = if ($TurSira.ContainsKey($tur)) { $TurSira[$tur] } else { 9 }
    }) | Out-Null
}

if ($kayitlar.Count -eq 0) {
    Write-Output 'BILGI: arsivlenecek rapor bulunamadi.'
    exit 0
}

$aylar = $kayitlar | Group-Object AyKey | Sort-Object Name -Descending

# Tek sayfa birden cok sehri icerir; adetler sehre gore degil dosyaya gore sayilir.
function DosyaSay($liste) { return @($liste | Select-Object -ExpandProperty Dosya -Unique).Count }

# ---------- 2. Sayfa iskeleti ----------
function SayfaUret {
    param(
        [string]$Baslik,
        [string]$Aciklama,
        [string]$Kanonik,
        [string]$Crumb,
        [string]$H1,
        [string]$Lead,
        [string]$Govde,
        [string]$LdJson,
        [string]$SayfaTipi = 'website'
    )

    $tpl = @'
<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>@@TITLE@@</title>
<meta name="description" content="@@DESC@@">
<link rel="canonical" href="@@CANON@@">
<meta property="og:type" content="@@OGTYPE@@">
<meta property="og:locale" content="tr_TR">
<meta property="og:site_name" content="Spoodyman">
<meta property="og:title" content="@@TITLE@@">
<meta property="og:description" content="@@DESC@@">
<meta property="og:url" content="@@CANON@@">
<meta name="twitter:card" content="summary_large_image">
<meta property="og:image" content="@@OGIMAGE@@">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta name="twitter:image" content="@@OGIMAGE@@">
<link rel="icon" href="../favicon.svg" type="image/svg+xml">
<link rel="icon" href="../assets/logo.png" type="image/png">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Hanken+Grotesk:wght@500;600&amp;family=Newsreader:ital,opsz,wght@0,6..72,400;0,6..72,500;1,6..72,400&amp;family=IBM+Plex+Mono:wght@400;500&amp;display=swap" rel="stylesheet">
<link rel="stylesheet" href="../css/style.css">
<script type="application/ld+json">
@@LD@@
</script>
</head>
<body>
<a class="skip" href="#main">İçeriğe geç</a>
<header class="masthead">
  <div class="container masthead__top">
    <a class="wordmark" href="../index.html" aria-label="Spoodyman ana sayfa">SPOODY<span>MAN</span></a>
    <p class="edition">Spoody figürleri ve istatistik<span>Ücretsiz günlük raporlar</span></p>
  </div>
  <div class="container masthead__nav">
    <nav aria-label="Ana menü">
      <ul class="nav-links">
        <li><a href="../index.html">Ana Sayfa</a></li>
        <li><a href="../raporlar.html">Raporlar</a></li>
        <li><a href="index.html" aria-current="page">Arşiv</a></li>
        <li><a href="../hakkinda.html">Hakkında</a></li>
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
      <li><a href="../index.html">Ana Sayfa</a></li>
      <li><a href="../raporlar.html">Raporlar</a></li>
      <li><a href="index.html">Arşiv</a></li>
      <li><a href="../hakkinda.html">Hakkında</a></li>
      <li><a href="../gizlilik.html">Gizlilik</a></li>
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
    $cikti = $cikti.Replace('@@OGTYPE@@', $SayfaTipi)
    $cikti = $cikti.Replace('@@CRUMB@@', $Crumb)
    $cikti = $cikti.Replace('@@H1@@', $H1)
    $cikti = $cikti.Replace('@@LEAD@@', $Lead)
    $cikti = $cikti.Replace('@@BODY@@', $Govde)
    $cikti = $cikti.Replace('@@LD@@', $LdJson)
    $cikti = $cikti.Replace('@@OGIMAGE@@', "$SiteKok/assets/og.png")
    return $cikti
}

function CrumbYap([string]$sonAd, [string]$sonUrl) {
    $parcalar = @(
        '<li><a href="../index.html">Ana Sayfa</a></li>',
        '<li><a href="../raporlar.html">Raporlar</a></li>',
        '<li><a href="index.html">Arşiv</a></li>'
    )
    if ($sonAd -ne '') {
        $parcalar += "<li aria-current=""page"">$sonAd</li>"
    } else {
        $parcalar[-1] = '<li aria-current="page">Arşiv</li>'
    }
    return ($parcalar -join "`n    ")
}

function LdYap([string]$tip, [string]$ad, [string]$url, [string]$ayAdi) {
    $items = @(
        @{ '@type'='ListItem'; 'position'=1; 'name'='Ana Sayfa'; 'item'="$SiteKok/" },
        @{ '@type'='ListItem'; 'position'=2; 'name'='Raporlar'; 'item'="$SiteKok/raporlar.html" },
        @{ '@type'='ListItem'; 'position'=3; 'name'='Arşiv'; 'item'="$SiteKok/arsiv/" }
    )
    if ($ayAdi -ne '') {
        $items += @{ '@type'='ListItem'; 'position'=4; 'name'=$ayAdi; 'item'=$url }
    }
    $nesne = @{
        '@context'='https://schema.org'
        '@type'=$tip
        'name'=$ad
        'url'=$url
        'inLanguage'='tr'
        'image'="$SiteKok/assets/og.png"
        'publisher'=@{ '@id'="$SiteKok/#organization" }
        'isPartOf'=@{ '@type'='WebSite'; 'name'='Spoodyman'; 'url'="$SiteKok/" }
        'breadcrumb'=@{ '@type'='BreadcrumbList'; 'itemListElement'=$items }
    }
    return ($nesne | ConvertTo-Json -Depth 8)
}

# ---------- 3. Ay sayfalari ----------
$ayMeta = @{}
foreach ($ay in $aylar) {
    $ayKey = $ay.Name
    $parca = $ayKey.Split('-')
    $yil = [int]$parca[0]
    $ayNumarasi = [int]$parca[1]
    $ayAdi = ($AyAd.GetEnumerator() | Where-Object { $AyNo[$_.Key] -eq $ayNumarasi } | Select-Object -First 1).Value
    $ayBaslik = "$ayAdi $yil"
    $ilk = ($ay.Group | Measure-Object -Property Tarih -Minimum).Minimum
    $son = ($ay.Group | Measure-Object -Property Tarih -Maximum).Maximum
    $sehirSayisi = @($ay.Group | Select-Object -ExpandProperty Sehir -Unique).Count
    $ayAdet = DosyaSay $ay.Group

    $gruplar = $ay.Group | Group-Object { $_.Tarih.ToString('yyyy-MM-dd') } | Sort-Object Name -Descending
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('      <div class="section-head">')
    [void]$sb.AppendLine("        <h2>$ayBaslik</h2>")
    [void]$sb.AppendLine("        <p class=""section-note"">$ayAdet rapor · $sehirSayisi hipodrom</p>")
    [void]$sb.AppendLine('      </div>')

    foreach ($g in $gruplar) {
        $t = [datetime]::ParseExact($g.Name, 'yyyy-MM-dd', $null)
        [void]$sb.AppendLine('      <section class="arsiv-gun">')
        [void]$sb.AppendLine("        <h3>$($t.Day) $ayAdi $($t.Year) <span class=""arsiv-sayi"">$(DosyaSay $g.Group) rapor</span></h3>")
        [void]$sb.AppendLine('        <ul class="arsiv-liste">')
        foreach ($sehir in ($g.Group | Group-Object Sehir | Sort-Object Name)) {
            $linkler = ($sehir.Group | Sort-Object TurSira | ForEach-Object {
                "<a href=""../rapor/$($_.Dosya)$(if ($_.Tur -eq '-tek-sayfa') { "#$($_.Sehir)-1" })"">$($_.TurAd)</a>"
            }) -join ' · '
            [void]$sb.AppendLine("          <li><span class=""arsiv-sehir"">$(BaslikYap $sehir.Name)</span> $linkler</li>")
        }
        [void]$sb.AppendLine('        </ul>')
        [void]$sb.AppendLine('      </section>')
    }

    # onceki / sonraki ay
    $aySirali = $aylar | Sort-Object Name
    $idx = [array]::IndexOf(@($aySirali.Name), $ayKey)
    $navParcalari = @()
    if ($idx -gt 0) {
        $onceki = $aySirali[$idx - 1].Name
        $navParcalari += "<a href=""$onceki.html"">← Önceki ay</a>"
    }
    $navParcalari += '<a href="index.html">Tüm aylar</a>'
    if ($idx -lt ($aySirali.Count - 1)) {
        $sonraki = $aySirali[$idx + 1].Name
        $navParcalari += "<a href=""$sonraki.html"">Sonraki ay →</a>"
    }
    $ust = '<p class="section-note">' + ($navParcalari -join ' · ') + '</p>'
    [void]$sb.Insert(0, $ust + "`n")

    $baslik = "$ayBaslik Rapor Arşivi | Spoodyman"
    $aciklama = "$ayBaslik boyunca yayımlanan $ayAdet at yarışı raporu: Spoody figürleri, tempo, kilit yarış, istatistik ve sonuç değerlendirmesi."
    $kanonik = "$SiteKok/arsiv/$ayKey.html"
    $govde = $sb.ToString()
    $ld = LdYap 'CollectionPage' "$ayBaslik Rapor Arşivi" $kanonik $ayBaslik
    $html = SayfaUret -Baslik $baslik -Aciklama $aciklama -Kanonik $kanonik -Crumb (CrumbYap $ayBaslik $kanonik) -H1 "$ayBaslik rapor arşivi" -Lead "$ayAdet rapor, $sehirSayisi hipodrom. Tarihe göre en yeniden eskiye." -Govde $govde -LdJson $ld

    $ayMeta[$ayKey] = @{ Baslik=$ayBaslik; Adet=$ayAdet; Ilk=$ilk; Son=$son; Sehir=$sehirSayisi }
    if ($WhatIf) {
        Write-Output "WHATIF ay sayfasi: arsiv/$ayKey.html ($($ay.Count) rapor)"
    } else {
        if (-not (Test-Path $ArsivDir)) { New-Item -ItemType Directory -Path $ArsivDir | Out-Null }
        [IO.File]::WriteAllText((Join-Path $ArsivDir "$ayKey.html"), $html, $Utf8)
        Write-Output "OK arsiv/$ayKey.html ($($ay.Count) rapor)"
    }
}

# ---------- 4. Arsiv indeksi ----------
$toplam = DosyaSay $kayitlar
$tumIlk = ($kayitlar | Measure-Object -Property Tarih -Minimum).Minimum
$tumSon = ($kayitlar | Measure-Object -Property Tarih -Maximum).Maximum

$sbIndex = New-Object System.Text.StringBuilder
[void]$sbIndex.AppendLine('      <div class="section-head">')
[void]$sbIndex.AppendLine('        <h2>Aylar</h2>')
[void]$sbIndex.AppendLine("        <p class=""section-note"">$toplam rapor · $($aylar.Count) ay</p>")
[void]$sbIndex.AppendLine('      </div>')
[void]$sbIndex.AppendLine('      <div class="guide-list">')
foreach ($ay in ($aylar | Sort-Object Name -Descending)) {
    $meta = $ayMeta[$ay.Name]
    $aralik = "$($meta.Ilk.Day) $($meta.Baslik.Split(' ')[0]) – $($meta.Son.Day) $($meta.Baslik.Split(' ')[0]) $($meta.Son.Year)"
    [void]$sbIndex.AppendLine('        <article class="guide-row">')
    [void]$sbIndex.AppendLine("          <h3><a href=""$($ay.Name).html"">$($meta.Baslik)</a></h3>")
    [void]$sbIndex.AppendLine("          <p>$($meta.Adet) rapor · $($meta.Sehir) hipodrom · $aralik</p>")
    [void]$sbIndex.AppendLine('        </article>')
}
[void]$sbIndex.AppendLine('      </div>')

# hipodromlar
$sehirGruplari = $kayitlar | Group-Object Sehir | Sort-Object Name
[void]$sbIndex.AppendLine('      <div class="section-head" style="margin-top:32px">')
[void]$sbIndex.AppendLine('        <h2>Hipodromlar</h2>')
[void]$sbIndex.AppendLine("        <p class=""section-note"">$($sehirGruplari.Count) hipodrom</p>")
[void]$sbIndex.AppendLine('      </div>')
[void]$sbIndex.AppendLine('      <div class="guide-list">')
foreach ($sg in $sehirGruplari) {
    $sad = if ($SehirAd.ContainsKey($sg.Name)) { $SehirAd[$sg.Name] } else { $sg.Name.Substring(0,1).ToUpper() + $sg.Name.Substring(1) }
    $sson = ($sg.Group.Tarih | Measure-Object -Maximum).Maximum
    [void]$sbIndex.AppendLine('        <article class="guide-row">')
    [void]$sbIndex.AppendLine("          <h3><a href=""../hipodrom/$($sg.Name)/"">$sad</a></h3>")
    [void]$sbIndex.AppendLine("          <p>$($sg.Count) rapor · son rapor $($sson.ToString('dd.MM.yyyy'))</p>")
    [void]$sbIndex.AppendLine('        </article>')
}
[void]$sbIndex.AppendLine('      </div>')

$indexKanonik = "$SiteKok/arsiv/"
$indexBaslik = 'Rapor Arşivi | Spoodyman'
$indexAciklama = "Spoodyman rapor arşivi: $toplam rapor, $($tumIlk.ToString('d MMMM yyyy')) – $($tumSon.ToString('d MMMM yyyy')) arası Spoody figürü, tempo, kilit yarış ve istatistik analizleri."
$indexLd = LdYap 'CollectionPage' 'Rapor Arşivi' $indexKanonik ''
$indexHtml = SayfaUret -Baslik $indexBaslik -Aciklama $indexAciklama -Kanonik $indexKanonik -Crumb (CrumbYap '' '') -H1 'Rapor arşivi' -Lead "$toplam rapor, $($aylar.Count) ay. Tarihe göre en yeniden eskiye." -Govde $sbIndex.ToString() -LdJson $indexLd

if ($WhatIf) {
    Write-Output "WHATIF arsiv/index.html ($($aylar.Count) ay, $toplam rapor)"
} else {
    if (-not (Test-Path $ArsivDir)) { New-Item -ItemType Directory -Path $ArsivDir | Out-Null }
    [IO.File]::WriteAllText((Join-Path $ArsivDir 'index.html'), $indexHtml, $Utf8)
    Write-Output "OK arsiv/index.html ($($aylar.Count) ay, $toplam rapor)"
}

# ---------- 5. Sitemap senkronu ----------
if (Test-Path $SitemapYol) {
    $sm = [IO.File]::ReadAllText($SitemapYol)
    $mevcut = New-Object System.Collections.Generic.HashSet[string]
    foreach ($m in [regex]::Matches($sm, '<loc>([^<]+)</loc>')) { [void]$mevcut.Add($m.Groups[1].Value) }

    $eklenecek = New-Object System.Collections.Generic.List[string]
    foreach ($k in $kayitlar) {
        $loc = "$SiteKok/rapor/$($k.Dosya)"
        if ($mevcut.Add($loc)) {
            $eklenecek.Add("<url>`r`n    <loc>$loc</loc>`r`n    <lastmod>$($k.Tarih.ToString('yyyy-MM-dd'))</lastmod>`r`n  </url>") | Out-Null
        }
    }
    $bugun = (Get-Date).ToString('yyyy-MM-dd')
    foreach ($u in @("$SiteKok/arsiv/") + @($aylar | ForEach-Object { "$SiteKok/arsiv/$($_.Name).html" })) {
        if ($mevcut.Add($u)) {
            $eklenecek.Add("<url>`r`n    <loc>$u</loc>`r`n    <lastmod>$bugun</lastmod>`r`n  </url>") | Out-Null
        }
    }

    if ($eklenecek.Count -gt 0) {
        $sm = $sm -replace '</urlset>', (($eklenecek -join "`r`n") + "`r`n</urlset>")
        if ($WhatIf) {
            Write-Output "WHATIF sitemap: $($eklenecek.Count) URL eklenecek"
        } else {
            [IO.File]::WriteAllText($SitemapYol, $sm, $Utf8)
            Write-Output "OK sitemap: $($eklenecek.Count) URL eklendi"
        }
    } else {
        Write-Output 'OK sitemap: eklenecek yeni URL yok'
    }
}
