import os
import glob
from PIL import Image

# =============================================================================
# RECALIBRADOR Y PURGADOR DE SPRITES 48x48: LYRA DESATADA MORADA DAGA Y ARCO
# =============================================================================

BASE_REF_DIR = "Assets/Heroes/LyraChibi/Referencias"
BASE_OUT_DIR = "Assets/Heroes/LyraChibi/Secuencias_48x48"
OPTIONAL_MIRRORS = [
    "sprites/Heroes/LyraChibi/Secuencias_48x48",
    "sprites/Heroes/LyraChibi",
]

# Carpetas correspondientes a procesar
TARGETS = [
    {
        "src_folder": "Lyra desatada morada daga",
        "out_folder": "Lyra desatada morada daga",
        "mirror_sub": "Lyra desatada morado daga", # Carpeta en sprites/Heroes/LyraChibi
    },
    {
        "src_folder": "Lyta desatada morada arco",
        "out_folder": "Lyta desatada morada arco",
        "mirror_sub": "Lyra desatada morado arco", # Carpeta en sprites/Heroes/LyraChibi
    },
]

def is_background_color(r, g, b):
    """Detecta fondo blanco/gris claro o artefactos de compresión del lienzo original."""
    if min(r, g, b) >= 210:
        return True
    if min(r, g, b) >= 185 and (max(r, g, b) - min(r, g, b) < 18):
        return True
    return False

def is_bright_light(r, g, b):
    """Cualquier píxel con alpha > 0 que tenga R > 185 and G > 185 and B > 185 fuera de los ojos."""
    return r > 185 and g > 185 and b > 185

def calculate_sequence_union_bbox(src_path, png_files):
    """
    Calcula la caja delimitadora global que engloba absolutamente todas las poses,
    armas extendidas y efectos de la secuencia sin recortes.
    """
    pts_all = []
    for f in png_files:
        im = Image.open(os.path.join(src_path, f)).convert("RGBA")
        pts = [
            (x, y)
            for y in range(0, im.height, 4)
            for x in range(0, im.width, 4)
            if not is_background_color(*im.getpixel((x, y))[:3])
        ]
        pts_all.extend(pts)

    if not pts_all:
        return 0, 0, 1280, 720, 1280, 720

    min_x = min(p[0] for p in pts_all)
    max_x = max(p[0] for p in pts_all)
    min_y = min(p[1] for p in pts_all)
    max_y = max(p[1] for p in pts_all)
    return min_x, min_y, max_x, max_y, (max_x - min_x + 1), (max_y - min_y + 1)

def process_frame(im_raw, u_box, scale, offset_x, offset_y):
    w, h = im_raw.size
    min_x, min_y, max_x, max_y = u_box

    # 1. Recorte con la caja global fija para mantener proporciones, escala fija y anclaje
    crop = im_raw.crop((min_x, min_y, max_x + 1, max_y + 1))
    target_w = int(round((max_x - min_x + 1) * scale))
    target_h = int(round((max_y - min_y + 1) * scale))

    # Escalado mediante Vecino Más Cercano (Nearest Neighbor)
    scaled = crop.resize((target_w, target_h), Image.Resampling.NEAREST)

    # Lienzo final en 48x48 transparente
    canvas = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    canvas.paste(scaled, (offset_x, offset_y))

    # 2. Identificación estricta de la zona de los ojos brillantes dentro de la capucha/rostro oscuro
    eye_canvas_pixels = set()
    for ry in range(240, 420):
        for rx in range(430, 680):
            if rx < w and ry < h:
                c = im_raw.getpixel((rx, ry))
                if min(c[:3]) > 215:
                    has_dark = any(
                        max(im_raw.getpixel((rx + dx, ry + dy))[:3]) < 65
                        for dx in [-20, -10, 0, 10, 20]
                        for dy in [-20, -10, 0, 10, 20]
                        if 0 <= rx + dx < w and 0 <= ry + dy < h
                    )
                    if has_dark:
                        cx = offset_x + int(round((rx - min_x) * scale))
                        cy = offset_y + int(round((ry - min_y) * scale))
                        if 0 <= cx < 48 and 0 <= cy < 48:
                            eye_canvas_pixels.add((cx, cy))

    pix = canvas.load()

    # 3. Limpieza de fondo inicial
    for y in range(48):
        for x in range(48):
            if (x, y) not in eye_canvas_pixels:
                r, g, b, a = pix[x, y]
                if is_background_color(r, g, b):
                    pix[x, y] = (0, 0, 0, 0)

    # 4. Purga iterativa de tonos claros residuales (R > 185 and G > 185 and B > 185) fuera de los ojos
    max_passes = 8
    for _ in range(max_passes):
        modified = False
        for y in range(48):
            for x in range(48):
                if (x, y) in eye_canvas_pixels:
                    pix[x, y] = (255, 255, 255, 255)
                    continue

                r, g, b, a = pix[x, y]
                if a > 0 and is_bright_light(r, g, b):
                    # Si toca la transparencia o el contorno exterior
                    is_border = any(
                        x + dx < 0 or x + dx >= 48 or y + dy < 0 or y + dy >= 48 or pix[x + dx, y + dy][3] == 0
                        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]
                    )

                    if is_border:
                        # Conviértelo en transparencia total (alpha = 0)
                        pix[x, y] = (0, 0, 0, 0)
                        modified = True
                    else:
                        # Si está dentro del cuerpo o las armas: cámbialo por el color vecino más cercano
                        valid_neighbors = []
                        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)]:
                            nx, ny = x + dx, y + dy
                            if 0 <= nx < 48 and 0 <= ny < 48:
                                na = pix[nx, ny][3]
                                nr, ng, nb = pix[nx, ny][:3]
                                if na > 0 and (nx, ny) not in eye_canvas_pixels and not is_bright_light(nr, ng, nb):
                                    valid_neighbors.append((nr, ng, nb))

                        if valid_neighbors:
                            pix[x, y] = (valid_neighbors[0][0], valid_neighbors[0][1], valid_neighbors[0][2], 255)
                        else:
                            pix[x, y] = (80, 45, 95, 255)
                        modified = True

        if not modified:
            break

    # Asegurar que los ojos queden nítidos en blanco puro #FFFFFF
    for ex, ey in eye_canvas_pixels:
        pix[ex, ey] = (255, 255, 255, 255)

    return canvas, len(eye_canvas_pixels)

def main():
    print("=== EJECUTANDO RECALIBRACIÓN PRECISA: LYRA DESATADA MORADA DAGA Y ARCO ===")
    os.makedirs(BASE_OUT_DIR, exist_ok=True)

    summary_list = []

    for tgt in TARGETS:
        src_dir_name = tgt["src_folder"]
        out_dir_name = tgt["out_folder"]
        mirror_sub_name = tgt["mirror_sub"]

        src_folder = os.path.join(BASE_REF_DIR, src_dir_name)
        out_folder = os.path.join(BASE_OUT_DIR, out_dir_name)
        os.makedirs(out_folder, exist_ok=True)

        if not os.path.exists(src_folder):
            print(f"[ERROR] Ruta no encontrada: {src_folder}")
            continue

        png_candidates = sorted([
            f for f in os.listdir(src_folder)
            if f.lower().endswith(".png") and not f.startswith("spritesheet")
        ])

        if not png_candidates:
            print(f"[ERROR] Sin imágenes PNG en: {src_folder}")
            continue

        print(f"\nProcesando '{src_dir_name}' ({len(png_candidates)} fotogramas)...")

        # Paso 1: Cálculo del bounding box global y factor de escala para la caja segura de 39x39 (margen de 4 a 5 px)
        min_x, min_y, max_x, max_y, uw, uh = calculate_sequence_union_bbox(src_folder, png_candidates)
        u_box = (min_x, min_y, max_x, max_y)

        # Caja máxima segura objetivo: 39x39 px (garantiza >= 4 px de margen de aire en bordes)
        safe_box_dim = 39.0
        scale = min(safe_box_dim / uw, safe_box_dim / uh)

        target_w = int(round(uw * scale))
        target_h = int(round(uh * scale))

        offset_x = (48 - target_w) // 2
        offset_y = (48 - target_h) // 2

        print(f"  • Bounding box global unificado: ({min_x}, {min_y}) -> ({max_x}, {max_y}) [Tamaño: {uw}x{uh}]")
        print(f"  • Factor de escala global fijo aplicado: {scale:.6f}")
        print(f"  • Dimensión máxima en lienzo 48x48: {target_w}x{target_h} px")
        print(f"  • Márgenes de aire: Izq={offset_x}px, Der={48 - offset_x - target_w}px, Arriba={offset_y}px, Abajo={48 - offset_y - target_h}px")

        processed_canvases = []
        total_eyes = 0
        edge_touch_count = 0

        for idx, file_name in enumerate(png_candidates, start=1):
            raw_path = os.path.join(src_folder, file_name)
            im_raw = Image.open(raw_path).convert("RGBA")

            canvas, eye_count = process_frame(im_raw, u_box, scale, offset_x, offset_y)
            processed_canvases.append(canvas)
            total_eyes += eye_count

            # Verificación de bordes
            c_pix = canvas.load()
            touches = (
                any(c_pix[x, 0][3] > 0 or c_pix[x, 47][3] > 0 for x in range(48)) or
                any(c_pix[0, y][3] > 0 or c_pix[47, y][3] > 0 for y in range(48))
            )
            if touches:
                edge_touch_count += 1

            # Guardar frame individual sobrescribiendo frame_*.png
            seq_filename = f"frame_{idx:03d}.png"
            dest_frame_path = os.path.join(out_folder, seq_filename)
            canvas.save(dest_frame_path, format="PNG")

        # Generar spritesheet horizontal exacto (48 * N x 48)
        num_frames = len(processed_canvases)
        spritesheet = Image.new("RGBA", (48 * num_frames, 48), (0, 0, 0, 0))
        for idx, c in enumerate(processed_canvases):
            spritesheet.paste(c, (idx * 48, 0))

        dest_sheet_path = os.path.join(out_folder, "spritesheet.png")
        spritesheet.save(dest_sheet_path, format="PNG")
        print(f"  • Sobrescrito spritesheet.png ({48 * num_frames}x48 px)")

        # Sobrescribir también en réplicas existentes (ej: sprites/Heroes/LyraChibi/...)
        for mirror_root in OPTIONAL_MIRRORS:
            if os.path.exists(mirror_root):
                # Caso A: subcarpeta directa con nombre original
                m_path1 = os.path.join(mirror_root, out_dir_name)
                # Caso B: subcarpeta con nombre alternativo del proyecto
                m_path2 = os.path.join(mirror_root, mirror_sub_name)

                for m_dir in [m_path1, m_path2]:
                    if os.path.exists(m_dir):
                        for idx, c in enumerate(processed_canvases, start=1):
                            c.save(os.path.join(m_dir, f"frame_{idx:03d}.png"), format="PNG")
                        spritesheet.save(os.path.join(m_dir, "spritesheet.png"), format="PNG")
                        print(f"  • Sincronizado réplica en: {m_dir}")

        summary_list.append({
            "name": src_dir_name,
            "frames": num_frames,
            "scale": scale,
            "edge_touch_count": edge_touch_count,
            "out_folder": out_folder,
            "eyes": total_eyes
        })

    print("\n================== RESUMEN DE EJECUCIÓN ==================")
    for s in summary_list:
        print(f"Secuencia: {s['name']}")
        print(f"  - Fotogramas: {s['frames']}")
        print(f"  - Factor de escala global: {s['scale']:.6f}")
        print(f"  - Fotogramas que tocan los bordes: {s['edge_touch_count']} (0 = ÉXITO COMPLETO)")
        print(f"  - Destino: {s['out_folder']}")
        print(f"  - Píxeles de ojos preservados: {s['eyes']}")

if __name__ == "__main__":
    main()

