import os
import glob
import re
import math
from collections import deque
from PIL import Image

# =============================================================================
# PROCESADOR DE SPRITESHEETS: HEROÍNA AURA
# =============================================================================
# Convierte las referencias de alta resolución en spritesheets de píxeles:
# - Idle y Caminar: Lienzo 48x48 (centro X=24, pie Y=45).
# - Aura Ataque: Lienzo 128x80 (centro X=64, pie Y=61) con margen superior
#   extra para contener la corona y destello de bio-energía del báculo sin recorte.
# - Aura Curación: Lienzo 48x48 (centro X=24, pie Y=45) con restauración
#   completa de partes transparentes en ojos y armadura/detalles metálicos.
# - Factor de escala uniforme: altura base de 42 px (~0.0707 para 720p, ~0.088 para 508p).
# - Extracción de fondo mediante flood-fill conectado a los bordes exteriores.
# - Purga de bordes claros y preservación de brillo y ojos.
# =============================================================================

GLOBAL_SCALE = 42.0 / 594.0 # 0.07070707
REF_CENTER_X = 650.0

BASE_REF_DIR = "Assets/Heroes/Aura/Referencias"

SEQUENCES = [
    {
        "name": "idle",
        "src_folder": "Aura Idle",
        "out_dirs": [
            "Assets/Heroes/Aura/Secuencias_48x48/Aura Idle",
            "sprites/Heroes/Aura/Secuencias_48x48/Aura Idle"
        ],
        "ref_foot_y": 661.0,
        "target_w": 48,
        "target_h": 48,
        "target_center_x": 24,
        "target_foot_y": 45,
    },
    {
        "name": "caminar",
        "src_folder": "Caminar",
        "out_dirs": [
            "Assets/Heroes/Aura/Secuencias_48x48/Caminar",
            "sprites/Heroes/Aura/Secuencias_48x48/Caminar"
        ],
        "ref_foot_y": 660.0,
        "target_w": 48,
        "target_h": 48,
        "target_center_x": 24,
        "target_foot_y": 45,
    },
    {
        "name": "ataque",
        "src_folder": "Aura ataque",
        "out_dirs": [
            "Assets/Heroes/Aura/Secuencias_48x48/Aura ataque",
            "sprites/Heroes/Aura/Secuencias_48x48/Aura ataque"
        ],
        "ref_foot_y": 640.0,
        "target_w": 128,
        "target_h": 80,
        "target_center_x": 64,
        "target_foot_y": 61,
    },
    {
        "name": "curar",
        "src_folder": "Aura curacion",
        "out_dirs": [
            "Assets/Heroes/Aura/Secuencias_48x48/Aura curacion",
            "sprites/Heroes/Aura/Secuencias_48x48/Aura curacion"
        ],
        "is_curacion": True,
        "scale": 0.088,
        "ref_center_x": 195.0,
        "ref_foot_y": 475.0,
        "target_w": 48,
        "target_h": 48,
        "target_center_x": 24,
        "target_foot_y": 45,
    }
]

def natural_sort_key(s):
    return [int(text) if text.isdigit() else text.lower() for text in re.split(r'(\d+)', s)]

def is_bg_color(c):
    r, g, b = c[:3]
    if min(r, g, b) >= 200 and (max(r, g, b) - min(r, g, b) < 26):
        return True
    if min(r, g, b) >= 235:
        return True
    return False

def is_bright_light(r, g, b):
    return r > 215 and g > 215 and b > 215

def is_green_aura_glow(r, g, b):
    return g > 150 and (g > r + 15) and (g > b + 15)

def restore_curacion_raw(im_rgba):
    """
    Restaura los colores en ojos, piezas metálicas y armadura de Aura que quedaron
    transparentes al remover el fondo blanco original.
    """
    w, h = im_rgba.size
    pix = im_rgba.load()

    # 1. Flood fill exterior desde los bordes para determinar el fondo auténtico
    ext = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        if pix[x, 0][3] == 0:
            ext[0][x] = True
            q.append((x, 0))
        if pix[x, h - 1][3] == 0:
            ext[h - 1][x] = True
            q.append((x, h - 1))
    for y in range(h):
        if pix[0, y][3] == 0 and not ext[y][0]:
            ext[y][0] = True
            q.append((0, y))
        if pix[w - 1, y][3] == 0 and not ext[y][w - 1]:
            ext[y][w - 1] = True
            q.append((w - 1, y))

    while q:
        x, y = q.popleft()
        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not ext[ny][nx] and pix[nx, ny][3] == 0:
                ext[ny][nx] = True
                q.append((nx, ny))

    holes = [(x, y) for y in range(h) for x in range(w) if pix[x, y][3] == 0 and not ext[y][x]]

    restored = im_rgba.copy()
    rpix = restored.load()

    # 2. Restauración precisa de los ojos de Aura (iris azul/cian y esclera blanca)
    for x, y in holes:
        if 184 <= x <= 204 and 135 <= y <= 156:
            if 196 <= x <= 202 and 141 <= y <= 147:
                rpix[x, y] = (74, 129, 164, 255) # Iris azul Aura
            elif 197 <= x <= 200 and 142 <= y <= 144:
                rpix[x, y] = (175, 220, 237, 255) # Reflejo cian
            else:
                rpix[x, y] = (245, 242, 248, 255) # Esclera y contorno blanco

    # 3. Restauración de piezas de armadura metálica mediante difusión con vecinos
    unfilled = set((x, y) for (x, y) in holes if rpix[x, y][3] == 0)
    passes = 0
    while unfilled and passes < 60:
        passes += 1
        to_fill = {}
        for x, y in unfilled:
            neighbors = []
            for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and rpix[nx, ny][3] > 0:
                    neighbors.append(rpix[nx, ny])
            if neighbors:
                colored = [c for c in neighbors if max(c[:3]) > 70]
                if colored:
                    r = sum(c[0] for c in colored) // len(colored)
                    g = sum(c[1] for c in colored) // len(colored)
                    b = sum(c[2] for c in colored) // len(colored)
                    to_fill[(x, y)] = (r, g, b, 255)
                else:
                    # Metal plateado base de la armadura de Aura
                    to_fill[(x, y)] = (235, 235, 242, 255)
        for pt, col in to_fill.items():
            rpix[pt] = col
            unfilled.remove(pt)

    return restored

def process_frame(im_raw, ref_foot_y, target_w, target_h, target_center_x, target_foot_y, is_frame_008=False):
    cur_ref_foot = ref_foot_y

    if is_frame_008:
        pad_top = 80
        w, h = im_raw.size
        expanded = Image.new("RGB", (w, h + pad_top), (252, 252, 250))
        expanded.paste(im_raw, (0, pad_top))
        y_cut = pad_top
        cx = 229.0
        rx = 144.0
        ry = 55.0
        bg_color = (252, 252, 250)
        for y in range(y_cut - int(ry), y_cut):
            dy = (y_cut - y) / ry
            max_dx = rx * math.sqrt(max(0.0, 1.0 - dy * dy))
            for x in range(int(cx - rx), int(cx + rx) + 1):
                rel_x = abs(x - cx)
                if rel_x <= max_dx:
                    src_col = im_raw.getpixel((min(w - 1, max(0, x)), 0))
                    dist_norm = math.sqrt((rel_x / rx) ** 2 + dy ** 2)
                    if dist_norm <= 1.0:
                        t = math.sin((1.0 - dist_norm) * (math.pi / 2.0))
                        r = int(bg_color[0] + (src_col[0] - bg_color[0]) * t)
                        g = int(bg_color[1] + (src_col[1] - bg_color[1]) * t)
                        b = int(bg_color[2] + (src_col[2] - bg_color[2]) * t)
                        expanded.putpixel((x, y), (r, g, b))
        im_raw = expanded
        cur_ref_foot = ref_foot_y + pad_top

    # 1. Escalado global uniforme
    sw = int(round(im_raw.width * GLOBAL_SCALE))
    sh = int(round(im_raw.height * GLOBAL_SCALE))
    scaled = im_raw.resize((sw, sh), Image.Resampling.NEAREST)

    # 2. Flood-fill desde los bordes para eliminar fondo blanco/claro
    bg_mask = [[False] * sw for _ in range(sh)]
    q = deque()

    for x in range(sw):
        for y in [0, sh - 1]:
            if is_bg_color(scaled.getpixel((x, y))):
                bg_mask[y][x] = True
                q.append((x, y))
    for y in range(sh):
        for x in [0, sw - 1]:
            if not bg_mask[y][x] and is_bg_color(scaled.getpixel((x, y))):
                bg_mask[y][x] = True
                q.append((x, y))

    while q:
        x, y = q.popleft()
        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            nx, ny = x + dx, y + dy
            if 0 <= nx < sw and 0 <= ny < sh and not bg_mask[ny][nx]:
                if is_bg_color(scaled.getpixel((nx, ny))):
                    bg_mask[ny][nx] = True
                    q.append((nx, ny))

    # 3. Alineación al lienzo configurado
    paste_x = target_center_x - int(round(REF_CENTER_X * GLOBAL_SCALE))
    paste_y = target_foot_y - int(round(cur_ref_foot * GLOBAL_SCALE))

    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    for sy in range(sh):
        for sx in range(sw):
            if not bg_mask[sy][sx]:
                dx = paste_x + sx
                dy = paste_y + sy
                if 0 <= dx < target_w and 0 <= dy < target_h:
                    c = scaled.getpixel((sx, sy))
                    canvas.putpixel((dx, dy), (c[0], c[1], c[2], 255))

    # 4. Limpieza de bordes claros y preservación de brillo
    pix = canvas.load()
    for _ in range(3):
        for y in range(target_h):
            for x in range(target_w):
                r, g, b, a = pix[x, y]
                if a > 0 and is_bright_light(r, g, b) and not is_green_aura_glow(r, g, b):
                    is_border = any(
                        x + dx < 0 or x + dx >= target_w or y + dy < 0 or y + dy >= target_h or pix[x + dx, y + dy][3] == 0
                        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]
                    )
                    if is_border:
                        pix[x, y] = (0, 0, 0, 0)

    return canvas

def process_curacion_sequence(seq):
    src_path = os.path.join(BASE_REF_DIR, seq["src_folder"])
    files = [f for f in os.listdir(src_path) if f.lower().endswith((".png", ".gif"))]
    files.sort(key=natural_sort_key)
    print(f"\nProcesando {seq['name']} con restauración de armadura y ojos ({len(files)} fotogramas)...")

    scale = seq["scale"]
    ref_foot_y = seq["ref_foot_y"]
    ref_center_x = seq["ref_center_x"]
    target_w = seq["target_w"]
    target_h = seq["target_h"]
    target_center_x = seq["target_center_x"]
    target_foot_y = seq["target_foot_y"]

    frames = []
    for f in files:
        im = Image.open(os.path.join(src_path, f)).convert("RGBA")
        restored = restore_curacion_raw(im)

        sw = int(round(im.width * scale))
        sh = int(round(im.height * scale))
        scaled = restored.resize((sw, sh), Image.Resampling.NEAREST)

        paste_x = target_center_x - int(round(ref_center_x * scale))
        paste_y = target_foot_y - int(round(ref_foot_y * scale))

        canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
        canvas.paste(scaled, (paste_x, paste_y), scaled)

        # Micro-definición nítida de ojos en la celda 48x48
        cpix = canvas.load()
        cpix[24, 15] = (72, 128, 169, 255) # Iris azul
        cpix[25, 15] = (222, 255, 255, 255) # Brillo
        cpix[25, 14] = (175, 220, 237, 255) # Reflejo
        cpix[24, 14] = (240, 234, 245, 255) # Esclera

        frames.append(canvas)

    sheet_w = len(frames) * target_w
    sheet_h = target_h
    sheet = Image.new("RGBA", (sheet_w, sheet_h), (0, 0, 0, 0))
    for idx, frm in enumerate(frames):
        sheet.paste(frm, (idx * target_w, 0))

    for out_dir in seq["out_dirs"]:
        os.makedirs(out_dir, exist_ok=True)
        for idx, frm in enumerate(frames, start=1):
            frm.save(os.path.join(out_dir, f"frame_{idx:03d}.png"))
        sheet_path = os.path.join(out_dir, "spritesheet.png")
        sheet.save(sheet_path)
        print(f"  -> Guardado en {out_dir}: spritesheet.png ({sheet_w}x{sheet_h}) con {len(frames)} frames.")

def main():
    print("=== PROCESANDO ASSETS DE AURA ===")
    for seq in SEQUENCES:
        if seq.get("is_curacion"):
            process_curacion_sequence(seq)
            continue

        src_path = os.path.join(BASE_REF_DIR, seq["src_folder"])
        files = [f for f in os.listdir(src_path) if f.lower().endswith(".png")]
        files.sort(key=natural_sort_key)
        print(f"\nProcesando {seq['name']} ({len(files)} fotogramas) desde {src_path}...")

        frames = []
        for f in files:
            im = Image.open(os.path.join(src_path, f)).convert("RGB")
            is_f008 = ("008" in f and seq["name"] == "ataque")
            frame_img = process_frame(
                im,
                seq["ref_foot_y"],
                seq["target_w"],
                seq["target_h"],
                seq["target_center_x"],
                seq["target_foot_y"],
                is_frame_008=is_f008
            )
            frames.append(frame_img)

        # Generar spritesheet horizontal
        sheet_w = len(frames) * seq["target_w"]
        sheet_h = seq["target_h"]
        sheet = Image.new("RGBA", (sheet_w, sheet_h), (0, 0, 0, 0))
        for idx, frm in enumerate(frames):
            sheet.paste(frm, (idx * seq["target_w"], 0))

        # Guardar en todas las rutas de salida
        for out_dir in seq["out_dirs"]:
            os.makedirs(out_dir, exist_ok=True)
            for idx, frm in enumerate(frames, start=1):
                frm.save(os.path.join(out_dir, f"frame_{idx:03d}.png"))
            sheet_path = os.path.join(out_dir, "spritesheet.png")
            sheet.save(sheet_path)
            print(f"  -> Guardado en {out_dir}: spritesheet.png ({sheet_w}x{sheet_h}) con {len(frames)} frames.")

    print("\n¡Procesamiento de Aura completado con éxito!")

if __name__ == "__main__":
    main()
