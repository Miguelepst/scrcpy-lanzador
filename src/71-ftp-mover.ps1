# ============================================================
# Modulo 71 - Orquestacion: mover y copiar DENTRO de un mismo panel de la pestana FTP
# Funciones: Get-FtpResumenMover (pura), Start-FtpMoverCopiar, Set-FtpCortar, Invoke-FtpPegarMismo,
# Receive-FtpDropMismo, Invoke-FtpMoverPendiente.
# Usa 34 (Move-EntradaPc/Celular), 68 (portapapeles, ejecutor async, items), 69 (carpeta bajo el cursor),
# 49 (rutas, seleccion, refresco) y 35 (Set-Estado). Entre PC y celular solo se copia (68).
# ============================================================
$script:FtpMoverPend = $null   # @{Lado; Items; Dir; Modo}: lo soltado, se ejecuta fuera del drag

# Texto y tipo para Set-Estado (puro). $modo: 'Move' | 'Copy'.
function Get-FtpResumenMover([string]$modo, [int]$hechos, [int]$omitidos, [string[]]$errores) {
    $errores = @($errores | Where-Object { $_ })
    if ($modo -eq 'Move') { $t = 'Movidos ' + $hechos } else { $t = 'Copiados ' + $hechos }
    $tipo = 'ok'
    if ($omitidos -gt 0) { $t += ', sin cambio ' + $omitidos }
    if ($errores.Count -gt 0) { $t += ', con error ' + $errores.Count + ': ' + $errores[0]; $tipo = 'err' }
    elseif ($hechos -eq 0) { $tipo = 'warn' }
    return [pscustomobject]@{ Texto = $t; Tipo = $tipo }
}

# Mueve ($modo 'Move') o copia ('Copy') $items (de New-FtpItemsCopia) del panel $lado a $dirDestino del MISMO panel.
function Start-FtpMoverCopiar([string]$lado, [object[]]$items, [string]$dirDestino, [string]$modo) {
    $items = @($items)
    if ($items.Count -eq 0) { return }
    if ($script:FtpCopiando -or $script:Ocupado) { Set-Estado 'Hay otra operacion en curso.' 'warn'; return }
    $id = ''
    if ($lado -eq 'cel') {
        $d = Get-FtpDispositivo
        if ($null -eq $d) { Set-Estado 'Selecciona un celular listo en la primera pestana.' 'warn'; return }
        $id = [string]$d.Id
    }
    $copiar = ($modo -ne 'Move')
    $hechos = 0
    $omit = 0
    $err = @()
    $script:Ocupado = $true
    $script:FtpCopiando = $true
    $tp5.Enabled = $false
    try {
        foreach ($i in $items) {
            Set-Estado ('Procesando ' + $i.Nombre + '...') 'info'
            try {
                if ($lado -eq 'pc') { $nuevo = Move-EntradaPc $i.Origen $dirDestino -Copiar:$copiar }
                else { $nuevo = Move-EntradaCelular $id $i.Origen $dirDestino ($i.Tipo -eq 'dir') -Copiar:$copiar -Ejecutar { param($a) Invoke-AdbAsync $a } }
                if ($null -eq $nuevo) { $omit++ } else { $hechos++ }
            }
            catch {
                Write-Log ('Mover/copiar fallo: ' + $_.Exception.Message)
                $err += ($i.Nombre + ': ' + $_.Exception.Message)
            }
        }
    }
    finally {
        $script:Ocupado = $false
        $script:FtpCopiando = $false
        $tp5.Enabled = $true
    }
    if ($lado -eq 'pc') { [void](Update-FtpPc) } else { [void](Update-FtpCel) }
    $s = Get-FtpResumenMover $modo $hechos $omit $err
    Set-Estado $s.Texto $s.Tipo
}

# Ctrl+X: como Ctrl+C (68) pero marcado para mover.
function Set-FtpCortar([string]$lado) {
    if (@(Get-FtpSeleccionados $lado).Count -eq 0) { return }
    $antes = $script:FtpPortapapeles
    Set-FtpPortapapeles $lado
    $c = $script:FtpPortapapeles
    if ($null -eq $c -or [object]::ReferenceEquals($c, $antes)) { return }
    $c.Modo = 'Move'
    Set-Estado ('Cortado: ' + @($c.Items).Count + ' elemento(s). Pega con Ctrl+V en este panel para moverlos.') 'info'
}

# Ctrl+V en el mismo panel que el portapapeles: Move mueve, Copy duplica con nombre alterno.
function Invoke-FtpPegarMismo([string]$lado) {
    $c = $script:FtpPortapapeles
    if ($null -eq $c -or $c.Lado -ne $lado) { return }
    if ($lado -eq 'cel') {
        $d = Get-FtpDispositivo
        if ($null -eq $d -or [string]$d.Id -ne $c.DevId) { Set-Estado 'El celular cambio: vuelve a copiar.' 'warn'; return }
    }
    $modo = [string]$c.Modo
    Start-FtpMoverCopiar $lado $c.Items (Get-FtpRutaPanel $lado) $modo
    if ($modo -eq 'Move') { $script:FtpPortapapeles = $null }
}

# Soltar dentro del mismo panel ($e = DragEventArgs, $bajo = entrada bajo el cursor): solo sobre una carpeta.
# Sin Ctrl mueve; con Ctrl copia. Se ejecuta fuera del drag (BeginInvoke), como la copia entre paneles.
function Receive-FtpDropMismo([string]$lado, $e, $bajo) {
    if ($null -eq $bajo -or $bajo.Tipo -ne 'dir') { Set-Estado 'Suelta sobre una carpeta del mismo panel.' 'warn'; return }
    $ent = @(Get-FtpSeleccionados $lado)
    if ($ent.Count -eq 0) { return }
    if ((([int]$e.KeyState) -band 8) -ne 0) { $modo = 'Copy' } else { $modo = 'Move' }
    $abierta = Get-FtpRutaPanel $lado
    $script:FtpMoverPend = @{
        Lado = $lado
        Items = @(New-FtpItemsCopia $lado $abierta $ent)
        Dir = (Get-FtpDirDrop $lado $abierta $bajo)
        Modo = $modo
    }
    [void]$form.BeginInvoke([System.Windows.Forms.MethodInvoker]{ Invoke-FtpMoverPendiente })
}

function Invoke-FtpMoverPendiente {
    $p = $script:FtpMoverPend
    $script:FtpMoverPend = $null
    if ($null -eq $p) { return }
    Start-FtpMoverCopiar $p.Lado $p.Items $p.Dir $p.Modo
}
