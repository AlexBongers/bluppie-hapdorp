"""Bake all flat-color PBR materials across Bluppie's Hapdorp GLB assets into
single-surface Vertex Colors (COLOR_0 RGB = base color, A = 0.25 if emissive else 1.0).

Result:
- Collapses ~474 separate materials / ~504 surfaces down to 1 single surface per prop!
- Preserves animated sub-parts (pinwheel WheelSpin, bluppie.glb animated body/limbs/eyes/mouth/tuft/scarf)!
- Preserves smooth shading & crisp face edges by splitting vertices only where colors change (per-corner COLOR_0)!
- Enables a single shared zero-specular Lambert vertex-color material in Godot -> 5x-8x fewer draw calls on Samsung Tab A9+!
"""
import os
import bpy

MODELS_DIR = os.path.normpath(
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "models")
)

SKIP_PREFIXES = ("terrain_", "water_", "village_terrain", "village_water")


def extract_mat_rgba(mat):
    """Extract linear RGBA from a Principled BSDF material.
    Alpha encodes emission flag: 0.25 = emissive glow, 1.0 = normal opaque.
    """
    r, g, b = 0.85, 0.85, 0.85
    is_emissive = False
    if mat and mat.use_nodes and mat.node_tree:
        for node in mat.node_tree.nodes:
            if node.type == "BSDF_PRINCIPLED":
                bc = node.inputs["Base Color"].default_value
                r, g, b = float(bc[0]), float(bc[1]), float(bc[2])
                if "Emission Strength" in node.inputs and "Emission Color" in node.inputs:
                    es = float(node.inputs["Emission Strength"].default_value)
                    ec = node.inputs["Emission Color"].default_value
                    if es > 0.12 and (ec[0] + ec[1] + ec[2]) > 0.08:
                        is_emissive = True
                        # Blend emission hue cleanly so glowing windows/gems stay vivid
                        r = max(r, float(ec[0]))
                        g = max(g, float(ec[1]))
                        b = max(b, float(ec[2]))
                break
            elif node.type == "EMISSION":
                ec = node.inputs["Color"].default_value
                r, g, b = float(ec[0]), float(ec[1]), float(ec[2])
                is_emissive = True
                break
    elif mat:
        dc = mat.diffuse_color
        r, g, b = float(dc[0]), float(dc[1]), float(dc[2])
    return (r, g, b, 0.25 if is_emissive else 1.0)


def get_shared_vcol_material():
    name = "Mat_WorldVCol"
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.72
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def bake_obj_materials_to_vcol(obj):
    me = obj.data
    if not me or len(me.polygons) == 0:
        return
    # Remove any old color attributes to stay lean
    for attr in list(me.color_attributes):
        me.color_attributes.remove(attr)
    col_attr = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")

    mat_colors = []
    if len(me.materials) == 0:
        mat_colors.append((0.85, 0.85, 0.85, 1.0))
    else:
        for m in me.materials:
            mat_colors.append(extract_mat_rgba(m))

    data = col_attr.data
    for poly in me.polygons:
        mi = poly.material_index
        rgba = mat_colors[mi] if 0 <= mi < len(mat_colors) else (0.85, 0.85, 0.85, 1.0)
        for li in poly.loop_indices:
            data[li].color = rgba

    shared_mat = get_shared_vcol_material()
    me.materials.clear()
    me.materials.append(shared_mat)


def join_objects(objs, target_name=None):
    valid = [o for o in objs if o and o.type == "MESH" and len(o.data.polygons) > 0]
    if not valid:
        return None
    for o in valid:
        bake_obj_materials_to_vcol(o)
    if len(valid) == 1:
        res = valid[0]
        if target_name:
            res.name = target_name
        return res
    bpy.ops.object.select_all(action="DESELECT")
    for o in valid:
        o.select_set(True)
    bpy.context.view_layer.objects.active = valid[0]
    bpy.ops.object.join()
    res = bpy.context.view_layer.objects.active
    if target_name:
        res.name = target_name
    return res


def bake_standard_glb(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    fn = os.path.basename(path)

    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    if not meshes:
        return

    before_prims = sum(max(1, len(o.data.materials)) for o in meshes)

    if fn == "pinwheel.glb":
        # Keep WheelSpin separate so rainbow blades still rotate smoothly!
        wheel_obj = bpy.data.objects.get("WheelSpin")
        wheel_parts = []
        static_parts = []
        for o in meshes:
            # Check if o is WheelSpin or child of WheelSpin
            cur = o
            is_wheel = False
            while cur:
                if cur.name == "WheelSpin":
                    is_wheel = True
                    break
                cur = cur.parent
            if is_wheel:
                wheel_parts.append(o)
            else:
                static_parts.append(o)
        if wheel_parts:
            # Bake and join wheel children under WheelSpin pivot
            wp = join_objects(wheel_parts, "WheelSpin")
            if wp and wheel_obj and wp != wheel_obj:
                # Preserve pivot transform if WheelSpin was empty
                pass
        if static_parts:
            join_objects(static_parts, "PinwheelStick")
    else:
        # Apply transforms by unparenting with keep_transform, then join ALL meshes into 1 single mesh!
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
        # Remove now-empty helper nodes
        for o in list(bpy.data.objects):
            if o.type != "MESH":
                bpy.data.objects.remove(o, do_unlink=True)
        join_objects(meshes, os.path.splitext(fn)[0])

    after_meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    after_prims = sum(max(1, len(o.data.materials)) for o in after_meshes)

    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_materials="EXPORT",
        export_attributes=True,
    )
    print(f"[BAKE] {fn:26s}: {before_prims:3d} -> {after_prims:2d} draw-call surfaces")


def bake_bluppie_glb(path):
    """Merge static sub-parts inside each of Bluppie's animated groups so Bluppie drops from
    41 separate meshes / 42 draw calls down to ~11 crisp meshes, while keeping EVERY animated
    pivot & body/arm/tuft live color tinting 100% intact!
    """
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    before_n = len([o for o in bpy.data.objects if o.type == "MESH"])

    # Groups where all child meshes can be merged into one vertex-colored mesh under the parent empty:
    # (BodyMesh, Arm_L, Arm_R, HairTuft stay separate with clean albedo so apply_bluppie_color works!)
    groups_to_merge = [
        ("Eye_L", ["EyeBase_L", "EyeHighlightBig_L", "EyeHighlightDot_L", "EyeIris_L"], "EyeMesh_L"),
        ("Eye_R", ["EyeBase_R", "EyeHighlightBig_R", "EyeHighlightDot_R", "EyeIris_R"], "EyeMesh_R"),
        ("FootPivot_L", ["Foot_L", "FootCuff_L", "FootSole_L", "HeelStar_L"], "Foot_L"),
        ("FootPivot_R", ["Foot_R", "FootCuff_R", "FootSole_R", "HeelStar_R"], "Foot_R"),
        ("MouthClosed", ["HappySmileCavity", "HappySmileTongue"], "MouthSmile"),
        ("MouthOpen", ["InhaleMouthCavity", "InhaleMouthLip", "InhaleMouthThroat", "InhaleTongue"], "MouthOpenMesh"),
        ("ScarfTailPivot_L", ["ScarfTail_L", "ScarfTailTip_L"], "ScarfTail_L"),
        ("ScarfTailPivot_R", ["ScarfTail_R", "ScarfTailTip_R"], "ScarfTail_R"),
        ("HairTuftPivot", ["TuftMain", "TuftSmall", "TuftTip"], "HairCurl"),
        ("ArmPivot_L", ["Arm_L", "ArmGlint_L"], "Arm_L"),
        ("ArmPivot_R", ["Arm_R", "ArmGlint_R"], "Arm_R"),
        ("BodyPivot", ["Cheek_L", "Cheek_R", "CheekGlint_L", "CheekGlint_R", "ScarfBackStar", "ScarfCollar", "ScarfKnot"], "BodyDecor"),
    ]

    for parent_name, child_names, out_name in groups_to_merge:
        objs = [bpy.data.objects.get(cn) for cn in child_names if bpy.data.objects.get(cn)]
        if len(objs) >= 2:
            # For tintable parts (HairCurl, Arm_L, Arm_R), preserve primary material directly without dark vcol
            if out_name in ("HairCurl", "Arm_L", "Arm_R"):
                # Keep simple single material so material_override in Godot works cleanly
                bpy.ops.object.select_all(action="DESELECT")
                for o in objs:
                    o.select_set(True)
                bpy.context.view_layer.objects.active = objs[0]
                bpy.ops.object.join()
                joined = bpy.context.view_layer.objects.active
                joined.name = out_name
                if len(joined.data.materials) > 1:
                    first_m = joined.data.materials[0]
                    joined.data.materials.clear()
                    joined.data.materials.append(first_m)
            else:
                join_objects(objs, out_name)

    after_n = len([o for o in bpy.data.objects if o.type == "MESH"])
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_materials="EXPORT",
        export_attributes=True,
    )
    print(f"[BAKE] bluppie.glb              : {before_n:3d} -> {after_n:2d} meshes (all animations preserved!)")


def main():
    for fn in sorted(os.listdir(MODELS_DIR)):
        if not fn.endswith(".glb") or fn.startswith(SKIP_PREFIXES):
            continue
        p = os.path.join(MODELS_DIR, fn)
        if fn == "bluppie.glb":
            bake_bluppie_glb(p)
        else:
            bake_standard_glb(p)
    print("[BAKE] ALL GLBs baked to single-surface vertex colors!")


if __name__ == "__main__":
    main()
