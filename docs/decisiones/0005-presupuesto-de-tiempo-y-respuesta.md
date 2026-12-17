# 0005 - Presupuesto de tiempo y respuesta

Estado: vigente (revisable tras 2-3 usos reales). / Status: current, review after 2-3 real uses.

## Contexto
Hasta ahora el tiempo se trataba caso por caso: topes de 8 s (PC) y 20 s (celular) en tamanos, ventana de
progreso en la copia, y la medicion del arranque en 0004 (~3,0 s hasta la ventana visible). Falta una regla comun
que diga cuanto puede tardar cada cosa y que ve el usuario mientras espera, para decidirlo al escribir la FICHA
y no al probar a mano.

## Tabla de rangos
| Rango | Como lo percibe el usuario | Que exige el proyecto |
|---|---|---|
| hasta 0,1 s | instantaneo | respuesta directa, sin aviso |
| hasta 1 s | nota la espera pero sigue su hilo | no bloquear la GUI; el estado puede mostrarse al terminar |
| hasta 10 s | su atencion empieza a irse | aviso de actividad visible y salida (cancelar o tope) |
| mas de 10 s | abandona o piensa que se colgo | evitar; si es inevitable, progreso con nombre y tiempo, y tope duro |

## Pilar A - Tiempo real (la GUI responde)
- Clic, teclado, cambio de pestana y redibujado de listas responden en el rango de 0,1 s.
- La GUI no hace trabajo largo: lo que pueda pasar de ~1 s (adb, sumas de carpetas, copias) va a un runspace o a un
  proceso aparte, como ya hacen 32b y 68.
- Arranque: tope de ~3 s hasta la ventana visible. 0004 midio ~3,0 s con pwsh y un piso realista de ~1 s;
  pasar claramente de ~3 s reabre 0004.

## Pilar B - Aviso de actividad (el usuario sabe que algo pasa)
- Toda operacion que pueda pasar de ~1 s muestra que esta trabajando: texto en la barra de estado, cursor de espera
  o la ventana de progreso de 69. Una espera sin aviso cuenta como fallo, aunque termine bien.
- Si puede pasar de ~10 s: progreso con nombre y tiempo, y una salida (cancelar o tope; los topes de 8 s y 20 s ya
  cumplen esto en tamanos).
- El aviso no cambia lo visible por su cuenta: un control nuevo o que cambie de lugar sigue pasando por AGENTS 4.

## Gatillos
1. La FICHA lleva la linea `Tiempo:` (instantaneo | corto | largo con async y aviso). Si la funcion es larga y la
   ficha no trae async y aviso, el veredicto es 'viable con cambios'.
2. Si el tiempo no se puede estimar leyendo el contrato (adb, Android, WinForms), es incertidumbre: spike (AGENTS 2b).
3. Una funcion que alargue el arranque de forma notable se anota al cerrar la tarea; si el arranque pasa claramente
   de ~3 s, se reabre 0004.

## Limites
- Es un criterio de diseno, no un SLA ni una prueba automatica: no hay numero que `verificar.bat` pueda fallar.
- Las cifras (0,1 / 1 / 10 s) son los rangos habituales de percepcion; el ~3 s de arranque es medicion propia (0004).
- El tiempo de pwsh (~810 ms, fuera de `src/`) no entra en el presupuesto de los modulos.
- No toca `src/` ni el lanzador. La splash de arranque sera una FICHA aparte, con spike si toca el lanzador.

## English summary
Time budget rule: 0.1 s feels instant, 1 s keeps the user's flow, 10 s is the attention limit. Pillar A: the GUI
stays responsive (long work runs in a runspace or separate process; startup target ~3 s to a visible window, per 0004).
Pillar B: any wait over ~1 s shows activity, and over ~10 s shows progress plus a way out. The FICHA gets a `Tiempo:`
line. A design criterion, not an automated check; a startup splash is a separate FICHA.
