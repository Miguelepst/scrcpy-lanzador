# ============================================================
# Modulo 38 - GUI: splash de arranque (aviso de actividad, ADR 0005 pilar B)
# Get-SplashTexto y Get-SplashTema (puras), Show-Splash, Close-Splash, Get-SplashDueno, Remove-SplashDueno.
# Estado: $script:Splash y $script:SplashDueno (solo los asigna este modulo).
# Excepcion a "solo funciones": la ultima linea muestra la splash al cargar el modulo, antes de que 40-47
# creen los controles (~560 ms). La cierra el handler Shown de 70 (o el catch de 90). No guarda datos ni lanza procesos.
# ShowDialog() sin dueno toma como dueno la ventana activa (la splash); al cerrarla Windows destruiria la principal.
# Por eso 90 abre la principal con el dueno oculto de Get-SplashDueno (ADR 0006).
# ============================================================
function Get-SplashTexto {
    return 'Abriendo Scrcpy WiFi...'
}

# Tema guardado en el INI (clave 'tema'); sin INI, sin clave o desconocido = Claro. Solo lee; 50 sigue siendo el dueno del INI.
function Get-SplashTema([string]$ini) {
    try {
        if ($ini -and (Test-Path -LiteralPath $ini)) {
            foreach ($l in (Get-Content -LiteralPath $ini)) {
                if ($l.StartsWith('tema=')) { return (Resolve-TemaNombre $l.Substring(5)) }
            }
        }
    } catch { }
    return 'Claro'
}

# Ventana sin bordes, invisible (Opacity 0) hasta pintarse: sin destello. Si algo falla, la app abre igual.
# Colores: paleta del tema guardado (Get-SplashTema). $script:SinSplash = $true la desactiva (pruebas).
function Show-Splash {
    if ($script:SinSplash -or $null -ne $script:Splash) { return }
    $f = $null
    $d = $null
    try {
        $tema = Get-SplashTema $IniFile
        $f = New-Object System.Windows.Forms.Form
        $f.FormBorderStyle = 'None'
        $f.StartPosition = 'CenterScreen'
        $f.Size = New-Object System.Drawing.Size(340, 90)
        $f.ShowInTaskbar = $false
        $f.TopMost = $true
        $f.BackColor = Get-ColorTema 'Fondo' $tema
        $f.Opacity = 0
        $l = New-Object System.Windows.Forms.Label
        $l.Text = Get-SplashTexto
        $l.Dock = 'Fill'
        $l.TextAlign = 'MiddleCenter'
        $l.BorderStyle = 'FixedSingle'
        $l.ForeColor = Get-ColorTema 'Texto' $tema
        $l.Font = New-Object System.Drawing.Font('Segoe UI', 12)
        $f.Controls.Add($l)
        $d = New-Object System.Windows.Forms.Form
        $null = $d.Handle
        $f.Show()
        $f.Refresh()
        $f.Opacity = 1
        [System.Windows.Forms.Application]::DoEvents()
        $script:SplashDueno = $d
        $script:Splash = $f
    } catch {
        try { if ($null -ne $f) { $f.Dispose() } } catch { }
        try { if ($null -ne $d) { $d.Dispose() } } catch { }
        $script:Splash = $null
        $script:SplashDueno = $null
        try { Write-Log ('Splash no disponible: ' + $_.Exception.Message) } catch { }
    }
}

function Close-Splash {
    if ($null -eq $script:Splash) { return }
    try { $script:Splash.Close(); $script:Splash.Dispose() } catch { }
    $script:Splash = $null
}

# Dueno oculto para ShowDialog de la ventana principal; $null si no hay splash (entonces ShowDialog() normal).
function Get-SplashDueno {
    return $script:SplashDueno
}

function Remove-SplashDueno {
    if ($null -eq $script:SplashDueno) { return }
    try { $script:SplashDueno.Dispose() } catch { }
    $script:SplashDueno = $null
}

Show-Splash
