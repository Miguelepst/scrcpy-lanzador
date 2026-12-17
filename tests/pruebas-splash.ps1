# pruebas-splash.ps1 - Splash de arranque (modulo 38): texto, no-ops seguros y cableado de cierre.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.
# Necesita Windows (carga System.Windows.Forms); no abre ventanas: SinSplash evita la del arranque.
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$script:SinSplash = $true
. (Join-Path $Root 'src/38-gui-splash.ps1')

Check 'Get-SplashTexto: no vacio y solo ASCII' {
    $t = Get-SplashTexto
    ($t.Length -gt 0) -and ($t -notmatch '[^\x20-\x7E]')
}
Check 'Close-Splash: sin splash no falla (no-op)' {
    $script:Splash = $null
    $ok = $true
    try { Close-Splash } catch { $ok = $false }
    $ok -and ($null -eq $script:Splash)
}
Check 'Show-Splash: con SinSplash no crea ventana' {
    $script:Splash = $null
    $script:SinSplash = $true
    Show-Splash
    $null -eq $script:Splash
}
Check 'Show-Splash: si falla al crear, no lanza y no deja splash (la app abre igual)' {
    $script:Splash = $null
    $script:SinSplash = $false
    function Get-ColorTema { throw 'falla simulada' }
    $ok = $true
    try { Show-Splash } catch { $ok = $false }
    $script:SinSplash = $true
    $ok -and ($null -eq $script:Splash)
}
Check 'Cableado: 70 (Shown) y 90 (catch) cierran la splash' {
    ((Get-Content -Raw (Join-Path $Root 'src/70-eventos.ps1')) -match 'Close-Splash') -and
    ((Get-Content -Raw (Join-Path $Root 'src/90-main.ps1')) -match 'Close-Splash')
}
Check 'Cableado: 90 abre la principal con el dueno de la splash (sin el, cerrarla destruye la principal)' {
    (Get-Content -Raw (Join-Path $Root 'src/90-main.ps1')) -match 'ShowDialog\(\$dueno\)'
}
Check 'Get-SplashDueno: sin splash es null (ShowDialog normal) y Remove-SplashDueno es no-op' {
    $script:SplashDueno = $null
    $ok = $true
    try { Remove-SplashDueno } catch { $ok = $false }
    $ok -and ($null -eq (Get-SplashDueno))
}
function New-IniTema([string[]]$lineas) {
    $p = Join-Path ([System.IO.Path]::GetTempPath()) ('splash_test_' + [guid]::NewGuid().ToString('N') + '.ini')
    Set-Content -Path $p -Value $lineas -Encoding UTF8
    return $p
}
Check 'Get-SplashTema: INI con tema=Oscuro comodo devuelve ese tema' {
    $p = New-IniTema @('bitrate=8M', 'tema=Oscuro comodo', 'auto=1')
    $r = Get-SplashTema $p
    Remove-Item $p -ErrorAction SilentlyContinue
    $r -eq 'Oscuro comodo'
}
Check 'Get-SplashTema: INI sin clave tema, tema desconocido o INI ausente = Claro' {
    $p1 = New-IniTema @('bitrate=8M')
    $p2 = New-IniTema @('tema=Neon')
    $r = @((Get-SplashTema $p1), (Get-SplashTema $p2), (Get-SplashTema (Join-Path ([System.IO.Path]::GetTempPath()) 'no_existe_splash.ini')), (Get-SplashTema ''))
    Remove-Item $p1, $p2 -ErrorAction SilentlyContinue
    (@($r | Where-Object { $_ -eq 'Claro' })).Count -eq 4
}
