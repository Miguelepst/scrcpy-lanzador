# ============================================================
# Modulo 53 - Temas de color: aplicar a la GUI (orquestacion)
# Funciones: Apply-Tema, Set-TemaControl, Set-TemaEspeciales, Set-TemaNativo,
# Set-TemaTitulo, Set-TemaPestanas, Draw-TemaTab, Set-ListaColores.
# Usa 36 (paletas) y los controles de 40-48. Lo llaman 69, 70 y 90.
# Nativos (Windows 11): barra de titulo oscura (DWM), scrollbars y cabeceras
# (SetWindowTheme DarkMode_Explorer) y pestanas con dibujo propio. Si fallan, se ignoran.
# ============================================================
if (-not ('ScrcpyTema.Nativo' -as [type])) {
    Add-Type -Namespace 'ScrcpyTema' -Name 'Nativo' -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("dwmapi.dll")]
public static extern int DwmSetWindowAttribute(System.IntPtr hwnd, int attr, ref int val, int size);
[System.Runtime.InteropServices.DllImport("uxtheme.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern int SetWindowTheme(System.IntPtr hwnd, string app, string ids);
'@
}

function Set-TemaTitulo($f, [bool]$oscuro) {
    try { $v = [int]$oscuro; [void][ScrcpyTema.Nativo]::DwmSetWindowAttribute($f.Handle, 20, [ref]$v, 4) } catch { }
}

function Set-TemaNativo($c, [bool]$oscuro) {
    try {
        if ($oscuro) { [void][ScrcpyTema.Nativo]::SetWindowTheme($c.Handle, 'DarkMode_Explorer', $null) }
        else { [void][ScrcpyTema.Nativo]::SetWindowTheme($c.Handle, $null, $null) }
    } catch { }
}

# Recorre $raiz y pinta cada control segun su tipo. Sirve para $form y para ventanas nuevas (69).
function Set-TemaControl($raiz, [string]$tema) {
    $p = Get-TemaPaleta $tema
    $oscuro = [bool]$p.Oscuro
    $fondo = Get-ColorTema 'Fondo' $tema; $panel = Get-ColorTema 'Panel' $tema
    $texto = Get-ColorTema 'Texto' $tema; $boton = Get-ColorTema 'Boton' $tema
    $stack = [System.Collections.Generic.Stack[object]]::new()
    $stack.Push($raiz)
    while ($stack.Count -gt 0) {
        $c = $stack.Pop()
        foreach ($h in $c.Controls) { $stack.Push($h) }
        if ($c -is [System.Windows.Forms.TabPage]) { $c.UseVisualStyleBackColor = $false }
        if ($c -is [System.Windows.Forms.TextBox] -or $c -is [System.Windows.Forms.ListView] -or $c -is [System.Windows.Forms.ListBox]) {
            $c.BackColor = $panel; $c.ForeColor = $texto
            # Claro conserva el aspecto de antes: una caja de solo lectura de una linea queda gris, no blanca.
            if (-not $oscuro -and $c -is [System.Windows.Forms.TextBox] -and $c.ReadOnly -and -not $c.Multiline) { $c.BackColor = $fondo }
            if ($c -isnot [System.Windows.Forms.TextBox] -or $c.Multiline) { Set-TemaNativo $c $oscuro }
        }
        elseif ($c -is [System.Windows.Forms.ComboBox]) {
            $c.BackColor = $panel; $c.ForeColor = $texto
            if ($oscuro) { $c.FlatStyle = 'Flat' } else { $c.FlatStyle = 'Standard' }
        }
        elseif ($c -is [System.Windows.Forms.Button]) {
            $c.ForeColor = $texto
            if ($oscuro) {
                $c.FlatStyle = 'Flat'; $c.BackColor = $boton; $c.FlatAppearance.BorderColor = (Get-ColorTema 'Borde' $tema)
            } else { $c.FlatStyle = 'Standard'; $c.UseVisualStyleBackColor = $true }
        }
        elseif ($c -is [System.Windows.Forms.ProgressBar]) { }
        else { $c.BackColor = $fondo; $c.ForeColor = $texto }
    }
    if ($raiz -is [System.Windows.Forms.Form]) { Set-TemaTitulo $raiz $oscuro }
}

# Cajas de ayuda y estado: colores propios de la paleta (no los del tipo).
function Set-TemaEspeciales([string]$tema) {
    foreach ($l in @($lblAyuda, $lblAyudaCam, $lblPerfilEstado)) {
        if ($l) { $l.BackColor = Get-ColorTema 'Ayuda' $tema; $l.ForeColor = Get-ColorTema 'AyudaTxt' $tema }
    }
    Set-EstadoColor $script:EstadoTipo
}

# Filas de la lista de dispositivos que no estan en 'device' usan el color de fallo.
function Set-ListaColores([string]$tema) {
    foreach ($it in $lv.Items) {
        if ($it.SubItems.Count -gt 4 -and $it.SubItems[4].Text -ne 'device') { $it.ForeColor = Get-ColorTema 'Fallo' $tema }
        else { $it.ForeColor = $lv.ForeColor }
    }
}

function Draw-TemaTab($s, $e) {
    $tema = $script:TemaActual
    if ($e.Index -eq $s.SelectedIndex) { $bg = Get-ColorTema 'Fondo' $tema } else { $bg = Get-ColorTema 'Boton' $tema }
    $b = New-Object System.Drawing.SolidBrush($bg)
    $e.Graphics.FillRectangle($b, $e.Bounds)
    $b.Dispose()
    $fl = [System.Windows.Forms.TextFormatFlags]'HorizontalCenter, VerticalCenter, EndEllipsis'
    [System.Windows.Forms.TextRenderer]::DrawText($e.Graphics, $s.TabPages[$e.Index].Text, $s.Font, $e.Bounds, (Get-ColorTema 'Texto' $tema), $fl)
}

# Cabeceras de pestanas: dibujo propio solo en temas oscuros (el claro queda con el dibujo del sistema).
function Set-TemaPestanas([bool]$oscuro) {
    if (-not $script:TemaTabsHook) { $tabs.Add_DrawItem({ param($s, $e) Draw-TemaTab $s $e }); $script:TemaTabsHook = $true }
    if ($oscuro) { $tabs.DrawMode = 'OwnerDrawFixed'; $tabs.ItemSize = New-Object System.Drawing.Size(136, 24) }
    else { $tabs.DrawMode = 'Normal'; $tabs.ItemSize = New-Object System.Drawing.Size(0, 0) }
    $tabs.Invalidate()
}

# Aplica un tema a toda la ventana al instante. Nombre desconocido = Claro. No guarda: eso lo hace 70.
function Apply-Tema([string]$nombre) {
    $nombre = Resolve-TemaNombre $nombre
    $script:TemaActual = $nombre
    $oscuro = [bool](Get-TemaPaleta $nombre).Oscuro
    $form.SuspendLayout()
    try {
        Set-TemaControl $form $nombre
        Set-TemaEspeciales $nombre
        Set-ListaColores $nombre
        Set-TemaPestanas $oscuro
    } finally { $form.ResumeLayout($true) }
    $form.Refresh()
}
