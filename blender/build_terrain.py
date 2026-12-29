"""Build EXPANDED Hapdorp Village Terrain (168m x 168m!) WITH a HUGE real physical Hole (Het Grote Gat)!
Blender coordinates:
  X = East/West, Y = North/South (becomes -Z in Godot!), Z = Up (becomes +Y in Godot)
Hole center:
  Blender (18.0, -12.0) -> Godot (18.0, 0.0, 12.0)
Hole radius: 6.2 m opening (big enough for entire cottages & windmill to tumble in!),
funnel slope from 6.2 m to 9.6 m, stone-lined shaft down to -28 m!
Pond center:
  Blender (-26.0, +10.0) -> Godot (-26.0, 0.0, -10.0), wide enough for a charming arched wooden bridge!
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
    create_mesh_obj,
    export_glb,
    render_preview,
)

HOLE_CX = 18.0
HOLE_CY = -12.0
HOLE_RADIUS = 6.2
HOLE_FUNNEL_OUTER = 9.6

POND_CX = -26.0
POND_CY = 10.0


def terrain_height(x: float, y: float) -> float:
    """Expanded lush storybook valley with flat central square, wide duck pond, deep crater funnel, and rolling hills."""
    r_center = math.hypot(x, y)
    r_hole = math.hypot(x - HOLE_CX, y - HOLE_CY)
    h = 0.0

    # Gentle rolling perimeter hills outside radius 56m forming a sunny picturesque valley
    if r_center > 54.0:
        t = min(1.0, (r_center - 54.0) / 30.0)
        smooth_t = t * t * (3.0 - 2.0 * t)
        ang = math.atan2(y, x)
        wave = 1.0 + 0.28 * math.sin(ang * 5.0 + 0.7) + 0.18 * math.cos(ang * 3.0)
        h += smooth_t * 12.0 * wave

    # Subtle meadow undulation outside central square & away from hole/pond
    if r_center > 19.0 and r_hole > 12.0:
        meadow_mask = min(1.0, (r_center - 19.0) / 10.0) * min(1.0, (r_hole - 12.0) / 5.0)
        h += meadow_mask * (0.34 * math.sin(x * 0.11) * math.cos(y * 0.11))

    # Wide scenic duck pond basin on west meadow (-26, 10)
    r_pond = math.hypot((x - POND_CX) * 0.72, (y - POND_CY) * 0.95)
    if r_pond < 8.4:
        pt = 1.0 - r_pond / 8.4
        h -= 1.25 * (pt * pt * (3.0 - 2.0 * pt))

    # Smooth funnel lip dipping into Het Grote Gat!
    if r_hole < HOLE_FUNNEL_OUTER:
        ft = max(0.0, min(1.0, (HOLE_FUNNEL_OUTER - r_hole) / (HOLE_FUNNEL_OUTER - HOLE_RADIUS)))
        h = h * (1.0 - ft) - 0.95 * (ft * ft)

    return h


def build_terrain():
    reset_scene()

    mat_grass = make_material("Terrain_Grass", "#5AC448", roughness=0.84)
    mat_hole_stone = make_material("Terrain_HoleStone", "#434252", roughness=0.86)
    mat_abyss_glow = make_material(
        "Terrain_AbyssGlow",
        "#5E2EFF",
        roughness=0.25,
        emission_hex="#6D3BFF",
        emission_strength=3.0,
    )
    mat_water = make_material("Terrain_Water", "#38C8E8", roughness=0.10, metallic=0.05, alpha=0.82)

    # 168m x 168m high-resolution quad terrain (140x140 cells = 1.2m resolution)
    grid_n = 140
    half_size = 84.0
    step = (half_size * 2.0) / grid_n

    bm = bmesh.new()
    verts_grid = [[None] * (grid_n + 1) for _ in range(grid_n + 1)]
    for iy in range(grid_n + 1):
        y = -half_size + iy * step
        for ix in range(grid_n + 1):
            x = -half_size + ix * step
            z = terrain_height(x, y)
            verts_grid[iy][ix] = bm.verts.new((x, y, z))

    for iy in range(grid_n):
        for ix in range(grid_n):
            v00 = verts_grid[iy][ix]
            v10 = verts_grid[iy][ix + 1]
            v11 = verts_grid[iy + 1][ix + 1]
            v01 = verts_grid[iy + 1][ix]
            cx = (v00.co.x + v10.co.x + v11.co.x + v01.co.x) * 0.25
            cy = (v00.co.y + v10.co.y + v11.co.y + v01.co.y) * 0.25
            if math.hypot(cx - HOLE_CX, cy - HOLE_CY) < HOLE_RADIUS:
                continue
            bm.faces.new((v00, v10, v11, v01))

    loose_verts = [v for v in bm.verts if len(v.link_faces) == 0]
    for v in loose_verts:
        bm.verts.remove(v)

    bm.edges.ensure_lookup_table()
    bm.verts.ensure_lookup_table()

    # Collect circular rim boundary vertices of Het Grote Gat
    hole_boundary_verts = set()
    for e in bm.edges:
        if e.is_boundary:
            mx = (e.verts[0].co.x + e.verts[1].co.x) * 0.5
            my = (e.verts[0].co.y + e.verts[1].co.y) * 0.5
            if math.hypot(mx - HOLE_CX, my - HOLE_CY) < HOLE_RADIUS + 3.0:
                hole_boundary_verts.add(e.verts[0])
                hole_boundary_verts.add(e.verts[1])

    for v in hole_boundary_verts:
        ang = math.atan2(v.co.y - HOLE_CY, v.co.x - HOLE_CX)
        v.co.x = HOLE_CX + math.cos(ang) * HOLE_RADIUS
        v.co.y = HOLE_CY + math.sin(ang) * HOLE_RADIUS
        v.co.z = -0.95

    ordered_rim = sorted(
        list(hole_boundary_verts),
        key=lambda v: math.atan2(v.co.y - HOLE_CY, v.co.x - HOLE_CX),
    )

    shaft_rings = [
        (0.97, -1.8),
        (0.95, -3.5),
        (0.96, -6.5),
        (0.93, -10.5),
        (0.90, -15.5),
        (0.86, -21.5),
        (0.80, -28.0),
    ]
    prev_ring = ordered_rim
    for ring_idx, (r_mult, z_d) in enumerate(shaft_rings):
        new_ring = []
        for v in ordered_rim:
            ang = math.atan2(v.co.y - HOLE_CY, v.co.x - HOLE_CX)
            ripple = 1.0 + 0.022 * math.sin(ang * 7.0 + ring_idx * 1.3)
            rr = HOLE_RADIUS * r_mult * ripple
            nv = bm.verts.new((HOLE_CX + math.cos(ang) * rr, HOLE_CY + math.sin(ang) * rr, z_d))
            new_ring.append(nv)
        n_rim = len(prev_ring)
        for i in range(n_rim):
            ni = (i + 1) % n_rim
            bm.faces.new((prev_ring[i], prev_ring[ni], new_ring[ni], new_ring[i]))
        prev_ring = new_ring

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        c = f.calc_center_median()
        if c.z < -1.05:
            to_center = Vector((HOLE_CX - c.x, HOLE_CY - c.y, 0.0))
            if f.normal.dot(to_center) < 0:
                f.normal_flip()
        else:
            if f.normal.z < 0:
                f.normal_flip()

    terrain_obj = create_mesh_obj("VillageTerrain", bm, mat=mat_grass, smooth=True)
    terrain_obj.data.materials.append(mat_hole_stone)
    for poly in terrain_obj.data.polygons:
        if poly.center.z < -1.1:
            poly.material_index = 1

    # Glowing abyss vortex disc at bottom of shaft (z = -25m)
    bm_decor = bmesh.new()
    segs = 36
    r_outer = HOLE_RADIUS * 0.80
    center_v = bm_decor.verts.new((HOLE_CX, HOLE_CY, -25.0))
    outer_vs = [
        bm_decor.verts.new((HOLE_CX + math.cos(2 * math.pi * i / segs) * r_outer, HOLE_CY + math.sin(2 * math.pi * i / segs) * r_outer, -25.0))
        for i in range(segs)
    ]
    for i in range(segs):
        ni = (i + 1) % segs
        bm_decor.faces.new((center_v, outer_vs[i], outer_vs[ni]))
    abyss_obj = create_mesh_obj("HoleAbyssGlow", bm_decor, mat=mat_abyss_glow, smooth=True)

    # Wide shimmering duck pond surface on west park (-26, 10)
    bm_water = bmesh.new()
    w_segs = 32
    w_center = bm_water.verts.new((POND_CX, POND_CY, -0.34))
    w_ring = [
        bm_water.verts.new((POND_CX + math.cos(2 * math.pi * i / w_segs) * 9.2, POND_CY + math.sin(2 * math.pi * i / w_segs) * 7.0, -0.34))
        for i in range(w_segs)
    ]
    for i in range(w_segs):
        ni = (i + 1) % w_segs
        bm_water.faces.new((w_center, w_ring[i], w_ring[ni]))
    water_obj = create_mesh_obj("VillagePondWater", bm_water, mat=mat_water, smooth=True)

    blend_path = os.path.join(BLENDER_DIR, "village_terrain.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    print(f"[BLEND] Saved {blend_path}")

    export_glb(terrain_obj, os.path.join(MODELS_DIR, "village_terrain.glb"))
    export_glb([abyss_obj, water_obj], os.path.join(MODELS_DIR, "village_water_abyss.glb"))


if __name__ == "__main__":
    build_terrain()
