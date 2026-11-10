import os
import glob
from collections import deque
from PIL import Image

# =============================================================================
# NORMALIZADOR Y CONVERTIDOR DE SPRITES: LYRA DESATADA (ARCO Y DAGA) 48x48
# =============================================================================
# 1. Escala global uniforme (Nearest Neighbor) calculada sobre la pose de referencia
#    (42 px de altura para 515 px de personaje base = factor 0.0815534).
# 2. Pivote fijo: Base de los pies fija en Y=45 (margen inferior de 2-3 px)
#    y centro horizontal fijado en X=24.
# 3. Purga selectiva de tonos claros/blancos/grises (R>190, G>190, B>190):
#    - Excepción: Ojos brillantes en el rostro (#FFFFFF preservados).
#    - En bordes/contornos o en contacto con transparencia: transparencia total (0,0,0,0).
#    - En interior del cuerpo/armas: reemplazo por tono adyacente o color base sin huecos.
# 4. Sobrescritura de frame_*.png y reconstrucción de spritesheet.png horizontal
#    tanto en Assets/ como en sprites/ para compatibilidad total con Godot.
# =============================================================================

GLOBAL_SCALE = 42.0 / 515.0  # ~0.08155339805825243
TARGET_FOOT_Y = 45          # Deja 2 píxeles de margen inferior (y=46, 47)
TARGET_CENTER_X = 24        # Centro horizontal exacto del lienzo 48x48

BASE_REF_DIR = "Assets/Heroes/LyraChibi/Referencias"

# Carpetas y configuraciones de secuencia
SEQUENCES = [
    {
        "src_folder": "Lyra desatada morada daga",
        "target_subdirs": [
            "Assets/Heroes/LyraChibi/Secuencias_48x48/Lyra desatada morada daga",
            "sprites/Heroes/LyraChibi/Secuencias_48x48/Lyra desatada morada daga",
            "sprites/Heroes/LyraChibi/Lyra desatada morado daga",
        ],
        "ref_center_x": 577.0,
        "ref_foot_y": 616.0,
        "eye_search_box": (26, 32, 19, 25), # (min_x, max_x, min_y, max_y) en lienzo 48x48
    },
    {
        "src_folder": "Lyta desatada morada arco",
        "target_subdirs": [
            "Assets/Heroes/LyraChibi/Secuencias_48x48/Lyta desatada morada arco",
            "sprites/Heroes/LyraChibi/Secuencias_48x48/Lyta desatada morada arco",
            "sprites/Heroes/LyraChibi/Lyra desatada morado arco",
        ],
        "ref_center_x": 554.0,
        "ref_foot_y": 648.0,
        "eye_search_box": (25, 32, 14, 22),
    },
]

def is_bg_pixel(c):
    """Detecta fondo claro original y artefactos de compresión del lienzo exterior."""
    r, g, b = c[:3]
    if min(r, g, b) >= 200:
        return True
    if min(r, g, b) >= 175 and (max(r, g, b) - min(r, g, b) < 18):
        return True
    return False

def is_bright_light(r, g, b):
    """Umbral de purga: R > 190 and G > 190 and B > 190."""
    return r > 190 and g > 190 and b > 190

def process_frame(im_raw, ref_center_x, ref_foot_y, eye_search_box):
    """Procesa un fotograma aplicando escala uniforme, pivote fijo y purga de blancos."""
    # 1. Escalado global uniforme con interpolación Nearest Neighbor
    sw = int(round(im_raw.width * GLOBAL_SCALE))
    sh = int(round(im_raw.height * GLOBAL_SCALE))
    scaled = im_raw.resize((sw, sh), Image.Resampling.NEAREST)

    # 2. Detección precisa de fondo conectado a los bordes exteriores (flood-fill)
    bg_mask = [[False] * sw for _ in range(sh)]
    q = deque()
    for x in range(sw):
        for y in [0, sh - 1]:
            if is_bg_pixel(scaled.getpixel((x, y))):
                bg_mask[y][x] = True
                q.append((x, y))
    for y in range(sh):
        for x in [0, sw - 1]:
            if not bg_mask[y][x] and is_bg_pixel(scaled.getpixel((x, y))):
                bg_mask[y][x] = True
                q.append((x, y))

    while q:
        x, y = q.popleft()
        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            nx, ny = x + dx, y + dy
            if 0 <= nx < sw and 0 <= ny < sh and not bg_mask[ny][nx]:
                if is_bg_pixel(scaled.getpixel((nx, ny))):
                    bg_mask[ny][nx] = True
                    q.append((nx, ny))

    # 3. Alineación por suelo y pivote fijo en lienzo 48x48
    paste_x = TARGET_CENTER_X - int(round(ref_center_x * GLOBAL_SCALE))
    paste_y = TARGET_FOOT_Y - int(round(ref_foot_y * GLOBAL_SCALE))

    canvas = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    pix = canvas.load()
    for cy in range(48):
        for cx in range(48):
            sx = cx - paste_x
            sy = cy - paste_y
            if 0 <= sx < sw and 0 <= sy < sh and not bg_mask[sy][sx]:
                pix[cx, cy] = (*scaled.getpixel((sx, sy))[:3], 255)

    # 4. Excepción de los Ojos:
    # Identificar píxeles blancos en la zona del rostro/capucha protegida
    eye_pixels = set()
    min_ex, max_ex, min_ey, max_ey = eye_search_box
    for cy in range(min_ey, max_ey + 1):
        for cx in range(min_ex, max_ex + 1):
            if 0 <= cx < 48 and 0 <= cy < 48 and pix[cx, cy][3] > 0:
                r, g, b = pix[cx, cy][:3]
                if min(r, g, b) > 220:
                    # Debe tener proximidad con la capucha oscura o sombra facial
                    has_dark = any(
                        0 <= cx + dx < 48 and 0 <= cy + dy < 48 and pix[cx + dx, cy + dy][3] > 0
                        and max(pix[cx + dx, cy + dy][:3]) < 70
                        for dx in [-2, -1, 0, 1, 2] for dy in [-2, -1, 0, 1, 2]
                    )
                    if has_dark:
                        eye_pixels.add((cx, cy))

    # 5. Purga de Blancos y Grises Residuales (R > 190, G > 190, B > 190)
    for _ in range(8):
        modified = False
        for y in range(48):
            for x in range(48):
                if (x, y) in eye_pixels:
                    pix[x, y] = (255, 255, 255, 255)
                    continue

                r, g, b, a = pix[x, y]
                if a > 0 and is_bright_light(r, g, b):
                    # Comprobar si toca la transparencia o el contorno exterior
                    is_border = any(
                        x + dx < 0 or x + dx >= 48 or y + dy < 0 or y + dy >= 48 or pix[x + dx, y + dy][3] == 0
                        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]
                    )

                    if is_border:
                        # Convertir a transparencia total
                        pix[x, y] = (0, 0, 0, 0)
                        modified = True
                    else:
                        # En el interior: reemplazar por el color adyacente más cercano no brillante
                        valid_neighbors = []
                        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)]:
                            nx, ny = x + dx, y + dy
                            if 0 <= nx < 48 and 0 <= ny < 48:
                                na = pix[nx, ny][3]
                                nr, ng, nb = pix[nx, ny][:3]
                                if na > 0 and (nx, ny) not in eye_pixels and not is_bright_light(nr, ng, nb):
                                    valid_neighbors.append((nr, ng, nb))

                        if valid_neighbors:
                            pix[x, y] = (*valid_neighbors[0], 255)
                        else:
                            # Color base morado oscuro de biomasa
                            pix[x, y] = (80, 45, 95, 255)
                        modified = True
        if not modified:
            break

    # Asegurar ojos limpios en blanco puro #FFFFFF
    for (ex, ey) in eye_pixels:
        pix[ex, ey] = (255, 255, 255, 255)

    return canvas, len(eye_pixels)

def run_conversion():
    print("=============================================================================")
    print("INICIANDO NORMALIZACIÓN Y CORRECCIÓN DE SPRITES (LYRA DESATADA ARCO Y DAGA)")
    print(f"Escala Global Uniforme: {GLOBAL_SCALE:.6f} | Pivote X={TARGET_CENTER_X}, Y={TARGET_FOOT_Y}")
    print("=============================================================================")

    for seq in SEQUENCES:
        src_dir = os.path.join(BASE_REF_DIR, seq["src_folder"])
        if not os.path.exists(src_dir):
            print(f"[ERROR] No se encuentra la carpeta origen: {src_dir}")
            continue

        raw_candidates = sorted([
            os.path.join(src_dir, f)
            for f in os.listdir(src_dir)
            if f.lower().endswith(".png") and not f.endswith(".import") and not f.startswith("spritesheet")
        ])

        if not raw_candidates:
            print(f"[ADVERTENCIA] No hay fotogramas PNG en {src_dir}")
            continue

        print(f"\n-> Procesando: '{seq['src_folder']}' ({len(raw_candidates)} fotogramas)...")

        processed_canvases = []
        total_eyes_detected = 0

        for idx, fpath in enumerate(raw_candidates, start=1):
            im_raw = Image.open(fpath).convert("RGB")
            canvas, eye_count = process_frame(
                im_raw,
                seq["ref_center_x"],
                seq["ref_foot_y"],
                seq["eye_search_box"]
            )
            processed_canvases.append(canvas)
            total_eyes_detected += eye_count

        count = len(processed_canvases)

        # Construcción de la tira horizontal spritesheet.png
        spritesheet = Image.new("RGBA", (48 * count, 48), (0, 0, 0, 0))
        for idx, img in enumerate(processed_canvases):
            spritesheet.paste(img, (idx * 48, 0))

        # Sobrescritura en todos los directorios destino
        for target_dir in seq["target_subdirs"]:
            os.makedirs(target_dir, exist_ok=True)

            # Sobrescribir cada frame_*.png
            for idx, img in enumerate(processed_canvases, start=1):
                fname = f"frame_{idx:03d}.png"
                out_path = os.path.join(target_dir, fname)
                img.save(out_path, format="PNG")

            # Sobrescribir spritesheet.png
            sheet_path = os.path.join(target_dir, "spritesheet.png")
            spritesheet.save(sheet_path, format="PNG")
            print(f"   [GUARDADO] {target_dir}: {count} frames y spritesheet.png ({48 * count}x48 px)")

        print(f"   ✓ Completado '{seq['src_folder']}': Total píxeles de ojos preservados: {total_eyes_detected}")

    print("\n=============================================================================")
    print("PROCESO COMPLETADO EXITOSAMENTE: TODOS LOS SPRITESHEETS Y FRAMES SOBRESCRITOS")
    print("=============================================================================")

if __name__ == "__main__":
    run_conversion()

