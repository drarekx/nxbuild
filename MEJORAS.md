# Mejoras pendientes para NX Build

Lista sacada de [LNPANDY/NX2Apple](https://github.com/LNPANDY/NX2Apple) (commit `758569c`, 2 nov 2026; revisada hasta `7da8f256` el 1 dic 2026, ver «Novedades» al final). Su app de Mac
se llama NSPortBuilder y está en `frontend/`. Hace lo mismo que NX Build (una interfaz para
`scripts/build_ipa_from_nsp.py`) y bastante más. Aquí solo está lo que ellos hacen y NX Build no.
Lo he sacado de su README, de `frontend/README.md` y de los comentarios de cabecera de sus archivos Swift.
No he ejecutado su app.

**Lo que NX Build ya tiene:**
- Elegir o arrastrar la carpeta de los NSP, y elegir prod.keys.
- Destino: app de Mac o IPA de iPhone.
- Comprobar la versión de Metal.
- Opciones avanzadas.
- Progreso con `--progress json`: etapas, barra y tiempo restante.
- Log en la ventana y botón de cancelar (señal de interrupción).
- «Mostrar en Finder» y «Abrir logs».
- Ajustes de rutas.
- Ventana de dependencias que comprueba e instala, y venv local.

**Aviso:** algunas mejoras necesitan parches que solo tiene su fork (`patches/`). Nuestro nxnative (`cd859c38`) no tiene
`--shell-framework`, `dm/host/input_map.h` ni `dm/ios/tools/build_shell.sh`. Sí tiene `dm/games/settings.tsv` y
`dm/host/hle_cheats.c`. Las mejoras afectadas llevan la marca **[parche]**.

---

## Prioridad alta: hacen las builds más fiables

1. ✅ **Hecho (1 nov 2026).** **Parar toda la build, no solo Python.** Ellos lanzan el script en su propio grupo de procesos
   (`os.setpgid(0,0)` y luego `execv`) y lo paran con `killpg` (primero SIGTERM y después SIGKILL). También lo paran al cerrar la app.
   - Nosotros mandamos SIGINT solo a Python, así que dotnet, metal, xcodebuild y compañía pueden quedarse vivos.
   - Al cerrar NX Build durante una build, la build no se para.
   - Archivo de referencia: `ContentView.swift:252-284`.
2. ✅ **Hecho (1 nov 2026).** **Explicar por qué ha fallado una build.** Leen el final del log, no solo la última línea, y convierten los fallos típicos
   en un paso siguiente concreto: claves demasiado viejas, NSP dañado, disco desconectado, fallo al instalar…
   Hace falta leer el final del log porque en un NSP dañado la última línea es solo `nx_extract exit code 3`.
   Archivos: `BuildFailure.swift` y `BuildFailureView.swift`.
3. ✅ **Hecho (1 nov 2026).** **Comprobar prod.keys antes de construir.** Descifran con `header_key` la cabecera de cada NCA del NSP o NSZ
   (base, update y DLC) y miran si el archivo tiene las claves de la generación que pide cada uno. Así unas claves viejas
   se ven antes de empezar, no varios minutos después en la extracción. Un XCI no se puede comprobar así y la app lo dice.
   Nunca muestran el valor de una clave. Archivo: `KeyCheck.swift`.
4. ✅ **Hecho (1 nov 2026).** **Avisar si la carpeta de salida está en iCloud u otra nube** (Mobile Documents, CloudStorage, Escritorio o Documentos
   sincronizados). La nube añade atributos a los archivos y codesign falla en el último paso, a veces después de una hora.
   Archivo: `CloudFolder.swift`.
5. ✅ **Hecho (1 nov 2026).** **Arrastrar archivos sueltos.** Se pueden soltar NSP, NSZ, XCI y prod.keys mezclados. Los reparten en base, update y DLC
   según el title ID del nombre. Si los archivos están en varias carpetas, crean una carpeta fija dentro de `<id>_build`
   con un enlace a cada archivo, para que la caché del script no cambie entre builds.
   Archivos: `DropFiles.swift` e `InputStaging.swift`.
6. ✅ **Hecho (1 nov 2026).** **Notificación y barra en el Dock.**
   - Aviso del sistema cuando una build termina o falla con la app en segundo plano. Al pulsarlo se abre el juego o el log.
   - Barra de progreso sobre el icono del Dock.
   - Archivos: `BuildNotifications.swift` y `DockProgress.swift`.
7. ✅ **Hecho (1 nov 2026).** **Liberar espacio.** Borran de `<id>_build` lo que la siguiente build vuelve a generar: `extract/`, `shader/`, `pso/`,
   `xcode*/` e `ipa/`. Conservan `logs/`, `profile/`, `run/` y `nsp/`. Archivo: `FreeSpace.swift`.
8. ✅ **Hecho (1 nov 2026).** **Copiar diagnóstico.** Copian al portapapeles un informe en Markdown con:
   - la versión de la app, de macOS y el chip;
   - el commit del repositorio y cuánto va por detrás;
   - el Python y el .NET que se usan, y el resultado de la comprobación de dependencias;
   - las versiones de Xcode y Metal comparadas con el `.lock`, y el SDK de iOS;
   - el último comando de build y las últimas 50 líneas del log.

   La carpeta de usuario aparece como `~` y los valores de las claves se borran. Archivo: `Diagnostics.swift`.
9. ✅ **Hecho (1 nov 2026).** **Dependencias más sólidas.**
   - Guardan cada comprobación en `deps-check.txt`, con el PATH y los intérpretes que han probado.
   - Buscan Python también en los instalados por uv (`~/.local/share/uv/python`) y en los de python.org, y eligen el
     primero que puede importar todos los módulos.
   - Archivos: `BundledTools.swift` y el apartado «Why the dependency check does not use `which`» de su README.

## Prioridad media: biblioteca y jugar

10. ✅ **Hecho (1 nov 2026).** **Biblioteca de juegos construidos.**
    - Revisa la carpeta de juegos hasta 4 niveles de profundidad y muestra el estado de cada juego (listo, construyendo, sin construir).
    - Botón **Jugar**.
    - La imagen de cada juego viene de la tienda de Nintendo, buscada por title ID en blawar/titledb, con portada propia opcional.
    - Archivos: `Library.swift`, `LauncherView.swift` y `Artwork.swift`.
11. ✅ **Hecho (1 nov 2026).** **Opciones de lanzamiento por juego**: fps, modo dock o portátil, escala, idioma… Se leen de
    `Contents/Resources/dm/launcher.json` dentro de la app construida y se guardan como `launcher.<VAR>` en las preferencias
    de esa app, que `launcher.c` lee en cada arranque. Archivos: `SavedChoices.swift` y `LaunchOptionsView.swift`.
12. **Partidas guardadas entre Mac y iPhone.** Se copian con `devicectl device copy from/to`, se compara la fecha de cada lado
    y se hace copia de seguridad antes de sobrescribir. Archivo: `SaveTransfer.swift`.
13. **Trucos (cheats).** Importan carpetas de Ryujinx o Atmosphère, activan y desactivan cada truco en `<build ID>.enabled`
    y los copian al iPhone. Usa `hle_cheats.c`, que nosotros ya tenemos.
    Archivos: `CheatsView.swift` y `CheatFiles.swift`.
14. **Grabar tiempos de fotograma.** Al jugar pasan `DM_NVN_TSV` y luego dibujan la gráfica con percentiles.
    Archivos: `FrameTimes.swift` y `FrameTimesView.swift`.
15. **Marcar juegos hechos con herramientas viejas.** Guardan el commit del repositorio en cada build y comparan con el actual
    los archivos que afectan a la build. Archivo: `OlderTools.swift`.
16. **Volver al frente** cuando se cierra el juego. Archivo: `ReturnAfterPlay.swift`.
17. **Teclas y mando** (`DM_KEYMAP`, `DM_PAD_MAP`, distribución automática según el mando). **[parche]** `input_map.h`.
    Archivos: `Controls.swift` y `ControlPresets.swift`.

## iPhone

18. **Instalar directamente en el iPhone.**
    - Lista los dispositivos con `devicectl list devices` y los equipos de firma con `security find-identity`.
    - Firma con `xcodebuild -allowProvisioningUpdates` e instala con `devicectl device install app`.
    - Archivos: `Devices.swift` y `ShellInstall.swift`.
19. **Una sola app en el iPhone para todos los juegos**, copiando a `Documents/games/<id>/` solo los archivos que faltan.
    **[parche]** `--shell-framework` y `build_shell.sh`.
20. **Aviso de caducidad de la firma de 7 días** (Apple ID gratuito) y botón para volver a firmar. Leen `ExpirationDate`
    de `embedded.mobileprovision`. Archivo: `AppSignature.swift`.

## Prioridad baja: distribución y extras

21. **Herramientas y Python dentro del .app.** Llevan zstd, glslang, spirv-cross, xcodegen y CPython 3.13 con los módulos
    ya instalados, así que no hace falta Homebrew. .NET sigue instalándose aparte.
22. **Asistente de primer arranque** que guía por Xcode, las claves y los juegos. Archivos: `Onboarding*.swift`.
23. ✅ **Hecho en parte (1 nov 2026, v1.0.0):** la app se actualiza sola desde GitHub con SHA-256. Falta la del repositorio nxnative. **Actualización automática de la app**, con la descarga verificada por SHA-256, y del repositorio
    (versión estable o experimental). Archivos: `AppUpdate.swift` y `EngineUpdater.swift`.
24. **Desinstalar**: borra todo lo que la app creó fuera de su paquete. Archivo: `Uninstall.swift`.
25. ✅ **Hecho en parte (2 nov 2026, v1.3.0–1.3.1):** inicio tipo consola con mando e icono propio. Faltan pantalla completa, idiomas y tests de rendimiento. **Modo consola**: pantalla completa manejada con el mando. Varios idiomas. Icono propio. Tests de rendimiento.

## Ideas propias (no vienen de NX2Apple)

26. **DLC en la biblioteca.** Una app de Mac lleva sus DLC en `Contents/Resources/aoc/<índice>/` (`dm/mac/pack_app.py`), y
    `launcher.c` se los pasa al juego como `DM_AOC_DIR`. Tareas:
    - En la tarjeta de cada juego, mostrar cuántos DLC lleva y sus índices. El title ID de cada uno es base + 0x1000 + índice.
    - Botón **«Añadir DLC y reconstruir»**: elegir o soltar los NSP de DLC, unirlos a los archivos con los que se construyó
      el juego (su carpeta, o los enlaces de `~/NX Build/<juego>`) y lanzar la build con el mismo destino. La build
      reutiliza lo que no ha cambiado y la partida guardada no se toca.
    - Avisar de los DLC que son solo una licencia: NSP de menos de 1 MB sin contenido. El script ya lo indica en su informe.
    - Para saber con qué archivos se construyó cada app, guardar en `library.json` la carpeta de origen de cada build.

48. ✅ **Hecho (6 nov 2026, v1.6.0): mover un juego a otro disco.** Biblioteca › Mover a otro disco…: la app, su
    carpeta de build y los NSP/NUP/dump (resolviendo los enlaces de ~/NX Build), con ditto, comprobación de bytes y borrado
    del original al final; extract/ y tmp/ no viajan salvo que se pida. `GameMove.swift`, `MoveGameView.swift`.

## Novedades de NX2Apple (revisión del 2 nov 2026, `758569c` → `6d1c3007`)

222 commits. La mayoría reorganizan su código (NXCore, NXModel, NXLauncher, stores) o pasan los textos a JSON
(`frontend/l10n/`, ahora también italiano). Lo que aporta algo nuevo a NX Build:

Apuntado el 2 nov 2026, pendiente. Orden sugerido: 35, 27, 30 (rápidas); luego 31, 33 y 32.

27. **Avisar si la carpeta de salida está en un disco externo o en exFAT.** Es también la caché de la build, y en exFAT por
    USB cada archivo pequeño tarda unas 14 veces más (1,7 ms frente a 0,12 ms): la primera build va mucho más lenta.
    Además, en exFAT cada archivo lleva un `._nombre` al lado que rompe la firma de la app de Mac (ver 28). Mirar el
    sistema de archivos del volumen (`volumeLocalizedFormatDescription` / `statfs`) al elegir la carpeta. Commit `38aafc5b`.
28. ✅ **Motor (6 nov 2026, nxnative `998896ac`):** `pack_app.py` ya salta los `._`. **[motor] Archivos `._` de exFAT que rompen la app de Mac.** Su parche 0056 (enviado a seedds/nxnative#991) hace que
    `pack_app.py` los salte. Nuestro nxnative (`65501fbb`) aún no lo tiene. Mientras tanto, NX Build puede
    bloquear o avisar al construir una app de Mac en exFAT, o pasar `dot_clean` antes de empaquetar. Commit `09bc20ac`.
29. ✅ **Motor (6 nov 2026, nxnative `65cc2af4` y `b1c20372`):** los dos arreglos ya están en nuestro nxnative. **[motor] NSP con la tabla de nombres sin el último terminador** (parche 0058) y **llamadas de cola sin marco antes del
    relleno** (parche 0059, `dm/tools/patch_nso.py`). No están en nuestro nxnative. Si un NSP falla en `nx_extract`
    con un PFS0 «roto», puede ser esto: añadirlo a las explicaciones de fallo de `BuildFailure.swift`.
30. **Pantalla completa y pantalla del lanzador al jugar desde el modo consola.** Al pulsar Jugar en su modo consola pasan
    `DM_FULLSCREEN=1` y `DM_SCREEN` (la pantalla donde está el lanzador). Nuestro nxnative lo admite (`front_mac.m`,
    `docs/settings.md`). En NX Build: opción «Jugar a pantalla completa desde el inicio».
31. **Mods con `DM_ROMFS_OVERLAY`.** Una carpeta que se superpone a la RomFS del juego. Nuestro nxnative lo admite
    (`hle_fs.c`). En NX Build: sección «Mods» en las opciones de lanzamiento, que elija la carpeta y la pase al jugar.
32. **Batería de los mandos y ocultar el puntero en el modo consola.** Muestran la batería de cada mando conectado
    (`GCController.battery`) y esconden el puntero tras unos segundos sin moverlo.
33. **Ampliada en la 37.** **Construir desde una carpeta con los archivos del juego, sin NSP ni prod.keys.** Nuestro nxnative ya lo hace
    (`pack_dump.py`, `dump_folder` en `build_ipa_from_nsp.py`); ellos aún no lo ofrecen en el lanzador (#445). NX Build
    podría aceptar esa carpeta y no pedir claves en ese caso.
34. **Restablecer cada opción por separado.** Una flecha junto a cada opción que no está en su valor probado (nosotros solo
    tenemos «Restablecer valores probados» para todas).
35. **Crear carpetas en el diálogo de la carpeta de salida** (`canCreateDirectories`). Trivial. Commit `c581ba1e`.
36. **iPhone, solo con la app compartida [parche]:** exportarla como IPA sin firmar con los juegos dentro y enviar los datos
    del juego a un dispositivo o a un disco (`ShellExport.swift`, `DriveCopy.swift`, commit `8a71b119`); preguntar antes de
    construir si la app compartida lleva frameworks de una cadena de shaders vieja (`StaleFrameworksPrompt.swift`). Solo
    tienen sentido si algún día hacemos la 19.

## Novedades de NX2Apple (revisión del 6 nov 2026, `6d1c3007` → `994ede7`)

217 commits (de su v1.0.2 a la v1.2.2). Mucho es iOS (app compartida, controles táctiles), Qt/Windows, traducciones y
subidas del motor. Lo que sirve a NX Build (nuestro nxnative en `0f510fd5`):

Orden sugerido: 38, 39 y 40 (rápidas, solo `BuildFailure.swift` y la vista de progreso); luego 37, 41 y 42.

37. ✅ **Hecho (6 nov 2026, v1.6.0).** **Juegos de Switch 2 desde un NUP o una carpeta, sin prod.keys.** Aceptan un `.nup` (o una carpeta que lo tenga) y una
    carpeta con `base/exefs/main.npdm`: leen el title ID, las actualizaciones y los DLC, no piden claves y no pasan `-k`.
    Avisan antes de construir si la copia está incompleta, si hay dos NUP en la carpeta o si el motor no tiene
    `pack_nup.py` / `pack_dump.py`. Ya no exigen perfil: el motor hace uno provisional (`survey_nup` / `survey_dump`).
    Marcan los juegos de Switch 2 en la biblioteca. Nuestro nxnative lo admite todo (`scripts/pack_nup.py`,
    `pack_dump.py`, `survey_nup` en `build_ipa_from_nsp.py`; NUP sin juego base desde `777a5f6c`). En NX Build:
    `GameFiles.extensions` solo tiene nsp/nsz/xci/xcz; añadir `nup`, reconocer la carpeta, y en `KeyCheck` y
    `ContentView` no pedir prod.keys en esos casos. Commits `f36096e`, `034add2`, `1148600`, `0645efa`, `334a69e`.
38. ✅ **Hecho (6 nov 2026, v1.6.0).** **Fallo «claves más viejas que el juego».** El motor para la build al momento si a prod.keys le falta la master key del
    juego (`nx_extract` sale con código 6; el mensaje dice «the keys are older than the game» y nombra la clave y el
    firmware). Ellos lo explican y ofrecen elegir otro prod.keys. En `BuildFailure.swift` el patrón de `.keysOld` no
    incluye ese texto: añadir `keys are older than the game` y mostrar la clave y el firmware. Commit `2fead4b`.
39. ✅ **Hecho (6 nov 2026, v1.6.0)**, también como nota cuando la etapa acaba con aviso. **Fallo por falta de espacio al compilar el archivo de pipelines.** `pso_offline.py` escribe «metal-tt needs about N GB»,
    «GB free before merging; need at least» y «when it failed: likely out of disk space». Ellos lo clasifican como disco
    lleno y dicen cuántos GB hacen falta. Nuestro `.diskFull` no reconoce esos textos. Commit `4869fe8`.
40. ✅ **Hecho (6 nov 2026, v1.6.0).** **Avisar de que los últimos archivos del split de shaders tardan.** El split informa por lotes de hasta 16 archivos y
    se queda en 99 % varios minutos con el último. Cuando faltan 16 o menos (etapa «shader split», paso «splitting»,
    unidad «files»), muestran «Revisar los últimos archivos puede tardar varios minutos». En NX Build: en la línea de
    progreso de `ContentView` / `BuildRunner.current`. Commit `31abb7f`.
41. **Borrar un juego desde el lanzador.** Una hoja que lista lo que va a la Papelera con su tamaño (app de Mac, IPA,
    carpeta de build, log); las partidas son un interruptor aparte que empieza apagado; nunca toca los archivos de origen;
    desactivado durante una build. En NX Build: menú del juego en la biblioteca (`CollectionView` / `Library.swift`),
    reutilizando el cálculo de tamaños de `FreeSpace.swift`. Commit `4da2903`.
42. **Carpeta de partidas en la nube por juego y última sincronización.** Muestran qué carpeta cuenta, en el orden de
    `dm/mac/launcher.c` (env.txt del jugador, env.txt de la app, `cloudSaves.folder` en las preferencias), de dónde sale,
    y permiten cambiarla o apagarla. Nosotros solo mostramos la etiqueta en `ConsoleHome`. Commit `7891bc9`.
43. **Portadas de Switch 2 que no están en titledb.** Una lista fija de title ID → imagen 16:9 para los juegos de Switch 2
    que titledb aún no trae (Ocarina of Time, Star Fox, Yoshi, Mario Tennis Fever…). Y cuando un title ID tiene varios
    productos (Switch 2 Edition, packs, demos), eligen el del juego. En NX Build: `Covers.swift`. Commits `fee5c16`, `2d32645`.
44. **La biblioteca sube un nivel cuando el juego base está en una subcarpeta** y sus hermanas tienen las
    actualizaciones o los DLC (`Base/`, `Update/`, `DLC/`), para tratarlo como un solo juego. Commit `8c65c26`.
45. **Explicar por qué un juego no tiene opción de resolución** (no hay fila de escala en su build, p. ej. Xenoblade 2) y
    nombrar las opciones más cercanas (modo consola, reescalado). En las opciones de lanzamiento. Commit `b97eb40`.
46. **[parche] Joy-Con separados como dos mandos de lado** (`DM_JOYCON_SPLIT=1`) y **Steam Controller 2026** con
    mapeos por juego. No están en nuestro nxnative. Commits `fc56ca3`, `94f5604`.
47. **[parche] «Constructor experimental» `nxbuild`/`nxb`**: un binario aparte que hace la extracción y el split de shaders
    mucho más rápido, byte a byte igual; el script lo usa si está (`DM_EXPERIMENTAL_BUILDER=1`, `NXB_BIN`) y si no, el
    paso de Python. Depende de su parche 0073 (enviado como seedds/nxnative#1325). Vigilar si llega a upstream.
    Commits `2280f43`, `28b97f5`, `98c0340`.

Ya hecho o no aplica: avisar del formato del disco antes de una app de Mac (`baf78f2`, es nuestra 27, pendiente);
extensiones en mayúsculas y `swap_by_moves` en volúmenes no APFS ya están en nuestro nxnative (`7dc00e4d`, `5061b2a1`);
la opción de 120 fps la ofrece el motor desde el perfil (`fps_max`), y NX Build ya la muestra porque lee las opciones
del `launcher.json` de cada app (`LaunchSettings.swift`).


## Novedades de nxnative (revisión del 16 nov 2026, `0f510fd5` → `5d54b885`)

600 commits. Unos 40 juegos nuevos en Mac (Diablo II/III, Red Dead, RE4, FF V/VI/XII, Civ VI/VII, Metroid Prime 4,
Switch Sports Resort, PRAGMATA…) y mucho de NVN/Metal, que NX Build no tiene que tocar. Lo que afecta a NX Build:

Orden sugerido: 49 (urgente, quita una dependencia), 50, 51; luego 52, 53 y 54.

49. ✅ **Hecho (16 nov 2026):** .NET solo se pide si el motor no trae los ejecutables nativos (`engineNeedsDotnet`). **Quitar .NET de las dependencias.** El traductor de shaders y `nx_extract` vienen ahora como binarios nativos
    universales (NativeAOT, arm64 y x86_64), así que la build ya no necesita .NET (`641636e2`). En NX Build:
    `Dependencies.swift` (comprobación de «.NET 10» e instalación de `dotnet-sdk`), `Diagnostics.swift` (versión de
    dotnet en el informe), el PATH de `BuildRunner.swift` (`/usr/local/share/dotnet`, `~/.dotnet`) y las explicaciones de
    `BuildFailure.swift` (`DOTNET`, «.NET 10»). Mantener solo si el motor es más viejo que `641636e2` (mirar si existen
    los ejecutables comprometidos) o quitarlo del todo.
50. **Usar el evento `game` de `--progress json`.** Se emite cuando el nombre, la versión y el bundle ID ya están fijados:
    `title_id`, `name`, `version`, `bundle_id`, `out` e `icon` (`d70e6a3a`, `build_ipa_from_nsp.py:3190`). Sirve para
    mostrar el nombre y el icono del juego durante la build y para guardar en la biblioteca la ruta exacta del resultado,
    sin adivinarla.
51. **Icono de reserva `--fallback-icon` / `FALLBACK_ICON`** (`5714e328`). Solo se usa si no se da `--icon` y el juego no
    trae icono propio: dumps, NUP sin icono. En NX Build: pasar la portada de titledb (o la portada propia) como
    `--fallback-icon` al construir desde una carpeta o un NUP (ver 37 y 43), así la app no sale con el icono en blanco.
52. **IPA con los shaders en archivos separados: `--shader-files`** (`651369bc`). Es para instaladores que no pueden copiar
    un archivo grande (AltStore, Sideloadly…). No se puede usar con la app de Mac ni con `--prepare-xcode`. En NX Build:
    interruptor en las opciones avanzadas, solo cuando el destino es IPA.
53. **Programa de un NUP de Switch 2 Edition** (`52ca101d`). Se puede empaquetar un programa concreto de un NUP, con la
    RomFS de los otros al lado (`--program N`). En NX Build: si el NUP tiene varios programas, preguntar cuál construir.
54. **Opciones nuevas de mando en las opciones de lanzamiento** (`launcher.json` / `env.txt`):
    - «Pulsar un botón para unirse», `DM_PAD_PRESS_TO_JOIN=1` (`62be7fac`). Mirar si ya sale en el `launcher.json` de las
      apps nuevas; si no, añadirlo a mano en `LaunchSettings.swift`.
    - «Mandos de Switch 2», `DM_SW2=1` (Joy-Con 2 y Pro Controller 2 por Bluetooth LE, `a342d640`). Desactivado por
      defecto. macOS pide permiso de Bluetooth la primera vez y otra vez cada vez que se reempaqueta la app: avisarlo.

Ya hecho o no aplica: el motor para limpiamente la build al cerrar la terminal (nosotros ya usamos `killpg`, 1); la
comprobación de espacio libre ya cuenta lo purgable de APFS (relacionado con la 39); un rebuild de la app de Mac que solo
cambia el host firma en un segundo, sin cambios en NX Build.

## Novedades de NX2Apple (revisión del 16 nov 2026, `994ede7` → `c69fe8ed`)

466 commits (de su v1.2.2 a la v1.5.0). Mucho es iOS (app compartida, frameworks en caliente, controles táctiles),
Windows/Qt, traducciones y su builder experimental `nxb`. Lo que sirve a NX Build (nuestro nxnative en `5d54b885`):

Orden sugerido: 55, 56 y 58 (rápidas); luego 57, 61 y 59; la cola (60) y el catálogo (64) son las más grandes.

55. ✅ **Hecho (16 nov 2026):** avisa si no se ve la pantalla «Nueva build», aunque la app esté delante. **Avisar del final de la build también con la app delante.** Ellos muestran el aviso aunque el lanzador esté en primer
    plano (`willPresent`), porque el modo consola llena la pantalla y no se ve la ventana de build. Nosotros cortamos con
    `guard !NSApp.isActive` (`BuildNotifier.swift:24`): en el modo consola no se avisa. Commit `2070e282`.
56. ✅ **Hecho (16 nov 2026):** `FreeSpace.freeBytes` cae a `statfs`. **Espacio libre en exFAT.** En algunos discos externos (exFAT) macOS devuelve 0 o nada en
    `volumeAvailableCapacityForImportantUsage`, y la build se bloquea por «0 KB libres». Ellos usan `statfs` cuando el
    valor falta o es ≤ 0. En NX Build: `FreeSpace.freeBytes` (`FreeSpace.swift:75`) y `FileboxDownloads.swift`. Va con la 27.
    Commit `201b814d`.
57. **Nombre real del juego leído del paquete.** Leen el `control.nacp` del propio NSP/NSZ/XCI/XCZ: la tabla de archivos
    (PFS0, o la partición secure del XCI), la cabecera de la NCA de control, su clave (title key del ticket o key area) y
    el `control.nacp` de su RomFS. Unos KB, sin herramientas del motor. Así reconocen también los XCI renombrados. Nosotros
    sacamos el nombre del nombre del archivo (`GameFiles.swift:118`). Se puede aprovechar el descifrado de cabeceras NCA
    de `KeyCheck.swift`. Commit `84d424f4` (`PackageControl.swift`, `TitleNameLookup.swift`).
58. **Elegir la pantalla donde se abre el juego** (amplía la 30). Ajuste «Pantalla»: la del lanzador (por defecto) o una
    de las conectadas, por nombre. Guardan el UUID de la pantalla (`CGDisplayCreateUUIDFromDisplayID`), que no cambia al
    reconectarla, y al jugar lo pasan a su número actual como `DM_SCREEN`. Si no está conectada, la del lanzador. Nuestro
    nxnative lo admite. Commit `09745564`.
59. **Modo Juego de macOS por juego.** Opción en las opciones de lanzamiento que cambia `LSSupportsGameMode` en el
    `Info.plist` de la app y la vuelve a firmar ad hoc (deshaciendo el cambio si la firma falla). Nuestro nxnative lo deja
    apagado a propósito: el Modo Juego baja el reloj de la GPU en algunos Mac (`dm/mac/pack_app.py:125`). Por eso debe
    ser opcional, apagada por defecto y con ese aviso. Ojo: quitar antes los `._` y no tocar apps firmadas con un
    certificado propio. Commit `849de743`.
60. ✅ **Hecho (1 dic 2026, v1.7.3):** cola en `BuildRunner` (`BuildQueue.swift`), «Reconstruir varios» en la biblioteca con atajo «Con motor viejo», «Añadir a la cola» en Nueva build y la cola en el panel de progreso. **Cola de builds.** «Construir seleccionados» mete varios juegos en una cola que se arranca a mano, y se construyen
    uno detrás de otro. En NX Build: selección múltiple en la biblioteca (`CollectionView`), una cola en `BuildRunner` y
    su estado en la vista de progreso. Commits `513749ed`, `1d23a932`.
61. **Limpiar después de construir** (amplía la 7). Al terminar, borran lo que solo servía para esa build (el `RomFS.img`
    duplicado de `extract/` cuando ya está en la app, la carpeta de staging) y dejan las cachés que sirven para la
    siguiente (ExeFS, `patched_*`, `shader/`, PSO, `logs/`, `profile/`, `run/`). Cuidado con los enlaces duros: no borrar
    ni cambiar un archivo con `st_nlink > 1` sin copiarlo antes. Commit `591ae29e` (`PostBuildCleanup.swift`).
62. ✅ **Hecho (1 dic 2026, v1.7.3, con la 70):** botón «Comprobar el NUP» y fallo «NUP dañado». **Comprobar un NUP antes de construir.** Verifican el SHA-256 de la tabla de contenidos del NUP y explican cuándo una
    build para por un NUP o una RomFS dañados. En NX Build: en la comprobación previa de la 37 y en `BuildFailure.swift`.
    Commit `9b01fa5f`.
63. **Marcar cada opción que no está en su valor probado** (amplía la 34). Un punto al lado y «Usar valores probados»
    para volver. Commit `be98313a`.
64. **Qué juegos mejoran si se reconstruyen.** Llevan un catálogo de juegos con arreglos propios por versión y, en la
    biblioteca, marcan qué juegos construidos se beneficiarían de reconstruir, con una hoja para reconstruirlos en lote
    (rápidos primero). En NX Build se puede hacer sin catálogo: guardar el commit de nxnative de cada build (ver 15) y
    mirar si hay commits nuevos que tocan `dm/games/<title ID>/` o el perfil del juego. Commit `29626921`.
65. **[parche] Reconstrucción rápida (~15 s) con «build seeds».** Guardan `seed.json`, ExeFS, tablas de shaders y MSL de
    cada build para refrescar el juego sin repetir la extracción, y meten los shaders en la imagen de RomFS
    (`DMMSLTR1`). Necesita su `build_seed.py` y `--prefill-msl`, que nuestro nxnative no tiene. Vigilar si llega a
    upstream. Commits `81d26be9`, `8c30718f`.
66. **Lista de juegos compatibles** con portada, accesible desde la biblioteca y el modo consola, sacada de la tabla de
    juegos del motor. Commits `682eb1fd`, `838d5d4a`.
67. **Progreso de la autoactualización dentro del botón «Actualizar»** (barra de descarga en el propio botón). Menor.
    Commit `a0c05577`.

Ya hecho o no aplica: el motor ya no necesita .NET (es nuestra 49); el ajuste manual de Joy-Con separados desaparece
(la 46 queda obsoleta: los Joy-Con por Bluetooth se emparejan solos); el error 9120 de Apple (límite de 10 App ID a la
semana) y todo lo de la app compartida de iPhone solo aplica si hacemos la 18/19; `DM_AUDIO_MIX` es solo iOS y es parche
suyo; el «constructor experimental» `nxb` sigue apagado en su app (47, sin cambios).

## Novedades de nxnative (revisión del 1 dic 2026, `5d54b885` → `2b67b381`)

1322 commits. Unos 85 juegos nuevos (GTA III, Vice City y San Andreas, Skyrim, Hogwarts Legacy, Stray, Outer Wilds,
Factorio, Switch Sports, Pokémon Rojo Fuego y Verde Hoja…) y mucho de NVN/Metal. El formato de los shaders ha cambiado
4 veces (chains `10ac2c4528f3`, `2e49ffe21a39`, `3fe2e3787fdf`, `b94eb3685250`): los juegos construidos antes hay que
reconstruirlos. Lo que afecta a NX Build:

Orden sugerido: 68 y 69 (las que más se notan); luego 70, 71 y 72; 73 y 74 cuando haya tiempo.

68. ✅ **Hecho (1 dic 2026):** si en la carpeta del juego solo queda `<id>_build` con `extract/v*/`, se construye desde ella sin claves (`GameSource.buildFolder`). **Reconstruir desde la carpeta de build, sin NSP ni prod.keys** (`79347aa9`). `build_ipa_from_nsp.py` acepta como
    entrada una carpeta `<id>_build` que tenga `extract/v*/ExeFS` y `RomFS.img`, sin paquete, NUP ni dump al lado. Esa
    carpeta es también la de trabajo (`--work-dir` se omite o coincide). No pide claves. Ahora «Reconstruir»
    (`ContentView.autoStartBuild`) necesita la carpeta de los NSP y, para NSP, prod.keys. En NX Build: si los archivos
    de origen ya no están (disco desconectado, NSP borrados) pero queda la carpeta de build, construir desde ella y no
    pedir claves. Encaja con «Liberar espacio» (7): no borrar `extract/` si se quiere poder reconstruir así.
69. ✅ **Hecho (1 dic 2026):** etiqueta «Motor nuevo» y fila «Motor» en la biblioteca (`EngineChain`). «Reconstruir todos» los de motor viejo: hecho con la cola (60). **Avisar de los juegos que hay que reconstruir** (amplía la 15). El `Info.plist` de cada app de Mac trae
    `DMChain` (y `DMCommit`). Si su chain no es la del nxnative actual, la app sigue funcionando (lleva su motor dentro), pero reconstruida tiene los arreglos nuevos. En
    NX Build: marca «Reconstruir» en la tarjeta de la biblioteca y un «Reconstruir todos los desactualizados». Las apps de
    Vulkan/GL no llevan `DMChain`: no marcarlas por eso.
70. ✅ **Hecho (1 dic 2026, v1.7.3):** «Comprobar el NUP» en Nueva build (a mano: lee todo el archivo), con progreso, cancelar y la lista de archivos dañados (`NupVerify.swift`); una build que para por un NUP dañado lo ofrece. **Comprobar el NUP antes de construir: `pack_nup.py <nup> --verify`** (`b635080f`). Comprueba el tamaño y el SHA-256
    de cada archivo sin escribir nada y sale con 1 si hay alguno dañado. Es lo que pedía la 62: lanzarlo al elegir el
    NUP (o como paso previo) y mostrar los archivos dañados.
71. **DLC para un NUP que no los lleva dentro: `--aoc-dir <carpeta>`**. Con la 37 aceptamos NUP; falta dejar elegir una
    carpeta de DLC y pasarla. La carpeta tiene que seguir existiendo (el motor la reutiliza en cada build).
72. **Saber qué juego está abierto con `DM_EVENTS`** (`40cb5847`, `docs/frontends.md#session-events`). Al jugar, pasar
    `DM_EVENTS=<archivo>`: el host escribe una línea JSON `start` (title ID, versión, commit, chain) y otra `end` con el
    resultado (`quit`, `crash`, `gpu_lost`, `boot_failed`, señal o código de salida). En NX Build: «Jugando» en la
    biblioteca y el modo consola, volver al frente al cerrar el juego (la 16) y, si fue un cuelgue, ofrecer abrir el log.
73. **Amiibo.** El motor lee un dump de amiibo (`.bin` de la etiqueta NTAG215) con `DM_AMIIBO=<archivo>`, o en marcha
    con `DM_CTL "amiibo <archivo>"` / `"amiibo-remove"` (`5c8e97be`, `docs/development.md`). En NX Build: elegir un
    amiibo en las opciones de lanzamiento o un menú «Escanear amiibo» con el juego abierto.
74. **Mods con código en Mac** (amplía la 31). Un mod con plugins `exefs/subsdk<N>` funciona si antes se prepara con
    `scripts/prepare_mod.py <mod>` (deja el código en `<mod>/exefs/nxnative/`); su romfs va en `DM_ROMFS_OVERLAY`. En
    NX Build: en la sección «Mods», preparar el mod al añadirlo.

No hace falta tocar NX Build: las opciones nuevas para jugar (HDR `DM_HDR`, resolución de TV de Switch 2
`DM_DISPLAY_RES`, rotación `DM_ROTATION`, mandos con la ventana sin foco `DM_PAD_BACKGROUND`, micrófono `DM_MIC`, 40 fps
a 120 Hz) vienen en el `launcher.json` de cada app y NX Build ya lo lee (`LaunchSettings.swift`). Salen al reconstruir
el juego (comprobarlo con una app nueva). La red local (`DM_NETWORK=lan`) no está en `settings.tsv`: solo por `env.txt`.

## Novedades de NX2Apple (revisión del 1 dic 2026, `c69fe8ed` → `7da8f256`)

537 commits (su v1.5.0 rehecha, v1.5.1, v1.5.2 y v1.5.3). Mucho es iOS (frameworks en caliente, firma `.p12`,
LiveContainer, trucos sin JIT), Windows/Qt, su nuevo diseño «Dark Glass» y subidas del motor. Lo que sirve a NX Build
(nuestro nxnative en `2b67b381`):

Orden sugerido: 75 y 76 (el motor ya lo hace todo); luego 77, 84 y 81; el resto cuando haya tiempo.

75. **Trucos con descarga en línea** (amplía la 13). Buscan los trucos del juego en `switch-cheats-db` (con espejos de
    reserva), importan `.zip` y no sobrescriben un archivo que el jugador haya cambiado (lo comparan por SHA-256). En
    Mac, nuestro nxnative lee los trucos solo: carpeta `DM_CHEATS`, o `~/Library/Application Support/nxnative/<title
    ID>/cheats` en una app de Mac, con `<build ID>.enabled` para los activos (`docs/frontends.md`, apartado de trucos).
    En NX Build: hoja «Trucos» en la biblioteca que descargue, importe y active. Commits de su v1.5.1 (#1567, #1653).
76. ✅ **Hecho (1 dic 2026):** interruptor en las opciones avanzadas (solo app de Mac) y fallo propio con «Construir con todos los shaders». **Build rápida solo con los shaders vistos: `--seen-shaders` / `SEEN_SHADERS`.** Ellos la ofrecen en Mac. Nuestro
    nxnative la tiene (`build_ipa_from_nsp.py:15`): con plataforma `mac` o `mac-app`, compila solo los shaders de
    `shader_seen.tsv` y los que las últimas partidas echaron en falta. Tarda minutos en vez de horas, pero lo demás no se
    dibuja. En NX Build: interruptor «Build rápida (solo shaders vistos)» en las opciones avanzadas, solo para app de
    Mac, con ese aviso. (#1503, #1572)
77. **Registro de actividad: tiempo de juego por juego y calendario.** Con `DM_EVENTS` (72) se sabe cuándo empieza y
    acaba cada partida. En NX Build: guardar las sesiones y mostrar horas jugadas y última partida en la tarjeta del
    juego, y un calendario en el modo consola. (#1342)
78. **Importar y exportar partidas.** Desde una carpeta, un `.zip` o el formato de JKSV (el gestor de partidas de la
    Switch), y exportar a `.zip` de JKSV. Así se pasan partidas de una consola al Mac y al revés. En NX Build: en
    `CloudSavesView` o en el menú del juego. (#1643, #1646)
79. **Velocidad del disco de los juegos** (amplía la 27). Detectan la velocidad del enlace USB del disco
    (`IOUSBHostDevice`: 10 Gbps, 5 Gbps, USB 2.0) o si es por red, y avisan antes de construir si es lento.
80. **Mejores portadas** (amplía la 43). Banner oficial de la eShop para los juegos de Switch 2
    (`ec.nintendo.com/apps/<title ID>/US`), y el icono del propio juego sacado del `control.nacp` sin conexión cuando no
    hay portada (va con la 57).
81. **Biblioteca con los juegos construidos primero** y los que faltan por construir en gris.
82. ✅ **Hecho (1 dic 2026, v1.7.3, con la 60).** **Añadir juegos a la cola mientras hay una build en marcha** (amplía la 60). (#1282)
83. **Informe de fallo con el resumen del cuelgue** (amplía la 8). Al copiar el diagnóstico, adjuntan el final del log
    de la partida y un resumen del cuelgue. Con `DM_EVENTS` (72) el evento `end` ya dice si fue `crash`, la señal o el
    código de salida.
84. **Archivos soltados: menos errores.** Aceptan cabeceras NCA que ya vienen descifradas (`NCA3`/`NCA2` en claro) en
    la comprobación de claves; al escanear una carpeta se saltan las carpetas de build (`*_build`); y no toman por
    prod.keys un `.keys` binario de la caché de pipelines. Nosotros tomamos el último `.keys` soltado sin mirarlo
    (`ContentView.swift:309`). En NX Build: comprobar que es texto con líneas `nombre = hex`, y la cabecera en claro en
    `KeyCheck.swift`. (#1707, #1711)
85. **Varios motores por juego.** Eligen entre nxnative y forks afinados para un juego (p. ej. «No Lag Kart» para Mario
    Kart), cada uno con su carpeta de build `<id>_<variante>_build` para que no se pisen. Baja prioridad. (#1561, #1614)
86. **[parche] Solo en su fork:** generación de fotogramas de 30 a 60 con MetalFX (`DM_FRAMEGEN`, #1568),
    transcodificar texturas BC a ASTC para iPhone A15/A16 (`DM_NO_BC_ASTC`), pantalla completa en vertical más allá de la
    Dynamic Island (`portrait-full`) y «build seeds» comprimidas con zstd (amplía la 65: pasan de ~9 GB a ~800 MB). Nada
    de eso está en nuestro nxnative. Vigilar si llega a upstream.

Nota para la 69: tras un cambio de chain, ellos reconstruyen los juegos NVN una vez al pulsar Jugar, sin preguntar
(#449). Podemos hacer igual: si `DMChain` no coincide, ofrecer «Reconstruir y jugar».

Ya hecho o no aplica: amiibo, HDR, `DM_EVENTS` y volver a juntar los Joy-Con vienen del motor (73, 72); su menú de
amiibo y trucos dentro del juego es de la app de iPhone; Windows/Qt, LiveContainer, firma `.p12` y frameworks en
caliente no aplican.
