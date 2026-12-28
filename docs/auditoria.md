# Auditoría del código — diciembre 2026

Revisión de todo `src/` como si fuera código de otra persona. Las líneas son las del
código **antes** de los arreglos (commit `62fb7fe`); después de cada arreglo cambian.

Gravedad:
- **Alta**: rompe la carrera o deja hacer trampa con ventaja clara.
- **Media**: pasa en casos menos comunes, o la trampa da poca ventaja o molesta a otros.
- **Baja**: calidad de código, detalles visuales o riesgos chicos.

Las altas y medias están arregladas en la rama `trabajo-autonomo`, un commit cada una
(la columna "Estado" dice cuál). Las bajas quedan anotadas para decidir juntos.

Nada de esto se probó en Studio: lo que hay que probar está en `docs/pruebas-studio.md`.

## Resumen

| #  | Gravedad | Archivo | Problema | Estado |
|----|----------|---------|----------|--------|
| A1 | Alta  | Partida.luau:154 | Quien se va durante la cuenta regresiva sigue "corriendo" como fantasma | Arreglado (`04f7930`) |
| A2 | Alta  | SeguimientoCarrera.luau:164 | Con lag se pierden cruces de checkpoint y hay que volver atrás | Arreglado (`ab7fc12`) |
| A3 | Alta  | ValidarVelocidad.luau:56 | La validación no ve teletransportes ni trampas "a pulsos" | Arreglado (`4511481`) |
| M1 | Media | ValidarVelocidad.luau:56-61 | Golpes de velocidad cortos y enormes para lanzar a otros | Arreglado (`c082d64`) |
| M2 | Media | ServicioMulitas.luau:142 | Se puede flotar sobre el vacío para cortar camino | Arreglado (`be706e9`) |
| M3 | Media | ServicioMulitas.luau:69,113 | Un `task.delay` viejo suelta la mulita antes de tiempo | Arreglado (`f7fc96c`) |
| M4 | Media | Partida.luau:253 | Un error dentro del ciclo detiene las carreras para siempre | Arreglado (`84bb760`) |
| B1–B16 | Baja | varios | ver abajo | B3, B6, B13 y B14 arreglados en el paso 0; B8 en la fase 2; B9, B10 y B16 en la auditoría final; el resto pendiente |

## Comprobaciones pedidas

### ¿El doble toque rápido da turbo gratis?

**No.** `ControlGalope.luau:113`: si el segundo toque llega antes de
`TiempoMinimoConfirmacion` (0,4 s), el servidor da el galope por **perdido**, la
estamina ya se cobró al abrir el anillo (línea 92) y además empieza la espera entre
galopes. El servidor mide el tiempo con su propio reloj entre la llegada de los dos
mensajes, así que el cliente no puede mentir sobre cuándo apretó.

La regla quedó en una función aparte (`src/server/ReglasGalope.luau`) con una prueba
automática (`pruebas/ReglasGalope.prueba.luau`, ver `docs/pruebas-studio.md` para
correrla) que recorre todos los tiempos entre 0 y 2 segundos y confirma: antes de
0,4 s → perdido; nunca hay turbo sin pasar por la regla.

Matiz (ver B2): si entre los dos mensajes hay un pico de lag de más de ~0,35 s, el
segundo llega "tarde" y un doble toque se convierte en turbo **débil**. Pagó la
estamina igual, así que no es gratis, pero tampoco perdido.

### ¿El servidor valida la velocidad máxima?

**Sí, pero tenía agujeros** (A3 y M1). Solo miraba la velocidad que *dice* la pieza
(`AssemblyLinearVelocity`). El jugador es dueño de la física de su mulita, así que un
tramposo puede moverla cambiando su posición directamente sin que esa velocidad suba,
o ir rápido 0,45 s y normal 0,45 s y nunca juntar los 0,5 s de tolerancia. Ahora se
mide también la distancia real recorrida en una ventana de 2 s, y los golpes enormes
se castigan al instante.

## Problemas de gravedad alta

### A1 — Corredor fantasma si alguien se va durante la cuenta regresiva
- **Archivo**: `src/server/Partida.luau:154` (`correr`) y `:103` (`prepararLargada`).
- **Qué pasa**: `prepararLargada` arma la lista de corredores. Si alguien se va
  durante los 3 s de cuenta regresiva, `alSalirJugador` lo saca de `participantes`,
  pero `correr` le pasa a `SeguimientoCarrera.empezar` la lista vieja, que todavía lo
  tiene. Ese corredor nunca termina: la carrera espera los 30 s de límite después del
  ganador, aparece "No terminó" en los resultados, y si se van todos los corredores
  la carrera dura 5 minutos vacía mientras el lobby espera.
- **Solución**: `correr` filtra la lista y deja solo a quienes siguen en
  `participantes` y en el juego.

### A2 — Con lag se pierden cruces de checkpoint
- **Archivo**: `src/server/SeguimientoCarrera.luau:164`, `ConfiguracionCarrera.luau:44`.
- **Qué pasa**: si entre dos revisiones la mulita avanzó más de 25 studs, se ignora
  ese movimiento (para no contar teletransportes). Pero con lag las posiciones le
  llegan al servidor a saltos: a 75 studs/s (turbo perfecto) basta un corte de 0,33 s.
  Si justo en ese salto cruzó el checkpoint, no cuenta, y como solo se revisa el
  siguiente checkpoint, el jugador tiene que dar la vuelta y cruzarlo otra vez.
- **Solución**: el avance permitido depende del tiempo que pasó desde la última
  posición *nueva* que llegó (velocidad tope × margen × tiempo + un poco fijo). Con
  lag el tiempo crece y el salto se acepta; un teletransporte instantáneo sigue sin
  contar. Además se olvida la posición anterior cuando la mulita es una pieza nueva
  (se recreó), no solo cuando está anclada.

### A3 — La validación de velocidad no ve teletransportes ni trampas "a pulsos"
- **Archivo**: `src/server/ValidarVelocidad.luau:56-61`.
- **Qué pasa**: (1) solo mira `AssemblyLinearVelocity`. Un cliente tramposo puede
  mover su mulita cambiando la posición (CFrame) con esa velocidad en 0: no se
  detecta nada. (2) El tiempo excedido baja tan rápido como sube, así que alternando
  0,45 s muy rápido y 0,45 s normal nunca llega a 0,5 s y va el doble de rápido en
  promedio. (3) El castigo (frenar) no deshace la distancia ganada.
- **Solución**: guardar las posiciones de los últimos 2 segundos y medir la velocidad
  real (distancia horizontal ÷ tiempo). Si supera la permitida, **se la devuelve a
  donde estaba hace 2 s** (antes de la trampa). Volver atrás quita lo ganado; los
  checkpoints que haya "cruzado" no le sirven porque igual tiene que pasar por ahí.
  La velocidad reportada se sigue revisando con su tolerancia, con el mismo castigo.

## Problemas de gravedad media

### M1 — Golpes de velocidad cortos y enormes
- **Archivo**: `src/server/ValidarVelocidad.luau:56-61`.
- **Qué pasa**: con 0,5 s de tolerancia, un tramposo puede ponerse a 500 studs/s
  durante 0,05 s para chocar y lanzar fuera de la pista a otra mulita. Recorre poco
  (no lo nota la ventana de A3) y dura menos que la tolerancia.
- **Solución**: si la velocidad reportada pasa del doble de la permitida
  (`FactorExtremo`), castigo inmediato, sin tolerancia. Ningún choque normal llega a
  eso porque las mulitas son livianas y no rebotan.

### M2 — Flotar sobre el vacío para cortar camino
- **Archivo**: `src/server/ServicioMulitas.luau:142` (`revisarCaidas`).
- **Qué pasa**: solo se considera caída bajar de cierta altura. Un tramposo puede
  anular la gravedad (es dueño de la física) y cruzar en línea recta por encima del
  vacío, por ejemplo por dentro de una curva, a velocidad legal.
- **Solución**: el servidor lanza un rayo hacia abajo desde cada mulita. Si no hay
  pista ni lobby debajo durante más de `TiempoMaximoSobreVacio` (2 s; una caída real
  llega a la altura de caída en ~0,5 s), reaparece.

### M3 — Un `task.delay` viejo suelta la mulita antes de tiempo
- **Archivo**: `src/server/ServicioMulitas.luau:69` (`quitarControl`) y `:113` (`colocar`).
- **Qué pasa**: cada `colocar` programa `devolverControl` para 0,5 s después. Si hay
  dos teletransportes seguidos (se cae, y enseguida el castigo de velocidad o el
  atasco), el primer aviso llega cuando el segundo apenas empezó y suelta la mulita
  antes de que su computadora vea la nueva posición: la física del jugador la "pisa"
  con la vieja y la mulita vuelve atrás (o cae otra vez).
- **Solución**: un número de turno por jugador. Cada `colocar` lo sube y el aviso
  programado solo suelta la mulita si sigue siendo el último turno. El otro origen,
  `quitarControl`, se borró en A3 (ya no lo usaba nadie).

### M4 — Un error dentro del ciclo detiene las carreras para siempre
- **Archivo**: `src/server/Partida.luau:253`.
- **Qué pasa**: el ciclo lobby → carrera → fin corre dentro de un `task.spawn`. Si
  cualquier línea da error (por ejemplo `SetNetworkOwner` con un jugador que se está
  yendo), el hilo muere y el servidor queda sin carreras hasta que se cierre.
- **Solución**: cada vuelta del ciclo corre dentro de `xpcall`. Si falla, se escribe
  el error en la consola, se limpia la carrera (descongelar y mandar al lobby) y se
  vuelve a empezar.

## Problemas de gravedad baja (pendientes)

| #   | Archivo y línea | Problema | Solución propuesta |
|-----|-----------------|----------|--------------------|
| B1  | ControlGalope.luau:113-135 | Un script (macro) puede acertar el perfecto siempre: el servidor solo ve dos mensajes. Es inevitable en cualquier juego de ritmo. | Aceptarlo. Más adelante, si hace falta, detectar tiempos demasiado exactos carrera tras carrera. |
| B2  | ControlGalope.luau:113 | El servidor mide la llegada de los mensajes: un pico de lag entre los dos toques cambia el resultado (doble toque → débil; buen toque → perdido). | Aceptable con `VentanaPerfecta` de 0,1. Si molesta, que el cliente mande su propio tiempo y el servidor lo acepte solo si se parece al medido. |
| B3  | ControlGalope.luau:88, 217; ServicioMulitas (PedirReaparecer) | Los RemoteEvents no tienen límite de frecuencia: un cliente puede mandar miles por segundo, y a cada `IniciarGalope` rechazado el servidor le contesta. | Un contador de pedidos por segundo por jugador que ignore el exceso. |
| B4  | ConfiguracionMulita.luau:202; ServicioMulitas.luau:113 | `TiempoAncladaAlColocar` fijo (0,5 s): con ping mayor, al soltarla la computadora del jugador todavía no vio el teletransporte y la devuelve atrás. | Probar con lag simulado (ver pruebas). Si pasa, sumar el ping del jugador (`GetNetworkPing`). |
| B5  | ConfiguracionMulita.luau:150 | Margen de velocidad generoso: × 1,2 + 8 permite ir ~38 % más rápido (62 contra 45 studs/s) sin castigo. | Con la ventana de A3 (menos ruido) se puede bajar, pero solo después de probar en Studio con lag. |
| B6  | Partida.luau:48, 107 | Con más de 8 jugadores en el servidor corren siempre los primeros 8 en llegar, y los lugares del lobby se repiten. | Limitar el servidor a 8 en la configuración del juego, o rotar quién corre. |
| B7  | Partida.luau:145 | Los atributos de progreso se escriben en cada cuadro; dos corredores casi empatados pueden alternar la posición muchas veces por segundo. | Usar un "poner si cambió" compartido y un pequeño margen antes de cambiar el orden. |
| B8  | SeguimientoCarrera.luau:201 | La distancia al siguiente checkpoint es en línea recta: en una curva puede ordenar mal a dos corredores con el mismo checkpoint. | Medir la distancia a lo largo de la pista (proyección sobre el segmento). |
| B9  | Partida.luau:215 | Quien entra durante la fase "Fin" no ve los resultados (se mandan una sola vez). | Guardar los resultados y mandarlos al que entra en esa fase. |
| B10 | GalopeCliente.client.luau:166 | Durante la cuenta regresiva el cliente dibuja el anillo y el servidor lo rechaza (se ve un parpadeo). | Que el cliente no abra el anillo si la mulita está anclada. |
| B11 | ManejoMulita.client.luau:58 | `WaitForChild("Orientador")` espera dentro del aviso de mulita nueva; si no llegara nunca, el manejo seguiría con la pieza vieja. | Usar un tiempo límite y avisar con `warn`. |
| B12 | Partida.luau (correr) | Los que ya terminaron siguen en la pista y pueden chocar a los que siguen corriendo. | Decisión de diseño: hacerlos fantasmas (sin colisión) o llevarlos aparte. |
| B13 | varios | Números sueltos fuera de configuración: `ConstruirPista.luau:160-161` (0.2 y 0.1 de la línea de salida), `ManejoMulita.client.luau:149,196` (0.1) y `:199` (0.001), `CamaraMulita.client.luau:41` (0.01), `GalopeCliente.client.luau:115` y `Velocimetro.client.luau:85` (`Color3.new(1, 1, 1)`). | Llevarlos a `ConfiguracionPista`, `ConfiguracionMulita.Manejo` y `ConfiguracionInterfaz`. Los umbrales tipo 0.001 pueden quedar como constantes con nombre arriba del archivo. |
| B14 | varios | Código repetido: `ahora()` en ControlGalope:56 y Partida:35; `crearTexto` en InterfazCarrera:31 y PantallaFinal:27; leer el turbo de los atributos en ManejoMulita:121, CamaraMulita:54 y ValidarVelocidad:31; `altoTotal`/`subida` de los muros en ConstruirPista:128 y :201; los textos de fase ("Lobby", "Carrera"…) y de resultado ("Perfecto", "Debil"…) escritos a mano en servidor y cliente; `Mulitas.buscar` (ControlGalope:78, 176) en vez de `ServicioMulitas.obtener`. | Un módulo compartido con los nombres de fases y resultados (un error de tipeo hoy falla en silencio), y una función `Mulitas.turboActivo(mulita)`. |
| B15 | ControlGalope.luau:178 | La estamina de cada jugador viaja a todos los clientes aunque solo la usa el dueño (8 jugadores recargando ≈ 100 cambios por segundo en total). | Poco tráfico hoy. Si molesta, mandarla solo al dueño con un RemoteEvent. |
| B16 | default.project.json | `ResultadosCarrera` y `ResultadoGalope` son solo servidor → cliente, pero un cliente puede dispararlos hacia el servidor; sin nadie escuchando, Roblox los guarda en cola. | Conectar un `OnServerEvent` vacío o ignorarlo (riesgo muy bajo). |

## Conexiones y objetos que no se limpian

No se encontraron fugas reales:
- Servidor: cada módulo borra sus tablas por jugador en `PlayerRemoving`
  (ServicioMulitas, ControlGalope, ValidarVelocidad, Partida, SeguimientoCarrera).
  La conexión `AncestryChanged` de cada mulita se desconecta sola al destruirla.
- Cliente: las conexiones (`RenderStepped`, `ChildAdded`, `OnClientEvent`) viven
  mientras dura la sesión, y los scripts de `StarterPlayerScripts` no se reinician,
  así que no se acumulan. `PantallaFinal` borra la tabla anterior con
  `ClearAllChildren`.
- Los `task.delay` de ServicioMulitas sí podían actuar tarde sobre una mulita que ya
  estaba en otro teletransporte: eso es M3.

## Con 8 jugadores y con lag

- Costo por cuadro en el servidor: unas pocas cuentas por mulita (8) y un
  `table.sort` de 8 elementos. No es un problema.
- Red: ver B7 y B15. Ninguno es grave con 8 jugadores.
- Lag: A2 (checkpoints), A3 (la ventana de 2 s está pensada para no castigar por
  error con picos de lag normales), B2 (galope) y B4 (teletransporte).


---

# Auditoría final — después de la fase 7

Nueva revisión de todo el juego, ya con la IA, los poderes, el súper turbo, las 3
pistas, las 4 mulitas y la tienda. Igual que antes, nada se probó en Studio: lo
comprobado es con `scripts/comprobar.sh` (tipos, 12 pruebas con luau, requires en
círculo y construcción con Rojo).

## Qué se revisó

- **Trampas**: todos los RemoteEvents de cliente → servidor (IniciarGalope,
  ConfirmarGalope, PedirReaparecer, UsarPoder, ElegirMulita, ComprarSkin,
  EquiparSkin).
  - Todos pasan por `LimiteMensajes`.
  - Todos comprueban el tipo de lo que llega.
  - Ninguno deja que el cliente decida algo importante: el poder, a quién golpea,
    el súper turbo, las monedas y las compras los decide el servidor.
- **Movimiento legítimo vs. castigo**: la validación de velocidad acepta el turbo, el
  súper turbo, los empujones y saltos de los poderes (autorizaciones), las
  reapariciones y la IA. `pruebas/ReglasVelocidad.prueba.luau` simula cientos de
  golpes distintos y comprueba que nadie es castigado. También comprueba que las
  trampas sí se castigan. El interruptor (hoy `Modo`, "Castigar" o "SoloRegistrar") está en la configuración.
- **Monedas**: solo se suman en `ServicioDatos.sumarMonedas`, que llama la partida
  al terminar una carrera. Ningún remoto da monedas. Lo guardado se limpia con
  `ReglasTienda.normalizar` antes de usarlo.
- **Guardado**: reintentos con espera creciente. Si la carga falla, no se guarda
  nunca en esa sesión. Se guarda al salir, al cerrar el servidor y cada 2 minutos.
- **Orden de arranque y requires en círculo**:
  - Pilotos.iniciar va al final de Principal.
  - Un require en círculo no lo ve luau-lsp ni rojo, y fallaría recién al darle
    Play. Se agregó `scripts/ciclos.py` a `comprobar.sh`, y hoy no hay ninguno.
- **Limpieza**: cada módulo nuevo borra lo suyo cuando un piloto se va
  (`Pilotos.alQuitar`). Las IA se borran al volver al lobby. Los efectos
  (partículas, globo, estela) tienen su `task.delay` de borrado.

## Hallazgos

| #   | Gravedad | Dónde | Problema | Estado |
|-----|----------|-------|----------|--------|
| F1  | Media | ServicioDatos | **Sin bloqueo de sesión**: si alguien pasa de un servidor a otro muy rápido, el nuevo puede leer los datos antes de que el viejo termine de guardar y pisar la última carrera. | **Arreglado** en la segunda tanda (`ReglasSesion`, con prueba). |
| F2  | Media | Partida / ReglasTienda | Un jugador quieto ganaba 5 monedas por carrera sin jugar (la IA hace que siempre haya carrera). | **Arreglado**: sin cruzar ningún checkpoint no se gana nada (con prueba). |
| F3  | Baja | ManejoArcade (pulgas) | El volante invertido lo aplica la computadora del jugador: un tramposo puede ignorarlo. Solo se quita una desventaja; no gana velocidad. | Aceptado. |
| F4  | Baja | ControlPoderes (globo) | El salto del globo puede pasar por encima del muro en una curva. | Aceptado: cae y reaparece en su checkpoint, como cualquier caída. |
| F5  | Baja | ServicioDatos | Lo que se gana en los segundos en que los datos todavía se cargan se pierde. | **Arreglado** en la segunda tanda (quedan en espera y se suman al cargar). |
| F6  | Baja | IA en el servidor | La física de la IA la calcula el servidor: con lag, el jugador la ve un poco atrasada y los choques con ella pueden verse raros. | A probar en Studio (pruebas-studio.md, fase 3). |
| F7  | Baja | EleccionMulitas | El servidor acepta cambiar de mulita en cualquier momento (el botón solo está en el lobby). Solo cambia el aspecto, tiene límite de mensajes y se comprueba el nombre. | Aceptado. |
| F8  | Baja | Partida | Las IA que no llegaron cuando terminan todos los jugadores salen "No terminó". | Decisión de diseño (decisiones.md, 24). |
| B9  | Baja | Partida | Quien entraba durante el podio no veía los resultados. | **Arreglado**. |
| B10 | Baja | GalopeCliente | El anillo parpadeaba si se apretaba el galope durante la cuenta regresiva. | **Arreglado**. |
| B16 | Baja | Remotos de solo ida | Un cliente podía dispararlos hacia el servidor y se acumulaban en cola. | **Arreglado** (`LimiteMensajes.ignorar`). |

Errores encontrados y arreglados **durante** las fases (ya no están):
- La gracia fija de 2 s después de un turbo o un empujón castigaba a quien recibía un
  súper turbo o un golpe fuerte. Lo encontró la prueba de ReglasVelocidad (fase 4).
- En la primera carrera, las IA empezaban a manejar antes de saber qué pista seguir
  (fase 6).
- Un reparto injusto de lugares con más de 8 jugadores (paso 0, lo encontró la
  prueba).

**No quedó ningún problema de gravedad alta.** Siguen pendientes:
- F1 (bloqueo de sesión);
- las bajas de la primera auditoría que no se tocaron: B1, B2, B4, B5 (se deja hasta
  probar con lag), B7, B11, B12 y B15.

## Auditoría de lo nuevo desde la copa (tanda 18)

Revisión, intentando romperlo, de todo lo agregado desde la copa de 4 carreras:
la copa con pistas sorteadas, la pista Cielo y sus vientos, el poder Triple
acierto, las cámaras (primera persona, mirar atrás, transparencias), y la
práctica y las ayudas de esta tanda. Se probó en Studio lo que dice "probado".

### Grave (arreglado)

| # | Dónde | Problema | Estado |
|---|-------|----------|--------|
| G1 | LimiteMensajes | El límite de mensajes guardaba una sola cubeta por remoto y jugador. Si dos módulos escuchan el mismo remoto (el botón del poder lo escuchan ControlPoderes y la práctica), cada toque gastaba dos veces y el Triple acierto podía perder toques. | Arreglado: una cubeta por conexión. |
| G2 | Tutorial y práctica | Durante la práctica saltaban las ayudas de "primera vez" del Globo y del duelo: se pisaban con el panel y gastaban la ayuda que debía salir en la primera carrera de verdad. | Arreglado: en la práctica no salen. |

### Casos pedidos

- **Trampas.** Lo que el cliente puede pedir de nuevo: la práctica (empezar,
  caja, duelo, triple, terminar) y marcar ayudas vistas. Ninguno da monedas,
  misiones ni ventaja en la carrera: quien practica no cuenta para la
  largada, y su turbo de práctica sirve solo en el corral. Las ayudas solo
  aceptan las claves de ConfiguracionAyudas, con límite de mensajes. Las
  respuestas del Triple acierto se juzgan con la hora del servidor y margen
  por lag (de la tanda 16). Sin problemas nuevos.
- **Desconexiones.** Salir durante la práctica la cierra (caja, poder y duelo
  de práctica se borran). Salir durante un Triple acierto o un duelo los
  cierra (Pilotos.alQuitar). Revisado leyendo el código.
- **Entrar tarde.** Quien entra con una carrera en curso y nunca hizo la
  práctica la empieza en el corral mientras espera: la cámara sigue a su
  mulita y no a la carrera. Probado: el lobby espera ("Esperando
  jugadores…") mientras el único jugador practica.
- **Reaparecer en un duelo.** Probado: la mulita vuelve al último punto de
  control, el duelo sigue y termina normal, sin errores.
- **Dos poderes a la vez.** Probado: durante un Triple acierto se agarra
  otro poder (Globo); los toques siguen contando para el triple y el Globo
  queda guardado hasta que termina. Un pique no empieza durante un triple
  (ni propio ni ajeno).
- **Cambiar de vista en un salto.** Probado en la pista Cielo: V tres veces
  en pleno vuelo; la cámara queda bien en la vista elegida y sin errores.
- **Empates en la copa.** El desempate ya estaba: más puntos, más victorias
  (después segundos puestos, etc.), mejor puesto en la última carrera
  corrida, y por último el nombre (nunca al azar). Tiene prueba en
  ReglasCopa.prueba.

### Menores (anotados, sin arreglar)

| # | Dónde | Qué pasa | Por qué se deja |
|---|-------|----------|-----------------|
| M18-1 | ServicioPractica + ControlDuelo | Si hay un duelo de verdad en la carrera mientras alguien hace el duelo de práctica en el corral, su pantalla recibe el aviso del duelo ajeno y deja de mostrar las flechas de práctica. El paso igual se completa al terminar. | Muy raro (practicar justo mientras otros corren y se arma un duelo). |
| M18-2 | ServicioPractica + ControlDuelo | Un Triple acierto de práctica hace que, por unos 4 s, no empiece un duelo en la carrera de los demás (ControlTripleAcierto.alguno). | Raro y corto. |
| M18-3 | Opciones | Repetir la práctica entre dos carreras de una copa hace perder la carrera siguiente de la copa a quien practica (los demás corren sin esperarlo). | Lo elige el jugador; se puede bloquear durante la copa si molesta. |
| M18-4 | Lobby | El panel del poder de práctica ("Mulita globo · E para usar") queda encima de los botones de votar pista, abajo a la derecha. | Se ve solo unos segundos en la práctica. |
| M18-5 | PracticaCliente | Si el jugador entra en medio de una copa, la práctica empieza igual; mientras practica no corre las carreras de la copa. | Es lo esperado para alguien nuevo. |
| M18-6 | Studio | Al apretar Stop en Studio, el guardado final puede no llegar a tiempo antes de que la lectura lo vea (y el candado de sesión queda unos minutos). Al volver a entrar los datos estaban bien. En un servidor real, quien sale guarda con el servidor andando: probado sacando al jugador, se guardó todo y se soltó el candado. | Es de Studio, no del juego. |
