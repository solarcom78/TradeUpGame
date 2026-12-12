"""Generate 30 bespoke, museum-grade stylized 3D trade items (.glb) for Sunnybrook Elementary.
Every item is centered at the origin with ~0.45m diameter for crisp 3D turntable showcase previews.
"""
import os
import sys
import math
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common_utils import (
    clear_scene, make_mat, make_box, make_cylinder, make_sphere,
    make_capsule, make_torus, make_tube_path, make_lathe, make_empty,
    export_glb, MODELS_DIR, BLEND_DIR,
)

ITEMS_OUT = os.path.join(MODELS_DIR, "items")


def build_red_paperclip():
    """Iconic glossy crimson bent-wire paperclip — where every trade-up legend begins!"""
    mat = make_mat("PaperclipRed", "#E6332E", roughness=0.16, metallic=0.72, coat=0.9)
    pts = []
    # Smooth spiral paperclip wire path in XZ plane
    def arc(cx, cz, r, a0, a1, steps=12):
        for i in range(steps + 1):
            a = a0 + (a1 - a0) * (i / steps)
            pts.append((cx + r * math.cos(a), 0.0, cz + r * math.sin(a)))

    # Inner leg up -> top outer arch -> right leg down -> bottom arch -> left leg up -> inner top arch -> inner leg down
    pts.append((-0.055, 0.0, -0.08))
    pts.append((-0.055, 0.0, 0.14))
    arc(0.015, 0.14, 0.070, math.pi, 0.0, 14)
    pts.append((0.085, 0.0, -0.15))
    arc(0.00, -0.15, 0.085, 0.0, -math.pi, 14)
    pts.append((-0.085, 0.0, 0.11))
    arc(-0.015, 0.11, 0.070, math.pi, 0.0, 14)
    pts.append((0.055, 0.0, -0.09))
    make_tube_path("PaperclipWire", pts, radius=0.016, segments=14, mat=mat)


def build_neon_eraser():
    pink = make_mat("EraserPink", "#FF5E94", roughness=0.58)
    cyan = make_mat("EraserCyan", "#3AD6E8", roughness=0.58)
    sleeve = make_mat("EraserSleeve", "#FAF6EE", roughness=0.65)
    stripe = make_mat("EraserStripe", "#28364A", roughness=0.50)
    make_box("PinkEnd", size=(0.16, 0.10, 0.06), loc=(-0.09, 0, 0), mat=pink, bevel=0.015)
    make_box("CyanEnd", size=(0.16, 0.10, 0.06), loc=(0.09, 0, 0), mat=cyan, bevel=0.015)
    make_box("Sleeve", size=(0.15, 0.108, 0.068), loc=(0, 0, 0), mat=sleeve, bevel=0.008)
    make_box("Stripe", size=(0.09, 0.112, 0.022), loc=(0, 0, 0), mat=stripe, bevel=0.004)


def build_friendship_bracelet():
    cols = ["#E85046", "#F4BE37", "#3AB89C", "#4A7CE2", "#E874A8"]
    mats = [make_mat(f"Braid{i}", c, roughness=0.65) for i, c in enumerate(cols)]
    wood = make_mat("BeadWood", "#C88E52", roughness=0.38)
    for i in range(18):
        ang = i * (2 * math.pi / 18.0)
        r = 0.16
        make_sphere(f"Knot{i}", radius=0.040, scale=(1.1, 0.9, 0.8), loc=(math.cos(ang) * r, math.sin(ang) * r, 0), mat=mats[i % len(mats)])
    for i in range(0, 18, 6):
        ang = (i + 0.5) * (2 * math.pi / 18.0)
        r = 0.16
        make_sphere(f"Bead{i}", radius=0.044, loc=(math.cos(ang) * r, math.sin(ang) * r, 0), mat=wood)


def build_pudding_cup():
    cup = make_mat("CupPlastic", "#F8F6F0", roughness=0.22, coat=0.7)
    choco = make_mat("Choco", "#522C1A", roughness=0.18, coat=0.9)
    vanilla = make_mat("Vanilla", "#F6E2B3", roughness=0.22, coat=0.8)
    foil = make_mat("FoilLid", "#D6DEE6", roughness=0.18, metallic=0.92)
    spoon = make_mat("RedSpoon", "#E2443C", roughness=0.28)
    make_cylinder("CupBody", radius=0.105, radius2=0.14, depth=0.19, loc=(0, 0, -0.02), mat=cup, bevel=0.01)
    make_cylinder("PuddingTop", radius=0.128, depth=0.025, loc=(0, 0, 0.068), mat=choco)
    make_torus("Swirl1", major_r=0.065, minor_r=0.024, loc=(0, 0, 0.088), mat=vanilla)
    make_sphere("SwirlTip", radius=0.035, loc=(0, 0, 0.108), mat=choco)
    # Peeled foil lid flap
    make_box("FoilFlap", size=(0.18, 0.14, 0.008), loc=(-0.10, 0, 0.115), rot=(0, -0.55, 0), mat=foil, bevel=0.002)
    # Tiny spoon sticking out
    make_box("SpoonHandle", size=(0.024, 0.012, 0.20), loc=(0.07, 0.04, 0.14), rot=(0.25, 0.35, 0), mat=spoon, bevel=0.004)


def build_origami_crane():
    paper = make_mat("OrigamiCoral", "#F26A58", roughness=0.62)
    paper2 = make_mat("OrigamiGold", "#F5BE4F", roughness=0.55)
    # Crisp faceted folded paper aesthetic (smooth=False!)
    make_box("Body", size=(0.14, 0.12, 0.09), loc=(0, 0, 0), rot=(0, 0, math.radians(45)), mat=paper, bevel=0.004, smooth=False)
    make_box("WingL", size=(0.24, 0.12, 0.014), loc=(-0.14, 0, 0.05), rot=(0, -0.45, 0.15), mat=paper, bevel=0.002, smooth=False)
    make_box("WingR", size=(0.24, 0.12, 0.014), loc=(0.14, 0, 0.05), rot=(0, 0.45, -0.15), mat=paper, bevel=0.002, smooth=False)
    make_cylinder("Neck", radius=0.024, radius2=0.010, depth=0.18, segments=4, loc=(0, 0.10, 0.09), rot=(-0.55, 0, 0), mat=paper2, smooth=False)
    make_cylinder("Beak", radius=0.012, radius2=0.002, depth=0.07, segments=4, loc=(0, 0.175, 0.15), rot=(1.35, 0, 0), mat=paper2, smooth=False)
    make_cylinder("Tail", radius=0.026, radius2=0.006, depth=0.18, segments=4, loc=(0, -0.11, 0.09), rot=(0.65, 0, 0), mat=paper, smooth=False)


def build_prism_markers():
    case_mat = make_mat("MarkerCase", "#F0F4F8", roughness=0.22, alpha=0.55)
    white = make_mat("MarkerBody", "#FAF9F5", roughness=0.30)
    colors = ["#E63946", "#F48C06", "#F7C948", "#2E9E5B", "#2A9D8F", "#2B6CB0", "#7B4BB7", "#E05297"]
    make_box("CaseBack", size=(0.34, 0.06, 0.20), loc=(0, -0.02, -0.04), mat=case_mat, bevel=0.01)
    for i, c in enumerate(colors):
        x = -0.14 + i * 0.04
        cm = make_mat(f"MarkerCap{i}", c, roughness=0.25, coat=0.6)
        make_cylinder(f"Barrel{i}", radius=0.016, depth=0.22, loc=(x, 0, -0.02), mat=white)
        make_cylinder(f"Cap{i}", radius=0.018, depth=0.075, loc=(x, 0, 0.11), mat=cm, bevel=0.004)
        make_cylinder(f"Ring{i}", radius=0.017, depth=0.03, loc=(x, 0, 0.02), mat=cm)


def build_marble_bag():
    velvet = make_mat("VelvetBag", "#2D5E7A", roughness=0.84, sheen=0.7)
    cord = make_mat("GoldCord", "#E8B848", roughness=0.45)
    make_sphere("Pouch", radius=0.14, scale=(1.05, 0.95, 1.05), loc=(-0.03, 0, -0.02), mat=velvet)
    make_cylinder("PouchNeck", radius=0.065, radius2=0.095, depth=0.08, loc=(-0.03, 0, 0.12), mat=velvet)
    make_torus("Drawstring", major_r=0.072, minor_r=0.014, loc=(-0.03, 0, 0.10), mat=cord)
    # Glossy glass marbles spilling beside the pouch!
    m_cols = [("#24B4D4", 0.11, -0.06, -0.11), ("#F25444", 0.16, 0.02, -0.11), ("#42C46C", 0.08, 0.08, -0.11), ("#F4BE32", 0.14, -0.11, -0.11)]
    for i, (col, mx, my, mz) in enumerate(m_cols):
        mm = make_mat(f"Marble{i}", col, roughness=0.05, metallic=0.15, coat=1.0)
        make_sphere(f"Marble{i}", radius=0.036, loc=(mx, my, mz), mat=mm)


def build_gold_star_roll():
    gold = make_mat("GoldFoil", "#F4C430", roughness=0.16, metallic=0.95, coat=0.6)
    core = make_mat("CardboardCore", "#C89F72", roughness=0.75)
    backing = make_mat("PaperTape", "#F2F4F8", roughness=0.42)
    make_cylinder("RollOuter", radius=0.135, depth=0.09, loc=(-0.03, 0, 0), rot=(math.radians(90), 0, 0), mat=backing, bevel=0.006)
    make_cylinder("RollCore", radius=0.065, depth=0.096, loc=(-0.03, 0, 0), rot=(math.radians(90), 0, 0), mat=core)
    # Unrolled tape tail with shiny gold stars!
    make_box("TapeTail", size=(0.18, 0.085, 0.008), loc=(0.11, 0, -0.12), mat=backing, bevel=0.002)
    for sx in (0.06, 0.15):
        for a in range(5):
            ang = a * (2 * math.pi / 5.0)
            make_box(f"StarPt_{sx}_{a}", size=(0.022, 0.045, 0.012), loc=(sx, 0, -0.112), rot=(0, 0, ang), mat=gold, bevel=0.002)
    # Stars on the roll perimeter
    for a in range(6):
        ang = a * (math.pi / 3.0)
        make_sphere(f"RollStar{a}", radius=0.022, scale=(1.0, 1.0, 0.35), loc=(-0.03 + math.cos(ang) * 0.138, 0, math.sin(ang) * 0.138), rot=(0, ang, 0), mat=gold)


def build_coffee_mug():
    ceramic = make_mat("TealCeramic", "#267B82", roughness=0.14, coat=0.95)
    cream = make_mat("MugInside", "#FAF4E6", roughness=0.18)
    gold = make_mat("MugGold", "#EBB944", roughness=0.18, metallic=0.92)
    coffee = make_mat("Coffee", "#3C2012", roughness=0.10, coat=1.0)
    make_cylinder("MugOuter", radius=0.115, radius2=0.122, depth=0.22, loc=(-0.02, 0, -0.01), mat=ceramic, bevel=0.014)
    make_cylinder("MugRim", radius=0.123, depth=0.020, loc=(-0.02, 0, 0.092), mat=gold)
    make_cylinder("CoffeeSurf", radius=0.105, depth=0.012, loc=(-0.02, 0, 0.096), mat=coffee)
    make_torus("MugHandle", major_r=0.072, minor_r=0.020, loc=(0.10, 0, -0.01), rot=(math.radians(90), 0, 0), mat=ceramic)
    # Gold emblem medallion on front
    make_cylinder("Emblem", radius=0.048, depth=0.014, loc=(-0.02, 0.12, 0.0), rot=(math.radians(90), 0, 0), mat=gold)
    # Stylized steam wisps
    steam = make_mat("Steam", "#FFFFFF", roughness=0.6, alpha=0.55)
    make_sphere("Steam1", radius=0.028, loc=(-0.04, 0, 0.16), mat=steam)
    make_sphere("Steam2", radius=0.034, loc=(0.01, 0, 0.21), mat=steam)


def build_cinnamon_roll():
    dough = make_mat("BakedDough", "#C98542", roughness=0.52)
    cinn = make_mat("CinnamonSwirl", "#6E351A", roughness=0.45)
    icing = make_mat("VanillaIcing", "#FFFDF7", roughness=0.12, coat=0.95)
    plate = make_mat("PlateWhite", "#F4F1EA", roughness=0.20, coat=0.7)
    make_cylinder("Plate", radius=0.19, radius2=0.17, depth=0.02, loc=(0, 0, -0.095), mat=plate, bevel=0.008)
    # Spiral pastry body
    pts = []
    for i in range(42):
        t = i / 41.0
        ang = t * 4.5 * math.pi
        r = 0.015 + t * 0.135
        pts.append((r * math.cos(ang), r * math.sin(ang), -0.02 + (1.0 - t) * 0.02))
    make_tube_path("RollSpiral", pts, radius=0.036, segments=12, mat=dough)
    # Cinnamon crevice ring
    make_torus("CinnRing", major_r=0.085, minor_r=0.016, loc=(0, 0, 0.02), mat=cinn)
    # Glossy drizzled icing!
    for i in range(6):
        ang = i * (math.pi / 3.0)
        make_capsule(f"IcingDrip{i}", radius=0.022, length=0.11, loc=(math.cos(ang) * 0.06, math.sin(ang) * 0.06, 0.048), rot=(0.35 * math.sin(ang), -0.35 * math.cos(ang), ang), mat=icing)
    make_sphere("IcingCap", radius=0.075, scale=(1.2, 1.15, 0.45), loc=(0, 0, 0.055), mat=icing)


def build_vip_hall_pass():
    wood = make_mat("PassWood", "#C48A48", roughness=0.32, coat=0.6)
    brass = make_mat("PassBrass", "#E8B944", roughness=0.20, metallic=0.92)
    blue = make_mat("PassRibbon", "#2B5698", roughness=0.58)
    make_box("PassPlaque", size=(0.18, 0.032, 0.24), loc=(0, 0, -0.04), mat=wood, bevel=0.012)
    make_box("PassBorder", size=(0.15, 0.036, 0.21), loc=(0, 0, -0.04), mat=brass, bevel=0.006)
    make_box("PassInner", size=(0.13, 0.040, 0.18), loc=(0, 0, -0.04), mat=wood, bevel=0.004)
    make_sphere("VIPStar", radius=0.038, scale=(1.0, 0.35, 1.0), loc=(0, 0.022, -0.04), mat=brass)
    make_torus("PassRing", major_r=0.025, minor_r=0.006, loc=(0, 0, 0.095), rot=(math.radians(90), 0, 0), mat=brass)
    make_torus("LanyardLoop", major_r=0.085, minor_r=0.012, loc=(0, 0, 0.16), rot=(math.radians(90), 0, 0), scale=(0.65, 1.0, 1.0), mat=blue)


def build_foil_dino_card():
    holo = make_mat("HoloGold", "#F5D042", roughness=0.12, metallic=0.96, coat=1.0)
    teal = make_mat("CardArtBg", "#1E849C", roughness=0.18, metallic=0.72, coat=0.9)
    dino = make_mat("DinoEmerald", "#34D068", roughness=0.24, metallic=0.55)
    sleeve = make_mat("CardSleeve", "#E8F6FF", roughness=0.05, alpha=0.28, coat=1.0)
    make_box("CardBase", size=(0.20, 0.012, 0.28), loc=(0, 0, 0), mat=holo, bevel=0.006)
    make_box("CardArt", size=(0.165, 0.016, 0.145), loc=(0, 0.002, 0.04), mat=teal, bevel=0.003)
    # Embossed stylized Dino emblem!
    make_sphere("DinoHead", radius=0.038, scale=(1.2, 0.4, 0.9), loc=(0.01, 0.012, 0.065), mat=dino)
    make_box("DinoJaw", size=(0.045, 0.016, 0.022), loc=(0.032, 0.012, 0.048), mat=dino, bevel=0.004)
    make_cylinder("DinoNeck", radius=0.022, depth=0.055, loc=(-0.015, 0.012, 0.025), rot=(0, 0.35, 0), mat=dino)
    make_box("StatBox", size=(0.16, 0.015, 0.075), loc=(0, 0.002, -0.08), mat=make_mat("CardCream", "#FAF5E4", roughness=0.3), bevel=0.003)
    make_box("Sleeve", size=(0.215, 0.022, 0.295), loc=(0, 0, 0), mat=sleeve, bevel=0.006)


def build_solar_calculator():
    body = make_mat("CalcBody", "#323A46", roughness=0.35, metallic=0.3)
    lcd = make_mat("CalcLCD", "#9AB098", roughness=0.12, coat=0.8)
    solar = make_mat("SolarCell", "#221C2B", roughness=0.14, metallic=0.65)
    key_w = make_mat("KeyLight", "#EAE6DC", roughness=0.35)
    key_o = make_mat("KeyOrange", "#E87034", roughness=0.32)
    make_box("CalcCase", size=(0.20, 0.036, 0.29), loc=(0, 0, 0), mat=body, bevel=0.012)
    make_box("LCD", size=(0.155, 0.01, 0.06), loc=(0, 0.018, 0.095), mat=lcd, bevel=0.003)
    make_box("Solar", size=(0.085, 0.01, 0.022), loc=(0.035, 0.018, 0.048), mat=solar, bevel=0.002)
    for r in range(4):
        for c in range(4):
            kx = -0.057 + c * 0.038
            kz = 0.012 - r * 0.038
            km = key_o if (c == 3 or (r == 0 and c == 0)) else key_w
            make_box(f"Key_{r}_{c}", size=(0.028, 0.016, 0.026), loc=(kx, 0.020, kz), mat=km, bevel=0.004)


def build_star_map():
    navy = make_mat("StarNavy", "#1A2952", roughness=0.55)
    glow = make_mat("StarGlow", "#7CFFF0", roughness=0.20, emission="#54FFE4", emission_strength=1.4)
    gold = make_mat("StarGold", "#F2C444", roughness=0.20, metallic=0.9)
    ribbon = make_mat("MapRibbon", "#C93B3B", roughness=0.6)
    # Partially unrolled celestial scroll
    make_cylinder("ScrollL", radius=0.042, depth=0.30, loc=(-0.12, 0, 0), rot=(0, 0, 0), mat=navy, bevel=0.005)
    make_cylinder("ScrollR", radius=0.042, depth=0.30, loc=(0.12, 0, 0), rot=(0, 0, 0), mat=navy, bevel=0.005)
    make_box("ChartSheet", size=(0.24, 0.012, 0.28), loc=(0, 0.012, 0), mat=navy, bevel=0.003)
    # Glowing constellation stars & lines!
    stars = [(-0.07, 0.08), (-0.01, 0.05), (0.05, 0.09), (0.08, -0.02), (0.0, -0.07), (-0.06, -0.03)]
    for i, (sx, sz) in enumerate(stars):
        make_sphere(f"Star{i}", radius=0.014, loc=(sx, 0.022, sz), mat=glow)
    make_torus("Orbit", major_r=0.075, minor_r=0.005, loc=(0, 0.020, 0.0), rot=(math.radians(90), 0, 0), mat=gold)
    make_cylinder("RibbonTie", radius=0.046, depth=0.028, loc=(-0.12, 0, 0), mat=ribbon)


def build_signed_kickball():
    red = make_mat("KickballRed", "#D93632", roughness=0.42)
    ink = make_mat("SigInk", "#1A1D22", roughness=0.25)
    gold = make_mat("SigGold", "#F4D054", roughness=0.22, metallic=0.8)
    make_sphere("Ball", radius=0.165, segments=32, rings=22, mat=red)
    # Classic playground ball panel rings + signature flourish
    make_torus("Seam1", major_r=0.164, minor_r=0.006, rot=(0, 0, 0), mat=ink)
    make_torus("Seam2", major_r=0.164, minor_r=0.006, rot=(math.radians(90), 0, 0), mat=ink)
    pts = [(-0.08, 0.15, 0.03), (-0.03, 0.165, 0.06), (0.02, 0.168, 0.02), (0.07, 0.155, 0.05)]
    make_tube_path("Signature", pts, radius=0.008, mat=gold)


def build_referee_whistle():
    chrome = make_mat("WhistleSilver", "#E2EAEF", roughness=0.10, metallic=0.98, coat=0.5)
    cord = make_mat("WhistleCord", "#242A32", roughness=0.65)
    make_cylinder("Chamber", radius=0.088, depth=0.095, loc=(-0.02, 0, -0.02), rot=(math.radians(90), 0, 0), mat=chrome, bevel=0.012)
    make_box("Mouthpiece", size=(0.15, 0.065, 0.048), loc=(0.09, 0, 0.035), rot=(0, -0.18, 0), mat=chrome, bevel=0.008)
    make_torus("Ring", major_r=0.036, minor_r=0.008, loc=(-0.12, 0, -0.02), mat=chrome)
    make_torus("CordLoop", major_r=0.09, minor_r=0.010, loc=(-0.20, 0, -0.02), rot=(0.4, 0, 0), mat=cord)


def build_stamp_kit():
    wood = make_mat("StampWood", "#B8763C", roughness=0.36, coat=0.4)
    rubber = make_mat("StampRubber", "#C84A42", roughness=0.62)
    tin = make_mat("InkTin", "#283850", roughness=0.28, metallic=0.75)
    pad = make_mat("InkPad", "#A62632", roughness=0.72)
    # Turned wooden stamp handle
    profile = [(0.065, -0.09), (0.065, -0.055), (0.025, -0.03), (0.020, 0.03), (0.048, 0.075), (0.044, 0.115), (0.015, 0.135)]
    make_lathe("StampHandle", profile, loc=(-0.08, 0, 0.02), mat=wood)
    make_box("RubberBase", size=(0.12, 0.08, 0.025), loc=(-0.08, 0, -0.08), mat=rubber, bevel=0.004)
    # Open ink pad box beside it
    make_box("InkCase", size=(0.16, 0.12, 0.036), loc=(0.09, 0, -0.07), mat=tin, bevel=0.006)
    make_box("InkFoam", size=(0.135, 0.095, 0.016), loc=(0.09, 0, -0.048), mat=pad, bevel=0.004)


def build_deluxe_yoyo():
    cobalt = make_mat("YoyoBlue", "#1F5CC9", roughness=0.14, metallic=0.92, coat=0.8)
    gold = make_mat("YoyoGold", "#F2BE38", roughness=0.16, metallic=0.95)
    string = make_mat("YoyoString", "#FAF8F0", roughness=0.65)
    make_cylinder("HalfL", radius=0.14, radius2=0.11, depth=0.055, loc=(0, -0.048, 0), rot=(math.radians(90), 0, 0), mat=cobalt, bevel=0.012)
    make_cylinder("HalfR", radius=0.11, radius2=0.14, depth=0.055, loc=(0, 0.048, 0), rot=(math.radians(90), 0, 0), mat=cobalt, bevel=0.012)
    make_cylinder("HubL", radius=0.06, depth=0.015, loc=(0, -0.078, 0), rot=(math.radians(90), 0, 0), mat=gold, bevel=0.004)
    make_cylinder("HubR", radius=0.06, depth=0.015, loc=(0, 0.078, 0), rot=(math.radians(90), 0, 0), mat=gold, bevel=0.004)
    make_cylinder("Axle", radius=0.045, depth=0.05, loc=(0, 0, 0), rot=(math.radians(90), 0, 0), mat=string)
    make_torus("StringCoil", major_r=0.15, minor_r=0.008, loc=(0.03, 0, -0.09), rot=(0.2, 0.4, 0), mat=string)


def build_first_aid_tin():
    cream = make_mat("TinCream", "#F7F3E8", roughness=0.22, metallic=0.35, coat=0.7)
    red = make_mat("TinRed", "#D63230", roughness=0.24, coat=0.7)
    chrome = make_mat("TinChrome", "#D6DFE6", roughness=0.16, metallic=0.92)
    make_box("TinBox", size=(0.26, 0.16, 0.16), loc=(0, 0, -0.02), mat=cream, bevel=0.016)
    make_box("TinLid", size=(0.27, 0.17, 0.036), loc=(0, 0, 0.062), mat=red, bevel=0.010)
    # Embossed medical cross on front & top
    make_box("CrossV", size=(0.036, 0.016, 0.105), loc=(0, 0.082, -0.02), mat=red, bevel=0.004)
    make_box("CrossH", size=(0.105, 0.016, 0.036), loc=(0, 0.082, -0.02), mat=red, bevel=0.004)
    # Handle & clasps
    make_torus("Handle", major_r=0.055, minor_r=0.010, loc=(0, 0, 0.095), rot=(math.radians(90), 0, 0), mat=chrome)
    for sx in (-0.08, 0.08):
        make_box(f"Clasp{sx}", size=(0.026, 0.018, 0.038), loc=(sx, 0.084, 0.045), mat=chrome, bevel=0.004)


def build_desk_plant():
    pot = make_mat("TerracottaPot", "#C86844", roughness=0.65)
    soil = make_mat("PlantSoil", "#3D2B1F", roughness=0.90)
    leaf1 = make_mat("LeafGreen", "#3A8C4E", roughness=0.40, coat=0.3)
    leaf2 = make_mat("LeafBright", "#52AD5A", roughness=0.38, coat=0.3)
    make_cylinder("PotBody", radius=0.085, radius2=0.115, depth=0.15, loc=(0, 0, -0.065), mat=pot, bevel=0.008)
    make_cylinder("PotRim", radius=0.122, depth=0.03, loc=(0, 0, 0.01), mat=pot, bevel=0.006)
    make_cylinder("Soil", radius=0.105, depth=0.015, loc=(0, 0, 0.012), mat=soil)
    # Layered stylized rosette/monstera leaves
    for i in range(9):
        ang = i * (2 * math.pi / 9.0)
        tier = i % 2
        tilt = 0.65 if tier == 0 else 0.35
        r = 0.085 if tier == 0 else 0.045
        z = 0.08 if tier == 0 else 0.125
        make_sphere(
            f"Leaf{i}", radius=0.055, scale=(0.65, 1.45, 0.24),
            loc=(math.cos(ang) * r, math.sin(ang) * r, z),
            rot=(tilt * math.sin(ang), -tilt * math.cos(ang), ang + math.pi * 0.5),
            mat=leaf1 if tier == 0 else leaf2,
        )


def build_adventure_novel():
    cover = make_mat("BookEmerald", "#1E5B4C", roughness=0.58, sheen=0.3)
    gold = make_mat("BookGold", "#ECC046", roughness=0.18, metallic=0.94)
    pages = make_mat("BookPages", "#F5ECCE", roughness=0.68)
    ribbon = make_mat("BookRibbon", "#C93434", roughness=0.55)
    make_box("PageBlock", size=(0.20, 0.062, 0.27), loc=(0.01, 0, 0), mat=pages, bevel=0.004)
    make_box("CoverFront", size=(0.22, 0.014, 0.29), loc=(0, 0.036, 0), mat=cover, bevel=0.005)
    make_box("CoverBack", size=(0.22, 0.014, 0.29), loc=(0, -0.036, 0), mat=cover, bevel=0.005)
    make_box("Spine", size=(0.022, 0.084, 0.29), loc=(-0.105, 0, 0), mat=cover, bevel=0.008)
    # Gold embossed spine bands & compass medallion!
    for sz in (-0.09, 0.0, 0.09):
        make_box(f"SpineBand{sz}", size=(0.026, 0.088, 0.014), loc=(-0.106, 0, sz), mat=gold, bevel=0.002)
    make_cylinder("CoverMedallion", radius=0.052, depth=0.010, loc=(0.01, 0.044, 0.02), rot=(math.radians(90), 0, 0), mat=gold)
    make_box("Bookmark", size=(0.022, 0.006, 0.12), loc=(0.03, 0, -0.17), mat=ribbon)


def build_magnifying_glass():
    brass = make_mat("MagBrass", "#E2B23E", roughness=0.18, metallic=0.94)
    mahog = make_mat("MagHandle", "#5E2B1E", roughness=0.30, coat=0.5)
    lens = make_mat("MagLens", "#D8F2FA", roughness=0.03, alpha=0.42, coat=1.0)
    make_torus("Rim", major_r=0.115, minor_r=0.016, loc=(0.05, 0, 0.06), rot=(math.radians(90), 0, 0), mat=brass)
    make_sphere("Lens", radius=0.108, scale=(1.0, 0.22, 1.0), loc=(0.05, 0, 0.06), mat=lens)
    make_cylinder("Ferrule", radius=0.018, depth=0.04, loc=(-0.055, 0, -0.045), rot=(0, math.radians(45), 0), mat=brass)
    make_capsule("Handle", radius=0.022, length=0.16, loc=(-0.13, 0, -0.12), rot=(0, math.radians(45), 0), mat=mahog)


def build_pro_stopwatch():
    chrome = make_mat("WatchChrome", "#E4ECF2", roughness=0.10, metallic=0.98)
    dial = make_mat("WatchDial", "#FAF8F2", roughness=0.20, coat=0.8)
    hand = make_mat("WatchRed", "#E0322C", roughness=0.25)
    dark = make_mat("WatchDark", "#1F242C", roughness=0.35)
    make_cylinder("Case", radius=0.14, depth=0.062, loc=(0, 0, -0.02), rot=(math.radians(90), 0, 0), mat=chrome, bevel=0.016)
    make_cylinder("Dial", radius=0.115, depth=0.012, loc=(0, 0.030, -0.02), rot=(math.radians(90), 0, 0), mat=dial)
    make_box("HandMain", size=(0.010, 0.010, 0.095), loc=(0.015, 0.038, 0.01), rot=(0, -0.45, 0), mat=hand)
    make_cylinder("CenterPin", radius=0.014, depth=0.016, loc=(0, 0.038, -0.02), rot=(math.radians(90), 0, 0), mat=dark)
    # Crown & side buttons + loop
    make_cylinder("Crown", radius=0.022, depth=0.05, loc=(0, 0, 0.145), mat=chrome, bevel=0.004)
    make_torus("WatchRing", major_r=0.042, minor_r=0.009, loc=(0, 0, 0.175), rot=(math.radians(90), 0, 0), mat=chrome)
    make_cylinder("SideBtn", radius=0.016, depth=0.04, loc=(0.095, 0, 0.10), rot=(0, -0.65, 0), mat=hand, bevel=0.004)


def build_walkie_talkie():
    yellow = make_mat("RadioYellow", "#F2B62C", roughness=0.32, coat=0.4)
    dark = make_mat("RadioDark", "#282E36", roughness=0.45)
    led = make_mat("RadioLED", "#32FF74", roughness=0.1, emission="#32FF74", emission_strength=2.2)
    lcd = make_mat("RadioLCD", "#7CE0C8", roughness=0.15, emission="#48B8A2", emission_strength=0.4)
    make_box("RadioBody", size=(0.14, 0.075, 0.24), loc=(0, 0, -0.05), mat=yellow, bevel=0.018)
    make_box("Faceplate", size=(0.115, 0.018, 0.20), loc=(0, 0.036, -0.05), mat=dark, bevel=0.006)
    make_box("Screen", size=(0.088, 0.010, 0.052), loc=(0, 0.044, 0.01), mat=lcd, bevel=0.003)
    for sz in (-0.045, -0.072, -0.099):
        make_box(f"Grille{sz}", size=(0.082, 0.010, 0.010), loc=(0, 0.045, sz), mat=yellow, bevel=0.002)
    make_cylinder("Antenna", radius=0.012, radius2=0.007, depth=0.17, loc=(0.042, 0, 0.15), mat=dark)
    make_sphere("LED", radius=0.011, loc=(-0.035, 0.045, 0.055), mat=led)
    make_box("PTTBtn", size=(0.020, 0.035, 0.065), loc=(-0.075, 0, -0.01), mat=make_mat("PTTRed", "#D93832", roughness=0.3), bevel=0.004)


def build_golden_lunch_pass():
    gold = make_mat("TicketGold", "#FFD046", roughness=0.12, metallic=0.98, coat=0.9, emission="#FFB820", emission_strength=0.15)
    trim = make_mat("TicketTrim", "#B87A14", roughness=0.22, metallic=0.95)
    make_box("TicketPlate", size=(0.34, 0.016, 0.18), loc=(0, 0, 0), mat=gold, bevel=0.006)
    make_box("InnerBorder", size=(0.30, 0.020, 0.14), loc=(0, 0, 0), mat=trim, bevel=0.004)
    make_box("InnerFace", size=(0.28, 0.023, 0.12), loc=(0, 0, 0), mat=gold, bevel=0.003)
    # Embossed star crest & notched ticket accents
    make_cylinder("StarCrest", radius=0.045, depth=0.014, loc=(0, 0.012, 0), rot=(math.radians(90), 0, 0), mat=trim)
    for sx in (-0.10, 0.10):
        make_box(f"Bar{sx}", size=(0.045, 0.012, 0.018), loc=(sx, 0.013, 0), mat=trim, bevel=0.002)


def build_master_keychain():
    brass = make_mat("KeyBrass", "#E6B63C", roughness=0.18, metallic=0.95)
    copper = make_mat("KeyCopper", "#C97848", roughness=0.22, metallic=0.92)
    steel = make_mat("KeySteel", "#C8D2DC", roughness=0.18, metallic=0.94)
    leather = make_mat("KeyFob", "#6B3822", roughness=0.58)
    make_torus("SplitRing", major_r=0.065, minor_r=0.011, loc=(0, 0, 0.11), rot=(math.radians(90), 0, 0), mat=brass)
    key_specs = [
        (-0.07, -0.02, 0.38, brass),
        (-0.02, -0.04, 0.12, steel),
        (0.03, -0.04, -0.14, brass),
        (0.08, -0.02, -0.40, copper),
    ]
    for i, (kx, kz, rot_y, km) in enumerate(key_specs):
        make_torus(f"KeyBow{i}", major_r=0.028, minor_r=0.009, loc=(kx, 0, 0.04), rot=(math.radians(90), rot_y, 0), mat=km)
        make_box(f"KeyBlade{i}", size=(0.020, 0.009, 0.14), loc=(kx * 1.45, 0, -0.05), rot=(0, rot_y, 0), mat=km, bevel=0.002)
        make_box(f"KeyBit{i}", size=(0.032, 0.009, 0.028), loc=(kx * 1.65 + 0.012, 0, -0.10), rot=(0, rot_y, 0), mat=km, bevel=0.002)
    make_box("LeatherFob", size=(0.055, 0.016, 0.095), loc=(0, -0.03, 0.01), mat=leather, bevel=0.008)


def build_retro_handheld():
    shell = make_mat("RetroPurple", "#6E4CB8", roughness=0.22, coat=0.75)
    bezel = make_mat("RetroBezel", "#262A34", roughness=0.30)
    screen = make_mat("RetroScreen", "#8ED862", roughness=0.12, emission="#6AC848", emission_strength=0.65)
    btn_m = make_mat("RetroMagenta", "#D63674", roughness=0.25)
    dpad = make_mat("RetroDark", "#1F232A", roughness=0.35)
    make_box("ConsoleBody", size=(0.21, 0.052, 0.30), loc=(0, 0, 0), mat=shell, bevel=0.018)
    make_box("Bezel", size=(0.175, 0.012, 0.135), loc=(0, 0.026, 0.065), mat=bezel, bevel=0.006)
    make_box("Screen", size=(0.135, 0.010, 0.105), loc=(0, 0.030, 0.065), mat=screen, bevel=0.002)
    # D-Pad
    make_box("DPadV", size=(0.022, 0.018, 0.068), loc=(-0.052, 0.030, -0.062), mat=dpad, bevel=0.004)
    make_box("DPadH", size=(0.068, 0.018, 0.022), loc=(-0.052, 0.030, -0.062), mat=dpad, bevel=0.004)
    # A / B buttons
    make_cylinder("BtnA", radius=0.020, depth=0.018, loc=(0.068, 0.030, -0.050), rot=(math.radians(90), 0, 0), mat=btn_m, bevel=0.004)
    make_cylinder("BtnB", radius=0.020, depth=0.018, loc=(0.028, 0.030, -0.075), rot=(math.radians(90), 0, 0), mat=btn_m, bevel=0.004)


def build_antique_globe():
    walnut = make_mat("GlobeWalnut", "#5A321C", roughness=0.32, coat=0.45)
    brass = make_mat("GlobeBrass", "#E4B53E", roughness=0.16, metallic=0.95)
    ocean = make_mat("GlobeOcean", "#2E6A84", roughness=0.22, coat=0.7)
    land = make_mat("GlobeLand", "#D9B978", roughness=0.42)
    # Turned wooden stand
    make_lathe("Stand", [(0.10, -0.18), (0.095, -0.155), (0.045, -0.135), (0.024, -0.09), (0.032, -0.07)], mat=walnut)
    # Brass meridian ring
    make_torus("Meridian", major_r=0.145, minor_r=0.011, loc=(0, 0, 0.05), rot=(math.radians(90), 0.35, 0), mat=brass)
    make_cylinder("AxisPin", radius=0.009, depth=0.32, loc=(0, 0, 0.05), rot=(0, 0.35, 0), mat=brass)
    # Globe sphere + sculpted stylized continents
    make_sphere("GlobeSphere", radius=0.125, segments=32, rings=22, loc=(0, 0, 0.05), mat=ocean)
    continents = [
        (0.06, 0.09, 0.09, 0.055),
        (-0.07, 0.08, 0.07, 0.048),
        (0.02, -0.10, 0.03, 0.052),
        (-0.08, -0.06, 0.10, 0.042),
    ]
    for i, (cx, cy, cz, r) in enumerate(continents):
        make_sphere(f"Continent{i}", radius=r, scale=(1.2, 0.9, 0.8), loc=(cx, cy, cz), mat=land)


def build_golden_fountain_pen():
    ebony = make_mat("PenEbony", "#1C1E26", roughness=0.10, coat=1.0)
    gold = make_mat("PenGold24k", "#F8CA3C", roughness=0.10, metallic=0.98, coat=0.8)
    velvet = make_mat("PenVelvet", "#6E1E2A", roughness=0.85, sheen=0.7)
    # Velvet presentation case base
    make_box("VelvetTray", size=(0.36, 0.12, 0.032), loc=(0, 0, -0.07), mat=velvet, bevel=0.010)
    # Diagonal angled fountain pen resting proudly
    rot = (0, math.radians(74), math.radians(15))
    make_cylinder("Barrel", radius=0.024, radius2=0.020, depth=0.20, loc=(-0.03, 0, 0.01), rot=rot, mat=ebony, bevel=0.004)
    make_cylinder("GoldBand", radius=0.026, depth=0.024, loc=(0.05, 0.01, 0.032), rot=rot, mat=gold)
    make_cylinder("Grip", radius=0.020, radius2=0.016, depth=0.05, loc=(0.085, 0.018, 0.042), rot=rot, mat=ebony)
    make_cylinder("GoldNib", radius=0.016, radius2=0.002, depth=0.068, segments=6, loc=(0.135, 0.032, 0.058), rot=rot, mat=gold)
    make_box("GoldClip", size=(0.11, 0.010, 0.014), loc=(-0.04, 0.026, 0.028), rot=(0, -0.28, 0.25), mat=gold, bevel=0.003)


def build_school_trophy():
    """THE LEGENDARY 1985 CHAMPIONSHIP GOLDEN SCHOOL TROPHY!"""
    gold = make_mat("TrophyGold", "#FFD240", roughness=0.10, metallic=0.98, coat=0.9, emission="#FFB420", emission_strength=0.18)
    mahog = make_mat("TrophyMahog", "#4E2216", roughness=0.24, coat=0.7)
    plaque = make_mat("TrophyPlaque", "#F4D058", roughness=0.15, metallic=0.96)
    # Tiered mahogany pedestal
    make_box("BaseLower", size=(0.22, 0.22, 0.055), loc=(0, 0, -0.17), mat=mahog, bevel=0.008)
    make_box("BaseUpper", size=(0.17, 0.17, 0.065), loc=(0, 0, -0.115), mat=mahog, bevel=0.008)
    make_box("Plaque", size=(0.115, 0.014, 0.042), loc=(0, 0.088, -0.115), mat=plaque, bevel=0.003)
    # Classic gleaming lathed championship chalice!
    cup_profile = [
        (0.068, -0.082), (0.058, -0.065), (0.026, -0.042), (0.036, -0.018),
        (0.024, 0.008), (0.082, 0.042), (0.115, 0.115), (0.132, 0.175),
        (0.116, 0.182), (0.095, 0.155),
    ]
    make_lathe("TrophyCup", cup_profile, segments=32, mat=gold)
    # Twin sweeping ornate handles
    for sx in (-1, 1):
        pts = [
            (sx * 0.095, 0, 0.155),
            (sx * 0.165, 0, 0.155),
            (sx * 0.175, 0, 0.095),
            (sx * 0.135, 0, 0.045),
            (sx * 0.072, 0, 0.035),
        ]
        make_tube_path(f"Handle{sx}", pts, radius=0.014, segments=12, mat=gold)
    # Crown star finial floating/mounted at top!
    make_sphere("CrownCore", radius=0.035, loc=(0, 0, 0.215), mat=gold)
    for a in range(5):
        ang = a * (2 * math.pi / 5.0)
        make_cylinder(f"StarRay{a}", radius=0.014, radius2=0.002, depth=0.055, loc=(math.cos(ang) * 0.032, 0, 0.215 + math.sin(ang) * 0.032), rot=(0, -ang + math.pi * 0.5, 0), mat=gold)


ITEM_BUILDERS = {
    "red_paperclip": build_red_paperclip,
    "neon_eraser": build_neon_eraser,
    "friendship_bracelet": build_friendship_bracelet,
    "pudding_cup": build_pudding_cup,
    "origami_crane": build_origami_crane,
    "prism_markers": build_prism_markers,
    "marble_bag": build_marble_bag,
    "gold_star_roll": build_gold_star_roll,
    "coffee_mug": build_coffee_mug,
    "cinnamon_roll": build_cinnamon_roll,
    "vip_hall_pass": build_vip_hall_pass,
    "foil_dino_card": build_foil_dino_card,
    "solar_calculator": build_solar_calculator,
    "star_map": build_star_map,
    "signed_kickball": build_signed_kickball,
    "referee_whistle": build_referee_whistle,
    "stamp_kit": build_stamp_kit,
    "deluxe_yoyo": build_deluxe_yoyo,
    "first_aid_tin": build_first_aid_tin,
    "desk_plant": build_desk_plant,
    "adventure_novel": build_adventure_novel,
    "magnifying_glass": build_magnifying_glass,
    "pro_stopwatch": build_pro_stopwatch,
    "walkie_talkie": build_walkie_talkie,
    "golden_lunch_pass": build_golden_lunch_pass,
    "master_keychain": build_master_keychain,
    "retro_handheld": build_retro_handheld,
    "antique_globe": build_antique_globe,
    "golden_fountain_pen": build_golden_fountain_pen,
    "school_trophy": build_school_trophy,
}

if __name__ == "__main__":
    for item_id, fn in ITEM_BUILDERS.items():
        clear_scene()
        fn()
        out_glb = os.path.join(ITEMS_OUT, f"{item_id}.glb")
        out_blend = os.path.join(BLEND_DIR, "items", f"{item_id}.blend") if item_id in ("red_paperclip", "school_trophy", "retro_handheld", "cinnamon_roll") else None
        export_glb(out_glb, out_blend)
    print(f"BUILT ALL {len(ITEM_BUILDERS)} TRADE ITEMS SUCCESSFULLY!")
