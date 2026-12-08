# AvA Stickman IA: complemento con IA para "Alan Becker Stick Figures"

Hace aparecer a los stickmans de **Animator vs Animation / Animation vs Minecraft** como personajes reales del mundo: caminan, pelean, te siguen, construyen, ponen carteles, usan poderes y **hablan con IA de verdad (Groq)**. Todo se maneja desde el celular.

Personajes: Red, Blue, Green, Yellow, The Chosen One, The Dark Lord, The Second Coming, Victim, King Orange, Purple, Pink, Deep Blue y Corn Dog Guy. Usan los modelos y animaciones del addon original, que tiene que estar activado.

## Cómo funciona

```
Minecraft (chat)  ──/connect──▶  puente.js en Termux  ──▶  Groq (IA)
       ▲                                   │
       └──────── /scriptevent ◀────────────┘   (acciones: hablar, construir, carteles…)
```

Los addons de Minecraft no pueden conectarse a internet en un mundo normal, así que la IA corre en un programita (**el puente**) dentro de Termux, en el mismo celular. Minecraft se conecta a él con `/connect`.
**Sin el puente el addon igual funciona**, con un bot local y la tableta.

## 1. Instalar el addon

1. Abrí `AvA_Stickman_IA.mcaddon` con Minecraft y se importa solo.
2. En tu mundo, en **Packs de comportamiento**, activá *Alan Becker Stick Figures* y *AvA Stickman IA (BP)*. En **Packs de recursos** se activan los dos que corresponden.
3. Activá los **Trucos** del mundo (hacen falta para `/connect`).
4. Al entrar recibís la **Tableta IA AvA**. También se craftea con palo + redstone + panel de vidrio.

## 2. Activar la IA real (Android + Termux)

1. Instalá **Termux desde Play Store** y actualizalo a la última versión. La primera vez abrilo y esperá a que termine de instalarse solo.
2. Bajá `puente_stickman_ia.zip` al celular (queda en *Descargas*).
3. En Termux, copiá y pegá esto de a una línea:

   ```bash
   termux-setup-storage
   pkg update -y
   pkg install -y nodejs unzip
   cd ~ && unzip -o /sdcard/Download/puente_stickman_ia.zip && cd puente_stickman_ia
   node puente.js --probar
   node puente.js
   ```

   `termux-setup-storage` te pide permiso para ver tus archivos: aceptalo, es para leer el zip de *Descargas*. Si `pkg` tira errores de repositorio o "unable to locate package", ejecutá `termux-change-repo`, elegí cualquier servidor (Enter, Enter) y repetí `pkg update -y`.
   Si tu zip no traía la clave, la primera vez te la pide: pegá tu clave `gsk_...` de Groq y se guarda en `clave.txt`.
   `--probar` verifica la clave y el modelo sin abrir Minecraft.
4. En Minecraft: **Ajustes → General → desactivá "Requerir WebSockets cifrados"**.
5. Volvé al mundo y escribí en el chat:

   ```
   /connect localhost:50505
   ```

   Aparece *"Cerebro IA conectado"*. Desde ese momento les hablás por el chat como a cualquiera.
6. Para que Android no cierre Termux: bajá la notificación de Termux y tocá **Acquire wakelock**, o ejecutá `termux-wake-lock` antes de arrancar el puente.

**¿Otra vez?** Las próximas veces alcanza con: abrir Termux → `cd ~/puente_stickman_ia && node puente.js` → `/connect localhost:50505`.

**iPhone/iPad:** no hay Termux. Corré `node puente.js` en una PC en el mismo Wi-Fi y en Minecraft poné `/connect IP-DE-LA-PC:50505`.

## 3. Qué podés pedirles (con IA)

Les hablás por el chat como a personas. Ejemplos:

- `Red, poné un cartel que diga Base secreta de los stickmans`
- `Blue, construime un castillo de piedra con torres`: la IA diseña la construcción bloque por bloque
- `Traé a The Dark Lord y que pelee contra The Chosen One`
- `Chicos, protéjanme de los zombies`
- `TSC, ¿qué opinás de este mundo?`
- `Corn Dog Guy, tengo hambre`: te da comida
- `Hagan una fiesta`: bailan, tiran poderes de colores
- `Acordate de que mi base está en 100 64 -200`: lo guarda en la memoria

Además charlan solos de vez en cuando, reaccionan si les pegás o si muere uno de ellos, y **recuerdan** lo que pasó entre sesiones (`memoria.json`).

Comandos del puente en el chat:

| Comando | Qué hace |
|---|---|
| `!ia estado` | modelo y stickmans cerca |
| `!ia vida on/off` | charla espontánea |
| `!ia responder auto/siempre/mencion` | cuándo contesta la IA |
| `!ia modelo <id>` | cambiar el modelo de Groq |
| `!ia memoria` / `!ia olvidar` | ver o borrar la memoria |

Los mensajes que empiezan con `#` no se mandan a la IA.

## 4. La tableta (funciona con y sin IA)

- **Hablar**: elegís un stickman y escribís. Con el puente responde la IA; sin el puente, el bot local, que entiende órdenes comunes como seguir, quedate, carteles, construí una casa, peleen, bailen, chistes, hacé de noche…
- **Invocar**: los 13 personajes, "los 4 colores" de una, o en modo avanzado: nombre, cantidad, actitud y modo.
- **Órdenes**: seguirme, quieto, pasear, vení, protegeme, neutral, hostil, equipo rojo o azul, bailar, saludar, sentarse, poderes, curar, renombrar, borrar.
- **Poner cartel**: si el texto es largo, pone varios carteles seguidos.
- **Construir**: casa, torre, muro, puente, pirámide, refugio, faro, estatua del stickman, arena de pelea y fogata. Se construye hacia donde mirás.
- **Batallas**: los 4 colores contra TDL, TCO contra TSC, elegir luchadores, todos contra todos, arena, y detener las peleas.
- **IA y ajustes**: estado de la conexión, aparición natural, charla local, burbujas de diálogo.

Si tocás un stickman con la mano vacía, se abre su menú. Las galletitas, el pan o la torta los domestican y los curan.
También aparecen solos en el mundo; eso se puede desactivar en los ajustes.

## Problemas comunes

- **"No se pudo conectar"**: desactivá *Requerir WebSockets cifrados*, fijate que el puente diga "Escuchando en el puerto 50505" y que los trucos estén activados.
- **Los stickmans se ven invisibles o con forma rara**: falta el addon original activado. Este complemento usa sus modelos.
- **"La clave de Groq no es válida"**: editá `clave.txt` (`nano clave.txt`) o borralo y volvé a abrir el puente.
- **`pkg` no instala nada (Termux de Play Store)**: actualizá Termux desde Play Store, ejecutá `termux-change-repo` y después `pkg update -y`. Si sigue fallando, desinstalá y reinstalá Termux.
- **"Permission denied" con `/sdcard/Download`**: volvé a ejecutar `termux-setup-storage` y aceptá el permiso. También podés usar `~/storage/downloads/puente_stickman_ia.zip`.
- **"El puerto 50505 está ocupado"**: cambiá `"puerto"` en `config.json` (`nano config.json`) por otro número entre 1024 y 65535, y usá ese mismo número en `/connect`. Android no deja usar puertos menores a 1024.
- **El puente se cierra solo**: wakelock de Termux (paso 6) y sacá a Termux de la optimización de batería.
- **Límite de Groq (429)**: el puente espera y reintenta solo. Si pasa mucho, poné `"vida_propia": false` en `config.json`.

## Seguridad

- La clave de Groq queda **sólo en tu celular** (`clave.txt`). No la subas a internet ni la compartas. Si se filtra, borrala en console.groq.com y creá otra.
- La IA no puede usar TNT, lava ni comandos peligrosos (`kill`, `clear`, `gamerule`, `op`…): el addon y el puente los bloquean.

## Para desarrolladores

- `construir.py` genera los packs (entidad, animaciones, ícono) y arma el `.mcaddon` y el zip del puente.
- `AVA_IA_BP/scripts/main.js` es el cerebro del juego: acciones, tableta, bot local y canal con el puente.
- `puente/puente.js` es el servidor WebSocket sin dependencias más el cliente de Groq. Con `GROQ_BASE_URL` sirve cualquier API compatible con OpenAI.
