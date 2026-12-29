"""Build 13 Tropical Island ('Tropisch Zonnestrand') 3D assets in Blender 5.3:
  - palm_tree.glb
  - tiki_hut.glb
  - lighthouse.glb
  - pirate_boat.glb
  - sandcastle.glb
  - beach_umbrella.glb
  - surfboard.glb
  - treasure_chest.glb
  - pineapple.glb
  - coconut.glb
  - beach_ball.glb
  - crab.glb (adorable sideways-scuttling tropical beach critter!)
  - tiki_totem.glb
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
)


def make_palette():
    return {
        "palm_trunk": make_material("T_Trunk", "#9E6A3A", roughness=0.78),
        "palm_leaf": make_material("T_Leaf", "#36BD45", roughness=0.48),
        "palm_leaf_b": make_material("T_LeafBright", "#60DA4E", roughness=0.44),
        "coconut": make_material("T_Coconut", "#6B4022", roughness=0.72),
        "thatch": make_material("T_Thatch", "#E5B952", roughness=0.84),
        "bamboo": make_material("T_Bamboo", "#C99652", roughness=0.68),
        "sand": make_material("T_Sand", "#F4D688", roughness=0.80),
        "sand_dark": make_material("T_SandDark", "#DFB864", roughness=0.82),
        "red": make_material("T_Red", "#F03B48", roughness=0.30),
        "white": make_material("T_White", "#FCFBF7", roughness=0.42),
        "blue": make_material("T_Blue", "#1FA6FF", roughness=0.28),
        "teal": make_material("T_Teal", "#24C9B8", roughness=0.30),
        "yellow": make_material("T_Yellow", "#FFD83B", roughness=0.28),
        "orange": make_material("T_Orange", "#FF8A24", roughness=0.30),
        "pink": make_material("T_Pink", "#FF6CA6", roughness=0.30),
        "wood": make_material("T_Wood", "#9B5E2E", roughness=0.72),
        "wood_dark": make_material("T_WoodDark", "#5E351A", roughness=0.76),
        "gold": make_material("T_Gold", "#FFD438", roughness=0.20, metallic=0.78, emission_hex="#FFB81C", emission_strength=0.28),
        "beacon": make_material("T_Beacon", "#FFF5B8", roughness=0.10, emission_hex="#FFE36E", emission_strength=3.2),
        "black": make_material("T_Black", "#1A1E2B", roughness=0.14),
    }


def build_palm_tree(pal):
    parts = []
    # Gently curved segmented coconut palm trunk!
    segs = 7
    for i in range(segs):
        t = i / float(segs - 1)
        x = math.sin(t * 1.15) * 0.72
        z = 0.35 + i * 0.65
        r = 0.34 - t * 0.12
        tilt = math.cos(t * 1.15) * 0.24
        parts.append(create_cylinder(f"Tr_{i}", r + 0.03, r, 0.70, 10, (x, 0, z), (0, tilt, 0), mat=pal["palm_trunk"]))
    top_x, top_z = math.sin(1.15) * 0.72, 0.35 + (segs - 1) * 0.65 + 0.30
    # 3 hanging coconuts under the crown
    for ci in range(3):
        a = ci * 2.0 * math.pi / 3.0
        parts.append(create_uv_sphere(f"Coco_{ci}", 0.22, 12, 10, (1, 1, 1.1), (top_x + math.cos(a) * 0.28, math.sin(a) * 0.28, top_z - 0.18), mat=pal["coconut"]))
    # 7 arching lush green palm fronds!
    for fi in range(7):
        a = fi * 2.0 * math.pi / 7.0
        ca, sa = math.cos(a), math.sin(a)
        m = pal["palm_leaf"] if fi % 2 == 0 else pal["palm_leaf_b"]
        parts.append(create_uv_sphere(f"Frond1_{fi}", 1.0, 14, 10, (0.85, 0.34, 0.10), (top_x + ca * 0.85, sa * 0.85, top_z + 0.16), (0, math.radians(-12), a), mat=m))
        parts.append(create_uv_sphere(f"Frond2_{fi}", 1.0, 14, 10, (0.82, 0.28, 0.09), (top_x + ca * 1.95, sa * 1.95, top_z - 0.25), (0, math.radians(32), a), mat=m))
    return join_and_ground(parts, "palm_tree")


def build_tiki_hut(pal):
    parts = []
    # Cozy bamboo bungalow on beach stilts with cone thatched roof!
    for sx in (-1.75, 1.75):
        for sy in (-1.75, 1.75):
            parts.append(create_cylinder(f"Stilt_{sx}_{sy}", 0.15, 0.14, 1.1, 10, (sx, sy, 0.55), mat=pal["wood_dark"]))
    parts.append(create_box("Deck", (4.3, 4.3, 0.22), (0, 0, 1.05), mat=pal["wood"], bevel=0.03))
    parts.append(create_cylinder("HutWall", 1.85, 1.85, 2.25, 10, (0, 0, 2.25), mat=pal["bamboo"], smooth=False))
    parts.append(create_box("Door", (1.05, 0.24, 1.85), (0, 1.80, 2.05), mat=pal["wood_dark"], bevel=0.03))
    # Glowing lantern window on front/sides
    for ang_deg in (-90, 90, 180):
        a = math.radians(ang_deg)
        parts.append(create_box(f"W_{ang_deg}", (0.85, 0.24, 0.85), (math.sin(a) * 1.78, math.cos(a) * 1.78, 2.45), (0, 0, -a), mat=pal["beacon"], bevel=0.03))
    # Layered thatched tropical cone roof!
    parts.append(create_cylinder("Roof1", 2.95, 1.45, 1.35, 12, (0, 0, 3.85), mat=pal["thatch"], smooth=False))
    parts.append(create_cylinder("Roof2", 1.65, 0.12, 1.45, 12, (0, 0, 5.15), mat=pal["thatch"], smooth=False))
    parts.append(create_uv_sphere("TopKnot", 0.24, 12, 8, (1, 1, 1.2), (0, 0, 5.95), mat=pal["wood_dark"]))
    return join_and_ground(parts, "tiki_hut")


def build_lighthouse(pal):
    parts = []
    # Iconic red-and-white striped coastal lighthouse!
    parts.append(create_cylinder("StoneBase", 2.55, 2.35, 1.2, 16, (0, 0, 0.6), mat=pal["white"]))
    stripes = [(1.9, 2.25, 2.02, pal["red"]), (3.3, 2.02, 1.80, pal["white"]), (4.7, 1.80, 1.58, pal["red"]), (6.1, 1.58, 1.38, pal["white"]), (7.4, 1.38, 1.24, pal["red"])]
    for idx, (z, r1, r2, m) in enumerate(stripes):
        parts.append(create_cylinder(f"Band_{idx}", r1, r2, 1.42, 20, (0, 0, z), mat=m))
    # Gallery balcony + bright glowing beacon lantern room + red dome cap!
    parts.append(create_cylinder("Gallery", 1.78, 1.72, 0.28, 20, (0, 0, 8.22), mat=pal["wood_dark"]))
    parts.append(create_cylinder("LanternGlass", 1.05, 1.05, 1.45, 18, (0, 0, 9.05), mat=pal["beacon"]))
    parts.append(create_cylinder("LanternRoof", 1.35, 0.12, 1.25, 16, (0, 0, 10.35), mat=pal["red"]))
    parts.append(create_uv_sphere("Finial", 0.24, 12, 8, (1, 1, 1), (0, 0, 11.05), mat=pal["gold"]))
    parts.append(create_box("Door", (1.05, 0.24, 1.95), (0, 2.25, 1.05), mat=pal["wood_dark"], bevel=0.03))
    return join_and_ground(parts, "lighthouse")


def build_pirate_boat(pal):
    parts = []
    # Cute chunky wooden sailboat facing +Y!
    parts.append(create_box("Hull", (2.25, 4.4, 1.05), (0, 0, 0.55), mat=pal["wood"], bevel=0.22))
    parts.append(create_box("Bow", (1.55, 1.35, 0.95), (0, 2.35, 0.62), (0, 0, math.radians(45)), mat=pal["wood"], bevel=0.16))
    parts.append(create_box("Deck", (1.95, 3.85, 0.18), (0, -0.1, 1.05), mat=pal["bamboo"], bevel=0.03))
    parts.append(create_box("Stripe", (2.34, 4.45, 0.16), (0, 0, 0.88), mat=pal["red"], bevel=0.03))
    # Tall mast + billowy white sail + cheerful red pennant flag!
    parts.append(create_cylinder("Mast", 0.11, 0.08, 4.4, 12, (0, 0.2, 3.2), mat=pal["wood_dark"]))
    parts.append(create_cylinder("Yard", 0.07, 0.07, 2.6, 10, (0, 0.35, 4.3), (0, math.radians(90), 0), mat=pal["wood_dark"]))
    parts.append(create_uv_sphere("Sail", 1.0, 20, 14, (1.35, 0.35, 1.32), (0, 0.52, 3.25), mat=pal["white"]))
    parts.append(create_box("Flag", (0.95, 0.08, 0.42), (0.45, 0.2, 5.25), mat=pal["red"], bevel=0.02))
    return join_and_ground(parts, "pirate_boat")


def build_sandcastle(pal):
    parts = []
    parts.append(create_box("WallBase", (2.2, 2.2, 1.15), (0, 0, 0.58), mat=pal["sand"], bevel=0.08))
    parts.append(create_box("DoorArch", (0.62, 0.25, 0.78), (0, 1.08, 0.40), mat=pal["sand_dark"], bevel=0.04))
    # 4 corner turrets + tall center tower with cute flags!
    for sx in (-1.05, 1.05):
        for sy in (-1.05, 1.05):
            parts.append(create_cylinder(f"Tur_{sx}_{sy}", 0.45, 0.40, 1.65, 14, (sx, sy, 0.82), mat=pal["sand"]))
            parts.append(create_cylinder(f"Cap_{sx}_{sy}", 0.52, 0.05, 0.65, 12, (sx, sy, 1.92), mat=pal["sand_dark"]))
    parts.append(create_cylinder("CenterT", 0.62, 0.54, 2.35, 16, (0, 0, 1.18), mat=pal["sand"]))
    parts.append(create_cylinder("CenterCap", 0.70, 0.06, 0.85, 14, (0, 0, 2.72), mat=pal["sand_dark"]))
    parts.append(create_cylinder("FlagPole", 0.03, 0.03, 0.85, 8, (0, 0, 3.45), mat=pal["white"]))
    parts.append(create_box("Flag", (0.52, 0.05, 0.28), (0.26, 0, 3.72), mat=pal["red"], bevel=0.01))
    return join_and_ground(parts, "sandcastle")


def build_beach_umbrella(pal):
    parts = []
    # Colorful beach towel + tilted striped sunny umbrella!
    parts.append(create_box("Towel", (1.35, 2.25, 0.05), (0.55, 0, 0.03), mat=pal["teal"], bevel=0.02))
    parts.append(create_box("TowelStripe", (1.36, 0.42, 0.06), (0.55, 0.55, 0.035), mat=pal["yellow"]))
    parts.append(create_cylinder("Pole", 0.055, 0.055, 2.45, 10, (-0.35, 0, 1.22), (0, math.radians(-10), 0), mat=pal["white"]))
    # Clean 8-segment colorful umbrella dome
    canopy_mats = [pal["orange"], pal["white"], pal["blue"], pal["white"], pal["yellow"], pal["white"], pal["pink"], pal["white"]]
    n_seg = 8
    bm = bmesh.new()
    v_top = bm.verts.new((0, 0, 0.45))
    v_top_in = bm.verts.new((0, 0, 0.37))
    rim_out = [bm.verts.new((math.cos(2 * math.pi * i / n_seg) * 1.45, math.sin(2 * math.pi * i / n_seg) * 1.45, 0.0)) for i in range(n_seg)]
    rim_in = [bm.verts.new((math.cos(2 * math.pi * i / n_seg) * 1.40, math.sin(2 * math.pi * i / n_seg) * 1.40, -0.07)) for i in range(n_seg)]
    f_seg = []
    for i in range(n_seg):
        ni = (i + 1) % n_seg
        f1 = bm.faces.new((v_top, rim_out[i], rim_out[ni]))
        f2 = bm.faces.new((v_top_in, rim_in[ni], rim_in[i]))
        f3 = bm.faces.new((rim_out[i], rim_in[i], rim_in[ni], rim_out[ni]))
        f_seg.extend([(f1, i), (f2, i), (f3, i)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    umb = create_mesh_obj("Dome", bm, smooth=False)
    for m in canopy_mats:
        umb.data.materials.append(m)
    for fi, poly in enumerate(umb.data.polygons):
        poly.material_index = f_seg[fi][1]
    umb.location = (-0.56, 0, 2.25)
    umb.rotation_euler = (0, math.radians(-10), 0)
    parts.append(umb)
    return join_and_ground(parts, "beach_umbrella")


def build_surfboard(pal):
    parts = []
    parts.append(create_uv_sphere("Board", 1.0, 22, 14, (0.34, 0.075, 1.15), (0, 0, 1.05), (math.radians(-12), 0, 0), mat=pal["teal"]))
    parts.append(create_uv_sphere("Stripe", 1.0, 18, 10, (0.11, 0.084, 1.08), (0, 0, 1.05), (math.radians(-12), 0, 0), mat=pal["yellow"]))
    return join_and_ground(parts, "surfboard")


def build_treasure_chest(pal):
    parts = []
    parts.append(create_box("ChestBody", (1.28, 0.84, 0.62), (0, 0, 0.31), mat=pal["wood"], bevel=0.03))
    # Decorative gold corner trim straps
    for sx in (-0.48, 0.48):
        parts.append(create_box(f"Strap_{sx}", (0.10, 0.88, 0.63), (sx, 0, 0.315), mat=pal["gold"], bevel=0.015))
    # Neatly open curved pirate chest lid hinged at back (-Y), horizontal along X!
    parts.append(create_box("LidBack", (1.28, 0.14, 0.52), (0, -0.44, 0.84), (math.radians(-26), 0, 0), mat=pal["wood_dark"], bevel=0.04))
    parts.append(create_cylinder("LidRoll", 0.14, 0.14, 1.28, 12, (0, -0.56, 1.06), (0, math.radians(90), 0), mat=pal["wood_dark"]))
    parts.append(create_box("LockPlate", (0.24, 0.12, 0.26), (0, 0.44, 0.44), mat=pal["gold"], bevel=0.02))
    # Mound of sparkling golden pirate treasure!
    for gx, gy, gz in ((0, 0.04, 0.64), (-0.32, 0.08, 0.62), (0.32, 0.08, 0.62), (-0.14, 0.20, 0.65), (0.18, 0.18, 0.64), (0, 0.10, 0.74)):
        parts.append(create_uv_sphere(f"Gold_{gx}_{gy}", 0.18, 12, 8, (1.1, 1.0, 0.65), (gx, gy, gz), mat=pal["gold"]))
    return join_and_ground(parts, "treasure_chest")


def build_pineapple(pal):
    parts = []
    parts.append(create_uv_sphere("Body", 0.32, 18, 14, (0.95, 0.95, 1.28), (0, 0, 0.40), mat=pal["yellow"]))
    for i in range(6):
        a = i * math.pi / 3.0
        parts.append(create_cylinder(f"Leaf_{i}", 0.12, 0.02, 0.48, 6, (math.cos(a) * 0.14, math.sin(a) * 0.14, 0.92), (math.sin(a) * 0.45, -math.cos(a) * 0.45, a), mat=pal["palm_leaf"]))
    return join_and_ground(parts, "pineapple")


def build_coconut(pal):
    parts = []
    parts.append(create_uv_sphere("Nut", 0.28, 18, 14, (1, 1, 1.05), (0, 0, 0.28), mat=pal["coconut"]))
    parts.append(create_cylinder("Straw", 0.028, 0.028, 0.42, 8, (0.06, 0, 0.62), (0, math.radians(18), 0), mat=pal["pink"]))
    parts.append(create_cylinder("MiniUmb", 0.16, 0.02, 0.10, 8, (0.14, 0, 0.80), (0, math.radians(18), 0), mat=pal["yellow"]))
    return join_and_ground(parts, "coconut")


def build_beach_ball(pal):
    parts = []
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=16, radius=0.46)
    obj = create_mesh_obj("beach_ball", bm, smooth=True)
    mats = [pal["red"], pal["white"], pal["blue"], pal["white"], pal["yellow"], pal["white"]]
    for m in mats:
        obj.data.materials.append(m)
    for poly in obj.data.polygons:
        ang = (math.atan2(poly.center.y, poly.center.x) + math.pi) / (2.0 * math.pi)
        poly.material_index = int(ang * 6.0) % 6
    parts.append(obj)
    return join_and_ground(parts, "beach_ball")


def build_crab(pal):
    """Super cute smiling wide-eyed red Tropical Beach Crab facing +Y!"""
    parts = []
    parts.append(create_uv_sphere("Shell", 0.34, 22, 14, (1.28, 0.95, 0.68), (0, 0, 0.30), mat=pal["red"]))
    # Cute big stalked eyes!
    for sgn in (-1, 1):
        parts.append(create_cylinder(f"Stalk_{sgn}", 0.035, 0.035, 0.20, 8, (sgn * 0.16, 0.24, 0.48), mat=pal["red"]))
        parts.append(create_uv_sphere(f"EyeW_{sgn}", 0.082, 14, 10, (1, 1, 1), (sgn * 0.16, 0.26, 0.60), mat=pal["white"]))
        parts.append(create_uv_sphere(f"EyeP_{sgn}", 0.046, 12, 8, (1, 0.7, 1), (sgn * 0.16, 0.33, 0.60), mat=pal["black"]))
        # Plump cartoon claws raised playfully!
        parts.append(create_uv_sphere(f"Claw_{sgn}", 0.14, 14, 10, (1.15, 1.25, 0.85), (sgn * 0.44, 0.30, 0.38), mat=pal["orange"]))
        # 3 cute little legs per side
        for k in range(3):
            parts.append(create_cylinder(f"Leg_{sgn}_{k}", 0.032, 0.025, 0.28, 8, (sgn * 0.42, -0.14 + k * 0.14, 0.14), (0, math.radians(sgn * 38), 0), mat=pal["red"]))
    return join_and_ground(parts, "crab")


def build_tiki_totem(pal):
    parts = []
    parts.append(create_cylinder("TotemTrunk", 0.48, 0.44, 2.75, 14, (0, 0, 1.38), mat=pal["wood"]))
    for hz, m in ((0.75, pal["teal"]), (1.65, pal["orange"]), (2.45, pal["yellow"])):
        parts.append(create_box(f"Band_{hz}", (0.98, 0.98, 0.22), (0, 0, hz), mat=m, bevel=0.04))
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Eye_{sgn}", 0.14, 12, 8, (1, 0.6, 1), (sgn * 0.20, 0.45, 2.05), mat=pal["white"]))
        parts.append(create_uv_sphere(f"Pup_{sgn}", 0.07, 10, 8, (1, 0.6, 1), (sgn * 0.20, 0.52, 2.05), mat=pal["black"]))
        parts.append(create_box(f"Wing_{sgn}", (0.55, 0.12, 0.85), (sgn * 0.62, 0, 1.85), (0, math.radians(-sgn * 14), 0), mat=pal["teal"], bevel=0.03))
    parts.append(create_box("Mouth", (0.52, 0.18, 0.22), (0, 0.44, 1.45), mat=pal["white"], bevel=0.03))
    return join_and_ground(parts, "tiki_totem")


def main():
    reset_scene()
    pal = make_palette()

    builders = [
        ("palm_tree", build_palm_tree),
        ("tiki_hut", build_tiki_hut),
        ("lighthouse", build_lighthouse),
        ("pirate_boat", build_pirate_boat),
        ("sandcastle", build_sandcastle),
        ("beach_umbrella", build_beach_umbrella),
        ("surfboard", build_surfboard),
        ("treasure_chest", build_treasure_chest),
        ("pineapple", build_pineapple),
        ("coconut", build_coconut),
        ("beach_ball", build_beach_ball),
        ("crab", build_crab),
        ("tiki_totem", build_tiki_totem),
    ]
    created = []
    for name, fn in builders:
        obj = fn(pal)
        export_glb(obj, os.path.join(MODELS_DIR, f"{name}.glb"))
        created.append(obj)

    for idx, obj in enumerate(created):
        col = idx % 4
        row = idx // 4
        obj.location = ((col - 1.5) * 7.8, -(row - 1.2) * 7.5, 0.0)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLENDER_DIR, "world_tropical.blend"))
    render_preview(created, "showcase_world_tropical.png", cam_dir=(0.2, -1.7, 0.85), distance_mult=0.92, res=(1024, 680))


if __name__ == "__main__":
    main()
