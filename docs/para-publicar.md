# Para publicar Mulita Racing

Lo que falta antes de abrir el juego al público y lo que tienes que probar tú,
porque yo no pude (no tengo mando, ni celular, ni una segunda persona).
Escrito el 26/12/2026, al terminar la sexta tanda.

## 1. Lo que falta hacer (en orden)

### En el Creator Hub (create.roblox.com)

1. **Cuestionario de madurez del contenido.** Roblox lo pide antes de que la
   experiencia sea pública. El juego no tiene violencia real, sangre, chat
   propio ni compras con Robux: debería quedar en la categoría más baja.
2. **Página del juego.** Nombre, descripción, género (Carreras), íconos y
   miniaturas. Sin el nombre ni las imágenes de otros juegos.
3. **Cantidad de jugadores por servidor.** Cada carrera es de hasta 8
   (`ConfiguracionCarrera.MaximoJugadores`). En Configuración → Lugares, pon
   un máximo de 8 a 12: los que sobran esperan en el lobby a la carrera
   siguiente.
4. **Derecho al olvido (RTBF).** El código ya dice de quién es cada dato
   (decisión 99). Falta registrar los formatos de clave en Creator Hub →
   Data Stores Manager → RTBF Deletion:
   - almacén de datos del jugador `MulitaRacing_Datos_v1`
     (`ConfiguracionTienda.NombreAlmacen`), clave `jugador_{UserId}`;
   - tablas de tiempos `MulitaRacing_Tiempos_v1_1` a `_4`, clave `{UserId}`.
   Es una función beta: si no aparece en tu Creator Hub, todavía no está
   activada para tu cuenta.
5. **Acceso a los servicios de datos.** Ya está activado (las monedas, los
   récords y la tabla se guardaron desde Studio). Si se publica en otro lugar
   nuevo, hay que volver a activar "Enable Studio Access to API Services" solo
   para probar en Studio.

### En el código (no urgente, pero antes de crecer)

6. **Controles: pasar de ContextActionService al Input Action System.** Roblox
   está retirando ContextActionService (galope, poder, reaparecer, duelo). Hoy
   funciona, pero conviene cambiarlo en una tanda propia: es el sistema nuevo
   para teclado, mando y táctil a la vez.
7. **Esperar a que el jugador termine de cargar (Player.Presence).** En
   celulares, Roblox puede mostrar un anuncio antes de entrar. Hoy, al entrar,
   el jugador va al lobby y corre en la carrera siguiente; si entra en medio
   de la cuenta regresiva, podría empezar sin haber visto nada. Lo seguro es
   meterlo a la carrera solo cuando `Presence` sea `Connected`.
8. **Orden de las pistas.** La tabla de mejores tiempos usa el número de cada
   pista (decisión 96): las pistas nuevas van siempre al final.

### En Studio

9. **Un solo plugin de Rojo.** Hay dos instalados (uno de la nube y otro
   local). Si los dos se conectan, cada archivo nuevo aparece dos veces y el
   juego se rompe (pasó dos veces en esta tanda). Desinstala uno.
10. **Guardar el lugar en Roblox** después del último `rojo serve`, y
    publicarlo cuando todo lo de la sección 2 esté bien.

## 2. Lo que tienes que probar tú

Marca cada cosa al probarla. Entre paréntesis, por qué no la probé yo.

### Con un mando (no tengo uno)
- [ ] Manejar, galopar (A), usar poder (X), reaparecer (Y), pedir duelo (B).
- [ ] La combinación del duelo con la cruz.
- [ ] **Los menús con el mando**: abrir la tienda, las misiones y Opciones, y
      salir con B. El duelo ya no se queda con B fuera de carrera (decisión
      98), pero el galope sigue tomando A todo el tiempo; si A no "aprieta"
      los botones de los menús, hay que cambiarlo como se hizo con B.

### En un celular de verdad (el emulador no siente el dedo)
- [ ] Botones táctiles: tamaño y lugar, sin taparse con la cámara.
- [ ] Botón DUELO y las cuatro flechas del duelo (que respondan al apoyar el
      dedo, sin esperar a soltarlo).
- [ ] Desplazar la lista de la tienda (14 skins) y el panel de misiones.
- [ ] Que se lea todo en una pantalla chica.
- [ ] Que vaya fluido: en Studio el juego corre a ~34 cuadros por segundo,
      pero ahí la misma computadora hace de servidor, de jugador y de editor;
      los scripts y la física gastan poco (1 a 3 ms por cuadro). En un
      celular viejo lo que más pesa será dibujar las ~2.500 piezas de la pista.

### Con otra persona (solo tengo una cuenta)
- [ ] Una carrera con 2 o más personas.
- [ ] Un duelo entre dos personas (con lag de verdad).
- [ ] Que uno se vaya en medio de la carrera y en medio de un duelo.
- [ ] La tabla de mejores tiempos con récords de las dos cuentas, cada una
      desde un servidor distinto.

### Lo que se ve y se oye
- [ ] Sonido con auriculares o parlantes: cascos, galope, golpes, poderes,
      cuenta regresiva, meta y la música de cada pista (Studio no me deja
      escuchar). Los controles de volumen en Opciones.
- [ ] "Efectos reducidos" en Opciones: sin temblor ni polvo, y sin el color
      apagado del duelo.
- [ ] El poncho giratorio y el cartel "Zzz" del bostezo, de cerca.

### Juego
- [ ] **El atajo del Volcán, manejando tú.** El piloto automático que usé para
      probar es más torpe que una persona. El puente tiene que dar miedo pero
      poder cruzarse; si casi nadie lo logra, se ensancha
      (`ConfiguracionPista`, Volcán → `Atajos` → `Ancho`). Consejo para
      intentarlo: ir por el lado de afuera (izquierdo) del brazo que baja,
      frenar y empezar a doblar antes del hueco, porque la mulita sigue
      deslizando mientras dobla. Fíjate también si la mulita se traba en las
      puntas del muro, a la entrada del puente (al piloto automático le
      pasó una vez).
- [ ] Una carrera en cada pista con el duelo activado, intentando ganar: ¿la
      IA difícil se puede ganar? ¿La fácil es demasiado fácil?
- [ ] Las misiones al cambiar el día: a las 0:00 de Argentina y Uruguay (3:00
      UTC) con el juego abierto, las misiones del panel deben cambiar solas.
- [ ] Comprar algunas de las 8 skins nuevas y ponérselas a la mulita.

## 3. Lo que ya está probado

En Studio, con 7 IA y el piloto automático en tu lugar: una carrera completa
en cada una de las 4 pistas sin errores ni avisos en la consola, el duelo
(empate, ganador, IA), los poderes nuevos, las misiones, los récords y la
tabla de tiempos (con el almacén real). Las pruebas automáticas
(`scripts/comprobar.sh`) revisan las reglas de todo eso: carreras, pistas,
duelo, poderes, tienda, misiones y velocidad. Detalles en `docs/progreso.md`.
