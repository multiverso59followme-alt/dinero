"""Turn the copied MagicRT pack.ini into the Bliss Mobile / Suave pack.ini: header, tuned defaults, new options, bloom passes."""
import re, sys

def opt(name, section, label, mn=None, mx=None, step=None, default=None, toggle=False, show_if=None):
    s = f"[option:{name}]\nsection = {section}\n"
    if show_if: s += f"show_if = {show_if}\n"
    s += f"label = {label}\n"
    if toggle: s += f"type = toggle\ndefault = {default}\n"
    else: s += f"min = {mn}\nmax = {mx}\nstep = {step}\ndefault = {default}\n"
    return s + "\n"

PASSES = """[pass:glow_a]
; Bloom, quarter resolution (glow_a.glsl).
fragment = glow_a.glsl
scale = 0.25
format = r11g11b10f

[pass:glow_b]
; Bloom, eighth resolution (glow_b.glsl).
fragment = glow_b.glsl
scale = 0.125
format = r11g11b10f

"""

PACKS = {
 "bliss_mobile": dict(
  header="""; Bliss Mobile (Chocapic13' Shaders edit) — Bliss's look on MagicLoader 0.1.2, made for phones (Redmi Note 14).
; Built on MagicRT's deferred pipeline (shadows, AO, sky, clouds, water, fog, light shafts), with Bliss's final
; image ported from Bliss v2.1.2: bloom, glowing fog, Purkinje night vision, saturation/crosstalk, vignette,
; and defaults moved to Bliss's taste: thick light shafts, hazy saturated sky, warm sun, low fog.
; For Bliss's tone curve choose AgX in MagicLoader's Image tab (the same AgX Bliss uses).
; Credits: Chocapic13 (Chocapic13' shaders), X0nk (Bliss), MagicLoader (MagicRT). See LICENCIA-BLISS.md.

[pack]
name = Bliss Mobile (Chocapic13' Shaders edit)
version = 1.0
api = 1
post = builtin
terrain_distance = 64
nether_tonemap = aces
materials = on
""",
  defaults=dict(shadow_softness=1.3, shadow_tint=0.7, ao_strength=0.9, foliage_glow=0.5, cloud_coverage=0.55,
    cloud_density=1.2, cirrus=0.6, cloud_shadows=0.7, volumetric=0.55, lens_flare=0.3, aurora=0.35, rayleigh=1.15,
    sky_haze=1.4, sun_warmth=0.8, water_reflection=0.95, water_clarity=0.7, wave_strength=0.8, height_fog=0.5,
    fog_density=0.0012, clear_game_fog=0.6, sun_rays=0.4),
  options=[
    ("exposure", "Bliss: imagen", "Exposición", 0.5, 2.0, 0.05, 1.0),
    ("bloom", "Bliss: imagen", "Bloom", 0, 3, 0.05, 1.0),
    ("bloom_threshold", "Bliss: imagen", "Umbral del bloom", 0.2, 1.5, 0.05, 0.75),
    ("bloomy_fog", "Bliss: imagen", "Niebla luminosa (bloomy fog)", 0, 3, 0.05, 1.0),
    ("purkinje", "Bliss: imagen", "Visión nocturna azul (Purkinje)", 0, 1, 0.01, 0.6),
    ("purkinje_mult", "Bliss: imagen", "Brillo de la visión nocturna", 0.5, 8, 0.1, 3.0, "purkinje>0"),
    ("saturation", "Bliss: imagen", "Saturación", -1, 1, 0.02, 0.1),
    ("crosstalk", "Bliss: imagen", "Crosstalk (aclara colores intensos)", -1, 1, 0.02, 0.0),
    ("vignette", "Bliss: imagen", "Viñeta", 0, 1, 0.01, 0.3),
  ]),
 "suave": dict(
  header="""; Suave — a soft, calm, pastel look on MagicLoader 0.1.2, made for phones (Redmi Note 14).
; Built on MagicRT's deferred pipeline, with the final grade of the "mellow" shaders by TheCMK (MIT) ported:
; Uchimura tone curve, vibrance, saturation, contrast, Purkinje night shift and the depth outline,
; plus soft bloom; defaults moved to a gentle look: soft shadows, pale sky, thin light shafts.
; Not affiliated with mellow (renamed at its author's request). Credits: TheCMK (mellow), MagicLoader (MagicRT).
; See LICENCIA-MELLOW.txt.

[pack]
name = Suave
version = 1.0
api = 1
post = builtin
terrain_distance = 64
nether_tonemap = aces
materials = on
""",
  defaults=dict(shadow_strength=0.65, shadow_tint=0.85, shadow_softness=2.0, ao_strength=0.6, ao_radius=1.1,
    foliage_glow=0.35, cloud_coverage=0.5, cloud_density=0.8, cirrus=0.35, cloud_shadows=0.4, volumetric=0.2,
    lens_flare=0.15, aurora=0.5, rayleigh=0.9, sky_haze=1.2, sun_warmth=0.7, water_clarity=0.6, wave_strength=0.7,
    water_foam=0.5, height_fog=0.4, fog_density=0.0006, sun_rays=0.1, stars=1.0),
  options=[
    ("exposure", "Suave: imagen", "Exposición", 0.5, 2.5, 0.05, 1.1),
    ("bloom", "Suave: imagen", "Bloom", 0, 2, 0.02, 0.4),
    ("bloom_threshold", "Suave: imagen", "Umbral del bloom", 0.2, 1.5, 0.05, 0.8),
    ("tone_curve", "Suave: imagen", "Curva suave (Uchimura)", 0, 1, 0.05, 1.0),
    ("saturation", "Suave: imagen", "Saturación", 0, 2, 0.02, 1.0),
    ("vibrance", "Suave: imagen", "Vibrancia", 0, 2, 0.02, 1.2),
    ("contrast", "Suave: imagen", "Contraste", 0.5, 1.5, 0.01, 1.0),
    ("purkinje", "Suave: imagen", "Noche azulada (Purkinje)", 0, 1, 0.01, 0.5),
    ("outline", "Suave: contornos", "Contornos de bloques", None, None, None, 0, None, True),
    ("outline_thickness", "Suave: contornos", "Grosor del contorno", 1, 4, 1, 1, "outline"),
    ("outline_threshold", "Suave: contornos", "Sensibilidad del contorno", 0.25, 3, 0.25, 1.0, "outline"),
    ("outline_brightness", "Suave: contornos", "Brillo del contorno (<1 oscuro, >1 claro)", 0, 2, 0.05, 1.7, "outline"),
  ]),
}

pack = sys.argv[1]; cfg = PACKS[pack]
t = open(f"{pack}/pack.ini", encoding="utf-8").read()
body = t[t.index("[option:"):]
for k, v in cfg["defaults"].items():
    pat = re.compile(r"(\[option:" + k + r"\]\n(?:[^\[]*?\n)?default = )[^\n]+")
    body, n = pat.subn(lambda m: m.group(1) + str(v), body)
    assert n == 1, k
new = ""
for o in cfg["options"]:
    if len(o) > 9 and o[9]:
        new += opt(o[0], o[1], o[2], default=o[6], toggle=True)
    else:
        new += opt(o[0], o[1], o[2], o[3], o[4], o[5], o[6], show_if=o[7] if len(o) > 7 else None)
i = body.index("[pass:")
body = body[:i] + new + body[i:]
j = body.index("[pass:resolve]")
body = body[:j] + PASSES + body[j:]
open(f"{pack}/pack.ini", "w", encoding="utf-8").write(cfg["header"] + "\n" + body)
print(pack, "pack.ini written")
