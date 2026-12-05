# ============================================================
# Modulo 51 - Orquestacion: orden por columnas y globo de la pestana FTP
# Funciones: Get-FtpOrdenado, Get-FtpTooltip (puras); Set-FtpEncabezados, Invoke-FtpOrdenar,
# Update-FtpTooltip, Hide-FtpTooltip. Estado: $script:FtpOrden, $script:FtpEntradas, $script:FtpTipItem.
# Usa 48 (listas y $ttFtp) y 49 (Format-Tam, Fill-FtpLista). Solo presentacion; no lanza procesos.
# ============================================================
$script:FtpOrden = @{ pc = @{ Col = 0; Asc = $true }; cel = @{ Col = 0; Asc = $true } }
$script:FtpEntradas = @{ pc = @(); cel = @() }
$script:FtpTitulos = @('Nombre', 'Tamano', 'Fecha')
$script:FtpTipItem = $null

# Orden puro: carpetas primero; luego la columna (0 Nombre, 1 Tamano en bytes, 2 Fecha).
function Get-FtpOrdenado([object[]]$entradas, [int]$col, [bool]$asc) {
    $grupo = @{ Expression = { if ($_.Tipo -eq 'dir') { 0 } else { 1 } }; Descending = $false }
    $clave = @{
        Expression = {
            if ($col -eq 1) { if ($_.Tam) { [int64]$_.Tam } else { 0 } }
            elseif ($col -eq 2) { [string]$_.Fecha }
            else { [string]$_.Nombre }
        }
        Descending = (-not $asc)
    }
    return @($entradas | Sort-Object -Property $grupo, $clave)
}

# Texto del globo de una entrada {Nombre,Tipo,Tam,Fecha} (puro).
function Get-FtpTooltip($e) {
    $tipos = @{ dir = 'Carpeta'; file = 'Archivo'; link = 'Enlace' }
    $tipo = $tipos[[string]$e.Tipo]
    if ($e.Tipo -eq 'file') { $tam = (Format-Tam $e.Tam) + ' (' + $e.Tam + ' bytes)' } else { $tam = 'no aplica' }
    return ([string]$e.Nombre + "`r`nTipo: " + $tipo + "`r`nTamano: " + $tam + "`r`nFecha: " + [string]$e.Fecha)
}

# Pone ^ (ascendente) o v (descendente) en el titulo de la columna ordenada.
function Set-FtpEncabezados($lv, $o) {
    for ($i = 0; $i -lt $lv.Columns.Count; $i++) {
        $t = $script:FtpTitulos[$i]
        if ($i -eq $o.Col) { if ($o.Asc) { $t += ' ^' } else { $t += ' v' } }
        $lv.Columns[$i].Text = $t
    }
}

# Clic en encabezado: la misma columna invierte el orden; otra columna empieza ascendente.
# Reordena el ultimo listado guardado; no vuelve a consultar el celular.
function Invoke-FtpOrdenar([string]$lado, [int]$col) {
    $o = $script:FtpOrden[$lado]
    if ($o.Col -eq $col) { $o.Asc = -not $o.Asc } else { $o.Col = $col; $o.Asc = $true }
    if ($lado -eq 'pc') { $lv = $lvFtpPc } else { $lv = $lvFtpCel }
    Fill-FtpLista $lv (Get-FtpOrdenado $script:FtpEntradas[$lado] $o.Col $o.Asc)
    Set-FtpEncabezados $lv $o
}

# Globo de la entrada bajo el cursor; solo se redibuja al cambiar de entrada.
function Update-FtpTooltip([string]$lado, $ev) {
    if ($lado -eq 'pc') { $lv = $lvFtpPc } else { $lv = $lvFtpCel }
    $it = $lv.GetItemAt($ev.X, $ev.Y)
    if ($null -eq $it) { Hide-FtpTooltip; return }
    if ([object]::ReferenceEquals($it, $script:FtpTipItem)) { return }
    $script:FtpTipItem = $it
    $ttFtp.Show((Get-FtpTooltip $it.Tag), $lv, $ev.X + 16, $ev.Y + 18, 4000)
}

function Hide-FtpTooltip {
    $ttFtp.Hide($lvFtpPc)
    $ttFtp.Hide($lvFtpCel)
    $script:FtpTipItem = $null
}
