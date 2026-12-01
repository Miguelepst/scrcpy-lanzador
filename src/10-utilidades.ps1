# ============================================================
# Modulo 10 - Utilidades: log, adb, regex, espera (ESTABLE)
# Funciones: Write-Log, Run-Adb, Get-Rx, Wait-Ms.
# Wait-Ms bombea mensajes de la GUI (DoEvents) mientras espera.
# ============================================================
function Write-Log([string]$msg) {
    try {
        [System.IO.File]::AppendAllText($ToolLog, ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  ' + $msg + "`r`n"))
    } catch { }
}

function Run-Adb([string[]]$a) {
    $txt = (& $Adb $a 2>&1 | Out-String)
    try {
        $s = ($txt.Trim() -replace '\r?\n', ' | ')
        if ($s.Length -gt 300) { $s = $s.Substring(0, 300) + '...' }
        Write-Log ('adb ' + ($a -join ' ') + ' => ' + $s)
    } catch { }
    return $txt
}

function Get-Rx([string]$text, [string]$pat) {
    $m = [regex]::Match($text, $pat)
    if ($m.Success) { return $m.Groups[1].Value } else { return '' }
}

function Wait-Ms([int]$ms) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $ms) {
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 50
    }
}
