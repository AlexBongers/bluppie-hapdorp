"""Build ULTRA-CUTE, JOYFUL Bluppie — pure Nintendo/Kirby charm!
No angry eyebrows! Big sparkling glossy oval eyes, wide happy beaming smile,
soft rosy blush cheeks with glints, dreamy sky-blue body, adorable fluffy hair curls,
sleek coral-and-gold scarf with golden back star & fluttering tails, and cute sneakers!
Faces +Y in Blender -> -Z (Godot forward) on glTF export.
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
    link_obj,
    create_uv_sphere,
    create_cylinder,
    create_mesh_obj,
    export_glb,
    render_preview,
)


def make_empty(name, location=(0, 0, 0), rotation=(0, 0, 0), parent=None):
    empty = bpy.data.objects.new(name, None)
    empty.location = location
    empty.rotation_euler = rotation
    link_obj(empty, parent=parent)
    return empty


def make_mini_star_mesh(name, radius, thickness, mat, parent, location=(0, 0, 0), rotation=(0, 0, 0)):
    bm = bmesh.new()
    outer_r = radius
    inner_r = radius * 0.48
    vf = bm.verts.new((0.0, thickness, 0.0))
    vb = bm.verts.new((0.0, -thickness, 0.0))
    ring = []
    for i in range(10):
        a = math.pi * 0.5 + i * math.pi / 5.0
        r = outer_r if i % 2 == 0 else inner_r
        ring.append(bm.verts.new((math.cos(a) * r, 0.0, math.sin(a) * r)))
    for i in range(10):
        ni = (i + 1) % 10
        bm.faces.new((vf, ring[i], ring[ni]))
        bm.faces.new((vb, ring[ni], ring[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = create_mesh_obj(name, bm, mat=mat, smooth=True, parent=parent)
    obj.location = location
    obj.rotation_euler = rotation
    return obj


def build_happy_smile(mat_smile_in, mat_tongue, parent):
    """Build an unmistakably cheerful wide Kirby-style happy curved 'D' smile!"""
    mouth_closed = make_empty("MouthClosed", (0.0, 0.542, -0.052), parent=parent)
    # Build a crisp flat-topped, rounded-bottom cheerful smile crescent curving gently around face
    bm = bmesh.new()
    segs = 20
    w = 0.088
    h_bot = 0.068
    h_top = 0.014
    thick = 0.022
    front_v = []
    back_v = []
    # Top edge (slightly upturned happy corners!)
    for i in range(segs + 1):
        t = i / segs  # 0..1 left to right
        x = -w + 2.0 * w * t
        # Gentle smile upward curve at corners
        z = h_top * (2.0 * t - 1.0) ** 2 + 0.008
        cy = -0.18 * (x * x)
        front_v.append(bm.verts.new((x, cy + thick, z)))
        back_v.append(bm.verts.new((x, cy - thick * 0.6, z)))
    # Bottom arc (deep joyful U-curve!)
    bot_front = []
    bot_back = []
    for i in range(segs + 1):
        t = i / segs
        a = math.pi * t  # 0..pi
        x = -w * math.cos(a)
        z = -h_bot * math.sin(a) + 0.008
        cy = -0.18 * (x * x)
        bot_front.append(bm.verts.new((x, cy + thick, z)))
        bot_back.append(bm.verts.new((x, cy - thick * 0.6, z)))

    # Stitch front & back strip faces
    for i in range(segs):
        bm.faces.new((front_v[i], front_v[i + 1], bot_front[i + 1], bot_front[i]))
        bm.faces.new((back_v[i + 1], back_v[i], bot_back[i], bot_back[i + 1]))
        bm.faces.new((front_v[i], back_v[i], back_v[i + 1], front_v[i + 1]))
        bm.faces.new((bot_front[i + 1], bot_back[i + 1], bot_back[i], bot_front[i]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    create_mesh_obj("HappySmileCavity", bm, mat=mat_smile_in, smooth=True, parent=mouth_closed)

    # Sweet rosy pink happy tongue inside bottom of the smile!
    create_uv_sphere(
        "HappySmileTongue",
        radius=1.0,
        segments=18,
        rings=10,
        scale=(0.056, 0.018, 0.030),
        location=(0.0, 0.018, -0.032),
        mat=mat_tongue,
        parent=mouth_closed,
    )
    return mouth_closed


def build_bluppie():
    reset_scene()

    # Dreamy pastel-azure Kirby palette — warm, huggable, joyful!
    mat_body = make_material("Bluppie_DreamyBlue", "#4AC4FF", roughness=0.34, metallic=0.0)
    mat_tuft = make_material("Bluppie_SoftAqua", "#33B4FF", roughness=0.32, metallic=0.0)
    mat_tuft_light = make_material("Bluppie_IceHighlight", "#8BE0FF", roughness=0.32, metallic=0.0)
    mat_feet = make_material("Bluppie_CobaltShoe", "#1858E0", roughness=0.25, metallic=0.04)
    mat_sole = make_material("Bluppie_ShoeSole", "#FFFFFF", roughness=0.36)
    mat_cuff = make_material("Bluppie_ShoeCuff", "#7AD4FF", roughness=0.34)
    mat_scarf = make_material("Bluppie_ScarfCoral", "#FF5470", roughness=0.44)
    mat_scarf_stripe = make_material("Bluppie_ScarfGold", "#FFD94A", roughness=0.36)
    mat_gold_star = make_material("Bluppie_GoldStar", "#FFD840", roughness=0.18, metallic=0.52, emission_hex="#FFC426", emission_strength=0.42)
    mat_cheek = make_material("Bluppie_WarmBlush", "#FF7AA8", roughness=0.36)
    mat_cheek_glint = make_material("Bluppie_CheekGlint", "#FFE0EE", roughness=0.10, emission_hex="#FFF0F7", emission_strength=0.35)
    mat_eye_black = make_material("Bluppie_EyeNavy", "#0F1830", roughness=0.07)
    mat_eye_iris = make_material("Bluppie_EyeCyan", "#28CEFF", roughness=0.09, emission_hex="#28CEFF", emission_strength=0.28)
    mat_eye_white = make_material("Bluppie_EyeSparkle", "#FFFFFF", roughness=0.03, emission_hex="#FFFFFF", emission_strength=0.58)
    mat_mouth_dark = make_material("Bluppie_MouthInside", "#75143B", roughness=0.52)
    mat_mouth_deep = make_material("Bluppie_MouthAbyss", "#3C081F", roughness=0.70)
    mat_tongue = make_material("Bluppie_Tongue", "#FF6492", roughness=0.30)

    root = make_empty("BluppieRoot", (0.0, 0.0, 0.0))
    body_pivot = make_empty("BodyPivot", (0.0, 0.0, 0.61), parent=root)

    # Plump, ultra-huggable round sky-blue puffball body
    create_uv_sphere(
        "BodyMesh",
        radius=0.56,
        segments=44,
        rings=30,
        scale=(1.05, 1.00, 0.96),
        location=(0.0, 0.0, 0.0),
        mat=mat_body,
        parent=body_pivot,
    )

    # --- ADORABLE SOFT BOUNCY HAIR CURLS ON TOP ---
    tuft_pivot = make_empty("HairTuftPivot", (0.0, 0.02, 0.52), parent=body_pivot)
    create_uv_sphere(
        "TuftMain", 1.0, 22, 14,
        (0.11, 0.165, 0.090), (0.02, -0.07, 0.065),
        (math.radians(26.0), math.radians(10.0), math.radians(-12.0)),
        mat=mat_tuft, parent=tuft_pivot,
    )
    create_uv_sphere(
        "TuftTip", 1.0, 18, 12,
        (0.064, 0.125, 0.058), (0.05, -0.18, 0.10),
        (math.radians(14.0), math.radians(16.0), math.radians(-22.0)),
        mat=mat_tuft, parent=tuft_pivot,
    )
    create_uv_sphere(
        "TuftSmall", 1.0, 18, 12,
        (0.068, 0.115, 0.058), (-0.085, -0.04, 0.055),
        (math.radians(32.0), math.radians(-20.0), math.radians(26.0)),
        mat=mat_tuft_light, parent=tuft_pivot,
    )

    # --- SLEEK COZY ADVENTURER'S SCARF (slimmer & neater!) WITH GOLDEN BACK STAR & FLUTTERING TAILS ---
    bm_sc = bmesh.new()
    segs_u = 44
    segs_v = 12
    tube_r = 0.050  # Neater & sleeker!
    ring_verts = []
    for i in range(segs_u):
        a = 2.0 * math.pi * i / segs_u
        ca, sa = math.cos(a), math.sin(a)
        z_center = -0.285 - 0.075 * sa
        z_norm = z_center / 0.96
        r_body_here = math.sqrt(max(0.08, 0.56 * 0.56 - z_norm * z_norm))
        r_ring_x = (r_body_here * 1.05) + 0.018
        r_ring_y = r_body_here + 0.018
        cx, cy = ca * r_ring_x, sa * r_ring_y
        rad_dir = Vector((ca, sa, 0.0)).normalized()
        vring = []
        for j in range(segs_v):
            b = 2.0 * math.pi * j / segs_v
            pt = Vector((cx, cy, z_center)) + rad_dir * (math.cos(b) * tube_r * 0.82) + Vector((0.0, 0.0, math.sin(b) * tube_r * 1.18))
            vring.append(bm_sc.verts.new(pt))
        ring_verts.append(vring)
    for i in range(segs_u):
        ni = (i + 1) % segs_u
        for j in range(segs_v):
            nj = (j + 1) % segs_v
            bm_sc.faces.new((ring_verts[i][j], ring_verts[ni][j], ring_verts[ni][nj], ring_verts[i][nj]))
    bmesh.ops.recalc_face_normals(bm_sc, faces=bm_sc.faces)
    scarf_collar = create_mesh_obj("ScarfCollar", bm_sc, mat=mat_scarf, smooth=True, parent=body_pivot)
    scarf_collar.data.materials.append(mat_scarf_stripe)
    for poly in scarf_collar.data.polygons:
        c = poly.center
        ang = math.atan2(c.y, c.x)
        if abs(math.sin(ang * 4.0)) > 0.88:
            poly.material_index = 1

    # Golden Star Clasp + fluttering scarf tails on back!
    create_uv_sphere("ScarfKnot", 0.095, 18, 12, (1.12, 0.82, 0.92), (0.0, -0.535, -0.21), mat=mat_scarf, parent=body_pivot)
    make_mini_star_mesh(
        "ScarfBackStar", radius=0.132, thickness=0.045,
        mat=mat_gold_star, parent=body_pivot,
        location=(0.0, -0.612, -0.205),
    )

    for side, sgn, length_m in (("L", -1.0, 1.0), ("R", 1.0, 0.86)):
        tpiv = make_empty(f"ScarfTailPivot_{side}", (sgn * 0.052, -0.545, -0.22), parent=body_pivot)
        create_uv_sphere(
            f"ScarfTail_{side}", 1.0, 20, 12,
            (0.088, 0.23 * length_m, 0.028), (sgn * 0.085, -0.19 * length_m, -0.045),
            (math.radians(18.0), math.radians(sgn * 10.0), math.radians(-sgn * 22.0)),
            mat=mat_scarf, parent=tpiv,
        )
        create_uv_sphere(
            f"ScarfTailTip_{side}", 1.0, 16, 10,
            (0.076, 0.062, 0.032), (sgn * 0.13, -0.315 * length_m, -0.085),
            (math.radians(18.0), math.radians(sgn * 10.0), math.radians(-sgn * 22.0)),
            mat=mat_scarf_stripe, parent=tpiv,
        )

    # --- BIG SPARKLING INNOCENT KIRBY EYES (NO ANGRY EYEBROWS!!) ---
    for side, sgn in (("L", -1.0), ("R", 1.0)):
        eye_group = make_empty(
            f"Eye_{side}",
            location=(sgn * 0.168, 0.492, 0.125),
            rotation=(math.radians(-10.0), 0.0, math.radians(-sgn * 16.5)),
            parent=body_pivot,
        )
        # Bigger, rounder adorable glossy navy oval
        create_uv_sphere(f"EyeBase_{side}", 1.0, 26, 18, (0.078, 0.038, 0.162), (0, 0, 0), mat=mat_eye_black, parent=eye_group)
        # Lush lower bright cyan iris crescent
        create_uv_sphere(f"EyeIris_{side}", 1.0, 22, 14, (0.058, 0.024, 0.068), (0, 0.025, -0.066), mat=mat_eye_iris, parent=eye_group)
        # Big bright sparkling upper oval catchlight
        create_uv_sphere(f"EyeHighlightBig_{side}", 1.0, 18, 12, (0.036, 0.022, 0.058), (-sgn * 0.011, 0.029, 0.070), mat=mat_eye_white, parent=eye_group)
        # Secondary twinkling sparkle dot!
        create_uv_sphere(f"EyeHighlightDot_{side}", 1.0, 14, 8, (0.016, 0.016, 0.018), (sgn * 0.020, 0.034, -0.020), mat=mat_eye_white, parent=eye_group)

    # --- BIG WARM ROSY BLUSH CHEEKS WITH CUTE SHINE GLINTS ---
    for side, sgn in (("L", -1.0), ("R", 1.0)):
        create_uv_sphere(
            f"Cheek_{side}", 1.0, 22, 14,
            (0.132, 0.034, 0.074), (sgn * 0.352, 0.412, -0.015),
            (math.radians(4.0), math.radians(sgn * 6.0), math.radians(-sgn * 38.0)),
            mat=mat_cheek, parent=body_pivot,
        )
        create_uv_sphere(
            f"CheekGlint_{side}", 1.0, 12, 8,
            (0.036, 0.017, 0.020), (sgn * 0.340, 0.448, 0.005),
            (math.radians(4.0), math.radians(sgn * 6.0), math.radians(-sgn * 38.0)),
            mat=mat_cheek_glint, parent=body_pivot,
        )

    # --- UNMISTAKABLY HAPPY CURVED SMILE ---
    mouth_closed = build_happy_smile(mat_mouth_dark, mat_tongue, body_pivot)

    # --- WIDE OPEN INHALE MOUTH ---
    mouth_open = make_empty("MouthOpen", (0.0, 0.468, -0.064), parent=body_pivot)
    bm_lip = bmesh.new()
    ring_segs = 32
    rx, rz = 0.225, 0.245
    lip_prof = [
        (1.16, 0.020), (1.09, 0.088), (0.98, 0.118), (0.89, 0.106), (0.84, 0.070),
    ]
    lip_rings = []
    for sr, yo in lip_prof:
        ring = []
        for i in range(ring_segs):
            a = 2.0 * math.pi * i / ring_segs
            x = math.cos(a) * rx * sr
            z = math.sin(a) * rz * sr
            curve_back = -0.14 * (x * x + z * z)
            ring.append(bm_lip.verts.new((x, yo + curve_back, z)))
        lip_rings.append(ring)
    for r_idx in range(len(lip_rings) - 1):
        r0, r1 = lip_rings[r_idx], lip_rings[r_idx + 1]
        for i in range(ring_segs):
            ni = (i + 1) % ring_segs
            bm_lip.faces.new((r0[i], r0[ni], r1[ni], r1[i]))
    bmesh.ops.recalc_face_normals(bm_lip, faces=bm_lip.faces)
    create_mesh_obj("InhaleMouthLip", bm_lip, mat=mat_body, smooth=True, parent=mouth_open)
    create_uv_sphere("InhaleMouthCavity", 1.0, 28, 16, (0.205, 0.038, 0.225), (0, 0.072, 0), mat=mat_mouth_dark, parent=mouth_open)
    create_uv_sphere("InhaleMouthThroat", 1.0, 24, 14, (0.145, 0.025, 0.155), (0, 0.092, 0.025), mat=mat_mouth_deep, parent=mouth_open)
    create_uv_sphere("InhaleTongue", 1.0, 22, 12, (0.142, 0.048, 0.076), (0, 0.095, -0.118), (math.radians(14.0), 0, 0), mat=mat_tongue, parent=mouth_open)
    mouth_open.scale = (0.001, 0.001, 0.001)

    # --- STUBBY CUTE ARMS ---
    for side, sgn in (("L", -1.0), ("R", 1.0)):
        arm_pivot = make_empty(f"ArmPivot_{side}", (sgn * 0.51, 0.03, 0.04), parent=body_pivot)
        create_uv_sphere(
            f"Arm_{side}", 1.0, 24, 16,
            (0.205, 0.165, 0.155), (sgn * 0.13, 0.04, 0.01),
            (0.0, math.radians(-sgn * 18.0), math.radians(sgn * 14.0)),
            mat=mat_body, parent=arm_pivot,
        )
        create_uv_sphere(
            f"ArmGlint_{side}", 1.0, 16, 10,
            (0.082, 0.100, 0.090), (sgn * 0.24, 0.06, 0.03),
            mat=mat_tuft_light, parent=arm_pivot,
        )

    # --- DETAILED ADVENTURE SNEAKERS ---
    for side, sgn in (("L", -1.0), ("R", 1.0)):
        foot_pivot = make_empty(f"FootPivot_{side}", (sgn * 0.23, 0.02, 0.16), parent=root)
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=18, radius=1.0)
        for v in bm.verts:
            v.co.x *= 0.185
            v.co.y *= 0.310
            v.co.z *= 0.145
            if v.co.z < -0.06:
                v.co.z = -0.06 + (v.co.z + 0.06) * 0.35
            if v.co.y > 0.12:
                v.co.z += (v.co.y - 0.12) * 0.18
        foot = create_mesh_obj(f"Foot_{side}", bm, mat=mat_feet, smooth=True, parent=foot_pivot)
        foot.location = (sgn * 0.03, 0.085, -0.042)
        foot.rotation_euler = (0.0, 0.0, math.radians(-sgn * 14.0))

        bm_s = bmesh.new()
        bmesh.ops.create_uvsphere(bm_s, u_segments=24, v_segments=12, radius=1.0)
        for v in bm_s.verts:
            v.co.x *= 0.192
            v.co.y *= 0.318
            v.co.z *= 0.046
        sole = create_mesh_obj(f"FootSole_{side}", bm_s, mat=mat_sole, smooth=True, parent=foot_pivot)
        sole.location = (sgn * 0.03, 0.085, -0.125)
        sole.rotation_euler = (0.0, 0.0, math.radians(-sgn * 14.0))

        create_cylinder(
            f"FootCuff_{side}", 0.145, 0.135, 0.065, 20,
            (sgn * 0.015, 0.005, 0.052), (0.0, 0.0, math.radians(-sgn * 14.0)),
            mat=mat_cuff, parent=foot_pivot,
        )
        make_mini_star_mesh(
            f"HeelStar_{side}", radius=0.058, thickness=0.022,
            mat=mat_gold_star, parent=foot_pivot,
            location=(sgn * 0.052, -0.215, -0.042),
            rotation=(0.0, 0.0, math.radians(-sgn * 14.0)),
        )

    blend_path = os.path.join(BLENDER_DIR, "bluppie.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    export_glb(root, os.path.join(MODELS_DIR, "bluppie.glb"))

    render_preview(root, "bluppie_v3_cute_front.png", cam_dir=(0.75, 2.35, 0.45), distance_mult=1.35, res=(512, 512))
    render_preview(root, "bluppie_v3_cute_back.png", cam_dir=(-0.65, -2.35, 0.72), distance_mult=1.38, res=(512, 512))


if __name__ == "__main__":
    build_bluppie()
