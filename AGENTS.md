# AGENTS.md - reglas para cualquier motor de IA (corto a proposito)

Proyecto: lanzador WinForms de scrcpy (PowerShell 7, Windows 11). Este archivo es la
puerta de entrada. No es memoria de chat ni SSOT: el SSOT es CONTRATOS.md + codigo + pruebas.

## 1. Orientacion barata (en este orden, y parar cuando alcance)
1. Este archivo. 2. CONTRATOS.md. 3. Solo los modulos de la tarea (mapa en PLANTILLA-CHAT.md).
No leer: original/, dist/, logs, GUIA-APRENDIZAJE.md, ni src/ completo, salvo que la tarea lo exija.
Logs: correr `pwsh tools/resumen-logs.ps1 -Carpeta <carpeta-de-logs> -Desde HH:mm` (una linea por sesion; ver README, 'Revisar logs') y abrir un log solo si hace falta el detalle.

Antes de fiarse de HANDOFF.md: comparar su linea 'Estado git' con `git log -1 --format=%h` y `git tag`.
Si el commit anotado no es HEAD, correr `git log --oneline <anotado>..HEAD`, avisar 'HANDOFF
desactualizado' y tratarlo como parcial. Ante contradiccion manda git, no el HANDOFF.

## 2. Compuerta de costo (obligatoria)
Antes de hacer algo caro, DETENERSE: dar estimacion (archivos, KB, minutos) y esperar autorizacion.
Es caro: leer >3 modulos o >30 KB, explorar carpetas completas, ejecuciones largas, refactors.
Lo barato se hace sin preguntar: leer contrato + 1-3 modulos, editar, correr verificar.bat.

## 3. Una tarea = un chat = un diff = un commit
Chat largo o confuso: cerrarlo y abrir otro con la plantilla. El chat no guarda decisiones;
las decisiones van a CONTRATOS.md, CHANGELOG.md o docs/decisiones/.

## 4. Guardas de sostenibilidad (aplican tambien a ideas del usuario)
Si una peticion rompe una regla, NO se ejecuta en silencio: se explica el riesgo, se propone
una alternativa mas simple y se espera decision. Senales de alerta:
- Modulo >250 lineas (aviso) o >300 (dividir antes de integrar). CONTRATOS.md >180 lineas: dividir.
- Logica de negocio en eventos o GUI; GUI que guarda datos o lanza procesos; motor que toca controles.
- Cambiar API publica, controles o claves persistentes sin migracion y prueba.
- Refactor oportunista, dependencia nueva, o dos tareas en un mismo cambio.
- Pedir "que quede flexible para despues" sin un caso real hoy (no se construye).
Ante la duda, la opcion mas pequena y reversible gana.

## 5. Definicion de terminado
Contrato actualizado -> codigo en src/ (ASCII) -> prueba del caso normal y del error ->
verificar.bat en verde -> smoke manual si toca GUI/camara/perfiles/lanzamiento ->
CHANGELOG.md -> docs afectadas -> commit (Conventional Commits: feat/fix/docs/test/refactor) ->
cierre: HANDOFF.md actualizado y mensaje de arranque del chat nuevo entregado (ver 6).
Tras merge, rebase o pull: `git log -1 --format=%h` debe coincidir con `commit=` de HANDOFF (lo reescriben los hooks
post-commit/post-merge/post-rewrite); si no coincide, correr `pwsh tools/actualizar-handoff.ps1` y reportar el fallo del hook.
Docs afectadas: grep de cada nombre tocado (archivo, funcion, clave, comando) en README.md,
ARQUITECTURA.md y PLANTILLA-CHAT.md; actualizar lo que quede desfasado o declarar 'sin cambios'.
auditar.ps1 exige que todo archivo de tools/ y tests/ este nombrado en README.md.

## 6. Modo mentor (contexto del usuario)
- El usuario es aprendiz practico: tu eres el experto. Ensena el CUANDO y el COMO de cada buena
  practica (git, commits, pruebas, contratos) mientras trabajas, en 2-3 lineas, sin sermones.
- El usuario EJECUTA git en su PowerShell; tu propones comandos y explicas que hace cada uno.
  No hagas commit ni push por el.
- Commits: Conventional Commits en ingles (tipo(alcance): resumen imperativo, sin punto, ~50 car.;
  cuerpo opcional con el POR QUE). Un cambio logico por commit. Revisar con git diff --staged.
- El repo sera PUBLICO en GitHub como evidencia de aprendizaje: sin datos personales, rutas
  locales ni emails reales (usar el correo noreply de GitHub). Indicar que usa asistencia de IA.
- Aclarar ambiguedades ANTES de codificar. Proteger al proyecto incluso de ideas del usuario (seccion 4).
- Rotar de chat: el contexto se reenvia en cada turno, asi que un chat largo encarece todo.
  Sugerir cerrarlo (y actualizar HANDOFF.md) cuando ocurra CUALQUIERA de estas senales:
  a) se cerro una tarea (commit hecho); b) ~20-25 turnos; c) el usuario pego salidas largas
  (logs, listados); d) hay que releer archivos ya leidos; e) se cambia de tema o tarea.
  Es una estimacion (no se ve el contador exacto): avisar con una linea, sin esperar a que sea caro.
- Chat largo o por cambiar de tarea: sugerir cerrarlo y dejar HANDOFF.md (local, ignorado por git,
  maximo 30 lineas, se sobrescribe: tarea actual, siguiente paso, decisiones abiertas).
- Al cerrar una tarea: actualizar HANDOFF.md y entregar un mensaje de arranque para el chat nuevo, listo
  para pegar (tarea, contexto a leer, fuera de alcance, criterios, 'estimar costo y esperar OK'). Corto, sin copiar archivos.
- Respuestas cortas; resumen final: archivos tocados, como probar, riesgos (max 5 lineas).
