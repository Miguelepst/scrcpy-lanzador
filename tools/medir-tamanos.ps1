# ============================================================
# tools/medir-tamanos.ps1 - Mide tiempos reales del calculo de tamano de carpetas (solo lectura).
# Uso:  pwsh -NoProfile -File tools\medir-tamanos.ps1 -Pc "<carpeta PC>" -Cel "/sdcard/<carpeta>"
#   -Pc  : mide la carpeta y sus subcarpetas directas (hasta -MaxPc), sin tope, y anota cuando cruza 1, 2, 5 y 10 GB.
#   -Cel : mide con `du -s -k` cada subcarpeta directa (hasta -MaxCel) y simula la cola con 3 en paralelo.
# Salida: tabla en consola y CSV en la carpeta temporal (fuera del repo: trae rutas locales, no se commitea).
# No cambia nada en el PC ni en el celular. No usa src/. Tomas: ejecutar dos veces (frio y caliente) y comparar.
# ============================================================
param(
    [string]$Pc = '',
    [string]$Cel = '',
    [string]$Id = '',
    [string]$Adb = 'adb',
    [int]$MaxPc = 15,
    [int]$MaxCel = 200,
    [int]$MaxPcMs = 30000,
    [int]$MaxCelMs = 15000,
    [string]$Salida = ''
)
$ErrorActionPreference = 'Stop'
if (-not $Pc -and -not $Cel) {
    Write-Host 'Uso: pwsh -NoProfile -File tools\medir-tamanos.ps1 -Pc "<carpeta PC>" -Cel "/sdcard/<carpeta>"'
    exit 1
}
if (-not $Salida) { $Salida = Join-Path ([System.IO.Path]::GetTempPath()) ('medir-tamanos-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.csv') }
$TopeApp = 8000   # ms: corte del PC en la app (32b $script:TamLimiteMs)
$TopeCelApp = 20000   # ms: corte del celular en la app (32b $script:TamLimiteCelMs)

function Save-Fila($fila) { $fila | Export-Csv -LiteralPath $Salida -Append -Encoding UTF8 }

function Get-Percentil([double[]]$v, [double]$p) {
    if ($v.Count -eq 0) { return 0 }
    $s = @($v | Sort-Object)
    $i = [int][math]::Ceiling($p * $s.Count) - 1
    if ($i -lt 0) { $i = 0 }
    return $s[$i]
}

# Cola simulada: 3 trabajos en paralelo, cada uno dura min(ms, 8 s) como en la app. Devuelve segundos totales.
function Get-SimCola([double[]]$ms, [int]$n, [double]$tope) {
    $w = @(0.0, 0.0, 0.0)
    foreach ($t in @($ms | Select-Object -First $n)) {
        $k = 0
        for ($j = 1; $j -lt 3; $j++) { if ($w[$j] -lt $w[$k]) { $k = $j } }
        $w[$k] += [math]::Min($t, $tope)
    }
    return [math]::Round((($w | Measure-Object -Maximum).Maximum) / 1000, 1)
}

function Measure-CarpetaPc([string]$ruta, [string]$nombre) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    [int64]$suma = 0
    [int]$n = 0
    [int64]$ms1gb = -1
    [int64]$ms2gb = -1
    [int64]$ms5gb = -1
    [int64]$ms10gb = -1
    $estado = 'ok'
    try {
        $opt = New-Object System.IO.EnumerationOptions
        $opt.RecurseSubdirectories = $true
        $opt.IgnoreInaccessible = $true
        foreach ($f in [System.IO.DirectoryInfo]::new($ruta).EnumerateFiles('*', $opt)) {
            $suma += $f.Length
            $n++
            if ($ms1gb -lt 0 -and $suma -gt 1GB) { $ms1gb = $sw.ElapsedMilliseconds }
            if ($ms2gb -lt 0 -and $suma -gt 2GB) { $ms2gb = $sw.ElapsedMilliseconds }
            if ($ms5gb -lt 0 -and $suma -gt 5GB) { $ms5gb = $sw.ElapsedMilliseconds }
            if ($ms10gb -lt 0 -and $suma -gt 10GB) { $ms10gb = $sw.ElapsedMilliseconds }
            if ($sw.ElapsedMilliseconds -gt $MaxPcMs) { $estado = 'cortado'; break }
        }
    }
    catch { $estado = 'error' }
    $total = $sw.ElapsedMilliseconds
    # Tiempo que gastaria la app: se detiene al cruzar 10 GB o a los 8 s, lo que ocurra primero.
    $app = $total
    if ($ms10gb -ge 0) { $app = $ms10gb }
    $app = [math]::Min($app, $TopeApp)
    return [pscustomobject]@{ Lado = 'pc'; Nombre = $nombre; Archivos = $n; GB = [math]::Round($suma / 1GB, 2); MsTotal = $total; Ms1GB = $ms1gb; Ms2GB = $ms2gb; Ms5GB = $ms5gb; Ms10GB = $ms10gb; MsApp = $app; Estado = $estado }
}

function Format-Sh([string]$s) { return ("'" + $s.Replace("'", "'\''") + "'") }

function Invoke-AdbCorto([string[]]$args2, [int]$limiteMs) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Adb
    foreach ($a in $args2) { [void]$psi.ArgumentList.Add($a) }
    $psi.RedirectStandardOutput = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $p = [System.Diagnostics.Process]::Start($psi)
    $tarea = $p.StandardOutput.ReadToEndAsync()
    if (-not $p.WaitForExit($limiteMs)) {
        try { $p.Kill() } catch { }
        return @{ Ms = $sw.ElapsedMilliseconds; Txt = ''; Codigo = -1; Cortado = $true }
    }
    $p.WaitForExit()
    return @{ Ms = $sw.ElapsedMilliseconds; Txt = [string]$tarea.Result; Codigo = $p.ExitCode; Cortado = $false }
}

function Measure-CarpetaCel([string]$ruta) {
    $r = Invoke-AdbCorto @('-s', $Id, 'shell', ('du -s -k ' + (Format-Sh ($ruta.TrimEnd('/') + '/')))) $MaxCelMs
    $estado = 'ok'
    [double]$gb = 0
    if ($r.Cortado) { $estado = 'cortado' }
    elseif ($r.Codigo -eq 0 -and $r.Txt -match '^\s*(\d+)\s') { $gb = [math]::Round([int64]$Matches[1] / 1MB, 2) }
    else { $estado = 'error' }
    return [pscustomobject]@{ Lado = 'cel'; Nombre = ''; Archivos = 0; GB = $gb; MsTotal = $r.Ms; Ms1GB = -1; MsApp = [math]::Min($r.Ms, $TopeCelApp); Estado = $estado }
}

function Show-Resumen([string]$titulo, $filas) {
    $filas = @($filas)
    $t = [double[]]@($filas | ForEach-Object { $_.MsTotal })
    $app = [double[]]@($filas | ForEach-Object { $_.MsApp })
    Write-Host ''
    Write-Host ('=== ' + $titulo + ': ' + $filas.Count + ' carpetas ===')
    Write-Host ('Tiempo real (ms): mediana ' + (Get-Percentil $t 0.5) + ' | p90 ' + (Get-Percentil $t 0.9) + ' | max ' + (Get-Percentil $t 1))
    Write-Host ('Pasan de 8 s: ' + @($filas | Where-Object { $_.MsTotal -gt $TopeApp }).Count + ' | cortadas por mi limite: ' + @($filas | Where-Object { $_.Estado -eq 'cortado' }).Count + ' | error: ' + @($filas | Where-Object { $_.Estado -eq 'error' }).Count)
    $g = @($filas | Where-Object { $_.Ms1GB -ge 0 })
    if ($filas[0].Lado -eq 'pc') {
        Write-Host ('Cruzan 1 GB (con el tope viejo): ' + $g.Count)
        foreach ($k in @('Ms1GB', 'Ms2GB', 'Ms5GB', 'Ms10GB')) {
            $v = [double[]]@($filas | Where-Object { $_.$k -ge 0 } | ForEach-Object { [double]$_.$k })
            if ($v.Count -gt 0) { Write-Host ('  ' + $k + ': lo alcanzan ' + $v.Count + ' | mediana ' + (Get-Percentil $v 0.5) + ' ms | max ' + (Get-Percentil $v 1) + ' ms') }
        }
    }
    $topeLado = $TopeCelApp
    if ($filas[0].Lado -eq 'pc') { $topeLado = $TopeApp }
    foreach ($n in @(50, 100, 200)) {
        if ($filas.Count -ge $n) { Write-Host ('Cola simulada de ' + $n + ' (3 en paralelo): ' + (Get-SimCola $app $n $topeLado) + ' s') }
    }
    $prom = ($app | Measure-Object -Average).Average
    Write-Host ('Estimado para 200 carpetas con el promedio de la app (' + [math]::Round($prom) + ' ms): ' + [math]::Round($prom * 200 / 3 / 1000, 1) + ' s')
}

if ($Pc) {
    if (-not (Test-Path -LiteralPath $Pc -PathType Container)) { throw ('No existe la carpeta del PC: ' + $Pc) }
    $filasPc = New-Object System.Collections.ArrayList
    $lista = @(Get-ChildItem -LiteralPath $Pc -Directory -ErrorAction SilentlyContinue | Select-Object -First $MaxPc)
    Write-Host ('PC: midiendo la carpeta y ' + $lista.Count + ' subcarpetas (limite ' + $MaxPcMs + ' ms cada una)...')
    $fila = Measure-CarpetaPc $Pc '(raiz)'
    [void]$filasPc.Add($fila); Save-Fila $fila
    Write-Host ('  raiz: ' + $fila.Archivos + ' archivos, ' + $fila.GB + ' GB, ' + $fila.MsTotal + ' ms (' + $fila.Estado + ')')
    $i = 0
    foreach ($d in $lista) {
        $i++
        $fila = Measure-CarpetaPc $d.FullName $d.Name
        [void]$filasPc.Add($fila); Save-Fila $fila
        Write-Host ('  ' + $i + '/' + $lista.Count + ': ' + $fila.Archivos + ' archivos, ' + $fila.GB + ' GB, ' + $fila.MsTotal + ' ms (' + $fila.Estado + ')')
    }
    Show-Resumen 'PC' $filasPc
}

if ($Cel) {
    if (-not $Id) {
        $linea = @(& $Adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\sdevice$' } | Select-Object -First 1)
        if ($linea.Count -eq 0) { throw 'Sin celular en estado device (adb devices).' }
        $Id = ($linea[0] -split '\s+')[0]
    }
    $q = Invoke-AdbCorto @('-s', $Id, 'shell', ('find ' + (Format-Sh ($Cel.TrimEnd('/') + '/')) + ' -mindepth 1 -maxdepth 1 -type d')) 30000
    $dirs = @($q.Txt -split "`r?`n" | Where-Object { $_ -like '/*' } | ForEach-Object { $_ -replace '/{2,}', '/' } | Select-Object -First $MaxCel)
    Write-Host ('Celular: ' + $dirs.Count + ' subcarpetas de ' + $Cel + ' (limite ' + $MaxCelMs + ' ms cada una)...')
    if ($dirs.Count -eq 0) { throw 'La ruta no tiene subcarpetas o no se pudo listar.' }
    $filasCel = New-Object System.Collections.ArrayList
    $i = 0
    foreach ($d in $dirs) {
        $i++
        $fila = Measure-CarpetaCel $d
        $fila.Nombre = ('c' + $i.ToString('000'))
        [void]$filasCel.Add($fila); Save-Fila $fila
        if ($i % 20 -eq 0) { Write-Host ('  ' + $i + '/' + $dirs.Count) }
    }
    Show-Resumen 'Celular' $filasCel
}

Write-Host ''
Write-Host ('CSV (fuera del repo, no commitear): ' + $Salida)
