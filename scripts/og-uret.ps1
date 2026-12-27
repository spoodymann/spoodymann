# ============================================================
#  Rapor basina OG gorseli (1200x630 PNG)
#  Kullanim:
#    powershell -File .\scripts\og-uret.ps1 -Tum
#    powershell -File .\scripts\og-uret.ps1 -Files adana-6-aralik.html
# ============================================================
param(
    [string[]]$Files = @(),
    [switch]$Tum,
    [switch]$Force,
    [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$RepoRoot = Split-Path -Parent $PSScriptRoot
$RaporDir = Join-Path $RepoRoot 'rapor'
$OgDir = Join-Path $RepoRoot 'og'
$Utf8 = New-Object System.Text.UTF8Encoding($false)

$AyNo = @{ ocak=1; subat=2; mart=3; nisan=4; mayis=5; haziran=6; temmuz=7; agustos=8; eylul=9; ekim=10; kasim=11; aralik=12 }
$AyAd = @{ ocak='Ocak'; subat='Şubat'; mart='Mart'; nisan='Nisan'; mayis='Mayıs'; haziran='Haziran'; temmuz='Temmuz'; agustos='Ağustos'; eylul='Eylül'; ekim='Ekim'; kasim='Kasım'; aralik='Aralık' }
$SehirAd = @{
    adana='Adana'; ankara='Ankara'; antalya='Antalya'; bursa='Bursa'; diyarbakir='Diyarbakır';
    elazig='Elazığ'; istanbul='İstanbul'; izmir='İzmir'; kocaeli='Kocaeli'; sanliurfa='Şanlıurfa';
    veliefendi='Veliefendi'
}
$TurAd = @{
    ''='HIZ FİGÜRÜ RAPORU'; '-kilit-yaris'='KİLİT YARIŞ ANALİZİ'; '-tempo'='TEMPO ANALİZİ';
    '-istatistik'='İSTATİSTİK VE GALOPLAR'; '-sinif-dusme'='SINIF DÜŞME/YÜKSELME';
    '-degerlendirme'='SONUÇ DEĞERLENDİRMESİ'; '-evaluation'='SONUÇ DEĞERLENDİRMESİ'
}

function Renk([string]$hex) { [Drawing.ColorTranslator]::FromHtml($hex) }
$paper = Renk '#D9E5F3'
$ink = Renk '#161A20'
$accent = Renk '#D9B45A'
$muted = Renk '#5C6F85'
$grid = Renk '#C6D4E5'

function SehirGoster([string]$s) {
    if ($SehirAd.ContainsKey($s)) { return $SehirAd[$s] }
    if ($s.Length -eq 0) { return $s }
    return $s.Substring(0,1).ToUpper() + $s.Substring(1)
}

function FontSig($g, [string]$metin, [string]$aile, $stil, [single]$maxGenislik, [single]$baslangic) {
    $boy = $baslangic
    while ($boy -gt 18) {
        $f = New-Object Drawing.Font($aile, $boy, $stil)
        $w = $g.MeasureString($metin, $f).Width
        if ($w -le $maxGenislik) { return $f }
        $f.Dispose()
        $boy -= 2
    }
    return (New-Object Drawing.Font($aile, [single]18, $stil))
}

function OgUret([string]$dosyaAdi) {
    $m = [regex]::Match($dosyaAdi, '^([a-z_]+)-(\d{1,2})-([a-z]+)(-[a-z-]+)?\.html$')
    if (-not $m.Success) { return $false }
    $ayKey = $m.Groups[3].Value
    if (-not $AyNo.ContainsKey($ayKey)) { return $false }
    $sehirSlug = $m.Groups[1].Value
    if ($sehirSlug -like 'general*') { return $false }

    $gun = [int]$m.Groups[2].Value
    $tur = $m.Groups[4].Value
    $sehir = (SehirGoster $sehirSlug).ToUpper()
    $ayAdi = $AyAd[$ayKey]
    $turAd = if ($TurAd.ContainsKey($tur)) { $TurAd[$tur] } else { $tur.TrimStart('-').ToUpper() }
    $tarihObj = Get-Date -Year 2026 -Month $AyNo[$ayKey] -Day $gun
    if ($tur -eq '' -and $tarihObj -ge [datetime]'2026-12-27') { $turAd = 'SPOODY FİGÜRÜ RAPORU' }
    $tarih = "$gun $ayAdi 2026"

    $hedef = Join-Path $OgDir ([IO.Path]::GetFileNameWithoutExtension($dosyaAdi) + '.png')
    if ((Test-Path $hedef) -and (-not $Force)) { return $false }
    if ($WhatIf) { Write-Output "WHATIF og/$([IO.Path]::GetFileName($hedef))"; return $true }

    $bmp = New-Object Drawing.Bitmap 1200,630
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.Clear($paper)

    # izgara
    $gridPen = New-Object Drawing.Pen $grid, 1
    for ($x=60; $x -lt 1200; $x+=60) { $g.DrawLine($gridPen, $x, 0, $x, 630) }
    for ($y=60; $y -lt 630; $y+=60) { $g.DrawLine($gridPen, 0, $y, 1200, $y) }
    $gridPen.Dispose()

    # sol serit
    $inkBrush = New-Object Drawing.SolidBrush $ink
    $g.FillRectangle($inkBrush, 0, 0, 18, 630)

    # ust etiket + marka
    $mono = New-Object Drawing.Font('Consolas', 15, [Drawing.FontStyle]::Bold)
    $mutedBrush = New-Object Drawing.SolidBrush $muted
    $g.DrawString('GÜNLÜK AT YARIŞI ANALİZİ', $mono, $mutedBrush, 64, 52)
    $markaFont = New-Object Drawing.Font('Segoe UI', 20, [Drawing.FontStyle]::Bold)
    $g.DrawString('SPOODYMAN', $markaFont, $inkBrush, 960, 48)

    # sehir
    $sehirFont = FontSig $g $sehir 'Segoe UI' ([Drawing.FontStyle]::Bold) 700 78
    $sehirBoy = $g.MeasureString($sehir, $sehirFont)
    $g.DrawString($sehir, $sehirFont, $inkBrush, 60, 112)

    # tarih (sehrin altina dinamik)
    $tarihFont = New-Object Drawing.Font('Segoe UI', 36, [Drawing.FontStyle]::Regular)
    $tarihY = [single](112 + $sehirBoy.Height - 8)
    $tarihBoy = $g.MeasureString($tarih, $tarihFont)
    $g.DrawString($tarih, $tarihFont, $inkBrush, 64, $tarihY)

    # tur (tarihin altina dinamik)
    $accentBrush = New-Object Drawing.SolidBrush $accent
    $turFont = FontSig $g $turAd 'Segoe UI' ([Drawing.FontStyle]::Bold) 700 32
    $turY = [single]($tarihY + $tarihBoy.Height - 6)
    $turBoy = $g.MeasureString($turAd, $turFont)
    $g.DrawString($turAd, $turFont, $accentBrush, 64, $turY)

    # ince cizgi
    $cizgiY = [single][Math]::Max(368, ($turY + $turBoy.Height + 4))
    $cizgi = New-Object Drawing.Pen $ink, 3
    $g.DrawLine($cizgi, 64, $cizgiY, 720, $cizgiY)
    $cizgi.Dispose()

    # alt bilgi
    $altFont = New-Object Drawing.Font('Segoe UI', 20, [Drawing.FontStyle]::Regular)
    $g.DrawString('spoodymann.github.io', $altFont, $mutedBrush, 64, 430)
    $kucuk = New-Object Drawing.Font('Segoe UI', 18, [Drawing.FontStyle]::Regular)
    $g.DrawString('Spoody figürü  ·  tempo  ·  kilit yarış  ·  istatistik', $kucuk, $mutedBrush, 64, 466)

    # sagdaki figur barlari
    $bx = 840; $by = 500; $bw = 42; $gap = 16
    $yuk = @(105, 170, 135, 215, 185)
    for ($i=0; $i -lt 5; $i++) {
        $h = $yuk[$i]
        $renk = if ($i -eq 3) { $accentBrush } else { $inkBrush }
        $g.FillRectangle($renk, ($bx + $i*($bw+$gap)), ($by-$h), $bw, $h)
    }
    $barCizgi = New-Object Drawing.Pen $ink, 3
    $g.DrawLine($barCizgi, ($bx-10), $by, ($bx + 5*($bw+$gap)), $by)
    $barCizgi.Dispose()
    $g.DrawString('SON 5 FİGÜR', $mono, $mutedBrush, $bx, ($by+12))

    $g.Dispose()
    $bmp.Save($hedef, [Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()

    $sehirFont.Dispose(); $tarihFont.Dispose(); $turFont.Dispose(); $altFont.Dispose(); $kucuk.Dispose()
    $mono.Dispose(); $markaFont.Dispose(); $inkBrush.Dispose(); $mutedBrush.Dispose(); $accentBrush.Dispose()
    return $true
}

if (-not (Test-Path $OgDir)) { New-Item -ItemType Directory -Path $OgDir | Out-Null }

if ($Tum) {
    $hedef = Get-ChildItem $RaporDir -Filter '*.html' -File
} else {
    $hedef = @()
    foreach ($n in $Files) {
        $p = Join-Path $RaporDir $n
        if (Test-Path $p) { $hedef += (Get-Item $p) }
    }
}

$uretilen = 0; $atlanan = 0
foreach ($f in $hedef) {
    if (OgUret $f.Name) { $uretilen++ } else { $atlanan++ }
}
Write-Output "OK og-uret: $uretilen gorsel uretildi, $atlanan atlandi"
