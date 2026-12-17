# Prueba de build.ps1: copia de los launchers .bat y .vbs a dist/ y aviso de VBScript (caso normal y error). Salida 1 si algo falla.
$ErrorActionPreference = 'Stop'
$build = Join-Path (Split-Path $PSScriptRoot -Parent) 'build.ps1'
$dir = Join-Path ([IO.Path]::GetTempPath()) ("build_" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir | Out-Null
$fallos = 0
function Check($ok, $msg) { if ($ok) { "OK    $msg" } else { "FALLO $msg"; $script:fallos++ } }
try {
    $src = Join-Path $dir 'src'
    New-Item -ItemType Directory -Path $src | Out-Null
    [IO.File]::WriteAllText((Join-Path $src '00-demo.ps1'), "function Get-Demo { 1 }`n")
    $lan = Join-Path $dir 'scrcpy_wifi.bat'
    [IO.File]::WriteAllText($lan, "@echo off`nstart `"`" pwsh.exe -File `"%~dp0scrcpy_wifi.ps1`"`n")   # LF a proposito
    $lanVbs = Join-Path $dir 'scrcpy_wifi.vbs'
    [IO.File]::WriteAllText($lanVbs, "Set sh = CreateObject(`"WScript.Shell`")`nsh.Run `"pwsh.exe`", 0, False`n")   # LF a proposito
    $dllOk = Join-Path $dir 'vbscript.dll'
    [IO.File]::WriteAllText($dllOk, 'x')
    $out = Join-Path $dir 'dist/scrcpy_wifi.ps1'
    $salida = & pwsh -NoProfile -File $build -SrcDir $src -OutFile $out -Launcher $lan -LauncherVbs $lanVbs -VbsDll $dllOk 2>&1 | Out-String
    $bat = Join-Path $dir 'dist/scrcpy_wifi.bat'
    Check (($LASTEXITCODE -eq 0) -and (Test-Path -LiteralPath $out) -and (Test-Path -LiteralPath $bat)) 'normal: genera el .ps1 y el .bat en dist/'
    $b = [IO.File]::ReadAllBytes($bat)
    $txt = [Text.Encoding]::ASCII.GetString($b)
    Check ($txt.EndsWith("`r`n") -and (($txt -split "`r`n").Count -eq 3) -and ($txt -notmatch "(?<!`r)`n")) 'normal: el .bat de dist/ queda con CRLF en todas las lineas'
    Check ($txt -match 'pwsh\.exe') 'normal: el .bat de dist/ llama a pwsh.exe'
    Check ($b.Length -lt 3 -or -not ($b[0] -eq 0xEF -and $b[1] -eq 0xBB)) 'normal: el .bat de dist/ no lleva BOM'
    $vbsDist = Join-Path $dir 'dist/scrcpy_wifi.vbs'
    Check (Test-Path -LiteralPath $vbsDist) 'normal: genera el .vbs en dist/'
    $vt = [IO.File]::ReadAllText($vbsDist)
    Check ($vt.EndsWith("`r`n") -and ($vt -notmatch "(?<!`r)`n")) 'normal: el .vbs de dist/ queda con CRLF en todas las lineas'
    Check ($salida -notmatch 'AVISO') 'normal: con vbscript.dll presente no avisa'
    $out3 = Join-Path $dir 'dist3/scrcpy_wifi.ps1'
    $salida3 = & pwsh -NoProfile -File $build -SrcDir $src -OutFile $out3 -Launcher $lan -LauncherVbs $lanVbs -VbsDll (Join-Path $dir 'no-hay.dll') 2>&1 | Out-String
    Check (($LASTEXITCODE -eq 0) -and ($salida3 -match 'AVISO')) 'normal: sin vbscript.dll el build termina bien y avisa'
    $out2 = Join-Path $dir 'dist2/scrcpy_wifi.ps1'
    & pwsh -NoProfile -File $build -SrcDir $src -OutFile $out2 -Launcher (Join-Path $dir 'no-existe.bat') -LauncherVbs $lanVbs 2>&1 | Out-Null
    Check ($LASTEXITCODE -ne 0) 'error: sin launcher el build falla'
    Check (-not (Test-Path -LiteralPath $out2)) 'error: sin launcher no deja un .ps1 a medias en dist/'
    & pwsh -NoProfile -File $build -SrcDir $src -OutFile $out2 -Launcher $lan -LauncherVbs (Join-Path $dir 'no-existe.vbs') 2>&1 | Out-Null
    Check (($LASTEXITCODE -ne 0) -and -not (Test-Path -LiteralPath $out2)) 'error: sin .vbs el build falla y no deja nada en dist/'
} finally { Remove-Item -LiteralPath $dir -Recurse -Force }
if ($fallos) { "FALLARON $fallos"; exit 1 }
'build: todo OK'
