# 0006 - Splash de arranque dentro de src/

Estado: vigente (confirmar el tiempo real con el smoke del .vbs). / Status: current.

## Contexto
ADR 0005 (pilar B): una espera de ~3 s sin aviso cuenta como fallo. El arranque (0004) tarda ~3,0 s, de los cuales
~810 ms son de pwsh antes de llegar a `src/`.

## Spike (tools/spikes/splash-arranque.ps1, borrado al cerrar)
Ventana WinForms minima, Opacity 0 hasta pintarse, hilo bloqueado 2 s. En caliente: WinForms cargado ~680-725 ms y
splash pintada ~855-896 ms desde que nace pwsh (1a corrida en frio: ~3,1 s, descartada). Sin destello, texto visible
los 2 s y sin 'No responde'. No incluye el tiempo de leer los 169 KB de dist/, asi que el real sera algo mayor.

## Decision
- Splash en `src/38-gui-splash.ps1` (antes de 40-47), texto estatico, sin barra: la GUI esta ocupada y no podria animarla. Colores del tema guardado en el INI (`Get-SplashTema`); sin INI = Claro. Un usuario de tema oscuro no ve nunca una splash clara.
- Se cierra en Shown (70), despues de hacer visible la ventana principal; el catch de 90 tambien la cierra.
- No es 'casi instantanea' (~1 s): es el piso de lo que puede hacerse sin tocar el lanzador.
- Descartado: splash en el lanzador (.vbs/mshta). Mas rapida pero depende de VBScript (ya opcional en Windows) y de un proceso extra.
  Reabrir solo si el smoke mide la splash por encima de ~1,3 s.

## Hallazgo: el dueno de ShowDialog (spike tools/spikes/splash-dueno.ps1, borrado al cerrar)
`ShowDialog()` sin dueno usa la ventana activa, que era la splash. Al cerrarla en Shown, Windows destruia la principal y la app terminaba (sin error visible con el .vbs oculto). Medido: sin dueno (`base`) y con `Owner = $null` (`owner0`) la principal moria a ~1,3-1,4 s; con un dueno oculto (`dummy`) aguanto los 3 s (cierre normal, ~4,4 s en total), en dos tandas. Decision: 38 crea ese dueno oculto y 90 abre con `ShowDialog($dueno)`.

## English summary
Startup splash lives in src/ (module 38), shown before the GUI modules build their controls and closed in Shown.
Spike 2: ShowDialog() adopts the splash as owner, so closing it destroyed the main window; a hidden owner form fixes it. Spike 1: ~0.86-0.90 s after pwsh starts (warm), no flash, stays painted while the thread is busy. Not instant, but it is the
floor without touching the launcher; a launcher-level splash was rejected (VBScript dependency, extra process).
