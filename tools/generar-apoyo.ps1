#Requires -Version 7.0
# generar-apoyo.ps1 - Genera el bloque de canales del README, APOYO.md y .github/FUNDING.yml desde apoyo/canales.psd1 (fuente unica).
# Sin parametros: regenera (idempotente). Encender/apagar: -Canal <id> -Estado inactivo|en-verificacion|activo [-Verificado AAAA-MM-DD].
# 'activo' exige Verificado o una Excepcion en el registro. Si algo no cumple, sale con 1 y no escribe nada.
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot),
    [string]$Canal,
    [ValidateSet('inactivo','en-verificacion','activo')][string]$Estado,
    [string]$Verificado
)
$ErrorActionPreference = 'Stop'
function Fail([string]$m) { Write-Host ('ERROR ' + $m) -ForegroundColor Red; exit 1 }
$utf8 = [System.Text.UTF8Encoding]::new($false)
$regPath = Join-Path $Root 'apoyo/canales.psd1'
$readmePath = Join-Path $Root 'README.md'
$fundPath = Join-Path $Root '.github/FUNDING.yml'
$apoyoPath = Join-Path $Root 'APOYO.md'
foreach ($p in $regPath, $readmePath) { if (-not (Test-Path -LiteralPath $p)) { Fail ('falta ' + $p) } }
if ([bool]$Canal -ne [bool]$Estado) { Fail 'usa -Canal y -Estado juntos' }

$regText = [IO.File]::ReadAllText($regPath)
if ($Canal) {
    $pat = "(Id\s*=\s*'" + [regex]::Escape($Canal) + "'\s*;\s*Estado\s*=\s*')[^']*('\s*;\s*Verificado\s*=\s*')([^']*)(')"
    if ($regText -notmatch $pat) { Fail ('canal no encontrado: ' + $Canal) }
    $regText = [regex]::Replace($regText, $pat, {
        param($m)
        $ver = ''
        if ($Estado -eq 'activo') { $ver = if ($Verificado) { $Verificado } else { $m.Groups[3].Value } }
        $m.Groups[1].Value + $Estado + $m.Groups[2].Value + $ver + $m.Groups[4].Value })
}
$tmpReg = Join-Path ([IO.Path]::GetTempPath()) ('apoyo_' + [guid]::NewGuid().ToString('N') + '.psd1')
try {
    [IO.File]::WriteAllText($tmpReg, $regText, $utf8)
    $cfg = Import-PowerShellDataFile -LiteralPath $tmpReg
} catch { Fail ('registro ilegible: ' + $_.Exception.Message) }
finally { Remove-Item -LiteralPath $tmpReg -Force -ErrorAction SilentlyContinue }

$pg = $cfg.Pagina
if (-not $pg -or -not $pg.Es -or -not $pg.En -or -not $pg.Mas -or -not $pg.Volver) { Fail 'registro sin Pagina (Es, En, Mas, Volver)' }
$vistos = @{}
foreach ($c in $cfg.Canales) {
    $id = $c.Id
    if ($vistos.ContainsKey($id)) { Fail ('id repetido: ' + $id) }
    $vistos[$id] = 1
    if ($c.Estado -notin 'inactivo','en-verificacion','activo') { Fail ($id + ': estado invalido') }
    if ($c.Estado -eq 'inactivo') { continue }
    if (-not $c.Nombre -or -not $c.Es -or -not $c.En) { Fail ($id + ': faltan Nombre, Es o En') }
    if (-not $c.Url -and -not $c.Llave) { Fail ($id + ': sin Url ni Llave; completalos antes de publicar') }
    if ($c.Estado -eq 'activo' -and $c.Verificado -notmatch '^\d{4}-\d{2}-\d{2}$' -and -not $c.Excepcion) {
        Fail ($id + ": 'activo' exige -Verificado AAAA-MM-DD (fecha de la prueba real) o una Excepcion en el registro")
    }
}

$lin = [System.Collections.Generic.List[string]]::new()
foreach ($c in $cfg.Canales) {
    if ($c.Estado -eq 'inactivo') { continue }
    $nom = if ($c.Url) { '[' + $c.Nombre + '](' + $c.Url + ')' } else { '**' + $c.Nombre + '**' }
    $llave = if ($c.Llave) { ' - Llave / Key: `' + $c.Llave + '`' } else { '' }
    $lin.Add('- ' + $nom + $llave + ' - ' + $c.Es + ' / ' + $c.En)
    if ($c.Estado -eq 'en-verificacion') {
        $lin.Add('  > [!WARNING]')
        $lin.Add('  > **ES:** ' + $cfg.AvisoVerificacion.Es)
        $lin.Add('  >')
        $lin.Add('  > **EN:** ' + $cfg.AvisoVerificacion.En)
    }
}
if ($lin.Count -eq 0) { $lin.Add('_Sin canales de apoyo por ahora / No support channels for now._') }
if ($lin.Count -gt 0 -and $lin[0] -notlike '_Sin*') { $lin.Add(''); $lin.Add($pg.Mas + ': [APOYO.md](APOYO.md)') }
$bloque = $lin -join "`n"

# APOYO.md: pagina completa por canal (a donde apunta el boton Sponsor de FUNDING.yml).
$ap = [System.Collections.Generic.List[string]]::new()
$ap.Add('<!-- Generado por tools/generar-apoyo.ps1 desde apoyo/canales.psd1; no editar a mano. -->')
$ap.Add('# Apoyo / Support'); $ap.Add('')
$ap.Add('**ES:** ' + $pg.Es); $ap.Add('')
$ap.Add('**EN:** ' + $pg.En); $ap.Add('')
foreach ($c in $cfg.Canales) {
    if ($c.Estado -eq 'inactivo') { continue }
    $ap.Add('## ' + $c.Nombre); $ap.Add('')
    $ap.Add('**ES:** ' + $c.Es); $ap.Add('')
    $ap.Add('**EN:** ' + $c.En); $ap.Add('')
    if ($c.Url) { $ap.Add('[' + $c.Url + '](' + $c.Url + ')'); $ap.Add('') }
    if ($c.Llave) {
        $ap.Add('<details>'); $ap.Add('<summary>Llave / Key</summary>'); $ap.Add('')
        $ap.Add('`' + $c.Llave + '`'); $ap.Add(''); $ap.Add('</details>'); $ap.Add('')
    }
    if ($c.Estado -eq 'en-verificacion') {
        $ap.Add('> [!WARNING]')
        $ap.Add('> **ES:** ' + $cfg.AvisoVerificacion.Es)
        $ap.Add('>')
        $ap.Add('> **EN:** ' + $cfg.AvisoVerificacion.En)
        $ap.Add('')
    }
}
$ap.Add('[' + $pg.Volver + '](README.md)')
$apoyoNuevo = ($ap -join "`n") + "`n"

$readme = [IO.File]::ReadAllText($readmePath)
$patM = '(?s)(<!-- apoyo:inicio[^>]*-->\r?\n).*?(\r?\n<!-- apoyo:fin -->)'
if ($readme -notmatch $patM) { Fail 'README.md sin los marcadores <!-- apoyo:inicio ... --> y <!-- apoyo:fin -->' }
$readmeNuevo = [regex]::Replace($readme, $patM, { param($m) $m.Groups[1].Value + $bloque + $m.Groups[2].Value })

$fund = @{}; $custom = @()
foreach ($c in $cfg.Canales) {
    if ($c.Estado -ne 'activo' -or -not $c.Funding) { continue }
    foreach ($k in $c.Funding.Keys) { if ($k -eq 'custom') { $custom += $c.Funding[$k] } else { $fund[$k] = $c.Funding[$k] } }
}
if ($custom.Count -gt 4) { Fail 'FUNDING.yml admite hasta 4 URL personalizadas' }
$y = [System.Collections.Generic.List[string]]::new()
$y.Add('# Generado por tools/generar-apoyo.ps1 desde apoyo/canales.psd1; no editar a mano. Solo canales activos (verificados).')
foreach ($k in ($fund.Keys | Sort-Object)) { $y.Add($k + ': ' + $fund[$k]) }
if ($custom.Count) { $y.Add('custom: [' + (($custom | ForEach-Object { '"' + $_ + '"' }) -join ', ') + ']') }
$fundNuevo = ($y -join "`n") + "`n"

function Write-Si([string]$ruta, [string]$txt) {
    if ((Test-Path -LiteralPath $ruta) -and ([IO.File]::ReadAllText($ruta) -ceq $txt)) { return }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $ruta) | Out-Null
    [IO.File]::WriteAllText($ruta, $txt, $utf8)
}
if ($Canal) { Write-Si $regPath $regText }
Write-Si $readmePath $readmeNuevo
Write-Si $apoyoPath $apoyoNuevo
Write-Si $fundPath $fundNuevo
Write-Host ('Apoyo: ' + (($cfg.Canales | ForEach-Object { $_.Id + '=' + $_.Estado }) -join ', ')) -ForegroundColor Green
exit 0
