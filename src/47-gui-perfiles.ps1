# ============================================================
# Modulo 47 - GUI: pestana Perfiles (solo layout, sin persistencia)
# Controles: lbPerfiles, txtPerfilNombre/Desc/Args, btnPerfilNuevo/
# Guardar/Eliminar/Usar, lblPerfilEstado. Logica en 67; eventos en 70.
# ============================================================
$gbPerfiles = New-Object System.Windows.Forms.GroupBox
$gbPerfiles.Text = 'Perfiles de argumentos scrcpy (crear, editar, eliminar y usar)'
$gbPerfiles.Location = New-Object System.Drawing.Point(8, 6)
$gbPerfiles.Size = New-Object System.Drawing.Size(660, 400)
$tp4.Controls.Add($gbPerfiles)
Set-DoubleBuffer $gbPerfiles

$lbPerfiles = New-Object System.Windows.Forms.ListBox
$lbPerfiles.Location = New-Object System.Drawing.Point(10, 22)
$lbPerfiles.Size = New-Object System.Drawing.Size(185, 330)
$gbPerfiles.Controls.Add($lbPerfiles)

$gbPerfiles.Controls.Add((New-Label 'Nombre:' 207 22 430 20))
$txtPerfilNombre = New-Object System.Windows.Forms.TextBox
$txtPerfilNombre.Location = New-Object System.Drawing.Point(207, 43)
$txtPerfilNombre.Size = New-Object System.Drawing.Size(438, 24)
$txtPerfilNombre.MaxLength = 80
$gbPerfiles.Controls.Add($txtPerfilNombre)

$gbPerfiles.Controls.Add((New-Label 'Descripcion (no se pasa a scrcpy):' 207 75 430 20))
$txtPerfilDesc = New-Object System.Windows.Forms.TextBox
$txtPerfilDesc.Location = New-Object System.Drawing.Point(207, 96)
$txtPerfilDesc.Size = New-Object System.Drawing.Size(438, 58)
$txtPerfilDesc.Multiline = $true
$txtPerfilDesc.ScrollBars = 'Vertical'
$txtPerfilDesc.MaxLength = 1000
$gbPerfiles.Controls.Add($txtPerfilDesc)

$gbPerfiles.Controls.Add((New-Label 'Argumentos (sin scrcpy.exe, sin -s ni --window-title):' 207 164 438 20))
$txtPerfilArgs = New-Object System.Windows.Forms.TextBox
$txtPerfilArgs.Location = New-Object System.Drawing.Point(207, 185)
$txtPerfilArgs.Size = New-Object System.Drawing.Size(438, 105)
$txtPerfilArgs.Multiline = $true
$txtPerfilArgs.ScrollBars = 'Vertical'
$txtPerfilArgs.Font = New-Object System.Drawing.Font('Consolas', 9)
$txtPerfilArgs.MaxLength = 4000
$gbPerfiles.Controls.Add($txtPerfilArgs)

$btnPerfilNuevo    = New-Button 'Nuevo'    207 302 100 30
$btnPerfilGuardar  = New-Button 'Guardar'  317 302 100 30
$btnPerfilEliminar = New-Button 'Eliminar' 427 302 100 30
$btnPerfilUsar     = New-Button 'Usar'     537 302 108 30
foreach ($b in @($btnPerfilNuevo,$btnPerfilGuardar,$btnPerfilEliminar,$btnPerfilUsar)) { $gbPerfiles.Controls.Add($b) }

$lblPerfilEstado = New-Label 'Usar reemplaza Argumentos extra con este perfil. Revisa el comando antes de Lanzar. No guarda ni ejecuta archivos de video: guarda parametros.' 10 360 635 34
$lblPerfilEstado.BorderStyle = 'FixedSingle'
$lblPerfilEstado.BackColor = [System.Drawing.Color]::FromArgb(255,252,230)
$gbPerfiles.Controls.Add($lblPerfilEstado)
$tt.SetToolTip($btnPerfilUsar, 'Copia los argumentos guardados al campo Argumentos extra. No lanza scrcpy automaticamente. Puedes editarlos despues en Opciones.')
$tt.SetToolTip($txtPerfilArgs, 'Ejemplo: --video-bit-rate 4M --max-size 1280 --max-fps 30 --no-audio. Para rutas con espacios usa comillas dobles. No pegues scrcpy.exe ni una linea de cmd.')
