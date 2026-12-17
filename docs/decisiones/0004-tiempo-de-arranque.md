# 0004 - Tiempo de arranque: medido, un cambio y el resto descartado

Estado: vigente. / Status: current.

## Contexto
La app tardaba ~3,2 s desde que nace pwsh hasta la ventana visible (HANDOFF: modulos cargados a ~2,2 s).
Hipotesis sin medir: los 2 `Add-Type` (37 y 53) compilan C#. Se midio con lineas `[DIAG]` (cronometro desde 00;
3 corridas, la primera en frio se descarta; ya quitadas de src/).

## Medicion (promedio en caliente, ms, desde 00 salvo pwsh)
| Tramo | ms |
|---|---|
| pwsh arranca -> llega a 00 (fuera de src/, lanzador) | ~810 |
| 00 (WinForms + Drawing) | ~185 |
| GUI principal, modulos 40-47 | ~560 |
| Add-Type de 53 (tema) | ~220 |
| Definir modulos 54-72 | ~225 |
| Initialize-PerfilesUI | ~150 |
| Apply-Tema | ~265 |
| --version y Clear-TempAbrir | ~60 + ~60 |
| Hasta ventana visible (Shown) | ~2150 desde 00 (~3,0 s con pwsh) |

El primer Add-Type de la sesion paga el arranque del compilador: al quitar el de 37, el de 53 subio de ~100 a ~220 ms.
Los Add-Type pesaban ~350 ms (~11%), no la mayor parte.

## Decision
- Hecho: el Add-Type de 37 (ScrollWin32) se compila al primer uso (`Initialize-ScrollWin32`, al hacer Shift + rueda).
  Ganancia neta ~200 ms (ventana visible: ~2375 -> ~2155 ms desde 00). No se nota a simple vista.
- Descartado por costo/beneficio y alcance (la tarea excluia lanzador, tema y FTP): aplazar el Add-Type de 53 (tema),
  Apply-Tema, pestana FTP perezosa, el arranque de pwsh (lanzador).
- Candidatos baratos NO hechos (~270 ms entre todos): aplazar `--version` y `Clear-TempAbrir` a despues de Shown (~120 ms,
  riesgo bajo), perfiles perezosos (~150 ms, riesgo medio), `SuspendLayout` en 40-47 (sin medir).
- Piso realista: ~1 s (pwsh ~810 + WinForms ~125 + pintar). Reabrir solo si el arranque pasa claramente de ~3 s.

## English summary
Startup measured with temporary [DIAG] lines: ~3.2 s from pwsh start to visible window, of which ~810 ms is pwsh itself.
The ScrollWin32 Add-Type is now compiled on first use (net ~200 ms; the first Add-Type pays the compiler warm-up, which moved to 53).
The rest is out of scope or too small to notice; remaining cheap candidates are listed above.
