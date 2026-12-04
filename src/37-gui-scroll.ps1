# ============================================================
# Modulo 37 - GUI: scroll horizontal de tablas con Shift + rueda
# Get-PasosHorizontal (pura): convierte el delta de la rueda en pasos.
# Invoke-RuedaHorizontal: si Shift esta pulsado, manda WM_HSCROLL a la lista.
# Solo mueve la vista: no guarda datos, no lanza procesos.
# ============================================================
if (-not ('ScrollWin32' -as [type])) {
    Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class ScrollWin32 {
    [DllImport("user32.dll")]
    public static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);
}
"@
}

# Positivo = mover a la derecha; negativo = a la izquierda. Rueda arriba (delta > 0) = izquierda.
# Cada muesca (120) = 3 pasos de linea.
function Get-PasosHorizontal([int]$delta) {
    if ($delta -eq 0) { return 0 }
    $n = [Math]::Max(1, [Math]::Abs([int]($delta / 120))) * 3
    if ($delta -gt 0) { return -$n }
    return $n
}

function Invoke-ScrollHorizontal([System.Windows.Forms.ListView]$lv, [int]$pasos) {
    if ($null -eq $lv -or $pasos -eq 0) { return }
    # WM_HSCROLL = 0x114; SB_LINELEFT = 0; SB_LINERIGHT = 1
    $sb = if ($pasos -gt 0) { 1 } else { 0 }
    for ($i = 0; $i -lt [Math]::Abs($pasos); $i++) {
        [void][ScrollWin32]::SendMessage($lv.Handle, 0x114, [IntPtr]$sb, [IntPtr]::Zero)
    }
}

function Invoke-RuedaHorizontal([System.Windows.Forms.ListView]$lv, $e) {
    if (([System.Windows.Forms.Control]::ModifierKeys -band [System.Windows.Forms.Keys]::Shift) -eq 0) { return }
    Invoke-ScrollHorizontal $lv (Get-PasosHorizontal ([int]$e.Delta))
}
