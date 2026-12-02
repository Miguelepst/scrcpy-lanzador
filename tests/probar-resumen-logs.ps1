# Prueba de tools/resumen-logs.ps1: normal, filtro por hora, pendientes, limite y carpeta sin log. Salida 1 si algo falla.
$ErrorActionPreference = 'Stop'
$script = Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\resumen-logs.ps1'
$dir = Join-Path ([IO.Path]::GetTempPath()) ("resumen_" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir | Out-Null
$fallos = 0
function Check($ok, $msg) { if ($ok) { "OK    $msg" } else { "FALLO $msg"; $script:fallos++ } }
try {
    $w = 'D:\x y\logs\'
    [IO.File]::WriteAllText((Join-Path $dir 'a.log'), "=== scrcpy ===`r`nINFO: ok`r`n[server] ERROR: Video encoder 'X' not found`r`nWARN: Device disconnected`r`n")
    [IO.File]::WriteAllText((Join-Path $dir 'b.log'), "=== scrcpy ===`r`nINFO: todo bien`r`n")
    [IO.File]::WriteAllText((Join-Path $dir 'scrcpy_wifi_herramienta.log'),
        "2026-12-02 16:00:00  scrcpy cerrado: viejo X codigo=1 log=`r`n" +
        "2026-12-02 17:29:46  Lanzado: scrcpy -s ABC123 --no-audio --window-title `"t`"`r`n" +
        "2026-12-02 17:29:47  adb devices -l => ruido | ruido`r`n" +
        "2026-12-02 17:31:30  scrcpy cerrado: Pixel ABC123 codigo=2 log=${w}a.log`r`n" +
        "2026-12-02 17:31:31  scrcpy cerrado: Moto 192.168.1.5:5555 codigo=0 log=${w}b.log`r`n" +
        "2026-12-02 17:32:00  scrcpy cerrado: Sin log Z codigo=1 log=`r`n" +
        "2026-12-02 17:33:00  Error al lanzar scrcpy en Q: boom`r`n")
    $o = @(& $script -Carpeta $dir -Desde '17:00')
    Check ($o -contains '17:31:30 cerrado  Pixel ABC123 | codigo=2 | Video encoder ''X'' not found') 'normal: cerrado con codigo y primer ERROR del log'
    Check ($o -contains '17:31:31 cerrado  Moto 192.168.1.5:5555 | codigo=0 | -') 'normal: sesion sin ERROR muestra guion'
    Check ($o -contains '17:29:46 lanzado  ABC123') 'normal: lanzado con el id'
    Check ($o -contains '17:32:00 cerrado  Sin log Z | codigo=1 | -') 'normal: sin log no falla'
    Check (($o -join "`n") -notmatch 'ruido') 'normal: omite lineas de adb'
    Check (($o -join "`n") -notmatch 'viejo') 'filtro: -Desde descarta eventos anteriores'
    Check (@($o | Where-Object { $_ -like '*aviso*boom*' }).Count -eq 1) 'normal: incluye avisos de error al lanzar'
    $ult = @(& $script -Carpeta $dir -Desde '00:00' -Max 2)
    Check ($ult.Count -eq 2 -and $ult[1] -like '*boom*') 'limite: -Max conserva los ultimos'
    Check (-not (($o -join "`n") -match 'Pendientes')) 'pendientes: sin .out/.err no avisa'
    [IO.File]::WriteAllText((Join-Path $dir 'c.log.err'), 'x')
    Check ((@(& $script -Carpeta $dir -Desde '17:00') -join "`n") -match 'Pendientes sin unir: 1') 'pendientes: avisa de .out/.err sin unir'
    $vacia = Join-Path $dir 'vacia'; New-Item -ItemType Directory -Path $vacia | Out-Null
    Check ((@(& $script -Carpeta $vacia) -join '') -match 'Sin scrcpy_wifi_herramienta.log') 'error: carpeta sin log de herramienta no rompe'
} finally { Remove-Item -LiteralPath $dir -Recurse -Force }
if ($fallos) { "FALLARON $fallos"; exit 1 }
'resumen-logs: todo OK'
