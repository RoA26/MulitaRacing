# Progreso del trabajo autónomo

Rama: `trabajo-autonomo`. Sin push, sin preguntas, commits sin mencionar a Claude.
Antes de cada commit: `bash scripts/comprobar.sh` (luau-lsp + pruebas luau + rojo build).
Decisiones en `docs/decisiones.md`; pruebas para Studio en `docs/pruebas-studio.md`.
Nada está probado en Studio: solo comprobado con las herramientas de arriba.

Si la conversación se resume: releer `CLAUDE.md` y este archivo antes de seguir.

## Estado

| Fase | Estado | Etiqueta |
|------|--------|----------|
| Paso 0 — limpieza (B3, B6, B13, B14) | hecho | — |
| Fase 2 — carrera completa | hecho | fase-2 |
| Fase 3 — mulitas con IA | hecho | fase-3 |
| Fase 4 — poderes | hecho | fase-4 |
| Fase 5 — súper turbo | hecho | fase-5 |
| Fase 6 — contenido (3 pistas, 4 mulitas) | hecho | fase-6 |
| Fase 7 — monedas y skins | hecho | fase-7 |
| Duelo de tiempo (solo diseño) | hecho (docs/duelo-de-tiempo.md) | — |
| Auditoría final | hecho (docs/auditoria.md) | — |

## Paso 0 — limpieza

Plan:
1. Infraestructura de pruebas: las pruebas cargan los módulos de configuración reales
   (con reemplazos de `Vector3`/`Color3`), un ayudante común y un bucle en
   `comprobar.sh` que corre todo `pruebas/*.prueba.luau`.
2. B3: límite de mensajes por segundo por jugador (cubeta de fichas, lógica pura con
   prueba) en todos los RemoteEvents de cliente → servidor.
3. B6: más de 8 jugadores: rotar quién corre (prioridad a quien esperó) con prueba;
   más lugares en el lobby.
4. B13: números sueltos a configuración.
5. B14: código repetido (nombres de fases y resultados compartidos, `turboActivo`,
   `ahora`, ayudantes de interfaz, muros, `Mulitas.buscar` → `ServicioMulitas.obtener`).

B5 (márgenes de velocidad) queda como está hasta que Aatenea pruebe con lag.

## Fase 2 — carrera completa

Comparación con la lista pedida (ya estaba todo hecho antes de este trabajo):
- Pista cerrada con curvas, rampa, bajada y 8 lugares de salida: sí (ConstruirPista).
- Checkpoints en orden, 3 vueltas, sin atajos: sí (SeguimientoCarrera; además el
  arreglo M2 contra cruzar por el aire).
- Lobby, cuenta 3-2-1, carrera, podio con tiempos y vuelta al lobby: sí (Partida,
  InterfazCarrera, PantallaFinal).
- Posiciones en vivo, vuelta, tiempo y velocímetro circular: sí.
- Reaparecer en el último checkpoint al caerse o atascarse: sí.

Lo que falta es separar la lógica pura y probarla. Plan:
1. `ReglasCarrera`: vueltas, siguiente checkpoint, avance creíble y orden de
   posiciones, con prueba. Incluye B8 (posiciones en las curvas: el avance se mide
   a lo largo del tramo entre checkpoints, no en línea recta). Hecho.
2. `ReglasEstamina`: recarga, cobro y si alcanza para galopar, con prueba. Hecho.
3. Pruebas para Studio con 1 y 3 jugadores; etiqueta `fase-2`. Hecho.
## Fase 3 — mulitas con IA

Plan:
1. **Pilotos**: hoy todo el servidor usa `Player` como llave, pero una mulita de IA no
   es un jugador. Nuevo módulo `Pilotos`: un piloto es un jugador o una IA, con un
   `id` (el UserId de un jugador, o "IA_1"…) y un nombre. ServicioMulitas,
   ControlGalope, SeguimientoCarrera, Partida y ValidarVelocidad pasan a usar pilotos.
   La física de una IA la lleva el servidor (no tiene dueño cliente).
2. **ManejoArcade** compartido: el cálculo del manejo sale de ManejoMulita a un módulo
   en `shared`, para que la IA (en el servidor) maneje con las mismas reglas.
3. **ReglasIA** (pura, con prueba) y **ConfiguracionIA**: 3 dificultades (fácil,
   normal, difícil) que cambian la precisión del volante, cuánto mira adelante y el
   acierto del galope (con fallos a propósito). Sin velocidad extra: solo habilidad.
4. **ControladorIA**: llena los lugares vacíos hasta 8 en cada largada, sigue la
   línea central de la pista, galopa en las rectas y se borra al volver al lobby.
5. Revisión, pruebas para Studio y etiqueta `fase-3`.

Hecho: pasos 1 a 5. La carrera termina cuando terminan los jugadores (no se espera a
las IA).
## Fase 4 — poderes

Los 5 poderes (originales, sin personajes ni marcas ajenas):
- **Rebuzno sónico**: una onda alrededor tuyo que empuja hacia afuera a las mulitas
  cercanas.
- **Herradura bumerán**: vuela hasta el corredor que va justo delante, lo lanza por
  el aire y lo frena; después vuelve hacia ti.
- **Nube de pulgas**: una nube de pulgas persigue al primero (o al segundo, si el
  primero eres tú) y le invierte el volante unos segundos de tanta picazón.
- **Mulita globo**: te inflas y das un salto largo hacia adelante.
- **Alfalfa cósmica**: llena la estamina y abre por unos segundos la posibilidad del
  súper turbo (fase 5).

Plan:
1. **Control contra trampas con autorizaciones**: la lógica de ValidarVelocidad pasa a
   `ReglasVelocidad` (pura, con pruebas que simulan golpes, poderes, súper turbo,
   reapariciones e IA y comprueban que nadie es castigado; y trampas que sí lo son).
   El servidor autoriza cada movimiento extra con un límite y una duración
   (`ValidarVelocidad.autorizar`). `ServicioMulitas.aplicarImpulso` empuja o lanza
   una mulita (el servidor toma su física un momento) y la autoriza. Interruptor
   `CastigoActivado` en la configuración (encendido por defecto).
2. **ConfiguracionPoderes y ReglasPoderes** (pura, con prueba): qué poder toca según
   la posición (quien va atrás recibe mejores) y a quién golpea cada uno.
3. (Se hicieron juntos 3 y 4, porque las cajas sin efectos no se podían probar.)
   **Cajas en la pista** (`ControlPoderes`): se recogen pasando por encima, dan un
   poder si no tienes uno y reaparecen a los pocos segundos.
4. **Los 5 efectos** en el servidor, la tecla para usar el poder (E / botón X) y la
   pantalla del poder en el cliente. El volante invertido se aplica en ManejoArcade
   (vale igual para jugadores e IA).
5. **La IA usa poderes.**
6. Revisión, pruebas para Studio y etiqueta `fase-4`.

Hecho. Límites conocidos: el volante invertido lo aplica la computadora del jugador
(un tramposo podría ignorarlo, pero solo se quita una desventaja), y el salto del
globo puede pasar un muro en curva (cae y reaparece, como cualquier caída).
## Fase 5 — súper turbo

Con la Alfalfa cósmica activa, 3 galopes perfectos seguidos dan un súper turbo
(+60 studs/s durante 4 s) en lugar del tercer turbo normal.

Plan:
1. `ReglasSuperTurbo` (pura, con prueba: la cadena, que la alfalfa alcance para 3
   galopes, que el color no cambie rápido) y la configuración.
2. En el servidor: ControlGalope lleva la cadena y da el súper turbo por los mismos
   atributos del turbo (así la validación y el seguimiento ya lo aceptan); estela
   arcoíris que ven todos.
3. En el cliente: tinte de color que cambia de tono despacio, campo de visión más
   abierto, aviso "¡SÚPER TURBO!" y la cadena (2/3). Opción de reducir efectos:
   respeta la opción de movimiento reducido de Roblox y tiene un botón propio.
4. Revisión, pruebas para Studio y etiqueta `fase-5`.

Hecho.
## Fase 6 — contenido

Plan:
1. **3 pistas con temas distintos** (Pradera, Cañón, Glaciar): cada una con su forma,
   colores, materiales, decoración y luz. Se corren por turno. Prueba de geometría
   de las pistas.
2. **4 mulitas** (parda, tordilla, overa y mora) de distinto aspecto, armadas con
   piezas simples pegadas a la mulita (sin peso ni choque), con el mismo tamaño de
   choque y la misma física. Se eligen en el lobby (remoto ElegirMulita, validado).
   Prueba: todas las mulitas solo cambian el aspecto.
3. Revisión, pruebas para Studio y etiqueta `fase-6`.

Hecho. En la revisión se arregló que, en la primera carrera, las IA empezaban a
manejar antes de saber qué pista seguir.
## Fase 7 — monedas y skins

Plan:
1. `ReglasTienda` (pura, con prueba): premios por carrera, comprar, equipar,
   limpiar los datos guardados (`normalizar`) y reintentos con espera creciente.
   `ConfiguracionTienda` con 6 skins de colores (solo cosméticas, sin Robux ni cajas
   sorpresa).
2. `ServicioDatos`: carga y guarda con DataStore, con reintentos. Si la carga falla,
   esos datos NO se guardan nunca (para no pisar lo bueno con datos vacíos). Guarda
   al salir, al cerrar el servidor y cada 2 minutos si hubo cambios. Premios al
   terminar cada carrera. Remotos ComprarSkin y EquiparSkin, validados.
3. Pantalla: contador de monedas, tienda en el lobby y monedas ganadas en el podio.
4. Revisión, pruebas para Studio y etiqueta `fase-7`.

Hecho. Sin probar en Studio (el DataStore necesita el juego publicado y el permiso
de "API Services"; ver pruebas-studio.md).

## Bloqueos

(ninguno por ahora)


## Resumen final

Están hechas todas las fases del encargo (paso 0 y fases 2 a 7), el diseño del duelo
de tiempo y la auditoría final. Cada fase tiene su etiqueta (`fase-2` … `fase-7`).

**Nada de esto se probó en Studio.** Todo está comprobado con `bash
scripts/comprobar.sh`:
- tipos con luau-lsp;
- requires en círculo;
- 12 pruebas con luau, unas 130 000 comprobaciones;
- construcción con Rojo.

Qué probar, fase por fase, con 1 y con 3 jugadores, está en `docs/pruebas-studio.md`.

### Qué hay en el juego ahora

- **Carrera completa**: 3 pistas con temas distintos que se corren por turno. Cada
  una tiene curvas, rampa, bajada, 8 posiciones de salida, checkpoints en orden y
  3 vueltas. El ciclo es lobby → cuenta 3-2-1 → carrera → podio con tiempos →
  lobby. En pantalla: posición, vuelta, tiempo y velocímetro circular. Al caerse o
  atascarse, la mulita reaparece en su último checkpoint.
- **IA**: llena la carrera hasta 8. Sigue la línea central de cada pista y usa el
  mismo manejo y el mismo galope que los jugadores. Hay 3 dificultades, que cambian
  la habilidad y no la velocidad: la fácil acierta el 28 % de los perfectos, la
  normal el 63 % y la difícil el 94 %. Las IA también usan poderes.
- **Poderes**: 4 filas de cajas por pista y 5 poderes propios: rebuzno sónico,
  herradura bumerán, nube de pulgas, mulita globo y alfalfa cósmica. El servidor
  decide qué poder toca y a quién golpea, y quien va atrás recibe mejores poderes.
- **Súper turbo**: con la alfalfa activa, 3 galopes perfectos seguidos dan
  +60 studs/s durante 4 s. Trae un tinte de color que cambia despacio (sin
  destellos), cámara más abierta y estela arcoíris. Se puede pedir "efectos
  reducidos", y respeta la opción de movimiento reducido de Roblox.
- **Contenido**: Pradera, Cañón y Glaciar; mulita parda, tordilla, overa y mora, que
  solo cambian de aspecto.
- **Monedas y tienda**: se ganan corriendo (50 al 1º … 12 al 8º) y se guardan con
  DataStore, con reintentos. Compran 6 skins de colores. No hay Robux, cajas sorpresa
  ni ventajas.
- **Contra trampas**: el servidor autoriza cada movimiento extra con un límite y una
  duración. Hay pruebas de que nadie es castigado por usar un poder o recibir un
  golpe, y un interruptor `CastigoActivado` (encendido) en ConfiguracionMulita.

### Para la próxima sesión

1. Probar en Studio siguiendo `docs/pruebas-studio.md`. Conviene empezar por la
   fase 3 (IA) y la fase 4 (poderes y castigos, mirando el Output).
2. Para la fase 7 hay que publicar el juego y activar "API Services" en Studio.
3. Decidir lo pendiente:
   - F1 (bloqueo de sesión del guardado);
   - B5 (margen de velocidad, después de probar con lag);
   - las preguntas abiertas de `docs/duelo-de-tiempo.md`.
4. Subir la rama y las etiquetas (el push lo hace Aatenea):
   `git push origin trabajo-autonomo --tags`


---

# Segunda tanda: probar en Studio, guardado y pulido

Encargo: probar en Studio por MCP (puntos 1-3 y 6), bloqueo de sesión del guardado
(4) y pulir lo que existe (5). Sin mecánicas nuevas, sin tocar B5 ni el duelo.

## Bloqueo: sin conexión con Roblox Studio (25/12/2026)

En esta sesión no hay ninguna herramienta MCP de Roblox Studio: no aparece entre
las herramientas disponibles, no hay servidores MCP configurados (ni en el proyecto
ni en el usuario), y en la computadora no está abierto Roblox Studio ni `rojo serve`
(solo el reproductor de Roblox). Por eso **no se pudieron hacer los puntos 1, 2, 3
ni 6**. Se siguió con los puntos 4 y 5.

Para la próxima vez: abrir Studio con el lugar de Mulita Racing, correr `rojo serve`
y conectar el plugin de Rojo, y agregar el MCP de Studio a Claude Code antes de
empezar la sesión.

## Plan

1. **Bloqueo de sesión** (`ReglasSesion`, pura, con pruebas): marca "en uso por el
   servidor X hasta tal hora" al cargar, renovada en cada guardado, liberada al
   salir y al cerrar; vence sola si un servidor se cae. Si no se puede cargar o la
   sesión está tomada, el jugador corre igual pero nunca se sobrescribe lo guardado.
2. **Controles táctiles y de mando**: botones en pantalla para acelerar, frenar,
   girar, galopar, poder y reaparecer en celular; palancas del mando.
3. **Tutorial corto** en la primera carrera.
4. **Interfaz legible en celular**: escala según el tamaño de pantalla.
5. **Cámara y efectos del galope**: pulir lo que ya hay.

## Estado de la segunda tanda

| Punto | Estado | Commits |
|-------|--------|---------|
| 1. Probar en Studio (Play, consola, carrera contra 7 IA en las 3 pistas) | **bloqueado**: sin conexión con Studio | — |
| 2. Jugar con teclado simulado y capturas | **bloqueado**: sin conexión con Studio | — |
| 3. Medir (vueltas, IA, castigos, rendimiento) | **bloqueado**: sin conexión con Studio | — |
| 4. Guardado con bloqueo de sesión | hecho, con prueba | `0a1d6f5` |
| 5. Pulir: mando | hecho | `1356e36` |
| 5. Pulir: controles táctiles | hecho | `4aaac44` |
| 5. Pulir: interfaz legible en celular | hecho | `980a547`, `c7e1852` |
| 5. Pulir: tutorial de la primera carrera | hecho | `554b94b`, `41818a7` |
| 5. Pulir: cámara | hecho | `09f2892` |
| 5. Pulir: efectos del galope | hecho | `5e98b78` |
| 6. Repetir 1-3 después de pulir | **bloqueado**: sin conexión con Studio | — |

## Resumen de la segunda tanda

**No hubo conexión con Roblox Studio.** No había herramientas MCP de Studio, y
Studio y `rojo serve` no estaban abiertos. Por eso los puntos 1, 2, 3 y 6 (probar,
jugar, medir y repetir) no se hicieron. **Nada de esta tanda se probó en Studio.**
Todo pasa `bash scripts/comprobar.sh`: tipos, requires en círculo, 13 pruebas y
construcción.

### Guardado (punto 4)
- **Bloqueo de sesión**: el nuevo `ReglasSesion` es puro y tiene prueba de 107
  comprobaciones.
  - Junto con los datos se guarda "los usa tal servidor hasta tal hora" (6 minutos,
    renovado en cada autoguardado).
  - Un servidor solo escribe si la marca es suya. Si un servidor se cae, la marca
    vence sola.
  - Al salir y al cerrar se guarda y se suelta la marca.
  - Si no se pueden cargar los datos (o siguen en uso en otro servidor después de
    esperar unos 30 s), el jugador corre igual y nunca se sobrescribe lo guardado.
  - Los datos del formato viejo se siguen leyendo.
- **Monedas ganadas mientras se cargan los datos**: ahora quedan en espera y se
  suman al terminar la carga. Antes se perdían.
- F1 y F5 de la auditoría final quedan arreglados.

### Pulido (punto 5), sin mecánicas nuevas
- **Mando**:
  - el gatillo derecho acelera y el izquierdo frena;
  - la palanca gira, con zona muerta y más giro cuanto más se inclina;
  - la cruz también gira.
- **Celular**:
  - botones propios: ◀ ▶, GALOPE, FRENAR, PODER y ↺. ↺ y PODER solo se ven en
    carrera;
  - la mulita acelera sola;
  - se apagan los controles táctiles de Roblox.
- **Interfaz en celular**:
  - escala según el alto de la pantalla (entre 0,6 y 1) y letras de 20 como
    mínimo;
  - el anillo del galope y su mensaje ya no tapan el velocímetro en pantallas
    bajas.
- **Tutorial**: 5 consejos cortos en la primera carrera de cada visita, con textos
  para teclado, mando o pantalla táctil.
- **Cámara**:
  - no se mete en los muros;
  - no gira de golpe si la mulita queda de punta;
  - el campo de visión del turbo se abre más suave.
- **Galope**:
  - pulso suave al acertar y mensaje con "pop";
  - las dos cosas se apagan con efectos reducidos;
  - una prueba comprueba que no son destellos.

### Lo que no se tocó (como se pidió)
B5 (margen de velocidad) y el duelo de tiempo.

### Para la próxima sesión
1. Abrir Studio con el lugar de Mulita Racing, correr `rojo serve`, conectar el
   plugin de Rojo y tener el MCP de Studio conectado a Claude Code. Así se pueden
   hacer los puntos 1-3 y 6.
2. O probar a mano siguiendo `docs/pruebas-studio.md` (sección "Estado" y
   "Segunda tanda").
3. Subir los cambios (lo hace Aatenea): `git push origin trabajo-autonomo --tags`

---

# Tercera tanda: probar en Studio de verdad (26/12/2026)

Encargo: con Studio conectado por MCP, arreglar los errores de la consola, jugar
carreras completas en las 3 pistas siguiendo `docs/pruebas-studio.md`, medir el
rendimiento con 8 mulitas y repetir hasta una carrera sin errores en cada pista.
Mismas reglas: un commit por arreglo, `comprobar.sh` antes, sin push, sin
mecánicas nuevas, sin tocar B5 ni el duelo de tiempo.

## Conexión (comprobada con Aatenea presente)
- Studio con el lugar MulitaRacing (placeId 101317461154219) y todo el código de
  `src/` sincronizado por Rojo.
- Play → consola → Stop: funciona. Al principio faltaba "API Services" (errores
  403 del DataStore) y Studio pedía reiniciarse; Aatenea lo arregló.
- Guardado comprobado: al entrar, los datos cargan (`DatosGuardables = true`) y
  la sesión queda marcada en el DataStore; al detener, se guarda y la marca se
  suelta (leído directo del DataStore).
- Queda en la consola `rbxassetid://203785492 failed due to: Asset type does not
  match requested type` (6 veces al entrar). Es un sonido ("Pop Close Sound") que
  no está en `src/` ni en ninguna propiedad del lugar: lo pide Studio o un plugin,
  no el juego.

## Cómo se prueba
- **Carreras completas**: un piloto automático en el cliente (código suelto por
  MCP, no del juego) maneja la mulita del jugador con el mismo `ManejoArcade`,
  siguiendo la línea central de la pista, y galopa con los remotos reales.
- **Controles reales**: teclado (y mando) simulados con la herramienta de
  teclado del MCP, por separado.
- Un registro en el servidor (también por MCP) anota vueltas, reapariciones,
  castigos y la consola.

## Registro de arreglos
1. **Pendientes contadas dos veces** (`ManejoArcade`). Visto en Studio: en la
   primera carrera de la Pradera, 6 de las 7 IA quedaron toda la carrera
   resbalando hacia atrás en la rampa (Tramo7, 10,6°). La mulita no tiene roce,
   así que la gravedad de Roblox ya la frena en la subida (~35 studs/s²), y
   encima el código sumaba `EmpujePendientes`. Sin turbo, una mulita a 45 studs/s
   se frenaba en ~42 studs y la rampa mide 82. Ahora se descuenta lo que pone
   Roblox y la pendiente se siente solo con `EmpujePendientes`, como dice su
   comentario (y como suponía `FrenadoMinimo` de la validación).
2. **Escalones y agujeros en las pistas** (`ConstruirPista`, `ConfiguracionPista`,
   prueba de pistas). Visto en Studio: aun con el arreglo 1, las IA se frenaban
   en seco al final de la meseta de la Pradera y en la meseta del Cañón. Cada
   tramo se alargaba 0,5 studs en cada punta (`Solape`); donde cambia la
   pendiente, ese pedazo sobresalía 0,07-0,1 studs por encima del tramo vecino,
   y una mulita (sin roce) chocaba contra ese borde y quedaba a 1 studs/s.
   Además, un escaneo encontró **agujeros** en el camino (22 puntos sin suelo en
   el Cañón y 98 en el Glaciar) en las esquinas de afuera de curvas donde también
   cambiaba la pendiente (ahí no se pone el disco de las curvas). Arreglo: sin
   `Solape` en la punta donde cambia la pendiente; en el Cañón y el Glaciar, las
   curvas pasan al pie de las pendientes (planas) y las subidas y bajadas son
   rectas (puntos nuevos; checkpoints y cajas renumerados). La prueba de pistas
   ahora exige curvas planas. Comprobado en Studio: 0 agujeros y 0 escalones en
   las 3 pistas, y en la siguiente carrera (Cañón) **las 7 IA terminaron** (antes,
   casi todas quedaban trabadas).
3. **Detenida en una subida, no arrancaba** (`ManejoArcade`). Visto en Studio: mi
   mulita, frenada hasta 0 en la rampa del Glaciar, con el acelerador apretado
   quedaba resbalando hacia atrás a ~1 studs/s para siempre. Dos causas: al ir
   marcha atrás y acelerar, el frenado se detenía justo en 0 (y la gravedad la
   volvía a poner marcha atrás), y la nueva rapidez se aplicaba en la dirección
   en que venía (hacia atrás) por la mezcla del derrape. Ahora el frenado puede
   pasar el 0 en el mismo cuadro y, si va para el lado contrario, no se mezcla.
   Comprobado en Studio: detenida en la rampa de la Pradera, arranca y llega
   arriba a 38 studs/s.
4. **IA trabada de costado** (`ReglasIA.acelera`, `ControladorIA`, con prueba).
   Visto en Studio: 5 veces en una carrera de la Pradera, una IA quedó detenida
   y mirando para otro lado (después de un choque o en una curva). Para girar
   soltaba el acelerador, pero una mulita quieta no gira: quedaba trabada hasta
   reaparecer a los 5 s. Ahora, si va más lenta que
   `VelocidadParaGiroCompleto`, acelera igual. Comprobado en Studio: en la
   siguiente carrera ninguna IA se trabó en medio de la pista (solo junto a mi
   mulita, que estaba quieta en la largada a propósito).
5. **Agujeros en las curvas cerradas** (`ConstruirPista`). Visto en Studio: dos IA
   se cayeron en el Glaciar. Un escaneo de todo lo que queda entre los muros
   encontró suelo faltante en la esquina de afuera de las curvas de más de ~60°
   (P11 de 99° y P14 de 94° en el Glaciar; la "curva cerrada" ya estaba antes de
   esta tanda): ahí la esquina queda a ~31 studs del centro y el disco solo tapa
   23. Ahora cada curva plana tapa su esquina de afuera exacta con dos cuñas.
   Comprobado en Studio: 0 agujeros en las 3 pistas (solo queda una rendija de
   centésimas en la unión de dos muros) y ninguna cuña asoma fuera de los muros.
6. **El globo sacaba a las mulitas de la pista** (`ConfiguracionPista`,
   `ConstruirPista`). Visto en Studio: una IA usó el globo antes de una curva,
   pasó de 45 a 80 studs/s, subió ~9 studs y cayó fuera; el jugador se cayó dos
   veces igual en el Glaciar. Los muros miden 4. Ahora cada muro tiene encima una
   barrera invisible hasta 14 studs (se choca, pero no la ven la cámara ni los
   rayos). Comprobado en Studio: el mismo salto contra el muro a 30°, 60° y 90°
   queda en la pista con la barrera y sale sin ella. Nueva prueba: ningún salto
   de poder pasa la barrera.
7. **El botón de reaparecer del celular se veía vacío** (`ControlesTactiles`,
   `Tutorial`). Visto en Studio con el emulador (iPhone 14): la letra GothamBold
   no tiene el símbolo ↺ y el botón mostraba un cuadradito. Ahora dice VOLVER, y
   el consejo del tutorial también. Comprobado en Studio: se lee "VOLVER".

8. **Castigo sin trampa por un choque** (`ReglasVelocidad`,
   `ConfiguracionMulita`, con prueba). Visto en Studio: en el Cañón, el jugador
   (sin trampa) fue devuelto 2 s atrás por "golpe de velocidad de 242 studs/s",
   junto a una IA detenida en la rampa. Un solo cuadro por encima del doble del
   límite castigaba al instante; la física puede dar ese cuadro al separar dos
   mulitas metidas una en otra. Ahora tiene que durar más de 0,1 s
   (`TiempoExtremo`). No se pudo repetir el choque a propósito (chocar a 75
   contra una mulita quieta junto al muro no da el pico), así que el arreglo
   está comprobado con la prueba nueva, no con ese choque. Comprobado en
   Studio que las trampas siguen castigadas: el golpe de 400 (M1) da "golpe de
   velocidad de 398" y 120 sostenido (A3) da "velocidad de 120".

## Resumen de la tercera tanda

**Arreglos (8, un commit cada uno, todos vistos en Studio):**
1. Las pendientes se contaban dos veces: las IA no subían la rampa.
2. Escalones donde cambia la pendiente y agujeros en curvas sobre pendientes
   (cambió el trazado del Cañón y del Glaciar; decisión 65).
3. Una mulita detenida en una subida no lograba arrancar.
4. Una IA detenida y de costado quedaba trabada.
5. Agujeros en la esquina de afuera de las curvas cerradas (cuñas).
6. El globo hacía saltar a las mulitas por encima de los muros (barrera
   invisible; decisión 66).
7. El botón ↺ del celular se veía vacío (ahora dice VOLVER).
8. Un choque podía castigar sin trampa (un solo cuadro muy rápido; decisión 67).

**Qué quedó comprobado en Studio** (detalle en `docs/pruebas-studio.md`):
- Más de 15 carreras seguidas en las 3 pistas, con 7 IA, sin ningún error del
  juego en la consola. Tras los arreglos: ninguna caída; un castigo sin trampa por un choque
  (arreglo 8).
- El jugador (con piloto automático) terminó una carrera en cada pista. Con
  todo el código final, la última vuelta de pruebas: Cañón 88,4 s y Glaciar
  98,8 s, sin errores, caídas ni castigos (la Pradera se terminó varias veces
  antes, la última en 89,9 s). Varias veces el piloto automático llegó tarde
  (después de los 30 s de gracia), por chocar en las curvas cerradas con súper
  turbo: es un límite del piloto, no un error del juego.
- Galope (también con la barra espaciadora), súper turbo, los 5 poderes,
  monedas, tienda de skins (con los rechazos del servidor), guardado entre
  sesiones, tutorial, teclado real y la pantalla del celular en el emulador.
- Rendimiento con 8 mulitas: el servidor usa ~1,2 ms de scripts y ~2,4 ms de
  física por cuadro. No hubo nada que acelerar.

**Qué no se pudo comprobar** (lo tiene que probar Aatenea): mando (no se puede
simular), toques reales en el celular, varios jugadores, lag, sensación de
manejo, bloqueo de sesión entre servidores y las pruebas de trampas.

**Observaciones sin arreglar** (no son errores claros; anotadas para decidir):
- Un aviso de velocidad en el Cañón (107 de 98 studs/s, bajando con turbo entre
  IA), antes del arreglo 8. Era el castigo "sostenido" (no el de un cuadro): pasó
  una sola vez en todas las carreras y no se pudo repetir.
- Las IA a veces quedan trabadas contra la punta de un muro en las curvas
  cerradas (Glaciar P4) o de costado en la bajada del Cañón; reaparecen solas a
  los pocos segundos, como está pensado.

**Para subir:** `git push origin trabajo-autonomo --tags` (lo hace Aatenea).


## Cuarta tanda — varios jugadores y aspecto visual (26/12/2026)

Pedido: probar con 2 o más jugadores, mejorar lo visual (mulitas, ambiente de
cada pista, lobby, podio y menús) con piezas propias, capturas antes y después,
y volver a medir el rendimiento y terminar una carrera en cada pista. Sin tocar
el manejo, B5 ni el duelo de tiempo.

### Varios jugadores (punto 1): no se pudo simular
- Las herramientas de Studio por MCP no pueden crear jugadores: crear un
  `Player` desde un script da "lacking capability WritePlayer", y el modo
  "Clientes y servidor" de Studio no se puede abrir desde aquí. Además, el código
  que corre por MCP tiene su propia copia de los módulos (no ve los pilotos del
  juego), así que tampoco se pueden fingir jugadores desde adentro.
- En su lugar se revisó el código de entrar tarde, salir a media carrera,
  poderes sobre alguien que se va y guardado al salir (Partida, Pilotos,
  ControlPoderes, ServicioMulitas, ServicioDatos). No se encontró ningún error:
  quien se va se saca de la carrera y de los poderes antes de borrar su mulita,
  los golpes con demora vuelven a mirar si la mulita sigue, quien entra en plena
  carrera espera en el lobby, y quien se va mientras se cargan sus datos suelta
  la sesión. **Todo esto lo tiene que probar Aatenea** (ver pruebas-studio.md).

### Registro de cambios visuales
1. **Mulitas con forma de mula** (AparienciaMulita, ConfiguracionMulitas):
   cuerpo redondo (barril, pecho y anca), cuello y cabeza larga con la nariz
   hacia abajo, ojos, orejas con el interior más claro, crin por la nuca y
   mechón, patas con muslo, caña y casco oscuro, y cola con mechón. Cada modelo
   lleva una manta de su color (parda roja, tordilla azul, overa verde, mora
   amarilla) y un moño del mismo color en la cola, que se ve desde la cámara de
   atrás. La manta es del modelo y no de la skin: con skin se sigue
   reconociendo. Las manchas ahora son bolas hundidas en el cuerpo (en un cuerpo
   redondo, una placa plana quedaba flotando). Capturas antes y después: de
   cerca, a ~85 studs y desde atrás; las 4 se distinguen bien de lejos. La
   prueba de mulitas ahora también exige mantas de distinto color.
2. **Ambiente de cada pista** (PaisajePista nuevo, AmbientePista,
   ConfiguracionPista): debajo de cada pista hay un suelo propio (pasto, arena o
   nieve) con piezas grandes alrededor: árboles y colinas en la Pradera, mesetas
   de roca con franjas y cactus en el Cañón, picos de hielo y pinos nevados en el
   Glaciar. Cada tema tiene su aire (Atmosphere) y sus nubes (Clouds); antes la
   niebla de cada tema no hacía nada porque el lugar trae un Atmosphere
   (decisión 70). El ambiente cambia en 3 s al elegir la pista, ya en el lobby.
   Se borran la Baseplate gris y el SpawnLocation de la plantilla (decisión 69).
   Capturas antes y después de las tres pistas desde arriba y del Cañón desde la
   cámara de carrera: el camino se sigue leyendo bien con la bruma.
3. **Checkpoints escondidos** (`MostrarCheckpoints = false`): las paredes azules
   casi transparentes eran para probar y hacían ver la pista sin terminar
   (se ven en las capturas de antes). Siguen funcionando igual.
4. **Arco de salida y meta** (ConstruirPista, ConfiguracionPista.Arco): dos
   pilares afuera de los muros, un cartel a cuadros con el nombre de la pista
   (se lee de los dos lados) y la línea del piso a cuadros. No choca y queda más
   alto que la barrera invisible. Captura después en la Pradera.
5. **Lobby con aspecto de corral** (ConstruirPista, ConfiguracionPista.Lobby):
   muros de tablas de madera con postes y travesaño, ruedo de tierra en el
   centro (sin escalón: no choca), cartel "Mulita Racing" con un subtítulo en el
   lado al que miran las mulitas, fardos de pasto en las esquinas y banderas con
   los colores de las mantas. Los muros tienen la misma medida que antes. Capturas
   antes y después desde arriba y desde la altura de una mulita.
6. **Selector de mulita** (SelectorMulita): en pantallas chicas, el cuadradito
   de color tapaba la primera letra del nombre ("/lulita parda", visto en la
   captura de antes). Ahora el nombre va en su propio texto, a la derecha, y el
   cuadradito muestra el color del cuerpo con una franja del color de la manta.
7. **Tienda** (TiendaCliente): el botón "Cerrar" quedaba afuera del panel (el
   alto se calculaba a mano y no lo contaba) y "Sin skin (colores de tu mulita)"
   se cortaba debajo de su botón. Ahora el panel mide solo su alto
   (AutomaticSize), el texto dice "Sin skin" y los nombres se achican si no
   entran. Además: borde dorado, filas con fondo, muestra con el color de la crin
   de borde y el panel un poco más arriba para no tapar tanto el velocímetro.
   Capturas antes y después.
8. **Pantalla final** (PantallaFinal): tarjeta con borde dorado, título y
   nombre de la pista, podio con esquinas redondeadas y la tabla en columnas
   alineadas (puesto, nombre, tiempo, monedas) con tu fila marcada. Arreglos de
   paso: el fondo oscuro no cubría la franja de arriba (ahora IgnoreGuiInset), y
   al limpiar la pantalla de la carrera anterior se borraba también la escala
   del celular (desde la segunda carrera la pantalla final salía sin achicar en
   el teléfono). La tarjeta se ajusta a la cantidad de corredores. Capturas
   antes y después.
9. **Panel de carrera con esquinas redondeadas** (InterfazCarrera), como los
   demás recuadros (poder, tutorial, tienda). Visto en la captura del Cañón.
10. **Textos del mismo tamaño en el celular** (SelectorMulita, TiendaCliente,
    PantallaFinal): con `TextScaled` y `UITextSizeConstraint`, el límite no se
    achica con la escala del celular, y en el emulador del iPhone 14 unos nombres
    salían más grandes que el resto y otros más chicos ("Mulita tordilla"). Ahora
    tienen tamaño fijo y, si no entran, terminan en "…". El selector es un poco
    más ancho para que "Mulita tordilla" entre entera, y el panel de la tienda
    bajó para no tapar en el celular el aviso de la cuenta del lobby. Capturas
    en el emulador del iPhone 14: lobby, tienda, carrera y pantalla final.

## Resumen de la cuarta tanda

**Hecho y visto en Studio:** mulitas con forma de mula y una manta de color
distinto cada una (se distinguen de lejos), paisaje y ambiente propio en cada
pista (luz, aire y nubes que cambian despacio en el lobby), arco de salida con
el nombre de la pista, lobby tipo corral con cartel, y menús terminados
(selector, tienda, pantalla final y panel de carrera), revisados también en el
emulador del iPhone 14. Todo con piezas propias, sin nada de la tienda.
Capturas antes y después de cada cambio.

**Rendimiento (8 mulitas, Pradera):** 0,93 ms de scripts y 2,54 ms de física
por cuadro en el servidor, 17,7 kbps; casi igual que antes aunque las piezas
pasaron de ~830 a ~1740. Detalle en `docs/pruebas-studio.md`.

**Carreras completas:** Pradera (96,8 s y 90,3 s) y Cañón (87,3 s y 92,5 s)
sin errores ni caídas. **El Glaciar no lo terminó el jugador** con el piloto
automático (3 intentos; patina en el hielo y llega tarde al cierre). Las IA sí
lo terminan siempre, sin errores, y el paisaje no choca con nada.

**No se pudo probar:** varios jugadores (entrar tarde, salir a media carrera,
poderes entre jugadores, guardado de cada uno), toques reales y mando, y el
rendimiento en un teléfono de verdad. La lista para Aatenea está en
`docs/pruebas-studio.md`.

**No se tocó (como se pidió):** el manejo, B5 y el duelo de tiempo.

## Quinta tanda — Glaciar, sonido, impacto, IA y duelo (26/12/2026)

### Registro de cambios

1. **Glaciar** (ConfiguracionCarrera, Partida): ¿patina de más el hielo o
   falla el piloto automático? Falla el piloto automático. En Studio, el camino
   del Glaciar tiene el mismo roce que las otras pistas, y las 7 IA (que manejan
   con la misma física) no chocaron en ninguna curva. Pero el Glaciar tiene las
   curvas más cerradas del juego, así que una persona que frena tarda más: el
   cierre allí es ahora "ganador + 45 s" (antes 30). La prueba de pistas
   comprueba que el cierre por pista nombre una pista real y nunca dé menos
   tiempo. Ver decisión 72. Probado en Studio: el piloto automático terminó
   el Glaciar en 106,0 s con la IA ganando en 62,4 s (con el cierre viejo, a
   los 92,4 s, habría quedado "No terminó"); el cierre se vio en 44,9 s.
2. **Sonido** (SonidosCarrera, PreferenciasSonido, ConfiguracionSonido,
   Opciones; aviso `AvisoEfecto` desde ControlPoderes y ServicioMulitas):
   cascos de tu mulita (más rápidos con la velocidad), galope perfecto, débil y
   perdido, golpes, un sonido por poder (más bajo si pasa lejos), cuenta
   regresiva, "¡YA!", meta y una música por pista que cambia despacio. Solo
   audio de la biblioteca oficial de Roblox (decisión 73). El botón de efectos
   ahora es "Opciones": efectos, sonido (100/60/30 %/apagado) y música
   (100/50 %/apagada). Probado en Studio: los 15 audios cargan; en una carrera
   sonaron cuenta (3), "¡YA!", meta, golpes, los 5 poderes, galope perfecto y
   perdido, y la música cambió de pista; los clics en Opciones bajan el volumen
   de verdad. No probado: el galope débil (mismo código que los otros) y si se
   oye bien en parlantes reales (Studio no deja escuchar desde aquí).
3. **Impacto** (ImpactoCarrera, SacudidaCamara, ConfiguracionImpacto;
   AparienciaMulita y CamaraMulita): todas las mulitas se inclinan hacia adentro
   en las curvas y rebotan al trotar; en el aire levantan o bajan la nariz y al
   aterrizar se hunden y levantan polvo; al usar rebuzno o herradura se
   encabritan; al recibir un golpe se tambalean con polvo y estrellitas. Si le
   pasa a tu mulita (o chocas un muro), la cámara tiembla un poco. Sin
   destellos (partículas que no brillan y se desvanecen despacio) y con
   "efectos reducidos": sin temblor ni partículas, movimientos al 40 %.
   Probado en Studio: las IA se inclinan en las curvas (hasta ~12°, captura en
   la Pradera); un golpe hizo tambalear a una IA hasta 17° y se calmó en 0,6 s,
   con polvo; la masa de la mulita no cambió (las piezas no pesan) y la consola
   quedó sin errores. No medido con exactitud: el temblor de cámara (se ve en
   juego, pero no se puede medir desde aquí por separado del movimiento
   normal) y el encabritado y el aterrizaje (pasan en carrera, no los capturé).

   De paso: en Studio había quedado todo duplicado (dos copias del plugin de
   Rojo conectadas a la vez crearon dos veces cada archivo nuevo; con dos
   scripts "Principal" corrían dos partidas y no aparecían mulitas). Se
   desconectaron las dos, se borraron las copias y Rojo las volvió a crear
   desde src/ con un solo plugin. No se tocó código dentro de Studio.

4. **Duelo de tiempo** (ReglasDuelo, ControlDuelo, ConfiguracionDuelo,
   DueloCliente; cámara lenta en ManejoArcade; botón DUELO en
   ControlesTactiles; `ControlGalope.gastarEstamina` y `darTurbo`; remotos
   PedirDuelo, TeclaDuelo y AvisoDuelo). Q, el botón B del mando o DUELO en el
   celular empiezan un duelo (cuesta 40 de estamina). Todas las mulitas van en
   cámara lenta ≈1,35 s, los demás tienen 0,35 s para unirse y después hay 1 s
   para apretar 5 flechas (flechas, WASD, cruz del mando o botones en el
   celular). El servidor juzga cada tecla. Quien más acierta gana un turbo de
   7 por acierto; un empate arriba se anula. Las IA también empiezan duelos, se
   unen y aprietan con las mismas reglas. Todo en ConfiguracionDuelo, con el
   interruptor `Activado`. El documento `duelo-de-tiempo.md` describía otro
   modo (fantasmas): se hizo lo del pedido (decisiones 78 a 85).
   - Pruebas nuevas (`pruebas/ReglasDuelo.prueba.luau`, 19.308
     comprobaciones): empate (arriba se anula, abajo no importa, dos completos,
     nadie acierta), desconexión (se va el que ganaba, se deshace un empate,
     se van todos), lag (dentro del margen vale, fuera no y no es error, con lag
     y mismos aciertos no pierde), trampas (antes de ver la combinación, todas
     de golpe, probar todas, datos raros, pasarse del largo) y las IA. En
     `ReglasVelocidad.prueba.luau`: cámara lenta + turbo del ganador en bajada,
     sin castigo.
   - Probado en Studio: un duelo empezado con Q se unió con 4 IA y llegó la
     combinación; con respuestas automáticas a 0,15 s por tecla, el servidor
     contó los aciertos, la pantalla las pintó y se apagó el color; un empate
     de 5 contra 5 se anuló; las IA solas hicieron duelos y ganó la que más
     acertó. La validación de velocidad no castigó a nadie (consola sin
     avisos). Carreras con el duelo activado, con el piloto automático:
     Pradera terminada en 94,5 s, Cañón en 90,2 s y 92,8 s, Glaciar en 110,8 s
     (en otras quedó "No terminó" por choques del piloto automático, sobre todo
     en la primera vuelta, con mucho tráfico).
   - Ajustes tras probar: con 4 flechas había empates seguidos y se unían 5
     IA, así que pasaron a 5 flechas y se unen menos. La espera entre duelos
     subió de 6 a 12 s (con 6 había unos 4 duelos por carrera y todo se hacía
     lento). Mientras dura el duelo, la mulita mantiene su giro en vez de ir
     recta, para no irse contra el muro en una curva.
   - No probado: el mando y el celular de verdad (los botones B, la cruz y los
     botones táctiles están programados pero no tengo un mando ni un celular;
     el emulador no se usó para esto) y un duelo entre dos personas de verdad
     (solo jugador + IA).

5. **Dificultades de la IA** (ConfiguracionIA). 15 carreras antes del cambio
   (5 por pista, piloto automático en el lugar del jugador). Promedio de
   tiempo por dificultad (difícil / normal / fácil) y victorias:
   - Pradera: 79,4 / 83,7 / 85,4 s; ganó la difícil 4 veces, normal 1, fácil 1.
   - Cañón: 73,3 / 75,2 / 79,3 s; difícil 4, normal 1.
   - Glaciar: 74,9 / 76,8 / 81,4 s; normal 2, difícil 2.
   Estaban parejas (5 a 7 s entre la mejor y la peor), pero la difícil ganaba
   casi siempre. Se bajó la difícil y se subió la fácil (decisión 93). Después
   del cambio (1 carrera por pista):
   - Pradera: 75,3 / 81,8 / 87,8 s; ganó una difícil (Bataraz).
   - Cañón: 76,5 / 78,9 / 80,9 s; ganó una difícil (Chispa), por 0,7 s.
   - Glaciar: 83,2 / 83,5 / 84,4 s; ganó una fácil (Ñata).
   Siguen en orden, con menos distancia. No probado: solo 3 carreras después
   del cambio (muestra chica) y con una persona real en vez del piloto
   automático, que es peor que un jugador normal (sus tiempos: 98,9 s en el
   Cañón y 111,8 s en el Glaciar; quedó "No terminó" en la Pradera).

## Sexta tanda — misiones, récords, poderes, skins y cuarta pista (26/12/2026)

### Registro de cambios

1. **Misiones diarias, récords y mejores tiempos** (ReglasProgreso,
   EventosProgreso, ServicioTiempos, PanelProgreso, ConfiguracionProgreso;
   ServicioDatos, Partida, ControlGalope, ControlPoderes, ControlDuelo; remoto
   AvisoProgreso). Botón "Misiones" en el lobby (debajo de "Tienda"): las 3
   misiones de hoy con su avance, los 8 mejores tiempos de cada pista y tu
   récord. Aviso arriba al cumplir una misión o batir tu récord. Todo lo cuenta
   el servidor; el cliente solo lo muestra. Decisiones 86 a 89.
   - Pruebas nuevas (`pruebas/ReglasProgreso.prueba.luau`, 1.554
     comprobaciones): misiones del día (siempre las mismas, sin repetir, todas
     salen alguna vez, cambio de día justo a la hora), avance y cobro una sola
     vez, misiones de una pista, cantidades raras, datos guardados inflados o
     inventados, récords (mejor, peor, igual, imposibles) y que comprar o sumar
     monedas no borre los récords.
   - Probado en Studio: al entrar se publicaron las misiones del día; ganar un
     duelo cumplió "Gana un duelo de tiempo" y se cobró sola (+60); al terminar
     el Glaciar en 107,75 s llegó "¡Nuevo récord!", se guardó el récord y la
     tabla de mejores tiempos (OrderedDataStore real, desde Studio) lo mostró.
   - No probado: dos servidores a la vez escribiendo la tabla, el cambio de día
     con el juego abierto (está en las pruebas, no en Studio) y la tabla con
     muchos jugadores.
2. **Dos poderes absurdos y 8 skins** (ConfiguracionPoderes, ControlPoderes,
   ReglasPoderes, Mulitas, ManejoArcade, ServicioMulitas, InterfazPoder,
   ConfiguracionSonido; ConfiguracionTienda y TiendaCliente).
   - **Bostezo contagioso**: medio segundo después de usarlo, los rivales
     cercanos se duermen 2,5 s (60 % de velocidad, cartel "Zzz").
   - **Poncho giratorio**: un poncho gira a tu alrededor 4 s y ningún poder te
     toca.
   - **8 skins**: Dulce de leche, Yerba, Sandía, Cebra, Atardecer, Tormenta,
     Chicle y Lava (150 a 380 monedas). La lista de la tienda ahora se
     desplaza. Decisiones 90 a 92.
   - Pruebas: radio del bostezo, valores con sentido, cada poder con su sonido
     y su nombre; la prueba de la tienda revisa los precios nuevos (ninguna
     skin pide más de 15 carreras).
   - Probado en Studio (carreras con IA): un bostezo durmió a 3 rivales a la
     vez; dos ponchos protegieron 4 s y ningún golpe tocó a la mulita
     protegida en ese tiempo (el siguiente golpe llegó después). Consola sin
     errores.
   - No probado: comprar las skins nuevas una por una (usan el mismo código que
     las 6 de antes) y desplazar la lista con el dedo en un celular.
3. **Cuarta pista: Volcán** (ConfiguracionPista, ConstruirPista; música en
   ConfiguracionSonido y misión "Termina 2 carreras en el Volcán"). Basalto,
   lava, casi de noche. La vuelta es la más larga (~1.700 studs) y tiene una U
   que se puede cortar por un puente angosto sin muros (20 de ancho, 120 de
   largo en vez de 416). Para subir al puente hay que entrar por un hueco del
   muro y doblar 90°. Decisiones 94 a 96.
   - Pruebas: la prueba de pistas revisa la pista nueva como las otras (curvas,
     pendientes, checkpoints, que no se cruce con las demás) y además el
     atajo (sin checkpoints en lo que salta, extremos sobre su tramo, más
     angosto que el camino, hueco dentro del tramo).
   - Probado en Studio: la pista se construye (puente, huecos del muro de
     12 + 20 + 12, franjas de lava) y se corrió una carrera completa con 7 IA
     sin errores: la IA tardó de 103,7 a 117,0 s.
   - Cambio tras probar: primero al tramo le faltaba el muro entero y el
     puente medía 16. El piloto automático se caía por el costado del puente,
     y así podía caerse también quien no tomaba el atajo. Ahora el muro tiene
     solo el hueco del puente, y el puente mide 20.
   - **No probado: cruzar el puente entero.** Con el piloto automático que
     uso para probar, en 3 carreras del Volcán: siguió de largo y chocó el
     muro después del hueco (la mulita sigue deslizando mientras dobla), entró
     en diagonal y se cayó por el costado, y una vez llegó a la mitad del
     puente antes de caerse; también se trabó contra la punta del muro en la
     entrada. Al darle una línea de persona (doblar antes, por afuera)
     mejoró, pero no llegó a cruzar. Es un piloto torpe (gira de golpe y no
     corrige el derrape), así que esto no prueba que una persona no pueda,
     pero tampoco que pueda. Hay que probarlo a mano (docs/para-publicar.md);
     si resulta casi imposible, ensanchar el puente o el hueco.
4. **Auditoría de todo lo nuevo** (duelo, misiones y récords, poderes, skins,
   Volcán), leído como si fuera código de otra persona. Arreglado (decisiones
   97 a 99):
   - **Media: se podía "ganar" un duelo solo.** Si nadie se unía, el que lo
     empezaba ganaba turbo y avanzaba la misión "Gana un duelo". Ahora hacen
     falta 2 participantes; si no, se anula y se devuelve la estamina
     (ReglasDuelo, ControlDuelo, ControlGalope, DueloCliente; 3 pruebas
     nuevas). Probado en Studio: 4 duelos sin rivales se anularon y la
     estamina volvió (por ejemplo, de 25 a 72).
   - **Media: el duelo se quedaba con el botón B del mando siempre**, también
     en los menús, donde B sirve para salir. Ahora solo en carrera.
   - **Media: los datos guardados no decían de quién eran.** Ahora cada
     escritura (datos del jugador y tabla de tiempos) incluye el UserId, para
     que Roblox pueda borrarlos si el jugador lo pide (RTBF). Probado en
     Studio: el almacén de datos muestra el UserId del jugador como dueño.
   - De paso (baja): el puente del Volcán (decisión 95) y el aviso sobre el
     orden de las pistas (decisión 96).
   - Revisado sin problemas: el servidor decide todo en el duelo y en las
     misiones (el cliente solo manda teclas o pedidos), los récords usan el
     tiempo del servidor, el panel lee el JSON con pcall, la tela del poncho
     no pesa ni choca, y todos los golpes pasan por la protección del poncho.
   - No probado: el botón B con un mando real y la escritura de la tabla de
     tiempos con el UserId (en esta sesión no hubo récord nuevo; usa el mismo
     mecanismo que el almacén de datos, que sí se probó).
5. **Rendimiento con 8 mulitas y una carrera en cada pista.** En Studio,
   8 mulitas (7 IA + el piloto automático en tu lugar), con poderes y
   duelos. Dos rondas completas a las 4 pistas (8 carreras, más otras 4
   antes del último cambio del Volcán), todas terminadas, con la consola del
   servidor sin errores ni avisos. Medido durante cada carrera (servicio
   `Stats`):
   - Cuadros por segundo: 33 a 37 de media en las 4 pistas; el peor cuadro,
     de 90 a 220 ms.
   - Dónde se va el tiempo de un cuadro: scripts 0,7 a 1,4 ms, física 2 a
     3,3 ms, dibujar 14 a 33 ms. O sea, lo que frena es dibujar, no el
     código del juego.
   - Piezas en el mundo: ~2.150 a 2.600 según la pista. Memoria: ~1.000 a
     1.300 MB (Studio completo, con el editor; la primera medición de cada
     sesión sale más alta, ~2.000 MB, mientras Studio carga).
   Conclusión: el código aguanta 8 mulitas con mucho margen. Los ~35 cuadros
   por segundo son de Studio, donde la misma computadora hace de servidor,
   de jugador y de editor, y los peores cuadros coinciden con mis capturas de
   pantalla y consultas desde fuera. No cambié nada: no hay un cuello de
   botella en el juego que arreglar. Lo que sí conviene medir es un celular
   real (docs/para-publicar.md).
   - Tiempos de la IA en el Volcán: de 103,7 a 133,6 s (la vuelta más larga);
     la última llegó 21 s después de la ganadora, dentro del cierre de 30 s.
   - El piloto automático terminó el Cañón (89,7 a 99,4 s), el Glaciar (110,4
     a 119,8 s) y la Pradera (91,0 s). En el Volcán quedó "No terminó"
     (intenta el atajo y se cae; ver punto 3). Las carreras igual se
     cerraron bien con su tiempo límite.
   - No probado: un servidor real de Roblox, un celular y más de un jugador
     de verdad.
6. **`docs/para-publicar.md`**: lo que falta para publicar (cuestionario de
   madurez, página del juego, jugadores por servidor, registrar el formato de
   claves para el derecho al olvido, un solo plugin de Rojo) y lo que conviene
   cambiar en el código antes de crecer (controles al Input Action System,
   esperar a que el jugador termine de cargar). Además, la lista de lo que
   tienes que probar tú: mando, celular, otra persona, sonido, el atajo del
   Volcán, las misiones al cambiar el día y las skins nuevas.

## Séptima tanda — atajo del Volcán y 3 carreras por pista (26/12/2026)

### Registro de cambios

1. **Por qué el piloto automático no cruzaba el puente**: no era el puente.
   El script de manejo del jugador (ManejoMulita) seguía corriendo junto al
   piloto automático, con las teclas sueltas y el rumbo de la largada. Así,
   cada cuadro había dos manejos: el piloto doblaba y ManejoMulita volvía a
   llevar la velocidad hacia el rumbo viejo. Por eso entraba al puente en
   diagonal y caía. Con ManejoMulita apagado durante la prueba (solo en la
   sesión de Play: el juego no cambió), el piloto llama al mismo manejo que
   un jugador, sin teletransportar ni tocar la física. Cruzó el puente
   entero en las 3 vueltas de una carrera (123,4 s, 3º), y en total 6 veces
   con el puente viejo y 4 con el nuevo. No hubo que cambiar ancho, ángulo
   ni huecos: el hueco en cada muro mide lo mismo que el puente (20).
2. **Atajo contra camino normal** (ConfiguracionPista): con el puente en
   z = 250, el atajo ahorraba 3,6 s por vuelta (6,4 s contra 10,0 s): mucho.
   Se movió a z = 310 (decisión 103). Ahí, en vueltas sin duelo: atajo 8,69 y
   8,67 s, camino normal 9,49 s, unos 0,8 s menos por vuelta. En una vuelta
   con duelo en cámara lenta la diferencia fue de 0,2 s (9,99 contra 10,23).
   Una caída a propósito costó 13,59 s (unos 3,4 s más que ir por la U). Al
   caer se reaparece en (74, 103, 206): sobre la pista, en el checkpoint de
   la entrada de la U, antes del puente. La prueba de las pistas sigue
   comprobando que no haya checkpoints dentro del atajo, así que no sirve
   para saltarse ninguno. Las IA nunca cayeron (no usan el atajo).
   No probado: cruzarlo a mano con teclado, mando o celular. El piloto frena
   a 28 studs/s en el puente; una persona más rápida puede caerse más (o
   ganar algo más de tiempo).

3. **3 carreras en cada pista, con duelo y poderes** (ValidarVelocidad,
   ReglasVelocidad, Autorizaciones, ConfiguracionMulita): 12 carreras
   seguidas (Pradera, Cañón, Glaciar y Volcán, 3 veces cada una), con el
   puente viejo, más 3 en el Volcán con el puente nuevo.
   - Tiempos del piloto automático: Pradera 101,6 / 81,0 / 71,5 s (en la
     primera arrancó tarde); Cañón 72,1 / 66,0 / 75,6; Glaciar 74,8 / 73,2 /
     72,9; Volcán 123,4 / 113,7 / 124,5, y con el puente nuevo 115,1 / 116,2
     / 120,8. Ganadores de la IA: 71,8 a 81,3 s en las tres primeras pistas y
     106,5 a 112,6 en el Volcán.
   - Caídas: solo las del jugador en el puente (2 a propósito y 2 sin
     querer). Las IA no cayeron nunca.
   - Errores en la consola: ninguno. Duelos: 55 terminados (ganados, empates
     y "solo" anulados).
   - Castigos: 4 injustos, todos por choques con una IA (decisión 104): 3 en
     la cresta del Volcán y 1 en la largada de la Pradera. Arreglado: el
     toque de una IA autoriza velocidad extra. Con el arreglo, una vuelta
     completa a las 4 pistas tuvo 0 castigos y 0 errores.
   - Las carreras terminan cuando llegan todos los jugadores, sin esperar a
     las IA (decisión 24): por eso muchas IA salen "No terminó". No es un
     error.
   No probado: el arreglo con jugadores que empujan a otros jugadores (solo
   cuentan las IA, a propósito), y si alguien sin trampa recibe un castigo
   por un choque entre dos personas. El castigo "recorrió a 67 (máximo 66)"
   de la prueba con varios jugadores quedó sin explicar.

## Octava tanda — varios jugadores, primera vez, monedas y memoria (26/12/2026)

### Registro de cambios

1. **Ritmo de monedas** (ConfiguracionTienda, prueba de la tienda): la
   primera skin (Nieve) baja de 100 a 60 monedas, unas 3 carreras llegando a
   mitad de tabla. Las demás no cambian: de 5,8 a 14,6 carreras llegando 4º
   (tabla completa en la decisión 100). Prueba nueva: la primera skin en 3
   carreras o menos llegando 5º, y no en una sola carrera llegando 1º.
   No probado en Studio: comprarla con exactamente 60 monedas (usa el mismo
   código de compra que ya estaba probado).
2. **Prueba con varios jugadores en Studio** (ServicioDatos, ServicioTiempos):
   la documentación de StudioTestService dice que se puede (hasta 8
   jugadores simulados, sumar jugadores a mitad de prueba y hacer salir a
   uno). Se hizo una prueba con 2 jugadores con piloto automático, y luego:
   - Entrar tarde: Player3 entró en plena carrera del Glaciar, esperó en el
     lobby con 0 monedas y corrió la siguiente (Volcán, 7º, +15). Sin errores.
   - Salir a media carrera: Player2 salió en la vuelta 2 del Volcán. Su mulita
     desapareció, la carrera siguió con 7 y no figura en los resultados. Sin
     errores.
   - Poderes: los 3 los usaron (Player2, 4 en carrera y media).
   - Duelo: los duelos entre los dos jugadores funcionan. Como los dos
     pilotos aprietan todo bien, empatan 5 a 5 y se anulan; también hubo
     duelos "solo" anulados.
   - Guardado: las monedas suman bien (Player1: 5 + 15 + 26 = 46) y el
     guardado de Player2 quedó escrito al salir (22 monedas, su récord del
     Glaciar y la misión).
   - Error encontrado y arreglado: los tiempos de los jugadores de prueba
     (ids negativos) iban a la tabla de récords real, y el guardado de
     "jugador_-2" quedaba a nombre de la cuenta 2 de Roblox (decisión 101).
     Se borró a mano lo que escribió la prueba.
   - Un castigo de velocidad a Player3 ("recorrió a 67 studs/s, máximo 66")
     que no se pudo explicar: no había registro de dónde iba.
   No probado: el arreglo de los ids negativos en una segunda prueba con
   varios jugadores (las pruebas automáticas pasan; el cambio es chico), y
   salir y volver a entrar con el mismo jugador (Studio da un id nuevo a cada
   jugador que suma).
3. **Pantalla de celular** (default.project.json): con el simulador de
   dispositivos en un iPhone 6 Plus (736 × 414, de los más chicos), en
   horizontal todo se lee: el texto más chico es el de monedas, unos 10 px.
   En vertical el panel de posición quedaba debajo del botón Opciones, así
   que la pantalla queda fija en horizontal (decisión 102).
   No probado en Studio: la orientación fija. Rojo no la aplicó en vivo (los
   cambios del archivo de proyecto se aplican al conectar Rojo); `rojo build`
   sí la incluye.
4. **Recorrido de alguien que entra por primera vez** (sin cambios de código
   aparte de los puntos 1 y 3): lobby, tutorial, primera carrera, pantalla de
   resultados, tienda y misiones, en pantalla de computadora y en el iPhone
   6 Plus simulado.
   - Lobby: dice cuánto falta y en qué pista se corre, y muestra las 4
     mulitas, la tienda y las misiones. Se entiende. El cartel de madera se
     lee poco con la luz del Volcán (anotado en para-publicar).
   - Tutorial: los consejos salen uno a la vez arriba, cortos y según el
     control que se usa ("¡Agarraste un poder! Aprieta E para usarlo").
   - Resultados: podio, tiempos y "+22 mon." resaltado en la fila propia.
   - Tienda y misiones en el celular: todo se lee; precios en verde, la skin
     puesta en dorado, misiones con su progreso y premio.
   - Botones táctiles en el celular simulado: entran todos sin taparse entre
     sí ni con el velocímetro.
   - Nada pedía simplificarse más allá de la primera skin más barata (punto
     1) y la pantalla horizontal (punto 3).
   No probado: comprar tocando de verdad (en el simulador, el mouse no cuenta
   como dedo; la compra usa el mismo código ya probado antes) y el tutorial
   con mando.
5. **Memoria y rendimiento tras 10 carreras seguidas** (sin cambios): se
   midieron 12 carreras seguidas en una misma sesión de Play, con 8 mulitas.
   - Servidor: memoria total de 2104 MB en la primera carrera a 1021 MB en la
     última (baja, no sube); memoria de instancias fija en 112,5-113 MB;
     cantidad de instancias fija (4843 a 4860 según la pista).
   - Cliente: 34 a 40 cuadros por segundo, peor cuadro de 71 a 224 ms; la
     interfaz pasa de 348 a 416 piezas en la primera carrera (se crean los
     carteles la primera vez) y después queda fija en 416.
   - Errores: ninguno. No hubo nada que arreglar: nada se acumula.
   No probado: más de 12 carreras, ni la memoria en un celular.
6. **Lista para publicar** (docs/para-publicar.md): separada en lo que ya
   está, lo que tiene que hacer Aatenea y lo que tiene que probar a mano.

## Novena tanda — pruebas repetidas sin el doble manejo (26/12/2026)

### Registro de cambios

1. **Empujones** (ReglasVelocidad, ConfiguracionMulita): revisado el arreglo
   de la decisión 104. Ahora la velocidad propia de la mulita tiene que
   explicar el camino recorrido (un teletransporte no tiene velocidad), y lo
   que deja el toque de una IA dura 0,5 s en vez de unos 2,5 (decisión 105).
   Pruebas nuevas en `ReglasVelocidad.prueba.luau`: empujón legítimo de 2 s,
   6 empujones seguidos (sin castigo y sin acumularse), teletransporte de 80
   studs durante un empujón, pasitos pegada a una IA, y mantener 80 studs/s
   después de un toque (castigados). Probado en Studio: una carrera en la
   Pradera con 8 mulitas sin castigos ni avisos.
2. **Qué pudo afectar el doble manejo** (el manejo del jugador encendido
   junto con el piloto automático, en todas las pruebas de las tandas 3 a 6:
   los pilotos auto.lua a auto8.lua no lo apagaban). Solo cambia cómo maneja
   TU mulita en la prueba; no las IA, ni el servidor, ni el rendimiento.
   - **Afectado y corregido — cierre del Glaciar** (decisión 72): se alargó
     a 45 s porque el piloto llegaba tarde. Repetido con el piloto corregido
     (3 carreras): 80,6 s, 74,9 s y 74,2 s, a 0,3-6,7 s de la ganadora.
     Vuelve a 30 s (decisión 106).
   - **Afectado, se mantiene — en un duelo la mulita conserva su giro**
     (decisión 83): se eligió porque el piloto chocaba en el Glaciar al ir
     derecho. La prueba era falsa, pero la razón vale sola: mientras aprietas
     las flechas del duelo no puedes doblar, e ir derecho en una curva te
     lleva al muro.
   - **Afectado, se mantiene — ancho del puente del Volcán** (decisión 94,
     de 16 a 20): se ensanchó porque el piloto se caía. En la séptima tanda,
     ya con el piloto corregido, se cruzó 13 veces con 2 caídas: arriesgado
     pero posible, que era lo pedido. No se volvió a probar con 16.
   - **Por revisar — dificultades de la IA** (decisión 93): los tiempos de
     las IA no dependen de cómo maneja tu mulita, salvo por choques con ella
     y porque la carrera se corta cuando llegan todos los jugadores. Se
     repiten las 3 carreras por pista (punto 3).
   - **No afectados**: el castigo por golpe de velocidad en 0,1 s (decisión
     67, un choque con una IA), las 5 flechas y la espera del duelo (los
     duelos de las IA), el rendimiento y la memoria, la posición del puente
     (decisión 103) y el arreglo de los empujones (104), medidos ya con el
     piloto corregido.
   - **Tiempos tuyos anotados en las tandas 3 a 6** (por ejemplo "Glaciar
     110,8 s" o "No terminó"): no valen, eran del piloto con doble manejo.
3. **Castigo sin trampa con la regla nueva** (ValidarVelocidad): en el
   Glaciar, la regla de la decisión 105 castigó al piloto ("se movió 73 studs
   y su velocidad explica 48"). Un registro en el servidor mostró que las 4
   diferencias de más de 10 studs coincidían con un cambio de dueño de la
   física (el golpe de un poder). Ahora la medición empieza de cero en ese
   cambio (decisión 107). Comprobado en Studio: en las 9 carreras de la
   décima tanda (punto 5), con este arreglo, ningún castigo.
4. **Pruebas repetidas con el piloto corregido** (sin cambios en las IA):
   - Glaciar, 3 carreras con tu mulita llegando: 80,6 s, 74,9 s y 74,2 s
     (y 73,5 s en una cuarta), a 0,3-6,7 s de la ganadora. Ver punto 2 y
     decisión 106.
   - Dificultades, 14 carreras completas (3 o 4 por pista; en esas, el
     piloto frena antes de la meta para no cortar la carrera). Promedio
     difícil / normal / fácil: Pradera 83,5 / 83,8 / 86,9 s; Cañón 77,8 /
     82,5 / 83,1; Glaciar 75,8 / 82,8 / 82,6; Volcán 113,6 / 116,4 / 120,5.
     Gana la difícil 10 de 14 (Chispa, 8), la normal 3 y la fácil 1. Las IA
     no se cambiaron (decisión 108).
   - Tu mulita con el piloto corregido queda entre las IA: Pradera 76-96 s,
     Cañón 71-89 s, Volcán 114-115 s.
   - Avisos: 2 castigos al piloto sin trampa, los dos con el código de antes
     del arreglo del punto 3 (uno de la regla nueva en el Glaciar, que llevó
     a ese arreglo, y uno de "golpe de velocidad" de 173 studs/s en el Cañón,
     que no se volvió a ver en las 9 carreras con el arreglo del punto 3; no
   quedó confirmado qué lo causó). Ningún error del juego.

## Décima tanda — velocímetro, súper turbo, bate y objetos rompibles (26/12/2026)

### Registro de cambios

1. **Velocímetro alrededor de la mulita** (Velocimetro, GalopeCliente,
   ConfiguracionInterfaz): el arco de rayitas de abajo al centro pasa a un
   anillo en el suelo, alrededor de tu mulita, abierto hacia adelante.
   Verde hasta la máxima, naranja con el galope (y se agranda), arcoíris con
   el súper turbo (y se agranda más). Abajo queda un cartel chico con el
   número y la estamina (decisión 109). Visto en Studio: el anillo sigue a la
   mulita, se inclina con las rampas, no tapa el camino de adelante y cambia
   de color con el galope y el súper turbo. La primera vez el hueco quedó a
   la derecha (la cara de arriba de un SurfaceGui está girada distinto de lo
   que supuse); se corrigió y se volvió a ver.
   No probado: un celular de verdad (el cartel es la mitad de ancho que el
   velocímetro de antes, así que ocupa menos).
2. **Súper turbo más loco** (EfectosSuperTurbo, CamaraMulita,
   SonidosCarrera): colores más vivos y más contraste, bordes arcoíris que
   corren por los cuatro lados (el centro queda libre), la cámara que se mece
   y "respira", un "¡zing!" al empezar y la música más aguda y "girando"
   (flanger) mientras dura (decisión 110). Sin destellos: las pruebas exigen
   4 s o más por vuelta de colores, poca inclinación y entradas suaves. Visto
   en Studio (súper turbo puesto a mano para la captura): bordes, tinte,
   cámara inclinada y anillo arcoíris; con "Efectos: reducidos" en Opciones
   queda solo el aviso "¡SÚPER TURBO!".
   No probado: cómo suena (no escucho el audio de Studio; el flanger y el
   cambio de tono son de la API de audio oficial y no dieron errores) ni si
   el vaivén marea a alguien en una pantalla grande.
3. **Poder nuevo: bate absurdo** (ControlPoderes, ReglasPoderes,
   ConfiguracionPoderes; sonido e impacto): un bate de madera se estira hasta
   la mulita de justo adelante y la manda a volar (un salto de unos 9 studs,
   pierde la mitad de la velocidad y a los 0,9 s vuelve a manejar). Si vas
   primero, le pega al aire (decisión 111). Pruebas nuevas en
   `ReglasPoderes.prueba.luau`: a quién le pega, que la mande hacia arriba
   sin darla vuelta, que el salto no pase la barrera de los muros ni los
   checkpoints, que el golpe entre en la autorización y que vuelva pronto.
   Visto en Studio (4 carreras, IA y piloto): se usó 7 veces, se estiró
   20 a 29 studs cuando había alguien cerca y golpeó 2 veces, sin castigos
   ni errores.
   No probado: que el golpeado sea un jugador (en esas carreras el bate
   siempre le tocó a una IA; un jugador pasa por el mismo aplicarImpulso que
   la herradura, que sí se vio muchas veces sin castigo).
4. **Objetos que se rompen** (ServicioRompibles, ReglasRompibles,
   PedazosRompibles, ConfiguracionRompibles; sonido): fardos de pasto
   (Pradera), vasijas de barro (Cañón), muñecos de nieve (Glaciar) y rocas
   de piedra pómez (Volcán), 33 en total, cerca de los muros. No chocan ni
   dan premio; el servidor decide cuándo se rompen, cada cliente dibuja los
   pedazos (sin física) y vuelven a los 8 s (decisión 112). Pruebas nuevas
   en `ReglasRompibles.prueba.luau`: dónde va cada uno, cuándo se rompe, que
   ninguno quede en la parrilla, en el puente del Volcán, fuera del camino o
   en el carril de las cajas. Visto en Studio: en 4 carreras se rompieron 86
   (el piloto iba a buscarlos), los pedazos se borran solos, y la cantidad
   de piezas del mundo no crece de carrera en carrera.
5. **Una carrera por pista con 8 mulitas, y rendimiento** (sin cambios):
   dos vueltas completas a las 4 pistas con todo lo nuevo (más una Pradera
   de más), 7 IA y el piloto en tu lugar, con poderes, duelos y súper turbo.
   - Castigos: ninguno. Errores del juego: ninguno.
   - Tu mulita terminó en la última vuelta: Pradera 75,3 s (1.º), Cañón
     82,4 s, Glaciar 75,1 s (2.º) y Volcán 113,8 s (2.º). En las dos
     Praderas anteriores quedó "No terminó" (llegó más de 30 s después de la
     ganadora: golpes de poderes y, en la primera, se desviaba a buscar los
     objetos rompibles).
   - Servidor, durante la carrera (última vuelta a las pistas): 30 a 38
     cuadros por segundo, scripts 1,1 a 1,6 ms y física 4,1 a 7,8 ms por
     cuadro, igual que antes de los cambios (0,9 a 1,5 ms y 4,7 a 5,9 ms).
     Piezas: unas 4.900 (50 más que antes: los 33 objetos y el anillo), sin
     crecer de carrera en carrera. Memoria de Studio de 2.050 a 1.600 MB
     (baja, no sube).
   No probado: un celular de verdad, ni un servidor de Roblox.


## Undécima tanda — mulas parejas y castigos del Cañón (27/12/2026)

La PC se apagó a mitad de esta tanda. Al volver (27/12): nada dañado;
quedaban sin commit `RegistroVelocidad`, `ReglasRegistro` y el cambio de
`CastigoActivado` a `Modo` en ConfiguracionMulita, sin enganchar (por eso
`comprobar.sh` fallaba). Se terminaron, no se descartó nada. Studio y Rojo
volvieron a conectar (una sola copia de Rojo, sin duplicados) y el Play
arrancó sin errores.

### Registro de cambios

1. **Registro de la validación de velocidad y modo "solo registrar"**
   (puntos 2 y 3; RegistroVelocidad, ReglasRegistro, ValidarVelocidad,
   ServicioMulitas, ControlPoderes, ControlGalope; decisión 113). Cada
   sospecha escribe una línea `[Velocidad] …` en la consola del servidor con
   pista, posición, velocidad, límite, estado y los últimos golpes, saltos,
   poderes, turbos, reapariciones y toques de IA. `Modo = "SoloRegistrar"`
   queda puesto (solo informa, no castiga) y en `docs/para-publicar.md` está
   anotado que hay que volver a "Castigar" antes de abrir al público. Pruebas
   nuevas en `ReglasRegistro.prueba.luau` (26). Como mucho un informe cada
   2 s por jugador (los de en medio se cuentan: "y 8 sospechas más").
   Visto en Studio: una trampa a mano (mulita a 300-400 studs/s desde el
   cliente) en "SoloRegistrar" deja el informe y la mulita sigue; en
   "Castigar" dice CASTIGADO y la mulita vuelve atrás (se probó y se volvió a
   dejar "SoloRegistrar").

2. **Chispa ya no gana siempre: nombres mezclados y personalidades** (punto
   1; ReglasIA, ControladorIA, ConfiguracionIA; decisión 114).
   - Causa: los nombres y las dificultades se repartían en orden fijo, así
     que Chispa era SIEMPRE la 3ª IA = difícil, y salía 4ª (la otra difícil,
     Bataraz, salía 7ª). Las mulitas (parda, tordilla…) tienen la misma
     física, así que el modelo no influye.
   - Medido: 7 carreras con todas las IA en difícil (el nombre solo decidía
     el lugar de salida): Chispa no ganó ninguna; ganaron Canela 3, Tero 2 y
     Pocha 2. Puesto medio por lugar de salida: 2º→4,4, 3º→5,3, 4º→4,1,
     5º→2,4, 6º→3,7, 7º→4,9, 8º→3,1. Salir adelante no decide la carrera.
   - Arreglo: los nombres se mezclan en cada carrera, y cada nombre tiene
     una personalidad (una ventaja y una contra sobre su dificultad: Chispa
     galopa mucho pero falla más, Canela dobla bien pero galopa poco…).
   - Medido otra vez, 7 carreras en difícil con nombres mezclados: ganaron
     Canela 2 (Volcán, Cañón), Pocha 2 (Pradera, Cañón), Chispa 1 (Pradera,
     por 0,05 s), Rulo 1 y Bataraz 1 (Glaciar). Nadie domina y cada una
     gana en pistas distintas. La difícil sigue siendo la difícil (las
     personalidades cambian hasta un 50 % un solo número; ver la copa con
     dificultades mezcladas, más abajo).

## Duodécima tanda — modo copa (27/12/2026)

### Registro de cambios

1. **Copa: 4 pistas seguidas con puntos, tabla y podio** (ServicioCopa,
   ReglasCopa, ConfiguracionCopa, PanelCopa, PantallaFinal, Partida,
   ControladorIA, tienda; decisión 115). Se vota en el lobby; la carrera
   suelta sigue. El servidor lleva los puntos, resuelve empates, quien sale
   y quien entra a mitad. Premio: monedas por puesto final y la skin
   exclusiva "Campeona" al ganador (sin Robux). Pruebas nuevas en
   `ReglasCopa.prueba.luau` (80) y en `ReglasTienda.prueba.luau` (la skin
   exclusiva no se compra, se regala una vez y se puede poner).
   Visto en Studio: dos copas completas con 8 mulitas (el jugador con el
   piloto automático, con poderes y duelos), sin errores ni castigos. En la
   primera ganó una IA (Tero, 34 pts) y el jugador cobró +140 como 2º; en
   la segunda ganó el jugador (34 pts): +200 y la skin guardada. La primera
   mostró que las IA sacaban 0 cuando la carrera se cortaba al llegar el
   jugador; se corrigió y la segunda ya repartió bien. Capturas: votación,
   resultados con "Copa: carrera 3 de 4", tabla del lobby y podio final.
   OJO: en Studio el jugador es tu cuenta real, así que tu cuenta tiene la
   skin "Campeona" y las monedas de estas pruebas.
   No probado: con 2 o más personas (votos distintos, entrar y salir a mitad
   de copa); ver docs/pruebas-studio.md.
2. **"La carrera empieza en -0"** (InterfazCarrera): en el último instante
   del lobby el aviso decía "-0" (math.ceil de un número negativo chico da
   un cero negativo). Ahora dice 0. Visto en una captura del lobby.

## Decimotercera tanda — jugar con amigos (27/12/2026)

Meta: que corran hasta 8 personas reales; las IA solo llenan lugares vacíos.

### Al retomar tras el apagón
- Studio se reinició con el apagado: Rojo quedó desconectado (se volvió a
  conectar solo la copia de la nube, sin duplicados). La herramienta de Play
  del MCP quedó trabada en "Start play hasn't finished yet" y no se recuperó
  en toda la sesión: **lo de esta tanda NO se probó en Studio todavía**.
- La prueba del puente del Volcán con ancho 16 (punto 4 de la undécima) no se
  pudo correr: se deshicieron los cambios temporales y queda en 20 (lo que
  ya estaba medido: atajo 8,7 s contra 9,5 s de la U). Pendiente.
- Punto 2 de la undécima (10 carreras en el Cañón para el "173 studs/s"):
  tampoco se pudo correr; el registro queda puesto (modo "solo registrar").

### Registro de cambios
1. **Sala de espera** (ServicioSala, ReglasSala, SalaEspera, que reemplaza
   al panel de la copa): lista de quién corre (✓ si está listo) y cuántas IA
   llenan; botón "¡Listo!" (si todos están listos, la cuenta baja a 3 s);
   votación de pista (empates: gana la que tocaba por turno); votación de
   carrera o copa (la de antes); "Invitar amigos" con la invitación oficial
   de Roblox (SocialService, solo si el dispositivo puede). Quien llega
   durante la cuenta regresiva toma el lugar de la IA de más atrás; si no
   hay IA, mira la carrera (la cámara sigue a la que va primera) y corre la
   siguiente. Solo cuentan los jugadores que ya cargaron (Player.Presence:
   en celular puede haber un anuncio antes de entrar). En los resultados de
   una carrera suelta, botón "Revancha en esta pista" (vota esa pista y
   queda listo). 37 pruebas nuevas (ReglasSala: votos, empates, listos,
   cuenta, cuántas IA, entrar en la cuenta, puestos llenos, salidas).
   Comprobado: tipos, pruebas y construcción. **Sin probar en Studio.**

2. **Conexión lenta en el control de velocidad**: se encontró un castigo
   injusto. Si el servidor deja de recibir posiciones un rato (mal
   internet), ve la mulita quieta en el mismo lugar y, al volver la
   conexión, la ve saltar adelante: con un corte de 1,5 s ya marcaba
   "recorrió a … studs/s" (46 sospechas en la prueba; con 3 s, 121). Ahora
   una posición idéntica a la anterior con la mulita en movimiento se toma
   como dato viejo y no se guarda: la distancia se divide por el tiempo que
   pasó de verdad. Pruebas nuevas: cortes de 0,5, 1,5, 3 y 8 s sin castigo;
   saltar 400 studs aprovechando un corte, castigado; quieta y después
   teletransporte a pasitos, castigado. Sin probar con el simulador de red
   de Studio (el Play del MCP siguió trabado).

3. **Duelo con mal internet**: dos teclas que llegaban a menos de 0,06 s
   una de otra hacían ignorar la segunda, y la siguiente se comparaba con la
   flecha equivocada: error por culpa de la conexión (con lag, los mensajes
   llegan amontonados). Ahora cuentan en orden, como si llegaran separadas.
   Se corrigió también una prueba que pasaba por casualidad ("adivinar a lo
   loco" usaba justo la combinación correcta). El margen de 0,2 s para las
   teclas tardías no se cambió: con mucho ping el duelo es más difícil (se ve
   y se responde tarde), pero no castiga. Revisado y sin cambios: el galope
   mide el tiempo entre dos mensajes del mismo jugador (el retraso parejo se
   anula); los poderes y golpes los decide el servidor.

4. **docs/prueba-con-amigos.md**: guía para probar con 2 personas y luego
   con 4 a 8 (sala, invitar, listo, votos, revancha, entrar tarde, entrar
   en la cuenta, salir a media carrera, copa, conexión mala, qué mandar).

### Pendiente en cola (anotado por si la sesión se corta)
Todo lo que falta necesita Studio, y el Play del MCP quedó trabado desde el
apagón ("Start play hasn't finished yet"); hay que cerrar y abrir Studio.
- (Studio volvió a funcionar: la sala de espera ya se vio en pantalla.)
- Probar en Studio la revancha, mirar la carrera y entrar
  en la cuenta (con 1 jugador; con 2, usar "Servidor y clientes").
- Conexión lenta con el simulador de red de Studio (movimiento, choques,
  poderes, duelo, velocidad).
- Undécima tanda: punto 2 (10 carreras en el Cañón) y punto 4 (puente del
  Volcán, ancho 16 o 20).
- (Decimocuarta tanda "carromula": hecha, ver más abajo.)

## Decimoquinta tanda — duelos de flechas (27/12/2026)

Reemplaza el duelo de tiempo (tecla Q, estamina, ventana para unirse, "el
primer error corta"). Detalles en docs/decisiones.md (119).

1. **Reglas** (ReglasDuelo): 8 flechas de 0,7 s a 0,35 s, fallar no corta,
   gana quien acierta más, empates comparten premio, cero aciertos sin
   premio, margen de lag según el ping (0,05 a 0,15 s), respuestas antes de
   0,12 s no valen. Pruebas: fallar y seguir, empates, desconexión, lag,
   trampas, IA por dificultad (Fácil 3,3 · Normal 5,0 · Difícil 6,5 de 8).
2. **Evento "LAS PALABRAS NO IMPORTAN"**: una vez por carrera, entre el 30 %
   y el 70 %; premios súper turbo demencial, fuerte y medio.
3. **Poder "¡Pique!"**: reta a hasta 3 rivales a 60 studs; sin nadie no se
   gasta; turbo fuerte al ganador; "¡METIÓ EL PIQUE!" o "¡DEJÓ EL PELERO!".
4. **Durante el duelo**: cámara lenta, la mulita maneja sola (RutaPista),
   sin golpes, sin castigos de velocidad. Celular: deslizar el dedo.
5. Tutorial (consejos del pique y del duelo), misión "Gana un duelo", textos.

### Probado en Studio
- Una carrera por pista (Pradera ×2, Cañón, Glaciar, Volcán) con los dos
  duelos: un evento por carrera, piques entre IA y con el jugador, empates
  compartiendo premio, sin errores en la consola y sin informes de
  velocidad. El piloto de prueba no se cayó durante los duelos.
- Capturas en PC (flecha, franjas del pique, premio) y en un iPhone 17 Pro
  simulado (flecha; la capa del dedo se activa y la ayuda dice "Desliza").
- Ajustes por lo visto: entre duelos 15 s (con 6 s hubo 5 piques en un
  minuto), el pique sale menos en las cajas, la flecha más arriba (tapaba
  la mulita), las franjas debajo del panel de posición, el podio del
  evento en dos líneas.

### Sin probar
- Deslizar el dedo de verdad (el simulador no manda toques desde aquí).
- "Efectos reducidos" en pantalla, y el aviso de 1,5 s en captura (la
  captura llega tarde; el texto sí se comprobó desde el cliente).
- Con 2 personas reales y con lag real.

## Decimocuarta tanda — carromula (27/12/2026)

Cada corredor es un carromula: la mulita tira de una carreta de madera con
llantas de carro y el conductor sentado adelante con las riendas. Solo la
base, con piezas simples. Detalles en docs/decisiones.md (120).

1. **Carreta por partes** (ConfiguracionCarreta, ArmarCarreta): Carroceria,
   Ruedas, Varas, Arnes, Asiento, Toldo (apagado), Adornos y Estela, cada
   una en su carpeta y su función. Solo aspecto: no pesa ni choca (la masa
   de la mulita no cambió: 50,4 con y sin carreta).
2. **Conductor** (ConductorMulita, ConductoresSentados): el avatar real del
   jugador, escalado y sentado; las IA, uno simple con sombrero.
3. **Vaivén** (VaivenCarreta): atrasada en las curvas, inclinación,
   traqueteo, cabeceo en saltos y pendientes, tambaleo en golpes, ruedas
   que giran. Solo en pantalla.
4. **Tamaños**: cámara más lejos y alta (más cerca en la cuenta regresiva),
   anillo alrededor de todo el carromula, filas de la parrilla y del lobby
   a 16. El podio y la tienda son pantallas 2D: no hubo que cambiarlos.
5. **Skins por partes** (EstilosCarreta, campo Partes de las skins): sin
   tocar los datos guardados; Dorada dora las ruedas.

### Probado en Studio
- Carreras completas con 8 carromulas en Pradera (×3), Cañón, Glaciar y
  Volcán: sin errores en la consola, sin informes de velocidad, sin
  atascos (0 reversas del piloto de prueba); en los duelos la mulita se
  manejó sola sin trabarse.
- Capturas de lado, de frente y con la cámara de juego (PC), y en un iPhone
  17 Pro simulado: lobby, carrera, aviso del evento y cuenta regresiva.
- Rendimiento: 27,5 cuadros/s con carretas contra 30,8 sin ellas, en Studio.

### Sin probar
- Rendimiento en un celular de verdad y con 8 jugadores reales (8 avatares
  pesan más que 1 avatar y 7 IA).
- Avatares raros (muy grandes, R6, con ropa en capas): se escalan a 4,4 de
  alto, pero no se vieron en pantalla.
- El panel del pique no cambió (usa la foto de la cara del jugador, no el
  avatar sentado); no se volvió a capturar en esta tanda.

## Decimoquinta tanda — rendimiento y calidad gráfica

Sin mecánicas nuevas ni cambios de manejo. Detalle y números en
decisiones.md, entrada 121.

1. **Qué pesa más**: medido por separado (paisaje, pista, otras pistas,
   carretas, sombras, efectos, partículas, interfaz) con la misma cámara y 8
   carromulas. El cuello de botella es la CPU; lo que más crece son los
   carromulas (piezas y animación).
2. **Recortes**: los carromulas lejanos o fuera de cámara no se animan, las
   ruedas giran solo de cerca, los detalles chicos no se dibujan de lejos,
   el polvo fuera de cámara no sale.
3. **Calidad en Opciones**: Automática, Alta, Media, Baja. Solo cambia el
   dibujo en tu pantalla.
4. **Contador de cuadros por segundo** en Opciones, apagado al empezar.
5. **Antes y después** en las 4 pistas con evento, pique y súper turbo:
   igual o mejor en Pradera, Cañón y Glaciar; Volcán un poco abajo en Alta
   (33 contra 36) e igual en Media. Peores cuadros mejores en todas.
6. **Límites de piezas** por carromula y por pista: decisiones.md, 121.
7. **Capturas** en docs/capturas/: frente, lado, cámara de juego y parrilla.

### Probado en Studio
- 5 carreras con el código de antes y 9 con el nuevo (Alta y Media), sin
  errores en la consola. Las filas de Opciones cambian bien con el mouse.

### Sin probar
- En un celular de verdad (el contador está para eso) y con 8 jugadores
  reales (8 avatares).
- Que la Automática suba de nivel: Studio nunca llega a 50 cuadros/s.

## Decimosexta tanda — poder Triple acierto y pista Cielo

Detalle en decisiones.md, entradas 122 (Triple acierto) y 123 (Cielo y copa).

1. **Poder Triple acierto**: sale de las cajas. Tres pruebas de aguja
   seguidas, cada una más difícil; se aprieta el botón del poder (E, X del
   mando, PODER en el celular) en la zona dorada. 1, 2 o 3 aciertos dan
   turbo chico, medio o brutal. Dial violeta a la derecha. El servidor juzga
   con margen por lag; las IA lo usan según su dificultad; nunca a la vez
   que un duelo.
2. **Pista Cielo** (la 5ª, al final de la lista para no tocar récords):
   rampas grandes, dos saltos larguísimos con viento que empuja hacia
   arriba, al centro y hacia adelante (nunca más que la velocidad máxima),
   islas flotantes y nubes. Quien se cae reaparece antes de la rampa.
3. **Votación** con 5 botones; **copa** de 4 carreras: la votada y 3
   sorteadas entre las otras 4.
4. **Problemas encontrados en Studio y arreglados**: Rojo tenía scripts
   duplicados (dos plugins conectados); las mulitas reaparecían a mitad del
   salto (el control de "flotar sobre el vacío" no contaba el techo del
   viento); algunas se iban de costado o volaban muy lento (centrado e
   impulso del viento); la columna de viento casi no se veía.

### Probado en Studio
- Triple acierto con teclado real (E) y automático: 3 aciertos → +55, sin
  apretar → 3 fallos y nada. Las IA lo usaron muchas veces, nunca durante un
  duelo.
- 12 carreras seguidas con el código final (piloto automático, IA, duelos,
  poderes): 3 en Cielo + 1 suelta en cada otra pista + una copa (Cielo,
  Pradera, Cañón, Glaciar; Volcán quedó afuera en el sorteo). 188 saltos
  en el viento, 0 reapariciones, 0 errores en la consola, 0 informes de
  velocidad (ningún castigo).
- Muchas IA "NT": es lo de siempre, la carrera termina cuando llegan todos
  los jugadores reales. El Cielo tiene 50 s tras el ganador (las otras 30).
- Rendimiento con 8 carromulas en Studio (cuadros/s, promedio de la
  carrera): Pradera 30,0 y 32,8; Cañón 30,5 y 30,8; Glaciar 31,7 y 34,4;
  Volcán 29,8; Cielo 30,0, 21,5, 22,0 y 33,4. Las dos de 22 no se
  repitieron: con la cámara quieta, Cielo da lo mismo con o sin vientos,
  rayitas o islas (33 cuadros/s), y por zonas ninguna baja de 28. Son
  menos que las de la tanda 15 (33–36), pero no se midió igual (ahora con
  piloto automático, monitores y el poder nuevo); queda para repetir.
- Capturas: cielo-salto.jpg (tres carromulas en el viento),
  cielo-desde-arriba.jpg, votacion-5-pistas.jpg, triple-acierto-pc.jpg.

### Sin probar
- En un celular de verdad (el botón PODER del Triple acierto se probó solo
  con mouse/teclado y el simulador no se usó) y con varios jugadores
  reales.
- El Triple acierto con lag real alto (el margen se probó en las pruebas
  de luau, no con lag simulado).
- La música del Cielo es la de la Pradera más aguda: falta elegir una.

## Decimoséptima tanda — primera y tercera persona

Detalle en decisiones.md, entrada 124. Sin cambios de manejo, choques,
velocidad ni diseños.

1. **Primera persona** desde los ojos del conductor: se ven las manos, las
   riendas, el lomo y las orejas, y la pista. Solo en tu pantalla no se
   dibujan tu cabeza, tu pelo, tu sombrero ni tus collares, y la cabeza y
   las orejas de tu mulita se ven medio transparentes (si no, escondían a
   los rivales de adelante).
2. **Cambiar de vista**: V, R1 del mando o el botón VISTA del celular, y la
   fila "Vista" de Opciones; se recuerda mientras dura la sesión.
   **Mirar atrás** (mientras se mantiene): Q, L1 o el botón ATRÁS, en las
   dos vistas.
3. **Sin mareos**: la cabeza sigue a la mulita suave y sin giros bruscos en
   golpes o caídas; fila "Cámara" en Opciones (normal, suave, quieta), y
   con "Efectos reducidos" queda casi quieta.
4. **Tercera persona** más alta y cercana: ahora se ve tu mulita desde
   atrás. Un carromula pegado a la cámara se ve transparente.

### Probado en Studio
- Con teclas de verdad (V y Q) y con clics en Opciones: las dos vistas,
  mirar atrás en las dos, las filas nuevas (las 7 filas entran).
- Carreras con piloto automático en las 5 pistas en las dos vistas (saltos
  del Cielo, golpes de poderes —66 en una sesión—, reapariciones cada 45 s,
  un duelo forzado y el Triple acierto): 0 errores en la consola.
- Las flechas del duelo, el anillo del galope, la velocidad y el panel de
  poderes se leen en primera persona (son de la pantalla, no del mundo).
- Cuánto se ve (punto 5): primera persona 0,83 rivales y 58 % de la pista;
  tercera 1,15 y 71 %. Antes de aclarar la cabeza de la mulita, la
  primera veía la mitad.
- Rendimiento igual en las dos vistas: primera persona 31,6 (Pradera) y
  31,8 (Cielo); tercera 30,0–34,2 en las 5 pistas (cuadros/s con 8
  carromulas).
- Celular simulado (Samsung Galaxy A16): los botones VISTA y ATRÁS entran
  sin taparse con los demás ni con el velocímetro; primera persona se ve
  bien.
- Capturas: primera-persona.jpg, primera-persona-rampa-cielo.jpg,
  primera-persona-mirar-atras.jpg, tercera-persona-y-opciones.jpg,
  tercera-persona-mirar-atras.jpg, carromula-cercano-transparente.jpg,
  movil-primera-persona.jpg, movil-tercera-persona.jpg.

### Sin probar
- Tocar VISTA y ATRÁS con el dedo (el simulador no manda toques desde
  aquí), el mando de verdad (R1 y L1) y un celular de verdad.
- Si marea a alguien de verdad: falta que lo pruebe gente.
- Las medidas de cuadros/s de la primera tanda de carreras se tiraron: el
  piloto automático cambiaba una copia de la preferencia, no la del juego,
  y todas esas carreras eran en tercera persona.

## Decimoctava tanda — que se entienda y que no falle

Detalle en decisiones.md, entradas 125 a 127, y en auditoria.md ("Auditoría
de lo nuevo desde la copa"). Sin mecánicas, pistas ni diseños nuevos.

1. **Práctica de la primera vez** en el corral, en 5 pasos: manejar por 3
   arcos, un galope perfecto, agarrar una caja y usar el poder, un duelo de
   flechas y un Triple acierto. Empieza sola la primera vez, se puede saltar,
   se recuerda en tus datos y se repite desde Opciones ("Práctica: repetir").
   No da premios y quien practica no cuenta para la largada.
2. **Ayudas de la primera vez**: la primera vez que te toca cada poder o
   duelo, arriba sale una línea con qué hace y su botón según juegues con
   teclado, mando o celular. Se guarda y no se repite. Los botones del
   poder, el duelo y el Triple acierto también cambian según el dispositivo.
3. **Textos** revisados: los 47 textos de ayudas y práctica entran en dos
   líneas (medido); sin teclas viejas (la Q que queda es la de mirar atrás);
   "punto de control" en vez de "checkpoint".
4. **Auditoría** de lo nuevo desde la copa: dos arreglos (límite de mensajes
   por conexión; ayudas que no salen en la práctica) y 6 cosas menores
   anotadas.
5. **Guía para probar con amigos** reescrita: cómo invitar, qué probar en 20
   minutos y qué preguntarles.

### Probado en Studio
- La práctica completa con piloto automático: 3 arcos, galope perfecto,
  caja, poder usado con la E de verdad, duelo (8 de 8), Triple acierto (3
  de 3) y el final. Queda "Practica" en los datos y al volver a entrar no
  empieza sola. Repetir desde Opciones y "Saltar práctica" funcionan; el
  lobby espera mientras el único jugador practica.
- Reaparecer en medio de un duelo, agarrar otro poder durante un Triple
  acierto y cambiar de vista tres veces en un salto del Cielo: sin errores.
- **3 copas seguidas con IA** (12 carreras, 161 poderes usados, 17 duelos):
  0 errores. Memoria Luau del cliente entre 862 y 915 MB sin subir; objetos
  en el mundo iguales cada vez que se vuelve a una pista (Volcán 3215,
  3210, 3205). Cuadros/s entre 30 y 39, salvo una carrera en 26 mientras
  corrían las comprobaciones en la misma computadora.
- **Guardado**: monedas, skins, skin equipada y récords se guardan al salir
  (con el servidor andando) y se cargan iguales al volver. Al final la
  cuenta de prueba quedó exactamente como estaba antes de esta tanda
  (5853 monedas, skin Nieve, sin ayudas vistas).
- Captura: practica-arcos.jpg.

### Sin probar
- La práctica en un celular o con mando de verdad (los textos por
  dispositivo se eligen con PreferredInput, que en Studio da teclado).
- Dos personas a la vez: una practicando y otra corriendo.

## Decimonovena tanda — poderes nuevos

### Qué cambió
1. **MaxSpeed** (lata de energizante) reemplaza al Triple acierto: las tres
   pruebas de tiempo seguidas, sin pausa, cada una más difícil; fallar una
   no corta las demás. Hay un lugar por acierto para tu voz
   (ConfiguracionSonido.VozMaxSpeed).
2. **Peñón** (en vez de la herradura): rueda, salta, levanta polvo y se
   rompe contra los muros.
3. **Varilla de aluminio**: trampa en el piso que choca a cualquiera,
   también a su dueño, con un "¡CLANG!" que se oye lejos. Se salta.
4. **Batazo** (en vez del bate): un muñeco de madera persigue al de
   adelante; tres golpes de aviso y en el tercero te manda a volar, salvo
   que aprietes el poder justo en ese golpe.
5. **La gorra del Pupi** (nuevo aspecto del poncho): mula, carreta y
   corredor cambian de color suave, con luz, estela y gorra; se apaga de a
   poco al final.
6. **Martillo del Trueno** (círculo de aviso y golpe en el piso), **Tapa de
   olla** (rebota hasta en 3 rivales) y **Caldero** (escudo de un golpe).
7. **Equilibrio**: los de atrás reciben más poderes fuertes; 1,5 s de
   protección después de salir volando; como mucho 3 ataques grandes a la
   vez.
8. Ayudas de la primera vez y sonidos (con licencia) para cada poder;
   pruebas nuevas en ReglasPoderes (2900 comprobaciones).

### Probado en Studio
- **Una carrera por pista** (Cielo, Pradera, Volcán, Glaciar, Cañón) con 8
  mulitas: 0 errores en servidor y cliente. Las IA usaron los 14 poderes
  (289 veces en total) y yo 12 de ellos con el botón de verdad.
- MaxSpeed: las 3 pruebas seguidas (cada una cierra cuando abre la
  siguiente); 3 de 3 da el súper turbo completo, menos aciertos dan menos.
- Batazo contra mí: cartel "¡ESQUIVA! E en el 3.er golpe" con los puntos;
  apretando en el tercer golpe, 4 de 4 esquivados; apretando antes, 9 de 9
  golpes. Las IA también esquivan a veces.
- Peñón que se rompe contra muros, varilla chocada por otros (y la de las
  IA), martillo que avisa y golpea 0,9 s después, caldero que bloquea un
  golpe y se rompe, gorra con colores, luz, estela y gorra en la cabeza.
- La cuenta de prueba quedó exactamente como antes de la tanda (5853
  monedas, sin ayudas vistas).
- Capturas: poder-gorra-y-caldero.jpg y ayuda-varilla.jpg.

### Sin probar
- Celular y mando de verdad (el esquive del batazo usa el mismo botón del
  poder; en Studio se probó con teclado).
- Dos personas a la vez (la varilla de una chocada por la otra, el sonido
  metálico que oyen los cercanos).
- La voz de MaxSpeed: falta grabarla (ConfiguracionSonido.VozMaxSpeed).

## Vigésima tanda — eventos y sensación de carrera

### Qué cambió
1. **Meteorito**: uno por carrera, en un momento al azar y nunca durante un
   duelo. Una sombra que crece y un círculo rojo que se llena avisan 2 s
   antes dónde cae (apunta adonde va a estar alguien, siguiendo la pista);
   quien queda adentro sale volando y queda un cráter con borde de rampa
   que dura 10 s y se desvanece.
2. **Sensación de velocidad**: el campo de visión se abre según la
   velocidad, pasan líneas de viento finas, los cascos levantan polvo y
   suenan más fuerte con turbo. El súper turbo tiene líneas de colores, el
   doble de densas, y abre más la vista.
3. **Golpes con peso**: vuelta entera en el aire, cámara que tiembla más y
   golpe grave en la propia mulita; el control vuelve en 0,8 s como mucho.
4. **Rebufo**: 0,8 s detrás de un rival da 6 studs/s más mientras sigues
   detrás y 1,2 s después, con aviso "¡Rebufo!". La validación lo permite.
5. **Última vuelta**: aviso grande "¡ÚLTIMA VUELTA!" (entra creciendo, sin
   parpadear) y la música se acelera a 1,12. Con una sola vuelta sería en
   el último tercio (hoy todas tienen 3).
6. Todo respeta "Efectos reducidos", "Cámara" y la calidad gráfica. Ayudas
   de la primera vez para el meteorito y el rebufo.

### Probado en Studio
- Antes de cada prueba se comprobó que el cambio había llegado a Studio.
  Rojo tenía los dos complementos conectados (cada archivo nuevo quedaba
  duplicado): se desconectaron, se borraron los 18 duplicados y quedó uno.
- **Meteorito**: aviso, sombra, roca que cae y cráter de rampa (capturas
  meteorito-aviso.jpg y meteorito-crater.jpg). A quienes estaban a 7-8
  studs del centro los lanzó; al que pasó a 16, no. Durante un duelo se
  negó a caer. Con el streaming, las piezas llegaban tarde a la pantalla:
  se arregló con modelos persistentes. En línea recta caía fuera del camino
  en las curvas: ahora sigue la pista.
- **Una carrera por pista** con 8 mulitas y piloto automático: 0 errores.
  "¡ÚLTIMA VUELTA!" en las 4 pistas que llegaron a la vuelta 3, música a
  1,12, 2 rebufos y 4 meteoritos.
- Campo de visión 75 (base 70) a 45 studs/s, líneas y polvo encendidos;
  la vuelta en el aire se vio al recibir un golpe.
- **Cuadros por segundo** (8 mulitas, promedio y peor segundo):

  | Pista   | Antes       | Después     |
  |---------|-------------|-------------|
  | Cielo   | 38,4 (23,0) | 29,8 (19,8) |
  | Pradera | 36,4 (30,8) | —           |
  | Volcán  | 39,7 (34,9) | 31,7 (22,4) |
  | Glaciar | 36,4 (31,8) | 30,5 (25,5) |
  | Cañón   | 38,4 (32,9) | 28,6 (25,5) |

  La baja NO viene de la tanda: en la misma carrera, apagando partículas y
  scripts nuevos, da igual (29,8 contra 29,0; 32,3 contra 32,5). Studio
  llevaba horas abierto (1,2 GB). Hay que volver a medir con Studio recién
  abierto. (En Pradera la medición de "después" duró 4 s: no cuenta.)

### Sin probar
- La música acelerada y los sonidos nuevos, de oído (solo se comprobó el
  valor de velocidad de la música).
- Las opciones "Efectos reducidos", "Cámara quieta" y calidad Baja una por
  una en Studio (están en las pruebas de ReglasSensacion).
- Celular y mando de verdad; dos personas a la vez.

## Vigesimoprimera tanda — manejar durante el duelo

### Qué cambió
1. En el evento y el pique sigues manejando mientras respondes; ya no hay
   manejo automático.
2. Opciones → **Manejo**: WASD (por defecto) o Flechas. En un duelo, las
   elegidas solo manejan y las otras solo responden; fuera, las dos
   manejan. Se guarda en tus datos.
3. Mando: la palanca maneja y la cruz responde. Celular: botones de girar a
   la izquierda y deslizar en la mitad derecha, con dos dedos a la vez; los
   botones de la derecha se esconden durante el duelo.
4. Ayuda suave: si no tocas la dirección, la mulita gira hacia la pista con
   medio giro como tope; en cuanto giras, mandas tú. No acelera por ti.
5. Una tecla apretada al empezar (o al terminar, o al cambiar la opción) no
   cuenta ni deja la mulita girando hasta que la sueltes.
6. La flecha muestra ▲▶▼◀ o W A S D según la opción, y el texto dice "las
   flechas" o "W A S D". Flecha y aviso subieron al cielo (no tapan el
   camino).
7. Pruebas nuevas (ReglasManejo y ReglasTienda): las dos opciones, teclas
   sostenidas y cambio de opción a mitad de carrera, más la ayuda.

### Probado en Studio (con teclas de verdad)
- Comprobado antes que el cambio había llegado (0 duplicados, 21 remotos).
- **WASD**: las flechas respondieron; A, D y S, apretadas dentro del tiempo
  de una flecha, no contaron; W sostenida siguió acelerando.
- **Flechas**: W A S D respondieron (fallo, acierto, fallo) y las flechas
  no contaron; flecha arriba sostenida siguió acelerando. El aviso dijo
  "Responde cada flecha: W A S D". La fila de Opciones y el atributo
  guardado cambiaron a "Flechas".
- **Flecha sostenida al empezar**: el duelo terminó 0 de 8 (no contó) y la
  mulita no siguió girando; tampoco giró al terminar con la flecha todavía
  apretada. Sin tocar la dirección, la ayuda la fue enderezando.
- Las IA siguieron corriendo en cámara lenta y respondiendo (podio con IA).
- Flecha en el cielo en 3.ª y 1.ª persona (capturas duelo-flecha-tercera,
  duelo-flecha-primera y duelo-aviso-wasd).
- **Una carrera por pista** con 8 mulitas: 0 errores en servidor y cliente,
  7 duelos y 5 meteoritos. Cuadros/s: Cielo 29,5 · Pradera 29,1 · Volcán
  29,0 · Glaciar 27,8 · Cañón 29,4 (igual que la tanda 20 en el mismo
  Studio cansado).
- La cuenta de prueba quedó exactamente como antes de las dos tandas.

### Sin probar
- Celular y mando de verdad (Studio no simula el mando, y en el simulador
  los clics no cuentan como toques en los botones del juego).
- En la carrera por pista corría el piloto automático (no el script de
  manejo); el manejo de verdad en el duelo se probó a mano en 4 pistas.
- Que la opción se recuerde entrando de nuevo al juego (se comprobó que se
  guarda en los datos y vuelve como atributo, no saliendo y entrando).

## Vigesimosegunda tanda — cuadros por segundo, Manejo guardado, efectos reducidos y sonidos chistosos

### Cuadros por segundo (Studio recién abierto, calidad Alta, 8 carromulas)
Mismo piloto automático en las 5 pistas, Play reiniciado entre mediciones.
Se cambió de versión con `git switch` (el árbol estaba limpio, no se perdió
nada) y se comprobó en Edit que el código viejo llegó (sin ControlMeteorito,
sin PreferenciasManejo, 0 duplicados) antes de medir.

| Pista | Antes de la tanda E | Ahora (1.ª) | Ahora (2.ª) |
|---|---|---|---|
| Cielo | 32,0 | 30,6 | 31,4 |
| Pradera | 30,3 | 30,6 | 30,8 |
| Volcán | 31,4 | 30,2 | 30,7 |
| Glaciar | 30,3 | 29,9 | 30,0 |
| Cañón | 31,3 | 28,8 | 30,0 |
| **Media** | **31,1** | **30,0** | **30,6** |

- La diferencia entre versiones (0,5 a 1 cuadro) es del tamaño de la que hay
  entre dos mediciones de la misma versión.
- En una misma carrera: los scripts nuevos del cliente encendidos o apagados
  dan 30,90 contra 30,89, y las partículas de velocidad, 31,27 contra 31,35.
- Perfilador del servidor: ControlRebufo 0,1 y ControlMeteorito 0,0, contra
  1,3 de la IA.
- No hay una lentitud que corregir: no se cambió código (decisión 139).
- 0 errores en las 15 carreras.
- Al cambiar de versión, Rojo se cayó y lo volví a levantar. Al volver,
  el complemento local se había reconectado solo y había 13 duplicados:
  borré las dos copias de cada uno y conecté solo el de la nube.

### Manejo, efectos reducidos y calidad Baja
- **Manejo se recuerda**: elegí Flechas, salí del juego (se guardó
  "Flechas" en los datos) y volví a entrar. La fila decía "Manejo:
  Flechas" y el atributo también.
- **Efectos reducidos + calidad Baja**, en 2 carreras (Pradera y Cañón):
  - las líneas de viento y el polvo quedaron siempre en 0, yendo a 101
    studs/s;
  - el campo de visión no pasó de 85, que es el del galope (ya existía);
    se quitaron el extra por velocidad y el del súper turbo;
  - 0 errores;
  - 28 cuadros por segundo: en Studio, la calidad Baja no subió los
    cuadros.

### Sonidos chistosos
1. Al recibir un golpe, el corredor suelta un sonido al azar de su grupo,
   sin repetir el anterior. Además del golpe de siempre.
2. Grupos: golpe leve, salir volando, caída de la pista y tumbado en el
   último tramo. Cada uno es una lista de ID en
   `ConfiguracionSonido.Quejidos.Grupos`.
3. Tono ±12 %, 1,2 s de espera por corredor, 0,15 s entre dos cualesquiera,
   máximo 3 a la vez y 2,5 s cada uno. Se oyen más bajo según la distancia.
4. Si una lista está vacía o un audio no carga, suena el golpe de siempre y
   no hay error.
5. Opciones: "Sonidos chistosos: 100 % / 60 % / 30 % / apagados". Las filas
   pasaron de 200 a 260 de ancho.
6. `docs/sonidos.md`: ID, autor, dónde se usa y los pasos para subir
   grabaciones propias.

Probado en Studio (después de comprobar que el cambio llegó):
- los 17 audios cargaron (todos con permiso de uso);
- en 2 carreras hubo 7 golpes (SalirVolando 3, GolpeLeve 1,
  TumbadoFinal 3) y sonaron 6 quejidos; uno lo frenó la espera, que es lo
  esperado;
- cada quejido salió del grupo correcto, con el tono variado (0,93 a 1,12)
  y más bajo de lejos (0,28 a 0,90);
- 0 errores.

### Sin probar
- **Cómo suenan los audios**: mis herramientas no reproducen sonido. Los
  elegí por el nombre en la tienda. Hay que escucharlos.
- **Caída de la pista**: no hubo ninguna en las carreras; el código está
  pero no sonó en la prueba.
- **Opciones a 260 de ancho**: la captura es de antes del cambio (la fila
  partida en dos). No volví a abrir Play para no tocar otra vez la cuenta
  de prueba.
- Celular y mando.
- La cuenta de prueba quedó exactamente como antes (comprobado desde Edit).

## Vigesimotercera tanda — poderes, teclas y GO BEYOND

### Hecho
1. **Tapa de olla**: vuela de verdad, rebota en los muros y salta de un rival
   a otro, hasta 3 golpes. Cada rebote tiene sonido y chispas.
2. **Varilla de aluminio**: trae 3 cargas y se sueltan de a una. El cuadro
   dice "×3". Hay un límite de 3 en la pista por jugador y 12 en total; se
   van las más viejas.
3. **Peñón**: rueda por la pista, curvas incluidas, y se desvía un poco hacia
   el rival cercano. A quien va a golpear le avisa con un retumbo y un
   cartel. Se rompe al pegar, contra un muro o a los 6 s.
4. **La gorra del difunto Pupi**: ese es su nombre completo y dura 5 s.
5. **Teclas**:
   - T cambia de vista y R mira atrás mientras se mantiene (antes V y Q);
   - reaparecer pasa de R a **Retroceso**;
   - mando y celular quedan igual;
   - las teclas están en ConfiguracionControles.Teclas.
6. **GO BEYOND** en todo el juego.
7. **IA**: suelta las cargas cuando tiene un rival detrás y esquiva el peñón
   a veces. Pruebas nuevas en ReglasPoderes y ReglasIA.

### Probado en Studio (después de comprobar que el cambio llegó: 0 duplicados)
- **Varilla**:
  - 3 cargas, que bajan a 2, 1 y nada;
  - dos toques juntos sueltan una sola;
  - las 3 que solté las chocaron rivales que venían detrás.
- **Tapa** (a todas las IA): 5 tapas, 19 rebotes con chispas y 6 golpes. En
  el cliente llegaron los avisos de rebote para el sonido.
- **Peñón**: uno rodó 6,1 s sin alejarse más de 2 studs de la línea central
  y dobló 194° de curvas.
- **Una carrera por pista** (las 5), con todos usando poderes:
  - 0 errores en el servidor y en el cliente;
  - 65 choques con varillas, 83 rebotes de tapa y 30 avisos de peñón;
  - **nadie quedó tumbado en cadena**: ninguna mulita recibió dos golpes en
    menos de 2,2 s.
- La cuenta de prueba quedó exactamente como antes.

### Sin probar
- **Nada de lo que se ve en pantalla**: durante esta prueba Studio no dibujaba
  (RenderStepped en 0 y las capturas fallaban; la ventana estaba minimizada
  o tapada). Falta ver:
  - el "×3" del cuadro;
  - el cartel del peñón;
  - las chispas;
  - el saltito de la tapa;
  - el nombre largo de la gorra.
- **Las teclas T, R y Retroceso**: están cambiadas en el código, pero no las
  apreté en Studio.
- **Que la IA esquive el peñón**: la mayoría de los peñones les pegaban a
  rivales muy cerca, sin tiempo para esquivar. Que esquive está probado en
  las pruebas, no visto en carrera.
- Celular y mando.

## Vigesimocuarta tanda — revisar en pantalla lo de la tanda 23

Esta vez Studio sí dibujaba (60 cuadros por segundo). Antes de cada prueba
comprobé que el último cambio había llegado a Studio.

### Visto en pantalla y bien
- **Varilla**: el cuadro dice "Varilla de aluminio ×3", y con E baja a ×2.
- **Gorra**: "La gorra del difunto Pupi" entra en dos líneas en su cuadro.
  Al usarla, la mulita brilla en colores y sale el aviso "intocable".
- **Peñón**: el cartel "¡Cuidado! Un peñón va hacia ti" se lee bien (lo
  mostré a mano: el de carrera pasó muy rápido para la captura).
- **Tapa**: se ve volar y rebotar contra el muro (un disco de metal).
- **Teclas**: T cambia a la vista de cerca y vuelve, R mantenida mira
  atrás y Retroceso hace reaparecer.

### Arreglado
1. **Las chispas de la tapa no se veían nunca.** El servidor las soltaba
   con `:Emit()`, y eso no llega a las pantallas (probado: 60 partículas
   grandes soltadas desde el servidor no se vieron; las mismas desde el
   cliente, sí). Ahora cada pantalla las suelta con el aviso `TapaRebote`
   (EfectosPoderes). También las agrandé (de 0,25 a 0,5): a la distancia de
   la cámara casi no se notaban. El tamaño está en
   `ConfiguracionPoderes.Tapa.TamanoChispa`.
2. **El polvo del peñón al romperse**, mismo problema: ahora lo suelta
   cada pantalla con el aviso `PenonRoto`. La cantidad está en
   `ConfiguracionPoderes.Penon.PolvoRoto`. Las chispas y el polvo no salen
   con efectos reducidos, en calidad Baja ni fuera de cámara, como los
   golpes de ImpactoCarrera.
3. **La cámara se iba afuera de la pista** cuando la mulita chocaba de
   frente contra un muro: se veía el paisaje de afuera y la mulita no. El
   rayo que busca muros salía de un punto adelante de la mulita, que con el
   hocico contra el muro queda del otro lado. Ahora sale de la mulita
   (CamaraMulita). Probado: 6 s apretando W contra un muro, la mulita
   siempre en cámara.
4. **El consejo del primer duelo tapaba la flecha**: salía justo cuando
   aparece la flecha, en el mismo lugar. Mientras estás en un duelo, el
   consejo baja hasta debajo de la flecha y su barra (Tutorial;
   `ConfiguracionInterfaz.Tutorial.MargenBajoFlecha`). Probado con el
   evento GO BEYOND.
5. Comentarios que todavía decían "reaparecer con R".

### Sin arreglar (decisión para Aatenea)
- **"La carrera termina en N" queda tapado por la flecha del duelo** si un
  duelo coincide con la cuenta final. La flecha está arriba a propósito
  (más abajo tapa el camino). Opciones: bajar ese aviso mientras hay
  duelo, o correrlo a un costado.

### Sin probar
- Que la IA esquive el peñón en carrera (sigue igual que en la tanda 23).
- Mi propio pique no arrancó con rivales a 27 studs en una carrera;
  el evento GO BEYOND y los piques de las IA sí funcionaron. No lo
  investigué más.
- Celular y mando.
- **La cuenta de prueba no quedó como antes**: no guardé una copia al
  empezar. Las monedas pasaron de 5853 a 5923 (carreras y la misión
  "usa 5 poderes" que se cumplió durante las pruebas).

## Vigesimoquinta tanda — el Óvalo del Pelero

### Hecho
- **Sexta pista, "Óvalo del Pelero"**: óvalo de estadio con dos rectas
  de 390 studs y dos curvas de radio 85, 4 vueltas (ConfiguracionCarrera.
  VueltasPorPista), 40 studs de ancho (caben 4 carromulas). Al final de la
  lista: aparece en la votación y en la copa, y los récords de las otras 5
  no cambian (las pistas se guardan por nombre).
- **Curvas peraltadas** (PeraltePista, ConstruirPeralte): el borde de
  adentro queda a la altura de la recta y el de afuera sube hasta 16 studs.
  La superficie es una malla de triángulos (2 WedgeParts cada uno), sin
  escalones, y entra y sale de a poco en las puntas de la curva.
- **Varias líneas**: abajo es más corta; arriba, la inclinación da hasta 8
  studs/s extra que se pierden de a poco al salir (ManejoArcade,
  ConfiguracionMulita.Manejo.Peralte*). La validación de velocidad suma ese
  extra en las pistas con peralte, así que no castiga las curvas.
- **IA**: al entrar en cada curva elige abajo, al medio o arriba
  (LineasIA = -8, 0, 11); si tiene un rival justo adelante, cambia de línea
  para pasarlo (ReglasIA.elegirLinea).
- **Caos**: barriles, llantas y conos que salen volando al chocarlos
  (Vuela en ConfiguracionRompibles; cada pantalla hace volar su copia, la
  mulita no se traba).
- **Atajo de la última vuelta**: un puente por el medio con rampa y hueco.
  Dos puertas rojas lo cierran; en tu última vuelta se ponen verdes y
  transparentes y te dejan pasar (grupos de choque, ControlAtajoFinal). Si
  alguien llega al puente sin estar en su última vuelta, reaparece.
- **Estadio** (EstadioPista, EstadioCliente): tribunas con 512 personas
  que saltan, banderas que se mecen, torres de luces, pantalla gigante con
  las posiciones (las de las IA también), humo y fuegos artificiales cuando
  llega el ganador.
- **Salida lanzada**: las 8 arrancan unos 60 studs detrás de la parrilla y
  ruedan a 20 studs/s en dos filas durante la cuenta. Con la bandera verde
  ("¡BANDERA VERDE!") cada una toma el control a esa velocidad.

### Probado en Studio (Studio no dibujaba: números, no capturas)
- **3 carreras completas en el óvalo, más una con la línea corregida.**
  Ganadores: 107,7, 110,5 y 124,2 s; con la línea corregida, 94,7 s.
  Nadie se cayó de la pista.
- **Cuadros por segundo**: la simulación fue firme a 60 latidos por segundo
  en las 3 carreras. Los cuadros dibujados dieron 0 porque Studio no
  dibujaba la ventana (por eso tampoco hay capturas nuevas).
- **Líneas** (velocidad media de las IA en curva): arriba 51, al medio 47 y
  abajo 45,5 studs/s; usan todo el ancho, de -15 a +15.
- **Salida lanzada**: 20 studs/s firmes toda la cuenta, sigue a 20 en la
  bandera verde y no hay avisos de velocidad.
- **Puerta del atajo**: una mulita que no está en su última vuelta choca
  contra ella y se frena. Los grupos dejan pasar a la de la última vuelta.
- **Estadio**: la gente salta (hasta 0,8 studs, y 1,7 al festejar), las
  banderas se mecen ±18°, la pantalla muestra las 8 posiciones, salen 4
  cohetes a la vez y el humo sale a los dos lados de la meta.

### Arreglado durante las pruebas
1. **En el peralte la mulita resbalaba hacia abajo** (~18 studs/s²). La
   compensación empujaba peralte arriba solo en horizontal, y la parte que
   apuntaba contra el suelo se perdía. Ahora también corrige la velocidad
   vertical que corresponde a ese movimiento de costado. Probado: una
   mulita quieta en mitad del peralte se queda en su lugar.
2. **Las IA de abajo raspaban el muro de adentro**: la línea pasó de -12 a
   -8. El ganador bajó de ~110 a 94,7 s y las muestras lentas en curva, de
   ~25 % a 7 %.
3. **La salida lanzada le pasaba la física al jugador a mitad de la
   cuenta**: lo dejaba programado `colocar`, y la validación anotaba avisos
   sin trampa. Ahora `rodar` cancela ese paso, y la validación no mide a
   una mulita que va rodando.
4. **La pantalla gigante y el público no arrancaban** si el estadio todavía
   no había llegado al jugador: el juego usa StreamingEnabled. EstadioCliente
   ya no espera piezas: las va tomando cuando llegan y suelta las que se
   van.

### Sin probar
- **Pasar por el atajo en la última vuelta y saltar la rampa**: no se
  puede fingir la vuelta desde las pruebas. Además, las IA no toman el
  atajo.
- Cómo se ve: capturas, colores, si la pantalla se lee y los botones de
  votación con 6 pistas. Studio no dibujaba.
- Manejar de verdad en el peralte con teclado; celular y mando.
- (La cuenta de prueba quedó igual que antes: guardé una copia al empezar
  y la devolví desde un servidor de Play; 5978 monedas.)
- Los fuegos artificiales no tienen sonido, y la música del óvalo es la
  del Volcán.

## Vigesimosexta tanda — estilo de recortes, pique, menú y velocímetro

Cuadros por segundo **antes** (Volcán, calidad automática, ventana de
Studio de 1736×764): 46 en carrera y 40 durante un pique.

### Hecho
- **Piezas del estilo de recortes** (cliente): `EstiloRecortes` (colores,
  letras Oswald y Bangers, recorte con borde y sombra, entradas con
  rebote, sacudida de la interfaz), `TituloRecortado` (cada letra su propio
  TextLabel, con semilla fija), `EtiquetaInclinada`, `InsigniaFlecha` (con
  un aro de puntitos para el tiempo) y `TransicionMancha`. Los números van
  en `ConfiguracionRecortes`.
- **Reglas nuevas del pique** (servidor):
  - No empieza justo antes de un salto, una curva cerrada (radio menor que
    45 studs) o la meta: espera a que los próximos 130 studs estén
    despejados (`ReglasDuelo.despejado`). Si no queda tramo antes de la
    meta, o pasan 15 s, no empieza. El poder recién se gasta cuando el
    pique empieza, así que "devolverlo" es no tocarlo.
  - La protección contra golpes y la ayuda de dirección entera duran solo
    mientras las franjas tapan la pantalla (0,8 s, atributo `TapadoHasta`).
    Antes, la protección duraba todo el duelo.
  - Pruebas nuevas en `ReglasDuelo.prueba.luau`: tramo despejado, rampas,
    meta, las 6 pistas de verdad y la pantalla tapada.
- **El pique con el estilo nuevo** (`DueloCliente`, reescrito): franjas
  torcidas que caen de arriba y de abajo con el avatar y la mula de cada
  corredor (`VistaAvatar`: una copia quieta en un ViewportFrame, o la foto
  en calidad baja), título de letras recortadas, banda arriba con 8
  cuadritos por corredor (la del que gana se ensancha), cinta de flechas
  abajo con aro de tiempo, "¡ESO!"/"¡UY!", letrero final con silueta y
  pelos que caen si acertó las 8. Para los que no compiten: tarjeta en el
  borde derecho con raya roja y sonido corto (`ColaTarjetas`, con pruebas),
  y una marca "¡PIQUE!" sobre la cabeza de los que compiten.
- **Velocímetro con dos estilos** (abajo a la derecha): Herradura (por
  defecto: 16 segmentos, aguja amarilla, cifra al centro) y Tajada (recorte
  torcido con 14 barras, rojo en turbo). Estrella roja y cifra más grande
  con turbo, barra de estamina amarilla (roja bajo el 30 %) e insignia del
  poder guardado. Fila nueva en Opciones; se guarda en los datos (los que
  ya tenían datos empiezan con Herradura). Solo se ve mientras corres (en
  el lobby esa esquina es del panel de la sala). El anillo del galope y el
  anillo del suelo quedan igual. Probado en Studio: los dos estilos, el
  turbo y la insignia (capturas de la interfaz; el 3D no se dibujaba).
- **Menú de recortes** (MenuPrincipal; botón MENÚ del lobby, tecla M o
  Select): mancha negra de borde quebrado a la izquierda con CORRER, COPA,
  MI MULA y OPCIONES; la elegida crece, se pone roja y la marca un recorte
  blanco con sombra roja que se desliza. A la derecha, un dibujo 3D por
  opción en una sola ViewportFrame (carreta galopando, copa con orejas de
  mula, tu mula de verdad, rueda de carreta), con fondo rojo/blanco. Cada
  opción abre su lista con la mancha de transición y el título en letras
  recortadas; VOLVER siempre visible. Solo junta lo que ya existía (listo,
  votos, elegir mulita, las filas de Opciones, que ahora salen de
  FilasOpciones). Probado en Studio con teclado: abrir, moverse, entrar a
  Opciones, cambiar el velocímetro, volver y cerrar; sin errores.
- Arreglo general: las pantallas nuevas fijan `ZIndexBehavior = Sibling`
  (sin eso, la mancha tapaba las cajas de los títulos). La transición ya
  no puede quedar tapando la pantalla si el cambio de pantalla falla.

### Cuadros por segundo después
Volcán, calidad automática, ventana de 1736×764: **52 en carrera y 48
durante un pique** (antes: 46 y 40). Es otra sesión de Studio, así que solo
digo que no bajó; no que subió.

### Probado en Studio
- Pique de 4 corredores con 3D: franjas con mula y avatar de cada uno,
  marcador de cuadritos, cinta de flechas con aro, marcas "¡PIQUE!" sobre
  las cabezas y el letrero final ("¡METIÓ EL PIQUE!", silueta del ganador,
  13 % de la pantalla). El letrero dura 1,5 s y la captura llega tarde: lo
  comprobé por sus datos (tamaño, textos, silueta), no con una foto.
- GO BEYOND: franjas del jugador y los 2 más cerca.
- Menú completo con teclado (abrir, moverse, los 4 dibujos 3D, entrar a
  Opciones, cambiar opciones, volver, cerrar) y con efectos reducidos
  (la rueda queda quieta).
- Los dos velocímetros, el turbo, la estamina y la insignia del poder.
- Sin errores en la consola (solo el aviso conocido del plugin de Rojo).

### Sin probar
- La tarjeta del borde para los que no están en el duelo y la de "¡FULANO
  METIÓ EL PIQUE!": en una prueba solo, el pique siempre es mío. Hace falta
  una prueba con 2 jugadores.
- "¡DEJÓ EL PELERO!" con 8 de 8 (no acerté las 8 en las pruebas).
- Calidad baja con fotos en las franjas: no pude lanzar otro pique en la
  misma carrera después de bajar la calidad.
- Mando y toque (no hay mando conectado; el emulador de celular no lo
  abrí en esta tanda), y el tamaño en un celular horizontal.
- Ver el velocímetro en primera persona y mirando atrás.
- El encuadre del avatar en las franjas (`CamaraAvatar`) quedó en un punto
  medio: conviene mirarlo a ojo y ajustarlo.

## Vigesimoséptima tanda — vuelcos de la carromula

Causa, arreglo y decisiones en `docs/decisiones.md` (144). Capturas:
`docs/capturas/vuelco-antes-glaciar.jpg` (la postura trabada que se
reprodujo: de trompa a 60° en la bajada del Glaciar, velocidad 0; para la
foto se dejó anclada) y `docs/capturas/vuelco-despues-glaciar-aire.jpg`
(el mismo salto por la cima con el arreglo, en el aire: derecha, cabecea
un poco).

**Probado en Studio** (laboratorio con el mismo ManejoArcade y mulitas IA):
- Antes: en el salto del Cielo la mulita copió la cara parada del borde y
  voló a 76°; de trompa a 60° en la bajada del Glaciar quedó trabada.
- Después: los mismos casos quedan derechos; desde 60° y 80° de trompa se
  endereza en menos de 0,5 s y sigue andando; un salto por la cima del
  Glaciar cae derecho (inclinación mínima 0,99).
- 30 lanzamientos al azar (altura, inclinación, giro y velocidad) en cada
  una de las 6 pistas: 0 volcadas.
- Red de seguridad: una IA tumbada a 100° (con el orientador apagado para
  que no se enderece sola) se enderezó a los 1,5 s en el mismo X y Z.
- El torso del avatar queda en el grupo "Adornos" (no choca con "Default").
- 7 IA con poderes de ataque cada 5 s en el Glaciar: ninguna pasó de 0,9.

**Sin probar**: manejando yo con el teclado por los saltos (se probó con el
mismo código compartido, no con un jugador de verdad); el golpe de un poder
a un jugador en el aire después del arreglo (antes daba media vuelta; el
arreglo es poner derecho el orientador del servidor); con lag real.

## Vigesimoctava tanda — cómo se entra a una carrera

**Paso 1, apuntarse (servidor)** — decisiones en `docs/decisiones.md` (145).
Correr se pide con "¡ME APUNTO!": sin apuntados no hay cuenta ni carrera.
Probado en Studio (1 jugador): 20 s en el lobby sin responder → no hay
cuenta; apuntarse → cuenta de 20 s; retirarse → se cancela; apuntarse y
votar pista → baja a 3 s y larga en el Glaciar; al largar se borran
respuesta y voto; corriendo, el servidor no acepta respuestas ni votos.

**Paso 2, el menú al entrar** — decisiones (146). Capturas en
`docs/capturas/32/`. Probado en Studio (1 jugador, teclado de verdad):
el menú se abre solo al cargar; 2 minutos quieto en el menú → ninguna
carrera; con el menú abierto, W/D/A/flecha no mueven la mula; TIENDA abre
la tienda encima del menú y Retroceso la cierra; IR A LA PISTA lleva al
corral; apuntado y M → aviso "TE SALISTE DE LA PRÓXIMA CARRERA", la
respuesta se borra y la cuenta se cancela; la práctica de la primera vez
(simulada quitando "Practica" de las ayudas) no empieza en el menú y sí al
llegar al corral. Una vez Retroceso con la tienda abierta cerró también el
menú y no se pudo repetir: queda a revisar. MISIONES no se abrió a mano
(usa el mismo código que la tienda).

**Paso 4, sin panel de Opciones** — decisiones (147). Probado en Studio:
el botón ya no está; MENÚ → OPCIONES → "Cuadros por segundo: visible"
muestra el contador chico arriba a la derecha, que sigue en carrera
(captura `docs/capturas/32/carrera-contador-primera-persona.jpg`); en
carrera la T cambia a primera persona y vuelve; la M no abre el menú
corriendo. "Práctica: repetir" desde el menú no se probó a mano.

**Paso 3, la sala del corral en recortes** — decisiones (148). Capturas en
`docs/capturas/32/` (sala-*, dos-jugadores-pensando, carrera-en-curso-ver,
mirando-la-carrera, resultados-corredor, copa-cancelada, movil-*). Probado en
Studio:
- Apuntarse con F: "ARRANCA EN 17", ¡VAS! / ME SALGO, "+ 7 MULITAS IA".
  Votar Glaciar con la tecla 3: la cuenta baja a 3 s y la tarjeta sale roja,
  con la foto y "GANA · TU VOTO". La carrera se corrió, los resultados se
  vieron con revancha, y de vuelta en el corral no arrancó otra sola.
- Con 2 jugadores (StudioTestService): Player2 sin práctica hecha la empezó
  recién al llegar al corral; Player1 tocó la tarjeta CIELO y quedó votando
  y apuntado; Player2 PENSANDO dejó la cuenta en 20 s. Con la carrera de
  Player1 en curso, Player2 vio "CARRERA EN CURSO" y VER LA CARRERA (la
  cámara no se fue sola), lo apretó, siguió al primero y volvió con V.
  Mirando se apuntó a la próxima.
- Copa: entre carreras se mantuvieron las respuestas; Player1 se fue al menú
  y Player2 dijo ESTA NO, y la copa se canceló, sin cuenta y con las
  tarjetas de nuevo. ESTA NO + menú + volver dejó a Player2 PENSANDO.
- iPhone 7 apaisado: todos los botones de 44 px o más; el menú no mostraba
  MISIONES ni OPCIONES (arreglado). Tocar ¡ME APUNTO! y OCULTAR funciona.
- Sin probar: mando (solo el código), la tabla de la copa a la vista (la
  cuenta entre carreras dura 3 s), efectos reducidos.

**Paso 5, conductores IA R15** — decisiones (149). Capturas
`docs/capturas/32/personajes-ia-espalda.jpg` y `ia-r15-en-carrera.jpg`.
Probado en Studio: las 7 IA de la carrera salen con su personaje (atributo
Avatar), sentadas; los 8 se ven distintos de espaldas. FPS iguales con y sin
personajes (A/B). Sin probar: un personaje que falle al armarse (el código
deja el de piezas) y el servidor sin internet.

**Paso 6, pruebas en Studio** — las 9 pedidas:
1. 2 minutos en el menú: ninguna carrera (paso 2).
2. IR A LA PISTA y 1 minuto sin responder: sin cuenta ni fases.
3. Votar, apuntarse, correr y volver: de vuelta en el corral, FinFase 0 y
   sin carrera sola (pasos 1 y 3).
4. Apuntarse y salirse antes del 3-2-1: la cuenta se cancela (paso 1).
5. ESTA NO, menú y volver: vuelve PENSANDO (con 2 jugadores).
6. Copa: los dos se fueron tras la carrera 2 de 4, la copa se canceló y se
   pudo votar de nuevo.
7. StudioTestService con 2 jugadores: hecho (ver paso 3).
8. Cuenta sin práctica (Player2): la práctica empezó al llegar al corral.
9. iPhone 7 apaisado: menú arreglado, botones de 44 px o más.
`docs/prueba-con-amigos.md` actualizado al menú, el corral y los
personajes. Los datos guardados de la cuenta de prueba quedaron iguales a la
copia de seguridad.

## Tanda 29 — el pique como pasiva

**Pasos 1 y 2** — decisiones (150). La carga y la espera corta, probadas con
ReglasPique (23 comprobaciones) y en una carrera en Pradera: las IA
metieron 2, 2, 2, 2, 1, 0 y 0 piques.

**Paso 3** — decisiones (151). Sin el poder viejo. GO BEYOND probado en
Glaciar: franjas en la banda, título debajo, se corre a 44-47 y la ayuda
mantiene la mula en la pista. Capturas en `docs/capturas/39/`.

**Paso 4** — decisiones (152). Probado en Studio, Pradera: el cartel "¡DEJÓ
EL PELERO!", el medidor rojo, las chispas en los cascos, la crin girada y
vuelta a su lugar, y la marca "¡PIQUE!" sobre la IA. FPS: 52,7 sin pique y
51,0 con 8 piques a la vez. Sin probar en pantalla: los efectos reducidos.

**Cierre** — decisiones (153). Piques por IA en 3 pistas: 0-2 en Pradera y
Glaciar, 1-5 en Cielo. La carga queda como estaba. Falta comparar el tiempo
del ganador antes y después.

## Tanda 30 — dos poderes, MaxSpeed directo y bate volador

**Paso 1** — decisiones (154). Probado en Studio, Pradera: "Globo,Varilla",
Q los intercambia (la varilla con sus 3 cargas), la ayuda "DosPoderes",
3 E gastan la varilla y el globo pasa solo a activo, la caja siguiente va
a la reserva. Las IA con "Batazo,Globo" terminan usando los dos. Sin
probar en Studio: el botón CAMBIAR del celular y la B del mando.

**Paso 2** — decisiones (155). En Studio, Pradera: el turbo sale al apretar
(TurboVelocidadExtra 45, de 45 a 69 en un segundo); la lata queda en la mano
(a 0,5 studs) durante 0,25 s y después vuela 40 studs hacia atrás; se ven las
líneas amarillas de las ruedas. Sin probar: el paso de la práctica con Q y
el cono de viento visto desde la cámara de carrera.

**Paso 3** — decisiones (156). En Studio, Pradera: el bate sale y persigue,
"¡FIU!" sobre el rival, gira a su alrededor y pega; una IA lo esquivó y el
bate se clavó parado. Capturas en `docs/capturas/dos-poderes/`.

**Cierre** — carreras completas con 7 IA, sin errores en la consola:
- Pradera: 38 poderes usados (MaxSpeed 6, Varilla 6, Batazo 3…), 12 veces
  se llenó la reserva y hubo 4 intercambios.
- Glaciar: 44 poderes (MaxSpeed 7, Batazo 6…).
- FPS en Glaciar, en la misma carrera y la misma calidad: 50,9 normal y
  49,4 con 7 MaxSpeed y 3 bates a la vez.
- No se midió antes y después con la versión vieja: volver atrás con Rojo
  conectado duplica archivos.
- Sin probar: la B del mando (no se puede simular un mando), el botón
  CAMBIAR en el celular, el paso de la práctica con Q y la lata vista de
  cerca durante sus 0,25 s.

## Tanda 31 — Johnatan y Vive200 (cola_07)

**Paso 1, Johnatan** — decisiones (158). El mazo vuela teledirigido, flota
sobre el rival con círculo amarillo, cuenta 3-2-1 con truenos y cae el
rayo; se escapa con un turbo de +30. En Studio (Pradera): 10 escapes y 14
golpes de 24; cartel recortado y número grande en la pantalla del marcado.
Capturas en `docs/capturas/johnatan-vive200/`. Para probar en persona:
que te marquen a ti y escaparte galopando.

**Paso 2, Vive200** — decisiones (159). Servidor (ControlGalope +
ReglasVive200), anillo automático en GalopeCliente, cámara (MomentoGalope
+ ReglasMomento en CamaraMulita), tono, colores, líneas, botellita y
chispas (Vive200Cliente). En Studio: racha del 1 al 5, de 42 a 75 de
velocidad, cámara medida cuadro a cuadro. **Sin probar en Studio**: la
pausa de GO BEYOND (sí en las pruebas), la primera persona, los efectos
reducidos, la botellita de cerca y la IA usándolo en una carrera entera.
**Para probar en persona**: marcar el ritmo con la barra (¿se siente el
instante detenido?, ¿el tercero pega más?) y decir si marea.

**Paso 3, pesos** — decisiones (160). MaxSpeed baja, Vive200 entra a
Fuertes, el caldero de adelante sube a 17. Fuertes: 1.º 24 %, 4.º 56 %,
8.º 75 %.

**Cierre de cola_07 — resumen**
- Johnatan reemplaza al Martillo del Trueno: el mazo marca al de adelante,
  cuenta 3-2-1 y el rayo lo tumba, salvo que lleve un turbo de +30. La IA
  se escapó 10 de 24 veces.
- Vive200: rachas de galope sin estamina, niveles 30 a 60 y la cámara con
  tensión, disparo y estirón. Los niveles altos se bajaron para que una
  racha perfecta no pase de 7 s (saca 7,0 s; a medias 3,9 s; MaxSpeed
  3,0 s).
- Pesos: Vive200 entra a Fuertes y el caldero de adelante sube a 17.
- Carreras completas con 7 IA en Glaciar (12 Vive200 y 9 Johnatan
  forzados) y en Pradera (3 Vive200 solos), sin errores en la consola.
- FPS en Glaciar, misma calidad: antes 50,9; ahora 49,4 normal y 51,0 con
  dos Vive200 activos. Diferencia dentro del ruido (±1).
- Correcciones mirando capturas: la herradura del mazo se leía "CO", el
  número de la cuenta era chico, el "×3" tapaba el círculo del galope, las
  líneas del estirón eran tenues y se eligió el eje X para la
  deformación.
- Sin probar: la pausa de GO BEYOND en Studio, la primera persona, los
  efectos reducidos, el botón táctil, que te marque Johnatan a ti y
  escaparte galopando.
- Para probar en persona: el ritmo de Vive200 con teclado de verdad (¿se
  siente el instante detenido?, ¿marea?) y escaparse de Johnatan.
- Studio se cerró solo una vez al empezar Play; se volvió a abrir el
  lugar y siguió todo bien.

## Tanda 32 — Vacío y Doom (cola_08)
- **Vacío** (decisiones 161): un hueco morado que sigue la pista por el
  carril en que lo lanzas. Atraviesa a todos, le pega una vez a cada
  rival y borra varillas, peñones, tapas y bates, liberando sus cupos.
- **Doom**: láseres sobre todos. Aviso de 2 s, el círculo sigue al rival
  1,2 s y después se fija en su carril. Uno por carrera, nunca durante
  GO BEYOND ni en los 5 s siguientes.
- Pesos: Vacío 1/5/8 y Doom 0/1/4, los dos en Fuertes (fuertes: 1.º 24 %,
  4.º 58 %, 8.º 78 %).
- Nombres en un solo lugar (NombresPoderes).
- Pruebas: carril fijado contra carril al caer (recta, curva, borde, lag),
  un Doom por carrera y cajas sin Doom. También RutaPista ida y vuelta.
- En Studio:
  - Vacío en Pradera: avisó, le pegó una vez a la IA que estaba en su
    carril y avisó a otra más adelante.
  - Carrera en el Óvalo con Vacío y Doom en todas las IA: 8 golpes de
    Vacío, 49 láseres y 5 "¡POR UN PELO!" en un solo Doom, sin errores.
  - FPS con 7 láseres: 50,3 contra 51,3 sin ellos (−1).
  - Dos correcciones mirando capturas: el centro negro del Vacío y el
    círculo de neón que de noche tapaba la pantalla.
- **Sin probar**:
  - que el Vacío borre una trampa en Studio (sí en el código y en la
    lógica de cupos, pero no lo vi);
  - la curva más cerrada con el Vacío;
  - las partículas negras del láser (no se distinguieron en la captura);
  - calidad Baja y efectos reducidos.
- **Para probar en persona**: ¿alcanza el tiempo para salir del círculo
  fijo con teclado? ¿Se entiende de dónde viene el Vacío?

## Tanda 33 — Figura y animación de la mula (cola_12)
- **Figura nueva** (decisiones 162), pasada a Luau desde mula.js: cabeza
  más grande, hocico con fosas, quijada que abre con dientes, ojos con
  pupila y párpado, orejas recortadas (~1,6 studs), crin en mechones y
  patas más gruesas. Cada una de las 4 mulas tiene su silueta; las skins
  siguen funcionando. Piezas: 45 a 49.
- **19 articulaciones** (Motor6D) por mula, movidas con Transform en el
  cliente. El cuerpo, el asiento del conductor y el sombrero de la IA
  también pasaron a Motor6D (mover C0 costaba ~4 FPS).
- **Ritmos**: paso, trote y galope mezclados según la velocidad (orden del
  galope: trasera, trasera, delantera, delantera, con un instante en el
  aire), hasta 3 ciclos por segundo; el cuerpo sube y cabecea, y el cuello
  compensa. Orejas y cola con resorte; la cola nunca baja hasta el
  conductor.
- **Reacciones**: quieta (respira, parpadea, mueve una oreja y rasca el
  piso), salto, turbo (cuello bajo, boca abierta), golpe (ojos mareados),
  susto (con los avisos de ataque) y ganar (se para en dos patas). El
  conductor rebota tarde, se inclina en el turbo y el sombrero salta.
- **Costo**: a media distancia, patas un cuadro sí y otro no, sin cara ni
  orejas; con efectos reducidos, sin rebotes ni exageraciones. Números en
  ConfiguracionAnimacionMulita; fórmulas en ReglasRitmoMulita, con pruebas.
- En Studio: rondas de mirar y corregir (cascos hundidos, trote que
  flotaba, cuello que no se movía, dientes invisibles). Carrera de 8 en
  Glaciar: 50,4 FPS de promedio contra 49,6 de antes (peor segundo 38,8
  contra 41,8). Capturas en docs/capturas/29/.
- **Sin probar**: efectos reducidos, avatar con sombrero de accesorio,
  calidad Baja. La imagen adjunta del pedido no llegó.
- **Para probar en persona**: ¿se distingue cada mula de lejos? ¿El galope
  se ve rápido sin marear?
