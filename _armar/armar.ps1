# Arma la pagina propia a partir del index.html de la version de Claude.
# Uso: powershell -File _armar\armar.ps1 -Src <carpeta con el index.html bajado> [-Out <carpeta del repo>]
param([Parameter(Mandatory=$true)][string]$Src, [string]$Out = (Split-Path $PSScriptRoot -Parent))
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$html = [IO.File]::ReadAllText((Join-Path $Src 'index.html'), $utf8)
if ($html.Length -lt 100000 -or $html -notmatch 'Peregrinos a Luj') { throw 'El index.html bajado no parece la pagina de Peregrinos' }

$head = @'
<link rel="manifest" href="manifest.webmanifest">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-title" content="Peregrinos a Luján">
<meta name="apple-mobile-web-app-status-bar-style" content="default">
<meta name="application-name" content="Peregrinos a Luján">
'@
$html = [regex]::Replace($html, '<link rel="apple-touch-icon" href="data:image/png;base64,[^"]+">', '')
$html = [regex]::Replace($html, '<link rel="icon" type="image/svg\+xml" href="data:image/svg\+xml,[^"]+">', '')
$tc = '<meta name="theme-color" content="#0f5592">'
if (-not $html.Contains($tc)) { throw 'No encontre theme-color' }
$base = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'base-propia.html'), $utf8)
$html = $html.Replace($tc, $tc + "`n" + $head + $base)

# Archivos subidos: de /_blob/ (Claude) al almacenamiento propio
$html = $html.Replace("'url(`"/_blob/'", "'url(`"'+(window.__BLOB||'/_blob/')")
$html = $html.Replace("'/_blob/'", "(window.__BLOB||'/_blob/')")
if ($html.Contains('/_blob/''+') -and $html -match "[^|]'/_blob/'\+") { throw 'Quedo un /_blob/ sin cambiar' }

# Textos que nombraban a Claude
$html = $html.Replace('Las postas se ven al abrir la página con una cuenta de Claude.', 'Todavía no hay postas cargadas.')
$html = $html.Replace('Las fotos se ven al abrir esta página con una cuenta de Claude.', 'Todavía no hay fotos cargadas.')
$html = $html.Replace('El dibujo del ícono lo pone el teléfono (puede verse el de Claude o una letra); lo importante es el nombre.', 'Queda con el logo de Peregrinos a Luján y se abre a pantalla completa, también sin señal.')
$html = $html.Replace('https://claude.ai/artifact/Kj81iGHqNGQArtAYq5rD4n', 'https://www.peregrinosalujan.com.ar/')
$html = $html.Replace('https://abelmateo1980-commits.github.io/peregrinos-lujan/', 'https://www.peregrinosalujan.com.ar/')

$tail = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'fuera-de-claude.html'), $utf8)
$i = $html.LastIndexOf('</body>')
if ($i -lt 0) { $html = $html + $tail } else { $html = $html.Substring(0, $i) + $tail + $html.Substring($i) }
[IO.File]::WriteAllText((Join-Path $Out 'index.html'), $html, $utf8)

# Archivos que acompanan (si se bajaron)
foreach ($f in 'mapa-base.json', 'recorrido-chacabuco-lujan.gpx') { $p = Join-Path $Src $f; if (Test-Path $p) { Copy-Item $p $Out -Force } }
$img = Join-Path $Src 'img'; if (Test-Path $img) { Copy-Item "$img\*" (Join-Path $Out 'img') -Force }
'Listo: ' + (Join-Path $Out 'index.html')
