# 0003 - Spike primero: probar en pequeno antes de tocar el proyecto

Estado: vigente (revisable tras 2-3 usos reales). / Status: current, review after 2-3 real uses.

## Contexto
Con el proyecto ya maduro (modulos, contratos, pruebas), experimentar directamente en `src/` es caro
y arriesgado. Un patron observado: una solucion falla, la siguiente cuesta mas, y asi sucesivamente,
todo dentro del codigo real (mas costo y mas riesgo en cada intento, con riesgo de bucle sin salida).
Ademas, el veredicto "viable" de la FICHA salia solo de leer contratos y guardas, no de probar nada.

## Decision
Se adopta el spike (XP/Scrum): una prueba pequena, barata y desechable que responde UNA pregunta de
si/no fuera de `src/`. Analogia: protoboard antes de soldar. Regla completa en AGENTS.md, seccion 2b.
- Gatillos: preventivo (la FICHA marca incertidumbre tecnica), reactivo (una solucion falla una vez
  en `src/`: prohibida la segunda hasta tener un spike) y de escalada (la propuesta nueva cuesta mas
  que la anterior).
- El spike vive en `tools/spikes/<tema>.ps1` (<80 lineas, sin importar `src/`, fuera de build y dist),
  esta en `.gitignore` y se borra al cerrar la tarea. Resultado: pasa | falla | pasa con adaptaciones.
- Si pasa, se reescribe limpio en `src/` con contrato y prueba (no se copia el codigo del spike).
  Si falla, se descarta y se anota aqui por que, para no repetirlo.
- No aplica a tareas triviales ni cuando basta leer el contrato.

## Consecuencias
- Un paso mas de costo pequeno ANTES de la tarea, a cambio de evitar la espiral de intentos caros.
- `auditar.ps1` no cambia: solo revisa `src/` y los archivos directos de `tools/` y `tests/`.
- Es una hipotesis de trabajo: si nunca se activa o estorba, se ajusta o se quita.

## English summary
Before touching `src/` on an uncertain task, run a small disposable spike (one yes/no question, one
file under `tools/spikes/`, gitignored, deleted when the task closes). Triggers: flagged uncertainty,
one failed fix in `src/`, or cost escalation. Passing spikes are rewritten cleanly with contract and
tests; failed ones are recorded here. Full rule: AGENTS.md section 2b.
