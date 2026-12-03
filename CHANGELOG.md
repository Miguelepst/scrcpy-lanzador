# CHANGELOG — Scrcpy WiFi

Una entrada por cambio aceptado. Fecha | módulos | qué | verificación.

- 2026-11-18 | todos | Migración inicial 939 líneas → 14 módulos; build y pruebas de equivalencia. | 21/21 tests en aquella versión.
- 2026-11-18 | build/docs | Solución SecurityError: Unblock-File, política por proceso y .bat. | Documentado; no cambiar política global por defecto.
- 2026-11-18 | 40,46,50,70,tests | Cámara: fuente/id/tamaño/fps, INI y exclusión camera-size/max-size. | 27/27 tests automáticos; falta smoke WinForms/celular.
- 2026-11-18 | 31,40,47,67,70,90,tests | CRUD perfiles JSON v1 con validación, respaldo .bak y uso en Argumentos extra. | 39/39 tests automáticos; falta smoke WinForms.
- 2026-11-18 | 50,31,tests | Perfiles con camera-size también excluyen max-size de la GUI. | Regresión añadida.
- 2026-11-18 | tools,docs | Auditoría local, verificar.bat, guía de chats desechables y principios de blindaje. | Sin IA ni red para la puerta local.
- 2026-12-01 | tools,tests | Hook post-commit (.githooks) que actualiza commit/tag en la línea 'Estado git' de HANDOFF.md local. | 4/4 casos en tests/probar-handoff.ps1.
- 2026-12-02 | tools,tests,docs | Blindaje de docs: regla 'Docs afectadas' (AGENTS 5) y auditar.ps1 exige que todo archivo de tools/ y tests/ este en README. | tests/probar-auditar.ps1 (2 casos); documentado dividir.py.
- 2026-12-02 | docs | README como portada: resumen EN/ES, captura, requisitos y uso rápido con scrcpy_wifi.bat (pwsh); desarrollo movido al final. | Sin código tocado; falta verificar.bat en Windows.
- 2026-12-02 | build,launcher,tests,docs | build.ps1 copia launcher/scrcpy_wifi.bat a dist/ (CRLF, falla si falta); README sin el .bat pegado a mano. | tests/probar-build.ps1 (2 casos: normal y sin launcher); smoke 3, 4 y 8 OK; falta verificar.bat en Windows.
- 2026-12-02 | tests,docs | tests/pruebas.ps1 (360 líneas) dividido por dominio: lib-pruebas + pruebas-adb/args/perfiles/equivalencia; pruebas.ps1 queda como orquestador. Sin cambios de comportamiento ni de src/. | 41 pruebas antes y después (recuento y contenido idénticos); falta verificar.bat en Windows.
- 2026-12-02 | docs | AGENTS 5: el cierre de tarea exige HANDOFF.md actualizado y mensaje de arranque del chat nuevo. | Sin código tocado.
- 2026-12-02 | 00 | Comentario de cabecera: el .ps1 y el .bat salen de dist/. Solo comentario. | verificar.bat (build regenera dist/).
- 2026-12-02 | 65,tests,docs | Lanzamiento de scrcpy con Start-Process directo: sin cmd.exe, sin `|| pause`, sin `>>`; con log, salida a <log>.out/.err unida al .log al cerrar; ADR 0002 reemplaza 0001. | 51/51 pruebas y verificar.bat OK en Windows; smoke 12, 28, 29 y 30 OK.
- 2026-12-02 | 65,tests,docs | Unir .out/.err con reintento si estan en uso; pausa de 3 s solo ENTRE celulares (antes 0,8 s tras cada uno) con aviso 'Lanzando i de n'. | 51/51 pruebas y verificar.bat OK en Windows; smoke 31 (2 celulares a la vez) OK 3 de 3 tras la pausa.
- 2026-12-02 | tools,tests,docs | tools/resumen-logs.ps1: una linea por sesion (lanzado/cerrado, codigo, primer ERROR) y aviso de .out/.err pendientes; README 'Revisar logs' y AGENTS 1 piden usarlo antes de leer logs. | tests/probar-resumen-logs.ps1 (10 casos) en verificar.bat; OK en Windows.
- 2026-12-02 | 32,33,tests,docs | Motor de transferencia PC <-> celular (adb push/pull): listado de carpetas, copia de archivos y carpetas, politica de conflicto (Sobrescribir/Omitir/Ambos/Cancelar, "a todos") por callback, ejecutor inyectable; sin GUI (Tarea A; la GUI es la Tarea B). | tests/pruebas-transferencia.ps1 (21 casos); falta verificar.bat en Windows y smoke con celular en la Tarea B.
- 2026-12-02 | 48,49,70,tests,docs | Pestana 'Archivos (FTP)' B1: dos paneles PC | celular, listar, navegar (doble clic, Enter, Subir, Atras, ruta escrita). El estado muestra la ruta y el conteo al listar bien (el error ya no queda fijo). Sin copiar aun (B2). | tests/pruebas-ftp.ps1 (5 casos); falta verificar.bat y smoke en Windows.
- 2026-12-02 | 34,48,49,70,tests,docs | Pestana FTP B2a: boton 'Nueva carpeta' en cada panel y Supr con confirmacion (PC: Papelera; celular: rm -rf irreversible, con rutas protegidas). Motor 34 sin GUI; nombres validados para PC y celular. | tests/pruebas-gestion.ps1 (17 casos); falta verificar.bat y smoke en Windows.
- 2026-12-02 | 68,48,49,70,tests,docs | B2b: copia entre paneles FTP (arrastrar/soltar, Explorador->Celular, Ctrl+C/V), ventana de conflicto con 'aplicar a todos', ejecutor async (Start-Process+DoEvents) inyectado en 33, ventana bloqueada al cerrar durante la copia. | tests/pruebas-ftp-copia.ps1 (10 casos); falta verificar.bat y smoke USB+WiFi.
- 2026-12-02 | 69,68,70,tests,docs | B2c: copia estilo Explorer: soltar sobre una carpeta del otro panel copia dentro (resaltada); ventana de progreso (barra n de total, nombre, tiempo) sin congelar; 69 nuevo recibe el dialogo de conflicto (68 baja de 253 a 225 lineas). | 3 pruebas nuevas (puras); falta verificar.bat y smoke en Windows.
