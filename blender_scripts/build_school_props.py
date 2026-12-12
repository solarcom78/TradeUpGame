"""Generate modular high-craft 3D props & furniture (.glb) for Sunnybrook Elementary School.
All props rest cleanly on z=0 in Blender (-> y=0 in Godot) and face +Y in Blender (-> -Z in Godot).
"""
import os
import sys
import math
import random
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common_utils import (
    clear_scene, make_mat, make_box, make_cylinder, make_sphere,
    make_capsule, make_torus, make_lathe, export_glb,
    MODELS_DIR, BLEND_DIR, TEXTURES_DIR,
)

PROPS_OUT = os.path.join(MODELS_DIR, "props")


def build_locker_bank():
    """3-bay classic school teal-blue steel lockers with vents, dials, handles & trim."""
    teal = make_mat("LockerTeal", "#3C7B88", roughness=0.34, metallic=0.45, coat=0.3)
    teal_dark = make_mat("LockerDark", "#2A5A64", roughness=0.40, metallic=0.5)
    chrome = make_mat("LockerChrome", "#DCE4EC", roughness=0.14, metallic=0.95)
    base_m = make_mat("LockerBase", "#2B323A", roughness=0.55, metallic=0.3)
    plate = make_mat("LockerPlate", "#F4EFE2", roughness=0.30)

    # Bottom plinth & sloped top cap (width 1.5m, depth 0.48m, height 1.95m)
    make_box("Plinth", size=(1.50, 0.44, 0.12), loc=(0, 0, 0.06), mat=base_m, bevel=0.008)
    make_box("Body", size=(1.50, 0.46, 1.78), loc=(0, 0, 1.01), mat=teal_dark, bevel=0.012)
    make_box("TopCap", size=(1.54, 0.50, 0.06), loc=(0, 0.01, 1.93), mat=teal_dark, bevel=0.012)

    for i in range(3):
        x = -0.50 + i * 0.50
        # Recessed door panel
        make_box(f"Door{i}", size=(0.45, 0.035, 1.70), loc=(x, 0.23, 1.01), mat=teal, bevel=0.010)
        # Number plate
        make_box(f"NumPlate{i}", size=(0.11, 0.014, 0.055), loc=(x, 0.252, 1.72), mat=plate, bevel=0.003)
        # Upper & lower vent louvers
        for vz in (1.58, 1.53, 1.48, 0.36, 0.31, 0.26):
            make_box(f"Vent_{i}_{vz}", size=(0.28, 0.014, 0.018), loc=(x, 0.250, vz), mat=teal_dark, bevel=0.003)
        # Chrome handle & combination dial
        make_box(f"Handle{i}", size=(0.036, 0.035, 0.14), loc=(x + 0.16, 0.258, 1.05), mat=chrome, bevel=0.006)
        make_cylinder(f"Dial{i}", radius=0.026, depth=0.024, loc=(x + 0.16, 0.256, 1.22), rot=(math.radians(90), 0, 0), mat=base_m, bevel=0.003)
        make_cylinder(f"DialKnob{i}", radius=0.014, depth=0.032, loc=(x + 0.16, 0.262, 1.22), rot=(math.radians(90), 0, 0), mat=chrome)


def build_student_desk_chair():
    """Honey-oak rounded 5th-grade student desk + matching classroom chair + notebook & pencil."""
    oak = make_mat("DeskOak", "#D69E5E", roughness=0.38, coat=0.25)
    steel = make_mat("DeskSteel", "#5E6873", roughness=0.28, metallic=0.82)
    basket = make_mat("DeskBasket", "#3B4652", roughness=0.45, metallic=0.6)
    seat = make_mat("ChairTeal", "#3A7C89", roughness=0.42, coat=0.2)
    nb = make_mat("NotebookBlue", "#3A6EA8", roughness=0.6)
    paper = make_mat("PaperWhite", "#FAF8F2", roughness=0.72)
    pencil = make_mat("PencilYellow", "#F2BD34", roughness=0.4)

    # Desk tabletop (0.76m x 0.54m at height 0.70m)
    make_box("DeskTop", size=(0.78, 0.54, 0.036), loc=(0, 0.10, 0.70), mat=oak, bevel=0.014)
    make_box("BookBox", size=(0.66, 0.44, 0.12), loc=(0, 0.10, 0.62), mat=basket, bevel=0.010)
    for sx in (-0.33, 0.33):
        for sy in (-0.12, 0.32):
            make_cylinder(f"DLeg_{sx}_{sy}", radius=0.018, depth=0.68, loc=(sx, sy, 0.34), mat=steel)
    # Notebook & pencil on desk
    make_box("Notebook", size=(0.22, 0.28, 0.018), loc=(-0.12, 0.10, 0.728), rot=(0, 0, 0.14), mat=nb, bevel=0.004)
    make_box("Paper", size=(0.18, 0.24, 0.006), loc=(0.14, 0.12, 0.722), rot=(0, 0, -0.10), mat=paper, bevel=0.002)
    make_cylinder("Pencil", radius=0.006, depth=0.16, loc=(0.22, 0.08, 0.725), rot=(0, math.radians(90), 0.3), mat=pencil)

    # Matching Student Chair tucked slightly behind desk (y = -0.34)
    cy = -0.34
    make_box("ChairSeat", size=(0.42, 0.40, 0.032), loc=(0, cy, 0.42), mat=seat, bevel=0.014)
    make_box("ChairBack", size=(0.42, 0.032, 0.28), loc=(0, cy - 0.19, 0.68), rot=(0.10, 0, 0), mat=seat, bevel=0.012)
    for sx in (-0.17, 0.17):
        make_cylinder(f"BackPost{sx}", radius=0.014, depth=0.28, loc=(sx, cy - 0.18, 0.54), mat=steel)
        for sy in (-0.16, 0.16):
            make_cylinder(f"CLeg_{sx}_{sy}", radius=0.014, depth=0.42, loc=(sx, cy + sy, 0.21), mat=steel)


def build_teacher_desk():
    """Substantial warm oak teacher desk with drawers, red apple, lamp & graded papers."""
    oak = make_mat("TeacherOak", "#A96E3C", roughness=0.38, coat=0.25)
    oak_d = make_mat("TeacherOakDark", "#7D4E28", roughness=0.42)
    brass = make_mat("DeskBrass", "#E4B844", roughness=0.20, metallic=0.92)
    apple = make_mat("AppleRed", "#D9322C", roughness=0.16, coat=0.9)
    leaf = make_mat("AppleLeaf", "#3E8C44", roughness=0.4)
    paper = make_mat("StackPaper", "#FAF7EE", roughness=0.72)
    shade = make_mat("LampShade", "#2C6B5C", roughness=0.22, coat=0.6)
    bulb = make_mat("LampBulb", "#FFF1C8", roughness=0.2, emission="#FFE6A3", emission_strength=1.5)

    make_box("Top", size=(1.65, 0.85, 0.055), loc=(0, 0, 0.76), mat=oak, bevel=0.016)
    make_box("ModestyPanel", size=(1.50, 0.04, 0.56), loc=(0, 0.34, 0.44), mat=oak_d, bevel=0.008)
    for sx in (-0.58, 0.58):
        make_box(f"Pedestal{sx}", size=(0.42, 0.76, 0.72), loc=(sx, 0, 0.36), mat=oak, bevel=0.012)
        for dz in (0.18, 0.40, 0.60):
            make_box(f"Drawer_{sx}_{dz}", size=(0.36, 0.03, 0.16), loc=(sx, -0.38, dz), mat=oak_d, bevel=0.006)
            make_box(f"Pull_{sx}_{dz}", size=(0.11, 0.025, 0.018), loc=(sx, -0.40, dz), mat=brass, bevel=0.004)
    # Iconic shiny red apple on desk!
    make_sphere("Apple", radius=0.052, scale=(1.0, 1.0, 0.92), loc=(0.48, 0.18, 0.835), mat=apple)
    make_sphere("AppleLeaf", radius=0.022, scale=(1.4, 0.6, 0.3), loc=(0.50, 0.18, 0.892), rot=(0, 0.4, 0.5), mat=leaf)
    # Graded papers stack
    make_box("Papers1", size=(0.24, 0.30, 0.045), loc=(-0.38, 0.05, 0.81), rot=(0, 0, 0.12), mat=paper, bevel=0.003)
    make_box("Papers2", size=(0.24, 0.30, 0.018), loc=(-0.35, 0.07, 0.842), rot=(0, 0, -0.08), mat=paper, bevel=0.003)
    # Banker's desk lamp
    make_cylinder("LampBase", radius=0.085, depth=0.025, loc=(-0.62, 0.22, 0.80), mat=brass, bevel=0.005)
    make_cylinder("LampStem", radius=0.014, depth=0.28, loc=(-0.62, 0.22, 0.94), mat=brass)
    make_box("LampShade", size=(0.22, 0.12, 0.085), loc=(-0.62, 0.18, 1.09), rot=(0.22, 0, 0), mat=shade, bevel=0.018)
    make_sphere("LampGlow", radius=0.035, loc=(-0.62, 0.18, 1.05), mat=bulb)


def build_chalkboard():
    """Wide classroom slate-green chalkboard with custom chalk art texture, oak frame & chalk tray."""
    oak = make_mat("ChalkOak", "#9E6636", roughness=0.40)
    board = make_mat(
        "ChalkSurface", "#244035", roughness=0.82,
        tex_path=os.path.join(TEXTURES_DIR, "chalkboard_albedo.png"),
        rough_path=os.path.join(TEXTURES_DIR, "chalkboard_roughness.png"),
    )
    felt = make_mat("EraserFelt", "#383430", roughness=0.92)
    chalk_w = make_mat("ChalkW", "#F8F8F4", roughness=0.85)
    chalk_y = make_mat("ChalkY", "#F5D462", roughness=0.85)

    # Centered at y=0, resting with bottom of board at z=0.95 (wall mounted height)
    bz = 1.65
    make_box("BoardFace", size=(3.80, 0.04, 1.38), loc=(0, 0.01, bz), mat=board, bevel=0.004)
    # Frame rails
    make_box("FrameTop", size=(3.94, 0.08, 0.08), loc=(0, 0.02, bz + 0.72), mat=oak, bevel=0.010)
    make_box("FrameBot", size=(3.96, 0.16, 0.07), loc=(0, 0.06, bz - 0.72), mat=oak, bevel=0.010)
    make_box("FrameL", size=(0.08, 0.08, 1.50), loc=(-1.93, 0.02, bz), mat=oak, bevel=0.010)
    make_box("FrameR", size=(0.08, 0.08, 1.50), loc=(1.93, 0.02, bz), mat=oak, bevel=0.010)
    # Chalk sticks & felt eraser on tray
    make_box("Eraser", size=(0.14, 0.055, 0.045), loc=(-0.75, 0.09, bz - 0.66), mat=felt, bevel=0.006)
    make_cylinder("Chalk1", radius=0.008, depth=0.09, loc=(0.35, 0.09, bz - 0.675), rot=(0, math.radians(90), 0.1), mat=chalk_w)
    make_cylinder("Chalk2", radius=0.008, depth=0.08, loc=(0.52, 0.10, bz - 0.675), rot=(0, math.radians(90), -0.15), mat=chalk_y)


def build_bookshelf():
    """Tall warm oak library/classroom bookshelf packed with varied colorful books."""
    oak = make_mat("ShelfOak", "#A66E3E", roughness=0.42)
    oak_b = make_mat("ShelfBack", "#82522B", roughness=0.48)
    book_cols = ["#C93E36", "#2B668E", "#3B8258", "#E6A832", "#7C4B8E", "#D66B36", "#2C8A82", "#A63A54"]
    book_mats = [make_mat(f"BookMat{i}", c, roughness=0.58) for i, c in enumerate(book_cols)]

    w, d, h = 1.40, 0.38, 1.95
    make_box("Back", size=(w, 0.03, h), loc=(0, -d * 0.45, h * 0.5), mat=oak_b, bevel=0.004)
    make_box("SideL", size=(0.05, d, h), loc=(-w * 0.5 + 0.025, 0, h * 0.5), mat=oak, bevel=0.008)
    make_box("SideR", size=(0.05, d, h), loc=(w * 0.5 - 0.025, 0, h * 0.5), mat=oak, bevel=0.008)
    make_box("Crown", size=(w + 0.06, d + 0.04, 0.07), loc=(0, 0.01, h - 0.02), mat=oak, bevel=0.010)

    rng = random.Random(42)
    shelf_zs = [0.06, 0.45, 0.84, 1.23, 1.60]
    for s_idx, sz in enumerate(shelf_zs):
        make_box(f"Shelf{s_idx}", size=(w - 0.08, d - 0.03, 0.036), loc=(0, 0, sz), mat=oak, bevel=0.006)
        if s_idx < len(shelf_zs) - 1:
            x = -w * 0.5 + 0.09
            b_idx = 0
            while x < w * 0.5 - 0.14:
                if rng.random() < 0.12:
                    x += 0.08  # occasional cozy gap
                    continue
                bw = rng.uniform(0.032, 0.056)
                bh = rng.uniform(0.22, 0.31)
                bd = rng.uniform(0.18, 0.25)
                tilt = rng.uniform(-0.14, 0.14) if rng.random() < 0.15 else 0.0
                bm = book_mats[(s_idx * 7 + b_idx) % len(book_mats)]
                make_box(f"Bk_{s_idx}_{b_idx}", size=(bw, bd, bh), loc=(x + bw * 0.5, 0.02, sz + 0.02 + bh * 0.5), rot=(0, tilt, 0), mat=bm, bevel=0.004)
                x += bw + 0.006
                b_idx += 1


def build_trophy_case():
    """Glass-fronted oak hallway display cabinet showcasing school plaques, cups & ribbons."""
    oak = make_mat("CaseOak", "#8F5A30", roughness=0.36, coat=0.25)
    velvet = make_mat("CaseVelvet", "#1D4454", roughness=0.86)
    glass = make_mat("CaseGlass", "#E2F4FA", roughness=0.04, metallic=0.1, alpha=0.24, coat=1.0)
    gold = make_mat("MiniGold", "#F2C438", roughness=0.14, metallic=0.96)
    silver = make_mat("MiniSilver", "#DCE4EC", roughness=0.14, metallic=0.96)
    ribbon = make_mat("BlueRibbon", "#2C64B8", roughness=0.55)

    w, d, h = 2.10, 0.52, 2.05
    make_box("BaseCab", size=(w, d, 0.65), loc=(0, 0, 0.325), mat=oak, bevel=0.012)
    make_box("BackPanel", size=(w - 0.08, 0.04, 1.32), loc=(0, -d * 0.44, 1.31), mat=velvet, bevel=0.004)
    make_box("TopCrown", size=(w + 0.08, d + 0.06, 0.10), loc=(0, 0.01, h - 0.04), mat=oak, bevel=0.012)
    for sx in (-w * 0.5 + 0.04, w * 0.5 - 0.04):
        make_box(f"Pillar{sx}", size=(0.08, d, 1.36), loc=(sx, 0, 1.32), mat=oak, bevel=0.008)
    # Glass shelves & front pane
    for sz in (1.08, 1.52):
        make_box(f"GlassShelf{sz}", size=(w - 0.16, d - 0.12, 0.018), loc=(0, 0, sz), mat=glass, bevel=0.003)
    make_box("FrontGlass", size=(w - 0.16, 0.016, 1.30), loc=(0, d * 0.46, 1.32), mat=glass)
    # Mini display trophies & ribbons inside
    for i, (tx, tz, tm) in enumerate([(-0.62, 0.72, gold), (0.0, 0.72, silver), (0.62, 0.72, gold), (-0.45, 1.15, silver), (0.45, 1.15, gold), (0.0, 1.58, gold)]):
        make_cylinder(f"CupBase{i}", radius=0.055, depth=0.08, loc=(tx, 0, tz + 0.04), mat=oak)
        make_cylinder(f"CupTop{i}", radius=0.035, radius2=0.075, depth=0.18, loc=(tx, 0, tz + 0.17), mat=tm)
    for rx in (-0.75, 0.75):
        make_cylinder(f"Rosette{rx}", radius=0.065, depth=0.02, loc=(rx, -0.18, 1.72), rot=(math.radians(90), 0, 0), mat=ribbon)


def build_bulletin_board():
    """Wood-framed cork bulletin board with custom pinned flyers texture."""
    oak = make_mat("BoardOak", "#A46B38", roughness=0.40)
    cork = make_mat("CorkFace", "#B48252", roughness=0.86, tex_path=os.path.join(TEXTURES_DIR, "corkboard_albedo.png"))
    bz = 1.55
    make_box("Cork", size=(2.20, 0.03, 1.12), loc=(0, 0.01, bz), mat=cork, bevel=0.003)
    make_box("Top", size=(2.30, 0.06, 0.06), loc=(0, 0.02, bz + 0.58), mat=oak, bevel=0.008)
    make_box("Bot", size=(2.30, 0.06, 0.06), loc=(0, 0.02, bz - 0.58), mat=oak, bevel=0.008)
    make_box("Left", size=(0.06, 0.06, 1.20), loc=(-1.12, 0.02, bz), mat=oak, bevel=0.008)
    make_box("Right", size=(0.06, 0.06, 1.20), loc=(1.12, 0.02, bz), mat=oak, bevel=0.008)


def build_cafeteria_table():
    """Classic long school lunchroom table with twin attached benches & lunch trays."""
    top_m = make_mat("CafeTop", "#F2ECE0", roughness=0.28, coat=0.4)
    edge_m = make_mat("CafeEdge", "#2D6A74", roughness=0.42)
    bench_m = make_mat("CafeBench", "#E6B242", roughness=0.35, coat=0.2)
    steel = make_mat("CafeSteel", "#56606B", roughness=0.28, metallic=0.82)
    tray1 = make_mat("TrayCoral", "#E25C48", roughness=0.32)
    tray2 = make_mat("TrayTeal", "#328E88", roughness=0.32)
    milk = make_mat("MilkCarton", "#FAF8F2", roughness=0.45)

    make_box("TableTop", size=(2.60, 0.86, 0.048), loc=(0, 0, 0.74), mat=top_m, bevel=0.014)
    make_box("TableApron", size=(2.48, 0.74, 0.05), loc=(0, 0, 0.70), mat=edge_m, bevel=0.006)
    for sy in (-0.68, 0.68):
        make_box(f"Bench{sy}", size=(2.55, 0.32, 0.042), loc=(0, sy, 0.44), mat=bench_m, bevel=0.014)
    for sx in (-0.95, 0.0, 0.95):
        make_box(f"LegFrame{sx}", size=(0.05, 1.40, 0.05), loc=(sx, 0, 0.14), mat=steel, bevel=0.008)
        make_cylinder(f"CenterPost{sx}", radius=0.026, depth=0.68, loc=(sx, 0, 0.36), mat=steel)
        for sy in (-0.66, 0.66):
            make_cylinder(f"BenchPost_{sx}_{sy}", radius=0.022, depth=0.42, loc=(sx, sy, 0.22), mat=steel)
    # Colorful lunch trays & milk cartons
    make_box("Tray1", size=(0.42, 0.30, 0.02), loc=(-0.68, 0.16, 0.775), rot=(0, 0, 0.06), mat=tray1, bevel=0.006)
    make_box("Milk1", size=(0.07, 0.07, 0.12), loc=(-0.56, 0.20, 0.84), mat=milk, bevel=0.004)
    make_box("Tray2", size=(0.42, 0.30, 0.02), loc=(0.55, -0.14, 0.775), rot=(0, 0, -0.08), mat=tray2, bevel=0.006)


def build_serving_counter():
    """Cafeteria food serving counter with stainless top, curved glass sneeze guard & warm food trays."""
    wood = make_mat("CounterWood", "#B87E46", roughness=0.42)
    steel = make_mat("CounterSteel", "#CFD8E0", roughness=0.18, metallic=0.92)
    glass = make_mat("SneezeGlass", "#E4F6FC", roughness=0.04, alpha=0.28, coat=1.0)
    pan_food = [
        make_mat("FoodPasta", "#E69B38", roughness=0.45),
        make_mat("FoodGreens", "#468C44", roughness=0.52),
        make_mat("FoodRoll", "#C9823C", roughness=0.48),
    ]
    make_box("CounterBody", size=(3.80, 0.90, 0.88), loc=(0, 0, 0.44), mat=wood, bevel=0.016)
    make_box("CounterTop", size=(3.90, 0.98, 0.06), loc=(0, 0, 0.91), mat=steel, bevel=0.012)
    # Tray slide rail in front
    make_cylinder("TrayRail1", radius=0.016, depth=3.80, loc=(0, 0.56, 0.84), rot=(0, math.radians(90), 0), mat=steel)
    make_cylinder("TrayRail2", radius=0.016, depth=3.80, loc=(0, 0.64, 0.84), rot=(0, math.radians(90), 0), mat=steel)
    # Sneeze guard posts & angled glass
    for sx in (-1.70, 0.0, 1.70):
        make_cylinder(f"GuardPost{sx}", radius=0.018, depth=0.52, loc=(sx, 0.34, 1.18), mat=steel)
    make_box("GlassFront", size=(3.60, 0.018, 0.45), loc=(0, 0.34, 1.24), rot=(-0.25, 0, 0), mat=glass)
    make_box("GlassTop", size=(3.60, 0.42, 0.018), loc=(0, 0.14, 1.44), mat=glass)
    # Chafing pans with colorful cafeteria food!
    for i, fm in enumerate(pan_food):
        px = -1.10 + i * 1.10
        make_box(f"Pan{i}", size=(0.74, 0.48, 0.08), loc=(px, 0, 0.96), mat=steel, bevel=0.008)
        make_box(f"Food{i}", size=(0.64, 0.38, 0.04), loc=(px, 0, 0.99), mat=fm, bevel=0.012)


def build_office_desk():
    """Principal Vance's grand mahogany executive desk with leather blotter, brass lamp & nameplate."""
    mahog = make_mat("ExecMahog", "#5C2A1A", roughness=0.28, coat=0.45)
    trim = make_mat("ExecTrim", "#421C10", roughness=0.34)
    leather = make_mat("BlotterGreen", "#1F4B3C", roughness=0.55)
    brass = make_mat("ExecBrass", "#EAC046", roughness=0.16, metallic=0.95)
    shade = make_mat("ExecShade", "#246B4C", roughness=0.18, coat=0.8)
    bulb = make_mat("ExecGlow", "#FFF0BE", roughness=0.2, emission="#FFE49E", emission_strength=1.6)

    make_box("DeskMain", size=(1.95, 0.98, 0.74), loc=(0, 0, 0.37), mat=mahog, bevel=0.016)
    make_box("DeskTop", size=(2.05, 1.06, 0.065), loc=(0, 0, 0.77), mat=mahog, bevel=0.018)
    # Recessed decorative front paneling
    for sx in (-0.60, 0.0, 0.60):
        make_box(f"FrontPanel{sx}", size=(0.48, 0.03, 0.48), loc=(sx, 0.49, 0.38), mat=trim, bevel=0.008)
    # Green leather blotter + brass nameplate ("PRINCIPAL VANCE")
    make_box("Blotter", size=(0.82, 0.50, 0.012), loc=(0, -0.06, 0.808), mat=leather, bevel=0.004)
    make_box("NameBase", size=(0.34, 0.09, 0.075), loc=(0, 0.34, 0.84), rot=(0.25, 0, 0), mat=trim, bevel=0.006)
    make_box("NamePlate", size=(0.30, 0.015, 0.055), loc=(0, 0.382, 0.845), rot=(0.25, 0, 0), mat=brass, bevel=0.003)
    # Classic brass banker's lamp
    make_cylinder("LampBase", radius=0.095, depth=0.03, loc=(0.70, 0.22, 0.815), mat=brass)
    make_cylinder("LampStem", radius=0.016, depth=0.30, loc=(0.70, 0.22, 0.97), mat=brass)
    make_box("LampShade", size=(0.24, 0.13, 0.09), loc=(0.70, 0.18, 1.13), rot=(0.2, 0, 0), mat=shade, bevel=0.02)
    make_sphere("LampBulb", radius=0.038, loc=(0.70, 0.18, 1.09), mat=bulb)


def build_reception_desk():
    """Warm wood-slat front office reception desk with computer monitor & visitor sign-in."""
    wood = make_mat("RecWood", "#C48A50", roughness=0.40)
    cream = make_mat("RecCream", "#F5F0E4", roughness=0.30, coat=0.3)
    dark = make_mat("RecDark", "#282E38", roughness=0.35)
    screen = make_mat("RecScreen", "#86C8E8", roughness=0.14, emission="#56A4CC", emission_strength=0.45)

    make_box("CounterLow", size=(2.20, 0.82, 0.78), loc=(0, 0, 0.39), mat=wood, bevel=0.014)
    make_box("CounterHigh", size=(2.26, 0.32, 0.36), loc=(0, 0.28, 0.94), mat=cream, bevel=0.012)
    make_box("DeskTop", size=(2.26, 0.86, 0.045), loc=(0, 0, 0.79), mat=cream, bevel=0.010)
    # Monitor facing staff side
    make_box("Monitor", size=(0.52, 0.04, 0.34), loc=(-0.45, 0.02, 1.08), mat=dark, bevel=0.010)
    make_box("Screen", size=(0.46, 0.015, 0.28), loc=(-0.45, -0.005, 1.08), mat=screen)
    make_box("Stand", size=(0.08, 0.12, 0.14), loc=(-0.45, 0.04, 0.88), mat=dark, bevel=0.006)


def build_office_chair():
    leather = make_mat("ChairLeather", "#343E4C", roughness=0.42, coat=0.2)
    chrome = make_mat("ChairChrome", "#CFD8E0", roughness=0.16, metallic=0.92)
    make_cylinder("BaseHub", radius=0.04, depth=0.38, loc=(0, 0, 0.22), mat=chrome)
    for i in range(5):
        ang = i * (2 * math.pi / 5.0)
        make_box(f"WheelArm{i}", size=(0.04, 0.30, 0.03), loc=(math.cos(ang) * 0.15, math.sin(ang) * 0.15, 0.06), rot=(0, 0, ang + math.pi * 0.5), mat=chrome, bevel=0.008)
    make_box("Seat", size=(0.56, 0.54, 0.10), loc=(0, 0, 0.46), mat=leather, bevel=0.032)
    make_box("Back", size=(0.54, 0.10, 0.64), loc=(0, -0.24, 0.82), rot=(0.10, 0, 0), mat=leather, bevel=0.032)
    for sx in (-0.28, 0.28):
        make_box(f"Arm{sx}", size=(0.06, 0.36, 0.05), loc=(sx, -0.02, 0.64), mat=leather, bevel=0.014)


def build_potted_plant():
    """Tall architectural ceramic planter with lush multi-tiered indoor ficus leaves."""
    pot = make_mat("PlanterCeramic", "#E8DFCE", roughness=0.28, coat=0.45)
    rim = make_mat("PlanterTerracotta", "#C96A44", roughness=0.58)
    soil = make_mat("Soil", "#3B281B", roughness=0.92)
    stem = make_mat("WoodStem", "#5E3F28", roughness=0.75)
    leaf1 = make_mat("FicusDark", "#2E6F3E", roughness=0.40, coat=0.25)
    leaf2 = make_mat("FicusBright", "#4B9652", roughness=0.38, coat=0.25)

    make_cylinder("Pot", radius=0.20, radius2=0.26, depth=0.46, loc=(0, 0, 0.23), mat=pot, bevel=0.016)
    make_cylinder("PotBand", radius=0.265, depth=0.08, loc=(0, 0, 0.42), mat=rim, bevel=0.008)
    make_cylinder("Soil", radius=0.23, depth=0.02, loc=(0, 0, 0.44), mat=soil)
    make_cylinder("Trunk", radius=0.035, radius2=0.022, depth=0.68, loc=(0, 0, 0.76), mat=stem)
    # Lush stylized leaf clusters
    clusters = [
        (0, 0, 1.24, 0.32, leaf2), (-0.22, 0.14, 1.08, 0.24, leaf1), (0.24, 0.10, 1.10, 0.25, leaf1),
        (0.05, -0.24, 1.06, 0.24, leaf1), (-0.16, -0.18, 1.22, 0.22, leaf2), (0.18, -0.14, 1.25, 0.22, leaf2),
        (0.0, 0.22, 1.24, 0.21, leaf2),
    ]
    for i, (cx, cy, cz, r, lm) in enumerate(clusters):
        make_sphere(f"Foliage{i}", radius=r, scale=(1.1, 1.1, 0.82), loc=(cx, cy, cz), mat=lm)


def build_water_fountain():
    """Classic stainless-steel hallway school drinking fountain."""
    steel = make_mat("FountainSteel", "#D4DEE6", roughness=0.16, metallic=0.92)
    dark = make_mat("FountainGrate", "#3A444E", roughness=0.45, metallic=0.7)
    make_box("BackSplash", size=(0.56, 0.06, 0.62), loc=(0, 0.03, 1.05), mat=steel, bevel=0.012)
    make_box("BasinBody", size=(0.52, 0.42, 0.46), loc=(0, 0.22, 0.72), mat=steel, bevel=0.018)
    make_box("BasinRim", size=(0.46, 0.34, 0.04), loc=(0, 0.22, 0.96), mat=dark, bevel=0.008)
    make_cylinder("Bubbler", radius=0.022, depth=0.08, loc=(0.14, 0.24, 1.00), rot=(0, -0.35, 0), mat=steel)


def build_janitor_cart():
    """Gus's yellow rolling mop bucket, mop handle, broom & supply caddy."""
    yellow = make_mat("BucketYellow", "#F2BC2E", roughness=0.34, coat=0.3)
    dark = make_mat("CartDark", "#2E343C", roughness=0.5)
    wood = make_mat("MopWood", "#B8844A", roughness=0.52)
    mop = make_mat("MopHead", "#EAE2CC", roughness=0.88)
    blue = make_mat("BottleBlue", "#3A88C8", roughness=0.25)

    make_box("Bucket", size=(0.48, 0.42, 0.46), loc=(0, 0, 0.28), mat=yellow, bevel=0.022)
    make_box("Wringer", size=(0.24, 0.24, 0.26), loc=(0, -0.14, 0.56), mat=dark, bevel=0.012)
    for sx in (-0.18, 0.18):
        for sy in (-0.15, 0.15):
            make_cylinder(f"Caster_{sx}_{sy}", radius=0.04, depth=0.03, loc=(sx, sy, 0.04), rot=(0, math.radians(90), 0), mat=dark)
    make_cylinder("MopHandle", radius=0.016, depth=1.35, loc=(0.06, 0.05, 0.92), rot=(0.12, 0.10, 0), mat=wood)
    make_sphere("MopYarn", radius=0.11, scale=(1.0, 1.0, 0.7), loc=(0.0, 0.02, 0.34), mat=mop)
    make_cylinder("SprayBottle", radius=0.045, depth=0.22, loc=(-0.32, 0.06, 0.11), mat=blue, bevel=0.008)


def build_lost_found_bin():
    """Wooden slatted Lost & Found chest overflowing with a scarf, kickball & umbrella."""
    wood = make_mat("BinWood", "#C28B50", roughness=0.46)
    trim = make_mat("BinTrim", "#8E5B2D", roughness=0.48)
    scarf = make_mat("ScarfRed", "#D4443C", roughness=0.82)
    ball = make_mat("BallBlue", "#3484C8", roughness=0.42)
    umb = make_mat("UmbrellaYellow", "#F2C038", roughness=0.38)

    make_box("BinBox", size=(0.92, 0.58, 0.64), loc=(0, 0, 0.32), mat=wood, bevel=0.014)
    make_box("BinSign", size=(0.54, 0.025, 0.18), loc=(0, 0.30, 0.42), mat=trim, bevel=0.006)
    make_sphere("Ball", radius=0.14, loc=(-0.22, 0.02, 0.66), mat=ball)
    make_capsule("ScarfHang", radius=0.055, length=0.34, loc=(0.16, 0.28, 0.54), rot=(0.25, 0.1, 0), mat=scarf)
    make_cylinder("Umbrella", radius=0.032, depth=0.72, loc=(0.28, -0.05, 0.72), rot=(-0.25, 0.3, 0), mat=umb)


def build_beanbag_chair():
    """Cozy oversized library reading beanbag."""
    fabric = make_mat("BeanbagCoral", "#D9664C", roughness=0.82, sheen=0.4)
    make_sphere("BagBase", radius=0.48, scale=(1.05, 1.05, 0.58), loc=(0, 0, 0.26), mat=fabric)
    make_sphere("BagBack", radius=0.38, scale=(0.95, 0.85, 0.92), loc=(0, -0.18, 0.50), mat=fabric)


def build_picnic_bench():
    """Sunlit cedar courtyard picnic table with benches."""
    cedar = make_mat("CedarWood", "#B87442", roughness=0.52)
    cedar_d = make_mat("CedarDark", "#8C542C", roughness=0.58)
    for py in (-0.30, -0.10, 0.10, 0.30):
        make_box(f"TopPlank{py}", size=(2.10, 0.17, 0.045), loc=(0, py, 0.74), mat=cedar, bevel=0.008)
    for by in (-0.74, 0.74):
        make_box(f"SeatPlank{by}", size=(2.10, 0.28, 0.045), loc=(0, by, 0.44), mat=cedar, bevel=0.008)
    for sx in (-0.76, 0.76):
        make_box(f"CrossBar{sx}", size=(0.07, 1.56, 0.07), loc=(sx, 0, 0.40), mat=cedar_d, bevel=0.008)
        make_box(f"LegA{sx}", size=(0.07, 0.09, 0.82), loc=(sx, -0.28, 0.36), rot=(0.45, 0, 0), mat=cedar_d, bevel=0.008)
        make_box(f"LegB{sx}", size=(0.07, 0.09, 0.82), loc=(sx, 0.28, 0.36), rot=(-0.45, 0, 0), mat=cedar_d, bevel=0.008)


def build_basketball_hoop():
    """Courtyard recess basketball pole, clear backboard, orange rim & white net!"""
    pole = make_mat("HoopPole", "#2E3540", roughness=0.32, metallic=0.75)
    board = make_mat("Backboard", "#EAF6FC", roughness=0.08, alpha=0.48, coat=1.0)
    orange = make_mat("HoopOrange", "#E85428", roughness=0.25, metallic=0.6)
    white = make_mat("HoopNet", "#FAF8F2", roughness=0.72)

    make_cylinder("Pole", radius=0.075, depth=3.10, loc=(0, -0.45, 1.55), mat=pole)
    make_box("Arm", size=(0.10, 0.65, 0.10), loc=(0, -0.18, 2.88), mat=pole, bevel=0.01)
    make_box("Board", size=(1.55, 0.04, 1.05), loc=(0, 0.14, 3.05), mat=board, bevel=0.012)
    # Orange border frame on backboard
    make_box("BorderTop", size=(1.58, 0.05, 0.05), loc=(0, 0.14, 3.56), mat=orange, bevel=0.006)
    make_box("BorderBot", size=(1.58, 0.05, 0.05), loc=(0, 0.14, 2.54), mat=orange, bevel=0.006)
    make_box("BorderL", size=(0.05, 0.05, 1.06), loc=(-0.77, 0.14, 3.05), mat=orange, bevel=0.006)
    make_box("BorderR", size=(0.05, 0.05, 1.06), loc=(0.77, 0.14, 3.05), mat=orange, bevel=0.006)
    # Rim & stylized net
    make_torus("Rim", major_r=0.24, minor_r=0.018, loc=(0, 0.42, 2.72), mat=orange)
    make_cylinder("Net", radius=0.14, radius2=0.23, depth=0.38, segments=14, loc=(0, 0.42, 2.52), mat=white)


def build_courtyard_tree():
    """Gorgeous stylized sunlit maple/oak tree with warm bark & rich layered foliage canopy."""
    bark = make_mat("TreeBark", "#6E4932", roughness=0.84)
    leaf_a = make_mat("CanopySun", "#5EA846", roughness=0.68)
    leaf_b = make_mat("CanopyMid", "#43893A", roughness=0.72)
    leaf_c = make_mat("CanopyWarm", "#7AB84C", roughness=0.66)

    make_cylinder("Trunk", radius=0.26, radius2=0.16, depth=2.30, loc=(0, 0, 1.15), mat=bark)
    make_cylinder("Branch1", radius=0.12, radius2=0.07, depth=1.10, loc=(0.35, 0.10, 2.25), rot=(0.15, 0.65, 0), mat=bark)
    make_cylinder("Branch2", radius=0.11, radius2=0.06, depth=1.05, loc=(-0.38, -0.12, 2.20), rot=(-0.2, -0.68, 0), mat=bark)
    blobs = [
        (0, 0, 3.35, 1.15, leaf_a),
        (-0.85, 0.35, 2.85, 0.85, leaf_b),
        (0.88, -0.25, 2.90, 0.88, leaf_b),
        (0.25, 0.85, 2.95, 0.82, leaf_c),
        (-0.35, -0.82, 2.80, 0.84, leaf_b),
        (0.42, 0.38, 3.75, 0.72, leaf_c),
        (-0.45, -0.20, 3.65, 0.68, leaf_a),
    ]
    for i, (x, y, z, r, lm) in enumerate(blobs):
        make_sphere(f"Crown{i}", radius=r, scale=(1.08, 1.05, 0.86), loc=(x, y, z), mat=lm)


def build_wall_clock():
    """Classic round school hallway clock."""
    rim = make_mat("ClockRim", "#2A3038", roughness=0.28, metallic=0.5)
    face = make_mat("ClockFace", "#FAF8F2", roughness=0.22, coat=0.6)
    hand = make_mat("ClockHand", "#1C2026", roughness=0.35)
    sec = make_mat("ClockRed", "#D93630", roughness=0.3)

    make_cylinder("Rim", radius=0.24, depth=0.065, loc=(0, 0.03, 0), rot=(math.radians(90), 0, 0), mat=rim, bevel=0.01)
    make_cylinder("Face", radius=0.21, depth=0.02, loc=(0, 0.058, 0), rot=(math.radians(90), 0, 0), mat=face)
    make_box("HourHand", size=(0.018, 0.01, 0.11), loc=(0.035, 0.072, 0.035), rot=(0, -0.78, 0), mat=hand)
    make_box("MinHand", size=(0.014, 0.01, 0.16), loc=(-0.03, 0.075, 0.06), rot=(0, 0.45, 0), mat=hand)
    make_sphere("CenterCap", radius=0.016, loc=(0, 0.078, 0), mat=sec)


def build_filing_cabinet():
    """Two-tone sage & cream steel office filing cabinet."""
    sage = make_mat("CabSage", "#5B7C76", roughness=0.36, metallic=0.45)
    cream = make_mat("CabCream", "#E8E2D2", roughness=0.36, metallic=0.35)
    chrome = make_mat("CabChrome", "#DCE4EC", roughness=0.14, metallic=0.94)
    make_box("CabBody", size=(0.52, 0.62, 1.32), loc=(0, 0, 0.66), mat=sage, bevel=0.012)
    for i in range(4):
        dz = 0.18 + i * 0.31
        make_box(f"Drw{i}", size=(0.46, 0.025, 0.27), loc=(0, 0.31, dz), mat=cream, bevel=0.006)
        make_box(f"Pull{i}", size=(0.14, 0.028, 0.022), loc=(0, 0.33, dz + 0.04), mat=chrome, bevel=0.004)


def build_ceiling_light():
    """Architectural warm schoolhouse pendant diffuser lamp."""
    brass = make_mat("LampMetal", "#3B4A54", roughness=0.28, metallic=0.8)
    glow = make_mat("CeilingGlow", "#FFF6DC", roughness=0.2, emission="#FFF0C8", emission_strength=2.2)
    make_cylinder("Rod", radius=0.018, depth=0.42, loc=(0, 0, -0.21), mat=brass)
    make_cylinder("Shade", radius=0.34, radius2=0.14, depth=0.18, loc=(0, 0, -0.44), mat=brass, bevel=0.008)
    make_sphere("Diffuser", radius=0.22, scale=(1.0, 1.0, 0.55), loc=(0, 0, -0.52), mat=glow)


PROP_BUILDERS = {
    "locker_bank": build_locker_bank,
    "student_desk_chair": build_student_desk_chair,
    "teacher_desk": build_teacher_desk,
    "chalkboard": build_chalkboard,
    "bookshelf": build_bookshelf,
    "trophy_case": build_trophy_case,
    "bulletin_board": build_bulletin_board,
    "cafeteria_table": build_cafeteria_table,
    "serving_counter": build_serving_counter,
    "office_desk": build_office_desk,
    "reception_desk": build_reception_desk,
    "office_chair": build_office_chair,
    "potted_plant": build_potted_plant,
    "water_fountain": build_water_fountain,
    "janitor_cart": build_janitor_cart,
    "lost_found_bin": build_lost_found_bin,
    "beanbag_chair": build_beanbag_chair,
    "picnic_bench": build_picnic_bench,
    "basketball_hoop": build_basketball_hoop,
    "courtyard_tree": build_courtyard_tree,
    "wall_clock": build_wall_clock,
    "filing_cabinet": build_filing_cabinet,
    "ceiling_light": build_ceiling_light,
}

if __name__ == "__main__":
    for prop_id, fn in PROP_BUILDERS.items():
        clear_scene()
        fn()
        out_glb = os.path.join(PROPS_OUT, f"{prop_id}.glb")
        out_blend = os.path.join(BLEND_DIR, "props", f"{prop_id}.blend") if prop_id in ("locker_bank", "trophy_case", "student_desk_chair", "courtyard_tree") else None
        export_glb(out_glb, out_blend)
    print(f"BUILT ALL {len(PROP_BUILDERS)} SCHOOL PROPS SUCCESSFULLY!")
