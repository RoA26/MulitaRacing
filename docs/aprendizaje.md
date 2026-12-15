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

**Stud**: la unidad de distancia de Roblox, parecida a un ladrillo de LEGO. Un
personaje mide unos 5 studs de alto. Las velocidades se miden en studs por segundo.

**ModuleScript**: un script que no corre solo. Guarda algo (datos o funciones) y lo
entrega con `return` a quien lo pida. Rojo convierte los archivos `.luau` en
ModuleScripts. Los que terminan en `.server.luau` o `.client.luau` se convierten en
scripts normales.

**ReplicatedStorage**: un lugar que ven tanto el servidor como los clientes. Aquí va el
código y los datos que los dos necesitan compartir, como los módulos de configuración.

## Luau

**--!strict**: va en la primera línea. Le pide a Luau que revise los tipos con rigor,
por ejemplo que no sumes un número con un texto. Así los errores aparecen al escribir
el código y no en medio de una carrera.

**Comentarios (`--`)**: todo lo que sigue a `--` en una línea es una nota para
personas. Luau lo ignora.

**Tabla**: la estructura de datos de Luau. Guarda pares `nombre = valor`, por ejemplo
`VelocidadMaxima = 45`, y se lee con un punto: `Manejo.VelocidadMaxima`.

**local**: crea una variable que solo existe dentro de este archivo o bloque. En Luau
casi siempre se usa `local`, para que distintos scripts no se pisen entre sí.

**return (en un módulo)**: lo que el módulo entrega a quien lo usa. Otro script lo
recibe con `require(...)`.

**table.freeze**: congela una tabla para que nadie pueda modificarla después. Si
alguien lo intenta, sale un error.

**function**: un bloque de código con nombre que se puede ejecutar muchas veces.
`(personaje: Model)` es lo que recibe; `: Model` dice de qué tipo es (gracias a `--!strict`).

**require**: abre un ModuleScript y devuelve lo que ese módulo entrega con `return`.

**::** (conversión de tipo): le asegura a Luau que un valor es de cierto tipo, por
ejemplo `:: Humanoid`. Úsalo solo cuando estés seguro, porque Luau te cree sin revisar.

**if ... then ... end**: ejecuta un bloque solo si se cumple una condición.

**for _, x in lista do ... end**: repite un bloque una vez por cada elemento de una
lista. El `_` es la posición del elemento, que aquí no usamos.

## Roblox (scripts)

**game:GetService("...")**: la forma correcta de pedir un servicio del juego, como
`Players` o `ReplicatedStorage`.

**Script de servidor (`.server.luau`)**: Rojo lo convierte en un `Script` que corre
solo en el servidor.

**Players**: el servicio que lista a los jugadores conectados.
`Players:GetPlayers()` da la lista de los que están ahora.

**Eventos y :Connect**: un evento avisa cuando pasa algo, por ejemplo
`PlayerAdded` (entró un jugador) o `CharacterAdded` (apareció su personaje).
`:Connect(funcion)` dice qué función ejecutar cada vez que el evento ocurra.

**Character**: el modelo 3D del jugador en el mundo. Se destruye y se crea de nuevo
cada vez que el jugador reaparece.

**Humanoid**: el objeto dentro del personaje que controla cómo se mueve: velocidad,
salto, vida, etc.

**WalkSpeed**: propiedad del Humanoid; la velocidad al caminar, en studs por segundo.

**WaitForChild("...")**: espera a que exista un hijo con ese nombre antes de seguir.
Sirve para objetos que pueden tardar en cargarse.

**: vs .**: con `.` lees algo (`jugador.Character`); con `:` llamas a una función
del propio objeto (`personaje:WaitForChild(...)`).

## Comunicación cliente ↔ servidor

**RemoteEvent**: un "buzón" para mandar mensajes entre el cliente y el servidor.
El cliente envía con `:FireServer()` y el servidor escucha con `.OnServerEvent`.
Regla de oro: el servidor nunca confía a ciegas en lo que llega. Lo trata como un
*pedido* y decide él si corresponde.

**Script de cliente (`.client.luau`)**: Rojo lo convierte en un `LocalScript`, que
corre en la computadora de cada jugador. Los que están en StarterPlayerScripts corren
una vez cuando el jugador entra, y siguen funcionando aunque el personaje reaparezca.

**ContextActionService**: servicio para asociar una *acción* (por ejemplo
"Galopar") a teclas o botones. Con `:BindAction` una sola línea sirve para
teclado, control y, en celular, crea un botón en pantalla.

**Enum**: una lista fija de opciones con nombre que trae Roblox. Por ejemplo
`Enum.KeyCode.E` (la tecla E) o `Enum.UserInputState.Begin` (se empezó a apretar).
Evita errores de escribir textos a mano.

## Luau (tipos y tablas)

**type**: crea un "molde" con nombre que dice qué campos tiene una tabla y de qué tipo
es cada uno, por ejemplo `type Turbo = { VelocidadExtra: number, Duracion: number }`.
Si una variable dice ser de ese tipo (`local TurboPerfecto: Turbo = {...}`) y a la
tabla le falta un campo o uno está mal escrito, `--!strict` lo marca como error.
Ojo: con `{...} :: Turbo` NO lo revisa, porque `::` le pide a Luau que te crea.

**number**: el tipo de los números en Luau, con o sin decimales (`40`, `0.3`).

**Tablas dentro de tablas**: una tabla puede guardar otras tablas, por ejemplo
`ConfiguracionMulita.Galope.Perfecto.Duracion`. Se lee con un punto por cada nivel.

**table.freeze es superficial**: congela solo la tabla que le pasas, no las tablas que
tiene adentro. Para congelar todo hay que congelar cada tabla interior por separado.

## Roblox (valores)

**Vector3**: tres números juntos (X, Y, Z). Sirve para posiciones, tamaños y
direcciones. Se crea con `Vector3.new(4, 3, 6)`.

**Color3**: un color. `Color3.fromRGB(139, 90, 43)` lo arma con rojo, verde y azul,
cada uno de 0 a 255.
