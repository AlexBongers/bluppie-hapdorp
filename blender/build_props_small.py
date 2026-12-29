"""Build Tier 1 & Tier 2 stylized village props and critters in Blender 5.3.
Each asset is modeled with clean bevels, warm storybook colors, saved in a master .blend,
and exported individually as a grounded .glb in godot/assets/models/.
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
    create_capsule,
    create_mesh_obj,
    join_and_ground,
    export_glb,
    render_preview,
    link_obj,
)


def make_palette():
    return {
        "red": make_material("P_Red", "#E83845", roughness=0.30),
        "red_dark": make_material("P_RedDark", "#B82430", roughness=0.42),
        "orange": make_material("P_Orange", "#F58220", roughness=0.38),
        "yellow": make_material("P_Yellow", "#FFD23F", roughness=0.35),
        "hay": make_material("P_Hay", "#E7C55C", roughness=0.85),
        "hay_twine": make_material("P_Twine", "#9E6B38", roughness=0.82),
        "leaf": make_material("P_Leaf", "#49B843", roughness=0.52),
        "leaf_dark": make_material("P_LeafDark", "#2E8A38", roughness=0.58),
        "leaf_bright": make_material("P_LeafBright", "#70D64E", roughness=0.48),
        "wood": make_material("P_Wood", "#A66A3A", roughness=0.72),
        "wood_light": make_material("P_WoodLight", "#C88E56", roughness=0.68),
        "wood_dark": make_material("P_WoodDark", "#6E4224", roughness=0.76),
        "stone": make_material("P_Stone", "#A3A8B0", roughness=0.82),
        "stone_dark": make_material("P_StoneDark", "#757A85", roughness=0.85),
        "iron": make_material("P_Iron", "#2F3542", roughness=0.38, metallic=0.65),
        "white": make_material("P_White", "#FAF7F0", roughness=0.45),
        "cream": make_material("P_Cream", "#F2E6D0", roughness=0.55),
        "pink": make_material("P_Pink", "#FF70A6", roughness=0.36),
        "blue": make_material("P_Blue", "#2F80ED", roughness=0.34),
        "roof_red": make_material("P_RoofRed", "#D44D3A", roughness=0.60),
        "lamp_glow": make_material("P_LampGlow", "#FFF2B2", roughness=0.15, emission_hex="#FFE17D", emission_strength=2.6),
        "black": make_material("P_Black", "#1D202B", roughness=0.22),
        "beak": make_material("P_Beak", "#FF9F1C", roughness=0.35),
        "sheep_face": make_material("P_SheepFace", "#383230", roughness=0.58),
        "berry": make_material("P_Berry", "#FF3B6B", roughness=0.28),
    }


def build_apple(pal):
    parts = []
    # Plump slightly indented apple
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=16, radius=0.26)
    for v in bm.verts:
        r = math.hypot(v.co.x, v.co.y)
        if v.co.z > 0.12:
            v.co.z -= max(0.0, 0.14 - r) * 0.45
        if v.co.z < -0.14:
            v.co.z += max(0.0, 0.12 - r) * 0.35
        v.co.x *= 1.05
        v.co.y *= 1.05
    parts.append(create_mesh_obj("AppleBody", bm, mat=pal["red"], smooth=True))
    parts.append(create_cylinder("Stem", 0.022, 0.016, 0.14, 10, (0, 0, 0.25), (0.15, 0.1, 0), mat=pal["wood_dark"]))
    parts.append(create_uv_sphere("Leaf", 0.09, 14, 10, (1.2, 0.55, 0.25), (0.09, 0.02, 0.27), (0.2, -0.45, 0.3), mat=pal["leaf"]))
    return join_and_ground(parts, "apple")


def build_pumpkin(pal):
    parts = []
    # Ribbed storybook pumpkin using sinusoidal radial lobes
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=18, radius=0.40)
    for v in bm.verts:
        ang = math.atan2(v.co.y, v.co.x)
        rib = 1.0 + 0.11 * abs(math.cos(ang * 4.0))
        v.co.x *= rib * 1.12
        v.co.y *= rib * 1.12
        v.co.z *= 0.78
    parts.append(create_mesh_obj("PumpkinBody", bm, mat=pal["orange"], smooth=True))
    parts.append(create_cylinder("Stem1", 0.055, 0.038, 0.18, 10, (0, 0, 0.33), (0.15, 0.2, 0), mat=pal["leaf_dark"]))
    parts.append(create_cylinder("Stem2", 0.036, 0.018, 0.12, 8, (0.05, -0.03, 0.43), (0.4, 0.55, 0.2), mat=pal["leaf_dark"]))
    return join_and_ground(parts, "pumpkin")


def build_mushroom(pal):
    parts = []
    # Plump cream stem
    parts.append(create_cylinder("Stem", 0.20, 0.14, 0.42, 18, (0, 0, 0.21), mat=pal["cream"]))
    # Dome red cap
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=18, radius=0.42)
    for v in bm.verts:
        if v.co.z < 0:
            v.co.z *= 0.25
        else:
            v.co.z *= 0.85
    cap = create_mesh_obj("Cap", bm, mat=pal["red"], smooth=True)
    cap.location = (0, 0, 0.39)
    parts.append(cap)
    # Cute white spots around the cap
    spot_angles = [0.2, 1.45, 2.7, 3.9, 5.15]
    for idx, a in enumerate(spot_angles):
        r = 0.34
        z = 0.52 + (idx % 2) * 0.08
        s = create_uv_sphere(f"Spot{idx}", 0.085, 14, 10, (1.0, 1.0, 0.55), (math.cos(a) * r, math.sin(a) * r, z), mat=pal["white"])
        parts.append(s)
    parts.append(create_uv_sphere("TopSpot", 0.095, 14, 10, (1.0, 1.0, 0.45), (0.04, -0.05, 0.72), mat=pal["white"]))
    return join_and_ground(parts, "mushroom")


def build_flower_patch(pal):
    parts = []
    # Lush leaf rosette base
    for i in range(6):
        a = i * math.pi / 3.0
        parts.append(create_uv_sphere(f"Leaf{i}", 0.16, 12, 8, (1.4, 0.7, 0.22), (math.cos(a) * 0.22, math.sin(a) * 0.22, 0.06), (0, 0.18, a), mat=pal["leaf"]))
    # 4 cheerful flowers at varied heights & colors
    flower_specs = [
        (0.0, 0.0, 0.42, pal["pink"], pal["yellow"]),
        (0.24, 0.14, 0.34, pal["yellow"], pal["orange"]),
        (-0.22, 0.16, 0.36, pal["white"], pal["yellow"]),
        (0.06, -0.23, 0.30, pal["pink"], pal["yellow"]),
    ]
    for fi, (fx, fy, fh, petal_m, center_m) in enumerate(flower_specs):
        parts.append(create_cylinder(f"Stem{fi}", 0.024, 0.018, fh, 8, (fx, fy, fh * 0.5), mat=pal["leaf_dark"]))
        parts.append(create_uv_sphere(f"Center{fi}", 0.065, 12, 8, (1, 1, 0.65), (fx, fy, fh + 0.02), mat=center_m))
        for p in range(6):
            pa = p * math.pi / 3.0 + fi * 0.4
            parts.append(create_uv_sphere(f"Petal{fi}_{p}", 0.062, 10, 8, (1.25, 0.75, 0.35), (fx + math.cos(pa) * 0.095, fy + math.sin(pa) * 0.095, fh + 0.01), (0, 0, pa), mat=petal_m))
    return join_and_ground(parts, "flower_patch")


def build_crate(pal):
    parts = []
    # Inner wooden box
    parts.append(create_box("CrateCore", (0.76, 0.76, 0.76), (0, 0, 0.42), mat=pal["wood_light"], bevel=0.02))
    # Corner frame beams + top/bottom border rails
    for sx in (-0.37, 0.37):
        for sy in (-0.37, 0.37):
            parts.append(create_box(f"Post_{sx}_{sy}", (0.10, 0.10, 0.84), (sx, sy, 0.42), mat=pal["wood"], bevel=0.015))
    for sz in (0.05, 0.79):
        for s in (-0.37, 0.37):
            parts.append(create_box(f"RailX_{sz}_{s}", (0.84, 0.10, 0.10), (0, s, sz), mat=pal["wood"], bevel=0.015))
            parts.append(create_box(f"RailY_{sz}_{s}", (0.10, 0.84, 0.10), (s, 0, sz), mat=pal["wood"], bevel=0.015))
    # Diagonal brace planks on all 4 sides
    for side in range(4):
        ang = side * math.pi * 0.5
        dx = math.sin(ang) * 0.39
        dy = math.cos(ang) * 0.39
        rot = (math.radians(45) if side % 2 == 1 else 0, math.radians(45) if side % 2 == 0 else 0, ang)
        parts.append(create_box(f"Diag{side}", (0.82, 0.06, 0.09), (dx, dy, 0.42), rot, mat=pal["wood_dark"], bevel=0.01))
    return join_and_ground(parts, "crate")


def build_barrel(pal):
    parts = []
    # Bulging oak barrel body
    bm = bmesh.new()
    segs = 22
    rings = [
        (0.32, 0.0),
        (0.37, 0.18),
        (0.41, 0.48),
        (0.37, 0.78),
        (0.32, 0.96),
    ]
    rverts = []
    for rad, z in rings:
        ring = [bm.verts.new((math.cos(2 * math.pi * i / segs) * rad, math.sin(2 * math.pi * i / segs) * rad, z)) for i in range(segs)]
        rverts.append(ring)
    for ri in range(len(rverts) - 1):
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((rverts[ri][i], rverts[ri][ni], rverts[ri + 1][ni], rverts[ri + 1][i]))
    bm.faces.new(rverts[0][::-1])
    bm.faces.new(rverts[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    parts.append(create_mesh_obj("BarrelWood", bm, mat=pal["wood"], smooth=True))
    # Iron hoops
    for hz, hr in ((0.18, 0.385), (0.78, 0.385)):
        parts.append(create_cylinder(f"Hoop_{hz}", hr, hr, 0.07, 22, (0, 0, hz), mat=pal["iron"]))
    return join_and_ground(parts, "barrel")


def build_cone(pal):
    parts = []
    parts.append(create_box("ConeBase", (0.52, 0.52, 0.07), (0, 0, 0.035), mat=pal["orange"], bevel=0.02))
    parts.append(create_cylinder("ConeLower", 0.20, 0.135, 0.24, 18, (0, 0, 0.18), mat=pal["orange"]))
    parts.append(create_cylinder("ConeStripe", 0.138, 0.095, 0.17, 18, (0, 0, 0.38), mat=pal["white"]))
    parts.append(create_cylinder("ConeTop", 0.096, 0.045, 0.20, 18, (0, 0, 0.56), mat=pal["orange"]))
    return join_and_ground(parts, "cone")


def build_mailbox(pal):
    parts = []
    parts.append(create_box("Post", (0.14, 0.14, 1.05), (0, 0, 0.525), mat=pal["wood_dark"], bevel=0.02))
    parts.append(create_box("Shelf", (0.34, 0.44, 0.06), (0, 0.05, 1.05), mat=pal["wood"], bevel=0.015))
    # Rounded Dutch/storybook blue mailbox
    parts.append(create_box("BoxBase", (0.32, 0.48, 0.20), (0, 0.05, 1.18), mat=pal["blue"], bevel=0.02))
    parts.append(create_cylinder("BoxArch", 0.16, 0.16, 0.48, 18, (0, 0.05, 1.28), (math.radians(90), 0, 0), mat=pal["blue"]))
    # Front mail slot & little red flag!
    parts.append(create_box("Slot", (0.22, 0.03, 0.05), (0, 0.295, 1.24), mat=pal["white"], bevel=0.006))
    parts.append(create_box("FlagStem", (0.03, 0.04, 0.24), (0.18, 0.14, 1.32), mat=pal["red"], bevel=0.005))
    parts.append(create_box("FlagHead", (0.03, 0.12, 0.09), (0.18, 0.18, 1.41), mat=pal["red"], bevel=0.006))
    return join_and_ground(parts, "mailbox")


def build_hay_bale(pal):
    parts = []
    parts.append(create_cylinder("HayRoll", 0.44, 0.44, 0.92, 20, (0, 0, 0.44), (0, math.radians(90), 0), mat=pal["hay"]))
    for tx in (-0.24, 0.24):
        parts.append(create_cylinder(f"Twine{tx}", 0.452, 0.452, 0.05, 20, (tx, 0, 0.44), (0, math.radians(90), 0), mat=pal["hay_twine"]))
    return join_and_ground(parts, "hay_bale")


def build_chicken(pal):
    parts = []
    # Adorable chubby white chicken facing +Y
    parts.append(create_uv_sphere("Body", 0.24, 22, 16, (0.95, 1.15, 0.92), (0, 0, 0.30), mat=pal["white"]))
    parts.append(create_uv_sphere("Head", 0.14, 20, 14, (1.0, 1.0, 1.0), (0, 0.21, 0.48), mat=pal["white"]))
    # Cute upturned tail puff
    parts.append(create_uv_sphere("Tail", 0.12, 16, 12, (0.75, 1.25, 1.1), (0, -0.24, 0.40), (math.radians(-30), 0, 0), mat=pal["white"]))
    # Wings
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Wing_{sgn}", 0.13, 16, 12, (0.45, 1.15, 0.8), (sgn * 0.22, -0.02, 0.31), (0, math.radians(sgn * 12), 0), mat=pal["cream"]))
    # Red comb on top of head
    for i, (cy, cz, r) in enumerate(((0.25, 0.62, 0.045), (0.19, 0.64, 0.052), (0.13, 0.61, 0.04))):
        parts.append(create_uv_sphere(f"Comb{i}", r, 12, 8, (0.65, 1.0, 1.2), (0, cy, cz), mat=pal["red"]))
    # Orange beak & wattle
    parts.append(create_cylinder("Beak", 0.05, 0.005, 0.11, 10, (0, 0.36, 0.46), (math.radians(-90), 0, 0), mat=pal["beak"]))
    parts.append(create_uv_sphere("Wattle", 0.032, 10, 8, (0.8, 0.8, 1.2), (0, 0.32, 0.40), mat=pal["red"]))
    # Shiny black eyes
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Eye_{sgn}", 0.026, 12, 8, (1, 1, 1), (sgn * 0.095, 0.30, 0.52), mat=pal["black"]))
    # Little orange legs & feet
    for sgn in (-1, 1):
        parts.append(create_cylinder(f"Leg_{sgn}", 0.022, 0.022, 0.14, 8, (sgn * 0.08, 0.02, 0.08), mat=pal["beak"]))
        parts.append(create_box(f"Foot_{sgn}", (0.09, 0.14, 0.03), (sgn * 0.08, 0.05, 0.015), mat=pal["beak"], bevel=0.008))
    return join_and_ground(parts, "chicken")


def build_fence(pal):
    parts = []
    for px in (-1.0, 0.0, 1.0):
        parts.append(create_box(f"Post_{px}", (0.16, 0.16, 1.02), (px, 0, 0.51), mat=pal["wood"], bevel=0.025))
        parts.append(create_cylinder(f"Cap_{px}", 0.115, 0.02, 0.14, 4, (px, 0, 1.08), (0, 0, math.radians(45)), mat=pal["wood_light"], smooth=False))
    for rz in (0.34, 0.74):
        parts.append(create_box(f"Rail_{rz}", (2.26, 0.08, 0.13), (0, 0.04, rz), mat=pal["wood_light"], bevel=0.018))
    return join_and_ground(parts, "fence")


def build_bench(pal):
    parts = []
    # Side iron legs + armrests
    for sx in (-0.82, 0.82):
        parts.append(create_box(f"LegF_{sx}", (0.08, 0.08, 0.50), (sx, 0.22, 0.25), mat=pal["iron"], bevel=0.015))
        parts.append(create_box(f"LegB_{sx}", (0.08, 0.08, 0.92), (sx, -0.24, 0.46), (math.radians(-10), 0, 0), mat=pal["iron"], bevel=0.015))
        parts.append(create_box(f"Arm_{sx}", (0.09, 0.54, 0.07), (sx, 0.0, 0.62), mat=pal["iron"], bevel=0.02))
        parts.append(create_box(f"SeatSup_{sx}", (0.08, 0.52, 0.07), (sx, 0.0, 0.44), mat=pal["iron"], bevel=0.015))
    # Warm wooden seat slats
    for sy in (-0.16, 0.0, 0.16):
        parts.append(create_box(f"Seat_{sy}", (1.92, 0.13, 0.055), (0, sy, 0.49), mat=pal["wood_light"], bevel=0.014))
    # Backrest wooden slats
    for sz, sy in ((0.70, -0.26), (0.86, -0.29)):
        parts.append(create_box(f"Back_{sz}", (1.92, 0.055, 0.13), (0, sy, sz), (math.radians(-10), 0, 0), mat=pal["wood_light"], bevel=0.014))
    return join_and_ground(parts, "bench")


def build_lamppost(pal):
    parts = []
    parts.append(create_cylinder("Pedestal", 0.28, 0.20, 0.45, 12, (0, 0, 0.225), mat=pal["iron"]))
    parts.append(create_cylinder("Pole", 0.09, 0.065, 2.55, 12, (0, 0, 1.65), mat=pal["iron"]))
    parts.append(create_cylinder("Collar", 0.15, 0.10, 0.12, 12, (0, 0, 2.86), mat=pal["iron"]))
    # Warm glowing lantern glass
    parts.append(create_cylinder("LanternGlass", 0.16, 0.23, 0.42, 6, (0, 0, 3.12), mat=pal["lamp_glow"], smooth=False))
    # Lantern corner ribs
    for i in range(6):
        a = i * math.pi / 3.0
        parts.append(create_cylinder(f"Rib{i}", 0.018, 0.018, 0.44, 6, (math.cos(a) * 0.20, math.sin(a) * 0.20, 3.12), mat=pal["iron"]))
    # Charming pointed cap + finial
    parts.append(create_cylinder("LanternRoof", 0.30, 0.04, 0.24, 6, (0, 0, 3.44), mat=pal["iron"], smooth=False))
    parts.append(create_uv_sphere("Finial", 0.055, 12, 8, (1, 1, 1), (0, 0, 3.58), mat=pal["iron"]))
    return join_and_ground(parts, "lamppost")


def build_bush(pal):
    parts = []
    lobes = [
        ((0.0, 0.0, 0.56), 0.62, pal["leaf"]),
        ((0.46, 0.14, 0.44), 0.46, pal["leaf_bright"]),
        ((-0.44, 0.18, 0.46), 0.48, pal["leaf"]),
        ((0.12, -0.44, 0.42), 0.45, pal["leaf_dark"]),
        ((-0.24, -0.35, 0.40), 0.42, pal["leaf_bright"]),
        ((0.05, 0.38, 0.44), 0.44, pal["leaf_dark"]),
    ]
    for idx, (loc, rad, m) in enumerate(lobes):
        parts.append(create_uv_sphere(f"Lobe{idx}", rad, 18, 14, (1.05, 1.05, 0.88), loc, mat=m))
    # Cute bright berries dotted visibly across the surface of the bush
    berries = [
        (0.45, 0.56, 0.68), (-0.48, 0.52, 0.65), (0.85, 0.16, 0.54),
        (-0.82, 0.14, 0.56), (0.20, -0.78, 0.55), (-0.22, -0.68, 0.58),
        (-0.12, 0.22, 1.08), (0.28, -0.18, 1.02), (0.52, -0.42, 0.66),
    ]
    for bi, bloc in enumerate(berries):
        parts.append(create_uv_sphere(f"Berry{bi}", 0.088, 12, 8, (1, 1, 1), bloc, mat=pal["berry"]))
    return join_and_ground(parts, "bush")


def build_sheep(pal):
    parts = []
    # Fluffy cloud-puff wool body facing +Y
    puffs = [
        ((0.0, 0.0, 0.64), 0.42),
        ((0.0, 0.24, 0.66), 0.34),
        ((0.0, -0.25, 0.63), 0.35),
        ((0.24, 0.05, 0.62), 0.30),
        ((-0.24, 0.05, 0.62), 0.30),
        ((0.18, -0.16, 0.60), 0.28),
        ((-0.18, -0.16, 0.60), 0.28),
        ((0.0, 0.04, 0.84), 0.30),
        ((0.0, -0.44, 0.60), 0.14),  # cute fluffy tail
    ]
    for idx, (loc, rad) in enumerate(puffs):
        parts.append(create_uv_sphere(f"Wool{idx}", rad, 18, 14, (1, 1, 0.94), loc, mat=pal["white"]))
    # Cute dark head + wool poof on forehead
    parts.append(create_uv_sphere("Head", 0.21, 20, 14, (0.92, 1.12, 0.95), (0.0, 0.54, 0.72), (math.radians(15), 0, 0), mat=pal["sheep_face"]))
    parts.append(create_uv_sphere("ForePoof", 0.15, 14, 10, (1.1, 0.9, 0.85), (0.0, 0.49, 0.89), mat=pal["white"]))
    # Floppy ears
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Ear_{sgn}", 0.11, 12, 8, (1.3, 0.55, 0.42), (sgn * 0.22, 0.48, 0.74), (0, math.radians(-sgn * 28), math.radians(-sgn * 15)), mat=pal["sheep_face"]))
    # Big cute white + black eyes
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"EyeW_{sgn}", 0.045, 12, 8, (1, 0.7, 1.15), (sgn * 0.10, 0.71, 0.77), mat=pal["white"]))
        parts.append(create_uv_sphere(f"EyeP_{sgn}", 0.028, 10, 8, (1, 0.7, 1.15), (sgn * 0.105, 0.735, 0.77), mat=pal["black"]))
    # Four sturdy little legs
    for sx in (-0.18, 0.18):
        for sy in (-0.22, 0.22):
            parts.append(create_cylinder(f"Leg_{sx}_{sy}", 0.068, 0.058, 0.42, 10, (sx, sy, 0.21), mat=pal["sheep_face"]))
    return join_and_ground(parts, "sheep")


def build_well(pal):
    parts = []
    # Circular stone wall ring + hollow-looking dark stone collar with sparkling blue water visible on top!
    parts.append(create_cylinder("StoneBase", 0.84, 0.80, 0.82, 16, (0, 0, 0.41), mat=pal["stone"]))
    # Build raised rim collar around outer edge (12 chunky bevel-like stone blocks forming a true open ring)
    for i in range(12):
        a = i * math.pi / 6.0
        parts.append(create_box(f"RimStone_{i}", (0.44, 0.24, 0.20), (math.cos(a) * 0.76, math.sin(a) * 0.76, 0.88), (0, 0, a + math.pi * 0.5), mat=pal["stone_dark"], bevel=0.025))
    # Bright turquoise water surface cleanly above StoneBase (z=0.84) inside the stone ring!
    mat_water = make_material("P_WellWater", "#2ED4F5", roughness=0.08, emission_hex="#22B8E6", emission_strength=0.35)
    parts.append(create_cylinder("WellWater", 0.66, 0.66, 0.06, 20, (0, 0, 0.83), mat=mat_water))
    # Two wooden roof posts + crossbar crank + hanging wooden bucket!
    for sx in (-0.74, 0.74):
        parts.append(create_box(f"Post_{sx}", (0.14, 0.14, 1.48), (sx, 0, 1.54), mat=pal["wood_dark"], bevel=0.02))
    parts.append(create_cylinder("Roller", 0.09, 0.09, 1.48, 12, (0, 0, 1.66), (0, math.radians(90), 0), mat=pal["wood_light"]))
    parts.append(create_cylinder("Rope", 0.022, 0.022, 0.48, 8, (0, 0, 1.38), mat=pal["hay_twine"]))
    parts.append(create_cylinder("Bucket", 0.14, 0.18, 0.24, 12, (0, 0, 1.15), mat=pal["wood"]))
    # Pitched cute shingle roof
    for sgn in (-1, 1):
        parts.append(create_box(f"Roof_{sgn}", (1.92, 1.08, 0.12), (0, sgn * 0.44, 2.42), (math.radians(sgn * 34), 0, 0), mat=pal["roof_red"], bevel=0.02))
    parts.append(create_box("Ridge", (1.98, 0.18, 0.14), (0, 0, 2.72), mat=pal["wood_dark"], bevel=0.02))
    return join_and_ground(parts, "well")


def build_handcart(pal):
    parts = []
    # Wooden farm cart bed
    parts.append(create_box("Bed", (1.05, 1.45, 0.10), (0, 0, 0.48), mat=pal["wood"], bevel=0.02))
    for sx in (-0.49, 0.49):
        parts.append(create_box(f"Side_{sx}", (0.08, 1.45, 0.44), (sx, 0, 0.72), mat=pal["wood_light"], bevel=0.015))
    for sy in (-0.69, 0.69):
        parts.append(create_box(f"End_{sy}", (1.05, 0.08, 0.44), (0, sy, 0.72), mat=pal["wood_light"], bevel=0.015))
    # Two front pull handles
    for sx in (-0.36, 0.36):
        parts.append(create_box(f"Handle_{sx}", (0.08, 0.85, 0.08), (sx, 1.05, 0.56), (math.radians(-8), 0, 0), mat=pal["wood_dark"], bevel=0.015))
    # Two spoked wheels
    for sx in (-0.60, 0.60):
        parts.append(create_cylinder(f"WheelRim_{sx}", 0.40, 0.40, 0.09, 20, (sx, -0.05, 0.40), (0, math.radians(90), 0), mat=pal["wood_dark"]))
        parts.append(create_cylinder(f"WheelHub_{sx}", 0.12, 0.12, 0.14, 12, (sx, -0.05, 0.40), (0, math.radians(90), 0), mat=pal["iron"]))
    # Piled apples & a pumpkin inside the cart!
    parts.append(create_uv_sphere("CartPump", 0.28, 16, 12, (1.1, 1.1, 0.82), (-0.12, -0.20, 0.76), mat=pal["orange"]))
    for ax, ay, az in ((0.22, 0.18, 0.70), (0.05, 0.32, 0.70), (-0.22, 0.24, 0.70), (0.24, -0.15, 0.70), (0.12, 0.04, 0.86)):
        parts.append(create_uv_sphere(f"CartApp_{ax}_{ay}", 0.15, 14, 10, (1, 1, 0.92), (ax, ay, az), mat=pal["red"]))
    return join_and_ground(parts, "handcart")


def build_signpost(pal):
    parts = []
    parts.append(create_cylinder("Post", 0.11, 0.09, 2.05, 10, (0, 0, 1.025), mat=pal["wood_dark"]))
    # Arrow sign 1 (pointed board)
    parts.append(create_box("Sign1", (0.95, 0.07, 0.24), (0.25, 0.05, 1.72), (0, 0, math.radians(12)), mat=pal["wood_light"], bevel=0.015))
    parts.append(create_cylinder("Tip1", 0.16, 0.01, 0.24, 4, (0.76, 0.16, 1.72), (0, math.radians(90), math.radians(12)), mat=pal["wood_light"], smooth=False))
    # Arrow sign 2 (warning bright orange-red pointing toward Het Gat!)
    parts.append(create_box("Sign2", (0.95, 0.07, 0.24), (-0.24, -0.05, 1.36), (0, 0, math.radians(-18)), mat=pal["orange"], bevel=0.015))
    parts.append(create_cylinder("Tip2", 0.16, 0.01, 0.24, 4, (-0.74, 0.11, 1.36), (0, math.radians(-90), math.radians(-18)), mat=pal["orange"], smooth=False))
    return join_and_ground(parts, "signpost")


def main():
    reset_scene()
    pal = make_palette()

    builders = [
        ("apple", build_apple),
        ("pumpkin", build_pumpkin),
        ("mushroom", build_mushroom),
        ("flower_patch", build_flower_patch),
        ("crate", build_crate),
        ("barrel", build_barrel),
        ("cone", build_cone),
        ("mailbox", build_mailbox),
        ("hay_bale", build_hay_bale),
        ("chicken", build_chicken),
        ("fence", build_fence),
        ("bench", build_bench),
        ("lamppost", build_lamppost),
        ("bush", build_bush),
        ("sheep", build_sheep),
        ("well", build_well),
        ("handcart", build_handcart),
        ("signpost", build_signpost),
    ]

    created = []
    for name, fn in builders:
        obj = fn(pal)
        export_glb(obj, os.path.join(MODELS_DIR, f"{name}.glb"))
        created.append(obj)

    # Arrange all assets neatly in a grid in the .blend showcase & render a contact sheet!
    cols = 6
    spacing = 3.2
    for idx, obj in enumerate(created):
        col = idx % cols
        row = idx // cols
        obj.location = ((col - (cols - 1) * 0.5) * spacing, -(row - 1.0) * spacing, 0.0)

    blend_path = os.path.join(BLENDER_DIR, "village_props_small.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    print(f"[BLEND] Saved {blend_path}")

    render_preview(created, "showcase_props_small.png", cam_dir=(0.0, -1.65, 1.05), distance_mult=0.88, res=(960, 640))


if __name__ == "__main__":
    main()
