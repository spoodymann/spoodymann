# ============================================================
#  Rapor sayfalarindaki satir ici <style> bloklarini ortak CSS
#  dosyalarina tasir. Ayni CSS icerigi tek dosyada tutulur ve
#  tarayici tarafindan sayfalar arasinda cache'lenir.
# ============================================================
param([string[]]$Files = @(), [switch]$Tum, [switch]$WhatIf)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$RaporDir = Join-Path $RepoRoot 'rapor'
$CssDir = Join-Path $RepoRoot 'css\rapor'
$Utf8 = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $CssDir)) { New-Item -ItemType Directory -Path $CssDir -Force | Out-Null }

$desen = '(?is)<style(?:\s[^>]*)?>(.*?)</style>'
$islenen = 0
$linkSayisi = 0
$yeniCss = 0

if ($Tum) {
    $hedef = Get-ChildItem $RaporDir -Filter '*.html' -File
} else {
    $hedef = @()
    foreach ($n in $Files) {
        $p = Join-Path $RaporDir $n
        if (Test-Path $p) { $hedef += (Get-Item $p) }
    }
}

foreach ($f in $hedef) {
    if ($f.Name -notmatch '^[a-z_]+-\d{1,2}-[a-z]+(-[a-z-]+)?\.html$') { continue }
    if ($f.Name -like '*ayni_yuzey*') { continue }

    $c = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8)
    if ($c -notmatch '<style') { continue }

    $bom = $false
    $bytes = [IO.File]::ReadAllBytes($f.FullName)
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { $bom = $true }

    $yeni = [regex]::Replace($c, $desen, {
        param($m)
        $css = $m.Groups[1].Value
        $sha = [Security.Cryptography.SHA1]::Create()
        $hash = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($css))).Replace('-','').ToLower()
        $sha.Dispose()
        $dosya = Join-Path $CssDir "$hash.css"
        if (-not (Test-Path $dosya)) {
            if (-not $WhatIf) { [IO.File]::WriteAllText($dosya, $css, $Utf8) }
            $script:yeniCss++
        }
        $script:linkSayisi++
        return "<link rel=""stylesheet"" href=""../css/rapor/$hash.css"">"
    })

    if ($yeni -ne $c) {
        if (-not $WhatIf) { [IO.File]::WriteAllText($f.FullName, $yeni, (New-Object Text.UTF8Encoding($bom))) }
        $islenen++
    }
}

Write-Output "OK css-disari: $islenen sayfa islendi, $linkSayisi style blogu tasindi, $yeniCss yeni CSS dosyasi"
