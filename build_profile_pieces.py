import os
import json
from PIL import Image

OUT_DIR = "Assets/Heroes/LyraChibi/PiezasPerfil"
os.makedirs(OUT_DIR, exist_ok=True)

# -------------------------------------------------------------------------
# 1. LOAD SOURCE REFERENCE IMAGES
# Accepts both .jpg and .png
# -------------------------------------------------------------------------
IDLE_PATH = "Assets/Heroes/LyraChibi/Referencias/Lyra_perfil_idle.jpg"
if not os.path.exists(IDLE_PATH):
    IDLE_PATH = "Assets/Heroes/LyraChibi/Referencias/Lyra_perfil_idle.png"

WALK_PATH = "Assets/Heroes/LyraChibi/Referencias/Lyra_perfil_walk.jpg"
if not os.path.exists(WALK_PATH):
    WALK_PATH = "Assets/Heroes/LyraChibi/Referencias/Lyra_perfil_walk.png"

im_idle_raw = Image.open(IDLE_PATH)
im_walk_raw = Image.open(WALK_PATH)

# -------------------------------------------------------------------------
# 2. NEAREST NEIGHBOR DOWNSCALING & ALIGNMENT TO 48x48
# -------------------------------------------------------------------------
# IDLE:
# Character raw bounds: x=[447, 1160] (w=714), y=[682, 1846] (h=1165)
# Using SCALE = 31: 48 * 31 = 1488 box
# Ground foot placed at y=40, top of hood at y=3
SCALE_IDLE = 31
BOX_SIZE_IDLE = SCALE_IDLE * 48
BY_IDLE = 1846 - 40 * SCALE_IDLE
BX_IDLE = 803 - 24 * SCALE_IDLE
BOX_IDLE = (BX_IDLE, BY_IDLE, BX_IDLE + BOX_SIZE_IDLE, BY_IDLE + BOX_SIZE_IDLE)

im_idle_nn = im_idle_raw.crop(BOX_IDLE).resize((48, 48), Image.Resampling.NEAREST).convert("RGBA")

# WALK:
# Character raw bounds: x=[431, 1109] (w=679), y=[792, 1671] (h=880)
# Scaled to match the chibi character proportions and align neck/ground:
# Scale 880 / 37 = 23.784
SCALE_WALK = 880 / 37.0
BOX_SIZE_WALK = int(SCALE_WALK * 48)
BY_WALK = int(1671 - 40 * SCALE_WALK)
# Align horizontally so the neck/collar at y=20 aligns with idle hood
BX_WALK = int((431 + 1109) // 2 - 24 * SCALE_WALK)
BOX_WALK = (BX_WALK, BY_WALK, BX_WALK + BOX_SIZE_WALK, BY_WALK + BOX_SIZE_WALK)

im_walk_nn = im_walk_raw.crop(BOX_WALK).resize((48, 48), Image.Resampling.NEAREST).convert("RGBA")

def is_fringe_or_bg(r, g, b):
    # Pure white or near-white background
    if r > 230 and g > 230 and b > 230:
        return True
    if min(r, g, b) > 195 and (max(r, g, b) - min(r, g, b) < 30):
        return True
    if min(r, g, b) > 215:
        return True
    return False

def sanitize_non_white(r, g, b):
    # Reserve #FFFFFF strictly for eyes
    if r >= 254 and g >= 254 and b >= 254:
        return (254, 250, 250)
    return (r, g, b)

# Canvases for 48x48 pieces
c_capucha_idle = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_cuerpo_idle = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_capa_idle = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_cuerpo_walk = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_capa_walk = Image.new("RGBA", (48, 48), (0, 0, 0, 0))

# -------------------------------------------------------------------------
# 3. CAPUCHA IDLE (capucha_idle.png)
# Hood, face shadow void, and glowing pure white (#FFFFFF) eyes
# -------------------------------------------------------------------------
# Exact profile eye coordinates inside face void
eye_coords = {(28, 13), (29, 13), (30, 13), (29, 14), (30, 14)}

for y in range(3, 21):
    for x in range(13, 36):
        r, g, b, a = im_idle_nn.getpixel((x, y))
        if is_fringe_or_bg(r, g, b) and (x, y) not in eye_coords:
            continue
        
        # Upper hood and face void
        if (x, y) in eye_coords:
            c_capucha_idle.putpixel((x, y), (255, 255, 255, 255))
        else:
            sr, sg, sb = sanitize_non_white(r, g, b)
            c_capucha_idle.putpixel((x, y), (sr, sg, sb, 255))

# Include the hanging slime hair curl on the left down to y=22
for (hx, hy) in [(16, 21), (17, 21), (18, 21), (19, 21), (15, 22), (16, 22)]:
    r, g, b, a = im_idle_nn.getpixel((hx, hy))
    if not is_fringe_or_bg(r, g, b):
        sr, sg, sb = sanitize_non_white(r, g, b)
        c_capucha_idle.putpixel((hx, hy), (sr, sg, sb, 255))

# Deep shadow face void inside hood to frame the glowing eye
for vp in [
    (27, 12), (28, 12), (31, 12), (32, 12), (33, 12), (34, 12),
    (31, 13), (32, 13), (33, 13), (34, 13),
    (27, 14), (28, 14), (31, 14), (32, 14), (33, 14), (34, 14),
    (27, 15), (28, 15), (29, 15), (30, 15), (31, 15), (32, 15), (33, 15),
    (27, 16), (28, 16), (29, 16), (30, 16), (31, 16), (32, 16),
    (27, 17), (28, 17), (29, 17), (30, 17), (31, 17), (32, 17)
]:
    c_capucha_idle.putpixel(vp, (12, 5, 18, 255))

# Pure white eye glow
for ep in eye_coords:
    c_capucha_idle.putpixel(ep, (255, 255, 255, 255))

# Hood crown dark contours
c_capucha_idle.putpixel((24, 3), (35, 12, 24, 255))
c_capucha_idle.putpixel((25, 3), (35, 12, 24, 255))

# -------------------------------------------------------------------------
# 4. CAPA IDLE (capa_idle.png)
# Crimson cape hanging straight down behind the back
# -------------------------------------------------------------------------
for y in range(21, 40):
    for x in range(14, 24):
        # Exclude slime hair curl handled by capucha
        if y <= 22 and x <= 19:
            continue
        r, g, b, a = im_idle_nn.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        
        # Cape pixels: crimson cloth tones or dark contours
        is_red = (r > 70 and r > b * 1.05) or (r > 90 and r > g * 1.15)
        is_dark = (r < 50 and g < 50 and b < 50)
        
        if is_red or is_dark or x <= 22:
            sr, sg, sb = sanitize_non_white(r, g, b)
            c_capa_idle.putpixel((x, y), (sr, sg, sb, 255))

# Ensure clean closed outer contour on cape left edge
for y in range(24, 38):
    # Find leftmost pixel in row
    for x in range(14, 24):
        if c_capa_idle.getpixel((x, y))[3] > 0:
            c_capa_idle.putpixel((x, y), (35, 12, 22, 255))
            break

# -------------------------------------------------------------------------
# 5. CUERPO IDLE (cuerpo_idle.png)
# Torso in profile with resting arm, and legs together ("torso y piernas juntas")
# -------------------------------------------------------------------------
for y in range(21, 41):
    for x in range(22, 35):
        r, g, b, a = im_idle_nn.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        
        sr, sg, sb = sanitize_non_white(r, g, b)
        c_cuerpo_idle.putpixel((x, y), (sr, sg, sb, 255))

# Refine feet together at y=38..40, x=24..30
c_cuerpo_idle.putpixel((24, 39), (32, 18, 42, 255))
c_cuerpo_idle.putpixel((25, 39), (72, 48, 86, 255))
c_cuerpo_idle.putpixel((26, 39), (92, 60, 105, 255))
c_cuerpo_idle.putpixel((27, 39), (72, 48, 86, 255))
c_cuerpo_idle.putpixel((28, 39), (92, 60, 105, 255))
c_cuerpo_idle.putpixel((29, 39), (72, 48, 86, 255))
c_cuerpo_idle.putpixel((30, 39), (32, 18, 42, 255))

# Sole ground line at y=40
for x in range(24, 31):
    c_cuerpo_idle.putpixel((x, 40), (28, 14, 36, 255))

# -------------------------------------------------------------------------
# 6. CAPA WALK (capa_walk.png)
# Crimson cape raised/billowing backwards in stride
# -------------------------------------------------------------------------
for y in range(21, 36):
    for x in range(10, 26):
        r, g, b, a = im_walk_nn.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        
        # Cape cloth tones or outlines
        is_red = (r > 70 and r > b * 1.05) or (r > 90 and r > g * 1.15)
        is_dark = (r < 50 and g < 50 and b < 50)
        
        if is_red or is_dark or x <= 22:
            sr, sg, sb = sanitize_non_white(r, g, b)
            c_capa_walk.putpixel((x, y), (sr, sg, sb, 255))

# Clean billowing edge contour
for y in range(25, 34):
    for x in range(10, 26):
        if c_capa_walk.getpixel((x, y))[3] > 0:
            c_capa_walk.putpixel((x, y), (35, 12, 22, 255))
            break

# -------------------------------------------------------------------------
# 7. CUERPO WALK (cuerpo_walk.png)
# Leaning torso and open stride legs ("torso y zancada abierta")
# -------------------------------------------------------------------------
for y in range(21, 41):
    for x in range(19, 38):
        r, g, b, a = im_walk_nn.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        
        # At y <= 34, torso spans x=22..35 (overlap with cape at x < 22 handled by layering)
        if y <= 34 and x < 22:
            continue
        
        # At y >= 35: open stride legs
        # Rear leg: x=20..25, Front leg: x=28..36
        # Clear gap between legs at x=25..27
        if y >= 36 and (25 <= x <= 27):
            continue
        
        sr, sg, sb = sanitize_non_white(r, g, b)
        c_cuerpo_walk.putpixel((x, y), (sr, sg, sb, 255))

# Refine open stride feet grounding
# Rear foot: x=20..24, grounded at y=38
c_cuerpo_walk.putpixel((20, 38), (28, 14, 36, 255))
c_cuerpo_walk.putpixel((21, 38), (65, 45, 82, 255))
c_cuerpo_walk.putpixel((22, 38), (85, 55, 100, 255))
c_cuerpo_walk.putpixel((23, 38), (65, 45, 82, 255))
c_cuerpo_walk.putpixel((24, 38), (28, 14, 36, 255))

# Front foot: x=29..36, grounded at y=39/40
for x in range(29, 36):
    c_cuerpo_walk.putpixel((x, 39), (72, 48, 88, 255))
for x in range(30, 35):
    c_cuerpo_walk.putpixel((x, 40), (28, 14, 36, 255))

# -------------------------------------------------------------------------
# 8. ANATOMICAL LOWER-HALF SEPARATION (torso_cadera, pierna_base, pierna_sombra)
# -------------------------------------------------------------------------
# Common hip anchor on 48x48 canvas where both legs pivot
CADERA_ANCHOR = [26, 33]
DARK_OUTLINE = (13, 1, 18, 255)  # #0D0112 contour color

# 8a. TORSO Y CADERA (torso_cadera.png)
# Torso and hip mass without lower extremities.
# Its bottom base is closed with a rounded dark contour (#0D0112)
# serving as an articular joint socket (cuenca articular).
c_torso_cadera = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
for y in range(21, 34):
    for x in range(22, 34):
        p = c_cuerpo_idle.getpixel((x, y))
        if p[3] > 0:
            c_torso_cadera.putpixel((x, y), p)

# Close inferior base of torso_cadera at y=34 with rounded dark contour (#0D0112)
c_torso_cadera.putpixel((22, 34), (7, 2, 8, 255))
for x in range(23, 31):
    c_torso_cadera.putpixel((x, 34), DARK_OUTLINE)
c_torso_cadera.putpixel((23, 33), DARK_OUTLINE)
c_torso_cadera.putpixel((30, 33), DARK_OUTLINE)

# 8b. PIERNA BASE (pierna_base.png)
# Isolated lower extremity (thigh and gelatinous foot together) from idle,
# with a rounded dome top on the thigh to rotate cleanly from hip socket.
c_pierna_base = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
# Leg pixels from y=35 to 40
for y in range(35, 41):
    for x in range(23, 31):
        p = c_cuerpo_idle.getpixel((x, y))
        if p[3] > 0:
            c_pierna_base.putpixel((x, y), p)

# Closed borders for leg at y=35 and y=36
c_pierna_base.putpixel((23, 35), DARK_OUTLINE)
c_pierna_base.putpixel((30, 35), DARK_OUTLINE)
c_pierna_base.putpixel((30, 36), DARK_OUTLINE)

# Rounded dome cap on thigh (y=34, 33, 32)
# y=34: base of dome entering the socket
c_pierna_base.putpixel((23, 34), DARK_OUTLINE)
c_pierna_base.putpixel((24, 34), (69, 47, 85, 255))
c_pierna_base.putpixel((25, 34), (68, 46, 85, 255))
c_pierna_base.putpixel((26, 34), (120, 78, 116, 255))
c_pierna_base.putpixel((27, 34), (55, 36, 56, 255))
c_pierna_base.putpixel((28, 34), (66, 48, 86, 255))
c_pierna_base.putpixel((29, 34), (64, 48, 85, 255))
c_pierna_base.putpixel((30, 34), DARK_OUTLINE)

# y=33: dome middle curve
c_pierna_base.putpixel((24, 33), DARK_OUTLINE)
c_pierna_base.putpixel((25, 33), (68, 46, 85, 255))
c_pierna_base.putpixel((26, 33), (120, 78, 116, 255))
c_pierna_base.putpixel((27, 33), (75, 50, 89, 255))
c_pierna_base.putpixel((28, 33), (66, 48, 86, 255))
c_pierna_base.putpixel((29, 33), DARK_OUTLINE)

# y=32: dome apex
c_pierna_base.putpixel((25, 32), DARK_OUTLINE)
c_pierna_base.putpixel((26, 32), DARK_OUTLINE)
c_pierna_base.putpixel((27, 32), DARK_OUTLINE)
c_pierna_base.putpixel((28, 32), DARK_OUTLINE)

# 8c. PIERNA SOMBRA (pierna_sombra.png)
# Variant of pierna_base.png with palette darkened by 18% (within 15-20% range)
# to represent the rear leg in depth/shadow.
c_pierna_sombra = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
DARKEN_FACTOR = 0.82
for y in range(48):
    for x in range(48):
        r, g, b, a = c_pierna_base.getpixel((x, y))
        if a > 0:
            dr = max(0, min(255, int(round(r * DARKEN_FACTOR))))
            dg = max(0, min(255, int(round(g * DARKEN_FACTOR))))
            db = max(0, min(255, int(round(b * DARKEN_FACTOR))))
            c_pierna_sombra.putpixel((x, y), (dr, dg, db, a))

# -------------------------------------------------------------------------
# 9. STRICT SANITIZATION AUDIT
# Reserve #FFFFFF strictly for eye_coords in capucha_idle
# -------------------------------------------------------------------------
all_pieces = {
    "capa_idle.png": c_capa_idle,
    "cuerpo_idle.png": c_cuerpo_idle,
    "capucha_idle.png": c_capucha_idle,
    "capa_walk.png": c_capa_walk,
    "cuerpo_walk.png": c_cuerpo_walk,
    "torso_cadera.png": c_torso_cadera,
    "pierna_base.png": c_pierna_base,
    "pierna_sombra.png": c_pierna_sombra
}

for name, im in all_pieces.items():
    for y in range(48):
        for x in range(48):
            r, g, b, a = im.getpixel((x, y))
            if a > 0:
                if r == 255 and g == 255 and b == 255:
                    if name != "capucha_idle.png" or (x, y) not in eye_coords:
                        im.putpixel((x, y), (254, 250, 250, a))

# -------------------------------------------------------------------------
# 10. EXPORT MINIMUM BOUNDING BOX PNGs & COMPUTE METADATA
# -------------------------------------------------------------------------
metadata = {}
SPRITES_DIR = "sprites/Heroes/LyraChibi/PiezasPerfil"
os.makedirs(SPRITES_DIR, exist_ok=True)

for name, im in all_pieces.items():
    min_x, min_y, max_x, max_y = 48, 48, -1, -1
    for y in range(48):
        for x in range(48):
            if im.getpixel((x, y))[3] > 0:
                min_x = min(min_x, x)
                min_y = min(min_y, y)
                max_x = max(max_x, x)
                max_y = max(max_y, y)
    
    if max_x == -1:
        print(f"Error: {name} has no pixels!")
        continue
    
    w = max_x - min_x + 1
    h = max_y - min_y + 1
    cropped = im.crop((min_x, min_y, max_x + 1, max_y + 1))
    
    out_file = os.path.join(OUT_DIR, name)
    cropped.save(out_file)
    
    # Also save to sprites directory for immediate Godot sync
    sprite_file = os.path.join(SPRITES_DIR, name)
    cropped.save(sprite_file)
    
    piece_meta = {
        "bbox": [min_x, min_y, max_x, max_y],
        "size": [w, h],
        "offset": [min_x, min_y]
    }
    
    if name in ["torso_cadera.png", "pierna_base.png", "pierna_sombra.png"]:
        piece_meta["anclaje_relativo_cadera"] = [
            CADERA_ANCHOR[0] - min_x,
            CADERA_ANCHOR[1] - min_y
        ]
    
    metadata[name] = piece_meta
    print(f"Exported {name}: bbox=[{min_x}, {min_y}, {max_x}, {max_y}], size=[{w}, {h}], offset=[{min_x}, {min_y}]")

metadata_full = {
    "canvas_size": [48, 48],
    "cuello_anclaje": [24, 20],
    "cadera_anclaje": CADERA_ANCHOR,
    "suelo_y": 40,
    "descripcion": "Set modular de perfil Lyra Chibi en pixel art nativo 48x48. Incluye piezas para estado reposo (idle), zancada (walk) y separación anatómica articulada inferior (torso_cadera, pierna_base, pierna_sombra) con cuenca articular y anclaje de rotación común en la cadera. Blanco puro (#FFFFFF) reservado estrictamente para los ojos.",
    "piezas": metadata
}

json_path = os.path.join(OUT_DIR, "piezas_perfil_metadata.json")
with open(json_path, "w", encoding="utf-8") as f:
    json.dump(metadata_full, f, indent=2, ensure_ascii=False)
print(f"Metadata written to {json_path}")

json_sprite_path = os.path.join(SPRITES_DIR, "piezas_perfil_metadata.json")
with open(json_sprite_path, "w", encoding="utf-8") as f:
    json.dump(metadata_full, f, indent=2, ensure_ascii=False)
print(f"Metadata written to {json_sprite_path}")

# -------------------------------------------------------------------------
# 11. ASSEMBLY VERIFICATION & PREVIEWS (48x48 and 8x upscale 384x384)
# -------------------------------------------------------------------------
# Assemble Static Idle: capa_idle -> cuerpo_idle -> capucha_idle
asm_idle = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
asm_idle.alpha_composite(c_capa_idle)
asm_idle.alpha_composite(c_cuerpo_idle)
asm_idle.alpha_composite(c_capucha_idle)

asm_idle.save(os.path.join(OUT_DIR, "test_montaje_perfil_idle.png"))
asm_idle.resize((384, 384), Image.Resampling.NEAREST).save(os.path.join(OUT_DIR, "test_montaje_perfil_idle_preview.png"))

# Assemble Static Walk: capa_walk -> cuerpo_walk -> capucha_idle
asm_walk = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
asm_walk.alpha_composite(c_capa_walk)
asm_walk.alpha_composite(c_cuerpo_walk)
asm_walk.alpha_composite(c_capucha_idle)

asm_walk.save(os.path.join(OUT_DIR, "test_montaje_perfil_walk.png"))
asm_walk.resize((384, 384), Image.Resampling.NEAREST).save(os.path.join(OUT_DIR, "test_montaje_perfil_walk_preview.png"))

# Assemble Articulated Idle: capa_idle -> pierna_sombra -> pierna_base -> torso_cadera -> capucha_idle
asm_art_idle = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
asm_art_idle.alpha_composite(c_capa_idle)
asm_art_idle.alpha_composite(c_pierna_base)
asm_art_idle.alpha_composite(c_torso_cadera)
asm_art_idle.alpha_composite(c_capucha_idle)

asm_art_idle.save(os.path.join(OUT_DIR, "test_montaje_articulado_idle.png"))
asm_art_idle.resize((384, 384), Image.Resampling.NEAREST).save(os.path.join(OUT_DIR, "test_montaje_articulado_idle_preview.png"))

# Assemble Articulated Walk with dynamic rotation around CADERA_ANCHOR:
import math
def rotate_piece(im_48, pivot, angle_deg):
    cx, cy = pivot
    rad = math.radians(angle_deg)
    cos_a = math.cos(rad)
    sin_a = math.sin(rad)
    out = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    for y in range(48):
        for x in range(48):
            dx = x - cx
            dy = y - cy
            src_x = int(round(cx + dx * cos_a + dy * sin_a))
            src_y = int(round(cy - dx * sin_a + dy * cos_a))
            if 0 <= src_x < 48 and 0 <= src_y < 48:
                p = im_48.getpixel((src_x, src_y))
                if p[3] > 0:
                    out.putpixel((x, y), p)
    return out

leg_sombra_rot = rotate_piece(c_pierna_sombra, CADERA_ANCHOR, 22)   # Back leg swinging back
leg_base_rot = rotate_piece(c_pierna_base, CADERA_ANCHOR, -22)      # Front leg swinging forward

asm_art_walk = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
asm_art_walk.alpha_composite(c_capa_walk)
asm_art_walk.alpha_composite(leg_sombra_rot)
asm_art_walk.alpha_composite(leg_base_rot)
asm_art_walk.alpha_composite(c_torso_cadera)
asm_art_walk.alpha_composite(c_capucha_idle)

asm_art_walk.save(os.path.join(OUT_DIR, "test_montaje_articulado_walk.png"))
asm_art_walk.resize((384, 384), Image.Resampling.NEAREST).save(os.path.join(OUT_DIR, "test_montaje_articulado_walk_preview.png"))

# Side-by-side comparison sheet (96x48 and 768x384 preview)
comp = Image.new("RGBA", (96, 48), (0, 0, 0, 0))
comp.paste(asm_idle, (0, 0))
comp.paste(asm_walk, (48, 0))
comp.save(os.path.join(OUT_DIR, "comparacion_perfil_idle_walk.png"))
comp.resize((768, 384), Image.Resampling.NEAREST).save(os.path.join(OUT_DIR, "comparacion_perfil_idle_walk_preview.png"))

# Sync test preview files to sprites directory
for f_name in [
    "test_montaje_perfil_idle.png", "test_montaje_perfil_idle_preview.png",
    "test_montaje_perfil_walk.png", "test_montaje_perfil_walk_preview.png",
    "test_montaje_articulado_idle.png", "test_montaje_articulado_idle_preview.png",
    "test_montaje_articulado_walk.png", "test_montaje_articulado_walk_preview.png",
    "comparacion_perfil_idle_walk.png", "comparacion_perfil_idle_walk_preview.png"
]:
    src_f = os.path.join(OUT_DIR, f_name)
    dst_f = os.path.join(SPRITES_DIR, f_name)
    if os.path.exists(src_f):
        img_temp = Image.open(src_f)
        img_temp.save(dst_f)

print("All profile pieces, metadata, and assembly previews created successfully!")

