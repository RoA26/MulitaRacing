# Decisiones tomadas sin consultar

Durante el trabajo autónomo (rama `trabajo-autonomo`, diciembre 2026) Aatenea pidió no
hacer preguntas y elegir la opción más simple. Aquí queda cada elección, para revisarla
y cambiarla si no convence.

## Herramientas

1. **luau-lsp en `rokit.toml`.** Estaba instalado en Rokit pero no en el proyecto, así
   que `luau-lsp` no arrancaba dentro de la carpeta. Se agregó la versión que ya estaba
   descargada (1.53.0), sin bajar otra.
2. **Tipos de Roblox descargados a `.herramientas/`** (ignorada por git). luau-lsp los
   necesita para entender `Players`, `Vector3`, etc. Se usan los de la etiqueta 1.53.0
   del repositorio de luau-lsp: los de la rama principal son más nuevos y esta versión
   no los entiende.
3. **`scripts/comprobar.sh`** hace las tres comprobaciones seguidas (luau-lsp, pruebas,
   `rojo build`) y se detiene en el primer error. Se corre con `bash scripts/comprobar.sh`
   desde Git Bash. `rojo build` escribe en `.herramientas/prueba.rbxlx`.
4. **`luau` en `rokit.toml`** (0.700.0, el que ya estaba instalado de forma global),
   para correr las pruebas fuera de Studio.

## Comprobación del galope

5. **La regla del galope se movió a `src/server/ReglasGalope.luau`.** Era la forma más
   simple de probarla fuera de Studio: una función que recibe el tiempo y los números
   y devuelve "Perfecto", "Debil" o "Perdido". ControlGalope la llama; su
   comportamiento no cambió.
6. **La prueba recibe los números reales como argumentos.** El programa `luau` no
   conoce `Vector3` ni `Color3`, así que no puede cargar `ConfiguracionMulita`.
   `comprobar.sh` saca los cuatro números del archivo con `grep` y se los pasa.

## Arreglos

7. **A1: `SeguimientoCarrera.empezar` recibe el mapa `participantes`** (jugador → lugar
   de parrilla) en vez de una lista. Filtrar la lista habría corrido los números de
   lugar y cada uno reaparecería en el lugar de otro.
8. **A2: el avance creíble entre dos posiciones se calcula con la velocidad tope
   (máxima + turbo perfecto) × 1,5 × segundos + 5 studs**, con un tope de 1 segundo.
   Reemplaza al número fijo `MaximoAvancePorCuadro` (25 studs). Los tres números nuevos
   están en `ConfiguracionCarrera` y son un punto de partida para ajustar probando.
9. **A3: el castigo por velocidad ahora es volver atrás** (a la posición de hace
   `VentanaMedicion` = 2 s), también para la velocidad reportada. Antes se frenaba la
   mulita y el servidor tomaba el control 1 s; eso no deshacía la distancia ganada.
   Al quedar sin uso, se borraron `ServicioMulitas.quitarControl` y `TiempoCastigo`.
10. **A3: `GraciaTrasTurbo` subió de 1,5 a 2 s**, igual a la ventana de medición: el
    promedio de los últimos 2 s todavía incluye el turbo y no debe castigarse.
11. **A3: los márgenes no se tocaron** (× 1,2 + 8). Bajarlos es tentador (ver B5),
    pero sin probar con lag en Studio es arriesgado.
12. **M1: `FactorExtremo = 2`** (castigo inmediato al doble de la velocidad permitida).
    Es el número redondo más simple que ningún choque normal debería alcanzar.
13. **M2: detectar el vacío con un rayo hacia abajo desde el centro de la mulita**,
    ignorando la carpeta de mulitas. Es lo más simple; una mulita colgando del borde
    con el centro afuera también cuenta como "sobre el vacío" y reaparece a los 2 s,
    lo que de todos modos le conviene (sin suelo bajo el centro no puede manejar).
14. **M4: después de un error, pausa de 5 s (`EsperaTrasError`) y se vuelve a empezar
    desde el lobby.** Lo que estaba en juego se pierde (no hay resultados de esa
    carrera); es lo más simple y evita que un error repetido trabe el servidor.
    La parte final de `terminarCarrera` pasó a una función `devolverAlLobby` para
    usarla también en ese caso.

## Paso 0 — limpieza

15. **Las pruebas cargan la configuración real.** `comprobar.sh` pega
    `pruebas/reemplazos-roblox.luau` (un `Vector3.new` y un `Color3.fromRGB` falsos)
    arriba de cada `Configuracion*.luau` y guarda la copia en `.herramientas/pruebas/`.
    Así ya no hace falta pasar números con `grep`. Regla: los módulos de lógica pura
    (`Reglas*.luau`) no hacen `require` de Roblox; reciben la configuración como
    parámetro.
16. **B6: corre primero quien corrió menos carreras** (desempate: orden de llegada).
    Los nuevos empiezan con el mínimo de los demás. Un primer intento ("primero quien
    esperó más") dejaba siempre afuera a los mismos: la prueba lo detectó.
17. **B6: lobby con 16 lugares** y cada jugador aparece en el primer lugar libre (sin
    otra mulita cerca). Si están todos ocupados, uno al azar.

## Fase 3 — IA

18. **Pilotos con un `id` de texto**: el UserId del jugador ("12345") o "IA_1", "IA_2"…
    El nombre de la mulita sigue siendo `Mulita_<UserId>` para los jugadores (las
    pruebas de Studio con la barra de comandos siguen sirviendo).
19. **Los módulos se enteran de quién entra y sale por `Pilotos.alAgregar/alQuitar`**,
    y `Pilotos.iniciar()` va al final de Principal, cuando ya todos escuchan.
20. **La validación de velocidad solo revisa jugadores**: la física de una IA la
    calcula el servidor, no puede hacer trampa.
21. **Dificultades de la IA por habilidad, no por velocidad**: cambian el volante,
    cuánto anticipan las curvas, cuánto zigzaguean y el acierto del galope. Con la
    configuración actual, la prueba mide: fácil 28 % perfectos, normal 63 %, difícil
    94 %. Las IA de relleno se reparten fácil, normal, difícil, fácil… (configurable
    en `ConfiguracionIA.DificultadesRelleno`).
22. **Nombres de las IA** propios ("Pocha", "Rulo", "Chispa"…), sin personajes ajenos.
23. **Las IA solo existen durante la carrera**: se crean en la largada (solo si corre
    al menos un jugador) y se borran al volver al lobby.
24. **La carrera termina cuando terminan todos los JUGADORES** (o se van, o se acaba
    el tiempo). No se espera a las IA: las que no llegaron salen "No terminó".
25. **La IA sigue la línea central de la pista** (los puntos con que se construye),
    apuntando al próximo punto con un desvío lateral al azar por tramo.

## Fase 4 — poderes

26. **Autorizaciones de velocidad**: cada empujón, lanzamiento o salto que hace el
    servidor anota "esta mulita puede ir X studs/s más rápido durante Y segundos"
    (tope por autorización: 150 studs/s y 10 s). Varias a la vez se suman.
27. **Lo permitido baja de a poco** al vencer un turbo o una autorización (al ritmo
    `FrenadoMinimo` = 15 studs/s², lo más lento que frena una mulita en la bajada).
    Antes era una gracia fija de 2 s, y la prueba mostró que castigaba a quien
    recibía un súper turbo o un empujón fuerte.
28. **Durante un empujón, el servidor toma la física de la mulita** del jugador (si
    no, su computadora ignoraría el golpe) y el manejo no responde
    (`SinControlHasta`). Después la devuelve.
29. **Interruptor `ValidacionVelocidad.CastigoActivado`** (true por defecto): en false
    solo avisa en el Output.
30. **Qué poder toca**: tres grupos por posición (primer tercio, medio, último
    tercio), cada uno con sus pesos. Con la configuración actual, pulgas o alfalfa
    le tocan al 1º el 10 % de las veces, al 4º el 25 % y al 8º el 50 %.
31. **La herradura del primero va al segundo** (no hay nadie adelante), y las
    pulgas del primero también van al segundo.
32. **Los saltos de los poderes quedan por debajo de la altura de los checkpoints**
    (lo comprueba la prueba), para que nadie salte uno sin que cuente.
33. **La caja se rompe siempre**, aunque ya tengas un poder (en ese caso no te da
    otro). Así nadie "guarda" cajas pasando por encima.
34. **Los efectos que se ven** (onda, herradura, globo, partículas) los crea el
    servidor: son pocos y cortos, y así todos ven lo mismo. El giro de las cajas lo
    hace cada cliente.
35. **El volante invertido de las pulgas se aplica en ManejoArcade** (lee el
    atributo `ControlesInvertidosHasta` de la mulita): vale igual para jugadores e IA.

## Fase 5 — súper turbo

36. **El súper turbo reemplaza al tercer turbo perfecto** (no se suma) y usa los
    mismos atributos del turbo (`TurboHasta`, `TurboVelocidadExtra`): así la validación
    de velocidad y el seguimiento lo aceptan sin código especial.
37. **La alfalfa se gasta al dar el súper turbo** (uno por alfalfa) y dura 14 s, lo
    que alcanza para 3 galopes perfectos con margen (la prueba lo comprueba).
38. **La alfalfa vive en un solo lugar**: el atributo `AlfalfaHasta` de la mulita, que
    solo escribe el servidor (ControlPoderes) y lee ControlGalope.

## Fase 6 — contenido

39. **Las 3 pistas existen a la vez**, en lugares distintos (a 600 studs una de otra,
    a la misma altura), y se corren por turno: Pradera → Cañón → Glaciar → Pradera…
    El lobby es uno solo. Si una carrera no llega a empezar, la pista no cambia.
40. **Mismo roce en todas las pistas**: el camino usa `CustomPhysicalProperties` fijas;
    si no, el hielo del Glaciar resbalaría y cambiaría el manejo entre pistas.
41. **La decoración va sobre los muros** (las pistas están en el aire, no hay suelo):
    arbustos en Pradera, rocas en Cañón y cristales de hielo en Glaciar. Se arma con
    un azar de semilla fija para que se vea igual en todos los servidores.
42. **La luz cambia según la pista** (hora, ambiente, niebla), de a poco, al empezar
    cada carrera.
43. **La prueba de pistas** revisa que la largada tenga lugar para 8, que haya rampa,
    bajada y curvas, que ningún tramo se cruce o se acerque a otro, que no haya más
    de 4 tramos sin checkpoint y que las pistas no se encimen.
44. **Las 4 mulitas (parda, tordilla, overa, mora) comparten la caja de choque**, que
    se vuelve invisible; lo que se ve son piezas pegadas sin peso ni choque. Así
    corren exactamente igual (la prueba comprueba que un modelo solo tiene campos
    de aspecto).
45. **Los colores de cada mulita van por parte** (Cuerpo, Crin, Patas, Hocico,
    Manchas): las skins de la tienda (fase 7) cambian esos colores.
46. **El servidor acepta cambiar de mulita en cualquier momento** (solo cambia el
    aspecto; el botón solo se muestra en el lobby). Comprueba que el nombre exista y
    tiene límite de mensajes.
47. **A las IA se les reparten los 4 modelos en orden.**

## Fase 7 — monedas y skins

48. **Premios**: 50, 40, 32, 26, 22, 18, 15 y 12 monedas del 1º al 8º; 5 si no
    terminó. Solo jugadores. La skin más cara (300) sale en unas 12 carreras llegando
    4º. Correr solo contra IA también da monedas (no hay nada que comprar con ventaja,
    así que no se limita).
49. **Si la carga de datos falla, no se guarda nunca en esa sesión** (y la pantalla
    avisa). Guardar datos vacíos encima de los buenos sería peor que perder una
    sesión de monedas.
50. **Sin bloqueo de sesión**: si alguien cambia de servidor muy rápido, el servidor
    nuevo podría leer los datos antes de que el viejo termine de guardar. Para el MVP
    se acepta (se pierde, como mucho, lo de la última carrera); anotado en la
    auditoría.
51. **Las skins son esquemas de color** que se aplican sobre cualquiera de las 4
    mulitas (cambian los colores por parte).
52. **Lo que se gane mientras los datos todavía se cargan se pierde** (unos segundos
    al entrar). Es raro: hay que terminar una carrera en ese momento.

## Segunda tanda — guardado y pulido

53. **Sin conexión con Studio en esta sesión**: no hay herramientas MCP de Studio,
    ni Studio ni `rojo serve` abiertos. Se hicieron los puntos 4 y 5 y quedaron sin
    hacer las pruebas en Studio (puntos 1, 2, 3 y 6). Ver progreso.md.
54. **Bloqueo de sesión** (reemplaza la 50). La marca dura 360 s y se renueva en
    cada autoguardado (cada 120 s, aunque no haya cambios). Al entrar, si la sesión
    la tiene otro servidor, se reintenta cada 5 s, 7 veces (unos 30 s). Si sigue
    ocupada, el jugador corre sin guardar esa vez. Es lo más simple: no se "roba"
    la sesión antes de que venza, porque eso es justo lo que el bloqueo evita.
55. **Ficha de sesión con `GenerateGUID`**, no con `game.JobId`: en Studio el JobId
    está vacío, y además así el que sale y vuelve a entrar al mismo servidor tiene
    una ficha nueva.
56. **Guardar escribe solo si la sesión es nuestra**: no alcanza con que esté libre.
    Si otro servidor la tomó y la soltó, sus datos son más nuevos que los nuestros.
57. **Las monedas ganadas durante la carga ya no se pierden** (reemplaza la 52):
    quedan en espera y se suman al terminar de cargar.
58. **En el celular la mulita acelera sola** mientras no frenes (configurable con
    `ConfiguracionControles.Tactil.AceleraSola`). Con dos pulgares no se puede
    girar, mantener el acelerador y tocar el galope a la vez. No da ventaja: con el
    teclado también se puede dejar W apretada siempre.
59. **Botones táctiles propios** en vez de los de `ContextActionService`: los de
    Roblox son chicos y van todos juntos al lado del botón de salto. Los propios
    llaman a las mismas funciones que el teclado. Se apagan los controles táctiles
    de Roblox (palanca y salto), que son para mover un personaje y aquí no hay.
60. **Interfaz para celular con un `UIScale`** (EscalaInterfaz), y no rehaciendo
    cada pantalla en proporciones: es un cambio chico y no rompe lo que ya estaba.
    La escala es el alto de la pantalla dividido por 650, entre 0,6 y 1. Todas las
    letras pasaron a 20 como mínimo.
61. **En el celular, ↺ y PODER se ven solo mientras corres**: no entraban junto
    con el selector de mulita del lobby en una pantalla de celular apaisada.
62. **El tutorial se muestra en la primera carrera de cada visita**, sin guardarlo
    en el DataStore. Es lo más simple: son 5 consejos cortos que no molestan, y no
    hace falta un remoto nuevo ni cambiar el formato de los datos guardados. Si
    después molesta a quien vuelve seguido, se puede guardar un "ya lo vio".
63. **Si el último guardado al salir falla del todo** (Roblox caído), la sesión
    queda tomada hasta que vence (6 minutos). En ese rato, el jugador que entra a
    otro servidor espera unos 30 s y corre sin guardar. Se prefiere eso a arriesgar
    que se pisen datos.

## Tercera tanda — pruebas en Studio

64. **La pendiente se siente solo con `EmpujePendientes`** (0,5). Se resta en
    `ManejoArcade` el empujón que ya da la gravedad de Roblox (la mulita no tiene
    roce). Es lo más simple y hace que el número de la configuración signifique lo
    que dice su comentario. Subir una rampa de 10° ahora frena unos 17 studs/s² en
    vez de 53: se llega arriba sin turbo. Bajarla acelera menos que antes (antes
    la mulita seguía acelerando en la bajada por encima de la velocidad máxima).
65. **Las pendientes solo cambian en rectas y las curvas son planas.** Es lo más
    simple para que no queden agujeros ni escalones: en una recta los tramos se
    juntan justo en el borde de arriba, y en una curva plana el disco tapa la
    esquina. Las curvas van al pie de las pendientes (si van arriba, el disco
    sobresale por encima de la pendiente). Cambió el trazado del Cañón (la curva
    antes de la rampa y la de después de la bajada quedaron 20 studs más afuera)
    y del Glaciar (la subida y la bajada, que iban en diagonal, ahora son rectas;
    la subida quedó un poco más empinada: 11,3° en vez de 10,1°).
66. **Barrera invisible sobre los muros en vez de muros más altos.** El globo
    salta ~9 studs y pasaba los muros de 4. Muros más altos tapaban la vista de
    la pista (por eso eran bajos); una barrera invisible de 14 studs mantiene el
    aspecto y frena saltos y lanzamientos. Es invisible y CanQuery = false para
    que la cámara no choque con ella.
67. **El castigo por "golpe de velocidad" necesita 0,1 s, no un cuadro.** Un
    choque puede dar un cuadro suelto muy rápido (visto: 242 studs/s) y eso
    castigaba sin trampa. Lo más simple fue pedir que dure más de
    `TiempoExtremo` (0,1 s, unos 6 cuadros). Un tramposo que se lanza a 400 igual
    cae enseguida, porque el manejo conserva esa velocidad varios cuadros.

## Cuarta tanda — aspecto visual

68. **La manta va con el modelo, no con la skin.** Para que las 4 mulitas se
    distingan de lejos, cada modelo lleva una manta y un moño de un color fuerte
    y distinto (roja, azul, verde, amarilla). Si la manta cambiara con la skin,
    dos jugadores con la misma skin serían iguales. El moño va en la cola porque
    la cámara de carrera mira desde atrás.
69. **El código borra la Baseplate y el SpawnLocation de la plantilla.** No se
    usan (no hay personajes) y el piso gris se veía debajo de las pistas. Lo más
    simple, sin tocar el lugar dentro de Studio, fue borrarlos al construir la
    pista.
70. **Atmosphere en vez de niebla, y el ambiente cambia al elegir la pista.** El
    lugar ya trae un Atmosphere, y con él Roblox ignora `FogEnd`: la niebla de
    cada tema no hacía nada. Ahora cada tema define su aire y sus nubes. Se
    aplica al elegir la próxima pista (en el lobby), así el lobby anticipa a
    dónde se va. El cambio dura 3 s para que no sea brusco.
71. **El paisaje queda debajo de la altura de caída y no choca.** Suelo a 70
    studs por debajo de la pista y piezas grandes a más de 45 studs del centro
    del camino: nadie puede apoyarse en ellas para cortar camino, y la prueba de
    pistas comprueba la altura del suelo.

## Quinta tanda — Glaciar, sonido, impacto, IA y duelo

72. **Glaciar: el hielo no patina de más; se alarga el cierre.** El camino de
    las tres pistas tiene el mismo roce (0,3, de plástico liso) y el manejo usa
    el mismo agarre (5): el material "Glacier" es solo de aspecto (comprobado en
    Studio). Las IA del servidor no chocaron ni una vez en las curvas del
    Glaciar; mi piloto automático del cliente sí, así que lo que fallaba era el
    piloto automático. Lo que sí es distinto: el Glaciar tiene las curvas más
    cerradas (90°, 94° y 99°; en las otras pistas, 68° como mucho), y una persona
    que frena en ellas llega lejos de la IA difícil. Se eligió lo más simple de
    lo permitido: el cierre pasa de "ganador + 30 s" a "ganador + 45 s" solo en el
    Glaciar (`TiempoLimitePorPista`). No se tocó el agarre (cambiaría el manejo)
    ni el ancho de las curvas (los muros son tramos rectos; ensanchar solo las
    esquinas pide rehacer cómo se arman).
73. **"Audio oficial de Roblox" = la biblioteca con licencia de Roblox.** Se
    usan solo audios de las cuentas ProSoundEffects y APMOfficial de la tienda
    de creadores: son los sonidos y la música que Roblox licenció para que
    cualquier experiencia los use gratis. No hay audios de otros usuarios. Los
    15 se comprobaron en Studio (todos cargan). Cambiar uno es cambiar su número
    en `ConfiguracionSonido`.
74. **Sonido simple: todo en 2D, con volumen según la distancia.** Cada efecto
    tiene un solo reproductor (si vuelve a sonar, empieza de nuevo) y lo de otras
    mulitas suena más bajo cuanto más lejos está de la cámara. Es más simple que
    un emisor 3D por mulita y alcanza para una carrera. Los cascos son solo los
    de tu mulita (los de 8 mulitas juntas serían ruido).
75. **Un botón "Opciones" en vez de varios botones sueltos.** El botón de
    efectos pasó a ser "Opciones": abre efectos, sonido y música. En el celular
    no hay lugar para tres botones más arriba a la derecha. El volumen no se
    guarda entre visitas (lo más simple; se puede guardar después con
    ServicioDatos si hace falta).
76. **Impacto solo de imagen, con una soldadura animable.** El aspecto de cada
    mulita cuelga de una pieza invisible ("Cuerpo") unida a la caja con una
    soldadura que cada computadora mueve en su pantalla. Así se inclina, rebota,
    se encabrita y se tambalea sin tocar la física ni la validación de
    velocidad (la caja que choca no se mueve). El giro se mide por el cambio de
    rumbo entre cuadros, porque el orientador pone la caja en su rumbo de golpe y
    la física marca 0 de giro.
77. **Sacudida de cámara suave y solo para lo tuyo.** Tiembla solo cuando le
    pasa algo a tu mulita (golpe, choque contra un muro, aterrizaje), con ruido
    suave (math.noise) y lento (9 cambios por segundo), y se apaga en 0,35 s.
    Con "efectos reducidos" no hay temblor ni partículas, y los movimientos de
    las mulitas se hacen al 40 %.
78. **El "duelo de tiempo" que se programó es el del pedido, no el del
    documento.** `docs/duelo-de-tiempo.md` describe un modo con fantasmas para
    correr solo contra un récord. El pedido de la quinta tanda describe otra cosa:
    un momento en cámara lenta dentro de la carrera en que los corredores
    compiten apretando combinaciones de teclas. Se programó lo del pedido. Lo
    del documento que sigue sirviendo (récords personales y tabla de mejores
    tiempos) se hace en la tanda siguiente. Las tres preguntas abiertas del
    documento hablan del modo fantasma, así que no aplican a este duelo:
    1. ¿Mismo servidor o uno aparte? El duelo ocurre en la carrera normal: no
       hace falta otro servidor.
    2. ¿Fantasmas de cualquiera o solo de amigos? No hay fantasmas.
    3. ¿Duelo directo entre dos jugadores en el MVP? Sí: cualquier jugador o IA
       de la carrera puede unirse a un duelo.
79. **Cómo se activa: una tecla propia, no un poder de las cajas.** Q en el
    teclado, B en el mando y un botón DUELO en el celular (arriba de ▶). Empezar
    o unirse cuesta 40 de estamina, la misma barra del galope: así no es gratis
    y compite con galopar. Cada corredor espera 12 s entre duelos, y entre un
    duelo y el siguiente pasan al menos 12 s, para que la carrera no sea una
    cámara lenta continua.
80. **"Varios lo activan a la vez" = se unen en una ventana de 0,35 s.** El
    primero que aprieta abre el duelo; los que aprietan en los 0,35 s
    siguientes se unen. Después aparece una combinación de 5 flechas, la misma
    para todos, y hay 1 s para apretarla. La cámara lenta dura las dos partes
    (≈1,35 s): todas las mulitas van como mucho al 35 % de la velocidad máxima.
81. **Cómo se cuenta: aciertos seguidos, el primer error corta.** Gana quien
    tiene más aciertos y su turbo es de 7 de velocidad por acierto durante 2 s
    (35 con los 5, un poco más que un galope perfecto). Si los que más acertaron
    empatan, se anula y nadie gana turbo. La velocidad NO desempata: así el lag
    no decide quién gana. Si estaba solo, gana el turbo de sus aciertos.
82. **El servidor juzga cada tecla con su propio reloj.** El cliente solo manda
    "apreté ▲". Una tecla vale si llega entre 0,1 s después de mostrar la
    combinación (antes nadie reacciona: es un programa) y el final más 0,2 s de
    margen por el lag. Dos teclas a menos de 0,06 s: la segunda no cuenta. Las
    teclas tempranas, tardías o raras se ignoran sin contar como error. Si
    alguien se va en medio de un duelo, sale y el duelo sigue para los demás.
83. **Mientras aprietas la combinación, la mulita mantiene su giro.** Las
    flechas y WASD son las mismas teclas de manejo: durante el duelo (atributo
    EnDuelo) las teclas van solo a la combinación, y la mulita acelera
    manteniendo el giro que llevaba al empezar. Primero se probó que fuera
    derecho, pero en el Glaciar el piloto automático se iba contra los muros
    cuando el duelo lo agarraba en una curva.
84. **Las IA juegan con las mismas reglas.** Cada dificultad tiene su
    probabilidad de empezar un duelo, de unirse y de acertar cada flecha (60 %,
    75 % y 85 %). Sus teclas pasan por la misma función del servidor que las de
    un jugador.
85. **La cámara lenta no castiga a nadie.** Ir más lento nunca molesta a la
    validación de velocidad, y el turbo del ganador usa los mismos atributos que
    el del galope, que ya están autorizados. Está probado en
    `pruebas/ReglasVelocidad.prueba.luau` y no hubo avisos en Studio. El
    interruptor `ConfiguracionDuelo.Activado = false` apaga todo: el servidor
    rechaza los pedidos y el botón no aparece.

## Sexta tanda — misiones, récords, poderes, skins, cuarta pista

86. **Misiones diarias: 3 por día, iguales para todos, que se cobran solas.**
    Se eligen de una lista de 13 con un azar que depende solo de la fecha
    (todos los servidores eligen las mismas). El día cambia a las 3:00 UTC
    (medianoche en Argentina y Uruguay). Cuentan solo cosas que ve el servidor:
    carreras terminadas (en general o en una pista), podios, victorias,
    galopes perfectos, poderes usados y duelos ganados. Al cumplir una, las
    monedas se suman enseguida, sin botón de cobrar (lo más simple). Si los
    datos todavía se están cargando, lo que pase en ese momento no cuenta.
87. **Récords personales guardados con los demás datos.** El tiempo es el que
    midió el servidor (SeguimientoCarrera), nunca el del cliente, y ningún
    tiempo por debajo de 30 s se acepta (imposible en 3 vueltas).
88. **Tabla de mejores tiempos con un OrderedDataStore por pista.** Clave: el
    UserId (un tiempo por jugador, su mejor); valor: milésimas enteras,
    redondeadas hacia arriba. Solo se escribe al batir el récord personal y
    UpdateAsync se queda con el mejor de los dos, así que un tiempo peor nunca
    pisa uno mejor. Se leen los 8 mejores de cada pista cada 60 s y se publican
    en EstadoPartida. Es una tabla propia, en el panel "Misiones": no se usa la
    tabla de la lista de jugadores de Roblox porque admite un solo almacén por
    juego y aquí hay una tabla por pista.
89. **Nada se compra con dinero real.** Las misiones solo dan monedas del juego y
    ninguna pide pagar (las pruebas lo comprueban). No hay atajos pagos para
    los récords.
90. **Dos poderes nuevos: "Bostezo contagioso" y "Poncho giratorio".**
    El bostezo lanza una onda: medio segundo después, los rivales a menos de
    45 studs se duermen 2,5 s (van al 60 % de su velocidad máxima, con un
    cartel "Zzz"). Ese medio segundo de aviso deja esquivarlo alejándose. El
    poncho gira alrededor de tu mulita 4 s, y mientras tanto ningún poder te
    toca (ni golpes, ni pulgas, ni el bostezo); los muros sí te frenan. Salen
    poco cuando vas primero (el bostezo 5 %, el poncho 10 %) para no agrandar
    la ventaja de quien ya gana. El "sueño" baja la velocidad máxima en
    ManejoArcade (lo mismo que hace el duelo), así que la validación de
    velocidad no puede castigar a nadie por él.
91. **Sonidos de los poderes nuevos con audio oficial reutilizado.** En la
    biblioteca oficial no hay un bostezo ni un "zumbido de tela" que sirvan,
    así que el bostezo usa el rebuzno muy lento (pitch 0,45) y el poncho el
    silbido del globo acelerado (pitch 1,4), los dos ya oficiales.
92. **8 skins nuevas que solo se compran con monedas.** Precios de 150 a 380:
    la más cara se consigue en unas 15 carreras (la prueba de la tienda lo
    exige). No hay Robux ni cajas al azar: cada skin muestra su precio y se
    compra directo. Como ya son 14 skins, la lista de la tienda se desplaza
    (ScrollingFrame) en vez de crecer más que la pantalla.
93. **(Quinta tanda, punto 4) IA más pareja: la difícil, menos perfecta; la
    fácil, un poco mejor.** En 15 carreras (5 por pista) la difícil ganó 10 de
    15 y fue 5 a 7 s más rápida que la fácil. Se bajó la difícil (galopes por
    segundo 0,5 → 0,4, error 0,04 → 0,06, fallos 5 % → 8 %) y se subió la fácil
    (0,15 → 0,2, error 0,18 → 0,15, fallos 30 % → 25 %). La normal no cambió.
    El orden se mantiene (perfectos: difícil 84 %, normal 63 %, fácil 36 %,
    según la prueba de la IA), pero ahora una fácil puede ganar alguna.
94. **Cuarta pista: Volcán, con un puente angosto como atajo.** Basalto negro,
    muros de lava agrietada, suelo de lava, casi de noche y música propia
    (oficial). La pista hace una U larga hacia el sur; un puente de 20 studs
    de ancho (el camino tiene 40) y sin muros cruza la U: 120 studs en vez de
    416, unos 300 menos en una vuelta de ~1.700. Es arriesgado: hay que doblar 90° para
    entrar por un hueco del ancho del puente, cruzar 80 studs sin muros (un
    golpe de poder te tira) y volver a doblar 90°. Quien se cae reaparece en
    el último checkpoint, antes del puente, y pierde más de lo que ganaba.
    Las IA no lo usan (siguen el camino largo): el atajo es para quien se
    anime. Primero medía 16: con el derrape de la mulita (unos 6 studs al
    doblar 90°) entraba solo con una curva perfecta; con 20 hay que doblar
    bien y más lento, pero se puede.
95. **El muro tiene un hueco solo del ancho del puente.** Primero se sacaba el
    muro entero de los dos tramos (40 studs), pero así se caía también quien
    NO tomaba el atajo y doblaba pegado al borde. Ahora ConstruirPista abre en
    el muro un hueco del ancho del puente, calculado del propio atajo (no hay
    que configurarlo aparte). La prueba de pistas revisa que entre los dos
    extremos del atajo no haya checkpoints (si no, la vuelta no contaría), que
    el puente sea más angosto que el camino y que el hueco entre en su tramo.
96. **La tabla de mejores tiempos sigue el número de la pista.** Por eso la
    pista nueva va al final de la lista, y quedó un aviso en
    ConfiguracionPista: cambiar el orden mezclaría las tablas. (Cambiar a
    nombres borraría las tablas que ya existen.)

## Sexta tanda — auditoría de lo nuevo (punto 4)

97. **Un duelo sin rivales se anula y se devuelve la estamina** (reemplaza la
    última frase de la decisión 81). Con las misiones ("gana un duelo") eso
    era una trampa: empezar duelos hasta que nadie se uniera daba turbo y
    misión sin competir. Ahora hacen falta 2 participantes
    (`MinimoParticipantes`); si el rival se une y se va, el duelo cuenta igual.
98. **Q y el botón B del mando solo se "tragan" en carrera.** Antes, el duelo
    se quedaba con el botón B siempre, y con mando ese botón también sirve para
    salir de los menús.
99. **Las escrituras en los almacenes dicen de quién son los datos.** Al
    guardar (datos del jugador y tabla de tiempos), UpdateAsync devuelve
    también el UserId. Así, si un jugador pide que borren sus datos (derecho
    al olvido, RTBF), Roblox puede hacerlo solo, una vez registrado el formato
    de clave en el Creator Hub (ver docs/para-publicar.md).

## Octava tanda — varios jugadores, primera vez, monedas y memoria

100. **La primera skin cuesta 60 (antes 100).** Con los premios por puesto
     (50, 40, 32, 26, 22, 18, 15, 12), una persona que empieza y llega a mitad
     de tabla junta 60 en unas 3 carreras (2,3 llegando 4º, 2,7 llegando 5º,
     3,3 llegando 6º). Antes eran 4 a 6. No se tocaron los premios ni las
     demás skins: subir los premios abarataría todo, y la más cara ya está en
     el límite de 15 carreras. Carreras por skin llegando 4º (26 monedas):
     Nieve 2,3; Menta, Lavanda y Dulce de leche 5,8; Brasa, Yerba y Sandía
     7,7; Medianoche, Cebra y Atardecer 9,6; Dorada y Tormenta 11,5; Chicle
     13,5; Lava 14,6. Las misiones diarias suman unas 2 a 4 carreras más de
     monedas por día. La prueba de la tienda vigila la primera skin
     (3 carreras llegando 5º como máximo, y más de una llegando 1º).

101. **Los jugadores de prueba de Studio (ids negativos) no entran en la tabla
     de récords ni se anotan como dueños de un guardado.** En una prueba de
     Studio con varios jugadores, Player1 tiene id -1. Se vio que sus tiempos
     iban a la tabla real (que ven todos) y que el guardado "jugador_-2"
     quedaba a nombre de la cuenta 2 de Roblox, porque el patrón que saca el
     id de la clave no leía el signo. Ahora un id de 0 o menos no escribe en la
     tabla, no se muestra al leerla y no se anota para el derecho al olvido. Su
     guardado de monedas sí se sigue escribiendo, para poder probar el guardado
     en Studio. Lo que escribió la prueba se borró a mano (6 tiempos en 3
     tablas y 3 guardados).

102. **La pantalla queda siempre en horizontal** (StarterGui.ScreenOrientation
     = LandscapeSensor, en default.project.json). Estaba en Sensor: en un
     celular vertical el panel de posición quedaba debajo del botón Opciones y
     la pista se veía angosta. Un juego de carreras se juega acostado; Sensor
     "de costado" sigue permitiendo girar el celular hacia cualquiera de los
     dos lados.

## Séptima tanda — atajo del Volcán

103. **El puente del Volcán sale más lejos en la U: de z = 250 a z = 310**
     (tramos 14 a 17 en vez de 13 a 18; mismo ancho, 20). Medido con el piloto
     automático, que maneja con el mismo código que un jugador: en z = 250 el
     atajo tardaba 6,4 s y la U 10,0 s (3,6 s menos por vuelta, unos 11 s por
     carrera: no era "una ventaja chica"). En z = 310: atajo 8,7 s y U 9,5 s
     (0,8 s menos por vuelta), y caerse cuesta 13,6 s (unos 3,4 s más que la
     U), porque se reaparece en el checkpoint de la entrada de la U y hay que
     volver a pasar. El puente sigue sin checkpoints adentro, así que no sirve
     para saltarse ninguno.

104. **El toque de una IA autoriza velocidad extra al jugador** (ValidarVelocidad,
     ReglasVelocidad.anotarEmpuje). En 12 carreras seguidas hubo 3 castigos
     de velocidad al jugador sin trampa, todos en el Volcán: una IA en turbo
     lo empujaba en la meseta, la mulita salía volando por la cresta a 75-81
     studs/s y en el aire no podía frenar. Otro, en la largada de la Pradera:
     una IA que recién arrancaba lo tocó un cuadro y lo lanzó de 14 a 77. La
     IA fija su propia velocidad en cada cuadro, así que arrastra o lanza a
     quien toca. Ahora, mientras una IA está a menos de 8 studs, se autoriza lo
     que la IA va de más que la máxima, más 20 por el choque mismo, durante 1
     s desde el último toque (más la gracia de siempre). Solo cuentan las IA:
     su velocidad la calcula el servidor. Es una sola autorización que se
     renueva, no una por cuadro, y la prueba comprueba que pegado a una IA ir
     a 150 se sigue castigando.

## Novena tanda — pruebas repetidas sin el doble manejo

105. **Un choque no abre la puerta a teletransportarse ni a ir rápido un buen
     rato** (ReglasVelocidad). Revisando la decisión 104 aparecieron dos
     huecos: (a) mientras una IA estaba cerca, lo permitido subía unos 20 a
     40 studs/s, y un tramposo podía moverse a pasitos (cambiando la posición
     sin velocidad) dentro de ese margen; (b) lo que deja un choque duraba
     1 s + la gracia de siempre (unos 2,5 s), así que con un toque se podía
     ir a 80 un buen rato. Ahora:
     - Una regla nueva, que no depende de lo permitido: la suma de "velocidad
       × tiempo" de la propia mulita tiene que explicar el camino que recorrió
       (con 15 studs de margen en los 1,5 s de medición). Todo movimiento de
       verdad, incluso un empujón o un choque, mueve la pieza CON velocidad;
       un teletransporte, no.
     - El empuje de una IA tiene su propia gracia, más corta (0,5 s en vez de
       la de los poderes).
     Las pruebas cubren un empujón legítimo largo, 6 empujones seguidos, y
     tres trampas durante un empujón (salto de 80 studs, pasitos, y mantener
     80 después del toque). Con todo eso, lo máximo que un tramposo gana con
     un choque son unos 120 studs (menos de 2 s de carrera), y solo pegado a
     una IA.

106. **(Revierte la 72) El Glaciar vuelve a cerrar a los 30 s del ganador,
     como las demás pistas.** La decisión 72 se tomó porque el piloto
     automático de las pruebas tardaba de 106 a 120 s en el Glaciar o no
     llegaba. Pero ese piloto corría con el manejo del jugador encendido al
     mismo tiempo (dos manejos peleándose cada cuadro; ver séptima tanda),
     así que la medición era falsa. Con el piloto corregido, que frena antes
     de las curvas cerradas como lo haría una persona cuidadosa: 80,6 s
     (6,7 s detrás de la ganadora), 74,9 s (0,3 s detrás) y 74,2 s (4,9 s
     detrás). Con 30 s sobra margen. El mecanismo por pista queda, vacío, por
     si una pista futura lo necesita.

107. **La medición de velocidad empieza de cero cuando cambia quién calcula
     la física de la mulita** (ValidarVelocidad). Con la regla de la decisión
     105 hubo un castigo sin trampa en el Glaciar ("se movió 73 studs y su
     velocidad explica 48"). Medido en Studio: las 4 veces que lo recorrido
     superó por más de 10 studs a lo que explicaba la velocidad, en esa ventana
     había un cambio de dueño de la física (un poder la golpea y el servidor
     la toma un momento). En ese cambio llegan posiciones viejas del jugador
     junto con la velocidad nueva del servidor. Mientras el servidor es el
     dueño el jugador no puede mover la pieza, así que empezar de cero ahí no
     abre ninguna puerta.

108. **(Revisa la 93) Las dificultades de la IA quedan como están.** La 93 no
     salió de una medición falsa: los tiempos de las IA no dependen de cómo
     maneja tu mulita, y en aquellas pruebas tu mulita casi nunca llegaba, así
     que no cortaba la carrera. Repetido con el piloto corregido (14 carreras
     completas, 3 o 4 por pista), promedio difícil / normal / fácil: Pradera
     83,5 / 83,8 / 86,9 s; Cañón 77,8 / 82,5 / 83,1; Glaciar 75,8 / 82,8 /
     82,6; Volcán 113,6 / 116,4 / 120,5. El orden se cumple (la normal y la
     fácil empatan en el Glaciar). Pero la muestra chica de la 93 (3 carreras
     después del cambio) era optimista: la difícil gana 10 de 14, casi
     siempre Chispa (8 de 14). No se tocó nada, porque no se pidió: queda
     anotado por si se quiere más parejo.

## Décima tanda — velocímetro, súper turbo, bate y objetos rompibles

109. **El velocímetro pasa a un anillo en el suelo alrededor de tu mulita**
     (Velocimetro). Ya había un velocímetro (un arco de rayitas abajo al
     centro, de 210 puntos de ancho): se mejoró en vez de hacer otro. Las
     rayitas se mudaron a una herradura de 5 studs de radio dibujada en el
     suelo (una pieza invisible con un SurfaceGui), abierta 110° hacia
     adelante para no dibujar nunca sobre el camino que viene. Verde hasta la
     máxima, naranja con el galope (y se agranda un poco), arcoíris que corre
     despacio con el súper turbo (y se agranda más). En la pantalla queda un
     cartel chico (150 × 76) con el número y la estamina: en un celular, lo de
     abajo al centro ocupa la mitad que antes. El anillo es solo tuyo (lo crea
     tu cliente) y no choca ni lo tocan los rayos.

110. **Súper turbo más loco, sin destellos** (EfectosSuperTurbo,
     CamaraMulita, SonidosCarrera). Se sumó a lo que había (tinte que cambia
     de tono y campo de visión abierto): colores más vivos y más contraste,
     bordes arcoíris en los cuatro lados (el centro queda libre), la cámara
     que se mece ±6° y "respira" ±4° de campo de visión en un vaivén de 2,4 s,
     un "¡zing!" al empezar y la música más aguda y con flanger mientras dura.
     Sin destellos: ningún color da la vuelta en menos de 4 s, el brillo no
     parpadea y todo entra y sale de a poco (las pruebas lo comprueban). Con
     efectos reducidos no hay tinte, ni bordes, ni vaivén (visto en Studio);
     el sonido no cambia con esa opción, porque no es movimiento (tiene sus
     propios botones de volumen).

111. **Poder nuevo: bate absurdo** (ControlPoderes, ReglasPoderes). Un bate
     de madera que se estira como un telescopio (hasta 60 studs) hasta la
     mulita de justo adelante y la manda a volar: 60 studs/s hacia arriba (un
     salto de unos 9 studs, por debajo de la barrera de los muros, así cae
     dentro de la pista) y pierde la mitad de su velocidad, sin empujarla
     hacia atrás ni hacia adelante. A los 0,9 s vuelve a manejar. Si vas
     primero o el de adelante está lejos, le pega al aire. Lo decide todo el
     servidor; el golpe pasa por aplicarImpulso, que autoriza la velocidad
     extra antes de moverla (nadie recibe castigo), y el poncho protege. Sale
     poco para los de adelante y más para los del medio.

112. **Objetos rompibles: de adorno, sin choque** (ServicioRompibles,
     PedazosRompibles, ConfiguracionRompibles). Un tipo por pista: fardos de
     pasto, vasijas de barro, muñecos de nieve y rocas de piedra pómez, de 8
     a 9 por pista, cerca del muro (a 17 studs del centro; las cajas de poder
     van a 12 o menos). No chocan ni frenan, y no dan premio: no dan ventaja
     ni la quitan, y no sirven para trabarse. El servidor mide la distancia
     en cada cuadro, igual que con las cajas (Touched lo podría falsear el
     cliente), y avisa; cada cliente dibuja 7 pedazos sin física que se
     desvanecen en 0,9 s. Vuelven a aparecer a los 8 s y al terminar la
     carrera. Ninguno en la parrilla ni en los tramos del puente del Volcán.
113. **Registro de la validación de velocidad y modo "solo registrar"**
     (RegistroVelocidad, ReglasRegistro, ValidarVelocidad). Cada jugador tiene
     una memoria corta (los últimos 12 sucesos, hasta 10 s atrás): golpes y
     saltos propios (con su velocidad), poderes usados, galopes y turbos,
     reapariciones, teletransportes y toques de IA (estos, como mucho uno cada
     0,5 s por IA, porque se repiten en cada cuadro). Cuando algo no cuadra se
     escribe en la consola del servidor UNA línea con pista, posición,
     velocidad horizontal y vertical, límite, estado (turbo, súper turbo, sin
     control, física del servidor, poncho) y esos sucesos. Los últimos 20
     informes quedan en el atributo `UltimosInformesVelocidad` de
     ServerStorage (no viaja a los clientes). El interruptor
     `CastigoActivado` pasó a `Modo`: "Castigar" o "SoloRegistrar"; queda en
     "SoloRegistrar" para las primeras pruebas con personas, como se pidió.
     Un texto mal escrito cuenta como "Castigar" (más seguro). Las IA no se
     anotan: no se validan.
114. **IA: nombres mezclados en cada carrera y una personalidad por nombre**
     (ReglasIA.mezclar y conPersonalidad, ConfiguracionIA.Personalidades).
     "Chispa gana siempre" venía de repartir nombres y dificultades en orden
     fijo (Chispa = siempre difícil). Ahora los nombres se mezclan en cada
     carrera; la dificultad sigue en ciclo por lugar. Para que cada una se
     sienta distinta, cada nombre multiplica uno a tres números de su
     dificultad, siempre con una ventaja y una contra (la prueba lo exige),
     y Pampa queda sin cambios como vara. Se eligió no dar estadísticas
     distintas a las mulitas (parda, tordilla…): cambiaría el manejo de los
     jugadores y el control de velocidad; la personalidad es solo de la IA.
     Medido con todas en difícil: 7 carreras, 5 ganadoras distintas.
115. **Copa** (ServicioCopa, ReglasCopa, ConfiguracionCopa, PanelCopa,
     PantallaFinal). Decisiones tomadas sin preguntar:
     - Se elige en el lobby por votos ("Carrera suelta" o "Copa"); gana la
       copa solo con más votos (empate = carrera suelta). Se dejó la
       votación como pieza aparte para que la sala de espera de la tanda
       siguiente la reutilice.
     - Son 4 carreras seguidas en el orden en que rotan las pistas,
       empezando por la que tocaba (no salta a la Pradera de golpe).
     - Puntos 10-8-6-5-4-3-2-1; no terminar en el tiempo límite = 0. Si la
       carrera se corta porque todos los jugadores llegaron, las IA que
       seguían suman por su puesto (visto en Studio: sin esto, 6 IA sacaban
       0 en casi todas las carreras).
     - Desempate: puntos, después victorias, segundos puestos…, después el
       puesto en la última carrera, y al final el nombre (nunca al azar).
     - Las IA son las mismas toda la copa; si entra un jugador descansan las
       últimas (sus puntos quedan), si sale se agrega una con nombre nuevo.
     - Quien entra a mitad empieza con 0. Quien sale conserva sus puntos en
       la tabla ("se fue") pero no cobra premios; si vuelve, cuenta de
       nuevo. Sin jugadores, la copa se cancela.
     - Premio al final: 200/140/100/80/60/50/40/30 monedas por puesto en la
       tabla (además de las de cada carrera) y la skin exclusiva "Campeona"
       para el ganador si es un jugador presente. Si gana una IA, nadie se
       la lleva. La skin tiene precio 0 y el campo Exclusiva: la tienda no
       la vende (lo rechaza el servidor) y muestra "Gana una copa".
     - El podio final reutiliza la pantalla de resultados (con puntos en
       vez de tiempos), en lugar de hacer otra.

116. **Sala de espera** (ServicioSala, ReglasSala, SalaEspera; 27/12/2026).
    - La votación de pista se suma a la de modo (no se duplica): una sola
      caja en el lobby con todo. En un empate gana la pista que tocaba por
      turno; así, sin votos, la rotación sigue igual que antes.
    - "Listo" solo acorta la cuenta, nunca la alarga ni la arranca sin el
      mínimo de jugadores. Lo más simple: no hay "esperar a que todos estén
      listos", porque una persona distraída trabaría a las otras siete.
    - Quien llega durante la cuenta regresiva reemplaza a la IA que sale más
      atrás (nadie cambia de lugar). Pasada la largada, ya no: mira la
      carrera siguiendo a la primera y corre la siguiente.
    - La revancha es un voto por la misma pista más un "Listo". No hay
      votación aparte ni teletransporte: todos siguen en el mismo servidor.
    - Player.Presence todavía no está en los tipos de luau-lsp: se lee como
      "any" y, si no existiera, el jugador se da por cargado.

117. **Datos viejos por conexión lenta en el control de velocidad**
    (ReglasVelocidad.revisar, RapidezDatoViejo; 27/12/2026). Una posición
    exactamente igual a la anterior, con la mulita diciendo que se mueve,
    no se guarda como muestra. Se eligió esto y no "borrar la memoria tras un
    corte", porque borrarla dejaría teletransportarse cortando la conexión a
    propósito; así, el salto se mide igual, pero contra el tiempo real.

118. **Duelo: teclas amontonadas por el lag cuentan en orden**
    (ReglasDuelo.tecla; 27/12/2026). La regla "entre dos teclas al menos
    IntervaloMinimo" ignoraba la segunda; con lag eso provocaba errores. Un
    programa tramposo la esquivaba igual esperando 0,06 s, así que protegía
    poco. Ahora se le da a cada tecla un momento "virtual" (la anterior +
    IntervaloMinimo) y se la cuenta. Sigue valiendo ReaccionMinima (nadie
    aprieta antes de ver la combinación) y el primer error termina el duelo.

119. **Duelos de flechas: el evento "LAS PALABRAS NO IMPORTAN" y el poder
    "¡PIQUE!"** (ReglasDuelo, ControlDuelo, DueloCliente, RutaPista;
    27/12/2026). Reemplazan al duelo de tiempo (tecla Q, estamina, ventana
    para unirse y "el primer error corta"), que se borró. La decisión 118
    (teclas amontonadas) queda sin efecto: ahora cada respuesta dice a qué
    flecha corresponde, así que no se pueden mezclar.
    - Flechas de a una, iguales para todos: 8, de 0,7 s a 0,35 s, bajando
      cada vez el mismo porcentaje, con 0,3 s de pausa. Fallar o no
      responder no corta. Solo vale la primera respuesta de cada flecha.
    - Cada flecha se manda recién cuando sale (nadie la sabe antes). Una
      respuesta antes de 0,12 s no vale (solo un programa reacciona así) y no
      cuenta como fallo. El lag se compensa con el ping del jugador, entre
      0,05 y 0,15 s: nadie puede pedir más.
    - Empates: los puestos se comparten como en cualquier deporte (dos
      primeros y después un tercero) y los empatados reciben el mismo
      premio. En el pique ganan todos los que empatan arriba. Con cero
      aciertos no hay premio.
    - Mientras dura: cámara lenta para todos (como el duelo viejo), los
      participantes no reciben golpes (EnDuelo cuenta como protección), su
      mulita maneja sola por la línea central (en un atajo, lejos de la
      línea, sigue derecho para no caerse del puente) y el control de
      velocidad no castiga (ni 2 s después).
    - Evento: cuando el primero pasa un punto al azar entre el 30 % y el 70 %
      de la carrera. Si había un pique, espera; si el primero ya pasó el 85 %,
      se suspende. Premios: súper turbo demencial (+75 por 4 s), fuerte (+60
      por 3,5 s) y medio (+45 por 3 s), con la estela y los efectos del
      súper turbo.
    - Pique: reta a los 3 rivales más cercanos (hasta 60 studs). Si no hay
      nadie, u otro duelo está en curso, el poder no se gasta. Premio: turbo
      fuerte (+40 por 2,5 s).
    - Entre un duelo y otro, 15 s. Con 6 s, en Studio hubo 5 piques en menos
      de un minuto y media carrera iba en cámara lenta; por eso, además, el
      pique sale poco en las cajas (4-6 de cada ~100).
    - La misión "Gana un duelo" cuenta un pique ganado o el 1º puesto del
      evento.
    - Celular: una capa transparente encima de todo recibe el dedo mientras
      dura el duelo; cuenta en cuanto el dedo se movió 30 puntos, sin esperar
      a que lo levante.

120. **Carromula: la carreta es solo aspecto** (ConfiguracionCarreta,
    EstilosCarreta, ArmarCarreta, ConductorMulita, VaivenCarreta,
    ConductoresSentados; 27/12/2026).
    - La carreta, el conductor y las riendas no pesan, no chocan y los rayos
      no los ven. Quien choca sigue siendo la caja de la mulita (3×4×6): el
      manejo, la velocidad, los choques entre corredores y el control de
      trampas no cambian, y la carreta no se puede atorar en un puente o un
      muro. Lo malo: otro carromula puede atravesar tu carreta. Es lo más
      simple; si molesta, se puede alargar la caja más adelante (cambiaría
      los choques, por eso no se hizo ahora).
    - La carreta cuelga de una soldadura ("AnimacionCarreta") que cada
      computadora mueve solo en su pantalla, como la mulita (decisión del
      cuerpo animado). Las de más de 140 studs no se animan.
    - Partes con nombre, una carpeta y una función cada una: Carroceria,
      Ruedas, Varas, Arnes, Asiento, Toldo (apagado por defecto: tapa la
      cámara), Adornos y Estela (el punto de donde sale la estela arcoíris).
    - Conductor: el avatar real del jugador (GetHumanoidDescriptionFromUserIdAsync
      + CreateHumanoidModelFromDescription), escalado a 4,4 studs de alto
      para que cualquier avatar quepa; el Humanoid queda apagado
      (EvaluateStateMachine = false). La pose sentada la pone cada cliente
      con Transform (sirve para Motor6D y para AnimationConstraint). Las IA,
      y el jugador mientras carga su avatar, llevan un conductor simple de
      piezas con sombrero.
    - Skins por partes: una skin puede traer "Partes" ({ Ruedas = "Dorada" });
      lo que no nombra, o lo que no existe, queda por defecto. No cambia los
      datos guardados (se sigue guardando una skin equipada por jugador).
      Dorada ya dora el centro de las ruedas. Elegir partes sueltas en la
      tienda queda para cuando hagamos los diseños.
    - Tamaños: cámara 21 atrás y 8,5 arriba (antes 18 y 7), 12 atrás en la
      cuenta regresiva (en la parrilla el de atrás tapaba); anillo centrado
      en el carromula, radio 7,5; parrilla y lobby con filas a 16 (antes
      12). Una parrilla en zigzag no entraba en las rectas de salida (60
      studs).
    - Rendimiento medido en Studio (servidor y cliente en la misma
      computadora, ya lento de por sí): con 8 carromulas, 27,5 cuadros/s
      contra 30,8 sin carretas (cerca de 11 %), con 28 piezas por carreta.
      Animar la carreta casi no cuesta; lo que cuesta es dibujar piezas y
      los avatares. Se sacaron detalles (36 → 28 piezas) y las piezas chicas
      no hacen sombra.

121. **Rendimiento: calidad gráfica y límites de piezas** (ConfiguracionGraficos,
     ReglasCalidad, CalidadGrafica, DetalleCarromulas, VistaCamara; 27/12/2026).
    - Qué pesa más (medido en Studio, Pradera, cámara de carrera, 8 carromulas
      quietos y en carrera): el cuello de botella es la CPU (≈23 ms por
      cuadro preparando el dibujo) y no la placa de video (≈5 ms). Quitando
      cada cosa por separado, ninguna sola explica el gasto: carretas y
      conductores ≈3 ms por cuadro en carrera, su animación ≈1,7 ms,
      paisaje, otras pistas, sombras, efectos de pantalla, partículas e
      interfaz, cada uno 0–2 ms (dentro del ruido de Studio). Quitando TODO
      queda en ≈19 ms: la mayor parte es el propio Studio (servidor y cliente
      en la misma computadora).
    - Por eso se recortó lo que crece con los carromulas: los de otros que
      están lejos o fuera de cámara no se animan (ni carreta ni mulita), las
      ruedas solo giran de cerca, las piezas chicas (diagonal < 1,2 studs y
      los adornos) no se dibujan de lejos (LocalTransparencyModifier), y el
      polvo de golpes fuera de cámara no se suelta. Desde la cámara de
      carrera se ve igual: lo que se apaga está lejos o detrás.
    - Juntar piezas de verdad (unir en una sola) se probó con 620 piezas
      movidas a mano en un solo BulkMoveTo: dibujo un poco más barato pero
      el cuadro un poco más caro. No vale la pena: queda soldado como está.
    - Calidad en Opciones: Automática (empieza en Alta), Alta, Media y Baja.
      Media apaga sombras de carromulas, rayos de sol y desenfoque y acorta
      distancias; Baja apaga todas las sombras, el brillo y las partículas.
      Nunca esconde muros, árboles, obstáculos, cajas ni corredores: bajar la
      calidad no deja ver nada que otro no vea (lo controla la prueba
      ReglasCalidad: los niveles solo tienen campos de dibujo).
      Automática baja un nivel si va a menos de 27 cuadros/s durante 4 s y
      sube si va a más de 50 durante 15 s. No baja con 30 fijos: muchos
      celulares van así y se juegan bien.
    - Contador de cuadros por segundo en Opciones, apagado al empezar.
    - Medición antes (commit 1ddad60, sin carretas) y después (Alta), una
      carrera completa por pista con piloto automático, evento, pique y
      súper turbo: Pradera 33,4 → 36,0; Cañón 31,6 → 33,4; Glaciar 33,1 →
      35,0; Volcán 35,9 → 33,2/33,7 (en Media 35,7). Los peores cuadros (el
      5 % más lento) mejoraron en todas: de 20–23 a 26–29.
    - **Límites para diseños futuros** (contando BasePart visibles):
      - Por carromula: mulita (Aspecto) hasta 45 piezas (hoy 35–43),
        carreta hasta 32 (hoy 28), conductor de IA hasta 15 (hoy 13); el
        avatar del jugador no se controla (hoy ≈27). En total, hasta 95
        piezas sin contar el avatar. Como máximo 1 estela o emisor de
        partículas siempre prendido por carromula. Las piezas chicas y los
        adornos no hacen sombra.
      - Por pista: hasta 500 piezas (hoy 420–465), de las que el paisaje
        hasta 150 (hoy 126–137) y con sombra hasta 400. Árboles y adornos
        de paisaje sin sombra si quedan a más de 60 studs del camino.
      - Una pieza nueva que no se ve desde la cámara de carrera no se agrega.
    - **Nota (tanda 16)**: durante las mediciones "después" de esta entrada,
      Rojo tenía duplicados 18 scripts en Studio (dos copias del plugin
      conectadas a la vez), entre ellos CamaraMulita, Opciones y
      DetalleCarromulas del cliente. Esos números del "después" salieron
      peores de lo real. Se volvió a medir en la tanda 16 (entrada 123).

122. **Poder "Triple acierto"** (ConfiguracionPoderes.TripleAcierto,
    ReglasTripleAcierto, ControlTripleAcierto, TripleAciertoCliente).
    - Tres pruebas seguidas de aguja que gira: se aprieta el botón del poder
      (E, X del mando o PODER en el celular) cuando pasa por la zona dorada.
      Cada prueba tiene la zona más chica y la aguja más rápida; la tercera
      deja menos de 0,05 s. Fallar una no corta las demás.
    - Premio según aciertos: 0 nada, 1 turbo chico (+15, 1,5 s), 2 medio
      (+30, 2,2 s), 3 brutal (súper turbo +55, 3,2 s). El brutal es menor
      que el mejor premio del evento de duelo (+75), para que el duelo siga
      siendo lo más grande.
    - El dial va a la derecha, a media altura, redondo y violeta: no tapa la
      pista ni se confunde con el anillo del galope (verde, alrededor de la
      mulita) ni con el súper turbo.
    - El servidor decide: sortea dónde cae cada zona, manda las horas y
      juzga con la hora que manda el cliente, recortada a [ahora − margen,
      ahora]. El margen es el ping del jugador, entre 0,05 y 0,15 s. Así el
      lag no hace fallar a nadie, pero no se puede mentir más que eso. Una
      prueba sin respuesta cuenta como fallo.
    - Las IA lo usan con probabilidades por dificultad (Fácil 60/30/8 %,
      Normal 80/55/25 %, Difícil 95/80/50 %).
    - Nunca a la vez que un duelo: con un duelo en curso (o la mulita en
      uno) el poder se guarda para después; mientras alguien hace el Triple
      acierto, el evento de duelo espera y nadie puede retar.

123. **Pista Cielo y copa de 4 pistas entre 5** (ConfiguracionPista.Cielo,
    VientosPista, ConstruirPista, PaisajePista "Islas", ReglasCopa).
    - Quinta pista, al final de la lista: los récords se guardan por número
      de pista, así las otras cuatro conservan los suyos.
    - Dos saltos larguísimos (121 y 99 studs) que salen de una rampa: en
      el tramo del salto, el camino y los muros tienen un hueco. Encima del
      hueco va un viento (caja invisible con una columna de luz celeste y rayitas)
      que empuja hacia arriba hasta 14 studs/s y lleva suave al centro del
      camino. Saltar sin viento sería imposible (a 45 studs/s, 2,7 s de
      vuelo); con viento se flota justo encima del camino y se aterriza
      del otro lado.
    - El viento también empuja hacia adelante a quien va lento, hasta 40
      studs/s. Quien llegaba lento al tope de la rampa volaba los 121 studs
      a 20–25 studs/s y perdía mucho más que los otros. 40 es menos que la
      velocidad máxima normal (45, lo controla una prueba) y el centrado
      nunca suma rapidez: la validación de velocidad mide lo horizontal, así
      que el viento no puede causar castigos.
    - 50 s para terminar después del ganador (las otras pistas tienen 30):
      la carrera dura ≈145 s contra ≈85, y es la misma proporción.
    - Lo aplica ManejoArcade (cliente para jugadores, servidor para IA), así
      vale igual para todos.
    - Caídas: quien sale del viento de costado cae y reaparece en el último
      checkpoint, que está antes de la rampa. El control "flotando sobre el
      vacío" (2 s) da 9 s dentro de un viento y hasta 30 studs encima de
      él: se vio que las mulitas flotan justo en el techo del viento,
      entrando y saliendo, y con 2 s reaparecían a mitad del salto.
    - Ningún checkpoint, caja de poder ni objeto rompible en un salto ni en
      la rampa que lleva a él (lo controlan las pruebas).
    - Paisaje "Islas": islas flotantes (disco de pasto, roca colgando y a
      veces un arbolito) y nubes, a la altura del camino; abajo un suelo
      blanco como mar de nubes.
    - Música: por ahora la de la Pradera un poco más aguda (no hay una
      propia elegida). Diseño final de la pista: más adelante.
    - Copa: sigue siendo de 4 carreras. La primera es la pista del lobby
      (la votada); las otras 3 se sortean entre las 4 restantes, sin
      repetir. Cada copa deja afuera una pista distinta.
    - Votación: 5 botones, 2 arriba y 3 abajo.

124. **Primera y tercera persona** (ConfiguracionMulita.Camara, CamaraMulita,
    PreferenciasVista, ControlesVista, TransparenciaCamara, Opciones).
    - Sin cambios de manejo, choques, velocidad ni diseños: solo cambia
      desde dónde se mira y qué se dibuja en tu pantalla.
    - Primera persona desde los ojos del conductor (medidos en Studio: la
      cabeza queda 5,5 studs detrás del centro de la mulita y 2,3 arriba;
      los ojos van en (0; 2,8; 5), con 9° hacia abajo). Se ven las manos,
      las riendas, el lomo, la cola y las orejas, y la pista por encima.
      Más arriba que 2,8 ya no se ven las manos.
    - Solo en tu pantalla (LocalTransparencyModifier) no se dibujan tu
      cabeza ni los accesorios enganchados a ella (pelo, sombrero,
      anteojos) o al cuello (collares: en la prueba, uno cruzaba toda la
      vista). Un accesorio va en la cabeza si su punto de enganche tiene el
      mismo nombre que uno de la cabeza: así sirve para cualquier avatar.
      Mirando atrás en primera persona no se dibuja nada del conductor: el
      torso, el collar o la mochila tapaban toda la vista.
    - Cambiar de vista: V, R1 del mando o el botón VISTA (al lado de
      VOLVER), en cualquier momento; también la fila "Vista" de Opciones.
      Mirar atrás: Q, L1 o el botón ATRÁS (encima de FRENAR), mientras se
      mantiene, en las dos vistas. Ninguna tecla choca con las de antes.
      Se usa ContextActionService como en el resto del juego (no se mezclan
      dos sistemas de entrada).
    - Se recuerda mientras dura la sesión (los scripts del jugador no se
      reinician entre carreras). Guardarlo para la próxima vez que entres
      necesitaría el servidor y los datos guardados: se deja para después
      (lo más simple).
    - Sin mareos: la cabeza sigue a la mulita suave y como mucho a 220° por
      segundo, en un marco que solo gira hacia los costados (un golpe que
      hace dar vueltas a la mulita no da vueltas la vista); el cabeceo por
      las rampas está limitado a 15° y suavizado. Rebote chico al correr
      (0,08 studs) e inclinación chica en las curvas (3°).
    - "Cámara" en Opciones: normal, suave (45 %) o quieta (5 %) de esos
      movimientos de adorno, del vaivén del súper turbo y de los temblores.
      Con "Efectos reducidos" queda siempre en quieta.
    - Tercera persona: la cámara sube (de 8,5 a 12,5) y se acerca (de 21 a
      18), mirando 6 studs delante de la mulita: antes, el conductor y la
      carreta tapaban tu mulita y solo se veían las orejas.
    - En la largada, un carromula que queda a menos de 9 studs de la cámara
      se ve al 75 % transparente, solo para ti. Con la cámara nueva, en la
      parrilla el de atrás queda a 13 studs y ya no tapa; la transparencia
      queda para cuando uno se pega por detrás (probada poniendo la cámara
      encima de un rival: se aclara y vuelve a la normalidad al alejarse).
    - **Sin ventaja para ninguna vista** (punto 5). Se midió en carrera, dos
      veces por segundo y con las dos cámaras a la vez, cuántos rivales (a
      menos de 150 studs) y cuánta pista de adelante (centro y bordes) se
      ven sin nada en el medio.
      - Al principio, la primera persona veía la mitad: 0,92 rivales contra
        1,75 y 50 % de pista contra 72 %. Subir los ojos o abrir el campo de
        visión casi no cambiaba nada (como mucho 1,07 rivales).
      - La culpa era de tu propia mulita: la cabeza, el cuello y las orejas
        tapan justo el pasillo de adelante, donde van los rivales. Sin ellas,
        0,95 contra 1,02.
      - Por eso, en primera persona esas piezas se ven al 55 % transparentes
        (solo en tu pantalla): se siguen viendo las orejas. Con eso, en 6
        carreras: 0,83 rivales contra 1,15 y 58 % de pista contra 71 %.
      - Lo que queda de diferencia es la altura (la tercera persona mira
        desde 12,5 studs, por encima de los demás). A cambio, en primera
        persona los rivales se ven más grandes y la sensación de velocidad
        es mayor. Se deja así; si en las pruebas con gente la tercera
        persona gana claramente, se puede bajar un poco su altura.
    - Rendimiento: igual en las dos vistas (unos 31-34 cuadros por segundo
      en Studio con 8 carromulas, como antes).

125. **Práctica de la primera vez** (ServicioPractica, PracticaCliente,
    ConfiguracionPractica; tanda 18).
    - **Dónde**: en el corral del lobby, mientras se espera la carrera. Así
      no hace falta una pista nueva ni esperar a que termine una carrera.
    - **Qué enseña, haciéndolo**, en 5 pasos: manejar pasando por 3 arcos,
      un galope perfecto (si sale mal, se llena la estamina y se repite),
      agarrar una caja y usar el poder (siempre el Globo, que se ve bien y
      no molesta a nadie), un duelo de flechas solo (8 flechas) y un Triple
      acierto. Usa las mismas pantallas y reglas que la carrera, así lo que
      se aprende es lo de verdad.
    - **Sin premios**: no da monedas ni avanza misiones. Quien practica no
      cuenta para la largada (ServicioSala.presentes): si está solo, el
      lobby espera; si hay otros, la carrera sale sin él.
    - **Se recuerda** en los datos guardados (la ayuda "Practica"), al
      terminarla o saltarla. Empieza sola una vez, solo si nunca se vio.
      Se repite desde Opciones ("Práctica: repetir"); durante una carrera
      dice "al terminar" y no hace nada.
    - El servidor hace la caja, decide si la agarraste (por distancia) y
      juzga el duelo y el triple. Los arcos son solo de tu pantalla: son
      para aprender a manejar, no dan nada.

126. **Ayudas de la primera vez y botón según el dispositivo**
    (ConfiguracionAyudas, Dispositivo, Tutorial; tanda 18).
    - La primera vez que te toca cada poder o duelo, arriba sale una línea
      con qué hace y su botón. Se guarda cuál viste (en los datos, limpiado
      por el servidor) y no se repite. Va en el mismo cartel de los
      consejos de la primera carrera, arriba al centro y angosto, que no
      tapa la pista.
    - Los consejos viejos de "poder", "pique" y "duelo" se quitaron: los
      reemplazan estas ayudas.
    - **Qué dispositivo**: se usa `UserInputService.PreferredInput` (lo que
      recomienda Roblox ahora) y no LastInputType ni TouchEnabled. Si
      están los botones del celular, manda "táctil".
    - Durante la práctica no salen (la práctica tiene su panel), así la
      ayuda queda para la primera carrera de verdad.

127. **Límite de mensajes por conexión** (LimiteMensajes; tanda 18).
    Antes había una cubeta por remoto y jugador. El botón del poder lo
    escuchan dos módulos (los poderes y la práctica) y cada toque gastaba
    dos veces: con toques rápidos del Triple acierto se perdían. Ahora cada
    `conectar` tiene su propia cubeta. Un tramposo no gana nada: cada
    oyente sigue limitado igual.

128. **Poderes nuevos y reemplazos** (ConfiguracionPoderes, ControlPoderes,
    ReglasPoderes, EfectosPoderes; tanda 19). Quedan 14 poderes.
    - **No había "trufa"**. MaxSpeed (la lata de energizante) reemplaza al
      Triple acierto y lo absorbe: son las mismas tres pruebas de tiempo,
      ahora sin pausa entre una y otra. La Alfalfa queda como estaba (es la
      otra forma de llegar al súper turbo, con tres galopes perfectos). Lo
      más simple y sin quitar nada que funcione.
    - **MaxSpeed**: más aciertos, más turbo; con los 3, el súper turbo
      completo. Hay un lugar por acierto para la voz que vas a grabar
      (ConfiguracionSonido.VozMaxSpeed: tres números, hoy en 0 = sin audio).
    - **Peñón** (reemplaza la herradura): el servidor lo hace rodar derecho
      hacia donde mirabas, pegado al piso y dando saltitos, con polvo. Se
      rompe al chocar con un muro (un rayo hacia adelante que encuentra una
      pared), al caer a un hueco, a los 5 s o al pegarle a alguien. No usa
      la física de Roblox: así nadie puede empujarlo desde su computadora.
    - **Varilla de aluminio**: queda atravesada en el camino detrás tuyo
      (12 de largo en un camino de 40). Choca a quien pasa cerca de
      cualquier parte de ella, también a su dueño (después de 0,8 s), y no
      a quien pasa saltando por encima. "¡CLANG!" que se oye más lejos que
      los otros golpes. Como mucho 8 en la pista.
    - **Batazo** (reemplaza el bate): un muñeco de madera propio persigue al
      de adelante. Al alcanzarlo, tres golpes de aviso (0,6 s entre uno y
      otro) con un cartel y tres puntos; en el tercero te manda a volar. Se
      esquiva con el botón del poder justo en el tercer golpe (ventana de
      0,3 s antes a 0,12 s después, con margen por lag como el duelo). Solo
      cuenta el primer toque: apretar muchas veces no sirve. Si vas primero
      no hay a quién perseguir y el poder queda guardado.
    - **La gorra del Pupi** (nuevo aspecto del poncho, el poder de
      inmunidad): 4 s en que ningún poder te toca. Mula, carreta y corredor
      se tiñen de colores que cambian suave (una vuelta cada 2,5 s, solo
      cambia el tono: sin destellos), con una luz del mismo color, estela y
      una gorra en la cabeza; el último 1,2 s se apaga de a poco. Se dibuja
      en cada pantalla, no en el servidor.
    - **Martillo del Trueno**: un círculo amarillo en el piso y el martillo
      que sube avisan 0,9 s antes; al caer tumba a los rivales a menos de
      28 studs.
    - **Tapa de olla**: vuela al de adelante (o al de atrás si vas primero)
      y salta al rival más cercano que no tocó, hasta 3.
    - **Caldero**: bloquea un solo golpe y se rompe. Cuelga atrás de la
      carreta (sobre el lomo tapaba la pista).
    - **Sonidos**: todos de la biblioteca con licencia (ProSoundEffects). No
      hay trueno ni lata con licencia: el martillo usa piedra pesada más
      lenta y MaxSpeed el brillo de la alfalfa.

129. **Equilibrio de poderes** (ConfiguracionPoderes.Pesos y .Equilibrio,
    ServicioMulitas.bloqueaGolpe; tanda 19).
    - Los poderes fuertes (peñón, batazo, martillo, tapa, pulgas, MaxSpeed)
      salen el 65 % de las veces al último, el 47 % al cuarto y el 18 % al
      primero (medido en la prueba); adelante salen más los de defensa y la
      varilla.
    - Después de salir volando por un golpe, 1,5 s (contados desde que
      vuelve el control) en que ningún golpe más te toca.
    - Como mucho 3 ataques grandes a la vez en la carrera (peñón rodando,
      batazo persiguiendo, tapa volando, martillo por caer). Si ya están,
      el poder no se gasta y la IA lo intenta de nuevo después.
    - Todo lo decide el servidor en un solo lugar
      (ServicioMulitas.bloqueaGolpe): gorra, duelo, protección tras golpe y
      caldero.

130. **Sin Alfalfa en las cajas** (pedido de Aatenea, tanda 20). MaxSpeed la
    reemplaza como camino al súper turbo. Se quitó el poder entero: su
    configuración, su aviso en pantalla, su ayuda, su sonido y la "cadena de
    galopes perfectos" que solo servía con ella. Se conserva lo que usan
    otros: el súper turbo (ControlGalope.darSuperTurbo, lo dan MaxSpeed y el
    duelo), su sonido y sus efectos de pantalla, y `llenarEstamina` (la usa
    la práctica). La ayuda "Alfalfa" que alguien ya vio queda guardada en
    sus datos sin molestar.

131. **Meteorito** (ControlMeteorito, ReglasMeteorito, EfectosEventos;
    tanda 20).
    - Uno por carrera, en un momento al azar entre el 20 % y el 85 % de la
      carrera (contado con el primero). Nunca durante un duelo ni en los 3 s
      después; si empieza un duelo mientras cae, no cae y se intenta después.
    - Apunta a donde va a estar un corredor al azar dentro de 2 s, siguiendo
      la línea central de la pista a su velocidad (RutaPista.objetivo). En
      línea recta caía fuera del camino en las curvas (visto en Studio).
    - Círculo de 12 studs de radio en un camino de 40: se esquiva por un
      costado. Visto en Studio: al que estaba a 7-8 studs del centro lo
      lanzó; al que pasó a 16, no.
    - Es un golpe como los de los poderes: la gorra y el caldero lo paran y
      después hay protección. Devuelve el control en 0,8 s.
    - El cráter es un borde redondo de cuñas espalda con espalda (rampa por
      fuera y por dentro), así se salta desde cualquier lado y nadie queda
      encerrado. Dura 10 s y se desvanece en 1 s.
    - El servidor pone el círculo y la sombra; cada pantalla dibuja la roca
      que baja. Con el streaming de Roblox las piezas nuevas pueden llegar
      después que el aviso, así que los modelos son persistentes y el aviso
      lleva también la posición.
    - Sonidos con licencia: piedra pesada muy lenta (retumbo) y piedra que se
      rompe, grave (impacto), que se oyen de lejos como la varilla.

132. **Rebufo** (ControlRebufo, ReglasRebufo; tanda 20). Detrás de un rival
    (entre 4 y 28 studs adelante, a lo sumo 4 de costado, los dos a más de
    25 studs/s en la misma dirección) durante 0,8 s se carga; cargado da
    6 studs/s más (la máxima es 45) mientras sigues detrás y 1,2 s después.
    Lo decide el servidor cada décima de segundo y lo escribe en la mulita
    (RebufoHasta), renovándolo de a saltos para no gastar red. Lo usan
    también las IA (mismo ManejoArcade). La validación lo suma a lo
    permitido con 1,5 s de gracia mientras frena. Es menos que un galope
    perfecto: ayuda a alcanzar, no lo reemplaza.

133. **Sensación de velocidad** (SensacionVelocidad, ReglasSensacion,
    CamaraMulita, SonidosCarrera; tanda 20). Desde la mitad de la máxima
    hasta 1,3 veces la máxima: el campo de visión suma hasta 7 grados (10 en
    el súper turbo, nunca más de 110 en total), pasan líneas de viento
    finas y casi transparentes, los cascos levantan polvo y suenan más
    fuertes y rápidos con turbo. El súper turbo tiene además líneas de
    colores, el doble de densas. La opción Cámara achica el campo de visión
    (quieta = casi nada); con efectos reducidos no hay líneas, polvo ni
    cambio de campo; en calidad Baja no hay partículas y en Media la mitad.
    Las partículas usan una textura que viene con Roblox (humo), sin brillo.

134. **Golpes con peso** (ImpactoCarrera, ConfiguracionImpacto; tanda 20). Al
    recibir un golpe, la mulita da una vuelta entera de costado en el aire
    (0,6 s, con efectos reducidos no), la cámara tiembla más (1 en vez de
    0,6, igual de corto) y, si te pegaron a ti, suena además un golpe de
    madera gigante y grave. El control vuelve antes: todos los golpes
    quitan el control 0,8 s como mucho (antes hasta 1 s). La carreta no da
    la vuelta (se mece más con el tambaleo): girarla entera necesitaría
    soltarla de la mulita.

135. **Tramo final** (Partida, ReglasCarrera.tramoFinal, EfectosEventos,
    SonidosCarrera; tanda 20). El servidor marca al jugador con TramoFinal
    al empezar su última vuelta (en una carrera de una sola vuelta, desde
    su último tercio; hoy todas son de 3). La pantalla muestra
    "¡ÚLTIMA VUELTA!" arriba del centro (entra creciendo, sin parpadear) y
    la música sube de a poco a 1,12 de velocidad.

136. **Ayudas nuevas**: "Meteorito" (la primera vez que ves caer uno) y
    "Rebufo" (la primera vez que vas en el rebufo de alguien).

137. **Manejar durante el duelo** (ReglasManejo, PreferenciasManejo,
    ManejoMulita, DueloCliente; tanda 21). Se quitó el manejo automático:
    en un duelo el jugador sigue manejando y responde a la vez.
    - Opción "Manejo" en Opciones: WASD (por defecto) o Flechas. En un
      duelo, las teclas elegidas solo manejan y las otras solo responden;
      fuera del duelo, las dos manejan como siempre. Se guarda en los datos
      (campo Manejo; solo se guarda "Flechas", WASD es la falta de dato) por
      el remoto ElegirManejo, que el servidor valida.
    - Mando: la palanca maneja y la cruz responde (fuera del duelo la cruz
      sigue girando). Celular: la mitad derecha de la pantalla es para
      deslizar y sus botones (galope, frenar, poder, atrás) se esconden
      durante el duelo; los de girar, a la izquierda, siguen. Como el
      celular acelera solo, esconder FRENAR no deja a nadie quieto.
    - Teclas sostenidas: cuando cambia el papel de las teclas (empieza o
      termina un duelo, o cambias la opción), las que estaban apretadas no
      cuentan hasta soltarlas, salvo las que manejaban y siguen manejando
      (W apretada al empezar sigue acelerando). Así una flecha sostenida no
      responde ni deja la mulita girando, ni al empezar ni al terminar.
    - Ayuda suave: en el duelo, si no tocas la dirección, la mulita gira
      hacia la línea central con la mitad del giro como tope; en cuanto
      giras, mandas tú. No acelera por ti: nunca es más rápida que manejar
      bien. Fuera del duelo no hay ayuda.
    - Los símbolos siguen la opción: con WASD responden las flechas y se
      ven ▲▶▼◀; con Flechas responde WASD y se ven las letras W A S D. El
      texto de ayuda dice "las flechas" o "W A S D".
    - La flecha grande y el aviso subieron a la franja del cielo (altura
      0,11 y 0,12, flecha de 100 en vez de 130, el contador al costado): en
      0,3 tapaban el camino de adelante, que ahora hay que ver. Visto en las
      dos vistas.
    - Las IA ya manejaban solas en el duelo y responden con su plan: no
      cambió nada para ellas.

138. **Cuadros por segundo de la tanda 20**: la medición de "después" dio
    unos 30 en vez de 38, pero apagando los efectos nuevos en la misma
    carrera el número no cambia (29,8 contra 29,0; 32,3 contra 32,5). La
    baja vino de Studio, abierto muchas horas (1,2 GB), no de la tanda. Hay
    que volver a medir con Studio recién abierto.

139. **Cuadros por segundo con Studio recién abierto** (tanda 22): mismas
    condiciones para las dos versiones (calidad Alta, 8 carromulas, las 5
    pistas, Play reiniciado entre mediciones, mismo piloto automático).
    Antes de la tanda E: 31,1 de media. Ahora: 30,0 y, repitiendo, 30,6. Las
    dos mediciones de la versión actual se separan tanto como las dos
    versiones entre sí. Además, apagar en la misma carrera los dos scripts
    nuevos del cliente no cambia nada (30,90 contra 30,89), las partículas
    tampoco (31,27 contra 31,35) y el perfilador del servidor marca a
    ControlRebufo y ControlMeteorito casi en cero (la IA gasta 10 veces
    más). Conclusión: no hay una lentitud que corregir, así que no se tocó
    nada. El 38 de la medición vieja fue con calidad Automática y otro
    estado de Studio: no sirve para comparar.

140. **Sonidos chistosos** (QuejidosChistosos, ReglasQuejidos,
    ConfiguracionSonido.Quejidos):
    - Suenan **además** del golpe de siempre, no en su lugar: el golpe es el
      ruido del impacto y el quejido es la "voz" del corredor. Si falla un
      audio en un golpe, el golpe de siempre ya sonó y no se agrega nada; en
      una caída, que antes no tenía sonido, suena el golpe de siempre.
    - El servidor elige el grupo porque es el único que sabe cuánto levantó
      el golpe: "salir volando" desde 40 studs/s hacia arriba (el rebuzno
      empuja con 20; el martillo, el peñón y el batazo, con 45 o más).
      Cualquier golpe en el último tramo es "tumbado en el último tramo".
      Viaja en el mismo aviso "Golpe" que ya existía (un dato más), sin
      mensajes nuevos.
    - El último tramo lo sigue ServicioMulitas con lo que le pasa Partida
      (también para las IA, que no tienen atributos de jugador).
    - Límites: 1,2 s por corredor, 0,15 s entre dos cualesquiera, 3 a la vez
      y 2,5 s como máximo cada uno. Tono ±12 %.
    - Volumen propio en Opciones (100/60/30 % o apagados). Es solo de esa
      sesión, como los otros volúmenes (ninguno se guarda todavía).
    - Las filas de Opciones pasaron de 200 a 260 de ancho para que entren
      "Sonidos chistosos: 100 %" y "Cámara: quieta (efectos)".
    - Los audios provisionales se eligieron por su nombre en la tienda, sin
      escucharlos (las herramientas no reproducen sonido): hay que oírlos.

141. **Poderes nuevos y cambiados** (tanda 23):
    - **Tapa de olla**: ya no va "teledirigida" a cada rival. Vuela con un
      giro máximo (4 rad/s) hacia su objetivo, rebota en los muros como una
      pelota de billar (6 rebotes como mucho) y, al pegar, da un saltito y
      sigue hacia el rival más cercano que no tocó (hasta 3 golpes). Cada
      rebote saca chispas y suena (aviso "TapaRebote" con el lugar, como el
      meteorito). Si se queda sin nadie a quien seguir 1,2 s, se acaba. Sigue
      sin lanzarse si no hay nadie al alcance (queda guardada).
    - **Varilla**: 3 cargas, una por toque, con 0,35 s mínimo entre cargas
      (un toque largo o doble no suelta dos). Límite de 3 por jugador y 12 en
      total; se van las más viejas (ReglasPoderes.varillasSobrantes). La
      misión "usa poderes" la cuenta una vez, no por carga. Las cargas
      viajan en el atributo "Cargas" y el cuadro dice "Varilla de aluminio
      ×3".
    - **Peñón**: sigue la línea central con RutaPista (mira 16 studs
      adelante), gira como mucho 2,2 rad/s y se desvía hacia el rival más
      cercano adelante (35 studs, cono de 60°) con peso 0,35: es un empujón
      hacia el rival, no una persecución. Al más cercano adelante a 75 studs
      le avisa una vez: retumbo de piedra y el cartel "¡Cuidado! Un peñón va
      hacia ti". Vive 6 s (antes 5) porque ahora no se rompe en la primera
      curva.
    - **IA**: suelta cada carga cuando tiene un rival detrás a menos de 45
      studs, nunca antes de 0,8 s de la anterior y, si nadie la sigue, a los
      5 s. Esquiva el peñón avisado con 20/40/65 % (fácil/normal/difícil):
      se corre 13 studs de costado durante 1 s, hacia el lado contrario de
      donde viene. ControladorIA se entera por ControlPoderes.alAmenazarPenon
      (una lista de funciones), porque ControladorIA ya requiere a
      ControlPoderes y al revés sería un círculo.
    - **Teclas**: T para la vista y R para mirar atrás (antes V y Q).
      Reaparecer estaba en la R y pasó a **Retroceso (Backspace)**: está
      lejos de WASD y de las flechas, así que no se aprieta sin querer, y
      combina con el botón VOLVER del celular. Las teclas quedaron en
      ConfiguracionControles.Teclas. Mando y celular, iguales.
    - **La gorra del difunto Pupi**: 5 s. El cartel dice "Gorra del difunto
      Pupi: intocable" porque la frase larga no entraba. El nombre del cuadro
      del poder se achica solo si no entra.
    - **GO BEYOND** reemplaza a "LAS PALABRAS NO IMPORTAN" en todo el juego
      y en las listas de prueba (no en el historial de decisiones y progreso).
142. **Óvalo del Pelero** (tanda 25):
    - **4 vueltas** y no 3, porque cada vuelta es corta (~27 s). Las demás
      pistas siguen con 3 (ConfiguracionCarrera.VueltasPorPista).
    - **Peralte con triángulos y no con bloques inclinados**: los bloques
      dejan escalones donde se juntan, y una mulita sin roce salta en cada
      uno. Una malla de triángulos queda lisa.
    - **El premio de la línea de arriba es velocidad extra** (hasta 8 studs/
      s) y no física de verdad: en un juego arcade así se siente claro y se
      puede validar. La de abajo gana por ser más corta.
    - **El atajo solo se abre en tu última vuelta, para cada jugador por
      separado**, con grupos de choque. Así no hay que mover puertas para
      todos, y el servidor decide quién pasa.
    - **Salida lanzada movida por el servidor**: mientras ruedan, el servidor
      maneja la física de todas, para que nadie pueda adelantarse antes de
      la bandera verde.
    - **La música del óvalo es la del Volcán, por ahora**: falta un tema
      propio.
143. **Estilo de recortes, pique, menú y velocímetro** (tanda 26):
    - **La protección del duelo dura solo lo que tapan las franjas**
      (`SegundosTapado`, 0,8 s), y no todo el duelo: con la pantalla tapada
      no se puede esquivar, pero después sí se ve y se corre normal. Lo
      mismo con la ayuda de dirección completa (`TapadoHasta`).
    - **El pique espera un tramo despejado** (sin salto, curva cerrada ni
      meta en `TramoDespejado.Distancia` studs). Si en tu última vuelta no
      queda ninguno antes de la meta, no empieza y **el poder no se gasta**:
      el poder solo se consume cuando el pique arranca de verdad.
    - **El letrero dice "¡TURBO FUERTE!" y no "¡SÚPER TURBO!"**: el premio
      del pique es el turbo fuerte; poner otro nombre sería mentir.
    - **La banda de las franjas va en el medio** (del 22 % al 78 % del
      ancho), para no tapar la posición (izquierda) ni Opciones (derecha).
    - **El menú no existía: se armó juntando lo que ya había** en el lobby
      (listo, votos de pista y modo, elegir mulita) y las filas de Opciones.
      CORRER lleva listo, votar carrera y las pistas; COPA, votar copa y
      listo; MI MULA, las mulitas; OPCIONES, las preferencias. El contador
      de cuadros y "repetir práctica" quedan solo en el panel de Opciones.
      Los paneles viejos del lobby siguen ahí: el lobby no era de esta tanda.
    - **El menú solo se abre en el lobby** (fuera de la práctica): CORRER y
      COPA no tienen sentido en carrera, y en carrera M no debe frenar nada.
      Si la carrera empieza con el menú abierto, se cierra sin transición.
    - **Teclas del menú**: flechas o W/S, Enter o Espacio, Retroceso para
      volver (Escape lo usa Roblox para su menú). Mando: cruceta, A, B y
      Select para abrir. Se usó ContextActionService, como el resto del
      juego; pasar todo al Input Action System sería otra tanda.
    - **Dibujos del menú hechos con piezas**, sin mallas ni imágenes: la
      carreta y la copa con orejas son bloques y cilindros; "tu mula" es una
      copia de tu carromula de verdad (sin el conductor).
    - **El velocímetro solo se ve mientras corres** (o en la práctica): en
      el lobby esa esquina es del panel de la sala de espera.
    - **El poder guardado pasó al velocímetro** (insignia al lado) en vez
      del recuadro aparte, para que todo el conjunto mida lo que se pidió
      (≤ 28 % del ancho) y no queden dos cosas apiladas en la esquina.
    - **Pantallas con `ZIndexBehavior = Sibling`**: las piezas de recortes
      (sombra, cara, texto) cuentan con que un hijo se dibuje encima de su
      padre. Sin eso, la mancha del menú tapaba las cajas de los títulos.
    - **Cosas que pedirían imágenes** (anotadas, no hechas): la silueta del
      borde quebrado de la mancha y de las franjas sería más fina con una
      imagen; los pelos que caen en "¡DEJÓ EL PELERO!" son rayitas.

144. **Vuelcos de la carromula** (tanda 27):
    - **Causa** (reproducida en Studio): el rayo que busca el suelo
      aceptaba cualquier cara que tocara. En el borde de algunas rampas toca,
      a veces por un solo cuadro, la cara del extremo de un bloque inclinado,
      casi parada (medidas: cima de la bajada del Glaciar y del Cañón, una
      línea finísima; los dos saltos del Cielo, una franja de 0,5 studs; la
      rampa del atajo del Óvalo, 0,4). La mulita copiaba esa inclinación como
      si fuera el suelo (en el Glaciar, hacia atrás: de trompa) y, si justo
      despegaba, la conservaba todo el vuelo, porque en el aire nadie tocaba
      su orientación. Ya inclinada unos 60° en la bajada, el rayo de 3,5 studs
      no alcanzaba el suelo: creía seguir en el aire para siempre y no se
      enderezaba nunca (velocidad 0). No había red de seguridad: solo la de
      caer al vacío.
    - **Dos causas más, encontradas de paso**: (1) en un golpe, el servidor
      toma la física del jugador con SU copia del orientador, que no se
      entera de lo que hace el cliente: quedaba en la orientación de la
      última reaparición y la mulita daba media vuelta en el aire; (2) el
      Humanoid del avatar del jugador vuelve a prender CanCollide en
      UpperTorso y LowerTorso, que asoman detrás de la caja y chocaban.
    - **Arreglo en el manejo compartido** (jugadores e IA, ManejoArcade):
      solo cuenta como suelo una cara con normal.Y ≥ 0,6 (53°; el peralte más
      empinado da 0,84). En el aire (y empujada por un poder sin suelo) se
      endereza sola: mira hacia su rumbo y solo cabecea hasta 15° según suba
      o caiga, con una respuesta más suave (10 en vez de 60). Con suelo se
      alinea con él como siempre, también en rampas y peraltes.
    - **En un golpe**, el servidor pone su orientador derecho, mirando hacia
      donde mira la mulita en ese momento.
    - **El conductor va en el grupo de choque "Adornos"**, que no choca con
      nada: así da igual que el Humanoid prenda CanCollide. El atajo de la
      última vuelta no le cambia el grupo.
    - **Red de seguridad en el servidor**: volcada = su arriba apunta menos
      de 0,6 hacia el cielo. Si sigue así más de 1,5 s, se endereza **en el
      mismo X y Z** (no avanza ni retrocede, así no gana ventaja ni pierde
      mucho), sobre el suelo de debajo y mirando hacia donde mira su último
      checkpoint. Si debajo no hay suelo que sirva (un hueco o encima de un
      muro), reaparece en su último checkpoint, como al caerse. "Trabada" se
      tomó como "volcada y sin poder salir": quieta y derecha (la largada,
      frenando) nunca cuenta, ni mientras la empuja un poder
      (SinControlHasta), ni anclada, ni rodando en la salida lanzada.
    - **No se cambió la pista**: las caras paradas siguen ahí, pero ya no
      cuentan como suelo. Taparlas cambiaría el trazado.

145. **Correr se pide: "Respuesta" y "Lugar"** (tanda 28, paso 1):
    - "Listo" se reemplazó por el atributo "Respuesta" ("Va", "NoVa" o
      vacío = pensando), que escribe solo el servidor. Llega por AccionSala
      con la acción nueva "Responder". El lugar ("Menu" o "Lobby") es otro
      atributo, "Lugar", que se cambia con la acción "Lugar".
    - **Cuándo se puede responder o votar**: estando en el lobby y sin estar
      corriendo, en cualquier fase (también mientras otros corren). Quien
      corre no cambia su respuesta: queda fija desde el 3, 2, 1. Se decidió
      así en vez de "hasta que empiece el 3, 2, 1" a secas porque quien se
      apunta durante la cuenta regresiva igual entra (reemplaza a una IA):
      apuntarse sigue valiendo hasta la largada.
    - **Volver al menú retira** al jugador (borra su respuesta). La revancha
      solo vale si el que la pide está en el lobby.
    - **Copa**: la respuesta queda para sus carreras (no se borra al largar);
      se borra cuando termina la copa. Si entre carreras no queda nadie
      apuntado, la copa se cancela (ReglasSala.copaAbandonada). El voto de
      modo pasó a contar solo a los apuntados, y un apuntado que no votó
      cuenta como "Carrera" (ya no se le pone el voto al entrar).
    - **La cuenta baja a 3 s** cuando todos los del lobby respondieron y los
      apuntados votaron pista. Entre carreras de una copa no se vota pista:
      ahí alcanza con que respondan.
    - En este paso se entra al lobby (LugarAlEntrar = "Lobby") para que el
      juego siga andando sin el menú nuevo; el paso 2 lo cambia a "Menu".

146. **El menú al entrar** (tanda 28, paso 2):
    - Todos entran al menú (`LugarAlEntrar = "Menu"`). Se abre de una, sin
      la mancha de transición, para que no se vea el corral ni el salto de
      la cámara. Cerrar el menú (VOLVER en la pantalla principal) es lo
      mismo que IR A LA PISTA.
    - TIENDA y MISIONES abren los paneles de siempre encima del menú (su
      pantalla sube a la capa SobreMenu mientras están abiertos). VOLVER
      primero cierra el panel.
    - El dibujo de MI MULA es tu carromula copiada, con su carreta; el de
      TIENDA es una bolsa negra con monedas (uno nuevo y simple).
    - La práctica de la primera vez empieza al llegar al corral; si vuelves
      al menú en medio, termina (queda como hecha: se repite desde
      OPCIONES). Pedida desde OPCIONES con el menú abierto, primero te lleva
      al corral.
    - Menú, tienda, misiones, selector de mulita y sala dependen ahora de
      "no estoy corriendo" (módulo de cliente MiLugar), no de la fase. El
      servidor tampoco deja cambiar de mulita a quien corre.

147. **Sin panel de Opciones** (tanda 28, paso 4): se quitó el botón
    "Opciones" de arriba a la derecha y su panel. "Cuadros por segundo" y
    "Práctica: repetir" pasaron a FilasOpciones (menú → OPCIONES). El
    contador quedó en su propio script (ContadorFps), chico, arriba a la
    derecha, también en carrera. Consecuencia aceptada: el volumen ya no se
    cambia en plena carrera ni en la pantalla de resultados (solo desde el
    menú); la vista sigue con T, R1 o el botón VISTA.

148. **La sala de recortes** (tanda 28, paso 3):
    - Reemplaza al panel gris de SalaEspera y a la columna de mulitas de la
      izquierda (SelectorMulita se borró: la mulita se elige en MENÚ → MI
      MULA). Los botones "Tienda" y "Misiones" del corral también se
      quitaron: están en el menú (queda el contador de monedas).
    - **Tocar una pista también te apunta** si todavía no respondiste:
      votar sin apuntarse no cuenta en el servidor, y si no, alguien vota y
      no entiende por qué no pasa nada. Si dijiste ESTA NO, votar no te
      apunta.
    - El título con la cuenta es "ARRANCA EN" + un número aparte (las letras
      recortadas se arman una vez; el número cambia cada segundo). En la
      copa dice "LA COPA SIGUE EN".
    - La lista muestra a quien está en el corral (y "CORRIENDO" a quien
      corre); quien está en el menú no aparece.
    - **VER LA CARRERA** (MirarCarrera): la cámara ya no se va sola a la
      carrera; mirando, la sala se esconde salvo el título, VOLVER AL CORRAL
      y los botones grandes (te puedes apuntar mirando). Los resultados se
      muestran a quien corrió o miró; la revancha, solo a quien corrió.
    - **Atajos**: teclado F (apuntarse / salirse), G (ESTA NO), 1 a 6
      (votar), C (modo), H (ocultar), V (ver la carrera); mando: cruz arriba
      y abajo, cruz derecha (siguiente pista), cruz izquierda (modo), R3 y
      L3. La cruz en el corral también gira la mula (el manejo lee el mando
      directamente): se aceptó porque en el corral no importa.
    - Medidas pensadas para la escala del celular (0,6): botones de 74
      puntos de diseño ≈ 44 reales.
    - **Celular**: en el corral la votación tapa las flechas táctiles de
      manejo (las dos ocupan el costado izquierdo de abajo). Para manejar
      mientras esperas se toca OCULTAR. Se eligió así porque votar es lo
      que más importa en el corral y no hay otro lugar donde entren las 6
      pistas.
    - En el menú principal se esconde VOLVER (IR A LA PISTA hace lo mismo) y
      las opciones pueden bajar hasta 44 puntos: en un iPhone 7 apaisado no
      entraban MISIONES ni OPCIONES.

149. **Conductores IA como personajes R15** (tanda 28, paso 5):
    - Cada IA tiene su personaje fijo (ConfiguracionPersonajesIA), elegido
      por su nombre corto ("Pocha (IA)" → Pocha). Se arman los 8 una vez,
      de a uno y de fondo al arrancar el servidor, con
      `CreateHumanoidModelFromDescriptionAsync`, y cada carrera los copia.
      Si uno no se armó (o todavía no está), esa IA lleva el de piezas.
    - El avatar del jugador también pasó a la llamada Async (la vieja está
      obsoleta). Los dos se preparan con la misma función.
    - Solo artículos de la cuenta Roblox (creador Id 1), comprobados uno por
      uno con GetProductInfoAsync. Roblox tiene solo 14 camisas clásicas y
      casi todas son azules o negras de espaldas: Rulo (morada) y Chispa
      (roja) llevan remera lisa (torso de color, sin camisa del catálogo)
      para que no se confundan con Pampa y Bataraz.
    - **FPS**: no se quitaron accesorios ni se pusieron bloques por calidad
      o distancia. Medido con A/B en la misma carrera (cámara siguiendo al
      pelotón, 3 tandas de 5 s): con personajes 48,6 / 50,6 / 50,4, sin
      conductores 48,0 / 49,0 / 50,8, o sea la misma media. Una medición
      suelta antes/después dio 52 → 49, pero la diferencia entre
      corridas de Studio es así de grande; el A/B es lo que vale.

150. **El pique como pasiva** (prompt del pique, pasos 1 y 2, un solo commit
     porque la carga y la espera corta van en las mismas líneas de
     ControlGalope):
    - Al activarse, la carga vuelve a 0 enseguida (no se queda en 100
      mientras dura). Lo que se ve "vaciándose" lo calcula la pantalla con
      PiqueHasta.
    - Lo que sobra al pasar de 100 no se guarda.
    - Un galope perdido no suma y tampoco quita el "pelero": no es un
      galope que haya cargado.
    - La espera que ya corría al activarse es la del galope que lo activó:
      queda en la mitad, contada desde que termina su turbo.
    - "Tiempo real entre galopes a la mitad" se mide desde que termina el
      turbo (el turbo no cambia): de 2,9 s a 1,5 s con un galope justo de
      estamina (prueba en ReglasPique.prueba.luau).
    - La IA usa el mismo código (ControlGalope) y lee los mismos atributos,
      pero solo galopa en las rectas: en Pradera su tiempo medio entre
      galopes no bajó (6,8 s sin pique, 7,3 s con pique, 7 muestras).
      Igual carga y mete el pique: 2, 2, 2, 2, 1, 0 y 0 piques por IA.
    - Nuevo atributo PiquePelero (además de PiqueCarga y PiqueHasta), para
      que la pantalla sepa si fue "¡DEJÓ EL PELERO!".

151. **Sin el poder "¡Pique!"; GO BEYOND sin cámara lenta** (prompt del pique,
     paso 3):
    - Se borró el poder de las cajas (pesos, ayuda, sonido de la tarjeta),
      su duelo entre 4, la espera del tramo despejado (y sus cuentas en
      ReglasDuelo con sus pruebas), las marcas "¡PIQUE!" del duelo, las
      tarjetas "¡FULANO METIÓ EL PIQUE!" y los avisos "SIN TRAMO".
    - GO BEYOND: FactorLento = 1 y, con 1, el servidor no pone LentoHasta.
      Todo lo que lo lee (ManejoArcade, ValidarVelocidad, rebufo, meteorito,
      el tinte de DueloCliente) queda igual: volver atrás es cambiar el
      número. Las franjas no tapan (SegundosTapado = 0) y entran directo a
      la banda en 0,28 s; el título "GO BEYOND" queda debajo de la banda
      hasta que entra la cinta. La validación de velocidad sigue sin
      castigar durante el duelo (EnDuelo): no hace falta, pero no molesta.
    - Medir caídas y choques durante GO BEYOND con las IA no dice nada: la
      IA maneja igual dentro y fuera del duelo (responde las flechas con un
      plan, no mira la pantalla). El riesgo es de las personas: se mide en
      la prueba con amigos. Mientras, la ayuda de dirección queda como
      estaba (en Studio, con W apretada y sin tocar la dirección, siguió la
      pista de Glaciar durante todo el duelo).
    - Práctica: el paso del duelo es un GO BEYOND de uno, sin premio (dice
      cuántas acertaste). Misiones "Mete el pique" (1) y "Mete el pique 5
      veces" (5), con los Id viejos Duelos1 y Duelos3.

152. **Lo que se ve del pique** (prompt del pique, paso 4):
    - PiqueCliente lo dibuja todo leyendo los atributos de la mulita. La
      activación se reconoce porque cambia PiqueHasta. Se guarda por el
      nombre de la mulita, así una mulita que se vuelve a crear con el
      pique activo no repite el cartel. El rebuzno sale de SonidosCarrera
      (el sonido "Pique" que ya existía) y el medidor, de Velocimetro.
    - El cartel está a 0,24 de la altura, debajo de la banda de GO BEYOND,
      para que no se tapen si coinciden. Las letras caen en la primera
      mitad de los 1,2 s.
    - Envión de cámara: se acerca 2,5 studs y vuelve en 0,35 s (sale de
      SacudidaCamara). Con efectos reducidos no hay envión, sacudida ni
      pelos, y las chispas bajan de 60 a 8 por segundo. Lo reducido no se
      probó en Studio; es solo la lógica.
    - La crin se echa 35° para atrás y flamea ±6°, con la Weld local
      (ver aprendizaje). El mechón de la frente también.
    - Medidor: 4 recortes torcidos a la izquierda de la barra amarilla.
      Blancos de a uno cada 25 de carga; rojos mientras dura el pique, y
      se apagan de a uno.
    - FPS en Pradera: 52,7 sin pique y 51,0 con las 8 mulas con pique a la
      vez, el peor caso (5 s cada medida).

153. **Cuántos piques por carrera** (prompt del pique, cierre). Medido en
     Studio, en carreras completas con 7 IA:
    - Pradera (fase de 107 s): 2, 2, 2, 2, 1, 0, 0.
    - Glaciar (71 s): 2, 1, 1, 1, 0, 0, 0.
    - Cielo (179 s): 5, 4, 3, 2, 1, 1, 1.
    - Las que galopan bien meten 2 en las pistas cortas y medianas y 4-5 en
      Cielo, que dura casi el doble. No se cambia la carga: con una carga
      más cara, en Glaciar las buenas quedarían en 1 y las demás en 0. En
      Cielo, 5 piques de 12 s son un tercio de la carrera. Si con personas
      se siente demasiado, lo primero a probar es PorDebil 12 → 8 (así
      premia más el galope perfecto) antes que subir Maxima.
    - Tiempo entre galopes de las IA: sin pique 13,1 s en Glaciar y 10,0
      s en Cielo; con pique 6,2 s y 7,6 s. Baja menos de la mitad porque
      la IA solo galopa en rectas.
    - El tiempo del ganador no se pudo comparar: la cuenta leía un dato
      que ya no estaba al terminar la carrera. Solo queda la duración de
      la fase, que no es el tiempo del ganador. Antes: Glaciar 1:08,14 y
      Pradera 1:15,10.

154. **Dos poderes: el activo y la reserva** (prompt de los dos lugares,
     paso 1):
    - Las casillas son cuentas puras en ReglasPoderes (recibir, gastar,
      gastarCarga, intercambiar), con sus pruebas. ControlPoderes guarda
      una Casillas por piloto y publica Poder/Cargas (el activo, como
      antes) y PoderReserva/CargasReserva. Las republica al crearse de
      nuevo la mulita (ServicioMulitas.alCrearMulita).
    - La segunda caja: el que ya llevas pesa 0 y, si es fuerte, los
      fuertes pesan la mitad (FactorFuertesConUno). El máximo de 3
      ataques grandes y la protección tras un golpe no cambian.
    - Q en el teclado, B en el mando. B no choca con el menú: el menú la
      toma con más prioridad (y la "hunde") solo mientras está abierto, y
      con el menú abierto no se corre. En el celular, CAMBIAR va en el
      lugar de ATRÁS (al lado de PODER) y ATRÁS se corre un lugar hacia
      adentro. CAMBIAR solo se ve con dos poderes.
    - La casilla de reserva va ENCIMA de la insignia del poder, no al
      costado: al costado está el velocímetro y no entraba. Es gris, medio
      transparente, con "Q" (o B, o ⇄). Al cambiar se cruzan en 0,15 s.
    - IA: usar() devuelve si se pudo; si no (batazo yendo primero, tapa sin
      nadie al alcance, MaxSpeed durante un duelo), cambia al de reserva y
      lo intenta en la espera siguiente.
    - Ayuda nueva "DosPoderes" la primera vez que llevas dos ({q} es el
      botón de cambiar).
    - PruebaPoder acepta "Batazo,Varilla" (activo y reserva) y "IA:...".

155. **MaxSpeed como turbo directo** (prompt de los dos lugares, paso 2):
    - Al apretar E: ControlGalope.darTurbo(+45, 3 s) en el servidor, y el
      atributo MaxSpeedHasta en la mulita, para que todas las pantallas
      dibujen las líneas de las ruedas y el cono de viento. La lata la
      dibuja LataMaxSpeed con el aviso "Poder" que ya existía. Durante GO
      BEYOND sigue guardado, como antes.
    - Borrados: ControlTripleAcierto, ReglasTripleAcierto,
      TripleAciertoCliente, su prueba, el remoto AvisoTriple, el dial de
      ConfiguracionInterfaz y las pruebas, premios e IA de la
      configuración. ControlDuelo ya no espera a que termine un MaxSpeed.
    - Práctica: el paso 5 es "cambia de poder con Q". ServicioPractica da
      Rebuzno y Varilla (que no hacen nada) y escucha CambiarPoder, porque
      ControlPoderes no hace nada fuera de la carrera. Los botones PODER
      y CAMBIAR del celular ahora también se ven en la práctica (antes PODER
      solo se veía corriendo, así que en el celular la práctica del poder
      no se podía hacer: era un error).
    - VozMaxSpeed es un solo número; suena para quien toma la lata, al
      destaparla (0,25 s).
    - La lata vuela en el mundo, no en la mula: como la mula va rápido,
      queda atrás enseguida, que es lo que se ve desde la cámara de carrera.

156. **El bate volador** (prompt de los dos lugares, paso 3):
    - Son 12 piezas: perilla, mango negro, 2 anillos, 3 de cuello, barril,
      punta, 2 bandas y la tablita de la cara. Los ojos y las cejas van en
      una SurfaceGui; con piezas habrían sido 16, por encima de las 14.
      Las medidas del prompt suman 4,75 studs, no 5; se respetaron las
      medidas.
    - Las reglas no cambiaron (alcance, vida, máximo de ataques, la
      ventana para esquivar). Las dos pasadas "¡FIU!" caen en el primer y
      el segundo tiempo (los "toc" de antes, con su sonido). En los últimos
      0,25 s se frena, abre los ojos y se echa para atrás, y pega en el
      tercer tiempo.
    - Esquivado: pasa de largo 0,35 s hacia donde va la mula y se clava de
      mango en el piso, con el barril y la cara hacia arriba (es más
      chistoso), y tiembla 0,8 s.
    - Correcciones mirando capturas: (1) la estela iba del cuello a la
      punta y, al girar, quedaba como una sábana beige: ahora es finita,
      solo en la punta; (2) los ojos eran chicos: la cara y los ojos
      crecieron; (3) el temblor del clavado giraba sobre el eje largo y
      no se notaba: ahora tiembla de costado.
    - A 60 studs (captura) el bate es chico. Se ve un palito claro y
      oscuro con las bandas rojas y la estela, pero no se distingue la cara.
      No lo agrandé, porque el prompt da las medidas.

157. **Orden de la cola** (pedido del 29/12): el arreglo del avatar del
     conductor va después de cola_14 y antes del corte con la cara
     (cola_16), porque ese corte usa la cara del avatar y conviene que ya
     cargue bien.

158. **Johnatan** (reemplaza al Martillo del Trueno; la clave interna
     también pasó a "Johnatan"):
     - Objetivo: el de adelante; si vas primero, el que va justo detrás en
       la carrera (posición 2), no el más cercano medido en studs. Es más
       simple y casi siempre es el mismo.
     - Mientras está "en camino" o contando, el objetivo ya cuenta como
       que tiene un Johnatan encima: no se le puede tirar otro.
     - El escape se mira en el instante del rayo; si no hay turbo fuerte,
       se vuelve a mirar 0,15 s después (lag) y recién entonces cae. Solo
       cuentan los turbos de ControlGalope (galope, MaxSpeed, súper turbo).
     - La IA que decide escaparse abre el anillo 1,6 s antes del rayo y lo
       confirma justo: el turbo perfecto (1,5 s) queda andando en el rayo.
       Si no tiene estamina o está en espera, no le sale.
     - Si la gorra o el caldero lo bloquean, el rayo cae igual sobre él
       (se ve), pero no lo tumba.
     - Mazo de 9 piezas; las herraduras son una "U" dorada en una
       SurfaceGui por cara (con piezas pasaba de 12). Primero se hizo con
       un marco y su trazo y se leía "CO": se cambió.
     - En Studio (Pradera, 24 marcas a IA): 10 escapes y 14 golpes.

159. **Vive200**:
     - Niveles 30, 38, 48, 52, 56, 60 (el prompt decía 54, 60 y 66 para
       los últimos tres). Con esos, una racha perfecta sacaba 7,3 s
       (simulación de ReglasVive200, a 45 studs/s) y el prompt pide
       bajarla si pasa de 7. Ahora: perfecto 7,0 s, a medias 3,9 s y
       MaxSpeed 3,0 s. Se dejaron iguales los tres primeros porque el
       estirón cae en el tercero.
     - Un anillo abierto con el poder activo sigue sus reglas aunque el
       poder termine antes de confirmarlo (da su turbo, pero no deja nivel).
     - Al terminar el poder vuelve la espera de siempre, contada desde que
       termina el último turbo.
     - GO BEYOND: el servidor mira el atributo EnDuelo de la mulita. En
       pausa publica Vive200Pausa (los segundos que quedaban) y, al
       volver, un Vive200Hasta nuevo. No se puede activar durante GO BEYOND
       (queda guardado, como MaxSpeed).
     - El estirón cuenta los perfectos seguidos en el cliente, no el nivel
       (en el tope el nivel ya no sube).
     - Deformación: se probaron los dos ejes con un estiramiento fuerte. Con
       X la imagen se abre a los costados (se siente como salir disparado),
       con Y la mula se ve más alta. Quedó X.
     - El sonido baja de tono con un AudioPitchShifter justo antes de los
       parlantes (efectos y música juntos), en Bypass fuera del momento.
     - La botellita es de 7 piezas; la herradura es una "U" en la etiqueta.
     - Probado en Studio (Pradera): cinco perfectos seguidos subieron del
       nivel 1 al 5 y la velocidad pasó de 42 a 75. La cámara medida cuadro
       a cuadro: en la tensión se pega unos 3 studs, en el disparo se aleja
       a unos 29 y el campo de visión llega a 105-110; en el estirón del
       tercero, 34 studs.
     - En Studio, a veces el primer toque de E de la herramienta de
       teclado no llegó (el poder quedó guardado; mandando el remoto
       funcionó). Parece cosa de la herramienta, no del juego: anotado
       por si se repite con un teclado de verdad.

160. **Pesos con Johnatan y Vive200**: Johnatan 3/8/12, Vive200 4/10/14,
     MaxSpeed 4/10/12 y Vive200 entra a Fuertes. Para el primero, la
     defensa (gorra + caldero) bajaba al 24 % y los fuertes subían al 23 %:
     casi iguales. Se subió el caldero de adelante de 15 a 17. El primero
     recibe ahora 26 % de defensa, 22 % de fuertes y 16 % de varilla (antes
     26 %, 19 % y 17 %). La prueba de equilibrio (20000 cajas) da fuertes
     1.º 24 %, 4.º 56 % y 8.º 75 %, y sigue pasando.

161. **Vacío y Doom**
     - Seguir la pista: se agregaron a RutaPista `proyectar` (cuánto avanzó
       por la línea central y a qué distancia de costado) y `punto` (lo
       contrario). El Vacío avanza por la línea con el mismo costado; el
       Doom compara costados. Si el Vacío se lanza desde un atajo, ese
       costado se recorta al ancho de la pista (vuelve a la pista).
     - Vacío: avisa solo a los que están en su carril (a menos de su radio
       más 4 studs de costado). A los que ya están fuera, "¡quítate!" los
       confundiría. Las IA lo esquivan con el mismo sistema del peñón.
     - Borrar ataques: el peñón, el bate y la tapa se anotan en una lista
       con "dónde estoy" y "termíname". Al borrarlos se llama a su propio
       fin, que libera el cupo de ataque grande. La varilla se quita de su
       lista. El mazo de Johnatan no se borra (el prompt no lo nombra).
     - El hueco son 4 piezas (centro negro mate, piel ForceField, halo
       morado translúcido y aro dibujado en una SurfaceGui), 2 emisores y una
       estela. Con la piel de Neon parecía una bola morada (captura
       vacio-golpe-antes); con ForceField sola, el morado casi no se veía.
       El rebuzno "al revés" es el rebuzno grave y lento (no hay audio dado
       vuelta).
     - Doom:
       - Salida = 1 stud: el círculo fijo queda a lo más a 12 del centro.
         Con más, ir pegado al muro salvaba sin moverse.
       - Margen por lag: 0,75 studs (solo pega si está claramente adentro).
       - El círculo es un dibujo sobre una placa, no una pieza de Neon: de
         noche, en el Óvalo, el Neon teñía toda la pantalla (captura
         doom-circulo-neon-antes). Fijo: más relleno, borde más grueso y
         late (así no depende solo del color).
       - La IA recibe el centro de la pista y se corre hacia el muro más
         cercano.
       - La sirena se oye entera en todas las pantallas.
       - Las partículas negras no pueden tener contorno: se ponen verdes
         al final de su vida.
       - El GO BEYOND anota cuándo terminó (ControlDuelo.segundosDesdeFin).
     - Nombres: NombresPoderes rellena {nombre} y {NOMBRE} (en mayúsculas,
       con tildes) desde ConfiguracionPoderes. Lo usan las ayudas, los
       carteles de Johnatan, la etiqueta de Vive200 y el velocímetro.

162. **Figura y animación de la mula** (cola_12, Tanda 33)
     - Referencia: mula.js (muestra web en three.js, guardada en
       docs/referencias/mula.js). Se pasó a Luau con piezas de Roblox, no
       se copió: los ejes coinciden (Y arriba, −Z adelante), así que los
       ángulos van con el mismo signo. La imagen adjunta del pedido
       (lamina-mula.png) **no llegó** (solo había un enlace blob: que no
       se puede abrir): todo sale de mula.js.
     - Orejas como en mula.js, ya recortadas (largo × 0,74 ≈ 1,6 studs con
       punta). Las bolas de Roblox son siempre redondas: los ojos son
       cilindros (discos) mirando al costado y las puntas son dos cuñas.
     - Siluetas: cada mula tiene su Silueta (orejas, crin, cola, cabeza,
       cuello, grosor de patas). Parda 45 piezas, Mora 47, Tordilla y Overa
       49 (por las manchas). Pasan de 45, pero la carrera no bajó los FPS
       (ver abajo), así que entran en el margen de 55.
     - Articulaciones: 19 Motor6D por mula (cadera y rodilla ×4, cuello,
       cabeza, quijada, 2 orejas, cola en 2 tramos, 2 pupilas y 2 párpados).
       El cliente mueve su Transform, que no viaja por la red.
       Medido en Studio con 8 figuras (152 juntas): todas con Transform
       58,1-59,0 FPS; las mismas con C0 52,7-53,1; sin mover 59,0-59,7.
       Por eso también **el cuerpo ("Animacion"), el asiento del conductor
       ("Sentado") y el sombrero de la IA pasaron de Weld a Motor6D**:
       mover el C0 del cuerpo en cada cuadro costaba unos 4 FPS (55 contra
       59). El sombrero de un avatar sigue siendo la soldadura de su
       accesorio (es de Roblox) y se mueve con C0.
     - Apoyo en el piso: el cuerpo se pone a la altura justa para que el
       casco más bajo toque el piso; el "vuelo" (las 4 patas en el aire) se
       suma solo en el galope. Sin eso los cascos se hundían o la mula
       flotaba al trote.
     - Decisión 121 (detalle por distancia): a más de DistanciaAnimar no se
       anima; a media distancia (ProporcionMedia 0,4) las patas van un cuadro
       sí y otro no y no se animan cara, orejas, cola ni conductor. Probé
       0,3 y no cambió los FPS (47,0 contra 47,6), así que quedó 0,4.
     - Al pararse en dos patas (ganar), las varas de la carreta atraviesan
       el pecho un momento. Se dejó así: arreglarlo es mover la carreta, y
       el pedido dice no tocarla.
     - FPS (Glaciar, 8 corredores, cámara siguiendo a una IA, misma ventana):
       antes 49,6 de promedio y 41,8 el peor segundo; después 50,4 y 38,8.
       El peor segundo salta entre carreras (en otras dos pruebas
       intermedias dio 35,9 y 35,7 antes del cambio a Motor6D).
     - El menú principal dibuja su propia mula de bloques (MenuPrincipal):
       no se tocó, es otro estilo.
     - Sin probar en vivo: efectos reducidos, la cuenta regresiva con la
       mula anclada (sí en el lobby, que usa la misma rama), un avatar con
       sombrero de accesorio y calidad Baja.
