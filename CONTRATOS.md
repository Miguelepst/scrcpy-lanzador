# CONTRATOS — Scrcpy WiFi

> Mapa para humanos y para IA. Pegar este archivo + SOLO los módulos de la tarea.
> Si cambian firmas, controles, claves persistentes o dependencias, actualizar aquí.
> No es una memoria de chat: es documentación versionada del código actual.

## Reglas globales
- PowerShell 7, Windows 11, WinForms. Código `.ps1` de `src/` en ASCII.
- Editar `src/`; `build.ps1` concatena en orden numérico a `dist/scrcpy_wifi.ps1` y copia `launcher/scrcpy_wifi.vbs` (principal) y `launcher/scrcpy_wifi.bat` (respaldo) a `dist/` (CRLF).
- Motor/datos no dependen de controles WinForms. GUI de layout no persiste ni lanza procesos.
- Orquestación conecta GUI y motor. Eventos solo delegan; no contienen lógica de negocio.
- Colores: solo vía `Get-ColorTema` (36); una ventana nueva llama `Set-TemaControl $f $script:TemaActual` al crearse y una lista nueva se añade al `foreach` de `Apply-Tema` (53). Un tema nuevo = una entrada en `$script:Temas`; `pruebas-temas.ps1` valida contraste y claves.
- No renombrar API pública ni claves persistentes sin migración y prueba de compatibilidad.
- Puerta local: `verificar.bat` (build + tests + auditoría). Luego smoke manual si aplica.
- No pegar el proyecto completo ni `dist/` en un chat. No pedir refactorizaciones oportunistas.

- Estado `$script:`: una variable se asigna solo en el modulo que la define (su bloque de estado o sus funciones). Los demas modulos la leen y, para cambiarla, llaman a una funcion del modulo dueno.
- Procesos auxiliares (adb, du, etc.; no aplica a la sesion de scrcpy ni a copiar/mover): tienen tope de tiempo (en tamanos: PC 8 s y 10 GB, celular 20 s; `$script:TamLimiteMs`, `$script:TamLimiteCelMs` y `$script:TamTopeBytes` en 32b), paralelismo maximo 3 y sin tope propio de cola (la acotan los 3 en paralelo y los 8 s (PC) o 20 s (celular) por carpeta; un tope de cola no esta implementado: su valor se decide tras medir). Al cambiar de contexto (carpeta, dispositivo) se descarta lo pendiente y se cortan las lecturas y listados en curso, nunca las escrituras; el resultado va a cache por clave completa (lado + id + ruta). El id del dispositivo se guarda al listar; no se vuelve a buscar en la seleccion de la GUI.
- Motor sin GUI con adb, funciones nuevas: devuelve `@{...; Estado}` con ok | error (caso esperado: adb ausente, dispositivo offline, ruta invalida) | tiempo (supero el tope de tiempo) | tope (alcanzo el limite de cola o tamano); solo los fallos inesperados lanzan. Las existentes que lanzan (p. ej. `Get-EntradasCelular`) migran solo con migracion y prueba.

## Estado y rutas
`$ScriptDir`, `$IniFile`, `$LogDir`, `$ToolLog`, `$Port`, `$Adb`, `$ScrcpyExe`.
`$script:Devs`, `PendNuevos`, `PendMsgs`, `Procs`, `Ocupado`, `Llenando`, `Cargando`, `LvSig`, `UltEstado`, `ReporteInicial`.
Perfiles: `$script:Perfiles` (lista en memoria, creada por 67). Dispositivo: `{Id,Tipo,Estado,Modelo,Serie}`.

## Módulos
### 00-inicio.ps1 [estable]
Entorno WinForms, excepciones, rutas y estado. Sin funciones públicas.
### 10-utilidades.ps1 [estable]
`Write-Log`, `Run-Adb`, `Get-Rx`, `Wait-Ms`. Todo adb pasa por `Run-Adb`.
### 20-adb.ps1 [estable]
`Get-Dispositivos`, `Get-Twin`, `Get-IpWifi`, `Conectar-Wifi`, `Conectar-Lista -Progreso <scriptblock>`.
### 25-reporte.ps1
`Get-Reporte -id <string>` → texto multilinea de conexión.
### 30-datos-opciones.ps1
`$opts`: 15 checkboxes `{Id,Flag,Text,Def,Ctl,Aud,Help}`. Nueva opción booleana = una entrada.
Hasta 16 caben en el layout actual; la 17ª exige cambiar 45. `$ayudaSrc`: ayuda de fuentes de audio.
### 31-perfiles.ps1 [datos, sin GUI]
`Get-Perfiles` → lista; `Save-Perfil -Id -Nombre -Descripcion -Argumentos` → perfil;
`Remove-Perfil -Id`; `Split-PerfilArgs` → tokens; `Test-PerfilArgs` → valida o lanza error.
Helpers internos: `Get-PerfilStorePath`, `Write-PerfilStore`. Archivo ausente = lista vacía.
JSON corrupto o versión desconocida: error, NO sobrescribir. Escritura con `.tmp` y respaldo `.bak`.
Solo argumentos scrcpy; rechaza ejecutables, shell, `-s/--serial/--window-title` y `--camera-size` + `--max-size/-m`.
### 32-transfer-listado.ps1 [datos, sin GUI]
`$script:CarpetaCelular` (`/sdcard/Download/ScrcpyLanzador`); `Get-CarpetaRecibidos -Base` → `<Base>\transferencias\recibidos`.
`Test-RutaCelular` (absoluta, sin `..` ni control), `ConvertTo-ShQuote`, `Join-RutaCelular`, `Get-PadreCelular`, `ConvertFrom-LsCelular`.
`Get-EntradasCelular $id $ruta` y `Get-EntradasPc $ruta` → `@{Nombre,Tipo(dir|file|link),Tam,Fecha}`, carpetas primero; error = excepción con la causa.
Celular: `ls -lA '<ruta>/'` (toybox, Android 6+); en Android 11+ `Android/data` y `Android/obb` no se pueden listar.
### 33-transfer-copia.ps1 [motor, sin GUI]
`Test-ExisteCelular`, `Get-NombreAlterno $nombre $existe $esCarpeta` (`x (2).ext`), `Get-ComandoTransfer` → args de `adb push|pull` (puro).
`Invoke-Transfer -Id -Sentido Enviar|Recibir -Items @{Origen,Nombre,Tipo} -DirDestino -Conflicto -Progreso -Ejecutar` → `{Hechos,Omitidos,Errores,Cancelado}`.
`-Conflicto` recibe `{Nombre,Tipo,Destino}` y devuelve `Sobrescribir|Omitir|Ambos|Cancelar` (texto u objeto `{Accion,Todos}`); sin callback = Omitir (nunca pisa).
Carpeta existente + Sobrescribir = fusión. `-Ejecutar` es inyectable (la GUI pondrá uno asíncrono). Sin cmd.exe: el shell del celular solo recibe rutas con `ConvertTo-ShQuote`.
### 33b-abrir.ps1 [motor, sin GUI]
`Test-ArchivoAbrible $nombre` (pura; bloquea programas y scripts: `.exe .bat .cmd .ps1 .vbs .js .msi .lnk .jar .reg` y similares, lista en `$script:ExtBloqueadas`), `Get-RutaTempAbrir $base $id $rutaCel $nombre` (pura: `<base>\<hash>\<nombre>`), `Test-ErrorSinAsociacion` (pura: Win32 1155), `Get-TextoSinAsociacion`.
`Open-ArchivoPc $ruta [-Ejecutar] [-AbrirCon]` → `@{Estado ok|bloqueado|sinprograma|error; Mensaje}` (`Start-Process` = programa por defecto de Windows; sin programa asociado abre ademas la ventana 'Abrir con' y el mensaje explica la asociacion). `Clear-TempAbrir $base` (solo borra una carpeta que termine en `scrcpy-lanzador\abrir`).
### 34-transfer-gestion.ps1 [motor, sin GUI]
`Test-NombreEntrada`, `Test-RutaCelularProtegida` (/, /sdcard, almacenamientos, Android/data), `Test-RutaPcProtegida`, `Get-ModoBorradoPc` (`Papelera` si la unidad es fija; si no, `Permanente`).
`New-CarpetaPc $dir $nombre` y `New-CarpetaCelular $id $dir $nombre` → ruta; `Remove-EntradaPc $ruta [-Enviar]` (Papelera; ejecutor inyectable) y `Remove-EntradaCelular $id $ruta` (`rm -rf`, irreversible).
B2d: `Rename-EntradaPc $dir $viejo $nuevo` y `Rename-EntradaCelular $id $dir $viejo $nuevo` (`mv`) → ruta nueva. Validan con `Test-NombreEntrada`, rechazan rutas protegidas y NUNCA pisan un nombre existente (`Ya existe`). Solo en PC se permite cambiar únicamente mayúsculas (Windows no distingue); el celular sí distingue.
B3 (mismo panel): `Test-DestinoEnOrigen $origen $dirDestino $esPc` (pura) y `Move-EntradaPc $origen $dirDestino [-Copiar]` / `Move-EntradaCelular $id $origen $dirDestino $esCarpeta [-Copiar] [-Ejecutar]` (`mv` / `cp -r`; `-Ejecutar` inyectable, la GUI pone el async de 68) → ruta nueva, o `$null` si mover no cambia nada (ya está en esa carpeta). NUNCA pisan: si el nombre existe usan `Get-NombreAlterno` (`x (2)`). Rechazan origen protegido, carpeta dentro de sí misma, destino que no es carpeta y celular desconectado (`Celular no disponible`).
Todo error es excepción con la causa; el fallo de `mkdir`/`rm`/`cp` se detecta por la salida (`$script:RxFalloShell`). Sin cmd.exe: rutas solo con `ConvertTo-ShQuote`.
### 35-gui-helpers.ps1
`Set-Estado`, `Set-EstadoColor $tipo` (ok|err|warn, color de la paleta; guarda `$script:EstadoTipo`), `Set-Reporte`, `Set-DoubleBuffer`, `New-Label`, `New-Button`, `New-Combo`, `Add-Ayuda`.
### 36-temas-datos.ps1 [datos, sin GUI]
`$script:Temas` (paletas hex: `Claro`, `Oscuro` = azul pizarra, `Oscuro comodo` = gris cálido; un tema nuevo = una entrada con las mismas 22 claves: fondos, textos, estados ok/err/warn, `Seleccion`/`SelInact`, `Cabecera`, `TextoDes`, `Acento`), `$script:TemaActual`. `Get-TemaNombres`, `Resolve-TemaNombre` (vacío o desconocido = `Claro`), `Get-TemaPaleta`, `Get-ColorTema $clave [$tema]` → `Color`, `Get-Luminancia`, `Get-Contraste $hexA $hexB` (WCAG). Todo color de la GUI sale de aquí; ningún módulo pone colores sueltos.
### 37-gui-scroll.ps1 [helper GUI]
`Get-PasosHorizontal $delta` (pura: positivo = derecha; cada muesca = 3 pasos), `Invoke-ScrollHorizontal $lv $pasos` (WM_HSCROLL con `ScrollWin32.SendMessage`; el tipo se compila al primer uso con `Initialize-ScrollWin32`, no al arrancar), `Invoke-RuedaHorizontal $lv $e` (solo actúa con Shift). No guarda datos ni lanza procesos.
### 38-gui-splash.ps1 [helper GUI]
`Get-SplashTexto` y `Get-SplashTema $ini` (puras; el tema guardado en el INI, sin INI o desconocido = `Claro`), `Show-Splash` (ventana sin bordes, Opacity 0 hasta pintarse, colores del tema guardado con `Get-ColorTema`; si falla no lanza y la app abre igual; `$script:SinSplash = $true` la desactiva, para pruebas), `Close-Splash` (no-op sin splash), `Get-SplashDueno` / `Remove-SplashDueno` (dueno oculto: 90 abre la principal con `ShowDialog($dueno)`, porque sin el, cerrar la splash destruye la principal; `$null` sin splash = `ShowDialog()` normal). Estado: `$script:Splash`, `$script:SplashDueno`. Excepcion a 'solo funciones': su ultima linea llama `Show-Splash` al cargar, antes de que 40-47 creen los controles (ADR 0005 pilar B, ADR 0006). La cierra 70 (Shown, tras hacer visible la principal) o el catch de 90. No guarda datos ni lanza procesos.
### 40-gui-ventana.ps1 [layout]
Ventana, estado, pestañas `$tp1..$tp4`, lista `$lv`, reporte, comando y botones principales, selector `$cbTema` (fila inferior; items = `Get-TemaNombres`).
### 45-gui-opciones.ps1 [layout]
`$chk`, `$cbBit`, `$cbSize`, `$cbFps`, `$cbSrc`, `$cbBuf`, `$cbLog`, `$chkLog`, `$txtExtra`.
Índice 0 = por defecto/sin límite. `$txtExtra` se añade al final del comando.
### 46-gui-camara.ps1 [layout]
`$cbVid` (0 pantalla, 1 cámara), `$cbCamId`, `$cbCamSize`, `$cbCamFps`, ayuda.
IDs y resoluciones dependen del dispositivo; no prometer que 0/1 o 1080p funcionen en todos.
### 47-gui-perfiles.ps1 [layout]
`$lbPerfiles`, `$txtPerfilNombre`, `$txtPerfilDesc`, `$txtPerfilArgs`,
`$btnPerfilNuevo/Guardar/Eliminar/Usar`, `$lblPerfilEstado`. Sin lógica.
### 48-gui-ftp.ps1 [layout]
Agrega `$tp5` 'Archivos (FTP)' a `$tabs` (no toca 40). Por panel: `$lblFtpPc/$txtFtpPc/$btnFtpPcUp/$lvFtpPc` y `$lblFtpCel/$txtFtpCel/$btnFtpCelUp/$lvFtpCel`; `$btnFtpPcNueva/$btnFtpCelNueva` ('Nueva carpeta' junto al titulo); `$btnFtpPcHome/$btnFtpCelHome` ('Home' junto a la ruta); las listas tienen `LabelEdit`, 5 columnas (Nombre, Tamano, Fecha, Tipo, Size), filtros `$cbFiltroPc`/`$cbFiltroCel`, globo `$ttFtp` y timer `$tmrTam` (los usan 51 y 70). Paneles de 460 px; la ventana (40) mide 960; `$btnFtpRef`, `$lblFtpInfo`. Sin logica.
### 49-ftp-ui.ps1 [orquestación]
`Format-Tam`, `Get-PadrePc` (puras), `Get-FtpDispositivo` (primer seleccionado en estado `device`), `Fill-FtpLista $lvCtl $entradas $lado` (lista ya ordenada), `Update-FtpPc`, `Update-FtpCel`, `Enter-FtpTab`, `Open-FtpItem 'pc'|'cel'`, `Go-FtpUp`, `Go-FtpRuta`, `Go-FtpHome 'pc'|'cel'` (PC = perfil del usuario, celular = `/sdcard`).
Estado: `$script:FtpRutaPc` (inicio: perfil del usuario), `$script:FtpRutaCel` (inicio: `/sdcard`). Cada item de lista guarda su entrada `{Nombre,Tipo,Tam,Fecha}` en `Tag`.
B2a: `Get-FtpSeleccionados`, `Get-FtpMensajeBorrar` (pura), `Remove-FtpSeleccion` (PC: Papelera; celular: `rm -rf`), `New-FtpCarpeta`. El renombrado (B2d) vive en 66. La copia vive en 68. Si el listado nuevo falla, se vuelve a la ruta anterior y se avisa. Celular ocupado = no lista.
### 50-ajustes.ps1
`Get-ScrcpyArgs` → string; `Audio-Tocado`; `Save-Ajustes`; `Load-Ajustes` (también `tema`: valor desconocido o ausente = `Claro`).
Cámara solo emite flags si `$cbVid` ≠ 0. `--camera-size` excluye `--max-size`,
incluso si `--camera-size` viene en Argumentos extra. INI antiguo sin claves cámara = pantalla.
### 51-ftp-orden.ps1 [orquestación]
Puras: `Get-FtpOrdenado $entradas $col $asc [$lado]` (carpetas primero; cols 0 Nombre, 1 Tamano, 2 Fecha, 3 Tipo, 4 Size), `Get-FtpFiltrado $entradas $filtro` (Todos|Carpetas|Archivos|Enlaces), `Get-FtpTooltip $e [$lado]`, `Format-FtpSize $lado $e`, `Get-FtpBytes`, `Get-FtpTipoTexto`. GUI: `Invoke-FtpRefrescar 'pc'|'cel'` (filtro+orden+llenado; si ordena por Size encola carpetas), `Invoke-FtpOrdenar $lado $col` (clic: misma columna invierte), `Set-FtpEncabezados` (^ / v), `Add-FtpTamano $lado $e` (encola), `Invoke-TamanoTick` (lo llama `$tmrTam` de 48), `Update-FtpTooltip $lado $ev`, `Hide-FtpTooltip`. Cola: `$script:TamCache` por ruta completa (lado + id + ruta), `$script:TamCola`, `$script:TamEnCola`, `$script:TamActual`. Estados de carpeta: ok, tope (> 10 GB en PC), tiempo (8 s PC, 20 s celular), error. `$script:TamActivos` guarda trabajos del PC (runspace) y del celular (`du`); `Invoke-TamanoPaso` los lee con `Read-Tamano` y `Limpiar-FtpTamanos` los corta con `Stop-Tamano`.

### 32b-tamanos.ps1 [motor, sin GUI]
`Get-TamanoPc $ruta [$tope] [$limiteMs]` (PC: suma recursiva, corta al pasar 10 GB o 8 s; sincrona, la usa el runspace); `Start-TamanoPc $ruta [$tope] [$limiteMs]` (la misma suma en un runspace aparte, no bloquea la GUI) y `Read-TamanoPc $job` (`$null` mientras corre; a los 8 s + 1 s de gracia corta y devuelve `tiempo`); `Read-Tamano $job` y `Stop-Tamano $job` (despachan por `$job.Tipo`: `pc` o celular); `ConvertFrom-DuCelular $txt $codigo` (puro: `du -s -k` a bytes); `Start-TamanoCelular $id $ruta` (adb `du` en proceso aparte, no bloquea); `Read-TamanoCelular $job` (`$null` mientras corre; corta y devuelve `tiempo` a los 8 s). Resultado `@{Bytes;Estado}`.

### 53-temas.ps1 [orquestación]
`Apply-Tema $nombre` (aplica al instante a `$form`: colores por tipo de control, cajas de ayuda y estado, filas de `$lv`, pestañas; no guarda), `Set-TemaControl $raiz $tema` (recorre cualquier ventana; lo usa 69 al crear sus ventanas), `Set-TemaEspeciales`, `Set-ListaColores`, `Set-TemaPestanas`, `Draw-TemaTab`.
Nativos: `Set-TemaTitulo` pide el modo oscuro de la barra de título (DWM) y `Set-TemaClasico` quita el estilo visual de las barras de progreso para que respeten el color. Límites de WinForms, documentados: scrollbars y marco de las pestañas son del sistema y quedan claros; la barra de título depende del Windows del usuario. Pestañas con dibujo propio solo en temas oscuros (`SizeMode Fixed`, 5 × 136 px); cajas de texto con borde de una línea en oscuro. `MessageBox`/`InputBox` quedan claros. No sigue el tema de Windows ni edita colores.
### 54-temas-lista.ps1 [orquestación]
`Set-ListaTema $lista $oscuro` activa el dibujo propio (owner-draw) en `$lv`, `$lvFtpPc`, `$lvFtpCel` y `$lbPerfiles` solo en temas oscuros; Claro vuelve al dibujo del sistema. `Draw-ListaCabecera`, `Draw-ListaCelda` (selección con foco `Seleccion`, sin foco `SelInact`, deshabilitada `TextoDes`, filas de fallo con su color) y `Draw-ListBoxTema`. Handlers cableados una sola vez (`$script:ListaTemaHook`). Lo llama 53. `MessageBox`/`InputBox` quedan claros. No sigue el tema de Windows ni edita colores.
### 55-ui-estado.ps1
`Get-Seleccion`, `Update-Cmd`, `Update-Botones`, `Disable-Acciones`, `Ayuda-Src`.
### 60-lista-ui.ps1
`Fill-Lista`, `Refresh-Lista` (filas que no están en `device` usan el color `Fallo` de la paleta). Guards de ocupación y anti-parpadeo.
### 65-sesiones.ps1
`Get-LanzamientoScrcpy $d $argsStr $logFile $exe $dir` → `{Params, Comando}` (pura; `Params` es el splat de `Start-Process`).
`Get-PausaLanzamiento $i $n` → ms (3000 entre celulares; 0 con uno solo o tras el ultimo; evita la carrera al abrir el tunel de adb).
`Join-LogsTemp $log` → `$true` si unio todo (un temporal en uso devuelve `$false`; `Check-Procs` reintenta hasta 5 ticks), `Start-ScrcpySel`, `Check-Procs`. Lanza y vigila; título y serial los aporta el lanzador.
Lanza `$ScrcpyExe` directo (sin `cmd.exe`, sin `|| pause`, sin `>>`). Con log: oculto y salida a `<log>.out/.err`,
que `Check-Procs` une al `.log` al cerrar el proceso (un log por celular). Sin log: consola visible; si falla, aviso de activar el log.
### 66-ftp-renombrar.ps1 [orquestación]
`Rename-FtpItem $lado $e $nuevo` (recorta, ignora vacío o igual, valida, llama al motor 34, refresca; no actúa con `$script:Ocupado`), `Start-FtpRenombrar` (F2 → `BeginEdit`), `Complete-FtpRenombrar $lado $ev` (AfterLabelEdit: siempre `CancelEdit`, aplaza el cambio con `BeginInvoke` en `Invoke-FtpRenombrarPendiente`; estado `$script:FtpRenPend`).
### 67-perfiles-ui.ps1 [orquestación]
`Initialize-PerfilesUI`, `Select-PerfilUI`, `New-PerfilUI`, `Save-PerfilUI`,
`Remove-PerfilUI -Confirmed`, `Use-PerfilUI`; helper `Get-PerfilUISeleccionado`.
Usar REEMPLAZA `$txtExtra` y actualiza vista previa; no lanza scrcpy ni acumula perfiles.
Eliminar requiere confirmación desde 70. La descripción nunca se pasa al comando.
### 68-ftp-copia.ps1 [orquestación]
Copia ENTRE paneles (PC<->celular solo copia, nunca mueve; mover/copiar dentro de un mismo panel vive en 71). `ConvertTo-ArgWin`, `Invoke-AdbAsync` (ejecutor async: `Start-Process` + `Wait-Ms`, mismo contrato que `Run-Adb`; se inyecta en `Invoke-Transfer -Ejecutar`, 33 intacto).
Puras: `Get-FtpSentido pc->cel Enviar|cel->pc Recibir`, `Get-FtpEfectoDrop $destino $origen [$ctrl]` (`Copy|Move|None`; entre paneles `Copy`, mismo panel `Move` o `Copy` con Ctrl; el Explorador solo suelta en `cel`), `Get-FtpOrigenDrop`, `New-FtpItemsCopia`, `ConvertTo-FtpItemsPc`, `Get-FtpResumenCopia`.
`Start-FtpCopia $sentido $items $dirDestino` (pone `$script:Ocupado` y `$script:FtpCopiando`, deshabilita `$tp5`, refresca el panel destino), `Copy-FtpSeleccion`, `Set-FtpPortapapeles`/`Invoke-FtpPegar` (Ctrl+C/V, portapapeles interno `$script:FtpPortapapeles` = `{Lado,Items,DevId,Modo Copy|Move}`; pegar en el mismo lado delega en 71; un corte (`Move`) no se pega en el otro panel: avisa), `Start-FtpArrastre`, `Receive-FtpDrop $destino $e` (recibe el `DragEventArgs`; lo soltado se ejecuta fuera del drag con `BeginInvoke`).
Soltar SOBRE una carpeta del panel destino copia dentro de ella; en espacio vacio o sobre un archivo, a la carpeta abierta. Explorador->PC se ignora; soltar dentro del mismo panel lo toma 71. Con `$script:FtpCopiando` la ventana no se cierra (FormClosing en 70). `Start-FtpCopia` abre y cierra la ventana de progreso de 69.
### 69-ftp-dialogos.ps1 [orquestación]
Dialogos y avisos visuales de la copia (los llaman 68 y 70). `Show-FtpConflicto` (Sobrescribir/Omitir/Ambos/Cancelar + "Aplicar a todos"; Enter = Omitir, X/Esc = Cancelar).
Progreso: `Show-FtpProgreso $total` (ventana no modal: barra n de total, nombre y tiempo con Timer; adb no da %, la barra avanza por item), `Update-FtpProgreso`, `Close-FtpProgreso`; puras `Get-FtpProgresoInfo` (lee el texto `Transfiriendo n de total: nombre` de 33) y `Format-Duracion`.
Las ventanas de conflicto y progreso llaman `Set-TemaControl` al crearse (toman el tema actual). Soltar: `Get-FtpDirDrop $lado $abierta $entrada` (pura: carpeta destino), `Get-FtpItemBajo`, `Set-FtpDropHover`/`Clear-FtpDropHover` (resalta la carpeta bajo el cursor). Estado: `$script:FtpProgreso`, `$script:FtpHover`.
### 70-eventos.ps1
Handlers de controles (Shown cierra la splash de 38; `$cbTema` → `Apply-Tema` + `Save-Ajustes`, salvo durante `Load-Ajustes`), confirmación de borrado, timer 2 s y Shown. Delega en 49/50/55/60/65/67. Rueda con Shift sobre `$lvFtpPc`/`$lvFtpCel` delega en 37.
Arrastre (con resaltado de 69), Ctrl+C/X/V y cierre bloqueado durante la copia o el mover solo delegan en 68/69/71. Home, F2 y AfterLabelEdit solo delegan en 49/66. `Confirm-FtpBorrar` (Supr; MessageBox con 'No' por defecto) y `Request-FtpNuevaCarpeta` (InputBox) viven aquí; la lógica está en 49/34.
### 71-ftp-mover.ps1 [orquestación]
Mover y copiar DENTRO de un mismo panel (PC con PC, celular con celular). `Get-FtpResumenMover $modo $hechos $omitidos $errores` (pura), `Start-FtpMoverCopiar $lado $items $dirDestino 'Move'|'Copy'` (llama al motor 34 por item; PC síncrono, celular con el ejecutor async de 68; pone `$script:Ocupado` y `$script:FtpCopiando`, deshabilita `$tp5`, refresca el panel; un error en un item no detiene a los demás).
`Set-FtpCortar $lado` (Ctrl+X: portapapeles con `Modo='Move'`), `Invoke-FtpPegarMismo $lado` (lo llama `Invoke-FtpPegar` de 68; Move mueve y vacía el portapapeles, Copy duplica con `x (2)`), `Receive-FtpDropMismo $lado $e $bajo` (solo sobre una carpeta; sin Ctrl mueve, con Ctrl copia; se ejecuta fuera del drag con `BeginInvoke` en `Invoke-FtpMoverPendiente`; estado `$script:FtpMoverPend`). Mover entre PC y celular NO existe (solo copia, 68).
### 72-ftp-abrir.ps1 [orquestación]
Doble clic o Enter sobre un ARCHIVO (49 `Open-FtpItem` delega aqui; carpetas siguen entrando; enlaces se ignoran). `Open-FtpArchivo $lado $e`: PC abre directo; celular hace `adb pull` a `$script:AbrirTempBase` (`%TEMP%\scrcpy-lanzador\abrir`) con el ejecutor async de 68 y el progreso de 69, marca la copia de solo lectura (no vuelve al celular) y la abre. Puras: `Get-TipoAbrir`, `Test-ArchivoGrande` (tope `$script:AbrirTopeMB` = 200 MB; mas pide confirmacion con 'No' por defecto en `Confirm-FtpAbrirGrande`). Pone `$script:Ocupado`/`$script:FtpCopiando` y deshabilita `$tp5` mientras baja. 90 llama `Clear-TempAbrir` al iniciar y al cerrar.
### 90-main.ps1
Inicializa perfiles, carga ajustes, aplica el tema (`Apply-Tema`), muestra ventana y registra cierre; abre la principal con `Get-SplashDueno` y limpia con `Remove-SplashDueno`; su catch cierra la splash (`Close-Splash`).

## Persistencia
INI `scrcpy_wifi.ini`: `chk_<Id>`, `bitrate`, `size`, `fps`, `asrc`, `abuf`, `loglevel`,
`vsrc`, `camid`, `camsize`, `camfps`, `extra`, `tema`, `auto`, `log`. Claves nuevas son opcionales al leer; `tema` ausente o desconocido = `Claro`.
JSON `scrcpy_wifi_perfiles.json` v1: `{SchemaVersion:1, Perfiles:[{Id,Nombre,Descripcion,Argumentos}]}`.
Id estable (GUID); Nombre único sin distinguir mayúsculas; editar conserva Id. No borrar el JSON al actualizar código.

## Límites y evolución
Pruebas: mismo tope de 300 líneas por archivo; `tests/pruebas.ps1` orquesta las partes `tests/pruebas-*.ps1`.
Módulo >250 líneas: avisar; >300: dividir antes de integrar. Contrato >180 líneas: índice raíz + contratos por dominio.
Nuevas características grandes: primero contrato y prueba; después módulos. No meter CRUD en 50 ni cámara en 20.
Pruebas de identidad byte a byte sirvieron para la migración inicial; ahora protegen comportamiento, API y datos.
