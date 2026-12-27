# Para publicar Mulita Racing

Qué ya está listo y qué te toca hacer a ti antes de abrir el juego al público.
Actualizado el 26/12/2026, al terminar la octava tanda.

## 1. Lo que ya está (no hace falta que hagas nada)

- **Las 4 pistas se terminan sin errores.** En Studio, con 7 IA y el piloto
  automático en tu lugar, con duelo y poderes: 3 carreras o más en cada
  pista, sin errores en la consola (detalles en `docs/progreso.md`, séptima
  tanda).
- **El atajo del Volcán se puede cruzar.** El piloto automático lo cruzó
  entero 13 veces (6 con el puente en su lugar nuevo), con el mismo manejo
  que un jugador, y se cayó sin querer 2 veces. Ahorra unos 0,8 s por vuelta
  si sale bien, y caerse cuesta de 3,4 a 7 s (decisión 103).
- **Varios jugadores a la vez** (prueba de Studio con jugadores simulados):
  entrar en plena carrera, salir a mitad de carrera, poderes, duelo entre
  dos jugadores y guardado al salir. Funcionó sin errores. Se encontró y
  arregló un problema: los jugadores de prueba se colaban en la tabla de
  récords (decisión 101).
- **Memoria y rendimiento**: 12 carreras seguidas sin que nada se acumule. La
  memoria no crece y la cantidad de piezas queda igual en cada carrera
  (progreso, octava tanda).
- **Castigos de velocidad a quien no hizo trampa**: si una IA empujaba al
  jugador justo antes de una cresta, el servidor lo castigaba. Ya no pasa:
  el toque de una IA queda autorizado (progreso, séptima tanda).
- **Ritmo de monedas**: la primera skin se consigue en unas 3 carreras
  (decisión 100).
- **Pantalla de celular**: los textos se leen en una pantalla chica, y la
  pantalla queda siempre en horizontal (decisión 102).
- **Derecho al olvido (RTBF)** en el código: cada guardado dice de quién es
  (decisiones 99 y 101).
- **Pruebas automáticas** (`scripts/comprobar.sh`): reglas de carreras,
  pistas, atajo, duelo, poderes, tienda, misiones y velocidad.

## 2. Lo que tienes que hacer tú

### En Studio, antes de publicar

0. **VOLVER A ENCENDER EL CASTIGO DE VELOCIDAD.** Para las primeras pruebas
   con personas quedó en modo "solo registrar": si alguien va demasiado
   rápido, el servidor escribe un informe pero NO lo castiga (así un castigo
   sin trampa no le arruina la carrera a nadie). Antes de abrir el juego al
   público, en `src/shared/ConfiguracionMulita.luau` (ValidacionVelocidad)
   cambia `Modo = "SoloRegistrar"` por `Modo = "Castigar"`. Si no, un
   tramposo puede ir tan rápido como quiera. Antes de cambiarlo, lee los
   informes de las pruebas: en la consola del servidor salen como avisos
   amarillos que empiezan con `[Velocidad]`, y los últimos 20 se leen en
   Studio con `print(game.ServerStorage:GetAttribute("UltimosInformesVelocidad"))`
   en la línea de comandos del servidor.
1. **Reconectar Rojo una vez** para que tome el cambio del archivo de
   proyecto: la pantalla fija en horizontal. Después fíjate en StarterGui →
   ScreenOrientation: debe decir `LandscapeSensor`.
2. **Dejar un solo plugin de Rojo.** Hay dos instalados (uno de la nube y uno
   local). Si los dos se conectan, cada archivo nuevo aparece dos veces y el
   juego se rompe. Desinstala uno.
3. **Guardar el lugar en Roblox** con lo último sincronizado, y publicarlo
   cuando lo de la sección 3 esté bien.

### En el Creator Hub (create.roblox.com)

4. **Cuestionario de madurez del contenido.** Roblox lo pide antes de que la
   experiencia sea pública. El juego no tiene violencia real, sangre, chat
   propio ni compras con Robux: debería quedar en la categoría más baja.
5. **Página del juego.** Nombre, descripción, género (Carreras), íconos y
   miniaturas. Sin el nombre ni las imágenes de otros juegos.
6. **Cantidad de jugadores por servidor.** Cada carrera es de hasta 8
   (`ConfiguracionCarrera.MaximoJugadores`). En Configuración → Lugares, pon
   un máximo de 8 a 12: los que sobran esperan en el lobby.
7. **Derecho al olvido (RTBF).** Registra los formatos de clave en Data
   Stores Manager → RTBF Deletion:
   - almacén `MulitaRacing_Datos_v1`, clave `jugador_{UserId}`;
   - tablas de tiempos `MulitaRacing_Tiempos_v1_1` a `_4`, clave `{UserId}`.
   Es una función beta: si no aparece en tu Creator Hub, todavía no está
   activada para tu cuenta.
8. **Acceso a los servicios de datos** ya está activado para este lugar. Si
   algún día publicas en un lugar nuevo, activa otra vez "Enable Studio Access
   to API Services" solo para probar en Studio.

### En el código, en una tanda futura (no urgente)

9. **Controles: pasar de ContextActionService al Input Action System.**
   Roblox está retirando ContextActionService. Hoy funciona.
10. **Esperar a que el jugador termine de cargar (Player.Presence)** antes de
    meterlo en una carrera: en celulares puede haber un anuncio al entrar.
11. **Orden de las pistas.** La tabla de tiempos usa el número de cada pista
    (decisión 96): las pistas nuevas van siempre al final.

## 3. Lo que tienes que probar tú

Marca cada cosa al probarla. Entre paréntesis, por qué no la probé yo.

### Con un mando (no hay uno conectado)
- [ ] Manejar, galopar (A), usar poder (X), reaparecer (Y).
- [ ] Responder las flechas del duelo con la cruz.
- [ ] Los menús con el mando: abrir la tienda, las misiones y Opciones, y
      salir con B. Ojo con A: el galope la toma todo el tiempo. Si A no
      aprieta los botones de los menús, hay que cambiarlo como se hizo con B.

### En un celular de verdad (en el simulador, el mouse no cuenta como dedo)
- [ ] Botones táctiles: tamaño y lugar, sin taparse con la cámara.
- [ ] Responder las flechas del duelo deslizando el dedo (en cualquier
      lugar de la pantalla, sin apretar otros botones).
- [ ] Desplazar la lista de la tienda (14 skins) y el panel de misiones.
- [ ] Que la pantalla no gire a vertical.
- [ ] El anillo del velocímetro alrededor de la mulita: que se vea y que no
      tape el camino de adelante; el cartel chico de abajo con el número.
- [ ] Que vaya fluido en un celular viejo (en Studio, scripts y física
      gastan 1 a 3 ms por cuadro; lo que más pesa es dibujar la pista).

### Con otra persona (con cuentas de verdad y lag de verdad)
- [ ] Una carrera con 2 o más personas: el evento "LAS PALABRAS NO
      IMPORTAN" y un pique entre ellas.
- [ ] Que una se vaya en medio de un duelo.
- [ ] Salir y volver a entrar: las monedas y las skins siguen ahí.
- [ ] La tabla de mejores tiempos con récords de las dos cuentas.

### Lo que se ve y se oye (Studio no me deja escuchar)
- [ ] Sonido: cascos, galope, golpes, poderes, cuenta regresiva, meta y la
      música de cada pista. Los controles de volumen en Opciones.
- [ ] "Efectos reducidos" en Opciones: sin temblor ni polvo.
- [ ] Súper turbo: el "¡zing!", la música más aguda y "girando", y que el
      vaivén de la cámara y los bordes arcoíris no mareen. Si marean, se
      bajan en `ConfiguracionMulita` (Camara → `InclinacionSuperTurbo`) y
      `ConfiguracionInterfaz` (SuperTurbo → `TransparenciaBorde`).
- [ ] El ruido al romper un fardo, una vasija, un muñeco de nieve o una roca.
- [ ] El poncho giratorio y el cartel "Zzz" del bostezo, de cerca.
- [ ] El cartel de madera del lobby con la luz del Volcán (se lee poco).

### Juego
- [ ] **El atajo del Volcán, manejando tú.** El piloto frena a 28 studs/s en
      el puente; una persona puede ir más rápido. Tiene que dar miedo pero
      poder cruzarse. Si casi nadie lo logra, se ensancha
      (`ConfiguracionPista`, Volcán → `Atajos` → `Ancho`). Si ahorra mucho,
      se aleja más en la U (`Desde` y `Hasta`, el número del medio).
      Consejo: frenar y empezar a doblar antes del hueco, porque la mulita
      sigue deslizando mientras dobla.
- [ ] Que te peguen con el bate absurdo: vuelas, caes en la pista y sigues,
      sin castigo de velocidad (en Studio el bate siempre le tocó a una IA).
- [ ] Una carrera en cada pista intentando ganar: ¿la IA difícil se puede
      ganar? ¿La fácil es demasiado fácil?
- [ ] Las misiones al cambiar el día: a las 0:00 de Argentina y Uruguay (3:00
      UTC) con el juego abierto, las misiones deben cambiar solas.
- [ ] Comprar la primera skin (Nieve, 60 monedas) después de unas 3 carreras.
