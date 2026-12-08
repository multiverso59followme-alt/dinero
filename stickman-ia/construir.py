#!/usr/bin/env python3
"""Genera los packs del addon "AvA Stickman IA" y los empaqueta.

Uso:  python3 construir.py [carpeta_salida]

Escribe AVA_IA_BP/ y AVA_IA_RP/ (menos scripts/main.js, que se edita a mano)
y arma AvA_Stickman_IA.mcaddon y puente_stickman_ia.zip en la carpeta de salida.
"""
import json
import os
import shutil
import struct
import sys
import zipfile
import zlib

AQUI = os.path.dirname(os.path.abspath(__file__))
BP = os.path.join(AQUI, "AVA_IA_BP")
RP = os.path.join(AQUI, "AVA_IA_RP")
VERSION = [1, 0, 0]

# UUID del pack de recursos del addon original de Sharafinity (v1.1.0)
ORIGINAL_RP = "bddde6d6-a440-4824-841d-f157d5c3eaa0"

UUID_BP = "3af61f29-8854-4781-a682-9a325924913c"
UUID_BP_DATA = "e84cbcf2-7f2e-4c02-82d3-8f948d833535"
UUID_BP_SCRIPT = "8ed18467-c24d-4b94-ab07-489ea1b64965"
UUID_RP = "4390cc24-7f77-41f4-9e89-cd476a9892d8"
UUID_RP_MOD = "cc516f60-a9ac-4865-950c-e0712c2cfcba"

# clave, nombre, vida, daño, geometría, peso de aparición natural, color
PERSONAJES = [
    ("red", "Red", 30, 5, "stick", 10, "cc0000"),
    ("blue", "Blue", 30, 4, "stick", 10, "33ccff"),
    ("green", "Green", 30, 4, "stick", 10, "66cc00"),
    ("yellow", "Yellow", 30, 4, "stick", 10, "ffcc00"),
    ("tco", "The Chosen One", 80, 9, "tsc", 3, "000000"),
    ("tdl", "The Dark Lord", 80, 9, "tsc", 2, "ff0000"),
    ("tsc", "The Second Coming", 60, 7, "tsc", 5, "ff6600"),
    ("victim", "Victim", 20, 2, "tsc", 6, "4f4f4f"),
    ("king_orange", "King Orange", 50, 6, "stick", 3, "d66a00"),
    ("purple", "Purple", 30, 4, "stick", 4, "a3189c"),
    ("pink", "Pink", 30, 4, "stick", 3, "ff7fd2"),
    ("deep_blue", "Deep Blue", 50, 7, "stick", 3, "003cdb"),
    ("cdg", "Corn Dog Guy", 25, 3, "stick", 4, "9a4b41"),
]
GRANDES = ["king_orange", "deep_blue"]  # usan la escala 1.1 del original

MODOS = ["seguir", "libre", "quieto"]
ACTITUDES = ["amigo", "neutral", "hostil", "rojo", "azul"]
FAMILIAS_BASE = ["ava_stickman", "stickman", "mob"]


def escribir(ruta, datos):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta, "w", encoding="utf-8") as f:
        if isinstance(datos, str):
            f.write(datos)
        else:
            json.dump(datos, f, indent=2, ensure_ascii=False)
            f.write("\n")


# ------------------------------------------------------------------ PNG simple
def png(ruta, ancho, alto, pixeles):
    """pixeles: lista de filas de tuplas RGBA."""
    crudo = b"".join(b"\x00" + b"".join(bytes(p) for p in fila) for fila in pixeles)

    def chunk(tipo, datos):
        c = struct.pack(">I", len(datos)) + tipo + datos
        return c + struct.pack(">I", zlib.crc32(tipo + datos) & 0xFFFFFFFF)

    datos = b"\x89PNG\r\n\x1a\n"
    datos += chunk(b"IHDR", struct.pack(">IIBBBBB", ancho, alto, 8, 6, 0, 0, 0))
    datos += chunk(b"IDAT", zlib.compress(crudo, 9))
    datos += chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta, "wb") as f:
        f.write(datos)


def hexrgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def dibujar_stickman(lienzo, cx, base, alto, color, grosor=1):
    """Dibuja un stickman simple en una matriz de píxeles."""
    def punto(x, y):
        for dx in range(grosor):
            for dy in range(grosor):
                xx, yy = int(x) + dx, int(y) + dy
                if 0 <= yy < len(lienzo) and 0 <= xx < len(lienzo[0]):
                    lienzo[yy][xx] = color

    def linea(x0, y0, x1, y1):
        pasos = int(max(abs(x1 - x0), abs(y1 - y0))) * 2 + 1
        for i in range(pasos + 1):
            t = i / pasos
            punto(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t)

    u = alto / 16.0
    cabeza_r = 2.6 * u
    cy = base - alto + cabeza_r + u
    for i in range(64):
        import math
        a = i / 64 * 2 * math.pi
        punto(cx + math.cos(a) * cabeza_r, cy + math.sin(a) * cabeza_r)
    cuello = cy + cabeza_r
    cadera = base - 5.5 * u
    linea(cx, cuello, cx, cadera)
    linea(cx, cuello + 1.5 * u, cx - 4 * u, cuello + 5 * u)
    linea(cx, cuello + 1.5 * u, cx + 4 * u, cuello - 0.5 * u)
    linea(cx, cadera, cx - 3.5 * u, base)
    linea(cx, cadera, cx + 3.5 * u, base)


def iconos():
    # Tableta IA (16x16)
    t = [[(0, 0, 0, 0)] * 16 for _ in range(16)]
    marco = (40, 40, 48, 255)
    pantalla = (20, 26, 60, 255)
    for y in range(1, 15):
        for x in range(2, 14):
            t[y][x] = marco
    for y in range(2, 12):
        for x in range(3, 13):
            t[y][x] = pantalla
    t[13][7] = t[13][8] = (120, 120, 130, 255)
    dibujar_stickman(t, 7, 11, 9, (255, 140, 30, 255))
    t[3][11] = (80, 255, 120, 255)  # led "IA"
    png(os.path.join(RP, "textures/items/ava_tableta.png"), 16, 16, t)

    # Ícono del pack (128x128): los cuatro colores + TSC
    n = 128
    lienzo = [[(18, 20, 36, 255)] * n for _ in range(n)]
    for y in range(n):
        for x in range(n):
            if (x // 8 + y // 8) % 2 == 0:
                lienzo[y][x] = (24, 27, 48, 255)
    colores = ["cc0000", "33ccff", "ff6600", "66cc00", "ffcc00"]
    for i, c in enumerate(colores):
        alto = 56 if i == 2 else 44
        dibujar_stickman(lienzo, 14 + i * 25, 108, alto, hexrgb(c), grosor=3)
    # "IA" en píxeles arriba
    letras = {
        "I": ["111", "010", "010", "010", "111"],
        "A": ["010", "101", "111", "101", "101"],
    }
    x0 = 46
    for letra in "IA":
        for fy, fila in enumerate(letras[letra]):
            for fx, b in enumerate(fila):
                if b == "1":
                    for dy in range(4):
                        for dx in range(4):
                            lienzo[8 + fy * 4 + dy][x0 + fx * 4 + dx] = (90, 255, 140, 255)
        x0 += 20
    for carpeta in (BP, RP):
        png(os.path.join(carpeta, "pack_icon.png"), n, n, lienzo)


# ------------------------------------------------------------- behavior pack
def entidad_bp():
    grupos = {}
    eventos = {}

    for i, (clave, nombre, vida, dano, _geo, _peso, _c) in enumerate(PERSONAJES):
        grupos["ava:c_" + clave] = {
            "minecraft:variant": {"value": i},
            "minecraft:health": {"value": vida, "max": vida},
            "minecraft:attack": {"damage": dano},
        }
        if clave in ("tco", "tdl", "tsc"):
            grupos["ava:c_" + clave]["minecraft:fire_immune"] = {}
    todos_c = ["ava:c_" + p[0] for p in PERSONAJES]
    for p in PERSONAJES:
        eventos["ava:c_" + p[0]] = {
            "remove": {"component_groups": todos_c},
            "add": {"component_groups": ["ava:c_" + p[0]]},
        }

    # Modos de movimiento
    grupos["ava:m_seguir"] = {
        "minecraft:behavior.follow_owner": {
            "priority": 4, "speed_multiplier": 1.25, "start_distance": 7,
            "stop_distance": 3, "can_teleport": True,
        },
        "minecraft:behavior.owner_hurt_by_target": {"priority": 1},
        "minecraft:behavior.owner_hurt_target": {"priority": 2},
        "minecraft:behavior.random_stroll": {"priority": 8, "speed_multiplier": 0.7},
    }
    grupos["ava:m_libre"] = {
        "minecraft:behavior.random_stroll": {"priority": 7, "speed_multiplier": 0.8},
        "minecraft:behavior.owner_hurt_by_target": {"priority": 1},
    }
    grupos["ava:m_quieto"] = {
        "minecraft:movement": {"value": 0},
    }
    todos_m = ["ava:m_" + m for m in MODOS]
    for m in MODOS:
        eventos["ava:m_" + m] = {
            "remove": {"component_groups": todos_m},
            "add": {"component_groups": ["ava:m_" + m]},
        }

    # Actitudes (quién ataca a quién)
    def objetivo(filtros, max_dist=16):
        return {
            "priority": 3, "must_see": False, "reselect_targets": True,
            "within_radius": max_dist,
            "entity_types": [{"filters": filtros, "max_dist": max_dist}],
        }

    no_creeper = {"test": "is_family", "subject": "other", "operator": "!=", "value": "creeper"}
    grupos["ava:a_amigo"] = {
        "minecraft:type_family": {"family": FAMILIAS_BASE + ["ava_amigo"]},
        "minecraft:behavior.nearest_attackable_target": objetivo({"all_of": [
            {"any_of": [
                {"test": "is_family", "subject": "other", "value": "monster"},
                {"test": "is_family", "subject": "other", "value": "ava_hostil"},
            ]},
            no_creeper,
        ]}),
    }
    grupos["ava:a_neutral"] = {
        "minecraft:type_family": {"family": FAMILIAS_BASE + ["ava_neutral"]},
    }
    grupos["ava:a_hostil"] = {
        "minecraft:type_family": {"family": FAMILIAS_BASE + ["ava_hostil", "monster"]},
        "minecraft:behavior.nearest_attackable_target": objetivo({"any_of": [
            {"test": "is_family", "subject": "other", "value": "player"},
            {"test": "is_family", "subject": "other", "value": "ava_amigo"},
            {"test": "is_family", "subject": "other", "value": "villager"},
        ]}, 20),
    }
    for eq, rival in (("rojo", "azul"), ("azul", "rojo")):
        grupos["ava:a_" + eq] = {
            "minecraft:type_family": {"family": FAMILIAS_BASE + ["ava_equipo_" + eq]},
            "minecraft:behavior.nearest_attackable_target": objetivo(
                {"test": "is_family", "subject": "other", "value": "ava_equipo_" + rival}, 32),
        }
    todos_a = ["ava:a_" + a for a in ACTITUDES]
    for a in ACTITUDES:
        eventos["ava:a_" + a] = {
            "remove": {"component_groups": todos_a},
            "add": {"component_groups": ["ava:a_" + a]},
        }

    grupos["ava:domado"] = {"minecraft:is_tamed": {}}
    eventos["ava:domado"] = {"add": {"component_groups": ["ava:domado"]}}

    eventos["minecraft:entity_spawned"] = {
        "sequence": [
            {"add": {"component_groups": ["ava:a_neutral", "ava:m_libre"]}},
            {"randomize": [
                {"weight": p[5], "add": {"component_groups": ["ava:c_" + p[0]]}}
                for p in PERSONAJES
            ]},
        ]
    }

    componentes = {
        "minecraft:type_family": {"family": FAMILIAS_BASE},
        "minecraft:collision_box": {"width": 0.6, "height": 1.8},
        "minecraft:health": {"value": 30, "max": 30},
        "minecraft:attack": {"damage": 4},
        "minecraft:movement": {"value": 0.3},
        "minecraft:navigation.walk": {
            "can_path_over_water": True, "avoid_damage_blocks": True,
            "can_open_doors": True, "can_pass_doors": True, "can_walk": True,
        },
        "minecraft:movement.basic": {},
        "minecraft:jump.static": {},
        "minecraft:can_climb": {},
        "minecraft:physics": {},
        "minecraft:pushable": {"is_pushable": True, "is_pushable_by_piston": True},
        "minecraft:breathable": {"total_supply": 15, "suffocate_time": 0},
        "minecraft:nameable": {"always_show": True, "allow_name_tag_renaming": True},
        "minecraft:despawn": {"despawn_from_distance": {"min_distance": 96, "max_distance": 128},
                              "filters": {"test": "has_tag", "value": "ava_amigo", "operator": "!="}},
        "minecraft:damage_sensor": {"triggers": [
            {"cause": "fall", "deals_damage": "no"},
        ]},
        "minecraft:tameable": {
            "probability": 0.34, "tame_items": ["cookie", "bread", "cake"],
            "tame_event": {"event": "ava:domado", "target": "self"},
        },
        "minecraft:healable": {"items": [
            {"item": "cookie", "heal_amount": 4},
            {"item": "bread", "heal_amount": 6},
            {"item": "golden_apple", "heal_amount": 20},
        ]},
        "minecraft:behavior.float": {"priority": 0},
        "minecraft:behavior.hurt_by_target": {"priority": 1},
        "minecraft:behavior.melee_attack": {"priority": 2, "speed_multiplier": 1.3, "track_target": True},
        "minecraft:behavior.look_at_player": {"priority": 9, "look_distance": 8, "probability": 0.05},
        "minecraft:behavior.random_look_around": {"priority": 10},
        "minecraft:experience_reward": {"on_death": "query.last_hit_by_player ? 5 : 0"},
        "minecraft:conditional_bandwidth_optimization": {},
    }

    return {
        "format_version": "1.21.0",
        "minecraft:entity": {
            "description": {
                "identifier": "ava:stickman",
                "is_spawnable": True,
                "is_summonable": True,
                "is_experimental": False,
                "properties": {
                    "ava:anim": {"type": "int", "range": [0, 6], "default": 0, "client_sync": True},
                },
            },
            "component_groups": grupos,
            "components": componentes,
            "events": eventos,
        },
    }


def generar_bp():
    escribir(os.path.join(BP, "manifest.json"), {
        "format_version": 2,
        "header": {
            "name": "AvA Stickman IA (BP)",
            "description": "Complemento del addon de Alan Becker Stick Figures: stickmans reales de AvA con IA (Groq), chat, carteles, construcciones y más.",
            "uuid": UUID_BP,
            "version": VERSION,
            "min_engine_version": [1, 21, 50],
        },
        "modules": [
            {"type": "data", "uuid": UUID_BP_DATA, "version": VERSION},
            {"type": "script", "language": "javascript", "entry": "scripts/main.js",
             "uuid": UUID_BP_SCRIPT, "version": VERSION},
        ],
        "dependencies": [
            {"uuid": UUID_RP, "version": VERSION},
            {"module_name": "@minecraft/server", "version": "1.16.0"},
            {"module_name": "@minecraft/server-ui", "version": "1.3.0"},
        ],
    })
    escribir(os.path.join(BP, "entities/ava_stickman.json"), entidad_bp())
    escribir(os.path.join(BP, "spawn_rules/ava_stickman.json"), {
        "format_version": "1.8.0",
        "minecraft:spawn_rules": {
            "description": {"identifier": "ava:stickman", "population_control": "animal"},
            "conditions": [{
                "minecraft:spawns_on_surface": {},
                "minecraft:brightness_filter": {"min": 7, "max": 15, "adjust_for_weather": False},
                "minecraft:weight": {"default": 4},
                "minecraft:herd": {"min_size": 1, "max_size": 3},
                "minecraft:density_limit": {"surface": 4},
                "minecraft:biome_filter": {"all_of": [
                    {"test": "has_biome_tag", "value": "overworld"},
                    {"test": "has_biome_tag", "operator": "!=", "value": "ocean"},
                ]},
            }],
        },
    })
    escribir(os.path.join(BP, "items/ava_tableta.json"), {
        "format_version": "1.21.10",
        "minecraft:item": {
            "description": {"identifier": "ava:tableta", "menu_category": {"category": "equipment"}},
            "components": {
                "minecraft:icon": "ava_tableta",
                "minecraft:display_name": {"value": "§bTableta IA AvA"},
                "minecraft:max_stack_size": 1,
                "minecraft:glint": True,
            },
        },
    })
    escribir(os.path.join(BP, "recipes/ava_tableta.json"), {
        "format_version": "1.12",
        "minecraft:recipe_shapeless": {
            "description": {"identifier": "ava:tableta"},
            "tags": ["crafting_table"],
            "ingredients": [
                {"item": "minecraft:stick"}, {"item": "minecraft:redstone"},
                {"item": "minecraft:glass_pane"},
            ],
            "result": {"item": "ava:tableta"},
        },
    })


# ------------------------------------------------------------ resource pack
def generar_rp():
    escribir(os.path.join(RP, "manifest.json"), {
        "format_version": 2,
        "header": {
            "name": "AvA Stickman IA (RP)",
            "description": "Recursos del complemento con IA. Necesita el addon original Alan Becker Stick Figures v1.1.0 activado.",
            "uuid": UUID_RP,
            "version": VERSION,
            "min_engine_version": [1, 21, 50],
        },
        "modules": [{"type": "resources", "uuid": UUID_RP_MOD, "version": VERSION}],
        "dependencies": [{"uuid": ORIGINAL_RP, "version": [1, 1, 0]}],
    })

    texturas = {p[0]: "textures/variant/" + p[0] for p in PERSONAJES}
    grandes = " || ".join("query.variant == %d" % i for i, p in enumerate(PERSONAJES) if p[0] in GRANDES)
    escribir(os.path.join(RP, "entity/ava_stickman.entity.json"), {
        "format_version": "1.10.0",
        "minecraft:client_entity": {
            "description": {
                "identifier": "ava:stickman",
                "materials": {"default": "entity_alphatest"},
                "textures": texturas,
                "geometry": {"stick": "geometry.stick", "tsc": "geometry.stick_tsc"},
                "animations": {
                    "control": "controller.animation.ava_ia.stick",
                    "walk": "animation.stick.walk",
                    "run": "animation.stick.run",
                    "idle": "animation.stick.idle",
                    "sit": "animation.stick.sit",
                    "fly": "animation.stick.fly",
                    "jump": "animation.stick.jump",
                    "climb": "animation.stick.climb",
                    "grande": "animation.stick.lshs_scale",
                    "mirar": "animation.ava_ia.mirar",
                    "golpe": "animation.ava_ia.golpe",
                    "bailar": "animation.ava_ia.bailar",
                    "saludar": "animation.ava_ia.saludar",
                    "hablar": "animation.ava_ia.hablar",
                    "poder": "animation.ava_ia.poder",
                    "construir": "animation.ava_ia.construir",
                },
                "scripts": {
                    "animate": [
                        "control",
                        "mirar",
                        {"grande": grandes},
                        {"golpe": "variable.attack_time > 0.0"},
                        {"bailar": "query.property('ava:anim') == 1"},
                        {"saludar": "query.property('ava:anim') == 2"},
                        {"hablar": "query.property('ava:anim') == 4"},
                        {"poder": "query.property('ava:anim') == 5"},
                        {"construir": "query.property('ava:anim') == 6"},
                    ],
                },
                "render_controllers": ["controller.render.ava_ia.stick"],
                "spawn_egg": {"base_color": "#ffffff", "overlay_color": "#ff6600"},
                "enable_attachables": True,
            }
        },
    })

    escribir(os.path.join(RP, "render_controllers/ava_stickman.render_controllers.json"), {
        "format_version": "1.8.0",
        "render_controllers": {
            "controller.render.ava_ia.stick": {
                "arrays": {
                    "textures": {"Array.pieles": ["Texture." + p[0] for p in PERSONAJES]},
                    "geometries": {"Array.geos": ["Geometry." + p[4] for p in PERSONAJES]},
                },
                "geometry": "Array.geos[query.variant]",
                "materials": [{"*": "Material.default"}],
                "textures": ["Array.pieles[query.variant]"],
            }
        },
    })

    sentado = "query.property('ava:anim') == 3"
    estados = {
        "quieto": {
            "animations": ["idle"],
            "transitions": [
                {"sentado": sentado},
                {"volando": "!query.is_on_ground && !query.is_in_water && query.vertical_speed < -0.6"},
                {"saltando": "!query.is_on_ground && query.vertical_speed > 0.05"},
                {"corriendo": "query.modified_move_speed > 0.9 && query.is_on_ground"},
                {"caminando": "query.modified_move_speed > 0.1 && query.is_on_ground"},
            ],
            "blend_transition": 0.15,
        },
        "caminando": {
            "animations": ["walk"],
            "transitions": [
                {"sentado": sentado},
                {"saltando": "!query.is_on_ground && query.vertical_speed > 0.05"},
                {"corriendo": "query.modified_move_speed > 0.9 && query.is_on_ground"},
                {"quieto": "query.modified_move_speed < 0.05"},
            ],
            "blend_transition": 0.15,
        },
        "corriendo": {
            "animations": ["run"],
            "transitions": [
                {"sentado": sentado},
                {"saltando": "!query.is_on_ground && query.vertical_speed > 0.05"},
                {"caminando": "query.modified_move_speed < 0.75 && query.modified_move_speed >= 0.1"},
                {"quieto": "query.modified_move_speed < 0.1"},
            ],
            "blend_transition": 0.12,
        },
        "saltando": {
            "animations": ["jump"],
            "transitions": [
                {"volando": "!query.is_on_ground && query.vertical_speed < -0.6"},
                {"quieto": "query.is_on_ground"},
            ],
            "blend_transition": 0.08,
        },
        "volando": {
            "animations": ["fly"],
            "transitions": [{"quieto": "query.is_on_ground || query.is_in_water"}],
            "blend_transition": 0.2,
        },
        "sentado": {
            "animations": ["sit"],
            "transitions": [{"quieto": "query.property('ava:anim') != 3"}],
            "blend_transition": 0.2,
        },
    }
    escribir(os.path.join(RP, "animation_controllers/ava_stickman.animation_controllers.json"), {
        "format_version": "1.10.0",
        "animation_controllers": {
            "controller.animation.ava_ia.stick": {"initial_state": "quieto", "states": estados}
        },
    })

    # Animaciones propias (se suman a las del original). Huesos del modelo:
    # pala=cabeza, badan=cuerpo, tanan=brazo der., tari=brazo izq., kaki/kanan=piernas
    escribir(os.path.join(RP, "animations/ava_stickman.animation.json"), {
        "format_version": "1.8.0",
        "animations": {
            "animation.ava_ia.mirar": {
                "loop": True,
                "bones": {"pala": {"rotation": [
                    "math.clamp(query.target_x_rotation, -40, 40)",
                    "math.clamp(query.target_y_rotation, -60, 60)", 0]}},
            },
            "animation.ava_ia.golpe": {
                "loop": True,
                "bones": {
                    "tanan": {"rotation": ["-110 * math.sin(variable.attack_time * 180)", 0, 0]},
                    "badan": {"rotation": [0, "25 * math.sin(variable.attack_time * 180)", 0]},
                },
            },
            "animation.ava_ia.bailar": {
                "loop": True,
                "bones": {
                    "badan": {"rotation": [0, 0, "math.sin(query.life_time * 400) * 12"]},
                    "pala": {"rotation": ["math.sin(query.life_time * 800) * 15", 0, 0]},
                    "tanan": {"rotation": ["-150 + math.sin(query.life_time * 800) * 25", 0, 0]},
                    "tari": {"rotation": ["-150 - math.sin(query.life_time * 800) * 25", 0, 0]},
                    "kaki": {"rotation": ["math.max(0, math.sin(query.life_time * 400)) * -40", 0, 0]},
                    "kanan": {"rotation": ["math.max(0, -math.sin(query.life_time * 400)) * -40", 0, 0]},
                },
            },
            "animation.ava_ia.saludar": {
                "loop": True,
                "bones": {"tanan": {"rotation": ["-165", 0, "math.sin(query.life_time * 720) * 25"]}},
            },
            "animation.ava_ia.hablar": {
                "loop": True,
                "bones": {
                    "pala": {"rotation": ["math.sin(query.life_time * 900) * 6", 0, 0]},
                    "tanan": {"rotation": ["-35 + math.sin(query.life_time * 300) * 20", 0, 0]},
                    "tari": {"rotation": ["-20 + math.cos(query.life_time * 260) * 15", 0, 0]},
                },
            },
            "animation.ava_ia.poder": {
                "loop": True,
                "bones": {
                    "tanan": {"rotation": ["-95", 0, 0]},
                    "tari": {"rotation": ["-95", 0, 0]},
                    "akar": {"position": [0, "math.sin(query.life_time * 360) * 1.5 + 1.5", 0]},
                },
            },
            "animation.ava_ia.construir": {
                "loop": True,
                "bones": {
                    "tanan": {"rotation": ["-60 - math.abs(math.sin(query.life_time * 700)) * 70", 0, 0]},
                    "badan": {"rotation": ["math.abs(math.sin(query.life_time * 700)) * 10", 0, 0]},
                },
            },
        },
    })

    escribir(os.path.join(RP, "textures/item_texture.json"), {
        "resource_pack_name": "ava_stickman_ia",
        "texture_name": "atlas.items",
        "texture_data": {"ava_tableta": {"textures": "textures/items/ava_tableta"}},
    })
    lang = [
        "pack.name=AvA Stickman IA",
        "pack.description=Stickmans de Alan Becker con IA",
        "entity.ava:stickman.name=Stickman AvA",
        "item.spawn_egg.entity.ava:stickman.name=Generar Stickman AvA",
        "item.ava:tableta=Tableta IA AvA",
        "item.ava:tableta.name=Tableta IA AvA",
        "action.hint.exit.ava:stickman=Bajar",
    ]
    for archivo in ("en_US.lang", "es_ES.lang", "es_MX.lang"):
        escribir(os.path.join(RP, "texts", archivo), "\n".join(lang) + "\n")
    escribir(os.path.join(RP, "texts/languages.json"), ["en_US", "es_ES", "es_MX"])


# ----------------------------------------------------------------- empaquetar
def zip_carpeta(z, carpeta, prefijo, excluir=()):
    for raiz, _dirs, archivos in os.walk(carpeta):
        for a in sorted(archivos):
            ruta = os.path.join(raiz, a)
            rel = os.path.relpath(ruta, carpeta)
            if any(rel.startswith(e) or a == e for e in excluir):
                continue
            z.write(ruta, prefijo + "/" + rel.replace(os.sep, "/"))


def empaquetar(salida):
    os.makedirs(salida, exist_ok=True)
    mc = os.path.join(salida, "AvA_Stickman_IA.mcaddon")
    with zipfile.ZipFile(mc, "w", zipfile.ZIP_DEFLATED) as z:
        zip_carpeta(z, BP, "AvA Stickman IA BP")
        zip_carpeta(z, RP, "AvA Stickman IA RP")
    pz = os.path.join(salida, "puente_stickman_ia.zip")
    with zipfile.ZipFile(pz, "w", zipfile.ZIP_DEFLATED) as z:
        zip_carpeta(z, os.path.join(AQUI, "puente"), "puente_stickman_ia",
                    excluir=("memoria.json", "clave.txt", "node_modules"))
        z.write(os.path.join(AQUI, "LEEME.md"), "puente_stickman_ia/LEEME.md")
    return mc, pz


if __name__ == "__main__":
    if os.path.isdir(RP):
        shutil.rmtree(RP)
    for sub in ("entities", "items", "recipes", "spawn_rules"):
        shutil.rmtree(os.path.join(BP, sub), ignore_errors=True)
    generar_bp()
    generar_rp()
    iconos()
    salida = sys.argv[1] if len(sys.argv) > 1 else os.path.join(AQUI, "..", "entregas")
    for r in empaquetar(salida):
        print("listo:", os.path.relpath(r))
