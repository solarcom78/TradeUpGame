"""Generate 4 bespoke, museum-grade stylized 3D mission-reward items (.glb) for Sunnybrook Elementary.
Every item is centered near the origin with ~0.40-0.45m span for crisp 3D turntable showcase previews.
"""
import os
import sys
import math
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common_utils import (
    clear_scene, make_mat, make_box, make_cylinder, make_sphere,
    make_capsule, make_torus, make_tube_path, make_lathe, make_empty,
    set_smooth, add_bevel, assign_mat, link_obj,
    export_glb, MODELS_DIR,
)

ITEMS_OUT = os.path.join(MODELS_DIR, "items")


# ---------------------------------------------------------------------------
# Specialized sculptural bmesh helpers (local to special mission-reward items)
# ---------------------------------------------------------------------------

def make_star_3d(
    name: str,
    outer_r: float = 0.05,
    inner_r: float = 0.022,
    thickness: float = 0.008,
    peak_h: float = 0.008,
    points: int = 5,
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    mat=None,
    parent=None,
    smooth: bool = False,
):
    """Build a crisp, faceted 3D heraldic star lying in the XY plane (Z is thickness/peak)."""
    bm = bmesh.new()
    half_t = thickness * 0.5
    top_center = bm.verts.new((0.0, 0.0, half_t + peak_h))
    bot_center = bm.verts.new((0.0, 0.0, -half_t - peak_h))

    n = points * 2
    top_ring = []
    bot_ring = []
    for i in range(n):
        ang = math.pi * 0.5 + i * (2.0 * math.pi / n)
        r = outer_r if (i % 2 == 0) else inner_r
        x = r * math.cos(ang)
        y = r * math.sin(ang)
        top_ring.append(bm.verts.new((x, y, half_t)))
        bot_ring.append(bm.verts.new((x, y, -half_t)))

    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((top_center, top_ring[i], top_ring[ni]))
        bm.faces.new((bot_center, bot_ring[ni], bot_ring[i]))
        bm.faces.new((top_ring[i], bot_ring[i], bot_ring[ni], top_ring[ni]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    link_obj(obj, parent)
    set_smooth(obj, smooth)
    if mat is not None:
        assign_mat(obj, mat)
    return obj


def make_dome_shell(
    name: str,
    radius: float = 0.12,
    height: float = 0.032,
    wall: float = 0.004,
    segments: int = 36,
    rings: int = 10,
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    mat=None,
    parent=None,
):
    """Build a solid, closed shallow spherical dome cap rising along +Z from z=0."""
    bm = bmesh.new()

    def build_surface(r_base, h_top, z_offset):
        apex = bm.verts.new((0.0, 0.0, z_offset + h_top))
        ring_verts = []
        for k in range(1, rings + 1):
            t = k / float(rings)
            ang = t * (math.pi * 0.5)
            r = r_base * math.sin(ang)
            z = z_offset + h_top * math.cos(ang)
            row = []
            for i in range(segments):
                phi = 2.0 * math.pi * i / segments
                row.append(bm.verts.new((r * math.cos(phi), r * math.sin(phi), z)))
            ring_verts.append(row)
        return apex, ring_verts

    outer_apex, outer_rings = build_surface(radius, height, 0.0)
    inner_r = max(radius - wall, 0.005)
    inner_h = max(height - wall, 0.003)
    inner_apex, inner_rings = build_surface(inner_r, inner_h, 0.0)

    # Outer dome faces
    for i in range(segments):
        ni = (i + 1) % segments
        bm.faces.new((outer_apex, outer_rings[0][i], outer_rings[0][ni]))
    for k in range(len(outer_rings) - 1):
        for i in range(segments):
            ni = (i + 1) % segments
            bm.faces.new((outer_rings[k][i], outer_rings[k + 1][i], outer_rings[k + 1][ni], outer_rings[k][ni]))

    # Inner dome faces (reversed winding)
    for i in range(segments):
        ni = (i + 1) % segments
        bm.faces.new((inner_apex, inner_rings[0][ni], inner_rings[0][i]))
    for k in range(len(inner_rings) - 1):
        for i in range(segments):
            ni = (i + 1) % segments
            bm.faces.new((inner_rings[k][i], inner_rings[k][ni], inner_rings[k + 1][ni], inner_rings[k + 1][i]))

    # Bottom rim connecting outer and inner base rings
    o_base = outer_rings[-1]
    i_base = inner_rings[-1]
    for i in range(segments):
        ni = (i + 1) % segments
        bm.faces.new((o_base[i], i_base[i], i_base[ni], o_base[ni]))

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


def make_faceted_needle_half(
    name: str,
    length: float = 0.095,
    half_width: float = 0.015,
    ridge_h: float = 0.0055,
    direction: float = 1.0,
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    mat=None,
    parent=None,
):
    """Build one half of a sharp faceted compass needle pointing along direction * Y."""
    bm = bmesh.new()
    v_tip = bm.verts.new((0.0, direction * length, 0.0))
    v_left = bm.verts.new((-half_width, 0.0, 0.0))
    v_right = bm.verts.new((half_width, 0.0, 0.0))
    v_top = bm.verts.new((0.0, 0.0, ridge_h))
    v_bot = bm.verts.new((0.0, 0.0, -ridge_h * 0.45))

    bm.faces.new((v_top, v_left, v_tip))
    bm.faces.new((v_top, v_tip, v_right))
    bm.faces.new((v_bot, v_tip, v_left))
    bm.faces.new((v_bot, v_right, v_tip))
    bm.faces.new((v_top, v_right, v_bot, v_left))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    link_obj(obj, parent)
    set_smooth(obj, False)
    if mat is not None:
        assign_mat(obj, mat)
    return obj


def make_laurel_leaf(
    name: str,
    length: float = 0.026,
    width: float = 0.011,
    thickness: float = 0.0045,
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    mat=None,
    parent=None,
):
    """Build a sculpted 3D almond-shaped laurel leaf along +Z with a raised central midrib facing +Y."""
    bm = bmesh.new()
    # Profile along Z from 0 (stem base) to length (tip)
    stations = [
        (0.0, 0.0, 0.0),
        (0.28, width * 0.42, thickness * 0.55),
        (0.58, width * 0.50, thickness * 0.65),
        (0.82, width * 0.28, thickness * 0.40),
        (1.0, 0.0, 0.0),
    ]
    v_base = bm.verts.new((0.0, 0.0, 0.0))
    v_tip = bm.verts.new((0.0, -0.0012, length))

    rings = []
    for t, hw, hy in stations[1:-1]:
        z = t * length
        arch_y = math.sin(t * math.pi) * 0.0022
        v_l = bm.verts.new((-hw, arch_y, z))
        v_f = bm.verts.new((0.0, arch_y + hy, z))
        v_r = bm.verts.new((hw, arch_y, z))
        v_b = bm.verts.new((0.0, arch_y - hy * 0.45, z))
        rings.append((v_l, v_f, v_r, v_b))

    # Base fan
    r0 = rings[0]
    for k in range(4):
        bm.faces.new((v_base, r0[k], r0[(k + 1) % 4]))
    # Middle quads
    for idx in range(len(rings) - 1):
        ra = rings[idx]
        rb = rings[idx + 1]
        for k in range(4):
            nk = (k + 1) % 4
            bm.faces.new((ra[k], rb[k], rb[nk], ra[nk]))
    # Tip fan
    rl = rings[-1]
    for k in range(4):
        bm.faces.new((v_tip, rl[(k + 1) % 4], rl[k]))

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


def make_ribbon_strip(
    name: str,
    frames,
    u0: float,
    u1: float,
    thickness: float = 0.006,
    mat=None,
    parent=None,
):
    """Build a solid swept ribbon strip between lateral offsets [u0, u1] along frames=(pos, right, normal)."""
    bm = bmesh.new()
    ht = thickness * 0.5
    rings = []
    for pos, right, normal in frames:
        p = Vector(pos)
        r = Vector(right)
        n = Vector(normal)
        v0 = bm.verts.new(p + r * u0 + n * ht)
        v1 = bm.verts.new(p + r * u1 + n * ht)
        v2 = bm.verts.new(p + r * u1 - n * ht)
        v3 = bm.verts.new(p + r * u0 - n * ht)
        rings.append((v0, v1, v2, v3))

    for i in range(len(rings) - 1):
        a = rings[i]
        b = rings[i + 1]
        for k in range(4):
            nk = (k + 1) % 4
            bm.faces.new((a[k], a[nk], b[nk], b[k]))

    # End caps
    bm.faces.new((rings[0][0], rings[0][3], rings[0][2], rings[0][1]))
    bm.faces.new((rings[-1][0], rings[-1][1], rings[-1][2], rings[-1][3]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    link_obj(obj, parent)
    set_smooth(obj, True)
    if mat is not None:
        assign_mat(obj, mat)
    return obj


def make_crystal_prism(
    name: str,
    radius: float = 0.04,
    height: float = 0.24,
    tip_height: float = 0.065,
    sides: int = 6,
    taper: float = 0.90,
    asym=(0.0, 0.0),
    radial_jitter=None,
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    mat=None,
    parent=None,
):
    """Build a razor-faceted hexagonal quartz crystal prism rising along +Z from z=0 to z=height."""
    bm = bmesh.new()
    shoulder_z = max(height - tip_height, height * 0.45)

    bot_ring = []
    top_ring = []
    for i in range(sides):
        ang = 2.0 * math.pi * i / sides
        jr = 1.0 if radial_jitter is None else radial_jitter[i % len(radial_jitter)]
        rb = radius * jr
        rt = radius * taper * jr
        # Subtle mineral shoulder height modulation for authentic quartz facet bevels
        dz = (0.008 * height) * math.sin(ang * 2.0 + 0.4)
        bot_ring.append(bm.verts.new((rb * math.cos(ang), rb * math.sin(ang), 0.0)))
        top_ring.append(bm.verts.new((rt * math.cos(ang), rt * math.sin(ang), shoulder_z + dz)))

    apex = bm.verts.new((asym[0], asym[1], height))

    # Prism shaft facets
    for i in range(sides):
        ni = (i + 1) % sides
        bm.faces.new((bot_ring[i], bot_ring[ni], top_ring[ni], top_ring[i]))
        bm.faces.new((top_ring[i], top_ring[ni], apex))

    # Base cap
    bm.faces.new(list(reversed(bot_ring)))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    link_obj(obj, parent)
    set_smooth(obj, False)
    if mat is not None:
        assign_mat(obj, mat)
    return obj


def make_rounded_plate(
    name: str,
    width: float,
    depth: float,
    height: float,
    corner_r: float = 0.026,
    corner_segs: int = 8,
    edge_bevel: float = 0.003,
    loc=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    mat=None,
    parent=None,
):
    """Build a box in XZ with true rounded corners of radius corner_r, extruded along Y (depth)."""
    hw = width * 0.5
    hh = height * 0.5
    hd = depth * 0.5
    r = min(corner_r, hw * 0.9, hh * 0.9)

    # 2D perimeter points in XZ plane (counter-clockwise)
    pts_xz = []
    corners = [
        (hw - r, hh - r, 0.0, math.pi * 0.5),
        (-hw + r, hh - r, math.pi * 0.5, math.pi),
        (-hw + r, -hh + r, math.pi, math.pi * 1.5),
        (hw - r, -hh + r, math.pi * 1.5, math.pi * 2.0),
    ]
    for cx, cz, a0, a1 in corners:
        for i in range(corner_segs + 1):
            ang = a0 + (a1 - a0) * (i / float(corner_segs))
            pts_xz.append((cx + r * math.cos(ang), cz + r * math.sin(ang)))

    bm = bmesh.new()
    front_ring = [bm.verts.new((x, hd, z)) for (x, z) in pts_xz]
    back_ring = [bm.verts.new((x, -hd, z)) for (x, z) in pts_xz]

    n = len(pts_xz)
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((front_ring[i], front_ring[ni], back_ring[ni], back_ring[i]))
    bm.faces.new(front_ring)
    bm.faces.new(list(reversed(back_ring)))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    link_obj(obj, parent)
    if edge_bevel > 0.0:
        add_bevel(obj, min(edge_bevel, depth * 0.35), 2, angle_limit_deg=35.0)
    set_smooth(obj, True)
    if mat is not None:
        assign_mat(obj, mat)
    return obj


# ---------------------------------------------------------------------------
# 1. GOLDEN COMPASS
# ---------------------------------------------------------------------------

def build_golden_compass():
    """Ornate brass pocket compass with hinged open lid, compass rose dial,
    crimson/white magnetic needle, glass dome, and gold ring loop.
    """
    brass = make_mat("CompassBrass", "#E2B23E", roughness=0.17, metallic=0.95, coat=0.45)
    brass_dark = make_mat("CompassBrassDark", "#9E7222", roughness=0.28, metallic=0.92)
    gold_bright = make_mat("CompassGold", "#FFD048", roughness=0.12, metallic=0.98, coat=0.75)
    mirror_gold = make_mat("CompassMirror", "#F4DC94", roughness=0.07, metallic=0.98, coat=0.85)
    ivory = make_mat("CompassDialIvory", "#F8F1DE", roughness=0.24, coat=0.5)
    navy = make_mat("CompassDialNavy", "#142034", roughness=0.24, coat=0.5)
    crimson = make_mat("CompassCrimson", "#E81E24", roughness=0.14, coat=0.95)
    pearl = make_mat("CompassPearl", "#FFFFFF", roughness=0.14, coat=0.90)
    ruby = make_mat("CompassRuby", "#F01838", roughness=0.08, metallic=0.15, coat=1.0, emission="#D81028", emission_strength=0.45)
    glass = make_mat("CompassGlass", "#E6F8FF", roughness=0.02, metallic=0.04, alpha=0.12, coat=1.0, specular=0.95)

    # Center assembly nicely near origin (~0.44m max span)
    root = make_empty("GoldenCompassRoot", loc=(0.0, -0.015, -0.105))
    root.scale = (0.92, 0.92, 0.92)

    # --- Stepped, milled brass lower case (lathed profile) ---
    case_profile = [
        (0.092, -0.034),
        (0.116, -0.030),
        (0.134, -0.018),
        (0.140, -0.004),
        (0.135, 0.006),
        (0.142, 0.014),
        (0.139, 0.026),
        (0.126, 0.030),
        (0.120, 0.026),
        (0.118, 0.008),
    ]
    make_lathe("CompassCase", case_profile, segments=40, mat=brass, parent=root)

    # Decorative outer brass bezel ring & 16 perimeter knurled gold studs
    make_torus("BezelTrimRing", major_r=0.125, minor_r=0.0075, major_seg=40, minor_seg=14,
               loc=(0.0, 0.0, 0.027), mat=gold_bright, parent=root)
    make_torus("CaseBellyBand", major_r=0.139, minor_r=0.0055, major_seg=40, minor_seg=12,
               loc=(0.0, 0.0, -0.004), mat=brass_dark, parent=root)
    for i in range(16):
        ang = i * (2.0 * math.pi / 16.0)
        make_sphere(
            f"BezelStud_{i}", radius=0.0052, scale=(1.0, 1.0, 0.72),
            loc=(0.136 * math.cos(ang), 0.136 * math.sin(ang), 0.021),
            segments=12, rings=8, mat=gold_bright, parent=root,
        )

    # --- Compass Rose Dial ---
    # Deep navy degree chapter ring + cream inner dial
    make_cylinder("DialNavyBase", radius=0.119, depth=0.006, segments=36,
                  loc=(0.0, 0.0, 0.010), mat=navy, parent=root)
    make_cylinder("DialIvoryInner", radius=0.094, depth=0.0075, segments=36,
                  loc=(0.0, 0.0, 0.011), mat=ivory, parent=root)
    make_torus("DialInnerRing", major_r=0.094, minor_r=0.0026, major_seg=36, minor_seg=10,
               loc=(0.0, 0.0, 0.015), mat=gold_bright, parent=root)

    # 16 raised degree ticks around the navy chapter ring + cardinal markers
    for i in range(16):
        ang = i * (2.0 * math.pi / 16.0)
        is_cardinal = (i % 4 == 0)
        is_inter = (i % 2 == 0) and not is_cardinal
        t_len = 0.018 if is_cardinal else (0.014 if is_inter else 0.009)
        t_wid = 0.0055 if is_cardinal else (0.0038 if is_inter else 0.0025)
        r_mid = 0.1065
        make_box(
            f"DialTick_{i}", size=(t_len, t_wid, 0.0035),
            loc=(r_mid * math.cos(ang), r_mid * math.sin(ang), 0.0145),
            rot=(0.0, 0.0, ang), mat=gold_bright if is_cardinal else brass,
            bevel=0.0008, parent=root,
        )

    # North ruby cabochon at 12 o'clock (-Y so North is at top when viewing from +Y!)
    make_sphere("NorthRuby", radius=0.0095, scale=(1.0, 1.0, 0.65),
                loc=(0.0, -0.106, 0.0165), segments=16, rings=10, mat=ruby, parent=root)

    # 8-Point 3D Sculpted Compass Rose (4 primary gold points + 4 intercardinal antique-bronze points)
    make_star_3d(
        "CompassRosePrimary", outer_r=0.082, inner_r=0.020, thickness=0.0025, peak_h=0.0055,
        points=4, loc=(0.0, 0.0, 0.0155), rot=(0.0, 0.0, 0.0), mat=gold_bright, parent=root,
    )
    make_star_3d(
        "CompassRoseSecondary", outer_r=0.062, inner_r=0.016, thickness=0.0020, peak_h=0.0040,
        points=4, loc=(0.0, 0.0, 0.0150), rot=(0.0, 0.0, math.radians(45)), mat=brass_dark, parent=root,
    )

    # --- Crimson / White Magnetic Needle ---
    needle_yaw = math.radians(24)  # Dynamic magnetic heading!
    needle_pivot = make_empty("NeedlePivot", loc=(0.0, 0.0, 0.0245), rot=(0.0, 0.0, needle_yaw), parent=root)
    make_faceted_needle_half(
        "NeedleNorthCrimson", length=0.096, half_width=0.0145, ridge_h=0.0055,
        direction=-1.0, mat=crimson, parent=needle_pivot,
    )
    make_faceted_needle_half(
        "NeedleSouthWhite", length=0.096, half_width=0.0145, ridge_h=0.0055,
        direction=1.0, mat=pearl, parent=needle_pivot,
    )
    # Center brass pivot cap & finial
    make_cylinder("NeedleHub", radius=0.012, depth=0.010, segments=20,
                  loc=(0.0, 0.0, 0.002), mat=gold_bright, bevel=0.002, parent=needle_pivot)
    make_sphere("NeedlePinTop", radius=0.0065, loc=(0.0, 0.0, 0.0075),
                segments=14, rings=10, mat=brass_dark, parent=needle_pivot)

    # --- Translucent Curved Glass Dome ---
    make_dome_shell(
        "CompassGlassDome", radius=0.121, height=0.032, wall=0.0035,
        segments=36, rings=10, loc=(0.0, 0.0, 0.024), mat=glass, parent=root,
    )

    # --- Brass Barrel Hinge at -Y (Back) ---
    hinge_y = -0.141
    hinge_z = 0.024
    for idx, hx in enumerate((-0.026, 0.0, 0.026)):
        make_cylinder(
            f"HingeKnuckle_{idx}", radius=0.0115, depth=0.022, segments=18,
            loc=(hx, hinge_y, hinge_z), rot=(0.0, math.radians(90), 0.0),
            mat=gold_bright if idx == 1 else brass, bevel=0.002, parent=root,
        )
    make_cylinder(
        "HingePin", radius=0.0055, depth=0.082, segments=14,
        loc=(0.0, hinge_y, hinge_z), rot=(0.0, math.radians(90), 0.0),
        mat=brass_dark, parent=root,
    )

    # --- Hinged Open Lid (pivoting cleanly open to 104° behind the dial) ---
    lid_pivot = make_empty("LidPivot", loc=(0.0, hinge_y, hinge_z), rot=(math.radians(104), 0.0, 0.0), parent=root)
    lid_cy = 0.141  # Center of lid in lid-local space

    # Outer brass rim collar of the lid
    make_torus("LidOuterRim", major_r=0.132, minor_r=0.0095, major_seg=40, minor_seg=14,
               loc=(0.0, lid_cy, 0.002), mat=brass, parent=lid_pivot)
    # Domed outer brass lid cap (+Z in lid-local -> faces -Y back when open)
    make_dome_shell(
        "LidOuterDome", radius=0.132, height=0.028, wall=0.005,
        segments=36, rings=10, loc=(0.0, lid_cy, 0.002), mat=brass, parent=lid_pivot,
    )
    # Ornate engraved rings & 8-point starburst crest on outer lid back
    make_torus("LidBackRing1", major_r=0.095, minor_r=0.004, major_seg=36, minor_seg=10,
               loc=(0.0, lid_cy, 0.020), mat=gold_bright, parent=lid_pivot)
    make_star_3d(
        "LidBackCrest", outer_r=0.056, inner_r=0.020, thickness=0.003, peak_h=0.006,
        points=8, loc=(0.0, lid_cy, 0.028), mat=gold_bright, parent=lid_pivot,
    )
    # Recessed champagne-gold inner mirror plate (-Z in lid-local -> faces +Y front when open!)
    make_cylinder("LidInnerMirror", radius=0.118, depth=0.005, segments=36,
                  loc=(0.0, lid_cy, 0.003), mat=mirror_gold, parent=lid_pivot)
    make_torus("LidInnerBeadRing", major_r=0.110, minor_r=0.0045, major_seg=36, minor_seg=10,
               loc=(0.0, lid_cy, 0.000), mat=gold_bright, parent=lid_pivot)
    make_torus("LidInnerHairline", major_r=0.072, minor_r=0.0025, major_seg=32, minor_seg=8,
               loc=(0.0, lid_cy, -0.001), mat=brass_dark, parent=lid_pivot)
    # Tiny inner lid center emblem
    make_star_3d(
        "LidInnerStar", outer_r=0.030, inner_r=0.011, thickness=0.002, peak_h=0.003,
        points=4, loc=(0.0, lid_cy, -0.0015), mat=gold_bright, parent=lid_pivot,
    )
    # Clasp tab lip at the far edge of the lid
    make_box("LidClaspTab", size=(0.030, 0.016, 0.010),
             loc=(0.0, lid_cy + 0.136, 0.000), mat=gold_bright, bevel=0.003, parent=lid_pivot)

    # --- Crown Stem & Gold Ring Loop at +Y (Front) ---
    # Lathed fluted pendant stem extending along +Y
    crown_profile = [
        (0.018, 0.0),
        (0.021, 0.008),
        (0.013, 0.018),
        (0.016, 0.028),
        (0.024, 0.034),
        (0.024, 0.046),
        (0.018, 0.052),
    ]
    make_lathe(
        "CrownStem", crown_profile, segments=24,
        loc=(0.0, 0.134, 0.004), rot=(-math.radians(90), 0.0, 0.0),
        mat=gold_bright, parent=root,
    )
    # Knurled crown collar ring
    make_torus("CrownCollar", major_r=0.024, minor_r=0.0045, major_seg=24, minor_seg=10,
               loc=(0.0, 0.174, 0.004), rot=(math.radians(90), 0.0, 0.0), mat=brass_dark, parent=root)
    # Large gleaming 24k gold pendant ring loop (bow)
    make_torus(
        "GoldRingLoop", major_r=0.048, minor_r=0.0095, major_seg=36, minor_seg=14,
        loc=(0.0, 0.205, 0.002), rot=(math.radians(14), 0.0, 0.0),
        scale=(1.08, 1.0, 1.0), mat=gold_bright, parent=root,
    )


# ---------------------------------------------------------------------------
# 2. MYSTERY LUNCHBOX
# ---------------------------------------------------------------------------

def build_mystery_lunchbox():
    """Retro glossy turquoise-and-red rounded tin collector's lunchbox with chrome clasps,
    folding handle, embossed gold owl badge on front, and side rivets.
    """
    turq = make_mat("LunchTurquoise", "#1EB4BC", roughness=0.16, metallic=0.36, coat=0.95)
    turq_deep = make_mat("LunchTurqDeep", "#138C96", roughness=0.20, metallic=0.35, coat=0.90)
    red = make_mat("LunchRed", "#DA2E32", roughness=0.15, metallic=0.36, coat=0.95)
    red_grip = make_mat("LunchRedGrip", "#C82428", roughness=0.32, coat=0.65)
    chrome = make_mat("LunchChrome", "#E8F0F6", roughness=0.08, metallic=0.98, coat=0.65)
    gold = make_mat("LunchGold24k", "#F8C83A", roughness=0.13, metallic=0.97, coat=0.80)
    gold_dark = make_mat("LunchGoldDark", "#C99220", roughness=0.22, metallic=0.94)
    enamel_red = make_mat("BadgeCrimson", "#9E1C28", roughness=0.16, coat=0.95)
    eye_dark = make_mat("OwlEyeInk", "#161C26", roughness=0.08, coat=1.0)

    root = make_empty("MysteryLunchboxRoot", loc=(0.0, 0.0, -0.025))

    # --- Main Rounded Stamped-Tin Shells (Turquoise) ---
    # Deep back body + front hinged lid shell with true concentric rounded retro corners
    make_rounded_plate("TinBodyBack", width=0.306, depth=0.106, height=0.202,
                       corner_r=0.030, edge_bevel=0.012, loc=(0.0, -0.020, 0.0),
                       mat=turq, parent=root)
    make_rounded_plate("TinLidFront", width=0.306, depth=0.052, height=0.202,
                       corner_r=0.030, edge_bevel=0.012, loc=(0.0, 0.052, 0.0),
                       mat=turq, parent=root)

    # --- Bold Vintage Cherry-Red Center Wrap Band & Chrome Seam Beads ---
    make_rounded_plate("RedSeamBand", width=0.314, depth=0.028, height=0.210,
                       corner_r=0.034, edge_bevel=0.004, loc=(0.0, 0.028, 0.0),
                       mat=red, parent=root)
    for idx, sy in enumerate((0.014, 0.042)):
        make_rounded_plate(f"ChromeSeamTrim_{idx}", width=0.318, depth=0.006, height=0.214,
                           corner_r=0.036, edge_bevel=0.0018, loc=(0.0, sy, 0.0),
                           mat=chrome, parent=root)

    # --- Embossed Front & Back Retro Collector Panels ---
    # Front raised red border frame + recessed/stepped turquoise nameplate panel
    make_rounded_plate("FrontRedFrame", width=0.252, depth=0.012, height=0.150,
                       corner_r=0.018, edge_bevel=0.003, loc=(0.0, 0.075, 0.0),
                       mat=red, parent=root)
    make_rounded_plate("FrontTurqPanel", width=0.226, depth=0.014, height=0.124,
                       corner_r=0.014, edge_bevel=0.003, loc=(0.0, 0.077, 0.0),
                       mat=turq_deep, parent=root)
    # Matching retro stripes & embossed panel on back (-Y) for 360° polish
    make_rounded_plate("BackRedFrame", width=0.246, depth=0.010, height=0.144,
                       corner_r=0.018, edge_bevel=0.003, loc=(0.0, -0.072, 0.0),
                       mat=red, parent=root)
    make_rounded_plate("BackTurqPanel", width=0.220, depth=0.012, height=0.118,
                       corner_r=0.014, edge_bevel=0.003, loc=(0.0, -0.074, 0.0),
                       mat=turq, parent=root)

    # --- Embossed 24k Gold Owl Badge on Front (+Y) ---
    badge = make_empty("GoldOwlBadge", loc=(0.0, 0.083, 0.0), parent=root)

    # Scalloped crimson enamel medallion backing + gleaming 24k gold rim
    make_cylinder("OwlPlaqueBg", radius=0.047, depth=0.008, segments=32,
                  loc=(0.0, 0.0, 0.0), rot=(math.radians(90), 0.0, 0.0),
                  mat=enamel_red, bevel=0.002, parent=badge)
    make_torus("OwlPlaqueRim", major_r=0.048, minor_r=0.0055, major_seg=36, minor_seg=12,
               loc=(0.0, 0.003, 0.0), rot=(math.radians(90), 0.0, 0.0),
               mat=gold, parent=badge)
    # Decorative gold beading around the owl crest
    for i in range(12):
        ang = i * (2.0 * math.pi / 12.0)
        make_sphere(
            f"BadgeBead_{i}", radius=0.0034,
            loc=(0.048 * math.cos(ang), 0.0075, 0.048 * math.sin(ang)),
            segments=10, rings=8, mat=gold_dark, parent=badge,
        )

    # Sculpted 3D Gold Owl Relief
    # Body & layered chest plumage
    make_sphere("OwlTorso", radius=0.023, scale=(0.95, 0.42, 1.15),
                loc=(0.0, 0.005, -0.012), segments=20, rings=14, mat=gold, parent=badge)
    for row_z, row_r in ((-0.006, 0.015), (-0.016, 0.017), (-0.025, 0.013)):
        make_sphere(f"OwlChest_{row_z}", radius=row_r, scale=(1.0, 0.30, 0.55),
                    loc=(0.0, 0.012, row_z), segments=14, rings=10, mat=gold_dark, parent=badge)
    # Round owl head + unmistakable pointed ear tufts!
    make_sphere("OwlHead", radius=0.0195, scale=(1.12, 0.48, 0.94),
                loc=(0.0, 0.007, 0.016), segments=20, rings=14, mat=gold, parent=badge)
    for sx in (-1, 1):
        make_cylinder(
            f"OwlEarTuft_{sx}", radius=0.0075, radius2=0.0012, depth=0.018, segments=8,
            loc=(sx * 0.0165, 0.007, 0.032), rot=(0.0, -sx * math.radians(28), 0.0),
            mat=gold, parent=badge,
        )
        # Folded scalloped gold wings hugging torso
        make_sphere(
            f"OwlWing_{sx}", radius=0.020, scale=(0.48, 0.38, 1.18),
            loc=(sx * 0.022, 0.006, -0.011), rot=(0.0, sx * math.radians(14), 0.0),
            segments=16, rings=12, mat=gold, parent=badge,
        )
        # Expressive gold-rimmed owl eyes + glossy dark pupils
        make_torus(
            f"OwlEyeRim_{sx}", major_r=0.0076, minor_r=0.0022, major_seg=20, minor_seg=10,
            loc=(sx * 0.0092, 0.0155, 0.0175), rot=(math.radians(90), 0.0, 0.0),
            mat=gold, parent=badge,
        )
        make_sphere(
            f"OwlPupil_{sx}", radius=0.0056, scale=(1.0, 0.55, 1.0),
            loc=(sx * 0.0092, 0.0152, 0.0175), segments=14, rings=10, mat=eye_dark, parent=badge,
        )
        # Perched gold talons
        make_box(
            f"OwlFoot_{sx}", size=(0.011, 0.008, 0.006),
            loc=(sx * 0.009, 0.009, -0.036), mat=gold_dark, bevel=0.002, parent=badge,
        )
    # Sharp diamond gold beak
    make_cylinder(
        "OwlBeak", radius=0.0058, radius2=0.001, depth=0.012, segments=4,
        loc=(0.0, 0.017, 0.007), rot=(math.radians(165), 0.0, math.radians(45)),
        mat=gold_dark, smooth=False, parent=badge,
    )

    # Twin small gleaming 5-point gold stars flanking the owl badge on the turquoise panel
    for sx in (-1, 1):
        make_star_3d(
            f"FrontStar_{sx}", outer_r=0.016, inner_r=0.007, thickness=0.004, peak_h=0.004,
            points=5, loc=(sx * 0.084, 0.084, 0.0), rot=(math.radians(90), 0.0, 0.0),
            mat=gold, parent=root,
        )

    # --- Chrome Clasps (2 vintage toggle latches on top) ---
    for sx in (-1, 1):
        cx = sx * 0.094
        # Base catch plate on back body top
        make_box(f"ClaspBase_{sx}", size=(0.034, 0.028, 0.012), loc=(cx, 0.008, 0.105),
                 mat=chrome, bevel=0.003, parent=root)
        # Lid catch hook on front lid top
        make_box(f"ClaspCatch_{sx}", size=(0.026, 0.020, 0.014), loc=(cx, 0.048, 0.104),
                 mat=chrome, bevel=0.003, parent=root)
        # Hinged chrome toggle tongue bridging across the red seam band
        make_box(f"ClaspLever_{sx}", size=(0.022, 0.046, 0.009), loc=(cx, 0.032, 0.114),
                 rot=(math.radians(8), 0.0, 0.0), mat=chrome, bevel=0.003, parent=root)
        # Small thumb lift lip at front of clasp
        make_box(f"ClaspLip_{sx}", size=(0.024, 0.010, 0.016), loc=(cx, 0.056, 0.108),
                 rot=(math.radians(-18), 0.0, 0.0), mat=chrome, bevel=0.002, parent=root)
        # Chrome hinge pin on clasp
        make_cylinder(f"ClaspPin_{sx}", radius=0.0042, depth=0.038, segments=12,
                      loc=(cx, 0.014, 0.112), rot=(0.0, math.radians(90), 0.0),
                      mat=chrome, parent=root)

    # --- Folding Handle (chrome brackets + curved wire bail + vintage red ribbed grip) ---
    hy = -0.018
    for sx in (-1, 1):
        bx = sx * 0.064
        make_box(f"HandleBracketPlate_{sx}", size=(0.028, 0.026, 0.008), loc=(bx, hy, 0.103),
                 mat=chrome, bevel=0.002, parent=root)
        make_torus(f"HandleLoopMount_{sx}", major_r=0.011, minor_r=0.004, major_seg=18, minor_seg=10,
                   loc=(bx, hy, 0.110), rot=(math.radians(90), 0.0, math.radians(90)),
                   mat=chrome, parent=root)
        # Rivets on bracket plate
        for sy_r in (-0.007, 0.007):
            make_sphere(f"BracketRivet_{sx}_{sy_r}", radius=0.0034, scale=(1.0, 1.0, 0.6),
                        loc=(bx + sx * 0.008, hy + sy_r, 0.108), segments=10, rings=8,
                        mat=chrome, parent=root)

    # Sweeping chrome wire bail arching smoothly upward
    bail_pts = [
        (-0.064, hy, 0.112),
        (-0.068, hy, 0.145),
        (-0.060, hy, 0.166),
        (-0.044, hy, 0.174),
        (0.044, hy, 0.174),
        (0.060, hy, 0.166),
        (0.068, hy, 0.145),
        (0.064, hy, 0.112),
    ]
    make_tube_path("HandleWireBail", bail_pts, radius=0.0062, segments=12, mat=chrome, parent=root)

    # Molded vintage red ribbed grip handle
    make_capsule("HandleRedGrip", radius=0.0145, length=0.088, segments=18,
                 loc=(0.0, hy, 0.174), rot=(0.0, math.radians(90), 0.0),
                 mat=red_grip, parent=root)
    for gx in (-0.032, -0.016, 0.0, 0.016, 0.032):
        make_torus(f"GripRib_{gx}", major_r=0.0142, minor_r=0.0026, major_seg=20, minor_seg=10,
                   loc=(gx, hy, 0.174), rot=(0.0, math.radians(90), 0.0),
                   mat=red, parent=root)

    # --- Side Rivets, Bottom Hinges, and Corner Feet ---
    for sx in (-1, 1):
        rx = sx * 0.1535
        for rz in (-0.064, -0.022, 0.022, 0.064):
            for ry in (-0.042, -0.008):
                make_sphere(
                    f"SideRivet_{sx}_{rz}_{ry}", radius=0.0058, scale=(0.55, 1.0, 1.0),
                    loc=(rx, ry, rz), segments=12, rings=8, mat=chrome, parent=root,
                )
        # Front lid side rivets
        for rz in (-0.052, 0.052):
            make_sphere(
                f"FrontSideRivet_{sx}_{rz}", radius=0.0052, scale=(0.55, 1.0, 1.0),
                loc=(rx, 0.056, rz), segments=12, rings=8, mat=chrome, parent=root,
            )
        # Bottom chrome barrel hinges along seam
        make_cylinder(
            f"BottomHinge_{sx}", radius=0.0085, depth=0.042, segments=14,
            loc=(sx * 0.088, 0.028, -0.104), rot=(0.0, math.radians(90), 0.0),
            mat=chrome, bevel=0.002, parent=root,
        )
        # Subtle chrome corner feet so the lunchbox stands crisply
        for fy in (-0.042, 0.048):
            make_sphere(
                f"BottomFoot_{sx}_{fy}", radius=0.010, scale=(1.1, 1.0, 0.55),
                loc=(sx * 0.115, fy, -0.102), segments=12, rings=8, mat=chrome, parent=root,
            )


# ---------------------------------------------------------------------------
# 3. PRINCIPAL MEDAL
# ---------------------------------------------------------------------------

def build_principal_medal():
    """Gleaming 24k gold Honor Roll Medallion hanging from a draped royal-teal &
    crimson ribbon with star emblem and laurel wreath rim.
    """
    gold24 = make_mat("MedalGold24k", "#FFD242", roughness=0.11, metallic=0.98, coat=0.85,
                      emission="#FFA818", emission_strength=0.07)
    gold_burnish = make_mat("MedalGoldBurnish", "#D69824", roughness=0.22, metallic=0.96, coat=0.45)
    teal_ribbon = make_mat("RibbonTeal", "#0B5466", roughness=0.58, sheen=0.0)
    crimson_ribbon = make_mat("RibbonCrimson", "#9E1228", roughness=0.56, sheen=0.0)
    gold_trim = make_mat("RibbonGoldTrim", "#F5C642", roughness=0.20, metallic=0.94)
    enamel_teal = make_mat("MedalEnamelTeal", "#0E6274", roughness=0.12, coat=0.95)
    enamel_crimson = make_mat("MedalEnamelCrimson", "#A6162E", roughness=0.12, coat=0.95)

    root = make_empty("PrincipalMedalRoot", loc=(0.0, 0.0, 0.0))

    # --- Single Continuous Seamless Draped Royal-Teal & Crimson Ceremonial Ribbon ---
    def sample_continuous_ribbon_frames(steps_per_half: int = 26):
        """Build one seamless C1-continuous draped neck ribbon from left clasp -> top arch -> right clasp."""
        # Left half Bezier with horizontal tangent at apex (p2.z == p3.z, p2.y == p3.y!)
        l0 = Vector((-0.018, 0.008, 0.032))
        l1 = Vector((-0.072, 0.010, 0.095))
        l2 = Vector((-0.078, -0.018, 0.210))
        apex = Vector((0.0, -0.018, 0.210))

        # Mirror right half with exact matching horizontal tangent at apex!
        r0 = apex
        r1 = Vector((0.078, -0.018, 0.210))
        r2 = Vector((0.072, 0.010, 0.095))
        r3 = Vector((0.018, 0.008, 0.032))

        def eval_cubic(a, b, c, d, t):
            mt = 1.0 - t
            return (mt ** 3) * a + 3 * (mt ** 2) * t * b + 3 * mt * (t ** 2) * c + (t ** 3) * d

        pts = []
        ts_arch = []
        for i in range(steps_per_half):
            t = i / float(steps_per_half)
            pts.append(eval_cubic(l0, l1, l2, apex, t))
            ts_arch.append(t)
        for i in range(steps_per_half + 1):
            t = i / float(steps_per_half)
            pts.append(eval_cubic(r0, r1, r2, r3, t))
            ts_arch.append(1.0 - t)

        frames = []
        n_pts = len(pts)
        for i in range(n_pts):
            if i == 0:
                tang = (pts[1] - pts[0]).normalized()
            elif i == n_pts - 1:
                tang = (pts[-1] - pts[-2]).normalized()
            else:
                tang = (pts[i + 1] - pts[i - 1]).normalized()

            arch_t = ts_arch[i]
            # Ribbon face points gently forward (+Y) and tilts smoothly up near the top collar arch
            ref_n = Vector((0.0, 1.0, 0.28 * arch_t)).normalized()
            right = tang.cross(ref_n).normalized()
            normal = right.cross(tang).normalized()
            frames.append((pts[i], right, normal))
        return frames

    # Multi-stripe ceremonial ribbon layout (width = 0.044m total, flush non-overlapping bands)
    stripe_specs = [
        ("GoldEdgeL", -0.0225, -0.0195, 0.0068, gold_trim),
        ("TealOuterL", -0.0195, -0.0082, 0.0058, teal_ribbon),
        ("GoldPinL", -0.0082, -0.0066, 0.0063, gold_trim),
        ("CrimsonCenter", -0.0066, 0.0066, 0.0060, crimson_ribbon),
        ("GoldPinR", 0.0066, 0.0082, 0.0063, gold_trim),
        ("TealOuterR", 0.0082, 0.0195, 0.0058, teal_ribbon),
        ("GoldEdgeR", 0.0195, 0.0225, 0.0068, gold_trim),
    ]
    ribbon_frames = sample_continuous_ribbon_frames(steps_per_half=24)
    for s_name, u0, u1, thick, smat in stripe_specs:
        make_ribbon_strip(
            f"Ribbon_{s_name}", ribbon_frames, u0, u1, thickness=thick, mat=smat, parent=root
        )

    # Pleated V-knot fold right above the gold suspension bar where the two straps meet
    make_box("RibbonVKnotCrimson", size=(0.024, 0.013, 0.024), loc=(0.0, 0.008, 0.042),
             mat=crimson_ribbon, bevel=0.004, parent=root)
    for sx in (-1, 1):
        make_box(f"RibbonVKnotTeal_{sx}", size=(0.022, 0.011, 0.022), loc=(sx * 0.022, 0.007, 0.041),
                 rot=(0.0, sx * math.radians(10), 0.0), mat=teal_ribbon, bevel=0.004, parent=root)

    # --- 24k Gold Suspension Clasp Bar & Jump Rings ---
    make_box("ClaspBar", size=(0.076, 0.016, 0.017), loc=(0.0, 0.006, 0.030),
             mat=gold24, bevel=0.004, parent=root)
    make_box("ClaspBarGroove", size=(0.068, 0.018, 0.005), loc=(0.0, 0.006, 0.030),
             mat=gold_burnish, bevel=0.001, parent=root)
    for sx in (-1, 1):
        make_sphere(f"ClaspFinial_{sx}", radius=0.0105, loc=(sx * 0.041, 0.006, 0.030),
                    segments=16, rings=10, mat=gold24, parent=root)
    # Jump ring connecting clasp bar to medallion bail
    make_torus("JumpRing", major_r=0.0155, minor_r=0.0044, major_seg=24, minor_seg=12,
               loc=(0.0, 0.006, 0.015), rot=(0.0, math.radians(90), 0.0), mat=gold24, parent=root)

    # --- Gleaming 24k Gold Honor Roll Medallion ---
    med = make_empty("MedallionBody", loc=(0.0, 0.006, -0.098), parent=root)

    # Top crown bail loop welded to top of medallion rim
    make_torus("MedallionBail", major_r=0.0135, minor_r=0.0045, major_seg=24, minor_seg=12,
               loc=(0.0, 0.0, 0.104), rot=(math.radians(90), 0.0, 0.0), mat=gold24, parent=med)
    make_box("MedallionBailCollar", size=(0.022, 0.012, 0.012), loc=(0.0, 0.0, 0.097),
             mat=gold24, bevel=0.003, parent=med)

    # Stepped 24k gold medallion coin body (facing +Y / -Y)
    make_cylinder("CoinOuterRim", radius=0.098, depth=0.016, segments=48,
                  rot=(math.radians(90), 0.0, 0.0), mat=gold24, bevel=0.004, parent=med)
    make_cylinder("CoinFieldRecess", radius=0.086, depth=0.018, segments=44,
                  rot=(math.radians(90), 0.0, 0.0), mat=gold_burnish, parent=med)

    # Raised milled outer rims on BOTH front (+Y) and back (-Y)
    for sy_sign in (-1, 1):
        make_torus(
            f"OuterBeadRim_{sy_sign}", major_r=0.092, minor_r=0.0052, major_seg=48, minor_seg=12,
            loc=(0.0, sy_sign * 0.0075, 0.0), rot=(math.radians(90), 0.0, 0.0),
            mat=gold24, parent=med,
        )
        make_torus(
            f"InnerDividerRing_{sy_sign}", major_r=0.056, minor_r=0.0034, major_seg=40, minor_seg=10,
            loc=(0.0, sy_sign * 0.0095, 0.0), rot=(math.radians(90), 0.0, 0.0),
            mat=gold24, parent=med,
        )

    # Royal-teal & crimson cloisonne enamel center accent rings on front (+Y)
    make_cylinder("FrontTealEnamel", radius=0.055, depth=0.004, segments=36,
                  loc=(0.0, 0.009, 0.0), rot=(math.radians(90), 0.0, 0.0),
                  mat=enamel_teal, parent=med)
    make_cylinder("FrontCrimsonEnamel", radius=0.044, depth=0.005, segments=36,
                  loc=(0.0, 0.0095, 0.0), rot=(math.radians(90), 0.0, 0.0),
                  mat=enamel_crimson, parent=med)
    make_torus("FrontEnamelBezel", major_r=0.0445, minor_r=0.0024, major_seg=36, minor_seg=10,
               loc=(0.0, 0.0115, 0.0), rot=(math.radians(90), 0.0, 0.0),
               mat=gold24, parent=med)

    # --- Sculpted 3D Gold Laurel Wreath Rim (Front +Y) ---
    wreath_r = 0.073
    for side in (-1, 1):
        # Curved gold laurel stem
        stem_pts = []
        for i in range(15):
            t = i / 14.0
            # Angle measured from bottom (-pi/2) sweeping up to near top (+pi/2 - 0.25)
            ang = -math.pi * 0.5 + 0.14 + t * (math.pi - 0.34)
            x = side * wreath_r * math.cos(ang)
            z = wreath_r * math.sin(ang)
            stem_pts.append((x, 0.0115, z))
        make_tube_path(f"LaurelStem_{side}", stem_pts, radius=0.0028, segments=10, mat=gold24, parent=med)

        # 10 paired sculpted almond-shaped laurel leaves fanning gracefully along each branch
        num_pairs = 10
        for i in range(num_pairs):
            t = (i + 0.4) / float(num_pairs)
            ang = -math.pi * 0.5 + 0.18 + t * (math.pi - 0.42)
            # Tangent angle in XZ plane (0 along +Z)
            tx = -side * math.sin(ang)
            tz = math.cos(ang)
            base_yaw_y = math.atan2(tx, tz)  # rotation around Y to align +Z with branch tangent
            scale_f = 1.0 - 0.26 * (t ** 1.4)
            bx = side * wreath_r * math.cos(ang)
            bz = wreath_r * math.sin(ang)

            for pair_s in (-1, 1):
                splay = pair_s * math.radians(32)
                # Slight tilt forward so leaves overlap crisply without clipping
                make_laurel_leaf(
                    f"LaurelLeaf_{side}_{i}_{pair_s}",
                    length=0.023 * scale_f,
                    width=0.0105 * scale_f,
                    thickness=0.0046 * scale_f,
                    loc=(bx, 0.0118, bz),
                    rot=(math.radians(-6), base_yaw_y + splay, 0.0),
                    mat=gold24,
                    parent=med,
                )

    # Bottom laurel tie-ribbon bow knot + top golden berry crown accent
    make_box("WreathKnot", size=(0.018, 0.009, 0.010), loc=(0.0, 0.0135, -0.074),
             mat=gold24, bevel=0.003, parent=med)
    for sx in (-1, 1):
        make_box(f"WreathTail_{sx}", size=(0.020, 0.006, 0.007),
                 loc=(sx * 0.012, 0.0125, -0.080), rot=(0.0, sx * math.radians(24), 0.0),
                 mat=gold24, bevel=0.002, parent=med)
    # Tiny 3-bead gold crest between the top laurel tips
    for bx, bz in ((0.0, 0.077), (-0.009, 0.074), (0.009, 0.074)):
        make_sphere(f"WreathBerry_{bx}", radius=0.0048, loc=(bx, 0.0135, bz),
                    segments=12, rings=8, mat=gold24, parent=med)

    # --- Center Heraldic 5-Pointed 3D Gold Star Emblem (Front & Reverse) ---
    make_star_3d(
        "FrontHonorStar", outer_r=0.044, inner_r=0.0185, thickness=0.0055, peak_h=0.0105,
        points=5, loc=(0.0, 0.0135, 0.0), rot=(math.radians(90), 0.0, 0.0),
        mat=gold24, parent=med,
    )
    # Reverse engraving detail (back -Y face) so 360° turntable spin looks complete
    make_star_3d(
        "BackHonorStar", outer_r=0.036, inner_r=0.015, thickness=0.004, peak_h=0.006,
        points=5, loc=(0.0, -0.0105, 0.0), rot=(math.radians(90), 0.0, 0.0),
        mat=gold24, parent=med,
    )
    for i in range(12):
        ang = i * (2.0 * math.pi / 12.0)
        make_sphere(
            f"BackStarDot_{i}", radius=0.0042, scale=(1.0, 0.5, 1.0),
            loc=(0.073 * math.cos(ang), -0.010, 0.073 * math.sin(ang)),
            segments=10, rings=8, mat=gold24, parent=med,
        )


# ---------------------------------------------------------------------------
# 4. RAINBOW CRYSTAL
# ---------------------------------------------------------------------------

def build_rainbow_crystal():
    """Striking multi-faceted iridescent quartz/prism crystal cluster mounted on a
    brushed brass science-fair display base with vibrant cyan/violet/gold emissive inner facets.
    """
    # Brushed brass science-fair base materials
    brass_brushed = make_mat("CrystalBrassBrushed", "#D8A842", roughness=0.28, metallic=0.94, coat=0.30)
    brass_polished = make_mat("CrystalBrassBright", "#F6CA4C", roughness=0.14, metallic=0.98, coat=0.70)
    brass_dark = make_mat("CrystalBrassDark", "#8E6822", roughness=0.34, metallic=0.90)
    slate_pad = make_mat("CrystalBasePad", "#222630", roughness=0.45, metallic=0.15)
    geode_rock = make_mat("GeodeMatrix", "#242034", roughness=0.72, metallic=0.12)

    # Outer translucent iridescent quartz crystal shells (jewel-clear glossy facets)
    shell_prism = make_mat("QuartzShellPrism", "#4EE8FF", roughness=0.03, metallic=0.22,
                           alpha=0.28, coat=1.0, specular=0.95, emission="#18D8FF", emission_strength=0.35)
    shell_cyan = make_mat("QuartzShellCyan", "#0CE4FF", roughness=0.03, metallic=0.22,
                          alpha=0.32, coat=1.0, specular=0.95, emission="#00D4FF", emission_strength=0.45)
    shell_violet = make_mat("QuartzShellViolet", "#9838FF", roughness=0.03, metallic=0.22,
                            alpha=0.34, coat=1.0, specular=0.95, emission="#8624FF", emission_strength=0.45)
    shell_gold = make_mat("QuartzShellGold", "#FFC624", roughness=0.04, metallic=0.28,
                          alpha=0.34, coat=1.0, specular=0.95, emission="#FFB008", emission_strength=0.45)
    shell_rose = make_mat("QuartzShellRose", "#FF38B8", roughness=0.04, metallic=0.22,
                          alpha=0.34, coat=1.0, specular=0.95, emission="#EC1EA8", emission_strength=0.42)

    # Vibrant glowing emissive inner prism facet cores (opaque inside jewel-clear outer shells!)
    core_cyan = make_mat("InnerFacetCyan", "#00F2FF", roughness=0.06, metallic=0.10,
                         emission="#00EAFF", emission_strength=2.9)
    core_violet = make_mat("InnerFacetViolet", "#B028FF", roughness=0.06, metallic=0.10,
                           emission="#9E1CFF", emission_strength=2.8)
    core_gold = make_mat("InnerFacetGold", "#FFC814", roughness=0.06, metallic=0.15,
                         emission="#FFB200", emission_strength=2.8)

    # Solid iridescent metallic-sheen accent shards around the lower mineral bed
    shard_cyan = make_mat("ShardIridescentCyan", "#0CD8F2", roughness=0.06, metallic=0.52,
                          coat=1.0, emission="#00C4E8", emission_strength=0.75)
    shard_violet = make_mat("ShardIridescentViolet", "#8E32F8", roughness=0.06, metallic=0.52,
                            coat=1.0, emission="#7E22F0", emission_strength=0.75)
    shard_gold = make_mat("ShardIridescentGold", "#F8BE1C", roughness=0.06, metallic=0.58,
                          coat=1.0, emission="#F0A208", emission_strength=0.70)
    shard_rose = make_mat("ShardIridescentRose", "#F434A8", roughness=0.06, metallic=0.48,
                          coat=1.0, emission="#E21C94", emission_strength=0.70)

    root = make_empty("RainbowCrystalRoot", loc=(0.0, 0.0, 0.0))

    # --- Brushed Brass Science-Fair Display Base (z = -0.178 to -0.082) ---
    # Dark slate felt/rubber foot pad underneath
    make_cylinder("BasePad", radius=0.130, radius2=0.128, depth=0.014, segments=8,
                  loc=(0.0, 0.0, -0.170), rot=(0.0, 0.0, math.radians(22.5)),
                  mat=slate_pad, bevel=0.003, smooth=False, parent=root)

    # Lower octagonal brushed brass plinth
    make_cylinder("BrassPlinthLower", radius=0.125, radius2=0.114, depth=0.036, segments=8,
                  loc=(0.0, 0.0, -0.146), rot=(0.0, 0.0, math.radians(22.5)),
                  mat=brass_brushed, bevel=0.005, smooth=False, parent=root)

    # Turned circular brass waist molding
    neck_profile = [
        (0.106, -0.129),
        (0.094, -0.122),
        (0.086, -0.114),
        (0.092, -0.107),
        (0.108, -0.102),
    ]
    make_lathe("BrassPedestalNeck", neck_profile, segments=32, mat=brass_brushed, parent=root)
    make_torus("BrassWaistRing", major_r=0.089, minor_r=0.0045, major_seg=32, minor_seg=10,
               loc=(0.0, 0.0, -0.114), mat=brass_polished, parent=root)

    # Upper octagonal brushed brass specimen gallery cradle
    make_cylinder("BrassGalleryUpper", radius=0.108, radius2=0.116, depth=0.024, segments=8,
                  loc=(0.0, 0.0, -0.092), rot=(0.0, 0.0, math.radians(22.5)),
                  mat=brass_brushed, bevel=0.004, smooth=False, parent=root)
    make_torus("BrassGalleryLip", major_r=0.106, minor_r=0.006, major_seg=32, minor_seg=12,
               loc=(0.0, 0.0, -0.080), mat=brass_polished, parent=root)

    # 8 brass gallery perimeter bolts
    for i in range(8):
        ang = math.radians(22.5) + i * (math.pi / 4.0)
        make_sphere(
            f"GalleryBolt_{i}", radius=0.0052,
            loc=(0.111 * math.cos(ang), 0.111 * math.sin(ang), -0.092),
            segments=10, rings=8, mat=brass_polished, parent=root,
        )

    # Science-Fair Engraved Front Nameplate Plaque (+Y face of lower octagonal plinth)
    make_box("SciencePlaqueFrame", size=(0.080, 0.008, 0.024), loc=(0.0, 0.113, -0.146),
             rot=(math.radians(-16), 0.0, 0.0), mat=brass_dark, bevel=0.002, parent=root)
    make_box("SciencePlaqueFace", size=(0.072, 0.009, 0.018), loc=(0.0, 0.1145, -0.146),
             rot=(math.radians(-16), 0.0, 0.0), mat=brass_polished, bevel=0.0015, parent=root)
    for sx in (-1, 1):
        make_sphere(f"PlaqueRivet_{sx}", radius=0.0026, loc=(sx * 0.030, 0.119, -0.146),
                    segments=8, rings=6, mat=brass_dark, parent=root)

    # 3 Curved Brushed-Brass Specimen Mounting Claws embracing the crystal cluster
    for idx, deg in enumerate((35.0, 155.0, 275.0)):
        ang = math.radians(deg)
        ca, sa = math.cos(ang), math.sin(ang)
        claw_pts = [
            (0.105 * ca, 0.105 * sa, -0.082),
            (0.114 * ca, 0.114 * sa, -0.056),
            (0.104 * ca, 0.104 * sa, -0.026),
            (0.082 * ca, 0.082 * sa, -0.008),
        ]
        make_tube_path(f"BrassClaw_{idx}", claw_pts, radius=0.0052, segments=10, mat=brass_polished, parent=root)
        make_sphere(f"BrassClawPad_{idx}", radius=0.0072,
                    loc=(0.080 * ca, 0.080 * sa, -0.008), segments=10, rings=8,
                    mat=brass_polished, parent=root)

    # Dark faceted geode mineral rock bed inside the brass cradle
    make_cylinder("GeodeBaseDisc", radius=0.098, radius2=0.088, depth=0.024, segments=10,
                  loc=(0.0, 0.0, -0.080), mat=geode_rock, smooth=False, parent=root)
    rock_specs = [
        ((-0.052, 0.032, -0.068), (0.042, 0.036, 0.024), (0.2, -0.3, 0.5)),
        ((0.055, 0.025, -0.066), (0.040, 0.034, 0.026), (-0.2, 0.3, -0.4)),
        ((0.005, -0.052, -0.065), (0.048, 0.036, 0.028), (0.3, 0.1, 0.8)),
        ((-0.020, 0.058, -0.070), (0.036, 0.028, 0.020), (-0.3, -0.2, 0.2)),
    ]
    for idx, (rloc, rsize, rrot) in enumerate(rock_specs):
        make_box(f"GeodeRock_{idx}", size=rsize, loc=rloc, rot=rrot,
                 mat=geode_rock, bevel=0.004, smooth=False, parent=root)

    # --- Multi-Faceted Iridescent Crystal Cluster + Glowing Emissive Inner Cores ---
    def add_prismatic_spire(
        tag: str,
        radius: float,
        height: float,
        tip_h: float,
        loc,
        rot,
        outer_mat,
        inner_mat,
        inner_mat2=None,
        jitter=(1.0, 0.92, 1.06, 0.95, 1.04, 0.90),
    ):
        spire_empty = make_empty(f"Spire_{tag}", loc=loc, rot=rot, parent=root)
        # Translucent iridescent outer quartz prism shell
        make_crystal_prism(
            f"Outer_{tag}", radius=radius, height=height, tip_height=tip_h,
            sides=6, taper=0.88, asym=(radius * 0.08, -radius * 0.06),
            radial_jitter=jitter, mat=outer_mat, parent=spire_empty,
        )
        # Vibrant emissive inner prism facet core (twisted 30° so inner facets cross outer facets!)
        make_crystal_prism(
            f"InnerCore_{tag}", radius=radius * 0.56, height=height * 0.83, tip_height=tip_h * 0.95,
            sides=6, taper=0.82, asym=(-radius * 0.05, radius * 0.04),
            loc=(0.0, 0.0, height * 0.03), rot=(0.0, 0.0, math.radians(30)),
            mat=inner_mat, parent=spire_empty,
        )
        # Optional second inner glowing prism facet for extra rainbow depth inside hero spires
        if inner_mat2 is not None:
            make_crystal_prism(
                f"InnerCore2_{tag}", radius=radius * 0.36, height=height * 0.56, tip_height=tip_h * 0.70,
                sides=5, taper=0.78, asym=(radius * 0.06, radius * 0.05),
                loc=(radius * 0.14, -radius * 0.10, height * 0.05),
                rot=(math.radians(5), math.radians(-4), math.radians(15)),
                mat=inner_mat2, parent=spire_empty,
            )

    # 1. Hero central cathedral crystal spire (cyan + gold glowing inner facets inside clear prism shell!)
    add_prismatic_spire(
        "HeroCathedral", radius=0.048, height=0.292, tip_h=0.078,
        loc=(0.0, -0.008, -0.078), rot=(math.radians(-4), math.radians(-5), math.radians(12)),
        outer_mat=shell_prism, inner_mat=core_cyan, inner_mat2=core_gold,
    )
    # 2. Tall violet left spire
    add_prismatic_spire(
        "TallVioletL", radius=0.038, height=0.232, tip_h=0.064,
        loc=(-0.034, 0.012, -0.076), rot=(math.radians(10), math.radians(-22), math.radians(28)),
        outer_mat=shell_violet, inner_mat=core_violet, inner_mat2=core_cyan,
    )
    # 3. Tall sunburst-gold right spire
    add_prismatic_spire(
        "TallGoldR", radius=0.037, height=0.218, tip_h=0.060,
        loc=(0.036, 0.010, -0.076), rot=(math.radians(9), math.radians(24), math.radians(-18)),
        outer_mat=shell_gold, inner_mat=core_gold, inner_mat2=core_violet,
    )
    # 4. Vibrant cyan front-right spire
    add_prismatic_spire(
        "CyanFrontR", radius=0.032, height=0.175, tip_h=0.050,
        loc=(0.030, 0.034, -0.074), rot=(math.radians(26), math.radians(18), math.radians(40)),
        outer_mat=shell_cyan, inner_mat=core_cyan,
    )
    # 5. Rose-magenta back-left spire
    add_prismatic_spire(
        "RoseBackL", radius=0.034, height=0.196, tip_h=0.055,
        loc=(-0.032, -0.034, -0.075), rot=(math.radians(-24), math.radians(-18), math.radians(15)),
        outer_mat=shell_rose, inner_mat=core_violet,
    )
    # 6. Cyan-gold back-right spire
    add_prismatic_spire(
        "CyanBackR", radius=0.031, height=0.184, tip_h=0.052,
        loc=(0.032, -0.036, -0.075), rot=(math.radians(-25), math.radians(20), math.radians(-30)),
        outer_mat=shell_cyan, inner_mat=core_gold,
    )
    # 7. Front dramatic low gold/cyan prism pointing toward viewer (+Y)
    add_prismatic_spire(
        "FrontPrism", radius=0.027, height=0.136, tip_h=0.042,
        loc=(-0.014, 0.040, -0.072), rot=(math.radians(38), math.radians(-10), math.radians(5)),
        outer_mat=shell_gold, inner_mat=core_cyan,
    )

    # 6 Solid Iridescent Accent Shards radiating around the lower geode bed
    shard_specs = [
        ("Shard1", 0.021, 0.105, 0.032, (-0.060, 0.028, -0.072), (0.35, -0.82, 0.2), shard_cyan),
        ("Shard2", 0.020, 0.098, 0.030, (0.062, 0.024, -0.072), (0.30, 0.85, -0.3), shard_violet),
        ("Shard3", 0.019, 0.092, 0.028, (0.046, 0.052, -0.072), (0.78, 0.50, 0.4), shard_gold),
        ("Shard4", 0.018, 0.088, 0.026, (-0.044, 0.052, -0.072), (0.80, -0.45, -0.4), shard_rose),
        ("Shard5", 0.020, 0.102, 0.032, (-0.008, -0.060, -0.072), (-0.82, -0.10, 0.3), shard_gold),
        ("Shard6", 0.017, 0.082, 0.026, (0.056, -0.044, -0.072), (-0.65, 0.68, 0.1), shard_rose),
    ]
    for tag, rad, hgt, th, loc, rot, smat in shard_specs:
        make_crystal_prism(
            tag, radius=rad, height=hgt, tip_height=th, sides=6, taper=0.84,
            loc=loc, rot=rot, mat=smat, parent=root,
        )


# ---------------------------------------------------------------------------
# Entrypoint
# ---------------------------------------------------------------------------

SPECIAL_ITEM_BUILDERS = {
    "golden_compass": build_golden_compass,
    "mystery_lunchbox": build_mystery_lunchbox,
    "principal_medal": build_principal_medal,
    "rainbow_crystal": build_rainbow_crystal,
}


def print_scene_bounds(item_id: str):
    """Print world-space bounding box of all meshes in the scene to verify ~0.40-0.45m centered scale."""
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    mesh_count = 0
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        mesh_count += 1
        eval_obj = obj.evaluated_get(depsgraph)
        for corner in eval_obj.bound_box:
            w = eval_obj.matrix_world @ Vector(corner)
            mins.x = min(mins.x, w.x)
            mins.y = min(mins.y, w.y)
            mins.z = min(mins.z, w.z)
            maxs.x = max(maxs.x, w.x)
            maxs.y = max(maxs.y, w.y)
            maxs.z = max(maxs.z, w.z)
    size = maxs - mins
    center = (mins + maxs) * 0.5
    print(
        f"[{item_id}] meshes={mesh_count} "
        f"size=({size.x:.3f}, {size.y:.3f}, {size.z:.3f})m "
        f"center=({center.x:.3f}, {center.y:.3f}, {center.z:.3f})m "
        f"z=[{mins.z:.3f}, {maxs.z:.3f}]"
    )


if __name__ == "__main__":
    for item_id, fn in SPECIAL_ITEM_BUILDERS.items():
        clear_scene()
        fn()
        print_scene_bounds(item_id)
        out_glb = os.path.join(ITEMS_OUT, f"{item_id}.glb")
        export_glb(out_glb)
    print(f"BUILT ALL {len(SPECIAL_ITEM_BUILDERS)} SPECIAL MISSION-REWARD ITEMS SUCCESSFULLY!")
