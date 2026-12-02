# pruebas-equivalencia.ps1 - Conservacion de API y datos contra el original (AST).
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.

# --- Conservacion de API y datos tras evolucionar (AST) ---
function Get-AssignText($ast, [string]$name) {
    $a = $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.AssignmentStatementAst] -and $args[0].Left.Extent.Text -eq $name }, $true) | Select-Object -First 1
    if ($a) { return $a.Extent.Text } else { return '' }
}
$origPath = Join-Path $Root 'original/scrcpy_wifi.ps1'
$distPath = Join-Path $Root 'dist/scrcpy_wifi.ps1'
if ((Test-Path $origPath) -and (Test-Path $distPath)) {
    $astO = [System.Management.Automation.Language.Parser]::ParseFile($origPath, [ref]$null, [ref]$null)
    $astD = [System.Management.Automation.Language.Parser]::ParseFile($distPath, [ref]$null, [ref]$null)
    $fnO = @{}; $fnD = @{}
    foreach ($f in $astO.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) { $fnO[$f.Name] = $f.Extent.Text }
    foreach ($f in $astD.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) { $fnD[$f.Name] = $f.Extent.Text }

    Check 'Equivalencia: todas las funciones del original siguen presentes' {
        @($fnO.Keys | Where-Object { -not $fnD.ContainsKey($_) }).Count -eq 0
    }
    Check 'Equivalencia: datos $opts identicos al original' {
        (Get-AssignText $astO '$opts') -eq (Get-AssignText $astD '$opts')
    }
    Check 'Equivalencia: datos $ayudaSrc identicos al original' {
        (Get-AssignText $astO '$ayudaSrc') -eq (Get-AssignText $astD '$ayudaSrc')
    }
    Check 'Dist: las 2 llamadas a Conectar-Lista pasan el callback Set-Estado' {
        $t = Get-Content -Raw $distPath
        ([regex]::Matches($t, 'Conectar-Lista [^\r\n]*Set-Estado')).Count -eq 2
    }
    Check 'Dist: el handler Lanzar delega en Start-ScrcpySel' {
        (Get-Content -Raw $distPath) -match 'Start-ScrcpySel \$sel'
    }
} else {
    Write-Host 'AVISO: no se encontro original/ o dist/; se omiten las pruebas de equivalencia.' -ForegroundColor Yellow
}
