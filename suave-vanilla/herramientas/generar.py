"""Build the Suave Vanilla resource pack (no loader needed) from Mojang's vanilla resource pack (bedrock-samples).

Usage: python3 generar.py <bedrock-samples/resource_pack> <output folder>
Changes, in mellow's palette (TheCMK, MIT): sky colour per biome, soft distance haze, teal water,
softer pastel grass and leaves, and a soft round sun. Nether and End are left as vanilla.
"""
import colorsys, json, math, os, sys, uuid
import numpy as np
from PIL import Image

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)

def hexrgb(h): h = h.lstrip("#"); return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)]) / 255.0
def rgbhex(c): c = np.clip(np.round(np.asarray(c) * 255), 0, 255).astype(int); return "#%02X%02X%02X" % tuple(c)
def mix(a, b, t): return a * (1 - t) + b * t

# mellow's palette (lib defaults), as display colours
MELLOW_SKY = hexrgb("#7FA6DB")       # noon sky top 0.17,0.35,0.70 linear, softened
MELLOW_HAZE = hexrgb("#C6D6EA")      # noon sky horizon 0.50,0.55,0.60 linear
MELLOW_WATER = hexrgb("#1F9C8A")     # water 0.00,0.35,0.25 linear
MELLOW_WATER_FOG = hexrgb("#1E7F86")

COLD = ("ice", "frozen", "cold", "snow", "taiga", "grove", "peaks", "slopes", "mega_spruce", "spruce")
DRY = ("desert", "mesa", "badlands", "savanna")
SKIP = ("hell", "nether", "basalt", "crimson", "warped", "soulsand", "the_end")

def sky_for(name):
    if any(k in name for k in COLD): return mix(MELLOW_SKY, hexrgb("#8FB4E6"), 0.6)
    if any(k in name for k in DRY): return mix(MELLOW_SKY, hexrgb("#A9BCD6"), 0.6)
    if "swamp" in name or "mangrove" in name: return mix(MELLOW_SKY, hexrgb("#93A8B8"), 0.6)
    if "pale_garden" in name: return hexrgb("#B9BDC2")
    if "cherry" in name: return mix(MELLOW_SKY, hexrgb("#A7B4E3"), 0.4)
    return MELLOW_SKY

# 1. client biome files: copied whole from vanilla, with sky colour and water colour changed
bdir = os.path.join(out, "biomes"); os.makedirs(bdir, exist_ok=True)
n = 0
for f in sorted(os.listdir(os.path.join(src, "biomes"))):
    name = f.replace(".client_biome.json", "")
    if any(k in name for k in SKIP): continue
    d = json.load(open(os.path.join(src, "biomes", f)))
    comp = d["minecraft:client_biome"]["components"]
    comp["minecraft:sky_color"] = {"sky_color": rgbhex(sky_for(name))}
    water = comp.get("minecraft:water_appearance", {})
    vanilla_water = hexrgb(water.get("surface_color", "#44AFF5"))
    water["surface_color"] = rgbhex(mix(MELLOW_WATER, vanilla_water, 0.5))   # mellow: BIOME_WATER_CONTRIBUTION 0.5
    comp["minecraft:water_appearance"] = water
    json.dump(d, open(os.path.join(bdir, f), "w"), indent=2); n += 1
print("biomes:", n)

# 2. fog: soft distance haze, gentler rain fog, teal water fog (default fog, which every biome builds on)
fdir = os.path.join(out, "fogs"); os.makedirs(fdir, exist_ok=True)
d = json.load(open(os.path.join(src, "fogs", "default_fog_setting.json")))
dist = d["minecraft:fog_settings"]["distance"]
dist["air"].update({"fog_start": 0.72, "fog_end": 1.0, "fog_color": rgbhex(MELLOW_HAZE)})
dist["weather"].update({"fog_start": 0.3, "fog_end": 0.85, "fog_color": "#8A929C"})
dist["water"].update({"fog_end": 72.0, "fog_color": rgbhex(MELLOW_WATER_FOG)})
dist["water"]["transition_fog"]["init_fog"]["fog_color"] = rgbhex(MELLOW_WATER_FOG)
json.dump(d, open(os.path.join(fdir, "default_fog_setting.json"), "w"), indent=2)
# per-biome water fog in the same teal family (keeps each biome's own hue at 40%)
m = 0
for f in sorted(os.listdir(os.path.join(src, "fogs"))):
    if f == "default_fog_setting.json" or any(k in f for k in SKIP): continue
    d = json.load(open(os.path.join(src, "fogs", f)))
    w = d["minecraft:fog_settings"].get("distance", {}).get("water")
    if not w: continue
    c = rgbhex(mix(MELLOW_WATER_FOG, hexrgb(w["fog_color"]), 0.4))
    w["fog_color"] = c
    if "transition_fog" in w: w["transition_fog"]["init_fog"]["fog_color"] = c
    json.dump(d, open(os.path.join(fdir, f), "w"), indent=2); m += 1
print("fogs:", m + 1)

# 3. grass and leaves colour maps: mellow's softer, slightly warm greens
cdir = os.path.join(out, "textures", "colormap"); os.makedirs(cdir, exist_ok=True)
for f in sorted(os.listdir(os.path.join(src, "textures", "colormap"))):
    a = np.array(Image.open(os.path.join(src, "textures", "colormap", f)).convert("RGBA")).astype(float) / 255
    rgb = a[..., :3]
    hsv = np.array([colorsys.rgb_to_hsv(*p) for p in rgb.reshape(-1, 3)]).reshape(rgb.shape)
    hsv[..., 0] = hsv[..., 0] - 0.012 * np.sin(hsv[..., 0] * 2 * math.pi)   # greens lean a touch warmer
    hsv[..., 1] *= 0.8                                                     # pastel: 20% less saturated
    hsv[..., 2] = np.clip(hsv[..., 2] * 1.05, 0, 1)
    rgb2 = np.array([colorsys.hsv_to_rgb(*p) for p in hsv.reshape(-1, 3)]).reshape(rgb.shape)
    a[..., :3] = rgb2
    Image.fromarray((a * 255).round().astype(np.uint8)).save(os.path.join(cdir, f))
print("colormaps:", len(os.listdir(cdir)))

# 4. sun: soft round warm disc with a halo (drawn additively, so black is transparent)
edir = os.path.join(out, "textures", "environment"); os.makedirs(edir, exist_ok=True)
y, x = np.mgrid[0:32, 0:32] + 0.5
r = np.hypot(x - 16, y - 16)
core = np.clip(1.0 - (r - 3.6) / 1.2, 0, 1)
halo = np.exp(-((r / 6.0) ** 2)) * 0.45
img = core[..., None] * np.array([1.0, 0.97, 0.88]) + halo[..., None] * np.array([1.0, 0.82, 0.58])
sun = np.dstack([np.clip(img, 0, 1), np.ones((32, 32))])
Image.fromarray((sun * 255).round().astype(np.uint8)).save(os.path.join(edir, "sun.png"))

# 5. manifest and icon
manifest = {"format_version": 2,
  "header": {"name": "Suave Vanilla", "description": "Colores de mellow sin launcher: cielo, niebla, agua y vegetación. Para Redmi Note 14.",
             "uuid": "7c1f3d52-5a8e-4f0b-9a64-2d1e6b8f9c31", "version": [1, 0, 0], "min_engine_version": [1, 21, 120]},
  "modules": [{"type": "resources", "uuid": "b3e4a7c9-1d2f-4e85-8b6a-5f7c9d0e1a24", "version": [1, 0, 0]}],
  "metadata": {"authors": ["Suave"], "license": "MIT (palette from mellow by TheCMK)"}}
json.dump(manifest, open(os.path.join(out, "manifest.json"), "w"), indent=2)
icon = np.zeros((128, 128, 3)); yy = np.linspace(0, 1, 128)[:, None, None]
icon[:] = mix(MELLOW_SKY, MELLOW_HAZE, yy); icon[96:] = hexrgb("#7FA866") * 0.95
icon += (np.hypot(*(np.mgrid[0:128, 0:128] - np.array([40, 84])[:, None, None])) < 14)[..., None] * 0.35
Image.fromarray((np.clip(icon, 0, 1) * 255).astype(np.uint8)).save(os.path.join(out, "pack_icon.png"))
print("done")
