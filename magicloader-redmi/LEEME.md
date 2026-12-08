# MagicLoader en el Redmi Note 14

## Por qué no se instala

El archivo `MagicLoader.apk` que tienes **está incompleto**. Es solo la parte "base" de una app dividida
(*split APK*). Su manifiesto exige dos partes más que no vienen en el archivo:

- `split_config.arm64_v8a.apk`: el motor nativo (`libmagicloader_host.so`, `libmagicloader_game.so`), que es lo que dibuja los shaders.
- `split_config.xxhdpi.apk` (o similar): imágenes para la densidad de tu pantalla.

Android rechaza la base sola y dice "no compatible" o "app no instalada". El Redmi Note 14 sí cumple
los requisitos: es ARM64 y tiene Android 10 o más nuevo (la app pide Android 10+).

## Cómo instalarlo bien

1. Consigue la versión **completa** donde bajaste la app: un archivo `.apks`, `.xapk` o `.apkm`, no un `.apk` suelto.
   Si alguien la tiene instalada, puede exportarla completa con **SAI (Split APKs Installer)**.
2. Instálala con **SAI** (gratis en Google Play) o con el instalador que indique la página (APKPure, APKMirror Installer).
3. Si HyperOS la bloquea: Ajustes → Aplicaciones → Permisos → *Instalar apps desconocidas* → permite SAI.
   Si aún falla, desactiva temporalmente *Optimización de MIUI/HyperOS* en Opciones de desarrollador.
4. Necesitas **Minecraft Bedrock (com.mojang.minecraftpe) instalado y comprado**, porque MagicLoader lo carga.

## Paquetes de optimización para el Redmi Note 14 (extra)

Una vez instalada, en MagicLoader: **Packs → Add .zip** y elige uno de estos:

| Archivo | Para qué | Resolución | Sombras | Objetivo |
|---|---|---|---|---|
| `rn14_fluido.zip` | Note 14 4G / 5G, uso diario | 55–85 % + FSR | 1024, 48 bloques | 60 fps |
| `rn14_equilibrado.zip` | Note 14 Pro / Pro+ | 65–100 % + FSR | 2048, 128 bloques | 60 fps |
| `rn14_bateria.zip` | Partidas largas, menos calor | 50–75 % + FSR | 512, 32 bloques | 30 fps |
| `rn14_competitivo.zip` | PvP / parkour | 50–70 % + FSR | 512, 24 bloques | 60 fps máx. |

Úsalos con un shader ligero (MagicVanilla) o con uno pesado (VanillaRT / MagicRT) en el Pro+.
Los `pack.ini` están en `src/`; puedes editar los números y volver a comprimirlos en zip.

Consejos para HyperOS: activa *Modo rendimiento* en Game Turbo, quita el límite de fps de la pantalla
(Ajustes → Pantalla → Frecuencia de actualización → 120 Hz) y juega sin el cargador si el teléfono se calienta.

## Si usas la versión vieja 0.1.2

`MagicLoader-0.1.2_1.apk` **sí está completa**: trae el motor (`lib/arm64-v8a/libmagicloader_host.so`) y no pide partes extra,
así que se instala directo en el Redmi Note 14 (tócala y acepta "instalar apps desconocidas").

- Usa los perfiles de la carpeta **`v0.1.2/`**. Son los mismos, pero sin la sección `[lod]`, que la 0.1.2 no conoce
  y por la que podría rechazar el perfil ("unknown section").
- La 0.1.2 trae menos shaders: MagicVanilla y MagicRT. VanillaRT, Depth of field, Glowing ores y Full bright son de versiones nuevas.
- Está firmada con **otra clave** que la 0.1.8. Para pasar después a la versión completa nueva tendrás que desinstalar la 0.1.2 primero.
- Una versión vieja puede no funcionar con el Minecraft más reciente. Si al abrir el juego se cierra, es eso:
  hace falta la 0.1.8 completa (o una versión anterior de Minecraft).

## Shaders nuevos para la 0.1.2: Bliss Mobile y Suave

Bliss y Mellow son shaders de **Minecraft Java** (OptiFine/Iris). Así como vienen no funcionan en Bedrock ni en MagicLoader,
porque usan otro motor. Por eso los **porté** al formato de shaders de MagicLoader 0.1.2. La base es el pipeline de
MagicRT, que ya funciona en esa versión (sombras, oclusión ambiental, cielo, nubes, agua, niebla, rayos de luz). Encima
puse el aspecto y los efectos de cada shader:

| Shader | Basado en | Qué le porté | Opciones nuevas |
|---|---|---|---|
| **Bliss Mobile (Chocapic13' Shaders edit)** | Bliss v2.1.2 (X0nk / Chocapic13) | Bloom, niebla luminosa, visión nocturna azul (Purkinje), saturación y crosstalk, viñeta; rayos de luz fuertes, cielo saturado, sol cálido | 9 |
| **Suave** | mellow v3.5 (TheCMK, MIT) | Curva Uchimura, vibrancia, saturación, contraste, noche azulada (Purkinje), **contornos de bloques**, bloom suave; sombras suaves y cielo pastel | 12 |

Además conservan las ~44 opciones de MagicRT (nubes, agua, niebla, aurora, estrellas, lluvia, etc.), con valores por
defecto ajustados al estilo de cada uno.

**Cómo instalarlos:** en MagicLoader, **Packs → importar** y elige `shaders-zip/bliss_mobile.zip` o `shaders-zip/suave.zip`.
Si dice "No pack.ini in it", usa los de `shaders-zip/raiz/`.

**Ajustes recomendados:**
- Bliss Mobile: en la pestaña **Image** de MagicLoader elige el tonemap **AgX**. Es la misma curva que usa Bliss.
- Suave: deja el tonemap como esté. El shader ya trae la curva suave de mellow (se ajusta con "Curva suave").
- Son shaders pesados. Combínalos con el perfil `v0.1.2/rn14_fluido.zip` (Note 14 4G / 5G) o `rn14_equilibrado.zip` (Pro / Pro+).
  Si va lento: apaga "Custom clouds", baja "Volumetric light" y "Bloom".

**Qué no pude comprobar:** no tengo un teléfono con MagicLoader para probarlos. Revisé que todos los pasos compilen como
GLSL ES 3.00 contra una réplica del preámbulo del motor (`shaders/herramientas/`) y que ninguno pase de 16 texturas
(el límite de las GPU de celular). Esa misma réplica compila MagicRT original sin errores. Si un shader no carga o
se ve raro, mándame una captura.

Los códigos fuente están en `shaders/bliss_mobile` y `shaders/suave`, con las licencias de Bliss y mellow dentro.
