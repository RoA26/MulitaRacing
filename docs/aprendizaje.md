# Diario de aprendizaje — Mulita Racing

Conceptos nuevos de Roblox y Luau, explicados en corto. Se agrega uno cada vez que aparece.

## Herramientas

**Git**: guarda el historial de cambios de los archivos. Si algo se rompe, puedes volver
a una versión anterior. `.gitignore` le dice qué archivos no debe guardar.

**Rokit**: instala herramientas de Roblox (como Rojo) y fija su versión en `rokit.toml`,
para que todos los que trabajen en el proyecto usen exactamente la misma.

**Rojo**: conecta los archivos de texto de tu PC con Roblox Studio. Escribes código en
`src/` y Rojo lo copia en vivo al juego abierto en Studio. Así el código puede vivir en
Git como texto normal.

**default.project.json**: el "mapa" de Rojo. Dice qué carpeta de tu PC va a qué lugar
del juego en Studio.

**rojo serve**: arranca un servidor pequeño en tu PC (localhost, puerto 34872). Este
servidor vigila `src/` y envía cada cambio al plugin de Studio. Tiene que estar corriendo
mientras trabajas. La sincronización va en un solo sentido: de los archivos a Studio.

**Plugin de Studio**: una extensión que agrega funciones a Roblox Studio. El de Rojo
recibe los cambios de `rojo serve`, y su versión debe coincidir con la de Rojo.

**PATH**: la lista de carpetas donde Windows busca los programas cuando escribes su
nombre. Si hay dos copias de un programa, usa la primera que encuentra. Se lee al abrir
la terminal.

## Roblox

**ServerScriptService**: aquí van los scripts que solo corren en el servidor (la
computadora de Roblox que maneja la partida). Los jugadores no pueden ver ni tocar este
código, por eso aquí va lo importante, como contar vueltas o dar monedas.

**StarterPlayerScripts**: aquí van los scripts del cliente (la computadora de cada
jugador). Cuando un jugador entra, Roblox le copia estos scripts. Manejan los controles,
la cámara y la interfaz.

**ReplicatedStorage**: un lugar que ven tanto el servidor como los clientes. Aquí va el
código y los datos que los dos necesitan compartir, como los módulos de configuración.
