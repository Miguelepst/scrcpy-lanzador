# Plantilla de chat desechable — Scrcpy WiFi

Un chat nuevo por tarea. Adjunta solo lo listado; no pegues `dist/`, logs ni todo `src/`.
Si la IA pide más contexto, que indique la función o contrato concreto que falta.

## Mapa tarea → contexto
| Tarea | Adjuntar (además de CONTRATOS.md) |
|---|---|
| Opción booleana nueva | `30-datos-opciones.ps1`; solo si >16 opciones, también 45 |
| Cámara: layout | `46-gui-camara.ps1` + 40 (o ejemplo GUI si 46 aún no existe) |
| Cámara: argumentos/INI | `50-ajustes.ps1` + 70 + pruebas de argumentos |
| Perfiles: almacenamiento | `31-perfiles.ps1` + pruebas de perfiles |
| Perfiles: layout | `47-gui-perfiles.ps1` + 40 |
| Perfiles: controlador/eventos | `67-perfiles-ui.ps1` + 70 + 90 |
| Reporte de conexión | `25-reporte.ps1` |
| Dispositivos/WiFi | `20-adb.ps1` |
| Lanzamiento/logs | `65-sesiones.ps1` |
| Lista/selección | `60-lista-ui.ps1` o `55-ui-estado.ps1`, según el síntoma |

## Prompt (copiar y rellenar)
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

## Después de recibir la respuesta
1. Revisa el diff tú mismo. 2. Aplica en `src/`. 3. Ejecuta `verificar.bat`.
4. Si falla, vuelve al mismo chat con el error exacto y la función afectada.
5. Smoke manual si aplica. 6. Actualiza contrato/changelog. 7. Commit/copia. 8. Cierra el chat.
