import os
import glob
from PIL import Image

# =============================================================================
# PROCESAMIENTO A PIXEL ART: ENEMIGO COMÚN TENTÁCULOS
# =============================================================================
# Toma los fotogramas originales de la animación de caminar de los tentáculos,
# asegura eliminación de fondo transparente limpia,
# escala y alinea a celda 48x48 con Nearest Neighbor,
# y genera el spritesheet optimizado con alineación al suelo uniforme.
# =============================================================================

SRC_DIR = "Assets/Heroes/Enemigos/Referencias/Enemigo comun tentaculos"
OUT_DIRS = [
    "Assets/Heroes/Enemigos/Enemigo comun tentaculos",
    "sprites/Heroes/Enemigos/Enemigo comun tentaculos"
]

def procesar():
    files = sorted(glob.glob(os.path.join(SRC_DIR, "*.gif")))
    if not files:
        print("No se encontraron fotogramas en:", SRC_DIR)
        return

    print(f"Fotogramas encontrados: {len(files)}")

    # 1. Analizar bounds combinados de todos los fotogramas para alineación idéntica
    all_min_x, all_max_x = 9999, -9999
    all_min_y, all_max_y = 9999, -9999

    for f in files:
        im = Image.open(f).convert("RGBA")
        w, h = im.size
        px = im.load()
        for y in range(h):
            for x in range(w):
                # Descartar píxeles transparentes o blancos de fondo
                r, g, b, a = px[x, y]
                if a > 0 and not (r > 240 and g > 240 and b > 240):
                    all_min_x = min(all_min_x, x)
                    all_max_x = max(all_max_x, x)
                    all_min_y = min(all_min_y, y)
                    all_max_y = max(all_max_y, y)

    cw = all_max_x - all_min_x + 1
    ch = all_max_y - all_min_y + 1
    print(f"Límites globales: x=[{all_min_x}, {all_max_x}] w={cw}, y=[{all_min_y}, {all_max_y}] h={ch}")

    # Escala a estándar Chibi 48x48 con altura de 40px
    target_h = 40
    scale = target_h / ch
    tw = int(round(cw * scale))
    th = int(round(ch * scale))
    ox = (48 - tw) // 2
    oy = 45 - th # Apoyado en y=44 (pie/suelo)

    CELL_W, CELL_H = 48, 48
    spritesheet = Image.new("RGBA", (CELL_W * len(files), CELL_H), (0, 0, 0, 0))

    for idx, f in enumerate(files):
        im = Image.open(f).convert("RGBA")
        crop = im.crop((all_min_x, all_min_y, all_max_x + 1, all_max_y + 1))
        scaled = crop.resize((tw, th), Image.Resampling.NEAREST)

        cel = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
        cel.paste(scaled, (ox, oy), scaled)

        # Limpieza rigurosa de cualquier píxel de fondo residual blanco
        cpx = cel.load()
        for y in range(CELL_H):
            for x in range(CELL_W):
                r, g, b, a = cpx[x, y]
                if a > 0 and r > 240 and g > 240 and b > 240:
                    cpx[x, y] = (0, 0, 0, 0)

        spritesheet.paste(cel, (idx * CELL_W, 0))

    for out_dir in OUT_DIRS:
        os.makedirs(out_dir, exist_ok=True)
        out_path = os.path.join(out_dir, "spritesheet.png")
        spritesheet.save(out_path)
        print(f"Spritesheet guardado en: {out_path} ({spritesheet.size})")

if __name__ == "__main__":
    procesar()
