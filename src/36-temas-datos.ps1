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
    }
    'Oscuro' = @{
        Oscuro = $true; Fondo = '1E1E1E'; Panel = '2A2A2A'; Texto = 'E8E8E8'; Boton = '3A3A3A'; Borde = '555555'
        Ayuda = '33301F'; AyudaTxt = 'E8E8E8'
        OkBg = '1E3A2B'; OkFg = 'A8E0B8'; ErrBg = '4A2326'; ErrFg = 'F4B8BB'; WarnBg = '4A3D14'; WarnFg = 'F0D58A'
        Fallo = 'FF8A80'
    }
    'Oscuro comodo' = @{
        Oscuro = $true; Fondo = '2B2B2B'; Panel = '333333'; Texto = 'D0CCC2'; Boton = '3E3E3C'; Borde = '5A5A56'
        Ayuda = '38352B'; AyudaTxt = 'D0CCC2'
        OkBg = '2F3D33'; OkFg = 'B5D3BC'; ErrBg = '45302F'; ErrFg = 'E6BDB8'; WarnBg = '453D28'; WarnFg = 'E3CF9A'
        Fallo = 'E6948C'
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
