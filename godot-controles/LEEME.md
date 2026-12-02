# Controles para Missing Archives (Godot 4.7)

## Qué hay

- `controles_tactiles.gd`: los botones táctiles del launcher (cruceta, SALTAR, GOLPE/HABLAR, ESQUIVAR, BLOQ., PUÑO, DISPARAR, RESPIRAR y pausa), dibujados dentro del juego.
- `mando_ps4.gd`: el control de PS4. También sirve para PS5, Xbox y otros mandos.
- `opciones_tactil.gd`: el selector del táctil (Launcher / Del juego / No) y la opacidad, para tu menú de opciones.

Los botones simulan las mismas teclas que el teclado (Espacio, X, Shift, C, V, F, R, Escape y flechas). Si algo funciona con teclado, funciona con estos controles.

## Instalar

1. Copiá los 3 archivos `.gd` a tu proyecto, por ejemplo a `res://scripts/ui/`.
2. Andá a **Proyecto → Configuración del proyecto → Globales** (Autoload) y agregá:
   - `controles_tactiles.gd` con el nombre **ControlesTactiles**
   - `mando_ps4.gd` con el nombre **MandoPS4**
3. En tu escena de opciones, agregá un nodo **VBoxContainer** y ponele el script `opciones_tactil.gd`.
4. Tus botones táctiles propios (`Tactil`) tienen que mostrarse solo en el modo "Del juego"; si no, vas a ver los dos juntos. Donde los muestres, agregá esta condición:
   ```gdscript
   visible = ControlesTactiles.modo == "juego"
   ```
   Y si querés enterarte cuando cambia el modo:
   ```gdscript
   ControlesTactiles.ajustes_cambiados.connect(func(): visible = ControlesTactiles.modo == "juego")
   ```

## Para que funcione el táctil

En **Proyecto → Configuración del proyecto → Dispositivos de entrada → Pointing**:
- **Emulate Mouse From Touch**: activado (viene así). Sirve para tocar los menús con el dedo.

Para probar en la PC con el mouse:
- Activá **Emulate Touch From Mouse**.
- En `controles_tactiles.gd`, poné `PROBAR_EN_PC := true`.
- Antes de exportar, volvé a dejarlo en `false`.

## Notas

- Los botones solo aparecen en pantallas táctiles. Se esconden al usar el mando y vuelven al tocar la pantalla.
- Si un botón del mando ya estaba asignado en tu proyecto, `mando_ps4.gd` lo respeta y no agrega nada encima.
- Si cambiás algún botón táctil de lugar o de tamaño, está todo en la lista `BOTONES` al principio de `controles_tactiles.gd`.

---

# Multijugador (hasta 3 jugadores, solo en la versión web)

La partida se arma en la pantalla de inicio de la web. Uno toca **Crear partida** y recibe un código de 5 letras (o un enlace para compartir). Los demás lo escriben y tocan **Unirse**. Si ya hay 3 jugadores, el cuarto no puede entrar.

## Qué hay

- `multijugador.gd`: va dentro del juego. Recibe a los otros jugadores y los dibuja en tu nivel, con su nombre y su color.
- `multijugador.js`: va en la web, al lado de `index.html`. Es la pantalla de crear/unirse y la conexión entre los jugadores.

## Instalar en el juego

1. Copiá `multijugador.gd` a tu proyecto.
2. En **Proyecto → Configuración del proyecto → Globales**, agregalo con el nombre **Multijugador**.
3. Para que encuentre a tu personaje, hacé una de estas dos cosas:
   - Poné el nodo del jugador en el grupo **jugador** (pestaña Nodo → Grupos), o
   - En el `_ready()` del script del jugador, escribí: `Multijugador.jugador_local = self`

Con eso, cada uno ve a los demás moverse en el mismo nivel.

**Pelear juntos:** si están en el mismo nivel, pelean contra los mismos enemigos. Cuando uno le pega a una criatura, la de los demás recibe el mismo golpe (se ve el número con el color del compañero), y si muere, muere para todos. Si alguien empieza una batalla cerca tuyo, entrás al mismo recuadro; si estabas en un diálogo, entrás cuando termina. Los corazones, la experiencia, las monedas y los objetos son de cada uno. Se apaga con `BATALLAS_COMPARTIDAS := false`.

Para compartir otras cosas, usá los mensajes:

```gdscript
Multijugador.enviar("golpe", {"danio": 2})        # a todos
Multijugador.enviar("golpe", {"danio": 2}, 3)     # solo al jugador 3
Multijugador.mensaje_recibido.connect(func(de, tipo, datos): print(de, tipo, datos))
```

También tenés `Multijugador.activo`, `Multijugador.codigo`, `Multijugador.mi_id` (1 = el que creó la partida) y `Multijugador.jugadores`.

## En la web

En `index.html`, justo antes de `</body>`, agregá:

```html
<script src="multijugador.js"></script>
```

Si me mandás el juego, esto lo hago yo al publicarlo.

## Límites

- Usa un servidor público y gratuito (PeerJS) solo para presentar a los jugadores; después se conectan directo entre ellos.
- Si el que creó la partida se va, la partida se termina para todos.
- Algunas redes muy cerradas (por ejemplo, ciertos datos móviles o el wifi de algunas escuelas) pueden bloquear la conexión.
