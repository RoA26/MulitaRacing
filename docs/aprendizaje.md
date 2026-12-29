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

## Fase 1 — Crear la mulita (servidor)

**CharacterAutoLoads**: propiedad de `Players`. En `false`, Roblox deja de crear el
muñeco de siempre para cada jugador, y nosotros ponemos nuestra mulita en su lugar.

**Instance.new("...")**: crea un objeto nuevo (una pieza, una carpeta…). No aparece en
el mundo hasta que le pones `.Parent` (su "padre" en el árbol del juego).

**Folder**: una carpeta para ordenar objetos. No hace nada por sí sola.

**Part / BasePart**: una pieza física (un bloque). `BasePart` es la "familia" de todas
las piezas: sirve para decir "cualquier pieza" en los tipos.

**CFrame**: posición y rotación juntas. `CFrame.new(posicion)` da una posición sin
rotación. En Roblox, "adelante" es hacia -Z.

**PhysicalProperties**: densidad, fricción y rebote de una pieza. A la mulita le
ponemos fricción 0 porque el manejo lo calcula nuestro script.

**Attachment**: un punto de agarre dentro de una pieza, donde se enganchan las
restricciones físicas.

**AlignOrientation**: una restricción física que gira una pieza hacia la orientación
que le indiquemos. La usamos para que la mulita no se vuelque y mire hacia donde
dice el cliente.

**SetNetworkOwner (dueño de la física)**: decide qué computadora calcula la física de
una pieza. Si se la damos al jugador, su mulita responde sin retraso. A cambio, ese
jugador podría hacer trampa con el movimiento, y por eso lo importante (vueltas,
galope) lo sigue validando el servidor.

**ReplicationFocus**: con streaming, cada jugador recibe solo la parte del mapa
cercana a este punto. Normalmente es el personaje; como no hay personaje, lo ponemos
en la mulita.

**IsA("...")**: comprueba si un objeto es de cierta clase, por ejemplo `IsA("BasePart")`.

**Tipo opcional (`?`)**: `BasePart?` significa "una pieza o nil". `--!strict` te
obliga a comprobar que no sea nil antes de usarla.

**Tabla con llaves de un tipo** (`{ [Player]: number? }`): una tabla que usa jugadores
como llave, por ejemplo para recordar el lugar de salida de cada uno.

**a or b**: da `a` si no es nil (ni false); si no, da `b`. Sirve para valores por defecto.

**while true do ... end** y **break**: `while` repite mientras se cumpla la condición;
`break` sale del bucle antes.

**+=**: `lugar += 1` es lo mismo que `lugar = lugar + 1`.

**task.delay(segundos, funcion)**: ejecuta la función más tarde, sin detener el resto
del script mientras espera.

**AncestryChanged / IsDescendantOf**: el evento avisa cuando un objeto cambia de lugar
en el árbol del juego. `IsDescendantOf(Workspace)` dice si todavía está en el mundo.
Lo usamos para saber cuándo una mulita se cayó del mapa y fue borrada.

**Destroy()**: borra un objeto para siempre.

**Declarar antes de definir**: si dos funciones se necesitan entre sí, se escribe
primero `local crearMulita: (jugador: Player) -> ()` (solo el nombre y su tipo) y más
abajo se le asigna la función.

## Fase 1 — Galope (servidor)

**Atributos (SetAttribute / GetAttribute)**: datos con nombre que se pegan a un objeto,
por ejemplo `mulita:SetAttribute("Estamina", 80)`. Lo que el servidor escribe viaja
solo a todos los clientes. Lo usamos para mostrar la estamina y el turbo sin crear
más RemoteEvents.

**Workspace:GetServerTimeNow()**: un reloj que marca la misma hora en el servidor y en
todos los clientes. Sirve para decir "el turbo dura hasta tal hora" y que todos lo
entiendan igual.

**RunService.Heartbeat**: un evento que se dispara en cada cuadro (unas 60 veces por
segundo). Recibe `dt`, los segundos desde el cuadro anterior.

**Multiplicar por dt**: `recarga * dt` hace que algo avance lo mismo por segundo,
aunque el juego vaya a más o menos cuadros por segundo.

**FireClient(jugador, ...)**: el servidor manda un mensaje a UN cliente por un
RemoteEvent. El cliente lo recibe con `.OnClientEvent`.

**continue**: dentro de un bucle, salta a la siguiente vuelta sin ejecutar el resto.

**math.abs / math.min / math.floor**: valor sin signo, el menor de dos números y
redondear hacia abajo.

**-=**: `estamina -= 35` es lo mismo que `estamina = estamina - 35`.

## Fase 1 — Manejo (cliente)

**Players.LocalPlayer**: en un script de cliente, el jugador de ESTA computadora.

**ModuleScript del cliente**: un `.luau` sin `.client` dentro de `src/client`. Los
scripts de al lado lo cargan con `require(script.Parent.MiMulita)`. `script` es el
propio script y `.Parent` es la carpeta donde está.

**Tipo de función** (`(BasePart) -> ()`): describe una función que recibe una pieza y
no devuelve nada. Sirve para recibir funciones como parámetro.

**ChildAdded**: evento de una carpeta (u otro objeto) que avisa cuando entra un hijo
nuevo.

**UserInputService:IsKeyDown(tecla)**: dice si una tecla está apretada AHORA. Lo
preguntamos en cada cuadro para el manejo.

**GetFocusedTextBox()**: devuelve la caja de texto donde el jugador está escribiendo
(como el chat), o nil. La usamos para no mover la mulita mientras chatea.

**RunService.PreSimulation**: se dispara en cada cuadro, justo antes de calcular la
física. Es el momento de decirle a una pieza qué velocidad tener.

**AssemblyLinearVelocity**: la velocidad de una pieza (y de lo que está pegado a ella),
en studs por segundo. Se puede leer y también cambiar.

**Raycast (rayo)**: `Workspace:Raycast(origen, direccion, parametros)` lanza una línea
invisible y dice qué toca primero. Lo usamos para encontrar el suelo debajo de la
mulita. `RaycastParams` dice qué ignorar.

**Normal**: la flecha perpendicular a una superficie. En suelo plano apunta hacia
arriba; en una rampa se inclina.

**Producto punto (`a:Dot(b)`)**: dice cuánto de la flecha `a` va en la dirección de
`b`. Positivo = mismo lado, cero = de costado, negativo = al revés.

**Producto cruz (`a:Cross(b)`)**: da una flecha perpendicular a las dos. Lo usamos para
calcular la flecha "derecha" a partir de "adelante" y "arriba".

**Magnitude / Unit**: el largo de un Vector3, y el mismo vector con largo 1 (solo la
dirección).

**Lerp**: mezcla dos valores. `a:Lerp(b, 0.25)` queda a un cuarto del camino de `a` a `b`.

**Radianes, math.rad, math.sin, math.cos, math.atan2**: Luau mide los ángulos en
radianes (una vuelta = 2π ≈ 6,28). `math.rad` convierte grados a radianes. `sin` y
`cos` pasan de ángulo a dirección; `atan2` hace lo contrario.

**math.exp para suavizar**: `1 - math.exp(-k * dt)` da la fracción de camino que hay
que recorrer en un cuadro para que el movimiento sea igual de suave a cualquier
cantidad de cuadros por segundo.

**math.clamp(x, min, max)**: deja `x` dentro de un rango.

**if ... then ... else como valor**: `local s = if r < 0 then -1 else 1` elige un
valor en una sola línea.

**typeof(x) == "number"**: comprueba el tipo de un valor mientras el juego corre. Los
atributos pueden no existir todavía, así que lo comprobamos antes de usarlos.

**Workspace.Gravity**: la gravedad del juego, en studs/s² (196,2 por defecto).

**CFrame.fromMatrix**: arma una rotación a partir de las flechas "derecha" y "arriba".

## Fase 1 — Pantalla del galope (cliente)

**ScreenGui / PlayerGui**: un `ScreenGui` es la "hoja" donde se dibuja lo que va pegado
a la pantalla. Para que se vea, va dentro del `PlayerGui` del jugador.
`ResetOnSpawn = false` evita que se borre al reaparecer.

**Frame / TextLabel**: un rectángulo y un texto en pantalla.

**UDim2 y UDim**: tamaños y posiciones en pantalla. Cada eje tiene una parte en
*escala* (0 a 1, proporción de la pantalla) y otra en *píxeles*.
`UDim2.fromScale(0.5, 1)` usa solo escala; `UDim2.fromOffset(300, 16)` solo píxeles.

**AnchorPoint**: qué punto del marco se coloca en su `Position`. (0,5; 0,5) = el
centro, para centrar cosas fácilmente.

**UICorner / UIStroke**: esquinas redondeadas y borde. Con radio 0,5 un cuadrado se ve
como círculo; sin fondo y con borde, como un aro.

**Función que devuelve dos valores**: `return aro, borde` y luego
`local circulo, bordeCirculo = crearAro(...)`. El `_` se usa para el valor que no
necesitamos.

**ContextActionService:BindAction**: asocia una acción ("Galopar") a teclas o botones.
La función recibe el estado (`Begin` al apretar, `End` al soltar) y devuelve `Sink`
para que ninguna otra cosa use esa tecla.

**FireServer() / OnClientEvent**: el cliente manda un pedido al servidor; el servidor
le contesta con `FireClient` y el cliente lo escucha con `OnClientEvent`.

**os.clock()**: un reloj de esta computadora con mucha precisión. Sirve para medir
cuánto tiempo pasó, pero no se puede comparar con el reloj del servidor.

**RunService.RenderStepped**: se dispara justo antes de dibujar cada imagen. Es el
lugar para actualizar la pantalla y la cámara (solo existe en el cliente).

**Prefijo `_` en parámetros**: `_entrada` indica que la función recibe ese valor pero
no lo usa. Así nadie piensa que nos olvidamos de usarlo.

## Fase 1 — Cámara (cliente)

**Workspace.CurrentCamera**: la cámara de este jugador.

**CameraType.Scriptable**: le dice a Roblox que la cámara la mueve nuestro script.

**CFrame.lookAt(desde, hacia)**: una posición en `desde` que mira hacia `hacia`.

**FieldOfView**: el campo de visión de la cámara, en grados. Más grande = se ve más
"abierto" y da sensación de velocidad.

**RunService:BindToRenderStep(nombre, prioridad, funcion)**: como RenderStepped, pero
eligiendo el orden. Con `Enum.RenderPriority.Camera.Value + 1` nuestra cámara corre
después de la de Roblox y por eso es la que manda.

## Fase 2 — Servidor en módulos

**Un script de entrada + módulos**: Roblox arranca los scripts sueltos en cualquier
orden. Por eso el servidor tiene un único script (`Principal.server.luau`) que carga
los módulos con `require` y los arranca en el orden que queremos con `iniciar()`.

**Módulo con funciones**: un módulo puede devolver una tabla de funciones
(`ServicioMulitas.colocar(...)`). Otros scripts las llaman sin saber cómo están hechas
por dentro.

**Guardar una función en una variable**: `puntoDeReaparicion` guarda una función que
otro módulo puede reemplazar con `definirPuntoDeReaparicion`. Así un módulo pregunta
"¿dónde reaparece este jugador?" sin saber nada de carreras.

**SetNetworkOwner(nil)**: le devuelve al servidor el control de la física de una
pieza. Lo usamos para frenar a quien va demasiado rápido.

**Anchored**: una pieza anclada no se mueve ni cae, y nadie la puede empujar. Al
anclarla se pierde el dueño de la física; hay que devolvérselo al desanclarla.

**table.find(lista, valor)**: dice en qué posición de la lista está un valor (o nil).

**warn("...")**: escribe un aviso amarillo en la ventana Output de Studio. Sirve para
enterarse de cosas raras mientras se prueba.

**string.format**: arma un texto con huecos. `%s` es un texto y `%.0f` un número sin
decimales: `string.format("%s va a %.0f", "Ana", 51.7)` → `"Ana va a 52"`.

## Fase 2 — Pista por código

**for i = 1, n do ... end**: repite un bloque contando de 1 a n. `#lista` es la
cantidad de elementos de una lista.

**Resto de la división (`%`)**: `7 % 3` es 1. Sirve para "dar la vuelta": en un
circuito, después del último punto viene el primero.

**export type**: un tipo que otros scripts pueden usar, por ejemplo
`ConstruirPista.DatosPista`.

**table.insert(lista, valor)**: agrega un valor al final de una lista.

**CFrame.Angles(x, y, z)**: una rotación, en radianes, alrededor de cada eje.
`math.pi / 2` es un cuarto de vuelta (90°).

**Multiplicar CFrames (`a * CFrame.new(0, 2, 0)`)**: mueve o gira *desde el punto de
vista de `a`*. Por ejemplo "2 studs hacia arriba de la mulita", aunque esté inclinada.

**Shape = Cylinder**: convierte un bloque en cilindro. Roblox lo pone acostado sobre
el eje X, por eso hay que girarlo para usarlo como disco.

**CanCollide / CanTouch / CanQuery**: si una pieza se puede chocar, si dispara eventos
de contacto y si los rayos la detectan. Apagando las tres, la pieza solo se ve.

**Transparency**: de 0 (sólida) a 1 (invisible).

## Fase 2 — Checkpoints y vueltas

**Checkpoint**: una "pared invisible" en la pista. El servidor solo revisa el
siguiente que le toca a cada corredor, así que saltearse uno (cortar camino) hace
que los demás no cuenten.

**PointToObjectSpace**: convierte una posición del mundo al "punto de vista" de un
CFrame. Para un checkpoint, eso dice si la mulita está delante o detrás de él, y qué
tan al costado.

**Cruce de un plano**: si en una revisión la mulita estaba detrás (Z positivo) y en la
siguiente delante (Z negativo), cruzó. Se calcula el punto exacto del cruce para
comprobar que pasó por dentro del marco.

**table.remove(lista, posicion)**: saca un elemento de una lista y corre los demás.

**math.floor(a / b)**: división redondeada hacia abajo, por ejemplo vueltas
completas = `math.floor(cruces / 8)`.

## Fase 2 — Ciclo de la partida

**Máquina de estados (fases)**: el juego pasa por fases fijas (Lobby → Cuenta
regresiva → Carrera → Fin → Lobby…). En cada momento está en una sola, y cada una
sabe cuándo pasar a la siguiente. Es la forma más clara de ordenar un juego por rondas.

**task.wait(segundos)**: pausa ESTE código unos segundos sin trabar el resto del juego.
`task.wait()` sin número espera un solo cuadro y devuelve cuánto tiempo pasó.

**task.spawn(funcion)**: arranca una función "en paralelo". La usamos para el ciclo
`while true` de la partida; si no, el script se quedaría atrapado en ese bucle y no
seguiría con lo demás.

**Atributos en el jugador**: `jugador:SetAttribute("Vuelta", 2)` lo ven todos los
clientes. Sirve para mostrar el progreso de cada uno sin crear RemoteEvents.

**Poner un atributo en nil**: `SetAttribute("Vuelta", nil)` lo borra.

**for clave in tabla do**: recorre las llaves de una tabla (aquí, los jugadores
participantes) sin necesitar el valor.

## Fase 2 — Posiciones en vivo

**table.sort(lista, funcion)**: ordena una lista. La función recibe dos elementos y
responde `true` si el primero va antes. Ahí ponemos las reglas: primero quien terminó,
después quien cruzó más checkpoints, después quien está más cerca del siguiente.

**table.clone(lista)**: hace una copia de la lista. Ordenamos la copia para no
desordenar la original.

**math.huge**: un número "infinito", más grande que cualquier otro. Útil como
"distancia desconocida, ponlo al final".

**Tabla con objetos como llave**: `distancia[corredor]` guarda un número por corredor.
Las llaves de una tabla pueden ser cualquier cosa, no solo textos o números.

## Fase 2 — Pantalla de carrera y velocímetro

**DisplayOrder**: el orden de las capas de pantalla (ScreenGui). La de número más
alto se dibuja encima. Así la barra de estamina queda sobre el fondo del velocímetro.

**UIListLayout**: acomoda solos a los hijos de un marco, uno debajo del otro, en el
orden de su `LayoutOrder`.

**UIPadding**: margen interno de un marco, para que el texto no toque el borde.

**TextXAlignment**: alinear un texto a la izquierda, al centro o a la derecha.

**Rotation (en pantalla)**: gira un marco, en grados. Lo usamos para que cada rayita
del velocímetro apunte al centro.

**math.ceil**: redondea hacia arriba. En una cuenta regresiva, si faltan 2,3 segundos
se muestra "3".

**Relleno con ceros (`%05.2f`)**: en `string.format`, pide 2 decimales y un largo
mínimo de 5 rellenando con ceros: 3,5 → "03.50".

## Fase 2 — Pantalla final

**Módulo solo de tipos**: `TiposCarrera` exporta el tipo `Resultado` y devuelve una
tabla vacía. Servidor y cliente lo usan para hablar del mismo formato.

**FireAllClients(...)**: el servidor manda un mensaje a TODOS los clientes a la vez.

**any**: el tipo de "cualquier cosa". Lo que llega por un RemoteEvent es `any`, por
eso lo revisamos con `typeof` antes de usarlo.

**ScreenGui.Enabled**: muestra o esconde toda una capa de pantalla de una vez.

**ClearAllChildren()**: borra todo lo que hay dentro de un objeto.

**GetAttributeChangedSignal("Nombre")**: un evento que avisa cuando cambia ese
atributo concreto. Útil para reaccionar a un cambio sin revisar en cada cuadro.

**TextScaled**: achica (o agranda) el texto para que entre justo en su caja.

**"\n" en un texto**: salto de línea.

**DisplayName**: el nombre que el jugador eligió mostrar (puede repetirse; `Name` y
`UserId` no).

## Fase 2 — Reaparecer

**Último punto de reaparición**: cada corredor guarda un CFrame que se actualiza al
cruzar un checkpoint. Si se cae o se atasca, el servidor lo teletransporta ahí.

**Detectar atascados**: si un corredor va casi quieto durante varios segundos
seguidos, el servidor lo hace reaparecer. Se cuenta con un acumulador de tiempo que
vuelve a 0 apenas se mueve.

**Tiempo de espera (cooldown)**: guardar "a qué hora podrá volver a hacerlo"
(`proximaReaparicionManual`) y rechazar los pedidos anteriores a esa hora. Evita que
alguien abuse de la tecla R.

**$properties en default.project.json**: Rojo también puede cambiar propiedades de
los servicios, por ejemplo `Players.CharacterAutoLoads = false`, desde el arranque
del juego.

**jugador.Character = nil**: le dice a Roblox que el jugador ya no tiene personaje.

## Auditoría — herramientas

**luau-lsp analyze**: revisa los tipos de todos los archivos sin abrir Studio, igual
que el editor cuando subraya en rojo. Necesita los tipos de Roblox (un archivo
`.d.luau`) y el `sourcemap.json` de Rojo para saber dónde vive cada script.

**luau (el programa)**: corre código Luau en la PC, fuera de Roblox. No conoce
`game`, `Vector3` ni nada de Roblox, así que sirve para probar funciones "puras"
(que solo hacen cuentas).

**Función pura**: recibe datos y devuelve un resultado, sin tocar nada más (ni
jugadores, ni piezas, ni servicios). Es fácil de probar: misma entrada, misma salida.

**require con texto** (`require("../src/server/ReglasGalope")`): fuera de Roblox los
módulos se buscan por su ruta de archivo, relativa al script que los pide.

**`...` en un script**: los argumentos que recibió el programa. `{ ... }` los junta en
una tabla.

**.gitattributes**: reglas de Git por tipo de archivo. `*.sh text eol=lf` hace que
los scripts de bash siempre tengan finales de línea de Linux, porque con los de
Windows bash falla.

## Auditoría — anti-trampas y robustez

**Dueño de la física (network owner)**: el jugador dueño de una pieza le manda al
servidor su posición y su velocidad. Por eso puede mentir en las dos: el servidor
tiene que comprobar la velocidad que dice la pieza y también la distancia que de
verdad recorrió.

**Ventana de medición**: en vez de mirar un solo cuadro, guardar las posiciones de
los últimos segundos y medir con la más vieja y la más nueva. El lag y los choques
mueven poco el promedio; un tramposo que va rápido "a pulsos" no lo puede esconder.

**Volver atrás (rollback)**: castigar devolviendo al jugador a donde estaba antes de
la trampa. Quita justo lo que ganó.

**Comparar Vector3 con ==**: dos Vector3 son iguales si sus tres números son
iguales. Sirve para saber si llegó una posición nueva o sigue la misma.

**Número de turno**: un contador que sube cada vez que se pide algo. Una tarea
programada para más tarde (`task.delay`) guarda su número y, al despertar, solo
actúa si sigue siendo el último. Así una tarea vieja no pisa a una nueva.

**pcall y xpcall (llamadas protegidas)**: corren una función y, si da error, en vez
de detener todo devuelven `false`. `xpcall` además llama a otra función con el
error, por ejemplo para agregarle `debug.traceback()`: la lista de funciones por las
que pasó, que dice dónde falló.

**Mapa en vez de lista**: `{ [Player]: number }` guarda "para cada jugador, su
número". Si uno se va, se borra su entrada y los demás conservan el suyo; en una
lista, al sacar uno, los de atrás se corren de lugar.

## Paso 0 — limpieza

**Cubeta de fichas (token bucket)**: forma clásica de limitar mensajes por segundo.
Cada mensaje gasta una ficha, las fichas se recargan solas con el tiempo y hay un
máximo. Permite ráfagas cortas pero no un chorro sin fin.

**Funciones genéricas (`<T>`)**: `function elegir<T>(candidatos: { T }) ...` funciona
con cualquier tipo de elemento. La misma regla elige jugadores en el juego y textos
en la prueba.

**Copias de configuración para pruebas**: el programa `luau` no conoce `Vector3`.
`comprobar.sh` pega unos reemplazos falsos arriba de cada módulo de configuración y
guarda una copia en `.herramientas/pruebas/` para que las pruebas usen los números
de verdad.

**Módulos compartidos chicos** (`Nombres`, `Reloj`): cuando el mismo texto o la misma
línea aparece en varios scripts, se escribe una sola vez en un módulo. Si cambia,
cambia en un solo lugar, y un error de tipeo lo marca --!strict.

## Fase 3 — IA

**Piloto**: quien maneja una mulita, jugador o IA. Usar una tabla propia como llave
(en vez de `Player`) permite que todo el servidor trate igual a los dos.

**Avisos propios (alAgregar / alQuitar)**: una lista de funciones que un módulo
llama cuando pasa algo. Los demás módulos se anotan; así no dependen de eventos de
Roblox que no existen para una IA.

**Física del servidor**: `SetNetworkOwner(nil)` deja la física de una pieza en manos
del servidor. Las IA funcionan así: el servidor las maneja y nadie puede hacer
trampa con ellas.

**Seguir una línea de puntos**: apuntar al próximo punto y, al acercarse, pasar al
siguiente. Con `math.atan2` se convierte la dirección en un ángulo para girar.

**Azar con semilla**: `math.randomseed(1234)` hace que `math.random()` dé siempre la
misma secuencia. Sirve para que una prueba con azar dé siempre lo mismo.

**Distribución normal (campana)**: números al azar que caen casi siempre cerca del
centro y pocas veces lejos. Sirve para imitar el error humano al apretar a tiempo.

## Fase 4 — poderes

**Funciones genéricas (`<T>`)**: `Estado<T>` es un molde que sirve con cualquier tipo
de dato adentro. ReglasVelocidad guarda junto a cada posición "lo que quiera quien
la usa": ValidarVelocidad guarda un CFrame; la prueba, un número.

**Probar simulando**: para comprobar que nadie es castigado por un golpe, la prueba
imita a una mulita cuadro a cuadro (como hace Roblox) y le aplica cientos de golpes
distintos. Así aparecieron casos que a mano no se veían.

**Velocidades que se suman**: dos velocidades en distintas direcciones no se suman
como números. 45 hacia adelante más 25 de costado dan √(45² + 25²) ≈ 51, no 70.

**TweenService**: anima una propiedad de a poco (tamaño, posición, transparencia)
durante un tiempo. `Completed` avisa cuando termina la animación.

**WeldConstraint**: pega dos piezas para que se muevan juntas. Con `Massless`, la
pieza pegada no cambia el peso (el globo no frena a la mulita).

**ParticleEmitter**: lanza muchas partículas chiquitas (la nube de pulgas, los
brillos de la alfalfa).

**AnchorPoint**: qué punto de un elemento de pantalla se coloca en `Position`.
(1, 1) es la esquina de abajo a la derecha.

## Fase 5 — súper turbo

**ColorCorrectionEffect**: un filtro de color sobre toda la imagen (va en Lighting).
Si lo crea un script del cliente, solo lo ve ese jugador.

**Color3.fromHSV(tono, saturación, brillo)**: arma un color por tono (0 a 1 recorre
el arcoíris), saturación (gris → color puro) y brillo. Cambiar solo el tono, con el
brillo fijo, da colores que cambian sin destellar.

**Trail**: una estela que deja una pieza al moverse, entre dos Attachments (puntos
pegados a la pieza).

**GuiService.ReducedMotionEnabled**: la opción de "movimiento reducido" que el
jugador elige en Roblox. Respetarla es parte de hacer un juego accesible.

**TextButton.Activated**: se dispara al hacer clic, tocar la pantalla o apretar con
el mando; sirve para todos los dispositivos.

## Fase 6 — contenido

**Varias pistas en un mismo lugar**: se construyen todas al empezar, separadas, y la
partida elige cuál se corre. Es más simple que borrar y rearmar una pista entre
carreras.

**CustomPhysicalProperties**: cambia el roce, el peso y el rebote de una pieza. Sirve
para que el hielo no resbale más que la tierra.

**Random.new(semilla)**: un generador de azar propio. Con la misma semilla da siempre
los mismos números: la decoración "al azar" sale igual en todos los servidores.

**Lighting**: la luz del juego (hora del día, color del ambiente, niebla). Si la
cambia el servidor, la ven todos.

**Massless**: una pieza que no pesa. Las orejas, la cola y las patas no cambian
cómo se mueve la mulita.

**UIListLayout y UIStroke**: UIListLayout acomoda los botones uno debajo del otro;
UIStroke dibuja un borde alrededor de un elemento de pantalla.

## Fase 7 — monedas

**DataStore**: el "disco" de Roblox para guardar datos entre partidas. `GetAsync` lee
y `UpdateAsync` guarda. Pueden fallar (Roblox ocupado, sin internet), por eso van
dentro de `pcall` y con reintentos.

**Reintentos con espera creciente**: si algo falla, se espera 1 s, después 2, 4,
8… antes de reintentar. Así no se satura más un servicio que ya está saturado.

**BindToClose**: una función que Roblox llama antes de apagar el servidor. Ahí se
guardan los datos de todos los que siguen conectados.

**Normalizar datos**: lo que viene del guardado puede estar viejo o roto. Antes de
usarlo se revisa campo por campo y se arma una tabla limpia.

**Atributos con listas**: los atributos no guardan tablas. Una lista se puede
mandar como texto separado por comas y separarla con `string.split`.

## Segunda tanda — guardado

**Bloqueo de sesión**: junto con los datos se guarda una marca "los usa tal servidor
hasta tal hora". Un servidor solo escribe si la marca es suya. Si un servidor se cae
sin soltarla, la marca vence sola.

**`UpdateAsync` que no escribe**: si la función que le pasas devuelve `nil`, Roblox
no cambia nada. Sirve para "escribir solo si…". Ojo: Roblox puede llamar a esa
función más de una vez (si otro servidor escribió en el medio), así que vale lo de
la última llamada.

**`os.time()` y `os.clock()`**: `os.time()` es la hora del mundo en segundos, igual
en todos los servidores. `os.clock()` cuenta desde que arrancó este servidor:
sirve para medir duraciones, pero no para comparar entre servidores.

**`HttpService:GenerateGUID(false)`**: da un texto al azar que no se repite nunca
(por ejemplo, `"3F2504E0-4F89-11D3-9A0C-0305E82C3301"`). Sirve como ficha única.

**Inyectar dependencias**: `ReglasSesion` no llama al DataStore ni al reloj
directamente, los recibe como funciones. En el juego le pasamos los de verdad; en
la prueba, unos falsos que pueden fallar o adelantar el tiempo.

## Segunda tanda — controles

**Mando (gamepad)**: `UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1)`
da un `InputObject` por cada palanca, gatillo y botón. En la palanca, `Position.X`
y `Position.Y` van de -1 a 1; en los gatillos (`ButtonR2`, `ButtonL2`),
`Position.Z` dice cuánto están apretados, de 0 a 1.

**Zona muerta**: una palanca suelta casi nunca marca exactamente 0. Por debajo de
un pequeño umbral se toma como 0, y lo que queda por encima se reparte otra vez
de 0 a 1 para que el giro empiece suave.

**Varios dedos a la vez**: cada dedo es un `InputObject` distinto. Guardando el del
`InputBegan` de un botón, se puede mirar después su `UserInputState`: pasa a `End`
cuando se levanta el dedo, aunque se haya corrido fuera del botón.

**`GuiService.TouchControlsEnabled = false`**: apaga la palanca y el botón de salto
que Roblox pone en el celular.

**`utf8.len` y `string.len`**: `string.len` cuenta bytes, y una letra como "◀" o "ñ"
ocupa más de uno. `utf8.len` cuenta letras.

**`UIScale` en una ScreenGui**: achica (o agranda) todo lo que hay adentro, letras
incluidas. Puesto directamente en la ScreenGui, lo que está pegado a un borde
sigue pegado a ese borde. Es la forma más simple de que una interfaz hecha en
puntos fijos entre en un celular.

**`ScreenInsets`**: por defecto, una ScreenGui deja libre la barra de arriba de
Roblox y la muesca del celular (zona segura).

**`UserInputService:GetLastInputType()`**: dice qué se usó por última vez
(teclado, mouse, toque, mando…). Sirve para mostrar "aprieta E", "aprieta X" o
"toca PODER" según con qué se esté jugando.

**`TextWrapped`**: si el texto no entra en una línea, sigue en la siguiente en vez
de salirse de la caja.

**Cámara que no atraviesa paredes**: se lanza un rayo desde la mulita hacia donde
iría la cámara. Si choca con algo, la cámara se pone un poco antes de ese punto.
Se hace al final, después de suavizar, para que nunca quede adentro de un muro.

**`RaycastParams.RespectCanCollide`**: con `true`, el rayo ignora las piezas que
no chocan (`CanCollide = false`), como efectos o zonas invisibles.

**`TweenService`**: anima una propiedad desde su valor actual hasta otro, y Roblox
calcula los cuadros intermedios. `TweenInfo.new(duración, curva, dirección)` dice
cómo: `Quad` con `Out` arranca rápido y frena al final.

## Tercera tanda (pruebas en Studio)

**`WedgePart`**: una pieza con forma de cuña (un triángulo rectángulo estirado).
Acostada, sirve para tapar huecos triangulares, como la esquina de afuera de una
curva. Su ángulo recto está abajo y atrás (lados -Y y +Z de la pieza).

**Barrera invisible**: una pieza con `Transparency = 1` (no se ve) pero
`CanCollide = true` (se choca). Con `CanQuery = false` además, los rayos la
atraviesan: así no confunde a la cámara ni al rayo que busca el suelo.

**Letras sin un símbolo**: no todas las fuentes de Roblox tienen todos los
símbolos de Unicode. Si falta uno (como ↺ en GothamBold), se ve un cuadradito
vacío. Por eso conviene usar palabras o símbolos comunes en los botones.

**Gravedad sin roce**: una pieza con `Friction = 0` sobre una rampa resbala
cuesta abajo con toda la fuerza de la gravedad de Roblox (`Workspace.Gravity`,
196,2 studs/s²). Si además el código suma su propio empujón de pendiente, la
pendiente se siente dos veces.

**Un cuadro suelto de la física**: cuando dos piezas quedan metidas una dentro
de otra, Roblox las separa de golpe y una puede tener, durante un solo cuadro,
una velocidad enorme. Por eso una regla contra trampas no debe castigar por un
solo cuadro: tiene que pedir que dure un poquito (0,1 s).

## Cuarta tanda

**Bola hundida como mancha**: para pintar una mancha sobre un cuerpo redondo,
se mete una bola (`Shape = Ball`) casi entera dentro del cuerpo. Lo que asoma
por fuera se ve como una pinta redonda pegada a la piel. Una placa plana, en
cambio, queda flotando sobre la curva.

**Atmosphere**: un objeto dentro de `Lighting` que pinta el aire: con
`Density` el fondo se pierde antes, `Color` y `Decay` le dan color al horizonte,
`Haze` agrega bruma y `Glare` brillo alrededor del sol. Si hay un Atmosphere,
Roblox ignora la niebla vieja (`FogEnd` y `FogColor`).

**Clouds**: un objeto dentro de `Workspace.Terrain` que dibuja nubes que se
mueven solas, despacio. `Cover` dice cuánto cielo tapan y `Density` qué tan
espesas son. No necesita imágenes ni recursos de la tienda.

**Tween sobre varias cosas a la vez**: `TweenService:Create` sirve para
cualquier propiedad que sea número, color o posición, no solo para piezas. Aquí
cambia de a poco la luz (`Lighting`), el aire (`Atmosphere`) y las nubes.

**SurfaceGui**: una pantalla pegada a una cara (`Face`) de una pieza, donde se
pueden poner textos e imágenes como en la interfaz normal. Con
`LightInfluence = 0` el texto no se oscurece con la sombra.

**string.upper y los acentos**: `string.upper` solo pasa a mayúscula las letras
sin acento del inglés. Con "Cañón" daría "CAñóN", porque la ñ y la ó ocupan más
de un byte. Por eso el nombre de la pista se muestra tal como está escrito.

**UIScale y UITextSizeConstraint**: un `UIScale` achica todo lo que está
adentro, pero el tamaño máximo de un `UITextSizeConstraint` se mide en píxeles
reales y no se achica. Con `TextScaled`, en un celular unos textos quedan más
grandes que los demás. Para nombres que pueden no entrar es más parejo usar un
tamaño fijo con `TextTruncate = AtEnd` (termina en "…").

**AutomaticSize**: con `AutomaticSize = Y`, un Frame mide de alto lo que ocupa
lo que tiene adentro. Así no hay que sumar a mano el alto de cada fila (y no se
olvida ninguna).

## Quinta tanda

**La API de audio (AudioPlayer, Wire, AudioFader, AudioDeviceOutput)**: el
sonido nuevo de Roblox se arma como un equipo de música con cables. Un
`AudioPlayer` reproduce un audio (`Asset = "rbxassetid://…"`); un `Wire` (cable)
lleva el sonido de un objeto a otro (`SourceInstance` → `TargetInstance`); un
`AudioFader` es una perilla de volumen; y un `AudioDeviceOutput` son los
parlantes de la computadora. Así, bajar la perilla de "Música" baja todas las
músicas juntas.

**IsReady y TimeLength**: un `AudioPlayer` avisa con `IsReady = true` cuando el
audio ya cargó, y `TimeLength` dice cuántos segundos dura. Sirve para comprobar
que un número de audio existe y se puede usar.

**Un remoto solo para avisos**: `AvisoEfecto` va del servidor a todos los
clientes (`FireAllClients`) y solo sirve para sonido e imagen. Si un cliente lo
usara al revés, el servidor lo ignora (`LimiteMensajes.ignorar`).

**Weld y C0 para animar sin física**: un `Weld` une dos piezas y su `C0` dice
dónde queda una respecto de la otra. Si un script del cliente cambia el `C0`,
el cambio se ve solo en esa computadora (no viaja al servidor). Con piezas
`Massless` y sin choque, sirve para animar el aspecto sin cambiar la física.

**ParticleEmitter:Emit**: un emisor con `Rate = 0` no suelta nada solo; con
`:Emit(10)` suelta 10 partículas de una vez. Es lo ideal para un golpe o un
aterrizaje (una nube de polvo y listo). `LightEmission = 0` hace que no brillen.

**math.noise**: da números "suaves": si le pasas valores cercanos, devuelve
resultados cercanos. Para temblar la cámara es mejor que `math.random`, que
salta de un lado a otro y marea.

**Tabla débil (`__mode = "k"`)**: una tabla cuyas claves no "retienen" a los
objetos: cuando una mulita se borra, su fila en la tabla también desaparece
sola, sin tener que limpiarla a mano.


**BindActionAtPriority**: como `BindAction` de ContextActionService, pero con
prioridad. Si dos acciones usan la misma tecla, gana la de prioridad más alta, y
con `Sink` la tecla no le llega a nadie más. El duelo la usa para que las
flechas vayan a la combinación y no al manejo mientras dura.

**ColorCorrectionEffect**: un efecto en Lighting que cambia el color de toda la
pantalla. Con `Saturation` negativo los colores se apagan (hacia el gris). Con
TweenService se cambia despacio para que no haya destellos.

**Genéricos en funciones (`function f<K>(...)`)**: la `K` es un tipo "a
elegir". ReglasDuelo trabaja con participantes de tipo K: en el juego son
Pilotos y en las pruebas son textos ("ana", "beto"). Así la misma regla se
prueba sin Roblox.

**Juzgar con el reloj del servidor**: si el cliente dijera "apreté a tiempo",
un tramposo podría mentir. Por eso el cliente solo manda qué tecla apretó y el
servidor mira la hora en que le llegó, con un pequeño margen por el lag.

## Sexta tanda

**OrderedDataStore**: un almacén de Roblox que guarda números y los mantiene
ordenados. `GetSortedAsync(true, 8)` devuelve los 8 más chicos (los mejores
tiempos). Solo guarda enteros: por eso los tiempos van en milésimas.

**UpdateAsync que no escribe**: si la función devuelve `nil`, Roblox no cambia
nada. Así un tiempo peor no pisa a uno mejor.

**JSONEncode / JSONDecode**: convierten una tabla en texto y al revés. Los
atributos no guardan tablas, así que las misiones viajan como texto JSON.

**Requires circulares**: si A requiere a B y B requiere a A, Roblox da error.
EventosProgreso evita el círculo: los que avisan y el que escucha solo lo
requieren a él.

**ScrollingFrame**: un marco con barra para desplazar. Con
`AutomaticCanvasSize` Roblox calcula solo cuánto mide lo de adentro.

**BillboardGui**: un cartel que flota sobre una pieza y siempre mira a la
cámara. Lo usa el "Zzz" del bostezo.

**Weld.C0 que cambia**: una soldadura (Weld) une dos piezas con una distancia
y un giro fijos (C0). Si el servidor cambia C0 un poco en cada cuadro, la pieza
soldada gira alrededor de la otra: así gira el poncho.

**ContextActionResult.Pass y Sink**: una acción de ContextActionService
devuelve `Sink` ("esta tecla la usé yo, nadie más") o `Pass` ("no es para mí,
que la use otro"). El duelo devuelve `Pass` fuera de carrera, así el botón B
del mando sigue sirviendo para salir de los menús.

**UpdateAsync con dos valores (RTBF)**: la función que se le da a UpdateAsync
puede devolver, además del dato nuevo, una lista de UserIds: los dueños del
dato. Roblox los usa para borrar los datos de un jugador que pide que lo
olviden (derecho al olvido, en inglés "right to be forgotten").

**Stats (rendimiento)**: el servicio `Stats` dice cuánto tarda cada parte de un
cuadro: `HeartbeatTime` (scripts), `PhysicsStepTime` (física) y
`RenderCPUFrameTime` (dibujar). Sirve para saber qué frena el juego antes de
cambiar nada.

**StudioTestService (pruebas con varios jugadores)**: un servicio para que
un plugin (o la barra de comandos) abra una prueba con un servidor y varios
jugadores simulados (`ExecuteMultiplayerTestAsync`, hasta 8). Desde el
servidor de la prueba, `AddPlayers(n)` suma jugadores a mitad de partida y
`EndTest()` la termina; desde un jugador, `LeaveTest()` lo hace salir. Los
jugadores simulados se llaman Player1, Player2… y tienen ids negativos (-1,
-2…), así que el código que guarda datos tiene que saber que no son personas.

**Simulador de dispositivos (Device Simulator)**: en Studio, la pestaña Test →
Device muestra el juego con el tamaño de pantalla de un celular o una tablet,
de costado o vertical. Sirve para ver si los textos se leen y si algo queda
tapado. Ojo: los clics del mouse no cuentan como toques del dedo.

**StarterGui.ScreenOrientation**: dice cómo puede girar la pantalla en un
celular. `LandscapeSensor` = siempre acostada, hacia cualquiera de los dos
lados; `Sensor` = sigue al celular, también vertical.


**`GetNetworkOwner()`**: dice qué jugador calcula hoy la física de una pieza
(nil = el servidor). Cuando cambia, por un momento llegan posiciones viejas
del dueño anterior, así que la validación de velocidad empieza a medir de
cero.

**SurfaceGui con `PixelsPerStud`**: en vez de un tamaño fijo en puntos, el
dibujo tiene tantos puntos por cada stud de la pieza. Si la pieza crece, el
dibujo crece con ella. Lo usa el anillo del velocímetro, pegado a la cara de
arriba (`Top`) de una pieza invisible que sigue a la mulita.

**`CFrame.fromMatrix(posición, derecha, arriba)`**: arma una orientación a
partir de dos ejes. Sirve para apoyar algo sobre una pendiente: "arriba" es la
normal del suelo (la flecha que sale perpendicular a él).

**`UIGradient`**: pinta un marco con un degradé de colores (`Color`, un
`ColorSequence` con varios puntos) en la dirección de `Rotation`. Para correr
los colores, se arma un `ColorSequence` nuevo en cada cuadro.

**Efectos de audio (`AudioPitchShifter`, `AudioFlanger`)**: piezas de la API
de audio que se ponen en el camino de los cables, entre el reproductor y la
salida. El primero cambia el tono (`Pitch`: 1 = normal). El segundo mezcla una
copia del sonido que se atrasa y se adelanta, y suena como "girando" (`Mix`,
`Depth`, `Rate`). Con `Bypass = true` dejan pasar el sonido sin tocarlo.

**Inclinar la cámara (`CFrame.Angles(0, 0, ángulo)`)**: multiplicar el CFrame
de la cámara por un giro sobre Z la inclina de costado, como al ladear la
cabeza. El súper turbo lo usa con una onda lenta (seno) para mecerla.

**ServerStorage**: un lugar del juego que solo ve el servidor; nada de lo que
hay ahí (ni sus atributos) viaja a los jugadores. El registro de velocidad
guarda ahí sus últimos informes, porque nombran a jugadores y no hace falta
que todos los vean.

**Cero negativo (`-0`)**: los números de Luau pueden ser "menos cero".
`math.ceil(-0.3)` da `-0`, que vale lo mismo que `0` en las cuentas
(`-0 == 0` es true) pero `tostring` lo escribe "-0". Para mostrarlo bien, se
reemplaza por un `0` escrito a mano.

**Player.Presence**: dice si el juego ya terminó de cargar en el dispositivo
del jugador. En celulares puede haber un anuncio antes de entrar: PlayerAdded
llega antes, pero el jugador todavía no puede jugar. Cuando Presence es
`Enum.PlayerPresence.Connected`, ya está.

**SocialService:PromptGameInvite**: abre la ventana oficial de Roblox para
invitar amigos al juego. Antes se pregunta `CanSendGameInviteAsync` (puede
fallar, por eso va dentro de `pcall`): no en todos los dispositivos o cuentas
se puede invitar.

**UIGridLayout y AutomaticSize**: UIGridLayout acomoda los hijos en una
grilla de celdas iguales (por ejemplo, los nombres en dos columnas).
AutomaticSize hace que un marco crezca solo según lo que tiene adentro.

**Player:GetNetworkPing()**: cuánto tarda la conexión de un jugador, en
segundos. El duelo lo usa para darle un poco de margen a quien tiene mal
internet (con un tope, para que nadie pueda pedir de más).

**UserInputService.TouchMoved**: avisa cada vez que un dedo se mueve en la
pantalla, con su posición. Comparando con dónde se apoyó, se sabe hacia
dónde deslizó.

**Players:GetUserThumbnailAsync**: da la imagen del avatar de un jugador
(por ejemplo, la cara) para ponerla en un ImageLabel. Tarda un poco (es
"Async"), por eso se pide en un task.spawn y dentro de pcall.

**RunService:IsStudio()**: true si el juego corre en Studio. Sirve para
cosas de prueba que no deben existir en el juego publicado.

**Players:CreateHumanoidModelFromDescription**: arma un personaje con la
ropa, el cuerpo y los accesorios de un jugador (la descripción se pide con
GetHumanoidDescriptionFromUserIdAsync). Lo usamos para el conductor del
carromula.

**Humanoid.EvaluateStateMachine = false**: el Humanoid deja de decidir si
camina, salta o se cae. Queda solo para que se vea la ropa.

**Model:ScaleTo(escala)**: agranda o achica un modelo entero (también un
avatar) sin romperlo.

**Transform de una articulación (Motor6D o AnimationConstraint)**: la pose
de esa articulación en tu pantalla. No viaja por la red: cada computadora la
pone para sí misma, en RunService.PreSimulation.

**Beam**: una cinta dibujada entre dos Attachment. Sigue a las dos puntas
solas: así se hacen las riendas de la mano a la boca de la mulita.

**Cuadros por segundo (fps)**: cuántas imágenes por segundo dibuja la
computadora. 60 se ve fluido, 30 se juega bien, menos de 25 se nota a
tirones. Se mide en RunService.RenderStepped: el "dt" de cada cuadro es lo
que tardó, y 1 / dt son los cuadros por segundo de ese momento.

**Stats.RenderCPUFrameTime y RenderGPUFrameTime**: cuánto tarda la
computadora en preparar el dibujo (CPU) y en pintarlo (la placa de video,
GPU). Sirve para saber dónde está el cuello de botella: en Mulita Racing es
la CPU (muchas piezas que mover y revisar), no la placa de video.

**BasePart.LocalTransparencyModifier**: transparencia extra que vale solo
en tu pantalla (1 = no se dibuja). La usamos para no dibujar los detalles
chicos de los carromulas lejanos sin cambiar nada para los demás.

**CastShadow**: si una pieza hace sombra. Las sombras de cosas que se mueven
se vuelven a calcular en cada cuadro; apagarlas en lo que no se nota ahorra
trabajo.

**Lighting.GlobalShadows**: prende o apaga todas las sombras del sol de una
vez (lo usa la calidad Baja).

**Campo de visión de la cámara (Camera.FieldOfView)**: el ángulo vertical
que ve la cámara. Con él y el tamaño de la pantalla se puede saber si algo
queda dentro de lo que se ve, para no animar lo que está fuera de cámara.

**Histéresis**: usar dos umbrales distintos para bajar y para subir (y más
tiempo para subir). Así la calidad automática no salta de un nivel a otro
cuando el juego anda justo en el borde.

**Material Neon**: un material que brilla con luz propia. Casi transparente
(0,82) queda como una columna de luz suave: la usamos para los vientos del
Cielo, que se notan sin tapar la pista. (Probamos ForceField, otro material
"de energía", pero contra el cielo claro casi no se veía.)

**CFrame:VectorToObjectSpace / VectorToWorldSpace**: como PointToObjectSpace,
pero para direcciones (velocidades), no para posiciones. Con ellas el viento
separa la velocidad en "a lo largo del camino" y "de costado", corrige solo
la de costado y la vuelve a armar.

**Mezcla de Fisher-Yates**: la forma correcta de desordenar una lista al
azar: se recorre de atrás para adelante y cada elemento se cambia con uno al
azar de los que quedan antes. Así cada orden tiene la misma probabilidad. La
usa la copa para sortear sus pistas.

**Juzgar el tiempo con margen por lag**: el cliente manda a qué hora apretó
(con el reloj compartido). El servidor no le cree del todo: recorta esa hora
para que no sea más vieja que "ahora menos el ping" ni del futuro. Así el lag
no hace perder, pero mentir solo da unas centésimas. Lo usa el Triple
acierto.

**Accesorios por punto de enganche**: cada accesorio de un avatar (pelo,
sombrero, collar) tiene un Attachment con un nombre como HatAttachment o
NeckAttachment, y se pega a la parte del cuerpo que tiene otro con el mismo
nombre. Así sabemos qué va en la cabeza sin conocer el avatar: lo usa la
primera persona para esconder solo lo que tapa los ojos.

**Acciones "mientras se mantiene"**: con ContextActionService, la función
de la acción recibe el estado de la tecla (Begin al apretar, End al soltar,
Cancel si se pierde). Mirar atrás se prende con Begin y se apaga con End o
Cancel.

**Un módulo es una copia por cada lugar que lo carga**: `require` da la
misma tabla a todos los scripts del juego, pero el código que corremos para
probar desde afuera carga otra copia. Cambiar esa copia no cambia el juego:
para probar de verdad hay que usar el juego como un jugador (teclas, clics).

**PreferredInput**: `UserInputService.PreferredInput` dice con qué juega la
persona (teclado y ratón, mando o pantalla táctil) y cambia si agarra otro.
Es lo que Roblox recomienda para elegir qué botón mostrar, en vez de mirar
la última tecla apretada.

**Medir un texto antes de mostrarlo**: `TextService:GetTextBoundsAsync`
dice cuánto alto ocupa un texto con una letra, un tamaño y un ancho dados.
Con eso comprobamos que todas las ayudas entren en dos líneas sin cortarse.

**Una tabla vacía como llave única**: `local llave = {}` crea una tabla que
no es igual a ninguna otra. Sirve como nombre único para guardar cosas: el
límite de mensajes usa una por cada conexión, así dos oyentes del mismo
remoto no comparten la cuenta.

**Highlight y piezas invisibles**: un Highlight dibuja el contorno y el
relleno de la pieza o el modelo al que apunta. La pieza de cada mulita es una
caja invisible (la física) y lo que se ve son sus piezas hijas: un Highlight
sobre la caja no se ve. Por eso la gorra tiñe las piezas que se ven, una por
una, y les devuelve su color al terminar.

**PointLight y Trail**: una PointLight es una luz que sale de una pieza en
todas direcciones (color, brillo y alcance). Un Trail dibuja una estela
entre dos Attachments mientras la pieza se mueve.

**Mover un modelo entero**: `modelo:PivotTo(cframe)` mueve todas las piezas
de un modelo juntas, como si fueran una sola. El muñeco del batazo se mueve
así, cada cuadro, desde el servidor.

**Rayos para saber si hay una pared**: `Workspace:Raycast` devuelve también
la "normal", la dirección hacia la que mira la superficie que tocó. Si la
normal casi no apunta hacia arriba, es una pared y no el piso: así sabe el
peñón cuándo romperse.

**Streaming y modelos persistentes**: con StreamingEnabled, cada pantalla
recibe solo las piezas que tiene cerca, y una pieza nueva puede llegar
después que un RemoteEvent que la nombra (llega como nil). Un Model con
`ModelStreamingMode = Persistent` se manda siempre a todos. Igual conviene
mandar también la posición en el aviso, por si acaso.

**WedgePart (cuña)**: una pieza con una cara en rampa. Es alta en su lado +Z
y baja en su lado -Z. Con `CFrame.lookAt(centro, centro + direccion)` su -Z
mira hacia "direccion", así que lo alto queda del otro lado. El borde del
cráter son cuñas espalda con espalda.

**ParticleEmitter: Squash y Orientation**: `Orientation = VelocityParallel`
alinea cada partícula con su movimiento y `Squash` negativo la estira a lo
largo: con una textura de humo salen líneas de viento. `Rate` es cuántas
salen por segundo; `:Emit(n)` suelta n de una vez (el polvo del impacto).

**AudioPlayer.PlaybackSpeed**: la velocidad de reproducción (1 = normal).
Subirla un poco acelera la música (y la vuelve un poco más aguda): así suena
la última vuelta.

**ContextActionResult.Pass y Sink**: una función conectada con
`BindActionAtPriority` devuelve `Sink` para "esta tecla es mía, nadie más
la usa" o `Pass` para "no es para mí, que siga". En el duelo, las teclas que
responden hacen Sink y las que manejan hacen Pass.

**IsKeyDown y las teclas sostenidas**: `UserInputService:IsKeyDown` dice si
una tecla está apretada AHORA, aunque se haya apretado hace rato. Por eso,
cuando cambia lo que hace una tecla, hay que recordar las que ya estaban
apretadas y no contarlas hasta que se suelten.

**IsGamepadButtonDown**: lo mismo para los botones del mando (la cruz:
`DPadUp`, `DPadLeft`...). `Enum.KeyCode[nombre]` convierte un texto como
"DPadLeft" en el código de la tecla.

**AudioPlayer.IsReady**: dice si el audio ya se cargó y se puede tocar. Es
`false` mientras carga o si no se pudo cargar (por ejemplo, un número de audio
equivocado o sin permiso). Mirarlo antes de `Play()` permite usar un sonido
de repuesto en vez de quedarse en silencio.

**Random**: `Random.new()` crea un generador de números al azar.
`:NextInteger(1, n)` da un entero de 1 a n y `:NextNumber()`, un número con
coma entre 0 y 1. Sirve para elegir un audio al azar y variar el tono.

**ScriptProfilerService**: el perfilador de scripts. Desde el cliente,
`ServerStart()` y `ServerStop()` miden cuánto tiempo gasta cada script del
servidor; `ServerRequestData()` pide el resultado y `DeserializeJSON` lo
convierte en una tabla. Sirve para saber qué script hace lento el juego.

**Reflejar una dirección (rebotar)**: si algo va en la dirección `d` y choca
una pared cuya normal (la flecha que sale de la pared) es `n`, sale en
`d - 2·(d·n)·n`. Es lo que hace una pelota de billar: lo que iba hacia la
pared se da vuelta y lo que iba de costado sigue igual. `RaycastResult.Normal`
da esa `n`.

**Girar de a poco hacia un objetivo**: en vez de apuntar de golpe, se calcula
la diferencia de ángulo (con `math.atan2`) y se gira como mucho
`giroMaximo × dt` en cada cuadro. Así un proyectil dobla curvas pero no da
vueltas imposibles, y se puede esquivar.

**RenderStepped y la ventana minimizada**: `RunService.RenderStepped` solo
corre cuando la pantalla se dibuja. Si la ventana de Studio está minimizada
o tapada, no corre (cero veces por segundo), aunque el juego siga:
`Heartbeat` y `PreSimulation` sí siguen.

**`ParticleEmitter:Emit()` en el servidor no se ve**: las partículas las
dibuja cada computadora. Un emisor con `Rate` encendido sí se ve en todas
(porque el emisor existe en todas y suelta solo), pero un `:Emit(n)` hecho
en el servidor es una orden que no viaja por la red: nadie ve esas
partículas. Para un estallido de un momento (chispas, polvo), el servidor
manda un aviso por un `RemoteEvent` y cada cliente hace su propio `:Emit()`.

**Rayo de la cámara contra los muros**: para saber si un muro tapa la
mulita, el rayo tiene que salir de la mulita hacia la cámara. Si sale de
un punto que puede quedar del otro lado del muro (por ejemplo, un poco
adelante del hocico), choca con la cara de afuera del muro y la cámara
termina afuera de la pista.

## Vigesimoquinta tanda

**Triángulos con dos WedgeParts**: Roblox no tiene una pieza "triángulo",
pero un triángulo cualquiera se puede armar con dos cuñas (`WedgePart`)
puestas espalda con espalda. Con muchos triángulos se arma una superficie
curva y lisa, como el peralte del óvalo.

**Grupos de choque (`PhysicsService`)**: cada pieza tiene un
`CollisionGroup`, y `PhysicsService:CollisionGroupSetCollidable(a, b,
false)` hace que las piezas del grupo a atraviesen las del grupo b. Así la
puerta del atajo es sólida para todos menos para quien está en su última
vuelta.

**`Workspace:BulkMoveTo`**: mueve muchas piezas en una sola llamada, mucho
más barato que cambiar el `CFrame` de cada una. Lo usa el público del
estadio, que son cientos de piezas moviéndose 30 veces por segundo.

**Dueño de la física (`SetNetworkOwner`)**: cada pieza suelta la calcula
una computadora. `SetNetworkOwner(nil)` se la da al servidor y
`SetNetworkOwner(jugador)` al jugador. En la salida lanzada el servidor
maneja todas las mulitas y, con la bandera verde, cada jugador recibe la
suya.

**`SurfaceGui` con `Adornee`**: una pantalla de texto pegada a la cara de
una pieza. Si vive en el `PlayerGui` y apunta a la pieza con `Adornee`,
cada jugador puede ver algo distinto en ella (en la pantalla gigante, tu
nombre resaltado).

**StreamingEnabled**: con streaming, las piezas lejanas no están en la
computadora del jugador hasta que se acerca, y se van al alejarse. Un
script del cliente no puede esperar con `WaitForChild` una pieza que quizá
nunca llegue. Tiene que tomarla cuando llega (`ChildAdded`) y soltarla
cuando se va.

**Moverse de costado en una pendiente**: en un peralte, ir hacia el lado
alto también es subir. Si se cambia solo la velocidad horizontal, la parte
que "empuja contra el suelo" la anula el choque con el suelo. Hay que
cambiar también la velocidad vertical que va con ese movimiento:
`vertical = −(horizontal · costado) / normal.Y`.

## Vigesimosexta tanda

**Font.new y FontFace**: para usar una fuente que no está en `Enum.Font`
(Oswald, Bangers) se escribe `Font.new("rbxasset://fonts/families/Oswald.json",
Enum.FontWeight.Bold)` y se pone en `TextLabel.FontFace`.

**UIStroke y LineJoinMode**: un `UIStroke` dibuja un borde alrededor de un
marco o de las letras. Con `LineJoinMode = Miter` las esquinas quedan en
punta (como papel recortado); con `Round`, redondeadas.

**ViewportFrame + Camera**: una ventana que muestra cosas 3D dentro de la
pantalla 2D. Se le ponen piezas adentro y una `Camera` propia
(`CurrentCamera`). No tiene física ni scripts: es solo para mirar.

**ScreenInsets = DeviceSafeInsets**: la pantalla evita la muesca y las
esquinas redondeadas del celular, para que nada quede cortado.

**UIGradient dentro de un UIStroke**: el degradé también sirve para borrar
parte de un borde: con dos puntos de transparencia casi juntos, el corte
queda seco. Así se hizo la herradura abierta abajo.

**BillboardGui**: un cartel 2D pegado a algo del mundo 3D (la marca
"¡PIQUE!" sobre la cabeza) que siempre mira a la cámara.

**ZIndexBehavior (Sibling o Global)**: con Sibling, cada hijo se dibuja
encima de su padre y el ZIndex solo compara hermanos. Con Global, el
ZIndex compara todo lo de la pantalla, y un marco grande con ZIndex alto
puede tapar los hijos de otro. Un `ScreenGui` creado con `Instance.new`
no lo trae en Sibling: hay que ponerlo.

**string.upper y las tildes**: `string.upper("Música")` da "MúSICA": solo
cambia las letras sin tilde. Las acentuadas y la ñ se cambian aparte (ver
`mayusculas` en MenuPrincipal).

**Model:ScaleTo y WorldPivot**: `ScaleTo` agranda o achica un modelo entero
alrededor de su pivote (`WorldPivot`). Si el pivote está girado, el modelo
entero gira cuando se lo mueve con `PivotTo`.

**ScrollingFrame**: un marco que se desplaza cuando lo de adentro no entra
(`CanvasSize`); `CanvasPosition` dice cuánto está desplazado.

## Vigesimoséptima tanda

**La normal de un rayo**: `Workspace:Raycast` devuelve `Normal`, la flecha
perpendicular a la cara que tocó. Si el rayo cae justo en el borde de un
bloque, puede tocar la cara de costado (casi parada) en vez de la de
arriba. Por eso conviene revisar `Normal.Y` antes de creerle: 1 es piso
plano, 0 es pared.

**AlignOrientation.Responsiveness**: qué tan rápido el orientador lleva la
pieza a la orientación pedida. Se puede cambiar mientras corre el juego:
alto en el suelo (responde al instante) y bajo en el aire (se endereza
suave).

**Lo que el cliente cambia no viaja al servidor**: si el cliente cambia una
propiedad de algo que creó el servidor (el `CFrame` del orientador), el
servidor sigue viendo el valor viejo. Importa cuando el servidor toma la
física (`SetNetworkOwner(nil)`): usa SU copia.

**Grupos de choque (CollisionGroup)**: con `PhysicsService` se crean grupos y
se dice cuáles chocan entre sí. Una pieza en un grupo que no choca con nada
no choca aunque tenga `CanCollide = true`. Sirve cuando otro (aquí, el
Humanoid del avatar) vuelve a prender `CanCollide`.

**CanQuery solo vale con CanCollide apagado**: una pieza que choca la ven
los rayos aunque tenga `CanQuery = false`. Las barreras invisibles de los
muros chocan, así que los rayos sí las ven.

## Vigesimoctava tanda — cómo se entra a una carrera

- **Atributo como "estado" que decide el servidor**: el jugador pide
  ("¡ME APUNTO!", "voy al menú") por un RemoteEvent, y el servidor revisa y
  escribe el atributo ("Respuesta", "Lugar"). Los clientes solo leen. Así
  nadie puede apuntarse corriendo ni votar desde el menú.
- **Depender del jugador y no de la fase**: si una pantalla se cierra
  "cuando la fase no es Lobby", una carrera ajena te la cierra. Mirando
  "¿estoy corriendo yo?" (atributo "Corriendo") cada uno sigue con lo suyo.
- **ViewportSize falso al cargar**: recién entrado al juego,
  `Camera.ViewportSize` puede valer 1 x 1. Lo que se mide con él (tamaños de
  letra, escalas) hay que volver a medirlo cuando cambia
  (`GetPropertyChangedSignal("ViewportSize")`) o usar un tamaño común
  mientras tanto.
- **DisplayOrder**: el número que decide qué ScreenGui se dibuja encima. Se
  puede cambiar en vivo: la tienda sube encima del menú cuando se abre desde
  él y vuelve a bajar al cerrarse.
- **ZIndex entre hermanos**: dos botones en el mismo marco se dibujan según
  su `ZIndex`. La tarjeta de la pista que gana crece y pisaría a la de al
  lado, así que se le sube el ZIndex para que quede encima.
- **Una animación nueva reemplaza a la vieja**: si se anima la misma
  propiedad (por ejemplo `Position`) de un objeto que ya se está animando,
  TweenService corta la primera. Sirve para que una entrada a medias no
  termine en un lugar viejo cuando cambia el tamaño de la pantalla.
- **StudioTestService**: desde Studio, `ExecuteMultiplayerTestAsync(2)` abre
  una prueba con un servidor y dos jugadores (Player1 y Player2), cada uno
  en su ventana. `EndTest` la cierra.
- **HumanoidDescription**: una "receta" de avatar (camisa, pantalón, pelo,
  sombreros, colores del cuerpo). `Players:CreateHumanoidModelFromDescriptionAsync`
  la convierte en un modelo R15 listo. Así se arman personajes que no son
  de ningún jugador.
- **Prueba A/B de rendimiento**: medir con y sin lo nuevo en la misma
  partida, alternando varias veces. Dos partidas distintas en Studio pueden
  diferir en 3 o 4 cuadros por segundo sin que nada haya cambiado.

**ParticleEmitter con forma de caja**: con `Shape = Box` y `ShapeStyle = Volume`
el emisor suelta partículas desde cualquier punto de la pieza que lo tiene,
no desde el centro. Así un solo emisor cubre las 4 patas de la mula: basta
con una pieza invisible del ancho y el largo de las patas, a la altura de los
cascos.

**Cambiar una WeldConstraint por una Weld solo en tu pantalla**: una
WeldConstraint deja las piezas fijas como estaban; una `Weld` tiene `C0`, que
se puede cambiar en cada cuadro para girar la pieza. Para echar la crin
para atrás, el cliente apaga la fija (`Enabled = false`), pone una Weld con
el mismo lugar y la gira. Al terminar, borra la Weld y prende la fija otra
vez. Lo que cambia el cliente no se copia a nadie: los demás tienen su
propia crin y la giran ellos.

**ParticleEmitter.LockedToPart**: con `true`, las partículas ya soltadas se
mueven junto con la pieza, como si fueran parte de ella. Así el cono de
viento del MaxSpeed queda pegado a la mula aunque vaya a 90 studs/s. Con
`false` (lo normal), quedarían atrás en el aire al instante.

**Poner un modelo en el mundo recién cuando está en su lugar**: si se pone
`Parent = Workspace` antes de moverlo, se ve un cuadro en el lugar donde se
creó (el centro del mapa). Primero se ubica y después se le pone Parent.

**SurfaceGui sobre una pieza invisible**: para dibujar una cara (ojos y
cejas) sin gastar piezas, se pone una tablita transparente pegada al
objeto y una `SurfaceGui` en su cara de arriba (`Face = Top`). Adentro van
Frames redondeados con UICorner. Cambiar el tamaño de un Frame (abrir los
ojos) cuesta mucho menos que mover piezas.

**Model.WorldPivot**: un Model sin PrimaryPart se mueve con `PivotTo`
respecto de su WorldPivot. Si se arma el modelo alrededor del origen y se
pone `WorldPivot = CFrame.new()`, el pivote queda en el centro sin agregar
una pieza invisible.

**PointLight**: una luz que sale de una pieza en todas direcciones, con
`Range` (hasta dónde llega, en studs) y `Brightness`. Sirve para que un
rayo ilumine solo lo que tiene cerca, sin tapar la pantalla entera.

**ColorCorrectionEffect**: un efecto en Lighting que cambia el color de
toda la imagen. `Saturation` negativo apaga los colores (−1 = gris). Si se
crea desde un LocalScript, solo lo ve ese jugador.

**AudioPitchShifter**: en la cadena de cables del audio nuevo, cambia el
tono (`Pitch`, 1 = normal) de todo lo que pasa por él. Con `Bypass = true`
deja pasar el sonido sin tocarlo.

**CFrame.fromMatrix**: arma un CFrame con una posición y sus tres ejes. Si
un eje de la cámara es más largo que 1, la imagen se estira hacia ese
lado. Es un truco, no algo oficial: hay que calcularlo siempre sobre la
cámara limpia de ese cuadro.

**Highlight**: dibuja el contorno y el relleno de un objeto con un color, y
se ve incluso detrás de otras cosas. Sirve para la silueta de quien recibe
un golpe. Hay un máximo de unos 31 a la vez.

**Material ForceField**: brilla en los bordes y es transparente en el
medio, como una burbuja. Va bien para "la piel" de algo que tiene que dejar
ver lo de adentro.

**ParticleEmitter.LockedToPart**: las partículas se mueven con la pieza.
Si la pieza gira, las partículas que suben dibujan una espiral.

**Motor6D (C0, C1 y Transform)**: una articulación entre dos piezas. Part1
queda en `Part0.CFrame * C0 * Transform * C1:Inverse()`. C0 y C1 dicen dónde
está la bisagra en cada pieza (se calculan una vez con ToObjectSpace);
Transform es el giro del momento. Cambiar Transform en cada cuadro es mucho
más barato que cambiar C0 (medido: 59 contra 53 FPS con 152 juntas), y no
viaja por la red.

**CFrame:ToObjectSpace(otro)**: dice dónde está `otro` visto desde este
CFrame. Sirve para calcular el C0 de una articulación: "la bisagra está a
tanto de la pieza".

**Cilindro como disco**: las bolas de Roblox siempre son redondas aunque se
estiren. Para un ojo ovalado se usa un cilindro corto (su eje es X) mirando
al costado.

**Resorte (amortiguado)**: una forma de que algo llegue tarde y se pase un
poco, como una oreja que se bambolea. En cada cuadro, la velocidad crece
según lo lejos que está del objetivo (rigidez) y se frena un poco
(amortiguación). Se divide en pasos chicos para que no explote si un cuadro
tarda mucho.

