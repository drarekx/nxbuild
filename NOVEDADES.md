# Novedades de nxnative y NX2Apple

Lo que cambia fuera de NX Build, lo más nuevo primero. Cada revisión la hace la skill `actualizar`.

- **nxnative** ([seedds/nxnative](https://github.com/seedds/nxnative)) es nuestro motor.
- **NX2Apple** ([LNPANDY/NX2Apple](https://github.com/LNPANDY/NX2Apple)) es otro front end de nxnative, con su propio
  fork del motor.

Lo que proponemos hacer en NX Build a raíz de esto está en [MEJORAS.md](MEJORAS.md), con su número. Lo que ya hemos
hecho, en [CHANGELOG.md](CHANGELOG.md).

## 1 dic 2026

### nxnative (`5d54b885` → `2b67b381`, 1322 commits)

- **Ha cambiado la cadena de shaders**, 4 veces. Las apps de Mac construidas antes siguen funcionando, porque llevan su
  motor dentro; reconstruidas tienen los arreglos nuevos.
- **Unos 85 juegos nuevos:**
  - GTA III, Vice City y San Andreas, los tres a 60 fps.
  - Skyrim (60 fps), Hogwarts Legacy, Stray, Outer Wilds, Sonic Frontiers (60 fps), Sonic Forces, Sonic X Shadow
    Generations, DRAGON BALL FighterZ, Xenoverse, Mortal Kombat 11, NBA 2K26, WRC Generations, Ace Combat 7.
  - Nintendo Switch Sports (60 fps), Clubhouse Games, Cadence of Hyrule, Pokémon Rojo Fuego y Verde Hoja, Xenoblade
    Chronicles, las apps de Game Boy y GBA de Nintendo Classics.
  - Bravely Default II, Tactics Ogre Reborn, Romancing SaGa 2 y 3, Trails in the Sky 1st Chapter, los Danganronpa,
    Ace Attorney.
  - Factorio, Core Keeper, Spelunky 2, Shovel Knight, Shantae, Tetris Effect y Tetris Forever, recopilatorios de Capcom
    y Sega.
- **Para jugar:**
  - HDR (`DM_HDR`).
  - Resolución de TV de Switch 2 (`DM_DISPLAY_RES`).
  - Amiibo desde un dump (`DM_AMIIBO`).
  - Red local (`DM_NETWORK=lan`).
  - Mods con código en Mac (`scripts/prepare_mod.py`).
  - Rotación en iPhone/iPad (`DM_ROTATION`).
  - Micrófono en Mac (`DM_MIC`).
  - 40 fps en pantallas de 120 Hz.
- **Mandos:**
  - Mandos de Switch 2 por Bluetooth también en iPhone/iPad.
  - Las luces de jugador del mando se encienden.
  - Volver a juntar un par de Joy-Con que el juego separó.
  - Mandos que siguen funcionando con la ventana sin foco (`DM_PAD_BACKGROUND`).
  - Vibración en mandos Stadia y Amazon Luna.
- **Partidas:**
  - Copia de seguridad al empezar cada sesión (`DM_SAVE_BACKUPS`).
  - Bloqueo para que dos procesos no escriban la misma partida.
  - La nube rechaza partidas de otro juego.
- **Build:**
  - Reconstruir desde una carpeta de build existente, sin NSP ni claves (`79347aa9`).
  - Comprobar un NUP sin escribir nada (`pack_nup.py --verify`).
  - DLC aparte para un NUP (`--aoc-dir`).
  - Eventos de inicio y fin de partida (`DM_EVENTS`).
- **En MEJORAS:** 68–74. Hechas en v1.7.2: 68 y 69. Sin publicar: 70.

### NX2Apple (`c69fe8ed` → `7da8f256`, 537 commits, v1.5.0 a v1.5.3)

- **Trucos con descarga en línea** desde `switch-cheats-db`, sin pisar los que cambia el jugador.
- **Build rápida solo con los shaders vistos** (`--seen-shaders`).
- **Registro de actividad:** tiempo de juego y calendario.
- **Partidas:** importar y exportar en carpeta, `.zip` o formato JKSV.
- **Disco:** aviso de la velocidad USB del disco de juegos.
- **Portadas:** banners de la eShop para Switch 2.
- **Biblioteca:** los juegos construidos van primero.
- **Cola de builds:** se pueden añadir juegos mientras construye.
- **Archivos soltados:** no toman por prod.keys un `.keys` de la caché de pipelines.
- **Solo en su fork:**
  - Generar fotogramas de 30 a 60 con MetalFX (`DM_FRAMEGEN`).
  - Texturas BC a ASTC para iPhone A15/A16.
  - Pantalla completa en vertical más allá de la Dynamic Island.
  - «Build seeds» comprimidas.
- **En MEJORAS:** 75–86. Hecha en v1.7.2: 76. Hecha en v1.7.3: 82.

## 16 nov 2026

### nxnative (`0f510fd5` → `5d54b885`, 600 commits)

- **Unos 40 juegos nuevos:**
  - Diablo II y III, Red Dead Redemption, Resident Evil 4, Metro 2033, DOOM 3, Burnout Paradise.
  - FF V, VI y XII, Civilization VI y VII, Divinity: Original Sin 2, Xenoblade Chronicles X (60 fps), Persona 5 Royal.
  - Metroid Prime 4, Switch Sports Resort, PRAGMATA.
  - Ori, TUNIC, Cuphead, Overcooked…
- **Rendimiento:**
  - Pikmin 4, DRAGON BALL Sparking! ZERO y Minecraft Dungeons II a 60 fps, y hasta 120 en Mac.
  - Ocarina of Time y Mario Kart World ya no van a cámara lenta.
  - 120 fps en pantallas ProMotion.
  - Archivos de pipelines 3-6x más rápidos.
- **Mandos:**
  - Joy-Con 2 y Pro Controller 2 por Bluetooth en Mac (`DM_SW2`).
  - Joy-Con originales con movimiento.
  - «Pulsa un botón para unirte» (`DM_PAD_PRESS_TO_JOIN`).
  - Un Pro Controller ya no cuenta como dos jugadores.
- **Partidas en la nube:**
  - Pregunta cuál quedarse si cambió en los dos lados.
  - Una descarga cortada se puede retomar.
- **Build:**
  - **Ya no hace falta .NET**: el traductor de shaders y `nx_extract` son nativos.
  - Icono de reserva (`--fallback-icon`).
  - Shaders en archivos separados para IPA (`--shader-files`).
  - Evento `game` en `--progress json`.
  - Programa concreto de un NUP de Switch 2 Edition.
- **En MEJORAS:** 49–54. Hecha en v1.7.2: 49.

### NX2Apple (`994ede7` → `c69fe8ed`, 466 commits, v1.2.2 a v1.5.0)

- **Aviso de fin de build** también con la app delante.
- **Espacio libre en exFAT** con `statfs`.
- **Nombre real del juego** leído del `control.nacp` del paquete.
- **Elegir pantalla** donde se abre el juego.
- **Modo Juego de macOS** por juego.
- **Cola de builds.**
- **Limpieza tras la build.**
- **Comprobación del NUP** antes de construir.
- **Catálogo de juegos** que mejoran al reconstruir.
- **Lista de juegos compatibles.**
- **Solo en su fork:** reconstrucción rápida en ~15 s con «build seeds».
- **En MEJORAS:** 55–67. Hechas en v1.7.2: 55 y 56. Hecha en v1.7.3: 60. Sin publicar: 62.
