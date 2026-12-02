# Pruebas smoke — Scrcpy WiFi (con un celular real, tras cada cambio)

Marcar ✅/❌. Si algo falla: revertir al commit/copia anterior; no abrir otra consulta cara.
Las pruebas 1–2 no necesitan celular; las demás sí (USB, con depuración USB activa).

0. [ ] (Solo la primera vez) Si sale SecurityError / "is not digitally signed": es la política
       de ejecución de Windows, no el código. Ver README.md → «Solución de problemas»,
       o usa directamente `build.bat` / `pruebas.bat`.
1. [ ] `pwsh -File build.ps1` (o `build.bat`) termina sin errores de sintaxis.
2. [ ] `pwsh -NoProfile -File tests/pruebas.ps1` (o `pruebas.bat`) → todas en verde.
3. [ ] El lanzador abre la ventana principal sin errores (revisar logs/scrcpy_wifi_herramienta.log).
4. [ ] Lista el celular USB con modelo y serie correctos.
5. [ ] Con "auto" marcado: conecta por WiFi solo y el estado se pone verde ("YA PUEDES DESCONECTAR EL CABLE USB").
6. [ ] Desconectando el cable USB, el dispositivo WiFi sigue en la lista y seleccionado.
7. [ ] "Ver reporte" muestra banda WiFi (2.4/5/6 GHz), velocidad, RSSI y ping.
8. [ ] "Lanzar scrcpy" con un celular: se ve el video y el título de ventana es "Modelo - ID".
9. [ ] Con dos celulares seleccionados: lanza sesiones en ambos.
10. [ ] Se crea un log por lanzamiento en logs/ (si "Guardar log" está marcado) con el comando en la cabecera.
11. [ ] Al cerrar scrcpy normalmente, el reporte dice "scrcpy cerrado: ...".
12. [ ] Provocar un error (p. ej. `--flag-inexistente` en Argumentos extra): el reporte muestra el código de error y las últimas líneas del log.
13. [ ] Marcar "Duplicar audio": la fuente cambia sola a playback y "Sin audio" se desmarca.
14. [ ] Cerrar y reabrir el lanzador: todos los ajustes persisten (scrcpy_wifi.ini).
15. [ ] "Desconectar WiFi" quita el dispositivo; sin dispositivos muestra el mensaje de ayuda; al cerrar no quedan procesos scrcpy huérfanos.

## Cámara (requiere Android 12+ y scrcpy con soporte de cámara)
16. [ ] Fuente=Pantalla: el comando y el comportamiento anterior no cambian.
17. [ ] Fuente=Camara, id=1, 1280x720, 30 fps, Sin audio y Solo ver: el comando contiene los flags de cámara y NO contiene `--max-size` si elegiste resolución de cámara.
18. [ ] Verifica los IDs reales con `scrcpy -s ID --list-cameras`; 0/1 no son universales. Prueba frontal y trasera.
19. [ ] Una resolución no soportada produce error visible de scrcpy/log, no cierra el lanzador.
20. [ ] Cierra y reabre: los cuatro ajustes de cámara persisten. Un INI antiguo sin esas claves abre en modo pantalla.

## Perfiles
21. [ ] Crear perfil con nombre, descripción y argumentos; aparece en la lista y se guarda en JSON.
22. [ ] Cerrar/reabrir: el perfil sigue ahí. Editar nombre/argumentos conserva el mismo registro (no duplica).
23. [ ] Usar: reemplaza Argumentos extra y actualiza el comando; NO lanza scrcpy hasta pulsar Lanzar.
24. [ ] La descripción no aparece en el comando. Cancelar Eliminar no borra; confirmar sí borra.
25. [ ] Nombre duplicado, perfil vacío, comillas sin cerrar y `scrcpy.exe ...` se rechazan con mensaje claro.
26. [ ] Con un JSON corrupto de prueba (copia previa), la app informa y no lo sobrescribe. Restaura después tu copia.
27. [ ] El lanzador sigue aportando `-s` y `--window-title`; el perfil no debe incluirlos.

## Lanzamiento directo, sin cmd.exe (ADR 0002)
28. [ ] Con "Guardar log": la consola no se ve; al cerrar scrcpy, el `.log` tiene cabecera (celular, ID, comando) y la salida de scrcpy, y no quedan `.out`/`.err` en `logs/`.
29. [ ] Sin "Guardar log": se ve la consola de scrcpy y se cierra sola al cerrar la ventana de video.
30. [ ] Fallo sin log (p. ej. `--flag-inexistente` en Argumentos extra): el reporte muestra el código de error y "Activa el log para ver el detalle".
31. [ ] Dos celulares a la vez con log (repetir 3 veces; sale "Lanzando 1 de 2" y la GUI responde durante la pausa de 3 s): dos `.log` distintos, cada uno con su celular; cerrar uno no afecta al otro y el reporte nombra a cada uno.
32. [ ] Mientras scrcpy corre con log, la salida está en `<log>.out`/`.err` (el `.log` solo tiene la cabecera): es lo esperado.
33. [ ] `--flag-inexistente & echo hola` en Argumentos extra: scrcpy da error de argumento y no se ejecuta nada más.
