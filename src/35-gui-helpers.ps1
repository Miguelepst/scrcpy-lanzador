# ============================================================
# Modulo 35 - GUI: helpers de controles y estado visual
# Funciones: Set-Estado, Set-EstadoColor, Set-Reporte, Set-DoubleBuffer, New-Label,
# New-Button, New-Combo, Add-Ayuda. Usan $lblEstado, $txtReporte, $tt,
# $lblAyuda (creados en 40). Sin logica de negocio.
# ============================================================
function Set-Estado([string]$txt, [string]$tipo) {
    $key = $tipo + '|' + $txt
    if ($script:UltEstado -eq $key) { return }
    $script:UltEstado = $key
    $lblEstado.Text = '  ' + $txt
    Set-EstadoColor $tipo
    [System.Windows.Forms.Application]::DoEvents()
}

# Colores de la barra de estado segun el tema actual (36); 53 la repinta al cambiar de tema.
function Set-EstadoColor([string]$tipo) {
    $script:EstadoTipo = $tipo
    switch ($tipo) {
        'ok'   { $k = 'Ok' }
        'err'  { $k = 'Err' }
        default { $k = 'Warn' }
    }
    $lblEstado.BackColor = Get-ColorTema ($k + 'Bg')
    $lblEstado.ForeColor = Get-ColorTema ($k + 'Fg')
}

function Set-Reporte([string]$t) {
    if ($txtReporte.Text -ne $t) { $txtReporte.Text = $t }
}

function Set-DoubleBuffer($ctl) {
    try {
        $p = $ctl.GetType().GetProperty('DoubleBuffered', [System.Reflection.BindingFlags]'Instance,NonPublic')
        $p.SetValue($ctl, $true, $null)
    } catch { }
}

function New-Label([string]$text, [int]$x, [int]$y, [int]$w, [int]$h) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $text
    $l.Location = New-Object System.Drawing.Point($x, $y)
    $l.Size = New-Object System.Drawing.Size($w, $h)
    return $l
}

function New-Button([string]$text, [int]$x, [int]$y, [int]$w, [int]$h) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.Location = New-Object System.Drawing.Point($x, $y)
    $b.Size = New-Object System.Drawing.Size($w, $h)
    return $b
}

function New-Combo([string[]]$items, [int]$idx, [int]$x, [int]$y, [int]$w) {
    $c = New-Object System.Windows.Forms.ComboBox
    $c.DropDownStyle = 'DropDownList'
    $c.Location = New-Object System.Drawing.Point($x, $y)
    $c.Size = New-Object System.Drawing.Size($w, 24)
    [void]$c.Items.AddRange($items)
    $c.SelectedIndex = $idx
    return $c
}

function Add-Ayuda($ctl, [string]$txt) {
    $tt.SetToolTip($ctl, $txt)
    $lbl = $lblAyuda
    $h = { $lbl.Text = $txt }.GetNewClosure()
    $ctl.Add_MouseEnter($h)
    $ctl.Add_Enter($h)
}
