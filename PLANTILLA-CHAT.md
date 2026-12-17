# Plantilla de chat desechable — Scrcpy WiFi

Un chat nuevo por tarea. Dale a la IA solo lo listado; no `dist/`, logs ni todo `src/`.
Si la IA pide más contexto, que indique la función o contrato concreto que falta.

## Elige tu versión
| Tu IA... | Usa | Qué cambia |
|---|---|---|
| **No ve tu carpeta** (chat web sin acceso a archivos) | Versión A | Tú adjuntas `CONTRATOS.md` y los módulos del mapa; el prompt lleva las reglas completas |
| **Ve tu carpeta** (Claude Project/Code con "Add folder", agentes con acceso al repo) | Versión B | La IA lee `AGENTS.md`, `CONTRATOS.md` y los módulos del mapa por su cuenta; el prompt solo fija tarea, límites y criterios |

## Regla por capas (para tareas que no estan en la tabla)
El prefijo numerico del modulo dice su capa: 00-25 base/adb, 30-34 motor/datos (sin GUI), 35-48 layout,
49-69 y 71-79 orquestacion, 70 eventos, 90 main. Una funcion nueva suele tocar: motor (logica y errores) -> orquestacion
(une GUI y motor) -> 70 (solo delega) -> layout si hay controles nuevos -> su prueba. Lee el contrato de esos modulos;
`pwsh tools/indice-modulos.ps1 -Prefijo <n,n>` da lineas y KB para estimar el costo antes de abrir codigo.
Al cerrar una tarea nueva, anade su fila a la tabla de abajo (la tabla es cache; la regla es la fuente).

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
| Pestaña FTP (layout, navegación, borrar, crear carpeta, renombrar, Home, copiar, mover/copiar en el mismo panel y abrir archivos con doble clic) | `48-gui-ftp.ps1` + `49-ftp-ui.ps1` + `66-ftp-renombrar.ps1` + `35`/`55` (solo lectura) + `34-transfer-gestion.ps1` + `tests/pruebas-ftp.ps1` + `tests/pruebas-gestion.ps1` + `68-ftp-copia.ps1` + `69-ftp-dialogos.ps1` + `71-ftp-mover.ps1` + `33b-abrir.ps1` + `72-ftp-abrir.ps1` + `tests/pruebas-ftp-abrir.ps1` + `tests/pruebas-ftp-copia.ps1` + `tests/pruebas-ftp-mover.ps1` |
| Pestaña FTP: orden, columnas Tipo/Size, filtro y tamano de carpetas | `51-ftp-orden.ps1` + `32b-tamanos.ps1` + `49-ftp-ui.ps1` + `48-gui-ftp.ps1` + `tests/pruebas-ftp.ps1` (4 modulos + prueba, ~530 lineas: pasa por la compuerta de costo) |
| Transferencia de archivos (motor) | `32-transfer-listado.ps1` + `33-transfer-copia.ps1` + `34-transfer-gestion.ps1` + `tests/pruebas-transferencia.ps1` + `tests/pruebas-gestion.ps1` |
| Temas de color (paletas, aplicar, selector, INI `tema`) | `36-temas-datos.ps1` + `53-temas.ps1` + `54-temas-lista.ps1` + `35`/`40`/`50`/`70` + `tests/pruebas-temas.ps1` |
| Splash de arranque (aviso mientras carga) | `38-gui-splash.ps1` + `70-eventos.ps1` (Shown) + `90-main.ps1` (catch) + `tests/pruebas-splash.ps1` |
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
Primero di 'Proyecto: <nombre de .proyecto>, carpeta: <ruta>' y espera mi confirmacion.
Contexto: lee HANDOFF.md, AGENTS.md, CONTRATOS.md y solo [1-3 modulos del mapa].
Antes de editar: estima costo (archivos, KB, minutos) y espera mi OK si es caro.
Criterios de aceptacion:
- [resultado observable 1]
- [resultado observable 2]
- [compatibilidad: que NO debe cambiar]
```
Si la IA no encuentra la carpeta, pide "Add folder" (o el acceso equivalente) antes de responder.
No asume contenido: lee primero. Git lo ejecutas tú.

## Versión mínima: solo sé QUÉ quiero (no sé qué toca)
Usa esto como primer mensaje cuando conoces el objetivo pero no los módulos ni el costo:
```text
Quiero lograr: [una frase, en tus palabras].
No se que modulos toca ni cuanto cuesta. Lee HANDOFF.md, AGENTS.md y CONTRATOS.md, aplica la receta
de AGENTS (capas, indice de modulos) y devuelveme una FICHA antes de editar:
capas y modulos a tocar, costo estimado, fuera de alcance propuesto, criterios de aceptacion
y las decisiones que me tocan a mi (con tu recomendacion). Git lo ejecuto yo.
```
La ficha que te devuelva ES la plantilla Versión B ya rellenada: revísala, corrige lo que no
te cuadre, y respóndele "OK" o con tus cambios. Si falta algo en la ficha, pídelo antes del OK.
Con AGENTS.md (sección 2, paso 0) basta escribir la idea: este texto es opcional. Formato de la ficha: ver abajo.

## FICHA (formato fijo)
La IA la entrega como primera respuesta cuando el primer mensaje trae solo la idea (AGENTS 2, paso 0). Siempre igual, maximo ~15 lineas:
```text
FICHA: [la caracteristica en una frase]
Veredicto: [viable | viable con cambios | no viable] - [motivo en una linea]
Capas y modulos: [prefijos y archivos; lineas y KB segun indice-modulos]
Costo: [n modulos, KB a leer, minutos]; compuerta: [si | no]
Tiempo: [instantaneo | corto | largo: async + aviso de actividad] (ADR 0005)
Incertidumbre: [ninguna | spike necesario: la pregunta de si/no a probar fuera de src/ (AGENTS 2b)]
Fuera de alcance: [lo que NO se toca]
Criterios:
- [resultado observable 1]
- [resultado observable 2]
- [compatibilidad: que NO debe cambiar]
Decisiones mias (con tu recomendacion): 1) [A o B; recomiendo X porque ...]
Espero tu OK. Hasta entonces no edito ni leo mas modulos.
```
Idea demasiado vaga para estimar: no adivina; pregunta lo que falta (maximo 2 preguntas) y deja capas y costo sin rellenar.
'Spike necesario' = el veredicto aun no esta probado: se propone el spike, con su costo, antes de la tarea.
'No viable' = rompe una guarda de AGENTS 4: explica el riesgo, propone la alternativa mas simple y omite el resto de la ficha.
Con tu OK, la ficha pasa a ser la Versión B ya rellenada.

## Si el smoke manual falla
1. No pidas cambios todavía: pide el log filtrado por el prefijo de la funcion (AGENTS §7); si aun no hay log util, la IA anade `[DIAG]` y pide un solo smoke.
2. Con esa linea, un solo cambio. 3. Quita los `[DIAG]` antes del commit (auditar.ps1 los detecta).

## Después de recibir la respuesta
1. Revisa el diff tú mismo. 2. Aplica en `src/`. 3. Ejecuta `verificar.bat`.
4. Si falla, vuelve al mismo chat con el error exacto y la función afectada.
5. Smoke manual si aplica. 6. Actualiza contrato/changelog. 7. Commit/copia. 8. Cierra el chat.
