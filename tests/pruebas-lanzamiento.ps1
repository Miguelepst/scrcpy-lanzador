# pruebas-lanzamiento.ps1 - Pruebas del lanzamiento directo de scrcpy (sin cmd.exe) y de los logs.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.
. (Join-Path $Root 'src/65-sesiones.ps1')

$dA = [pscustomobject]@{ Id = '192.168.1.10:5555'; Modelo = 'Pixel 7'; Serie = 'AAA' }
$dB = [pscustomobject]@{ Id = 'R58M123XYZ'; Modelo = 'Galaxy S21'; Serie = 'BBB' }
$argsBase = ' --no-audio --video-bit-rate 6M --max-size 1280'
$logsTmp = Join-Path ([System.IO.Path]::GetTempPath()) ('scrcpy_lanz_' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $logsTmp)

function Test-SinShell($l) {
    $todo = [string]$l.Params.FilePath + ' ' + [string]$l.Params.ArgumentList
    return ($todo -notmatch 'cmd(\.exe)?\b') -and ($todo -notmatch '\|\|') -and ($todo -notmatch '>>') -and ($todo -notmatch 'pause')
}

Check 'Lanzar sin log: exe directo, args y titulo, sin redireccion ni ventana oculta' {
    $l = Get-LanzamientoScrcpy $dA $argsBase '' 'scrcpy' 'C:\w'
    $p = $l.Params
    ($p.FilePath -eq 'scrcpy') -and
    ($p.ArgumentList -eq '-s 192.168.1.10:5555 --no-audio --video-bit-rate 6M --max-size 1280 --window-title "Pixel 7 - 192.168.1.10:5555"') -and
    ($p.WorkingDirectory -eq 'C:\w') -and $p.PassThru -and
    (-not $p.ContainsKey('WindowStyle')) -and (-not $p.ContainsKey('RedirectStandardOutput')) -and (-not $p.ContainsKey('RedirectStandardError'))
}
Check 'Lanzar con log: oculto y salida/errores a <log>.out/.err' {
    $log = Join-Path $logsTmp 'a.log'
    $p = (Get-LanzamientoScrcpy $dA $argsBase $log 'scrcpy' 'C:\w').Params
    ($p.WindowStyle -eq 'Hidden') -and ($p.RedirectStandardOutput -eq ($log + '.out')) -and ($p.RedirectStandardError -eq ($log + '.err'))
}
Check 'Lanzar: sin cmd.exe, sin || pause y sin >> (con y sin log)' {
    $a = Get-LanzamientoScrcpy $dA $argsBase '' 'scrcpy' 'C:\w'
    $b = Get-LanzamientoScrcpy $dA $argsBase (Join-Path $logsTmp 'a.log') 'scrcpy' 'C:\w'
    (Test-SinShell $a) -and (Test-SinShell $b)
}
Check 'Lanzar: dos celulares tienen titulo, serial y temporales distintos' {
    $a = (Get-LanzamientoScrcpy $dA $argsBase (Join-Path $logsTmp 'a.log') 'scrcpy' 'C:\w').Params
    $b = (Get-LanzamientoScrcpy $dB $argsBase (Join-Path $logsTmp 'b.log') 'scrcpy' 'C:\w').Params
    ($a.ArgumentList -like '-s 192.168.1.10:5555 *') -and ($b.ArgumentList -like '-s R58M123XYZ *') -and
    ($a.ArgumentList -like '*--window-title "Pixel 7 - 192.168.1.10:5555"') -and ($b.ArgumentList -like '*--window-title "Galaxy S21 - R58M123XYZ"') -and
    ($a.RedirectStandardOutput -ne $b.RedirectStandardOutput) -and ($a.RedirectStandardError -ne $b.RedirectStandardError)
}
Check 'Lanzar: el titulo no deja comillas ni caracteres de shell' {
    $d = [pscustomobject]@{ Id = 'X1'; Modelo = 'Mi "tel" & calc|x>y'; Serie = 'S' }
    $l = Get-LanzamientoScrcpy $d $argsBase '' 'scrcpy' 'C:\w'
    $t = [regex]::Match($l.Params.ArgumentList, '--window-title "([^"]*)"$').Groups[1].Value
    ($t -eq 'Mi tel  calcxy - X1') -and (Test-SinShell $l)
}
Check 'Lanzar: Comando conserva el formato del encabezado del log' {
    (Get-LanzamientoScrcpy $dA $argsBase '' 'scrcpy' 'C:\w').Comando -eq 'scrcpy -s 192.168.1.10:5555 --no-audio --video-bit-rate 6M --max-size 1280 --window-title "Pixel 7 - 192.168.1.10:5555"'
}
Check 'Procesos reales a la vez: cada log une solo su salida, codigos propios y sin temporales' {
    $pw = (Get-Command pwsh).Source
    $res = @()
    foreach ($x in @(@{ d = $dA; n = 'a'; code = 3 }, @{ d = $dB; n = 'b'; code = 0 })) {
        $log = Join-Path $logsTmp ($x.n + '2.log')
        [System.IO.File]::WriteAllText($log, "=== encabezado " + $x.n + " ===`r`n")
        $l = Get-LanzamientoScrcpy $x.d $argsBase $log $pw $logsTmp
        $l.Params.ArgumentList = '-NoProfile -Command "Start-Sleep -Milliseconds 300; [Console]::Out.WriteLine(''salida ' + $x.n + '''); [Console]::Error.WriteLine(''error ' + $x.n + '''); exit ' + $x.code + '"'
        $sp = $l.Params
        $pr = Start-Process @sp
        try { $null = $pr.Handle } catch { }
        $res += @{ pr = $pr; log = $log; n = $x.n; code = $x.code }
    }
    $ok = $true
    foreach ($r in $res) {
        $ok = $ok -and $r.pr.WaitForExit(30000)
        $ok = $ok -and ([int]$r.pr.ExitCode -eq $r.code)
        $unido = $false
        for ($i = 0; $i -lt 25 -and -not $unido; $i++) { $unido = Join-LogsTemp $r.log; if (-not $unido) { Start-Sleep -Milliseconds 200 } }
        $ok = $ok -and $unido
        $otro = if ($r.n -eq 'a') { 'b' } else { 'a' }
        $txt = Get-Content -LiteralPath $r.log -Raw
        $ok = $ok -and ($txt -match ('=== encabezado ' + $r.n)) -and ($txt -match ('salida ' + $r.n)) -and ($txt -match ('error ' + $r.n)) -and
              ($txt -notmatch ('salida ' + $otro)) -and
              (-not (Test-Path -LiteralPath ($r.log + '.out'))) -and (-not (Test-Path -LiteralPath ($r.log + '.err')))
    }
    $ok
}
Check 'Join-LogsTemp: sin log o sin temporales no falla ni toca el log' {
    $log = Join-Path $logsTmp 'c.log'
    [System.IO.File]::WriteAllText($log, 'solo encabezado')
    $null = Join-LogsTemp ''
    $null = Join-LogsTemp $log
    (Get-Content -LiteralPath $log -Raw) -eq 'solo encabezado'
}
Check 'Join-LogsTemp: temporal en uso no se une ni se pierde; al liberarse se une una sola vez' {
    $log = Join-Path $logsTmp 'd.log'
    [System.IO.File]::WriteAllText($log, "cab`r`n")
    [System.IO.File]::WriteAllText($log + '.err', "boom`r`n")
    $h = [System.IO.File]::Open($log + '.err', 'Open', 'Write', 'ReadWrite')
    try { $r1 = Join-LogsTemp $log; $durante = Get-Content -LiteralPath $log -Raw } finally { $h.Dispose() }
    $r2 = Join-LogsTemp $log
    $r3 = Join-LogsTemp $log
    $txt = Get-Content -LiteralPath $log -Raw
    (-not $r1) -and ($durante -eq "cab`r`n") -and $r2 -and $r3 -and
    ([regex]::Matches($txt, 'boom').Count -eq 1) -and (-not (Test-Path -LiteralPath ($log + '.err')))
}
Check 'Pausa entre lanzamientos: solo entre celulares, nunca con uno solo ni tras el ultimo' {
    ((Get-PausaLanzamiento 1 1) -eq 0) -and ((Get-PausaLanzamiento 1 2) -eq 3000) -and
    ((Get-PausaLanzamiento 2 2) -eq 0) -and ((Get-PausaLanzamiento 2 3) -eq 3000) -and ((Get-PausaLanzamiento 3 3) -eq 0)
}
Remove-Item -LiteralPath $logsTmp -Recurse -Force -ErrorAction SilentlyContinue
