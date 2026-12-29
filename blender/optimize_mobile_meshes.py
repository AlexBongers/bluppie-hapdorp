"""Batch-optimize heavy 3D GLB models for silky 60 FPS on Samsung Galaxy Tab A9+!
Preserves all materials, silhouettes, node hierarchy (critical for bluppie.glb animation!) and smooth shading,
while reducing overly dense UV spheres / torus / bevel geometry by 3x-6x.
"""
import os
import sys
import bpy

MODELS_DIR = os.path.normpath(
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "models")
)

# Target triangle budgets per category (keeps heroes ultra-cute & crisp while slashing mobile vertex load!)
BUDGETS = {
    "bluppie.glb": 4800,
    "boss_king.glb": 2200,
    "enemy_wobbel.glb": 1100,
    "enemy_vlammetje.glb": 1300,
    "enemy_ijspopje.glb": 1300,
    "enemy_vonkje.glb": 1300,
    "fountain.glb": 1600,
    "carousel.glb": 1800,
    "carousel_top.glb": 1800,
    "ferris_wheel.glb": 1600,
    "ferris_wheel_ring.glb": 1800,
    "windmill.glb": 1800,
    "lighthouse.glb": 1800,
    "sandcastle.glb": 1600,
    "cupcake_house.glb": 1800,
    "gingerbread_house.glb": 1800,
    "cottage_red.glb": 1800,
    "cottage_blue.glb": 1800,
    "bakery.glb": 1800,
    "ice_cream_shop.glb": 1800,
    "house_dutch.glb": 1800,
    "barn.glb": 1800,
    "tiki_hut.glb": 1800,
    "pirate_boat.glb": 1800,
    "donut_arch.glb": 1600,
}
DEFAULT_SMALL_BUDGET = 950

SKIP_PREFIXES = ("terrain_", "water_", "village_terrain", "village_water")


def count_scene_tris():
    total = 0
    for obj in bpy.data.objects:
        if obj.type == "MESH":
            obj.data.calc_loop_triangles()
            total += len(obj.data.loop_triangles)
    return total


def optimize_glb(path: str, budget: int):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    before = count_scene_tris()
    if before <= budget:
        return before, before

    ratio = max(0.14, min(0.95, float(budget) / float(before)))
    for obj in list(bpy.data.objects):
        if obj.type != "MESH":
            continue
        obj.data.calc_loop_triangles()
        otris = len(obj.data.loop_triangles)
        # Skip tiny critical facial parts on Bluppie (eyes, cheeks, smile, stars!) so he stays 100% adorable!
        if os.path.basename(path) == "bluppie.glb" and otris < 400:
            continue
        if otris < 180:
            continue
        mod = obj.modifiers.new(name="MobileDecimate", type="DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = ratio
        mod.use_collapse_triangulate = False
        bpy.context.view_layer.objects.active = obj
        try:
            bpy.ops.object.modifier_apply(modifier=mod.name)
        except Exception:
            pass
        # Keep crisp smooth shading
        if len(obj.data.polygons) > 0:
            obj.data.polygons.foreach_set("use_smooth", [True] * len(obj.data.polygons))

    after = count_scene_tris()
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_materials="EXPORT",
    )
    return before, after


def main():
    saved_tris = 0
    for fn in sorted(os.listdir(MODELS_DIR)):
        if not fn.endswith(".glb") or fn.startswith(SKIP_PREFIXES):
            continue
        p = os.path.join(MODELS_DIR, fn)
        budget = BUDGETS.get(fn, DEFAULT_SMALL_BUDGET)
        before, after = optimize_glb(p, budget)
        if after < before:
            saved_tris += (before - after)
            print(f"[OPT] {fn:26s}: {before:6d} -> {after:5d} tris")
    print(f"[OPT] DONE! Total triangles removed across catalog: {saved_tris}")


if __name__ == "__main__":
    main()
