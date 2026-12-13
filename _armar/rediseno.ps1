# Rediseño (Etapa 2): toma el index.html ya armado y genera la versión con el menú de 7 secciones.
# Uso: & .\_armar\rediseno.ps1 [-Repo <carpeta del repo>] [-Destino prueba|raiz]
#   prueba (por defecto): escribe prueba/index.html, oculta para Google.
#   raiz: reemplaza el index.html publicado (solo cuando Abel apruebe).
param([string]$Repo = (Split-Path $PSScriptRoot -Parent), [ValidateSet('prueba','raiz')][string]$Destino = 'prueba')
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$dir = Join-Path $PSScriptRoot 'rediseno'
function Leer($n) { [IO.File]::ReadAllText((Join-Path $dir $n), $utf8) }
function Cambiar([string]$texto, [string]$viejo, [string]$nuevo, [string]$que) {
  if (-not $texto.Contains($viejo)) { throw "No encontré: $que" }
  return $texto.Replace($viejo, $nuevo)
}
$html = [IO.File]::ReadAllText((Join-Path $Repo 'index.html'), $utf8)
if ($html.Contains('id="pl-capa"')) { throw 'El index.html ya tiene el rediseño: arrancá desde el armado de armar.ps1' }

# 1. Idioma, buscadores y vista previa al compartir
$html = Cambiar $html '<html>' '<html lang="es">' 'etiqueta html'
$extra = Leer 'head.html'
if ($Destino -eq 'prueba') { $extra += "<meta name=""robots"" content=""noindex,nofollow"">`n" }
else { $extra += "<link rel=""canonical"" href=""https://www.peregrinosalujan.com.ar/"">`n" }
$html = Cambiar $html '<meta name="theme-color" content="#0f5592">' ('<meta name="theme-color" content="#0f5592">' + "`n" + $extra) 'theme-color'

# 2. Fotos metidas en el archivo: pasan a archivos aparte (img/auto) y cargan cuando se ven
$imgDir = Join-Path $Repo 'img\auto'
if (-not (Test-Path $imgDir)) { New-Item -ItemType Directory -Path $imgDir | Out-Null }
$sha = [Security.Cryptography.SHA1]::Create()
$script:n = 0
$html = [regex]::Replace($html, '(<img\b[^>]*?)src="data:image/(jpeg|png|webp);base64,([A-Za-z0-9+/=]{20000,})"', {
  param($m)
  $bytes = [Convert]::FromBase64String($m.Groups[3].Value)
  $ext = @{ jpeg = 'jpg'; png = 'png'; webp = 'webp' }[$m.Groups[2].Value]
  if ($script:n -eq 0) { $nombre = "portada.$ext" }
  else { $nombre = (([BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '').Substring(0, 12).ToLower()) + ".$ext" }
  [IO.File]::WriteAllBytes((Join-Path $imgDir $nombre), $bytes)
  $pre = $m.Groups[1].Value
  if ($script:n -gt 0 -and $pre -notmatch 'loading=') { $pre = $pre + 'loading="lazy" decoding="async" ' }
  $script:n++
  return $pre + 'src="/img/auto/' + $nombre + '"'
})
"Fotos pasadas a archivos: $script:n"

# 3. Rutas: en /prueba/ los archivos se buscan en la raíz del sitio
foreach ($par in @(@('src="img/', 'src="/img/'), @('href="icons/', 'href="/icons/'), @('href="manifest.webmanifest"', 'href="/manifest.webmanifest"'), @("fetch('mapa-base.json')", "fetch('/mapa-base.json')"), @('"recorrido-chacabuco-lujan.gpx', '"/recorrido-chacabuco-lujan.gpx'))) {
  $html = $html.Replace($par[0], $par[1])
}
$html = $html.Replace("navigator.serviceWorker.register('sw.js')", "navigator.serviceWorker.register('/sw.js')")

# 4. Menú de 7 secciones
$html = [regex]::Replace($html, '(?s)(<nav class="site-nav" id="siteNav" aria-label="Secciones">).*?(</nav>)', {
  param($m)
  $m.Groups[1].Value + "`n      " + '<a href="#inicio">Inicio</a><a href="#historia">Nuestra historia</a><a href="#camino">El camino</a><a href="#intencion">Tu intención</a><a href="#palabra">Camino de fe</a><a href="#comunidad">Comunidad</a><a class="cta-gold" href="#participa">Participá</a>' + "`n    " + $m.Groups[2].Value
})
if (-not $html.Contains('<a href="#historia">Nuestra historia</a>')) { throw 'No cambió el menú' }

# 5. Páginas internas: qué partes muestra cada una (los enlaces viejos siguen andando)
$pages = @'
  const PAGES=[
    ['inicio','Inicio',['.hero-full','#bienvenida','#historia-destacada','#tarjetas','#proxima','#proposito','#invitacion']],
    ['historia','Nuestra historia',['#historia','#fotos']],
    ['camino','El camino',['.about','#camino','#maria']],
    ['tramos','Por tramos',['#tramos']],
    ['jornadas','Programa',['#jornadas']],
    ['modos','Auto, moto o bici',['#modos']],
    ['parroquias','Parroquias',['#parroquias']],
    ['preparacion','Preparación',['#preparacion','#equipo']],
    ['intencion','Tu intención',['#intencion']],
    ['palabra','Palabra del día',['#palabra']],
    ['rosario','Santo Rosario',['#rosario']],
    ['biblioteca','Biblioteca',['#biblioteca']],
    ['cancionero','Cancionero',['#cancionero']],
    ['comunidad','Comunidad',['#testimonios','#comunidad']],
    ['inscripcion','Participá',['#participa','#inscripcion','#ficha','#aporte']]
  ];
'@
$html = [regex]::Replace($html, '(?s)  const PAGES=\[\r?\n.*?\r?\n  \];\r?\n', { param($m) $pages.Replace("`r`n", "`n") })
if (-not $html.Contains("['intencion','Tu intención',['#intencion']]")) { throw 'No cambiaron las páginas internas' }

# 6. Portada: nombre, lema y los tres botones
$hero = @'
<span class="pre">Un camino de fe, encuentro y esperanza</span>
    <h1>Peregrinos<br>a Luján</h1>
    <p class="pl-lema">Muchos caminos. Una misma Madre.</p>
    <div class="hero-orn" aria-hidden="true"><i></i><span>✦</span><i></i></div>
    <p class="pl-comp">No todos caminamos de la misma manera, pero todos podemos peregrinar con el corazón.</p>
    <div class="pl-hero-btns"><a class="pl-hb-1" href="#intencion">Dejar mi intención</a><a class="pl-hb-2" href="#camino">Conocer el camino</a><a class="pl-hb-3" href="#participa">Quiero participar</a></div>
'@
$antes = $html.Length
$html = [regex]::Replace($html, '(?s)<span class="pre">Peregrinación mariana a pie · cuatro jornadas</span>.*?id="heroCta".*?</a>', { param($m) $hero.Replace("`r`n", "`n").TrimEnd() })
if ($html.Length -eq $antes -or -not $html.Contains('class="pl-hero-btns"')) { throw 'No cambió la portada' }

# 7. Secciones nuevas en su lugar
$html = Cambiar $html '<section class="hp-sec" id="proposito"' ((Leer 'inicio.html') + '<section class="hp-sec" id="proposito"') 'Nuestro propósito'
$i = $html.IndexOf('<section id="fotos"'); if ($i -lt 0) { $m = [regex]::Match($html, '<section[^>]*\bid="fotos"'); $i = $m.Index; if (-not $m.Success) { throw 'No encontré la sección de fotos' } }
$html = $html.Insert($i, (Leer 'historia.html'))
$m = [regex]::Match($html, '<section[^>]*\bid="parroquias"'); if (-not $m.Success) { throw 'No encontré Parroquias' }
$html = $html.Insert($m.Index, (Leer 'modos.html'))
$m = [regex]::Match($html, '<section[^>]*\bid="modos"'); $html = $html.Insert($m.Index, (Leer 'tramos.html'))
$m = [regex]::Match($html, '<section[^>]*\bid="inscripcion"'); if (-not $m.Success) { throw 'No encontré Inscripción' }
$html = $html.Insert($m.Index, (Leer 'participa.html'))
$m = [regex]::Match($html, '<section[^>]*\bid="testimonios"'); if (-not $m.Success) { throw 'No encontré Testimonios' }
$html = $html.Insert($m.Index, (Leer 'comunidad.html'))
$m = [regex]::Match($html, '<section[^>]*\bid="comunidad"'); if (-not $m.Success) { throw 'No encontré Comunidad' }
$html = $html.Insert($m.Index, '<section class="pl-sec" id="cancionero" aria-label="Cancionero"><div class="wrap"></div></section>' + "`n")
$i = $html.IndexOf('</main>'); if ($i -lt 0) { throw 'No encontré </main>' }
$html = $html.Insert($i, (Leer 'intencion.html'))

# 8. Estilos, pestañas y barra del celular
$i = $html.LastIndexOf('</body>'); if ($i -lt 0) { throw 'No encontré </body>' }
$html = $html.Insert($i, (Leer 'capa.html'))

# 8b. Etiquetas de cabecera (título, ícono, descripción, manifest) que quedaron dentro del body: pasan al head
$m = [regex]::Match($html, '(?s)</head>(<body[^>]*>)((?:\s*(?:<title>[^<]*</title>|<(?:meta|link)\b[^>]*>))+)')
if (-not $m.Success) { throw 'No encontré las etiquetas de cabecera después de <body>' }
$html = $html.Remove($m.Index, $m.Length).Insert($m.Index, "`n" + $m.Groups[2].Value.Trim() + "`n</head>" + $m.Groups[1].Value + "`n")

# 9. Guardar
if ($Destino -eq 'prueba') {
  $out = Join-Path $Repo 'prueba'
  if (-not (Test-Path $out)) { New-Item -ItemType Directory -Path $out | Out-Null }
  [IO.File]::WriteAllText((Join-Path $out 'index.html'), $html, $utf8)
  'Listo: ' + (Join-Path $out 'index.html') + ' (' + [math]::Round($html.Length / 1MB, 2) + ' MB)'
} else {
  [IO.File]::WriteAllText((Join-Path $Repo 'index.html'), $html, $utf8)
  'Listo: index.html publicado con el rediseño (' + [math]::Round($html.Length / 1MB, 2) + ' MB)'
}
