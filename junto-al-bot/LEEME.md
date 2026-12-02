# TÚ + BOT (modo Batallas)

En el menú de Batallas aparece **MODO: BOT SOLO / MODO: TÚ + BOT**. Se cambia tocándolo, con clic o con C / L1.

- **BOT SOLO**: como siempre, el bot maneja a tu personaje.
- **TÚ + BOT**: vos manejás a tu personaje y el bot pelea a tu lado con un compañero (más verde, con "BOT" arriba).

Las criaturas te atacan a vos. El compañero no recibe daño, y sus golpes no cuentan para "lo que estudié de ti".

## Archivos

- `junto_al_bot.gd`: autoload **JuntoAlBot**. Pone la opción en el menú y al compañero en la arena.
- `aliado_bot.gd`: el compañero. Es una copia de `pix_jugador.gd` que obedece a un control virtual en vez del teclado.
- `bot_aliado.gd`: su cerebro. Es una copia de `bot.gd` que maneja al compañero.

Para meterlos en tu proyecto: copiá la carpeta `junto-al-bot` a `res://junto-al-bot/` y agregá `junto_al_bot.gd` como autoload con el nombre **JuntoAlBot**.
