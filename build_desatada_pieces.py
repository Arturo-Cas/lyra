import os
import json
from PIL import Image

OUT_DIR = "Assets/Heroes/LyraChibi/Desatada/Piezas"
os.makedirs(OUT_DIR, exist_ok=True)

REF_DIR = "Assets/Heroes/LyraChibi/Desatada/Referencias"
if not os.path.exists(REF_DIR):
    REF_DIR = "Assets/Heroes/LyraChibi/Referencias"

# -------------------------------------------------------------------------
# 1. LOAD SOURCE REFERENCE IMAGES & 48x48 NEAREST NEIGHBOR DOWNSCALING
# -------------------------------------------------------------------------
im_base_raw = Image.open(os.path.join(REF_DIR, "Lyra desatada.jpg")).convert("RGBA")
im_bal_raw = Image.open(os.path.join(REF_DIR, "Lyra desatada ballesta.jpg")).convert("RGBA")
im_dag_raw = Image.open(os.path.join(REF_DIR, "Lyra desatada daga roja.jpg")).convert("RGBA")

# Native Grid Scale 31 (48 * 31 = 1488 px box)
SCALE = 31

# Bal & Dag alignment: eye center (982, 993) -> mapped to canvas (25, 17)
by1_cbt = 993 - 17 * SCALE
bx1_cbt = 982 - 25 * SCALE
box_cbt = (bx1_cbt, by1_cbt, bx1_cbt + 48 * SCALE, by1_cbt + 48 * SCALE)

crop_bal = im_bal_raw.crop(box_cbt).resize((48, 48), Image.Resampling.NEAREST)
crop_dag = im_dag_raw.crop(box_cbt).resize((48, 48), Image.Resampling.NEAREST)

# Base alignment: eye center (965, 994) -> mapped to canvas (25, 17)
by1_base = 994 - 17 * SCALE
bx1_base = 965 - 25 * SCALE
box_base = (bx1_base, by1_base, bx1_base + 48 * SCALE, by1_base + 48 * SCALE)

crop_base = im_base_raw.crop(box_base).resize((48, 48), Image.Resampling.NEAREST)

def is_fringe_or_bg(r, g, b):
    # Pure white or near-white background
    if r > 225 and g > 225 and b > 225:
        return True
    # Pale background compression artifacts / light grey noise
    if min(r, g, b) > 185 and (max(r, g, b) - min(r, g, b) < 38):
        return True
    if min(r, g, b) > 210:
        return True
    # Pale pink compression haze around energy weapons
    if r > 210 and g > 140 and b > 140:
        return True
    return False

def sanitize_color(r, g, b, is_energy_or_eye=False):
    # Strictly eliminate white/near-white pixels
    if r >= 220 and g >= 220 and b >= 220:
        return (55, 28, 76)
    # Suppress rogue reddish pixels in non-energy pieces into bio-purple
    if not is_energy_or_eye:
        if r > 120 and r > g * 1.15 and r >= b * 1.05:
            new_r = int(r * 0.55)
            new_g = int(g * 0.6)
            new_b = int(max(r * 0.85, b, 70))
            return (new_r, new_g, new_b)
    return (r, g, b)

# 48x48 Blank Canvases for the 7 modular pieces
c_capa_trasera = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_cuerpo_cadera = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_cuerpo_combate = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_capucha_rostro = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_brazo_idle = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_brazo_rango = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_brazo_melee = Image.new("RGBA", (48, 48), (0, 0, 0, 0))

# -------------------------------------------------------------------------
# A. ELEMENTO TRASERO: capa_trasera.png
# Full tentacle ponytail / mane from base image.
# Flowing dark bio-mass tentacles with cobalt/violet crystal nodules.
# -------------------------------------------------------------------------
for y in range(4, 25):
    for x in range(3, 21):
        r, g, b, a = crop_base.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        # Exclude face void mask at x >= 19 and 12 <= y <= 21
        if x >= 19 and 12 <= y <= 21:
            continue
        sr, sg, sb = sanitize_color(r, g, b, is_energy_or_eye=False)
        c_capa_trasera.putpixel((x, y), (sr, sg, sb, 255))

# Closed dark outer outline for ponytail silhouette
for p in [
    (11, 4), (12, 4), (14, 4), (15, 4), (10, 5), (16, 5),
    (7, 7), (8, 7), (6, 8), (5, 9), (4, 10), (4, 11),
    (4, 12), (3, 13), (3, 14), (3, 15), (3, 16), (4, 17), (4, 18),
    (5, 19), (6, 20), (6, 21), (7, 22), (8, 23), (9, 24), (10, 24)
]:
    if c_capa_trasera.getpixel(p)[3] > 0:
        c_capa_trasera.putpixel(p, (20, 10, 30, 255))

# Anchor knot attaching seamlessly behind the head
for p in [(18, 9), (19, 9), (18, 10), (19, 10), (19, 11), (20, 11)]:
    c_capa_trasera.putpixel(p, (32, 14, 48, 255))

# Cobalt / violet crystal accents on hair knots
c_capa_trasera.putpixel((11, 5), (41, 121, 255, 255))
c_capa_trasera.putpixel((14, 5), (101, 31, 255, 255))
c_capa_trasera.putpixel((8, 9), (41, 121, 255, 255))
c_capa_trasera.putpixel((6, 13), (124, 77, 255, 255))
c_capa_trasera.putpixel((5, 16), (41, 121, 255, 255))

# -------------------------------------------------------------------------
# C. CABEZA Y ROSTRO: capucha_rostro.png
# Armored head with cobalt/violet crystal crown, deep face void, and glowing crimson eyes
# -------------------------------------------------------------------------
eye_coords_left = {(21, 16), (22, 16), (23, 16), (21, 17), (22, 17), (23, 17)}
eye_coords_right = {(28, 15), (29, 15), (28, 16), (29, 16), (28, 17), (29, 17)}
all_eye_coords = eye_coords_left | eye_coords_right

for y in range(7, 23):
    for x in range(18, 31):
        r, g, b, a = crop_base.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        # Exclude shoulder/arm at y >= 22, x >= 28
        if y >= 22 and x >= 28:
            continue
        if (x, y) in all_eye_coords:
            c_capucha_rostro.putpixel((x, y), (255, 42, 42, 255)) # #FF2A2A
        else:
            sr, sg, sb = sanitize_color(r, g, b, is_energy_or_eye=False)
            c_capucha_rostro.putpixel((x, y), (sr, sg, sb, 255))

# Deep face void around eyes (pitch shadow)
for p in [
    (19, 12), (20, 12), (21, 12), (22, 12), (23, 12), (24, 12), (25, 12), (26, 12), (27, 12), (28, 12), (29, 12),
    (19, 13), (20, 13), (21, 13), (22, 13), (23, 13), (24, 13), (25, 13), (26, 13), (27, 13), (28, 13), (29, 13), (30, 13),
    (19, 14), (20, 14), (21, 14), (22, 14), (23, 14), (24, 14), (25, 14), (26, 14), (27, 14), (28, 14), (29, 14), (30, 14),
    (19, 15), (20, 15), (24, 15), (25, 15), (26, 15), (27, 15), (30, 15),
    (19, 16), (20, 16), (24, 16), (25, 16), (26, 16), (27, 16), (30, 16),
    (19, 17), (20, 17), (24, 17), (25, 17), (26, 17), (27, 17), (30, 17),
    (20, 18), (21, 18), (22, 18), (23, 18), (24, 18), (25, 18), (26, 18), (27, 18), (28, 18), (29, 18)
]:
    c_capucha_rostro.putpixel(p, (14, 8, 20, 255))

# Vivid glowing crimson red eyes (#FF2A2A with #FF4D4D core highlight)
for p in [(22, 16), (23, 16), (28, 16), (29, 16)]:
    c_capucha_rostro.putpixel(p, (255, 77, 77, 255)) # #FF4D4D Highlight core
for p in [(21, 16), (21, 17), (22, 17), (23, 17), (28, 15), (29, 15), (28, 17), (29, 17)]:
    c_capucha_rostro.putpixel(p, (255, 42, 42, 255)) # #FF2A2A Pure crimson

# Armored helmet crystal crown on top (cobalt / violet)
c_capucha_rostro.putpixel((22, 7), (41, 121, 255, 255))
c_capucha_rostro.putpixel((23, 7), (101, 31, 255, 255))
c_capucha_rostro.putpixel((26, 7), (124, 77, 255, 255))
c_capucha_rostro.putpixel((27, 7), (33, 150, 243, 255))

# Closed dark outer contour for hood
for p in [(21, 7), (28, 7), (20, 8), (29, 8), (19, 9), (30, 9), (18, 10), (30, 10), (18, 11), (30, 11), (30, 12), (30, 13), (30, 14)]:
    c_capucha_rostro.putpixel(p, (22, 10, 32, 255))

# Chin & neck connection edge (y=21..22, x=21..27)
for p in [(22, 21), (23, 21), (24, 21), (25, 21), (26, 21), (27, 21)]:
    c_capucha_rostro.putpixel(p, (42, 22, 58, 255))
for p in [(23, 22), (24, 22), (25, 22), (26, 22)]:
    c_capucha_rostro.putpixel(p, (32, 15, 44, 255))

# -------------------------------------------------------------------------
# B. CUERPO CADERA (cuerpo_cadera.png)
# Armored torso with legs together in idle (for breathing and bouncy idle)
# -------------------------------------------------------------------------
for y in range(22, 45):
    for x in range(13, 30):
        r, g, b, a = crop_base.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        # Exclude front left arm (brazo_idle) at x >= 27, y >= 24
        if x >= 27 and y >= 24:
            continue
        # Exclude ponytail lock at x <= 16, y <= 24
        if x <= 16 and y <= 24:
            continue
        sr, sg, sb = sanitize_color(r, g, b, is_energy_or_eye=False)
        c_cuerpo_cadera.putpixel((x, y), (sr, sg, sb, 255))

# Strict neck seam alignment at y=22..24, x=22..27
for p in [(23, 22), (24, 22), (25, 22), (26, 22)]:
    c_cuerpo_cadera.putpixel(p, (32, 15, 44, 255))
for p in [(22, 23), (23, 23), (24, 23), (25, 23), (26, 23), (27, 23)]:
    c_cuerpo_cadera.putpixel(p, (46, 24, 64, 255))
for p in [(21, 24), (22, 24), (23, 24), (24, 24), (25, 24), (26, 24), (27, 24)]:
    c_cuerpo_cadera.putpixel(p, (55, 28, 76, 255))

# Shoulder socket at (28, 24)
c_cuerpo_cadera.putpixel((27, 24), (35, 18, 52, 255))
c_cuerpo_cadera.putpixel((27, 25), (42, 20, 60, 255))

# Feet grounding and dark closed outline
for p in [(17, 44), (18, 44), (19, 44), (20, 44), (25, 43), (26, 43), (27, 43)]:
    c_cuerpo_cadera.putpixel(p, (20, 10, 30, 255))
# Leg outer contours
for p in [(17, 38), (17, 39), (17, 40), (17, 41), (17, 42), (17, 43), (28, 38), (28, 39), (28, 40), (28, 41), (28, 42)]:
    if c_cuerpo_cadera.getpixel(p)[3] > 0:
        c_cuerpo_cadera.putpixel(p, (22, 10, 32, 255))

# -------------------------------------------------------------------------
# B. CUERPO COMBATE (cuerpo_combate.png)
# Torso in low guard, wide spread legs, braced secondary fist (puño secundario apoyado)
# -------------------------------------------------------------------------
for y in range(22, 45):
    for x in range(8, 34):
        r, g, b, a = crop_bal.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        # Exclude weapon arm at x >= 27, y <= 31
        if x >= 27 and y <= 31:
            continue
        # Exclude ponytail strand at x <= 14, y <= 24
        if x <= 14 and y <= 24:
            continue
        sr, sg, sb = sanitize_color(r, g, b, is_energy_or_eye=False)
        c_cuerpo_combate.putpixel((x, y), (sr, sg, sb, 255))

# Strict neck seam alignment matching cuerpo_cadera at y=22..24, x=22..27
for p in [(23, 22), (24, 22), (25, 22), (26, 22)]:
    c_cuerpo_combate.putpixel(p, (32, 15, 44, 255))
for p in [(22, 23), (23, 23), (24, 23), (25, 23), (26, 23), (27, 23)]:
    c_cuerpo_combate.putpixel(p, (46, 24, 64, 255))
for p in [(21, 24), (22, 24), (23, 24), (24, 24), (25, 24), (26, 24), (27, 24)]:
    c_cuerpo_combate.putpixel(p, (55, 28, 76, 255))

# Shoulder socket at (28, 24)
c_cuerpo_combate.putpixel((27, 24), (35, 18, 52, 255))
c_cuerpo_combate.putpixel((27, 25), (42, 20, 60, 255))

# Braced secondary fist (puño secundario apoyado at x=10..14, y=26..28)
c_cuerpo_combate.putpixel((10, 26), (24, 12, 36, 255))
c_cuerpo_combate.putpixel((11, 26), (41, 121, 255, 255)) # Bio-crystal knuckle
c_cuerpo_combate.putpixel((12, 26), (58, 28, 80, 255))
c_cuerpo_combate.putpixel((10, 27), (20, 10, 30, 255))
c_cuerpo_combate.putpixel((11, 27), (65, 32, 90, 255))
c_cuerpo_combate.putpixel((12, 27), (41, 121, 255, 255))
c_cuerpo_combate.putpixel((13, 27), (20, 10, 30, 255))
c_cuerpo_combate.putpixel((11, 28), (20, 10, 30, 255))
c_cuerpo_combate.putpixel((12, 28), (22, 10, 32, 255))

# Wide combat stance feet grounding and dark closed outline
for p in [(8, 43), (9, 43), (8, 44), (9, 44), (10, 44), (30, 43), (31, 43), (30, 44), (31, 44), (32, 44)]:
    c_cuerpo_combate.putpixel(p, (20, 10, 30, 255))

# -------------------------------------------------------------------------
# D. BRAZO IDLE (brazo_idle.png)
# Resting left arm hanging down along body, starting at unified shoulder pivot (28, 24)
# -------------------------------------------------------------------------
for y in range(24, 36):
    for x in range(27, 32):
        r, g, b, a = crop_base.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        sr, sg, sb = sanitize_color(r, g, b, is_energy_or_eye=False)
        c_brazo_idle.putpixel((x, y), (sr, sg, sb, 255))

# Unified shoulder pivot connection at (28, 24)
c_brazo_idle.putpixel((28, 24), (55, 28, 76, 255))
c_brazo_idle.putpixel((29, 24), (45, 22, 64, 255))

# Arm outer closed outline
for p in [(27, 24), (30, 24), (31, 25), (31, 26), (31, 27), (31, 28), (31, 29), (31, 30), (31, 31), (31, 32), (31, 33), (31, 34), (30, 35), (29, 35)]:
    if c_brazo_idle.getpixel(p)[3] > 0 or p in [(28, 24), (29, 24), (30, 25), (30, 35)]:
        c_brazo_idle.putpixel(p, (22, 10, 32, 255))

# -------------------------------------------------------------------------
# D. BRAZO RANGO (brazo_rango.png)
# Extended left arm with bio-organic crossbow and bright crimson red bolt (#FF2A2A / #FF4D4D)
# Starting at unified shoulder pivot (28, 24)
# -------------------------------------------------------------------------
for y in range(21, 32):
    for x in range(27, 44):
        r, g, b, a = crop_bal.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        # Exclude collar at y <= 22, x <= 28
        if y <= 22 and x <= 28:
            continue
        # Virote energy region (x >= 38, y in 26..28)
        is_virote = (x >= 38 and 26 <= y <= 28)
        sr, sg, sb = sanitize_color(r, g, b, is_energy_or_eye=is_virote)
        c_brazo_rango.putpixel((x, y), (sr, sg, sb, 255))

# Unified shoulder pivot connection at (28, 24)
c_brazo_rango.putpixel((28, 24), (55, 28, 76, 255))
c_brazo_rango.putpixel((29, 24), (45, 22, 64, 255))

# Organic crossbow upper limb (curving gracefully to y=21)
c_brazo_rango.putpixel((34, 22), (58, 28, 80, 255))
c_brazo_rango.putpixel((35, 21), (32, 14, 46, 255))
c_brazo_rango.putpixel((36, 21), (58, 28, 80, 255))
c_brazo_rango.putpixel((37, 21), (22, 10, 32, 255))
c_brazo_rango.putpixel((38, 22), (22, 10, 32, 255))

# Organic crossbow lower limb (curving to y=30..31)
c_brazo_rango.putpixel((35, 29), (45, 22, 64, 255))
c_brazo_rango.putpixel((36, 29), (58, 28, 80, 255))
c_brazo_rango.putpixel((37, 29), (22, 10, 32, 255))
c_brazo_rango.putpixel((36, 30), (45, 22, 64, 255))
c_brazo_rango.putpixel((37, 30), (22, 10, 32, 255))

# Bowstring drawn taut (x=38, y=23..28)
for sy in range(23, 26):
    c_brazo_rango.putpixel((38, sy), (70, 60, 90, 255))
for sy in range(28, 30):
    c_brazo_rango.putpixel((38, sy), (70, 60, 90, 255))

# Sculpt luminous crimson energy virote (#FF2A2A and #FF4D4D)
# Energy virote core & needle tip:
c_brazo_rango.putpixel((38, 27), (255, 42, 42, 255)) # #FF2A2A Shaft
c_brazo_rango.putpixel((39, 27), (255, 77, 77, 255)) # #FF4D4D Core
c_brazo_rango.putpixel((40, 27), (255, 77, 77, 255)) # #FF4D4D Core
c_brazo_rango.putpixel((41, 27), (255, 42, 42, 255)) # #FF2A2A Head
c_brazo_rango.putpixel((42, 27), (255, 42, 42, 255)) # Needle tip
c_brazo_rango.putpixel((39, 26), (255, 42, 42, 255))
c_brazo_rango.putpixel((40, 26), (255, 42, 42, 255))
c_brazo_rango.putpixel((41, 26), (183, 28, 28, 255)) # Crimson rim
c_brazo_rango.putpixel((39, 28), (255, 42, 42, 255))
c_brazo_rango.putpixel((40, 28), (255, 42, 42, 255))
c_brazo_rango.putpixel((41, 28), (183, 28, 28, 255)) # Crimson rim

# Eliminate rogue blur pixels around virote tip
c_brazo_rango.putpixel((43, 26), (0, 0, 0, 0))
c_brazo_rango.putpixel((43, 27), (0, 0, 0, 0))
c_brazo_rango.putpixel((43, 28), (0, 0, 0, 0))

# -------------------------------------------------------------------------
# D. BRAZO MELEE (brazo_melee.png)
# Extended left arm with razor-sharp crimson bio-blade (#FF2A2A / #FF4D4D)
# Starting at unified shoulder pivot (28, 24)
# -------------------------------------------------------------------------
for y in range(23, 29):
    for x in range(27, 43):
        r, g, b, a = crop_dag.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        # Blade region (x >= 33, y in 25..27)
        is_blade = (x >= 33 and 25 <= y <= 27)
        sr, sg, sb = sanitize_color(r, g, b, is_energy_or_eye=is_blade)
        c_brazo_melee.putpixel((x, y), (sr, sg, sb, 255))

# Unified shoulder pivot connection at (28, 24)
c_brazo_melee.putpixel((28, 24), (55, 28, 76, 255))
c_brazo_melee.putpixel((29, 24), (45, 22, 64, 255))

# Forearm bio-gauntlet carapace (x=27..32, y=24..26)
c_brazo_melee.putpixel((27, 24), (22, 10, 32, 255))
c_brazo_melee.putpixel((27, 25), (45, 22, 64, 255))
c_brazo_melee.putpixel((27, 26), (22, 10, 32, 255))
c_brazo_melee.putpixel((28, 25), (65, 32, 90, 255))
c_brazo_melee.putpixel((28, 26), (22, 10, 32, 255))
c_brazo_melee.putpixel((29, 25), (41, 121, 255, 255)) # Cobalt crystal node on gauntlet
c_brazo_melee.putpixel((29, 26), (22, 10, 32, 255))
c_brazo_melee.putpixel((30, 24), (22, 10, 32, 255))
c_brazo_melee.putpixel((30, 25), (65, 32, 90, 255))
c_brazo_melee.putpixel((30, 26), (22, 10, 32, 255))
c_brazo_melee.putpixel((31, 24), (22, 10, 32, 255))
c_brazo_melee.putpixel((31, 25), (75, 35, 105, 255))
c_brazo_melee.putpixel((31, 26), (22, 10, 32, 255))
c_brazo_melee.putpixel((32, 25), (55, 28, 76, 255))
c_brazo_melee.putpixel((32, 26), (22, 10, 32, 255))

# Sculpt razor-sharp crimson bio-blade (hoja afilada carmesí):
# Organic blade guard / base at x=33..34
c_brazo_melee.putpixel((33, 24), (117, 10, 25, 255)) # Dark crimson guard barb
c_brazo_melee.putpixel((33, 25), (255, 42, 42, 255))
c_brazo_melee.putpixel((33, 26), (117, 10, 25, 255))
c_brazo_melee.putpixel((34, 25), (255, 77, 77, 255))
c_brazo_melee.putpixel((34, 26), (255, 42, 42, 255))

# Blade spine / top edge:
c_brazo_melee.putpixel((35, 25), (255, 42, 42, 255))
c_brazo_melee.putpixel((36, 25), (255, 42, 42, 255))
c_brazo_melee.putpixel((37, 25), (255, 42, 42, 255))
c_brazo_melee.putpixel((38, 25), (183, 28, 28, 255))

# Blade core highlight (#FF4D4D) and primary cutting edge (#FF2A2A):
c_brazo_melee.putpixel((35, 26), (255, 77, 77, 255)) # #FF4D4D Highlight core
c_brazo_melee.putpixel((36, 26), (255, 77, 77, 255)) # #FF4D4D Highlight core
c_brazo_melee.putpixel((37, 26), (255, 77, 77, 255)) # #FF4D4D Highlight core
c_brazo_melee.putpixel((38, 26), (255, 42, 42, 255)) # #FF2A2A
c_brazo_melee.putpixel((39, 26), (255, 42, 42, 255)) # #FF2A2A
c_brazo_melee.putpixel((40, 26), (255, 42, 42, 255)) # #FF2A2A
c_brazo_melee.putpixel((41, 26), (255, 77, 77, 255)) # Luminous pre-tip
c_brazo_melee.putpixel((42, 26), (255, 42, 42, 255)) # Needle stiletto tip

# Blade lower edge / bevel:
c_brazo_melee.putpixel((35, 27), (183, 28, 28, 255))
c_brazo_melee.putpixel((36, 27), (255, 42, 42, 255))
c_brazo_melee.putpixel((37, 27), (255, 42, 42, 255))
c_brazo_melee.putpixel((38, 27), (183, 28, 28, 255))
c_brazo_melee.putpixel((39, 27), (117, 10, 25, 255))

# Eliminate rogue blur pixels around blade
for y in range(23, 29):
    c_brazo_melee.putpixel((43, y), (0, 0, 0, 0))
for x in range(35, 44):
    c_brazo_melee.putpixel((x, 28), (0, 0, 0, 0))
    c_brazo_melee.putpixel((x, 24), (0, 0, 0, 0))

# -------------------------------------------------------------------------
# STRICT SANITIZATION AUDIT ACROSS ALL 7 PIECES
# -------------------------------------------------------------------------
all_canvases = {
    "capa_trasera.png": c_capa_trasera,
    "cuerpo_cadera.png": c_cuerpo_cadera,
    "cuerpo_combate.png": c_cuerpo_combate,
    "capucha_rostro.png": c_capucha_rostro,
    "brazo_idle.png": c_brazo_idle,
    "brazo_rango.png": c_brazo_rango,
    "brazo_melee.png": c_brazo_melee,
}

SHOULDER_ANCHOR_CANVAS = [28, 24]
NECK_ANCHOR_CANVAS = [25, 22]

for name, im in all_canvases.items():
    for y in range(48):
        for x in range(48):
            r, g, b, a = im.getpixel((x, y))
            if a == 0:
                continue
            # Rule 1: No orphan white pixels (r>220, g>220, b>220)
            if r >= 220 and g >= 220 and b >= 220:
                im.putpixel((x, y), (55, 28, 76, 255))
            # Rule 2: Bright crimson red (#FF2A2A / #FF4D4D) strictly on eyes and energy weapons
            is_energy_piece = name in ["capucha_rostro.png", "brazo_rango.png", "brazo_melee.png"]
            if not is_energy_piece:
                if r > 120 and r > g * 1.15 and r >= b * 1.05:
                    new_r = int(r * 0.55)
                    new_g = int(g * 0.6)
                    new_b = int(max(r * 0.85, b, 70))
                    im.putpixel((x, y), (new_r, new_g, new_b, a))

# -------------------------------------------------------------------------
# EXPORT TIGHT BOUNDING BOX PNGs & COMPUTE METADATA
# -------------------------------------------------------------------------
metadata = {}

for name, im in all_canvases.items():
    min_x, min_y, max_x, max_y = 48, 48, -1, -1
    for y in range(48):
        for x in range(48):
            if im.getpixel((x, y))[3] > 0:
                min_x = min(min_x, x)
                min_y = min(min_y, y)
                max_x = max(max_x, x)
                max_y = max(max_y, y)
    
    if max_x == -1:
        raise ValueError(f"Error: {name} has no pixels!")
    
    w = max_x - min_x + 1
    h = max_y - min_y + 1
    cropped = im.crop((min_x, min_y, max_x + 1, max_y + 1))
    
    out_file = os.path.join(OUT_DIR, name)
    cropped.save(out_file)
    
    rel_shoulder = [SHOULDER_ANCHOR_CANVAS[0] - min_x, SHOULDER_ANCHOR_CANVAS[1] - min_y]
    rel_neck = [NECK_ANCHOR_CANVAS[0] - min_x, NECK_ANCHOR_CANVAS[1] - min_y]
    
    # Layer order: capa_trasera=0, cuerpo=1, brazos=2, capucha=3
    z_idx = 0
    if "cuerpo" in name:
        z_idx = 1
    elif "brazo" in name:
        z_idx = 2
    elif "capucha" in name:
        z_idx = 3

    metadata[name] = {
        "bbox": [min_x, min_y, max_x, max_y],
        "size": [w, h],
        "offset": [min_x, min_y],
        "z_index": z_idx,
        "anclaje_relativo_hombro": rel_shoulder if "brazo" in name else None,
        "anclaje_relativo_cuello": rel_neck if ("capucha" in name or "cuerpo" in name) else None
    }
    print(f"Exported {name}: bbox=[{min_x}, {min_y}, {max_x}, {max_y}], size=[{w}, {h}], offset=[{min_x}, {min_y}]")

metadata_full = {
    "canvas_size": [48, 48],
    "hombro_izquierdo_anclaje": SHOULDER_ANCHOR_CANVAS,
    "cuello_anclaje": NECK_ANCHOR_CANVAS,
    "descripcion": "Set modular Lyra Desatada en pixel art nativo 48x48. Bordes con contorno oscuro cerrado, masa biológica morada, cristales azul cobalto/violeta y rojo carmesí brillante (#FF2A2A / #FF4D4D) reservado exclusivamente para los ojos y armas de energía. Sin píxeles blancos huérfanos.",
    "piezas": metadata
}

json_path = os.path.join(OUT_DIR, "piezas_desatada_metadata.json")
with open(json_path, "w", encoding="utf-8") as f:
    json.dump(metadata_full, f, indent=2, ensure_ascii=False)
print(f"Metadata written to {json_path}")

# Also copy json to Desatada/ directory for easy root access
with open("Assets/Heroes/LyraChibi/Desatada/piezas_desatada_metadata.json", "w", encoding="utf-8") as f:
    json.dump(metadata_full, f, indent=2, ensure_ascii=False)

# -------------------------------------------------------------------------
# ASSEMBLY VERIFICATION (test_montaje_desatada.png)
# Assemble idle, rango, and melee poses
# -------------------------------------------------------------------------
def assemble(body_img, arm_img):
    asm = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    # Layer 0: capa_trasera (tentacle mane)
    asm.alpha_composite(c_capa_trasera)
    # Layer 1: body (cuerpo_cadera or cuerpo_combate)
    asm.alpha_composite(body_img)
    # Layer 2: interchangeable arm (brazo_idle, brazo_rango, or brazo_melee)
    asm.alpha_composite(arm_img)
    # Layer 3: head (capucha_rostro)
    asm.alpha_composite(c_capucha_rostro)
    return asm

asm_idle = assemble(c_cuerpo_cadera, c_brazo_idle)
asm_rango = assemble(c_cuerpo_combate, c_brazo_rango)
asm_melee = assemble(c_cuerpo_combate, c_brazo_melee)

# Composite sheet: 3 poses side-by-side (144x48)
triptych = Image.new("RGBA", (144, 48), (0, 0, 0, 0))
triptych.paste(asm_idle, (0, 0))
triptych.paste(asm_rango, (48, 0))
triptych.paste(asm_melee, (96, 0))

# Save test_montaje_desatada.png in both Piezas/ and Desatada/
triptych.save(os.path.join(OUT_DIR, "test_montaje_desatada.png"))
triptych.save("Assets/Heroes/LyraChibi/Desatada/test_montaje_desatada.png")

# Also save 8x upscale preview for crystal clear inspection
triptych_8x = triptych.resize((144 * 8, 48 * 8), Image.Resampling.NEAREST)
triptych_8x.save(os.path.join(OUT_DIR, "test_montaje_desatada_preview_8x.png"))
triptych_8x.save("Assets/Heroes/LyraChibi/Desatada/test_montaje_desatada_preview_8x.png")

# Also save individual poses
asm_idle.save(os.path.join(OUT_DIR, "test_montaje_idle.png"))
asm_rango.save(os.path.join(OUT_DIR, "test_montaje_rango.png"))
asm_melee.save(os.path.join(OUT_DIR, "test_montaje_melee.png"))

# Sync files to sprites/Heroes/LyraChibi/Desatada/Piezas for runtime in-engine use
SPRITES_DIR = "sprites/Heroes/LyraChibi/Desatada/Piezas"
os.makedirs(SPRITES_DIR, exist_ok=True)
for f_name in os.listdir(OUT_DIR):
    src_f = os.path.join(OUT_DIR, f_name)
    dst_f = os.path.join(SPRITES_DIR, f_name)
    if os.path.isfile(src_f):
        with open(src_f, "rb") as rf:
            content = rf.read()
        with open(dst_f, "wb") as wf:
            wf.write(content)

print("All modular pieces, metadata, and test montages built and synced to sprites successfully!")

