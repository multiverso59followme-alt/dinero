# Suave: shader para Minecraft Bedrock con los colores de mellow

Shader para Minecraft Bedrock 1.26.60 o más nuevo, hecho a partir de **Newb X** (devendrn, MIT). Le cambié el color
y la luz para que se vea como **mellow** (TheCMK, MIT), y lo ajusté para el **Redmi Note 14 4G** (Helio G99-Ultra,
GPU Mali-G57).

![Simulación de colores](vista-previa-colores.png)

*La imagen es una simulación de los colores hecha con las mismas fórmulas del shader, no una captura del juego.*

## Qué cambia respecto de Newb X

- **Curva de color de mellow**: Uchimura (la curva por defecto de mellow), vibrancia 1.2 y visión nocturna azulada
  (efecto Purkinje), en `src/newb/functions/tonemap.h`. También incluye la inversa, para que la niebla combine con el cielo.
- **Paleta de mellow**: cielo de día azul pastel con horizonte claro, amanecer durazno y rosado, noche azul profunda,
  sol cálido y suave, antorchas más cálidas, agua verde azulada, aurora verde y violeta. Los colores de mellow están
  convertidos a la escala de brillo de Newb.
- **Luz suave**: sombras más claras (0.55), más luz mínima en zonas oscuras y rayos de sol suaves al amanecer.
- **Optimizado para Mali-G57**: ondas de plantas solo hasta 10 bloques, nubes redondeadas con 4 pasos en vez de 5,
  agua más tranquila. La variante **Lite** apaga además la aurora, las ondas, los rayos y el efecto Purkinje.

Todo se ajusta en `src/newb/config.h`. Las opciones nuevas empiezan con `SV_`.

## Compilar el .mcpack

Hace falta Python 3.11 o más nuevo. En la carpeta `suave-bedrock`:

```
python -m pip install -r requirements.txt
./build.sh setup              (en Windows: .\build.bat setup)
./build.sh pack -p android    (en Windows: .\build.bat pack -p android)
```

El archivo `.mcpack` queda en `build/`.

## Instalar en Android

Newb X necesita un launcher que cargue shaders. Su autor recomienda **Wyvern**
(github.com/mcbegamerxx954/wyvern_releases) o **MB Loader**:

1. Instala Wyvern o MB Loader.
2. Abre el `.mcpack` con Minecraft para importarlo, y actívalo en *Configuración → Recursos globales*.
3. Abre el juego desde el launcher.
4. Para elegir la variante (Lite, nubes redondeadas, sin niebla...), toca el engranaje del pack en Recursos globales.

## Créditos y licencias

- Newb X Legacy: devendrn y colaboradores, MIT (`LICENSE-NEWB`).
- mellow: TheCMK, MIT (`LICENSE-MELLOW`).
- Suave no tiene relación con ninguno de los dos proyectos.
