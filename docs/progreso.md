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
