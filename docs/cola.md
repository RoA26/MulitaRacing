# Cola de prompts

Todos los prompts de la cola, en el orden en que se hacen, con su texto completo.
El orden lo fija `docs/decisiones.md` (157): el prompt del avatar, que llegó por el
chat, va después de cola_14 y antes de cola_16 y cola_17. El de la sala del corral
(cola_19), también del chat, va después de cola_13. (cola_15 no era un prompt:
era un aviso suelto de una herramienta, y se descartó.)

Al terminar la cola, Aatenea sube los cambios con `git push origin trabajo-autonomo`.

## Estado

| # | Prompt | Estado |
|---|---|---|
| cola_01 | Óvalo del Pelero (sexta pista) | ✅ Hecho (Tanda 25) |
| cola_02 | Prompt 28: estilo de recortes, pique, menú y velocímetro | ✅ Hecho (Tanda 26) |
| cola_03 | Bug de la pista de hielo (carromula que queda vertical) | ✅ Hecho (Tanda 27) |
| cola_04 | Cómo se entra a una carrera | ✅ Hecho (Tanda 28) |
| cola_05 | El pique como pasiva | ✅ Hecho (Tanda 29) |
| cola_06 | Dos casillas de poder, MaxSpeed directo y bate volador | ✅ Hecho (Tanda 30) |
| cola_07 | Johnatan y Vive200 | ✅ Hecho (Tanda 31) |
| cola_08 | Vacío y Doom | ✅ Hecho (Tanda 32) |
| cola_09 | Premio del GO BEYOND para todos | ⏳ Pendiente |
| cola_10 | Apuntar los poderes | ⏳ Pendiente |
| cola_11 | Rediseño del HUD de carrera | ⏳ Pendiente |
| cola_12 | Figura y animación de la mula | ✅ Hecho (Tanda 33) |
| cola_13 | El mundo: luz, colores, pista y paisaje | ⏳ Pendiente |
| cola_19 | Pulir la sala del corral (mandado por el chat) | ⏳ Pendiente |
| cola_14 | Los momentos fuertes de la carrera (solo cómo se ven) | ⏳ Pendiente |
| cola_18 | Avatar del jugador que a veces no carga (mandado por el chat) | ⏳ Pendiente |
| cola_16 | Corte con la cara del corredor | ⏳ Pendiente |
| cola_17 | Tiempo detenido | ⏳ Pendiente |

---

## cola_01 — Óvalo del Pelero (sexta pista) (✅ Hecho)

Resumen en `docs/progreso.md`, Tanda 25.

````text
Este es el prompt del Óvalo del Pelero. Con las mismas reglas de siempre. Todo original, sin marcas ni logos reales:
1. Sexta pista: un óvalo ancho de estadio, varias vueltas cortas, rectas largas y curvas muy inclinadas donde se puede ir a fondo. Caben 4 carromulas lado a lado.
2. Hay varias líneas: por abajo es más corto, por arriba se sale más rápido. El rebufo aquí es la clave para adelantar.
3. Caos: barriles, llantas y conos que salen volando al chocarlos, sin trabar a nadie. En la última vuelta se abre un atajo arriesgado con rampa.
4. Ambiente: tribunas con público simple que salta, banderas, luces, pantalla gigante con las posiciones, humo y fuegos artificiales al ganar.
5. Salida lanzada: los 8 arrancan en movimiento, en dos filas, y aceleran con la bandera verde.
6. Agrégala al final de la lista, a la votación y a la copa, sin dañar récords. El control de velocidad no debe castigar las curvas inclinadas. Las IA usan varias líneas.
7. Corre 3 carreras completas, mide los cuadros por segundo y guarda capturas.

Al final, dame un resumen de máximo 15 líneas: qué cambió, qué no probaste y qué necesitas de mí.
````

---

## cola_02 — Prompt 28: estilo de recortes, pique, menú y velocímetro (✅ Hecho)

Resumen en `docs/progreso.md`, Tanda 26.

````text
# Prompt 28: estilo de recortes, pique, menú y velocímetro

Pégalo en Claude Code después de medir cuadros y de los prompts 23, 27 y 25. Si puedes, arrastra también la imagen `lamina-estilo.png`. El prompt se entiende sin ella.

---

Vamos a darle a la interfaz de Mulita Racing su estilo definitivo. Trabaja solo, en la rama `trabajo-autonomo`, sin esperar mi OK y sin hacerme preguntas: si algo no está claro, decide tú y anótalo en `docs/decisiones.md`. Haz un commit por cambio y corre `scripts/comprobar.sh` antes de cada uno. Mantén `docs/progreso.md` al día. No hagas push, no publiques el juego y no te menciones en los commits. Si adjunté una lámina, úsala como guía visual; si no, basta con lo que sigue.

Antes de empezar, lee el código actual del duelo, el menú, el velocímetro y Opciones. Cambia cómo se ven, no cómo funcionan: no toques reglas, tiempos, premios, dificultad ni validaciones del servidor.

## El estilo

- Parece papel recortado y pegado con fuerza: rojo, negro y blanco, todo inclinado entre 2 y 8 grados, con bordes blancos gruesos y sombras negras sólidas.
- Colores: negro `#0B0A0C`, blanco `#FFFFFF`, rojo `#E3061B`, rojo oscuro `#A10014`. El amarillo `#FFD60A` se usa solo para premios y puntos máximos.
- Títulos de letras recortadas: cada letra es su propio TextLabel, con tamaño y giro un poco distintos. Se alternan letras con caja (blanca, roja o negra) y letras sin caja con borde negro grueso (`UIStroke`, `LineJoinMode.Miter`). La mezcla sale de una semilla fija, para que el mismo título se vea siempre igual.
- Fuentes incluidas en Roblox: Oswald en negrita como base y Bangers en algunas letras. Comprueba que las tildes, la Ñ, "¡" y "¿" se vean bien.
- Movimiento: entradas de 0,15 a 0,35 s que se pasan un poco y regresan (`Back`, `Out`). Las letras caen una por una, cada 0,045 s, de grandes a su tamaño. Al caer algo grande hay una sacudida corta de la interfaz, nunca de la cámara.
- Todo original: no copies arte, letras, sonidos ni personajes de otros juegos o series. Sin destellos rápidos de pantalla completa.

## Paso 1: piezas reutilizables

Crea módulos compartidos del cliente para colores, título recortado, etiqueta inclinada, insignia de flecha y transición. Todo lo demás se arma con ellos. Usa tamaños relativos (Scale) y comprueba que se lea en celular horizontal y respete las zonas seguras.

Límites de Roblox que debes tener en cuenta:
- `ClipsDescendants` no recorta bien cuando el marco que recorta está girado. No armes las franjas así.
- `CanvasGroup` gasta memoria de textura y puede salir en blanco si se pasa del límite. Evítalo en pantallas grandes.
- Los cortes en diagonal se pueden hacer con marcos girados que se salen de la pantalla, o con un `UIGradient` cuya transparencia cambia de golpe.
- No dependas de imágenes subidas ni de `EditableImage`. Si algo solo se puede hacer con una imagen, deja una versión sin ella y anótalo en `docs/progreso.md`.

## Paso 2: el pique

Se aplica al poder "¡Pique!" y al evento "GO BEYOND". El jugador sigue manejando durante el duelo, así que la pista no puede quedar tapada más de un instante.

1. **Entrada:** caen 3 franjas inclinadas, una desde arriba, otra desde abajo y otra desde arriba, con 0,12 s entre ellas. Cada una muestra el avatar real de un corredor con su mula, sobre fondo negro, blanco o rojo, con borde blanco y su nombre. Encima cae el título recortado: "¡TRIPLE PIQUE!" con 3 corredores, "¡PIQUE!" con 2, "¡PIQUE CUARTO DE MULA!" con 4 y "GO BEYOND" en el evento. Con 2 corredores usa 2 franjas y con 4 usa 4. En el evento muestra al jugador local y a los 2 que van más cerca.
2. **Tiempo:** la pantalla completa queda tapada como máximo 0,6 s. Luego las franjas se encogen en 0,2 s a una banda arriba, de no más del 18 % del alto. Aprovecha la espera que ya existe antes de la primera flecha. Si no alcanza, acorta la entrada; no atrases las flechas.
3. **Cómo hacer las franjas:** prueba un `ViewportFrame` girado por corredor, con su cámara girada lo mismo en sentido contrario para que el avatar salga derecho. Clona avatar y mula una sola vez, sin scripts, en pose fija, y destrúyelos al terminar.
4. **Duelo:** las flechas van en una cinta negra inclinada con bordes blancos, abajo en el centro. La actual es grande y blanca, con un aro que se cierra y muestra el tiempo que queda. Las siguientes son pequeñas y negras. Si aciertas, se vuelve roja y sale "¡ESO!", "¡DALE!", "¡UEPA!" o "¡BRAVO!". Si fallas, se vuelve gris y sale "¡UY!". No tapes el velocímetro ni los controles de celular.
5. **Marcador:** en la banda de arriba, 8 cuadritos por corredor que se llenan de amarillo. La franja de quien va ganando se ensancha. Usa solo los datos que el servidor ya envía. Si no envía los aciertos de los rivales en vivo, muéstralos al final y no inventes números.
6. **Final:** como la carrera sigue, el resultado sale como un letrero de máximo un tercio de la pantalla, durante 1,5 s, con el ganador en silueta: "¡METIÓ EL PIQUE!", o "¡DEJÓ EL PELERO!" con pelos cayendo si acertó las 8. Debajo, los aciertos y "¡SÚPER TURBO!". En el evento ganan los 3 mejores: muestra a los tres.

## Paso 3: el menú

- A la izquierda, una mancha negra de borde quebrado ocupa casi la mitad de la pantalla. Sobre ella van las opciones que ya existen, grandes, blancas e inclinadas cada una distinto. No agregues ni quites funciones.
- La opción elegida crece, se pone roja y queda sobre un recorte blanco con sombra roja que se desliza de una opción a otra con rebote.
- A la derecha hay un dibujo distinto por opción, hecho con modelos 3D en un solo `ViewportFrame`: el carromula galopando para correr, una copa con orejas de mula, la mula del jugador, y una llanta de carreta para opciones. Al cambiar, el dibujo viejo sale, el nuevo entra desde el lado hacia donde te moviste y el fondo alterna entre rojo y blanco.
- Al entrar a una opción, el título sube en letras recortadas y su lista entra escalonada. "Volver" siempre está visible.
- Entre pantallas pasa una mancha negra que cubre y descubre en unos 0,7 s.
- Debe funcionar con teclado, mando, mouse y toque. Los botones miden por lo menos 44 píxeles en celular.
- El lobby no entra en esta tanda.

## Paso 4: velocímetro, con dos estilos

En Opciones agrega "Velocímetro: Herradura / Tajada". **Herradura es el que viene por defecto.** La elección se guarda con las demás opciones y cambia al momento. Los jugadores que ya tienen datos guardados empiezan con Herradura.

- **Herradura:** abajo a la derecha, una herradura negra con borde blanco y abertura hacia abajo. Tiene 16 segmentos que se llenan con la velocidad: 8 blancos, 4 rojos y 4 amarillos. Lleva una aguja amarilla y la velocidad grande en el centro.
- **Tajada:** abajo a la derecha, un recorte negro inclinado con la velocidad enorme y 14 barras inclinadas encima, cada una más alta: 7 blancas, 3 rojas y 4 amarillas. En turbo el recorte se vuelve rojo.
- En los dos: con turbo la cifra crece un poco y sale una estrella roja detrás. La estamina es una barra inclinada amarilla que se vuelve roja por debajo del 30 %. El poder guardado va en una insignia al lado. Conserva el anillo del galope tal como funciona hoy.
- La velocidad mostrada y su máximo salen de los valores que ya usa el juego. El conjunto ocupa como máximo el 28 % del ancho y no tapa la mula, los botones de celular ni la pista. Revísalo también en primera persona y mirando atrás.

## Paso 5: rendimiento y accesibilidad

- Mide los cuadros por segundo antes y después, en la misma pista y con la misma calidad, durante la carrera y durante un pique. Si en carrera bajan más de 1 cuadro, optimiza antes de seguir.
- Crea los elementos una vez y reutilízalos. Actualiza el velocímetro solo cuando cambie el valor visible. No dejes animaciones corriendo en pantallas ocultas.
- En calidad baja, los avatares de las franjas pasan a ser la foto del jugador, sin `ViewportFrame`.
- Con "Efectos reducidos": sin sacudidas, sin rebotes, sin fondos que giran y sin partículas; los elementos aparecen y desaparecen de forma simple.

## Al terminar

Prueba en Studio una carrera completa con un pique y un evento, el menú completo con teclado y los dos velocímetros. Revisa que no haya errores en la consola. Prueba el tamaño de celular horizontal con el emulador de Studio, si tus herramientas lo permiten.

Escríbeme un resumen corto con: qué quedó hecho, los cuadros por segundo antes y después, qué no pudiste probar y qué necesitas de mí. No digas que algo funciona si no lo probaste. Si puedes, guarda capturas del pique, el menú y los dos velocímetros.




Además, para que el duelo no dañe la carrera:
1. Solo quienes están en el pique ven las franjas grandes. A los demás les entra desde un lado una tarjeta inclinada, en el mismo estilo de recortes, con los avatares y nombres de los que compiten y la palabra "¡PIQUE!". Una raya roja la cruza de golpe, con un sonido corto. Dura 1,5 segundos y sale rápido.
2. Al terminar el pique, los demás ven otra tarjeta igual de corta: "¡[NOMBRE] METIÓ EL PIQUE!", con el avatar del ganador.
3. Las tarjetas van en un borde, ocupan menos del 15 % de la pantalla y no tapan el centro de la pista, las posiciones, el velocímetro ni los botones del celular. Si hay varios piques, salen una tras otra, y las que ya estén viejas se descartan. Con "Efectos reducidos" solo aparecen y desaparecen.
4. Los que compiten llevan una marca pequeña sobre la cabeza durante el pique, para reconocerlos en la pista.
5. Mientras las franjas grandes tapan la pantalla, la ayuda de dirección mantiene la mulita en la pista y nadie en el duelo recibe golpes. Al destaparse, todo vuelve a la normalidad.
6. No inicies un pique justo antes de un salto, una curva cerrada o la meta: espera a un tramo despejado. Si no queda ninguno antes de la meta, no lo inicies y devuelve el poder.
Estos puntos sí pueden cambiar reglas del duelo. Agrega tests.
````

---

## cola_03 — Bug de la pista de hielo (carromula que queda vertical) (✅ Hecho)

Resumen en `docs/progreso.md`, Tanda 27.

````text
Bug en la pista de hielo (mira la captura): al quedar en el aire, la carromula se inclina hasta quedar vertical, con la mula de trompa contra el suelo y la carreta arriba, y se queda trabada en velocidad 0. Con las mismas reglas de siempre:
1. Primero reprodúcelo y dime la causa. Prueba saltos, bordes, choques contra el muro de hielo y golpes de rivales y poderes en el aire. No arregles a ciegas.
2. En el aire, la carromula puede inclinarse un poco según el salto, pero nunca dar la vuelta ni quedar vertical. Debe enderezarse suave y caer sobre las ruedas, mirando hacia la pista.
3. Al aterrizar, se alinea con el suelo, también en rampas y curvas inclinadas, sin rebotes raros ni perder toda la velocidad.
4. Red de seguridad: si queda volcada o trabada más de 1,5 segundos, se endereza sola en el punto seguro más cercano de la pista, sin ganar ventaja. No la actives por estar quieta en la salida, por frenar ni por el efecto de un poder.
5. Aplica lo mismo a las IA y comprueba las 6 pistas, no solo la de hielo.
6. Agrega tests y una captura de un salto antes y después en docs/capturas/.

Al final, dame un resumen de máximo 15 líneas: qué causaba el bug, qué cambió, qué no probaste y qué necesitas de mí.
````

---

## cola_04 — Cómo se entra a una carrera (✅ Hecho)

Resumen en `docs/progreso.md`, Tanda 28.

````text
Vamos a cambiar cómo se entra a una carrera en Mulita Racing. Trabaja solo, en la rama trabajo-autonomo, sin esperar mi OK y sin hacerme preguntas: si algo no está claro, decide tú y anótalo en docs/decisiones.md. Haz un commit por paso y corre scripts/comprobar.sh antes de cada uno. Mantén docs/progreso.md al día. No hagas push, no publiques el juego y no te menciones en los commits. Si hay cambios sin commit, revisa qué son antes de empezar y no los pierdas.

EL PROBLEMA: hoy entro al juego y a los 15 segundos ya estoy corriendo, sin haberlo pedido. No alcanzo a usar el menú.

LA CAUSA (compruébala en el código): Partida.esperarEnLobby arranca la cuenta con 1 jugador presente, y Partida.prepararLargada y entrarEnCuenta meten a todos los de ServicioSala.presentes(). "Listo" solo acorta la cuenta; no significa "quiero correr".

LO QUE QUIERO:
1. Entro al juego y veo el menú. Me quedo ahí el tiempo que quiera.
2. Elijo IR A LA PISTA y llego al lobby.
3. En el lobby voto el mapa y digo "¡ME APUNTO!" o "ESTA NO".
4. Solo corre quien se apuntó. Si nadie se apunta, no hay carrera ni cuenta.
5. Al terminar la carrera vuelvo al lobby, y para la siguiente me tengo que apuntar otra vez.

NO CAMBIES: manejo, poderes, duelos, pistas, premios ni velocímetro. El panel de posición, vuelta y tiempo y el contador de monedas se rediseñan en otra tanda.

PASO 1. Apuntarse (servidor)
- Un atributo de jugador escrito solo por el servidor, por ejemplo "Respuesta": "Va", "NoVa" o vacío. Reemplaza a "Listo". Llega por el remoto AccionSala, con las mismas revisiones de hoy. Otro atributo dice si está en el menú o en el lobby.
- ServicioSala.apuntados() devuelve a los presentes con "Va". Úsalo en la cuenta, en prepararLargada, en entrarEnCuenta y en CantidadIA. Quien está en el menú, en la práctica o dijo "ESTA NO" nunca entra a una carrera.
- La cuenta empieza cuando se apunta el primero y dura 20 s. Baja a 3 s solo si todos los que están en el lobby ya respondieron y los que van ya votaron mapa. Quien está en el menú no cuenta como pendiente. Si todos se retiran, la cuenta se cancela. Conserva lo que hoy pasa con la sala llena.
- Me puedo retirar o cambiar el voto hasta que empiece el 3, 2, 1.
- Los votos de mapa y de modo cuentan solo si son de personas apuntadas. Hoy ServicioCopa.contarVotos cuenta a todo el servidor.
- Al largar se borran las respuestas y votos de quienes corren. Si hay más de 8 apuntados, los que no cupieron siguen apuntados para la siguiente.
- Mientras otros corren, quien está en el lobby puede apuntarse y votar para la próxima. Hoy el servidor solo acepta eso en la fase Lobby.
- Copa: apuntarse vale para sus 4 carreras, y entre una y otra se puede salir. Si ya no queda nadie apuntado, la copa se cancela: hoy cancelarSiVacia solo mira si el servidor está vacío, y se quedaría trabada.
- "Revancha" en los resultados equivale a votar esa pista y apuntarse.
- Pon los tiempos en ConfiguracionCarrera y las cuentas en ReglasSala, con pruebas: nadie apuntado, uno solo, uno que se retira, todos responden, más de 8, y copa abandonada.

PASO 2. El menú al entrar
- MenuPrincipal se abre solo cuando el juego carga, sin que se vea antes el corral ni un salto de cámara. Mientras está abierto, mi mula no se mueve.
- Opciones del menú: IR A LA PISTA, MI MULA, TIENDA, MISIONES y OPCIONES. CORRER y COPA salen del menú, porque carrera o copa se vota en el lobby. TIENDA y MISIONES abren los paneles que ya existen. Reutiliza los dibujos 3D: la carreta para IR A LA PISTA y la copa para MISIONES; haz uno sencillo para TIENDA.
- Desde el lobby se vuelve al menú con el botón MENÚ, la tecla M o Select. Si estaba apuntado, al volver al menú me retiro y sale un aviso corto.
- El menú debe abrir también cuando otros están corriendo y yo no. Hoy el menú, la tienda, las misiones, el selector de mula y la sala dependen de la fase Lobby: cámbialo a "no estoy corriendo". Que empiece una carrera ajena no debe cerrarme nada.
- La práctica de la primera vez hoy arranca sola a los pocos segundos y quedaría escondida detrás del menú. Haz que empiece la primera vez que elija IR A LA PISTA, y que al terminarla o saltarla quede en el lobby.

PASO 3. El lobby
- El lugar es el corral que ya existe: puedo mover mi mula mientras espero. No construyas otro mapa.
- La pantalla usa el estilo de recortes ya hecho (EstiloRecortes, TituloRecortado, EtiquetaInclinada): rojo, negro y blanco, todo inclinado. Reemplaza el panel gris de SalaEspera y el selector de mulas de la izquierda, que ya está en MI MULA.
- Arriba, un título según el momento: "¿QUIÉN SE APUNTA?", "ARRANCA EN 12" o "CARRERA EN CURSO".
- Mapas: una tarjeta por pista con su nombre, un dibujo o color propio y las fotos de quienes votaron por ella. La que va ganando se nota sin leer. Las 6 deben caber en celular horizontal.
- Modo: CARRERA o COPA, más pequeño que los mapas.
- Dos botones grandes: "¡ME APUNTO!" en rojo y "ESTA NO" en negro. Cuando ya me apunté, el primero dice "¡VAS!" y el otro "ME SALGO".
- Lista de corredores: foto y nombre de cada persona, con "VA", "NO VA" o "PENSANDO", y cuántas mulas IA llenan los puestos. Conserva "Invitar amigos".
- Con una copa en curso, la tabla de la copa va en el lugar de los mapas.
- Nada tapa el centro de la pantalla: tengo que ver mi mula. Pon un botón para esconder y mostrar la votación; al esconderla quedan la cuenta y mi respuesta.
- Si dije "ESTA NO" o llegué tarde, me quedo en el corral. Hoy la cámara se va sola con el primero: que eso pase solo si toco "VER LA CARRERA", con un botón para volver. Cambia también TransparenciaCamara, que repite esa regla.
- La pantalla de resultados sale solo a quienes corrieron o estaban mirando, no a quien está en el menú o en el lobby.
- Teclado, mouse, mando y toque. Botones de mínimo 44 píxeles en celular. Con "Efectos reducidos", sin sacudidas ni rebotes.

PASO 4. Quitar Opciones de la carrera
- Quita el botón "Opciones" de arriba a la derecha y su panel. Todo queda en el menú, en OPCIONES.
- Pasa allá las dos filas que solo estaban en ese panel: "Cuadros por segundo" y "Práctica: repetir". Si activo los cuadros por segundo, el número sigue visible en carrera, pequeño.
- En carrera siguen sirviendo la tecla T y el botón VISTA.

PASO 5. Corredores IA con personaje de Roblox
- Hoy ConductorMulita.conductorSimple arma a las IA con bloques. Cámbialo por personajes R15 de Roblox, armados con HumanoidDescription y Players:CreateHumanoidModelFromDescriptionAsync. La versión sin "Async" está obsoleta: cámbiala también donde se arma el avatar del jugador.
- Haz 8 personajes fijos, uno por nombre de ConfiguracionIA.Nombres (Pocha, Rulo, Chispa, Canela, Tero, Bataraz, Ñata y Pampa). Cada uno con su color, pelo o sombrero, camisa y pantalón. Deben reconocerse desde atrás, que es como se ven al correr.
- Usa solo artículos del catálogo creados por la cuenta Roblox. No inventes números de artículo: búscalos con AvatarEditorService:SearchCatalogAsync o en el catálogo, y comprueba cada uno en Studio (nombre, tipo, creador y que cargue). Guarda la lista en un módulo de configuración con el nombre de cada artículo.
- No uses avatares de usuarios reales, ni personajes de series o de otros juegos.
- Arma los 8 una sola vez al iniciar el servidor, en segundo plano, y clónalos en cada carrera. Pásalos por la misma preparación que el avatar del jugador (escala, sin peso, sin choque, atributo "Avatar") para que ConductoresSentados los siente. Si uno no carga, usa el conductor de bloques: la carrera nunca espera por esto.
- Pesan más que los bloques. Mide los cuadros por segundo con 7 IA antes y después, en la misma pista y calidad. Si bajan más de 2, quita accesorios primero; si no alcanza, usa los bloques solo en calidad Baja o de lejos.
- El público del Óvalo se queda como está.

PASO 6. Probar en Studio
Antes de probar visuales, toma una captura. Si Studio no dibuja, sigue con lo que se pueda comprobar por datos y dímelo claramente en el resumen.
1. Entrar y no tocar nada por 2 minutos: sigo en el menú y no empieza ninguna carrera.
2. IR A LA PISTA y no responder por 1 minuto: no hay cuenta.
3. Votar, apuntarme y correr. Volver al lobby y comprobar que no arranca otra sola.
4. Apuntarme y retirarme antes del 3, 2, 1: la cuenta se cancela.
5. Decir "ESTA NO", abrir el menú y volver.
6. Una copa: salirme después de la primera carrera y comprobar que después se puede votar otra vez.
7. Con StudioTestService, 2 jugadores: uno corre y el otro se queda en el menú, luego en el lobby, mira la carrera, vuelve y se apunta a la siguiente. Al que está en el menú no se le abre ni se le cierra nada.
8. Entrar con una cuenta sin práctica hecha.
9. El lobby y el menú en tamaño de celular horizontal, si tus herramientas lo permiten.
Revisa la consola en todas. Actualiza docs/prueba-con-amigos.md con la nueva forma de entrar.

AL TERMINAR: guarda capturas del menú, el lobby y la parrilla con los 8 personajes en docs/capturas/32/. Dame un resumen de máximo 15 líneas: qué quedó hecho, cuadros por segundo antes y después, qué no probaste y qué necesitas de mí. No digas que algo funciona si no lo probaste.

Si no alcanzas todo, este es el orden de importancia: pasos 1, 2, 4, 3 y 5. No dejes un paso a medias.
````

---

## cola_05 — El pique como pasiva (✅ Hecho)

Resumen en `docs/progreso.md`, Tanda 29.

````text
El pique deja de ser un duelo que frena a todos. Ahora es una pasiva: se carga galopando y, al llenarse, puedes galopar el doble de seguido. Trabaja solo, en la rama trabajo-autonomo, sin esperar mi OK: si algo no está claro, decide tú y anótalo en docs/decisiones.md. Un commit por paso y scripts/comprobar.sh antes de cada uno. No hagas push ni te menciones en los commits. Los números van en configuración y el servidor decide todo.

ANTES DE EMPEZAR: lee ControlGalope, ReglasEstamina, ReglasGalope, GalopeCliente, ControlDuelo, ReglasDuelo, DueloCliente, ControlPoderes, ServicioPractica, PracticaCliente y Velocimetro. Toma una captura. Si Studio no dibuja, haz la lógica, dímelo y no des por bueno lo que se ve.

PASO 1. La carga (servidor)
- Cada corredor tiene una carga de 0 a 100. Galope perfecto: +25. Débil: +12. Perdido: no suma ni resta.
- Al llegar a 100 se activa sola, sin apretar nada: "¡METIÓ EL PIQUE!". Dura 12 s. Mientras está activa no se carga; al terminar vuelve a 0 y empieza otra vez.
- No se pierde por golpes, caídas ni por reaparecer. Empieza en 0 en cada carrera y se borra al terminar.
- La cuenta va en un módulo ReglasPique, sin nada de Roblox y con pruebas. La lleva ControlGalope, porque ahí el servidor ya decide si el galope fue perfecto o débil.
- Publica en la mulita PiqueCarga (0 a 100) y PiqueHasta. Si la mulita se crea de nuevo en plena carrera, vuelve a ponerlos.

PASO 2. El galope vuelve en la mitad del tiempo
- OJO: bajar solo EsperaEntreGalopes casi no se notaría, porque hoy lo que más demora es recuperar la estamina (35 de costo a 12 por segundo son unos 3 s, contra 1,5 s de espera). Con el pique activo, la espera baja a la mitad Y la estamina se recarga al doble. Así el tiempo real entre un galope y otro queda en la mitad.
- La espera que ya estaba corriendo cuando se activa también se acorta a la mitad.
- No cambies la fuerza ni la duración del turbo, ni la ventana de acierto, ni el anillo.
- El cliente y las IA leen Estamina y EsperaHasta: comprueba que con eso baste para que abran el anillo antes. Las IA cargan y usan el pique igual que una persona.

PASO 3. Quitar el pique viejo
- "¡Pique!" sale de las cajas de poder, con sus pesos, su ayuda, su duelo entre 4, la espera del tramo despejado y todo lo que quede sin uso. Ningún poder vuelve a poner la carrera en cámara lenta.
- GO BEYOND se queda: una vez por carrera, con sus franjas, sus flechas y sus premios de hoy. Conserva lo que use de ReglasDuelo, ConfiguracionDuelo y DueloCliente.
- GO BEYOND tampoco frena más la carrera: se responde corriendo a velocidad normal. Pon ese factor en la configuración, en 1 (hoy es 0,35), para poder volver atrás. Revisa todo lo que lee LentoHasta y la validación de velocidad, que hoy lo usa para no castigar durante un duelo.
- Como ahora se corre rápido durante las flechas, las franjas ya no tapan la pantalla: entran directo a la banda de arriba en menos de 0,3 s. Se sigue pudiendo manejar, y la ayuda suave de dirección sigue cuando no tocas las teclas de manejo.
- Mide en las 6 pistas cuántas caídas y choques hay durante GO BEYOND. Si son más del doble que en un rato normal, sube la ayuda de dirección; si no alcanza, usa un factor de 0,8 y dímelo.
- Práctica: el paso del duelo de flechas ahora enseña GO BEYOND. Agrega una frase en el paso del galope: "Cada galope carga el pique".
- Misiones: "Gana un duelo" pasa a "Mete el pique" y "Gana 3 duelos" a "Mete el pique 5 veces". Conserva sus identificadores guardados para no romper los datos de nadie.

PASO 4. Lo que se ve
- Al activarse: letrero recortado "¡METIÓ EL PIQUE!" en el tercio de arriba, 1,2 s, con un golpe de sonido y un empujón corto de cámara. Si los galopes que lo cargaron fueron todos perfectos, dice "¡DEJÓ EL PELERO!" con pelos volando. El beneficio es el mismo.
- Mientras dura: chispas rojas en los cascos y la crin de la mula hacia atrás. En los últimos 2 s las chispas se apagan de a poco, para avisar.
- Los demás ven las chispas y un "¡PIQUE!" pequeño sobre esa mula durante 1,2 s. Nada de carteles en la pantalla de otros.
- La carga: una fila de 4 segmentos inclinados junto a la barra amarilla, blancos al cargarse y rojos con el pique activo, vaciándose. Hazla sencilla, con EstiloRecortes: el diseño final va en el prompt de la interfaz de carrera.
- Un solo emisor de partículas por mula. Con "Efectos reducidos": letrero sin sacudida, sin pelos y pocas chispas. Nada se frena ni se pone en cámara lenta.

PRUEBAS: cargar con perfectos, débiles y mezcla; perdido no suma; se activa una sola vez al pasar de 100; no carga mientras está activo; vuelve a 0; reaparecer con carga y con pique activo; estamina y espera a la mitad; fin de carrera.

AL TERMINAR: una carrera completa en 3 pistas con 7 IA. Dime cuántos piques metió cada una, el tiempo real entre galopes con y sin pique, y la duración de la carrera antes y después. La idea es 2 o 3 piques por carrera para quien galopa bien: si salen más de 4 o menos de 1, ajusta la carga. Mide cuadros por segundo antes y después. Resumen de máximo 15 líneas: qué cambió, qué no probaste y qué necesitas de mí.
````

---

## cola_06 — Dos casillas de poder, MaxSpeed directo y bate volador (✅ Hecho)

Resumen en `docs/progreso.md`, Tanda 30.

````text
Vamos a cambiar cómo se llevan los poderes y a rehacer dos. Trabaja solo, en la rama trabajo-autonomo, sin esperar mi OK: si algo no está claro, decide tú y anótalo en docs/decisiones.md. Un commit por cambio y scripts/comprobar.sh antes de cada uno. No hagas push ni te menciones en los commits. Los números van en los módulos de configuración y el servidor decide todo.

ANTES DE EMPEZAR: comprueba que el pique ya es una pasiva que se carga con galopes (prompt 39) y no un poder de las cajas. Si no lo es, detente y dímelo. Lee ControlPoderes, ReglasPoderes, ConfiguracionPoderes, InterfazPoder, EfectosPoderes, ControlTripleAcierto y ServicioPractica. Toma una captura con screen_capture. Si Studio no dibuja, haz la lógica, dímelo y no des por bueno nada de lo que se ve.

PASO 1. Dos poderes y tecla Q
- Cada corredor lleva hasta 2 poderes: el activo y el de reserva. E usa el activo. Q los intercambia.
- Primera caja: va al activo. Segunda: va a la reserva y nunca repite el que ya llevas. Con las dos casillas llenas, la caja se rompe y no da nada, como hoy.
- Al gastar el activo, la reserva pasa sola a activa. La varilla se gasta con su última carga, y sus cargas viajan con ella al intercambiar.
- El atributo "Poder" (y "Cargas") de la mulita sigue siendo el activo, porque otros scripts lo leen. Agrega "PoderReserva" y "CargasReserva". Límpialos donde hoy se limpia "Poder", y vuelve a ponerlos si la mulita se crea de nuevo en plena carrera.
- Pedido nuevo CambiarPoder, creado igual que UsarPoder y con su límite en ConfiguracionRed (ráfaga 4, 3 por segundo). El cliente solo pide: el servidor intercambia.
- Teclas: Q en teclado (en ConfiguracionControles.Teclas), B en el mando y un botón CAMBIAR junto a PODER en el celular, que solo se ve si tienes dos poderes. B ya se usa para volver en el menú: comprueba que no choquen.
- Durante la persecución del batazo, E sigue siendo esquivar y Q no estorba.
- Pantalla: al lado de la insignia del poder pon una segunda casilla más pequeña y apagada con la reserva y la letra Q. Al cambiar, las dos se cruzan en 0,15 s. Hazlo sencillo con las piezas de EstiloRecortes: el diseño final de esa zona va en otro prompt.
- IA: también llevan dos. Usan el activo como hoy y cambian solo si el activo no se puede usar ahora (por ejemplo, un batazo yendo primero).
- Equilibrio: con dos casillas habría el doble de golpes. Si ya llevas un poder de la lista Fuertes, en la siguiente caja los fuertes pesan la mitad. Conserva el máximo de 3 ataques grandes a la vez y la protección tras un golpe.

PASO 2. MaxSpeed, turbo directo
- Quita las tres pruebas de la aguja. Al apretar E, turbo inmediato: +45 studs/s por 3 s, con ControlGalope.darTurbo. Se nota más que un galope perfecto (+30 por 1,5 s), pero menos que el súper turbo.
- Durante GO BEYOND queda guardado, para no perder el turbo respondiendo flechas.
- Diseño: una lata original, sin copiar ninguna marca real. Cuerpo de cilindro negro mate con una banda amarilla en diagonal y un rayo blanco, borde y tapa plateados, y la anilla. Mide 1,2 de alto por 0,7 de ancho, en máximo 8 piezas.
- Secuencia: la lata aparece en la mano del conductor, la destapa (0,25 s, con un "¡tss!" de gotitas), sale el turbo y la lata vacía vuela hacia atrás girando y rebota una vez. El turbo empieza al apretar: la animación nunca lo atrasa. Durante el turbo salen dos líneas amarillas de las ruedas y un cono de viento blanco adelante.
- VozMaxSpeed pasa de tres audios a uno, que suena al destapar. Si está en 0, no suena nada.
- Borra lo que quede sin uso: ControlTripleAcierto, ReglasTripleAcierto, TripleAciertoCliente, sus pruebas, sus avisos y su configuración. ControlDuelo y ServicioPractica lo usan: arréglalos. En la práctica, el último paso (el de las tres pruebas) pasa a ser "cambia de poder con Q". Corrige también la ayuda de MaxSpeed.

PASO 3. Batazo: ahora el bate vuela solo
- Quita el muñeco de madera. Sale un bate volador que persigue al rival de adelante. Conserva las reglas: alcance, tiempo máximo, máximo de ataques, tres avisos y la forma de esquivar con E en el tercero.
- Movimiento: sale de tu mano, da vueltas sobre sí mismo como un búmeran (3 por segundo) y deja una estela corta. Al alcanzar al rival gira a su alrededor a 5 studs: pasa una vez "¡FIU!", pasa otra vez "¡FIU!", se frena un instante echándose para atrás y pega "¡PLONK!". Los tres momentos caen en los tiempos que ya existen, para que se pueda aprender el ritmo.
- Si lo esquivas, el bate pasa de largo, se clava en el piso temblando y desaparece.
- Diseño, para que se reconozca como bate y no como un palo café. Largo total 5 studs:
  - perilla: cilindro de 0,7 de diámetro por 0,25;
  - mango: cilindro de 0,4 por 1,5, forrado de cinta negra con dos anillos blancos;
  - cuello: tres cilindros que engordan de 0,5 a 0,7 y a 0,9, de 0,4 cada uno;
  - barril: cilindro de 1,15 por 1,8 con la punta redondeada;
  - madera clara y cálida, dos bandas rojas en el barril y dos ojos enojados blancos con ceja negra. Es un bate con carácter: abre los ojos justo antes de pegar.
- Máximo 14 piezas, sin choque, movido por el servidor como hoy. Comprueba que a 60 studs todavía parezca un bate.
- Cambia las ayudas y los comentarios que hablan del muñeco.

PRUEBAS: casillas (primera caja, segunda, llena, gastar, intercambiar con cargas, no repetir) y el peso reducido de los fuertes. Actualiza PruebaPoder para poder poner también la reserva, por ejemplo "Batazo,Varilla".

AL TERMINAR: corre una carrera completa en 2 pistas con 7 IA. Graba el bate y la lata de lado y desde la cámara de carrera, míralos y corrige al menos dos veces. Mide cuadros por segundo antes y después en la misma pista y calidad. Dame un resumen de máximo 15 líneas: qué cambió, qué no probaste y qué necesitas de mí.
````

---

## cola_07 — Johnatan y Vive200 (✅ Hecho)

Resumen en `docs/progreso.md`, Tanda 31.

````text
Dos poderes más. Mismas reglas del prompt anterior: rama trabajo-autonomo, sin esperar mi OK, un commit por cambio, scripts/comprobar.sh antes de cada uno, sin push y sin mencionarte. Captura antes de empezar: si Studio no dibuja, haz la lógica, dímelo y no des por bueno lo que se ve.

PASO 1. El Martillo del Trueno ahora es "Johnatan"
Reemplaza al martillo actual: ya no golpea alrededor tuyo.
- E lo lanza teledirigido al rival que va justo adelante; si vas primero, al más cercano detrás. Alcance 220 studs. Sin nadie al alcance, no se gasta.
- Vuela girando a 130 studs/s o a 40 más que su objetivo, lo que sea mayor, y llega siempre (máximo 4 s; si no, se deshace). Si el objetivo cae o termina la carrera, también se deshace.
- Al llegar NO pega: queda flotando a 8 studs sobre el rival, marcándolo, y empieza la cuenta de 3 segundos.
- La cuenta: círculo amarillo en el piso que sigue al rival, un trueno más agudo cada segundo y 3, 2, 1 en letras recortadas. Los demás ven el martillo y el círculo. Al rival le sale además el cartel "¡JOHNATAN TE ENCONTRÓ! ¡GALOPA!".
- A los 3 segundos cae el rayo y lo tumba. Usa los números del golpe del martillo actual (Arriba 50, Frenado 0,6, SinControl 0,8). Solo a él.
- Cómo salvarse: si en ese instante tiene un turbo de +30 o más (galope perfecto, MaxSpeed, súper turbo), el rayo cae detrás y sale "¡SE LE ESCAPÓ A JOHNATAN!". La velocidad permanente de otros eventos no cuenta. La gorra y el caldero lo bloquean como siempre. Con lag, acepta un turbo que empezó hasta 0,15 s después.
- Las IA intentan galopar para escapar: 20 % fácil, 45 % normal, 65 % difícil.
- Nadie puede tener dos Johnatan encima. Cuenta como ataque grande.
- Diseño original: un mazo de herrero de pueblo, no el martillo de ninguna película. Cabeza de hierro negro de 3,2 x 2 x 2 con bordes dorados y una herradura en relieve en cada cara, mango de madera torcida con cuerda roja y una cola de mula en la punta. Chispas amarillas al volar. Máximo 12 piezas.
- El rayo: 5 a 7 tramos en zigzag, blanco por dentro y amarillo por fuera, que baja en 0,08 s y se apaga en 0,3 s, con una mancha oscura en el piso por 2 s. Ilumina solo cerca: sin destello de pantalla completa.
- Cambia nombre, ayuda, sonidos y textos. Que no quede "Martillo del Trueno" a la vista.

PASO 2. Vive200, poder nuevo
La idea: durante unos segundos vives del galope, y cada galope perfecto te lleva más rápido.
- Dura 6 s. Mientras dura: el galope no gasta estamina, no tiene espera, y se puede abrir otro anillo sin que termine el turbo anterior. El primer anillo se abre solo al activarlo y, tras cada toque o cada anillo perdido, se abre el siguiente: solo hay que marcar el ritmo. Que lo abra el cliente mandando IniciarGalope, como hoy: si lo abriera el servidor, el lag correría el momento perfecto.
- El anillo y su ventana de acierto son los de siempre (1 s, más o menos 0,1). No cambies cómo se dibuja: su diseño va en otro prompt.
- Cada perfecto seguido sube un nivel. Turbo: +30, +38, +48, +54, +60 y +66, que es el tope. Cada uno dura 1,5 s.
- Si sale débil o lo pierdes, vuelves al nivel 0, pero el poder sigue y puedes empezar otra racha. Un galope débil nunca te baja un turbo más fuerte que ya tengas.
- El servidor mide todo, como hoy. OJO: el cliente revisa estamina, turbo y espera antes de abrir el anillo, y el servidor también; las dos partes deben aceptar Vive200. Publica Vive200Hasta y Vive200Nivel en la mulita.
- GO BEYOND no te lo hace perder: pausa el poder y sigue al terminar. No se activa durante GO BEYOND. Revisa que la validación de velocidad acepte los turbos.
- Cada galope de Vive200 carga el pique solo la mitad de lo normal, para que no lo llene de una.
- Las IA lo usan con su probabilidad normal de galope perfecto.

Lo que se siente (solo en la pantalla de quien lo usa). La referencia es la sensación de Flashpoint, el juego de velocistas de Roblox: la cámara se queda atrás cuando arrancas, la vista se abre y por un instante el mundo parece detenido. Logra esa sensación con números propios; no copies rayos, trajes ni efectos de ese juego.
- Cada galope perfecto tiene dos tiempos:
  1. TENSIÓN, 0,2 s: el mundo parece detenerse. La cámara se pega a la mula (de 18 a 14 studs), el campo de visión se cierra 8 grados, los colores se apagan un poco y el sonido baja de tono.
  2. DISPARO, 0,15 s de ida y 0,6 s de regreso: la mula sale y la cámara se queda atrás (hasta 24 studs), el campo de visión se abre de golpe 20 grados, vuelven color y sonido, y la imagen se deforma: se estira un 12 % hacia el frente y se recupera con un pequeño rebote.
- NO frenes el juego ni a la mula: el instante detenido es una ilusión, los demás corren normal.
- Al tercero seguido, ESTIRÓN: lo mismo, más grande. Cámara hasta 30 studs, campo de visión hasta 110 y deformación del 25 % que tarda 0,9 s en volver, con líneas de velocidad que salen del centro hacia los bordes. Se repite cada tres (nivel 3, 6...), no en cada galope, para no marear.
- Entre galopes, cada nivel deja la cámara 1 stud más atrás y el campo 3 grados más abierto, sin pasar de 100. En curvas, la cámara se inclina hacia adentro hasta 6 grados.
- En primera persona: solo campo de visión (máximo 100) y deformación, todo a la mitad. La cámara no se aleja de los ojos.
- La deformación se hace en CamaraMulita, al final: CFrame.fromMatrix con el eje X o el eje Y de la cámara multiplicado por un número. Prueba cuál de los dos ejes se siente como "estirarse hacia adelante" y quédate con ese. Es un truco conocido, no una función oficial, y quien lo publicó advierte que puede fallar: calcúlalo siempre sobre la cámara limpia de ese cuadro, nunca sobre una ya deformada, úsalo solo en esos instantes, y pon un interruptor en la configuración. Si da problemas, la cámara que se aleja y el campo de visión solos ya dan casi todo el efecto.
- El campo de visión de hoy se suaviza lento (SuavizadoCampoVision 4) y se comería el golpe: usa una curva propia para estos instantes.
- La cámara alejada sigue respetando muros y la mirada atrás. Nunca pierdas de vista a la mula.
- Pique activo ("¡METIÓ EL PIQUE!"): cada galope perfecto lleva una versión al 40 %, sin deformación.
- Con "Efectos reducidos" no hay frenada, ni estirón, ni alejamiento, ni cambio de color: solo un aro que crece y el número del nivel. Respeta la opción de movimiento de cámara.
- Diseño del poder: una botellita original de vidrio verde con tapón de corcho y una herradura pintada, sin parecerse a ninguna bebida real. Al activarlo, la crin y la cola de la mula sacan chispas verdes que crecen con el nivel; del nivel 3 en adelante deja la estela arcoíris que ya existe. Máximo 8 piezas.

PASO 3. Cuándo salen (pesos adelante / medio / atrás)
- Johnatan 3 / 8 / 12 (los del martillo). Vive200 4 / 10 / 14. MaxSpeed baja a 4 / 10 / 12 porque ahora es más simple.
- Agrega Vive200 a Fuertes. Si las pruebas de equilibrio cambian, ajusta los pesos para que el primero siga recibiendo sobre todo defensa y anota los porcentajes nuevos.

PRUEBAS: niveles de Vive200 (racha, fallo, tope, final del tiempo en plena racha, GO BEYOND en la mitad) y Johnatan (cuenta, escape, gorra, caldero, objetivo que cae).

AL TERMINAR: una carrera completa en 2 pistas. Compara cuánto se gana con un Vive200 perfecto, uno a medias y un MaxSpeed; si el perfecto saca más de 7 segundos, bájalo. Graba los dos poderes, mira y corrige al menos dos veces. En Vive200 revisa cuadro por cuadro: ¿se nota el instante detenido?, ¿la cámara se queda atrás?, ¿el tercero se siente mucho más que el primero? Cuadros por segundo antes y después. Resumen de máximo 15 líneas: qué cambió, qué no probaste y qué necesitas de mí.
````

---

## cola_08 — Vacío y Doom (✅ Hecho)

Resumen en `docs/progreso.md`, Tanda 32.

````text
Los dos poderes más raros y más grandes. Mismas reglas de los prompts anteriores: rama trabajo-autonomo, sin esperar mi OK, un commit por cambio, scripts/comprobar.sh antes de cada uno, sin push y sin mencionarte. Captura antes de empezar: si Studio no dibuja, haz la lógica, dímelo y no des por bueno lo que se ve.

PASO 1. Vacío
La idea: una esfera morada que avanza por la pista y borra lo que encuentra.
- Al usarlo carga 0,6 s delante de la mula y sale hacia adelante. Sigue la curva de la pista, siempre a la misma distancia del centro desde la que la lanzaste: así se apunta. Reutiliza cómo sigue la pista el peñón, sin su desvío hacia los rivales.
- Mide 12 studs (la pista mide 40): se esquiva cambiando de lado. Va a 110 studs/s, o a 40 más que tú, lo que sea mayor. Dura 3,5 s o hasta chocar con un muro o caer a un hueco.
- NO se detiene al tocar a alguien: atraviesa a todos. A cada rival le pega una vez: queda flotando y girando 0,8 s y pierde el 70 % de su velocidad. Mantén Arriba bajo (25) para que flote, no que salga volando.
- También borra varillas, peñones, tapas y bates que toque. Al borrar un ataque, avísale a ese ataque que terminó, para que no quede ocupando uno de los 3 cupos.
- A los rivales que tiene delante, a menos de 90 studs, les avisa con un zumbido y "¡VACÍO! ¡QUÍTATE DEL MEDIO!". La gorra y el caldero protegen. Cuenta como ataque grande. IA: esquivan 25 %, 50 % y 70 %, con el mismo sistema que usan para el peñón.
- Diseño original: que no se parezca a la técnica de ningún anime. Nada de una esfera roja y otra azul que se unen, ni gestos de manos. Es un hueco: centro negro mate sin brillo, una piel morada #7A2BFF que late alrededor, un aro fino blanco inclinado que gira y pedacitos de la pista (piedras, pasto, estrellas) que caen hacia adentro. La mula lo suelta con un rebuzno que suena al revés.
- Donde pasa queda una raya morada oscura que se borra en 1 s. A quien golpea se le ve la silueta morada por un instante.
- Máximo 10 piezas y 2 emisores de partículas.

PASO 2. Doom
La idea: rayos láser verdes caen del cielo sobre TODOS los rivales. Es muy raro, y se puede esquivar.
- Aviso de 2 s: el cielo se pone un poco verde, suena una sirena grave y sale "DOOM" en letras recortadas verdes y negras, arriba y sin tapar la pista. Cada rival ve un círculo verde de 7 studs de radio bajo su mula.
- Durante 1,2 s el círculo lo sigue. Luego se FIJA en su carril: avanza con él por la pista, pero ya no se mueve de lado, y se vuelve más brillante. Quedan 0,8 s para salirse.
- Al caer el láser, el servidor compara el carril: si el rival está a menos de 7 studs de lado del punto fijado, le pega. Usa la distancia a la línea central de la pista, no la posición en el mundo, para que funcione en curvas. Los carriles van de borde a borde: si el fijado queda pegado al muro, corre el círculo hacia adentro para que siempre haya por dónde salir. Con lag, la duda favorece a quien esquiva.
- Golpe: Arriba 25, Frenado 0,55, SinControl 0,6. Es más suave que Johnatan porque les cae a todos. Quien lo esquiva ve "¡POR UN PELO!".
- No le pega a quien lo usa, a quien esté en el aire por otro golpe, ni a quien tenga gorra o caldero. IA: esquivan 25 %, 50 % y 70 %.
- Reglas para que sea especial: máximo un Doom por carrera en total. Si ya salió uno, o alguien lo lleva guardado, las cajas dan otro poder. Si quien lo llevaba se va sin usarlo, puede volver a salir. No se puede usar durante GO BEYOND, en los 5 s siguientes ni con otro Doom cayendo: queda guardado. Cuenta como un solo ataque grande.
- Diseño: un haz vertical verde #39FF14 con centro casi blanco, de 3 studs de ancho, y partículas negras que suben en espiral a su alrededor, con contorno verde para que se vean de noche. Baja en 0,1 s, se queda 0,35 s y se cierra. En el piso deja un aro quemado con brasas negras por 2 s. El resplandor llega solo a unos 20 studs: sin destello de pantalla completa.
- Reutiliza los haces: con 8 corredores son 7 a la vez. Máximo 4 piezas y 1 emisor por haz. En calidad Baja, la mitad de partículas y sin luz.

PASO 3. Ajustes de los dos
- Pesos adelante / medio / atrás: Vacío 1 / 5 / 8 y Doom 0 / 1 / 4. Los dos van en Fuertes.
- Con "Efectos reducidos": sin cambio de cielo ni sacudidas. Los círculos y los avisos se quedan, porque informan.
- Los colores deben distinguirse sobre la pista en las 6 pistas. Los avisos también tienen forma y texto, no solo color.
- Los nombres "Vacío" y "Doom" salen solo de ConfiguracionPoderes: ningún otro texto los repite escritos a mano. Así los puedo cambiar en un solo lugar. Haz lo mismo con MaxSpeed, Johnatan y Vive200.

PRUEBAS: carril fijado contra carril al caer (recta, curva, borde de la pista), un solo Doom por carrera, Vacío que golpea una vez a cada rival y borra trampas sin dejar cupos ocupados.

AL TERMINAR: prueba los dos en una recta, en la curva más cerrada y en el Óvalo. Graba, mira y corrige al menos dos veces: ¿se entiende de dónde viene?, ¿alcanza el tiempo para esquivar? Mide cuadros por segundo con los 7 láseres cayendo; si baja más de 3, simplifica. Resumen de máximo 15 líneas: qué cambió, qué no probaste y qué necesitas de mí.
````

---

## cola_09 — Premio del GO BEYOND para todos (⏳ Pendiente)

````text
Cambia el premio del evento GO BEYOND. Hoy los 3 mejores ganan un súper turbo de 3 a 4 segundos. Ahora TODOS ganan velocidad extra hasta cruzar la meta, según sus aciertos. Mismas reglas de los prompts anteriores: rama trabajo-autonomo, sin esperar mi OK, un commit por cambio, scripts/comprobar.sh antes de cada uno, sin push y sin mencionarte.

LA REGLA
- Velocidad extra permanente = 14 + 1,5 por cada acierto. Con 0 aciertos, +14; con 4, +20; con 8, +26. La máxima normal es 45, así que todos aceleran mucho y acertar da ventaja sin decidir la carrera.
- Reemplaza el súper turbo de los 3 primeros. La pasiva del pique no cambia.
- Los turbos se suman, con un tope: el extra permanente más el turbo nunca pasa de +75, que es lo máximo que ya se permite hoy. Rebufo y peralte se suman aparte, como hoy.
- Dura hasta la meta. No se pierde por golpes, caídas ni por reaparecer. Se borra al terminar la carrera.
- Para que valga la pena, el evento ocurre entre el 40 % y el 60 % de la carrera (hoy, entre el 30 % y el 70 %).
- Si el evento se suspende o no hay suficientes corredores, nadie recibe nada.
- Quien no estaba en el evento por estar reapareciendo recibe +14, para que no quede condenado.

CÓMO HACERLO
- Guárdalo en un atributo propio, por ejemplo BeyondExtra. NO uses TurboHasta ni metas esto en Mulitas.turboActivo: la IA no galopa si cree que ya tiene turbo, y la cámara quedaría abierta para siempre.
- Súmalo en ManejoArcade y en Autorizaciones.velocidadSinMargen, con la misma cuenta y el mismo tope, en una función compartida con pruebas. Si queda en un solo lado, la validación marcará como tramposos a jugadores honestos. SeguimientoCarrera usa esa misma cuenta: compruébalo.
- La mulita se crea de nuevo al caer al vacío: el servidor recuerda el valor por piloto y lo vuelve a poner.
- Al borrarlo en la meta, da la misma gracia que tiene un turbo que termina.
- La reserva de velocidad del velocímetro y el sonido de cascos se calculan con la máxima normal: revisa que no queden pegados al tope.

CÓMO SE SIENTE
- Al terminar las flechas, "¡SIN FRENOS HASTA LA META!" y tu extra. Todos arrancan con un empujón de cámara a la vez.
- Estela permanente para todos, visible para los demás, que crece con los aciertos: 0 a 2 blanca, 3 a 5 amarilla, 6 y 7 roja, 8 arcoíris. Usa una versión más corta de la estela del súper turbo.
- Efecto suave permanente: campo de visión 5 grados más abierto y más viento. NO uses el tinte arcoíris de la pantalla: por tanto tiempo cansa y tapa la pista. Con "Efectos reducidos" queda solo la estela.
- La música sube un poco de velocidad (máximo 8 %) hasta la meta.
- El letrero final muestra a todos con sus aciertos y su extra. Los 3 primeros siguen saliendo grandes. GO BEYOND no frena la carrera (prompt 39).

QUE LAS PISTAS AGUANTEN
Es lo más delicado: con +26 y un turbo se corren curvas y saltos que se diseñaron para menos.
- Prueba las 6 pistas con todos en +26: saltos que se pasan de largo, curvas imposibles, puntos de control que no cuentan, IA contra el muro y mulitas que caen al vacío.
- Que las IA frenen antes de las curvas según su velocidad real.
- Si una pista no aguanta, bájale el extra solo a ella con un multiplicador en la configuración (por ejemplo, Glaciar 0,8). No cambies el trazado.
- Compara antes y después: tiempo de carrera, caídas por corredor y distancia entre el primero y el último.

AL TERMINAR: una carrera completa por pista sin errores ni avisos de velocidad injustos. Cuadros por segundo antes y después. Resumen de máximo 15 líneas con el extra que quedó en cada pista, qué no probaste y qué necesitas de mí.
````

---

## cola_10 — Apuntar los poderes (⏳ Pendiente)

````text
Ahora los poderes se apuntan. Si conduzco con WASD, apunto con las flechas; si conduzco con las flechas, apunto con WASD. Así puedo lanzar adelante, atrás o a un lado. Trabaja solo, en la rama trabajo-autonomo, sin esperar mi OK: si algo no está claro, decide tú y anótalo en docs/decisiones.md. Un commit por paso y scripts/comprobar.sh antes de cada uno. No hagas push ni te menciones en los commits. Los números van en configuración y el servidor decide todo.

ANTES DE EMPEZAR: lee ReglasManejo, PreferenciasManejo, ManejoMulita, InterfazPoder, ControlPoderes, ReglasPoderes, ControlesTactiles, DueloCliente y ServicioPractica. Mira qué poderes existen hoy: si falta alguno de los que nombro (Johnatan, Vacío, el bate volador), hazlo con los que haya y dímelo. Toma una captura; si Studio no dibuja, haz la lógica, dímelo y no des por bueno lo que se ve.

PASO 1. Qué mano conduce
- Hoy, fuera de un duelo, WASD y flechas conducen las dos. Durante un duelo ya se separan según la opción "Manejo". Usa esa misma separación en toda la carrera: las teclas elegidas conducen y las otras apuntan. Fuera de la carrera (corral, práctica de manejo) siguen conduciendo las dos.
- Que nadie se quede sin control por tener la opción equivocada: si alguien acelera con la otra mano (W o flecha arriba) por 0,3 s en la largada, o por 0,8 s en plena carrera sin tocar ninguna tecla de su mano de conducir, la opción cambia sola a esa mano, se guarda como hoy y sale "Conduces con FLECHAS · Apuntas con WASD" (o al revés) por 2 s. En la largada también cuenta la tecla que ya estaba apretada en la cuenta regresiva. Durante GO BEYOND no cambia nunca.
- Se puede seguir cambiando a mano en Opciones.
- En GO BEYOND las teclas de apuntar responden las flechas, como hoy, y no se apunta. Conserva el bloqueo de teclas que ya estaban apretadas al empezar y al terminar.
- Todo va en ReglasManejo, con un papel nuevo "apunta", y con pruebas.

PASO 2. Cómo se lanza
- Mantengo una dirección con la otra mano y aprieto E: sale hacia allá. Sin dirección, el poder hace lo mismo que hoy. Si hay dos direcciones apretadas, manda la última.
- Las direcciones son según la mula, no según la cámara: arriba es adelante, abajo es atrás, y los lados son sus lados. Igual en primera persona y mirando atrás.
- Atajo: si mantengo mirar atrás (R, L1 o el botón ATRÁS) y no apunto, sale hacia atrás.
- El cliente manda con UsarPoder la hora de siempre y una dirección: "Adelante", "Atras", "Izquierda", "Derecha" o nada. El servidor acepta solo esas, usa la posición y el rumbo que él conoce, y elige el objetivo. El cliente nunca manda un ángulo ni a quién pegarle.
- Esquivar el bate con E sigue igual y tiene prioridad, haya o no dirección. Q sigue cambiando de poder. ServicioPractica escucha el mismo pedido: que ignore la dirección.

PASO 3. Qué hace cada poder
Se apuntan:
- Peñón y Vacío. Adelante, como hoy. Atrás: recorren la pista al revés, siguiendo sus curvas. A un lado: salen rectos hacia ese lado, conservando mi velocidad hacia adelante para que no se queden atrás, y terminan en el muro.
  Hacia atrás el rival viene de frente y tendría muy poco tiempo: el peñón va a 50 studs/s y avisa a 110 studs; el Vacío va a 60 y avisa a 140.
- Bate, Johnatan y tapa de olla. La dirección elige a quién buscan primero: el rival más cercano que esté hacia ese lado, dentro de un cono de 45 grados a cada lado y del alcance de cada uno. A los lados, máximo 40 studs. Después siguen sus reglas de siempre; los rebotes de la tapa no cambian.
- Varilla. Sin dirección o atrás, cae detrás como hoy. Adelante: vuela en arco y cae 35 studs adelante, siguiendo la pista. A un lado: cae a 10 studs de ese lado. Nunca cae fuera del camino. Conserva el tiempo que tarda en activarse.
No se apuntan, porque te afectan a ti o a todos: Rebuzno, Pulgas, Globo, Bostezo, Gorra, Caldero, MaxSpeed, Vive200 y Doom. Con una dirección apretada funcionan igual que siempre.
- Si apunté y no hay nadie hacia ese lado, el bate, Johnatan y la tapa NO se gastan: sale "NADIE ATRÁS", "NADIE A LA IZQUIERDA", etc., corto y pequeño.
- Nadie puede golpearse con su propio disparo al soltarlo: revisa la gracia del dueño en las cuatro direcciones.
- Quien va primero ahora también puede atacar: cambia las reglas que daban por hecho que el primero no tiene a quién pegarle.

PASO 4. Mando y celular
- Mando: se apunta con la palanca derecha y se lanza con X. Como el mismo pulgar hace las dos cosas, la dirección se recuerda 0,6 s después de soltar la palanca. L1 más X lanza hacia atrás. La cruz sigue girando, como hoy.
- Celular: tocar PODER lanza como siempre. Para apuntar, apoyo el dedo en PODER, lo deslizo hacia un lado y suelto. Mientras deslizo aparecen 4 flechas alrededor del botón y se prende la elegida. Volver al centro y soltar cancela.
  OJO: hoy el botón actúa al apoyar el dedo. Con un poder que se apunta, pasa a actuar al soltar. Con los demás poderes, y siempre que haya un bate por esquivar, sigue actuando al apoyar, porque ahí importa el instante exacto.

PASO 5. Lo que se ve
- Al apuntar, una flecha plana en el piso alrededor de mi mula, del color del poder y con borde blanco. Solo la veo yo, y solo si el poder activo se apunta.
- Con bate, Johnatan y tapa, una marca sobre el rival que recibiría el ataque. Es una ayuda de mi pantalla: quien decide es el servidor.
- Los avisos de ataque ahora pueden venir de cualquier lado: agrégales una flecha que muestre desde dónde vienen. Ejemplo: "¡PEÑÓN!" con la flecha hacia abajo si viene de atrás.
- La primera vez que alguien recoge un poder que se apunta, una ayuda corta con sus teclas: "Mantén ↓ y aprieta E para lanzar hacia atrás". Usa el sistema de ayudas que ya existe. Si el símbolo no existe en la letra que usas, dibuja la flecha con InsigniaFlecha.
- Sin partículas ni sacudidas nuevas.

PASO 6. Las IA
- También apuntan: si van primeras, o si tienen a un rival a menos de 40 studs detrás y nadie cerca adelante, lanzan hacia atrás el 20 % de las veces en fácil, 40 % en normal y 60 % en difícil.
- Esquivan peñón y Vacío que vienen de frente con la misma probabilidad de hoy.

PRUEBAS: papel de cada tecla con WASD y con Flechas, en carrera, en GO BEYOND y en el corral; cambio automático de mano y que apuntar un momento NO lo dispare; elección de objetivo en las 4 direcciones, sin nadie y con uno fuera del cono; dirección inválida en el pedido; ruta al revés.

PROBAR EN STUDIO: una carrera completa conduciendo con WASD y otra con flechas. Lanza cada poder que se apunta en las 4 direcciones, en una recta y en una curva. Fíjate si el rival de atrás alcanza a esquivar y ajusta velocidad y aviso si no. Prueba el celular horizontal con el emulador si tus herramientas lo permiten.

AL TERMINAR: cuadros por segundo antes y después en la misma pista y calidad. Resumen de máximo 15 líneas: qué cambió, qué no probaste y qué necesitas de mí. No digas que algo funciona si no lo probaste.
````

---

## cola_11 — Rediseño del HUD de carrera (⏳ Pendiente)

````text
Vamos a rediseñar lo que se ve durante la carrera: velocímetro, barra del galope, carga del pique, aro del galope, casillas de poder y el cuadro gris de posición, vuelta y tiempo. Trabaja solo, en la rama trabajo-autonomo, sin esperar mi OK: si algo no está claro, decide tú y anótalo en docs/decisiones.md. Un commit por paso y scripts/comprobar.sh antes de cada uno. No hagas push ni te menciones en los commits. La imagen adjunta es la guía visual; si no la ves, basta con este texto.

SOLO CAMBIA LO QUE SE VE. No toques reglas, tiempos, ventana de acierto, premios, equilibrio ni nada del servidor.

ANTES DE EMPEZAR: comprueba que existen los atributos PiqueCarga y PiqueHasta (prompt 39) y PoderReserva (prompt 33). Si falta alguno, detente y dímelo. Lee Velocimetro, GalopeCliente, InterfazCarrera, InterfazPoder, DueloCliente, EstiloRecortes, TituloRecortado, EtiquetaInclinada, ControlesTactiles y ConfiguracionInterfaz. Mide cuadros por segundo y toma una captura. Si Studio no dibuja, haz la lógica, dímelo y no des por bueno lo que se ve.

REGLAS DE DIBUJO
- Usa las piezas, colores y letras de EstiloRecortes. Todo inclinado de 2 a 8 grados, borde blanco, sombra negra sólida. Medidas en ConfiguracionInterfaz, en puntos para una pantalla de 650 de alto.
- Sin imágenes subidas. Una púa se hace con un rectángulo y, en la punta, un cuadrado girado 45 grados del mismo ancho; detrás, una copia negra un poco más grande que hace de borde. Las estrellas pueden ser el carácter ★ que ya usas.
- Crea todo una vez y reutilízalo. Por cuadro toca solo lo que cambió.

PASO 1. Velocímetro Herradura, más brutal
- Conserva la herradura abierta hacia abajo y sus 16 segmentos (8 blancos, 4 rojos, 4 amarillos). Diámetro de unos 210, con borde blanco grueso y 6 clavos negros en forma de rombo.
- Púas: una por segmento, hacia afuera, del color del segmento. Salen de golpe al encenderse y se guardan más lento. Las primeras miden 16 y las últimas 55.
- Orejas de mula: dos, arriba, detrás de la herradura, negras con borde blanco y centro rojo. Casi paradas a baja velocidad (15 grados a cada lado) y echadas hacia afuera a tope (47 grados), con un temblor leve que crece.
- Cifra enorme en el centro, unos 125 de alto, que tape un poco la herradura; blanca, con borde negro y una copia roja corrida detrás. Que quepan tres cifras.
- La cifra muestra el doble de los studs por segundo, con la etiqueta "KM/H". Es solo el texto: segmentos, aguja y púas siguen usando la velocidad real.
- Turbo: estrella roja detrás que gira lento, púas más largas, orejas con centro amarillo, y desde el 55 % de la escala el conjunto tiembla un poco. Súper turbo: estrella amarilla y herradura rojo oscuro.
- La Tajada sigue en Opciones con su diseño de hoy, más "KM/H" y la cifra doble. Los pasos 2, 3 y 4 valen para los dos estilos.

PASO 2. La barra amarilla ahora es el cooldown del galope
- Mide 280 x 38, inclinada, debajo del velocímetro. Muestra cuánto falta para poder volver a galopar, no la estamina.
- Cálculo, en un módulo sin nada de Roblox y con pruebas. "turbo" es lo que queda de TurboHasta y "espera" lo que queda de EsperaHasta. Si la estamina no alcanza el costo, "estamina" = turbo + (costo - estamina) / recarga; si alcanza, es 0. Lo que falta es el mayor de los tres.
- "recarga" es la real de ese momento: con el pique activo es el doble. La estamina llega redondeada hacia abajo: el contador nunca debe subir solo ni quedarse pegado.
- Lo que falta se compara con el total que había al terminar el turbo. Si el total cambia a mitad de camino (pique, poder), la barra avanza, nunca retrocede.
- Estados: aro abierto = blanca, "ESPERA…" y "¡AHORA!" dentro de la ventana. Turbo = roja, se vacía, "¡DALE!". Recarga = amarillo oscuro, se llena, con los segundos ("1,4 s"). Lista = amarilla completa, texto negro "¡GALOPE LISTO!", un salto corto y un sonido suave.
- Con Vive200 activo no hay espera: queda llena y dice "VIVE 200".
- Si aprietas galope antes de tiempo, la barra se sacude de lado 0,25 s.
- Quita la barra de estamina vieja. La estamina sigue funcionando por dentro.

PASO 3. Carga del pique
- Reemplaza el medidor sencillo del prompt 39 por 4 placas inclinadas justo debajo de la barra, con la etiqueta "PIQUE" a la izquierda.
- Cargando: placas blancas; la que recibe carga da un salto. PiqueCarga es de 0 a 100, 25 por placa, con llenado parcial.
- Activo: placas rojas con borde amarillo que se vacían según PiqueHasta, y una hilera de colmillos rojos con borde negro en los bordes izquierdo y derecho de la pantalla, de máximo el 4 % del ancho. En los últimos 2 s se encogen.
- El letrero "¡METIÓ EL PIQUE!" o "¡DEJÓ EL PELERO!" ya existe: que entre por la derecha, arriba, sin tapar el puesto. Si coincide con otro letrero, uno espera al otro.

PASO 4. Dos casillas de poder
- A la izquierda del velocímetro: la activa grande, en una insignia dentada blanca, con su dibujo, su nombre en etiqueta roja y la tecla E; encima, la reserva más pequeña y oscura, con la tecla Q. Las cargas ("×3") van junto al nombre.
- Dibujo de cada poder: uno sencillo hecho con marcos, en rojo, negro y blanco. El poder que no tenga dibujo muestra su nombre. Casilla vacía: "?" gris.
- Con Q se cruzan en 0,2 s con rebote. Al usar un poder, su dibujo sale volando hacia arriba y se desvanece. En mando y celular cambia las letras por el botón que corresponda.

PASO 5. El aro del galope
- En el mismo lugar de hoy. Dibuja una franja amarilla que marca la ventana perfecta de verdad: el aro va de 3 a 1 veces el radio en DuracionAnillo y sigue cerrándose al mismo ritmo, así que la franja va de 0,8 a 1,2 veces el radio. Calcúlala con VentanaPerfecta y DuracionAnillo, no con números fijos.
- El aro que se cierra es blanco con borde negro y 10 colmillos rojos hacia adentro, girando. Dentro de la ventana se pone amarillo, la franja se pone roja y sale "¡YA!". Pasada la ventana, todo gris.
- Perfecto: "¡PERFECTO!" en letras recortadas, abajo en el centro, sobre la carreta, con una estrella roja que dura máximo 0,45 s y trozos de papel. No tapes la pista de adelante.
- Débil: etiqueta "GALOPE FLOJO". Perdido: "¡SE TE FUE!" en gris, que se cae. Debajo, "MUY PRONTO" o "MUY TARDE", calculado en el cliente con la hora del toque; el resultado lo sigue decidiendo el servidor.

PASO 6. Puesto, vuelta y tiempo
- Quita el cuadro gris. Arriba a la izquierda, el puesto en un papel recortado enorme (unos 135 de alto): 1º amarillo, 2º y 3º rojo, los demás negro. Al lado, "DE 8" con la cantidad real de corredores.
- Al adelantar: el número nuevo cae de grande a su tamaño, el viejo sale volando, estrella detrás y dos flechas amarillas hacia arriba. Al perder puesto: el número baja, con flechas grises hacia abajo y sin estrella. Si el puesto cambia varias veces en menos de 0,4 s, muestra solo el último.
- Debajo, una placa por vuelta: la actual amarilla, las hechas blancas, las que faltan grises. Con más de 5 vueltas, muestra "3 / 7". En la última, la tira se pone roja y dice "ÚLTIMA", y arriba cruza "¡ÚLTIMA VUELTA!" durante 1,7 s.
- El tiempo va en una placa negra. Cada cifra tiene su propia celda de ancho fijo, para que no baile.
- La cuenta de salida, "¡YA!" y los avisos de arriba pasan a letras recortadas y etiquetas, con los mismos textos.
- Durante GO BEYOND, si su banda tapa este panel, el panel se achica debajo de la banda.

PASO 7. Celular, accesibilidad y rendimiento
- Celular horizontal: nada tapa los botones táctiles ni queda bajo la muesca. Las casillas de poder y el velocímetro van encima de los botones, más pequeños. Revisa también primera persona y mirando atrás.
- "Efectos reducidos": sin temblor, sacudidas, trozos, giros ni letras que caen. Los estados se entienden igual por color y texto. Sin destellos rápidos de pantalla completa.
- Mide cuadros por segundo en la misma pista y calidad que al empezar. Si bajan más de 1, optimiza antes de cerrar.

PRUEBAS: cálculo del cooldown (con y sin estamina, durante el turbo, con pique, con el pique empezando a mitad de la espera, con Vive200, sin retroceder); pronto o tarde; color del puesto; cambios rápidos de puesto.

AL TERMINAR: una carrera completa con al menos un perfecto, un débil, un perdido, un pique, un cambio con Q y la última vuelta. Guarda capturas. Resumen de máximo 15 líneas: qué cambió, cuadros antes y después, qué no probaste y qué necesitas de mí. No digas que algo funciona si no lo probaste.
````

---

## cola_12 — Figura y animación de la mula (✅ Hecho, Tanda 33)

````text
Vamos a rehacer la figura y la animación de la mula. Trabaja solo, en la rama trabajo-autonomo, sin esperar mi OK: si algo no está claro, decide tú y anótalo en docs/decisiones.md. Haz un commit por cambio y corre scripts/comprobar.sh antes de cada uno. No hagas push ni te menciones en los commits.

ANTES DE EMPEZAR: toma una captura con screen_capture. Si Studio no dibuja, dímelo y detente: este trabajo no se puede hacer a ciegas. Luego guarda capturas de "antes" en docs/capturas/29/: de lado, de frente y desde la cámara de carrera.

EL PROBLEMA: en AparienciaMulita todas las piezas, incluidas las patas, van pegadas con WeldConstraint a "Cuerpo", e ImpactoCarrera solo mueve la soldadura "Animacion". Por eso la mula se desliza con las patas tiesas.

REFERENCIAS: te adjunto lamina-mula.png (la primera imagen es hoy, las demás son la meta) y mula.js, una muestra en three.js con los mismos ejes y medidas del juego (Y arriba, -Z adelante, cascos en Y = -2). Lleva sus fórmulas y números a Luau; no la copies pieza por pieza si algo no cabe. En mula.js, "punta" es una cuña simétrica: aquí son dos WedgePart, o una sola si es chica.

NO CAMBIES: la caja de choque, el manejo, la velocidad, los choques ni las validaciones. Todo esto es visual y ocurre en cada cliente.

Paso 1. Figura
- Cabeza más grande, hocico claro con fosas y quijada que abre, ojos blancos grandes con pupila y párpado, orejas anchas con punta y no muy largas (unos 1,6 studs en total, como en mula.js), crin en mechones, patas y cascos más gruesos.
- Las 4 mulas deben reconocerse por su silueta, no solo por el color: cambia orejas, crin, cola y proporciones de cada una. Ninguna debe tener orejas más largas que las de mula.js. Las skins existentes deben seguir funcionando.
- Meta: 45 piezas por mula, el límite de la decisión 121. Puedes llegar a 55 solo si los cuadros por segundo no bajan más de 1. Quita primero lo que no se vea desde la cámara de carrera.

Paso 2. Articulaciones
- Cadera y rodilla en cada pata, cuello, cabeza, quijada, dos orejas y cola en dos tramos. Las piezas de cada tramo cuelgan de su articulación.
- Prueba con Motor6D.Transform, que Roblox recomienda para animar por código, y compáralo con cambiar C0. Quédate con lo que cueste menos y anota los números.

Paso 3. Ritmos (RITMOS en mula.js)
- Paso, trote y galope según la velocidad real, con mezcla suave entre ellos. Orden de pisada del galope: trasera, trasera, delantera, delantera, y un instante con las cuatro en el aire.
- Máximo unos 3 ciclos por segundo: más rápido se ve como un temblor. Las velocidades donde cambia el ritmo son de la muestra; ajústalas a las del juego.
- El cuerpo sube en el momento de vuelo y cabecea; el cuello compensa para que la mirada quede estable.
- Orejas y cola con resorte: llegan tarde y se pasan un poco. En velocidad se echan hacia atrás. La cola nunca atraviesa al conductor.

Paso 4. Reacciones
- Quieta: respira, parpadea, mueve una oreja y a veces rasca el piso. Hoy queda congelada en la cuenta regresiva: ahí también debe verse viva.
- Salto: recoge las patas y al caer se agacha. Turbo: cuello bajo, orejas atrás y dientes. Golpe: ojos mareados. Susto: ojos grandes y orejas arriba, por ejemplo cuando un peñón va hacia ella. Ganar: se para en dos patas.
- El conductor acompaña: rebota un poco tarde, se inclina en el turbo y su sombrero salta. Conserva las riendas atadas a la boca.

Paso 5. Costo y opciones
- Respeta DistanciaAnimar. De media distancia en adelante actualiza las patas la mitad de las veces y no animes cara ni orejas.
- Con "Efectos reducidos": patas y parpadeo sí; rebotes, vueltas y exageraciones no.
- Pon todos los números en un módulo de configuración y agrega pruebas para las fórmulas del ritmo.

CÓMO REVISAR: graba con screen_capture una mula a velocidad baja, media y máxima, de lado y desde la cámara de carrera. Míralo y corrige. Busca patas que atraviesen el piso, cascos flotando, piezas que se despeguen al girar y saltos bruscos al cambiar de ritmo. Haz al menos dos rondas de mirar y corregir.

Al final corre una carrera completa con 8 y compara los cuadros por segundo de antes y después en la misma pista y calidad. Si bajan más de 2, simplifica. Guarda las capturas de "después" y dame un resumen de máximo 15 líneas: qué cambió, cuadros antes y después, qué no probaste y qué necesitas de mí.
````

---

## cola_13 — El mundo: luz, colores, pista y paisaje (⏳ Pendiente)

````text
Ahora el mundo: luz, colores, pista y paisaje. Mismas reglas del prompt anterior: rama trabajo-autonomo, sin esperar mi OK, un commit por cambio, scripts/comprobar.sh antes de cada uno, sin push y sin mencionarte.

ANTES DE EMPEZAR: toma una captura. Si Studio no dibuja, dímelo y detente. Guarda "antes" de las 6 pistas en docs/capturas/30/, siempre desde los mismos dos puntos: la salida y una curva, con la cámara de carrera.

LA META: caricatura colorida y limpia, como juguete. Formas simples, colores vivos y pocos detalles bien puestos. No busques realismo. Te adjunto lamina-mula.png (mira la pista, la cerca y los árboles) y mundo.js como guía de colores.

NO CAMBIES: el trazado, los choques, los anchos, la altura de los muros que chocan ni los récords.

Paso 1. Una sola pista a la vista
- Hoy las pistas están a unos 600 studs y desde una se ven los pisos y objetos de las otras, además de huecos con el horizonte vacío. Haz que en carrera solo se vea la pista actual.
- Elige lo más seguro: esconder las otras en cada cliente o separarlas más. Si las separas, revisa la carga con StreamingEnabled al cambiar de pista. Nadie debe ver el cambio ni caer al vacío.
- El piso de cada tema debe llegar hasta el horizonte o perderse en neblina de su color. Sin bordes rectos ni huecos.

Paso 2. Luz y color
- Cada pista tiene su hora, su color de sombra y un color dominante. Que las sombras tengan color; que no sean grises.
- Agrega un ColorCorrectionEffect suave y un Bloom discreto por tema, sin chocar con los filtros del súper turbo y del duelo. Conecta el Bloom a CalidadGrafica.
- Prueba Lighting.LightingStyle en Realistic y en Soft y elige con capturas y cuadros por segundo. Si una propiedad no se puede cambiar por script, ponla en default.project.json o en Studio y dime exactamente qué cambiaste.

Paso 3. Que se lea la pista
- Hoy camino y muros son del mismo café en Pradera. Regla para las 6 pistas: camino claro y liso, bordillo de dos colores en ambos lados, muro de otro color y fondo menos saturado que la pista.
- Cambia los materiales realistas y ruidosos del camino por superficies lisas, o por MaterialVariant de estilo caricatura.
- Flechas grandes en las curvas cerradas. Los poderes, trampas y corredores deben destacarse sobre el camino en las 6 pistas.
- Convierte las capturas a blanco y negro: si la mula se confunde con el piso, corrige.

Paso 4. Personalidad, con 3 capas: borde, media distancia y fondo
- Pradera: feria de pueblo costeño, con cercas pintadas, árboles de mango, banderines, casitas de colores y colinas.
- Cañón: puentes de madera, cactus con sombrero, arcos de roca y polvo al atardecer.
- Glaciar: cristales grandes, pinos nevados, luces en el cielo y muñecos de nieve con orejas de mula.
- Volcán: ríos de lava, rocas negras, brasas que suben y humo.
- Cielo: islas, molinos de viento, globos y nubes gordas.
- Óvalo: estadio lleno, reflectores y carteles con chistes propios. Sin marcas reales.
- En cada una, un objeto gigante que se recuerde y se vea desde la salida, y al menos dos cosas que se muevan. Cambia las bolas sueltas sobre los muros por arbustos con forma o quítalas.

Paso 5. Costo
- Respeta el límite de 500 piezas por pista de la decisión 121. Para meter lo nuevo, quita lo que no se vea desde el camino.
- Lo que se mueve se anima en el cliente, solo si está cerca. Lo lejano no hace sombra.

Paso 6. Un experimento, al final
- Con la herramienta generate_mesh haz UN objeto gigante para Pradera, de pocos triángulos y estilo caricatura. Ponlo al lado de la versión con piezas y muéstrame una captura de los dos. No cambies nada más con mallas hasta que yo elija.
- Rojo no guarda ese modelo: déjalo en una carpeta fuera de las que Rojo sincroniza, guarda el lugar y anota dónde quedó. El juego debe funcionar aunque falte.

Trabaja pista por pista: captura, compara con el antes, corrige y sigue. Empieza por Pradera y déjala terminada antes de pasar a la siguiente. Si no alcanzas las 6, prefiero 3 muy buenas; dime cuáles faltan.

Al final mide los cuadros por segundo de cada pista antes y después. Si alguna baja más de 2, simplifica. Dame un resumen de máximo 15 líneas y las capturas de antes y después.
````

---

## cola_19 — Pulir la sala del corral (mandado por el chat) (⏳ Pendiente)

````text
Pule la sala del corral, con el estilo de recortes y sin cambiar las reglas de votación:
1. Nada queda debajo de la barra de Roblox, sobre todo MENÚ.
2. Cada tarjeta de pista muestra una vista propia con sus colores, y todos los nombres se leen igual de bien, también ÓVALO DEL PELERO.
3. La tarjeta que votaste y la que va ganando se distinguen de un vistazo.
4. EN EL CORRAL y las monedas van sobre recortes, sin texto suelto encima del letrero de madera.
5. INVITAR AMIGOS más pequeño y el centro libre para ver tu mulita.
6. En celular no tapa los controles táctiles. Después de votar y responder, se encoge sola a una tira arriba con la pista que va ganando y la cuenta regresiva; al tocarla se abre otra vez.
7. Prueba en PC y en iPhone 7 apaisado, revisa los FPS y guarda capturas en docs/capturas/.
````

---

## cola_14 — Los momentos fuertes de la carrera (solo cómo se ven) (⏳ Pendiente)

````text
Ahora los momentos fuertes de la carrera. Mismas reglas de los dos prompts anteriores. No cambies tiempos, premios, daño ni velocidad: solo cómo se ve.

ANTES DE EMPEZAR: toma una captura. Si Studio no dibuja, dímelo y detente. Revisa lo que ya existe en ImpactoCarrera, EfectosPoderes, EfectosSuperTurbo, EfectosEventos y SensacionVelocidad, y mejora eso en vez de duplicarlo.

LA REGLA: cada acción importante tiene tres partes: aviso, golpe y remate. Primero algo se prepara, luego pasa rápido y exagerado, y después se asienta.

1. Polvo: una nubecita por pisada, en el momento exacto en que el casco toca el piso, con el color de cada pista. Más grande en turbo y un anillo al caer de un salto.
2. Turbo: la mula se encoge un instante y sale disparada estirándose; la carreta levanta un poco las ruedas, los flecos se van hacia atrás y la cámara se abre y regresa suave. El turbo perfecto debe notarse mucho más que el débil.
3. Derrape y curvas: la carreta se abre hacia afuera y las llantas levantan polvo del lado que toca.
4. Golpes: aplastar y estirar a la mula, estrellas de caricatura y piezas de papel recortado en rojo, negro y blanco, el mismo estilo del pique. El golpe que recibo yo se siente más fuerte que el que veo de lejos.
5. Cajas y poderes: cada poder con silueta, color y brillo propios, para reconocerlo en menos de un segundo. La caja flota, gira, se aplasta al tocarla y revienta en pedazos. El poder entra al cuadro con rebote.
6. Salida: cámara que pasa por los 8, mulas que resoplan y rascan el piso, los números 3, 2, 1 en letras recortadas y una nube de polvo al arrancar. No alargues la espera actual.
7. Última vuelta: letrero recortado y más movimiento en el público. Sin tapar la pista.
8. Meta y podio: confeti, la mula ganadora se para en dos patas, la segunda aplaude con las orejas y la tercera pone cara de "casi". La cámara termina en un plano que dé ganas de tomarle captura.

LÍMITES
- Máximo un emisor siempre prendido por carromula; lo demás suelta partículas solo cuando pasa algo. Reutiliza los emisores.
- Evita muchas transparencias encima de otras: es lo que más pesa en celular.
- Sin destellos rápidos de pantalla completa. Con "Efectos reducidos": sin sacudidas, sin cambios de cámara y pocas partículas. En calidad Baja, solo lo que informa.
- Los efectos nunca tapan el camino por más de un instante, ni en primera persona.

CÓMO REVISAR: graba cada momento con screen_capture, míralo y corrige al menos una vez. Si algo se ve tieso, revisa primero el aviso y el remate antes de agregar partículas.

Al final corre una carrera completa en 3 pistas, mide los cuadros por segundo antes y después, y dame un resumen de máximo 15 líneas: qué cambió, qué no probaste y qué necesitas de mí.
````

---

## cola_18 — Avatar del jugador que a veces no carga (mandado por el chat) (⏳ Pendiente)

````text
A veces el jugador corre con el conductor simple (el del sombrero) en vez de su avatar. En ConductorMulita, si falla la carga del avatar de un jugador real, hoy no se vuelve a intentar hasta que se crea otra mulita. Con las mismas reglas de siempre:
1. Primero busca la causa: revisa en Output "No se pudo armar el conductor" y prueba con mi cuenta en Play normal. El cambio reciente fue pasar a la llamada Async en 405fd72: comprueba que no lo dañó.
2. Pide el avatar apenas entra el jugador, mientras está en el menú, para que esté listo al llegar al corral.
3. Si falla, reintenta con esperas cada vez más largas y cámbialo apenas llegue, sin parpadeo. Si se va, deja de intentar.
4. En pruebas de Studio con jugadores falsos (UserId de 0 o menos), usa el avatar de mi cuenta para verlo bien.
5. Agrega tests y una captura con mi avatar puesto en docs/capturas/.
````

---

## cola_16 — Corte con la cara del corredor (⏳ Pendiente)

**Nota:** Antes de empezar: revisar que existan PiqueCarga y PiqueHasta.

````text
Vamos a agregar un corte con la cara del corredor para los momentos fuertes de la carrera: una franja recortada en la parte de arriba, con la cara del avatar en grande. Debe sentirse frenético sin tapar la pista. Trabaja solo, en la rama trabajo-autonomo, sin esperar mi OK: si algo no está claro, decide tú y anótalo en docs/decisiones.md. Un commit por paso y scripts/comprobar.sh antes de cada uno. No hagas push ni te menciones en los commits. La imagen adjunta es la guía visual; si no la ves, basta con este texto.

SOLO ES VISUAL. No frena a nadie, no quita el control y no cambia reglas ni premios. Todo original: no copies arte ni nombres de otros juegos.

ANTES DE EMPEZAR: comprueba que el pique es una pasiva (atributos PiqueCarga y PiqueHasta). Si no, detente y dímelo. Lee VistaAvatar, ColaTarjetas, DueloCliente, InterfazCarrera, GalopeCliente, EstiloRecortes, TituloRecortado, ControlPoderes y ConfiguracionInterfaz. Busca todo lo que hoy se dibuja en el tercio de arriba de la pantalla. Mide cuadros por segundo y toma una captura. Si Studio no dibuja, haz la lógica, dímelo y no des por bueno lo que se ve.

PASO 1. Un solo dueño del espacio de arriba
- Crea un módulo de cliente AvisosArriba. Todo letrero grande de esa zona pasa por él y nunca hay dos a la vez: corte grande, corte chico, "¡METIÓ EL PIQUE!" y, si ya existe, "¡ÚLTIMA VUELTA!".
- Prioridad: GO BEYOND y cuenta de salida (no sale nada más), corte grande, última vuelta, letrero del pique, corte chico. El que no pueda salir en 1 s se descarta. El de última vuelta sí espera su turno, hasta 3 s.
- "La carrera termina en…" se esconde mientras dura un corte y vuelve solo.
- La decisión va en un módulo sin nada de Roblox y con pruebas. Aprovecha ColaTarjetas si sirve.

PASO 2. El corte grande (solo lo ve quien hizo la jugada)
- Lugar: desde el borde derecho del panel de posición hasta el borde derecho de la pantalla, inclinado unos 3 grados. Máximo 26 % del alto y siempre por encima del horizonte: el camino, las mulas y las cajas quedan a la vista. Compruébalo en las 6 pistas; en subidas y en primera persona hazlo más bajo si hace falta.
- 0 a 0,12 s: una raya blanca y roja, fina, cruza la pantalla de un lado a otro, y la franja se abre desde el centro, de 0 a su alto, con rebote. La cara entra rápido desde la derecha.
- 0,12 a 0,45 s: la cara llena la franja, muy de cerca, sobre todo los ojos. Se desliza despacio y detrás pasan rayas de velocidad.
- 0,45 s: la cara sale disparada hacia la derecha, la franja baja a dos tercios de su alto y caen las letras recortadas, una por una. A los 1,55 s se cierra y a los 1,7 s ya no queda nada.
- Fondo según el momento: pique rojo, pelero negro, golpe blanco, primer puesto amarillo. Borde blanco grueso, sombra negra y lado izquierdo quebrado.
- Si existe el módulo MomentoLento, usa sus avisos "Empieza" y "Despega" en lugar de estos tiempos. Si no existe, usa estos.
- Mientras hay corte grande no salen "¡PERFECTO!" ni su estrella. El sonido del acierto sí.

PASO 3. Qué lo dispara
- Tu primer pique de la carrera: "¡METIÓ EL PIQUE!".
- Cualquier pique cargado solo con perfectos: "¡DEJÓ EL PELERO!", con pelos volando.
- Un solo uso de un poder tuyo que tumba a 2 rivales o más: "¡LOS BARRIÓ!". Si tumba al que va de primero: "¡BAJÓ AL PRIMERO!". Lo decide el servidor, que ya sabe quién pegó a quién, y manda un aviso solo a ese jugador. Cuenta golpes que de verdad entraron, dentro de 1 s para los que rebotan.
- Pasar al primer puesto en la última vuelta y conservarlo 0,5 s: "¡VA DE PRIMERO!". Una vez por carrera.
- Los demás piques muestran solo el letrero que ya existe, sin cara.
- Límites: 12 s entre cortes grandes y máximo 4 por carrera. Si no cabe, sale el letrero normal o nada.

PASO 4. El corte chico (lo que hacen los rivales)
- Arriba a la derecha, un tercio del ancho y máximo 14 % del alto. Cara a la izquierda, nombre en etiqueta roja y una frase corta. Entra por la derecha, dura 1,2 s y se va. Sin raya, sin sacudida y sin detener nada.
- Sale solo si te importa: un rival te tumbó con un poder ("KIKO / TE TUMBÓ"), o "DEJÓ EL PELERO" alguien que va justo delante o justo detrás de ti.
- Máximo uno cada 8 s. Las IA cuentan igual que las personas.
- Reemplaza las tarjetas del pique viejo, si queda alguna. El "¡PIQUE!" pequeño sobre la mula se queda.

PASO 5. La cara
- Corte grande: un ViewportFrame con una copia de tu avatar de los hombros para arriba, hecha una sola vez al empezar la carrera y reutilizada. Sin scripts, anclada y totalmente opaca, también si juegas en primera persona. Si cambia el avatar, se rehace.
- Enmarca con el tamaño y la posición reales de la cabeza, no con números fijos: hay sombreros, pelos enormes y cabezas de otros tamaños. Los ojos quedan en el centro de la franja. La entrada se hace acercando la cámara de la ventana.
- Como la franja va inclinada, gira la ventana y contragira su cámara, igual que en VistaAvatar.
- La ventana solo es visible mientras hay corte: escondida no debe costar nada.
- Corte chico y calidad baja: la foto de la cara (VistaAvatar.foto), pedida al empezar la carrera para que no llegue tarde. IA sin foto: su inicial o una copia de su conductor.

PASO 6. Celular, accesibilidad y rendimiento
- Celular horizontal: respeta la muesca y no tapes ningún botón. Los cortes no reciben toques.
- "Efectos reducidos": sin raya, rebote, pelos, zoom ni movimiento. La franja aparece con la cara a la izquierda y el texto a la derecha, y se va.
- Sin destellos de pantalla completa. Sacudida corta solo de la interfaz, nunca de la cámara.
- En Opciones agrega "Cortes con cara: Todos / Solo los míos / No", guardado con las demás. Por defecto, Todos. Si dice No, sale el letrero de texto.
- Mide cuadros por segundo antes, y durante un corte. El primer corte no debe dar un tirón. Si baja más de 2, optimiza.

PRUEBAS: prioridad y descarte; 12 s entre cortes y máximo 4; primer pique contra los siguientes; pelero; dos golpes en 1 s; primer puesto que dura menos de 0,5 s; corte chico solo de quien te importa; fin de carrera en mitad de un corte.

AL TERMINAR: una carrera completa en 2 pistas con 7 IA. Dime cuántos cortes grandes y chicos salieron en cada una y a cuántos segundos uno de otro. La idea es de 2 a 4 grandes: ajusta los límites si no da. Guarda una captura en 0,3 s y otra en 1,2 s. Resumen de máximo 15 líneas: qué cambió, qué no probaste y qué necesitas de mí. No digas que algo funciona si no lo probaste.
````

---

## cola_17 — Tiempo detenido (⏳ Pendiente)

**Nota:** Antes de empezar: revisar patas articuladas (prompt 29), Vive200 (Vive200Hasta, Vive200Nivel) y el pique; si falta algo, detenerse y avisar.

````text
Vamos a agregar "tiempo detenido": por un instante la mula casi congela su animación, pero avanza a la misma velocidad de siempre. Parece que el tiempo se frena, y luego despega con todo. Trabaja solo, en la rama trabajo-autonomo, sin esperar mi OK: si algo no está claro, decide tú y anótalo en docs/decisiones.md. Un commit por paso y scripts/comprobar.sh antes de cada uno. No hagas push ni te menciones en los commits.

LA REGLA MÁS IMPORTANTE: es una ilusión, solo en la pantalla de quien hace la jugada. No cambia la velocidad, la física, el control, el anillo del galope, la estamina, los relojes ni nada del servidor. Nadie se frena. El turbo entra apenas aciertas, como hoy.

ANTES DE EMPEZAR: comprueba que existen las patas articuladas (prompt 29), Vive200 (Vive200Hasta, Vive200Nivel) y el pique como pasiva (PiqueCarga, PiqueHasta). Si falta alguno, detente y dímelo. Lee el código que anima la mula, la carreta, el conductor, la cola y las orejas, el polvo, el sonido de cascos, la cámara, la deformación de Vive200 y Efectos reducidos. Busca si existen los módulos AvisosArriba y MomentoLento. Mide cuadros por segundo y graba un Vive200 completo como está hoy, para comparar. Si Studio no dibuja, haz la lógica, dímelo y no des por bueno lo que se ve.

PASO 1. Un ritmo de animación separado de la velocidad
- Crea un número "ritmo" para la mula propia. Vale 1 siempre, menos durante este efecto.
- Multiplica solo el tiempo con que avanzan estas animaciones: patas, rebote del cuerpo, cuello, orejas, cola, conductor, giro de las ruedas, traqueteo de la carreta y el polvo ya nacido al subir y crecer.
- Lo que hoy se mueve según la distancia recorrida debe sumar distancia por ritmo, sin saltos: guarda la fase acumulada, no la calcules desde cero.
- El mundo sigue a velocidad real: pista, árboles, rivales, cajas y el polvo que se queda atrás. Ese contraste es todo el efecto.
- Con ritmo 1 el juego debe verse igual que antes. Haz una prueba que lo compare.

PASO 2. El módulo MomentoLento (cliente)
- Las curvas de tiempo van en un módulo sin nada de Roblox y con pruebas. Los números van en un archivo de configuración.
- Tiene dos avisos para otros módulos: "Empieza" (con lo que dura la parte detenida) y "Despega".
- Tres fuerzas:
  - Galope perfecto con Vive200: detenido 0,25 s con ritmo 0,25. Despega a 1,5 y vuelve a 1 en 0,6 s.
  - Cada tercer perfecto seguido con Vive200 (el estirón): detenido 0,45 s con ritmo 0,12. Despega a 1,8 y vuelve a 1 en 0,9 s.
  - Meter el pique: detenido 0,45 s con ritmo 0,15. Despega a 1,7 y vuelve a 1 en 0,8 s.
- El ritmo baja en 0,05 s y sube en 0,1 s, con curva suave.
- El galope normal, sin Vive200 y sin pique, NO lo usa. Si saliera en todos, dejaría de sentirse especial. GO BEYOND tampoco.
- Si llega otro momento mientras hay uno: gana el más fuerte. Si es igual, vuelve a empezar desde el ritmo actual, sin salto.
- Un golpe, una caída, reaparecer, cruzar la meta o salir de la carrera lo cancelan, y todo vuelve a 1 en 0,1 s.

PASO 3. Reemplaza la tensión de Vive200, no la sumes
- Hoy cada perfecto de Vive200 tiene "tensión" (la cámara se pega) y "disparo" (se abre la vista). Esos tiempos pasan a depender de MomentoLento: la tensión dura lo que dura detenido y el disparo empieza en "Despega". Que solo exista un dueño de la cámara y del campo de visión a la vez.
- Mientras está detenido, desde atrás la carreta tapa las patas. Por eso la cámara baja y se acerca (casi a la mitad de la altura y a dos tercios de la distancia) y se corre a un lado unos 4 studs, para que se vean las patas y una rueda. Siempre mira hacia la curva que viene. Si estás girando fuerte, si hay una pared o si otra cosa taparía la pista, no te corras: solo baja y acércate.
- En "Despega" la cámara vuelve detrás y se queda atrás de golpe, se abre el campo de visión y la mula se estira. Usa los valores que ya tiene Vive200. Si en el tercer perfecto la mula queda muy chiquita en pantalla, bájalos.
- Para el pique usa lo mismo con cerca del 60 % de la fuerza. Reemplaza el empujón de cámara que tenía.
- Suelta un golpe de polvo en "Despega", donde pisan las patas de atrás.

PASO 4. Sonido
- Detenido: los cascos suenan según el ritmo (casi callados), la música y el viento bajan de volumen y se oyen apagados, y queda un zumbido grave corto.
- "Despega": todo vuelve de golpe con un estallido y viento. Usa sonidos que ya tenga el juego. No cambies la velocidad de la música.

PASO 5. Convivencia
- Si existe AvisosArriba (el corte con la cara), él maneja los letreros: no pongas ninguno. El corte se engancha a "Empieza" y "Despega"; compruébalo. Tu efecto sale en todos los piques, haya corte o no.
- Los demás jugadores ven a tu mula normal. No envíes nada por red.
- Primera persona: sin correr ni acercar la cámara; quedan el ritmo, el sonido y la mitad del cambio de campo de visión.
- "Efectos reducidos": nada de este efecto. Ritmo siempre 1 y cámara quieta.
- Agrega en Opciones "Tiempo detenido: Sí / No", guardado con las demás. Por defecto, Sí.
- Sin destellos ni cambios bruscos de color en toda la pantalla.

PRUEBAS: cada fuerza empieza y termina en ritmo 1; dos seguidos sin salto de fase; uno fuerte encima de uno débil; cancelar por golpe en la mitad; a 30 y a 60 cuadros por segundo dura lo mismo; los resortes de orejas y cola no se disparan al volver a 1,8. Y la más importante: repite la misma carrera automática con y sin el efecto. Velocidad y distancia deben coincidir, salvo la diferencia normal entre dos carreras iguales.

AL TERMINAR: graba un Vive200 con tres perfectos seguidos y un pique, en 2 pistas. Mira cuadro por cuadro y corrige al menos dos veces: ¿se ve que el piso corre mientras la mula flota?, ¿se ven las patas?, ¿el despegue se siente más rápido que antes?, ¿se puede tomar una curva durante el efecto sin chocar? Si cuesta manejar, acorta la parte detenida antes de quitar otra cosa. Cuadros por segundo antes y después. Resumen de máximo 15 líneas: qué cambió, qué no probaste y qué necesitas de mí. No digas que algo funciona si no lo probaste.
````
