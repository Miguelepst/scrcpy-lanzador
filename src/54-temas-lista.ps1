# ============================================================
# Modulo 54 - Temas de color: listas con dibujo propio (orquestacion)
# Funciones: Set-ListaTema, Draw-ListaCabecera, Draw-ListaCelda, Draw-ListBoxTema.
# WinForms pinta cabeceras y seleccion con colores del sistema (blancos o azules); en los
# temas oscuros las dibujamos con la paleta de 36. En Claro se devuelve al dibujo del sistema.
# Los llama 53 (Apply-Tema) para $lv, $lvFtpPc, $lvFtpCel y $lbPerfiles.
# ============================================================
$script:ListaTemaHook = @{}

function Draw-ListaCabecera($s, $e) {
    $t = $script:TemaActual
    $b = New-Object System.Drawing.SolidBrush((Get-ColorTema 'Cabecera' $t))
    $e.Graphics.FillRectangle($b, $e.Bounds)
    $b.Dispose()
    $pen = New-Object System.Drawing.Pen((Get-ColorTema 'Borde' $t))
    $e.Graphics.DrawLine($pen, $e.Bounds.Right - 1, $e.Bounds.Top, $e.Bounds.Right - 1, $e.Bounds.Bottom)
    $e.Graphics.DrawLine($pen, $e.Bounds.Left, $e.Bounds.Bottom - 1, $e.Bounds.Right, $e.Bounds.Bottom - 1)
    $pen.Dispose()
    $r = New-Object System.Drawing.Rectangle(($e.Bounds.X + 4), $e.Bounds.Y, ($e.Bounds.Width - 8), $e.Bounds.Height)
    $fl = [System.Windows.Forms.TextFormatFlags]'Left, VerticalCenter, EndEllipsis, NoPrefix'
    [System.Windows.Forms.TextRenderer]::DrawText($e.Graphics, $e.Header.Text, $s.Font, $r, (Get-ColorTema 'CabeceraTxt' $t), $fl)
}

# Una celda: fondo y texto segun seleccionada (con o sin foco), deshabilitada o fila de fallo.
function Draw-ListaCelda($s, $e) {
    $t = $script:TemaActual
    $sel = $e.Item.Selected
    if (-not $s.Enabled) { $bg = 'Panel'; $fg = 'TextoDes' }
    elseif ($sel -and $s.Focused) { $bg = 'Seleccion'; $fg = 'SeleccionTxt' }
    elseif ($sel) { $bg = 'SelInact'; $fg = 'SelInactTxt' }
    else { $bg = 'Panel'; $fg = $null }
    $x = $e.Bounds
    if ($e.ColumnIndex -eq 0) { $x = New-Object System.Drawing.Rectangle($e.Bounds.X, $e.Bounds.Y, $s.Columns[0].Width, $e.Bounds.Height) }
    $b = New-Object System.Drawing.SolidBrush((Get-ColorTema $bg $t))
    $e.Graphics.FillRectangle($b, $x)
    $b.Dispose()
    if ($fg) { $col = Get-ColorTema $fg $t } else { $col = $e.Item.ForeColor }
    $r = New-Object System.Drawing.Rectangle(($x.X + 4), $x.Y, ($x.Width - 6), $x.Height)
    $fl = [System.Windows.Forms.TextFormatFlags]'Left, VerticalCenter, EndEllipsis, NoPrefix'
    [System.Windows.Forms.TextRenderer]::DrawText($e.Graphics, $e.SubItem.Text, $s.Font, $r, $col, $fl)
}

function Draw-ListBoxTema($s, $e) {
    if ($e.Index -lt 0) { return }
    $t = $script:TemaActual
    $sel = (($e.State -band [System.Windows.Forms.DrawItemState]::Selected) -ne 0)
    if (-not $s.Enabled) { $bg = 'Panel'; $fg = 'TextoDes' }
    elseif ($sel -and $s.Focused) { $bg = 'Seleccion'; $fg = 'SeleccionTxt' }
    elseif ($sel) { $bg = 'SelInact'; $fg = 'SelInactTxt' }
    else { $bg = 'Panel'; $fg = 'Texto' }
    $b = New-Object System.Drawing.SolidBrush((Get-ColorTema $bg $t))
    $e.Graphics.FillRectangle($b, $e.Bounds)
    $b.Dispose()
    $r = New-Object System.Drawing.Rectangle(($e.Bounds.X + 2), $e.Bounds.Y, ($e.Bounds.Width - 4), $e.Bounds.Height)
    $fl = [System.Windows.Forms.TextFormatFlags]'Left, VerticalCenter, EndEllipsis, NoPrefix'
    [System.Windows.Forms.TextRenderer]::DrawText($e.Graphics, [string]$s.Items[$e.Index], $s.Font, $r, (Get-ColorTema $fg $t), $fl)
}

# Activa (temas oscuros) o desactiva (Claro) el dibujo propio de una lista; los handlers se cablean una sola vez.
function Set-ListaTema($c, [bool]$oscuro) {
    if (-not $c) { return }
    $id = $c.GetHashCode()
    if ($c -is [System.Windows.Forms.ListView]) {
        if (-not $script:ListaTemaHook[$id]) {
            $c.Add_DrawColumnHeader({ param($s, $e) Draw-ListaCabecera $s $e })
            $c.Add_DrawSubItem({ param($s, $e) Draw-ListaCelda $s $e })
            $c.Add_DrawItem({ param($s, $e) })
            $c.Add_LostFocus({ param($s, $e) if ($s.OwnerDraw) { $s.Invalidate() } })
            $c.Add_GotFocus({ param($s, $e) if ($s.OwnerDraw) { $s.Invalidate() } })
            $c.Add_EnabledChanged({ param($s, $e) if ($s.OwnerDraw) { $s.Invalidate() } })
            $script:ListaTemaHook[$id] = $true
        }
        $c.OwnerDraw = $oscuro
    }
    elseif ($c -is [System.Windows.Forms.ListBox]) {
        if (-not $script:ListaTemaHook[$id]) {
            $c.Add_DrawItem({ param($s, $e) Draw-ListBoxTema $s $e })
            $script:ListaTemaHook[$id] = $true
        }
        if ($oscuro) { $c.DrawMode = 'OwnerDrawFixed' } else { $c.DrawMode = 'Normal' }
    }
    $c.Invalidate()
}
