# Compañero bot

Un segundo personaje manejado por el bot, como si fuera otro jugador.

## En la historia

En el menú principal, abajo a la derecha: **compañero bot: no / SÍ**. Se cambia tocándolo, con clic o con C / L1.

Con SÍ, en todos los niveles:
- te sigue caminando y salta cuando subís o cuando algo lo traba;
- si queda muy lejos o se cae a un pozo, aparece a tu lado;
- en las batallas entra al recuadro con vos y pelea con la inteligencia del bot de Batallas;
- en diálogos y escenas se queda quieto.

Las criaturas te atacan a vos; el compañero no recibe daño. Tus estadísticas, tu magia y tus esquives siguen siendo tuyos.

## En Batallas

En el menú de Batallas: **MODO: BOT SOLO / TÚ + BOT**. Con TÚ + BOT manejás vos a tu personaje y el bot pelea a tu lado. Con BOT SOLO, como siempre, el bot maneja a tu personaje.

## Archivos

- `junto_al_bot.gd`: autoload **JuntoAlBot**. Pone las opciones en los menús y al compañero en los niveles y en la arena.
- `aliado_bot.gd`: el compañero. Es una copia de `pix_jugador.gd` que obedece a un control virtual en vez del teclado; sabe seguirte y meterse en el recuadro de batalla.
- `bot_aliado.gd`: su cerebro en las batallas. Es una copia de `bot.gd` que maneja al compañero.
- `arreglos.gd`: autoload **Arreglos** (ver abajo).

Para meterlos en tu proyecto: copiá la carpeta `junto-al-bot` a `res://junto-al-bot/` y agregá `junto_al_bot.gd` (**JuntoAlBot**) y `arreglos.gd` (**Arreglos**) como autoloads.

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
