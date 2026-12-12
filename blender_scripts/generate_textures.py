"""Generate high-resolution procedural PBR textures (Albedo, Roughness, Normal) for Sunnybrook Elementary.
Runs inside Blender 5.2's bundled Python (with numpy).
"""
import os
import math
import numpy as np
import bpy

OUT_DIR = "/Users/david/Documents/TradeUpGame/godot_project/assets/textures"
os.makedirs(OUT_DIR, exist_ok=True)


def save_rgba(name: str, rgba: np.ndarray, colorspace: str = "sRGB"):
    """Save HxWx4 float32 [0..1] array as PNG via bpy.data.images."""
    h, w, c = rgba.shape
    assert c == 4
    # Flip vertically because bpy images are bottom-up
    flipped = np.flipud(np.clip(rgba, 0.0, 1.0)).astype(np.float32)
    img = bpy.data.images.new(name, width=w, height=h, alpha=True, float_buffer=False)
    img.colorspace_settings.name = colorspace
    img.pixels.foreach_set(flipped.ravel())
    path = os.path.join(OUT_DIR, f"{name}.png")
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    print(f"Saved texture: {path} ({w}x{h})")


def save_rgb(name: str, rgb: np.ndarray, colorspace: str = "sRGB"):
    h, w, _ = rgb.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = rgb
    save_rgba(name, rgba, colorspace)


def save_gray(name: str, gray: np.ndarray):
    h, w = gray.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., 0] = gray
    rgba[..., 1] = gray
    rgba[..., 2] = gray
    save_rgba(name, rgba, "Non-Color")


def height_to_normal(height: np.ndarray, strength: float = 2.0) -> np.ndarray:
    """Convert tileable 2D heightmap [0..1] into OpenGL tangent-space normal map [0..1]."""
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.5 * strength
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.5 * strength
    nx = -dx
    ny = dy  # OpenGL Y+ up (image Y is down)
    nz = np.ones_like(height)
    length = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-8
    rgb = np.stack([nx / length * 0.5 + 0.5, ny / length * 0.5 + 0.5, nz / length * 0.5 + 0.5], axis=-1)
    return rgb.astype(np.float32)


def value_noise_2d(h: int, w: int, grid_y: int, grid_x: int, seed: int = 0) -> np.ndarray:
    """Fast tileable smooth bilinear value noise."""
    rng = np.random.default_rng(seed)
    grid = rng.random((grid_y, grid_x)).astype(np.float32)
    ys = np.linspace(0, grid_y, h, endpoint=False)
    xs = np.linspace(0, grid_x, w, endpoint=False)
    y0 = np.floor(ys).astype(int) % grid_y
    x0 = np.floor(xs).astype(int) % grid_x
    y1 = (y0 + 1) % grid_y
    x1 = (x0 + 1) % grid_x
    fy = (ys - np.floor(ys))
    fx = (xs - np.floor(xs))
    # Smoothstep
    fy = fy * fy * (3.0 - 2.0 * fy)
    fx = fx * fx * (3.0 - 2.0 * fx)
    v00 = grid[np.ix_(y0, x0)]
    v10 = grid[np.ix_(y1, x0)]
    v01 = grid[np.ix_(y0, x1)]
    v11 = grid[np.ix_(y1, x1)]
    top = v00 * (1.0 - fx[None, :]) + v01 * fx[None, :]
    bot = v10 * (1.0 - fx[None, :]) + v11 * fx[None, :]
    return top * (1.0 - fy[:, None]) + bot * fy[:, None]


def fbm_2d(h: int, w: int, base_grid: int = 8, octaves: int = 4, seed: int = 0) -> np.ndarray:
    total = np.zeros((h, w), dtype=np.float32)
    amp = 0.5
    norm = 0.0
    for i in range(octaves):
        g = base_grid * (2 ** i)
        total += amp * value_noise_2d(h, w, g, g, seed + i * 31)
        norm += amp
        amp *= 0.5
    return total / norm


def make_terrazzo_floor():
    """Warm cream school hallway terrazzo tiles with colorful aggregate chips & crisp grout."""
    size = 1024
    rng = np.random.default_rng(42)
    # Base warm cream/ivory with gentle variation
    n_subtle = fbm_2d(size, size, 6, 4, seed=101)
    base = np.zeros((size, size, 3), dtype=np.float32)
    base[..., 0] = 0.92 - n_subtle * 0.05
    base[..., 1] = 0.89 - n_subtle * 0.05
    base[..., 2] = 0.82 - n_subtle * 0.04

    rough = np.full((size, size), 0.24, dtype=np.float32) + n_subtle * 0.07
    height = np.full((size, size), 0.75, dtype=np.float32) + n_subtle * 0.04

    # Scatter terrazzo chips (warm amber, muted teal, terracotta, warm gray, ivory)
    palette = [
        (0.84, 0.65, 0.36),  # honey amber
        (0.32, 0.56, 0.58),  # school teal
        (0.76, 0.44, 0.34),  # terracotta
        (0.62, 0.59, 0.53),  # warm pebble
        (0.96, 0.94, 0.89),  # quartz white
        (0.38, 0.42, 0.46),  # slate
    ]
    yy, xx = np.mgrid[0:size, 0:size]
    for _ in range(950):
        cx = rng.integers(0, size)
        cy = rng.integers(0, size)
        rx = rng.uniform(3.5, 11.5)
        ry = rng.uniform(3.5, 11.5)
        ang = rng.uniform(0, math.pi)
        col = palette[rng.integers(0, len(palette))]
        # Small bounding box for speed
        rad = int(max(rx, ry) + 2)
        y0, y1 = max(0, cy - rad), min(size, cy + rad + 1)
        x0, x1 = max(0, cx - rad), min(size, cx + rad + 1)
        dy = (yy[y0:y1, x0:x1] - cy).astype(np.float32)
        dx = (xx[y0:y1, x0:x1] - cx).astype(np.float32)
        ca, sa = math.cos(ang), math.sin(ang)
        u = (dx * ca + dy * sa) / rx
        v = (-dx * sa + dy * ca) / ry
        # Slightly faceted organic stone shape
        mask = (u * u + v * v + 0.18 * np.abs(u * v)) < 1.0
        sub = base[y0:y1, x0:x1]
        sub[mask] = col
        rough[y0:y1, x0:x1][mask] = 0.18

    # Subtle 2x2 tile grid seams
    tiles = 4
    step = size // tiles
    grout = np.zeros((size, size), dtype=bool)
    for k in range(tiles):
        pos = k * step
        grout[max(0, pos - 2):pos + 3, :] = True
        grout[:, max(0, pos - 2):pos + 3] = True
    base[grout] = np.array([0.72, 0.68, 0.61], dtype=np.float32)
    rough[grout] = 0.72
    height[grout] = 0.25

    save_rgb("terrazzo_albedo", base)
    save_gray("terrazzo_roughness", rough)
    save_rgb("terrazzo_normal", height_to_normal(height, 3.0), "Non-Color")


def make_classroom_wood():
    """Warm honey-oak classroom hardwood planks."""
    size = 1024
    rng = np.random.default_rng(77)
    n_planks_y = 8
    plank_h = size // n_planks_y
    rgb = np.zeros((size, size, 3), dtype=np.float32)
    rough = np.full((size, size), 0.34, dtype=np.float32)
    height = np.full((size, size), 0.72, dtype=np.float32)

    grain_fine = value_noise_2d(size, size, 128, 16, seed=11)
    grain_wide = value_noise_2d(size, size, 32, 6, seed=22)

    for row in range(n_planks_y):
        y0 = row * plank_h
        y1 = y0 + plank_h
        offset = int((row % 2) * (size * 0.5) + rng.integers(-60, 60)) % size
        # Two planks per row horizontally
        splits = sorted([offset, (offset + size // 2) % size])
        for seg_idx in range(3):
            x_start = 0 if seg_idx == 0 else splits[seg_idx - 1]
            x_end = splits[0] if seg_idx == 0 else (splits[1] if seg_idx == 1 else size)
            if x_end <= x_start:
                continue
            tone = rng.uniform(-0.045, 0.045)
            # Honey oak base
            r = 0.72 + tone
            g = 0.53 + tone * 0.85
            b = 0.32 + tone * 0.6
            g_wave = np.sin(
                (np.arange(y0, y1)[:, None] * 0.22)
                + grain_wide[y0:y1, x_start:x_end] * 6.0
                + grain_fine[y0:y1, x_start:x_end] * 2.0
            ) * 0.5 + 0.5
            streak = (g_wave * 0.08 - 0.04) + (grain_fine[y0:y1, x_start:x_end] - 0.5) * 0.05
            rgb[y0:y1, x_start:x_end, 0] = r + streak
            rgb[y0:y1, x_start:x_end, 1] = g + streak * 0.8
            rgb[y0:y1, x_start:x_end, 2] = b + streak * 0.55
            rough[y0:y1, x_start:x_end] = 0.30 + g_wave * 0.14
            height[y0:y1, x_start:x_end] = 0.74 + g_wave * 0.05

        # Plank seams
        rgb[y0:y0 + 3, :] *= 0.55
        height[y0:y0 + 3, :] = 0.25
        rough[y0:y0 + 3, :] = 0.75
        for sx in splits:
            x_a, x_b = max(0, sx - 2), min(size, sx + 2)
            rgb[y0:y1, x_a:x_b] *= 0.58
            height[y0:y1, x_a:x_b] = 0.28
            rough[y0:y1, x_a:x_b] = 0.75

    save_rgb("wood_floor_albedo", rgb)
    save_gray("wood_floor_roughness", rough)
    save_rgb("wood_floor_normal", height_to_normal(height, 2.5), "Non-Color")


def make_cafeteria_tile():
    """Mid-century warm cream & soft sage-teal checkerboard linoleum."""
    size = 1024
    tiles = 4
    step = size // tiles
    yy, xx = np.mgrid[0:size, 0:size]
    ty = yy // step
    tx = xx // step
    checker = (tx + ty) % 2 == 0
    noise = fbm_2d(size, size, 8, 4, seed=303)
    speck = value_noise_2d(size, size, 96, 96, seed=304)

    c1 = np.array([0.93, 0.90, 0.83], dtype=np.float32)  # warm cream
    c2 = np.array([0.74, 0.84, 0.80], dtype=np.float32)  # soft mint-sage
    rgb = np.where(checker[..., None], c1, c2)
    rgb += (noise[..., None] - 0.5) * 0.05 + (speck[..., None] - 0.5) * 0.03

    rough = np.full((size, size), 0.26, dtype=np.float32) + noise * 0.08
    height = np.full((size, size), 0.78, dtype=np.float32)

    seam = ((yy % step) < 3) | ((xx % step) < 3)
    rgb[seam] *= 0.82
    rough[seam] = 0.65
    height[seam] = 0.35

    save_rgb("cafeteria_tile_albedo", rgb)
    save_gray("cafeteria_tile_roughness", rough)
    save_rgb("cafeteria_tile_normal", height_to_normal(height, 2.2), "Non-Color")


def make_office_carpet():
    """Warm slate-navy woven carpet for Principal's office & Library rug."""
    size = 512
    yy, xx = np.mgrid[0:size, 0:size]
    weave = (np.sin(xx * 0.75) * np.sin(yy * 0.75)) * 0.5 + 0.5
    n = fbm_2d(size, size, 8, 4, seed=401)
    rgb = np.zeros((size, size, 3), dtype=np.float32)
    rgb[..., 0] = 0.21 + weave * 0.035 + n * 0.04
    rgb[..., 1] = 0.27 + weave * 0.035 + n * 0.04
    rgb[..., 2] = 0.36 + weave * 0.045 + n * 0.05
    rough = np.full((size, size), 0.88, dtype=np.float32)
    height = 0.5 + weave * 0.22 + n * 0.08
    save_rgb("office_carpet_albedo", rgb)
    save_gray("office_carpet_roughness", rough)
    save_rgb("office_carpet_normal", height_to_normal(height, 2.5), "Non-Color")


def make_school_wall():
    """Classic school interior wall: warm cream plaster above, painted sage-cream beadboard wainscot & wood rail below."""
    size = 1024
    yy, xx = np.mgrid[0:size, 0:size]
    # Note: top of image (y=0) is top of wall; bottom (y=size) is floor
    n = fbm_2d(size, size, 10, 4, seed=505)
    rgb = np.zeros((size, size, 3), dtype=np.float32)
    rough = np.full((size, size), 0.72, dtype=np.float32)
    height = np.full((size, size), 0.55, dtype=np.float32) + n * 0.05

    # Upper painted sunlit warm cream plaster
    rgb[..., 0] = 0.95 - n * 0.04
    rgb[..., 1] = 0.92 - n * 0.04
    rgb[..., 2] = 0.85 - n * 0.035

    # Chair rail band around y = 63%..67%
    rail_y0, rail_y1 = int(size * 0.63), int(size * 0.67)
    rgb[rail_y0:rail_y1, :] = np.array([0.70, 0.50, 0.30], dtype=np.float32)
    rough[rail_y0:rail_y1, :] = 0.38
    height[rail_y0:rail_y1, :] = 0.85

    # Lower wainscoting beadboard (warm muted teal-sage painted wood)
    w_y0 = rail_y1
    beads = (xx % 32) < 4
    rgb[w_y0:, :, 0] = 0.79 - n[w_y0:, :] * 0.03
    rgb[w_y0:, :, 1] = 0.83 - n[w_y0:, :] * 0.03
    rgb[w_y0:, :, 2] = 0.78 - n[w_y0:, :] * 0.03
    rgb[w_y0:, :][beads[w_y0:, :]] *= 0.88
    height[w_y0:, :][beads[w_y0:, :]] = 0.32
    rough[w_y0:, :] = 0.48

    # Baseboard at bottom
    base_y0 = int(size * 0.94)
    rgb[base_y0:, :] = np.array([0.56, 0.39, 0.24], dtype=np.float32)
    height[base_y0:, :] = 0.88
    rough[base_y0:, :] = 0.40

    save_rgb("school_wall_albedo", rgb)
    save_gray("school_wall_roughness", rough)
    save_rgb("school_wall_normal", height_to_normal(height, 3.0), "Non-Color")


def make_brick_wall():
    """Warm schoolhouse terracotta brick for courtyard & exterior trim."""
    size = 1024
    rng = np.random.default_rng(606)
    rows = 16
    cols = 8
    rh = size // rows
    cw = size // cols
    rgb = np.zeros((size, size, 3), dtype=np.float32)
    height = np.full((size, size), 0.72, dtype=np.float32)
    rough = np.full((size, size), 0.76, dtype=np.float32)
    n = fbm_2d(size, size, 12, 4, seed=607)

    mortar = np.array([0.82, 0.79, 0.73], dtype=np.float32)
    rgb[...] = mortar

    for r in range(rows):
        y0 = r * rh
        y1 = y0 + rh
        x_off = (r % 2) * (cw // 2)
        for c in range(-1, cols + 1):
            x0 = c * cw + x_off
            x1 = x0 + cw
            # Clamp with mortar inset
            ya, yb = y0 + 4, y1 - 3
            xa, xb = max(0, x0 + 4), min(size, x1 - 3)
            if xb <= xa:
                continue
            v = rng.uniform(-0.06, 0.06)
            col = np.array([0.70 + v, 0.34 + v * 0.6, 0.25 + v * 0.4], dtype=np.float32)
            rgb[ya:yb, xa:xb] = col + (n[ya:yb, xa:xb, None] - 0.5) * 0.08
            height[ya:yb, xa:xb] = 0.82 + n[ya:yb, xa:xb] * 0.08
            rough[ya:yb, xa:xb] = 0.72 + n[ya:yb, xa:xb] * 0.12

    mortar_mask = height < 0.75
    height[mortar_mask] = 0.30
    rough[mortar_mask] = 0.92

    save_rgb("brick_albedo", rgb)
    save_gray("brick_roughness", rough)
    save_rgb("brick_normal", height_to_normal(height, 3.8), "Non-Color")


def make_courtyard_pavers():
    """Sun-warmed sandstone courtyard pavers."""
    size = 1024
    rng = np.random.default_rng(707)
    n = fbm_2d(size, size, 8, 4, seed=708)
    rgb = np.zeros((size, size, 3), dtype=np.float32)
    height = np.full((size, size), 0.75, dtype=np.float32)
    rough = np.full((size, size), 0.70, dtype=np.float32)

    grid = 4
    step = size // grid
    for gy in range(grid):
        for gx in range(grid):
            y0, y1 = gy * step, (gy + 1) * step
            x0, x1 = gx * step, (gx + 1) * step
            v = rng.uniform(-0.04, 0.04)
            col = np.array([0.84 + v, 0.78 + v, 0.67 + v], dtype=np.float32)
            rgb[y0:y1, x0:x1] = col + (n[y0:y1, x0:x1, None] - 0.5) * 0.08
            # Grout border
            rgb[y0:y0 + 5, x0:x1] = np.array([0.56, 0.54, 0.46])
            rgb[y0:y1, x0:x0 + 5] = np.array([0.56, 0.54, 0.46])
            height[y0:y0 + 5, x0:x1] = 0.25
            height[y0:y1, x0:x0 + 5] = 0.25
            rough[y0:y0 + 5, x0:x1] = 0.92
            rough[y0:y1, x0:x0 + 5] = 0.92

    save_rgb("pavers_albedo", rgb)
    save_gray("pavers_roughness", rough)
    save_rgb("pavers_normal", height_to_normal(height, 3.2), "Non-Color")


def make_grass():
    """Lush sunlit stylized meadow grass."""
    size = 512
    n1 = fbm_2d(size, size, 8, 4, seed=801)
    n2 = value_noise_2d(size, size, 64, 64, seed=802)
    rgb = np.zeros((size, size, 3), dtype=np.float32)
    rgb[..., 0] = 0.30 + n1 * 0.14 + n2 * 0.05
    rgb[..., 1] = 0.58 + n1 * 0.16 + n2 * 0.06
    rgb[..., 2] = 0.22 + n1 * 0.06
    rough = np.full((size, size), 0.86, dtype=np.float32)
    save_rgb("grass_albedo", rgb)
    save_gray("grass_roughness", rough)


def draw_rect(img, x0, y0, x1, y1, color):
    h, w, _ = img.shape
    img[max(0, y0):min(h, y1), max(0, x0):min(w, x1)] = color


def draw_circle(img, cx, cy, r, color):
    h, w, _ = img.shape
    y0, y1 = max(0, int(cy - r - 1)), min(h, int(cy + r + 2))
    x0, x1 = max(0, int(cx - r - 1)), min(w, int(cx + r + 2))
    yy, xx = np.mgrid[y0:y1, x0:x1]
    mask = ((xx - cx) ** 2 + (yy - cy) ** 2) <= r * r
    img[y0:y1, x0:x1][mask] = color


def draw_line(img, x0, y0, x1, y1, color, thickness=3, alpha=1.0):
    h, w, _ = img.shape
    steps = int(max(abs(x1 - x0), abs(y1 - y0)) * 1.5) + 1
    xs = np.linspace(x0, x1, steps)
    ys = np.linspace(y0, y1, steps)
    for x, y in zip(xs, ys):
        ix, iy = int(round(x)), int(round(y))
        ya, yb = max(0, iy - thickness), min(h, iy + thickness + 1)
        xa, xb = max(0, ix - thickness), min(w, ix + thickness + 1)
        if alpha >= 0.99:
            img[ya:yb, xa:xb] = color
        else:
            img[ya:yb, xa:xb] = img[ya:yb, xa:xb] * (1.0 - alpha) + np.array(color) * alpha


def make_chalkboard():
    """Rich dusty slate-green chalkboard with charming 5th-grade diagrams & trade-up doodle."""
    h, w = 512, 1024
    n = fbm_2d(h, w, 8, 4, seed=901)
    dust = fbm_2d(h, w, 4, 3, seed=902)
    rgb = np.zeros((h, w, 3), dtype=np.float32)
    rgb[..., 0] = 0.13 + dust * 0.08 + n * 0.02
    rgb[..., 1] = 0.25 + dust * 0.09 + n * 0.02
    rgb[..., 2] = 0.20 + dust * 0.08 + n * 0.02

    chalk = (0.93, 0.93, 0.89)
    yellow = (0.96, 0.86, 0.45)
    coral = (0.95, 0.56, 0.50)
    sky = (0.58, 0.85, 0.95)

    # Top header underline & neat chalk lines (simulating "ROOM 101 - 5TH GRADE" & math notes)
    draw_line(rgb, 55, 78, 420, 78, yellow, 2, 0.85)
    # Stylized block title strokes: "5TH GRADE"
    for i, x in enumerate(range(70, 400, 36)):
        draw_line(rgb, x, 42, x + 22, 42, chalk, 2, 0.78)
        draw_line(rgb, x + 4, 42, x + 4, 66, chalk, 2, 0.78)
        if i % 2 == 0:
            draw_line(rgb, x + 4, 54, x + 20, 54, chalk, 2, 0.78)
        else:
            draw_line(rgb, x + 20, 42, x + 20, 66, chalk, 2, 0.78)

    # Geometry right triangle & angles (left side)
    draw_line(rgb, 90, 350, 290, 350, sky, 2, 0.85)
    draw_line(rgb, 90, 350, 90, 180, sky, 2, 0.85)
    draw_line(rgb, 90, 180, 290, 350, sky, 2, 0.85)
    # Right angle square
    draw_line(rgb, 90, 326, 114, 326, yellow, 2, 0.8)
    draw_line(rgb, 114, 326, 114, 350, yellow, 2, 0.8)
    # Fraction bar notes
    for row_y in [145, 200, 255]:
        draw_line(rgb, 340, row_y, 500, row_y, chalk, 2, 0.65)
        draw_line(rgb, 340, row_y + 18, 460, row_y + 18, chalk, 2, 0.55)

    # Right side: Fun "TRADE UP!" stair-step diagram (Paperclip -> Star -> Trophy!)
    # Staircase
    sx, sy = 580, 380
    for step in range(4):
        nx, ny = sx + 75, sy - 55
        draw_line(rgb, sx, sy, nx, sy, yellow, 3, 0.85)
        draw_line(rgb, nx, sy, nx, ny, yellow, 3, 0.85)
        sx, sy = nx, ny
    # Glowing trophy sketch at top-right
    draw_circle(rgb, 895, 130, 28, yellow)
    draw_circle(rgb, 895, 130, 20, (0.17, 0.28, 0.23))
    draw_line(rgb, 895, 158, 895, 185, yellow, 3, 0.9)
    draw_line(rgb, 872, 188, 918, 188, yellow, 3, 0.9)
    # Red paperclip sketch at bottom-left of stairs
    draw_line(rgb, 560, 350, 600, 350, coral, 3, 0.9)
    draw_line(rgb, 600, 350, 600, 368, coral, 3, 0.9)
    draw_line(rgb, 568, 368, 600, 368, coral, 3, 0.9)
    draw_line(rgb, 568, 358, 568, 368, coral, 3, 0.9)
    # Solar system doodle top-center
    draw_circle(rgb, 650, 120, 24, yellow)
    for ox, oy, rad, col in [(710, 115, 8, coral), (750, 132, 12, sky), (795, 108, 7, chalk)]:
        draw_circle(rgb, ox, oy, rad, col)

    rough = np.full((h, w), 0.84, dtype=np.float32) - dust * 0.06
    save_rgb("chalkboard_albedo", rgb)
    save_gray("chalkboard_roughness", rough)


def make_corkboard():
    """Textured cork bulletin board pinned with bright school flyers & gold stars."""
    h, w = 512, 1024
    n1 = fbm_2d(h, w, 24, 4, seed=950)
    n2 = value_noise_2d(h, w, 128, 128, seed=951)
    rgb = np.zeros((h, w, 3), dtype=np.float32)
    rgb[..., 0] = 0.66 + (n1 - 0.5) * 0.14 + (n2 - 0.5) * 0.08
    rgb[..., 1] = 0.48 + (n1 - 0.5) * 0.12 + (n2 - 0.5) * 0.06
    rgb[..., 2] = 0.30 + (n1 - 0.5) * 0.08 + (n2 - 0.5) * 0.04

    flyers = [
        (50, 45, 250, 290, (0.98, 0.95, 0.84), (0.86, 0.28, 0.24)),
        (295, 65, 510, 330, (0.84, 0.94, 0.96), (0.18, 0.52, 0.62)),
        (555, 40, 770, 285, (0.99, 0.90, 0.66), (0.86, 0.50, 0.14)),
        (805, 70, 975, 320, (0.94, 0.88, 0.96), (0.50, 0.30, 0.66)),
        (95, 315, 340, 470, (0.95, 0.98, 0.88), (0.28, 0.62, 0.36)),
        (515, 315, 760, 470, (0.99, 0.94, 0.92), (0.82, 0.32, 0.42)),
    ]
    for x0, y0, x1, y1, paper, accent in flyers:
        # Drop shadow
        draw_rect(rgb, x0 + 6, y0 + 6, x1 + 6, y1 + 6, (0.38, 0.27, 0.16))
        draw_rect(rgb, x0, y0, x1, y1, paper)
        # Header banner
        draw_rect(rgb, x0 + 12, y0 + 18, x1 - 12, y0 + 52, accent)
        # Simulated text lines
        for ly in range(y0 + 72, y1 - 24, 24):
            draw_rect(rgb, x0 + 18, ly, x1 - 28 - ((ly * 7) % 45), ly + 7, (0.35, 0.37, 0.40))
        # Pushpin
        draw_circle(rgb, (x0 + x1) // 2, y0 + 12, 9, (0.92, 0.22, 0.22))
        draw_circle(rgb, (x0 + x1) // 2 - 2, y0 + 10, 3, (1.0, 0.85, 0.85))

    save_rgb("corkboard_albedo", rgb)


def make_posters():
    """Four crisp stylized elementary school posters for hallways, library, classroom & cafeteria."""
    h, w = 768, 512

    # 1. Solar System Science Poster (deep midnight blue + warm planets)
    p1 = np.zeros((h, w, 3), dtype=np.float32)
    p1[...] = (0.11, 0.16, 0.29)
    draw_rect(p1, 18, 18, w - 18, h - 18, (0.14, 0.20, 0.35))
    draw_rect(p1, 32, 32, w - 32, 110, (0.93, 0.72, 0.26))
    # Sun + planets + rings
    draw_circle(p1, 256, 260, 74, (0.98, 0.78, 0.24))
    draw_circle(p1, 130, 420, 32, (0.86, 0.42, 0.28))
    draw_circle(p1, 355, 445, 44, (0.28, 0.64, 0.76))
    draw_circle(p1, 245, 595, 54, (0.88, 0.68, 0.44))
    draw_line(p1, 155, 625, 335, 565, (0.95, 0.87, 0.68), 6)
    rng = np.random.default_rng(1)
    for _ in range(90):
        draw_circle(p1, rng.integers(36, w - 36), rng.integers(125, h - 36), rng.integers(2, 5), (0.98, 0.96, 0.86))
    save_rgb("poster_science", p1)

    # 2. School Spirit Crest Poster (Oakridge Owls - teal & gold)
    p2 = np.zeros((h, w, 3), dtype=np.float32)
    p2[...] = (0.16, 0.42, 0.46)
    draw_rect(p2, 22, 22, w - 22, h - 22, (0.96, 0.93, 0.85))
    draw_rect(p2, 38, 38, w - 38, 140, (0.16, 0.42, 0.46))
    # Gold shield / owl badge
    draw_circle(p2, 256, 370, 145, (0.90, 0.68, 0.22))
    draw_circle(p2, 256, 370, 122, (0.16, 0.42, 0.46))
    # Stylized geometric owl eyes & beak
    draw_circle(p2, 206, 345, 36, (0.98, 0.95, 0.88))
    draw_circle(p2, 306, 345, 36, (0.98, 0.95, 0.88))
    draw_circle(p2, 206, 345, 16, (0.12, 0.14, 0.18))
    draw_circle(p2, 306, 345, 16, (0.12, 0.14, 0.18))
    draw_circle(p2, 256, 395, 22, (0.93, 0.66, 0.20))
    draw_rect(p2, 85, 575, w - 85, 650, (0.85, 0.36, 0.26))
    save_rgb("poster_spirit", p2)

    # 3. Cafeteria Fresh Food Poster (warm cream, terracotta apple & emerald leaf)
    p3 = np.zeros((h, w, 3), dtype=np.float32)
    p3[...] = (0.97, 0.93, 0.84)
    draw_rect(p3, 24, 24, w - 24, 130, (0.28, 0.60, 0.38))
    draw_circle(p3, 225, 380, 95, (0.86, 0.26, 0.24))
    draw_circle(p3, 287, 380, 95, (0.86, 0.26, 0.24))
    draw_circle(p3, 210, 340, 24, (0.96, 0.56, 0.50))
    draw_line(p3, 256, 290, 268, 220, (0.42, 0.28, 0.16), 8)
    draw_circle(p3, 305, 245, 32, (0.30, 0.66, 0.34))
    draw_rect(p3, 60, 560, w - 60, 670, (0.94, 0.74, 0.28))
    save_rgb("poster_cafeteria", p3)

    # 4. Library Reading Poster (warm mustard, open book & sparkling stars)
    p4 = np.zeros((h, w, 3), dtype=np.float32)
    p4[...] = (0.93, 0.72, 0.30)
    draw_rect(p4, 22, 22, w - 22, h - 22, (0.98, 0.94, 0.86))
    draw_rect(p4, 40, 40, w - 40, 135, (0.22, 0.34, 0.56))
    # Open book silhouette
    draw_rect(p4, 80, 360, 250, 520, (0.22, 0.34, 0.56))
    draw_rect(p4, 262, 360, 432, 520, (0.22, 0.34, 0.56))
    draw_rect(p4, 96, 376, 244, 504, (0.99, 0.98, 0.94))
    draw_rect(p4, 268, 376, 416, 504, (0.99, 0.98, 0.94))
    # Floating stars above book
    for cx, cy, r, col in [(256, 255, 34, (0.93, 0.66, 0.20)), (165, 295, 20, (0.85, 0.38, 0.28)), (345, 285, 22, (0.24, 0.60, 0.62))]:
        draw_circle(p4, cx, cy, r, col)
    draw_rect(p4, 70, 585, w - 70, 665, (0.85, 0.38, 0.28))
    save_rgb("poster_reading", p4)


if __name__ == "__main__":
    make_terrazzo_floor()
    make_classroom_wood()
    make_cafeteria_tile()
    make_office_carpet()
    make_school_wall()
    make_brick_wall()
    make_courtyard_pavers()
    make_grass()
    make_chalkboard()
    make_corkboard()
    make_posters()
    print("ALL TEXTURES GENERATED SUCCESSFULLY!")
