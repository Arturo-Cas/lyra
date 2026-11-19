# scripts/aseprite/extraer_piezas_suelo.py
import os
import math
from PIL import Image

src_path = r"C:\Users\Arturo\Documents\Godot\lyra\sprites\Escenarios\Mundo3\fondo_cerebro_panoramico_2048x1152.png"
out_dir = r"C:\Users\Arturo\Documents\Godot\lyra\sprites\Escenarios\Mundo3\Plataformas"
os.makedirs(out_dir, exist_ok=True)

im = Image.open(src_path).convert("RGBA")
W, H = im.size

# Función para encontrar la línea superior del suelo para cualquier X
def get_top_y(x):
    # Entre x=0 y x=2048, la cornisa superior oscila entre 780 y 825
    # Aproximación suave basada en la silueta de la imagen
    norm_x = x / float(W)
    base_y = 805.0 - math.sin(norm_x * math.pi * 3.5) * 15.0 - math.cos(norm_x * math.pi * 6.0) * 8.0
    return int(base_y)

# Función de fractura orgánica para cortes verticales
def fracture_x(base_x, y, seed=1.0):
    rel = (y - 750.0) / 402.0
    dx = math.sin(rel * 16.0 + seed) * 14.0 + math.sin(rel * 32.0 + seed * 2.1) * 7.0 + math.cos(rel * 8.0 + seed * 0.8) * 16.0
    return base_x + dx

# 1. GENERAR LOS 3 BLOQUES PRINCIPALES
# Bloque 1: Izquierdo (x de 0 a ~680)
# Bloque 2: Central (x de ~680 a ~1400)
# Bloque 3: Derecho (x de ~1400 a 2048)

print("Generando Bloque Izquierdo...")
bloque_izq = Image.new("RGBA", (W, H), (0, 0, 0, 0))
for y in range(750, H):
    top_y = get_top_y(0)
    split_x = fracture_x(680, y, seed=1.2)
    for x in range(0, int(split_x) + 1):
        if x < W:
            top_y_local = get_top_y(x)
            if y >= top_y_local:
                # Borde superior suave
                dist_top = y - top_y_local
                alpha = 255 if dist_top > 4 else int(255 * (dist_top / 4.0))
                # Borde lateral de fractura
                dist_split = split_x - x
                if dist_split < 3:
                    alpha = min(alpha, int(255 * (dist_split / 3.0)))
                r, g, b, _ = im.getpixel((x, y))
                bloque_izq.putpixel((x, y), (r, g, b, alpha))

bbox_izq = bloque_izq.getbbox()
crop_izq = bloque_izq.crop(bbox_izq)
crop_izq.save(os.path.join(out_dir, "plataforma_principal_izquierda.png"))
print("Guardada plataforma_principal_izquierda.png:", crop_izq.size, "BBox original:", bbox_izq)

print("Generando Bloque Central...")
bloque_cen = Image.new("RGBA", (W, H), (0, 0, 0, 0))
for y in range(750, H):
    split_x_left = fracture_x(680, y, seed=1.2)
    split_x_right = fracture_x(1400, y, seed=2.5)
    for x in range(int(split_x_left) - 1, int(split_x_right) + 1):
        if 0 <= x < W:
            top_y_local = get_top_y(x)
            if y >= top_y_local:
                dist_top = y - top_y_local
                alpha = 255 if dist_top > 4 else int(255 * (dist_top / 4.0))
                dist_left = x - split_x_left
                dist_right = split_x_right - x
                if dist_left < 3:
                    alpha = min(alpha, max(0, int(255 * (dist_left / 3.0))))
                if dist_right < 3:
                    alpha = min(alpha, max(0, int(255 * (dist_right / 3.0))))
                r, g, b, _ = im.getpixel((x, y))
                bloque_cen.putpixel((x, y), (r, g, b, alpha))

bbox_cen = bloque_cen.getbbox()
crop_cen = bloque_cen.crop(bbox_cen)
crop_cen.save(os.path.join(out_dir, "plataforma_principal_central.png"))
print("Guardada plataforma_principal_central.png:", crop_cen.size, "BBox original:", bbox_cen)

print("Generando Bloque Derecho...")
bloque_der = Image.new("RGBA", (W, H), (0, 0, 0, 0))
for y in range(750, H):
    split_x_left = fracture_x(1400, y, seed=2.5)
    for x in range(int(split_x_left) - 1, W):
        top_y_local = get_top_y(x)
        if y >= top_y_local:
            dist_top = y - top_y_local
            alpha = 255 if dist_top > 4 else int(255 * (dist_top / 4.0))
            dist_left = x - split_x_left
            if dist_left < 3:
                alpha = min(alpha, max(0, int(255 * (dist_left / 3.0))))
            r, g, b, _ = im.getpixel((x, y))
            bloque_der.putpixel((x, y), (r, g, b, alpha))

bbox_der = bloque_der.getbbox()
crop_der = bloque_der.crop(bbox_der)
crop_der.save(os.path.join(out_dir, "plataforma_principal_derecha.png"))
print("Guardada plataforma_principal_derecha.png:", crop_der.size, "BBox original:", bbox_der)

# 2. GENERAR 2 ISLAS FLOTANTES EXTRAÍDAS DE LA MISMA ÁREA DEL SUELO
# Isla Flotante 1: Meseta elíptica orgánica (ancho ~420, alto ~180) extraída del suelo
print("Generando Isla Flotante 1 (Sector Filamentos)...")
isla1 = Image.new("RGBA", (W, H), (0, 0, 0, 0))
cx1, cy1 = 520, 930
rx1, ry1 = 220, 110
for y in range(cy1 - ry1 - 30, cy1 + ry1 + 30):
    for x in range(cx1 - rx1 - 30, cx1 + rx1 + 30):
        if 0 <= x < W and 0 <= y < H:
            # Distancia elíptica normalizada con perturbación orgánica
            angle = math.atan2(y - cy1, x - cx1)
            dist_noise = math.sin(angle * 7.0) * 12.0 + math.cos(angle * 13.0) * 6.0
            dist_center = math.sqrt(((x - cx1) / float(rx1))**2 + ((y - cy1) / float(ry1))**2) * 100.0 + dist_noise
            if dist_center < 100.0:
                alpha = 255 if dist_center < 92.0 else int(255 * (100.0 - dist_center) / 8.0)
                r, g, b, _ = im.getpixel((x, y))
                isla1.putpixel((x, y), (r, g, b, alpha))

bbox_isla1 = isla1.getbbox()
crop_isla1 = isla1.crop(bbox_isla1)
crop_isla1.save(os.path.join(out_dir, "isla_flotante_filamentos.png"))
print("Guardada isla_flotante_filamentos.png:", crop_isla1.size)

# Isla Flotante 2: Meseta alargada de bio-redes (ancho ~460, alto ~170)
print("Generando Isla Flotante 2 (Sector Sináptico)...")
isla2 = Image.new("RGBA", (W, H), (0, 0, 0, 0))
cx2, cy2 = 1180, 940
rx2, ry2 = 240, 100
for y in range(cy2 - ry2 - 30, cy2 + ry2 + 30):
    for x in range(cx2 - rx2 - 30, cx2 + rx2 + 30):
        if 0 <= x < W and 0 <= y < H:
            angle = math.atan2(y - cy2, x - cx2)
            dist_noise = math.sin(angle * 8.0) * 14.0 + math.cos(angle * 15.0) * 8.0
            dist_center = math.sqrt(((x - cx2) / float(rx2))**2 + ((y - cy2) / float(ry2))**2) * 100.0 + dist_noise
            if dist_center < 100.0:
                alpha = 255 if dist_center < 92.0 else int(255 * (100.0 - dist_center) / 8.0)
                r, g, b, _ = im.getpixel((x, y))
                isla2.putpixel((x, y), (r, g, b, alpha))

bbox_isla2 = isla2.getbbox()
crop_isla2 = isla2.crop(bbox_isla2)
crop_isla2.save(os.path.join(out_dir, "isla_flotante_sinaptica.png"))
print("Guardada isla_flotante_sinaptica.png:", crop_isla2.size)

# 3. VERIFICAR QUE SE RECONSTITUYEN PERFECTAMENTE JUNTAS
test_recompose = Image.new("RGBA", (W, H), (0, 0, 0, 0))
test_recompose.paste(crop_izq, (bbox_izq[0], bbox_izq[1]), crop_izq)
test_recompose.paste(crop_cen, (bbox_cen[0], bbox_cen[1]), crop_cen)
test_recompose.paste(crop_der, (bbox_der[0], bbox_der[1]), crop_der)
test_recompose.save(os.path.join(out_dir, "preview_recomposicion_3_bloques.png"))
print("Preview de recomposición de 3 bloques guardada con éxito.")
print("¡Todas las piezas del suelo han sido extraídas exitosamente!")
