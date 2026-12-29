"""Build extra high-charm storybook village 3D assets in Blender 5.3:
  - star_projectile.glb (chunky glossy 5-pointed Kirby star for Spit!)
  - bunting_arch.glb (festive colorful pennant archway!)
  - picnic_table.glb (wooden picnic table with red-white checkered cloth & berry pie!)
  - duck.glb (adorable pond duck!)
  - pond_pier.glb (wooden fishing dock for the duck pond!)
  - rock_mossy.glb (stylized mossy boulder with tiny wildflowers!)
  - flower_cart.glb (wheeled village flower stall bursting with tulips!)
  - butterfly.glb (animated left/right wing 3D meadow butterfly!)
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
        "gold": make_material("E_Gold", "#FFD633", roughness=0.16, metallic=0.25, emission_hex="#FFC414", emission_strength=0.65),
        "wood": make_material("E_Wood", "#A86C3A", roughness=0.72),
        "wood_light": make_material("E_WoodLight", "#CC945C", roughness=0.68),
        "wood_dark": make_material("E_WoodDark", "#6B4020", roughness=0.78),
        "red": make_material("E_Red", "#F0434E", roughness=0.38),
        "yellow": make_material("E_Yellow", "#FFD84D", roughness=0.35),
        "blue": make_material("E_Blue", "#359EFF", roughness=0.35),
        "pink": make_material("E_Pink", "#FF6FA8", roughness=0.36),
        "purple": make_material("E_Purple", "#A86BFF", roughness=0.36),
        "white": make_material("E_White", "#FCFBF7", roughness=0.45),
        "orange": make_material("E_Orange", "#FF931E", roughness=0.32),
        "duck_yellow": make_material("E_DuckYellow", "#FFE047", roughness=0.30),
        "black": make_material("E_Black", "#161B26", roughness=0.14),
        "stone": make_material("E_Stone", "#8B93A0", roughness=0.84),
        "moss": make_material("E_Moss", "#4CC443", roughness=0.62),
        "leaf": make_material("E_Leaf", "#39A83B", roughness=0.55),
        "pie_crust": make_material("E_Crust", "#DE9C4E", roughness=0.68),
        "pie_fill": make_material("E_BerryFill", "#C92A54", roughness=0.35),
        "rope": make_material("E_Rope", "#D6B785", roughness=0.85),
        "wing_gold": make_material("E_WingGold", "#FFBE2E", roughness=0.25, emission_hex="#FFAE1A", emission_strength=0.35),
        "wing_tip": make_material("E_WingTip", "#FF5C93", roughness=0.28, emission_hex="#FF5C93", emission_strength=0.28),
    }


def build_star_projectile(pal):
    """Chunky puffy 5-pointed glossy Kirby Star centered at origin!"""
    bm = bmesh.new()
    outer_r = 0.52
    inner_r = 0.24
    thick = 0.20

    # Front & back central apexes
    v_front = bm.verts.new((0.0, thick, 0.0))
    v_back = bm.verts.new((0.0, -thick, 0.0))

    ring = []
    for i in range(10):
        ang = math.pi * 0.5 + i * math.pi / 5.0
        r = outer_r if i % 2 == 0 else inner_r
        ring.append(bm.verts.new((math.cos(ang) * r, 0.0, math.sin(ang) * r)))

    for i in range(10):
        ni = (i + 1) % 10
        bm.faces.new((v_front, ring[i], ring[ni]))
        bm.faces.new((v_back, ring[ni], ring[i]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = create_mesh_obj("star_projectile", bm, mat=pal["gold"], smooth=True)
    # Add Subsurf so the star is adorably puffy & rounded like Kirby's Warp Star!
    mod = obj.modifiers.new("Subsurf", type="SUBSURF")
    mod.levels = 2
    mod.render_levels = 2
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


def build_bunting_arch(pal):
    """Festive village wooden poles with curved string of colorful bunting pennants!"""
    parts = []
    span = 4.6
    # Two wooden lantern-topped poles
    for sx in (-span * 0.5, span * 0.5):
        parts.append(create_cylinder(f"Pole_{sx}", 0.13, 0.10, 3.6, 12, (sx, 0, 1.8), mat=pal["wood_dark"]))
        parts.append(create_uv_sphere(f"TopBall_{sx}", 0.18, 12, 10, (1, 1, 1), (sx, 0, 3.68), mat=pal["yellow"]))
    # Sagging rope + 9 triangular festive pennants!
    flag_mats = [pal["red"], pal["yellow"], pal["blue"], pal["pink"], pal["purple"]]
    n_flags = 9
    for i in range(n_flags):
        t = (i + 0.5) / n_flags
        x = -span * 0.46 + t * (span * 0.92)
        sag = -0.62 * math.sin(t * math.pi)
        z = 3.45 + sag
        # Rope segment
        parts.append(create_box(f"Rope_{i}", (span / n_flags + 0.08, 0.04, 0.04), (x, 0, z), mat=pal["rope"]))
        # Hanging triangular flag
        bm = bmesh.new()
        fw = 0.21
        fh = 0.42
        v0 = bm.verts.new((-fw, -0.02, 0.0))
        v1 = bm.verts.new((fw, -0.02, 0.0))
        v2 = bm.verts.new((0.0, -0.02, -fh))
        v3 = bm.verts.new((-fw, 0.02, 0.0))
        v4 = bm.verts.new((fw, 0.02, 0.0))
        v5 = bm.verts.new((0.0, 0.02, -fh))
        bm.faces.new((v0, v1, v2))
        bm.faces.new((v4, v3, v5))
        bm.faces.new((v0, v3, v4, v1))
        bm.faces.new((v1, v4, v5, v2))
        bm.faces.new((v2, v5, v3, v0))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        fobj = create_mesh_obj(f"Flag_{i}", bm, mat=flag_mats[i % len(flag_mats)], smooth=False)
        fobj.location = (x, 0.0, z)
        parts.append(fobj)
    return join_and_ground(parts, "bunting_arch")


def build_picnic_table(pal):
    parts = []
    # Table top + benches
    parts.append(create_box("Top", (2.15, 1.02, 0.11), (0, 0, 0.80), mat=pal["wood_light"], bevel=0.02))
    for sy in (-0.82, 0.82):
        parts.append(create_box(f"Bench_{sy}", (2.15, 0.34, 0.09), (0, sy, 0.44), mat=pal["wood_light"], bevel=0.02))
    # A-frame legs
    for sx in (-0.75, 0.75):
        parts.append(create_box(f"Leg1_{sx}", (0.11, 1.85, 0.11), (sx, 0, 0.36), mat=pal["wood_dark"], bevel=0.015))
        parts.append(create_box(f"LegA_{sx}", (0.10, 0.12, 0.92), (sx, -0.34, 0.41), (math.radians(22), 0, 0), mat=pal["wood"], bevel=0.015))
        parts.append(create_box(f"LegB_{sx}", (0.10, 0.12, 0.92), (sx, 0.34, 0.41), (math.radians(-22), 0, 0), mat=pal["wood"], bevel=0.015))
    # Cute red & white striped tablecloth runner + fresh berry pie!
    for i in range(5):
        sx = -0.36 + i * 0.18
        m = pal["red"] if i % 2 == 0 else pal["white"]
        parts.append(create_box(f"Cloth_{i}", (0.185, 1.12, 0.03), (sx, 0, 0.865), mat=m))
    parts.append(create_cylinder("PieCrust", 0.25, 0.28, 0.10, 18, (0.0, 0.02, 0.92), mat=pal["pie_crust"]))
    parts.append(create_cylinder("PieFill", 0.22, 0.22, 0.04, 16, (0.0, 0.02, 0.96), mat=pal["pie_fill"]))
    return join_and_ground(parts, "picnic_table")


def build_duck(pal):
    """Adorable plump storybook pond duck facing +Y!"""
    parts = []
    parts.append(create_uv_sphere("Body", 0.26, 22, 16, (0.95, 1.32, 0.82), (0, 0, 0.22), mat=pal["duck_yellow"]))
    parts.append(create_uv_sphere("Head", 0.16, 20, 14, (1.0, 1.0, 1.0), (0, 0.25, 0.44), mat=pal["duck_yellow"]))
    parts.append(create_uv_sphere("Tail", 0.11, 14, 10, (0.7, 1.2, 0.9), (0, -0.32, 0.32), (math.radians(-35), 0, 0), mat=pal["duck_yellow"]))
    for sgn in (-1, 1):
        parts.append(create_uv_sphere(f"Wing_{sgn}", 0.13, 16, 12, (0.45, 1.25, 0.72), (sgn * 0.24, -0.02, 0.24), mat=pal["yellow"]))
        parts.append(create_uv_sphere(f"Eye_{sgn}", 0.028, 12, 8, (1, 1, 1), (sgn * 0.11, 0.36, 0.48), mat=pal["black"]))
    # Cute flat rounded orange duck bill
    parts.append(create_uv_sphere("Bill", 0.085, 16, 10, (1.0, 1.45, 0.48), (0, 0.43, 0.42), mat=pal["orange"]))
    return join_and_ground(parts, "duck")


def build_pond_pier(pal):
    """Cozy wooden jetty/pier with weathered planks & corner bollards!"""
    parts = []
    # Support beams
    for sx in (-0.82, 0.82):
        parts.append(create_box(f"Beam_{sx}", (0.14, 3.4, 0.14), (sx, 0, 0.62), mat=pal["wood_dark"], bevel=0.02))
    # 9 wooden planks across the pier
    for i in range(9):
        py = -1.52 + i * 0.38
        m = pal["wood_light"] if i % 2 == 0 else pal["wood"]
        parts.append(create_box(f"Plank_{i}", (2.15, 0.33, 0.09), (0, py, 0.72), mat=m, bevel=0.015))
    # 4 corner pilings sticking down into water + mooring posts rising above deck
    for sx in (-0.95, 0.95):
        for sy in (-1.45, 1.45):
            h = 1.45 if sy > 0 else 1.15
            parts.append(create_cylinder(f"Piling_{sx}_{sy}", 0.14, 0.12, h, 12, (sx, sy, h * 0.5), mat=pal["wood_dark"]))
    return join_and_ground(parts, "pond_pier")


def build_rock_mossy(pal):
    """Stylized faceted garden boulder with lush mossy top cap & cute tiny flower!"""
    parts = []
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.82)
    for v in bm.verts:
        n = 1.0 + 0.14 * math.sin(v.co.x * 4.2) * math.cos(v.co.y * 3.7)
        v.co.x *= 1.18 * n
        v.co.y *= 1.04 * n
        v.co.z *= 0.74 * n
        if v.co.z < -0.35:
            v.co.z = -0.35
    parts.append(create_mesh_obj("RockBody", bm, mat=pal["stone"], smooth=False))
    parts.append(create_uv_sphere("MossCap", 0.62, 16, 12, (1.15, 0.98, 0.36), (0.08, -0.05, 0.44), mat=pal["moss"]))
    parts.append(create_uv_sphere("MiniFlower", 0.09, 10, 8, (1, 1, 0.6), (0.28, 0.18, 0.62), mat=pal["pink"]))
    return join_and_ground(parts, "rock_mossy")


def build_flower_cart(pal):
    """Charming wooden village flower stand bursting with colorful tulips!"""
    parts = []
    parts.append(create_box("CartBase", (1.65, 1.05, 0.68), (0, 0, 0.62), mat=pal["wood"], bevel=0.03))
    parts.append(create_box("CartLip", (1.78, 1.18, 0.10), (0, 0, 0.96), mat=pal["wood_light"], bevel=0.02))
    # Two front wooden wheels + rear stand legs
    for sx in (-0.88, 0.88):
        parts.append(create_cylinder(f"Wheel_{sx}", 0.38, 0.38, 0.09, 18, (sx, 0.18, 0.38), (0, math.radians(90), 0), mat=pal["wood_dark"]))
    for sx in (-0.65, 0.65):
        parts.append(create_box(f"Leg_{sx}", (0.11, 0.11, 0.42), (sx, -0.38, 0.21), mat=pal["wood_dark"], bevel=0.015))
    # Bursting flower beds (pink, yellow, purple, red!)
    bed_cols = [pal["pink"], pal["yellow"], pal["purple"], pal["red"]]
    for i in range(4):
        bx = -0.56 + i * 0.37
        parts.append(create_uv_sphere(f"Foliage_{i}", 0.24, 12, 10, (1.0, 1.5, 0.72), (bx, 0.0, 1.08), mat=pal["leaf"]))
        for fy in (-0.24, 0.0, 0.24):
            parts.append(create_uv_sphere(f"Bloom_{i}_{fy}", 0.11, 10, 8, (1, 1, 1.1), (bx, fy, 1.24), mat=bed_cols[i]))
    return join_and_ground(parts, "flower_cart")


def build_butterfly(pal):
    """Cute 3D butterfly with separate Wing_L and Wing_R for live flapping animation in Godot!"""
    root = bpy.data.objects.new("ButterflyRoot", None)
    link_obj(root)
    create_cylinder("Body", 0.025, 0.020, 0.22, 8, (0, 0, 0), (math.radians(90), 0, 0), mat=pal["black"], parent=root)
    for side, sgn in (("L", -1.0), ("R", 1.0)):
        pivot = bpy.data.objects.new(f"WingPivot_{side}", None)
        link_obj(pivot, parent=root)
        create_uv_sphere(f"WingTop_{side}", 0.15, 12, 8, (1.35, 1.15, 0.12), (sgn * 0.16, 0.05, 0.0), (0, 0, math.radians(sgn * 14)), mat=pal["wing_gold"], parent=pivot)
        create_uv_sphere(f"WingBot_{side}", 0.10, 10, 8, (1.15, 1.05, 0.12), (sgn * 0.12, -0.09, 0.0), (0, 0, math.radians(-sgn * 18)), mat=pal["wing_tip"], parent=pivot)
    return root


def main():
    reset_scene()
    pal = make_palette()

    star = build_star_projectile(pal)
    export_glb(star, os.path.join(MODELS_DIR, "star_projectile.glb"))

    butterfly = build_butterfly(pal)
    export_glb(butterfly, os.path.join(MODELS_DIR, "butterfly.glb"))

    builders = [
        ("bunting_arch", build_bunting_arch),
        ("picnic_table", build_picnic_table),
        ("duck", build_duck),
        ("pond_pier", build_pond_pier),
        ("rock_mossy", build_rock_mossy),
        ("flower_cart", build_flower_cart),
    ]

    created = [star, butterfly]
    for name, fn in builders:
        obj = fn(pal)
        export_glb(obj, os.path.join(MODELS_DIR, f"{name}.glb"))
        created.append(obj)

    # Arrange nicely for preview
    for idx, obj in enumerate(created):
        col = idx % 4
        row = idx // 4
        obj.location = ((col - 1.5) * 4.4, -(row - 0.5) * 4.2, 0.5 if idx < 2 else 0.0)

    blend_path = os.path.join(BLENDER_DIR, "village_props_extra.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    print(f"[BLEND] Saved {blend_path}")

    render_preview(created, "showcase_props_extra.png", cam_dir=(0.15, -1.65, 0.85), distance_mult=0.92, res=(900, 560))


if __name__ == "__main__":
    main()
