# ============================================================
# Modulo 51 - Orquestacion FTP: orden, filtro por tipo, tamano de carpetas en cola y globo
# Puras: Get-FtpTipoTexto, Get-FtpBytes, Format-FtpSize, Get-FtpFiltrado, Get-FtpOrdenado, Get-FtpTooltip.
# GUI: Set-FtpEncabezados, Invoke-FtpRefrescar, Invoke-FtpOrdenar, Add-FtpTamano, Invoke-TamanoTick,
# Update-FtpTooltip, Hide-FtpTooltip. Motor de tamanos: 32b. Timer $tmrTam y globo $ttFtp: 48.
# Estado: $script:FtpOrden, $script:FtpEntradas, $script:TamCache, $script:TamCola, $script:TamEnCola, $script:TamActual.
# ============================================================
$script:FtpOrden = @{ pc = @{ Col = 0; Asc = $true }; cel = @{ Col = 0; Asc = $true } }
$script:FtpEntradas = @{ pc = @(); cel = @() }
$script:FtpTitulos = @('Nombre', 'Tamano', 'Fecha', 'Tipo', 'Size')
$script:FtpTipItem = $null
$script:TamCache = @{}
$script:TamCola = New-Object System.Collections.Queue
$script:TamEnCola = @{}
$script:TamActivos = New-Object System.Collections.ArrayList
$script:FtpDevId = ''

function Get-FtpTipoTexto($e) {
    if ($e.Tipo -eq 'dir') { return 'Carpeta' }
    if ($e.Tipo -eq 'link') { return 'Enlace' }
    return 'Archivo'
}

# Clave de cache de una carpeta: lado + ruta completa (en celular, con el id del dispositivo).
function Get-FtpClaveTam([string]$lado, $e) {
    if ($lado -eq 'pc') { return ('pc|' + (Join-Path $script:FtpRutaPc $e.Nombre)) }
    return ('cel|' + $script:FtpDevId + '|' + (Join-RutaCelular $script:FtpRutaCel $e.Nombre))
}

# Bytes para ordenar: archivo = su tamano; carpeta = lo calculado, o $null si aun no hay resultado util.
function Get-FtpBytes([string]$lado, $e) {
    if ($e.Tipo -eq 'file') { return [int64]$e.Tam }
    if ($e.Tipo -ne 'dir') { return $null }
    $r = $script:TamCache[(Get-FtpClaveTam $lado $e)]
    if ($null -eq $r -or $r.Estado -eq 'error' -or $r.Estado -eq 'tiempo') { return $null }
    return [int64]$r.Bytes
}

# Texto de la columna Size y del globo.
function Format-FtpSize([string]$lado, $e) {
    if ($e.Tipo -eq 'file') { return (Format-Tam $e.Tam) }
    if ($e.Tipo -ne 'dir') { return '' }
    $key = Get-FtpClaveTam $lado $e
    $r = $script:TamCache[$key]
    if ($null -eq $r) {
        if (Test-FtpTamEnCurso $key) { return 'calculando...' }
        if ($script:TamEnCola.ContainsKey($key)) { return 'en cola...' }
        return ''
    }
    if ($r.Estado -eq 'tope') { return '> 1 GB' }
    if ($r.Estado -eq 'tiempo') { return 'sin calcular (tiempo)' }
    if ($r.Estado -eq 'error') { return 'no disponible' }
    return (Format-Tam $r.Bytes)
}

# Filtro por tipo (puro): Todos | Carpetas | Archivos | Enlaces.
function Get-FtpFiltrado($entradas, [string]$filtro) {
    if ([string]::IsNullOrEmpty($filtro)) { return @($entradas) }
    $tipo = @{ Carpetas = 'dir'; Archivos = 'file'; Enlaces = 'link' }[$filtro]
    if ($null -eq $tipo) { return @($entradas) }
    return @(@($entradas) | Where-Object { $_.Tipo -eq $tipo })
}

# Orden puro: carpetas primero; luego la columna (0 Nombre, 1 Tamano, 2 Fecha, 3 Tipo, 4 Size).
function Get-FtpOrdenado([object[]]$entradas, [int]$col, [bool]$asc, [string]$lado = 'pc') {
    $grupo = @{ Expression = { if ($_.Tipo -eq 'dir') { 0 } else { 1 } }; Descending = $false }
    $clave = @{
        Expression = {
            if ($col -eq 1) { if ($_.Tipo -eq 'file') { [int64]$_.Tam } else { 0 } }
            elseif ($col -eq 2) { [string]$_.Fecha }
            elseif ($col -eq 3) { Get-FtpTipoTexto $_ }
            elseif ($col -eq 4) { $b = Get-FtpBytes $lado $_; if ($null -eq $b) { -1 } else { $b } }
            else { [string]$_.Nombre }
        }
        Descending = (-not $asc)
    }
    return @($entradas | Sort-Object -Property $grupo, $clave)
}

# Texto del globo de una entrada {Nombre,Tipo,Tam,Fecha} (puro salvo la cache de tamanos).
function Get-FtpTooltip($e, [string]$lado = 'pc') {
    $tam = 'no aplica'
    if ($e.Tipo -eq 'file') { $tam = (Format-Tam $e.Tam) + ' (' + $e.Tam + ' bytes)' }
    elseif ($e.Tipo -eq 'dir') { $tam = Format-FtpSize $lado $e }
    return ([string]$e.Nombre + "`r`nTipo: " + (Get-FtpTipoTexto $e) + "`r`nTamano: " + $tam + "`r`nFecha: " + [string]$e.Fecha)
}

# Pone ^ (ascendente) o v (descendente) en el titulo de la columna ordenada.
function Set-FtpEncabezados($lv, $o) {
    for ($i = 0; $i -lt $lv.Columns.Count; $i++) {
        $t = $script:FtpTitulos[$i]
        if ($i -eq $o.Col) { if ($o.Asc) { $t += ' ^' } else { $t += ' v' } }
        $lv.Columns[$i].Text = $t
    }
}

# Vuelve a llenar el panel con el filtro y el orden actuales. Si ordena por Size, encola las carpetas.
function Invoke-FtpRefrescar([string]$lado) {
    if ($lado -eq 'pc') { $lv = $lvFtpPc; $filtro = $cbFiltroPc.SelectedItem } else { $lv = $lvFtpCel; $filtro = $cbFiltroCel.SelectedItem }
    $o = $script:FtpOrden[$lado]
    $vista = Get-FtpOrdenado (Get-FtpFiltrado $script:FtpEntradas[$lado] $filtro) $o.Col $o.Asc $lado
    Fill-FtpLista $lv $vista $lado
    Set-FtpEncabezados $lv $o
    if ($o.Col -eq 4) { foreach ($e in @($script:FtpEntradas[$lado])) { Add-FtpTamano $lado $e } }
}

# Clic en encabezado: la misma columna invierte el orden; otra columna empieza ascendente.
function Invoke-FtpOrdenar([string]$lado, [int]$col) {
    $o = $script:FtpOrden[$lado]
    if ($o.Col -eq $col) { $o.Asc = -not $o.Asc } else { $o.Col = $col; $o.Asc = $true }
    Invoke-FtpRefrescar $lado
}

# Encola el calculo del tamano de una carpeta (no repite las calculadas ni las en cola).
function Add-FtpTamano([string]$lado, $e) {
    if ($e.Tipo -ne 'dir') { return }
    $key = Get-FtpClaveTam $lado $e
    if ($script:TamCache.ContainsKey($key) -or $script:TamEnCola.ContainsKey($key)) { return }
    if ($lado -eq 'pc') {
        $it = @{ Lado = 'pc'; Key = $key; Ruta = (Join-Path $script:FtpRutaPc $e.Nombre) }
    }
    else {
        if (-not $script:FtpDevId) { return }
        $it = @{ Lado = 'cel'; Key = $key; Id = $script:FtpDevId; Ruta = (Join-RutaCelular $script:FtpRutaCel $e.Nombre) }
    }
    $script:TamEnCola[$key] = $true
    $script:TamCola.Enqueue($it)
    $tmrTam.Start()
}

# Guarda un resultado y actualiza la fila correspondiente si sigue visible.
function Guardar-FtpTamano($it, $r) {
    $script:TamCache[$it.Key] = $r
    [void]$script:TamEnCola.Remove($it.Key)
    if ($it.Lado -eq 'pc') { $lv = $lvFtpPc } else { $lv = $lvFtpCel }
    foreach ($row in $lv.Items) {
        $e = $row.Tag
        if ($e.Tipo -eq 'dir' -and (Get-FtpClaveTam $it.Lado $e) -eq $it.Key) { $row.SubItems[4].Text = Format-FtpSize $it.Lado $e }
    }
    Mostrar-FtpTamEstado
}

# Descarta lo pendiente al cambiar de carpeta (el cache se conserva) y corta los adb en curso.
function Limpiar-FtpTamanos {
    $script:TamCola.Clear()
    $script:TamEnCola = @{}
    foreach ($act in @($script:TamActivos)) {
        try { $act.Job.Proc.Kill() } catch { }
        Remove-Item -LiteralPath $act.Job.Salida -Force -ErrorAction SilentlyContinue
    }
    $script:TamActivos.Clear()
}

# True si esa carpeta se esta calculando ahora mismo.
function Test-FtpTamEnCurso([string]$key) {
    foreach ($act in @($script:TamActivos)) { if ($act.Item.Key -eq $key) { return $true } }
    return $false
}

# Barra de estado con el avance de los tamanos.
function Mostrar-FtpTamEstado {
    $n = $script:TamCola.Count + $script:TamActivos.Count
    if ($n -gt 0) { Set-Estado ('Calculando tamanos de carpetas: ' + $n + ' pendientes') 'warn' }
    else { Set-Estado 'Tamanos de carpetas listos' 'ok' }
}

# Un paso de la cola (lo llama $tmrTam cada 200 ms): hasta 3 du en paralelo; PC calcula de inmediato.
function Invoke-TamanoTick {
    try { Invoke-TamanoPaso }
    catch { Write-Log ('Tamano error en cola: ' + $_.Exception.Message + ' | ' + $_.ScriptStackTrace); Set-Estado ('Tamano error: ' + $_.Exception.Message) 'err' }
}

function Invoke-TamanoPaso {
    foreach ($act in @($script:TamActivos)) {
        $r = Read-TamanoCelular $act.Job
        if ($null -ne $r) {
            [void]$script:TamActivos.Remove($act)
            Guardar-FtpTamano $act.Item $r
        }
    }
    while ($script:TamActivos.Count -lt 3 -and $script:TamCola.Count -gt 0) {
        $it = $script:TamCola.Dequeue()
        if ($it.Lado -eq 'pc') { Guardar-FtpTamano $it (Get-TamanoPc $it.Ruta); continue }
        try { [void]$script:TamActivos.Add(@{ Item = $it; Job = (Start-TamanoCelular $it.Id $it.Ruta) }) }
        catch { Guardar-FtpTamano $it @{ Bytes = 0; Estado = 'error' } }
    }
    if ($script:TamActivos.Count -eq 0 -and $script:TamCola.Count -eq 0) {
        $tmrTam.Stop()
        foreach ($l in @('pc', 'cel')) { if ($script:FtpOrden[$l].Col -eq 4) { Invoke-FtpRefrescar $l } }
    }
    Mostrar-FtpTamEstado
}

# Globo de la entrada bajo el cursor; solo se redibuja al cambiar de entrada.
function Update-FtpTooltip([string]$lado, $ev) {
    if ($lado -eq 'pc') { $lv = $lvFtpPc } else { $lv = $lvFtpCel }
    $it = $lv.GetItemAt($ev.X, $ev.Y)
    if ($null -eq $it) { Hide-FtpTooltip; return }
    if ([object]::ReferenceEquals($it, $script:FtpTipItem)) { return }
    $script:FtpTipItem = $it
    Add-FtpTamano $lado $it.Tag
    $ttFtp.Show((Get-FtpTooltip $it.Tag $lado), $lv, $ev.X + 16, $ev.Y + 18, 4000)
}

function Hide-FtpTooltip {
    $ttFtp.Hide($lvFtpPc)
    $ttFtp.Hide($lvFtpCel)
    $script:FtpTipItem = $null
}
