"""Generate high-craft stylized 3D characters for Sunnybrook Elementary Trade-Up Game.
Creates the Player + 14 unique school NPCs (Students, Teachers, Administrators, Staff)
with clean hierarchical animation pivots (TorsoGroup, HeadGroup, ArmL, ArmR, LegL, LegR).
Characters face +Y in Blender -> -Z (forward) in Godot glTF.
"""
import os
import sys
import math
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common_utils import (
    clear_scene, make_mat, make_box, make_cylinder, make_sphere,
    make_capsule, make_torus, make_empty, export_glb, MODELS_DIR, BLEND_DIR,
)

CHAR_OUT = os.path.join(MODELS_DIR, "characters")


def add_hair(head_grp, style: str, hair_mat, accent_mat=None):
    """Sculpt expressive stylized hair around the character head (centered at z=0.20 inside HeadGroup)."""
    hz = 0.21
    # Base hair cap covering crown and back
    make_sphere("HairCap", radius=0.228, scale=(1.02, 1.04, 0.92), loc=(0, -0.025, hz + 0.045), mat=hair_mat, parent=head_grp)

    if style == "tousled":
        # Tousled 5th-grader tufts + side sweeps
        tufts = [
            (-0.11, 0.14, hz + 0.17, 0.085, (1.1, 1.0, 0.75)),
            (0.02, 0.16, hz + 0.19, 0.095, (1.2, 1.0, 0.75)),
            (0.13, 0.12, hz + 0.16, 0.080, (1.0, 1.0, 0.8)),
            (-0.18, 0.03, hz + 0.09, 0.075, (0.8, 1.1, 1.0)),
            (0.18, 0.03, hz + 0.09, 0.075, (0.8, 1.1, 1.0)),
            (0.0, -0.15, hz + 0.04, 0.12, (1.4, 0.8, 1.0)),
        ]
        for i, (x, y, z, r, sc) in enumerate(tufts):
            make_sphere(f"HairTuft{i}", radius=r, scale=sc, loc=(x, y, z), mat=hair_mat, parent=head_grp)
    elif style == "curly":
        for i in range(14):
            ang = i * (2 * math.pi / 14.0)
            rad = 0.19
            y = math.sin(ang) * rad - 0.01
            if y > 0.14:
                z = hz + 0.18
            else:
                z = hz + 0.12 + (i % 3) * 0.03
            make_sphere(f"Curl{i}", radius=0.078, loc=(math.cos(ang) * rad, y, z), mat=hair_mat, parent=head_grp)
        make_sphere("CurlTop", radius=0.11, scale=(1.2, 1.1, 0.8), loc=(0, 0.02, hz + 0.21), mat=hair_mat, parent=head_grp)
    elif style == "bob":
        # Stylized smooth bob framing cheeks
        make_capsule("BobL", radius=0.075, length=0.14, loc=(-0.185, -0.01, hz - 0.02), rot=(0, 0.12, 0), mat=hair_mat, parent=head_grp)
        make_capsule("BobR", radius=0.075, length=0.14, loc=(0.185, -0.01, hz - 0.02), rot=(0, -0.12, 0), mat=hair_mat, parent=head_grp)
        make_sphere("BobBack", radius=0.16, scale=(1.22, 0.72, 1.1), loc=(0, -0.14, hz - 0.02), mat=hair_mat, parent=head_grp)
        make_sphere("BangsL", radius=0.085, scale=(1.2, 0.7, 0.65), loc=(-0.08, 0.16, hz + 0.15), mat=hair_mat, parent=head_grp)
        make_sphere("BangsR", radius=0.085, scale=(1.2, 0.7, 0.65), loc=(0.08, 0.16, hz + 0.15), mat=hair_mat, parent=head_grp)
    elif style == "ponytail":
        make_sphere("Bangs", radius=0.09, scale=(1.6, 0.7, 0.65), loc=(0, 0.15, hz + 0.16), mat=hair_mat, parent=head_grp)
        tie_mat = accent_mat or make_mat("HairTie", "#E65040", roughness=0.5)
        make_torus("HairTie", major_r=0.048, minor_r=0.018, loc=(0, -0.21, hz + 0.08), rot=(math.radians(75), 0, 0), mat=tie_mat, parent=head_grp)
        make_capsule("Ponytail", radius=0.07, length=0.16, loc=(0, -0.27, hz - 0.02), rot=(math.radians(-22), 0, 0), mat=hair_mat, parent=head_grp)
    elif style == "bun":
        make_sphere("Bangs", radius=0.09, scale=(1.55, 0.72, 0.68), loc=(0, 0.15, hz + 0.15), mat=hair_mat, parent=head_grp)
        make_sphere("HairBun", radius=0.105, loc=(0, -0.20, hz + 0.14), mat=hair_mat, parent=head_grp)
        # Cute teacher pencil tucked in bun!
        pen_mat = make_mat("BunPencil", "#F2B632", roughness=0.4)
        make_cylinder("BunPencil", radius=0.010, depth=0.22, loc=(0.03, -0.20, hz + 0.15), rot=(0.2, 0.9, 0.2), mat=pen_mat, parent=head_grp)
    elif style == "neat_part":
        make_sphere("SideSweep", radius=0.10, scale=(1.5, 0.9, 0.65), loc=(0.04, 0.12, hz + 0.17), mat=hair_mat, parent=head_grp)
        make_sphere("SideLeft", radius=0.08, scale=(0.8, 1.1, 0.9), loc=(-0.18, 0.0, hz + 0.07), mat=hair_mat, parent=head_grp)
        make_sphere("SideRight", radius=0.08, scale=(0.8, 1.1, 0.9), loc=(0.18, 0.0, hz + 0.07), mat=hair_mat, parent=head_grp)
    elif style == "slick":
        make_sphere("SlickTop", radius=0.12, scale=(1.4, 1.4, 0.72), loc=(0, 0.03, hz + 0.17), mat=hair_mat, parent=head_grp)
        make_sphere("SlickFront", radius=0.085, scale=(1.4, 0.8, 0.7), loc=(0, 0.14, hz + 0.17), mat=hair_mat, parent=head_grp)
    elif style == "short_sporty":
        make_sphere("SportCrop", radius=0.22, scale=(1.01, 1.02, 0.85), loc=(0, -0.02, hz + 0.06), mat=hair_mat, parent=head_grp)
        make_sphere("SportPeak", radius=0.08, scale=(1.5, 0.8, 0.55), loc=(0, 0.13, hz + 0.18), mat=hair_mat, parent=head_grp)


def add_headgear(head_grp, headgear: str, mat_primary, mat_accent):
    hz = 0.21
    if headgear == "backwards_cap":
        make_sphere("CapCrown", radius=0.232, scale=(1.03, 1.05, 0.72), loc=(0, -0.01, hz + 0.09), mat=mat_primary, parent=head_grp)
        make_box("CapBrim", size=(0.24, 0.18, 0.025), loc=(0, -0.22, hz + 0.07), rot=(math.radians(-8), 0, 0), mat=mat_accent, bevel=0.01, parent=head_grp)
        make_sphere("CapBtn", radius=0.022, loc=(0, 0, hz + 0.26), mat=mat_accent, parent=head_grp)
    elif headgear == "work_cap":
        make_sphere("CapCrown", radius=0.232, scale=(1.03, 1.06, 0.70), loc=(0, -0.01, hz + 0.09), mat=mat_primary, parent=head_grp)
        make_box("CapBrim", size=(0.25, 0.18, 0.024), loc=(0, 0.21, hz + 0.07), rot=(math.radians(8), 0, 0), mat=mat_accent, bevel=0.01, parent=head_grp)
    elif headgear == "beret":
        make_sphere("Beret", radius=0.23, scale=(1.15, 1.15, 0.42), loc=(0.04, -0.02, hz + 0.21), rot=(0.12, -0.22, 0), mat=mat_primary, parent=head_grp)
        make_cylinder("BeretStem", radius=0.014, depth=0.04, loc=(0.04, -0.02, hz + 0.30), mat=mat_primary, parent=head_grp)
    elif headgear == "chef_hat":
        white = make_mat("ChefWhite", "#FAF9F5", roughness=0.72)
        make_cylinder("ChefBand", radius=0.205, radius2=0.215, depth=0.14, loc=(0, -0.01, hz + 0.17), mat=white, parent=head_grp)
        for i in range(6):
            ang = i * (2 * math.pi / 6.0)
            make_sphere(f"ChefPuff{i}", radius=0.115, loc=(math.cos(ang) * 0.12, math.sin(ang) * 0.12 - 0.01, hz + 0.29), mat=white, parent=head_grp)
        make_sphere("ChefTop", radius=0.14, loc=(0, -0.01, hz + 0.34), mat=white, parent=head_grp)


def add_glasses(head_grp, style: str, frame_mat):
    hz = 0.21
    lens_mat = make_mat("GlassLens", "#DFF4FA", roughness=0.05, metallic=0.1, alpha=0.35, coat=1.0)
    for sx, tag in [(-0.078, "L"), (0.078, "R")]:
        make_torus(f"GlassFrame{tag}", major_r=0.052, minor_r=0.009, loc=(sx, 0.212, hz + 0.025), rot=(math.radians(90), 0, 0), mat=frame_mat, parent=head_grp)
        make_cylinder(f"GlassLens{tag}", radius=0.048, depth=0.008, loc=(sx, 0.210, hz + 0.025), rot=(math.radians(90), 0, 0), mat=lens_mat, parent=head_grp)
    make_box("GlassBridge", size=(0.055, 0.012, 0.012), loc=(0, 0.215, hz + 0.032), mat=frame_mat, bevel=0.003, parent=head_grp)
    for sx, tag in [(-0.132, "L"), (0.132, "R")]:
        make_box(f"GlassArm{tag}", size=(0.01, 0.16, 0.012), loc=(sx, 0.13, hz + 0.028), mat=frame_mat, bevel=0.003, parent=head_grp)


def build_character(cfg: dict):
    """Build a complete stylized character and export to .glb + optional .blend."""
    clear_scene()
    name = cfg["id"]
    is_kid = cfg.get("is_kid", False)
    scale_h = 0.80 if is_kid else 1.0

    # Materials
    skin_mat = make_mat("Skin", cfg["skin"], roughness=0.52)
    cheek_mat = make_mat("Cheek", cfg.get("cheek", "#E88B7C"), roughness=0.60)
    hair_mat = make_mat("Hair", cfg["hair_color"], roughness=0.58)
    top_mat = make_mat("Top", cfg["top_color"], roughness=0.72, sheen=0.25)
    top2_mat = make_mat("TopAccent", cfg.get("top_accent", cfg["top_color"]), roughness=0.68, sheen=0.2)
    bottom_mat = make_mat("Bottom", cfg["bottom_color"], roughness=0.78)
    shoe_mat = make_mat("Shoe", cfg.get("shoe_color", "#2E3540"), roughness=0.45)
    sole_mat = make_mat("ShoeSole", "#F4F2EC", roughness=0.55)
    eye_white = make_mat("EyeWhite", "#FAFAF8", roughness=0.15, coat=0.6)
    eye_dark = make_mat("EyeDark", "#1A1D24", roughness=0.08, coat=0.9)
    eye_catch = make_mat("EyeCatch", "#FFFFFF", roughness=0.05, emission="#FFFFFF", emission_strength=0.4)
    mouth_mat = make_mat("Mouth", "#8E433D", roughness=0.55)

    root = make_empty(f"Char_{name}")

    # Vertical proportions (meters, feet on z=0)
    leg_len = 0.56 * scale_h
    hip_z = leg_len + 0.05 * scale_h
    torso_h = 0.52 * scale_h
    neck_z = hip_z + torso_h

    # --- LEGS (pivot at hip_z) ---
    for sx, tag in [(-0.105, "LegL"), (0.105, "LegR")]:
        leg_grp = make_empty(tag, loc=(sx, 0, hip_z), parent=root)
        # Upper + lower leg capsule
        make_capsule(
            f"{tag}_Mesh",
            radius=0.072 * (0.94 if is_kid else 1.0),
            length=leg_len - 0.14,
            loc=(0, 0, -leg_len * 0.45),
            mat=bottom_mat,
            parent=leg_grp,
        )
        # Sneaker / Dress shoe with sole
        shoe_z = -hip_z + 0.055
        make_box(f"{tag}_Shoe", size=(0.115, 0.21, 0.085), loc=(0, 0.035, shoe_z + 0.015), mat=shoe_mat, bevel=0.028, parent=leg_grp)
        make_box(f"{tag}_Sole", size=(0.122, 0.22, 0.032), loc=(0, 0.035, shoe_z - 0.030), mat=sole_mat, bevel=0.012, parent=leg_grp)

    # --- TORSO GROUP (pivot at hip_z for breathing & lean) ---
    torso_grp = make_empty("TorsoGroup", loc=(0, 0, hip_z), parent=root)

    # Pelvis / waist
    make_sphere("Pelvis", radius=0.185, scale=(1.05, 0.78, 0.65), loc=(0, 0, 0.02), mat=bottom_mat, parent=torso_grp)

    # Skirt option for teachers/staff
    if cfg.get("skirt", False):
        make_cylinder("Skirt", radius=0.25, radius2=0.19, depth=0.34 * scale_h, loc=(0, 0, -0.10 * scale_h), mat=bottom_mat, bevel=0.015, parent=torso_grp)

    # Main Torso (tapered stylized jacket/shirt)
    make_cylinder(
        "TorsoMain",
        radius=0.195,
        radius2=0.215,
        depth=torso_h,
        segments=24,
        loc=(0, 0, torso_h * 0.5),
        mat=top_mat,
        bevel=0.04,
        parent=torso_grp,
    )
    # Slightly flatten torso Y for natural human chest depth
    torso_obj = bpy.data.objects["TorsoMain"]
    torso_obj.scale = (1.05, 0.74, 1.0)

    # Shirt collar / undershirt V-panel
    if cfg.get("inner_shirt"):
        inner_mat = make_mat("InnerShirt", cfg["inner_shirt"], roughness=0.68)
        make_box("ShirtFront", size=(0.12, 0.06, torso_h * 0.78), loc=(0, 0.135, torso_h * 0.56), mat=inner_mat, bevel=0.015, parent=torso_grp)
        # Jacket lapels
        for sx in (-0.075, 0.075):
            make_box("Lapel", size=(0.06, 0.04, torso_h * 0.62), loc=(sx, 0.145, torso_h * 0.62), rot=(0, 0, -0.15 if sx < 0 else 0.15), mat=top2_mat, bevel=0.01, parent=torso_grp)

    # Tie (Principal / VP)
    if cfg.get("tie_color"):
        tie_mat = make_mat("Tie", cfg["tie_color"], roughness=0.38, sheen=0.4)
        make_box("TieKnot", size=(0.052, 0.04, 0.048), loc=(0, 0.165, torso_h * 0.87), mat=tie_mat, bevel=0.01, parent=torso_grp)
        make_box("TieBlade", size=(0.056, 0.024, torso_h * 0.52), loc=(0, 0.168, torso_h * 0.56), mat=tie_mat, bevel=0.008, parent=torso_grp)

    # Bowtie (Mr. Finch)
    if cfg.get("bowtie_color"):
        bt_mat = make_mat("BowTie", cfg["bowtie_color"], roughness=0.45)
        make_box("BowL", size=(0.055, 0.025, 0.038), loc=(-0.038, 0.168, torso_h * 0.90), rot=(0, 0.2, 0), mat=bt_mat, bevel=0.008, parent=torso_grp)
        make_box("BowR", size=(0.055, 0.025, 0.038), loc=(0.038, 0.168, torso_h * 0.90), rot=(0, -0.2, 0), mat=bt_mat, bevel=0.008, parent=torso_grp)
        make_sphere("BowMid", radius=0.02, loc=(0, 0.172, torso_h * 0.90), mat=bt_mat, parent=torso_grp)

    # Apron (Chef Rosa)
    if cfg.get("apron"):
        apron_mat = make_mat("Apron", "#FAF8F2", roughness=0.72)
        make_box("ApronBib", size=(0.24, 0.04, torso_h * 0.76), loc=(0, 0.155, torso_h * 0.44), mat=apron_mat, bevel=0.012, parent=torso_grp)
        make_box("ApronSkirt", size=(0.34, 0.16, 0.26), loc=(0, 0.10, -0.08), mat=apron_mat, bevel=0.02, parent=torso_grp)
        neck_mat = make_mat("ChefKerchief", "#C83834", roughness=0.55)
        make_torus("Kerchief", major_r=0.11, minor_r=0.028, loc=(0, 0.02, torso_h * 0.94), mat=neck_mat, parent=torso_grp)

    # Overalls (Custodian Gus)
    if cfg.get("overalls"):
        ov_mat = make_mat("Overalls", "#2E547A", roughness=0.76)
        brass = make_mat("BrassBtn", "#E4B844", roughness=0.22, metallic=0.92)
        make_box("OverallBib", size=(0.24, 0.045, torso_h * 0.72), loc=(0, 0.15, torso_h * 0.44), mat=ov_mat, bevel=0.012, parent=torso_grp)
        for sx in (-0.095, 0.095):
            make_box("Strap", size=(0.042, 0.18, 0.03), loc=(sx, 0.05, torso_h * 0.96), mat=ov_mat, bevel=0.008, parent=torso_grp)
            make_cylinder("BrassBtn", radius=0.016, depth=0.015, loc=(sx, 0.175, torso_h * 0.76), rot=(math.radians(90), 0, 0), mat=brass, parent=torso_grp)
        # Brass keychain at hip!
        make_torus("GusKeyRing", major_r=0.038, minor_r=0.008, loc=(0.21, 0.06, 0.05), rot=(0, math.radians(80), 0), mat=brass, parent=torso_grp)

    # Stethoscope (Nurse Penny)
    if cfg.get("stethoscope"):
        steth_mat = make_mat("StethTube", "#2C3848", roughness=0.35)
        chrome = make_mat("Chrome", "#DCE4EC", roughness=0.16, metallic=0.94)
        make_torus("StethNeck", major_r=0.135, minor_r=0.014, loc=(0, 0.03, torso_h * 0.90), rot=(math.radians(22), 0, 0), mat=steth_mat, parent=torso_grp)
        make_cylinder("StethDisc", radius=0.032, depth=0.016, loc=(0.08, 0.175, torso_h * 0.56), rot=(math.radians(90), 0, 0), mat=chrome, parent=torso_grp)

    # Lanyard / Whistle / Badge
    if cfg.get("lanyard_color"):
        lan_mat = make_mat("Lanyard", cfg["lanyard_color"], roughness=0.5)
        make_torus("LanyardStrap", major_r=0.125, minor_r=0.011, loc=(0, 0.06, torso_h * 0.78), rot=(math.radians(52), 0, 0), mat=lan_mat, parent=torso_grp)
        if cfg.get("whistle"):
            chrome = make_mat("WhistleChrome", "#E4ECF2", roughness=0.12, metallic=0.96)
            make_cylinder("Whistle", radius=0.022, depth=0.048, loc=(0, 0.178, torso_h * 0.52), rot=(0, math.radians(90), 0), mat=chrome, parent=torso_grp)
        else:
            badge_mat = make_mat("IDBadge", "#FAF8F0", roughness=0.25, coat=0.5)
            make_box("IDBadge", size=(0.068, 0.012, 0.09), loc=(0, 0.175, torso_h * 0.50), mat=badge_mat, bevel=0.004, parent=torso_grp)

    # Backpack (Player & selected students)
    if cfg.get("backpack_color"):
        bp_mat = make_mat("Backpack", cfg["backpack_color"], roughness=0.62)
        bp_acc = make_mat("BackpackTrim", cfg.get("backpack_accent", "#F2C14E"), roughness=0.52)
        make_box("BackpackMain", size=(0.28, 0.16, 0.34 * scale_h), loc=(0, -0.20, torso_h * 0.54), mat=bp_mat, bevel=0.042, parent=torso_grp)
        make_box("BackpackPocket", size=(0.22, 0.07, 0.16 * scale_h), loc=(0, -0.28, torso_h * 0.38), mat=bp_acc, bevel=0.025, parent=torso_grp)
        for sx in (-0.11, 0.11):
            make_box("BpStrap", size=(0.04, 0.24, 0.025), loc=(sx, -0.06, torso_h * 0.94), mat=bp_mat, bevel=0.008, parent=torso_grp)

    # Hoodie pocket / varsity stripes
    if cfg.get("hoodie_pocket"):
        make_box("HoodiePocket", size=(0.22, 0.04, 0.11), loc=(0, 0.155, torso_h * 0.24), mat=top2_mat, bevel=0.015, parent=torso_grp)

    # --- ARMS (pivot at shoulder) ---
    arm_len = 0.44 * scale_h
    sh_z = torso_h * 0.86
    sleeve_mat = top2_mat if cfg.get("contrast_sleeves") else top_mat
    for sx, tag in [(-0.245, "ArmL"), (0.245, "ArmR")]:
        arm_grp = make_empty(tag, loc=(sx, 0, sh_z), parent=torso_grp)
        make_sphere(f"{tag}_Shoulder", radius=0.074, loc=(0, 0, 0), mat=sleeve_mat, parent=arm_grp)
        make_capsule(f"{tag}_Upper", radius=0.058, length=arm_len * 0.52, loc=(0, 0, -arm_len * 0.36), mat=sleeve_mat, parent=arm_grp)
        # Forearm (skin for short sleeve, sleeve otherwise)
        fore_mat = skin_mat if cfg.get("short_sleeves") else sleeve_mat
        make_capsule(f"{tag}_Lower", radius=0.050, length=arm_len * 0.35, loc=(0, 0, -arm_len * 0.72), mat=fore_mat, parent=arm_grp)
        # Stylized hand
        make_sphere(f"{tag}_Hand", radius=0.055, loc=(0, 0.01, -arm_len * 0.95), mat=skin_mat, parent=arm_grp)

    # --- HEAD GROUP (pivot at neck_z inside torso_grp) ---
    head_grp = make_empty("HeadGroup", loc=(0, 0, torso_h + 0.02), parent=torso_grp)
    # Neck
    make_cylinder("Neck", radius=0.062, depth=0.10, loc=(0, 0, 0.03), mat=skin_mat, parent=head_grp)
    # Expressive rounded stylized head (slightly larger for kids!)
    head_scale = 1.04 if is_kid else 0.98
    hz = 0.21
    make_sphere("Head", radius=0.215 * head_scale, scale=(0.98, 0.96, 1.02), loc=(0, 0, hz), mat=skin_mat, parent=head_grp)
    # Ears
    for sx in (-0.205 * head_scale, 0.205 * head_scale):
        make_sphere("Ear", radius=0.044, scale=(0.55, 0.85, 1.0), loc=(sx, -0.01, hz - 0.005), mat=skin_mat, parent=head_grp)

    # Expressive Eyes (sclera + dark iris + white sparkle catchlight!)
    for sx, tag in [(-0.074, "L"), (0.074, "R")]:
        make_sphere(f"EyeWhite{tag}", radius=0.038, scale=(0.92, 0.52, 1.12), loc=(sx, 0.188 * head_scale, hz + 0.022), mat=eye_white, parent=head_grp)
        make_sphere(f"EyeIris{tag}", radius=0.025, scale=(0.9, 0.55, 1.15), loc=(sx, 0.201 * head_scale, hz + 0.022), mat=eye_dark, parent=head_grp)
        make_sphere(f"EyeCatch{tag}", radius=0.009, loc=(sx + 0.009, 0.212 * head_scale, hz + 0.034), mat=eye_catch, parent=head_grp)
        # Eyebrows
        brow_tilt = cfg.get("brow_tilt", 0.08) * (1 if sx > 0 else -1)
        make_box(f"Brow{tag}", size=(0.062, 0.018, 0.016), loc=(sx, 0.195 * head_scale, hz + 0.082), rot=(0, brow_tilt, 0), mat=hair_mat, bevel=0.006, parent=head_grp)

    # Cute stylized nose
    make_sphere("Nose", radius=0.024, scale=(0.9, 1.0, 0.82), loc=(0, 0.210 * head_scale, hz - 0.018), mat=skin_mat, parent=head_grp)

    # Rosy cheeks
    for sx in (-0.112, 0.112):
        make_sphere("Cheek", radius=0.026, scale=(1.1, 0.35, 0.72), loc=(sx, 0.182 * head_scale, hz - 0.024), mat=cheek_mat, parent=head_grp)

    # Warm smile (curved torus arc tucked into face)
    make_torus("Smile", major_r=0.036, minor_r=0.0085, loc=(0, 0.192 * head_scale, hz - 0.056), rot=(math.radians(82), 0, 0), scale=(1.1, 0.55, 0.65), mat=mouth_mat, parent=head_grp)

    # Facial hair (Mustache / Beard)
    if cfg.get("mustache"):
        make_sphere("StacheL", radius=0.034, scale=(1.3, 0.65, 0.65), loc=(-0.032, 0.206 * head_scale, hz - 0.044), rot=(0, 0.2, 0), mat=hair_mat, parent=head_grp)
        make_sphere("StacheR", radius=0.034, scale=(1.3, 0.65, 0.65), loc=(0.032, 0.206 * head_scale, hz - 0.044), rot=(0, -0.2, 0), mat=hair_mat, parent=head_grp)
    if cfg.get("beard"):
        make_sphere("Beard", radius=0.145, scale=(1.1, 0.85, 0.62), loc=(0, 0.085 * head_scale, hz - 0.105), mat=hair_mat, parent=head_grp)

    # Hair
    add_hair(head_grp, cfg.get("hair_style", "tousled"), hair_mat, top2_mat)

    # Headgear
    if cfg.get("headgear"):
        hg_mat1 = make_mat("HatPrimary", cfg.get("hat_color", cfg["top_color"]), roughness=0.65)
        hg_mat2 = make_mat("HatAccent", cfg.get("hat_accent", "#F2C14E"), roughness=0.58)
        add_headgear(head_grp, cfg["headgear"], hg_mat1, hg_mat2)

    # Glasses
    if cfg.get("glasses"):
        g_mat = make_mat("GlassFrame", cfg.get("glasses_color", "#2C2623"), roughness=0.25, metallic=0.35)
        add_glasses(head_grp, cfg["glasses"], g_mat)

    out_glb = os.path.join(CHAR_OUT, f"{name}.glb")
    out_blend = os.path.join(BLEND_DIR, "characters", f"{name}.blend") if name in ("player", "npc_vance", "npc_maple", "npc_rosa") else None
    export_glb(out_glb, out_blend)


CHARACTERS = [
    # --- PLAYER (5th Grade Protagonist) ---
    {
        "id": "player", "is_kid": True,
        "skin": "#F2C6A0", "hair_color": "#4E3222", "hair_style": "tousled",
        "top_color": "#1E6F78", "top_accent": "#F4EFE2", "contrast_sleeves": True,
        "bottom_color": "#344A68", "shoe_color": "#D94B3D",
        "backpack_color": "#E69F30", "backpack_accent": "#C94A38",
    },
    # --- 5 STUDENTS ---
    {
        "id": "npc_leo", "is_kid": True,
        "skin": "#E6B48A", "hair_color": "#2E2018", "hair_style": "short_sporty",
        "top_color": "#D94B38", "top_accent": "#3C5E8A", "inner_shirt": "#F6E7C8",
        "bottom_color": "#3A495C", "shoe_color": "#2A2E35",
        "headgear": "backwards_cap", "hat_color": "#2E547A", "hat_accent": "#F2C14E",
        "lanyard_color": "#F2C14E",
    },
    {
        "id": "npc_maya", "is_kid": True,
        "skin": "#C68863", "hair_color": "#1E1918", "hair_style": "bob",
        "top_color": "#E8B63E", "top_accent": "#D45C4A", "hoodie_pocket": True,
        "bottom_color": "#394D63", "shoe_color": "#467A78",
        "headgear": "beret", "hat_color": "#C44545",
        "backpack_color": "#4E8A82", "backpack_accent": "#F4D06F",
    },
    {
        "id": "npc_toby", "is_kid": True,
        "skin": "#F5CBB0", "hair_color": "#B35A2C", "hair_style": "curly",
        "top_color": "#2F6D4F", "top_accent": "#25573F", "hoodie_pocket": True,
        "bottom_color": "#4E4A44", "shoe_color": "#E6822E",
    },
    {
        "id": "npc_chloe", "is_kid": True,
        "skin": "#8E593C", "hair_color": "#1B1615", "hair_style": "ponytail",
        "top_color": "#E25C4A", "top_accent": "#FAF7F0", "short_sleeves": True,
        "bottom_color": "#2B3A4E", "shoe_color": "#2C8C82",
    },
    {
        "id": "npc_sam", "is_kid": True,
        "skin": "#EED0B4", "hair_color": "#3B281E", "hair_style": "neat_part",
        "top_color": "#2E466E", "top_accent": "#24395C", "inner_shirt": "#F4F1EA",
        "bottom_color": "#6B5E4E", "shoe_color": "#4A3A2E",
        "glasses": "round", "glasses_color": "#2A2420",
        "backpack_color": "#8C5A3C", "backpack_accent": "#D9A84E",
    },
    # --- 3 TEACHERS ---
    {
        "id": "npc_maple", "is_kid": False,
        "skin": "#F0C4A2", "hair_color": "#8C4828", "hair_style": "bun",
        "top_color": "#C96A4B", "top_accent": "#B55A3E", "inner_shirt": "#FAF5EA",
        "bottom_color": "#3F5852", "skirt": True, "shoe_color": "#5C3D2E",
        "glasses": "round", "glasses_color": "#6B3E26",
        "lanyard_color": "#2E7873",
    },
    {
        "id": "npc_finch", "is_kid": False,
        "skin": "#E8BFA0", "hair_color": "#7E7A74", "hair_style": "neat_part",
        "top_color": "#6B6B48", "top_accent": "#585838", "inner_shirt": "#F4EFE2",
        "bottom_color": "#4A4035", "shoe_color": "#3A2A20",
        "bowtie_color": "#9E2E2B", "mustache": True,
        "glasses": "round", "glasses_color": "#C49A3A",
    },
    {
        "id": "npc_rivera", "is_kid": False,
        "skin": "#B97D56", "hair_color": "#1E1A18", "hair_style": "short_sporty",
        "top_color": "#243F6B", "top_accent": "#E8B030", "contrast_sleeves": True,
        "bottom_color": "#222C3C", "shoe_color": "#E84B3C",
        "lanyard_color": "#1E1E22", "whistle": True,
    },
    # --- 3 ADMINISTRATORS ---
    {
        "id": "npc_vance", "is_kid": False,
        "skin": "#9E6948", "hair_color": "#8E939C", "hair_style": "slick",
        "top_color": "#222C3E", "top_accent": "#1B2332", "inner_shirt": "#FAF9F5",
        "bottom_color": "#1E2636", "shoe_color": "#1B1918",
        "tie_color": "#9E242E", "beard": True, "mustache": True,
        "glasses": "round", "glasses_color": "#E6B846",
    },
    {
        "id": "npc_grant", "is_kid": False,
        "skin": "#ECC1A1", "hair_color": "#3A2C22", "hair_style": "slick",
        "top_color": "#3C4B5C", "top_accent": "#323F4E", "inner_shirt": "#F5F4EE",
        "bottom_color": "#2B3440", "shoe_color": "#22201E",
        "tie_color": "#D98A2B", "brow_tilt": -0.14,
        "lanyard_color": "#2B3A52",
    },
    {
        "id": "npc_evelyn", "is_kid": False,
        "skin": "#E6B593", "hair_color": "#5A3828", "hair_style": "bob",
        "top_color": "#266D73", "top_accent": "#1E5B61", "inner_shirt": "#FAF5E8",
        "bottom_color": "#2B3642", "skirt": True, "shoe_color": "#2A2524",
        "glasses": "round", "glasses_color": "#8E2A3A",
        "lanyard_color": "#D9A843",
    },
    # --- 3 OTHER STAFF MEMBERS ---
    {
        "id": "npc_rosa", "is_kid": False,
        "skin": "#C88A60", "hair_color": "#281D18", "hair_style": "bun",
        "top_color": "#5B95B8", "top_accent": "#5B95B8", "short_sleeves": True,
        "bottom_color": "#333D4B", "shoe_color": "#2E2E32",
        "apron": True, "headgear": "chef_hat",
    },
    {
        "id": "npc_gus", "is_kid": False,
        "skin": "#E4B28E", "hair_color": "#6E5D4F", "hair_style": "short_sporty",
        "top_color": "#C97E32", "top_accent": "#B36A24",
        "bottom_color": "#2E547A", "shoe_color": "#4E3422",
        "overalls": True, "mustache": True,
        "headgear": "work_cap", "hat_color": "#264666", "hat_accent": "#D9A43B",
    },
    {
        "id": "npc_penny", "is_kid": False,
        "skin": "#F4CCB0", "hair_color": "#C48A3B", "hair_style": "ponytail",
        "top_color": "#52A89C", "top_accent": "#46968A", "short_sleeves": True,
        "bottom_color": "#46968A", "shoe_color": "#F0EFEA",
        "stethoscope": True, "lanyard_color": "#D94444",
    },
]

if __name__ == "__main__":
    for c in CHARACTERS:
        build_character(c)
    print(f"BUILT ALL {len(CHARACTERS)} CHARACTERS SUCCESSFULLY!")
