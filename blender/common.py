"""Shared Blender 5.3 utilities for Bluppie's Hapdorp 3D assets."""
import math
import os
import bpy
import bmesh
from mathutils import Vector, Euler, Matrix

PROJECT_ROOT = "/home/exl999/.gemini/antigravity/scratch/bluppie-hapdorp"
BLENDER_DIR = os.path.join(PROJECT_ROOT, "blender")
PREVIEW_DIR = os.path.join(BLENDER_DIR, "previews")
MODELS_DIR = os.path.join(PROJECT_ROOT, "godot", "assets", "models")

os.makedirs(PREVIEW_DIR, exist_ok=True)
os.makedirs(MODELS_DIR, exist_ok=True)


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0


def hex_to_linear(hex_color: str):
    """Convert #RRGGBB sRGB hex color to linear RGBA tuple for Blender."""
    h = hex_color.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))

    def srgb_to_lin(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    return (srgb_to_lin(r), srgb_to_lin(g), srgb_to_lin(b), 1.0)


def make_material(
    name: str,
    color_hex: str,
    roughness: float = 0.45,
    metallic: float = 0.0,
    emission_hex: str | None = None,
    emission_strength: float = 0.0,
    alpha: float = 1.0,
):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    rgba = hex_to_linear(color_hex)
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if alpha < 1.0 and "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = alpha
    if emission_hex and emission_strength > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = hex_to_linear(emission_hex)
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    mat.diffuse_color = (rgba[0], rgba[1], rgba[2], alpha)
    return mat


def set_smooth(obj, smooth: bool = True):
    if obj.type != "MESH" or not obj.data:
        return
    mesh = obj.data
    if len(mesh.polygons) > 0:
        mesh.polygons.foreach_set("use_smooth", [smooth] * len(mesh.polygons))
    mesh.update()


def add_bevel(obj, width: float = 0.03, segments: int = 2):
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(30.0)
    return mod


def add_subsurf(obj, levels: int = 2):
    mod = obj.modifiers.new(name="Subsurf", type="SUBSURF")
    mod.levels = levels
    mod.render_levels = levels
    return mod


def assign_material(obj, mat):
    if len(obj.data.materials) == 0:
        obj.data.materials.append(mat)
    else:
        obj.data.materials[0] = mat


def link_obj(obj, parent=None):
    if obj.name not in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.link(obj)
    if parent is not None:
        obj.parent = parent
    return obj


def create_mesh_obj(name: str, bm: bmesh.types.BMesh, mat=None, smooth: bool = True, parent=None):
    mesh = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    link_obj(obj, parent=parent)
    if mat is not None:
        assign_material(obj, mat)
    set_smooth(obj, smooth)
    return obj


def create_uv_sphere(name: str, radius=1.0, segments=28, rings=18, scale=(1, 1, 1), location=(0, 0, 0), rotation=(0, 0, 0), mat=None, smooth=True, parent=None):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings, radius=radius)
    obj = create_mesh_obj(name, bm, mat=mat, smooth=smooth, parent=parent)
    obj.scale = scale
    obj.location = location
    obj.rotation_euler = rotation
    return obj


def create_box(name: str, size=(1, 1, 1), location=(0, 0, 0), rotation=(0, 0, 0), mat=None, bevel=0.0, smooth=False, parent=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    obj = create_mesh_obj(name, bm, mat=mat, smooth=smooth, parent=parent)
    obj.location = location
    obj.rotation_euler = rotation
    if bevel > 0.0:
        add_bevel(obj, width=bevel, segments=2)
    return obj


def create_cylinder(name: str, radius1=0.5, radius2=0.5, depth=1.0, segments=20, location=(0, 0, 0), rotation=(0, 0, 0), mat=None, smooth=True, parent=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segments,
        radius1=radius1,
        radius2=radius2,
        depth=depth,
    )
    obj = create_mesh_obj(name, bm, mat=mat, smooth=smooth, parent=parent)
    obj.location = location
    obj.rotation_euler = rotation
    return obj


def create_capsule(name: str, radius=0.25, length=0.6, segments=20, rings=10, location=(0, 0, 0), rotation=(0, 0, 0), mat=None, parent=None):
    """Vertical capsule centered at origin, total height = length + 2*radius."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings * 2, radius=radius)
    half_len = length * 0.5
    for v in bm.verts:
        if v.co.z > 0.0001:
            v.co.z += half_len
        elif v.co.z < -0.0001:
            v.co.z -= half_len
    obj = create_mesh_obj(name, bm, mat=mat, smooth=True, parent=parent)
    obj.location = location
    obj.rotation_euler = rotation
    return obj


def apply_modifiers_on(obj):
    if obj.type != "MESH" or not obj.modifiers:
        return
    bpy.context.view_layer.objects.active = obj
    for mod in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)


def join_and_ground(objs, final_name: str, center_xy: bool = True, ground_z: bool = True):
    """Apply modifiers, join mesh objects into one clean mesh, place origin at bottom-center."""
    mesh_objs = [o for o in objs if o.type == "MESH"]
    for o in mesh_objs:
        apply_modifiers_on(o)

    bpy.ops.object.select_all(action="DESELECT")
    for o in mesh_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = mesh_objs[0]
    if len(mesh_objs) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = final_name
    obj.data.name = final_name

    # Apply transforms cleanly
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Shift vertices so origin is at bottom center (0, 0, 0)
    verts = obj.data.vertices
    xs = [v.co.x for v in verts]
    ys = [v.co.y for v in verts]
    zs = [v.co.z for v in verts]
    dx = (min(xs) + max(xs)) * 0.5 if center_xy else 0.0
    dy = (min(ys) + max(ys)) * 0.5 if center_xy else 0.0
    dz = min(zs) if ground_z else 0.0
    for v in verts:
        v.co.x -= dx
        v.co.y -= dy
        v.co.z -= dz
    obj.data.update()
    return obj


def export_glb(root_objs, filepath: str):
    """Export selected objects (and all their children) to GLB."""
    bpy.ops.object.select_all(action="DESELECT")

    def select_recursive(o):
        o.select_set(True)
        for c in o.children:
            select_recursive(c)

    if not isinstance(root_objs, (list, tuple)):
        root_objs = [root_objs]
    for o in root_objs:
        select_recursive(o)

    bpy.context.view_layer.objects.active = root_objs[0]
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
    )
    print(f"[GLB] Exported {filepath}")


def setup_studio_render(target_objs, cam_dir=(1.4, 2.2, 1.0), distance_mult=2.2, res=(640, 640), bg_hex="#DCEEFF"):
    """Setup fast, bright EEVEE lighting + camera framing target_objs for preview verification."""
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = res[0]
    scene.render.resolution_y = res[1]
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    # Bright cheerful sky world
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = hex_to_linear(bg_hex)
    bg.inputs[1].default_value = 0.85

    # Compute world bounding box of targets
    if not isinstance(target_objs, (list, tuple)):
        target_objs = [target_objs]
    all_objs = []

    def gather(o):
        all_objs.append(o)
        for c in o.children:
            gather(c)

    for o in target_objs:
        gather(o)

    bpy.context.view_layer.update()
    pts = []
    for o in all_objs:
        if o.type == "MESH":
            for corner in o.bound_box:
                pts.append(o.matrix_world @ Vector(corner))

    if pts:
        min_v = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        max_v = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        center = (min_v + max_v) * 0.5
        size = (max_v - min_v).length
    else:
        center = Vector((0, 0, 0.5))
        size = 2.0

    # Key sun + soft fill sun
    lights = []
    sun1_data = bpy.data.lights.new("KeySun", type="SUN")
    sun1_data.energy = 3.2
    sun1_data.color = (1.0, 0.96, 0.88)
    sun1 = bpy.data.objects.new("KeySun", sun1_data)
    sun1.rotation_euler = (math.radians(48), math.radians(-15), math.radians(35))
    link_obj(sun1)
    lights.append(sun1)

    sun2_data = bpy.data.lights.new("FillSun", type="SUN")
    sun2_data.energy = 1.1
    sun2_data.color = (0.78, 0.88, 1.0)
    sun2 = bpy.data.objects.new("FillSun", sun2_data)
    sun2.rotation_euler = (math.radians(65), math.radians(10), math.radians(-140))
    link_obj(sun2)
    lights.append(sun2)

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.lens = 42
    cam_data.clip_end = 500.0
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    link_obj(cam)
    scene.camera = cam

    d_vec = Vector(cam_dir).normalized()
    cam.location = center + d_vec * max(size * distance_mult, 1.8)
    direction = center - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    return cam, lights


def render_preview(target_objs, out_name: str, cam_dir=(1.4, 2.2, 1.0), distance_mult=1.55, res=(640, 640), bg_hex="#DCEEFF"):
    cam, lights = setup_studio_render(target_objs, cam_dir=cam_dir, distance_mult=distance_mult, res=res, bg_hex=bg_hex)
    out_path = os.path.join(PREVIEW_DIR, out_name)
    bpy.context.scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)
    # Cleanup temporary studio objects so .blend stays clean
    for o in [cam] + lights:
        bpy.data.objects.remove(o, do_unlink=True)
    print(f"[PNG] Rendered {out_path}")
    return out_path
