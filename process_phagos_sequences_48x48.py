import os
import glob
import re
from PIL import Image

# =============================================================================
# PROCESAMIENTO POR LOTES: PHAGOS REFERENCIAS A PIXEL ART CHIBI 48x48
# =============================================================================

BASE_REF_DIR = "Assets/Heroes/Phagos/Referencias"
BASE_OUT_DIR = "Assets/Heroes/Phagos/Secuencias_48x48"

# Subcarpetas a procesar
FOLDERS = [
    "Phagos assets Idle",
    "Phagos ataque",
    "Phagos caminar"
]

def natural_sort_key(s):
    """Ordenamiento natural para ezgif-frame-001.png o frame_001.png."""
    return [int(text) if text.isdigit() else text.lower() for text in re.split(r'(\d+)', s)]

def is_background_color(r, g, b):
    """Detecta fondo blanco y artefactos de compresión del lienzo original."""
    # Blanco casi puro
    if min(r, g, b) >= 235:
        return True
    # Gris muy claro / compresión JPEG/GIF con muy baja saturación
    if min(r, g, b) >= 210 and (max(r, g, b) - min(r, g, b) < 16):
        return True
    return False

def is_bright_light(r, g, b):
    """Detecta píxeles claros o halos para purga residual."""
    return r > 215 and g > 215 and b > 215

def is_bioluminescent(r, g, b):
    """Detecta tonos azules bioluminiscentes del núcleo / escudo."""
    return b > 140 and (b > r + 20) and (b > g - 15)

def analyze_dataset_bounds():
    """
    Analiza todos los fotogramas para determinar el espacio global óptimo,
    asegurando que ninguna extremidad, hombrera o escudo sea recortado
    y que la base del suelo esté alineada de manera idéntica en todas las animaciones.
    """
    all_pngs = []
    for fld in FOLDERS:
        d = os.path.join(BASE_REF_DIR, fld)
        if os.path.isdir(d):
            all_pngs.extend(glob.glob(os.path.join(d, "*.png")))

    min_x, max_x = 9999, -9999
    min_y, max_y = 9999, -9999

    for p in all_pngs:
        im = Image.open(p).convert("RGB")
        w, h = im.size
        pix = im.load()
        xs = [x for y in range(0, h, 4) for x in range(0, w, 4) if not is_background_color(*pix[x, y])]
        ys = [y for y in range(0, h, 4) for x in range(0, w, 4) if not is_background_color(*pix[x, y])]
        if xs and ys:
            min_x = min(min_x, min(xs))
            max_x = max(max_x, max(xs))
            min_y = min(min_y, min(ys))
            max_y = max(max_y, max(ys))

    # Añadir un margen mínimo de seguridad de 6px en la referencia original
    min_x = max(0, min_x - 6)
    max_x = min(w - 1, max_x + 6)
    min_y = max(0, min_y - 6)
    max_y = min(h - 1, max_y + 6)

    return min_x, max_x, min_y, max_y

def process_frame(img_path, crop_box, scale, canvas_offset):
    """
    Procesa un fotograma individual:
    1. Recorta y escala a 48x48 con Nearest Neighbor preservando alineación vertical.
    2. Identifica y preserva ojos y brillos focales (en el visor/rostro o núcleo/escudo).
    3. Purga rigurosamente blancos de contorno a transparente y blancos interiores a tono adyacente.
    """
    im_raw = Image.open(img_path).convert("RGBA")
    w, h = im_raw.size
    min_x, max_x, min_y, max_y = crop_box
    ox, oy = canvas_offset

    # Localizar visor / rostro en la imagen de referencia para mapear píxeles de ojos
    # Phagos tiene cabeza en la parte superior y visor centrado
    ref_pix = im_raw.load()
    eye_canvas_pixels = set()

    for ry in range(min_y, max_y + 1, 2):
        for rx in range(min_x, max_x + 1, 2):
            r, g, b, a = ref_pix[rx, ry]
            if (r > 230 and g > 230 and b > 230) and not is_background_color(r, g, b):
                # Visor / ojos: relativo en altura (entre 12% y 32% de la silueta) y centrado horizontalmente
                rel_y = (ry - min_y) / (max_y - min_y)
                rel_x = (rx - min_x) / (max_x - min_x)
                is_visor_zone = (0.12 <= rel_y <= 0.30) and (0.30 <= rel_x <= 0.65)
                # O brillo focal de escudo/núcleo azul
                is_core_zone = is_bioluminescent(r, g, b) or any(
                    is_bioluminescent(*ref_pix[rx + dx, ry + dy][:3])
                    for dx, dy in [(-10, 0), (10, 0), (0, -10), (0, 10)]
                    if 0 <= rx + dx < w and 0 <= ry + dy < h
                )

                if is_visor_zone or is_core_zone:
                    cx = ox + int(round((rx - min_x) * scale))
                    cy = oy + int(round((ry - min_y) * scale))
                    if 0 <= cx < 48 and 0 <= cy < 48:
                        eye_canvas_pixels.add((cx, cy))

    # Recorte común y escalado Nearest Neighbor
    crop_img = im_raw.crop((min_x, min_y, max_x + 1, max_y + 1))
    tw = max(1, int(round((max_x - min_x + 1) * scale)))
    th = max(1, int(round((max_y - min_y + 1) * scale)))
    scaled_img = crop_img.resize((tw, th), Image.Resampling.NEAREST)

    # Crear lienzo exacto de 48x48 con fondo RGBA(0, 0, 0, 0)
    canvas = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    canvas.paste(scaled_img, (ox, oy))

    pix = canvas.load()

    # Paso 1: Eliminar fondo y píxeles externos que sean de fondo
    for y in range(48):
        for x in range(48):
            if (x, y) not in eye_canvas_pixels:
                r, g, b, a = pix[x, y]
                if is_background_color(r, g, b):
                    pix[x, y] = (0, 0, 0, 0)

    # Paso 2: Purga rigurosa de blancos y halos residuales
    # En borde/contorno exterior -> Transparencia total
    # En interior de armadura -> Tono base circundante (gris metálico / azul bioluminiscente)
    max_passes = 8
    for _ in range(max_passes):
        modified = False
        for y in range(48):
            for x in range(48):
                if (x, y) in eye_canvas_pixels:
                    # Preservar ojo / brillo focal intacto en blanco puro
                    pix[x, y] = (255, 255, 255, 255)
                    continue

                r, g, b, a = pix[x, y]
                if a > 0 and is_bright_light(r, g, b):
                    # Verificar si limita con la transparencia (borde exterior)
                    is_border = any(
                        x + dx < 0 or x + dx >= 48 or y + dy < 0 or y + dy >= 48 or pix[x + dx, y + dy][3] == 0
                        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]
                    )

                    if is_border:
                        pix[x, y] = (0, 0, 0, 0)
                        modified = True
                    else:
                        # Interior de la silueta: recolectar vecinos válidos no claros
                        neighbors = []
                        blue_neighbors = []
                        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)]:
                            nx, ny = x + dx, y + dy
                            if 0 <= nx < 48 and 0 <= ny < 48:
                                na = pix[nx, ny][3]
                                nr, ng, nb = pix[nx, ny][:3]
                                if na > 0 and (nx, ny) not in eye_canvas_pixels and not is_bright_light(nr, ng, nb):
                                    neighbors.append((nr, ng, nb))
                                    if is_bioluminescent(nr, ng, nb):
                                        blue_neighbors.append((nr, ng, nb))

                        if blue_neighbors:
                            # Tono azul bioluminiscente adyacente
                            pix[x, y] = (blue_neighbors[0][0], blue_neighbors[0][1], blue_neighbors[0][2], 255)
                        elif neighbors:
                            # Tono gris metálico / plateado adyacente
                            pix[x, y] = (neighbors[0][0], neighbors[0][1], neighbors[0][2], 255)
                        else:
                            # Color base de armadura de Phagos (gris metálico)
                            pix[x, y] = (70, 70, 85, 255)
                        modified = True

        if not modified:
            break

    # Asegurar preservación nítida de ojos en blanco puro
    for (ex, ey) in eye_canvas_pixels:
        pix[ex, ey] = (255, 255, 255, 255)

    return canvas, len(eye_canvas_pixels)

def main():
    print("=== INICIANDO PROCESAMIENTO POR LOTES: PHAGOS 48x48 ===")
    os.makedirs(BASE_OUT_DIR, exist_ok=True)

    # 1. Determinar el encuadre global uniforme y factor de escala
    min_x, max_x, min_y, max_y = analyze_dataset_bounds()
    cw = max_x - min_x + 1
    ch = max_y - min_y + 1
    print(f"[BOUNDS GLOBALES] X: [{min_x}, {max_x}] (W={cw}), Y: [{min_y}, {max_y}] (H={ch})")

    # Ajuste para lienzo 48x48:
    # Altura objetivo 42px (para dejar suelo estable y 1px de margen superior)
    target_h = 42
    scale = target_h / ch
    target_w = max(1, int(round(cw * scale)))

    if target_w > 46:
        scale = 46 / cw
        target_w = 46
        target_h = max(1, int(round(ch * scale)))

    # Posicionamiento:
    # Alineación de los pies al suelo fijo (Y=45 sobre 48px)
    offset_y = 45 - target_h
    offset_x = (48 - target_w) // 2

    print(f"[ESCALA UNIFORME] scale={scale:.5f}, size=({target_w}x{target_h}), offset=({offset_x}, {offset_y})")

    crop_box = (min_x, max_x, min_y, max_y)
    canvas_offset = (offset_x, offset_y)

    summary_list = []

    # 2. Procesar cada subcarpeta
    for folder_name in FOLDERS:
        src_folder = os.path.join(BASE_REF_DIR, folder_name)
        out_folder = os.path.join(BASE_OUT_DIR, folder_name)
        os.makedirs(out_folder, exist_ok=True)

        if not os.path.isdir(src_folder):
            print(f"[ERROR] Carpeta no encontrada: {src_folder}")
            continue

        raw_files = [
            f for f in os.listdir(src_folder)
            if f.lower().endswith(".png") and not f.startswith("spritesheet")
        ]
        raw_files.sort(key=natural_sort_key)

        if not raw_files:
            print(f"[ADVERTENCIA] No hay fotogramas PNG en {src_folder}")
            continue

        processed_frames = []
        total_eyes = 0

        for idx, filename in enumerate(raw_files, start=1):
            frame_path = os.path.join(src_folder, filename)
            canvas, eyes_count = process_frame(frame_path, crop_box, scale, canvas_offset)
            total_eyes += eyes_count

            # Guardar frame_001.png, frame_002.png, etc.
            out_filename = f"frame_{idx:03d}.png"
            out_path = os.path.join(out_folder, out_filename)
            canvas.save(out_path, format="PNG")
            processed_frames.append(canvas)

        # 3. Generar spritesheet.png horizontal
        count = len(processed_frames)
        spritesheet = Image.new("RGBA", (48 * count, 48), (0, 0, 0, 0))
        for idx, img in enumerate(processed_frames):
            spritesheet.paste(img, (idx * 48, 0))

        spritesheet_path = os.path.join(out_folder, "spritesheet.png")
        spritesheet.save(spritesheet_path, format="PNG")

        summary_list.append({
            "folder": folder_name,
            "count": count,
            "out_folder": out_folder,
            "spritesheet_size": f"{48 * count}x48",
            "eyes_preserved": total_eyes
        })
        print(f"[OK] {folder_name}: {count} fotogramas procesados -> {out_folder}")

    print("\n=== RESUMEN DE PROCESAMIENTO ===")
    for s in summary_list:
        print(f"- {s['folder']}:")
        print(f"    Fotogramas: {s['count']}")
        print(f"    Spritesheet: {s['spritesheet_size']} px")
        print(f"    Ruta de salida: {s['out_folder']}")
        print(f"    Brillos y ojos preservados: {s['eyes_preserved']}")

if __name__ == "__main__":
    main()
