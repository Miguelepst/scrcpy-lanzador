# ============================================================
# Modulo 00 - Inicio: entorno, rutas, estado global (ESTABLE)
# Sin funciones. Crea $ScriptDir, $IniFile, $LogDir, $ToolLog, $Port,
# $Adb, $ScrcpyExe y las variables $script: de estado. Debe ir primero.
# ============================================================
# scrcpy_wifi.ps1  (multi-dispositivo, audio, logs)
# - Lista todos los celulares que adb ve (USB y WiFi).
# - Conecta por WiFi los celulares USB, desconecta los que ya no quieras.
# - Muestra un reporte por celular y lanza scrcpy en uno o varios a la vez.
# - Guarda logs en la carpeta "logs" (uno por lanzamiento de scrcpy + un registro de la herramienta).
# Copiar scrcpy_wifi.ps1 y scrcpy_wifi.bat (ambos salen de dist/) a la carpeta de scrcpy (donde estan adb.exe y scrcpy.exe) y abrir con scrcpy_wifi.bat
# Nota: solo caracteres ASCII a proposito, para que funcione en cualquier equipo.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# Errores no controlados: se guardan en el log en vez de mostrar el cuadro de .NET
try {
    [System.Windows.Forms.Application]::SetUnhandledExceptionMode([System.Windows.Forms.UnhandledExceptionMode]::CatchException)
    [System.Windows.Forms.Application]::add_ThreadException({
        param($s, $e)
        try { Write-Log ('EXCEPCION: ' + $e.Exception.ToString()) } catch { }
        try { Set-Estado ('Error interno: ' + $e.Exception.Message + ' (ver carpeta logs)') 'err' } catch { }
    })
} catch { }

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $ScriptDir
$IniFile = Join-Path $ScriptDir 'scrcpy_wifi.ini'
$LogDir = Join-Path $ScriptDir 'logs'
if (-not (Test-Path $LogDir)) { try { [void](New-Item -ItemType Directory -Path $LogDir) } catch { } }
$ToolLog = Join-Path $LogDir 'scrcpy_wifi_herramienta.log'
try {
    if ((Test-Path $ToolLog) -and ((Get-Item $ToolLog).Length -gt 1MB)) { Move-Item $ToolLog ($ToolLog + '.old') -Force }
} catch { }

$Port = '5555'
$script:Devs = @()
$script:PendNuevos = @()
$script:PendMsgs = @()
$script:Procs = @()
$script:Ocupado = $false
$script:Llenando = $false
$script:Cargando = $false
$script:LvSig = ''
$script:UltEstado = ''
$script:ReporteInicial = $true

if (Test-Path (Join-Path $ScriptDir 'adb.exe')) { $Adb = Join-Path $ScriptDir 'adb.exe' } else { $Adb = 'adb' }
if (Test-Path (Join-Path $ScriptDir 'scrcpy.exe')) { $ScrcpyExe = Join-Path $ScriptDir 'scrcpy.exe' } else { $ScrcpyExe = 'scrcpy' }
