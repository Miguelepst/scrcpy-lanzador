# ============================================================
# Modulo 90 - Punto de entrada (unico que ejecuta el arranque)
# Carga ajustes, muestra la ventana (ShowDialog) y registra el cierre.
# ============================================================
# ---------------- Arranque ----------------

try {
    $ver = ''
    try { $ver = [string](& $ScrcpyExe --version 2>&1 | Select-Object -First 1) } catch { $ver = 'no se pudo ejecutar scrcpy' }
    Write-Log ('=== Inicio === scrcpy: ' + $ver + ' | adb: ' + $Adb)

    Clear-TempAbrir $script:AbrirTempBase
    Initialize-PerfilesUI
    Load-Ajustes
    Apply-Tema ([string]$cbTema.SelectedItem)
    Update-Cmd
    Set-Estado 'Buscando dispositivos...' 'warn'
    # Invisible hasta que Shown la pinte entera (evita el destello claro al abrir); Shown la hace visible.
    $form.Opacity = 0
    # Con splash, la principal se abre con el dueno oculto de 38: cerrar la splash no la destruye (ADR 0006).
    $dueno = Get-SplashDueno
    if ($null -ne $dueno) { [void]$form.ShowDialog($dueno) } else { [void]$form.ShowDialog() }
    Remove-SplashDueno
    $timer.Stop()
    Clear-TempAbrir $script:AbrirTempBase
    Write-Log '=== Cierre ==='
}
catch {
    Close-Splash
    Remove-SplashDueno
    Write-Log ('ERROR FATAL: ' + $_.Exception.ToString())
    [System.Windows.Forms.MessageBox]::Show(('Error: ' + $_.Exception.Message + "`r`nVer carpeta logs."), 'Scrcpy WiFi') | Out-Null
}
