# 0001 - Lanzar scrcpy mediante cmd.exe

Estado: reemplazada por [0002](0002-lanzar-scrcpy-directo.md). / Status: superseded by 0002.

## Contexto
`src/65-sesiones.ps1` lanza cada scrcpy con `Start-Process -FilePath 'cmd.exe'` y un
argumento `/c ...`. Con logs activos agrega `>> "<log>" 2>&1`; sin logs agrega `|| pause`
para que la ventana no se cierre si scrcpy falla.

## Decision
Se mantiene `cmd.exe`: la redireccion al log y `|| pause` son operadores de shell, y el
comando se arma como una sola cadena. Es el comportamiento heredado y probado del original.

## Consecuencias
- `Argumentos extra` y los perfiles se concatenan en una cadena que interpreta `cmd.exe`.
  Por eso los perfiles rechazan ejecutables y operadores de shell, pero no son un sandbox.
- No pegar argumentos de origen no confiable.
- Alternativa futura, como tarea separada y con pruebas: `ProcessStartInfo.ArgumentList`
  (sin shell) y redirigir la salida desde PowerShell. Ver `ARQUITECTURA.md`.

## English summary
The launcher starts scrcpy through `cmd.exe` because log redirection and `|| pause` are
shell operators. Extra arguments end up in a string parsed by the shell, so profiles
filter executables and shell operators, but this is not a sandbox. Moving to
`ProcessStartInfo.ArgumentList` is a separate future task.
