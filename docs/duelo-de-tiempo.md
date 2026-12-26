# Duelo de tiempo (diseño, sin programar)

## La idea

Un modo para correr solo contra el **fantasma** de otra persona. El fantasma es una
mulita transparente que repite exactamente la mejor carrera de alguien. No choca
contigo ni te puede golpear.

- **Contra tu récord**: mejoras tu propio tiempo en cada pista.
- **Contra un amigo**: eliges a alguien de tu lista de amigos que haya corrido esa
  pista y te enfrentas a su mejor tiempo, aunque no esté conectado.
- **Duelo directo**: dos jugadores del mismo servidor corren a la vez en la misma
  pista, cada uno ve al otro como fantasma y gana el mejor tiempo. No hay choques ni
  poderes.

Sin IA, sin poderes y sin cajas: solo manejo y galope. Es el lugar para practicar
los galopes perfectos.

## Cómo se juega

1. En el lobby, un botón "Duelo de tiempo" abre un menú: pista y rival (tu récord,
   un amigo o un jugador del servidor).
2. El jugador va a la parrilla de esa pista, solo. Cuenta 3-2-1 igual que en una
   carrera.
3. Durante la carrera:
   - se ve el fantasma;
   - arriba aparece la diferencia en cada checkpoint, en verde si vas adelante y en
     rojo si vas atrás ("−0,8 s").
4. Al terminar: tu tiempo, el del rival y, si lo mejoraste, "¡Nuevo récord!".

Las 3 vueltas y los checkpoints son los mismos que en una carrera normal. Se reutiliza
SeguimientoCarrera tal cual.

## El fantasma

- **Lo graba el servidor**, nunca el cliente. Mientras corres, el servidor anota la
  posición y el giro de tu mulita 10 veces por segundo.
  - Son las posiciones que ya pasaron por la validación de velocidad.
  - Un tramposo no puede subir un fantasma inventado.
- **Formato**:
  - una lista de muestras `{t, x, y, z, rumbo}`, redondeadas a 2 decimales para que
    ocupen poco;
  - una carrera de 2 minutos son unas 1200 muestras, unos 30 KB en texto.
  - Entra de sobra en una clave de DataStore (límite: 4 MB).
- **Reproducción**:
  - en el cliente, una pieza transparente sin colisiones;
  - entre dos muestras se interpola la posición (`Lerp`) para que se mueva suave.
  - Cada cliente lo reproduce por su cuenta: no gasta red durante la carrera.
- **Aspecto**: el modelo y la skin que tenía el rival, semitransparentes.

## Guardado

- **Almacén** `MulitaRacing_Fantasmas_v1`, con la clave `pista_<Nombre>_<UserId>`.
  - Guarda solo tu mejor fantasma por pista.
  - Se reemplaza únicamente si el tiempo nuevo es mejor, y se usa `UpdateAsync` para
    comparar contra lo guardado.
- **Tabla de récords**: un `OrderedDataStore` por pista (`Records_<Nombre>`) con el
  tiempo en centésimas. Sirve para mostrar el top 10 del juego.
- **Reintentos y normalización**: los mismos que en ServicioDatos.
  - Un fantasma que llega roto (muestras fuera de orden, posiciones imposibles) se
    descarta.
  - Si falla la carga, no se guarda.
- **Amigos**: `Players:GetFriendsAsync` da la lista. Se muestran solo los amigos que
  tienen fantasma en esa pista; para saberlo, se lee su tiempo en el OrderedDataStore.

## Contra trampas

- El récord solo vale si la carrera la siguió el servidor de punta a punta:
  - checkpoints en orden;
  - validación de velocidad activa;
  - ningún castigo durante la carrera. Si hubo un castigo, el tiempo no se guarda.
- Tiempo mínimo creíble por pista: el largo de la pista dividido por la velocidad
  máxima con turbo. Un tiempo menor se rechaza aunque haya pasado todo lo anterior.
- El cliente nunca manda tiempos ni posiciones del fantasma. Solo pide "quiero correr
  contra X".

## Premios

- Monedas por mejorar tu récord: 20, con un tope de una vez por pista y por día. Así
  no se puede repetir para juntar monedas.
- Nada que dé ventaja en las carreras normales.

## Piezas a programar (cuando toque)

1. `ReglasDuelo` (pura, con prueba):
   - comparar tiempos;
   - diferencia en cada checkpoint;
   - validar un fantasma (orden de las muestras, velocidad máxima entre muestras,
     tiempo mínimo);
   - comprimir y descomprimir las muestras.
2. `GrabadorFantasma` (servidor): graba durante la carrera y entrega la lista al
   terminar.
3. `ServicioFantasmas` (servidor): guarda y carga fantasmas y récords, con
   reintentos.
4. `ModoDuelo` (servidor):
   - la partida de un solo jugador, aparte del ciclo normal;
   - ¿en el mismo servidor? Ver la pregunta abierta 1.
5. `FantasmaCliente` (cliente): reproduce el fantasma y muestra las diferencias.
6. Menú del duelo en el lobby.

## Preguntas abiertas (para decidir con Aatenea)

1. ¿El duelo se corre en el mismo servidor que las carreras normales o en uno aparte?
   - Si es el mismo, la pista puede estar ocupada por una carrera. Haría falta una
     cuarta copia de cada pista o esperar.
   - La opción más simple es un servidor aparte con TeleportService.
2. ¿Se muestran fantasmas de cualquier jugador (el top 10) o solo de amigos?
3. ¿El duelo directo entre dos jugadores del servidor es parte del MVP o queda para
   después?
