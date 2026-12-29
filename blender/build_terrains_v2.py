"""Build 3 TRULY DISTINCT 3D World Terrains + Water/Abyss meshes for Bluppie's Hapdorp!
Blender coords: X = East/West, Y = North/South (becomes -Z in Godot!), Z = Up (becomes +Y in Godot).
Hole center is consistent at Blender (18.0, -12.0) -> Godot (18.0, 12.0), radius 6.2m,
funnel outer 9.6m, stone/chocolate/ocean shaft down to -28m.

World 0 (terrain_village.glb + water_village.glb):
  - Picturesque Dutch Canal curving through the west meadow + duck pond bay + 2 bridges
  - Cozy cobblestone village square at (0, 0)
  - Elevated Windmill Hill (+3.2m) in the northeast (24, +22) with smooth ramp
  - Rolling lush green valley hills (r > 54m)

World 1 (terrain_candy.glb + water_candy.glb):
  - Multi-tiered Pastel Frosted Cake Fairground!
  - Gentle lower cake plinth at (0, 0) (+0.55m) for the spinning Carousel
  - Elevated Upper Fairground Cake Plateau (+2.85m) at (0, +20) for the giant Ferris Wheel + ramps
  - Creamy Strawberry Milkshake Lagoon on the west-southwest (-25, -4)
  - Rolling pastel frosting hills (r > 52m)

World 2 (terrain_tropical.glb + water_tropical.glb):
  - True Golden-Sand Tropical Island surrounded by sparkling endless Turquoise Ocean!
  - Shallow Turquoise Pirate Cove / Lagoon carving into the west bay (-24, +6)
  - Elevated Emerald Lighthouse Headland (+3.8m) in the north (0, +24) with gentle climbable beach ramp
  - Organic sandy shoreline dropping smoothly under the 184m x 184m tropical ocean!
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
)

HOLE_CX = 18.0
HOLE_CY = -12.0
HOLE_RADIUS = 6.2
HOLE_FUNNEL_OUTER = 9.6
WATER_Z = -0.34


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    if edge1 == edge0:
        return 0.0
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def apply_hole_funnel(x: float, y: float, h: float) -> float:
    r_hole = math.hypot(x - HOLE_CX, y - HOLE_CY)
    if r_hole < HOLE_FUNNEL_OUTER:
        ft = max(0.0, min(1.0, (HOLE_FUNNEL_OUTER - r_hole) / (HOLE_FUNNEL_OUTER - HOLE_RADIUS)))
        h = h * (1.0 - ft) - 0.95 * (ft * ft)
    return h


def height_village(x: float, y: float) -> float:
    """World 0: Zonnig Hapdorp — Dutch Canal, Cozy Plaza, Elevated Windmill Hill, Green Valley."""
    r_center = math.hypot(x, y)
    r_hole = math.hypot(x - HOLE_CX, y - HOLE_CY)
    h = 0.0

    # 1. Rolling Dutch valley hills around perimeter (r > 54m)
    if r_center > 54.0:
        st = smoothstep(54.0, 84.0, r_center)
        ang = math.atan2(y, x)
        wave = 1.0 + 0.26 * math.sin(ang * 5.0 + 0.7) + 0.16 * math.cos(ang * 3.0)
        h += st * 11.5 * wave

    # 2. Gentle meadow undulation outside square & away from canal/hole
    if r_center > 18.0 and r_hole > 12.0:
        m = smoothstep(18.0, 28.0, r_center) * smoothstep(12.0, 17.0, r_hole)
        h += m * (0.28 * math.sin(x * 0.11) * math.cos(y * 0.11))

    # 3. Elevated Windmill Hill in Northeast: Blender (24.0, +23.0) -> Godot (24.0, -23.0)
    r_hill = math.hypot(x - 24.0, y - 23.0)
    if r_hill < 22.0:
        hill_t = 1.0 - smoothstep(9.5, 22.0, r_hill)
        h += hill_t * 3.2

    # 4. Winding Dutch Canal curving north-south on west side + duck pond basin!
    # Canal spine: x_canal(y) = -24.0 + 4.2 * sin(y * 0.085), active y in [-38, +38]
    if -42.0 < y < 42.0:
        xc = -24.0 + 4.2 * math.sin(y * 0.085)
        dist_canal = abs(x - xc)
        end_fade = smoothstep(-42.0, -34.0, y) * (1.0 - smoothstep(34.0, 42.0, y))
        if dist_canal < 6.4:
            ct = 1.0 - smoothstep(2.2, 6.4, dist_canal)
            h -= 1.25 * ct * end_fade

    # Wide scenic duck pond widening along the canal around (-24, +10)
    r_pond = math.hypot((x - (-24.0)) * 0.78, (y - 10.0) * 0.92)
    if r_pond < 8.5:
        pt = 1.0 - smoothstep(2.5, 8.5, r_pond)
        h = min(h, -1.25 * pt)

    return apply_hole_funnel(x, y, h)


def height_candy(x: float, y: float) -> float:
    """World 1: Snoepjeskermis — Frosted Cake Fairground Plateau, Milkshake Lagoon, Candy Hills."""
    r_center = math.hypot(x, y)
    r_hole = math.hypot(x - HOLE_CX, y - HOLE_CY)
    h = 0.0

    # 1. Dreamy rolling candy-frosting hills around perimeter (r > 52m)
    if r_center > 52.0:
        st = smoothstep(52.0, 82.0, r_center)
        ang = math.atan2(y, x)
        wave = 1.0 + 0.30 * math.sin(ang * 6.0 + 0.4) + 0.14 * math.cos(ang * 3.0)
        h += st * 10.5 * wave

    # 2. Tier 1: Wide circular frosted cake plinth at center (0, 0) (+0.55m, smooth walkable rim)
    if r_center < 14.5:
        h += (1.0 - smoothstep(10.2, 14.5, r_center)) * 0.55

    # 3. Tier 2: Grand Elevated Fairground Cake Plateau in North (0, +23.0) -> Godot (0, -23.0)
    # Height +2.85m, wide flat top radius 11.5m, super smooth climbable slope out to 21m!
    r_plat = math.hypot(x * 0.85, (y - 23.0) * 1.05)
    if r_plat < 21.5:
        plat_t = 1.0 - smoothstep(11.0, 21.5, r_plat)
        h = max(h, plat_t * 2.85)

    # 4. Playful frosted lollipop knoll on far east (32, +14)
    r_knoll = math.hypot(x - 32.0, y - 14.0)
    if r_knoll < 14.0:
        h = max(h, (1.0 - smoothstep(5.5, 14.0, r_knoll)) * 1.9)

    # 5. Gentle bouncy waves in outer mint meadow
    if r_center > 20.0 and r_hole > 12.0:
        m = smoothstep(20.0, 30.0, r_center) * smoothstep(12.0, 17.0, r_hole)
        h += m * (0.24 * math.sin(x * 0.12 + 0.6) * math.cos(y * 0.12))

    # 6. Creamy Strawberry Milkshake Lagoon on West-Southwest: Blender (-25.0, -4.0) -> Godot (-25.0, +4.0)
    r_milk = math.hypot((x - (-25.0)) * 0.72, (y - (-4.0)) * 0.88)
    if r_milk < 10.5:
        mt = 1.0 - smoothstep(3.5, 10.5, r_milk)
        h -= 1.30 * mt

    return apply_hole_funnel(x, y, h)


def height_tropical(x: float, y: float) -> float:
    """World 2: Tropisch Zonnestrand — Real Golden Sand Island surrounded by Turquoise Ocean + Lighthouse Cliff!"""
    r_center = math.hypot(x, y)
    r_hole = math.hypot(x - HOLE_CX, y - HOLE_CY)
    ang = math.atan2(y, x)

    # Organic scalloped tropical island coastline radius (~46m avg)
    shore_r = 46.5 + 4.0 * math.sin(ang * 3.0 + 0.6) + 2.6 * math.cos(ang * 2.0 - 0.5)

    # Base island elevation: gentle sunny beach (+0.25m interior) sloping smoothly under ocean (-1.75m)
    island_mask = 1.0 - smoothstep(shore_r - 9.5, shore_r + 7.5, r_center)
    h = -1.75 + 2.0 * island_mask

    # Gentle natural sand dunes across the beach
    if island_mask > 0.2 and r_hole > 11.0:
        h += island_mask * (0.26 * math.sin(x * 0.10) * math.cos(y * 0.10 + 0.5))

    # Dramatic Emerald Lighthouse Headland Cliff in North: Blender (0.0, +25.0) -> Godot (0.0, -25.0)
    # Rises cleanly to +3.85m with a gentle sandy trail ramp on the south side!
    r_cliff = math.hypot(x * 0.90, (y - 25.0) * 1.05)
    if r_cliff < 19.5:
        cliff_t = 1.0 - smoothstep(7.8, 19.5, r_cliff)
        h += cliff_t * 3.65

    # Palm Oasis Dune in far East: Blender (31.0, +12.0) -> Godot (31.0, -12.0)
    r_dune = math.hypot(x - 31.0, y - 12.0)
    if r_dune < 14.5:
        h += (1.0 - smoothstep(5.0, 14.5, r_dune)) * 1.85

    # Sweeping Turquoise Pirate Cove Lagoon carving into West Bay: Blender (-25.0, +6.0) -> Godot (-25.0, -6.0)
    r_cove = math.hypot((x - (-26.0)) * 0.72, (y - 6.0) * 0.85)
    if r_cove < 11.8:
        ct = 1.0 - smoothstep(4.2, 11.8, r_cove)
        h -= 1.45 * ct

    return apply_hole_funnel(x, y, h)


def build_world_mesh(world_id: int, slug: str, height_fn, water_mode: str, hole_hex: str, water_hex: str):
    reset_scene()

    mat_ground = make_material(f"Ground_{slug}", "#5AC448", roughness=0.84)
    mat_hole_wall = make_material(f"HoleWall_{slug}", "#434252", roughness=0.84)
    mat_abyss = make_material(f"Abyss_{slug}", hole_hex, roughness=0.25, emission_hex=hole_hex, emission_strength=3.0)
    mat_water = make_material(f"Water_{slug}", water_hex, roughness=0.10, metallic=0.05, alpha=0.84)

    grid_n = 60
    half_size = 86.0
    step = (half_size * 2.0) / grid_n

    bm = bmesh.new()
    verts_grid = [[None] * (grid_n + 1) for _ in range(grid_n + 1)]
    for iy in range(grid_n + 1):
        y = -half_size + iy * step
        for ix in range(grid_n + 1):
            x = -half_size + ix * step
            z = height_fn(x, y)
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

    for v in [v for v in bm.verts if len(v.link_faces) == 0]:
        bm.verts.remove(v)

    bm.edges.ensure_lookup_table()
    bm.verts.ensure_lookup_table()

    # Collect circular rim vertices of the Giant Hole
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
        if c.z < -1.05 and math.hypot(c.x - HOLE_CX, c.y - HOLE_CY) < HOLE_RADIUS + 2.0:
            to_center = Vector((HOLE_CX - c.x, HOLE_CY - c.y, 0.0))
            if f.normal.dot(to_center) < 0:
                f.normal_flip()
        else:
            if f.normal.z < 0:
                f.normal_flip()

    terrain_obj = create_mesh_obj(f"Terrain_{slug}", bm, mat=mat_ground, smooth=True)

    # Abyss vortex disc at bottom of shaft (z = -25m)
    bm_abyss = bmesh.new()
    segs = 36
    r_outer = HOLE_RADIUS * 0.80
    cv = bm_abyss.verts.new((HOLE_CX, HOLE_CY, -25.0))
    ovs = [
        bm_abyss.verts.new((HOLE_CX + math.cos(2 * math.pi * i / segs) * r_outer, HOLE_CY + math.sin(2 * math.pi * i / segs) * r_outer, -25.0))
        for i in range(segs)
    ]
    for i in range(segs):
        bm_abyss.faces.new((cv, ovs[i], ovs[(i + 1) % segs]))
    abyss_obj = create_mesh_obj("HoleAbyssGlow", bm_abyss, mat=mat_abyss, smooth=True)

    # Custom water surface per world (ALWAYS cutting out around the Giant Hole!)
    bm_w = bmesh.new()
    if water_mode == "ocean":
        # Lightweight tropical ocean plane surrounding the island, with cutout at the Hole!
        wn = 28
        whalf = 120.0
        wstep = (whalf * 2.0) / wn
        wg = [[bm_w.verts.new((-whalf + ix * wstep, -whalf + iy * wstep, WATER_Z)) for ix in range(wn + 1)] for iy in range(wn + 1)]
        for iy in range(wn):
            for ix in range(wn):
                v00, v10, v11, v01 = wg[iy][ix], wg[iy][ix + 1], wg[iy + 1][ix + 1], wg[iy + 1][ix]
                cx = (v00.co.x + v11.co.x) * 0.5
                cy = (v00.co.y + v11.co.y) * 0.5
                if math.hypot(cx - HOLE_CX, cy - HOLE_CY) < HOLE_RADIUS + 3.2:
                    continue
                bm_w.faces.new((v00, v10, v11, v01))
        for v in [v for v in bm_w.verts if len(v.link_faces) == 0]:
            bm_w.verts.remove(v)
    elif water_mode == "canal":
        # Winding Dutch canal ribbon + duck pond bay!
        n_len = 48
        rows = []
        for i in range(n_len + 1):
            y = -39.0 + (78.0 * i / n_len)
            xc = -24.0 + 4.2 * math.sin(y * 0.085)
            # Widen nicely at the duck pond (y ~ +10)
            extra_w = 5.0 * max(0.0, 1.0 - abs(y - 10.0) / 10.5)
            hw = 5.4 + extra_w
            v_l = bm_w.verts.new((xc - hw, y, WATER_Z))
            v_m = bm_w.verts.new((xc, y, WATER_Z))
            v_r = bm_w.verts.new((xc + hw, y, WATER_Z))
            rows.append((v_l, v_m, v_r))
        for i in range(n_len):
            bm_w.faces.new((rows[i][0], rows[i][1], rows[i + 1][1], rows[i + 1][0]))
            bm_w.faces.new((rows[i][1], rows[i][2], rows[i + 1][2], rows[i + 1][1]))
    else:
        # Strawberry Milkshake Lagoon for Candy World at (-25.0, -4.0)
        w_segs = 36
        wc = bm_w.verts.new((-25.0, -4.0, WATER_Z))
        wr = [
            bm_w.verts.new((-25.0 + math.cos(2 * math.pi * i / w_segs) * 13.5, -4.0 + math.sin(2 * math.pi * i / w_segs) * 11.0, WATER_Z))
            for i in range(w_segs)
        ]
        for i in range(w_segs):
            bm_w.faces.new((wc, wr[i], wr[(i + 1) % w_segs]))

    water_obj = create_mesh_obj("VillagePondWater", bm_w, mat=mat_water, smooth=True)

    export_glb(terrain_obj, os.path.join(MODELS_DIR, f"terrain_{slug}.glb"))
    export_glb([abyss_obj, water_obj], os.path.join(MODELS_DIR, f"water_{slug}.glb"))
    print(f"[TERRAIN] Built world {world_id}: terrain_{slug}.glb + water_{slug}.glb")


def main():
    build_world_mesh(0, "village", height_village, "canal", "#6D3BFF", "#38C8E8")
    build_world_mesh(1, "candy", height_candy, "milkshake", "#E87A24", "#FF8FC4")
    build_world_mesh(2, "tropical", height_tropical, "ocean", "#16D2EC", "#1ED8EE")


if __name__ == "__main__":
    main()
