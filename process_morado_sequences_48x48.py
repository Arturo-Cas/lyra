import os
import glob
from PIL import Image

# =============================================================================
# BATCH CONVERTER: REFERENCIAS A PIXEL ART 48x48
# Procesa las carpetas solicitadas:
# - Lyra desatada morado Idle
# - Lyra desatada morado correr
# =============================================================================

BASE_REF_DIR = "Assets/Heroes/LyraChibi/Referencias"
BASE_OUT_DIR = "Assets/Heroes/LyraChibi/Secuencias_48x48"
OPTIONAL_MIRROR_DIR = "sprites/Heroes/LyraChibi/Secuencias_48x48"

TARGET_FOLDERS = [
    "Lyra desatada morado Idle",
    "Lyra desatada morado correr",
]

def is_background_color(r, g, b):
    """Detecta fondo blanco puro o artefactos claros de compresión del lienzo original."""
    if min(r, g, b) >= 210:
        return True
    if min(r, g, b) >= 185 and (max(r, g, b) - min(r, g, b) < 18):
        return True
    return False

def is_bright_light(r, g, b):
    """Detecta blancos, tonos casi blancos y grises claros."""
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    if lum > 190:
        return True
    if r > 185 and g > 185 and b > 185:
        return True
    return False

def process_frame(img_path):
    im_raw = Image.open(img_path).convert("RGBA")
    w, h = im_raw.size

    # 1. Detectar bounding box ajustado de la figura del personaje
    pts = [
        (x, y)
        for y in range(0, h, 2)
        for x in range(0, w, 2)
        if not is_background_color(*im_raw.getpixel((x, y))[:3])
    ]
    if not pts:
        min_x, max_x, min_y, max_y = 0, w - 1, 0, h - 1
    else:
        min_x = min(p[0] for p in pts)
        max_x = max(p[0] for p in pts)
        min_y = min(p[1] for p in pts)
        max_y = max(p[1] for p in pts)

    cw = max_x - min_x + 1
    ch = max_y - min_y + 1

    # 2. Escalar y centrar a lienzo exacto de 48x48 con remuestreo de Vecino Más Cercano (Nearest Neighbor)
    target_h = 42
    scale = target_h / ch
    target_w = max(1, int(round(cw * scale)))
    if target_w > 46:
        scale = 46 / cw
        target_w = 46
        target_h = max(1, int(round(ch * scale)))

    crop = im_raw.crop((min_x, min_y, max_x + 1, max_y + 1))
    scaled = crop.resize((target_w, target_h), Image.Resampling.NEAREST)

    canvas = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    offset_x = (48 - target_w) // 2
    offset_y = (48 - target_h) // 2
    canvas.paste(scaled, (offset_x, offset_y))

    pix = canvas.load()

    # 3. Limpiar fondo residual a transparencia total (0, 0, 0, 0)
    for y in range(48):
        for x in range(48):
            r, g, b, a = pix[x, y]
            if is_background_color(r, g, b):
                # Preservar zona interna del rostro para los ojos
                if not (20 <= x <= 35 and 15 <= y <= 21):
                    pix[x, y] = (0, 0, 0, 0)

    # 4. Excepción Estricta de los Ojos:
    # Identificar píxeles brillantes en la zona de sombra de la capucha / rostro
    eye_pixels = set()
    for y in range(15, 22):
        for x in range(20, 36):
            r, g, b, a = pix[x, y]
            if a > 0 and is_bright_light(r, g, b):
                eye_pixels.add((x, y))

    # 5. Purga rigurosa de blancos y grises claros fuera de los ojos
    for _ in range(2):
        for y in range(48):
            for x in range(48):
                if (x, y) in eye_pixels:
                    # Ojos preservados estrictamente en #FFFFFF puro (255, 255, 255, 255)
                    pix[x, y] = (255, 255, 255, 255)
                    continue

                r, g, b, a = pix[x, y]
                if a > 0 and is_bright_light(r, g, b):
                    # Borde / halo exterior: Si colinda con transparencia o límite del lienzo
                    is_border = any(
                        x + dx < 0 or x + dx >= 48 or y + dy < 0 or y + dy >= 48 or pix[x + dx, y + dy][3] == 0
                        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]
                    )
                    if is_border:
                        pix[x, y] = (0, 0, 0, 0)
                    else:
                        # Silueta interna / Ropa: sustituir por el tono circundante no brillante
                        valid_neighbors = []
                        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)]:
                            nx, ny = x + dx, y + dy
                            if 0 <= nx < 48 and 0 <= ny < 48 and pix[nx, ny][3] > 0 and (nx, ny) not in eye_pixels:
                                nr, ng, nb, _ = pix[nx, ny]
                                if not is_bright_light(nr, ng, nb):
                                    valid_neighbors.append((nr, ng, nb))

                        if valid_neighbors:
                            pix[x, y] = (valid_neighbors[0][0], valid_neighbors[0][1], valid_neighbors[0][2], 255)
                        else:
                            # Tono morado medio del cuerpo gelatinoso
                            pix[x, y] = (80, 45, 95, 255)

    return canvas, len(eye_pixels)

def main():
    print("=== INICIANDO PROCESAMIENTO POR LOTES: MORADO IDLE Y MORADO CORRER ===")
    os.makedirs(BASE_OUT_DIR, exist_ok=True)

    summary_results = []

    for folder_name in TARGET_FOLDERS:
        src_folder = os.path.join(BASE_REF_DIR, folder_name)
        out_folder = os.path.join(BASE_OUT_DIR, folder_name)
        os.makedirs(out_folder, exist_ok=True)

        if not os.path.exists(src_folder):
            print(f"[ERROR] No existe la carpeta de entrada: {src_folder}")
            continue

        png_candidates = sorted([
            os.path.join(src_folder, f)
            for f in os.listdir(src_folder)
            if f.lower().endswith(".png") and not f.startswith("spritesheet")
        ])

        if not png_candidates:
            print(f"[ADVERTENCIA] No hay archivos PNG en {src_folder}")
            continue

        processed_images = []
        total_eyes = 0

        for idx, frame_path in enumerate(png_candidates, start=1):
            canvas, eyes_count = process_frame(frame_path)
            total_eyes += eyes_count

            seq_filename = f"frame_{idx:03d}.png"
            seq_path = os.path.join(out_folder, seq_filename)
            canvas.save(seq_path, format="PNG")
            processed_images.append(canvas)

        count = len(processed_images)
        spritesheet = Image.new("RGBA", (48 * count, 48), (0, 0, 0, 0))
        for idx, img in enumerate(processed_images):
            spritesheet.paste(img, (idx * 48, 0))

        spritesheet_path = os.path.join(out_folder, "spritesheet.png")
        spritesheet.save(spritesheet_path, format="PNG")

        if os.path.exists("sprites/Heroes/LyraChibi/Secuencias_48x48"):
            mirror_folder = os.path.join(OPTIONAL_MIRROR_DIR, folder_name)
            os.makedirs(mirror_folder, exist_ok=True)
            for idx, img in enumerate(processed_images, start=1):
                img.save(os.path.join(mirror_folder, f"frame_{idx:03d}.png"), format="PNG")
            spritesheet.save(os.path.join(mirror_folder, "spritesheet.png"), format="PNG")

        summary_results.append({
            "folder": folder_name,
            "frames": count,
            "out_folder": out_folder,
            "spritesheet_size": (48 * count, 48),
            "eyes_count": total_eyes
        })
        print(f"[OK] {folder_name}: {count} fotogramas procesados y spritesheet.png ({48*count}x48) generado.")

    print("\n=== RESUMEN DETALLADO ===")
    for res in summary_results:
        print(f"Carpeta: {res['folder']}")
        print(f"  - Total fotogramas: {res['frames']}")
        print(f"  - Spritesheet: {res['spritesheet_size'][0]}x{res['spritesheet_size'][1]} px")
        print(f"  - Destino: {res['out_folder']}")
    print("\n¡Ejecución completada!")

if __name__ == "__main__":
    main()

