# Arma la pagina propia a partir del index.html de la version de Claude.
# Uso: powershell -File _armar\armar.ps1 -Src <carpeta con el index.html bajado> [-Out <carpeta del repo>]
param([Parameter(Mandatory=$true)][string]$Src, [string]$Out = (Split-Path $PSScriptRoot -Parent))
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$html = [IO.File]::ReadAllText((Join-Path $Src 'index.html'), $utf8)
if ($html.Length -lt 100000 -or $html -notmatch 'Peregrinos a Luj') { throw 'El index.html bajado no parece la pagina de Peregrinos' }

$head = @'
<link rel="manifest" href="manifest.webmanifest">
<link rel="apple-touch-icon" sizes="180x180" href="icons/apple-touch-icon.png">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-title" content="Peregrinos a Luján">
<meta name="apple-mobile-web-app-status-bar-style" content="default">
<meta name="application-name" content="Peregrinos a Luján">
'@
$html = [regex]::Replace($html, '<link rel="apple-touch-icon" href="data:image/png;base64,[^"]+">', '')
$tc = '<meta name="theme-color" content="#0f5592">'
if (-not $html.Contains($tc)) { throw 'No encontre theme-color' }
$html = $html.Replace($tc, $tc + "`n" + $head)

$tail = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'fuera-de-claude.html'), $utf8)
$i = $html.LastIndexOf('</body>')
if ($i -lt 0) { $html = $html + $tail } else { $html = $html.Substring(0, $i) + $tail + $html.Substring($i) }
[IO.File]::WriteAllText((Join-Path $Out 'index.html'), $html, $utf8)

# Archivos que acompanan (si se bajaron)
foreach ($f in 'mapa-base.json', 'recorrido-chacabuco-lujan.gpx') { $p = Join-Path $Src $f; if (Test-Path $p) { Copy-Item $p $Out -Force } }
$img = Join-Path $Src 'img'; if (Test-Path $img) { Copy-Item "$img\*" (Join-Path $Out 'img') -Force }
'Listo: ' + (Join-Path $Out 'index.html')
