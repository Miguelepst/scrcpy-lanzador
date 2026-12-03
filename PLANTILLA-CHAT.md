# Plantilla de chat desechable — Scrcpy WiFi

Un chat nuevo por tarea. Dale a la IA solo lo listado; no `dist/`, logs ni todo `src/`.
Si la IA pide más contexto, que indique la función o contrato concreto que falta.

## Elige tu versión
| Tu IA... | Usa | Qué cambia |
|---|---|---|
| **No ve tu carpeta** (chat web sin acceso a archivos) | Versión A | Tú adjuntas `CONTRATOS.md` y los módulos del mapa; el prompt lleva las reglas completas |
| **Ve tu carpeta** (Claude Project/Code con "Add folder", agentes con acceso al repo) | Versión B | La IA lee `AGENTS.md`, `CONTRATOS.md` y los módulos del mapa por su cuenta; el prompt solo fija tarea, límites y criterios |

## Mapa tarea → contexto
| Tarea | Adjuntar o leer (además de CONTRATOS.md) |
|---|---|
| Opción booleana nueva | `30-datos-opciones.ps1`; solo si >16 opciones, también 45 |
| Cámara: layout | `46-gui-camara.ps1` + 40 (o ejemplo GUI si 46 aún no existe) |
| Cámara: argumentos/INI | `50-ajustes.ps1` + 70 + `tests/pruebas-args.ps1` |
| Perfiles: almacenamiento | `31-perfiles.ps1` + `tests/pruebas-perfiles.ps1` |
| Perfiles: layout | `47-gui-perfiles.ps1` + 40 |
| Perfiles: controlador/eventos | `67-perfiles-ui.ps1` + 70 + 90 |
| Reporte de conexión | `25-reporte.ps1` |
| Dispositivos/WiFi | `20-adb.ps1` |
| Lanzamiento/logs | `65-sesiones.ps1` + `tests/pruebas-lanzamiento.ps1` |
| Pestaña FTP (layout, navegación, borrar, crear carpeta, renombrar, Home y copiar) | `48-gui-ftp.ps1` + `49-ftp-ui.ps1` + `66-ftp-renombrar.ps1` + `35`/`55` (solo lectura) + `34-transfer-gestion.ps1` + `tests/pruebas-ftp.ps1` + `tests/pruebas-gestion.ps1` + `68-ftp-copia.ps1` + `69-ftp-dialogos.ps1` + `tests/pruebas-ftp-copia.ps1` |
| Transferencia de archivos (motor) | `32-transfer-listado.ps1` + `33-transfer-copia.ps1` + `34-transfer-gestion.ps1` + `tests/pruebas-transferencia.ps1` + `tests/pruebas-gestion.ps1` |
| Lista/selección | `60-lista-ui.ps1` o `55-ui-estado.ps1`, según el síntoma |

## Versión A: IA sin acceso a carpetas (copiar y rellenar)
```text
Tarea: [una sola, concreta].
Fuera de alcance: [lo que NO debe tocar].
Archivos adjuntos: CONTRATOS.md + [1–3 módulos pequeños] + [prueba relevante].
Reglas:
1. PowerShell 7 / WinForms; código ASCII. Respeta el contrato adjunto.
2. Devuelve solo funciones modificadas o un diff pequeño; no el proyecto ni dist completo.
3. No renombres API/controles/clave persistentes sin proponer migración y prueba.
4. No refactorices código fuera de la tarea. No cambies estilo por gusto.
5. Si falta contexto, dime qué función concreta falta antes de escribir código.
6. Incluye o actualiza la prueba mínima del comportamiento y del caso de error.
7. Termina con: archivos tocados, cómo probar y riesgos pendientes (máximo 5 líneas).
Criterios de aceptación:
- [resultado observable 1]
- [resultado observable 2]
- [compatibilidad: qué NO debe cambiar]
```

## Versión B: IA con acceso a carpetas (copiar y rellenar)
Las reglas ya viven en `AGENTS.md` (compuerta de costo, guardas, definición de terminado); no las repitas.
```text
Tarea: [una sola, concreta].
Fuera de alcance: [lo que NO debe tocar].
Contexto: lee HANDOFF.md, AGENTS.md, CONTRATOS.md y solo [1-3 modulos del mapa].
Antes de editar: estima costo (archivos, KB, minutos) y espera mi OK si es caro.
Criterios de aceptacion:
- [resultado observable 1]
- [resultado observable 2]
- [compatibilidad: que NO debe cambiar]
```
Si la IA no encuentra la carpeta, pide "Add folder" (o el acceso equivalente) antes de responder.
No asume contenido: lee primero. Git lo ejecutas tú.

## Después de recibir la respuesta
1. Revisa el diff tú mismo. 2. Aplica en `src/`. 3. Ejecuta `verificar.bat`.
4. Si falla, vuelve al mismo chat con el error exacto y la función afectada.
5. Smoke manual si aplica. 6. Actualiza contrato/changelog. 7. Commit/copia. 8. Cierra el chat.
