"""Build Tier 3 & Tier 4 stylized village trees, vehicles, stalls, cottages, bakery,
spinning Dutch windmill, clock tower, fountain, and fluffy sky clouds in Blender 5.3.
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
        "trunk": make_material("B_Trunk", "#7D4E2D", roughness=0.82),
        "wood": make_material("B_Wood", "#A86E3E", roughness=0.72),
        "wood_dark": make_material("B_WoodDark", "#5E381E", roughness=0.78),
        "wood_beam": make_material("B_Timber", "#6B4226", roughness=0.75),
        "leaf1": make_material("B_Leaf1", "#48BF47", roughness=0.55),
        "leaf2": make_material("B_Leaf2", "#69D952", roughness=0.50),
        "leaf3": make_material("B_Leaf3", "#32993D", roughness=0.60),
        "pine1": make_material("B_Pine1", "#2B8A4E", roughness=0.58),
        "pine2": make_material("B_Pine2", "#3AA35D", roughness=0.54),
        "apple": make_material("B_Apple", "#F03240", roughness=0.28),
        "plaster_cream": make_material("B_PlasterCream", "#FAF0DC", roughness=0.76),
        "plaster_yellow": make_material("B_PlasterYellow", "#FFE699", roughness=0.72),
        "plaster_peach": make_material("B_PlasterPeach", "#FCE0CE", roughness=0.74),
        "roof_terracotta": make_material("B_RoofTerracotta", "#D95238", roughness=0.58),
        "roof_blue": make_material("B_RoofBlue", "#3E78B8", roughness=0.54),
        "roof_teal": make_material("B_RoofTeal", "#2C9C91", roughness=0.54),
        "roof_slate": make_material("B_RoofSlate", "#4C5673", roughness=0.58),
        "brick": make_material("B_Brick", "#BA5B44", roughness=0.76),
        "stone": make_material("B_Stone", "#B8BDC4", roughness=0.80),
        "stone_dark": make_material("B_StoneDark", "#838A96", roughness=0.84),
        "window_glow": make_material("B_WindowGlow", "#FFF1A8", roughness=0.14, emission_hex="#FFD966", emission_strength=1.5),
        "window_glass": make_material("B_WindowGlass", "#8BE3FF", roughness=0.12, metallic=0.15),
        "white": make_material("B_White", "#FCFBF7", roughness=0.42),
        "red": make_material("B_Red", "#E83845", roughness=0.35),
        "gold": make_material("B_Gold", "#FFD13B", roughness=0.25, metallic=0.78),
        "car_mint": make_material("B_CarMint", "#47D6B6", roughness=0.22, metallic=0.15),
        "tractor_red": make_material("B_TractorRed", "#E63946", roughness=0.26, metallic=0.12),
        "tire": make_material("B_Tire", "#22252E", roughness=0.82),
        "rim": make_material("B_Rim", "#E8ECEF", roughness=0.30, metallic=0.55),
        "water": make_material("B_Water", "#3AD2F2", roughness=0.10, emission_hex="#2AB8E0", emission_strength=0.22),
        "sail_cloth": make_material("B_SailCloth", "#FFF4DA", roughness=0.65),
        "clock_face": make_material("B_ClockFace", "#FFFDF5", roughness=0.25, emission_hex="#FFF8DC", emission_strength=0.35),
        "dark": make_material("B_Dark", "#1F2430", roughness=0.35),
        "orange": make_material("B_Orange", "#F78C2A", roughness=0.38),
        "flower_pink": make_material("B_FlowerPink", "#FF639B", roughness=0.38),
        "cloud": make_material("B_Cloud", "#FFFFFF", roughness=0.85, emission_hex="#FFFFFF", emission_strength=0.18),
    }


def add_pitched_roof(parts, width, depth, base_z, ridge_h, overhang, mat_roof, mat_trim):
    """Add a clean solid triangular gable + pitched roof overhang with ridge beam."""
    hw = width * 0.5 + overhang
    hd = depth * 0.5 + overhang
    # Build pitched roof prism in bmesh
    bm = bmesh.new()
    thick = 0.24
    # Front (-Y) and Back (+Y) roof chevron profiles
    prof = [
        (-hw, base_z - 0.12),
        (0.0, base_z + ridge_h),
        (hw, base_z - 0.12),
        (hw - 0.12, base_z - 0.12 - thick),
        (0.0, base_z + ridge_h - thick * 1.15),
        (-hw + 0.12, base_z - 0.12 - thick),
    ]
    v_front = [bm.verts.new((px, -hd, pz)) for px, pz in prof]
    v_back = [bm.verts.new((px, hd, pz)) for px, pz in prof]
    n = len(prof)
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((v_front[i], v_front[ni], v_back[ni], v_back[i]))
    bm.faces.new(v_front[::-1])
    bm.faces.new(v_back)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    parts.append(create_mesh_obj("RoofShell", bm, mat=mat_roof, smooth=False))

    # Gable triangles filling front and back under roof
    bm_g = bmesh.new()
    ghw = width * 0.5
    ghd = depth * 0.5
    f_tri = [bm_g.verts.new((-ghw, -ghd, base_z - 0.05)), bm_g.verts.new((ghw, -ghd, base_z - 0.05)), bm_g.verts.new((0, -ghd, base_z + ridge_h - 0.12))]
    b_tri = [bm_g.verts.new((-ghw, ghd, base_z - 0.05)), bm_g.verts.new((ghw, ghd, base_z - 0.05)), bm_g.verts.new((0, ghd, base_z + ridge_h - 0.12))]
    bm_g.faces.new(f_tri[::-1])
    bm_g.faces.new(b_tri)
    for i in range(3):
        ni = (i + 1) % 3
        bm_g.faces.new((f_tri[i], f_tri[ni], b_tri[ni], b_tri[i]))
    bmesh.ops.recalc_face_normals(bm_g, faces=bm_g.faces)
    parts.append(create_mesh_obj("RoofGable", bm_g, mat=mat_trim, smooth=False))

    # Ridge cap beam
    parts.append(create_box("RidgeCap", (0.28, depth + overhang * 2.0 + 0.1, 0.22), (0, 0, base_z + ridge_h + 0.04), mat=mat_roof, bevel=0.04))


def add_window(parts, loc, rot_z, pal, w=0.82, h=0.92, with_flowerbox=True):
    """Build a charming recessed glowing cottage window with wooden frame, mullions, and optional flowerbox."""
    # Helper to rotate local offset around Z
    cz, sz = math.cos(rot_z), math.sin(rot_z)

    def xform(lx, ly, lz):
        return (loc[0] + lx * cz - ly * sz, loc[1] + lx * sz + ly * cz, loc[2] + lz)

    parts.append(create_box("WinFrame", (w + 0.16, 0.14, h + 0.16), xform(0, 0, 0), (0, 0, rot_z), mat=pal["wood_beam"], bevel=0.015))
    parts.append(create_box("WinPane", (w, 0.16, h), xform(0, 0.01, 0), (0, 0, rot_z), mat=pal["window_glow"]))
    # Mullion crossbars
    parts.append(create_box("MulV", (0.07, 0.19, h), xform(0, 0.02, 0), (0, 0, rot_z), mat=pal["white"]))
    parts.append(create_box("MulH", (w, 0.19, 0.07), xform(0, 0.02, 0), (0, 0, rot_z), mat=pal["white"]))
    # Sill
    parts.append(create_box("WinSill", (w + 0.24, 0.22, 0.09), xform(0, 0.05, -h * 0.5 - 0.06), (0, 0, rot_z), mat=pal["wood"], bevel=0.015))
    if with_flowerbox:
        parts.append(create_box("FBox", (w + 0.06, 0.22, 0.18), xform(0, 0.12, -h * 0.5 - 0.16), (0, 0, rot_z), mat=pal["wood_dark"], bevel=0.015))
        for fx in (-0.22, 0.0, 0.22):
            parts.append(create_uv_sphere("FLeaf", 0.11, 10, 8, (1.1, 0.85, 0.75), xform(fx, 0.15, -h * 0.5 - 0.04), mat=pal["leaf1"]))
            parts.append(create_uv_sphere("FBloom", 0.065, 8, 6, (1, 1, 0.8), xform(fx, 0.18, -h * 0.5 + 0.03), mat=pal["flower_pink"]))


def build_tree_apple(pal):
    parts = []
    # Chunky slightly tapered trunk + root flare + 2 branches
    parts.append(create_cylinder("Trunk", 0.44, 0.28, 2.35, 14, (0, 0, 1.15), mat=pal["trunk"]))
    parts.append(create_cylinder("RootFlare", 0.62, 0.42, 0.45, 12, (0, 0, 0.22), mat=pal["trunk"]))
    parts.append(create_cylinder("BranchL", 0.18, 0.11, 1.1, 10, (-0.36, 0.1, 2.15), (0, math.radians(-38), 0), mat=pal["trunk"]))
    parts.append(create_cylinder("BranchR", 0.16, 0.10, 1.0, 10, (0.34, -0.15, 2.2), (0, math.radians(35), 0), mat=pal["trunk"]))
    # Lush puffed layered storybook canopy
    puffs = [
        ((0.0, 0.0, 3.25), 1.48, pal["leaf1"]),
        ((0.92, 0.42, 2.85), 1.02, pal["leaf2"]),
        ((-0.95, 0.35, 2.95), 1.08, pal["leaf3"]),
        ((0.35, -0.92, 2.85), 1.05, pal["leaf1"]),
        ((-0.55, -0.82, 2.75), 0.96, pal["leaf2"]),
        ((0.0, 0.85, 3.05), 0.98, pal["leaf2"]),
        ((0.1, 0.05, 4.15), 1.02, pal["leaf2"]),
    ]
    for i, (loc, rad, m) in enumerate(puffs):
        parts.append(create_uv_sphere(f"Canopy{i}", rad, 20, 14, (1.05, 1.05, 0.88), loc, mat=m))
    # Shiny red apples visibly popping out around the lush foliage!
    apples = [
        (1.62, 0.62, 2.72), (-1.58, 0.50, 2.86), (0.50, -1.62, 2.75),
        (-0.42, 1.54, 2.98), (1.02, -1.02, 3.35), (-0.98, -1.16, 2.62),
        (0.75, 1.18, 3.55), (-0.75, -0.20, 4.05),
    ]
    for ai, aloc in enumerate(apples):
        parts.append(create_uv_sphere(f"TreeApple{ai}", 0.21, 14, 10, (1, 1, 0.95), aloc, mat=pal["apple"]))
    return join_and_ground(parts, "tree_apple")


def build_tree_pine(pal):
    parts = []
    parts.append(create_cylinder("Trunk", 0.34, 0.24, 1.4, 12, (0, 0, 0.70), mat=pal["trunk"]))
    tiers = [
        (1.75, 1.65, 0.48, 1.75, pal["pine1"]),
        (2.85, 1.32, 0.36, 1.60, pal["pine2"]),
        (3.85, 0.96, 0.22, 1.45, pal["pine1"]),
        (4.70, 0.58, 0.03, 1.15, pal["pine2"]),
    ]
    for i, (z, r1, r2, h, m) in enumerate(tiers):
        parts.append(create_cylinder(f"Frond{i}", r1, r2, h, 10, (0, 0, z), (0, 0, i * 0.32), mat=m, smooth=False))
    return join_and_ground(parts, "tree_pine")


def build_market_stall(pal):
    parts = []
    # Wooden counter & base
    parts.append(create_box("CounterBase", (2.8, 1.35, 0.95), (0, 0, 0.475), mat=pal["wood"], bevel=0.03))
    parts.append(create_box("CounterTop", (3.02, 1.55, 0.12), (0, 0, 0.98), mat=pal["wood_beam"], bevel=0.025))
    # Four corner support posts
    for sx in (-1.32, 1.32):
        for sy in (-0.58, 0.58):
            h = 2.65 if sy < 0 else 2.28
            parts.append(create_box(f"Post_{sx}_{sy}", (0.14, 0.14, h), (sx, sy, h * 0.5), mat=pal["wood_dark"], bevel=0.02))
    # Striped red & white sloped awning canopy (7 alternating strips!)
    n_stripes = 7
    sw = 3.22 / n_stripes
    for i in range(n_stripes):
        sx = -1.61 + sw * (i + 0.5)
        m = pal["red"] if i % 2 == 0 else pal["white"]
        parts.append(create_box(f"Awning_{i}", (sw + 0.01, 1.95, 0.12), (sx, 0.05, 2.52), (math.radians(-16), 0, 0), mat=m, bevel=0.02))
        # Cute front scalloped flap
        parts.append(create_box(f"Flap_{i}", (sw + 0.01, 0.09, 0.28), (sx, 0.96, 2.15), mat=m, bevel=0.02))
    # Fruit crates & pumpkins on counter
    for cx, m_fruit in ((-0.82, pal["apple"]), (0.0, pal["orange"]), (0.82, pal["gold"])):
        parts.append(create_box(f"Box_{cx}", (0.70, 0.65, 0.24), (cx, 0.08, 1.15), mat=pal["wood_dark"], bevel=0.015))
        for fx in (-0.17, 0.0, 0.17):
            for fy in (-0.14, 0.14):
                parts.append(create_uv_sphere(f"F_{cx}_{fx}_{fy}", 0.12, 10, 8, (1, 1, 0.95), (cx + fx, 0.08 + fy, 1.30), mat=m_fruit))
    return join_and_ground(parts, "market_stall")


def build_village_car(pal):
    parts = []
    # Adorable chunky retro mint-green cartoon hatchback facing +Y!
    parts.append(create_box("Chassis", (1.82, 3.15, 0.72), (0, 0, 0.66), mat=pal["car_mint"], bevel=0.14))
    parts.append(create_box("Cabin", (1.56, 1.65, 0.74), (0, -0.18, 1.32), mat=pal["car_mint"], bevel=0.16))
    # Windshield & rear/side windows
    parts.append(create_box("Windshield", (1.36, 0.14, 0.52), (0, 0.62, 1.32), (math.radians(-14), 0, 0), mat=pal["window_glass"], bevel=0.03))
    parts.append(create_box("RearWin", (1.34, 0.14, 0.50), (0, -0.98, 1.32), (math.radians(12), 0, 0), mat=pal["window_glass"], bevel=0.03))
    parts.append(create_box("SideWin", (1.62, 1.24, 0.46), (0, -0.18, 1.33), mat=pal["window_glass"], bevel=0.03))
    # Chrome bumpers & cute round headlights
    parts.append(create_box("BumpF", (1.86, 0.20, 0.18), (0, 1.58, 0.46), mat=pal["rim"], bevel=0.05))
    parts.append(create_box("BumpB", (1.86, 0.20, 0.18), (0, -1.58, 0.46), mat=pal["rim"], bevel=0.05))
    for sx in (-0.62, 0.62):
        parts.append(create_uv_sphere(f"HeadL_{sx}", 0.16, 14, 10, (1, 0.55, 1), (sx, 1.56, 0.78), mat=pal["window_glow"]))
        parts.append(create_uv_sphere(f"TailL_{sx}", 0.13, 12, 8, (1, 0.5, 1), (sx, -1.56, 0.78), mat=pal["red"]))
    # Cute luggage roof rack with suitcase!
    parts.append(create_box("Rack", (1.22, 1.05, 0.08), (0, -0.22, 1.72), mat=pal["wood_beam"], bevel=0.02))
    parts.append(create_box("Suitcase", (0.76, 0.52, 0.32), (0, -0.22, 1.90), mat=pal["orange"], bevel=0.05))
    # 4 chunky wheels with hubcaps
    for sx in (-0.90, 0.90):
        for sy in (-0.98, 0.98):
            parts.append(create_cylinder(f"Tire_{sx}_{sy}", 0.40, 0.40, 0.28, 20, (sx, sy, 0.40), (0, math.radians(90), 0), mat=pal["tire"]))
            parts.append(create_cylinder(f"Rim_{sx}_{sy}", 0.22, 0.22, 0.31, 14, (sx, sy, 0.40), (0, math.radians(90), 0), mat=pal["rim"]))
    return join_and_ground(parts, "village_car")


def build_tractor(pal):
    parts = []
    # Chunky red farm tractor facing +Y
    parts.append(create_box("EngineHood", (1.10, 1.75, 0.88), (0, 0.48, 1.04), mat=pal["tractor_red"], bevel=0.10))
    parts.append(create_box("Grille", (0.86, 0.10, 0.62), (0, 1.36, 1.04), mat=pal["gold"], bevel=0.02))
    parts.append(create_cylinder("Exhaust", 0.08, 0.09, 0.95, 12, (0.36, 0.95, 1.78), mat=pal["dark"]))
    # Cab & roof
    parts.append(create_box("CabBase", (1.35, 1.25, 0.68), (0, -0.78, 1.02), mat=pal["tractor_red"], bevel=0.08))
    for sx in (-0.58, 0.58):
        for sy in (-1.30, -0.26):
            parts.append(create_box(f"CabP_{sx}_{sy}", (0.10, 0.10, 1.15), (sx, sy, 1.88), mat=pal["dark"], bevel=0.02))
    parts.append(create_box("CabRoof", (1.55, 1.48, 0.16), (0, -0.78, 2.50), mat=pal["white"], bevel=0.04))
    # Big rear tractor tires & smaller front tires!
    for sx in (-0.88, 0.88):
        parts.append(create_cylinder(f"BigTire_{sx}", 0.72, 0.72, 0.42, 22, (sx, -0.78, 0.72), (0, math.radians(90), 0), mat=pal["tire"]))
        parts.append(create_cylinder(f"BigRim_{sx}", 0.38, 0.38, 0.46, 14, (sx, -0.78, 0.72), (0, math.radians(90), 0), mat=pal["gold"]))
    for sx in (-0.72, 0.72):
        parts.append(create_cylinder(f"SmTire_{sx}", 0.42, 0.42, 0.28, 18, (sx, 0.95, 0.42), (0, math.radians(90), 0), mat=pal["tire"]))
        parts.append(create_cylinder(f"SmRim_{sx}", 0.22, 0.22, 0.31, 12, (sx, 0.95, 0.42), (0, math.radians(90), 0), mat=pal["gold"]))
    for sx in (-0.42, 0.42):
        parts.append(create_uv_sphere(f"Lamp_{sx}", 0.13, 12, 8, (1, 0.6, 1), (sx, 1.38, 1.15), mat=pal["window_glow"]))
    return join_and_ground(parts, "tractor")


def build_shed(pal):
    parts = []
    parts.append(create_box("Walls", (2.6, 2.3, 2.2), (0, 0, 1.1), mat=pal["wood"], bevel=0.04))
    parts.append(create_box("Door", (0.95, 0.14, 1.75), (0, 1.14, 0.88), mat=pal["wood_dark"], bevel=0.02))
    parts.append(create_uv_sphere("Knob", 0.06, 10, 8, (1, 1, 1), (0.34, 1.24, 0.92), mat=pal["gold"]))
    add_window(parts, (1.30, 0.0, 1.35), math.radians(-90), pal, w=0.65, h=0.65, with_flowerbox=False)
    # Slanted overhanging shed roof
    parts.append(create_box("Roof", (3.15, 2.85, 0.20), (0, 0, 2.38), (math.radians(-12), 0, 0), mat=pal["roof_slate"], bevel=0.03))
    return join_and_ground(parts, "shed")


def build_fountain(pal):
    parts = []
    # Ornate octagonal tiered village plaza fountain
    parts.append(create_cylinder("StepBase", 2.95, 2.80, 0.24, 12, (0, 0, 0.12), mat=pal["stone_dark"], smooth=False))
    parts.append(create_cylinder("BasinWall", 2.55, 2.45, 0.72, 12, (0, 0, 0.56), mat=pal["stone"], smooth=False))
    parts.append(create_cylinder("BasinRim", 2.66, 2.66, 0.16, 12, (0, 0, 0.95), mat=pal["stone_dark"], smooth=False))
    parts.append(create_cylinder("WaterLow", 2.25, 2.25, 0.08, 24, (0, 0, 0.84), mat=pal["water"]))
    # Central column + upper bowl + finial spout
    parts.append(create_cylinder("Pillar1", 0.55, 0.42, 1.45, 16, (0, 0, 1.55), mat=pal["stone"]))
    parts.append(create_cylinder("BowlMid", 0.65, 1.25, 0.42, 18, (0, 0, 2.25), mat=pal["stone_dark"]))
    parts.append(create_cylinder("WaterMid", 1.12, 1.12, 0.06, 20, (0, 0, 2.45), mat=pal["water"]))
    parts.append(create_cylinder("Pillar2", 0.30, 0.20, 0.95, 14, (0, 0, 2.85), mat=pal["stone"]))
    parts.append(create_uv_sphere("SpoutFinial", 0.34, 16, 12, (1, 1, 1.2), (0, 0, 3.45), mat=pal["water"]))
    return join_and_ground(parts, "fountain")


def build_cottage_red(pal):
    parts = []
    w, d, h = 4.8, 4.2, 3.2
    # Stone foundation plinth
    parts.append(create_box("Plinth", (w + 0.25, d + 0.25, 0.55), (0, 0, 0.275), mat=pal["stone_dark"], bevel=0.04))
    # Warm cream plaster walls
    parts.append(create_box("Walls", (w, d, h), (0, 0, 0.50 + h * 0.5), mat=pal["plaster_cream"], bevel=0.04))
    # Half-timber corner & horizontal beams
    for sx in (-w * 0.5, w * 0.5):
        for sy in (-d * 0.5, d * 0.5):
            parts.append(create_box(f"BeamV_{sx}_{sy}", (0.24, 0.24, h + 0.05), (sx, sy, 0.50 + h * 0.5), mat=pal["wood_beam"], bevel=0.02))
    parts.append(create_box("BeamMid", (w + 0.14, d + 0.14, 0.20), (0, 0, 2.25), mat=pal["wood_beam"], bevel=0.02))
    # Pitched terracotta roof
    add_pitched_roof(parts, w, d, 0.50 + h, 2.55, 0.55, pal["roof_terracotta"], pal["plaster_cream"])
    # Cozy brick chimney with stone cap
    parts.append(create_box("Chimney", (0.78, 0.78, 2.15), (1.35, -0.75, 4.95), mat=pal["brick"], bevel=0.03))
    parts.append(create_box("ChimCap", (0.96, 0.96, 0.20), (1.35, -0.75, 6.08), mat=pal["stone"], bevel=0.03))
    # Front arched-feel wooden door + porch step (+Y front!)
    parts.append(create_box("DoorFrame", (1.28, 0.20, 2.08), (0.0, d * 0.5 + 0.04, 1.52), mat=pal["wood_dark"], bevel=0.03))
    parts.append(create_box("Door", (1.06, 0.18, 1.92), (0.0, d * 0.5 + 0.08, 1.46), mat=pal["wood"], bevel=0.025))
    parts.append(create_uv_sphere("DoorKnob", 0.075, 12, 8, (1, 1, 1), (0.36, d * 0.5 + 0.20, 1.42), mat=pal["gold"]))
    parts.append(create_box("Step", (1.55, 0.65, 0.26), (0.0, d * 0.5 + 0.30, 0.13), mat=pal["stone"], bevel=0.03))
    # Warm glowing windows with flowerboxes on ALL 4 sides so cottages look gorgeous 360°!
    add_window(parts, (-1.45, d * 0.5 + 0.02, 2.05), 0.0, pal)
    add_window(parts, (1.45, d * 0.5 + 0.02, 2.05), 0.0, pal)
    add_window(parts, (-1.20, -d * 0.5 - 0.02, 2.05), math.radians(180), pal)
    add_window(parts, (1.20, -d * 0.5 - 0.02, 2.05), math.radians(180), pal)
    add_window(parts, (w * 0.5 + 0.02, 0.0, 2.10), math.radians(-90), pal)
    add_window(parts, (-w * 0.5 - 0.02, 0.0, 2.10), math.radians(90), pal)
    return join_and_ground(parts, "cottage_red")


def build_cottage_blue(pal):
    parts = []
    w, d, h = 4.6, 4.6, 3.3
    parts.append(create_box("Plinth", (w + 0.22, d + 0.22, 0.50), (0, 0, 0.25), mat=pal["stone"], bevel=0.04))
    parts.append(create_box("Walls", (w, d, h), (0, 0, 0.48 + h * 0.5), mat=pal["plaster_peach"], bevel=0.04))
    for sx in (-w * 0.5, w * 0.5):
        for sy in (-d * 0.5, d * 0.5):
            parts.append(create_box(f"Post_{sx}_{sy}", (0.22, 0.22, h), (sx, sy, 0.48 + h * 0.5), mat=pal["white"], bevel=0.02))
    add_pitched_roof(parts, w, d, 0.48 + h, 2.75, 0.58, pal["roof_blue"], pal["plaster_peach"])
    # Little front porch canopy over door (+Y)
    parts.append(create_box("Door", (1.08, 0.18, 1.95), (-0.75, d * 0.5 + 0.06, 1.46), mat=pal["roof_blue"], bevel=0.025))
    parts.append(create_uv_sphere("Knob", 0.075, 10, 8, (1, 1, 1), (-0.36, d * 0.5 + 0.18, 1.40), mat=pal["gold"]))
    parts.append(create_box("PorchRoof", (1.75, 0.95, 0.16), (-0.75, d * 0.5 + 0.48, 2.62), (math.radians(-18), 0, 0), mat=pal["roof_blue"], bevel=0.03))
    for px in (-1.45, -0.05):
        parts.append(create_box(f"PorchP_{px}", (0.14, 0.14, 2.40), (px, d * 0.5 + 0.82, 1.25), mat=pal["white"], bevel=0.02))
    # Chimney
    parts.append(create_box("Chimney", (0.72, 0.72, 2.2), (-1.2, -0.9, 5.15), mat=pal["stone_dark"], bevel=0.03))
    # Glowing windows on all 4 sides + gable attic circular windows!
    add_window(parts, (1.15, d * 0.5 + 0.02, 2.02), 0.0, pal)
    add_window(parts, (-1.05, -d * 0.5 - 0.02, 2.02), math.radians(180), pal)
    add_window(parts, (1.05, -d * 0.5 - 0.02, 2.02), math.radians(180), pal)
    add_window(parts, (w * 0.5 + 0.02, 0.2, 2.05), math.radians(-90), pal)
    add_window(parts, (-w * 0.5 - 0.02, 0.2, 2.05), math.radians(90), pal)
    for sy_attic in (d * 0.5 + 0.04, -d * 0.5 - 0.04):
        parts.append(create_cylinder(f"AtticWin_{sy_attic}", 0.48, 0.48, 0.16, 18, (0, sy_attic, 4.78), (math.radians(90), 0, 0), mat=pal["white"]))
        parts.append(create_cylinder(f"AtticGlass_{sy_attic}", 0.36, 0.36, 0.20, 18, (0, sy_attic, 4.78), (math.radians(90), 0, 0), mat=pal["window_glow"]))
    return join_and_ground(parts, "cottage_blue")


def build_bakery(pal):
    parts = []
    w, d, h = 5.6, 4.5, 3.6
    parts.append(create_box("Plinth", (w + 0.25, d + 0.25, 0.48), (0, 0, 0.24), mat=pal["brick"], bevel=0.04))
    parts.append(create_box("Walls", (w, d, h), (0, 0, 0.46 + h * 0.5), mat=pal["plaster_yellow"], bevel=0.04))
    add_pitched_roof(parts, w, d, 0.46 + h, 2.65, 0.55, pal["roof_teal"], pal["plaster_yellow"])
    # Striped red/cream bakery storefront awning (+Y front)
    n_s = 7
    sw = 4.6 / n_s
    for i in range(n_s):
        sx = -2.3 + sw * (i + 0.5)
        m = pal["red"] if i % 2 == 0 else pal["white"]
        parts.append(create_box(f"Aw_{i}", (sw + 0.01, 1.25, 0.14), (sx, d * 0.5 + 0.58, 2.75), (math.radians(-22), 0, 0), mat=m, bevel=0.02))
    # Shop door & big display window
    parts.append(create_box("Door", (1.12, 0.18, 2.10), (-1.45, d * 0.5 + 0.05, 1.52), mat=pal["wood_dark"], bevel=0.025))
    parts.append(create_box("ShopWinFrame", (2.35, 0.18, 1.48), (0.85, d * 0.5 + 0.04, 1.65), mat=pal["wood_beam"], bevel=0.02))
    parts.append(create_box("ShopWinGlass", (2.10, 0.21, 1.25), (0.85, d * 0.5 + 0.06, 1.65), mat=pal["window_glow"]))
    # Cute hanging golden croissant/loaf bakery sign above awning!
    parts.append(create_box("SignBoard", (2.25, 0.16, 0.62), (0, d * 0.5 + 0.12, 3.48), mat=pal["wood_dark"], bevel=0.03))
    parts.append(create_uv_sphere("BreadEmblem", 0.34, 16, 12, (1.55, 0.55, 0.72), (0, d * 0.5 + 0.24, 3.48), mat=pal["orange"]))
    # Brick baking chimney + windows on sides & rear
    parts.append(create_box("BakeChimney", (0.92, 0.92, 2.4), (-1.75, -0.8, 5.4), mat=pal["brick"], bevel=0.04))
    add_window(parts, (w * 0.5 + 0.02, 0.0, 2.25), math.radians(-90), pal)
    add_window(parts, (-w * 0.5 - 0.02, 0.0, 2.25), math.radians(90), pal)
    add_window(parts, (-1.25, -d * 0.5 - 0.02, 2.25), math.radians(180), pal)
    add_window(parts, (1.25, -d * 0.5 - 0.02, 2.25), math.radians(180), pal)
    return join_and_ground(parts, "bakery")


def build_windmill_and_blades(pal):
    """Build iconic Dutch Windmill tower + separate rotating sails (centered at hub!)"""
    parts = []
    # Stone octagonal base
    parts.append(create_cylinder("Base", 2.75, 2.45, 2.2, 8, (0, 0, 1.1), mat=pal["brick"], smooth=False))
    # Wooden gallery balcony deck + top handrail ring around middle (classic Dutch stellingmolen!)
    parts.append(create_cylinder("Deck", 3.15, 3.15, 0.22, 8, (0, 0, 2.25), mat=pal["wood"], smooth=False))
    for i in range(8):
        a = i * math.pi / 4.0 + math.pi / 8.0
        a2 = (i + 1) * math.pi / 4.0 + math.pi / 8.0
        parts.append(create_box(f"RailP_{i}", (0.12, 0.12, 0.78), (math.cos(a) * 2.95, math.sin(a) * 2.95, 2.72), mat=pal["white"], bevel=0.02))
        mx = (math.cos(a) + math.cos(a2)) * 0.5 * 2.95
        my = (math.sin(a) + math.sin(a2)) * 0.5 * 2.95
        edge_ang = math.atan2(math.sin(a2) - math.sin(a), math.cos(a2) - math.cos(a))
        parts.append(create_box(f"RailBar_{i}", (2.35, 0.10, 0.10), (mx, my, 3.08), (0, 0, edge_ang), mat=pal["white"], bevel=0.015))
    # Upper tapered wooden/plaster tower
    parts.append(create_cylinder("Tower", 2.25, 1.52, 4.4, 8, (0, 0, 4.5), mat=pal["plaster_cream"], smooth=False))
    # Cleanly seated wooden cap collar + smooth rounded slate cap dome (zero seam clipping!)
    parts.append(create_cylinder("CapRim", 1.84, 1.78, 0.28, 16, (0, 0, 6.66), mat=pal["wood_dark"]))
    parts.append(create_uv_sphere("CapDome", 1.72, 24, 16, (1.0, 1.04, 0.85), (0, 0, 6.96), mat=pal["roof_slate"]))
    # Front hub axle sticking out along +Y at z = 6.95
    parts.append(create_cylinder("HubAxle", 0.34, 0.28, 1.05, 14, (0, 1.65, 6.95), (math.radians(90), 0, 0), mat=pal["wood_dark"]))
    # Door & cozy windows
    parts.append(create_box("Door", (1.10, 0.20, 1.95), (0, 2.52, 1.02), mat=pal["wood_dark"], bevel=0.03))
    add_window(parts, (0.0, 2.02, 4.35), 0.0, pal, w=0.75, h=0.85, with_flowerbox=False)
    add_window(parts, (1.92, 0.0, 4.35), math.radians(-90), pal, w=0.75, h=0.85, with_flowerbox=False)
    add_window(parts, (-1.92, 0.0, 4.35), math.radians(90), pal, w=0.75, h=0.85, with_flowerbox=False)

    tower = join_and_ground(parts, "windmill")

    # Separate rotating sails centered at (0, 0, 0) in X-Z plane (facing +Y)!
    sail_parts = []
    sail_parts.append(create_cylinder("SailHub", 0.42, 0.42, 0.45, 14, (0, 0, 0), (math.radians(90), 0, 0), mat=pal["wood_dark"]))
    for i in range(4):
        ang = i * math.pi * 0.5 + math.radians(20)
        ca, sa = math.cos(ang), math.sin(ang)
        # Main wooden spar beam
        sail_parts.append(create_box(f"Spar_{i}", (0.20, 0.18, 4.35), (sa * 2.15, 0.0, ca * 2.15), (0, ang, 0), mat=pal["wood_dark"], bevel=0.02))
        # Cream sail cloth offset slightly to trailing side of spar
        off_x = sa * 2.45 + ca * 0.42
        off_z = ca * 2.45 - sa * 0.42
        sail_parts.append(create_box(f"Cloth_{i}", (0.76, 0.08, 3.45), (off_x, 0.05, off_z), (0, ang, 0), mat=pal["sail_cloth"], bevel=0.015))
        # Lattice crossbars across sail
        for k in range(5):
            r = 1.05 + k * 0.72
            lx = sa * r + ca * 0.38
            lz = ca * r - sa * 0.38
            sail_parts.append(create_box(f"Lat_{i}_{k}", (0.88, 0.11, 0.09), (lx, 0.02, lz), (0, ang, 0), mat=pal["wood"]))
    blades = join_and_ground(sail_parts, "windmill_blades", center_xy=False, ground_z=False)
    return tower, blades


def build_clock_tower(pal):
    parts = []
    # Grand storybook village clock tower!
    parts.append(create_box("StoneBase", (3.6, 3.6, 2.4), (0, 0, 1.2), mat=pal["stone"], bevel=0.06))
    parts.append(create_box("MidTower", (3.1, 3.1, 4.4), (0, 0, 4.6), mat=pal["plaster_cream"], bevel=0.05))
    parts.append(create_box("Cornice", (3.55, 3.55, 0.36), (0, 0, 6.85), mat=pal["stone_dark"], bevel=0.04))
    # Steep 4-sided storybook spire roof + golden finial
    parts.append(create_cylinder("Spire", 2.55, 0.10, 3.6, 4, (0, 0, 8.80), (0, 0, math.radians(45)), mat=pal["roof_blue"], smooth=False))
    parts.append(create_cylinder("FinialRod", 0.06, 0.04, 1.1, 10, (0, 0, 10.95), mat=pal["gold"]))
    parts.append(create_uv_sphere("FinialBall", 0.24, 14, 10, (1, 1, 1), (0, 0, 11.45), mat=pal["gold"]))
    # Front arched doorway
    parts.append(create_box("TowerDoor", (1.35, 0.24, 2.05), (0, 1.80, 1.05), mat=pal["wood_dark"], bevel=0.03))
    # 4 bright round clock faces on all 4 sides!
    for side in range(4):
        ang = side * math.pi * 0.5
        nx, ny = math.sin(ang), math.cos(ang)
        cx, cy, cz = nx * 1.60, ny * 1.60, 5.45
        parts.append(create_cylinder(f"ClockRim_{side}", 0.92, 0.92, 0.14, 24, (cx, cy, cz), (math.radians(90), 0, -ang), mat=pal["gold"]))
        parts.append(create_cylinder(f"ClockFace_{side}", 0.78, 0.78, 0.18, 24, (cx, cy, cz), (math.radians(90), 0, -ang), mat=pal["clock_face"]))
        # Hour & minute hands
        parts.append(create_box(f"HandH_{side}", (0.10, 0.24, 0.44), (nx * 1.64 + ny * 0.08, ny * 1.64 - nx * 0.08, cz + 0.18), (0, 0, -ang), mat=pal["dark"]))
        parts.append(create_box(f"HandM_{side}", (0.52, 0.24, 0.09), (nx * 1.64 + ny * 0.18, ny * 1.64 - nx * 0.18, cz + 0.02), (0, 0, -ang), mat=pal["dark"]))
    return join_and_ground(parts, "clock_tower")


def build_cloud(pal):
    parts = []
    puffs = [
        ((0.0, 0.0, 0.75), 1.45),
        ((1.25, 0.15, 0.55), 1.08),
        ((-1.25, -0.10, 0.58), 1.12),
        ((0.55, 0.75, 0.62), 0.96),
        ((-0.55, -0.68, 0.60), 0.95),
        ((2.15, 0.0, 0.40), 0.78),
        ((-2.15, 0.1, 0.42), 0.80),
    ]
    for i, (loc, r) in enumerate(puffs):
        parts.append(create_uv_sphere(f"CloudP_{i}", r, 16, 12, (1.15, 1.0, 0.72), loc, mat=pal["cloud"]))
    return join_and_ground(parts, "cloud")


def main():
    reset_scene()
    pal = make_palette()

    tower, blades = build_windmill_and_blades(pal)
    export_glb(tower, os.path.join(MODELS_DIR, "windmill.glb"))
    export_glb(blades, os.path.join(MODELS_DIR, "windmill_blades.glb"))

    builders = [
        ("tree_apple", build_tree_apple),
        ("tree_pine", build_tree_pine),
        ("market_stall", build_market_stall),
        ("village_car", build_village_car),
        ("tractor", build_tractor),
        ("shed", build_shed),
        ("fountain", build_fountain),
        ("cottage_red", build_cottage_red),
        ("cottage_blue", build_cottage_blue),
        ("bakery", build_bakery),
        ("clock_tower", build_clock_tower),
        ("cloud", build_cloud),
    ]

    created = [tower]
    # Position blades on windmill hub in the .blend preview showcase!
    blades.parent = tower
    blades.location = (0.0, 2.25, 6.95)

    for name, fn in builders:
        obj = fn(pal)
        export_glb(obj, os.path.join(MODELS_DIR, f"{name}.glb"))
        created.append(obj)

    # Arrange in showcase grid for visual check
    cols = 4
    spacing = 8.2
    for idx, obj in enumerate(created):
        col = idx % cols
        row = idx // cols
        obj.location = ((col - (cols - 1) * 0.5) * spacing, -(row - 1.5) * spacing, 0.0)

    blend_path = os.path.join(BLENDER_DIR, "village_buildings_large.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    print(f"[BLEND] Saved {blend_path}")

    render_preview(created, "showcase_buildings_large.png", cam_dir=(0.35, -1.85, 0.92), distance_mult=0.92, res=(1024, 680))


if __name__ == "__main__":
    main()
