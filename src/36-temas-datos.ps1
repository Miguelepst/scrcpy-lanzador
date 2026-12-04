# ============================================================
# Modulo 36 - Temas de color: paletas y contraste (datos puros, sin controles)
# Funciones: Get-TemaNombres, Resolve-TemaNombre, Get-TemaPaleta, Get-ColorTema,
# Get-Luminancia, Get-Contraste. Un tema nuevo = una entrada en $script:Temas.
# Colores en hex RRGGBB. Lo usan 35/40/46/47/60/69 (colores) y 53 (aplicar).
# ============================================================
$script:TemaActual = 'Claro'
$script:Temas = [ordered]@{
    'Claro' = @{
        Oscuro = $false; Fondo = 'F0F0F0'; Panel = 'FFFFFF'; Texto = '000000'; Boton = 'E1E1E1'; Borde = 'ADADAD'
        Ayuda = 'FFFCE6'; AyudaTxt = '000000'
        OkBg = 'D4EDDA'; OkFg = '14532D'; ErrBg = 'F8D7DA'; ErrFg = '7F1D1D'; WarnBg = 'FFF3CD'; WarnFg = '7A5B00'
        Fallo = 'B22222'
        Seleccion = '0063B1'; SeleccionTxt = 'FFFFFF'; SelInact = 'D9D9D9'; SelInactTxt = '000000'
        Cabecera = 'F0F0F0'; CabeceraTxt = '000000'; TextoDes = '6D6D6D'; Acento = '1E7B34'
    }
    # Oscuro: azul pizarra (ambiente de noche).
    'Oscuro' = @{
        Oscuro = $true; Fondo = '1F2430'; Panel = '262C3A'; Texto = 'B8C2D0'; Boton = '313A4C'; Borde = '4A566B'
        Ayuda = '2B3342'; AyudaTxt = 'B8C2D0'
        OkBg = '1F3A33'; OkFg = 'A3D9C0'; ErrBg = '462A33'; ErrFg = 'F0B6C0'; WarnBg = '3F3A24'; WarnFg = 'E6D08C'
        Fallo = 'F09098'
        Seleccion = '3D5A80'; SeleccionTxt = 'E6EDF5'; SelInact = '33425A'; SelInactTxt = 'B8C2D0'
        Cabecera = '2D3547'; CabeceraTxt = 'B8C2D0'; TextoDes = '8794A8'; Acento = '5B8DEF'
    }
    # Oscuro comodo: gris calido, texto hueso (sin blanco ni negro puros).
    'Oscuro comodo' = @{
        Oscuro = $true; Fondo = '2B2B2B'; Panel = '333333'; Texto = 'D0CCC2'; Boton = '3E3E3C'; Borde = '5A5A56'
        Ayuda = '38352B'; AyudaTxt = 'D0CCC2'
        OkBg = '2F3D33'; OkFg = 'B5D3BC'; ErrBg = '45302F'; ErrFg = 'E6BDB8'; WarnBg = '453D28'; WarnFg = 'E3CF9A'
        Fallo = 'E6948C'
        Seleccion = '5A5448'; SeleccionTxt = 'E4E0D6'; SelInact = '45423B'; SelInactTxt = 'D0CCC2'
        Cabecera = '3A3A38'; CabeceraTxt = 'D0CCC2'; TextoDes = 'A29E94'; Acento = 'C9A66B'
    }
}

function Get-TemaNombres { return [string[]]@($script:Temas.Keys) }

# Nombre valido o 'Claro' (INI viejo, vacio o valor desconocido).
function Resolve-TemaNombre([string]$nombre) {
    if ($nombre -and $script:Temas.Contains($nombre)) { return $nombre }
    return 'Claro'
}

function Get-TemaPaleta([string]$nombre) { return $script:Temas[(Resolve-TemaNombre $nombre)] }

# Color de una clave de la paleta (tema actual si no se indica otro).
function Get-ColorTema([string]$clave, [string]$tema) {
    if (-not $tema) { $tema = $script:TemaActual }
    return [System.Drawing.ColorTranslator]::FromHtml('#' + (Get-TemaPaleta $tema)[$clave])
}

function Get-Luminancia([string]$hex) {
    $v = foreach ($i in 0, 2, 4) {
        $c = [Convert]::ToInt32($hex.Substring($i, 2), 16) / 255.0
        if ($c -le 0.03928) { $c / 12.92 } else { [math]::Pow(($c + 0.055) / 1.055, 2.4) }
    }
    return 0.2126 * $v[0] + 0.7152 * $v[1] + 0.0722 * $v[2]
}

# Relacion de contraste WCAG (1 a 21) entre dos colores hex.
function Get-Contraste([string]$a, [string]$b) {
    $x = Get-Luminancia $a; $y = Get-Luminancia $b
    return ([math]::Max($x, $y) + 0.05) / ([math]::Min($x, $y) + 0.05)
}
