# ============================================================
# Modulo 68 - Orquestacion: copia entre paneles de la pestana FTP (solo copiar, no mover)
# Funciones: ConvertTo-ArgWin, Invoke-AdbAsync (ejecutor async que se inyecta a 33),
# Get-FtpSentido, Get-FtpEfectoDrop, Get-FtpOrigenDrop, Get-FtpRutaPanel,
# New-FtpItemsCopia, ConvertTo-FtpItemsPc, Get-FtpResumenCopia, Show-FtpConflicto,
# Start-FtpCopia, Copy-FtpSeleccion, Set-FtpPortapapeles, Invoke-FtpPegar,
# Start-FtpArrastre, Receive-FtpDrop, Invoke-FtpDropPendiente.
# Usa 33 (Invoke-Transfer, intacto), 49 (rutas, seleccion), 10 (Wait-Ms), 35 (Set-Estado).
# ============================================================
$script:FtpPortapapeles = $null   # @{Lado; Items; DevId}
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
# El Explorador solo puede soltar en el panel Celular.
function Get-FtpEfectoDrop([string]$destino, [string]$origen) {
    if ($origen -eq 'explorador') {
        if ($destino -eq 'cel') { return 'Copy' } else { return 'None' }
    }
    if ($null -ne (Get-FtpSentido $origen $destino)) { return 'Copy' }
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

# Ventana de conflicto. Devuelve {Accion,Todos}; cerrar con X o Esc = Cancelar. Enter = Omitir (nunca pisa).
function Show-FtpConflicto($info) {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'Ya existe'
    $f.FormBorderStyle = 'FixedDialog'
    $f.StartPosition = 'CenterParent'
    $f.MaximizeBox = $false
    $f.MinimizeBox = $false
    $f.ShowInTaskbar = $false
    $f.ClientSize = New-Object System.Drawing.Size(448, 150)
    $f.Tag = ''
    $f.Controls.Add((New-Label ('En el destino ya existe: ' + $info.Nombre) 12 10 424 20))
    $f.Controls.Add((New-Label ('Destino: ' + $info.Destino) 12 30 424 20))
    if ($info.Tipo -eq 'dir') { $f.Controls.Add((New-Label 'Sobrescribir fusiona el contenido con la carpeta existente.' 12 52 424 20)) }
    $chkT = New-Object System.Windows.Forms.CheckBox
    $chkT.Text = 'Aplicar a todos'
    $chkT.Location = New-Object System.Drawing.Point(12, 78)
    $chkT.Size = New-Object System.Drawing.Size(200, 22)
    $f.Controls.Add($chkT)
    $botones = @{}
    $x = 12
    foreach ($acc in 'Sobrescribir', 'Omitir', 'Ambos', 'Cancelar') {
        $b = New-Button $acc $x 108 100 28
        $b.Add_Click({ $f.Tag = $acc; $f.Close() }.GetNewClosure())
        $f.Controls.Add($b)
        $botones[$acc] = $b
        $x += 108
    }
    $f.AcceptButton = $botones['Omitir']
    $f.CancelButton = $botones['Cancelar']
    [void]$f.ShowDialog($form)
    $acc = [string]$f.Tag
    $todos = [bool]$chkT.Checked
    $f.Dispose()
    if ($acc -eq '') { $acc = 'Cancelar' }
    return [pscustomobject]@{ Accion = $acc; Todos = $todos }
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
    $r = $null
    try {
        $r = Invoke-Transfer -Id $d.Id -Sentido $sentido -Items $items -DirDestino $dirDestino `
            -Conflicto { param($i) Show-FtpConflicto $i } `
            -Progreso { param($t) Set-Estado $t 'info' } `
            -Ejecutar { param($a) Invoke-AdbAsync $a }
    }
    catch {
        Write-Log ('Copia fallo: ' + $_.Exception.Message)
        Set-Estado ('No pude copiar: ' + $_.Exception.Message) 'err'
    }
    finally {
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
    $script:FtpPortapapeles = @{ Lado = $lado; Items = $items; DevId = $devId }
    Set-Estado ('Copiado: ' + $items.Count + ' elemento(s). Pega con Ctrl+V en el otro panel.') 'info'
}

# Ctrl+V: pega en la carpeta abierta del panel $destino (debe ser el otro panel).
function Invoke-FtpPegar([string]$destino) {
    $c = $script:FtpPortapapeles
    if ($null -eq $c) { Set-Estado 'Nada que pegar: copia primero con Ctrl+C.' 'warn'; return }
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
    [void]$lvx.DoDragDrop($do, [System.Windows.Forms.DragDropEffects]::Copy)
}

# Soltar sobre $destino: arma lo pendiente ahora y lo ejecuta fuera del drag (si no, el
# Explorador queda congelado esperando que termine la copia).
function Receive-FtpDrop([string]$destino, $data) {
    if ($script:FtpCopiando) { return }
    $origen = Get-FtpOrigenDrop $data
    if ((Get-FtpEfectoDrop $destino $origen) -ne 'Copy') { return }
    if ($origen -eq 'explorador') {
        $rutas = @($data.GetData([System.Windows.Forms.DataFormats]::FileDrop))
        $script:FtpDropPend = @{ Sentido = 'Enviar'; Items = @(ConvertTo-FtpItemsPc $rutas); Dir = $script:FtpRutaCel }
    }
    else {
        $ent = @(Get-FtpSeleccionados $origen)
        $script:FtpDropPend = @{
            Sentido = (Get-FtpSentido $origen $destino)
            Items = @(New-FtpItemsCopia $origen (Get-FtpRutaPanel $origen) $ent)
            Dir = (Get-FtpRutaPanel $destino)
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
