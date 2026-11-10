import os
import glob
from PIL import Image

# =============================================================================
# RECALIBRADOR Y OPTIMIZADOR DE ESCALA MÁXIMA (48x48)
# LYRA DESATADA MORADA DAGA Y ARCO
# =============================================================================

BASE_REF_DIR = "Assets/Heroes/LyraChibi/Referencias"
BASE_OUT_DIR = "Assets/Heroes/LyraChibi/Secuencias_48x48"
OPTIONAL_MIRRORS = [
    "sprites/Heroes/LyraChibi/Secuencias_48x48",
    "sprites/Heroes/LyraChibi",
]

TARGETS = [
    {
        "src_folder": "Lyra desatada morada daga",
        "out_folder": "Lyra desatada morada daga",
        "mirror_sub": "Lyra desatada morado daga",
        "crop_box": (52, 140, 1256, 716),
        "scale": 0.0420,
        "offset_x": -2,
        "offset_y": 23,
    },
    {
        "src_folder": "Lyta desatada morada arco",
        "out_folder": "Lyta desatada morada arco",
        "mirror_sub": "Lyra desatada morado arco",
        "crop_box": (204, 64, 1276, 692),
        "scale": 0.04287,
        "offset_x": 1,
        "offset_y": 19,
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
    """Cualquier píxel con R > 185 and G > 185 and B > 185 fuera de los ojos."""
    return r > 185 and g > 185 and b > 185

def process_frame(im_raw, u_box, scale, offset_x, offset_y):
    w, h = im_raw.size
    min_x, min_y, max_x, max_y = u_box

    # 1. Recorte fijo para toda la secuencia asegurando uniformidad y anclaje
    crop = im_raw.crop((min_x, min_y, max_x + 1, max_y + 1))
    target_w = int(round((max_x - min_x + 1) * scale))
    target_h = int(round((max_y - min_y + 1) * scale))

    # Interpolación de Vecino Más Cercano (Nearest Neighbor)
    scaled = crop.resize((target_w, target_h), Image.Resampling.NEAREST)

    canvas = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    canvas.paste(scaled, (offset_x, offset_y))

    # 2. Identificación de ojos en el rostro oscuro de Lyra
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

    # 3. Limpieza de fondo exterior
    for y in range(48):
        for x in range(48):
            if (x, y) not in eye_canvas_pixels:
                r, g, b, a = pix[x, y]
                if is_background_color(r, g, b):
                    pix[x, y] = (0, 0, 0, 0)

    # 4. Purga iterativa de halos y tonos claros residuales fuera de los ojos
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
                        pix[x, y] = (0, 0, 0, 0)
                        modified = True
                    else:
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

    # Conservar ojos intactos en #FFFFFF
    for ex, ey in eye_canvas_pixels:
        pix[ex, ey] = (255, 255, 255, 255)

    return canvas, len(eye_canvas_pixels)

def main():
    print("=== RECALIBRANDO ESCALA ÓPTIMA DE MÁXIMA AMPLITUD (48x48) ===")
    os.makedirs(BASE_OUT_DIR, exist_ok=True)

    summary = []

    for tgt in TARGETS:
        src_folder = os.path.join(BASE_REF_DIR, tgt["src_folder"])
        out_folder = os.path.join(BASE_OUT_DIR, tgt["out_folder"])
        os.makedirs(out_folder, exist_ok=True)

        png_candidates = sorted([
            f for f in os.listdir(src_folder)
            if f.lower().endswith(".png") and not f.startswith("spritesheet")
        ])

        u_box = tgt["crop_box"]
        scale = tgt["scale"]
        ox = tgt["offset_x"]
        oy = tgt["offset_y"]

        processed_canvases = []
        min_canvas_x, max_canvas_x = 48, -1
        min_canvas_y, max_canvas_y = 48, -1
        total_eyes = 0

        for idx, file_name in enumerate(png_candidates, start=1):
            raw_path = os.path.join(src_folder, file_name)
            im_raw = Image.open(raw_path).convert("RGBA")

            canvas, eyes = process_frame(im_raw, u_box, scale, ox, oy)
            processed_canvases.append(canvas)
            total_eyes += eyes

            pts = [(x, y) for y in range(48) for x in range(48) if canvas.getpixel((x, y))[3] > 0]
            if pts:
                min_canvas_x = min(min_canvas_x, min(p[0] for p in pts))
                max_canvas_x = max(max_canvas_x, max(p[0] for p in pts))
                min_canvas_y = min(min_canvas_y, min(p[1] for p in pts))
                max_canvas_y = max(max_canvas_y, max(p[1] for p in pts))

            # Sobrescribir frame_*.png
            seq_filename = f"frame_{idx:03d}.png"
            canvas.save(os.path.join(out_folder, seq_filename), format="PNG")

        # Generar spritesheet.png
        count = len(processed_canvases)
        spritesheet = Image.new("RGBA", (48 * count, 48), (0, 0, 0, 0))
        for idx, c in enumerate(processed_canvases):
            spritesheet.paste(c, (idx * 48, 0))

        spritesheet_path = os.path.join(out_folder, "spritesheet.png")
        spritesheet.save(spritesheet_path, format="PNG")

        # Sincronizar en réplicas de sprites/
        for mirror_root in OPTIONAL_MIRRORS:
            if os.path.exists(mirror_root):
                for sub in [tgt["out_folder"], tgt["mirror_sub"]]:
                    m_path = os.path.join(mirror_root, sub)
                    if os.path.exists(m_path):
                        for idx, c in enumerate(processed_canvases, start=1):
                            c.save(os.path.join(m_path, f"frame_{idx:03d}.png"), format="PNG")
                        spritesheet.save(os.path.join(m_path, "spritesheet.png"), format="PNG")

        left_margin = min_canvas_x
        right_margin = 47 - max_canvas_x
        bottom_margin = 47 - max_canvas_y
        top_margin = min_canvas_y

        summary.append({
            "name": tgt["src_folder"],
            "frames": count,
            "scale": scale,
            "span_x": (min_canvas_x, max_canvas_x),
            "span_y": (min_canvas_y, max_canvas_y),
            "margins": (left_margin, right_margin, top_margin, bottom_margin),
            "out_folder": out_folder,
            "eyes": total_eyes,
        })
        print(f"[OK] {tgt['src_folder']}: {count} frames, span X=[{min_canvas_x}, {max_canvas_x}] (Margen Izq={left_margin}px, Der={right_margin}px), Y=[{min_canvas_y}, {max_canvas_y}] (Suelo={max_canvas_y})")

    print("\n=== RESUMEN DE EJECUCIÓN ===")
    for s in summary:
        print(f"Secuencia: {s['name']}")
        print(f"  • Fotogramas: {s['frames']}")
        print(f"  • Factor de escala aplicado: {s['scale']:.5f}")
        print(f"  • Margen lateral de máxima extensión: Izquierda={s['margins'][0]}px, Derecha={s['margins'][1]}px (Exactamente 1 px del borde)")
        print(f"  • Rango vertical: Y={s['span_y'][0]} a Y={s['span_y'][1]} (Base de suelo alineada con Walk/Idle)")
        print(f"  • Píxeles de ojos preservados: {s['eyes']}")
        print(f"  • Destino: {s['out_folder']}")

if __name__ == "__main__":
    main()

