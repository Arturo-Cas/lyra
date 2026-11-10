import os
import json
import math
import shutil
from PIL import Image

# Directories
OUT_DIR = "Assets/Heroes/Phagos/Piezas"
SPRITES_DIR = "sprites/Heroes/Phagos/Piezas"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(SPRITES_DIR, exist_ok=True)

# Strict source images
IDLE_PATH = "Assets/Heroes/Phagos Idle.jpg"
ATK_PATH = "Assets/Heroes/Phagos ataque.jpg"

if not os.path.exists(IDLE_PATH):
    IDLE_PATH = "Assets/Heroes/Referencias/Phagos Idle.jpg"
if not os.path.exists(ATK_PATH):
    ATK_PATH = "Assets/Heroes/Referencias/Phagos ataque.jpg"

print(f"Using Idle source: {IDLE_PATH}")
print(f"Using Attack source: {ATK_PATH}")

im_idle_raw = Image.open(IDLE_PATH).convert("RGBA")
im_atk_raw = Image.open(ATK_PATH).convert("RGBA")

# Scale factor 31 (48 * 31 = 1488 px box)
SCALE = 31
BOX_SIZE = 48 * SCALE # 1488
BX = 97
BY = 540
BOX = (BX, BY, BX + BOX_SIZE, BY + BOX_SIZE)

# Nearest neighbor downscale to 48x48 native pixel art
im_idle_48 = im_idle_raw.crop(BOX).resize((48, 48), Image.Resampling.NEAREST)
im_atk_48 = im_atk_raw.crop(BOX).resize((48, 48), Image.Resampling.NEAREST)

def sanitize_color(r, g, b, is_eye=False):
    """
    Sanea la paleta respetando el arte original:
    - Ojos circulares en blanco puro (#FFFFFF) estrictamente reservados.
    - Masa celular morada/vino oscura (r >= b, r > g).
    - Armadura metálica plateada/grisácea (tonos neutros de plata/gris).
    - Escudo con marco metálico gris y gema roja rubí (nada de azul).
    """
    if is_eye:
        return (255, 255, 255)
    
    # Prevenir blanco puro en cualquier pixel que no sea de los ojos
    if r >= 240 and g >= 240 and b >= 240:
        return (225, 222, 232)
    
    # Preservar gema roja rubí del escudo y brillos rosados
    if r > 140 and g < 100 and b < 110:
        return (r, g, b)
    if r > 200 and g < 150 and b < 160: # destellos claros de rubí
        return (r, g, b)
    if r > 80 and g < 40 and b < 60:   # sombras profundas de rubí
        return (r, g, b)
        
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    
    # Armadura metálica plateada/grisácea (neutralizar cualquier tinte azulado hacia plata neutra)
    if abs(r - g) < 25 and lum > 110:
        gray = int(lum)
        nr = int(0.6 * r + 0.4 * gray)
        ng = int(0.6 * g + 0.4 * gray)
        nb = min(nr + 3, int(0.6 * b + 0.4 * gray))
        return (nr, ng, nb)
        
    # Masa celular gelatinosa (morada / vino oscura)
    # Si la compresión jpeg dejó exceso de azul, reequilibrar a vino/púrpura cálido
    if b > r:
        diff = b - r
        nr = min(240, r + int(diff * 0.8))
        nb = max(0, b - int(diff * 0.8))
        return (nr, g, nb)
        
    return (r, g, b)

# Create 48x48 canvases for piece extraction
c_escudo_bio = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_cabeza_armadura = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_cuerpo_cadera = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_cuerpo_ataque = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_brazo_idle = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_brazo_golpe = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_pierna_delantera = Image.new("RGBA", (48, 48), (0, 0, 0, 0))

# -------------------------------------------------------------------------
# 1. ESCUDO BIO (escudo_bio.png)
# Broquel metálico gris con su gema central roja rubí (totalmente aislado de brazos y cuerpo).
# Extraído directamente del arte original (x: 36..44, y: 16..31).
# -------------------------------------------------------------------------
shield_rows = {
    16: (39, 40),
    17: (37, 41),
    18: (36, 42),
    19: (36, 43),
    20: (36, 44),
    21: (36, 44),
    22: (36, 44),
    23: (36, 44),
    24: (36, 44),
    25: (36, 44),
    26: (36, 44),
    27: (36, 43),
    28: (37, 43),
    29: (36, 43),
    30: (36, 43),
    31: (36, 42)
}

for y, (x_min, x_max) in shield_rows.items():
    for x in range(x_min, x_max + 1):
        r, g, b, a = im_idle_48.getpixel((x, y))
        # Omitir píxeles de fondo en esquinas
        if r > 240 and g > 240 and b > 240 and (x in (36, 44) or y in (16, 31)):
            continue
        sr, sg, sb = sanitize_color(r, g, b)
        c_escudo_bio.putpixel((x, y), (sr, sg, sb, 255))

# Asegurar remates nítidos en el contorno del broquel
c_escudo_bio.putpixel((39, 16), (208, 203, 225, 255)) # borde metálico superior
c_escudo_bio.putpixel((40, 16), (39, 18, 51, 255))     # contorno oscuro superior
c_escudo_bio.putpixel((43, 27), (90, 71, 101, 255))   # borde lateral
c_escudo_bio.putpixel((36, 28), (0, 0, 0, 0))         # recorte fondo
c_escudo_bio.putpixel((44, 27), (0, 0, 0, 0))         # recorte fondo

# -------------------------------------------------------------------------
# 2. CABEZA Y ARMADURA (cabeza_armadura.png)
# Cabeza con ojos blancos circulares (#FFFFFF) y pechera/cuello metálico superior
# -------------------------------------------------------------------------
eye_coords = {
    (24, 10), (25, 10), (24, 11), (25, 11),
    (29, 10), (30, 10), (29, 11), (30, 11)
}

head_rows = {
    4: (22, 27),
    5: (20, 29),
    6: (19, 30),
    7: (18, 31),
    8: (18, 31),
    9: (18, 31),
    10: (18, 31),
    11: (18, 31),
    12: (18, 31),
    13: (18, 32),
    14: (18, 32),
    15: (19, 31)
}

for y, (x_min, x_max) in head_rows.items():
    for x in range(x_min, x_max + 1):
        r, g, b, a = im_idle_48.getpixel((x, y))
        if (x, y) in eye_coords:
            c_cabeza_armadura.putpixel((x, y), (255, 255, 255, 255))
        else:
            sr, sg, sb = sanitize_color(r, g, b)
            c_cabeza_armadura.putpixel((x, y), (sr, sg, sb, 255))

for ep in eye_coords:
    c_cabeza_armadura.putpixel(ep, (255, 255, 255, 255))

# Contornos superiores
c_cabeza_armadura.putpixel((21, 4), (43, 20, 37, 255))
c_cabeza_armadura.putpixel((28, 4), (43, 20, 37, 255))

# -------------------------------------------------------------------------
# 3. CUERPO CADERA (cuerpo_cadera.png)
# Vientre y torso de Phagos Idle.jpg, sin las piernas.
# Cierra la parte inferior con contorno oscuro redondeado para que las piernas roten limpiamente debajo.
# Sin el escudo (escudo_bio es independiente).
# -------------------------------------------------------------------------
body_idle_rows = {
    14: (17, 32),
    15: (17, 32),
    16: (17, 33),
    17: (16, 35),
    18: (16, 35),
    19: (16, 35),
    20: (15, 36),
    21: (15, 36),
    22: (15, 36),
    23: (15, 36),
    24: (15, 36),
    25: (15, 36),
    26: (15, 36),
    27: (15, 36),
    28: (15, 36),
    29: (15, 36),
    30: (15, 36),
    31: (15, 36),
    32: (15, 36),
    33: (15, 36),
    34: (15, 36),
    35: (15, 35)
}

DARK_SOCKET_OUTLINE = (26, 7, 19, 255)  # #1A0713
DARK_OUTLINE_MID    = (43, 10, 28, 255) # #2B0A1C

for y, (x_min, x_max) in body_idle_rows.items():
    for x in range(x_min, x_max + 1):
        if x >= 34:
            # Masa celular y sombra detrás del broquel
            depth_color = (43, 20, 37, 255) if (x + y) % 2 == 0 else (56, 27, 49, 255)
            c_cuerpo_cadera.putpixel((x, y), depth_color)
        else:
            r, g, b, a = im_idle_48.getpixel((x, y))
            sr, sg, sb = sanitize_color(r, g, b)
            c_cuerpo_cadera.putpixel((x, y), (sr, sg, sb, 255))

# Cierre inferior con contorno oscuro redondeado (cuencas articulares de cadera en y=34..35)
# Cuenca cadera delantera (x: 16..22)
for x in range(16, 23):
    c_cuerpo_cadera.putpixel((x, 35), DARK_SOCKET_OUTLINE)
c_cuerpo_cadera.putpixel((15, 34), DARK_OUTLINE_MID)
c_cuerpo_cadera.putpixel((15, 35), DARK_SOCKET_OUTLINE)

# Entrepierna central
for x in range(23, 27):
    c_cuerpo_cadera.putpixel((x, 35), DARK_OUTLINE_MID)

# Cuenca cadera trasera (x: 27..33)
for x in range(27, 34):
    c_cuerpo_cadera.putpixel((x, 35), DARK_SOCKET_OUTLINE)
c_cuerpo_cadera.putpixel((34, 35), DARK_OUTLINE_MID)
c_cuerpo_cadera.putpixel((35, 34), DARK_OUTLINE_MID)

# -------------------------------------------------------------------------
# 4. CUERPO ATAQUE (cuerpo_ataque.png)
# Torso masivo en guardia de Phagos ataque.jpg (sin el brazo de golpe y sin el escudo)
# -------------------------------------------------------------------------
body_atk_rows = {
    16: [(17, 35)],
    17: [(16, 35)],
    18: [(16, 35)],
    19: [(16, 35)],
    20: [(15, 36)],
    21: [(15, 36)],
    22: [(15, 36)],
    23: [(14, 36)],
    24: [(13, 36)],
    25: [(13, 36)],
    26: [(13, 36)],
    27: [(12, 36)],
    28: [(12, 36)],
    29: [(12, 36)],
    30: [(12, 36)],
    31: [(11, 36)],
    32: [(11, 36)],
    33: [(11, 36)],
    34: [(10, 36)],
    35: [(10, 36)],
    36: [(9, 36)],
    37: [(9, 18), (29, 33)],
    38: [(8, 15), (28, 32)],
    39: [(8, 12), (28, 31)],
    40: [(8, 11), (28, 32)],
    41: [(8, 10)]
}

for y, spans in body_atk_rows.items():
    for (x_min, x_max) in spans:
        for x in range(x_min, x_max + 1):
            if x >= 34 and 17 <= y <= 35:
                depth_color = (43, 20, 37, 255) if (x + y) % 2 == 0 else (56, 27, 49, 255)
                c_cuerpo_ataque.putpixel((x, y), depth_color)
            else:
                r, g, b, a = im_atk_48.getpixel((x, y))
                sr, sg, sb = sanitize_color(r, g, b)
                c_cuerpo_ataque.putpixel((x, y), (sr, sg, sb, 255))

c_cuerpo_ataque.putpixel((8, 41), (43, 20, 37, 255))
c_cuerpo_ataque.putpixel((9, 41), (50, 25, 44, 255))

# -------------------------------------------------------------------------
# 5. BRAZO DERECHO IDLE (brazo_derecho_idle.png)
# Brazo derecho en reposo hacia abajo con hombrera plateada
# -------------------------------------------------------------------------
arm_idle_cols = {
    14: (14, 16),
    15: (12, 16),
    16: (11, 16),
    17: (11, 16),
    18: (10, 16),
    19: (10, 16),
    20: (10, 16),
    21: (10, 15),
    22: (10, 15),
    23: (10, 15),
    24: (10, 15),
    25: (10, 15),
    26: (10, 15),
    27: (10, 15),
    28: (10, 15),
    29: (10, 15),
    30: (10, 14),
    31: (10, 14),
    32: (11, 13)
}

for y, (x_min, x_max) in arm_idle_cols.items():
    for x in range(x_min, x_max + 1):
        r, g, b, a = im_idle_48.getpixel((x, y))
        sr, sg, sb = sanitize_color(r, g, b)
        c_brazo_idle.putpixel((x, y), (sr, sg, sb, 255))

c_brazo_idle.putpixel((10, 18), (43, 20, 37, 255))
c_brazo_idle.putpixel((10, 23), (43, 20, 37, 255))

# -------------------------------------------------------------------------
# 6. BRAZO DERECHO GOLPE (brazo_derecho_golpe.png)
# Brazo derecho cargado con guantelete cerrado para el ataque
# -------------------------------------------------------------------------
arm_atk_cols = {
    9: (9, 19),
    10: (7, 21),
    11: (6, 21),
    12: (5, 21),
    13: (5, 21),
    14: (3, 22),
    15: (3, 22),
    16: (3, 22),
    17: (3, 22),
    18: (4, 21),
    19: (15, 21)
}

for y, (x_min, x_max) in arm_atk_cols.items():
    for x in range(x_min, x_max + 1):
        is_under_arm = (y == 16 and 9 <= x <= 13) or (y == 17 and 9 <= x <= 15) or (y == 18 and 8 <= x <= 15) or (y == 19 and x <= 15)
        if is_under_arm:
            continue
        r, g, b, a = im_atk_48.getpixel((x, y))
        if r >= 240 and g >= 240 and b >= 240:
            if y <= 12 and 7 <= x <= 19:
                c_brazo_golpe.putpixel((x, y), (225, 222, 235, 255))
            continue
        sr, sg, sb = sanitize_color(r, g, b)
        c_brazo_golpe.putpixel((x, y), (sr, sg, sb, 255))

c_brazo_golpe.putpixel((3, 14), (68, 35, 54, 255))
c_brazo_golpe.putpixel((3, 15), (43, 11, 32, 255))
c_brazo_golpe.putpixel((3, 16), (63, 35, 57, 255))

# -------------------------------------------------------------------------
# 7. PIERNA DELANTERA (pierna_delantera.png)
# La pata de soporte visible en primer plano recortada con unión superior curva para rotar desde la cadera.
# -------------------------------------------------------------------------
FILL_PURPLE_TOP   = (54, 24, 48, 255) # #361830
FILL_PURPLE_CORE  = (45, 23, 44, 255) # #2D172C

# Remate curvo superior (articulación giratoria que rota bajo la cuenca del cuerpo)
# y=34: domo superior (3 px)
c_pierna_delantera.putpixel((18, 34), DARK_SOCKET_OUTLINE)
c_pierna_delantera.putpixel((19, 34), DARK_SOCKET_OUTLINE)
c_pierna_delantera.putpixel((20, 34), DARK_SOCKET_OUTLINE)

# y=35: curva de cierre y relleno superior (5 px)
c_pierna_delantera.putpixel((17, 35), DARK_OUTLINE_MID)
c_pierna_delantera.putpixel((18, 35), FILL_PURPLE_TOP)
c_pierna_delantera.putpixel((19, 35), FILL_PURPLE_CORE)
c_pierna_delantera.putpixel((20, 35), FILL_PURPLE_TOP)
c_pierna_delantera.putpixel((21, 35), DARK_OUTLINE_MID)

# y=36: conexión lateral y masa celular
c_pierna_delantera.putpixel((16, 36), DARK_OUTLINE_MID)
for x in range(17, 22):
    r, g, b, a = im_idle_48.getpixel((x, 36))
    sr, sg, sb = sanitize_color(r, g, b)
    c_pierna_delantera.putpixel((x, 36), (sr, sg, sb, 255))
c_pierna_delantera.putpixel((22, 36), DARK_OUTLINE_MID)

# y=37..41: masa y pie
for y in range(37, 42):
    for x in range(16, 23):
        r, g, b, a = im_idle_48.getpixel((x, y))
        if r > 230 and g > 230 and b > 230:
            continue
        sr, sg, sb = sanitize_color(r, g, b)
        c_pierna_delantera.putpixel((x, y), (sr, sg, sb, 255))

c_pierna_delantera.putpixel((16, 37), DARK_OUTLINE_MID)
c_pierna_delantera.putpixel((22, 37), DARK_OUTLINE_MID)
c_pierna_delantera.putpixel((16, 38), DARK_OUTLINE_MID)
c_pierna_delantera.putpixel((21, 38), DARK_OUTLINE_MID)
c_pierna_delantera.putpixel((16, 39), DARK_OUTLINE_MID)
c_pierna_delantera.putpixel((20, 39), DARK_OUTLINE_MID)
c_pierna_delantera.putpixel((16, 40), DARK_OUTLINE_MID)
c_pierna_delantera.putpixel((16, 41), DARK_SOCKET_OUTLINE)
c_pierna_delantera.putpixel((19, 41), DARK_SOCKET_OUTLINE)

# Crop pierna_delantera bounding box [16, 34, 22, 41] -> size [7, 8]
bbox_p_del = c_pierna_delantera.getbbox()
crop_p_del = c_pierna_delantera.crop(bbox_p_del)

# -------------------------------------------------------------------------
# 8. PIERNA TRASERA (pierna_trasera.png)
# La pata de apoyo trasera (duplicado de la delantera con un 15% más de sombra para dar profundidad)
# -------------------------------------------------------------------------
crop_p_tras = Image.new("RGBA", crop_p_del.size, (0, 0, 0, 0))
for cy in range(crop_p_del.height):
    for cx in range(crop_p_del.width):
        r, g, b, a = crop_p_del.getpixel((cx, cy))
        if a == 0:
            continue
        lum = 0.299 * r + 0.587 * g + 0.114 * b
        if lum <= 26:
            crop_p_tras.putpixel((cx, cy), (r, g, b, a))
        else:
            nr = max(0, int(r * 0.85))
            ng = max(0, int(g * 0.85))
            nb = max(0, int(b * 0.85))
            crop_p_tras.putpixel((cx, cy), (nr, ng, nb, a))

c_pierna_trasera = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
c_pierna_trasera.paste(crop_p_tras, (27, 34))

# -------------------------------------------------------------------------
# STRICT PALETTE VERIFICATION:
# Pure #FFFFFF strictly reserved for eyes in cabeza_armadura.png
# -------------------------------------------------------------------------
pieces_raw = {
    "escudo_bio.png": c_escudo_bio,
    "cabeza_armadura.png": c_cabeza_armadura,
    "cuerpo_cadera.png": c_cuerpo_cadera,
    "cuerpo_ataque.png": c_cuerpo_ataque,
    "brazo_derecho_idle.png": c_brazo_idle,
    "brazo_derecho_golpe.png": c_brazo_golpe,
    "pierna_delantera.png": c_pierna_delantera,
    "pierna_trasera.png": c_pierna_trasera
}

for name, im in pieces_raw.items():
    for y in range(48):
        for x in range(48):
            r, g, b, a = im.getpixel((x, y))
            if a > 0:
                if r == 255 and g == 255 and b == 255:
                    if name != "cabeza_armadura.png" or (x, y) not in eye_coords:
                        im.putpixel((x, y), (244, 242, 248, a))

# -------------------------------------------------------------------------
# EXPORT PIECES & METADATA (PNG transparente con bounding box mínimo)
# -------------------------------------------------------------------------
pivote_escudo_canvas = [36, 22]       # Hombro/agarre izquierdo frontal
pivote_hombro_canvas = [16, 17]       # Hombro derecho (arma/golpe)
pivote_cadera_del_canvas = [19, 35]   # Cadera delantera (rotación pierna_delantera)
pivote_cadera_tras_canvas = [30, 35]  # Cadera trasera (rotación pierna_trasera)

metadata_pieces = {}
cropped_pieces = {}

for name, im in pieces_raw.items():
    bbox = im.getbbox()
    if not bbox:
        print(f"Error: {name} is empty!")
        continue
    
    min_x, min_y, max_x_ex, max_y_ex = bbox
    max_x = max_x_ex - 1
    max_y = max_y_ex - 1
    w = max_x - min_x + 1
    h = max_y - min_y + 1
    
    cropped = im.crop(bbox)
    cropped_pieces[name] = cropped
    offset = [min_x, min_y]
    
    piece_path = os.path.join(OUT_DIR, name)
    cropped.save(piece_path)
    shutil.copy2(piece_path, os.path.join(SPRITES_DIR, name))
    
    rel_escudo = [pivote_escudo_canvas[0] - offset[0], pivote_escudo_canvas[1] - offset[1]]
    rel_arma = [pivote_hombro_canvas[0] - offset[0], pivote_hombro_canvas[1] - offset[1]]
    
    metadata_pieces[name] = {
        "bbox": [min_x, min_y, max_x, max_y],
        "size": [w, h],
        "offset": offset,
        "anclaje_relativo_escudo": rel_escudo if "escudo" in name or "cuerpo" in name else None,
        "anclaje_relativo_arma": rel_arma if "brazo" in name or "cuerpo" in name else None
    }
    
    if name == "pierna_delantera.png":
        metadata_pieces[name]["pivote_superior"] = [3, 1]
        metadata_pieces[name]["pivote_cadera_canvas"] = pivote_cadera_del_canvas
    elif name == "pierna_trasera.png":
        metadata_pieces[name]["pivote_superior"] = [3, 1]
        metadata_pieces[name]["pivote_cadera_canvas"] = pivote_cadera_tras_canvas

# Aliases de compatibilidad para pierna_der y pierna_izq
shutil.copy2(os.path.join(OUT_DIR, "pierna_delantera.png"), os.path.join(OUT_DIR, "pierna_der.png"))
shutil.copy2(os.path.join(OUT_DIR, "pierna_trasera.png"), os.path.join(OUT_DIR, "pierna_izq.png"))
shutil.copy2(os.path.join(OUT_DIR, "pierna_delantera.png"), os.path.join(SPRITES_DIR, "pierna_der.png"))
shutil.copy2(os.path.join(OUT_DIR, "pierna_trasera.png"), os.path.join(SPRITES_DIR, "pierna_izq.png"))

metadata_pieces["pierna_der.png"] = dict(metadata_pieces["pierna_delantera.png"])
metadata_pieces["pierna_izq.png"] = dict(metadata_pieces["pierna_trasera.png"])

metadata_full = {
    "canvas_size": [48, 48],
    "pivote_escudo": pivote_escudo_canvas,
    "pivote_hombro_golpe": pivote_hombro_canvas,
    "pivote_arma": pivote_hombro_canvas,
    "pivote_cadera_delantera": pivote_cadera_del_canvas,
    "pivote_cadera_trasera": pivote_cadera_tras_canvas,
    "pivote_cadera_der": pivote_cadera_del_canvas,
    "pivote_cadera_izq": pivote_cadera_tras_canvas,
    "descripcion": "Set modular de piezas de Phagos en pixel art nativo 48x48. Paleta saneada: masa celular morada/vino oscura, armadura metálica plateada/grisácea, ojos circulares en blanco puro (#FFFFFF), broquel metálico gris con gema central roja rubí (sin azul). Extremidades inferiores articuladas (pierna_delantera, pierna_trasera) con remate esférico superior para rotar bajo la cuenca de cuerpo_cadera.",
    "piezas": metadata_pieces
}

json_path = os.path.join(OUT_DIR, "piezas_phagos_metadata.json")
with open(json_path, "w", encoding="utf-8") as f:
    json.dump(metadata_full, f, indent=2, ensure_ascii=False)
shutil.copy2(json_path, os.path.join(SPRITES_DIR, "piezas_phagos_metadata.json"))

# -------------------------------------------------------------------------
# ASSEMBLY VERIFICATION (test_montaje_phagos.png)
# -------------------------------------------------------------------------
def assemble_idle():
    im = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    # Capa 0: Pierna trasera en cadera trasera
    im.alpha_composite(cropped_pieces["pierna_trasera.png"], tuple(metadata_pieces["pierna_trasera.png"]["offset"]))
    # Capa 1: Pierna delantera en cadera delantera
    im.alpha_composite(cropped_pieces["pierna_delantera.png"], tuple(metadata_pieces["pierna_delantera.png"]["offset"]))
    # Capa 2: Torso cadera (cubre cuencas superiores de las patas)
    im.alpha_composite(cropped_pieces["cuerpo_cadera.png"], tuple(metadata_pieces["cuerpo_cadera.png"]["offset"]))
    # Capa 3: Brazo derecho en reposo
    im.alpha_composite(cropped_pieces["brazo_derecho_idle.png"], tuple(metadata_pieces["brazo_derecho_idle.png"]["offset"]))
    # Capa 4: Cabeza y armadura superior
    im.alpha_composite(cropped_pieces["cabeza_armadura.png"], tuple(metadata_pieces["cabeza_armadura.png"]["offset"]))
    # Capa 5: Broquel metálico con gema roja
    im.alpha_composite(cropped_pieces["escudo_bio.png"], tuple(metadata_pieces["escudo_bio.png"]["offset"]))
    return im

def assemble_attack():
    im = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    # Capa 0: Torso masivo en guardia de combate (lunge stance)
    im.alpha_composite(cropped_pieces["cuerpo_ataque.png"], tuple(metadata_pieces["cuerpo_ataque.png"]["offset"]))
    # Capa 1: Brazo derecho cargado con guantelete cerrado para golpe
    im.alpha_composite(cropped_pieces["brazo_derecho_golpe.png"], tuple(metadata_pieces["brazo_derecho_golpe.png"]["offset"]))
    # Capa 2: Cabeza adelantada en inclinación de ataque (offset [20, 7])
    im.alpha_composite(cropped_pieces["cabeza_armadura.png"], (20, 7))
    # Capa 3: Broquel metálico con gema roja en guardia
    im.alpha_composite(cropped_pieces["escudo_bio.png"], tuple(metadata_pieces["escudo_bio.png"]["offset"]))
    return im

def assemble_articulated_step():
    im = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    # Pierna trasera rotada/retrasada ligeramente (paso hacia atrás)
    p_tras_rotated = cropped_pieces["pierna_trasera.png"].rotate(14, resample=Image.Resampling.NEAREST, expand=False)
    im.alpha_composite(p_tras_rotated, (metadata_pieces["pierna_trasera.png"]["offset"][0] + 1, metadata_pieces["pierna_trasera.png"]["offset"][1]))
    
    # Pierna delantera rotada hacia adelante (paso hacia adelante)
    p_del_rotated = cropped_pieces["pierna_delantera.png"].rotate(-14, resample=Image.Resampling.NEAREST, expand=False)
    im.alpha_composite(p_del_rotated, (metadata_pieces["pierna_delantera.png"]["offset"][0] - 1, metadata_pieces["pierna_delantera.png"]["offset"][1]))
    
    # Torso cadera con cuencas ocultando las uniones
    im.alpha_composite(cropped_pieces["cuerpo_cadera.png"], tuple(metadata_pieces["cuerpo_cadera.png"]["offset"]))
    # Brazo derecho oscilando
    im.alpha_composite(cropped_pieces["brazo_derecho_idle.png"], tuple(metadata_pieces["brazo_derecho_idle.png"]["offset"]))
    # Cabeza
    im.alpha_composite(cropped_pieces["cabeza_armadura.png"], tuple(metadata_pieces["cabeza_armadura.png"]["offset"]))
    # Broquel
    im.alpha_composite(cropped_pieces["escudo_bio.png"], tuple(metadata_pieces["escudo_bio.png"]["offset"]))
    return im

asm_idle = assemble_idle()
asm_atk = assemble_attack()
asm_step = assemble_articulated_step()

# Triptych 48x48 x 3 with 4px separation
triptych = Image.new("RGBA", (48 * 3 + 8, 48), (0, 0, 0, 0))
triptych.paste(asm_idle, (0, 0), asm_idle)
triptych.paste(asm_atk, (48 + 4, 0), asm_atk)
triptych.paste(asm_step, ((48 + 4) * 2, 0), asm_step)

# Save test montages
triptych.save(os.path.join(OUT_DIR, "test_montaje_phagos.png"))
triptych.save("Assets/Heroes/Phagos/test_montaje_phagos.png")
shutil.copy2(os.path.join(OUT_DIR, "test_montaje_phagos.png"), "test_montaje_phagos.png")
shutil.copy2(os.path.join(OUT_DIR, "test_montaje_phagos.png"), os.path.join(SPRITES_DIR, "test_montaje_phagos.png"))

# 8x preview
triptych_8x = triptych.resize(((48 * 3 + 8) * 8, 48 * 8), Image.Resampling.NEAREST)
preview_path = os.path.join(OUT_DIR, "test_montaje_phagos_preview_8x.png")
triptych_8x.save(preview_path)
shutil.copy2(preview_path, os.path.join(SPRITES_DIR, "test_montaje_phagos_preview_8x.png"))

asm_idle.save(os.path.join(OUT_DIR, "test_montaje_idle.png"))
asm_atk.save(os.path.join(OUT_DIR, "test_montaje_ataque.png"))
asm_step.save(os.path.join(OUT_DIR, "test_montaje_modular.png"))

print("Successfully generated all pieces, metadata, and assembly tests!")
