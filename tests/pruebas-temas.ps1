# pruebas-temas.ps1 - Temas de color (modulo 36 y clave 'tema' del INI en 50), sin GUI.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.
Add-Type -AssemblyName System.Drawing

$script:ClavesTema = 'Fondo','Panel','Texto','Boton','Borde','Ayuda','AyudaTxt','OkBg','OkFg','ErrBg','ErrFg','WarnBg','WarnFg','Fallo','Seleccion','SeleccionTxt','SelInact','SelInactTxt','Cabecera','CabeceraTxt','TextoDes','Acento'
# Pares (texto, fondo) que deben leerse bien: texto normal y los estados ok/err/warn.
$script:ParesTema = @(
    @('Texto','Fondo'), @('Texto','Panel'), @('Texto','Boton'), @('AyudaTxt','Ayuda'),
    @('OkFg','OkBg'), @('ErrFg','ErrBg'), @('WarnFg','WarnBg'), @('Fallo','Panel'), @('Fallo','Fondo'),
    @('SeleccionTxt','Seleccion'), @('SelInactTxt','SelInact'), @('CabeceraTxt','Cabecera'), @('TextoDes','Panel'))

Check 'Temas: Claro (por defecto), Oscuro y Oscuro comodo, en ese orden' {
    ((Get-TemaNombres) -join '|') -eq 'Claro|Oscuro|Oscuro comodo'
}
Check 'Temas: todas las paletas tienen las mismas claves (un tema nuevo = una entrada completa)' {
    $ok = $true
    foreach ($n in Get-TemaNombres) {
        foreach ($k in $script:ClavesTema) { if (-not (Get-TemaPaleta $n)[$k]) { $ok = $false } }
    }
    $ok
}
Check 'Resolve-TemaNombre: vacio, nulo o desconocido = Claro; uno valido se conserva' {
    ((Resolve-TemaNombre '') -eq 'Claro') -and ((Resolve-TemaNombre $null) -eq 'Claro') -and
    ((Resolve-TemaNombre 'Neon') -eq 'Claro') -and ((Resolve-TemaNombre 'Oscuro') -eq 'Oscuro')
}
Check 'Contraste: >= 4,5:1 en texto/fondo y en estados ok/err/warn de cada paleta' {
    $ok = $true
    foreach ($n in Get-TemaNombres) {
        $p = Get-TemaPaleta $n
        foreach ($par in $script:ParesTema) {
            $c = Get-Contraste $p[$par[0]] $p[$par[1]]
            if ($c -lt 4.5) { $ok = $false; Write-Host ('  bajo: ' + $n + ' ' + $par[0] + '/' + $par[1] + ' = ' + [math]::Round($c, 2)) }
        }
    }
    $ok
}
Check 'Contraste: el acento (barra de progreso) se distingue del panel (>= 3:1)' {
    $ok = $true
    foreach ($n in Get-TemaNombres) { $p = Get-TemaPaleta $n; if ((Get-Contraste $p.Acento $p.Panel) -lt 3) { $ok = $false } }
    $ok
}
Check 'Temas oscuros: Oscuro y Oscuro comodo tienen fondos de distinto tono (no son el mismo gris)' {
    $a = (Get-TemaPaleta 'Oscuro').Fondo; $b = (Get-TemaPaleta 'Oscuro comodo').Fondo
    $dif = [math]::Abs([Convert]::ToInt32($a.Substring(4, 2), 16) - [Convert]::ToInt32($a.Substring(0, 2), 16)) -
           [math]::Abs([Convert]::ToInt32($b.Substring(4, 2), 16) - [Convert]::ToInt32($b.Substring(0, 2), 16))
    ($a -ne $b) -and ($dif -ge 10)
}
Check 'Get-Contraste: negro sobre blanco = 21 y mismo color = 1' {
    ([math]::Round((Get-Contraste '000000' 'FFFFFF'), 1) -eq 21) -and ([math]::Round((Get-Contraste '808080' '808080'), 1) -eq 1)
}
Check 'Oscuro comodo: contraste texto/fondo cerca de 9:1 y sin blanco ni negro puros' {
    $p = Get-TemaPaleta 'Oscuro comodo'
    $c = Get-Contraste $p.Texto $p.Fondo
    $puros = @($p.Values | Where-Object { $_ -is [string] -and ($_ -eq 'FFFFFF' -or $_ -eq '000000') })
    ($c -ge 8) -and ($c -le 10) -and ($puros.Count -eq 0)
}
Check 'Get-ColorTema: convierte hex a Color y usa Claro si el tema es desconocido' {
    $a = Get-ColorTema 'Texto' 'Oscuro comodo'
    $b = Get-ColorTema 'Fondo' 'Neon'
    ($a.R -eq 0xD0) -and ($a.G -eq 0xCC) -and ($a.B -eq 0xC2) -and ($b.R -eq 0xF0)
}

Check 'Guarda: ningun modulo fuera de 36/53/54 pone colores sueltos (todo sale de Get-ColorTema)' {
    $malos = @(Get-ChildItem (Join-Path $Root 'src') -Filter '*.ps1' |
        Where-Object { $_.Name -notmatch '^(36|53|54)-' } |
        Where-Object { (Get-Content -Raw $_.FullName) -match '\[System\.Drawing\.Color\]::' })
    if ($malos.Count -gt 0) { Write-Host ('  con color suelto: ' + (($malos | ForEach-Object Name) -join ', ')) }
    $malos.Count -eq 0
}
Check 'INI: sin clave tema (INI viejo) abre en Claro' {
    Reset-Fakes
    Set-Content -Path $IniFile -Value @('bitrate=8M', 'auto=1') -Encoding UTF8
    Load-Ajustes
    $script:cbTema.SelectedIndex -eq 0
}
Check 'INI: tema desconocido abre en Claro' {
    Reset-Fakes
    Set-Content -Path $IniFile -Value @('tema=Neon') -Encoding UTF8
    Load-Ajustes
    $script:cbTema.SelectedIndex -eq 0
}
Check 'INI: el tema se guarda y se recupera' {
    Reset-Fakes
    $script:cbTema.SelectedIndex = 2
    Save-Ajustes
    $txt = Get-Content -Raw $IniFile
    Reset-Fakes
    Load-Ajustes
    ($txt -match 'tema=Oscuro comodo') -and ($script:cbTema.SelectedIndex -eq 2)
}
Reset-Fakes
