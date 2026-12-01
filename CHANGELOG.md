# Cambios de NX Build

Lo pendiente y las ideas están en [MEJORAS.md](MEJORAS.md); lo que cambia en nxnative y NX2Apple, en
[NOVEDADES.md](NOVEDADES.md). Aquí va lo que ya está hecho, lo más nuevo primero.

## v1.7.4 (1 dic 2026)

- **Actualizar e instalar desde git.mrdrarek.es funciona.** La 1.7.3 descargaba por `/-/releases/<tag>/downloads/`, y
  el GitLab (que cree que su dirección es la de la red interna) contesta ahí con una página de aviso en vez del archivo:
  la actualización habría fallado por la huella. Ahora la app y el instalador descargan directamente del registro de
  paquetes del proyecto.

## v1.7.3 (1 dic 2026)

- **NX Build se mueve a [git.mrdrarek.es/drarek/nxbuild](https://git.mrdrarek.es/drarek/nxbuild).** Las
  actualizaciones y el instalador salen de ahí (`curl -fsSL https://git.mrdrarek.es/drarek/nxbuild/-/raw/main/install.sh | bash`).
  Las apps de la 1.7.2 o anteriores reciben esta versión desde GitHub y, desde ella, ya buscan en el GitLab. El repositorio
  de GitHub queda archivado.
- **Comprobar un NUP.** Con un `.nup` elegido, «Comprobar el NUP» lee el contenedor entero y compara el tamaño y el
  SHA-256 de cada archivo, sin escribir nada (`pack_nup.py --verify`, nxnative `b635080f` o posterior). Muestra el
  progreso, se puede cancelar y, si algo falla, dice cuántos archivos están dañados y cuáles. Es a mano porque tarda lo
  que tarde leer el disco. Si una build para por un NUP dañado, el error lo explica y ofrece comprobarlo. (MEJORAS 62 y 70)
- **Cola de builds.** Con una build en marcha, «Reconstruir» de la biblioteca o del inicio ya no da error: el juego va a
  la cola. En Nueva build, mientras construye, «Añadir a la cola» guarda la build de la pantalla tal cual (plataforma y
  opciones). En la biblioteca, «Reconstruir varios» deja elegir juegos (y «Con motor viejo» marca los construidos con
  otra cadena de shaders) y los mete en la cola. Se construyen uno detrás de otro; el panel de progreso muestra la cola
  (subir, bajar, quitar, vaciar) y, al acabar una tanda, cómo fue cada una. Una que falla no para la cola; cancelar sí
  la pone en pausa hasta «Seguir con la cola». Si al llegarle el turno el juego está abierto, se salta. Con cola, avisa
  una vez al final. La cola vive mientras la app está abierta: salir o actualizar lo avisa. (MEJORAS 60)

## v1.7.2 (1 dic 2026)

- **Reconstruir sin los NSP ni prod.keys.** Si en la carpeta del juego ya no están los archivos (borrados, disco
  desconectado) pero queda la carpeta de build de una build anterior con el juego extraído, NX Build construye desde
  ella y no pide claves. También vale soltar la propia carpeta `<title ID>_build`. Necesita un nxnative de
  `79347aa9` o posterior. «Liberar espacio» avisa de que borrar `extract/` quita esta posibilidad. (MEJORAS 68)
- **Juegos con motor viejo.** La biblioteca marca «Motor nuevo» en los juegos construidos con otra cadena de shaders que
  la del nxnative de Ajustes, y en el panel del juego dice qué cadena llevan y ofrece reconstruirlos. Los juegos
  Vulkan/GL no se marcan. (MEJORAS 69)
- **Build rápida: solo los shaders vistos.** Nueva opción avanzada para la app de Mac (`--seen-shaders`): compila solo
  los shaders que usaron las pruebas del perfil y los que faltaron al jugar, en minutos en vez de horas; lo demás no se
  dibuja hasta una build completa. Si el juego no la admite, el error lo explica y ofrece «Construir con todos los
  shaders». (MEJORAS 76)

- **.NET ya no hace falta con un nxnative actual.** Desde nxnative `641636e2`, el traductor de shaders y `nx_extract`
  vienen como ejecutables nativos. NX Build lo detecta: la fila de .NET sale en verde («No hace falta: el motor trae sus
  herramientas nativas») y ya no bloquea la build. Con un motor anterior se sigue pidiendo .NET 10. Si falla el
  traductor de shaders, el mensaje recomienda primero actualizar nxnative. «Copiar diagnóstico» indica si el motor usa
  herramientas nativas o .NET. (MEJORAS 49)
- **Aviso de fin de build aunque la app esté delante.** Llega siempre que no estés en la pantalla «Nueva build»: Inicio,
  Biblioteca o Colección, que en el modo consola ocupan la pantalla. Si estás mirando la build, no avisa. (MEJORAS 55)
- **Espacio libre en discos exFAT.** Si macOS dice que hay 0 bytes libres o no contesta, NX Build lo pregunta con
  `statfs`. Antes, una build en un disco externo podía pararse por «0 KB libres». Vale para todas las comprobaciones de
  espacio (build, mover juego, descargas y subidas de Filebox). (MEJORAS 56)
- **Backlog actualizado** con las novedades de nxnative hasta `5d54b885` (MEJORAS 49–54) y de NX2Apple hasta `c69fe8ed`
  (MEJORAS 55–67), y otra vez con nxnative hasta `2b67b381` (MEJORAS 68–74) y NX2Apple hasta `7da8f256` (MEJORAS 75–86). Con ese nxnative ha cambiado la cadena de
  shaders: las apps de Mac construidas antes siguen funcionando (llevan su motor dentro), pero reconstruidas tienen los
  arreglos nuevos.
