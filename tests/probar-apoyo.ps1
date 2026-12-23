# Prueba de tools/generar-apoyo.ps1: estados, aviso, FUNDING.yml, compuerta de 'activo', idempotencia y registro real. Salida 1 si algo falla.
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot -Parent
$script = Join-Path $raiz 'tools\generar-apoyo.ps1'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('apoyo_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path (Join-Path $tmp 'apoyo'), (Join-Path $tmp '.github') | Out-Null
$fallos = 0
function Check($ok, $msg) { if ($ok) { "OK    $msg" } else { "FALLO $msg"; $script:fallos++ } }
function Run([hashtable]$p = @{}, [string]$r = $tmp) { $global:LASTEXITCODE = 0; & $script -Root $r @p *>&1 | Out-Null; return $LASTEXITCODE }
function Leer([string]$f) { [IO.File]::ReadAllText((Join-Path $tmp $f)) }
$plantilla = "# T`ntexto previo`n<!-- apoyo:inicio (generado) -->`nviejo`n<!-- apoyo:fin -->`ntexto posterior`n"
$reg = @"
@{
    Version = 1
    AvisoVerificacion = @{ Es = 'AVISO-ES'; En = 'AVISO-EN' }
    Pagina = @{ Es = 'PAG-ES'; En = 'PAG-EN'; Mas = 'MAS-INFO'; Volver = 'VOLVER' }
    Canales = @(
        @{
            Id = 'a'; Estado = 'activo'; Verificado = ''
            Excepcion = 'x'
            Nombre = 'Alfa'; Url = 'https://example.org/a'; Es = 'es a'; En = 'en a'
            Funding = @{ ko_fi = 'alfa' }
        }
        @{
            Id = 'b'; Estado = 'inactivo'; Verificado = ''
            Nombre = 'Beta'; Llave = 'llave-b'; Es = 'es b'; En = 'en b'
        }
        @{
            Id = 'c'; Estado = 'inactivo'; Verificado = ''
            Nombre = 'Gamma'; Es = 'es c'; En = 'en c'
        }
    )
}
"@
try {
    [IO.File]::WriteAllText((Join-Path $tmp 'README.md'), $plantilla)
    [IO.File]::WriteAllText((Join-Path $tmp 'apoyo\canales.psd1'), $reg)
    Check ((Run) -eq 0) 'normal: regenerar sin parametros sale 0'
    $r = Leer 'README.md'
    Check ($r -match '\[Alfa\]\(https://example.org/a\) - en a / es a') 'normal: el canal activo aparece con enlace y texto EN/ES'
    Check ($r -notmatch 'Beta' -and $r -notmatch 'viejo') 'normal: el inactivo no aparece y el bloque viejo se reemplaza'
    Check ($r -match 'texto previo' -and $r -match 'texto posterior') 'normal: el texto fuera de los marcadores queda intacto'
    Check ((Leer '.github\FUNDING.yml') -match 'ko_fi: alfa') 'normal: FUNDING.yml lista el canal activo'
    $a = Leer 'APOYO.md'
    Check ($a -match '# Support / Apoyo' -and $a -match 'PAG-ES' -and $a -match '## Alfa' -and $a -match 'https://example.org/a') 'pagina: APOYO.md lista el canal activo con su enlace'
    Check ($a -cmatch '(?s)PAG-EN.*PAG-ES' -and $a -cmatch '(?s)en a.*es a') 'orden: APOYO.md pone ingles antes que espanol'
    Check ($a -notmatch 'Beta' -and $a -match '\[VOLVER\]\(README.md\)') 'pagina: el inactivo no aparece y vuelve al README'
    Check ($r -match 'MAS-INFO: \[APOYO.md\]\(APOYO.md\)') 'pagina: el README enlaza a APOYO.md'
    $h1 = $r + (Leer '.github\FUNDING.yml') + $a; Run | Out-Null
    Check (((Leer 'README.md') + (Leer '.github\FUNDING.yml') + (Leer 'APOYO.md')) -ceq $h1) 'idempotente: correr dos veces no cambia nada'
    $fund0 = Leer '.github\FUNDING.yml'
    Check ((Run @{ Canal = 'b'; Estado = 'en-verificacion' }) -eq 0) 'verificacion: b pasa a en-verificacion'
    $r = Leer 'README.md'
    Check ($r -match 'Key / Llave: `llave-b`' -and $r -match '\[!WARNING\]' -and $r -cmatch '(?s)AVISO-EN.*AVISO-ES') 'verificacion: sale con llave y aviso estandar EN/ES'
    Check ((Leer '.github\FUNDING.yml') -ceq $fund0) 'verificacion: FUNDING.yml no incluye canales sin verificar'
    $a = Leer 'APOYO.md'
    Check ($a -match '<details>' -and $a -match '`llave-b`' -and $a -match '\[!WARNING\]' -and $a -cmatch '(?s)AVISO-EN.*AVISO-ES') 'pagina: la llave va en <details> con el aviso estandar'
    $antes = (Leer 'README.md') + (Leer 'apoyo\canales.psd1')
    Check ((Run @{ Canal = 'b'; Estado = 'activo' }) -eq 1) "compuerta: 'activo' sin Verificado ni Excepcion falla"
    Check (((Leer 'README.md') + (Leer 'apoyo\canales.psd1')) -ceq $antes) 'compuerta: al fallar no escribe nada'
    Check ((Run @{ Canal = 'b'; Estado = 'activo'; Verificado = '2026-12-20' }) -eq 0) "compuerta: 'activo' con fecha pasa"
    Check ((Leer 'apoyo\canales.psd1') -match "Estado = 'activo'; Verificado = '2026-12-20'") 'compuerta: la fecha queda en el registro'
    Check ((Leer 'README.md') -notmatch 'AVISO-ES') 'activo: ya no lleva aviso'
    Check ((Run @{ Canal = 'b'; Estado = 'inactivo' }) -eq 0 -and (Leer 'README.md') -notmatch 'Beta') 'apagar: inactivo lo quita del README'
    Check ((Leer 'apoyo\canales.psd1') -match "Id = 'b'; Estado = 'inactivo'; Verificado = ''") 'apagar: borra la fecha de verificacion'
    Check ((Run @{ Canal = 'c'; Estado = 'en-verificacion' }) -eq 1) 'error: canal sin Url ni Llave no se publica'
    Check ((Run @{ Canal = 'zz'; Estado = 'activo' }) -eq 1) 'error: canal inexistente'
    Check ((Run @{ Canal = 'a' }) -eq 1) 'error: -Canal sin -Estado'
    [IO.File]::WriteAllText((Join-Path $tmp 'README.md'), "# T`nsin marcadores`n")
    Check ((Run) -eq 1) 'error: README sin marcadores'
    [IO.File]::WriteAllText((Join-Path $tmp 'README.md'), $plantilla)
    [IO.File]::WriteAllText((Join-Path $tmp 'apoyo\canales.psd1'), ($reg -replace 'Pagina = @\{[^}]*\}', ''))
    Check ((Run) -eq 1) 'error: registro sin Pagina'
    # Registro y README reales: el generador debe poder correr sobre ellos sin errores (copia temporal).
    $real = Join-Path $tmp 'real'
    New-Item -ItemType Directory -Path (Join-Path $real 'apoyo') | Out-Null
    Copy-Item (Join-Path $raiz 'README.md') $real
    Copy-Item (Join-Path $raiz 'apoyo\canales.psd1') (Join-Path $real 'apoyo')
    Check ((Run @{} $real) -eq 0 -and (Test-Path (Join-Path $real 'APOYO.md'))) 'real: apoyo/canales.psd1 y los marcadores del README son validos y generan APOYO.md'
} finally { Remove-Item -LiteralPath $tmp -Recurse -Force }
if ($fallos) { "FALLARON $fallos"; exit 1 }
'generar-apoyo: todo OK'
