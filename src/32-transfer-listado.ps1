# ============================================================
# Modulo 32 - Transferencia: rutas y listado (PC y celular)
# Funciones: Get-CarpetaRecibidos, Test-RutaCelular, ConvertTo-ShQuote,
# Join-RutaCelular, Get-PadreCelular, ConvertFrom-LsCelular,
# Get-EntradasCelular, Get-EntradasPc. Sin GUI; todo adb pasa por Run-Adb.
# Entrada: @{Nombre,Tipo(dir|file|link),Tam,Fecha}. Depende de: 10-utilidades.
# ============================================================
$script:CarpetaCelular = '/sdcard/Download/ScrcpyLanzador'

function Get-CarpetaRecibidos([string]$base) {
    return (Join-Path (Join-Path $base 'transferencias') 'recibidos')
}

function Test-RutaCelular([string]$ruta) {
    if ([string]::IsNullOrWhiteSpace($ruta)) { return $false }
    if ($ruta -notmatch '^/') { return $false }
    if ($ruta -match '[\x00-\x1f]') { return $false }
    if ($ruta -match '(^|/)\.\.(/|$)') { return $false }
    return $true
}

# Comillas simples para el shell del celular; una comilla simple dentro se escapa como '\''
function ConvertTo-ShQuote([string]$s) {
    return ("'" + ($s -replace "'", "'\''") + "'")
}

function Join-RutaCelular([string]$base, [string]$nombre) {
    return ($base.TrimEnd('/') + '/' + $nombre)
}

function Get-PadreCelular([string]$ruta) {
    $r = $ruta.TrimEnd('/')
    $i = $r.LastIndexOf('/')
    if ($i -le 0) { return '/' }
    return $r.Substring(0, $i)
}

function Sort-Entradas($lista) {
    return @($lista | Sort-Object @{ Expression = { if ($_.Tipo -eq 'file') { 1 } else { 0 } } }, @{ Expression = { $_.Nombre.ToLowerInvariant() } })
}

# Parsea la salida de `ls -lA` de Android (toybox). Ignora 'total N' y lo que no encaje.
function ConvertFrom-LsCelular([string]$txt) {
    $res = @()
    foreach ($l in ($txt -split "`n")) {
        $l = $l.TrimEnd("`r")
        if ($l -match '^([-dlbcps])\S*\s+\d+\s+\S+\s+\S+\s+(\d+)\s+(\d{4}-\d{2}-\d{2})\s+(\d{2}:\d{2})\s+(.+)$') {
            $nombre = $Matches[5]
            $tipo = 'file'
            if ($Matches[1] -eq 'd') { $tipo = 'dir' }
            elseif ($Matches[1] -eq 'l') { $tipo = 'link'; $nombre = ($nombre -split ' -> ')[0] }
            $res += [pscustomobject]@{ Nombre = $nombre; Tipo = $tipo; Tam = [int64]$Matches[2]; Fecha = ($Matches[3] + ' ' + $Matches[4]) }
        }
    }
    return (Sort-Entradas $res)
}

function Get-EntradasCelular([string]$id, [string]$ruta) {
    if (-not (Test-RutaCelular $ruta)) { throw ('Ruta del celular no valida: ' + $ruta) }
    $dir = $ruta.TrimEnd('/') + '/'
    $out = Run-Adb @('-s', $id, 'shell', ('ls -lA ' + (ConvertTo-ShQuote $dir)))
    $e = @(ConvertFrom-LsCelular $out)
    if ($e.Count -eq 0 -and $out -match '(?i)(No such file|Permission denied|Not a directory|device .* not found|no devices/emulators)') {
        throw ('No se pudo listar ' + $ruta + ': ' + $out.Trim())
    }
    return $e
}

function Get-EntradasPc([string]$ruta) {
    if (-not (Test-Path -LiteralPath $ruta -PathType Container)) { throw ('No existe la carpeta del PC: ' + $ruta) }
    $res = @()
    foreach ($i in (Get-ChildItem -LiteralPath $ruta -Force -ErrorAction Stop)) {
        $tipo = 'file'
        $tam = [int64]0
        if ($i.PSIsContainer) { $tipo = 'dir' } else { $tam = [int64]$i.Length }
        $res += [pscustomobject]@{ Nombre = $i.Name; Tipo = $tipo; Tam = $tam; Fecha = $i.LastWriteTime.ToString('yyyy-MM-dd HH:mm') }
    }
    return (Sort-Entradas $res)
}
