# Pruebas en Studio

Esta es la lista de lo que hay que probar en Studio y qué mirar en cada caso.
Arriba está el estado de la última tanda: qué se probó de verdad y qué falta
que pruebes tú.

## Copa (duodécima tanda, 27/12/2026)

### Probado de verdad en Studio (1 jugador con piloto automático y 7 IA)
| Qué | Resultado |
|---|---|
| Votar "Copa" con el botón del lobby | El botón se marca y cuenta "Copa (1)"; la carrera siguiente empieza la copa. |
| Copa completa, 4 pistas seguidas | Dos copas enteras: puntos 10-8-6-5-4-3-2-1, tabla en el lobby entre carreras (con "+puntos"), subtítulo "Copa: carrera N de 4" en los resultados y podio final con puntos y premios. Sin errores ni castigos. |
| Premios | Ganó una IA: el jugador cobró +140 (2º) y nadie se llevó la skin. Ganó el jugador: +200 y la skin "Campeona" quedó en sus datos. |
| IA que seguían corriendo | Al cortarse la carrera porque el jugador llegó, suman por el puesto en que iban (antes sacaban 0). |

### Lo que tienes que probar tú (necesita 2 o más personas)
- Que los dos voten distinto: con empate se corre una carrera suelta.
- Que uno entre a mitad de copa: aparece en la tabla con 0 y corre la siguiente.
- Que uno salga a mitad de copa: en la tabla queda "(se fue)" con sus puntos y no cobra premio; si salen todos, la copa se cancela.
- Que el ganador vea la skin "Campeona" en la tienda (botón "Poner"); a los demás les dice "Gana una copa" y no se puede comprar.

## Estado (cuarta tanda, 26/12/2026)

Tanda de aspecto visual: mulitas nuevas, paisaje y ambiente por pista, arco de
salida, lobby tipo corral, y menús (selector, tienda, pantalla final, panel).
Todo se probó en Studio con Play, con el mismo piloto automático de la tercera
tanda (código suelto por MCP, no es parte del juego).

### Probado de verdad en Studio

| Qué | Resultado |
|-----|-----------|
| Consola | Sin errores del juego en ninguna carrera. Solo el aviso conocido del plugin de Rojo (`rbxassetid://203785492`). |
| Carreras completas del jugador con todo lo visual nuevo | Pradera (96,8 s y 90,3 s) y Cañón (87,3 s y 92,5 s), sin errores ni caídas. |
| Glaciar | **El jugador no lo terminó** en 3 intentos con el piloto automático: patina en las curvas con hielo, choca el muro de afuera y no llega antes del cierre (ganador + 30 s). No hubo errores ni caídas. Las 7 IA lo terminaron en todas las carreras (66-82 s). Ninguna pieza del paisaje choca ni se toca (revisado: 0 de 137), así que la traba no es de lo visual nuevo. En la tercera tanda el jugador sí lo terminó (98,8 s). |
| Caídas | Registro en el servidor (mulitas por debajo de Y = 95): 0 en todas las carreras. El suelo del paisaje está más abajo que la altura de caída, así que no "ataja" a nadie. |
| Rendimiento con 8 mulitas (Pradera, 81 muestras) | Servidor: 0,93 ms de scripts (máx. 1,19) y 2,54 ms de física (máx. 3,17) por cuadro, 17,7 kbps. Piezas: 1738 en el servidor y 1468 en el cliente (antes ~830; la diferencia es el paisaje y las mulitas nuevas). Casi igual que antes: el paisaje no choca ni se toca, así que la física no lo cuenta. Studio dibujó a ~49-56 fps con cliente y servidor en la misma ventana. |
| Mulitas de lejos | Capturas a ~85 studs y desde atrás en carrera: se distinguen por la manta (roja, azul, verde, amarilla) y el cuerpo. |
| Celular (emulador iPhone 14, apaisado) | Lobby, selector, tienda, carrera y pantalla final: todo entra y se lee. Se arregló que unos nombres salían de otro tamaño y que la tienda tapaba el aviso de la cuenta. |
| Ambiente al cambiar de pista | La luz, el aire y las nubes cambian despacio (3 s) en el lobby, sin destellos. |

### Lo que tienes que probar tú

1. **Varios jugadores** (punto 1 de la tanda): no se pudo simular desde aquí
   (Studio no deja crear jugadores falsos desde código, y el MCP no abre el
   "Servidor local con 2 jugadores"). Probar con "Prueba → Servidor local →
   2 o 3 jugadores":
   - **Entrar tarde**: con una carrera ya empezada, que el nuevo espere en el
     lobby (con la tienda y el selector) y entre en la carrera siguiente.
   - **Salir a media carrera**: que su mulita desaparezca, que su lugar en la
     tabla no rompa la pantalla final y que la carrera termine igual.
   - **Poderes entre jugadores**: rebuzno, herradura, pulgas y globo usados
     sobre otro jugador; y alguien que sale justo cuando le tiran un poder.
   - **Guardado**: monedas y skins de cada jugador por separado, al salir y al
     volver a entrar.
2. **Toques reales en el celular** y **mando**: igual que en la tercera tanda.
3. **El aspecto en un teléfono de verdad**: las piezas nuevas son unas 1500;
   en Studio va bien, pero un teléfono viejo puede ir más lento. Si pasa, el
   número de piezas del paisaje se baja en `ConfiguracionPista` (`Cantidad`).
4. **Si te gustan las mulitas, los colores y el ambiente** de cada pista.
5. **Una vuelta al Glaciar jugando tú**, para confirmar que se termina bien con
   el aspecto nuevo (el piloto automático no lo consiguió esta vez).

## Estado (tercera tanda, 26/12/2026)

Por primera vez hubo conexión con Studio (MCP). Todo lo de "probado de verdad"
se vio en Studio, con Play, en el lugar MulitaRacing. Las carreras se jugaron con
un piloto automático (código suelto mandado por MCP, no es parte del juego) que
maneja la mulita del jugador con el mismo `ManejoArcade`, galopa y usa poderes
con los remotos reales. Un registro en el servidor anotó la consola, vueltas,
reapariciones, caídas, súper turbos y castigos.

### Probado de verdad en Studio

| Qué | Resultado |
|-----|-----------|
| Consola | Sin errores del juego en ninguna carrera. Solo queda el aviso `rbxassetid://203785492 ... Asset type does not match`, que es del plugin de Rojo (su sonido), no del juego. |
| Flujo de partida | Lobby → 3-2-1 → carrera → fin → lobby, rotando Pradera → Cañón → Glaciar, una y otra vez (más de 15 carreras). |
| Carreras completas del jugador | Con todo el código final: terminó el Cañón (88,4 s) y el Glaciar (98,8 s) sin errores, caídas ni castigos. La Pradera la terminó antes varias veces (85,4 s, 89,9 s, 101,4 s) sin errores. |
| IA | 7 IA terminan las 3 pistas en todas las carreras (unos 70-85 s; las difíciles suelen ir adelante). Las que quedan trabadas reaparecen solas. |
| Galope | Perfectos, débiles y sus turbos; también con la barra espaciadora de verdad (perfecto a ~0,96 s, débil a 0,4 s). |
| Súper turbo | Salió varias veces en las tres pistas (alfalfa + 3 perfectos), sin castigos. |
| Poderes | Rebuzno, herradura, pulgas, globo y alfalfa usados por el jugador y por las IA, sin errores. |
| Caídas | El globo sacaba mulitas por encima de los muros (arreglado, ver progreso). Tras el arreglo, ninguna caída en las carreras siguientes. |
| Agujeros en la pista | Escaneo de todo lo que hay entre los muros en las 3 pistas: 0 agujeros. |
| Validación de velocidad | Dos castigos sin trampa en más de 20 carreras, los dos en el Cañón entre IA: uno de un cuadro a 242 (arreglado: ahora necesita 0,1 s) y uno sostenido de 107 de 98 (no se pudo repetir). Las trampas M1 (golpe de 400) y A3 (120 sostenido) siguen castigadas, probado en Studio. |
| Monedas | +12 al terminar 8º, +5 al no terminar; se guardan y siguen ahí al volver a dar Play (de 22 a más de 180 en la sesión). |
| Guardado | Al entrar carga (`DatosGuardables = true`) y marca la sesión; al detener guarda y suelta la marca (leído del DataStore). |
| Tienda (skins) | El servidor rechaza: comprar sin monedas, comprar dos veces y poner una skin no comprada. Comprar Nieve (100) descuenta y "Poner" cambia los colores de la mulita. Tras Stop y Play, sigue comprada y puesta. |
| Teclado real | W acelera a 45, D gira, Espacio galopa, E usa el poder, R reaparece. |
| Celular (emulador iPhone 14) | Se ven ◀ ▶, VOLVER, GALOPE, FRENAR y PODER sin taparse con el panel, el velocímetro ni las monedas; la mulita acelera sola; el tutorial muestra los textos táctiles ("Toca PODER", "Toca GALOPE…"). El botón ↺ se veía vacío (arreglado: dice VOLVER). |
| Tutorial | Sale en la primera carrera de la visita, con los consejos de a uno. |
| Rendimiento con 8 mulitas | Servidor: ~1,2 ms de scripts y ~2,4 ms de física por cuadro; ~830 piezas, 16 kbps de datos. Nada lento. Los ~40 fps de Studio son del dibujo (cliente y servidor en la misma ventana), no del juego. |

### Lo que tienes que probar tú

No se pudo probar desde aquí:
1. **Mando**: Studio no tiene un mando conectado y la herramienta no lo simula.
   Probar con un mando de verdad (gatillos, palanca, cruz, A/X/Y).
2. **Toques en el celular**: el emulador muestra los botones, pero los clics
   del mouse no cuentan como dedos en nuestros botones. Probar en un teléfono de
   verdad (o en el emulador tocando con el mouse, a ver si a ti te responde):
   GALOPE, FRENAR, ◀ ▶, VOLVER, PODER y dos dedos a la vez.
3. **Varios jugadores reales, lag y empujones entre jugadores** (A1, A2, A3, B6
   y "Con 3 jugadores" de cada fase).
4. **Sensación de manejo**: si las curvas, la rampa y el hielo se sienten bien,
   y si el globo chocando contra la barrera invisible se ve raro.
5. **Bloqueo de sesión entre dos servidores** (solo en el juego publicado).
6. **El aviso de velocidad del Cañón**: bajar varias veces la rampa del Cañón
   con turbo entre las IA y mirar si sale "Vuelve … s atrás".
7. **Las trampas a propósito** (A3, M1, M2): los comandos de abajo.

## Estado (segunda tanda, 25/12/2026)

### Lo que se probó de verdad

**En Studio: nada.** En esa sesión no había conexión con Roblox Studio: ninguna
herramienta MCP de Studio, y ni Studio ni `rojo serve` estaban abiertos. Por eso
no se pudo dar Play, leer la consola, jugar con teclado simulado, sacar capturas
ni medir tiempos por vuelta, caídas de la IA, castigos o rendimiento. Ninguna
línea de este documento dice que algo funcione en Studio.

**Fuera de Studio** (`bash scripts/comprobar.sh`, pasa entero en el último commit):

| Qué | Resultado |
|-----|-----------|
| Tipos (luau-lsp, `--!strict`) | sin errores |
| Requires en círculo | ninguno |
| 13 pruebas con luau | todas pasan (unas 130 000 comprobaciones) |
| `ReglasSesion` (nueva): bloqueo de sesión | 107 comprobaciones: servidor caído (la sesión vence y otro la toma), cambio rápido de servidor (se espera y no se pierde la última carrera), guardado al salir y al cerrar con 8 jugadores, Roblox caído (nunca se pisa lo guardado), salir y volver al mismo servidor, UpdateAsync repetido |
| `ReglasVelocidad`: nadie es castigado por un poder o un golpe | pasa |
| Efectos sin destellos y escala del celular (en `ReglasSuperTurbo`) | pasa |
| `rojo build` | construye |

### Lo que tienes que probar tú

Todo lo de este documento, y en especial:
1. **Puntos 1-3 del encargo** (no se pudieron hacer): Play, consola sin errores,
   una carrera completa contra 7 IA en las 3 pistas; jugar todo con teclado; anotar
   tiempos por vuelta, caídas/atascos de la IA, castigos injustos (deben ser 0,
   mirar el Output) y rendimiento con 8 mulitas (*View → Performance Stats*, o
   Ctrl+Shift+F5 para ver los cuadros por segundo).
2. **Lo nuevo de la segunda tanda** (secciones de abajo): guardado con bloqueo de
   sesión, mando, controles táctiles, interfaz en celular, tutorial, cámara y
   efectos del galope.
3. **Varios jugadores reales, lag y sensación de manejo**: solo se pueden juzgar
   jugando.

## Cómo preparar las pruebas

- **Varios jugadores**: pestaña *Test* → *Clients and Servers* → elegir 2 o 3 jugadores
  → *Start*. Se abre una ventana por jugador y una del servidor.
- **Lag simulado**: *File* → *Studio Settings* → *Network* → *Incoming Replication Lag*
  (en segundos). Probar con 0,2 y con 0,5. Volver a 0 al terminar.
- **Consola**: ventana *Output* del servidor. Los avisos con `warn` salen en naranja.

## Prueba fuera de Studio (ya pasa)

- `bash scripts/comprobar.sh` → corre `pruebas/ReglasGalope.prueba.luau` con los números
  reales del galope. Comprueba que un doble toque rápido nunca da turbo.

## Lista

### A1 — Alguien se va durante la cuenta regresiva
- 3 jugadores. Cuando empiece el "3, 2, 1", cerrar la ventana de uno.
- Esperado: la carrera sigue con 2; el panel dice "/ 2"; cuando los dos terminan, la
  pantalla final sale enseguida (sin esperar 30 s) y no aparece el que se fue.
- Variante: que se vayan todos los corredores en la cuenta regresiva → la partida
  vuelve al lobby enseguida (no queda 5 minutos en "Carrera").

### A2 — Cruces de checkpoint con lag
- 1 jugador, *Incoming Replication Lag* en 0,3 y luego en 0,5. Correr 3 vueltas usando
  galopes perfectos en las rectas.
- Esperado: cada vuelta cuenta al cruzar la meta ("Vuelta 2/3", "3/3") y la carrera
  termina. Nunca hace falta volver atrás a cruzar un checkpoint.
- Sin lag: caerse de la pista y reaparecer no suma checkpoints de más.

### A3 — Validación de velocidad (ventana de 2 s y vuelta atrás)
- **Sin trampa no debe saltar nunca.** 1 jugador, correr 3 vueltas con todos los
  galopes posibles (perfectos y débiles), bajando la colina con turbo, chocando muros.
  Repetir con *Incoming Replication Lag* en 0,3. Esperado: ningún aviso naranja
  "Vuelve … s atrás" en el Output del servidor.
- **Empujones**: 2 jugadores; uno con turbo perfecto empuja al otro por detrás
  durante un rato. Mirar si al empujado le salta la validación (sería un castigo
  injusto: anotar y avisar).
- **Con trampa**: en la ventana del *cliente*, barra de comandos (View → Command Bar):
  `local m = workspace.Mulitas:FindFirstChild("Mulita_" .. game.Players.LocalPlayer.UserId); for i = 1, 30 do m.CFrame += m.CFrame.LookVector * 5; task.wait() end`
  (la mueve 150 studs en medio segundo sin cambiar su velocidad).
  Esperado: aviso "recorrió a … studs/s" y la mulita vuelve atrás unos 2 s.
- **Velocidad reportada**: en la ventana del cliente:
  `local m = workspace.Mulitas:FindFirstChild("Mulita_" .. game.Players.LocalPlayer.UserId); for i = 1, 60 do m.AssemblyLinearVelocity = m.CFrame.LookVector * 120; task.wait() end`
  Esperado: aviso "velocidad de … studs/s" y vuelta atrás.

### M1 — Golpe de velocidad corto
- En la ventana del cliente:
  `local m = workspace.Mulitas:FindFirstChild("Mulita_" .. game.Players.LocalPlayer.UserId); m.AssemblyLinearVelocity = m.CFrame.LookVector * 400`
- Esperado: aviso "golpe de velocidad" y la mulita queda quieta un momento.
  (Desde la tercera tanda el golpe tiene que durar 0,1 s; este comando igual
  lo dispara, porque la mulita conserva la velocidad. Probado en Studio.)
- Sin trampa: chocar de frente contra otra mulita que viene con turbo. No debe saltar.

### M2 — Flotar sobre el vacío
- Sin trampa: correr 3 vueltas saltando la cresta de la colina con turbo. No debe
  salir el aviso "sobre el vacío" ni reaparecer solo.
- Con trampa, en la ventana del cliente (la mueve de costado a 30 studs/s sin dejarla caer):
  `local m = workspace.Mulitas:FindFirstChild("Mulita_" .. game.Players.LocalPlayer.UserId); for i = 1, 240 do m.AssemblyLinearVelocity = Vector3.new(0, 0, 0); m.CFrame = m.CFrame + Vector3.new(0.5, 0, 0); task.wait() end`
  sobre el borde de una curva, hacia afuera de la pista.
  Esperado: a los 2 s fuera de la pista, aviso "sobre el vacío" y reaparece.
  (Si la validación de velocidad salta antes, también está bien.)

### M3 — Dos teletransportes seguidos
- Difícil de provocar a mano. Una forma: apretar R justo al caerse de la pista (o
  dejar que la validación de velocidad la devuelva justo después de reaparecer).
- Esperado: la mulita queda quieta medio segundo en el lugar nuevo y después se
  maneja normal; nunca "vuelve" sola al lugar anterior.
- Con *Incoming Replication Lag* en 0,3: reaparecer con Retroceso varias veces. Si la mulita
  vuelve sola al lugar donde estaba, es el problema B4 (anotarlo).

### M4 — Un error dentro de la partida
- Provocar un error a propósito (solo para probar, y después deshacerlo): en
  `Partida.luau`, al principio de `correr()`, agregar `error("prueba")`.
- Esperado: en el Output sale "Error en la partida; se vuelve al lobby." con la
  lista de funciones; los corredores vuelven al lobby descongelados; a los 5 s vuelve
  a empezar la cuenta del lobby. Borrar la línea de prueba al terminar.

## Paso 0 — limpieza

### B3 — Límite de mensajes
- 1 jugador: galopar muchas veces seguidas y apretar R varias veces. Todo debe
  responder igual que antes (el límite es más alto que lo que permite el juego).
- Con trampa, en la ventana del cliente:
  `for i = 1, 2000 do game.ReplicatedStorage.Remotos.IniciarGalope:FireServer() end`
  Esperado: el servidor no se traba y el Output no se llena de mensajes.

### B6 — Más de 8 jugadores
- En Studio se pueden simular hasta 8 jugadores. Para probar la rotación, bajar
  temporalmente `ConfiguracionCarrera.MaximoJugadores` a 2 y entrar con 3 jugadores.
  Esperado: en cada carrera se queda afuera uno distinto; nadie se queda afuera dos
  veces seguidas. Volver a poner 8 al terminar.
- 3 jugadores: que uno salga y vuelva a entrar varias veces. En el lobby nunca deben
  aparecer dos mulitas una dentro de la otra.

### B13 y B14 — Números a configuración y código repetido
Son cambios de orden, sin cambiar lo que se ve. Con 1 jugador, revisar que todo
siga igual que antes: cuenta del lobby, 3-2-1 y "¡YA!", panel de posición/vuelta/
tiempo, mensajes del galope (perfecto, débil, perdido), velocímetro, pantalla final
y cámara con turbo.

## Fase 2 — carrera completa

La fase ya estaba hecha; en este trabajo solo se separaron las cuentas en módulos
probados (`ReglasCarrera`, `ReglasEstamina`) y cambió cómo se ordenan las posiciones
dentro de un tramo. Hay que confirmar que todo sigue funcionando.

### Con 1 jugador
- Lobby: "La carrera empieza en 15", cuenta hacia abajo, 3-2-1, "¡YA!".
- Dar 3 vueltas: "Vuelta 1/3 → 2/3 → 3/3"; al cruzar la meta la tercera vez sale
  "¡Terminaste 1º!" y luego el podio con el tiempo; a los 10 s, de vuelta al lobby.
- Saltarse un checkpoint (cortar por dentro de una curva si se puede, o dar
  marcha atrás hasta antes de un checkpoint y volver): la vuelta no debe contar
  hasta pasar por el que falta.
- Caerse (o apretar R): reaparece después del último checkpoint cruzado.
- Quedarse quieto 5 s: reaparece solo.
- Estamina: la barra baja 35 por galope, no sube durante el turbo y se llena en
  unos 8 s.

### Con 3 jugadores
- Las posiciones del panel cambian al adelantarse, también **en las curvas**: dos
  mulitas lado a lado (una por adentro y otra por afuera) no deben estar alternando
  el 1º y el 2º todo el tiempo.
- El panel dice "/ 3" y el podio muestra a los tres con sus tiempos (o "No terminó"
  a quien no llegó en los 30 s después del ganador).

## Fase 3 — mulitas con IA

### Con 1 jugador
- Al largar hay 8 mulitas: tú y 7 IA (el panel dice "/ 8").
- Las IA arrancan con el "¡YA!", siguen la pista, doblan en las curvas, suben la
  rampa y bajan sin caerse (alguna caída de vez en cuando está bien: reaparece).
- Las IA galopan en las rectas: se las ve acelerar de golpe. A veces fallan
  (no aceleran después de un rato de "intentarlo").
- Diferencias de dificultad: en 3 vueltas, las difíciles ("Chispa (IA)", la
  tercera) deberían terminar adelante de las fáciles ("Pocha (IA)", la primera).
  Anotar en qué orden llegan.
- Al terminar tú, la carrera termina enseguida (sin esperar a las IA): el podio
  muestra a las IA que no llegaron como "No terminó".
- Al volver al lobby, las mulitas de IA desaparecen.
- Mirar el Output del servidor: no debe salir ningún aviso de validación de
  velocidad por las IA (no se revisan) ni errores.
- Si una IA queda trabada contra un muro, a los 5 s reaparece.

### Con 3 jugadores
- Corren 3 jugadores y 5 IA.
- Si un jugador se va a mitad de carrera, su lugar no se rellena (las IA solo se
  agregan en la largada) y la carrera sigue.
- Si se van los 3 jugadores a mitad de carrera, la carrera termina enseguida.
- Choques entre jugadores e IA: empujarse no debe disparar la validación de
  velocidad del jugador (si pasa, anotar cuándo).

## Fase 4 — poderes

### Con 1 jugador (y 7 IA)
- Hay 4 filas de 3 cajas amarillas que giran: recta principal, curva norte, meseta de
  la rampa y curva sur.
- Al pasar por una caja: desaparece, reaparece a los 4 s, y abajo a la derecha sale
  el nombre del poder con "E para usar". Si ya tenías uno, la caja se rompe igual y
  el poder no cambia.
- Con E (o el botón X del mando) se usa y el recuadro desaparece. Probar cada poder:
  - **Rebuzno sónico**: se ve una onda celeste; las mulitas a menos de 25 studs salen
    empujadas hacia afuera.
  - **Herradura bumerán**: una herradura vuela hasta el de adelante (o al 2º si vas
    primero), lo levanta y lo frena, y vuelve hacia ti.
  - **Nube de pulgas**: al segundo, el 1º (o el 2º si el 1º eres tú) suelta pulgas
    marrones durante 3 s. Si te toca a ti: aviso "¡Pulgas! Volante invertido" y A/D
    giran al revés.
  - **Mulita globo**: sale un globo rosado arriba y das un salto hacia adelante.
  - **Alfalfa cósmica**: la estamina se llena, salen brillos verdes y el aviso
    "¡Alfalfa cósmica!" dura 8 s.
- Las IA también recogen y usan poderes (se las ve rebuznar, saltar…).
- **Validación de velocidad**: mirar el Output del servidor durante toda la carrera.
  No debe salir ningún aviso "golpe de velocidad", "velocidad de…" ni "recorrió a…"
  al recibir golpes de las IA ni al usar el globo. Si sale, anotar qué poder fue.
- Al volver al lobby no tienes poder y las cajas están todas.
- **Modo de la validación**: con `Modo = "SoloRegistrar"` en ConfiguracionMulita
  (ValidacionVelocidad), si salta la validación solo sale un aviso amarillo
  "[Velocidad] SOSPECHA (solo registrar) …" y la mulita sigue. Con
  `Modo = "Castigar"` dice "CASTIGADO" y la mulita vuelve atrás. Antes de
  publicar tiene que quedar en "Castigar" (ver docs/para-publicar.md).

### Con 3 jugadores
- Golpear a otro jugador con rebuzno y herradura: en SU pantalla la mulita sale
  empujada o lanzada (el servidor toma su física un momento) y después responde
  normal. En el Output no debe aparecer ningún castigo.
- Pulgas: al 1º le salen las pulgas y su volante se invierte 3 s.
- Que dos jugadores recojan cajas a la vez: cada uno recibe su poder.
- Con lag (Studio: Network → simular demora) repetir los golpes y anotar si
  aparece algún castigo injusto.

## Fase 5 — súper turbo

### Con 1 jugador
- Conseguir la Alfalfa cósmica (si cuesta, ir último: le toca más seguido al de atrás;
  o subir su peso en `ConfiguracionPoderes.Pesos` solo para probar).
- Al usarla: aviso "¡Alfalfa cósmica! Perfectos: 0/3". Cada galope perfecto sube el
  número; un débil o perdido lo vuelve a 0.
- Al tercer perfecto: aviso "¡SÚPER TURBO!", la mulita va mucho más rápido (~105 en
  el velocímetro) durante 4 s, la cámara se abre más, deja una estela arcoíris, y la
  pantalla se tiñe de un color que cambia despacio.
- **Sin destellos**: el color debe cambiar suave (una vuelta de colores cada 6 s), sin
  parpadear ni cambiar el brillo. Si algo parpadea, anotarlo: es un error.
- Al terminar, el tinte se va de a poco y la alfalfa ya no está (hace falta otra).
- Si la alfalfa se acaba antes del tercer perfecto, no hay súper turbo.
- **Botón "Efectos: completos/reducidos"** (arriba a la derecha): en "reducidos", el
  súper turbo no tiñe la pantalla ni abre más la cámara (sí sale el aviso y la
  estela). Con la opción de Roblox "Movimiento reducido" activada, el botón debe
  empezar en "reducidos".
- Output del servidor: ningún castigo de la validación durante ni después del súper
  turbo, también si termina en la bajada.

### Con 3 jugadores
- Cuando uno tiene el súper turbo, los otros ven su estela arcoíris pero su pantalla
  NO se tiñe.
- El que tiene el súper turbo cruza los checkpoints normalmente (la vuelta cuenta).

## Fase 6 — contenido

### Con 1 jugador
- En el Explorer, Workspace → Pistas tiene el lobby y tres carpetas: Pradera, Cañón y
  Glaciar. Mirarlas desde lejos (cámara libre): ningún tramo se cruza con otro, los
  muros cierran bien las curvas y no hay rendijas en el camino.
- **Pradera**: camino de tierra, cerco de madera, arbustos verdes (algunos amarillos)
  sobre los muros, luz de mediodía.
- **Cañón**: camino de arena, muros de roca roja, rocas sobre los muros, luz de
  atardecer con niebla anaranjada.
- **Glaciar**: camino de hielo, muros de nieve, cristales celestes, luz de mañana con
  niebla fría.
- En el lobby el aviso dice "… · Pista: Pradera". Después de cada carrera cambia a la
  siguiente (Pradera → Cañón → Glaciar → Pradera).
- En cada pista: la parrilla de 8 entra detrás de la línea, hay curvas, rampa y bajada,
  y las 3 vueltas se cuentan bien (pasar por todos los checkpoints).
- **El manejo se siente igual en las tres** (en especial, el hielo del Glaciar NO debe
  resbalar más). Anotar tiempos de vuelta parecidos si se puede.
- Las IA siguen bien las tres pistas (sobre todo la S del Cañón y la curva cerrada
  del Glaciar). Anotar en qué lugares chocan mucho.
- Las cajas de poderes aparecen en las tres pistas, en el camino.
- **Mulitas**: en el lobby, a la izquierda, "Elige tu mulita" con 4 botones (parda,
  tordilla, overa, mora). Al tocar uno, tu mulita cambia de aspecto y el botón queda
  marcado. Las piezas (orejas, patas, cola) se mueven pegadas a la mulita, sin
  temblar, y no la frenan ni la hacen chocar distinto.
- Las IA usan las 4 mulitas.
- El botón no aparece durante la carrera.

### Con 3 jugadores
- Cada jugador elige una mulita distinta y todos ven las mulitas de los demás con el
  aspecto correcto.
- Una mulita que se cae y reaparece conserva su aspecto.
- Cambiar de mulita muchas veces seguidas no traba nada (hay límite de mensajes).

## Fase 7 — monedas y skins

**Antes de probar**: en Studio, Home → Game Settings → Security → activar "Enable
Studio Access to API Services" (sin eso no hay DataStore). El juego tiene que estar
publicado en Roblox para que el DataStore funcione.

### Con 1 jugador
- Arriba a la derecha dice "Monedas: 0" (o lo que tengas). Si dice "(no se guardan)"
  en rojo, la carga falló: revisar el paso de arriba y el Output del servidor.
- Terminar una carrera: en la tabla de resultados, tu fila dice "+N monedas" (50 si
  ganaste, 40 si saliste 2º…), las IA no tienen monedas, y el contador sube.
- Salir y volver a entrar (Stop / Play): las monedas siguen ahí.
- En el lobby, botón "Tienda": 6 skins con su color y precio, y "Sin skin".
  - Sin monedas suficientes: "Te faltan monedas".
  - Con monedas: "¡Compraste …!", el contador baja y el botón pasa a "Poner".
  - "Poner": la mulita cambia de colores (sobre el modelo elegido) y el botón dice
    "Puesta". "Sin skin" vuelve a los colores de la mulita.
  - Cambiar de mulita con la skin puesta: el nuevo modelo sale con los colores de
    la skin.
- Salir y volver: la skin sigue comprada y puesta.
- La tienda se cierra sola al empezar la carrera, y el botón no aparece en carrera.
- Para conseguir monedas rápido al probar: subir `ConfiguracionTienda.Premios`
  (y volver a dejarlo como estaba).
- Sin "API Services": tiene que aparecer "(no se guardan)", el juego sigue andando y
  el Output avisa que no se guardará. Tarda unos 15 s en dar la carga por fallida
  (los reintentos).

### Con 3 jugadores
- Cada uno ve sus propias monedas y su tienda; comprar en uno no cambia a los otros.
- Todos ven la skin puesta de los demás.
- Cerrar el servidor con los 3 adentro (Stop) y volver a entrar: nadie pierde
  monedas (se guardan al cerrar).


## Segunda tanda — guardado y pulido

Para probar el celular en Studio: pestaña *Test* → *Device* (emulador): elegir un
teléfono apaisado (por ejemplo, iPhone 14 o Galaxy S22) y tocar con el mouse.

### Con 1 jugador
- **Guardado** (juego publicado y API Services activado):
  - Entrar, ganar monedas, salir. Volver a entrar enseguida: las monedas están (la
    sesión se soltó al salir y no hay que esperar). En el Output no debe aparecer
    "siguen en uso en otro servidor".
  - Detener el juego con *Stop* en medio de una carrera y volver a darle Play: las
    monedas del último autoguardado están (BindToClose guarda y suelta).
  - Datos viejos (de antes del bloqueo): si ya tenías monedas guardadas, siguen ahí.
- **Mando** (conectar uno a la computadora): gatillo derecho acelera, izquierdo
  frena, palanca izquierda y cruz giran (la palanca gira más cuanto más se
  inclina); A galope, X poder, Y reaparecer. Con la palanca suelta, la mulita no
  debe girar sola.
- **Celular** (emulador):
  - Se ven ◀ ▶ abajo a la izquierda y GALOPE (verde, grande) y FRENAR abajo a la
    derecha. No se ven la palanca ni el botón de salto de Roblox.
  - La mulita acelera sola; FRENAR frena y va marcha atrás; ◀ ▶ giran mientras se
    mantienen apretados (también los dos dedos a la vez: girar y galopar).
  - En carrera aparecen ↺ (arriba de ◀) y PODER (arriba de GALOPE); en el lobby no.
    El recuadro del poder queda encima de PODER, sin taparlo.
  - Nada se pisa: panel de arriba a la izquierda, selector de mulita en el lobby,
    monedas y botón Efectos arriba a la derecha, velocímetro abajo al centro,
    anillo del galope encima del velocímetro, podio y tienda enteros en pantalla.
  - Todas las letras se leen (ninguna menor que 12 en pantalla).
- **Tutorial** (primera carrera de la visita): consejos de a uno, arriba al
  centro: manejar (en la cuenta regresiva), galope (4 s después del ¡YA!),
  estamina (después del primer galope), poder (al agarrar el primero), reaparecer
  (a los 45 s). En la segunda carrera no aparece. Los textos dicen las teclas del
  teclado, los botones del mando o los táctiles según con qué juegues.
- **Cámara**: en las curvas del Cañón (muros altos) la cámara no se mete en el
  muro; al salir de la curva vuelve suave a su lugar. Tras un golpe de herradura o
  el globo no gira de golpe. El turbo abre la vista de forma suave.
- **Galope**: al acertar, un aro sale del círculo y se desvanece; el mensaje
  aparece con un pequeño "pop". Con "Efectos: reducidos" no hay aro ni pop.

### Con 3 jugadores
- Uno con teclado, uno con el emulador de celular: los dos ven su propia
  interfaz bien; el tutorial sale a cada uno en su primera carrera.
- **Bloqueo de sesión entre servidores** (solo en el juego publicado, con dos
  servidores): entrar a un servidor, ganar monedas y pasar a otro servidor con
  "Unirse" desde la página del juego. En el segundo, las monedas tienen que
  incluir la última carrera.
