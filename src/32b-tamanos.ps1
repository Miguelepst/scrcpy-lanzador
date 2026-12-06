# ============================================================
# Modulo 32b - Motor: tamano de carpetas (PC y celular), sin GUI
# Funciones: Get-TamanoPc (suma con tope y tiempo), Start-TamanoPc/Read-TamanoPc (la suma en un runspace aparte),
# ConvertFrom-DuCelular (parser puro), Start-TamanoCelular (du en proceso aparte), Read-TamanoCelular (espera o corta a 20 s),
# Read-Tamano/Stop-Tamano (despachan al trabajo del PC o del celular).
# Resultado: @{Bytes; Estado} con Estado = ok | tope | tiempo | error. Usa Test-RutaCelular y ConvertTo-ShQuote (32).
# ============================================================
$script:TamTopeBytes = [int64]10GB
$script:TamLimiteMs = 8000
$script:TamLimiteCelMs = 20000
$script:TamGraciaMs = 1000

# Suma los archivos de una carpeta del PC; se detiene al pasar el tope o el tiempo.
function Get-TamanoPc([string]$ruta, [int64]$tope = $script:TamTopeBytes, [int]$limiteMs = $script:TamLimiteMs) {
    try {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        [int64]$suma = 0
        $opt = New-Object System.IO.EnumerationOptions
        $opt.RecurseSubdirectories = $true
        $opt.IgnoreInaccessible = $true
        foreach ($f in [System.IO.DirectoryInfo]::new($ruta).EnumerateFiles('*', $opt)) {
            $suma += $f.Length
            if ($suma -gt $tope) { return @{ Bytes = $tope; Estado = 'tope' } }
            if ($sw.ElapsedMilliseconds -gt $limiteMs) { return @{ Bytes = $suma; Estado = 'tiempo' } }
        }
        return @{ Bytes = $suma; Estado = 'ok' }
    }
    catch { return @{ Bytes = 0; Estado = 'error' } }
}

# Lanza Get-TamanoPc en un runspace aparte (no bloquea la GUI). Devuelve el trabajo para Read-TamanoPc.
# El runspace recibe el texto de Get-TamanoPc, asi la logica vive en un solo lugar.
function Start-TamanoPc([string]$ruta, [int64]$tope = $script:TamTopeBytes, [int]$limiteMs = $script:TamLimiteMs) {
    $def = 'function Get-TamanoPc {' + ${function:Get-TamanoPc}.ToString() + '}'
    $ps = [powershell]::Create()
    [void]$ps.AddScript('param($d, $r, $t, $l) Invoke-Expression $d; Get-TamanoPc $r $t $l').AddArgument($def).AddArgument($ruta).AddArgument($tope).AddArgument($limiteMs)
    return @{ Tipo = 'pc'; Ps = $ps; Asinc = $ps.BeginInvoke(); Inicio = [DateTime]::UtcNow; Limite = $limiteMs }
}

# Devuelve el resultado al terminar; $null mientras corre; 'tiempo' si pasa el limite + gracia (1 s) sin terminar.
function Read-TamanoPc($job) {
    $ms = ([DateTime]::UtcNow - $job.Inicio).TotalMilliseconds
    if (-not $job.Asinc.IsCompleted) {
        if ($ms -lt ($job.Limite + $script:TamGraciaMs)) { return $null }
        Stop-TamanoPc $job
        return @{ Bytes = 0; Estado = 'tiempo' }
    }
    try {
        $out = @($job.Ps.EndInvoke($job.Asinc))
        if ($job.Ps.HadErrors -or $out.Count -ne 1) { return @{ Bytes = 0; Estado = 'error' } }
        $h = $out[0]
        return @{ Bytes = [int64]$h['Bytes']; Estado = [string]$h['Estado'] }
    }
    catch { return @{ Bytes = 0; Estado = 'error' } }
    finally { $job.Ps.Dispose() }
}

# Corta el runspace sin esperar (un EnumerateFiles colgado no debe bloquear la GUI).
function Stop-TamanoPc($job) {
    try { [void]$job.Ps.BeginStop($null, $null) } catch { }
}

# Lee un trabajo de tamano, sea del PC o del celular.
function Read-Tamano($job) {
    if ($job.Tipo -eq 'pc') { return (Read-TamanoPc $job) }
    return (Read-TamanoCelular $job)
}

# Corta un trabajo en curso (cambio de carpeta o dispositivo).
function Stop-Tamano($job) {
    if ($job.Tipo -eq 'pc') { Stop-TamanoPc $job; return }
    try { $job.Proc.Kill() } catch { }
    Remove-Item -LiteralPath $job.Salida -Force -ErrorAction SilentlyContinue
}

# Parser puro de `du -s -k` (toybox): "<KB><tab><ruta>". Devuelve bytes o error.
function ConvertFrom-DuCelular([string]$txt, [int]$codigo) {
    if ($codigo -eq 0 -and $txt -match '^\s*(\d+)\s') { return @{ Bytes = ([int64]$Matches[1] * 1024); Estado = 'ok' } }
    return @{ Bytes = 0; Estado = 'error' }
}

# Lanza `adb shell du -s -k` en un proceso aparte (no bloquea la GUI). Devuelve el trabajo para Read-TamanoCelular.
function Start-TamanoCelular([string]$id, [string]$ruta) {
    if (-not (Test-RutaCelular $ruta)) { throw ('Ruta del celular no valida: ' + $ruta) }
    $salida = [System.IO.Path]::GetTempFileName()
    $cmd = 'du -s -k ' + (ConvertTo-ShQuote ($ruta.TrimEnd('/') + '/'))
    $p = Start-Process -FilePath $Adb -ArgumentList @('-s', $id, 'shell', $cmd) -RedirectStandardOutput $salida -WindowStyle Hidden -PassThru
    return @{ Proc = $p; Salida = $salida; Inicio = [DateTime]::UtcNow }
}

# Devuelve el resultado al terminar, o lo corta a los 20 s (TamLimiteCelMs); $null mientras sigue corriendo.
function Read-TamanoCelular($job) {
    $ms = ([DateTime]::UtcNow - $job.Inicio).TotalMilliseconds
    if (-not $job.Proc.HasExited) {
        if ($ms -lt $script:TamLimiteCelMs) { return $null }
        try { $job.Proc.Kill() } catch { }
        Remove-Item -LiteralPath $job.Salida -Force -ErrorAction SilentlyContinue
        return @{ Bytes = 0; Estado = 'tiempo' }
    }
    $txt = Get-Content -LiteralPath $job.Salida -Raw -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $job.Salida -Force -ErrorAction SilentlyContinue
    return (ConvertFrom-DuCelular ([string]$txt) $job.Proc.ExitCode)
}
