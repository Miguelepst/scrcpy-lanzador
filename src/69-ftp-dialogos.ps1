# ============================================================
# Modulo 69 - Orquestacion: dialogos y avisos visuales de la copia FTP
# Funciones: Show-FtpConflicto, Get-FtpProgresoInfo, Format-Duracion, Show-FtpProgreso,
# Update-FtpProgreso, Close-FtpProgreso, Get-FtpDirDrop, Get-FtpItemBajo,
# Set-FtpDropHover, Clear-FtpDropHover.
# Usa 35 (New-Label, New-Button), 53 (Set-TemaControl: las ventanas toman el tema al crearse) y $form/$lvFtpPc/$lvFtpCel; los llaman 68 y 70.
# ============================================================
$script:FtpProgreso = $null   # ventana de progreso de la copia en curso (o $null)
$script:FtpHover = $null      # @{Item; Back; Fore}: fila resaltada durante el arrastre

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
    Set-TemaControl $f $script:TemaActual
    $f.AcceptButton = $botones['Omitir']
    $f.CancelButton = $botones['Cancelar']
    [void]$f.ShowDialog($form)
    $acc = [string]$f.Tag
    $todos = [bool]$chkT.Checked
    $f.Dispose()
    if ($acc -eq '') { $acc = 'Cancelar' }
    return [pscustomobject]@{ Accion = $acc; Todos = $todos }
}

# Texto de Invoke-Transfer -Progreso ('Transfiriendo n de total: nombre') -> {N,Total,Nombre}; otro texto = $null (puro).
function Get-FtpProgresoInfo([string]$t) {
    if ($t -match '^Transfiriendo (\d+) de (\d+): (.*)$') {
        return [pscustomobject]@{ N = [int]$Matches[1]; Total = [int]$Matches[2]; Nombre = $Matches[3] }
    }
    return $null
}

# Segundos -> 'm:ss' (puro; negativo = 0:00).
function Format-Duracion([double]$seg) {
    if ($seg -lt 0) { $seg = 0 }
    $s = [int][Math]::Floor($seg)
    return ('{0}:{1:00}' -f [Math]::Floor($s / 60), ($s % 60))
}

# Ventana de progreso no modal: barra n de total, nombre y tiempo. La ventana sigue viva porque
# Invoke-AdbAsync espera con Wait-Ms (DoEvents), que tambien dispara el Timer del tiempo.
function Show-FtpProgreso([int]$total) {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'Copiando'
    $f.FormBorderStyle = 'FixedDialog'
    $f.StartPosition = 'CenterParent'
    $f.ControlBox = $false
    $f.ShowInTaskbar = $false
    $f.ClientSize = New-Object System.Drawing.Size(420, 96)
    $lbl = New-Label 'Preparando...' 12 10 396 20
    $bar = New-Object System.Windows.Forms.ProgressBar
    $bar.Location = New-Object System.Drawing.Point(12, 34)
    $bar.Size = New-Object System.Drawing.Size(396, 22)
    $bar.Minimum = 0
    $bar.Maximum = [Math]::Max(1, $total)
    $bar.Value = 0
    $lt = New-Label 'Tiempo: 0:00' 12 66 396 20
    foreach ($c in @($lbl, $bar, $lt)) { $f.Controls.Add($c) }
    Set-TemaControl $f $script:TemaActual
    $tm = New-Object System.Windows.Forms.Timer
    $tm.Interval = 500
    $p = [pscustomobject]@{ Form = $f; Bar = $bar; Lbl = $lbl; Tm = $tm; Inicio = [datetime]::Now }
    $tm.Add_Tick({ $lt.Text = 'Tiempo: ' + (Format-Duracion (([datetime]::Now - $p.Inicio).TotalSeconds)) }.GetNewClosure())
    $tm.Start()
    $f.Show($form)
    $f.Refresh()
    return $p
}

function Update-FtpProgreso($p, [string]$t) {
    if ($null -eq $p) { return }
    $i = Get-FtpProgresoInfo $t
    if ($null -ne $i) { $p.Bar.Value = [Math]::Min([Math]::Max($i.N - 1, 0), $p.Bar.Maximum) }
    if ($t.Length -gt 62) { $t = $t.Substring(0, 59) + '...' }
    $p.Lbl.Text = $t
    $p.Form.Refresh()
}

function Close-FtpProgreso($p) {
    if ($null -eq $p) { return }
    try { $p.Tm.Stop(); $p.Tm.Dispose() } catch { }
    try { $p.Form.Close(); $p.Form.Dispose() } catch { }
}

# Carpeta destino del soltar (puro): si cae sobre una entrada 'dir', DENTRO de ella; si no, la carpeta abierta.
function Get-FtpDirDrop([string]$lado, [string]$abierta, $entrada) {
    if ($null -eq $entrada -or $entrada.Tipo -ne 'dir') { return $abierta }
    if ($lado -eq 'pc') { return (Join-Path $abierta $entrada.Nombre) }
    return (Join-RutaCelular $abierta $entrada.Nombre)
}

# Fila del panel $lado bajo el cursor del arrastre ($e trae X/Y en pantalla); $null si no hay.
function Get-FtpItemBajo([string]$lado, $e) {
    if ($lado -eq 'pc') { $lvx = $lvFtpPc } else { $lvx = $lvFtpCel }
    $pt = $lvx.PointToClient((New-Object System.Drawing.Point($e.X, $e.Y)))
    return $lvx.GetItemAt($pt.X, $pt.Y)
}

function Clear-FtpDropHover {
    $h = $script:FtpHover
    $script:FtpHover = $null
    if ($null -eq $h) { return }
    try { $h.Item.BackColor = $h.Back; $h.Item.ForeColor = $h.Fore } catch { }
}

# Resalta la carpeta bajo el cursor mientras se arrastra (solo si el soltar es valido y la fila es 'dir').
function Set-FtpDropHover([string]$lado, $e) {
    $it = $null
    if ($e.Effect -ne [System.Windows.Forms.DragDropEffects]::None) { $it = Get-FtpItemBajo $lado $e }
    if ($null -ne $it -and $it.Tag.Tipo -ne 'dir') { $it = $null }
    $h = $script:FtpHover
    if ($null -ne $h -and $null -ne $it -and [object]::ReferenceEquals($h.Item, $it)) { return }
    Clear-FtpDropHover
    if ($null -eq $it) { return }
    $script:FtpHover = @{ Item = $it; Back = $it.BackColor; Fore = $it.ForeColor }
    $it.BackColor = [System.Drawing.SystemColors]::Highlight
    $it.ForeColor = [System.Drawing.SystemColors]::HighlightText
}
