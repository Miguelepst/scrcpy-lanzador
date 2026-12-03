# ============================================================
# Modulo 33 - Transferencia: copia PC <-> celular con adb push/pull
# Funciones: Test-ExisteCelular, Get-NombreAlterno, Get-ComandoTransfer,
# Invoke-Transfer. Sin GUI: el conflicto, el progreso y el ejecutor llegan
# por scriptblock (la GUI pondra un ejecutor asincrono). Sin cmd.exe.
# Depende de: 10-utilidades y 32-transfer-listado.
# ============================================================
function Test-ExisteCelular([string]$id, [string]$ruta) {
    if (-not (Test-RutaCelular $ruta)) { throw ('Ruta del celular no valida: ' + $ruta) }
    $o = Run-Adb @('-s', $id, 'shell', ('test -e ' + (ConvertTo-ShQuote $ruta) + ' && echo SI || echo NO'))
    return ($o.Trim() -eq 'SI')
}

function Test-ExisteDestino([string]$id, [string]$sentido, [string]$dir, [string]$nombre) {
    if ($sentido -eq 'Enviar') { return (Test-ExisteCelular $id (Join-RutaCelular $dir $nombre)) }
    return (Test-Path -LiteralPath (Join-Path $dir $nombre))
}

# 'foto.jpg' -> 'foto (2).jpg' (o (3), ...) hasta que $existe devuelva $false. Carpetas: sin extension.
function Get-NombreAlterno([string]$nombre, [scriptblock]$existe, [bool]$esCarpeta = $false) {
    $base = $nombre
    $ext = ''
    if (-not $esCarpeta) {
        $ext = [System.IO.Path]::GetExtension($nombre)
        $base = [System.IO.Path]::GetFileNameWithoutExtension($nombre)
        if ($base -eq '') { $base = $nombre; $ext = '' }
    }
    for ($n = 2; $n -le 999; $n++) {
        $cand = $base + ' (' + $n + ')' + $ext
        if (-not (& $existe $cand)) { return $cand }
    }
    throw ('No hay nombre libre para ' + $nombre)
}

# Argumentos de adb (puro). Carpeta existente + sobrescribir: el destino es la carpeta
# padre, para que adb FUSIONE en vez de anidar Carpeta\Carpeta.
function Get-ComandoTransfer([string]$id, [string]$sentido, [string]$origen, [string]$dirDestino, [string]$nombreFinal, [bool]$esCarpeta, [bool]$mezclar) {
    if ($sentido -eq 'Enviar') {
        if (-not (Test-RutaCelular $dirDestino)) { throw ('Ruta del celular no valida: ' + $dirDestino) }
        $verbo = 'push'
        if ($esCarpeta -and $mezclar) { $dest = $dirDestino } else { $dest = Join-RutaCelular $dirDestino $nombreFinal }
    }
    elseif ($sentido -eq 'Recibir') {
        if (-not (Test-RutaCelular $origen)) { throw ('Ruta del celular no valida: ' + $origen) }
        $verbo = 'pull'
        if ($esCarpeta -and $mezclar) { $dest = $dirDestino } else { $dest = Join-Path $dirDestino $nombreFinal }
    }
    else { throw ('Sentido no valido: ' + $sentido) }
    return @('-s', $id, $verbo, $origen, $dest)
}

function Get-AccionConflicto($r, [ref]$todos) {
    if ($r -is [string]) { return $r }
    if ($null -eq $r) { return 'Omitir' }
    $p = $r.PSObject.Properties.Name
    if (($p -contains 'Todos') -and $r.Todos) { $todos.Value = [string]$r.Accion }
    return [string]$r.Accion
}

function Invoke-Transfer {
    param(
        [string]$Id, [string]$Sentido, [object[]]$Items, [string]$DirDestino,
        [scriptblock]$Conflicto = $null, [scriptblock]$Progreso = $null,
        [scriptblock]$Ejecutar = { param($a) Run-Adb $a }
    )
    if ($Sentido -ne 'Enviar' -and $Sentido -ne 'Recibir') { throw ('Sentido no valido: ' + $Sentido) }
    $res = [pscustomobject]@{ Hechos = 0; Omitidos = 0; Errores = @(); Cancelado = $false }
    if ($Sentido -eq 'Enviar') {
        if (-not (Test-RutaCelular $DirDestino)) { throw ('Ruta del celular no valida: ' + $DirDestino) }
        [void](Run-Adb @('-s', $Id, 'shell', ('mkdir -p ' + (ConvertTo-ShQuote $DirDestino))))
    }
    elseif (-not (Test-Path -LiteralPath $DirDestino)) { [void](New-Item -ItemType Directory -Path $DirDestino -Force) }

    $todos = ''
    $total = @($Items).Count
    $n = 0
    foreach ($it in @($Items)) {
        $n++
        $nombre = [string]$it.Nombre
        $esDir = ($it.Tipo -eq 'dir')
        if ($nombre -eq '' -or $nombre -match '[\\/]') { $res.Errores += ('Nombre no valido: ' + $nombre); continue }
        if ($null -ne $Progreso) { & $Progreso ('Transfiriendo ' + $n + ' de ' + $total + ': ' + $nombre) }
        $final = $nombre
        $mezclar = $false
        if (Test-ExisteDestino $Id $Sentido $DirDestino $nombre) {
            $accion = $todos
            if ($accion -eq '') {
                $accion = 'Omitir'
                if ($null -ne $Conflicto) {
                    $r = & $Conflicto ([pscustomobject]@{ Nombre = $nombre; Tipo = $it.Tipo; Destino = $DirDestino })
                    $accion = Get-AccionConflicto $r ([ref]$todos)
                }
            }
            if ($accion -eq 'Cancelar') { $res.Cancelado = $true; break }
            if ($accion -eq 'Sobrescribir') { $mezclar = $true }
            elseif ($accion -eq 'Ambos') {
                $existe = { param($c) Test-ExisteDestino $Id $Sentido $DirDestino $c }
                $final = Get-NombreAlterno $nombre $existe $esDir
            }
            else { $res.Omitidos++; continue }
        }
        try {
            $a = Get-ComandoTransfer $Id $Sentido ([string]$it.Origen) $DirDestino $final $esDir $mezclar
            $out = [string](& $Ejecutar $a)
            $fallo = '(?im)^adb(\.exe)?: (error|fatal|failed)|failed to copy|no devices/emulators|device .* not found'
            if (($out -match '\b(pushed|pulled)\b') -and ($out -notmatch $fallo)) { $res.Hechos++ }
            else { $res.Errores += ($nombre + ': ' + $out.Trim()) }
        }
        catch { $res.Errores += ($nombre + ': ' + $_.Exception.Message) }
    }
    return $res
}
