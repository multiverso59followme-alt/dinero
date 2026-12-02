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

# Arreglos del menú (arreglos.gd)

Autoload **Arreglos**. Arregla que en el celular no se pueda tocar nada en el menú principal:

1. El menú lee los toques en `_unhandled_input`, pero el propio menú, la ventana "menu.exe" y algunos fondos son Controls que se quedan con el toque (`mouse_filter` STOP o PASS), así que nunca le llegan. Se pasan a IGNORE.
2. En equipos lentos, la capa negra del arranque (`boot_layer`) puede quedar trabada encima de todo: termina de desvanecerse antes del `await tw.finished` de `_boot()` y ese await nunca vuelve. Si ya es transparente y sigue ahí 2 segundos después, se esconde y el menú deja de esperarla. No se borra, porque borrarla mientras el menú la usa rompe el juego.

Para arreglarlo en tu proyecto (menu.gd):
- Poné `mouse_filter = Control.MOUSE_FILTER_IGNORE` al menú (nodo raíz), a `win`, a `body`, a los fondos y al `ColorRect` negro de `_boot()`.
- En `_boot()`, cambiá `await tw.finished` por:
  ```gdscript
  if tw.is_running():
      await tw.finished
  ```
