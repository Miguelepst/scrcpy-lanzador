# 0002 - Lanzar scrcpy directo con Start-Process

Estado: vigente (revisable). Reemplaza a [0001](0001-lanzar-con-cmd-exe.md). / Status: current, supersedes 0001.

## Contexto
`cmd.exe` se usaba por dos operadores de shell: `>> "<log>" 2>&1` (log) y `|| pause` (ver el error
si scrcpy falla). Eso obligaba a armar una cadena que interpretaba el shell, y `|| pause` ocultaba el
codigo de salida real de scrcpy (el que quedaba era el de `pause`).

## Decision
`Get-LanzamientoScrcpy` (src/65) arma los parametros de `Start-Process` y lanza `$ScrcpyExe` directo,
con los argumentos como una sola cadena (no se tokeniza; conserva `--window-title "..."`).
- Con log: `-WindowStyle Hidden` y `-RedirectStandardOutput/-Error` a `<log>.out` y `<log>.err`.
  `Check-Procs` los une al `.log` (despues del encabezado) cuando el proceso termina y los borra.
  Cada celular tiene su propio log y temporales, asi que varios a la vez no se mezclan.
- Sin log: consola visible, como antes. Si falla, el reporte pide activar el log para ver el detalle.

## Consecuencias
- Sin `cmd.exe`, `||` ni `>>`: ya no hay shell que interprete `Argumentos extra` ni perfiles.
  Siguen sin ser un sandbox: scrcpy recibe esos argumentos tal cual.
- `ExitCode` ahora es el de scrcpy (se fija el handle tras `Start-Process`).
- El `.log` recibe la salida al cerrar scrcpy, no en vivo; mientras corre esta en `<log>.out/.err`.
  Stdout y stderr se unen por separado (stderr bajo `--- stderr ---`); se pierde el orden entre ambos.
- Un `.out`/`.err` puede seguir abierto un instante tras salir scrcpy (lo vimos en un smoke real):
  `Join-LogsTemp` solo lo une si puede abrirlo en exclusiva, y `Check-Procs` reintenta ~10 s.
- Si se cierra el lanzador con scrcpy aun abierto, su `.out`/`.err` quedan sin unir (el `.log` solo tiene la cabecera).
- Un fallo sin log ya no deja la consola abierta: el aviso esta en el reporte de la GUI.

## English summary
scrcpy is launched directly with `Start-Process` (no `cmd.exe`, `||` or `>>`). With logging on, output goes
to `<log>.out/.err` and is merged into the `.log` when the process exits; each phone has its own files.
Without logging the console stays visible and a failure points the user to enable the log.
