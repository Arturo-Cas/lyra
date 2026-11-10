import os
import glob
from PIL import Image

# =============================================================================
# BATCH CONVERTER: REFERENCIAS A PIXEL ART 48x48 DE ALTA FIDELIDAD
# =============================================================================

BASE_REF_DIR = "Assets/Heroes/LyraChibi/Referencias"
BASE_OUT_DIR = "Assets/Heroes/LyraChibi/Secuencias_48x48"
OPTIONAL_MIRROR_DIR = "sprites/Heroes/LyraChibi/Secuencias_48x48"

# Carpetas correspondientes a procesar
TARGET_FOLDERS = [
    "Lyta desatada morada arco",
    "Lyra desatada morada daga",
]

def is_background_color(r, g, b):
    """Detecta fondo blanco/gris claro o artefactos de compresión del lienzo original."""
    if min(r, g, b) >= 210:
        return True
    if min(r, g, b) >= 185 and (max(r, g, b) - min(r, g, b) < 18):
        return True
    return False

def is_bright_light(r, g, b):
    """Umbral de limpieza especificado: (R > 195 and G > 195 and B > 195)."""
    return r > 195 and g > 195 and b > 195

def process_frame(img_path):
    im_raw = Image.open(img_path).convert("RGBA")
    w, h = im_raw.size

    # 1. Detección precisa de la bounding box del personaje excluyendo el fondo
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

    # Escalado proporcional a lienzo 48x48 sin recortar extremidades ni armas
    target_h = 42
    scale = target_h / ch
    target_w = max(1, int(round(cw * scale)))
    if target_w > 46:
        scale = 46 / cw
        target_w = 46
        target_h = max(1, int(round(ch * scale)))

    crop = im_raw.crop((min_x, min_y, max_x + 1, max_y + 1))
    # Interpolación estricta de Vecino Más Cercano (Nearest Neighbor)
    scaled = crop.resize((target_w, target_h), Image.Resampling.NEAREST)

    canvas = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    offset_x = (48 - target_w) // 2
    offset_y = (48 - target_h) // 2
    canvas.paste(scaled, (offset_x, offset_y))

    # 2. Excepción de los Ojos:
    # Identificación del área del rostro/capucha oscura en la referencia original
    # y mapeo proporcional al lienzo 48x48.
    eye_canvas_pixels = set()
    for ry in range(265, 385):
        for rx in range(470, 655):
            c = im_raw.getpixel((rx, ry))
            if min(c[:3]) > 220:
                has_dark_hood = any(
                    max(im_raw.getpixel((rx + dx, ry + dy))[:3]) < 60
                    for dx in range(-25, 26, 5)
                    for dy in range(-25, 26, 5)
                    if 0 <= rx + dx < w and 0 <= ry + dy < h
                )
                if has_dark_hood:
                    cx = offset_x + int(round((rx - min_x) * scale))
                    cy = offset_y + int(round((ry - min_y) * scale))
                    if 0 <= cx < 48 and 0 <= cy < 48:
                        eye_canvas_pixels.add((cx, cy))

    pix = canvas.load()

    # Limpieza inicial de fondo exterior
    for y in range(48):
        for x in range(48):
            if (x, y) not in eye_canvas_pixels:
                r, g, b, a = pix[x, y]
                if is_background_color(r, g, b):
                    pix[x, y] = (0, 0, 0, 0)

    # 3. Purga Selectiva de Píxeles Claros residuales (R > 195, G > 195, B > 195):
    # Iterar hasta que no quede ningún píxel blanco/gris residual fuera de los ojos
    max_passes = 6
    for _ in range(max_passes):
        modified = False
        for y in range(48):
            for x in range(48):
                if (x, y) in eye_canvas_pixels:
                    # Preservación absoluta del brillo de los ojos en blanco puro #FFFFFF
                    pix[x, y] = (255, 255, 255, 255)
                    continue

                r, g, b, a = pix[x, y]
                if a > 0 and is_bright_light(r, g, b):
                    # Si está en el borde exterior o en contacto con el fondo transparente:
                    is_border = any(
                        x + dx < 0 or x + dx >= 48 or y + dy < 0 or y + dy >= 48 or pix[x + dx, y + dy][3] == 0
                        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]
                    )

                    if is_border:
                        # Convertir a transparencia total (alpha = 0)
                        pix[x, y] = (0, 0, 0, 0)
                        modified = True
                    else:
                        # Si está en el interior del personaje: no borrar a transparente para evitar agujeros;
                        # reemplazar por el tono base o sombra circundante del componente.
                        valid_neighbors = []
                        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)]:
                            nx, ny = x + dx, y + dy
                            if 0 <= nx < 48 and 0 <= ny < 48:
                                na = pix[nx, ny][3]
                                nr, ng, nb = pix[nx, ny][:3]
                                if na > 0 and (nx, ny) not in eye_canvas_pixels and not is_bright_light(nr, ng, nb):
                                    valid_neighbors.append((nr, ng, nb))

                        if valid_neighbors:
                            # Elegir el tono circundante más representativo
                            pix[x, y] = (valid_neighbors[0][0], valid_neighbors[0][1], valid_neighbors[0][2], 255)
                        else:
                            # Color base morado oscuro de la masa gelatinosa / vestimenta
                            pix[x, y] = (80, 45, 95, 255)
                        modified = True

        if not modified:
            break

    # Asegurar que todos los píxeles de ojos preservados se mantengan nítidos en #FFFFFF
    for (ex, ey) in eye_canvas_pixels:
        pix[ex, ey] = (255, 255, 255, 255)

    return canvas, len(eye_canvas_pixels)

def main():
    print("=== INICIANDO PROCESAMIENTO POR LOTES: LYRA CHIBI ARCO Y DAGA A 48x48 ===")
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
            print(f"[ADVERTENCIA] No se encontraron fotogramas PNG en {src_folder}")
            continue

        processed_images = []
        total_eyes = 0

        for idx, frame_path in enumerate(png_candidates, start=1):
            canvas, eyes_count = process_frame(frame_path)
            total_eyes += eyes_count

            # Guardado con nomenclatura ordenada: frame_001.png, frame_002.png, etc.
            seq_filename = f"frame_{idx:03d}.png"
            seq_path = os.path.join(out_folder, seq_filename)
            canvas.save(seq_path, format="PNG")
            processed_images.append(canvas)

        # Reensamblaje y guardado de spritesheet.png horizontal
        count = len(processed_images)
        spritesheet = Image.new("RGBA", (48 * count, 48), (0, 0, 0, 0))
        for idx, img in enumerate(processed_images):
            spritesheet.paste(img, (idx * 48, 0))

        spritesheet_path = os.path.join(out_folder, "spritesheet.png")
        spritesheet.save(spritesheet_path, format="PNG")

        # Espejo en sprites/... si existe el directorio espejo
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
        print(f"[OK] {folder_name}: {count} fotogramas procesados y spritesheet.png ({48*count}x48) guardado.")

    print("\n=== RESUMEN DETALLADO DE EJECUCIÓN ===")
    for res in summary_results:
        print(f"Secuencia: {res['folder']}")
        print(f"  - Fotogramas procesados: {res['frames']}")
        print(f"  - Dimensiones Spritesheet: {res['spritesheet_size'][0]} x {res['spritesheet_size'][1]} px")
        print(f"  - Destino: {res['out_folder']}")
        print(f"  - Píxeles de ojos preservados: {res['eyes_count']}")

if __name__ == "__main__":
    main()
