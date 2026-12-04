# ============================================================
# Modulo 34 - Gestion de archivos: crear carpeta, borrar y renombrar (PC y celular)
# Funciones: Test-NombreEntrada, Test-RutaCelularProtegida, Test-RutaPcProtegida,
# Get-ModoBorradoPc, New-CarpetaPc, New-CarpetaCelular, Remove-EntradaPc,
# Remove-EntradaCelular, Rename-EntradaPc, Rename-EntradaCelular, Test-DestinoEnOrigen, Move-EntradaPc,
# Move-EntradaCelular (mover/copiar dentro del mismo panel). Sin GUI: la confirmacion vive en 70.
# PC: el borrado va a la Papelera. Celular: rm -rf, irreversible. Renombrar nunca pisa un nombre existente.
# Depende de: 10-utilidades, 32-transfer-listado y 33 (Test-ExisteCelular).
# ============================================================
try { Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction Stop } catch { }

# Salida de shell/adb que indica fallo (mkdir/rm de toybox no devuelven codigo de salida a Run-Adb).
$script:RxFalloShell = '(?im)(cannot|couldn''t|denied|not permitted|read-only|failed|^mkdir:|^rm:|^mv:|^cp:|no such|not found|offline|no devices/emulators|error)'

# Nombre de una entrada nueva (carpeta). Vale para PC y celular; el mas estricto gana.
function Test-NombreEntrada([string]$n) {
    if ([string]::IsNullOrWhiteSpace($n)) { return $false }
    if ($n -ne $n.Trim() -or $n.EndsWith('.')) { return $false }
    if ($n.Length -gt 200) { return $false }
    if ($n -match '[\x00-\x1f\\/:*?"<>|]') { return $false }
    if ($n -match '(?i)^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\..*)?$') { return $false }
    return $true
}

# Raices que nunca se borran desde la GUI: /, /sdcard, almacenamientos, carpetas de 1 nivel, Android/data.
function Test-RutaCelularProtegida([string]$ruta) {
    $r = ($ruta -replace '/+', '/').TrimEnd('/')
    if ($r -eq '') { return $true }
    if (@($r.Split('/', [System.StringSplitOptions]::RemoveEmptyEntries)).Count -le 1) { return $true }
    if ($r -match '^/storage/[^/]+$' -or $r -match '^/storage/emulated/\d+$' -or $r -match '^/storage/self/primary$') { return $true }
    if ($r -match '^/(sdcard|storage/emulated/\d+)/Android(/(data|obb))?$') { return $true }
    return $false
}

function Test-RutaPcProtegida([string]$ruta) {
    $r = $ruta.TrimEnd('\', '/')
    if ($r -eq '' -or $r -match '^[A-Za-z]:$') { return $true }
    if ($r -match '^\\\\[^\\]+(\\[^\\]+)?$') { return $true }
    if ($r -match '(?i)^[A-Za-z]:\\(Windows|Users|Program Files|Program Files \(x86\)|ProgramData)$') { return $true }
    foreach ($p in @([Environment]::GetFolderPath('UserProfile'), $env:SystemRoot, $env:ProgramFiles)) {
        if ($p -and ($r -ieq $p.TrimEnd('\', '/'))) { return $true }
    }
    return $false
}

# 'Papelera' si la unidad es fija; 'Permanente' en USB, red u otras (ahi Windows no tiene Papelera).
function Get-ModoBorradoPc([string]$ruta) {
    try {
        $raiz = [System.IO.Path]::GetPathRoot($ruta)
        if ($raiz -and ((New-Object System.IO.DriveInfo($raiz)).DriveType -eq [System.IO.DriveType]::Fixed)) { return 'Papelera' }
    } catch { }
    return 'Permanente'
}

function New-CarpetaPc([string]$dir, [string]$nombre) {
    if (-not (Test-NombreEntrada $nombre)) { throw ('Nombre no valido: ' + $nombre) }
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) { throw ('No existe la carpeta del PC: ' + $dir) }
    $ruta = Join-Path $dir $nombre
    if (Test-Path -LiteralPath $ruta) { throw ('Ya existe: ' + $nombre) }
    [void](New-Item -ItemType Directory -Path $ruta -ErrorAction Stop)
    return $ruta
}

function New-CarpetaCelular([string]$id, [string]$dir, [string]$nombre) {
    if (-not (Test-NombreEntrada $nombre)) { throw ('Nombre no valido: ' + $nombre) }
    if (-not (Test-RutaCelular $dir)) { throw ('Ruta del celular no valida: ' + $dir) }
    $ruta = Join-RutaCelular $dir $nombre
    if (Test-ExisteCelular $id $ruta) { throw ('Ya existe: ' + $nombre) }
    $o = Run-Adb @('-s', $id, 'shell', ('mkdir ' + (ConvertTo-ShQuote $ruta)))
    if ($o -match $script:RxFalloShell) { throw ('mkdir: ' + $o.Trim()) }
    return $ruta
}

# $Enviar es inyectable (las pruebas no tocan la Papelera real): recibe ($ruta, $esCarpeta).
function Remove-EntradaPc([string]$ruta, [scriptblock]$Enviar = $null) {
    if (Test-RutaPcProtegida $ruta) { throw ('Ruta protegida, no se borra: ' + $ruta) }
    if (-not (Test-Path -LiteralPath $ruta)) { throw ('No existe: ' + $ruta) }
    $esDir = Test-Path -LiteralPath $ruta -PathType Container
    if ($null -eq $Enviar) {
        $Enviar = {
            param($r, $d)
            $ui = [Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs
            $papelera = [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin
            if ($d) { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($r, $ui, $papelera) }
            else { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($r, $ui, $papelera) }
        }
    }
    & $Enviar $ruta $esDir
}

# rm -rf no sigue enlaces simbolicos; se quita la barra final para no borrar el CONTENIDO del destino de un enlace.
function Remove-EntradaCelular([string]$id, [string]$ruta) {
    if (-not (Test-RutaCelular $ruta)) { throw ('Ruta del celular no valida: ' + $ruta) }
    $r = ($ruta -replace '/+', '/').TrimEnd('/')
    if (Test-RutaCelularProtegida $r) { throw ('Ruta protegida, no se borra: ' + $ruta) }
    $o = Run-Adb @('-s', $id, 'shell', ('rm -rf ' + (ConvertTo-ShQuote $r)))
    if ($o -match $script:RxFalloShell) { throw ('rm: ' + $o.Trim()) }
}

# Renombra $viejo -> $nuevo dentro de $dir y devuelve la ruta nueva. Nunca pisa un nombre existente.
# En el PC (Windows no distingue mayusculas) se permite cambiar solo mayusculas: es la misma entrada.
function Rename-EntradaPc([string]$dir, [string]$viejo, [string]$nuevo) {
    if (-not (Test-NombreEntrada $nuevo)) { throw ('Nombre no valido: ' + $nuevo) }
    $origen = Join-Path $dir $viejo
    if (Test-RutaPcProtegida $origen) { throw ('Ruta protegida, no se renombra: ' + $origen) }
    if (-not (Test-Path -LiteralPath $origen)) { throw ('No existe: ' + $viejo) }
    $destino = Join-Path $dir $nuevo
    $soloMayus = ($viejo -ieq $nuevo) -and ($viejo -cne $nuevo)
    if ((Test-Path -LiteralPath $destino) -and -not $soloMayus) { throw ('Ya existe: ' + $nuevo) }
    Rename-Item -LiteralPath $origen -NewName $nuevo -ErrorAction Stop
    return $destino
}

# mv por adb; el celular distingue mayusculas, asi que 'a' y 'A' son nombres distintos.
function Rename-EntradaCelular([string]$id, [string]$dir, [string]$viejo, [string]$nuevo) {
    if (-not (Test-NombreEntrada $nuevo)) { throw ('Nombre no valido: ' + $nuevo) }
    if (-not (Test-RutaCelular $dir)) { throw ('Ruta del celular no valida: ' + $dir) }
    $origen = (Join-RutaCelular $dir $viejo) -replace '/+', '/'
    if (Test-RutaCelularProtegida $origen) { throw ('Ruta protegida, no se renombra: ' + $origen) }
    $destino = Join-RutaCelular $dir $nuevo
    if (Test-ExisteCelular $id $destino) { throw ('Ya existe: ' + $nuevo) }
    $o = Run-Adb @('-s', $id, 'shell', ('mv ' + (ConvertTo-ShQuote $origen) + ' ' + (ConvertTo-ShQuote $destino)))
    if ($o -match $script:RxFalloShell) { throw ('mv: ' + $o.Trim()) }
    return $destino
}

# --- Mover y copiar dentro del mismo panel (71). Nunca pisa: si el nombre existe, 'x (2)'. ---
# $true si $dirDestino es $origen o cuelga de el (meter una carpeta dentro de si misma). PC no distingue mayusculas.
function Test-DestinoEnOrigen([string]$origen, [string]$dirDestino, [bool]$esPc) {
    if ($esPc) {
        $o = [System.IO.Path]::GetFullPath($origen).TrimEnd('\', '/')
        $d = [System.IO.Path]::GetFullPath($dirDestino).TrimEnd('\', '/')
        $cmp = [System.StringComparison]::OrdinalIgnoreCase
        $sep = '\'
    }
    else {
        $o = ($origen -replace '/+', '/').TrimEnd('/')
        $d = ($dirDestino -replace '/+', '/').TrimEnd('/')
        $cmp = [System.StringComparison]::Ordinal
        $sep = '/'
    }
    return ($d.Equals($o, $cmp) -or $d.StartsWith($o + $sep, $cmp))
}

# Mueve (o copia con -Copiar) $origen dentro de $dirDestino y devuelve la ruta nueva.
# Mover a la carpeta donde ya esta no hace nada y devuelve $null.
function Move-EntradaPc([string]$origen, [string]$dirDestino, [switch]$Copiar) {
    if (Test-RutaPcProtegida $origen) { throw ('Ruta protegida, no se mueve ni se copia: ' + $origen) }
    if (-not (Test-Path -LiteralPath $origen)) { throw ('No existe: ' + $origen) }
    if (-not (Test-Path -LiteralPath $dirDestino -PathType Container)) { throw ('Destino no valido: ' + $dirDestino) }
    $esDir = Test-Path -LiteralPath $origen -PathType Container
    $nombre = [System.IO.Path]::GetFileName($origen.TrimEnd('\', '/'))
    if ($esDir -and (Test-DestinoEnOrigen $origen $dirDestino $true)) { throw ('No se puede meter una carpeta dentro de si misma: ' + $nombre) }
    $padre = [System.IO.Path]::GetDirectoryName([System.IO.Path]::GetFullPath($origen).TrimEnd('\', '/'))
    if (-not $Copiar -and ($padre.TrimEnd('\', '/') -ieq [System.IO.Path]::GetFullPath($dirDestino).TrimEnd('\', '/'))) { return $null }
    $final = $nombre
    if (Test-Path -LiteralPath (Join-Path $dirDestino $nombre)) {
        $existe = { param($n) Test-Path -LiteralPath (Join-Path $dirDestino $n) }.GetNewClosure()
        $final = Get-NombreAlterno $nombre $existe $esDir
    }
    $destino = Join-Path $dirDestino $final
    if ($Copiar) { Copy-Item -LiteralPath $origen -Destination $destino -Recurse -ErrorAction Stop }
    else { Move-Item -LiteralPath $origen -Destination $destino -ErrorAction Stop }
    return $destino
}

# mv / cp -r por adb. $Ejecutar (opcional, recibe string[]) deja que la GUI use el ejecutor async (68).
function Move-EntradaCelular([string]$id, [string]$origen, [string]$dirDestino, [bool]$esCarpeta, [switch]$Copiar, [scriptblock]$Ejecutar = $null) {
    if (-not (Test-RutaCelular $origen) -or -not (Test-RutaCelular $dirDestino)) { throw ('Ruta del celular no valida: ' + $origen + ' -> ' + $dirDestino) }
    $o = ($origen -replace '/+', '/').TrimEnd('/')
    $dd = ($dirDestino -replace '/+', '/').TrimEnd('/')
    if (Test-RutaCelularProtegida $o) { throw ('Ruta protegida, no se mueve ni se copia: ' + $o) }
    $nombre = $o.Substring($o.LastIndexOf('/') + 1)
    if ($esCarpeta -and (Test-DestinoEnOrigen $o $dd $false)) { throw ('No se puede meter una carpeta dentro de si misma: ' + $nombre) }
    $t = Run-Adb @('-s', $id, 'shell', ('test -d ' + (ConvertTo-ShQuote $dd) + ' && echo SI || echo NO'))
    if ($t -match '(?i)offline|no devices/emulators|not found|unauthorized') { throw ('Celular no disponible: ' + $t.Trim()) }
    if ($t.Trim() -ne 'SI') { throw ('Destino no valido: ' + $dd) }
    if (-not $Copiar -and ($o.Substring(0, $o.LastIndexOf('/')) -ceq $dd)) { return $null }
    $final = $nombre
    if (Test-ExisteCelular $id (Join-RutaCelular $dd $nombre)) {
        $existe = { param($n) Test-ExisteCelular $id (Join-RutaCelular $dd $n) }.GetNewClosure()
        $final = Get-NombreAlterno $nombre $existe $esCarpeta
    }
    $destino = Join-RutaCelular $dd $final
    if ($Copiar) { $cmd = 'cp -r ' } else { $cmd = 'mv ' }
    if ($null -eq $Ejecutar) { $Ejecutar = { param($a) Run-Adb $a } }
    $r = & $Ejecutar @('-s', $id, 'shell', ($cmd + (ConvertTo-ShQuote $o) + ' ' + (ConvertTo-ShQuote $destino)))
    if ([string]$r -match $script:RxFalloShell) { throw ($cmd.Trim() + ': ' + ([string]$r).Trim()) }
    return $destino
}
