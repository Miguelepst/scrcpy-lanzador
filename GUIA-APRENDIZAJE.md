# Guía práctica: dos características con chats desechables

Esta guía usa tus dos casos reales. El código ya está implementado en este proyecto;
los prompts sirven para que aprendas a repetir el proceso con otra característica.

## 0. Qué estamos optimizando (y qué no)

No buscamos que la IA lea menos porque sí: buscamos que **cada cambio tenga un radio de impacto pequeño**.
El costo aproximado de una consulta es contexto enviado + respuesta + historial acumulado.
Un chat nuevo elimina el historial; los contratos y módulos pequeños acotan el contexto.

Esto **no garantiza un número fijo de tokens para siempre**. Cada proveedor cuenta distinto y una tarea
grande puede necesitar varias consultas. Lo que sí podemos mantener acotado es el contexto necesario
por tarea: contrato del dominio + uno o dos módulos + pruebas relevantes. Un edificio de 1.000 piezas
no obliga a revisar las 1.000 para cambiar una bisagra, siempre que las interfaces estén documentadas.

Regla práctica: **una tarea = un objetivo verificable = un chat nuevo = un commit/copia**.
No “una característica entera” si tiene almacenamiento, GUI, eventos y lanzamiento: eso son varias tareas.

## 1. Qué hace cada archivo del sistema

| Archivo | Cuándo lo usas | ¿Se pega al chat? |
|---|---|---|
| `CONTRATOS.md` | Mapa de API, controles, datos y límites | Sí, o la sección del dominio si ya está dividido |
| `PLANTILLA-CHAT.md` | Preparar una consulta nueva | Copias su estructura y la rellenas |
| `src/*.ps1` | Código que editas | Solo los módulos de la tarea |
| `tests/pruebas.ps1` | Regresiones automáticas | Solo el bloque relevante o el archivo si es pequeño |
| `build.ps1` | Reconstruye el `.ps1` único | No; lo ejecutas localmente |
| `tools/auditar.ps1` | Tamaño, ASCII, sintaxis, duplicados, contrato y build fresco | No; local, sin IA |
| `verificar.bat` | Build + tests + auditoría en un paso | No; doble clic o terminal |
| `PRUEBAS-SMOKE.md` | Verificación manual en Windows/celular | No, salvo que pidas diseñar una prueba concreta |
| `CHANGELOG.md` | Historial de decisiones aceptadas | No completo; como mucho la entrada relacionada |
| `original/` | Referencia histórica de la migración | Casi nunca |
| `dist/` | Artefacto generado para ejecutar/copiar | Nunca para pedir cambios |
| `.gitignore` | Evita subir logs, INI y perfiles personales | No |

`dist/` no se edita. Si la IA te devuelve un archivo completo de 1.000 líneas, no lo aceptes:
pide la función o el diff concreto. Si dice “necesito todo el proyecto”, responde:
“Indica qué función o contrato concreto falta y por qué”. No envíes todo por defecto.

## 2. Preparación antes de cada tarea

1. Parte de un estado conocido: `git status` limpio, o una copia fechada del proyecto.
2. Ejecuta `verificar.bat`. Si ya falla, **no pidas una característica nueva**: arregla la base.
3. Escribe un ticket de 5–10 líneas: objetivo, fuera de alcance, archivos, criterios de aceptación.
4. Abre un chat nuevo. Adjunta contrato + módulo(s) + prueba relevante. Nada de historial de ayer.
5. Pide salida pequeña: función completa modificada o parche, más prueba mínima.
6. Revisa tú el diff. La IA propone; no integra a ciegas.
7. Ejecuta la puerta local. Si falla, corrige en ese mismo chat con el error exacto, sin adjuntar todo.
8. Haz smoke manual si tocaste GUI/dispositivos/lanzamiento.
9. Actualiza contrato/changelog si cambió la interfaz. Commit o copia. Cierra el chat.

## 3. Caso 1: cámara para OBS

### Ticket
> Añadir fuente de video cámara, id, resolución y fps. Respetar `--no-audio`, `--no-control`
> y el título que ya genera el lanzador. No romper el modo pantalla ni el INI antiguo.
> Fuera de alcance: descubrimiento automático de cámaras, torch, zoom y grabación.

Referencia oficial: https://github.com/Genymobile/scrcpy/blob/master/doc/camera.md
La cámara requiere Android 12+. Los IDs y tamaños válidos dependen del dispositivo.
`--camera-size` y `--max-size` son incompatibles: esta regla debe estar en el generador y en una prueba.

### Tarea 1A — Controles de cámara (GUI)
**Adjuntar:** `CONTRATOS.md`, `src/40-gui-ventana.ps1`, `src/46-gui-camara.ps1` si ya existe,
o `src/45-gui-opciones.ps1` como ejemplo de estilo. Máximo 2 módulos de código.

```text
Tarea: crear la pestaña Camara con cuatro combos: fuente, id, tamaño y fps.
Contexto: PowerShell 7, WinForms, ASCII. Usa los helpers New-Label/New-Combo/Set-DoubleBuffer.
Contrato: fuente índice 0=pantalla, 1=cámara; controles cbVid, cbCamId, cbCamSize, cbCamFps.
La pestaña es tp3 según contrato. No cambiar otros controles.
Salida: solo el módulo 46 completo si es nuevo, y las líneas exactas para crear tp3 en 40.
No toques argumentos, INI ni eventos todavía. No refactorices.
Aceptación: modo pantalla sigue siendo el valor por defecto; ayuda explica que IDs/tamaños dependen del celular.
```

**Revisión humana:** ¿solo layout? ¿nombres iguales al contrato? ¿nada de adb ni JSON aquí?
**Integrar:** aplicar, `build.ps1`, auditoría. Commit sugerido: `feat(camara): controles de fuente y parametros`.

### Tarea 1B — Argumentos, persistencia y eventos
**Adjuntar:** `CONTRATOS.md`, `src/50-ajustes.ps1`, `src/70-eventos.ps1`, bloque de pruebas de argumentos.

```text
Tarea: conectar los controles de cámara al comando y al INI.
Reglas: solo emitir --video-source=camera y flags de cámara si cbVid.SelectedIndex > 0.
Si hay --camera-size, NO emitir --max-size. Conservar bitrate y fps de pantalla según contrato.
Claves INI nuevas: vsrc, camid, camsize, camfps. Un INI antiguo sin esas claves debe seguir abriendo.
Salida: funciones Get-ScrcpyArgs/Save-Ajustes/Load-Ajustes modificadas y 4 handlers en 70.
Añade pruebas: pantalla sin cambios; cámara frontal 720p30; camera-size excluye max-size; roundtrip INI.
No devuelvas el proyecto completo. No cambies la GUI.
```

**Revisión humana:** el comando debe poder producir, con “Sin audio” y “Solo ver” marcados:
`--no-control --no-audio --video-source=camera --camera-id=1 --camera-size=1280x720 --camera-fps=30 ...`
El orden de flags no es lo importante; las ausencias/presencias y incompatibilidades sí.
**Probar:** `verificar.bat`; después smoke en Windows: pantalla normal, cámara frontal, cámara trasera,
resolución no soportada (debe verse el error de scrcpy en logs, no cerrar la herramienta).
**Commit:** `feat(camara): argumentos, INI y regresiones`.

Por qué dos chats: la GUI y el generador tienen riesgos distintos. Si el comando falla,
no tienes que volver a leer ni regenerar 80 líneas de layout.

## 4. Caso 2: CRUD de comandos personalizados

Primero una decisión de diseño que evita caos: **guardamos argumentos, no un ejecutable**.
El lanzador ya añade `-s <dispositivo>`, `--window-title` y logs. Un perfil no debe duplicarlos.
“Usar” reemplaza `Argumentos extra`; no lanza nada automáticamente y no acumula perfiles.
Así ves el comando resultante antes de pulsar Lanzar. La descripción es solo documentación tuya.

Ejemplo de perfil:
- Nombre: `Motorola G20 - peliculas WiFi`
- Descripción: `Punto de partida para WiFi estable; ajustar bitrate si hay cortes.`
- Argumentos: `--video-bit-rate 4M --max-size 1280 --max-fps 30 --no-audio`

Esto es un punto de partida, no una garantía de “cero retrasos”: depende de red, codec y dispositivo.

### Tarea 2A — Almacenamiento y validación (sin GUI)
**Adjuntar:** `CONTRATOS.md`, `src/31-perfiles.ps1` (o el contrato si aún no existe).

```text
Tarea: CRUD de perfiles en JSON junto al lanzador, sin WinForms.
Esquema v1: {SchemaVersion:1, Perfiles:[{Id,Nombre,Descripcion,Argumentos}]}.
API: Get-Perfiles; Save-Perfil -Id -Nombre -Descripcion -Argumentos; Remove-Perfil -Id.
Id GUID estable al editar; nombre único case-insensitive; descripción nunca va al comando.
Archivo ausente = lista vacía. JSON corrupto/versión desconocida = error y NO sobrescribir.
Escritura mediante .tmp y respaldo .bak. Validar argumentos con comillas; rechazar ejecutable,
operadores de shell, -s/--serial/--window-title y camera-size+max-size.
Salida: módulo 31 y pruebas de crear/editar/eliminar/duplicado/corrupto/comillas/lista vacía.
No crear GUI ni tocar el lanzador de procesos.
```

**Revisión humana:** ¿un archivo corrupto se conserva? ¿editar no crea otro Id? ¿lista vacía sigue siendo lista?
**Commit:** `feat(perfiles): almacenamiento JSON versionado y validacion`.

### Tarea 2B — Pestaña de perfiles (solo layout)
**Adjuntar:** `CONTRATOS.md`, `src/40-gui-ventana.ps1`, `src/47-gui-perfiles.ps1` o un módulo GUI de ejemplo.

```text
Tarea: pestaña Perfiles con lista, nombre, descripción, argumentos y botones Nuevo/Guardar/Eliminar/Usar.
Usar debe decir que REEMPLAZA Argumentos extra y no lanza scrcpy.
Nombres de controles según contrato. Solo layout ASCII; sin leer JSON ni eventos.
Salida: módulo 47 y líneas exactas para tp4 en 40. No tocar otros módulos.
```

**Commit:** `feat(perfiles): interfaz CRUD`.

### Tarea 2C — Controlador y cableado
**Adjuntar:** `CONTRATOS.md`, `src/67-perfiles-ui.ps1`, `src/70-eventos.ps1`, `src/90-main.ps1`.
Son tres módulos pequeños porque la tarea es conectar interfaces ya definidas; no añadas el proyecto entero.

```text
Tarea: conectar GUI de perfiles con almacenamiento.
Initialize-PerfilesUI carga lista y tolera archivo ausente; informa error sin sobrescribir JSON corrupto.
Seleccionar rellena campos; Nuevo limpia; Guardar crea/edita; Eliminar exige confirmación en 70.
Usar copia Argumentos a txtExtra, actualiza Update-Cmd y NO lanza procesos.
Salida: funciones de 67, handlers exactos de 70 y una línea de inicialización en 90.
Pruebas con controles falsos: crear, seleccionar, usar reemplaza extra, eliminar sin confirmación no borra.
```

**Revisión humana:** ¿Usar no lanza? ¿Eliminar no borra sin confirmar? ¿Descripción no aparece en el comando?
**Smoke:** crear perfil, cerrar/reabrir, editar, usar, revisar comando, lanzar, eliminar, cancelar borrado.
**Commit:** `feat(perfiles): controlador, eventos y pruebas`.

## 5. Cómo pedir una corrección sin quemar el chat

Pega solo:
1. El mensaje de error exacto o la prueba fallida.
2. La función afectada (no el archivo entero si basta la función).
3. El contrato relevante.

Ejemplo real de esta implementación: una prueba detectó que una lista vacía de PowerShell
se guardaba como un elemento vacío en JSON. Se corrigió el retorno de `Get-Perfiles` y se conservó
la prueba. No hizo falta volver a pedir la GUI ni el CRUD completo.

Prompt: “La prueba ‘archivo ausente devuelve lista vacía’ falla: Count es 1. Adjunto Get-Perfiles
y la prueba. Corrige solo la función y explica la causa en una línea. No cambies el esquema.”

## 6. Presupuesto de tokens en la práctica

No confíes en cifras universales. Mide en tu proveedor: tokens de entrada + salida + historial.
Como regla de trabajo, intenta que una tarea quepa en un contexto pequeño y que la respuesta sea
un diff o unas pocas funciones. Si la salida se acerca al límite, divide la tarea **antes** de pedirla.

Señales de alarma: la IA pide `dist/`, pide todos los `src/`, propone renombrar media API,
o devuelve 500 líneas para un checkbox. Detén esa respuesta y vuelve al ticket.

## 7. Cuándo sí usar RAG

Primero usa este “RAG manual”: contratos + mapa tarea→módulo + búsqueda de texto en el repo.
RAG con embeddings ayuda cuando hay cientos de documentos y no sabes cuál recuperar.
No arregla un monolito ni evita que una IA genere código incorrecto. Añade infraestructura que también hay que mantener.
Para este proyecto, búsqueda local (`Select-String`, `grep` o el buscador del editor) suele bastar.
