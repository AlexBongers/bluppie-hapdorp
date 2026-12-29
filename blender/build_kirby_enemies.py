"""Build 5 adorable Kirby-style 3D Enemies & Boss + 3 Copy Ability Crowns for Bluppie!
Exports to godot/assets/models/:
  - enemy_wobbel.glb     : Cute Waddle-Dee-inspired orange buddy (normal Kirby enemy -> Super Star Spit!)
  - enemy_vlammetje.glb  : Fiery little imp with dancing 3-tier flame crest (inhale -> VUUR-KRACHT / Fire Kirby!)
  - enemy_ijspopje.glb   : Frosty snowman sprite with striped beanie (inhale -> IJS-KRACHT / Ice Kirby!)
  - enemy_vonkje.glb     : Electric golden-violet star zapper (inhale -> BLIKSEM-KRACHT / Spark Kirby!)
  - boss_king.glb        : Plump comical Royal Mini-Boss with golden crown, royal cape & stompy boots!
  - hat_fire.glb         : Stylized Kirby Fire Crown worn on Bluppie's head!
  - hat_ice.glb          : Sparkling Crystal Ice Tiara worn on Bluppie's head!
  - hat_spark.glb        : Electric Golden Lightning Crown worn on Bluppie's head!
Plus EEVEE preview PNG: blender/previews/showcase_kirby_enemies.png
"""
import math
import os
import sys
import bmesh
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import (
    BLENDER_DIR,
    MODELS_DIR,
    reset_scene,
    make_material,
    create_mesh_obj,
    create_uv_sphere,
    create_cylinder,
    create_box,
    join_and_ground,
    export_glb,
    render_preview,
)


def create_torus(name, major_r, minor_r, maj_seg=24, min_seg=10, loc=(0, 0, 0), rot=(0, 0, 0), mat=None):
    bm = bmesh.new()
    rings = []
    for i in range(maj_seg):
        a = 2.0 * math.pi * i / maj_seg
        ca, sa = math.cos(a), math.sin(a)
        ring = []
        for j in range(min_seg):
            b = 2.0 * math.pi * j / min_seg
            r = major_r + minor_r * math.cos(b)
            ring.append(bm.verts.new((ca * r, sa * r, minor_r * math.sin(b))))
        rings.append(ring)
    for i in range(maj_seg):
        ni = (i + 1) % maj_seg
        for j in range(min_seg):
            nj = (j + 1) % min_seg
            bm.faces.new((rings[i][j], rings[ni][j], rings[ni][nj], rings[i][nj]))
    obj = create_mesh_obj(name, bm, mat=mat, smooth=True)
    obj.location = loc
    obj.rotation_euler = rot
    return obj


def make_palette():
    return {
        "wobbel_body": make_material("E_Wobbel", "#FF7F4A", roughness=0.32),
        "wobbel_face": make_material("E_WobbelFace", "#FFE2C2", roughness=0.38),
        "wobbel_foot": make_material("E_WobbelFoot", "#FFAE24", roughness=0.34),
        "blush": make_material("E_Blush", "#FF689A", roughness=0.38),
        "eye_dark": make_material("E_EyeDark", "#121830", roughness=0.06),
        "eye_hi": make_material("E_EyeHi", "#FFFFFF", roughness=0.05, emission_hex="#FFFFFF", emission_strength=1.1),
        "fire_body": make_material("E_FireBody", "#E83E28", roughness=0.32),
        "fire_orange": make_material("E_FireOrange", "#FF7E1A", roughness=0.22, emission_hex="#FF6A10", emission_strength=0.65),
        "fire_yellow": make_material("E_FireYellow", "#FFE638", roughness=0.18, emission_hex="#FFD824", emission_strength=1.35),
        "fire_boot": make_material("E_FireBoot", "#7A1B16", roughness=0.36),
        "ice_body": make_material("E_IceBody", "#C8F2FF", roughness=0.18),
        "ice_crystal": make_material("E_IceCrystal", "#5CE0FF", roughness=0.12, emission_hex="#4ED8FF", emission_strength=0.65),
        "ice_hat": make_material("E_IceHat", "#3B7CF6", roughness=0.45),
        "ice_trim": make_material("E_IceTrim", "#FFFFFF", roughness=0.50),
        "carrot": make_material("E_Carrot", "#FF741A", roughness=0.36),
        "spark_body": make_material("E_SparkBody", "#7C3AED", roughness=0.28),
        "spark_gold": make_material("E_SparkGold", "#FFE42E", roughness=0.16, emission_hex="#FFDC20", emission_strength=1.4),
        "spark_cyan": make_material("E_SparkCyan", "#3CEEFF", roughness=0.18, emission_hex="#2AE8FF", emission_strength=1.1),
        "boss_body": make_material("E_BossBody", "#3458B8", roughness=0.34),
        "boss_belly": make_material("E_BossBelly", "#FFE8B8", roughness=0.42),
        "boss_cape": make_material("E_BossCape", "#E62848", roughness=0.46),
        "boss_gold": make_material("E_BossGold", "#FFD438", roughness=0.22, metallic=0.55, emission_hex="#FFB818", emission_strength=0.35),
        "boss_gem": make_material("E_BossGem", "#26E8FF", roughness=0.10, emission_hex="#20D8FF", emission_strength=1.2),
        "boss_brow": make_material("E_BossBrow", "#FFF6DC", roughness=0.45),
        "crown_band": make_material("H_Band", "#FF3E5E", roughness=0.28),
    }


def add_cute_eyes(parts, pal, y_face: float, z_eye: float, x_sep: float = 0.16, scale: float = 1.0, angry: bool = False):
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Eye_{sgn}", 0.085 * scale, 16, 12, (0.78, 0.42, 1.25), (sgn * x_sep, y_face, z_eye), mat=pal["eye_dark"]))
        parts.append(create_uv_sphere(f"EyeHi_{sgn}", 0.036 * scale, 10, 8, (0.9, 0.5, 1.0), (sgn * x_sep - 0.015 * scale, y_face + 0.032 * scale, z_eye + 0.038 * scale), mat=pal["eye_hi"]))
        parts.append(create_uv_sphere(f"Blush_{sgn}", 0.075 * scale, 12, 8, (1.25, 0.35, 0.72), (sgn * (x_sep + 0.12 * scale), y_face - 0.03 * scale, z_eye - 0.09 * scale), mat=pal["blush"]))
        if angry:
            parts.append(create_box(f"Brow_{sgn}", (0.16 * scale, 0.06 * scale, 0.055 * scale), (sgn * x_sep, y_face + 0.02 * scale, z_eye + 0.11 * scale), (0, math.radians(-sgn * 18), 0), mat=pal["boss_brow"], bevel=0.015))


def build_enemy_wobbel(pal):
    """Super cute round apricot Waddle-Dee-like buddy!"""
    parts = []
    parts.append(create_uv_sphere("Body", 0.50, 24, 18, (1.04, 0.98, 0.96), (0, 0, 0.56), mat=pal["wobbel_body"]))
    # Cream face patch
    parts.append(create_uv_sphere("FacePatch", 0.38, 20, 14, (1.08, 0.48, 0.90), (0, 0.34, 0.56), mat=pal["wobbel_face"]))
    add_cute_eyes(parts, pal, 0.50, 0.62, 0.14, 1.05, angry=False)
    # Little stubby waving arms
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Arm_{sgn}", 0.16, 14, 10, (1.25, 0.9, 0.85), (sgn * 0.50, 0.05, 0.54), (0, math.radians(-sgn * 16), 0), mat=pal["wobbel_body"]))
        parts.append(create_uv_sphere(f"Foot_{sgn}", 0.19, 16, 10, (0.95, 1.45, 0.55), (sgn * 0.22, 0.08, 0.10), mat=pal["wobbel_foot"]))
    # Cute tuft on top
    parts.append(create_uv_sphere("Tuft", 0.11, 12, 8, (1.0, 1.0, 1.25), (0, -0.04, 1.04), mat=pal["wobbel_body"]))
    return join_and_ground(parts, "enemy_wobbel")


def build_enemy_vlammetje(pal):
    """Fiery cute imp with dancing 3-layer flame crown (gives Fire Kirby!)."""
    parts = []
    parts.append(create_uv_sphere("Body", 0.50, 24, 18, (1.02, 0.98, 0.96), (0, 0, 0.56), mat=pal["fire_body"]))
    # Glowing flame crest on top!
    parts.append(create_cylinder("FlameCore", 0.34, 0.02, 0.68, 12, (0, -0.02, 1.20), mat=pal["fire_yellow"]))
    for a_deg in (0, 72, 144, 216, 288):
        a = math.radians(a_deg)
        parts.append(create_cylinder(f"Flame_{a_deg}", 0.20, 0.02, 0.54, 10, (math.cos(a) * 0.22, math.sin(a) * 0.20, 1.08), (math.sin(a) * 0.35, -math.cos(a) * 0.35, 0), mat=pal["fire_orange"]))
    # Eyes + mischievous smile
    add_cute_eyes(parts, pal, 0.46, 0.62, 0.15, 1.0, angry=True)
    parts.append(create_uv_sphere("Mouth", 0.11, 12, 8, (1.3, 0.4, 0.7), (0, 0.48, 0.44), mat=pal["fire_yellow"]))
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Arm_{sgn}", 0.16, 12, 10, (1.2, 0.9, 0.85), (sgn * 0.49, 0.06, 0.52), mat=pal["fire_orange"]))
        parts.append(create_uv_sphere(f"Boot_{sgn}", 0.19, 14, 10, (0.95, 1.45, 0.55), (sgn * 0.22, 0.08, 0.10), mat=pal["fire_boot"]))
    return join_and_ground(parts, "enemy_vlammetje")


def build_enemy_ijspopje(pal):
    """Cute Chilly-inspired icy snowman sprite with cozy blue beanie (gives Ice Kirby!)."""
    parts = []
    # Lower plump snow-body + round snow-head
    parts.append(create_uv_sphere("LowerBody", 0.48, 22, 16, (1.06, 1.02, 0.86), (0, 0, 0.42), mat=pal["ice_body"]))
    parts.append(create_uv_sphere("Head", 0.38, 22, 16, (1.02, 0.98, 0.95), (0, 0, 0.94), mat=pal["ice_body"]))
    # Cozy blue beanie + white fluffy rim + pom-pom
    parts.append(create_torus("HatRim", 0.35, 0.085, 22, 10, (0, 0, 1.18), mat=pal["ice_trim"]))
    parts.append(create_uv_sphere("Beanie", 0.36, 20, 12, (1.0, 1.0, 0.85), (0, -0.02, 1.32), mat=pal["ice_hat"]))
    parts.append(create_uv_sphere("Pom", 0.13, 14, 10, (1, 1, 1), (0, -0.08, 1.62), mat=pal["ice_trim"]))
    # Cute carrot button nose & eyes
    add_cute_eyes(parts, pal, 0.35, 0.98, 0.13, 0.90, angry=False)
    parts.append(create_cylinder("Carrot", 0.06, 0.012, 0.24, 10, (0, 0.44, 0.88), (math.radians(-90), 0, 0), mat=pal["carrot"]))
    # Floating crystal snowflakes on sides
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Mitt_{sgn}", 0.14, 12, 10, (1.1, 1.0, 0.9), (sgn * 0.48, 0.08, 0.56), mat=pal["ice_crystal"]))
        parts.append(create_uv_sphere(f"Shoe_{sgn}", 0.18, 14, 10, (0.95, 1.4, 0.55), (sgn * 0.22, 0.06, 0.10), mat=pal["ice_crystal"]))
    return join_and_ground(parts, "enemy_ijspopje")


def build_enemy_vonkje(pal):
    """Cute bouncy electric star-buddy with glowing lightning antennae (gives Spark Kirby!)."""
    parts = []
    parts.append(create_uv_sphere("Body", 0.48, 24, 18, (1.06, 0.96, 0.96), (0, 0, 0.56), mat=pal["spark_body"]))
    # Glowing electric collar ring positioned low below his cute eyes!
    parts.append(create_torus("ZapRing", 0.50, 0.052, 24, 10, (0, 0, 0.34), (math.radians(10), 0, 0), mat=pal["spark_cyan"]))
    # Cute twin lightning-bolt ears on top!
    for sgn in (-1, 1):
        parts.append(create_cylinder(f"EarLo_{sgn}", 0.08, 0.06, 0.34, 8, (sgn * 0.24, 0, 1.06), (0, math.radians(sgn * 22), 0), mat=pal["spark_gold"]))
        parts.append(create_cylinder(f"EarHi_{sgn}", 0.09, 0.015, 0.34, 8, (sgn * 0.32, 0, 1.32), (0, math.radians(-sgn * 14), 0), mat=pal["spark_gold"]))
        parts.append(create_uv_sphere(f"Arm_{sgn}", 0.15, 12, 10, (1.15, 0.9, 0.85), (sgn * 0.50, 0.05, 0.54), mat=pal["spark_gold"]))
        parts.append(create_uv_sphere(f"Boot_{sgn}", 0.18, 14, 10, (0.95, 1.45, 0.55), (sgn * 0.22, 0.08, 0.10), mat=pal["spark_gold"]))
    add_cute_eyes(parts, pal, 0.44, 0.62, 0.15, 1.0, angry=True)
    return join_and_ground(parts, "enemy_vonkje")


def build_boss_king(pal):
    """Comical plump Royal Kirby Mini-Boss wearing a gleaming golden crown & red cape!"""
    parts = []
    # Big round chubby body + cream belly
    parts.append(create_uv_sphere("BossBody", 1.15, 28, 20, (1.08, 1.0, 0.98), (0, 0, 1.32), mat=pal["boss_body"]))
    parts.append(create_uv_sphere("BossBelly", 0.86, 22, 16, (1.02, 0.55, 0.88), (0, 0.68, 1.14), mat=pal["boss_belly"]))
    # Royal red velvet cape flowing behind!
    parts.append(create_box("Cape", (1.68, 0.20, 1.52), (0, -1.20, 1.12), (math.radians(20), 0, 0), mat=pal["boss_cape"], bevel=0.08))
    parts.append(create_torus("CapeCollar", 0.78, 0.16, 24, 10, (0, -0.05, 2.02), mat=pal["ice_trim"]))
    # Tilted gleaming Golden Royal Crown with cyan jewel!
    parts.append(create_cylinder("CrownBase", 0.56, 0.64, 0.38, 16, (0, 0, 2.48), mat=pal["boss_gold"]))
    for i in range(6):
        a = i * math.pi / 3.0
        parts.append(create_cylinder(f"Spike_{i}", 0.13, 0.02, 0.36, 8, (math.cos(a) * 0.54, math.sin(a) * 0.54, 2.78), mat=pal["boss_gold"]))
    parts.append(create_uv_sphere("CrownGem", 0.15, 12, 10, (1, 0.6, 1.1), (0, 0.60, 2.50), mat=pal["boss_gem"]))
    # Expressive comical eyes, big royal eyebrows, puffy mustache!
    add_cute_eyes(parts, pal, 1.05, 1.62, 0.32, 1.85, angry=True)
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Stache_{sgn}", 0.22, 14, 10, (1.45, 0.65, 0.72), (sgn * 0.26, 1.12, 1.34), (0, math.radians(-sgn * 14), 0), mat=pal["boss_brow"]))
        parts.append(create_uv_sphere(f"Arm_{sgn}", 0.38, 16, 12, (1.30, 0.92, 0.88), (sgn * 1.18, 0.12, 1.32), (0, math.radians(-sgn * 20), 0), mat=pal["boss_body"]))
        parts.append(create_uv_sphere(f"StompBoot_{sgn}", 0.44, 16, 12, (0.95, 1.50, 0.56), (sgn * 0.52, 0.16, 0.24), mat=pal["boss_gold"]))
    return join_and_ground(parts, "boss_king")


def build_hat_fire(pal):
    """Dazzling Kirby Fire Crown worn atop Bluppie!"""
    parts = []
    parts.append(create_torus("Band", 0.34, 0.075, 24, 10, (0, 0, 0.08), mat=pal["boss_gold"]))
    parts.append(create_uv_sphere("FrontGem", 0.10, 12, 10, (1, 0.6, 1.1), (0, 0.38, 0.12), mat=pal["fire_body"]))
    parts.append(create_cylinder("CenterFlame", 0.26, 0.02, 0.72, 12, (0, -0.02, 0.42), mat=pal["fire_yellow"]))
    for a_deg in (0, 60, 120, 180, 240, 300):
        a = math.radians(a_deg)
        parts.append(create_cylinder(f"F_{a_deg}", 0.16, 0.02, 0.56, 10, (math.cos(a) * 0.22, math.sin(a) * 0.22, 0.34), (math.sin(a) * 0.38, -math.cos(a) * 0.38, 0), mat=pal["fire_orange"]))
    return join_and_ground(parts, "hat_fire")


def build_hat_ice(pal):
    """Sparkling Kirby Crystal Ice Tiara worn atop Bluppie!"""
    parts = []
    parts.append(create_torus("Band", 0.35, 0.072, 24, 10, (0, 0, 0.08), mat=pal["ice_hat"]))
    for i, (ang, h) in enumerate([(0, 0.58), (45, 0.44), (-45, 0.44), (95, 0.34), (-95, 0.34), (150, 0.30), (-150, 0.30)]):
        a = math.radians(ang + 90)
        parts.append(create_cylinder(f"Icicle_{i}", 0.11, 0.015, h, 6, (math.cos(a) * 0.28, math.sin(a) * 0.28, 0.10 + h * 0.45), (math.sin(a) * 0.22, -math.cos(a) * 0.22, 0), mat=pal["ice_crystal"]))
    parts.append(create_uv_sphere("SnowGem", 0.11, 12, 10, (1, 0.7, 1.1), (0, 0.38, 0.14), mat=pal["eye_hi"]))
    return join_and_ground(parts, "hat_ice")


def build_hat_spark(pal):
    """Electric Kirby Lightning Crown worn atop Bluppie!"""
    parts = []
    parts.append(create_torus("Band", 0.35, 0.075, 24, 10, (0, 0, 0.08), mat=pal["spark_body"]))
    parts.append(create_torus("Arc", 0.44, 0.038, 24, 8, (0, 0, 0.24), (math.radians(15), 0, 0), mat=pal["spark_cyan"]))
    for i in range(5):
        a = math.radians(i * 72 + 18)
        parts.append(create_cylinder(f"Bolt_{i}", 0.11, 0.015, 0.54, 6, (math.cos(a) * 0.24, math.sin(a) * 0.24, 0.35), (math.sin(a) * 0.30, -math.cos(a) * 0.30, 0), mat=pal["spark_gold"]))
    parts.append(create_uv_sphere("CoreStar", 0.12, 12, 10, (1, 1, 1), (0, 0, 0.44), mat=pal["spark_gold"]))
    return join_and_ground(parts, "hat_spark")


def main():
    reset_scene()
    pal = make_palette()
    builders = [
        ("enemy_wobbel", build_enemy_wobbel),
        ("enemy_vlammetje", build_enemy_vlammetje),
        ("enemy_ijspopje", build_enemy_ijspopje),
        ("enemy_vonkje", build_enemy_vonkje),
        ("boss_king", build_boss_king),
        ("hat_fire", build_hat_fire),
        ("hat_ice", build_hat_ice),
        ("hat_spark", build_hat_spark),
    ]
    created = []
    for name, fn in builders:
        obj = fn(pal)
        export_glb(obj, os.path.join(MODELS_DIR, f"{name}.glb"))
        created.append(obj)

    for idx, obj in enumerate(created):
        col = idx % 4
        row = idx // 4
        obj.location = ((col - 1.5) * 3.1, -(row - 0.5) * 3.2, 0.0)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLENDER_DIR, "kirby_enemies.blend"))
    render_preview(created, "showcase_kirby_enemies.png", cam_dir=(0.15, 2.35, 0.72), distance_mult=1.18, res=(1024, 640))


if __name__ == "__main__":
    main()
