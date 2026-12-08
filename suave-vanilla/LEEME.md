# Suave Vanilla: los colores de mellow sin launcher

Pack de recursos para **Minecraft Bedrock normal**, sin MB Loader, Wyvern ni APK modificado. Se instala tocando
`Suave-Vanilla.mcpack` y se activa en *Configuración → Recursos globales*.

## Qué cambia

- **Cielo** azul pastel de mellow en todos los biomas del mundo normal: más frío en la nieve, más brumoso en
  desiertos y mesetas, gris verdoso en pantanos.
- **Niebla de distancia** suave y clara, como la bruma de mellow. La lluvia nubla menos.
- **Agua** verde azulada de mellow, mezclada al 50 % con el color propio de cada bioma (como hace mellow). El agua
  vista desde abajo también.
- **Pasto y hojas** más suaves y pastel: 20 % menos saturados y un poco más cálidos.
- **Sol** redondo con halo cálido.
- El Nether y el End quedan como en vanilla.

## Lo que no puede hacer

Sin launcher, Minecraft en Android no deja que un pack cambie la luz ni las sombras ni use una curva de color propia.
Eso solo lo hace Vibrant Visuals, y tu GPU Mali-G57 no es compatible (Mojang pide Mali-G68 o G77 como mínimo).
Para sombras, luz y la curva de color de mellow está **Suave** (carpeta `suave-bedrock`), que necesita un launcher.

## Compilar

`herramientas/generar.py` genera el pack a partir del pack vanilla oficial de Mojang (repositorio bedrock-samples, 1.26.60):

```
python3 herramientas/generar.py <bedrock-samples>/resource_pack pack
```

Colores basados en mellow, de TheCMK (licencia MIT); este pack no tiene relación con mellow.
