"""Optimize all generated .glb models in-place for ultra-fast WebGL2 / Windows laptop performance
with ZERO visual quality loss!
- Props & Items: joins all meshes cleanly into a single multi-material mesh.
- Characters: preserves exact animated pivot empties (TorsoGroup, HeadGroup, ArmL, ArmR, LegL, LegR)
  and joins all child meshes inside each pivot into 1 single multi-material mesh per limb/group!
"""
import os
import glob
import bpy

MODELS_ROOT = "/Users/david/Documents/TradeUpGame/godot_project/assets/models"
ANIM_PIVOTS = {"TorsoGroup", "HeadGroup", "ArmL", "ArmR", "LegL", "LegR"}


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def join_mesh_list(objs, target_name: str, parent=None):
    mesh_objs = [o for o in objs if o.type == "MESH" and len(o.data.polygons) > 0]
    if not mesh_objs:
        return None
    if len(mesh_objs) == 1:
        obj = mesh_objs[0]
        obj.name = target_name
        return obj

    bpy.ops.object.select_all(action="DESELECT")
    for o in mesh_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = mesh_objs[0]
    bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    joined.name = target_name
    if parent is not None and joined.parent != parent:
        # Preserve world transform when reparenting
        world_mat = joined.matrix_world.copy()
        joined.parent = parent
        joined.matrix_world = world_mat
    return joined


def optimize_static_glb(path: str):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=path)
    bpy.context.view_layer.update()

    # Apply parent transforms to world space before joining so nothing shifts
    mesh_objs = [o for o in list(bpy.data.objects) if o.type == "MESH"]
    for o in mesh_objs:
        wm = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = wm

    # Remove empty containers
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)

    base_name = os.path.splitext(os.path.basename(path))[0]
    join_mesh_list(mesh_objs, base_name)

    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_materials="EXPORT",
        export_normals=True,
        export_texcoords=True,
    )


def optimize_character_glb(path: str):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=path)
    bpy.context.view_layer.update()

    # Map each mesh to its closest animated pivot ancestor (HeadGroup beats TorsoGroup!)
    groups = {name: [] for name in ANIM_PIVOTS}
    pivot_objs = {}
    for o in bpy.data.objects:
        if o.name in ANIM_PIVOTS:
            pivot_objs[o.name] = o

    for o in list(bpy.data.objects):
        if o.type != "MESH":
            continue
        cur = o.parent
        owner = None
        while cur is not None:
            if cur.name in ANIM_PIVOTS:
                owner = cur.name
                break
            cur = cur.parent
        if owner is not None:
            groups[owner].append(o)

    for piv_name, objs in groups.items():
        if not objs:
            continue
        piv_obj = pivot_objs[piv_name]
        # Temporarily unparent meshes while preserving world transform, join, then re-parent cleanly to pivot
        for o in objs:
            wm = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = wm
        join_mesh_list(objs, f"{piv_name}_Mesh", parent=piv_obj)

    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_materials="EXPORT",
        export_normals=True,
        export_texcoords=True,
    )


if __name__ == "__main__":
    props = sorted(glob.glob(os.path.join(MODELS_ROOT, "props", "*.glb")))
    items = sorted(glob.glob(os.path.join(MODELS_ROOT, "items", "*.glb")))
    chars = sorted(glob.glob(os.path.join(MODELS_ROOT, "characters", "*.glb")))

    for p in props:
        optimize_static_glb(p)
    print(f"Optimized {len(props)} prop GLBs!")

    for p in items:
        optimize_static_glb(p)
    print(f"Optimized {len(items)} item GLBs!")

    for p in chars:
        optimize_character_glb(p)
    print(f"Optimized {len(chars)} character GLBs!")

    print("ALL GLB MODELS OPTIMIZED SUCCESSFULLY!")
