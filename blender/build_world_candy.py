"""Build 12 Candy Kingdom & Fairground ('Snoepjeskermis') 3D assets in Blender 5.3:
  - giant_lollipop.glb
  - cupcake_house.glb
  - gingerbread_house.glb
  - donut_arch.glb
  - ferris_wheel.glb + ferris_wheel_ring.glb (spinning fairground Ferris wheel!)
  - carousel.glb + carousel_top.glb (spinning pastel carousel!)
  - candy_cane.glb
  - gummy_bear.glb (bouncy wandering candy critter!)
  - cake_slice.glb
  - donut_prop.glb
  - cotton_candy_tree.glb
  - ice_cream_cone_prop.glb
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
        "pink": make_material("C_Pink", "#FF6FA8", roughness=0.28),
        "pink_light": make_material("C_PinkLight", "#FFB3D6", roughness=0.35),
        "mint": make_material("C_Mint", "#5CE6C4", roughness=0.30),
        "sky": make_material("C_Sky", "#4BC2FF", roughness=0.28),
        "yellow": make_material("C_Yellow", "#FFE047", roughness=0.28),
        "orange": make_material("C_Orange", "#FF9233", roughness=0.28),
        "purple": make_material("C_Purple", "#B578FF", roughness=0.28),
        "red": make_material("C_Red", "#FF3B5C", roughness=0.24),
        "white": make_material("C_White", "#FFFDF9", roughness=0.38),
        "cream": make_material("C_Cream", "#FFF2D6", roughness=0.45),
        "ginger": make_material("C_Ginger", "#B86E34", roughness=0.72),
        "wafer": make_material("C_Wafer", "#E6AC60", roughness=0.64),
        "choco": make_material("C_Choco", "#6E3A22", roughness=0.36),
        "gold": make_material("C_Gold", "#FFD43B", roughness=0.22, metallic=0.68),
        "win_glow": make_material("C_WinGlow", "#FFF2AE", roughness=0.14, emission_hex="#FFE070", emission_strength=1.5),
        "gummy": make_material("C_Gummy", "#FF5288", roughness=0.12, emission_hex="#FF3874", emission_strength=0.15),
        "black": make_material("C_Black", "#1A1E2B", roughness=0.14),
    }


def build_giant_lollipop(pal):
    parts = []
    parts.append(create_cylinder("Stick", 0.14, 0.14, 3.2, 14, (0, 0, 1.6), mat=pal["white"]))
    # Layered striped candy disc!
    rings = [(1.18, pal["red"]), (0.95, pal["white"]), (0.72, pal["pink"]), (0.48, pal["yellow"]), (0.25, pal["sky"])]
    for idx, (rad, m) in enumerate(rings):
        parts.append(create_cylinder(f"Disc_{idx}", rad, rad, 0.30 + idx * 0.03, 24, (0, 0, 3.85), (math.radians(90), 0, 0), mat=m))
    return join_and_ground(parts, "giant_lollipop")


def build_cupcake_house(pal):
    parts = []
    # Striped pastel wrapper base!
    parts.append(create_cylinder("Wrapper", 2.35, 2.75, 2.8, 16, (0, 0, 1.4), mat=pal["mint"], smooth=False))
    # Fluffy pink frosting roof dome with scalloped rim!
    parts.append(create_uv_sphere("FrostingBase", 2.95, 26, 18, (1.0, 1.0, 0.68), (0, 0, 3.35), mat=pal["pink_light"]))
    parts.append(create_uv_sphere("FrostingTop", 1.95, 22, 14, (1.0, 1.0, 0.72), (0, 0, 4.72), mat=pal["pink"]))
    # Glossy giant red cherry on top + colorful sprinkles!
    parts.append(create_uv_sphere("Cherry", 0.65, 20, 14, (1, 1, 0.94), (0, 0, 6.02), mat=pal["red"]))
    parts.append(create_cylinder("CherryStem", 0.06, 0.04, 0.85, 8, (0.14, 0, 6.72), (0, math.radians(24), 0), mat=pal["ginger"]))
    sp_mats = [pal["yellow"], pal["sky"], pal["mint"], pal["purple"], pal["red"]]
    for i in range(12):
        a = i * math.pi / 6.0
        parts.append(create_box(f"Spr_{i}", (0.18, 0.45, 0.14), (math.cos(a) * 2.55, math.sin(a) * 2.55, 3.85 + (i % 2) * 0.45), (0.3, 0.4, a), mat=sp_mats[i % len(sp_mats)], bevel=0.04))
    # Cute chocolate wafer door & glowing round candy windows (+Y front & sides!)
    parts.append(create_box("DoorFrame", (1.35, 0.25, 2.0), (0, 2.52, 1.05), mat=pal["white"], bevel=0.04))
    parts.append(create_box("Door", (1.08, 0.28, 1.82), (0, 2.56, 1.00), mat=pal["choco"], bevel=0.03))
    parts.append(create_uv_sphere("Knob", 0.09, 10, 8, (1, 1, 1), (0.36, 2.74, 1.0), mat=pal["gold"]))
    for ang_deg in (-90, 90, 180):
        a = math.radians(ang_deg)
        wx, wy = math.sin(a) * 2.55, math.cos(a) * 2.55
        parts.append(create_cylinder(f"WR_{ang_deg}", 0.56, 0.56, 0.20, 18, (wx, wy, 1.55), (math.radians(90), 0, -a), mat=pal["white"]))
        parts.append(create_cylinder(f"WP_{ang_deg}", 0.44, 0.44, 0.25, 18, (wx, wy, 1.55), (math.radians(90), 0, -a), mat=pal["win_glow"]))
    return join_and_ground(parts, "cupcake_house")


def build_gingerbread_house(pal):
    parts = []
    w, d, h = 4.6, 4.2, 3.1
    parts.append(create_box("Walls", (w, d, h), (0, 0, h * 0.5), mat=pal["ginger"], bevel=0.06))
    # Corner candy-cane white/red pillars!
    for sx in (-w * 0.5, w * 0.5):
        for sy in (-d * 0.5, d * 0.5):
            parts.append(create_cylinder(f"CaneP_{sx}_{sy}", 0.20, 0.20, h + 0.1, 12, (sx, sy, h * 0.5), mat=pal["white"]))
    # White icing pitched roof + colorful gumdrop trim!
    for sgn in (-1, 1):
        parts.append(create_box(f"Roof_{sgn}", (3.4, d + 0.85, 0.28), (sgn * 1.45, 0, 4.15), (0, math.radians(sgn * 40), 0), mat=pal["white"], bevel=0.08))
    parts.append(create_box("GableFill", (w * 0.44, d - 0.14, 1.35), (0, 0, 3.45), mat=pal["ginger"]))
    parts.append(create_box("RidgeIcing", (0.45, d + 0.95, 0.34), (0, 0, 5.25), mat=pal["pink"], bevel=0.08))
    # Gumdrops along the roof ridge!
    g_mats = [pal["red"], pal["yellow"], pal["mint"], pal["purple"], pal["sky"]]
    for i in range(7):
        gy = -1.9 + i * 0.63
        parts.append(create_uv_sphere(f"Gum_{i}", 0.24, 14, 10, (1, 1, 1.1), (0, gy, 5.56), mat=g_mats[i % len(g_mats)]))
    # Front door & glowing windows (front & back!)
    parts.append(create_box("Door", (1.15, 0.22, 1.95), (0, d * 0.5 + 0.05, 1.0), mat=pal["choco"], bevel=0.04))
    parts.append(create_box("DoorTrim", (1.35, 0.16, 2.12), (0, d * 0.5 + 0.03, 1.05), mat=pal["white"], bevel=0.04))
    for wx, wy, rz in ((-1.45, d * 0.5 + 0.04, 0), (1.45, d * 0.5 + 0.04, 0), (-1.2, -d * 0.5 - 0.04, 180), (1.2, -d * 0.5 - 0.04, 180)):
        parts.append(create_box(f"WF_{wx}_{wy}", (0.98, 0.16, 0.98), (wx, wy, 1.75), (0, 0, math.radians(rz)), mat=pal["white"], bevel=0.03))
        parts.append(create_box(f"WP_{wx}_{wy}", (0.76, 0.20, 0.76), (wx, wy, 1.75), (0, 0, math.radians(rz)), mat=pal["win_glow"]))
    return join_and_ground(parts, "gingerbread_house")


def build_donut_arch(pal):
    """Giant half-donut frosted archway framing the Candy Square!"""
    parts = []
    # Build curved torus arch across X (-2.8 to +2.8) rising to z = 3.6!
    n_arc = 22
    tube_r = 0.62
    for i in range(n_arc + 1):
        a = math.pi * i / n_arc
        cx = math.cos(a) * 2.85
        cz = 0.75 + math.sin(a) * 2.85
        parts.append(create_uv_sphere(f"Dough_{i}", tube_r, 14, 10, (1, 1, 1), (cx, 0, cz), mat=pal["wafer"]))
        if i >= 2 and i <= n_arc - 2:
            parts.append(create_uv_sphere(f"Icing_{i}", tube_r * 0.96, 14, 10, (1, 1.06, 1), (cx, 0, cz + 0.12), mat=pal["pink"]))
    return join_and_ground(parts, "donut_arch")


def build_ferris_wheel(pal):
    """Iconic pastel Fairground Ferris Wheel base + separate spinning gondola wheel!"""
    base_parts = []
    # A-frame twin supports on front & back
    for sy in (-1.35, 1.35):
        base_parts.append(create_box(f"LegL_{sy}", (0.28, 0.28, 6.4), (-1.45, sy, 3.0), (0, math.radians(-24), 0), mat=pal["white"], bevel=0.04))
        base_parts.append(create_box(f"LegR_{sy}", (0.28, 0.28, 6.4), (1.45, sy, 3.0), (0, math.radians(24), 0), mat=pal["white"], bevel=0.04))
    base_parts.append(create_box("Platform", (5.6, 3.6, 0.42), (0, 0, 0.21), mat=pal["pink"], bevel=0.05))
    base_parts.append(create_cylinder("Axle", 0.34, 0.34, 3.1, 14, (0, 0, 5.75), (math.radians(90), 0, 0), mat=pal["gold"]))
    base_obj = join_and_ground(base_parts, "ferris_wheel")

    # Separate spinning wheel centered at origin (0, 0, 0) in X-Z plane!
    ring_parts = []
    ring_parts.append(create_cylinder("Hub", 0.55, 0.55, 1.8, 16, (0, 0, 0), (math.radians(90), 0, 0), mat=pal["yellow"]))
    n_gondolas = 8
    rad = 4.35
    g_mats = [pal["pink"], pal["sky"], pal["yellow"], pal["mint"], pal["purple"], pal["orange"], pal["red"], pal["sky"]]
    for i in range(n_gondolas):
        a = i * 2.0 * math.pi / n_gondolas
        ca, sa = math.cos(a), math.sin(a)
        # Twin spokes
        for sy in (-0.75, 0.75):
            ring_parts.append(create_box(f"Spoke_{i}_{sy}", (0.12, 0.12, rad), (ca * rad * 0.5, sy, sa * rad * 0.5), (0, math.radians(90) - a, 0), mat=pal["white"]))
            # Outer rim chord
            a2 = (i + 1) * 2.0 * math.pi / n_gondolas
            mx = (ca + math.cos(a2)) * 0.5 * rad
            mz = (sa + math.sin(a2)) * 0.5 * rad
            ang_c = math.atan2(math.sin(a2) - sa, math.cos(a2) - ca)
            ring_parts.append(create_box(f"Rim_{i}_{sy}", (3.45, 0.16, 0.18), (mx, sy, mz), (0, -ang_c, 0), mat=pal["gold"], bevel=0.02))
        # Colorful passenger gondola pod!
        ring_parts.append(create_box(f"Gondola_{i}", (1.05, 1.25, 1.05), (ca * rad, 0.0, sa * rad), mat=g_mats[i], bevel=0.14))
        ring_parts.append(create_box(f"GondCap_{i}", (1.16, 1.35, 0.18), (ca * rad, 0.0, sa * rad + 0.56), mat=pal["white"], bevel=0.04))
    ring_obj = join_and_ground(ring_parts, "ferris_wheel_ring", center_xy=False, ground_z=False)
    return base_obj, ring_obj


def build_carousel(pal):
    """Spinning pastel Fairground Carousel (base + rotating canopy/horses)!"""
    base = [
        create_cylinder("BaseStep", 3.3, 3.2, 0.45, 16, (0, 0, 0.225), mat=pal["pink"]),
        create_cylinder("CenterCol", 0.65, 0.65, 3.6, 14, (0, 0, 2.0), mat=pal["gold"]),
    ]
    base_obj = join_and_ground(base, "carousel")

    top_parts = []
    # Colorful alternating striped conical canopy + 6 golden poles & cute pastel ponies!
    pony_mats = [pal["white"], pal["pink"], pal["sky"], pal["yellow"], pal["mint"], pal["purple"]]
    for i in range(6):
        a = i * math.pi / 3.0
        px, py = math.cos(a) * 2.25, math.sin(a) * 2.25
        top_parts.append(create_cylinder(f"Pole_{i}", 0.06, 0.06, 3.2, 8, (px, py, 1.9), mat=pal["gold"]))
        # Cute stylized carousel pony!
        pz = 1.45 + (i % 2) * 0.42
        top_parts.append(create_uv_sphere(f"PonyB_{i}", 0.36, 14, 10, (1.25, 0.72, 0.75), (px, py, pz), (0, 0, a + math.pi * 0.5), mat=pony_mats[i]))
        top_parts.append(create_uv_sphere(f"PonyH_{i}", 0.20, 12, 8, (1.0, 0.8, 1.15), (px - math.sin(a) * 0.38, py + math.cos(a) * 0.38, pz + 0.32), mat=pony_mats[i]))
    top_parts.append(create_cylinder("CanopyRim", 3.55, 3.55, 0.42, 16, (0, 0, 3.55), mat=pal["white"], smooth=False))
    top_parts.append(create_cylinder("CanopyCone", 3.55, 0.15, 1.75, 12, (0, 0, 4.62), mat=pal["red"], smooth=False))
    top_parts.append(create_uv_sphere("TopStar", 0.32, 14, 10, (1, 1, 1.2), (0, 0, 5.65), mat=pal["gold"]))
    top_obj = join_and_ground(top_parts, "carousel_top", center_xy=False, ground_z=False)
    return base_obj, top_obj


def build_candy_cane(pal):
    parts = []
    # Vertical striped stalk + curved hook top!
    for i in range(6):
        m = pal["red"] if i % 2 == 0 else pal["white"]
        parts.append(create_cylinder(f"Seg_{i}", 0.18, 0.18, 0.36, 14, (0, 0, 0.18 + i * 0.36), mat=m))
    # Hook arc
    for k in range(7):
        a = math.pi * k / 6.0
        hx = 0.45 - math.cos(a) * 0.45
        hz = 2.16 + math.sin(a) * 0.45
        m = pal["red"] if k % 2 == 0 else pal["white"]
        parts.append(create_uv_sphere(f"Hook_{k}", 0.19, 14, 10, (1, 1, 1), (hx, 0, hz), mat=m))
    return join_and_ground(parts, "candy_cane")


def build_gummy_bear(pal):
    """Adorable glossy pink gummy bear critter facing +Y!"""
    parts = []
    parts.append(create_uv_sphere("Belly", 0.30, 20, 14, (1.0, 0.92, 1.15), (0, 0, 0.42), mat=pal["gummy"]))
    parts.append(create_uv_sphere("Head", 0.24, 20, 14, (1.05, 0.96, 0.95), (0, 0.02, 0.84), mat=pal["gummy"]))
    parts.append(create_uv_sphere("Snout", 0.10, 14, 10, (1.1, 0.9, 0.85), (0, 0.22, 0.78), mat=pal["pink_light"]))
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Ear_{sgn}", 0.095, 14, 10, (1, 0.65, 1), (sgn * 0.19, 0.0, 1.04), mat=pal["gummy"]))
        parts.append(create_uv_sphere(f"Arm_{sgn}", 0.12, 14, 10, (0.85, 1.1, 0.85), (sgn * 0.28, 0.12, 0.54), mat=pal["gummy"]))
        parts.append(create_uv_sphere(f"Foot_{sgn}", 0.14, 14, 10, (0.9, 1.25, 0.78), (sgn * 0.16, 0.08, 0.12), mat=pal["gummy"]))
        parts.append(create_uv_sphere(f"Eye_{sgn}", 0.034, 10, 8, (1, 0.6, 1), (sgn * 0.09, 0.23, 0.89), mat=pal["black"]))
    parts.append(create_uv_sphere("Nose", 0.032, 10, 8, (1.1, 0.7, 0.8), (0, 0.30, 0.82), mat=pal["black"]))
    return join_and_ground(parts, "gummy_bear")


def build_cake_slice(pal):
    parts = []
    # Triangular strawberry cream layer cake wedge!
    layers = [(0.14, 0.22, pal["wafer"]), (0.31, 0.12, pal["white"]), (0.48, 0.22, pal["wafer"]), (0.64, 0.11, pal["pink"])]
    for li, (lz, lh, lm) in enumerate(layers):
        bm = bmesh.new()
        v0 = bm.verts.new((0.0, 0.45, -lh * 0.5))
        v1 = bm.verts.new((-0.38, -0.38, -lh * 0.5))
        v2 = bm.verts.new((0.38, -0.38, -lh * 0.5))
        v3 = bm.verts.new((0.0, 0.45, lh * 0.5))
        v4 = bm.verts.new((-0.38, -0.38, lh * 0.5))
        v5 = bm.verts.new((0.38, -0.38, lh * 0.5))
        bm.faces.new((v0, v2, v1))
        bm.faces.new((v3, v4, v5))
        bm.faces.new((v0, v1, v4, v3))
        bm.faces.new((v1, v2, v5, v4))
        bm.faces.new((v2, v0, v3, v5))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        obj = create_mesh_obj(f"Layer_{li}", bm, mat=lm, smooth=False)
        obj.location = (0, 0, lz)
        parts.append(obj)
    parts.append(create_uv_sphere("CreamDollop", 0.15, 14, 10, (1, 1, 0.9), (0, -0.14, 0.76), mat=pal["white"]))
    parts.append(create_uv_sphere("Strawberry", 0.14, 14, 10, (0.9, 0.9, 1.15), (0, -0.14, 0.92), mat=pal["red"]))
    return join_and_ground(parts, "cake_slice")


def build_donut_prop(pal):
    parts = []
    segs = 22
    R = 0.36
    for i in range(segs):
        a = 2.0 * math.pi * i / segs
        parts.append(create_uv_sphere(f"D_{i}", 0.17, 12, 8, (1, 1, 0.92), (math.cos(a) * R, math.sin(a) * R, 0.18), mat=pal["wafer"]))
        parts.append(create_uv_sphere(f"I_{i}", 0.16, 12, 8, (1, 1, 0.82), (math.cos(a) * R, math.sin(a) * R, 0.24), mat=pal["pink"]))
    return join_and_ground(parts, "donut_prop")


def build_cotton_candy_tree(pal):
    parts = []
    parts.append(create_cylinder("Stick", 0.26, 0.20, 2.5, 14, (0, 0, 1.25), mat=pal["white"]))
    puffs = [
        ((0.0, 0.0, 3.25), 1.45, pal["pink_light"]),
        ((0.85, 0.35, 2.95), 1.02, pal["sky"]),
        ((-0.88, 0.28, 3.02), 1.06, pal["pink"]),
        ((0.22, -0.88, 2.90), 1.00, pal["purple"]),
        ((0.0, 0.05, 4.25), 1.05, pal["pink_light"]),
    ]
    for i, (loc, rad, m) in enumerate(puffs):
        parts.append(create_uv_sphere(f"CC_{i}", rad, 20, 14, (1.05, 1.05, 0.92), loc, mat=m))
    return join_and_ground(parts, "cotton_candy_tree")


def build_ice_cream_cone_prop(pal):
    parts = []
    parts.append(create_cylinder("Cone", 0.08, 0.42, 0.95, 16, (0, 0, 0.48), mat=pal["wafer"]))
    parts.append(create_uv_sphere("Sc1", 0.44, 18, 12, (1, 1, 0.95), (0, 0, 1.15), mat=pal["mint"]))
    parts.append(create_uv_sphere("Sc2", 0.38, 18, 12, (1, 1, 0.95), (0, 0, 1.65), mat=pal["pink"]))
    parts.append(create_uv_sphere("Ch", 0.14, 12, 8, (1, 1, 1), (0, 0, 2.08), mat=pal["red"]))
    return join_and_ground(parts, "ice_cream_cone_prop")


def main():
    reset_scene()
    pal = make_palette()

    fw_base, fw_ring = build_ferris_wheel(pal)
    export_glb(fw_base, os.path.join(MODELS_DIR, "ferris_wheel.glb"))
    export_glb(fw_ring, os.path.join(MODELS_DIR, "ferris_wheel_ring.glb"))

    car_base, car_top = build_carousel(pal)
    export_glb(car_base, os.path.join(MODELS_DIR, "carousel.glb"))
    export_glb(car_top, os.path.join(MODELS_DIR, "carousel_top.glb"))

    fw_ring.parent = fw_base
    fw_ring.location = (0, 0, 5.75)
    car_top.parent = car_base

    builders = [
        ("giant_lollipop", build_giant_lollipop),
        ("cupcake_house", build_cupcake_house),
        ("gingerbread_house", build_gingerbread_house),
        ("donut_arch", build_donut_arch),
        ("candy_cane", build_candy_cane),
        ("gummy_bear", build_gummy_bear),
        ("cake_slice", build_cake_slice),
        ("donut_prop", build_donut_prop),
        ("cotton_candy_tree", build_cotton_candy_tree),
        ("ice_cream_cone_prop", build_ice_cream_cone_prop),
    ]
    created = [fw_base, car_base]
    for name, fn in builders:
        obj = fn(pal)
        export_glb(obj, os.path.join(MODELS_DIR, f"{name}.glb"))
        created.append(obj)

    for idx, obj in enumerate(created):
        col = idx % 4
        row = idx // 4
        obj.location = ((col - 1.5) * 8.5, -(row - 1.0) * 8.2, 0.0)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLENDER_DIR, "world_candy.blend"))
    render_preview(created, "showcase_world_candy.png", cam_dir=(0.2, -1.7, 0.85), distance_mult=0.92, res=(1024, 680))


if __name__ == "__main__":
    main()
