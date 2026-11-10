import os
import json
from PIL import Image

OUT_DIR = "Assets/Heroes/LyraChibi/Piezas"
os.makedirs(OUT_DIR, exist_ok=True)

BOX = (100, 672, 1252, 1824)
im_base_nn = Image.open("Assets/Heroes/LyraChibi/Referencias/Lyra pequeña.jpg").crop(BOX).resize((48, 48), Image.Resampling.NEAREST).convert("RGBA")
im_bal_nn = Image.open("Assets/Heroes/LyraChibi/Referencias/Lyra pequeña con ballesta.jpg").crop(BOX).resize((48, 48), Image.Resampling.NEAREST).convert("RGBA")
im_dag_nn = Image.open("Assets/Heroes/LyraChibi/Referencias/Lyra pequeña con daga.jpg").crop(BOX).resize((48, 48), Image.Resampling.NEAREST).convert("RGBA")

def is_bg(r, g, b):
    return r > 235 and g > 235 and b > 235

def sanitize_non_white(r, g, b):
    # Guarantee that pure #FFFFFF is NEVER present on non-eye pixels
    if r == 255 and g == 255 and b == 255:
        return (254, 250, 250)
    return (r, g, b)

# Create 48x48 blank canvas for each piece
c_capa_trasera = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_cuerpo_gel = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_capucha_rostro = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_brazo_idle = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_brazo_bal = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_brazo_dag = Image.new("RGBA", (48, 48), (0, 0, 0, 0))

# -------------------------------------------------------------
# 1. CAPUCHA Y ROSTRO (capucha_rostro.png)
# Hood, shadow face, and white eyes
# Range: y from 5 to 21, x from 21 to 39
# -------------------------------------------------------------
# Eye coordinates on 48x48:
eye_coords = {(26, 15), (30, 16)}

for y in range(5, 22):
    for x in range(21, 40):
        r, g, b, a = im_bal_nn.getpixel((x, y))
        if is_bg(r, g, b):
            continue
        
        # Check if it belongs to hood/face:
        # Avoid right arm overlapping at x >= 36 and y >= 20
        if x >= 37 and y >= 20 and (b > r and b > 50):
            continue
        
        # Avoid torso under collar at y >= 21
        if y >= 21 and (b > r and b > 50):
            continue

        if (x, y) in eye_coords:
            # RESERVED PURE WHITE for eyes only
            c_capucha_rostro.putpixel((x, y), (255, 255, 255, 255))
        else:
            sr, sg, sb = sanitize_non_white(r, g, b)
            c_capucha_rostro.putpixel((x, y), (sr, sg, sb, 255))

# Ensure eye pixels are clean and visible
c_capucha_rostro.putpixel((26, 15), (255, 255, 255, 255))
c_capucha_rostro.putpixel((30, 16), (255, 255, 255, 255))

# -------------------------------------------------------------
# 2. CAPA TRASERA (capa_trasera.png)
# Red skirt / cape visible behind body and legs
# Left side: x=17..24, y=26..38 (reddish cape folds)
# Right side: x=38..45, y=25..39 (reddish cape folds)
# Hem between feet: x=30..33, y=34..37
# -------------------------------------------------------------
for y in range(25, 40):
    for x in range(17, 46):
        r, g, b, a = im_bal_nn.getpixel((x, y))
        if is_bg(r, g, b):
            continue
        # Cape pixels are reddish / dark burgundy cloth
        is_red_cloth = (r > 70 and r > b * 1.1) or (r > 100 and r > g * 1.3)
        # Left side cape
        if x <= 24 and is_red_cloth:
            sr, sg, sb = sanitize_non_white(r, g, b)
            c_capa_trasera.putpixel((x, y), (sr, sg, sb, 255))
        # Right side cape
        elif x >= 38 and is_red_cloth:
            sr, sg, sb = sanitize_non_white(r, g, b)
            c_capa_trasera.putpixel((x, y), (sr, sg, sb, 255))
        # Central back cape hem (between legs at y=34..37)
        elif 30 <= x <= 33 and 34 <= y <= 37 and is_red_cloth:
            sr, sg, sb = sanitize_non_white(r, g, b)
            c_capa_trasera.putpixel((x, y), (sr, sg, sb, 255))

# -------------------------------------------------------------
# 3. CUERPO GELATINA (cuerpo_gelatina.png)
# Slime torso, cute feet, and right arm (viewer's right)
# -------------------------------------------------------------
for y in range(19, 42):
    for x in range(23, 44):
        r, g, b, a = im_bal_nn.getpixel((x, y))
        if is_bg(r, g, b):
            continue
        
        # Exclude outer cape pixels already in capa_trasera
        if c_capa_trasera.getpixel((x, y))[3] > 0:
            continue
        
        # Exclude collar pixels of hood if at y <= 20
        if c_capucha_rostro.getpixel((x, y))[3] > 0 and y <= 19 and not (x >= 37 and y >= 19):
            continue

        # Feet, torso, and right arm:
        sr, sg, sb = sanitize_non_white(r, g, b)
        c_cuerpo_gel.putpixel((x, y), (sr, sg, sb, 255))

# -------------------------------------------------------------
# 4. BRAZO IDLE (brazo_idle.png)
# Left arm in resting position from im_base_nn
# Attached at left shoulder (24, 19), hanging down
# -------------------------------------------------------------
for y in range(19, 29):
    for x in range(23, 27):
        r, g, b, a = im_base_nn.getpixel((x, y))
        if is_bg(r, g, b):
            continue
        # In base image, the left arm is purple gel / slime tone
        sr, sg, sb = sanitize_non_white(r, g, b)
        c_brazo_idle.putpixel((x, y), (sr, sg, sb, 255))

# -------------------------------------------------------------
# 5. BRAZO BALLESTA (brazo_ballesta.png)
# Tentacular arm with crossbow and cyan bolt from im_bal_nn
# Extends from shoulder (24, 19) leftwards: x from 3 to 24, y from 17 to 31
# -------------------------------------------------------------
for y in range(17, 32):
    for x in range(2, 25):
        r, g, b, a = im_bal_nn.getpixel((x, y))
        if is_bg(r, g, b):
            continue
        # Exclude pixels that belong to hood
        if y <= 18 and x >= 23:
            continue
        # Exclude cape pixels at bottom left if any
        if y >= 29 and x >= 22 and (r > 80 and r > b * 1.2):
            continue

        sr, sg, sb = sanitize_non_white(r, g, b)
        c_brazo_bal.putpixel((x, y), (sr, sg, sb, 255))

# Ensure the loaded cyan bolt is vibrant
for y in range(26, 28):
    for x in range(3, 7):
        r, g, b, a = c_brazo_bal.getpixel((x, y))
        if a > 0:
            # enhance/preserve cyan glow
            if b > 130 and g > 130:
                c_brazo_bal.putpixel((x, y), (min(r, 60), max(g, 190), max(b, 220), 255))

# -------------------------------------------------------------
# 6. BRAZO DAGA (brazo_daga.png)
# Tentacular arm with bio-green blade from im_dag_nn
# Extends from shoulder (24, 19) leftwards: x from 2 to 25, y from 17 to 28
# -------------------------------------------------------------
for y in range(17, 29):
    for x in range(2, 25):
        r, g, b, a = im_dag_nn.getpixel((x, y))
        if is_bg(r, g, b):
            continue
        # Exclude pixels that belong to hood
        if y <= 18 and x >= 23:
            continue

        sr, sg, sb = sanitize_non_white(r, g, b)
        c_brazo_dag.putpixel((x, y), (sr, sg, sb, 255))

# Ensure the bio-green blade is vibrant
for y in range(24, 28):
    for x in range(2, 10):
        r, g, b, a = c_brazo_dag.getpixel((x, y))
        if a > 0 and (g > 100 and g > r):
            c_brazo_dag.putpixel((x, y), (min(r, 80), max(g, 210), min(b, 140), 255))

# Verify strict #FFFFFF rule across all canvases:
# ONLY (26, 15) and (30, 16) in c_capucha_rostro can be (255, 255, 255)
pieces = {
    "capa_trasera.png": c_capa_trasera,
    "cuerpo_gelatina.png": c_cuerpo_gel,
    "capucha_rostro.png": c_capucha_rostro,
    "brazo_idle.png": c_brazo_idle,
    "brazo_ballesta.png": c_brazo_bal,
    "brazo_daga.png": c_brazo_dag,
}

for name, im in pieces.items():
    for y in range(48):
        for x in range(48):
            r, g, b, a = im.getpixel((x, y))
            if a > 0:
                if r == 255 and g == 255 and b == 255:
                    if name != "capucha_rostro.png" or (x, y) not in eye_coords:
                        im.putpixel((x, y), (254, 250, 250, a))

# Compute tight bounding box and export each piece
metadata = {}
shoulder_anchor_canvas = [24, 19]

for name, im in pieces.items():
    # Find bounding box
    min_x, min_y, max_x, max_y = 48, 48, -1, -1
    for y in range(48):
        for x in range(48):
            if im.getpixel((x, y))[3] > 0:
                min_x = min(min_x, x)
                min_y = min(min_y, y)
                max_x = max(max_x, x)
                max_y = max(max_y, y)
    
    if max_x == -1:
        print(f"Warning: {name} is empty!")
        continue

    w = max_x - min_x + 1
    h = max_y - min_y + 1
    cropped = im.crop((min_x, min_y, max_x + 1, max_y + 1))
    
    # Save cropped PNG
    out_path = os.path.join(OUT_DIR, name)
    cropped.save(out_path)
    
    # Calculate piece-relative shoulder anchor if it's an arm
    rel_anchor = [shoulder_anchor_canvas[0] - min_x, shoulder_anchor_canvas[1] - min_y]

    metadata[name] = {
        "bbox": [min_x, min_y, max_x, max_y],
        "size": [w, h],
        "offset": [min_x, min_y],
        "anclaje_relativo_hombro": rel_anchor if "brazo" in name else None
    }
    print(f"Saved {name}: bbox=[{min_x}, {min_y}, {max_x}, {max_y}], size=[{w}, {h}], offset=[{min_x}, {min_y}]")

metadata_full = {
    "canvas_size": [48, 48],
    "hombro_izquierdo_anclaje": shoulder_anchor_canvas,
    "descripcion": "Set modular Lyra Chibi en pixel art nativo 48x48. Blanco puro (#FFFFFF) reservado unicamente para ojos.",
    "piezas": metadata
}

json_path = os.path.join(OUT_DIR, "piezas_metadata.json")
with open(json_path, "w", encoding="utf-8") as f:
    json.dump(metadata_full, f, indent=2, ensure_ascii=False)
print(f"Metadata saved to {json_path}")

# Generate test assemblies (48x48 and 8x preview)
def assemble(arm_name):
    base = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    # Layer 1: capa_trasera
    base.alpha_composite(c_capa_trasera)
    # Layer 2: cuerpo_gelatina
    base.alpha_composite(c_cuerpo_gel)
    # Layer 3: arm
    base.alpha_composite(pieces[arm_name])
    # Layer 4: capucha_rostro
    base.alpha_composite(c_capucha_rostro)
    return base

test_idle = assemble("brazo_idle.png")
test_bal = assemble("brazo_ballesta.png")
test_dag = assemble("brazo_daga.png")

test_idle.save(os.path.join(OUT_DIR, "test_montaje_idle.png"))
test_bal.save(os.path.join(OUT_DIR, "test_montaje_ballesta.png"))
test_dag.save(os.path.join(OUT_DIR, "test_montaje_daga.png"))

test_idle.resize((384, 384), Image.Resampling.NEAREST).save(os.path.join(OUT_DIR, "test_montaje_idle_preview.png"))
test_bal.resize((384, 384), Image.Resampling.NEAREST).save(os.path.join(OUT_DIR, "test_montaje_ballesta_preview.png"))
test_dag.resize((384, 384), Image.Resampling.NEAREST).save(os.path.join(OUT_DIR, "test_montaje_daga_preview.png"))

print("Test assemblies and previews created successfully!")

