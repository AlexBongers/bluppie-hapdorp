"""Build vibrant Joie de Vivre expansion 3D assets in Blender 5.3:
  - sun_orb.glb (radiant stylized golden 3D sun with crown of rays!)
  - hot_air_balloon.glb (striped storybook hot air balloon with wicker basket!)
  - tree_blossom.glb (lush pink cherry blossom tree!)
  - ice_cream_shop.glb (pastel village ice-cream parlor with giant 3D cone on roof!)
  - house_dutch.glb (classic charming Dutch stepped-gable trapgevel house!)
  - barn.glb (classic red countryside farm barn with white X-doors!)
  - gazebo.glb (ornate octagonal park music pavilion!)
  - wood_bridge.glb (arched wooden footbridge for the duck pond!)
  - cafe_table.glb (street cafe table with colorful striped parasol & coffee cups!)
  - balloon_cart.glb (joyful balloon vendor cart with bobbing glossy balloons!)
  - scarecrow.glb (friendly smiling straw-hat garden scarecrow!)
  - pinwheel.glb (giant colorful spinning garden pinwheel!)
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import (
    BLENDER_DIR,
    MODELS_DIR,
    reset_scene,
    make_material,
    create_uv_sphere,
    create_box,
    create_cylinder,
    create_mesh_obj,
    join_and_ground,
    export_glb,
    render_preview,
    link_obj,
)


def make_palette():
    return {
        "sun_core": make_material("J_SunCore", "#FFE854", roughness=0.15, emission_hex="#FFD93B", emission_strength=2.6),
        "sun_ray": make_material("J_SunRay", "#FFB82E", roughness=0.20, emission_hex="#FFA818", emission_strength=1.8),
        "red": make_material("J_Red", "#E93E4A", roughness=0.36),
        "barn_red": make_material("J_BarnRed", "#C93836", roughness=0.62),
        "orange": make_material("J_Orange", "#FF8C24", roughness=0.35),
        "yellow": make_material("J_Yellow", "#FFD43B", roughness=0.32),
        "blue": make_material("J_Blue", "#2E96FF", roughness=0.32),
        "teal": make_material("J_Teal", "#2BB5A8", roughness=0.42),
        "mint": make_material("J_Mint", "#8FE3CC", roughness=0.58),
        "pink": make_material("J_Pink", "#FF7EB6", roughness=0.38),
        "blossom1": make_material("J_Blossom1", "#FFA6CC", roughness=0.52),
        "blossom2": make_material("J_Blossom2", "#FF7FB8", roughness=0.50),
        "blossom3": make_material("J_Blossom3", "#FFD1E6", roughness=0.48),
        "purple": make_material("J_Purple", "#9E6BFF", roughness=0.34),
        "cream": make_material("J_Cream", "#FFF4E0", roughness=0.65),
        "white": make_material("J_White", "#FCFBF7", roughness=0.45),
        "brick": make_material("J_Brick", "#C25B42", roughness=0.76),
        "roof_slate": make_material("J_RoofSlate", "#485470", roughness=0.58),
        "roof_copper": make_material("J_RoofCopper", "#38A89D", roughness=0.42, metallic=0.18),
        "wood": make_material("J_Wood", "#A66A3A", roughness=0.72),
        "wood_light": make_material("J_WoodLight", "#CE965E", roughness=0.68),
        "wood_dark": make_material("J_WoodDark", "#633A1E", roughness=0.78),
        "wicker": make_material("J_Wicker", "#C48B4A", roughness=0.82),
        "cone": make_material("J_Cone", "#E3A658", roughness=0.66),
        "choco": make_material("J_Choco", "#6E3B23", roughness=0.42),
        "straw": make_material("J_Straw", "#F0CC56", roughness=0.82),
        "stone": make_material("J_Stone", "#B8BEC6", roughness=0.80),
        "win_glow": make_material("J_WinGlow", "#FFF1A8", roughness=0.14, emission_hex="#FFD966", emission_strength=1.5),
        "gold": make_material("J_Gold", "#FFD23F", roughness=0.22, metallic=0.72),
        "dark": make_material("J_Dark", "#222736", roughness=0.32),
        "balloon_red": make_material("J_BRed", "#FF3E5E", roughness=0.16),
        "balloon_blue": make_material("J_BBlue", "#28B8FF", roughness=0.16),
        "balloon_yellow": make_material("J_BYellow", "#FFD82E", roughness=0.16),
        "balloon_purple": make_material("J_BPurple", "#B56BFF", roughness=0.16),
        "balloon_green": make_material("J_BGreen", "#49E070", roughness=0.16),
    }


def build_sun_orb(pal):
    """Radiant storybook 3D Golden Sun with halo of tapered rays centered at origin!"""
    parts = []
    parts.append(create_uv_sphere("SunCore", 3.6, 28, 20, (1, 1, 1), (0, 0, 0), mat=pal["sun_core"]))
    n_rays = 12
    for i in range(n_rays):
        a = i * 2.0 * math.pi / n_rays
        r_len = 2.6 if i % 2 == 0 else 1.85
        rad_dist = 4.35 + r_len * 0.35
        x = math.cos(a) * rad_dist
        z = math.sin(a) * rad_dist
        parts.append(create_cylinder(f"Ray_{i}", 0.72, 0.06, r_len, 10, (x, 0, z), (0, math.radians(90) - a, 0), mat=pal["sun_ray"]))
    return join_and_ground(parts, "sun_orb", center_xy=False, ground_z=False)


def build_hot_air_balloon(pal):
    """Joyful striped storybook hot air balloon with wicker basket & burner flame!"""
    parts = []
    # Plump teardrop balloon envelope built from colorful striped rings!
    stripe_mats = [pal["red"], pal["yellow"], pal["blue"], pal["pink"], pal["teal"]]
    # (z, r1, r2, h)
    bands = [
        (3.2, 0.85, 1.45, 0.95),
        (4.15, 1.45, 2.25, 0.95),
        (5.15, 2.25, 2.75, 1.05),
        (6.15, 2.75, 2.65, 1.00),
        (7.10, 2.65, 2.05, 0.95),
        (7.90, 2.05, 1.15, 0.72),
    ]
    for i, (z, r1, r2, h) in enumerate(bands):
        parts.append(create_cylinder(f"Band_{i}", r1, r2, h, 20, (0, 0, z), mat=stripe_mats[i % len(stripe_mats)]))
    parts.append(create_uv_sphere("TopCap", 1.18, 20, 12, (1, 1, 0.55), (0, 0, 8.26), mat=pal["yellow"]))
    # Cozy woven wicker basket + 4 rigging ropes + glowing warm burner!
    parts.append(create_box("Basket", (1.35, 1.35, 1.15), (0, 0, 0.58), mat=pal["wicker"], bevel=0.06))
    parts.append(create_box("BasketRim", (1.48, 1.48, 0.16), (0, 0, 1.16), mat=pal["wood_dark"], bevel=0.04))
    for sx in (-0.58, 0.58):
        for sy in (-0.58, 0.58):
            parts.append(create_cylinder(f"Rope_{sx}_{sy}", 0.035, 0.035, 1.65, 6, (sx * 1.1, sy * 1.1, 1.98), (math.radians(sy * 12), math.radians(-sx * 12), 0), mat=pal["wood"]))
    parts.append(create_uv_sphere("BurnerFlame", 0.28, 12, 8, (1, 1, 1.4), (0, 0, 2.55), mat=pal["sun_ray"]))
    return join_and_ground(parts, "hot_air_balloon")


def build_tree_blossom(pal):
    """Lush Japanese/storybook pink Cherry Blossom tree!"""
    parts = []
    parts.append(create_cylinder("Trunk", 0.42, 0.26, 2.45, 14, (0, 0, 1.20), mat=pal["wood_dark"]))
    parts.append(create_cylinder("RootFlare", 0.62, 0.42, 0.48, 12, (0, 0, 0.24), mat=pal["wood_dark"]))
    parts.append(create_cylinder("BranchL", 0.17, 0.10, 1.15, 10, (-0.38, 0.12, 2.2), (0, math.radians(-40), 0), mat=pal["wood_dark"]))
    parts.append(create_cylinder("BranchR", 0.16, 0.10, 1.10, 10, (0.36, -0.14, 2.25), (0, math.radians(38), 0), mat=pal["wood_dark"]))
    puffs = [
        ((0.0, 0.0, 3.35), 1.52, pal["blossom1"]),
        ((1.00, 0.44, 2.90), 1.08, pal["blossom2"]),
        ((-1.02, 0.36, 2.98), 1.12, pal["blossom3"]),
        ((0.38, -0.96, 2.88), 1.08, pal["blossom1"]),
        ((-0.56, -0.84, 2.78), 0.98, pal["blossom2"]),
        ((0.0, 0.92, 3.08), 1.02, pal["blossom3"]),
        ((0.10, 0.06, 4.25), 1.06, pal["blossom3"]),
    ]
    for i, (loc, rad, m) in enumerate(puffs):
        parts.append(create_uv_sphere(f"Blossom{i}", rad, 20, 14, (1.08, 1.08, 0.85), loc, mat=m))
    return join_and_ground(parts, "tree_blossom")


def build_ice_cream_shop(pal):
    """Adorable pastel-pink & mint Village Ice-Cream Parlor with GIANT 3D ice-cream cone on the roof!"""
    parts = []
    w, d, h = 5.2, 4.4, 3.4
    parts.append(create_box("Plinth", (w + 0.24, d + 0.24, 0.45), (0, 0, 0.225), mat=pal["white"], bevel=0.04))
    parts.append(create_box("Walls", (w, d, h), (0, 0, 0.44 + h * 0.5), mat=pal["cream"], bevel=0.05))
    # Cute pastel pink scalloped parapet roof trim
    parts.append(create_box("RoofDeck", (w + 0.4, d + 0.4, 0.38), (0, 0, 4.02), mat=pal["pink"], bevel=0.06))
    parts.append(create_box("RoofTrim", (w + 0.52, d + 0.52, 0.18), (0, 0, 4.26), mat=pal["white"], bevel=0.04))
    # Striped pink & white shop awning (+Y front)
    n_s = 7
    sw = 4.5 / n_s
    for i in range(n_s):
        sx = -2.25 + sw * (i + 0.5)
        m = pal["pink"] if i % 2 == 0 else pal["white"]
        parts.append(create_box(f"Aw_{i}", (sw + 0.01, 1.25, 0.14), (sx, d * 0.5 + 0.55, 2.75), (math.radians(-20), 0, 0), mat=m, bevel=0.02))
    # Front door & big glowing parlor display window
    parts.append(create_box("Door", (1.10, 0.18, 2.05), (-1.40, d * 0.5 + 0.05, 1.48), mat=pal["mint"], bevel=0.03))
    parts.append(create_uv_sphere("Knob", 0.075, 10, 8, (1, 1, 1), (-1.02, d * 0.5 + 0.18, 1.44), mat=pal["gold"]))
    parts.append(create_box("WinFrame", (2.30, 0.18, 1.45), (0.85, d * 0.5 + 0.04, 1.68), mat=pal["pink"], bevel=0.025))
    parts.append(create_box("WinPane", (2.06, 0.21, 1.22), (0.85, d * 0.5 + 0.06, 1.68), mat=pal["win_glow"]))
    # Side & rear windows
    for wx, wy, rz in ((w * 0.5 + 0.04, 0, -90), (-w * 0.5 - 0.04, 0, 90), (-1.2, -d * 0.5 - 0.04, 180), (1.2, -d * 0.5 - 0.04, 180)):
        parts.append(create_box(f"SWF_{wx}_{wy}", (1.05, 0.16, 1.05), (wx, wy, 2.05), (0, 0, math.radians(rz)), mat=pal["pink"], bevel=0.02))
        parts.append(create_box(f"SWP_{wx}_{wy}", (0.85, 0.19, 0.85), (wx, wy, 2.05), (0, 0, math.radians(rz)), mat=pal["win_glow"]))
    # GIANT 3D TRIPLE-SCOOP ICE-CREAM CONE SIGN ON THE ROOF!!
    parts.append(create_cylinder("RoofPed", 0.85, 0.72, 0.35, 16, (0, 0.2, 4.48), mat=pal["mint"]))
    parts.append(create_cylinder("GiantCone", 0.12, 0.65, 1.45, 18, (0, 0.2, 5.25), mat=pal["cone"]))
    parts.append(create_uv_sphere("ScoopPink", 0.66, 20, 14, (1, 1, 0.92), (-0.28, 0.2, 6.18), mat=pal["pink"]))
    parts.append(create_uv_sphere("ScoopMint", 0.64, 20, 14, (1, 1, 0.92), (0.28, 0.2, 6.18), mat=pal["mint"]))
    parts.append(create_uv_sphere("ScoopChoco", 0.62, 20, 14, (1, 1, 0.92), (0.0, 0.2, 6.72), mat=pal["choco"]))
    parts.append(create_uv_sphere("Cherry", 0.20, 14, 10, (1, 1, 1), (0.0, 0.2, 7.36), mat=pal["red"]))
    return join_and_ground(parts, "ice_cream_shop")


def build_house_dutch(pal):
    """Iconic Dutch stepped-gable (trapgevel) canal townhouse!"""
    parts = []
    w, d, h = 4.2, 4.4, 5.2
    parts.append(create_box("Plinth", (w + 0.20, d + 0.20, 0.55), (0, 0, 0.275), mat=pal["stone"], bevel=0.04))
    parts.append(create_box("Facade", (w, d, h), (0, 0, 0.52 + h * 0.5), mat=pal["brick"], bevel=0.04))
    # Classic Dutch stepped gable (trapgevel) on BOTH front (+Y) and back (-Y) with white stone coping!
    steps = [
        (w + 0.08, 0.65, 5.95),
        (w * 0.72, 0.65, 6.55),
        (w * 0.44, 0.65, 7.15),
        (w * 0.20, 0.55, 7.68),
    ]
    for sy_g in (d * 0.5 - 0.16, -d * 0.5 + 0.16):
        for i, (sw, sh, sz) in enumerate(steps):
            parts.append(create_box(f"Step_{sy_g}_{i}", (sw, 0.36, sh), (0, sy_g, sz), mat=pal["brick"], bevel=0.02))
            parts.append(create_box(f"Cap_{sy_g}_{i}", (sw + 0.14, 0.44, 0.12), (0, sy_g, sz + sh * 0.5 + 0.04), mat=pal["white"], bevel=0.02))
    # Pitched dark slate roof cleanly meeting at a peak between the two stepped gables!
    for sgn in (-1, 1):
        parts.append(create_box(f"RoofS_{sgn}", (2.65, d - 0.35, 0.20), (sgn * 1.02, 0, 6.50), (0, math.radians(sgn * 44), 0), mat=pal["roof_slate"], bevel=0.02))
    # Hoist beam sticking out under top gable (authentic Dutch hijsbalk!)
    parts.append(create_box("HoistBeam", (0.18, 0.95, 0.18), (0, d * 0.5 + 0.32, 7.15), mat=pal["white"], bevel=0.02))
    # Tall Dutch windows with white frames on 2 floors (front & back) + cozy green/teal front door!
    parts.append(create_box("Door", (1.05, 0.18, 2.05), (-0.95, d * 0.5 + 0.05, 1.52), mat=pal["teal"], bevel=0.025))
    parts.append(create_box("StepStone", (1.35, 0.65, 0.32), (-0.95, d * 0.5 + 0.32, 0.16), mat=pal["stone"], bevel=0.03))
    win_coords = [
        (0.88, d * 0.5 + 0.04, 1.85), (-0.95, d * 0.5 + 0.04, 4.15), (0.88, d * 0.5 + 0.04, 4.15),
        (-0.95, -d * 0.5 - 0.04, 1.85), (0.88, -d * 0.5 - 0.04, 1.85),
        (-0.95, -d * 0.5 - 0.04, 4.15), (0.88, -d * 0.5 - 0.04, 4.15),
    ]
    for wi, (wx, wy, wz) in enumerate(win_coords):
        parts.append(create_box(f"WF_{wi}", (0.98, 0.16, 1.38), (wx, wy, wz), mat=pal["white"], bevel=0.02))
        parts.append(create_box(f"WP_{wi}", (0.78, 0.20, 1.18), (wx, wy, wz), mat=pal["win_glow"]))
    return join_and_ground(parts, "house_dutch")


def build_barn(pal):
    """Classic cheerful red countryside barn with white X-doors & gambrel roof!"""
    parts = []
    w, d, h = 6.2, 7.2, 3.6
    parts.append(create_box("Base", (w + 0.25, d + 0.25, 0.45), (0, 0, 0.225), mat=pal["stone"], bevel=0.04))
    parts.append(create_box("Walls", (w, d, h), (0, 0, 0.44 + h * 0.5), mat=pal["barn_red"], bevel=0.04))
    # Clean gambrel roof sloping neatly downward over the red barn walls!
    for sgn in (-1, 1):
        parts.append(create_box(f"RoofLow_{sgn}", (2.35, d + 0.72, 0.22), (sgn * 2.58, 0, 4.78), (0, math.radians(sgn * 58), 0), mat=pal["roof_slate"], bevel=0.03))
        parts.append(create_box(f"RoofHigh_{sgn}", (2.45, d + 0.72, 0.22), (sgn * 1.05, 0, 6.12), (0, math.radians(sgn * 24), 0), mat=pal["roof_slate"], bevel=0.03))
    parts.append(create_box("Ridge", (0.36, d + 0.80, 0.26), (0, 0, 6.62), mat=pal["white"], bevel=0.03))
    # End gable fill walls (tucked cleanly inside roof slope)
    parts.append(create_box("GableCoreLow", (w - 0.7, d - 0.14, 1.75), (0, 0, 4.65), mat=pal["barn_red"]))
    parts.append(create_box("GableCoreTop", (w * 0.44, d - 0.14, 0.90), (0, 0, 5.72), mat=pal["barn_red"]))
    # Iconic big double white-framed barn doors with white X braces on BOTH front (+Y) and back (-Y)!
    for sy_d in (d * 0.5 + 0.06, -d * 0.5 - 0.06):
        sgn_y = 1.0 if sy_d > 0 else -1.0
        parts.append(create_box(f"DoorOutline_{sy_d}", (2.95, 0.18, 2.75), (0, sy_d, 1.80), mat=pal["white"], bevel=0.02))
        parts.append(create_box(f"DoorInner_{sy_d}", (2.60, 0.22, 2.45), (0, sy_d + sgn_y * 0.02, 1.78), mat=pal["barn_red"]))
        parts.append(create_box(f"DoorCenterBar_{sy_d}", (0.14, 0.26, 2.65), (0, sy_d + sgn_y * 0.04, 1.80), mat=pal["white"]))
        for sx in (-0.65, 0.65):
            parts.append(create_box(f"X1_{sy_d}_{sx}", (1.55, 0.26, 0.12), (sx, sy_d + sgn_y * 0.04, 1.78), (0, math.radians(52), 0), mat=pal["white"]))
            parts.append(create_box(f"X2_{sy_d}_{sx}", (1.55, 0.26, 0.12), (sx, sy_d + sgn_y * 0.04, 1.78), (0, math.radians(-52), 0), mat=pal["white"]))
        parts.append(create_box(f"LoftFrame_{sy_d}", (1.25, 0.18, 1.25), (0, sy_d, 4.65), mat=pal["white"], bevel=0.02))
        parts.append(create_box(f"LoftPane_{sy_d}", (0.98, 0.22, 0.98), (0, sy_d + sgn_y * 0.02, 4.65), mat=pal["win_glow"]))
    # Cute rooftop cupola!
    parts.append(create_box("Cupola", (1.15, 1.15, 1.05), (0, 0, 7.05), mat=pal["white"], bevel=0.03))
    parts.append(create_cylinder("CupolaRoof", 0.96, 0.05, 0.92, 4, (0, 0, 7.98), (0, 0, math.radians(45)), mat=pal["roof_slate"], smooth=False))
    return join_and_ground(parts, "barn")


def build_gazebo(pal):
    """Charming octagonal park music pavilion (Muziekkoepel)!"""
    parts = []
    parts.append(create_cylinder("DeckBase", 3.1, 2.95, 0.55, 8, (0, 0, 0.275), mat=pal["stone"], smooth=False))
    parts.append(create_cylinder("DeckFloor", 2.95, 2.95, 0.14, 8, (0, 0, 0.60), mat=pal["wood_light"], smooth=False))
    # 8 cream columns + decorative railing (leave 1 front opening!)
    for i in range(8):
        a = i * math.pi / 4.0 + math.pi / 8.0
        parts.append(create_cylinder(f"Col_{i}", 0.13, 0.11, 2.75, 10, (math.cos(a) * 2.55, math.sin(a) * 2.55, 2.02), mat=pal["white"]))
        if i != 1:  # open front doorway
            a2 = (i + 1) * math.pi / 4.0 + math.pi / 8.0
            mx = (math.cos(a) + math.cos(a2)) * 0.5 * 2.55
            my = (math.sin(a) + math.sin(a2)) * 0.5 * 2.55
            ang = math.atan2(math.sin(a2) - math.sin(a), math.cos(a2) - math.cos(a))
            parts.append(create_box(f"Rail_{i}", (1.95, 0.10, 0.58), (mx, my, 0.98), (0, 0, ang), mat=pal["white"], bevel=0.02))
    # Domed teal-copper octagonal roof + golden spire!
    parts.append(create_cylinder("RoofEave", 3.35, 3.15, 0.22, 8, (0, 0, 3.46), mat=pal["white"], smooth=False))
    parts.append(create_cylinder("RoofLower", 3.25, 1.75, 1.15, 8, (0, 0, 4.12), mat=pal["roof_copper"], smooth=False))
    parts.append(create_cylinder("RoofUpper", 1.75, 0.12, 1.15, 8, (0, 0, 5.25), mat=pal["roof_copper"], smooth=False))
    parts.append(create_uv_sphere("Finial", 0.24, 14, 10, (1, 1, 1.25), (0, 0, 6.02), mat=pal["gold"]))
    return join_and_ground(parts, "gazebo")


def build_wood_bridge(pal):
    """Curved storybook wooden footbridge spanning 6.4m!"""
    parts = []
    n_planks = 14
    span = 6.4
    for i in range(n_planks):
        t = (i + 0.5) / n_planks
        y = -span * 0.5 + t * span
        arch_z = 0.25 + math.sin(t * math.pi) * 0.92
        slope = math.cos(t * math.pi) * 0.42
        m = pal["wood_light"] if i % 2 == 0 else pal["wood"]
        parts.append(create_box(f"Plank_{i}", (2.35, 0.42, 0.12), (0, y, arch_z), (slope, 0, 0), mat=m, bevel=0.015))
    # Side handrail posts + curved top rails!
    for sx in (-1.12, 1.12):
        post_pts = []
        for k in range(5):
            t = k / 4.0
            y = -span * 0.46 + t * (span * 0.92)
            az = 0.25 + math.sin(t * math.pi) * 0.92
            parts.append(create_box(f"Post_{sx}_{k}", (0.14, 0.14, 1.18), (sx, y, az + 0.56), mat=pal["wood_dark"], bevel=0.02))
            post_pts.append((y, az + 1.10))
        for k in range(4):
            y0, z0 = post_pts[k]
            y1, z1 = post_pts[k + 1]
            dy, dz = y1 - y0, z1 - z0
            seg_len = math.hypot(dy, dz)
            parts.append(create_box(f"Rail_{sx}_{k}", (0.11, seg_len + 0.12, 0.11), (sx, (y0 + y1) * 0.5, (z0 + z1) * 0.5), (math.atan2(dz, dy), 0, 0), mat=pal["wood"], bevel=0.02))
    return join_and_ground(parts, "wood_bridge")


def build_cafe_table(pal):
    """Sunny outdoor street cafe table with colorful striped umbrella & two chairs!"""
    parts = []
    # Round bistro table + pedestal
    parts.append(create_cylinder("TableBase", 0.36, 0.12, 0.14, 14, (0, 0, 0.07), mat=pal["dark"]))
    parts.append(create_cylinder("TableLeg", 0.07, 0.07, 0.72, 10, (0, 0, 0.45), mat=pal["dark"]))
    parts.append(create_cylinder("TableTop", 0.68, 0.68, 0.08, 20, (0, 0, 0.84), mat=pal["white"]))
    # Two cozy coffee cups + little pastry plate on table
    parts.append(create_cylinder("Cup1", 0.075, 0.09, 0.11, 12, (-0.28, 0.18, 0.93), mat=pal["blue"]))
    parts.append(create_cylinder("Cup2", 0.075, 0.09, 0.11, 12, (0.28, -0.18, 0.93), mat=pal["pink"]))
    # Tall umbrella pole + clean 8-panel colorful striped conical parasol canopy!
    parts.append(create_cylinder("UmbrellaPole", 0.045, 0.045, 2.45, 10, (0, 0, 1.32), mat=pal["wood_dark"]))
    canopy_mats = [pal["red"], pal["white"], pal["yellow"], pal["white"], pal["blue"], pal["white"], pal["pink"], pal["white"]]
    n_seg = 8
    bm_u = bmesh.new()
    v_top = bm_u.verts.new((0.0, 0.0, 2.64))
    v_top_in = bm_u.verts.new((0.0, 0.0, 2.54))
    rim_out = [bm_u.verts.new((math.cos(2 * math.pi * i / n_seg) * 1.32, math.sin(2 * math.pi * i / n_seg) * 1.32, 2.18)) for i in range(n_seg)]
    rim_in = [bm_u.verts.new((math.cos(2 * math.pi * i / n_seg) * 1.28, math.sin(2 * math.pi * i / n_seg) * 1.28, 2.10)) for i in range(n_seg)]
    face_seg = []
    for i in range(n_seg):
        ni = (i + 1) % n_seg
        f1 = bm_u.faces.new((v_top, rim_out[i], rim_out[ni]))
        f2 = bm_u.faces.new((v_top_in, rim_in[ni], rim_in[i]))
        f3 = bm_u.faces.new((rim_out[i], rim_in[i], rim_in[ni], rim_out[ni]))
        face_seg.extend([(f1, i), (f2, i), (f3, i)])
    bmesh.ops.recalc_face_normals(bm_u, faces=bm_u.faces)
    umb = create_mesh_obj("ParasolCanopy", bm_u, smooth=False)
    for m in canopy_mats:
        umb.data.materials.append(m)
    for fi, poly in enumerate(umb.data.polygons):
        poly.material_index = face_seg[fi][1]
    parts.append(umb)
    parts.append(create_uv_sphere("UmbrellaTip", 0.11, 12, 8, (1, 1, 1.2), (0, 0, 2.72), mat=pal["gold"]))
    # Two cute wooden bistro chairs tucked beside the table
    for sgn in (-1, 1):
        cx = sgn * 0.96
        parts.append(create_box(f"ChairSeat_{sgn}", (0.48, 0.48, 0.06), (cx, 0, 0.48), mat=pal["wood_light"], bevel=0.015))
        parts.append(create_box(f"ChairBack_{sgn}", (0.06, 0.46, 0.48), (cx + sgn * 0.22, 0, 0.74), mat=pal["wood_light"], bevel=0.015))
        for lx in (-0.18, 0.18):
            for ly in (-0.18, 0.18):
                parts.append(create_cylinder(f"CLeg_{sgn}_{lx}_{ly}", 0.03, 0.03, 0.48, 8, (cx + lx, ly, 0.24), mat=pal["dark"]))
    return join_and_ground(parts, "cafe_table")


def build_balloon_cart(pal):
    """Joyful pastel cart with a floating bouquet of shiny colorful balloons!"""
    parts = []
    parts.append(create_box("CartBody", (1.45, 0.95, 0.75), (0, 0, 0.72), mat=pal["yellow"], bevel=0.05))
    parts.append(create_box("CartTrim", (1.54, 1.04, 0.12), (0, 0, 1.12), mat=pal["white"], bevel=0.02))
    for sx in (-0.78, 0.78):
        parts.append(create_cylinder(f"Wheel_{sx}", 0.36, 0.36, 0.08, 18, (sx, 0, 0.36), (0, math.radians(90), 0), mat=pal["red"]))
        parts.append(create_cylinder(f"Hub_{sx}", 0.14, 0.14, 0.11, 12, (sx, 0, 0.36), (0, math.radians(90), 0), mat=pal["white"]))
    # Bouquet of 7 glossy balloons on thin strings!
    balloons = [
        (0.0, 0.0, 3.05, pal["balloon_red"]),
        (-0.46, 0.18, 2.78, pal["balloon_blue"]),
        (0.48, 0.14, 2.84, pal["balloon_yellow"]),
        (-0.24, -0.34, 2.65, pal["balloon_purple"]),
        (0.32, -0.30, 2.58, pal["balloon_green"]),
        (-0.56, -0.15, 2.38, pal["pink"]),
        (0.06, 0.38, 2.48, pal["orange"]),
    ]
    for bi, (bx, by, bz, bmat) in enumerate(balloons):
        parts.append(create_uv_sphere(f"Balloon_{bi}", 0.30, 18, 14, (0.95, 0.95, 1.16), (bx, by, bz), mat=bmat))
        # String down to cart handle
        sx, sy, sz = bx * 0.5, by * 0.5, (bz - 0.32 + 1.15) * 0.5
        slen = math.hypot(bx, math.hypot(by, bz - 1.47))
        parts.append(create_cylinder(f"Str_{bi}", 0.015, 0.015, slen, 6, (sx, sy, sz), (math.atan2(by, bz - 1.4), math.atan2(-bx, bz - 1.4), 0), mat=pal["white"]))
    return join_and_ground(parts, "balloon_cart")


def build_scarecrow(pal):
    """Friendly smiling garden scarecrow with straw hat & patchwork shirt!"""
    parts = []
    parts.append(create_cylinder("Post", 0.08, 0.07, 1.95, 10, (0, 0, 0.975), mat=pal["wood_dark"]))
    parts.append(create_cylinder("Arms", 0.06, 0.06, 1.65, 10, (0, 0, 1.42), (0, math.radians(90), 0), mat=pal["wood_dark"]))
    # Shirt torso & sleeves
    parts.append(create_cylinder("Shirt", 0.32, 0.24, 0.78, 14, (0, 0, 1.25), mat=pal["blue"]))
    parts.append(create_cylinder("Sleeves", 0.13, 0.11, 1.28, 10, (0, 0, 1.42), (0, math.radians(90), 0), mat=pal["blue"]))
    # Straw cuffs & pumpkin-round cheerful head!
    for sx in (-0.72, 0.72):
        parts.append(create_uv_sphere(f"StrawH_{sx}", 0.13, 12, 8, (1.2, 0.85, 0.85), (sx, 0, 1.42), mat=pal["straw"]))
    parts.append(create_uv_sphere("Head", 0.28, 20, 14, (1.0, 1.0, 0.96), (0, 0, 1.88), mat=pal["cream"]))
    # Cute button eyes & rosy nose
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Eye_{sgn}", 0.042, 10, 8, (1, 0.5, 1), (sgn * 0.10, 0.26, 1.92), mat=pal["dark"]))
    parts.append(create_cylinder("Nose", 0.045, 0.008, 0.14, 8, (0, 0.32, 1.86), (math.radians(-90), 0, 0), mat=pal["orange"]))
    # Big floppy yellow straw hat with red ribbon!
    parts.append(create_cylinder("HatBrim", 0.56, 0.54, 0.06, 20, (0, 0, 2.10), (math.radians(-6), 0, 0), mat=pal["straw"]))
    parts.append(create_cylinder("HatRibbon", 0.30, 0.29, 0.09, 18, (0, -0.02, 2.16), (math.radians(-6), 0, 0), mat=pal["red"]))
    parts.append(create_cylinder("HatCrown", 0.28, 0.14, 0.36, 16, (0, -0.04, 2.36), (math.radians(-6), 0, 0), mat=pal["straw"]))
    return join_and_ground(parts, "scarecrow")


def build_pinwheel(pal):
    """Giant cheerful rainbow garden pinwheel (separate stem + spinning wheel node!)."""
    root = bpy.data.objects.new("PinwheelRoot", None)
    link_obj(root)
    create_cylinder("Stem", 0.065, 0.055, 1.65, 10, (0, 0, 0.825), mat=pal["white"], parent=root)
    hub = bpy.data.objects.new("WheelSpin", None)
    hub.location = (0, 0.10, 1.58)
    link_obj(hub, parent=root)
    create_uv_sphere("CenterBtn", 0.11, 12, 8, (1, 0.6, 1), (0, 0.04, 0), mat=pal["yellow"], parent=hub)
    blade_mats = [pal["red"], pal["yellow"], pal["blue"], pal["pink"], pal["teal"], pal["purple"]]
    for i in range(6):
        a = i * math.pi / 3.0
        bx = math.cos(a) * 0.34
        bz = math.sin(a) * 0.34
        create_box(f"Blade_{i}", (0.52, 0.04, 0.24), (bx, 0.0, bz), (math.radians(16), -a, 0), mat=blade_mats[i], bevel=0.015, parent=hub)
    return root


def main():
    reset_scene()
    pal = make_palette()

    sun = build_sun_orb(pal)
    export_glb(sun, os.path.join(MODELS_DIR, "sun_orb.glb"))

    pinwheel = build_pinwheel(pal)
    export_glb(pinwheel, os.path.join(MODELS_DIR, "pinwheel.glb"))

    builders = [
        ("hot_air_balloon", build_hot_air_balloon),
        ("tree_blossom", build_tree_blossom),
        ("ice_cream_shop", build_ice_cream_shop),
        ("house_dutch", build_house_dutch),
        ("barn", build_barn),
        ("gazebo", build_gazebo),
        ("wood_bridge", build_wood_bridge),
        ("cafe_table", build_cafe_table),
        ("balloon_cart", build_balloon_cart),
        ("scarecrow", build_scarecrow),
    ]

    created = [sun, pinwheel]
    for name, fn in builders:
        obj = fn(pal)
        export_glb(obj, os.path.join(MODELS_DIR, f"{name}.glb"))
        created.append(obj)

    cols = 4
    spacing = 8.8
    for idx, obj in enumerate(created):
        col = idx % cols
        row = idx // cols
        obj.location = ((col - 1.5) * spacing, -(row - 1.0) * spacing, 3.8 if idx == 0 else 0.0)

    blend_path = os.path.join(BLENDER_DIR, "village_joie_de_vivre.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    print(f"[BLEND] Saved {blend_path}")

    render_preview(created, "showcase_joie_de_vivre.png", cam_dir=(0.25, -1.75, 0.85), distance_mult=0.92, res=(1024, 680))


if __name__ == "__main__":
    main()
