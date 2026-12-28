# Sonidos chistosos (quejidos al recibir un golpe)

Cuando a un corredor le pegan o se cae de la pista, suelta un sonido chistoso al azar.
El sonido sale del grupo que corresponde y nunca repite el anterior. Lo oyen todos, más
bajo cuanto más lejos pasa.

- Código: `src/client/QuejidosChistosos.client.luau`, que hace sonar los audios, y
  `src/shared/ReglasQuejidos.luau`, que lleva las cuentas.
- El servidor elige el grupo: `ServicioMulitas.aplicarImpulso` decide en los golpes y
  `revisarCaidas` avisa de las caídas.
- Las listas de audios están en `src/shared/ConfiguracionSonido.luau`, en `Quejidos.Grupos`.
- En el juego: Opciones → "Sonidos chistosos": 100 % → 60 % → 30 % → apagados.

## Los grupos

| Grupo | Cuándo suena |
|---|---|
| `GolpeLeve` | Un golpe que casi no levanta (el rebuzno, por ejemplo): sube a menos de 40 studs/s (`SubidaVolando`). |
| `SalirVolando` | Un golpe que lanza alto: martillo, peñón, batazo, meteorito, tapa… |
| `Caida` | Caerse de la pista (justo antes de reaparecer). |
| `TumbadoFinal` | Cualquier golpe recibido en el último tramo de la carrera. Pesa más que los otros dos grupos de golpe. |

Si una lista está vacía (`{}`) o el audio elegido no cargó:
- en una caída suena el golpe de siempre (`Efectos.Golpe`);
- en un golpe no se agrega nada, porque el golpe de siempre ya sonó.

En ningún caso da error.

## Audios provisionales que se usan ahora

Todos son de **ProSoundEffects**, una cuenta oficial de la biblioteca con licencia de Roblox:
se pueden usar gratis en cualquier experiencia. Los elegí por su nombre y descripción en la
tienda, **sin escucharlos**: conviene probarlos y cambiar los que no sirvan.

| ID | Nombre en la tienda | Autor | Dónde se usa |
|---|---|---|---|
| 9120417632 | Video Game Effects 25 (quejido de pelea, 0,6 s) | ProSoundEffects | `GolpeLeve` |
| 9120417581 | Video Game Effects 23 (0,9 s) | ProSoundEffects | `GolpeLeve` |
| 9120417141 | Video Game Effects 21 (0,4 s) | ProSoundEffects | `GolpeLeve` |
| 9120415873 | Video Game Effects 4 (0,5 s) | ProSoundEffects | `GolpeLeve` |
| 9119197896 | Slide Whistle, Classic Cartoon Riffs 1 | ProSoundEffects | `SalirVolando` |
| 9119197913 | Slide Whistle, Classic Cartoon Riffs 2 | ProSoundEffects | `SalirVolando` |
| 9119197920 | Slide Whistle, Classic Cartoon Riffs 3 | ProSoundEffects | `SalirVolando` |
| 9119198140 | Slide Whistle, Classic Cartoon Riffs 4 | ProSoundEffects | `SalirVolando` |
| 9119198132 | Slide Whistle, Classic Cartoon Riffs 5 | ProSoundEffects | `Caida` |
| 9119198150 | Slide Whistle, Classic Cartoon Riffs 6 | ProSoundEffects | `Caida` |
| 9119198473 | Slide Whistle, Classic Cartoon Riffs 7 | ProSoundEffects | `Caida` |
| 9125652949 | Male Scream Short Yelling Bursts 16 (grito corto, 1 s) | ProSoundEffects | `Caida` |
| 9120415788 | Video Game Effects 2 (0,8 s) | ProSoundEffects | `TumbadoFinal` |
| 9120416464 | Video Game Effects 12 (0,9 s) | ProSoundEffects | `TumbadoFinal` |
| 9120417872 | Video Game Effects 26 (0,6 s) | ProSoundEffects | `TumbadoFinal` |
| 9126216804 | Silbido juguetón | ProSoundEffects | `TumbadoFinal` |
| 9118167346 | (el golpe de siempre, `Efectos.Golpe`) | ProSoundEffects | Repuesto si falla un audio de `Caida` |

Ningún quejido dura más de 2,5 s (`DuracionMaxima`): los silbatos largos se cortan.

## Cómo poner tus propias grabaciones

1. **Graba** cada sonido por separado: corto (menos de 2 s), con un poco de silencio al
   principio y al final. Guárdalo en `.mp3` u `.ogg`. Usa solo tu voz o sonidos que hayas
   hecho tú: nada sacado de películas, series, juegos ni canciones.
2. **Súbelo a Roblox**. Abre el Creator Hub (create.roblox.com) → *Creaciones* →
   *Desarrollo* → *Audio* → *Importar*, o en Studio, el *Gestor de recursos* (Asset Manager)
   → *Importar*. Roblox revisa cada audio: puede tardar unos minutos.
3. **Copia el número del audio** (el ID). Aparece en la página del audio y en su enlace:
   `create.roblox.com/store/asset/ESTE_NUMERO`.
4. **Permite que el juego lo use**. Si el audio es tuyo y el juego también, no hay que hacer
   nada. Si el juego es de un grupo, entra a la página del audio → *Permisos* y agrega la
   experiencia.
5. **Agrégalo a su grupo**: en `src/shared/ConfiguracionSonido.luau`, dentro de
   `Quejidos.Grupos`, escribe el número en la lista que corresponde. Por ejemplo:

   ```luau
   GolpeLeve = table.freeze({ 1234567890, 1234567891, 9120417632 }),
   ```

   Puedes mezclar los tuyos con los provisionales, o borrar los provisionales. Conviene tener
   por lo menos 2 audios en cada grupo, para que nunca se repita el mismo.
6. **Anótalo** en la tabla de arriba: ID, nombre, autor (tú) y grupo.
7. **Pruébalo** en Studio: Play, recibe un golpe (o cáete de la pista) y escucha. Si no suena
   nada nuevo, el audio todavía no se aprobó o falta el permiso del paso 4. Mientras tanto,
   el juego usa el sonido de repuesto sin dar error.

Con `Quejidos.Volumen` cambias el volumen de todos los quejidos y con `VariacionTono`, cuánto
varía el tono. `EsperaPorCorredor`, `EsperaEntreTodos` y `MaximoALaVez` controlan que no
suenen demasiados a la vez.
