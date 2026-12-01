# ============================================================
# Modulo 35 - GUI: helpers de controles y estado visual
# Funciones: Set-Estado, Set-Reporte, Set-DoubleBuffer, New-Label,
# New-Button, New-Combo, Add-Ayuda. Usan $lblEstado, $txtReporte, $tt,
# $lblAyuda (creados en 40). Sin logica de negocio.
# ============================================================
function Set-Estado([string]$txt, [string]$tipo) {
    $key = $tipo + '|' + $txt
    if ($script:UltEstado -eq $key) { return }
    $script:UltEstado = $key
    $lblEstado.Text = '  ' + $txt
    switch ($tipo) {
        'ok'   { $lblEstado.BackColor = [System.Drawing.Color]::FromArgb(212,237,218); $lblEstado.ForeColor = [System.Drawing.Color]::FromArgb(20,83,45) }
        'err'  { $lblEstado.BackColor = [System.Drawing.Color]::FromArgb(248,215,218); $lblEstado.ForeColor = [System.Drawing.Color]::FromArgb(127,29,29) }
        default { $lblEstado.BackColor = [System.Drawing.Color]::FromArgb(255,243,205); $lblEstado.ForeColor = [System.Drawing.Color]::FromArgb(122,91,0) }
    }
    [System.Windows.Forms.Application]::DoEvents()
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
