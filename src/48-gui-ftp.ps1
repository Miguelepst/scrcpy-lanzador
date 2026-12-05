# ============================================================
# Modulo 48 - GUI: pestana FTP de 2 paneles (solo layout)
# Crea $tp5 (la agrega a $tabs), $lblFtpPc/$txtFtpPc/$btnFtpPcUp/$lvFtpPc,
# $lblFtpCel/$txtFtpCel/$btnFtpCelUp/$lvFtpCel, $btnFtpPcNueva/$btnFtpCelNueva,
# $btnFtpPcHome/$btnFtpCelHome ('Home' junto a la ruta), $btnFtpRef, $lblFtpInfo.
# Las listas tienen LabelEdit (renombrar con F2).
# Sin logica: handlers en 70, comportamiento en 49. No toca 40.
# ============================================================
$tp5 = New-Object System.Windows.Forms.TabPage
$tp5.Text = 'Archivos (FTP)'
[void]$tabs.TabPages.Add($tp5)
Set-DoubleBuffer $tp5

function New-PanelFtp([string]$titulo, [int]$x) {
    $lbl = New-Label $titulo $x 8 190 18
    $lbl.Font = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
    $txt = New-Object System.Windows.Forms.TextBox
    $txt.Location = New-Object System.Drawing.Point($x, 30)
    $txt.Size = New-Object System.Drawing.Size(185, 24)
    $btnH = New-Button 'Home' ($x + 190) 28 60 26
    $btn = New-Button 'Subir' ($x + 255) 28 75 26
    $nueva = New-Button 'Nueva carpeta' ($x + 200) 3 130 24
    $lv2 = New-Object System.Windows.Forms.ListView
    $lv2.View = 'Details'
    $lv2.FullRowSelect = $true
    $lv2.MultiSelect = $true
    $lv2.HideSelection = $false
    $lv2.AllowDrop = $true
    $lv2.LabelEdit = $true
    $lv2.Location = New-Object System.Drawing.Point($x, 60)
    $lv2.Size = New-Object System.Drawing.Size(330, 330)
    [void]$lv2.Columns.Add('Nombre', 140)
    [void]$lv2.Columns.Add('Tamano', 75)
    [void]$lv2.Columns.Add('Fecha', 95)
    foreach ($c in @($lbl, $txt, $btnH, $btn, $nueva, $lv2)) { $tp5.Controls.Add($c) }
    Set-DoubleBuffer $lv2
    return @{ Lbl = $lbl; Txt = $txt; Btn = $btn; Home = $btnH; Nueva = $nueva; Lv = $lv2 }
}

$pFtpPc = New-PanelFtp 'PC' 6
$pFtpCel = New-PanelFtp 'Celular' 346
$lblFtpPc = $pFtpPc.Lbl;  $txtFtpPc = $pFtpPc.Txt;  $btnFtpPcUp = $pFtpPc.Btn;  $lvFtpPc = $pFtpPc.Lv;  $btnFtpPcNueva = $pFtpPc.Nueva; $btnFtpPcHome = $pFtpPc.Home
$lblFtpCel = $pFtpCel.Lbl; $txtFtpCel = $pFtpCel.Txt; $btnFtpCelUp = $pFtpCel.Btn; $lvFtpCel = $pFtpCel.Lv; $btnFtpCelNueva = $pFtpCel.Nueva; $btnFtpCelHome = $pFtpCel.Home

$btnFtpRef = New-Button 'Actualizar paneles' 6 398 150 30
$tp5.Controls.Add($btnFtpRef)
$lblFtpInfo = New-Label 'Selecciona un celular en la primera pestana.' 166 404 510 20
$tp5.Controls.Add($lblFtpInfo)

# Globo de las listas FTP: lo muestra 51 al pasar el mouse.
$ttFtp = New-Object System.Windows.Forms.ToolTip
$ttFtp.InitialDelay = 400
