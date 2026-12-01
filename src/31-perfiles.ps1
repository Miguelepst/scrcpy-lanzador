# ============================================================
# Modulo 31 - Perfiles: almacenamiento JSON y validacion (sin GUI)
# Esquema v1: { SchemaVersion: 1, Perfiles: [{Id,Nombre,Descripcion,Argumentos}] }
# API: Get-Perfiles, Save-Perfil, Remove-Perfil, Split-PerfilArgs.
# Un archivo ausente es una lista vacia; uno corrupto lanza error y NO se pisa.
# Guarda solo argumentos: no ejecuta comandos ni acepta -s/--serial/--window-title.
# ============================================================

function Get-PerfilStorePath { Join-Path $ScriptDir 'scrcpy_wifi_perfiles.json' }

function Split-PerfilArgs([string]$text) {
    # Separador estilo Windows: espacios fuera de comillas; \" y \\ dentro.
    # No interpreta variables ni operadores de cmd. No admite rutas terminadas en \".
    if ($text -match '[&|<>%^!`;\r\n]') {
        throw 'Solo argumentos scrcpy: no operadores de shell, variables, punto y coma ni saltos de linea.'
    }
    $result = @(); $buf = [System.Text.StringBuilder]::new()
    $quoted = $false; $hasToken = $false
    foreach ($ch in $text.ToCharArray()) {
        if ($ch -eq '\') {
            [void]$buf.Append($ch); $hasToken = $true; continue
        }
        if ($ch -eq '"') {
            if ($quoted -and $buf.Length -gt 0 -and $buf[$buf.Length - 1] -eq '\') {
                [void]$buf.Remove($buf.Length - 1, 1); [void]$buf.Append('"'); continue
            }
            $quoted = -not $quoted; $hasToken = $true; continue
        }
        if (-not $quoted -and [char]::IsWhiteSpace($ch)) {
            if ($hasToken) { $result += $buf.ToString(); [void]$buf.Clear(); $hasToken = $false }
        } else { [void]$buf.Append($ch); $hasToken = $true }
    }
    if ($quoted) { throw 'Hay comillas dobles sin cerrar.' }
    if ($hasToken) { $result += $buf.ToString() }
    return $result
}

function Test-PerfilArgs([string]$text) {
    $tokens = @(Split-PerfilArgs $text)
    if ($tokens.Count -eq 0) { throw 'Escribe al menos un argumento scrcpy.' }
    if ($tokens[0] -match '^(scrcpy|cmd|pwsh|powershell)(\.exe)?$' -or $tokens[0] -match '\.(exe|bat|cmd|ps1|vbs)$') {
        throw 'No incluyas scrcpy.exe ni otro ejecutable: guarda solo los argumentos.'
    }
    foreach ($t in $tokens) {
        $name = ($t -split '=', 2)[0]
        if ($name -in @('-s','--serial','--window-title')) {
            throw ('El lanzador administra ' + $name + '; no lo incluyas en el perfil.')
        }
    }
    $names = @($tokens | ForEach-Object { ($_ -split '=', 2)[0] })
    if ($names -contains '--camera-size' -and ($names -contains '--max-size' -or $names -contains '-m')) {
        throw 'No combines --camera-size con --max-size/-m en el mismo perfil.'
    }
    return $true
}

function Get-Perfiles {
    $path = Get-PerfilStorePath
    if (-not (Test-Path -LiteralPath $path)) { return @() }
    try {
        $doc = Get-Content -Raw -LiteralPath $path -Encoding UTF8 | ConvertFrom-Json
        if ($doc.SchemaVersion -ne 1 -or $null -eq $doc.Perfiles) { throw 'Esquema de perfiles no compatible.' }
        $list = @($doc.Perfiles); $ids = @{}; $names = @{}
        foreach ($p in $list) {
            if ([string]::IsNullOrWhiteSpace($p.Id) -or [string]::IsNullOrWhiteSpace($p.Nombre)) { throw 'Perfil sin Id o Nombre.' }
            $nk = $p.Nombre.Trim().ToLowerInvariant()
            if ($ids.ContainsKey($p.Id) -or $names.ContainsKey($nk)) { throw 'Perfiles duplicados en el archivo.' }
            [void](Test-PerfilArgs ([string]$p.Argumentos))
            $ids[$p.Id] = $true; $names[$nk] = $true
        }
        return $list
    } catch { throw ('No se pudo leer ' + $path + ': ' + $_.Exception.Message) }
}

function Save-Perfil([string]$Id, [string]$Nombre, [string]$Descripcion, [string]$Argumentos) {
    $Nombre = $Nombre.Trim(); $Argumentos = $Argumentos.Trim()
    if ($Nombre -eq '' -or $Nombre.Length -gt 80) { throw 'Nombre obligatorio (maximo 80 caracteres).' }
    if ($Descripcion.Length -gt 1000) { throw 'Descripcion demasiado larga (maximo 1000 caracteres).' }
    if ($Argumentos.Length -gt 4000) { throw 'Argumentos demasiado largos (maximo 4000 caracteres).' }
    [void](Test-PerfilArgs $Argumentos)
    $list = @(Get-Perfiles)
    if ($Id -ne '' -and @($list | Where-Object { $_.Id -eq $Id }).Count -eq 0) { throw 'El perfil ya no existe; pulsa Nuevo y vuelve a crearlo.' }
    if (@($list | Where-Object { $_.Id -ne $Id -and $_.Nombre -eq $Nombre }).Count -gt 0) { throw 'Ya existe otro perfil con ese nombre.' }
    if ($Id -eq '') { $Id = [guid]::NewGuid().ToString('N') }
    $p = [pscustomobject]@{ Id=$Id; Nombre=$Nombre; Descripcion=$Descripcion.Trim(); Argumentos=$Argumentos }
    $list = @($list | Where-Object { $_.Id -ne $Id }) + $p
    Write-PerfilStore $list
    return $p
}

function Remove-Perfil([string]$Id) {
    $list = @(Get-Perfiles)
    if ($Id -eq '' -or @($list | Where-Object { $_.Id -eq $Id }).Count -eq 0) { throw 'Selecciona un perfil existente.' }
    Write-PerfilStore @($list | Where-Object { $_.Id -ne $Id })
}

function Write-PerfilStore($list) {
    $path = Get-PerfilStorePath
    $tmp = $path + '.tmp'
    try {
        $json = @{ SchemaVersion = 1; Perfiles = @($list) } | ConvertTo-Json -Depth 5
        [System.IO.File]::WriteAllText($tmp, $json, [System.Text.UTF8Encoding]::new($false))
        if (Test-Path -LiteralPath $path) { Copy-Item -LiteralPath $path -Destination ($path + '.bak') -Force }
        Move-Item -LiteralPath $tmp -Destination $path -Force
    } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force } }
}
