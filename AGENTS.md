# AGENTS.md - reglas para cualquier motor de IA (corto a proposito)

Proyecto: lanzador WinForms de scrcpy (PowerShell 7, Windows 11). Este archivo es la
puerta de entrada. No es memoria de chat ni SSOT: el SSOT es CONTRATOS.md + codigo + pruebas.

Filosofia: este proyecto esta hecho para que anadir una funcion cueste pocos tokens. Capas con
dependencias de una sola direccion, contrato = indice de firmas, modulos <250 lineas y pruebas
como juez. Si lo respetas, una funcion nueva se estima y se hace leyendo el contrato y 1-3 modulos.

## 1. Orientacion barata (en este orden, y parar cuando alcance)
1. Este archivo. 2. CONTRATOS.md. 3. Solo los modulos de la tarea (mapa en PLANTILLA-CHAT.md).
No leer: original/, dist/, logs, ni src/ completo, salvo que la tarea lo exija.
Notas privadas de proceso (estrategias, apoyo): carpeta local `_privado/` (repo privado, excluida con .git/info/exclude; no existe en un clon nuevo). Entrada: `_privado/estrategias/INDICE.md`; leer solo si la tarea lo pide.
Logs: correr `pwsh tools/resumen-logs.ps1 -Carpeta <carpeta-de-logs> -Desde HH:mm` (una linea por sesion; ver README, 'Revisar logs') y abrir un log solo si hace falta el detalle.

Antes de fiarse de HANDOFF.md: comparar su linea 'Estado git' con `git log -1 --format=%h` y `git tag`.
Si el commit anotado no es HEAD, correr `git log --oneline <anotado>..HEAD`, avisar 'HANDOFF
desactualizado' y tratarlo como parcial. Ante contradiccion manda git, no el HANDOFF.

## 2. Compuerta de costo (obligatoria)
Antes de hacer algo caro, DETENERSE: dar estimacion (archivos, KB, minutos) y esperar autorizacion.
Es caro: leer >3 modulos o >30 KB, explorar carpetas completas, ejecuciones largas, refactors.
Lo barato se hace sin preguntar: leer contrato + 1-3 modulos, editar, correr verificar.bat.

### Receta para una funcion nueva (sin leer codigo)
0. Primer mensaje sin modulos o sin criterios (solo la idea, sin plantilla): lee SOLO HANDOFF, AGENTS y CONTRATOS, corre
   `indice-modulos` (o `wc` sin pwsh) y entrega la FICHA en el formato fijo de PLANTILLA-CHAT.md (incluye veredicto de
   viabilidad y linea Tiempo, ADR 0005). NO edites ni leas mas modulos hasta el OK del usuario; con el OK, la ficha pasa a ser la tarea (Version B).
1. Decide que capas toca (prefijo del modulo): 00-25 base/adb, 30-34 motor/datos (sin GUI), 35-48 layout,
   49-69 y 71-79 orquestacion, 70 eventos, 90 main. Una funcion toca motor + orquestacion + eventos (+ layout si hay control).
2. Lee solo la entrada de CONTRATOS.md de esos modulos; el codigo, solo donde vas a editar (grep de firmas, no el archivo entero).
3. Costo: `pwsh tools/indice-modulos.ps1 -Prefijo 34,68,70` da lineas y KB. Mas de 3 modulos o 30 KB = compuerta.
   Sin pwsh (agente en Linux): `wc -l -c src/34-*.ps1 src/68-*.ps1 src/70-*.ps1` da lo mismo. El usuario puede correr la herramienta y pegar la tabla.
4. Si un modulo queda >250 lineas, la funcion nueva va en un modulo nuevo, no en ese. Modulo nuevo: prefijo libre DENTRO
   del rango de su capa (`ls src/`), nunca en un hueco entre rangos (26-29); si no hay hueco libre, dilo en la ficha.
5. Si la tarea no esta en el mapa de PLANTILLA-CHAT.md, aplica la regla por capas de ese archivo y anade la fila al cerrar.

## 2b. Spike antes de tocar (si la idea puede no funcionar, se prueba fuera de src/)
Analogia: protoboard antes de soldar. Un spike es una prueba pequena y DESECHABLE que responde UNA pregunta de si/no.
Gatillos (cualquiera obliga a parar y proponer el spike; la compuerta de seccion 2 cubre su costo):
1. Preventivo: la FICHA marca 'Incertidumbre: spike necesario' (el veredicto depende de algo no demostrado: adb, Android, WinForms, API externa). Si basta leer el contrato, NO hay spike.
2. Reactivo: una solucion FALLA una vez en src/. Prohibida una segunda propuesta en src/ hasta que un spike aislado demuestre cual funciona.
3. Escalada: la nueva propuesta cuesta mas (modulos, KB, minutos) que la anterior. Avisar 'estamos escalando' y proponer spike.
Reglas del spike:
- Una pregunta, un archivo `tools/spikes/<tema>.ps1` (<80 lineas), sin importar nada de src/ (si necesita una funcion, se copia dentro). Nunca entra a build ni a dist/.
- Resultado: pasa | falla | pasa con adaptaciones. Se anota en la ficha: 'Evidencia: spike <tema>, <resultado>'.
- Pasa: se reescribe limpio en src/ con contrato y prueba normales (el codigo del spike no se copia). Falla: se descarta y se deja una linea en docs/decisiones/ para no repetirlo.
- Al cerrar la tarea se borra el spike (`tools/spikes/` esta en .gitignore; lo que queda es la decision escrita).
- Mentor: explica en 2 lineas por que este caso amerita (o no) un spike.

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
- Estandares primero: no se inventa un formato, convencion ni herramienta propia donde la industria ya tiene estandar (archivos de comunidad de GitHub como FUNDING.yml, avisos `> [!WARNING]`, Conventional Commits, licencia MIT/SPDX, SemVer). Apartarse exige una linea de justificacion en la FICHA y el OK del usuario; el repo es publico y lo no estandar resta confianza.
- Cambio visible de layout (control nuevo, o que cambie de tamano o posicion; ancho de ventana; pestana nueva) que NO este en la ficha o criterios aprobados: se pregunta antes.
Ante la duda, la opcion mas pequena y reversible gana.

## 4b. No esperar lo que no controlas (apuesta acotada)
Si el avance depende de un resultado externo ajeno al proyecto (plataforma, tercero, plazo) y que salga bien o mal NO pone en riesgo seguridad, privacidad, datos, dinero de terceros ni algo irreversible, no se espera: se avanza con una apuesta documentada. Cumple TODAS:
1. Reversible con un comando. 2. Texto publico honesto: no dice 'probado' ni 'verificado'. 3. Excepcion escrita con fecha y gatillo de vuelta (fallo reportado o fecha limite). 4. La prueba real es el primer resultado externo; se registra cuando llegue.
Si falla una condicion, o hay duda, se pregunta al usuario. Primer caso: canal Ko-fi, 2026-12-19.

## 5. Definicion de terminado
Contrato actualizado -> codigo en src/ (ASCII) -> prueba del caso normal y del error ->
verificar.bat en verde -> smoke manual si toca GUI/camara/perfiles/lanzamiento (sin `[DIAG]` en src/) ->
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
- Identidad del proyecto: `.proyecto` (versionado) dice quien es este repo. Al abrir chat, decir 'Proyecto: <nombre>, carpeta: <ruta>'
  y esperar la confirmacion del usuario antes de escribir nada. HANDOFF.md empieza por `# HANDOFF <nombre>` (linea 1 exacta).
  NUNCA escribir HANDOFF.md directo: redactar el nuevo en un temporal y correr `pwsh tools/guardar-handoff.ps1 -Desde <temporal>`
  (valida el nombre, deja HANDOFF.md.bak con la version anterior, una sola copia). Si la linea 1 nombra otro proyecto: parar y avisar.
  Si aparece un archivo de otro proyecto en el repo, no mezclarlo: avisar (auditar.ps1 lo detecta).
- Al cerrar una tarea: actualizar HANDOFF.md y entregar un mensaje de arranque para el chat nuevo, listo
  para pegar (tarea, contexto a leer, fuera de alcance, criterios, 'estimar costo y esperar OK'). Corto, sin copiar archivos.
- Respuestas cortas; resumen final: archivos tocados, como probar, riesgos (max 5 lineas).

### Guia rapida: que corre quien (el usuario NO memoriza comandos)
| Cuando | Quien | Comando |
|---|---|---|
| Antes de integrar o cerrar | usuario | `verificar.bat` (unica puerta; incluye identidad de HANDOFF) |
| Cada commit | automatico | hooks: `pre-commit` avisa si HANDOFF es ajeno; `post-commit/merge/rewrite` actualizan `Estado git` |
| Cerrar tarea (escribir HANDOFF) | la IA | `tools/guardar-handoff.ps1 -Desde <tmp>`; sin pwsh, la IA hace lo mismo a mano: revisa linea 1, copia a `.bak`, escribe, y pide `verificar.bat` |
| Sospecha de HANDOFF ajeno | usuario | `pwsh tools/verificar-handoff.ps1` (dice que pasa y que hacer) |
| Recuperar HANDOFF | la IA | leer `.bak`; si su linea 1 no es `# HANDOFF <nombre>`, corregirla antes de restaurar |
Sin pwsh en el equipo de la IA (Linux): nunca terminar en 'no puedo'. Decir que se hace en su lugar y dar al usuario el comando
exacto para su PowerShell (con una linea de para que sirve). Medido en spike: instalar pwsh en la VM no compensa (ver CHANGELOG).
Regla para la IA: nunca pedir al usuario un comando que no vaya completo, listo para pegar y con una linea de para que sirve. Al cerrar
cada tarea, entregar solo los pasos que le tocan al usuario (verificar.bat, git add/commit); lo demas lo hace la IA.

## 7. Diagnostico antes de codificar (fallos de GUI o dispositivo)
- Si el fallo se puede reproducir fuera del proyecto, el primer diagnostico es un spike (seccion 2b); tras UN arreglo fallido en src/ el spike es obligatorio.
- Pide el log filtrado por un prefijo de la funcion sospechosa (`Select-String 'du celular' <log>` o `tools/resumen-logs.ps1`), nunca el log completo.
- Una hipotesis y un diagnostico por ronda. No cambies comportamiento hasta tener la linea de log que lo justifica.
- Excepcion de la primera ronda: si aun no hay log util, anade ya lineas `Write-Log '[DIAG] <funcion>: ...'` en la funcion sospechosa y pide un solo smoke. Eso no cuenta como cambio de comportamiento.
- Todo log temporal lleva `[DIAG]`; auditar.ps1 falla si queda alguno en src/. Se quitan antes del commit: un diagnostico nunca se commitea.
- Corrige editando lineas, no reescribiendo modulos completos.
