# Blindaje: cómo crecer sin perder mantenibilidad

## La idea correcta y su límite
Tu analogía del edificio es útil: piezas pequeñas e interfaces estables permiten cambiar una pieza
sin leer el edificio entero. Pero ningún diseño garantiza software “eterno”. Lo realista es diseñar
para que el costo de un cambio dependa del **radio de impacto**, no de la edad total del proyecto.
Eso exige disciplina continua, pruebas y revisiones; no ocurre solo por tener módulos pequeños.

## Carriles obligatorios
1. **Contrato antes de código.** Nombres, entradas, salidas, datos persistentes y errores acordados.
2. **Dirección de dependencias.** Datos/motor no conocen botones. Layout no guarda JSON ni lanza procesos.
   Solo orquestación/eventos unen mundos. Una nueva característica no debe “colarse” en un módulo ajeno.
3. **Tamaño acotado.** Aviso a las 250 líneas por módulo; bloqueo a las 300. Contrato >180 líneas:
   dividir en índice raíz + contratos por dominio. El índice raíz no debe convertirse en otro monolito.
4. **Puerta local automática.** `verificar.bat` = build + regresiones + `tools/auditar.ps1`.
   La auditoría no usa IA ni red: revisa ASCII, sintaxis, tamaños, funciones duplicadas, módulos en el
   contrato y que `dist/` no esté viejo respecto a `src/`.
5. **Datos versionados y compatibles.** INI: claves nuevas opcionales. JSON de perfiles: `SchemaVersion`.
   Leer datos antiguos debe tener prueba. Un archivo corrupto se informa y no se pisa silenciosamente.
6. **Historial externo.** Git o copias fechadas. Un commit por tarea aceptada. Logs, INI y perfiles
   personales no se suben al repositorio (`.gitignore`). La memoria del chat no es el historial del proyecto.
7. **Definición de terminado.** Código + prueba automática + smoke si aplica + contrato/changelog actualizados.
   Si falta una pieza, la tarea no está terminada aunque la GUI “se vea bien”.
8. **Cambios pequeños y reversibles.** Una tarea, un chat, un diff revisado, un commit. Nada de refactor oportunista.

## Qué te faltaba nombrar
- **Pruebas de caracterización:** antes de cambiar, fija el comportamiento actual que debe conservarse.
- **Migraciones:** cambiar un esquema sin leer datos viejos rompe usuarios aunque el código compile.
- **Deuda técnica visible:** anótala en CHANGELOG o en un ticket; no la escondas en un chat largo.
- **Pruebas manuales de GUI:** Linux/Pwsh puede probar lógica, pero no demuestra que WinForms se vea bien en Windows.
- **Límites de seguridad:** un CRUD de argumentos no es un sandbox. Esta versión rechaza ejecutables y operadores
  de shell en perfiles, pero el campo libre `Argumentos extra` y el lanzamiento actual vía `cmd.exe` siguen siendo
  una superficie de riesgo si pegas texto no confiable. No importes perfiles de terceros sin revisar.
  Migrar el lanzamiento a `ProcessStartInfo.ArgumentList` es una tarea futura separada, con sus propias pruebas.
- **Agnosticismo de IA:** se logra con texto plano, contratos, pruebas y comandos estándar; no con una memoria
  privada de un proveedor. Cualquier motor debe poder trabajar con contrato + módulo + prueba.

## Cuándo dividir un contrato
Si `CONTRATOS.md` empieza a ser largo, crea por ejemplo:
- `CONTRATOS.md`: índice y reglas globales, corto.
- `docs/contratos/dispositivos.md`, `camara.md`, `perfiles.md`, `lanzamiento.md`.
Una tarea pega el índice corto y el contrato de su dominio, no todos los dominios.
Los tests siguen siendo la comprobación ejecutable de que el contrato no miente.

## Git mínimo (una vez)
```powershell
git init
git add .gitignore .githooks src launcher tests tools build.ps1 build.bat pruebas.bat verificar.bat *.md original
git commit -m "base: lanzador modular verificado"
```
Después de cada tarea aceptada:
```powershell
git diff
git add <archivos-de-la-tarea>
git commit -m "feat(perfiles): validacion de argumentos"
```
Si no usas Git, copia la carpeta del proyecto a `backups/AAAA-MM-DD_tarea/` antes de integrar.
No guardes solo el `.ps1` generado: guarda también fuentes, pruebas y contratos.
