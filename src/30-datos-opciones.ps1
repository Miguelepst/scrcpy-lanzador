# ============================================================
# Modulo 30 - DATOS: opciones de scrcpy y ayuda de fuentes de audio
# $opts: una entrada por checkbox (Id, Flag, Text, Def, Ctl, Aud, Help).
# $ayudaSrc: textos de ayuda por fuente de audio.
# PUNTO DE EXTENSION: agregar una opcion = agregar una entrada aqui.
# ============================================================
$ayudaSrc = @{
    'Por defecto'      = 'No se envia --audio-source: scrcpy usa "output" (todo el audio del celular).'
    'output'           = 'Audio de salida completo del celular (lo que suena por altavoz o auriculares). Es el valor por defecto; mientras transmite, el celular queda en silencio.'
    'playback'         = 'Captura el audio que reproducen las apps (Android 13 o superior; algunas apps pueden excluirse). Es la unica fuente que permite --audio-dup (que siga sonando en el celular).'
    'mic'              = 'Microfono del celular con su procesado normal (cancelacion de ruido, ganancia automatica). Sirve para usar el celular como microfono del PC.'
    'mic-unprocessed'  = 'Microfono sin procesar (sin filtros ni ganancia automatica) si el celular lo soporta: sonido mas crudo y fiel. Combinalo con --no-video para usarlo solo como microfono.'
    'voice-performance'= 'Fuente pensada para actuaciones en vivo (karaoke, monitoreo en tiempo real) con baja latencia. Depende del modelo y la version de Android.'
}

# ---------------- Opciones de scrcpy ----------------
# Ctl = requiere control (se ignora con --no-control); Aud = requiere audio (se ignora con --no-audio)

$opts = @(
    @{ Id='k';         Flag='-K';                    Text='Teclado fisico del PC (UHID)';          Def=$false; Ctl=$true;  Aud=$false;
       Help='Simula un teclado fisico USB en el celular (UHID): escribes con el teclado del PC como si estuviera conectado al celular. Funciona tambien por WiFi. Necesita una version reciente de scrcpy.' },
    @{ Id='m';         Flag='-M';                    Text='Mouse fisico del PC (UHID)';            Def=$false; Ctl=$true;  Aud=$false;
       Help='Simula un mouse fisico (UHID): aparece un puntero en el celular y se mueve con el mouse del PC. Necesita una version reciente de scrcpy.' },
    @{ Id='screenoff'; Flag='-S';                    Text='Apagar pantalla del celular';           Def=$false; Ctl=$true;  Aud=$false;
       Help='Apaga la pantalla fisica del celular mientras transmite. Ahorra bateria; el control desde el PC sigue funcionando.' },
    @{ Id='awake';     Flag='-w';                    Text='Mantener celular despierto';            Def=$false; Ctl=$true;  Aud=$false;
       Help='Evita que el celular se bloquee por inactividad mientras scrcpy esta abierto. Solo actua cuando el celular esta enchufado/cargando.' },
    @{ Id='touches';   Flag='-t';                    Text='Mostrar toques en pantalla';            Def=$false; Ctl=$true;  Aud=$false;
       Help='Muestra en el celular un punto donde se toca la pantalla (util para tutoriales y grabaciones).' },
    @{ Id='ontop';     Flag='--always-on-top';       Text='Ventana siempre encima';                Def=$false; Ctl=$false; Aud=$false;
       Help='Mantiene la ventana de scrcpy por encima de las demas ventanas.' },
    @{ Id='full';      Flag='-f';                    Text='Pantalla completa';                     Def=$false; Ctl=$false; Aud=$false;
       Help='Abre scrcpy en pantalla completa.' },
    @{ Id='h265';      Flag='--video-codec=h265';    Text='Codec H.265 (menos ancho de banda)';    Def=$false; Ctl=$false; Aud=$false;
       Help='Usa el codec de video H.265: misma calidad con menos ancho de banda, bueno para WiFi. Requiere que el celular lo soporte; si falla, desmarcalo.' },
    @{ Id='poweroff';  Flag='--power-off-on-close';  Text='Apagar pantalla al cerrar';             Def=$false; Ctl=$true;  Aud=$false;
       Help='Apaga la pantalla del celular al cerrar scrcpy.' },
    @{ Id='noss';      Flag='--disable-screensaver'; Text='Evitar protector de pantalla del PC';   Def=$false; Ctl=$false; Aud=$false;
       Help='Evita que Windows active el protector de pantalla o apague el monitor mientras scrcpy esta abierto.' },
    @{ Id='nocontrol'; Flag='--no-control';          Text='Solo ver (sin controlar)';              Def=$false; Ctl=$false; Aud=$false;
       Help='Sin control del celular: no envia teclado, mouse ni toques. Menos carga y sin riesgo de tocar algo sin querer. Con esta opcion se ignoran -K, -M, -S, -w, -t y apagar al cerrar.' },
    @{ Id='novideo';   Flag='--no-video';            Text='Sin video (no abre ventana)';           Def=$false; Ctl=$false; Aud=$false;
       Help='Sin imagen: no abre ventana ni transmite video. Ideal para usar solo el audio (por ejemplo el microfono del celular como microfono del PC). Ahorra mucho ancho de banda y CPU.' },
    @{ Id='noaudio';   Flag='--no-audio';            Text='Sin audio (evita lios con Voicemeeter)'; Def=$true; Ctl=$false; Aud=$false;
       Help='No transmite audio. Viene marcado por defecto para evitar conflictos con Voicemeeter. Si eliges una fuente, codec o buffer de audio, se desmarca solo.' },
    @{ Id='audiodup';  Flag='--audio-dup';           Text='Duplicar audio (suena tambien en el celular)'; Def=$false; Ctl=$false; Aud=$true;
       Help='Duplica el audio: suena en el PC y tambien sigue sonando en el celular (por defecto el celular queda en silencio). Solo funciona con la fuente "playback" (Android 13 o superior); al marcarlo se elige playback automaticamente.' },
    @{ Id='acodec';    Flag='--audio-codec=raw';     Text='Audio sin compresion (menor latencia)'; Def=$false; Ctl=$false; Aud=$true;
       Help='Audio sin compresion (PCM crudo): menor latencia y mejor calidad, a cambio de mas ancho de banda (unos 1.5 Mbps, sin problema por WiFi 5 GHz).' }
)
