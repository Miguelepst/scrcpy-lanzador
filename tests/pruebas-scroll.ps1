# pruebas-scroll.ps1 - Scroll horizontal con Shift (modulo 37): parte pura y no-op seguro.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.
# Necesita Windows (carga System.Windows.Forms para los tipos de 37); no abre ventanas.
Add-Type -AssemblyName System.Windows.Forms
. (Join-Path $Root 'src/37-gui-scroll.ps1')

Check 'Get-PasosHorizontal: delta 0 no mueve' {
    (Get-PasosHorizontal 0) -eq 0
}
Check 'Get-PasosHorizontal: una muesca hacia arriba = 3 pasos a la izquierda (negativo)' {
    (Get-PasosHorizontal 120) -eq -3
}
Check 'Get-PasosHorizontal: una muesca hacia abajo = 3 pasos a la derecha (positivo)' {
    (Get-PasosHorizontal -120) -eq 3
}
Check 'Get-PasosHorizontal: tres muescas = 9 pasos, con el signo conservado' {
    ((Get-PasosHorizontal 360) -eq -9) -and ((Get-PasosHorizontal -360) -eq 9)
}
Check 'Get-PasosHorizontal: menos de una muesca mueve al menos 3 pasos' {
    (Get-PasosHorizontal 40) -eq -3
}
Check 'Invoke-ScrollHorizontal: sin lista o sin pasos no falla (no-op)' {
    $ok = $true
    try {
        Invoke-ScrollHorizontal $null 5
        Invoke-ScrollHorizontal (New-Object System.Windows.Forms.ListView) 0
    } catch { $ok = $false }
    $ok
}
