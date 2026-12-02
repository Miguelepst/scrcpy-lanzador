# pruebas-args.ps1 - Pruebas de argumentos scrcpy, INI y camara.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.

# --- Argumentos scrcpy (los mismos valores por defecto que la GUI real) ---
Check 'Args por defecto: --no-audio + bitrate 6M + size 1280' {
    Reset-Fakes
    (Get-ScrcpyArgs) -eq ' --no-audio --video-bit-rate 6M --max-size 1280'
}
Check 'Args: --no-control ignora opciones que requieren control' {
    Reset-Fakes
    $script:chk['nocontrol'].Checked = $true
    $script:chk['k'].Checked = $true
    $script:chk['screenoff'].Checked = $true
    $script:chk['ontop'].Checked = $true
    (Get-ScrcpyArgs) -eq ' --always-on-top --no-control --no-audio --video-bit-rate 6M --max-size 1280'
}
Check 'Args: --audio-dup fuerza fuente playback' {
    Reset-Fakes
    $script:chk['noaudio'].Checked = $false
    $script:chk['audiodup'].Checked = $true
    (Get-ScrcpyArgs) -eq ' --audio-source=playback --audio-dup --video-bit-rate 6M --max-size 1280'
}
Check 'Args: fuente, buffer, fps, verbosity y extra' {
    Reset-Fakes
    $script:chk['noaudio'].Checked = $false
    $script:cbSrc.SelectedIndex = 3   # mic
    $script:cbBuf.SelectedIndex = 4   # 40
    $script:cbFps.SelectedIndex = 1   # 30
    $script:cbLog.SelectedIndex = 2   # debug
    $script:txtExtra.Text = '--crop=1080:1920:0:0'
    (Get-ScrcpyArgs) -eq ' --audio-source=mic --audio-buffer=40 --video-bit-rate 6M --max-size 1280 --max-fps 30 --verbosity=debug --crop=1080:1920:0:0'
}
Check 'Audio-Tocado: dup elige playback y desmarca no-audio' {
    Reset-Fakes
    $script:chk['audiodup'].Checked = $true
    Audio-Tocado
    ($script:cbSrc.SelectedItem -eq 'playback') -and (-not $script:chk['noaudio'].Checked)
}

# --- Persistencia INI ---
Check 'Ajustes: guardar y cargar (roundtrip completo)' {
    Reset-Fakes
    $script:chk['ontop'].Checked = $true
    $script:chk['noaudio'].Checked = $false
    $script:cbBit.SelectedIndex = 5    # 12M
    $script:cbSrc.SelectedIndex = 2    # playback
    $script:txtExtra.Text = '--record=x.mp4'
    $script:chkAuto.Checked = $false
    Save-Ajustes
    Reset-Fakes
    Load-Ajustes
    ($script:chk['ontop'].Checked) -and (-not $script:chk['noaudio'].Checked) -and
    ($script:cbBit.SelectedItem -eq '12M') -and ($script:cbSrc.SelectedItem -eq 'playback') -and
    ($script:txtExtra.Text -eq '--record=x.mp4') -and (-not $script:chkAuto.Checked)
}

# --- Camara: regresiones y compatibilidad de parametros ---
Check 'Camara: pantalla conserva el comando anterior' {
    Reset-Fakes
    (Get-ScrcpyArgs) -eq ' --no-audio --video-bit-rate 6M --max-size 1280'
}
Check 'Camara: ejemplo frontal 720p 30 fps sin control' {
    Reset-Fakes
    $script:chk['nocontrol'].Checked = $true
    $script:cbVid.SelectedIndex = 1
    $script:cbCamId.SelectedIndex = 2
    $script:cbCamSize.SelectedIndex = 2
    $script:cbCamFps.SelectedIndex = 1
    (Get-ScrcpyArgs) -eq ' --no-control --no-audio --video-source=camera --camera-id=1 --camera-size=1280x720 --camera-fps=30 --video-bit-rate 6M'
}
Check 'Camara: camera-size excluye max-size aunque este seleccionado' {
    Reset-Fakes
    $script:cbVid.SelectedIndex = 1
    $script:cbCamSize.SelectedIndex = 3
    $a = Get-ScrcpyArgs
    ($a -match '--camera-size=1920x1080') -and ($a -notmatch '--max-size')
}
Check 'Camara: sin camera-size se conserva max-size' {
    Reset-Fakes
    $script:cbVid.SelectedIndex = 1
    $a = Get-ScrcpyArgs
    ($a -match '--video-source=camera') -and ($a -match '--max-size 1280') -and ($a -notmatch '--camera-size')
}
Check 'Camara: los parametros no se emiten en modo pantalla' {
    Reset-Fakes
    $script:cbCamId.SelectedIndex = 2
    $script:cbCamFps.SelectedIndex = 2
    $a = Get-ScrcpyArgs
    ($a -notmatch '--camera-') -and ($a -notmatch '--video-source')
}
Check 'Camara: roundtrip INI de los cuatro controles' {
    Reset-Fakes
    $script:cbVid.SelectedIndex = 1
    $script:cbCamId.SelectedIndex = 2
    $script:cbCamSize.SelectedIndex = 2
    $script:cbCamFps.SelectedIndex = 1
    Save-Ajustes
    Reset-Fakes
    Load-Ajustes
    ($script:cbVid.SelectedIndex -eq 1) -and ($script:cbCamId.SelectedIndex -eq 2) -and
    ($script:cbCamSize.SelectedIndex -eq 2) -and ($script:cbCamFps.SelectedIndex -eq 1)
}
Check 'INI antiguo: sin claves de camara conserva pantalla por defecto' {
    Set-Content -Path $script:IniFile -Value @('bitrate=4M','size=1280','extra=') -Encoding UTF8
    Reset-Fakes
    Load-Ajustes
    ($script:cbVid.SelectedIndex -eq 0) -and ((Get-ScrcpyArgs) -notmatch '--video-source')
}
