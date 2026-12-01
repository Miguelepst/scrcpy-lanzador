#!/usr/bin/env python3
# dividir.py - Divide original/scrcpy_wifi.ps1 en modulos src/ conservando el
# codigo VERBATIM (copia literal por lineas). Solo aplica 3 cambios intencionales:
#   1) Conectar-Lista recibe un callback -Progreso en vez de llamar Set-Estado.
#   2) Las 2 llamadas a Conectar-Lista pasan el callback { Set-Estado }.
#   3) El cuerpo del handler btnLanzar se extrae a la funcion Start-ScrcpySel.
# Cada corte tiene asserts de frontera: si una linea no coincide, aborta.
import os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
orig = os.path.join(ROOT, 'original', 'scrcpy_wifi.ps1')
lines = open(orig, encoding='utf-8').read().split('\n')

def L(a, b):
    return '\n'.join(lines[a-1:b])

def expect(n, pred, desc):
    if not pred(lines[n-1]):
        sys.exit(f'FRONTERA MAL en linea {n} ({desc}): {lines[n-1]!r}')

def func(name):
    pat = re.compile(r'^function\s+' + re.escape(name) + r'\b')
    start = next((i for i, l in enumerate(lines) if pat.match(l)), None)
    assert start is not None, f'funcion no encontrada: {name}'
    for j in range(start + 1, len(lines)):
        if lines[j] == '}':
            return '\n'.join(lines[start:j+1])
    sys.exit(f'sin cierre: {name}')

def replace_once(text, old, new):
    assert text.count(old) == 1, f'esperaba 1 ocurrencia de: {old!r} (hay {text.count(old)})'
    return text.replace(old, new)

# --- Fronteras verificadas ---
expect(9,   lambda l: l.startswith('Add-Type -AssemblyName System.Windows.Forms'), 'inicio')
expect(46,  lambda l: l.startswith("if (Test-Path (Join-Path $ScriptDir 'scrcpy.exe')"), 'fin inicio')
expect(131, lambda l: l.startswith('$tt = '), 'tt')
expect(134, lambda l: l.startswith('$tt.ReshowDelay'), 'fin tt')
expect(136, lambda l: l.startswith('$lblAyuda = '), 'lblAyuda')
expect(139, lambda l: l.startswith('$lblAyuda.Padding'), 'fin lblAyuda')
expect(149, lambda l: l.startswith('$ayudaSrc = @{'), 'ayudaSrc')
expect(156, lambda l: l == '}', 'fin ayudaSrc')
expect(158, lambda l: l.startswith('# ---------------- Opciones'), 'seccion opts')
expect(192, lambda l: l == ')', 'fin opts')
expect(196, lambda l: l.startswith('$wa = '), 'ventana')
expect(285, lambda l: l.startswith('$gbRep.Controls.Add($txtReporte)'), 'fin reporte gui')
expect(287, lambda l: l == '# --- Opciones ---', 'opciones gui')
expect(359, lambda l: l.startswith('$gbOpc.Controls.Add($lblAyuda)'), 'fin opciones gui')
expect(361, lambda l: l == '# --- Comando ---', 'comando')
expect(389, lambda l: l.startswith('$form.Controls.Add($btnCerrar)'), 'fin botones')
expect(800, lambda l: l.startswith('foreach ($o in $opts)'), 'eventos')
expect(813, lambda l: l.startswith('$btnRef.Add_Click'), 'btnRef')
expect(815, lambda l: l.startswith('$btnWifi.Add_Click'), 'btnWifi')
expect(824, lambda l: l == '})', 'fin btnWifi')
expect(826, lambda l: l.startswith('$btnDesc.Add_Click'), 'btnDesc')
expect(839, lambda l: l == '})', 'fin btnDesc')
expect(841, lambda l: l.startswith('$btnRep.Add_Click'), 'btnRep')
expect(859, lambda l: l == '})', 'fin btnRep')
expect(865, lambda l: l.strip() == 'Save-Ajustes', 'cuerpo lanzar')
expect(894, lambda l: l.startswith("    Set-Estado ('scrcpy lanzado en '"), 'fin cuerpo lanzar')
expect(897, lambda l: l.startswith('$btnCopiar.Add_Click'), 'btnCopiar')
expect(920, lambda l: l == '})', 'fin Add_Shown')
expect(922, lambda l: l.startswith('# ---------------- Arranque'), 'arranque')
expect(939, lambda l: l == '}', 'fin archivo')

# --- Cambios intencionales ---
conectar = func('Conectar-Lista')
conectar = replace_once(conectar,
    'function Conectar-Lista($usb, $all) {',
    'function Conectar-Lista($usb, $all, [scriptblock]$Progreso = $null) {')
conectar = replace_once(conectar,
    "        Set-Estado ('Conectando por WiFi: ' + $d.Modelo + '...') 'warn'",
    "        if ($Progreso) { & $Progreso ('Conectando por WiFi: ' + $d.Modelo + '...') 'warn' }")

refresh = func('Refresh-Lista')
refresh = replace_once(refresh,
    '$r = Conectar-Lista $usb $devs',
    '$r = Conectar-Lista $usb $devs { param($t, $k) Set-Estado $t $k }')

btnwifi = L(815, 824)
btnwifi = replace_once(btnwifi,
    '$r = Conectar-Lista @($sel) $script:Devs',
    '$r = Conectar-Lista @($sel) $script:Devs { param($t, $k) Set-Estado $t $k }')

start_sel = 'function Start-ScrcpySel($sel) {\n' + L(865, 894) + '\n}'
btnlanzar = ('$btnLanzar.Add_Click({\n'
             '    if ($script:Ocupado) { return }\n'
             "    $sel = @(Get-Seleccion) | Where-Object { $_.Estado -eq 'device' }\n"
             '    if (@($sel).Count -eq 0) { return }\n'
             '    Start-ScrcpySel $sel\n'
             '})')

def hdr(titulo, detalle):
    return ('# ============================================================\n'
            f'# {titulo}\n'
            f'{detalle}'
            '# ============================================================\n')

modules = {
 '00-inicio.ps1': hdr('Modulo 00 - Inicio: entorno, rutas, estado global (ESTABLE)',
    '# Sin funciones. Crea $ScriptDir, $IniFile, $LogDir, $ToolLog, $Port,\n'
    '# $Adb, $ScrcpyExe y las variables $script: de estado. Debe ir primero.\n')
    + L(1, 46),
 '10-utilidades.ps1': hdr('Modulo 10 - Utilidades: log, adb, regex, espera (ESTABLE)',
    '# Funciones: Write-Log, Run-Adb, Get-Rx, Wait-Ms.\n'
    '# Wait-Ms bombea mensajes de la GUI (DoEvents) mientras espera.\n')
    + '\n\n'.join([func('Write-Log'), func('Run-Adb'), func('Get-Rx'), func('Wait-Ms')]),
 '20-adb.ps1': hdr('Modulo 20 - Motor adb: dispositivos y conexion WiFi (ESTABLE)',
    '# Funciones: Get-Dispositivos, Get-Twin, Get-IpWifi, Conectar-Wifi,\n'
    '# Conectar-Lista. No toca la GUI: el progreso va por callback -Progreso.\n'
    '# Depende de: 10-utilidades, $Port, $Adb.\n')
    + '\n\n'.join([func('Get-Dispositivos'), func('Get-Twin'), func('Get-IpWifi'), func('Conectar-Wifi'), conectar]),
 '25-reporte.ps1': hdr('Modulo 25 - Motor: reporte de conexion por dispositivo',
    '# Funciones: Get-Reporte. Texto plano multilinea; no toca la GUI.\n'
    '# Depende de: 10-utilidades, 20-adb (Get-IpWifi).\n')
    + func('Get-Reporte'),
 '30-datos-opciones.ps1': hdr('Modulo 30 - DATOS: opciones de scrcpy y ayuda de fuentes de audio',
    '# $opts: una entrada por checkbox (Id, Flag, Text, Def, Ctl, Aud, Help).\n'
    '# $ayudaSrc: textos de ayuda por fuente de audio.\n'
    '# PUNTO DE EXTENSION: agregar una opcion = agregar una entrada aqui.\n')
    + L(149, 156) + '\n\n' + L(158, 192),
 '35-gui-helpers.ps1': hdr('Modulo 35 - GUI: helpers de controles y estado visual',
    '# Funciones: Set-Estado, Set-Reporte, Set-DoubleBuffer, New-Label,\n'
    '# New-Button, New-Combo, Add-Ayuda. Usan $lblEstado, $txtReporte, $tt,\n'
    '# $lblAyuda (creados en 40). Sin logica de negocio.\n')
    + '\n\n'.join([func('Set-Estado'), func('Set-Reporte'), func('Set-DoubleBuffer'),
                   func('New-Label'), func('New-Button'), func('New-Combo'), func('Add-Ayuda')]),
 '40-gui-ventana.ps1': hdr('Modulo 40 - GUI: ventana principal (solo layout)',
    '# Crea $tt, $lblAyuda, $form, $lblEstado, $tabs, $tp1, $tp2, lista de\n'
    '# dispositivos ($lv, botones, $chkAuto), reporte ($txtReporte), caja de\n'
    '# comando ($txtCmd) y botones principales. Sin logica: eventos en 70.\n')
    + L(131, 134) + '\n\n' + L(136, 139) + '\n\n' + L(196, 285) + '\n\n' + L(361, 389),
 '45-gui-opciones.ps1': hdr('Modulo 45 - GUI: pestana de opciones (solo layout)',
    '# Crea $gbOpc, los checkboxes $chk a partir de $opts, combos ($cbBit,\n'
    '# $cbSize, $cbFps, $cbSrc, $cbBuf, $cbLog), $chkLog, $txtExtra.\n'
    '# Layout: 8 checkboxes por columna (fila = i % 8, columna = floor(i/8)).\n')
    + L(287, 359),
 '50-ajustes.ps1': hdr('Modulo 50 - Ajustes: argumentos scrcpy y persistencia INI',
    '# Funciones: Get-ScrcpyArgs (lee controles -> string de argumentos),\n'
    '# Audio-Tocado (reglas de audio), Save-Ajustes, Load-Ajustes (INI).\n'
    '# Esquema INI: ver CONTRATOS.md.\n')
    + '\n\n'.join([func('Get-ScrcpyArgs'), func('Audio-Tocado'), func('Save-Ajustes'), func('Load-Ajustes')]),
 '55-ui-estado.ps1': hdr('Modulo 55 - Orquestacion: seleccion, comando y botones',
    '# Funciones: Get-Seleccion, Update-Cmd, Update-Botones, Disable-Acciones,\n'
    '# Ayuda-Src. Une la lista ($lv) con $script:Devs y la caja de comando.\n')
    + '\n\n'.join([func('Get-Seleccion'), func('Update-Cmd'), func('Update-Botones'),
                   func('Disable-Acciones'), func('Ayuda-Src')]),
 '60-lista-ui.ps1': hdr('Modulo 60 - Orquestacion: llenar y refrescar la lista',
    '# Funciones: Fill-Lista, Refresh-Lista. Une motor (20/25) con GUI.\n'
    '# Pasa el callback de progreso a Conectar-Lista.\n')
    + '\n\n'.join([func('Fill-Lista'), refresh]),
 '65-sesiones.ps1': hdr('Modulo 65 - Orquestacion: lanzar y vigilar sesiones scrcpy',
    '# Funciones: Start-ScrcpySel (lanza scrcpy por cada dispositivo, con log\n'
    '# por lanzamiento), Check-Procs (vigila cierres cada 2 s via timer).\n')
    + start_sel + '\n\n' + func('Check-Procs'),
 '70-eventos.ps1': hdr('Modulo 70 - Eventos: cableado de controles + timer',
    '# Solo asigna handlers. La logica vive en 50/55/60/65.\n'
    '# Crea $timer (2000 ms -> Check-Procs) y el handler Shown.\n')
    + L(800, 813) + '\n\n' + btnwifi + '\n\n' + L(826, 839) + '\n\n' + L(841, 859)
    + '\n\n' + btnlanzar + '\n\n' + L(897, 920),
 '90-main.ps1': hdr('Modulo 90 - Punto de entrada (unico que ejecuta el arranque)',
    '# Carga ajustes, muestra la ventana (ShowDialog) y registra el cierre.\n')
    + L(922, 939),
}

srcdir = os.path.join(ROOT, 'src')
os.makedirs(srcdir, exist_ok=True)
for name, content in modules.items():
    assert all(ord(c) < 128 for c in content), f'no-ASCII en {name}'
    with open(os.path.join(srcdir, name), 'w', encoding='ascii', newline='\n') as f:
        f.write(content + '\n')
    print(f'{name}: {len(content.splitlines())} lineas')
print('OK: 14 modulos escritos en src/')
