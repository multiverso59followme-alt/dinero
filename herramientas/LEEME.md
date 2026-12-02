# Meter el multijugador y "TÚ + BOT" en un game.pck ya exportado

Sirve para agregar `multijugador.gd` y el modo "TÚ + BOT" de Batallas a una versión
nueva del juego sin abrir Godot.

```bash
zcat game.pck.gz > game.pck
python3 herramientas/pck_add.py game.pck game_mp.pck \
  "multijugador.gd=godot-controles/multijugador.gd" \
  "junto-al-bot/junto_al_bot.gd=junto-al-bot/junto_al_bot.gd" \
  "junto-al-bot/aliado_bot.gd=junto-al-bot/aliado_bot.gd" \
  "junto-al-bot/bot_aliado.gd=junto-al-bot/bot_aliado.gd" \
  "junto-al-bot/arreglos.gd=junto-al-bot/arreglos.gd" \
  "override.cfg=herramientas/override.cfg"
gzip -9 -c game_mp.pck > missing-archives/game.pck.gz
```

Después, en `missing-archives/index.html`:
- poner en `fileSizes` el tamaño de `game_mp.pck` sin comprimir;
- agregar `<script src="multijugador.js"></script>` antes de `</body>`.

`override.cfg` le dice a Godot que cargue `Multijugador`, `JuntoAlBot` y `Arreglos` como autoloads.
`aliado_bot.gd` y `bot_aliado.gd` son copias de `pix_jugador.gd` y `bot.gd` de la v3:
si esos scripts cambian mucho en una versión nueva, hay que volver a generarlas. Si el juego ya trae
`Multijugador` como autoload propio, no hace falta nada de esto.

## Leer los scripts de un game.pck

`gdc2gd.py` convierte un script compilado (`.gdc`, Godot 4.7) en texto legible.
Sirve para ver cómo funciona el juego exportado. Necesita `pip install zstandard`.
