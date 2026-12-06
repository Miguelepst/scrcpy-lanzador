# Prueba de tools/auditar.ps1 (regla README): caso normal y error. Salida 1 si algo falla.
$ErrorActionPreference = 'Stop'
$audit = Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\auditar.ps1'
$dir = Join-Path ([IO.Path]::GetTempPath()) ("auditar_" + [guid]::NewGuid().ToString('N'))
$fallos = 0
function Check($ok, $msg) { if ($ok) { "OK    $msg" } else { "FALLO $msg"; $script:fallos++ } }
try {
    foreach ($d in 'src','dist','tools','tests') { New-Item -ItemType Directory -Path (Join-Path $dir $d) | Out-Null }
    [IO.File]::WriteAllText((Join-Path $dir 'src\00-inicio.ps1'), "# modulo`n")
    [IO.File]::WriteAllText((Join-Path $dir 'CONTRATOS.md'), "00-inicio.ps1`n")
    [IO.File]::WriteAllText((Join-Path $dir 'dist\scrcpy_wifi.ps1'), "# dist`n")
    (Get-Item (Join-Path $dir 'dist\scrcpy_wifi.ps1')).LastWriteTime = (Get-Date).AddMinutes(5)
    [IO.File]::WriteAllText((Join-Path $dir 'tools\uno.ps1'), "# x`n")
    [IO.File]::WriteAllText((Join-Path $dir 'README.md'), "uno.ps1`n")
    [IO.File]::WriteAllText((Join-Path $dir '.proyecto'), "demo`n")
    $out = & pwsh -NoProfile -File $audit -Root $dir *>&1 | Out-String
    Check ($LASTEXITCODE -eq 0) 'normal: todo documentado pasa'
    [IO.File]::WriteAllText((Join-Path $dir 'tools\sin-doc.ps1'), "# y`n")
    $out = & pwsh -NoProfile -File $audit -Root $dir *>&1 | Out-String
    Check ($LASTEXITCODE -eq 1) 'error: archivo sin documentar falla'
    Check ($out -match 'tools/sin-doc.ps1: no aparece en README.md') 'error: el mensaje nombra el archivo'
    Remove-Item -LiteralPath (Join-Path $dir 'tools\sin-doc.ps1')
    [IO.File]::WriteAllText((Join-Path $dir 'HANDOFF.md'), "# HANDOFF otro`n")
    $out = & pwsh -NoProfile -File $audit -Root $dir *>&1 | Out-String
    Check (($LASTEXITCODE -eq 1) -and ($out -match "pertenece a 'otro'")) 'identidad: HANDOFF de otro proyecto hace fallar la auditoria'
} finally { Remove-Item -LiteralPath $dir -Recurse -Force }
if ($fallos) { "FALLARON $fallos"; exit 1 }
'auditar: todo OK'
