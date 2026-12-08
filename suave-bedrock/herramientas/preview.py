"""Colour simulation: Newb X defaults vs Suave, through each one's tone curve (not a render of the game)."""
import numpy as np, sys
from PIL import Image, ImageDraw, ImageFont
L = np.array([0.21, 0.71, 0.08])

def newb(c):  # Newb X: extended Reinhard, gamma 1.33
    c = c * (1 + c * 0.063) / (1 + c)
    return np.clip(c, 0, 1) ** (1 / 1.33)

def uch(x):
    m, S0, S1, CP = 0.22, 0.532, 0.532, -2.13675
    t = np.clip(x / m, 0, 1); w0 = 1 - t * t * (3 - 2 * t); w2 = (x >= S0).astype(float); w1 = 1 - w0 - w2
    return m * (np.maximum(x, 0) / m) ** 1.33 * w0 + x * w1 + (1 - (1 - S1) * np.exp(CP * (x - S0))) * w2

def purkinje(c):
    X = c @ np.array([0.5149, 0.3244, 0.1607]); Y = c @ np.array([0.3654, 0.6704, 0.0642]); Z = c @ np.array([0.0248, 0.1248, 0.8504])
    s = np.maximum(Y * (1.33 * (1 + (Y + Z) / (X + 1e-4)) - 1.68), 0)
    b = 1 - np.clip(s / 0.07, 0, 1) ** 2 * (3 - 2 * np.clip(s / 0.07, 0, 1))
    return c + (s[..., None] * np.array([0.6, 0.7, 1.1]) - c) * (0.5 * b)[..., None]

def vibrance(c, k=1.2):
    mn = c.min(-1, keepdims=True); mx = c.max(-1, keepdims=True)
    sat = (1 - np.clip(mx - mn, 0, 1)) * np.clip(1 - mx, 0, 1) * (c @ L)[..., None] * 5
    light = (mn + mx) / 2
    return c + ((light + (c - light) * k) - c) * sat

def suave(c):
    c = purkinje(c * 0.52)
    c = np.clip(uch(c), 0, 1) ** (1 / 1.33)
    return np.clip(vibrance(c), 0, 1)

NEWB = dict(dawn=((0.1,0.4,0.7),(3.0,0.4,0.4),(1.0,0.4,0.1)), day=((0.3,0.9,2.0),(1.0,1.6,1.8),(1.0,0.75,0.57)),
            night=((0.008,0.048,0.08),(0.02,0.06,0.1),(0.01,0.03,0.2)), torch=(1.0,0.52,0.18), sun_i=3.3, shadow=0.7, boost=1.5)
SUAVE = dict(dawn=((0.12,0.42,0.72),(1.9,0.85,0.7),(0.95,0.62,0.36)), day=((0.43,0.88,1.77),(1.37,1.5,1.64),(0.9,0.8,0.7)),
             night=((0.01,0.06,0.16),(0.06,0.075,0.1),(0.05,0.07,0.16)), torch=(1.0,0.68,0.42), sun_i=3.0, shadow=0.55, boost=1.9)
ALB = dict(Pasto=(0.36,0.55,0.22), Piedra=(0.45,0.45,0.45), Arena=(0.82,0.76,0.55), Madera=(0.55,0.4,0.24))

def panel(cfg, curve):
    W, H = 360, 520; img = np.zeros((H, W, 3))
    for i, t in enumerate(("dawn", "day", "night")):
        z, h, sun = map(np.array, cfg[t])
        for y in range(150):
            f = (y / 149) ** 1.6; img[y, i*120:(i+1)*120] = curve((z * (1 - f) + h * f)[None])[0]
        def light(sh):  # Newb X lighting.h: sun * shadow, + sky ambient, + minimum brightness
            l = cfg["sun_i"] * sh * sun; l = l + (h + z) / (1 + l @ L); return l + 0.05 * cfg["boost"] / (1 + l @ L)
        for j, a in enumerate(ALB.values()):
            a = np.array(a)
            lit = a * light(1.0)                    # in the sun
            shade = a * light(1 - cfg["shadow"])     # in shadow
            img[160+j*80:200+j*80, i*120:(i+1)*120] = curve(lit[None])[0]
            img[200+j*80:240+j*80, i*120:(i+1)*120] = curve(shade[None])[0]
    torch = np.array(cfg["torch"]) * 0.9
    for j, a in enumerate(ALB.values()):
        cave = np.array(a) * (torch * (1.0 - 0.12 * j) + 0.012 * cfg["boost"])
        img[480:520, j*90:(j+1)*90] = curve(cave[None])[0]
    return (np.clip(img, 0, 1) * 255).astype(np.uint8)

a, b = panel(NEWB, newb), panel(SUAVE, suave)
out = Image.new("RGB", (360 * 2 + 30, 520 + 70), (24, 24, 28)); out.paste(Image.fromarray(a), (10, 50)); out.paste(Image.fromarray(b), (380, 50))
d = ImageDraw.Draw(out); f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 18)
fs = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 12)
d.text((10, 12), "Newb X original", fill=(230, 230, 230), font=f); d.text((380, 12), "Suave (colores de mellow)", fill=(230, 230, 230), font=f)
d.text((10, 575), "Simulación de colores (no es una captura del juego). Columnas: amanecer · día · noche. Abajo: cueva con antorcha.", fill=(170, 170, 170), font=fs)
out = out.resize((out.width * 2, out.height * 2), Image.NEAREST); out.save(sys.argv[1]); print("saved", sys.argv[1])
