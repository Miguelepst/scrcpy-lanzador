# ============================================================
# Modulo 65 - Orquestacion: lanzar y vigilar sesiones scrcpy
# Funciones: Get-LanzamientoScrcpy (arma los parametros de Start-Process, pura),
# Get-PausaLanzamiento (espera entre celulares, pura),
# Join-LogsTemp (une <log>.out/.err al .log), Start-ScrcpySel (lanza scrcpy por
# cada dispositivo, con log por lanzamiento), Check-Procs (vigila cierres cada 2 s).
# scrcpy se lanza directo, sin cmd.exe (ver docs/decisiones/0002).
# ============================================================
function Get-LanzamientoScrcpy($d, [string]$argsStr, [string]$logFile, [string]$exe, [string]$dir) {
    $titulo = (($d.Modelo + ' - ' + $d.Id) -replace '[^A-Za-z0-9 ._:-]', '')
    $cmdArgs = '-s ' + $d.Id + $argsStr + ' --window-title "' + $titulo + '"'
    $p = @{ FilePath = $exe; ArgumentList = $cmdArgs; WorkingDirectory = $dir; PassThru = $true }
    if ($logFile -ne '') {
        $p.WindowStyle = 'Hidden'
        $p.RedirectStandardOutput = $logFile + '.out'
        $p.RedirectStandardError = $logFile + '.err'
    }
    return [pscustomobject]@{ Params = $p; Comando = ('scrcpy ' + $cmdArgs) }
}

function Get-PausaLanzamiento([int]$i, [int]$n) {
    # Pausa tras lanzar el celular $i de $n: solo entre celulares (nunca tras el ultimo ni con uno solo).
    # Dos scrcpy pegados a veces chocan al abrir el tunel de adb; 3 s lo evita. La GUI no se bloquea (Wait-Ms).
    if ($n -le 1 -or $i -ge $n) { return 0 }
    return 3000
}

function Join-LogsTemp([string]$log) {
    # Devuelve $true si no quedo nada pendiente. Un temporal en uso (scrcpy/adb aun lo tiene abierto)
    # no se toca y devuelve $false: se reintenta en el siguiente tick. Nunca une dos veces.
    if ($log -eq '') { return $true }
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $ok = $true
    foreach ($ext in '.out', '.err') {
        $f = $log + $ext
        if (-not (Test-Path -LiteralPath $f)) { continue }
        $fs = $null
        try {
            # FileShare.None: abre solo si nadie mas tiene el archivo (si no, lanza y reintentamos).
            $fs = New-Object System.IO.FileStream($f, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::None)
            $txt = (New-Object System.IO.StreamReader($fs, $utf8)).ReadToEnd()
            if ($txt.Length -gt 0) {
                if ($ext -eq '.err') { $txt = "`r`n" + '--- stderr ---' + "`r`n" + $txt }
                [System.IO.File]::AppendAllText($log, $txt, $utf8)
            }
            $fs.Dispose(); $fs = $null
            try { Remove-Item -LiteralPath $f -ErrorAction Stop } catch { Write-Log ('No pude borrar ' + $f + ': ' + $_.Exception.Message) }
        } catch { $ok = $false }
        finally { if ($null -ne $fs) { $fs.Dispose() } }
    }
    return $ok
}

function Start-ScrcpySel($sel) {
    Save-Ajustes
    $argsStr = Get-ScrcpyArgs
    $lista = @($sel); $n = $lista.Count; $i = 0
    foreach ($d in $lista) {
        $i++
        if ($n -gt 1) { Set-Estado ('Lanzando ' + $i + ' de ' + $n + ': ' + $d.Modelo + ' ...') 'info' }
        $logFile = ''
        try {
            if ($chkLog.Checked) {
                $idSafe = ($d.Id -replace '[^A-Za-z0-9._-]', '_')
                $logFile = Join-Path $LogDir ('scrcpy_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '_' + $idSafe + '.log')
            }
            $l = Get-LanzamientoScrcpy $d $argsStr $logFile $ScrcpyExe $ScriptDir
            if ($logFile -ne '') {
                $hdr = '=== scrcpy ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ===' + "`r`n" + `
                       'Celular: ' + $d.Modelo + ' | ID: ' + $d.Id + ' | Serie: ' + $d.Serie + "`r`n" + `
                       'Comando: ' + $l.Comando + "`r`n" + `
                       '--- salida de scrcpy ---' + "`r`n"
                [System.IO.File]::WriteAllText($logFile, $hdr, (New-Object System.Text.UTF8Encoding($false)))
            }
            $sp = $l.Params
            $pr = Start-Process @sp
            try { $null = $pr.Handle } catch { }   # fija el handle para poder leer ExitCode despues
            Write-Log ('Lanzado: ' + $l.Comando)
            $script:Procs += @{ Proc = $pr; Log = $logFile; Name = ($d.Modelo + ' ' + $d.Id) }
        } catch {
            Write-Log ('Error al lanzar scrcpy en ' + $d.Id + ': ' + $_.Exception.Message)
            Set-Estado ('No pude lanzar scrcpy: ' + $_.Exception.Message) 'err'
        }
        $pausa = Get-PausaLanzamiento $i $n
        if ($pausa -gt 0) { Wait-Ms $pausa }
    }
    Set-Estado ('scrcpy lanzado en ' + $n + ' celular(es)') 'ok'
}

function Check-Procs {
    if ($script:Procs.Count -eq 0) { return }
    $quedan = @()
    foreach ($p in $script:Procs) {
        $ended = $false
        try { $ended = $p.Proc.HasExited } catch { $ended = $true }
        if (-not $ended) { $quedan += $p; continue }
        $pend = ''
        if (-not (Join-LogsTemp $p.Log)) {
            $p.Reintentos = 1 + [int]$p.Reintentos
            if ($p.Reintentos -le 5) { $quedan += $p; continue }   # ~10 s de gracia para que se liberen
            $pend = 'Salida pendiente de unir en ' + $p.Log + '.out / .err'
        }
        $code = 0
        try { $code = [int]$p.Proc.ExitCode } catch { }
        Write-Log ('scrcpy cerrado: ' + $p.Name + ' codigo=' + $code + ' log=' + $p.Log)
        if ($code -ne 0) {
            $tail = ''
            if ($p.Log -ne '' -and (Test-Path $p.Log)) {
                try { $tail = (Get-Content $p.Log -Tail 8 -Encoding UTF8) -join "`r`n" } catch { }
            }
            $txtReporte.AppendText("`r`n" + 'scrcpy se cerro con error (codigo ' + $code + ') en ' + $p.Name + '.' + "`r`n" + $tail + "`r`n")
            if ($p.Log -ne '') { $txtReporte.AppendText('Log completo: ' + $p.Log + "`r`n") }
            else { $txtReporte.AppendText('Activa el log para ver el detalle.' + "`r`n") }
            if ($pend -ne '') { $txtReporte.AppendText($pend + "`r`n") }
            Set-Estado ('scrcpy termino con error en ' + $p.Name + ' (ver reporte y logs)') 'err'
        } else {
            $txtReporte.AppendText("`r`n" + 'scrcpy cerrado: ' + $p.Name + "`r`n")
        }
    }
    $script:Procs = $quedan
}
