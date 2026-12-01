# ============================================================
# Modulo 65 - Orquestacion: lanzar y vigilar sesiones scrcpy
# Funciones: Start-ScrcpySel (lanza scrcpy por cada dispositivo, con log
# por lanzamiento), Check-Procs (vigila cierres cada 2 s via timer).
# ============================================================
function Start-ScrcpySel($sel) {
    Save-Ajustes
    $argsStr = Get-ScrcpyArgs
    foreach ($d in $sel) {
        $titulo = (($d.Modelo + ' - ' + $d.Id) -replace '[^A-Za-z0-9 ._:-]', '')
        $cmdBase = 'scrcpy -s ' + $d.Id + $argsStr + ' --window-title "' + $titulo + '"'
        $logFile = ''
        try {
            if ($chkLog.Checked) {
                $idSafe = ($d.Id -replace '[^A-Za-z0-9._-]', '_')
                $logFile = Join-Path $LogDir ('scrcpy_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '_' + $idSafe + '.log')
                $hdr = '=== scrcpy ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ===' + "`r`n" + `
                       'Celular: ' + $d.Modelo + ' | ID: ' + $d.Id + ' | Serie: ' + $d.Serie + "`r`n" + `
                       'Comando: ' + $cmdBase + "`r`n" + `
                       '--- salida de scrcpy ---' + "`r`n"
                [System.IO.File]::WriteAllText($logFile, $hdr, (New-Object System.Text.UTF8Encoding($false)))
                $cmdline = '/c ' + $cmdBase + ' >> "' + $logFile + '" 2>&1'
                $pr = Start-Process -FilePath 'cmd.exe' -ArgumentList $cmdline -WorkingDirectory $ScriptDir -PassThru -WindowStyle Hidden
            } else {
                $cmdline = '/c ' + $cmdBase + ' || pause'
                $pr = Start-Process -FilePath 'cmd.exe' -ArgumentList $cmdline -WorkingDirectory $ScriptDir -PassThru
            }
            Write-Log ('Lanzado: ' + $cmdline)
            $script:Procs += @{ Proc = $pr; Log = $logFile; Name = ($d.Modelo + ' ' + $d.Id) }
        } catch {
            Write-Log ('Error al lanzar scrcpy en ' + $d.Id + ': ' + $_.Exception.Message)
            Set-Estado ('No pude lanzar scrcpy: ' + $_.Exception.Message) 'err'
        }
        Wait-Ms 800
    }
    Set-Estado ('scrcpy lanzado en ' + @($sel).Count + ' celular(es)') 'ok'
}

function Check-Procs {
    if ($script:Procs.Count -eq 0) { return }
    $quedan = @()
    foreach ($p in $script:Procs) {
        $ended = $false
        try { $ended = $p.Proc.HasExited } catch { $ended = $true }
        if (-not $ended) { $quedan += $p; continue }
        $code = 0
        try { $code = $p.Proc.ExitCode } catch { }
        Write-Log ('scrcpy cerrado: ' + $p.Name + ' codigo=' + $code + ' log=' + $p.Log)
        if ($code -ne 0) {
            $tail = ''
            if ($p.Log -ne '' -and (Test-Path $p.Log)) {
                try { $tail = (Get-Content $p.Log -Tail 8 -Encoding UTF8) -join "`r`n" } catch { }
            }
            $txtReporte.AppendText("`r`n" + 'scrcpy se cerro con error (codigo ' + $code + ') en ' + $p.Name + '.' + "`r`n" + $tail + "`r`n")
            if ($p.Log -ne '') { $txtReporte.AppendText('Log completo: ' + $p.Log + "`r`n") }
            Set-Estado ('scrcpy termino con error en ' + $p.Name + ' (ver reporte y logs)') 'err'
        } else {
            $txtReporte.AppendText("`r`n" + 'scrcpy cerrado: ' + $p.Name + "`r`n")
        }
    }
    $script:Procs = $quedan
}
