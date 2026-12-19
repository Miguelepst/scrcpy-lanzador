# Lanzador WiFi para scrcpy (proyecto no oficial)

**EN:** A Windows GUI launcher (PowerShell 7 + WinForms) for [scrcpy](https://github.com/Genymobile/scrcpy).
List several Android phones, connect them over WiFi, tune common options, use the phone camera as a
source, browse and copy files between the PC and the phone, and save named argument profiles. It is a hands-on learning project built with AI assistance
(Claude); see the license and AI notice at the end. Quick start below (in Spanish).

**ES:** Ventana para Windows 11 que facilita usar scrcpy sin escribir comandos: muestra tus celulares
Android, los conecta por WiFi, ofrece las opciones más comunes (audio, bitrate, fps, logs), permite usar
la **cámara** del celular, copiar **archivos** entre el PC y el celular, y guardar **perfiles** de argumentos con nombre.

![Main window / Ventana principal: device list, connection report and resulting command / lista de dispositivos, reporte de conexión y comando resultante](docs/ima/gui.png)

**EN:** The **Opciones de scrcpy** (scrcpy options) tab offers the most common options as checkboxes and lists, with a help box that explains each one when selected.

Pestaña **Opciones de scrcpy**: las opciones más comunes como casillas y listas, con ayuda al seleccionar cada una.

![Options tab / Pestaña Opciones de scrcpy: option checkboxes, bitrate, size, FPS, audio and extra arguments / casillas, bitrate, tamaño, FPS, audio y argumentos extra](docs/ima/tab-opciones.png)

## Requisitos
- Windows 11 y [PowerShell 7](https://aka.ms/powershell) (`pwsh`).
- [scrcpy](https://github.com/Genymobile/scrcpy) (trae `scrcpy.exe` y `adb.exe`); este proyecto no los incluye.
- Un celular Android con la depuración USB activada. La cámara requiere Android 12+.

**EN:** Requirements: Windows 11 and [PowerShell 7](https://aka.ms/powershell) (`pwsh`); [scrcpy](https://github.com/Genymobile/scrcpy) (it ships `scrcpy.exe` and `adb.exe`; this project does not include them); an Android phone with USB debugging enabled. Camera requires Android 12+.

## Uso rápido
1. Ejecuta `build.bat`: genera en `dist/` `scrcpy_wifi.ps1`, `scrcpy_wifi.vbs` y `scrcpy_wifi.bat` (la [Release](../../releases/latest) publica el código fuente, no estos archivos).
2. Copia los tres a la carpeta de scrcpy, junto a `adb.exe` y `scrcpy.exe`.
3. Abre `scrcpy_wifi.vbs` (doble clic o acceso directo): abre la app sin destello de consola. Si no abre nada (Windows sin VBScript), usa `scrcpy_wifi.bat`: hace lo mismo con un destello breve. Sale de `launcher/scrcpy_wifi.vbs` y ejecuta el `.ps1` con `pwsh.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden`.
   `-ExecutionPolicy Bypass` aplica solo a ese proceso; `-STA` lo necesita WinForms; `-WindowStyle Hidden` oculta la consola.
4. Se crean junto al script `scrcpy_wifi.ini` y los logs; consérvalos al actualizar.

**EN:** Quick start: (1) run `build.bat`: it generates `scrcpy_wifi.ps1`, `scrcpy_wifi.vbs` and `scrcpy_wifi.bat` in `dist/` (the [Release](../../releases/latest) publishes the source code, not these files); (2) copy all three next to `adb.exe` and `scrcpy.exe`; (3) open `scrcpy_wifi.vbs` (double-click or shortcut; no console flash; if it does nothing because Windows lacks VBScript, use `scrcpy_wifi.bat`, same thing with a brief flash): it comes from `launcher/scrcpy_wifi.vbs` and runs the `.ps1` with `pwsh.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden` (`-ExecutionPolicy Bypass` applies to that process only; WinForms needs `-STA`; `-WindowStyle Hidden` hides the console); (4) `scrcpy_wifi.ini` and the logs are created next to the script; keep them when updating.

## Características nuevas
### Cámara
![Camera tab / Pestaña Cámara: video source, camera id, resolution and FPS / fuente de video, id de cámara, resolución y FPS](docs/ima/tab-camara.png)

**EN:** The **Camara** (camera) tab lets you pick screen or camera as the source, plus camera id, resolution and FPS. It respects any existing `--no-audio` and `--no-control`, and the launcher still supplies the serial and title. If you choose `--camera-size`, `--max-size` is omitted because scrcpy does not allow both. Camera ids and resolutions depend on the phone: list them with `scrcpy -s ID --list-cameras`. Camera requires Android 12+.

Pestaña **Camara**: fuente pantalla/cámara, id, resolución y fps. Respeta `--no-audio` y
`--no-control` existentes. El lanzador sigue aportando serial y título. Si eliges `--camera-size`,
se omite `--max-size` porque scrcpy no permite combinarlos. Los IDs y resoluciones dependen del
celular; consúltalos con `scrcpy -s ID --list-cameras`. Cámara requiere Android 12+.

### Perfiles
![Profiles tab / Pestaña Perfiles: profile list, name, description and arguments / lista de perfiles, nombre, descripción y argumentos](docs/ima/tab-perfiles.png)

**EN:** The **Perfiles** (profiles) tab lets you create, edit, delete and use named argument sets with a description. They are saved in `scrcpy_wifi_perfiles.json` (schema v1, `.bak` backup). **Usar** (use) replaces the `Argumentos extra` (extra arguments) box and updates the command preview; it does not launch scrcpy. Store arguments only: no `scrcpy.exe`, `-s` or `--window-title`. Do not import third-party profiles without reviewing them.

Pestaña **Perfiles**: crear, editar, eliminar y usar combinaciones de argumentos con nombre y descripción.
Se guardan en `scrcpy_wifi_perfiles.json` (esquema v1, respaldo `.bak`). **Usar** reemplaza
`Argumentos extra` y actualiza la vista previa; no lanza scrcpy automáticamente. Guarda solo argumentos:
no incluyas `scrcpy.exe`, `-s` ni `--window-title`. No importes perfiles de terceros sin revisar.

### Archivos (FTP)
![Files (FTP) tab / Pestaña Archivos (FTP): PC and phone panels with listing, filter and columns / paneles PC y Celular con listado, filtro y columnas](docs/ima/tab-ftp.png)

**EN:** The **Archivos (FTP)** tab shows two panels, PC and phone, to browse and copy files between them. Despite the name it does not use the FTP protocol: it runs `adb push/pull` over the existing USB or WiFi connection. Select a ready phone in the first tab, then open the tab. Click a column header to sort (folders first). The Show filter lists only folders, files or links. The Size column also measures folders, capped at 10 GB and 8 seconds each on the PC (20 seconds on the phone); hover over an entry for details.

Pestaña **Archivos (FTP)**: dos paneles, **PC** a la izquierda y **Celular** a la derecha. A pesar del nombre no usa el protocolo FTP: ejecuta `adb push/pull` por la conexión USB o WiFi que ya tienes. Primero selecciona un celular listo en la primera pestaña y luego abre esta. Haz clic en un encabezado para ordenar (carpetas primero); con el filtro Mostrar ves solo carpetas, archivos o enlaces. La columna Size también mide las carpetas, con tope de 10 GB y 8 s cada una en el PC (20 s en el celular); al pasar el mouse sobre una entrada ves los detalles.
- **Navegar:** doble clic o Enter entran a una carpeta; **Subir** o Retroceso suben un nivel; también puedes escribir una ruta y pulsar Enter. **Home** va al inicio del panel (PC: tu carpeta de usuario; celular: `/sdcard`).
- **Abrir un archivo:** doble clic o Enter lo abren con el programa que Windows tenga por defecto para ese tipo (texto, imagen, video, PDF...). Los archivos del celular se bajan a una copia temporal de solo lectura (se borra al abrir y cerrar la app; más de 200 MB pide confirmación). Los programas y scripts (`.exe`, `.bat`, `.ps1`...) no se abren por seguridad. Sin programa asociado, el aviso lo explica y se abre la ventana «Abrir con» de Windows; marca «Siempre» para que el doble clic quede asociado.
- **Copiar:** arrastra de un panel al otro, o usa Ctrl+C y Ctrl+V. Si sueltas sobre una carpeta, copia dentro de ella; desde el Explorador de Windows puedes soltar archivos en el panel Celular. Si el nombre ya existe, una ventana te deja elegir Sobrescribir, Omitir, Ambos o Cancelar (y aplicarlo a todos). Una ventana de progreso muestra cuántos elementos van; adb no informa porcentaje, así que la barra avanza por elemento. Entre PC y celular solo copia: no mueve ni borra el origen.
- **Mover y copiar dentro de un mismo panel** (PC con PC, celular con celular): arrastra sobre una carpeta del mismo panel para **mover** (con Ctrl pulsado, **copia**); Ctrl+X y Ctrl+V mueven; Ctrl+C y Ctrl+V en el mismo panel copian con nombre alterno (`x (2)`). Nunca pisa ni pregunta: si el nombre existe, usa el alterno. No deja mover una carpeta dentro de sí misma ni tocar rutas protegidas.
- **Nueva carpeta** y **F2** (renombrar): validan el nombre y nunca pisan uno existente.
- **Supr (borrar):** pide confirmación (por defecto "No"). En el PC va a la Papelera (en unidades sin Papelera, como un USB, es permanente y el aviso lo dice). **En el celular borra con `rm -rf` y no se puede deshacer.** Las raíces (`/sdcard`, `Android/data`, `C:\Windows`, tu carpeta de usuario) están protegidas.
- Límite de Android: desde Android 11 no se pueden listar `Android/data` ni `Android/obb`.

## Solución de problemas: SecurityError / "is not digitally signed"
Causa habitual: política de ejecución (`RemoteSigned`/`AllSigned`) y/o marca de Internet del zip.
No es un error de sintaxis del código.

**Opción recomendada para este proyecto:** usa los `.bat` incluidos. Arrancan pwsh con
`-ExecutionPolicy Bypass` **solo para ese proceso**; no cambian la política del equipo.

**Opción de una vez para archivos descargados de confianza:** en pwsh, dentro del proyecto:
```powershell
Get-ChildItem -Recurse -File | Unblock-File
```
Esto quita la marca de Internet. Si la política es `AllSigned`, puede seguir bloqueando:
usa los `.bat` o consulta a tu administrador. No desactives la política globalmente por defecto.

Para diagnosticar: `Get-ExecutionPolicy -List`. La política de pwsh 7 es independiente de Windows PowerShell 5.1.
Si una política de empresa (GPO) está vigente, tiene prioridad. Ejecuta solo scripts que conozcas.

---

# Para contribuir / Development

## Revisar logs (resumen barato)
Cada lanzamiento crea un log en la carpeta `logs/` que está junto a `scrcpy_wifi.ps1` (el botón de logs del lanzador la abre).
Para ver una línea por sesión en vez de leer los logs completos (útil también para una IA, gasta muchos menos tokens):
```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File tools\resumen-logs.ps1 -Carpeta "<carpeta-de-logs>" -Desde 17:56
```
- `-Carpeta`: la carpeta `logs/` anterior (si omites el parámetro usa la `logs/` del repo). `-Desde HH:mm`: solo eventos desde esa hora. `-Max N`: últimas N líneas (30 por defecto).
- Salida: `18:24:11 cerrado  <celular> | codigo=0 | -`. Código distinto de 0: al final va el primer `ERROR` del log de esa sesión.
- Si avisa «Pendientes sin unir», quedó un `.out`/`.err` de una sesión abierta o de un lanzador cerrado antes que scrcpy.

## Empezar (desarrollo)
1. Lee **`AGENTS.md`**: reglas de trabajo con IA (chats desechables, compuerta de costo, capas y contratos).
2. Ejecuta **`verificar.bat`** (build + pruebas + auditoría local). No necesita IA ni red.
3. Copia `dist/scrcpy_wifi.ps1`, `dist/scrcpy_wifi.vbs` y `dist/scrcpy_wifi.bat` a la carpeta de scrcpy (junto a `adb.exe` y `scrcpy.exe`).
4. Ábrelo con `scrcpy_wifi.vbs` (ver Uso rápido). Conserva tu `scrcpy_wifi.ini` y tus logs.
5. Si tocaste GUI, cámara, perfiles o lanzamiento, pasa `PRUEBAS-SMOKE.md` en Windows con un celular.
6. Si vas a hacer commits en tu clon, activa el hook una vez: `git config core.hooksPath .githooks` (mantiene `HANDOFF.md` al día).

## Archivos del sistema
| Archivo | Rol |
|---|---|
| `ARQUITECTURA.md` | Blindaje, límites del diseño, datos versionados, Git y deuda técnica |
| `AGENTS.md` | Reglas cortas para cualquier IA: orientación barata, compuerta de costo y modo mentor |
| `CONTRATOS.md` | Mapa de API, controles, persistencia y reglas; contexto para la IA |
| `PLANTILLA-CHAT.md` | Prompt reutilizable, regla por capas y mapa tarea→módulo |
| `docs/decisiones/` | Notas de decisiones de diseño (ADR); la 0002 explica por qué scrcpy se lanza directo, sin `cmd.exe` (la 0001 queda como historia); la 0003 explica la regla "spike primero" (probar en pequeño antes de tocar `src/`); la 0004 recoge la medición del tiempo de arranque y qué se descartó |
| `src/*.ps1` | 24 módulos editables; aquí se hacen los cambios |
| `build.ps1` / `build.bat` | Valida sintaxis, genera `dist/scrcpy_wifi.ps1` y copia el launcher a `dist/` |
| `launcher/scrcpy_wifi.vbs` | Lanzador de doble clic principal, sin destello de consola; fuente del `.vbs` que copia el build (CRLF). `build.ps1` avisa si falta VBScript |
| `launcher/scrcpy_wifi.bat` | Lanzador de respaldo (`pwsh.exe`, con destello breve); fuente del `.bat` que copia el build (se normaliza a CRLF) |
| `tests/probar-build.ps1` | Prueba del build: el `.bat` llega a `dist/` con CRLF y `pwsh.exe`; sin launcher, el build falla |
| `tests/pruebas.ps1` / `pruebas.bat` | 164 pruebas automáticas de lógica, datos y controladores (sin WinForms real); orquesta las partes de abajo y suma un solo resultado |
| `tests/lib-pruebas.ps1` | Base común de las pruebas: `Check`, entorno simulado, mocks de adb y controles falsos |
| `tests/pruebas-adb.ps1` | Pruebas de utilidades, adb, conexión WiFi y reporte (9) |
| `tests/pruebas-args.ps1` | Pruebas de argumentos scrcpy, INI y cámara (13) |
| `tests/pruebas-perfiles.ps1` | Pruebas de perfiles: almacenamiento, validación y controlador (14) |
| `tests/pruebas-lanzamiento.ps1` | Lanzamiento directo de scrcpy sin `cmd.exe`, dos celulares a la vez y unión de logs y pausa entre celulares (10) |
| `tests/pruebas-transferencia.ps1` | Listado y copia PC ↔ celular (módulos 32 y 33, sin adb real): rutas, parseo de `ls`, conflictos y errores (21) |
| `tests/pruebas-ftp.ps1` | Partes puras de la pestaña FTP (módulo 49): formato de tamaños, carpeta padre del PC y dispositivo elegido y botón Home (6) |
| `tests/pruebas-ftp-copia.ps1` | Copia entre paneles (módulos 68/69): sentido, efecto de soltar, carpeta destino, progreso, items, resumen y ejecutor async con un adb falso (13) |
| `tests/pruebas-temas.ps1` | Temas de color (módulo 36 y clave `tema` del INI): paletas completas, contraste ≥ 4,5:1 en texto y estados, Oscuro cómodo cerca de 9:1 y INI viejo o desconocido = Claro, acento visible y Oscuro distinto de Oscuro cómodo y guarda contra colores sueltos fuera de 36/53/54 (13) |
| `tests/pruebas-ftp-mover.ps1` | Mover y copiar dentro de un mismo panel (módulos 34 y 71, adb falso): destino en origen, nombre alterno, protegidas, celular desconectado, Ctrl+X/V y soltar (21) |
| `tests/pruebas-gestion.ps1` | Crear carpeta, borrar y renombrar (módulo 34 y su orquestación en 49, sin adb real): validación de nombres, rutas protegidas, comandos exactos y errores (24) |
| `tests/pruebas-ftp-abrir.ps1` | Abrir archivos con doble clic (módulos 33b y 72, ejecutores falsos): extensiones bloqueadas, ruta temporal, sin programa asociado, limpieza y delegación desde 49 (16) |
| `tests/pruebas-splash.ps1` | Splash de arranque (módulo 38): texto ASCII, no-ops seguros, fallo al crear no impide abrir y cierre y dueno cableados en 70 y 90, tema guardado del INI (9) |
| `tests/pruebas-scroll.ps1` | Scroll horizontal con Shift (módulo 37): cálculo puro de pasos por muesca y no-op seguro sin lista (6) |
| `tests/pruebas-equivalencia.ps1` | Conservación de API y datos frente a `original/` (5; se omiten si falta `original/` o `dist/`) |
| `tools/auditar.ps1` | Auditoría local: tamaño, ASCII, sin `[DIAG]`, sintaxis, duplicados, contrato y build fresco |
| `tools/actualizar-handoff.ps1` / `tests/probar-handoff.ps1` | Actualiza commit y tag en la línea `Estado git` de `HANDOFF.md` (local; guarda `HANDOFF.md.bak` y no toca un HANDOFF de otro proyecto); su prueba |
| `tools/verificar-handoff.ps1` / `tools/guardar-handoff.ps1` | Identidad del HANDOFF: la línea 1 debe ser `# HANDOFF <nombre de .proyecto>` y ningún otro `.md` del repo puede traer el de otro proyecto (lo exige `auditar.ps1`); `guardar-handoff` es la forma segura de escribirlo (valida y deja `.bak`). Prueba: `tests/probar-handoff.ps1` |
| `.proyecto` | Nombre de este proyecto en una línea (versionado); referencia de la comprobación anterior |
| `tests/probar-auditar.ps1` | Prueba de la auditoría: falla si un archivo de `tools/` o `tests/` no está nombrado en este README |
| `tools/resumen-logs.ps1` / `tests/probar-resumen-logs.ps1` | Resume los logs en una línea por sesión (ver «Revisar logs»); su prueba corre en `verificar.bat` |
| `tools/indice-modulos.ps1` / `tests/probar-indice-modulos.ps1` | Tabla de módulos (líneas, KB, capa) para estimar el costo de una tarea sin leer código; `-Prefijo 49,68` filtra; su prueba corre en `verificar.bat` |
| `tools/generar-apoyo.ps1` / `tests/probar-apoyo.ps1` | Genera el bloque «Apoyo / Support» del README y `.github/FUNDING.yml` desde `apoyo/canales.psd1` (estados `inactivo`, `en-verificacion` con aviso y `activo`, que exige fecha de verificación); `-Canal <id> -Estado <estado>` enciende o apaga un canal; su prueba corre en `verificar.bat` |
| `tools/dividir.py` | Ayuda para dividir un módulo que supera el límite de líneas |
| `tools/medir-tamanos.ps1` | Mide (solo lectura) el tiempo real del tamaño de carpetas: `-Pc <carpeta>` recorre sin tope y anota cuándo cruza 1, 2, 5 y 10 GB; `-Cel <ruta>` mide `du` por subcarpeta y simula la cola de 3 en paralelo. Escribe un CSV en la carpeta temporal (no commitear) |
| `.githooks/post-commit`, `post-merge`, `post-rewrite` | Hooks que llaman a ese script tras cada commit, merge/pull y rebase/amend (ver paso 6 de Empezar) |
| `.githooks/pre-commit` | Avisa (sin bloquear) si `HANDOFF.md` es de otro proyecto. La guía «qué corre quién» está en `AGENTS.md` §6 |
| `verificar.bat` | Puerta de calidad: build + tests (incluida la del hook) + auditoría |
| `PRUEBAS-SMOKE.md` | Checklist manual en Windows/celular |
| `CHANGELOG.md` | Historial de cambios aceptados |
| `original/` | Original de 939 líneas como referencia histórica |
| `.gitignore` | Excluye artefactos, logs y datos personales del repositorio |

## Verificación y límites honestos
- `verificar.bat` (build, 72/72 pruebas y auditoría) pasa en Windows con PowerShell 7; la GUI solo corre en Windows.
- **No se pudo ejecutar WinForms ni un celular real aquí.** La GUI y el lanzamiento deben pasar smoke en Windows.
- Las pruebas de identidad byte a byte de la migración inicial ya no son una puerta permanente:
  ahora se protege comportamiento, API y compatibilidad de datos mientras el código evoluciona.
- scrcpy se lanza con `Start-Process` directo (sin `cmd.exe`); el CRUD valida argumentos, pero no es un sandbox:
  `Argumentos extra` se pasa tal cual a scrcpy (ver `docs/decisiones/0002`).
- No se prometen tokens fijos ni software “eterno”: se acota el contexto por tarea y se exige una puerta local.

## Licencia y asistencia de IA / License and AI assistance
**ES:** Licencia MIT (ver `LICENSE`). Este proyecto se desarrolló con asistencia de IA (Claude, de Anthropic):
la IA propuso y redactó código y documentación; el autor definió los requisitos, revisó los cambios,
ejecuta las pruebas y hace cada commit. Scrcpy es un proyecto independiente (Genymobile); este lanzador no está afiliado a él.

**EN:** MIT licensed (see `LICENSE`). This project was built with AI assistance (Claude, by Anthropic):
the AI proposed and drafted code and documentation; the author set the requirements, reviewed the changes,
runs the tests and makes every commit. Scrcpy is an independent project (Genymobile); this launcher is not affiliated with it.

## Atribución / Attribution
**ES:** [scrcpy](https://github.com/Genymobile/scrcpy) es de Genymobile y se distribuye bajo Apache License 2.0; `adb` forma parte de Android SDK Platform-Tools (Google). Este proyecto no los incluye ni los modifica: usa los que tú ya tengas instalados. El nombre «scrcpy» se menciona solo para indicar compatibilidad; este lanzador es independiente y no está respaldado por Genymobile ni por Google.

**EN:** [scrcpy](https://github.com/Genymobile/scrcpy) is by Genymobile, released under the Apache License 2.0; `adb` is part of Google's Android SDK Platform-Tools. This project neither bundles nor modifies them: it uses the copies you already have installed. The name "scrcpy" is used only to state compatibility; this launcher is independent and not endorsed by Genymobile or Google.

## Apoyo / Support
**ES:** Este proyecto es gratuito y de código abierto (MIT) y seguirá igual. Si te resulta útil y quieres invitarme un café, puedes hacerlo por los canales de abajo. Es totalmente opcional: no desbloquea nada ni cambia el soporte.

**EN:** This project is free and open source (MIT) and will stay that way. If you find it useful and want to buy me a coffee, you can do it through the channels below. It is entirely optional: it unlocks nothing and does not change support.

<!-- apoyo:inicio (generado por tools/generar-apoyo.ps1; no editar a mano) -->
- [Ko-fi](https://ko-fi.com/miguelepst) - Aportes desde cualquier país (tarjeta o PayPal). / Contributions from anywhere (card or PayPal).
  > [!WARNING]
  > **ES:** En verificación: aún no se ha comprobado su ciclo completo (pago y retiro). Úsalo solo si aceptas que puede fallar o tardar.
  >
  > **EN:** Under verification: its full cycle (payment and payout) has not been tested yet. Use it only if you accept that it may fail or be delayed.
- **Bre-B (Colombia, COP)** - Llave / Key: `@MGV297` - Aportes en pesos desde Colombia con la Llave indicada. / Contributions in COP from Colombia using the key shown.
  > [!WARNING]
  > **ES:** En verificación: aún no se ha comprobado su ciclo completo (pago y retiro). Úsalo solo si aceptas que puede fallar o tardar.
  >
  > **EN:** Under verification: its full cycle (payment and payout) has not been tested yet. Use it only if you accept that it may fail or be delayed.
<!-- apoyo:fin -->
