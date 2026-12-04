# ============================================================
# Modulo 68 - Orquestacion: copia entre paneles de la pestana FTP (solo copiar; mover/copiar en el mismo panel: 71)
# Funciones: ConvertTo-ArgWin, Invoke-AdbAsync (ejecutor async que se inyecta a 33),
# Get-FtpSentido, Get-FtpEfectoDrop, Get-FtpOrigenDrop, Get-FtpRutaPanel,
# New-FtpItemsCopia, ConvertTo-FtpItemsPc, Get-FtpResumenCopia,
# Start-FtpCopia, Copy-FtpSeleccion, Set-FtpPortapapeles, Invoke-FtpPegar,
# Start-FtpArrastre, Receive-FtpDrop, Invoke-FtpDropPendiente.
# Usa 33 (Invoke-Transfer, intacto), 49 (rutas, seleccion), 10 (Wait-Ms), 35 (Set-Estado)
# y 69 (conflicto, progreso, carpeta destino del soltar y resaltado).
# ============================================================
$script:FtpPortapapeles = $null   # @{Lado; Items; DevId; Modo Copy|Move}
$script:FtpCopiando = $false      # true durante la copia: bloquea cerrar la ventana (70)
$script:FtpDropPend = $null       # @{Sentido; Items; Dir}: lo soltado, se ejecuta fuera del drag

# Un argumento para la linea de comandos de Windows (Start-Process -ArgumentList es un string).
function ConvertTo-ArgWin([string]$s) {
    if ($s -ne '' -and $s -notmatch '[\s"]') { return $s }
    $r = $s -replace '(\\*)"', '$1$1\"'
    $r = $r -replace '(\\+)$', '$1$1'
    return '"' + $r + '"'
}

# Ejecutor async para Invoke-Transfer -Ejecutar: mismo contrato que Run-Adb (devuelve el texto),
# pero la ventana sigue viva mientras adb trabaja (Start-Process + Wait-Ms/DoEvents).
function Invoke-AdbAsync([string[]]$a) {
    $fo = [System.IO.Path]::GetTempFileName()
    $fe = [System.IO.Path]::GetTempFileName()
    try {
        $argStr = (@($a | ForEach-Object { ConvertTo-ArgWin $_ })) -join ' '
        $pr = Start-Process -FilePath $Adb -ArgumentList $argStr -WindowStyle Hidden -PassThru -RedirectStandardOutput $fo -RedirectStandardError $fe
        try { $null = $pr.Handle } catch { }
        while (-not $pr.HasExited) { Wait-Ms 50 }
        $pr.WaitForExit()
        $utf8 = New-Object System.Text.UTF8Encoding($false)
        $txt = [System.IO.File]::ReadAllText($fo, $utf8) + [System.IO.File]::ReadAllText($fe, $utf8)
    }
    finally { Remove-Item -LiteralPath $fo, $fe -ErrorAction SilentlyContinue }
    try {
        $s = ($txt.Trim() -replace '\r?\n', ' | ')
        if ($s.Length -gt 300) { $s = $s.Substring(0, 300) + '...' }
        Write-Log ('adb(async) ' + ($a -join ' ') + ' => ' + $s)
    } catch { }
    return $txt
}

# 'pc'->'cel' = Enviar; 'cel'->'pc' = Recibir; mismo panel u otra cosa = $null.
function Get-FtpSentido([string]$origen, [string]$destino) {
    if ($origen -eq 'pc' -and $destino -eq 'cel') { return 'Enviar' }
    if ($origen -eq 'cel' -and $destino -eq 'pc') { return 'Recibir' }
    return $null
}

# Efecto del soltar sobre el panel $destino. $origen: 'pc' | 'cel' | 'explorador' | ''.
# El Explorador solo puede soltar en el panel Celular. Mismo panel (71): Move, o Copy con $ctrl.
function Get-FtpEfectoDrop([string]$destino, [string]$origen, [bool]$ctrl = $false) {
    if ($origen -eq 'explorador') {
        if ($destino -eq 'cel') { return 'Copy' } else { return 'None' }
    }
    if ($null -ne (Get-FtpSentido $origen $destino)) { return 'Copy' }
    if ($origen -eq $destino -and ($destino -eq 'pc' -or $destino -eq 'cel')) { if ($ctrl) { return 'Copy' } else { return 'Move' } }
    return 'None'
}

function Get-FtpOrigenDrop($data) {
    if ($null -eq $data) { return '' }
    if ($data.GetDataPresent('FtpLado')) { return [string]$data.GetData('FtpLado') }
    if ($data.GetDataPresent([System.Windows.Forms.DataFormats]::FileDrop)) { return 'explorador' }
    return ''
}

function Get-FtpRutaPanel([string]$lado) {
    if ($lado -eq 'pc') { return $script:FtpRutaPc }
    return $script:FtpRutaCel
}

# Entradas {Nombre,Tipo,...} de un panel -> items de Invoke-Transfer {Origen,Nombre,Tipo}.
function New-FtpItemsCopia([string]$lado, [string]$dir, [object[]]$entradas) {
    $r = @()
    foreach ($e in @($entradas)) {
        if ($lado -eq 'pc') { $o = Join-Path $dir $e.Nombre } else { $o = Join-RutaCelular $dir $e.Nombre }
        $r += [pscustomobject]@{ Origen = $o; Nombre = [string]$e.Nombre; Tipo = [string]$e.Tipo }
    }
    return $r
}

# Rutas del Explorador (FileDrop) -> items. Lo que no existe o no tiene nombre se omite.
function ConvertTo-FtpItemsPc([string[]]$rutas) {
    $r = @()
    foreach ($p in @($rutas)) {
        $nombre = [System.IO.Path]::GetFileName($p.TrimEnd('\', '/'))
        if ($nombre -eq '') { continue }
        if (Test-Path -LiteralPath $p -PathType Container) { $tipo = 'dir' }
        elseif (Test-Path -LiteralPath $p -PathType Leaf) { $tipo = 'file' }
        else { continue }
        $r += [pscustomobject]@{ Origen = $p; Nombre = $nombre; Tipo = $tipo }
    }
    return $r
}

# Resultado de Invoke-Transfer -> texto y tipo para Set-Estado (puro).
function Get-FtpResumenCopia($r) {
    $t = 'Copiados ' + $r.Hechos + ', omitidos ' + $r.Omitidos
    $tipo = 'ok'
    if ($r.Cancelado) { $t += ', cancelado'; $tipo = 'warn' }
    $n = @($r.Errores).Count
    if ($n -gt 0) { $t += ', con error ' + $n + ': ' + @($r.Errores)[0]; $tipo = 'err' }
    return [pscustomobject]@{ Texto = $t; Tipo = $tipo }
}

# Copia $items al $dirDestino del panel destino. Ocupa $script:Ocupado y deshabilita la pestana.
function Start-FtpCopia([string]$sentido, [object[]]$items, [string]$dirDestino) {
    $items = @($items)
    if ($items.Count -eq 0) { return }
    if ($script:FtpCopiando -or $script:Ocupado) { Set-Estado 'Hay otra operacion en curso.' 'warn'; return }
    $d = Get-FtpDispositivo
    if ($null -eq $d) { Set-Estado 'Selecciona un celular listo en la primera pestana.' 'warn'; return }
    $script:Ocupado = $true
    $script:FtpCopiando = $true
    $tp5.Enabled = $false
    $script:FtpProgreso = Show-FtpProgreso $items.Count
    $r = $null
    try {
        $r = Invoke-Transfer -Id $d.Id -Sentido $sentido -Items $items -DirDestino $dirDestino `
            -Conflicto { param($i) Show-FtpConflicto $i } `
            -Progreso { param($t) Set-Estado $t 'info'; Update-FtpProgreso $script:FtpProgreso $t } `
            -Ejecutar { param($a) Invoke-AdbAsync $a }
    }
    catch {
        Write-Log ('Copia fallo: ' + $_.Exception.Message)
        Set-Estado ('No pude copiar: ' + $_.Exception.Message) 'err'
    }
    finally {
        Close-FtpProgreso $script:FtpProgreso
        $script:FtpProgreso = $null
        $script:Ocupado = $false
        $script:FtpCopiando = $false
        $tp5.Enabled = $true
    }
    if ($sentido -eq 'Enviar') { [void](Update-FtpCel) } else { [void](Update-FtpPc) }
    if ($null -eq $r) { return }
    foreach ($m in @($r.Errores)) { Write-Log ('Copia error: ' + $m) }
    $s = Get-FtpResumenCopia $r
    Set-Estado $s.Texto $s.Tipo
}

# Copia lo seleccionado en $origen a la carpeta abierta del otro panel.
function Copy-FtpSeleccion([string]$origen, [string]$destino) {
    $sentido = Get-FtpSentido $origen $destino
    if ($null -eq $sentido) { Set-Estado 'Copiar va de un panel al otro.' 'warn'; return }
    $ent = @(Get-FtpSeleccionados $origen)
    if ($ent.Count -eq 0) { Set-Estado 'Selecciona algo para copiar.' 'warn'; return }
    $items = @(New-FtpItemsCopia $origen (Get-FtpRutaPanel $origen) $ent)
    Start-FtpCopia $sentido $items (Get-FtpRutaPanel $destino)
}

# Ctrl+C: guarda la seleccion (con su carpeta de hoy) en el portapapeles interno.
function Set-FtpPortapapeles([string]$lado) {
    $ent = @(Get-FtpSeleccionados $lado)
    if ($ent.Count -eq 0) { return }
    $devId = ''
    if ($lado -eq 'cel') {
        $d = Get-FtpDispositivo
        if ($null -eq $d) { Set-Estado 'Selecciona un celular listo en la primera pestana.' 'warn'; return }
        $devId = [string]$d.Id
    }
    $items = @(New-FtpItemsCopia $lado (Get-FtpRutaPanel $lado) $ent)
    $script:FtpPortapapeles = @{ Lado = $lado; Items = $items; DevId = $devId; Modo = 'Copy' }
    Set-Estado ('Copiado: ' + $items.Count + ' elemento(s). Pega con Ctrl+V en el otro panel.') 'info'
}

# Ctrl+V: pega en la carpeta abierta del panel $destino (debe ser el otro panel).
function Invoke-FtpPegar([string]$destino) {
    $c = $script:FtpPortapapeles
    if ($null -eq $c) { Set-Estado 'Nada que pegar: copia primero con Ctrl+C.' 'warn'; return }
    if ($c.Lado -eq $destino) { Invoke-FtpPegarMismo $destino; return }
    if ($c.Modo -eq 'Move') { Set-Estado 'Mover entre PC y celular no esta disponible: usa Ctrl+C para copiar.' 'warn'; return }
    $sentido = Get-FtpSentido $c.Lado $destino
    if ($null -eq $sentido) { Set-Estado 'Pega en el otro panel.' 'warn'; return }
    if ($c.Lado -eq 'cel') {
        $d = Get-FtpDispositivo
        if ($null -eq $d -or [string]$d.Id -ne $c.DevId) { Set-Estado 'El celular cambio: vuelve a copiar.' 'warn'; return }
    }
    Start-FtpCopia $sentido $c.Items (Get-FtpRutaPanel $destino)
}

# Arrastre desde un panel: el dato lleva solo el lado (el Explorador no lo acepta).
function Start-FtpArrastre([string]$lado) {
    if ($script:FtpCopiando) { return }
    if (@(Get-FtpSeleccionados $lado).Count -eq 0) { return }
    if ($lado -eq 'pc') { $lvx = $lvFtpPc } else { $lvx = $lvFtpCel }
    $do = New-Object System.Windows.Forms.DataObject
    $do.SetData('FtpLado', $lado)
    [void]$lvx.DoDragDrop($do, ([System.Windows.Forms.DragDropEffects]::Copy -bor [System.Windows.Forms.DragDropEffects]::Move))
}

# Soltar sobre el panel $destino ($e = DragEventArgs): arma lo pendiente ahora y lo ejecuta fuera del
# drag (si no, el Explorador queda congelado). Sobre una carpeta copia DENTRO de ella; si no, a la abierta.
function Receive-FtpDrop([string]$destino, $e) {
    $data = $e.Data
    $it = Get-FtpItemBajo $destino $e
    $bajo = $null
    if ($null -ne $it) { $bajo = $it.Tag }
    Clear-FtpDropHover
    if ($script:FtpCopiando) { return }
    $origen = Get-FtpOrigenDrop $data
    if ($origen -eq $destino) { Receive-FtpDropMismo $destino $e $bajo; return }
    if ((Get-FtpEfectoDrop $destino $origen) -ne 'Copy') { return }
    $dir = Get-FtpDirDrop $destino (Get-FtpRutaPanel $destino) $bajo
    if ($origen -eq 'explorador') {
        $rutas = @($data.GetData([System.Windows.Forms.DataFormats]::FileDrop))
        $script:FtpDropPend = @{ Sentido = 'Enviar'; Items = @(ConvertTo-FtpItemsPc $rutas); Dir = $dir }
    }
    else {
        $ent = @(Get-FtpSeleccionados $origen)
        $script:FtpDropPend = @{
            Sentido = (Get-FtpSentido $origen $destino)
            Items = @(New-FtpItemsCopia $origen (Get-FtpRutaPanel $origen) $ent)
            Dir = $dir
        }
    }
    [void]$form.BeginInvoke([System.Windows.Forms.MethodInvoker]{ Invoke-FtpDropPendiente })
}

function Invoke-FtpDropPendiente {
    $p = $script:FtpDropPend
    $script:FtpDropPend = $null
    if ($null -eq $p) { return }
    Start-FtpCopia $p.Sentido $p.Items $p.Dir
}
