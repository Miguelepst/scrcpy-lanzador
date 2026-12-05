# ============================================================
# Modulo 48 - GUI: pestana FTP de 2 paneles (solo layout)
# Crea $tp5 (la agrega a $tabs), $lblFtpPc/$txtFtpPc/$btnFtpPcUp/$lvFtpPc,
# $lblFtpCel/$txtFtpCel/$btnFtpCelUp/$lvFtpCel, $btnFtpPcNueva/$btnFtpCelNueva,
# $btnFtpPcHome/$btnFtpCelHome ('Home' junto a la ruta), $btnFtpRef, $lblFtpInfo,
# filtros $cbFiltroPc/$cbFiltroCel, globo $ttFtp y timer $tmrTam (los usan 51 y 70).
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
    $lblMost = New-Label 'Mostrar:' $x 64 60 18
    $cbF = New-Combo @('Todos', 'Carpetas', 'Archivos', 'Enlaces') 0 ($x + 62) 60 120
    $lv2 = New-Object System.Windows.Forms.ListView
    $lv2.View = 'Details'
    $lv2.FullRowSelect = $true
    $lv2.MultiSelect = $true
    $lv2.HideSelection = $false
    $lv2.AllowDrop = $true
    $lv2.LabelEdit = $true
    $lv2.Location = New-Object System.Drawing.Point($x, 90)
    $lv2.Size = New-Object System.Drawing.Size(330, 300)
    [void]$lv2.Columns.Add('Nombre', 160)
    [void]$lv2.Columns.Add('Tamano', 70)
    [void]$lv2.Columns.Add('Fecha', 95)
    [void]$lv2.Columns.Add('Tipo', 65)
    [void]$lv2.Columns.Add('Size', 70)
    foreach ($c in @($lbl, $txt, $btnH, $btn, $nueva, $lblMost, $cbF, $lv2)) { $tp5.Controls.Add($c) }
    Set-DoubleBuffer $lv2
    return @{ Lbl = $lbl; Txt = $txt; Btn = $btn; Home = $btnH; Nueva = $nueva; Lv = $lv2; Filtro = $cbF }
}

$pFtpPc = New-PanelFtp 'PC' 6
$pFtpCel = New-PanelFtp 'Celular' 346
$lblFtpPc = $pFtpPc.Lbl;  $txtFtpPc = $pFtpPc.Txt;  $btnFtpPcUp = $pFtpPc.Btn;  $lvFtpPc = $pFtpPc.Lv;  $btnFtpPcNueva = $pFtpPc.Nueva; $btnFtpPcHome = $pFtpPc.Home; $cbFiltroPc = $pFtpPc.Filtro
$lblFtpCel = $pFtpCel.Lbl; $txtFtpCel = $pFtpCel.Txt; $btnFtpCelUp = $pFtpCel.Btn; $lvFtpCel = $pFtpCel.Lv; $btnFtpCelNueva = $pFtpCel.Nueva; $btnFtpCelHome = $pFtpCel.Home; $cbFiltroCel = $pFtpCel.Filtro

$btnFtpRef = New-Button 'Actualizar paneles' 6 398 150 30
$tp5.Controls.Add($btnFtpRef)
$lblFtpInfo = New-Label 'Selecciona un celular en la primera pestana.' 166 404 510 20
$tp5.Controls.Add($lblFtpInfo)

# Globo de las listas FTP (51) y timer que avanza la cola de tamanos (51).
$ttFtp = New-Object System.Windows.Forms.ToolTip
$ttFtp.InitialDelay = 400
$tmrTam = New-Object System.Windows.Forms.Timer
$tmrTam.Interval = 200
