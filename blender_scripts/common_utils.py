"""Shared Blender 5.2 utilities for stylized, high-craft PBR 3D modeling and glTF 2.0 export."""
import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

PROJECT_ROOT = "/Users/david/Documents/TradeUpGame"
BLEND_DIR = os.path.join(PROJECT_ROOT, "assets", "blend")
MODELS_DIR = os.path.join(PROJECT_ROOT, "godot_project", "assets", "models")
TEXTURES_DIR = os.path.join(PROJECT_ROOT, "godot_project", "assets", "textures")


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    if scene.world is None:
        scene.world = bpy.data.worlds.new("World")


def srgb_to_linear(c):
    """Convert sRGB tuple (r, g, b) in [0..1] to linear RGB for Blender Principled BSDF."""
    out = []
    for v in c:
        if v <= 0.04045:
            out.append(v / 12.92)
        else:
            out.append(((v + 0.055) / 1.055) ** 2.4)
    return tuple(out)


def hex_color(hex_str: str):
    h = hex_str.lstrip("#")
    rgb = tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return srgb_to_linear(rgb)


def make_mat(
    name: str,
    color,
    roughness: float = 0.45,
    metallic: float = 0.0,
    emission=None,
    emission_strength: float = 0.0,
    alpha: float = 1.0,
    coat: float = 0.0,
    sheen: float = 0.0,
    specular: float = 0.5,
    tex_path: str = None,
    rough_path: str = None,
):
    """Create or fetch a polished Principled BSDF material compatible with Blender 5.2 & glTF 2.0."""
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if isinstance(color, str):
        col = hex_color(color)
    else:
        col = srgb_to_linear(color) if len(color) == 3 else srgb_to_linear(color[:3])

    bsdf.inputs["Base Color"].default_value = (*col, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = specular
    if "Coat Weight" in bsdf.inputs and coat > 0.0:
        bsdf.inputs["Coat Weight"].default_value = coat
    if "Sheen Weight" in bsdf.inputs and sheen > 0.0:
        bsdf.inputs["Sheen Weight"].default_value = sheen

    if emission is not None and emission_strength > 0.0:
        ecol = hex_color(emission) if isinstance(emission, str) else srgb_to_linear(emission)
        bsdf.inputs["Emission Color"].default_value = (*ecol, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength

    if alpha < 0.999:
        bsdf.inputs["Alpha"].default_value = alpha
        if hasattr(mat, "blend_method"):
            mat.blend_method = "BLEND"

    if tex_path and os.path.exists(tex_path):
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(tex_path, check_existing=True)
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    if rough_path and os.path.exists(rough_path):
        rtex = nt.nodes.new("ShaderNodeTexImage")
        rtex.image = bpy.data.images.load(rough_path, check_existing=True)
        rtex.image.colorspace_settings.name = "Non-Color"
        nt.links.new(rtex.outputs["Color"], bsdf.inputs["Roughness"])

    return mat


def set_smooth(obj, smooth: bool = True):
    if obj.type != "MESH":
        return
    mesh = obj.data
    vals = [smooth] * len(mesh.polygons)
    if vals:
        mesh.polygons.foreach_set("use_smooth", vals)
    mesh.update()


def add_bevel(obj, width: float = 0.015, segments: int = 2, angle_limit_deg: float = 30.0):
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(angle_limit_deg)
    mod.harden_normals = False
    return mod


def assign_mat(obj, mat):
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)


def link_obj(obj, parent=None):
    bpy.context.collection.objects.link(obj)
    if parent is not None:
        obj.parent = parent
    return obj


def make_empty(name: str, loc=(0, 0, 0), rot=(0, 0, 0), parent=None):
    empty = bpy.data.objects.new(name, None)
    empty.location = loc
    empty.rotation_euler = rot
    return link_obj(empty, parent)


def make_box(
    name: str,
    size=(1.0, 1.0, 1.0),
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    mat=None,
    bevel: float = 0.012,
    bevel_segments: int = 2,
    parent=None,
    smooth: bool = True,
):
    """Create a beveled box centered at loc with dimensions (sx, sy, sz)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    # Add simple box UVs so textures always map cleanly
    uv_layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        n = poly.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for loop_idx in poly.loop_indices:
            v = mesh.vertices[mesh.loops[loop_idx].vertex_index].co
            if ax == 0:
                u, w = (v.y / max(size[1], 1e-4) + 0.5), (v.z / max(size[2], 1e-4) + 0.5)
            elif ax == 1:
                u, w = (v.x / max(size[0], 1e-4) + 0.5), (v.z / max(size[2], 1e-4) + 0.5)
            else:
                u, w = (v.x / max(size[0], 1e-4) + 0.5), (v.y / max(size[1], 1e-4) + 0.5)
            uv_layer.data[loop_idx].uv = (u, w)

    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    link_obj(obj, parent)
    if bevel > 0.0:
        max_b = min(size) * 0.42
        add_bevel(obj, min(bevel, max_b), bevel_segments)
    if smooth:
        set_smooth(obj, True)
    if mat is not None:
        assign_mat(obj, mat)
    return obj


def make_cylinder(
    name: str,
    radius: float = 0.5,
    radius2: float = None,
    depth: float = 1.0,
    segments: int = 24,
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    mat=None,
    bevel: float = 0.0,
    parent=None,
    smooth: bool = True,
):
    bm = bmesh.new()
    r2 = radius if radius2 is None else radius2
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segments,
        radius1=radius,
        radius2=r2,
        depth=depth,
    )
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    link_obj(obj, parent)
    if bevel > 0.0:
        add_bevel(obj, bevel, 2, angle_limit_deg=35.0)
    if smooth:
        set_smooth(obj, True)
    if mat is not None:
        assign_mat(obj, mat)
    return obj


def make_sphere(
    name: str,
    radius: float = 0.5,
    scale=(1.0, 1.0, 1.0),
    segments: int = 24,
    rings: int = 16,
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    mat=None,
    parent=None,
    smooth: bool = True,
):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings, radius=radius)
    if scale != (1.0, 1.0, 1.0):
        bmesh.ops.scale(bm, vec=Vector(scale), verts=bm.verts)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    link_obj(obj, parent)
    if smooth:
        set_smooth(obj, True)
    if mat is not None:
        assign_mat(obj, mat)
    return obj


def make_capsule(
    name: str,
    radius: float = 0.1,
    length: float = 0.4,
    segments: int = 18,
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    mat=None,
    parent=None,
):
    """Smooth rounded capsule along Z axis (total height = length + 2*radius)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=14, radius=radius)
    half = length * 0.5
    for v in bm.verts:
        if v.co.z > 1e-4:
            v.co.z += half
        elif v.co.z < -1e-4:
            v.co.z -= half
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    link_obj(obj, parent)
    set_smooth(obj, True)
    if mat is not None:
        assign_mat(obj, mat)
    return obj


def make_torus(
    name: str,
    major_r: float = 0.4,
    minor_r: float = 0.08,
    major_seg: int = 32,
    minor_seg: int = 14,
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    scale=(1.0, 1.0, 1.0),
    mat=None,
    parent=None,
):
    bm = bmesh.new()
    rings = []
    for i in range(major_seg):
        theta = 2.0 * math.pi * i / major_seg
        ct, st = math.cos(theta), math.sin(theta)
        ring = []
        for j in range(minor_seg):
            phi = 2.0 * math.pi * j / minor_seg
            cp, sp = math.cos(phi), math.sin(phi)
            r = major_r + minor_r * cp
            x = r * ct * scale[0]
            y = r * st * scale[1]
            z = minor_r * sp * scale[2]
            ring.append(bm.verts.new((x, y, z)))
        rings.append(ring)
    for i in range(major_seg):
        ni = (i + 1) % major_seg
        for j in range(minor_seg):
            nj = (j + 1) % minor_seg
            bm.faces.new((rings[i][j], rings[ni][j], rings[ni][nj], rings[i][nj]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    link_obj(obj, parent)
    set_smooth(obj, True)
    if mat is not None:
        assign_mat(obj, mat)
    return obj


def make_tube_path(
    name: str,
    points,
    radius: float = 0.02,
    segments: int = 12,
    closed: bool = False,
    mat=None,
    parent=None,
):
    """Build a smooth swept 3D circular tube along a list of (x, y, z) points."""
    curve_data = bpy.data.curves.new(name=name + "_curve", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.bevel_depth = radius
    curve_data.bevel_resolution = max(2, segments // 4)
    curve_data.use_fill_caps = not closed
    spline = curve_data.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for idx, pt in enumerate(points):
        spline.points[idx].co = (pt[0], pt[1], pt[2], 1.0)
    spline.use_cyclic_u = closed
    obj = bpy.data.objects.new(name, curve_data)
    link_obj(obj, parent)
    if mat is not None:
        obj.data.materials.append(mat)
    # Convert curve to mesh so glTF export is rock-solid
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(depsgraph)
    mesh = bpy.data.meshes.new_from_object(eval_obj)
    mesh_obj = bpy.data.objects.new(name, mesh)
    link_obj(mesh_obj, parent)
    set_smooth(mesh_obj, True)
    if mat is not None:
        assign_mat(mesh_obj, mat)
    bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.curves.remove(curve_data)
    return mesh_obj


def make_lathe(
    name: str,
    profile_rz,
    segments: int = 28,
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    mat=None,
    parent=None,
):
    """Spin a 2D (radius, z) profile around the Z axis (great for trophies, mugs, globes, vases)."""
    bm = bmesh.new()
    rings = []
    for r, z in profile_rz:
        r_clamped = max(r, 0.0005)
        ring = []
        for i in range(segments):
            ang = 2.0 * math.pi * i / segments
            ring.append(bm.verts.new((r_clamped * math.cos(ang), r_clamped * math.sin(ang), z)))
        rings.append(ring)
    for k in range(len(rings) - 1):
        for i in range(segments):
            ni = (i + 1) % segments
            bm.faces.new((rings[k][i], rings[k][ni], rings[k + 1][ni], rings[k + 1][i]))
    # Cap top and bottom
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    link_obj(obj, parent)
    set_smooth(obj, True)
    if mat is not None:
        assign_mat(obj, mat)
    return obj


def export_glb(filepath: str, save_blend_path: str = None):
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    # Apply modifiers safely via glTF exporter
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_materials="EXPORT",
        export_normals=True,
        export_texcoords=True,
    )
    if save_blend_path:
        os.makedirs(os.path.dirname(save_blend_path), exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=save_blend_path)
    print(f"Exported GLB: {filepath}")
