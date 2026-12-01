# ============================================================
# Modulo 67 - Perfiles: puente GUI <-> almacenamiento
# API: Initialize-PerfilesUI, Select-PerfilUI, New-PerfilUI,
# Save-PerfilUI, Remove-PerfilUI, Use-PerfilUI.
# No lanza procesos. Usar solo actualiza Argumentos extra y su vista previa.
# ============================================================
function Initialize-PerfilesUI {
    try {
        $script:Perfiles = @(Get-Perfiles)
        $lbPerfiles.Items.Clear()
        foreach ($p in $script:Perfiles) { [void]$lbPerfiles.Items.Add($p.Nombre) }
        $lblPerfilEstado.Text = 'Selecciona un perfil o pulsa Nuevo. Usar reemplaza Argumentos extra; no lanza scrcpy.'
    } catch {
        $script:Perfiles = @()
        $lbPerfiles.Items.Clear()
        $lblPerfilEstado.Text = 'Almacen no disponible: ' + $_.Exception.Message
        Set-Estado 'No pude leer los perfiles; revisa el archivo JSON (no se ha sobrescrito).' 'err'
        Write-Log $_.Exception.Message
    }
}

function Get-PerfilUISeleccionado {
    $i = $lbPerfiles.SelectedIndex
    if ($i -lt 0 -or $i -ge $script:Perfiles.Count) { return $null }
    return $script:Perfiles[$i]
}

function Select-PerfilUI {
    $p = Get-PerfilUISeleccionado
    if ($null -eq $p) { return }
    $txtPerfilNombre.Text = $p.Nombre
    $txtPerfilDesc.Text = $p.Descripcion
    $txtPerfilArgs.Text = $p.Argumentos
}

function New-PerfilUI {
    $lbPerfiles.SelectedIndex = -1
    $txtPerfilNombre.Text = ''; $txtPerfilDesc.Text = ''; $txtPerfilArgs.Text = ''
    $lblPerfilEstado.Text = 'Nuevo perfil: escribe nombre, descripcion y argumentos; despues pulsa Guardar.'
    [void]$txtPerfilNombre.Focus()
}

function Save-PerfilUI {
    try {
        $p = Get-PerfilUISeleccionado
        $id = ''; if ($null -ne $p) { $id = $p.Id }
        $saved = Save-Perfil -Id $id -Nombre $txtPerfilNombre.Text -Descripcion $txtPerfilDesc.Text -Argumentos $txtPerfilArgs.Text
        Initialize-PerfilesUI
        for ($i=0; $i -lt $script:Perfiles.Count; $i++) {
            if ($script:Perfiles[$i].Id -eq $saved.Id) { $lbPerfiles.SelectedIndex = $i; break }
        }
        Set-Estado ('Perfil guardado: ' + $saved.Nombre) 'ok'
    } catch { Set-Estado ('No pude guardar el perfil: ' + $_.Exception.Message) 'err'; Write-Log $_.Exception.Message }
}

function Remove-PerfilUI([switch]$Confirmed) {
    if (-not $Confirmed) { return }
    try {
        $p = Get-PerfilUISeleccionado
        if ($null -eq $p) { Set-Estado 'Selecciona un perfil para eliminar.' 'warn'; return }
        Remove-Perfil -Id $p.Id
        Initialize-PerfilesUI
        New-PerfilUI
        Set-Estado 'Perfil eliminado. El comando ya mostrado no se modifica.' 'ok'
    } catch { Set-Estado ('No pude eliminar: ' + $_.Exception.Message) 'err' }
}

function Use-PerfilUI {
    $p = Get-PerfilUISeleccionado
    if ($null -eq $p) { Set-Estado 'Selecciona un perfil para usar.' 'warn'; return }
    # Reemplazar, no acumular perfiles. El evento TextChanged actualiza la vista previa.
    $txtExtra.Text = $p.Argumentos
    Update-Cmd
    $lblPerfilEstado.Text = 'Aplicado a Argumentos extra: ' + $p.Nombre + '. Revisa el comando y pulsa Lanzar cuando quieras.'
    Set-Estado 'Perfil aplicado a Argumentos extra (aun no lanzado).' 'ok'
}
