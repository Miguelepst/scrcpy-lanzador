# pruebas-perfiles.ps1 - Pruebas de perfiles: almacenamiento, validacion y controlador.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.

# --- Perfiles: almacenamiento, validacion y controlador sin WinForms ---
$script:ScriptDir = Join-Path $tmp ('scrcpy_profiles_' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $script:ScriptDir)
. (Join-Path $Root 'src/31-perfiles.ps1')
$script:Estados = @()
function Set-Estado([string]$txt, [string]$tipo) { $script:Estados += ,@($txt,$tipo) }
function Update-Cmd { $script:VistaPrevia = $txtExtra.Text }
. (Join-Path $Root 'src/67-perfiles-ui.ps1')
$script:lbPerfiles = [pscustomobject]@{ Items=[System.Collections.ArrayList]::new(); SelectedIndex=-1 }
$script:txtPerfilNombre = [pscustomobject]@{ Text='' }
$script:txtPerfilNombre | Add-Member -MemberType ScriptMethod -Name Focus -Value {}
$script:txtPerfilDesc = [pscustomobject]@{ Text='' }
$script:txtPerfilArgs = [pscustomobject]@{ Text='' }
$script:lblPerfilEstado = [pscustomobject]@{ Text='' }

Check 'Perfiles: archivo ausente devuelve lista vacia' { @(Get-Perfiles).Count -eq 0 }
Check 'Perfiles: crear y leer conserva nombre, descripcion y argumentos' {
    $p = Save-Perfil -Id '' -Nombre 'Motorola G20 peliculas' -Descripcion 'WiFi estable' -Argumentos '--video-bit-rate 4M --max-size 1280 --max-fps 30 --no-audio'
    $all = @(Get-Perfiles)
    ($all.Count -eq 1) -and ($all[0].Id -eq $p.Id) -and ($all[0].Nombre -eq 'Motorola G20 peliculas') -and ($all[0].Descripcion -eq 'WiFi estable')
}
Check 'Perfiles: editar mantiene Id y no duplica' {
    $p = @(Get-Perfiles)[0]
    $q = Save-Perfil -Id $p.Id -Nombre 'Motorola G20 estable' -Descripcion 'Editado' -Argumentos '--max-size 800 --no-audio'
    $all = @(Get-Perfiles)
    ($all.Count -eq 1) -and ($q.Id -eq $p.Id) -and ($all[0].Nombre -eq 'Motorola G20 estable')
}
Check 'Perfiles: rechaza nombre duplicado en otro Id' {
    try { [void](Save-Perfil -Id '' -Nombre 'motorola g20 estable' -Descripcion '' -Argumentos '--no-audio'); $false }
    catch { $_.Exception.Message -match 'Ya existe' }
}
Check 'Perfiles: segunda escritura deja respaldo .bak' { Test-Path ((Get-PerfilStorePath) + '.bak') }
Check 'Perfiles: tokenizer respeta comillas y espacios en rutas' {
    $t = @(Split-PerfilArgs '--record="C:\Videos\Pelicula noche.mp4" --no-audio')
    ($t.Count -eq 2) -and ($t[0] -eq '--record=C:\Videos\Pelicula noche.mp4') -and ($t[1] -eq '--no-audio')
}
Check 'Perfiles: rechaza ejecutable, serial, titulo y shell' {
    $bad = @('scrcpy.exe --no-audio','--serial=ABC --no-audio','--window-title=OBS','--no-audio & calc','--record=a.mp4; pause')
    $ok = $true
    foreach ($x in $bad) { try { [void](Test-PerfilArgs $x); $ok=$false } catch { } }
    $ok
}
Check 'Perfiles: JSON corrupto no se sobrescribe al intentar guardar' {
    $path = Get-PerfilStorePath
    $badText = '{esto no es json'
    Set-Content -LiteralPath $path -Value $badText -Encoding UTF8
    $readFailed = $false; $writeFailed = $false
    try { [void](Get-Perfiles) } catch { $readFailed = $true }
    try { [void](Save-Perfil -Id '' -Nombre 'Nuevo' -Descripcion '' -Argumentos '--no-audio') } catch { $writeFailed = $true }
    $unchanged = (Get-Content -Raw -LiteralPath $path).Trim() -eq $badText
    $readFailed -and $writeFailed -and $unchanged
}
Check 'Perfiles UI: inicializar, crear, seleccionar y usar reemplaza extra' {
    Remove-Item -LiteralPath (Get-PerfilStorePath) -Force
    Initialize-PerfilesUI
    New-PerfilUI
    $txtPerfilNombre.Text = 'Peliculas WiFi'
    $txtPerfilDesc.Text = 'Solo una descripcion'
    $txtPerfilArgs.Text = '--max-size 1280 --no-audio'
    Save-PerfilUI
    $txtExtra.Text = '--crop=1:2:3:4'
    Use-PerfilUI
    ($lbPerfiles.Items.Count -eq 1) -and ($txtExtra.Text -eq '--max-size 1280 --no-audio') -and ($script:VistaPrevia -eq '--max-size 1280 --no-audio')
}
Check 'Perfiles UI: eliminar exige confirmacion y borra solo el registro' {
    $count = @(Get-Perfiles).Count
    Remove-PerfilUI
    $same = @(Get-Perfiles).Count -eq $count
    Remove-PerfilUI -Confirmed
    $same -and (@(Get-Perfiles).Count -eq 0) -and ($lbPerfiles.Items.Count -eq 0)
}
Check 'Perfiles UI: almacen corrupto se informa sin lanzar excepcion a la GUI' {
    Set-Content -LiteralPath (Get-PerfilStorePath) -Value '{}' -Encoding UTF8
    Initialize-PerfilesUI
    ($script:Perfiles.Count -eq 0) -and ($lblPerfilEstado.Text -match 'Almacen no disponible')
}
Check 'Perfiles: eliminar perfil inexistente falla' {
    try { Remove-Perfil -Id 'no-existe'; $false } catch { $true }
}

Check 'Camara: perfil con camera-size tambien excluye max-size de la GUI' {
    Reset-Fakes
    $script:txtExtra.Text = '--video-source=camera --camera-size=1280x720 --camera-fps=30'
    $a = Get-ScrcpyArgs
    ($a -match '--camera-size=1280x720') -and ($a -notmatch '--max-size')
}
Check 'Perfiles: rechaza camera-size junto a max-size dentro del perfil' {
    try { [void](Test-PerfilArgs '--camera-size=1280x720 --max-size 1280'); $false }
    catch { $_.Exception.Message -match 'No combines' }
}
