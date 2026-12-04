# ============================================================
# Modulo 50 - Ajustes: argumentos scrcpy y persistencia INI
# Funciones: Get-ScrcpyArgs (lee controles -> string de argumentos),
# Audio-Tocado (reglas de audio), Save-Ajustes, Load-Ajustes (INI).
# Esquema INI: ver CONTRATOS.md.
# ============================================================
function Get-ScrcpyArgs {
    $a = ''
    $sinCtl = $chk['nocontrol'].Checked
    $noAudio = $chk['noaudio'].Checked

    foreach ($o in $opts) {
        if ($o.Id -eq 'audiodup') { continue }
        if (-not $chk[$o.Id].Checked) { continue }
        if ($sinCtl -and $o.Ctl) { continue }
        if ($noAudio -and $o.Aud) { continue }
        $a += ' ' + $o.Flag
    }

    if (-not $noAudio) {
        $src = ''
        if ($cbSrc.SelectedIndex -gt 0) { $src = [string]$cbSrc.SelectedItem }
        $dup = $chk['audiodup'].Checked
        if ($dup -and $src -eq '') { $src = 'playback' }
        if ($src -ne '') { $a += ' --audio-source=' + $src }
        if ($dup -and $src -eq 'playback') { $a += ' --audio-dup' }
        if ($cbBuf.SelectedIndex -gt 0) { $a += ' --audio-buffer=' + $cbBuf.SelectedItem }
    }

    $camera = ($cbVid.SelectedIndex -gt 0)
    $extraText = $txtExtra.Text.Trim()
    $extraCameraSize = ($extraText -match '(?<!\S)--camera-size(?:=|\s|$)')
    $cameraSize = ''
    if ($camera) {
        $a += ' --video-source=camera'
        if ($cbCamId.SelectedIndex -gt 0)   { $a += ' --camera-id=' + $cbCamId.SelectedItem }
        if ($cbCamSize.SelectedIndex -gt 0) {
            $cameraSize = [string]$cbCamSize.SelectedItem
            $a += ' --camera-size=' + $cameraSize
        }
        if ($cbCamFps.SelectedIndex -gt 0)  { $a += ' --camera-fps=' + $cbCamFps.SelectedItem }
    }

    if ($cbBit.SelectedIndex -gt 0)  { $a += ' --video-bit-rate ' + $cbBit.SelectedItem }
    # scrcpy no permite combinar --camera-size con --max-size.
    if ($cbSize.SelectedIndex -gt 0 -and $cameraSize -eq '' -and -not $extraCameraSize) { $a += ' --max-size ' + $cbSize.SelectedItem }
    if ($cbFps.SelectedIndex -gt 0)  { $a += ' --max-fps ' + $cbFps.SelectedItem }
    if ($cbLog.SelectedIndex -gt 0)  { $a += ' --verbosity=' + $cbLog.SelectedItem }

    if ($extraText -ne '') { $a += ' ' + $extraText }
    return $a
}

function Audio-Tocado {
    if ($script:Cargando) { return }
    if ($chk['audiodup'].Checked -and $cbSrc.SelectedIndex -eq 0) {
        $ix = $cbSrc.Items.IndexOf('playback')
        if ($ix -ge 0) { $cbSrc.SelectedIndex = $ix }
    }
    $activo = ($cbSrc.SelectedIndex -gt 0) -or ($cbBuf.SelectedIndex -gt 0) -or $chk['audiodup'].Checked -or $chk['acodec'].Checked
    if ($activo -and $chk['noaudio'].Checked) { $chk['noaudio'].Checked = $false }
}

function Save-Ajustes {
    try {
        $lines = @()
        foreach ($o in $opts) {
            if ($chk[$o.Id].Checked) { $v = '1' } else { $v = '0' }
            $lines += ('chk_' + $o.Id + '=' + $v)
        }
        $lines += ('bitrate=' + $cbBit.SelectedItem)
        $lines += ('size=' + $cbSize.SelectedItem)
        $lines += ('fps=' + $cbFps.SelectedItem)
        $lines += ('asrc=' + $cbSrc.SelectedItem)
        $lines += ('abuf=' + $cbBuf.SelectedItem)
        $lines += ('loglevel=' + $cbLog.SelectedItem)
        $lines += ('vsrc=' + $cbVid.SelectedItem)
        $lines += ('camid=' + $cbCamId.SelectedItem)
        $lines += ('camsize=' + $cbCamSize.SelectedItem)
        $lines += ('camfps=' + $cbCamFps.SelectedItem)
        $lines += ('extra=' + $txtExtra.Text)
        $lines += ('tema=' + $cbTema.SelectedItem)
        if ($chkAuto.Checked) { $lines += 'auto=1' } else { $lines += 'auto=0' }
        if ($chkLog.Checked) { $lines += 'log=1' } else { $lines += 'log=0' }
        Set-Content -Path $IniFile -Value $lines -Encoding UTF8
    } catch { Write-Log ('No pude guardar ajustes: ' + $_.Exception.Message) }
}

function Load-Ajustes {
    if (-not (Test-Path $IniFile)) { return }
    $script:Cargando = $true
    try {
        foreach ($l in (Get-Content $IniFile)) {
            $p = $l.IndexOf('=')
            if ($p -lt 1) { continue }
            $k = $l.Substring(0, $p)
            $v = $l.Substring($p + 1)
            if ($k -like 'chk_*') {
                $id = $k.Substring(4)
                if ($chk.ContainsKey($id)) { $chk[$id].Checked = ($v -eq '1') }
            }
            elseif ($k -eq 'bitrate')  { $ix = $cbBit.Items.IndexOf($v);  if ($ix -ge 0) { $cbBit.SelectedIndex = $ix } }
            elseif ($k -eq 'size')     { $ix = $cbSize.Items.IndexOf($v); if ($ix -ge 0) { $cbSize.SelectedIndex = $ix } }
            elseif ($k -eq 'fps')      { $ix = $cbFps.Items.IndexOf($v);  if ($ix -ge 0) { $cbFps.SelectedIndex = $ix } }
            elseif ($k -eq 'asrc')     { $ix = $cbSrc.Items.IndexOf($v);  if ($ix -ge 0) { $cbSrc.SelectedIndex = $ix } }
            elseif ($k -eq 'abuf')     { $ix = $cbBuf.Items.IndexOf($v);  if ($ix -ge 0) { $cbBuf.SelectedIndex = $ix } }
            elseif ($k -eq 'loglevel') { $ix = $cbLog.Items.IndexOf($v);  if ($ix -ge 0) { $cbLog.SelectedIndex = $ix } }
            elseif ($k -eq 'vsrc')     { $ix = $cbVid.Items.IndexOf($v);  if ($ix -ge 0) { $cbVid.SelectedIndex = $ix } }
            elseif ($k -eq 'camid')    { $ix = $cbCamId.Items.IndexOf($v); if ($ix -ge 0) { $cbCamId.SelectedIndex = $ix } }
            elseif ($k -eq 'camsize')  { $ix = $cbCamSize.Items.IndexOf($v); if ($ix -ge 0) { $cbCamSize.SelectedIndex = $ix } }
            elseif ($k -eq 'camfps')   { $ix = $cbCamFps.Items.IndexOf($v); if ($ix -ge 0) { $cbCamFps.SelectedIndex = $ix } }
            elseif ($k -eq 'extra')    { $txtExtra.Text = $v }
            elseif ($k -eq 'tema')     { $ix = $cbTema.Items.IndexOf($v); if ($ix -ge 0) { $cbTema.SelectedIndex = $ix } }
            elseif ($k -eq 'auto')     { $chkAuto.Checked = ($v -eq '1') }
            elseif ($k -eq 'log')      { $chkLog.Checked = ($v -eq '1') }
        }
    } catch { Write-Log ('No pude cargar ajustes: ' + $_.Exception.Message) }
    finally { $script:Cargando = $false }
}
