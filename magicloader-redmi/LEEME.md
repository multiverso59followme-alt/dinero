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
