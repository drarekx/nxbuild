# Cambios de NX Build

Lo pendiente y las ideas están en [MEJORAS.md](MEJORAS.md). Aquí va lo que ya está hecho, lo más nuevo primero.

## Sin publicar (después de v1.7.1)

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
  (MEJORAS 55–67), y otra vez con nxnative hasta `2b67b381` (MEJORAS 68–74) y NX2Apple hasta `7da8f256` (MEJORAS 75–86). Con ese nxnative, los juegos construidos
  antes del 1 dic 2026 hay que reconstruirlos: el formato de los shaders ha cambiado.
