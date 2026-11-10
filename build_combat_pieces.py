import os
import json
from PIL import Image

OUT_DIR = "Assets/Heroes/LyraChibi/PiezasCombate"
os.makedirs(OUT_DIR, exist_ok=True)

# Grid scale 31 (48 * 31 = 1488 px box)
SCALE = 31
BOX_SIZE = SCALE * 48

# Exact alignment between bal and dag
# dag is shifted by (+20, +40) relative to bal
BX_BAL = 769 - BOX_SIZE // 2  # 25
BY_BAL = 1678 - 42 * SCALE    # 376

BOX_BAL = (BX_BAL, BY_BAL, BX_BAL + BOX_SIZE, BY_BAL + BOX_SIZE)
BOX_DAG = (BX_BAL + 20, BY_BAL + 40, BX_BAL + BOX_SIZE + 20, BY_BAL + BOX_SIZE + 40)

im_bal_raw = Image.open("Assets/Heroes/LyraChibi/Referencias/Lyra combate ballesta.jpg")
im_dag_raw = Image.open("Assets/Heroes/LyraChibi/Referencias/Lyra combate daga verde.jpg")

im_bal_nn = im_bal_raw.crop(BOX_BAL).resize((48, 48), Image.Resampling.NEAREST).convert("RGBA")
im_dag_nn = im_dag_raw.crop(BOX_DAG).resize((48, 48), Image.Resampling.NEAREST).convert("RGBA")

def is_fringe_or_bg(r, g, b):
    # Pure or near-white background
    if r > 230 and g > 230 and b > 230:
        return True
    if r > 240 and g > 235 and b > 240:
        return True
    # Pale background compression artifacts / noise
    if min(r, g, b) > 180 and (max(r, g, b) - min(r, g, b) < 35):
        return True
    if min(r, g, b) > 200:
        return True
    return False

def sanitize_non_white(r, g, b):
    # Reserve #FFFFFF strictly for eyes
    if r >= 254 and g >= 254 and b >= 254:
        return (254, 250, 250)
    return (r, g, b)

# 48x48 piece canvases
c_capucha = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_cuerpo = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_capa = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_arm_bal = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_arm_dag = Image.new("RGBA", (48, 48), (0, 0, 0, 0))

# -------------------------------------------------------------------------
# 1. CAPUCHA COMBATE (capucha_combate.png)
# Tilted hood, deep face shadow void, and glowing white eyes
# -------------------------------------------------------------------------
eye_coords = {(22, 21), (22, 22), (25, 22), (26, 22), (26, 23)}

for y in range(13, 26):
    for x in range(19, 39):
        r, g, b, a = im_bal_nn.getpixel((x, y))
        if is_fringe_or_bg(r, g, b) and (x, y) not in eye_coords:
            continue
        # Exclude arm area at bottom left of hood (x <= 20, y >= 25)
        if x <= 20 and y >= 25:
            continue
        # Exclude torso under collar at y >= 25 and x in 23..27
        if y >= 25 and (b > r and b > 40):
            continue
        
        if (x, y) in eye_coords:
            c_capucha.putpixel((x, y), (255, 255, 255, 255))
        else:
            sr, sg, sb = sanitize_non_white(r, g, b)
            c_capucha.putpixel((x, y), (sr, sg, sb, 255))

# Reinforce pure white eyes and pitch black void for iconic battle stare
for ep in eye_coords:
    c_capucha.putpixel(ep, (255, 255, 255, 255))

# Deep shadow surround inside hood
for p in [(23, 21), (24, 21), (25, 21), (23, 22), (24, 22), (27, 22), (23, 23), (24, 23), (25, 23), (27, 23)]:
    c_capucha.putpixel(p, (10, 5, 14, 255))

# Clean hood crown edge
c_capucha.putpixel((26, 13), (75, 22, 38, 255))
c_capucha.putpixel((27, 13), (65, 18, 32, 255))

# -------------------------------------------------------------------------
# 2. CAPA COMBATE (capa_combate.png)
# Billowing battle tension cape: rear skirt (faldon) + dynamic back folds
# -------------------------------------------------------------------------
for y in range(24, 42):
    for x in range(18, 46):
        source = im_dag_nn if x >= 32 else im_bal_nn
        r, g, b, a = source.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        
        # Reddish / crimson cloth detection
        is_red_cloth = (r > 60 and r > b * 1.05) or (r > 90 and r > g * 1.2) or (r > 40 and g < 25 and b < 30)
        
        # Left side cape (behind front leg)
        if x <= 22 and 29 <= y <= 38 and is_red_cloth:
            sr, sg, sb = sanitize_non_white(r, g, b)
            c_capa.putpixel((x, y), (sr, sg, sb, 255))
        # Central faldon between legs (x: 25..34, y: 34..38)
        elif 25 <= x <= 34 and 34 <= y <= 38 and is_red_cloth:
            sr, sg, sb = sanitize_non_white(r, g, b)
            c_capa.putpixel((x, y), (sr, sg, sb, 255))
        # Right billowing cape in combat tension (from dag)
        elif x >= 32 and (is_red_cloth or (x >= 38 and not is_fringe_or_bg(r, g, b))):
            sr, sg, sb = sanitize_non_white(r, g, b)
            c_capa.putpixel((x, y), (sr, sg, sb, 255))

# Connect cape neck/shoulder seam smoothly
for p in [(35, 25), (36, 25), (37, 25), (36, 26), (37, 26)]:
    c_capa.putpixel(p, (110, 35, 52, 255))

# -------------------------------------------------------------------------
# 3. CUERPO COMBATE (cuerpo_combate.png)
# Torso in guardia baja, wide stance spread legs, secondary fist resting ready
# -------------------------------------------------------------------------
for y in range(25, 42):
    for x in range(20, 41):
        r, g, b, a = im_bal_nn.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        # Exclude outer cape pixels already in c_capa
        if c_capa.getpixel((x, y))[3] > 0:
            if x <= 22 or x >= 37:
                continue
            # Central faldon pixels behind body
            if 25 <= x <= 34 and y >= 37 and (r > 60 and r > b * 1.1):
                continue
        # Exclude hood collar at y <= 24
        if c_capucha.getpixel((x, y))[3] > 0 and y <= 24:
            continue
        
        sr, sg, sb = sanitize_non_white(r, g, b)
        c_cuerpo.putpixel((x, y), (sr, sg, sb, 255))

# Refine secondary clutched fist (x: 29..32, y: 28..31) on torso
c_cuerpo.putpixel((30, 28), (42, 28, 58, 255))
c_cuerpo.putpixel((31, 29), (65, 52, 85, 255))
c_cuerpo.putpixel((32, 29), (72, 60, 94, 255))
c_cuerpo.putpixel((31, 30), (58, 48, 80, 255))
c_cuerpo.putpixel((32, 30), (62, 52, 86, 255))
c_cuerpo.putpixel((30, 31), (38, 28, 52, 255))

# Clean feet grounding and outlines
c_cuerpo.putpixel((21, 41), (32, 22, 42, 255))
c_cuerpo.putpixel((22, 41), (28, 18, 38, 255))
c_cuerpo.putpixel((36, 41), (32, 22, 42, 255))
c_cuerpo.putpixel((37, 41), (28, 18, 38, 255))

# -------------------------------------------------------------------------
# 4. BRAZO COMBATE BALLESTA (brazo_combate_ballesta.png)
# Tentacular arm extended with crossbow and loaded cyan bolt
# Origin: frontal shoulder (21, 26)
# -------------------------------------------------------------------------
for y in range(22, 35):
    for x in range(4, 22):
        r, g, b, a = im_bal_nn.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        # Exclude hood overlap
        if y <= 24 and x >= 20:
            continue
        # Exclude cape pixels at bottom left
        if y >= 32 and x >= 18 and (r > 70 and r > b * 1.1):
            continue

        sr, sg, sb = sanitize_non_white(r, g, b)
        c_arm_bal.putpixel((x, y), (sr, sg, sb, 255))

# Vibrant cyan virote (bolt)
c_arm_bal.putpixel((4, 30), (0, 229, 255, 255))
c_arm_bal.putpixel((5, 30), (128, 245, 255, 255))
c_arm_bal.putpixel((6, 30), (0, 229, 255, 255))
c_arm_bal.putpixel((7, 30), (0, 180, 215, 255))
c_arm_bal.putpixel((5, 31), (0, 180, 220, 255))
c_arm_bal.putpixel((6, 31), (0, 140, 180, 255))

# Crossbow limb and string refinement
c_arm_bal.putpixel((9, 23), (45, 22, 38, 255))
c_arm_bal.putpixel((8, 24), (55, 28, 48, 255))
c_arm_bal.putpixel((7, 25), (65, 32, 55, 255))
c_arm_bal.putpixel((7, 32), (65, 32, 55, 255))
c_arm_bal.putpixel((8, 33), (55, 28, 48, 255))
c_arm_bal.putpixel((9, 34), (45, 22, 38, 255))

# -------------------------------------------------------------------------
# 5. BRAZO COMBATE DAGA (brazo_combate_daga.png)
# Tentacular arm extended with sharp green bio-blade
# Origin: frontal shoulder (21, 26)
# -------------------------------------------------------------------------
for y in range(24, 33):
    for x in range(2, 22):
        r, g, b, a = im_dag_nn.getpixel((x, y))
        if is_fringe_or_bg(r, g, b):
            continue
        # Exclude hood collar at y <= 24, x >= 20
        if y <= 24 and x >= 20:
            continue
        # Exclude greyish noise near tip
        if y >= 32 and x <= 3:
            continue

        sr, sg, sb = sanitize_non_white(r, g, b)
        c_arm_dag.putpixel((x, y), (sr, sg, sb, 255))

# Sharp bio-green dagger blade sculpting
# Blade core & glow:
c_arm_dag.putpixel((2, 31), (0, 230, 118, 255))   # Sharp needle tip
c_arm_dag.putpixel((3, 30), (0, 230, 118, 255))
c_arm_dag.putpixel((4, 30), (105, 240, 174, 255)) # Highlight core
c_arm_dag.putpixel((5, 29), (105, 240, 174, 255))
c_arm_dag.putpixel((6, 29), (0, 230, 118, 255))
c_arm_dag.putpixel((7, 28), (105, 240, 174, 255))
c_arm_dag.putpixel((8, 28), (0, 230, 118, 255))
c_arm_dag.putpixel((9, 27), (105, 240, 174, 255))
c_arm_dag.putpixel((10, 27), (0, 200, 83, 255))
c_arm_dag.putpixel((11, 27), (0, 150, 60, 255))
c_arm_dag.putpixel((12, 26), (0, 150, 60, 255))

# Blade dark contour / spine:
c_arm_dag.putpixel((3, 31), (0, 80, 35, 255))
c_arm_dag.putpixel((4, 31), (0, 100, 45, 255))
c_arm_dag.putpixel((5, 30), (0, 120, 50, 255))
c_arm_dag.putpixel((6, 30), (0, 120, 50, 255))
c_arm_dag.putpixel((7, 29), (0, 140, 60, 255))
c_arm_dag.putpixel((8, 29), (0, 140, 60, 255))
c_arm_dag.putpixel((9, 28), (0, 100, 45, 255))
c_arm_dag.putpixel((10, 28), (0, 80, 35, 255))
c_arm_dag.putpixel((11, 28), (0, 60, 25, 255))

# -------------------------------------------------------------------------
# STRICT SANITIZATION AUDIT
# Reserve pure #FFFFFF strictly for eye_coords in c_capucha
# -------------------------------------------------------------------------
all_canvases = {
    "capa_combate.png": c_capa,
    "cuerpo_combate.png": c_cuerpo,
    "capucha_combate.png": c_capucha,
    "brazo_combate_ballesta.png": c_arm_bal,
    "brazo_combate_daga.png": c_arm_dag,
}

for name, im in all_canvases.items():
    for y in range(48):
        for x in range(48):
            r, g, b, a = im.getpixel((x, y))
            if a > 0:
                if r == 255 and g == 255 and b == 255:
                    if name != "capucha_combate.png" or (x, y) not in eye_coords:
                        im.putpixel((x, y), (254, 250, 250, a))

# Common frontal shoulder anchor on 48x48 canvas
SHOULDER_ANCHOR_CANVAS = [21, 26]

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
        print(f"Error: {name} has no pixels!")
        continue
    
    w = max_x - min_x + 1
    h = max_y - min_y + 1
    cropped = im.crop((min_x, min_y, max_x + 1, max_y + 1))
    
    out_file = os.path.join(OUT_DIR, name)
    cropped.save(out_file)
    
    rel_anchor = [SHOULDER_ANCHOR_CANVAS[0] - min_x, SHOULDER_ANCHOR_CANVAS[1] - min_y]
    
    metadata[name] = {
        "bbox": [min_x, min_y, max_x, max_y],
        "size": [w, h],
        "offset": [min_x, min_y],
        "anclaje_relativo_hombro": rel_anchor if "brazo" in name else None
    }
    print(f"Exported {name}: bbox=[{min_x}, {min_y}, {max_x}, {max_y}], size=[{w}, {h}], offset=[{min_x}, {min_y}]")

metadata_full = {
    "canvas_size": [48, 48],
    "hombro_frontal_anclaje": SHOULDER_ANCHOR_CANVAS,
    "hombro_izquierdo_anclaje": SHOULDER_ANCHOR_CANVAS,
    "descripcion": "Set modular de combate Lyra Chibi en pixel art nativo 48x48. Postura de batalla en guardia baja. Blanco puro (#FFFFFF) reservado estrictamente para los ojos.",
    "piezas": metadata
}

json_path = os.path.join(OUT_DIR, "piezas_combate_metadata.json")
with open(json_path, "w", encoding="utf-8") as f:
    json.dump(metadata_full, f, indent=2, ensure_ascii=False)
print(f"Metadata written to {json_path}")

# -------------------------------------------------------------------------
# ASSEMBLY VERIFICATION & PREVIEWS (48x48 and 8x upscale 384x384)
# -------------------------------------------------------------------------
def assemble(arm_name):
    base = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    # Layer 1: capa_combate
    base.alpha_composite(c_capa)
    # Layer 2: cuerpo_combate
    base.alpha_composite(c_cuerpo)
    # Layer 3: front arm with weapon
    base.alpha_composite(all_canvases[arm_name])
    # Layer 4: capucha_combate
    base.alpha_composite(c_capucha)
    return base

asm_bal = assemble("brazo_combate_ballesta.png")
asm_dag = assemble("brazo_combate_daga.png")

asm_bal.save(os.path.join(OUT_DIR, "test_montaje_combate_ballesta.png"))
asm_dag.save(os.path.join(OUT_DIR, "test_montaje_combate_daga.png"))

asm_bal.resize((384, 384), Image.Resampling.NEAREST).save(os.path.join(OUT_DIR, "test_montaje_combate_ballesta_preview.png"))
asm_dag.resize((384, 384), Image.Resampling.NEAREST).save(os.path.join(OUT_DIR, "test_montaje_combate_daga_preview.png"))

print("All combat pieces, metadata, and assembly previews created successfully!")
