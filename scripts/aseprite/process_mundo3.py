# scripts/aseprite/process_mundo3.py
import os
from PIL import Image

ref_dir = r"C:\Users\Arturo\Documents\Godot\lyra\Assets\Escenario\Referencias\Mundo 3"
out_dir = r"C:\Users\Arturo\Documents\Godot\lyra\sprites\Escenarios\Mundo3"
os.makedirs(out_dir, exist_ok=True)

# 1. Procesar Fondo Nivel 11, 12 y 13
fondo_path = os.path.join(ref_dir, "Nivel 11, 12 y 13.jpg")
print("Procesando fondo:", fondo_path)
im_fondo = Image.open(fondo_path).convert("RGB")

# Redimensionar a resolución base 384x216 (16:9) con Lanczos
im_fondo_base = im_fondo.resize((384, 216), Image.Resampling.LANCZOS)
# Cuantización con dithering Bayer / Floyd-Steinberg a 64 colores
im_fondo_p = im_fondo_base.quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG)

# Guardar versión nativa 384x216
fondo_384_path = os.path.join(out_dir, "fondo_mundo3_pixelart_384x216.png")
im_fondo_p.save(fondo_384_path)
print("Guardado:", fondo_384_path)

# Escalar nítido (Nearest Neighbor) a 1152x648 para Godot
im_fondo_1152 = im_fondo_p.convert("RGB").resize((1152, 648), Image.Resampling.NEAREST)
fondo_1152_path = os.path.join(out_dir, "fondo_mundo3_pixelart_1152x648.png")
im_fondo_1152.save(fondo_1152_path)
print("Guardado:", fondo_1152_path)

# 2. Procesar Limite sin fondo
limite_path = os.path.join(ref_dir, "limite sin fondo.png")
print("Procesando limite:", limite_path)
im_limite = Image.open(limite_path).convert("RGBA")

# El limite original está en 1408x768 (16:9 aprox).
# Redimensionamos a 384x216 manteniendo el canal alfa
im_limite_base = im_limite.resize((384, 216), Image.Resampling.LANCZOS)

# Cuantizamos colores RGB a paleta de 48 colores manteniendo transparencia
alpha = im_limite_base.split()[3]
rgb_limite = im_limite_base.convert("RGB")
rgb_limite_p = rgb_limite.quantize(colors=48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).convert("RGB")
rgb_limite_p.putalpha(alpha)

limite_384_path = os.path.join(out_dir, "limite_mundo3_pixelart_384x216.png")
rgb_limite_p.save(limite_384_path)

im_limite_1152 = rgb_limite_p.resize((1152, 648), Image.Resampling.NEAREST)
limite_1152_path = os.path.join(out_dir, "limite_mundo3_pixelart_1152x648.png")
im_limite_1152.save(limite_1152_path)
print("Guardado:", limite_1152_path)

# También guardamos la versión recortada del obstáculo límite para usarlo como sprite/collider exacto
bbox_limite_1152 = im_limite_1152.getbbox()
print("Bbox limite en 1152x648:", bbox_limite_1152)

# 3. Procesar Pilar mundo 3
pilar_path = os.path.join(ref_dir, "Pilar mundo 3.jpeg")
print("Procesando pilar:", pilar_path)
im_pilar = Image.open(pilar_path).convert("RGB")
w_p, h_p = im_pilar.size

# Quitar todo pixel blanco y gris claro
out_pilar = Image.new("RGBA", (w_p, h_p), (0, 0, 0, 0))
for y in range(h_p):
    for x in range(w_p):
        r, g, b = im_pilar.getpixel((x, y))
        br = (r + g + b) / 3.0
        diff = max(r, g, b) - min(r, g, b)
        
        # Criterio estricto para fondo blanco y gris claro / tonos desaturados brillantes:
        # 1. Brillo muy alto (> 220)
        # 2. Brillo alto (> 175) con baja saturación (diff < 40)
        # 3. Brillo medio-alto (> 155) con muy baja saturación (diff < 18) - grises neutros
        is_bg = (br >= 220) or (br >= 175 and diff < 40) or (br >= 155 and diff < 18)
        if not is_bg:
            out_pilar.putpixel((x, y), (r, g, b, 255))

# Recortar a su caja delimitadora
pilar_bbox = out_pilar.getbbox()
print("Bbox pilar recortado:", pilar_bbox)
cropped_pilar = out_pilar.crop(pilar_bbox)
print("Dimensiones pilar recortado:", cropped_pilar.size)

# Escalar el pilar a pixel art manteniendo proporción
# Si el escenario mide 1152x648, el pilar original tiene altura 721 en lienzo 768 (~94% de altura del lienzo)
# En resolución 1152x648, una altura de ~400-500px o escala proporcional (648/768 = 0.84375) da aprox 608px de alto.
# Redimensionamos a resolución pixel art base primero
factor = 216.0 / 768.0 # en espacio 384x216
w_base = max(1, int(cropped_pilar.width * factor))
h_base = max(1, int(cropped_pilar.height * factor))

pilar_base = cropped_pilar.resize((w_base, h_base), Image.Resampling.LANCZOS)
p_alpha = pilar_base.split()[3]
p_rgb = pilar_base.convert("RGB").quantize(colors=48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).convert("RGB")
p_rgb.putalpha(p_alpha)

pilar_384_path = os.path.join(out_dir, "pilar_mundo3_pixelart_base.png")
p_rgb.save(pilar_384_path)

# Escalar Nearest Neighbor x3 (para que coincida con la escala del escenario de 1152x648)
pilar_1152 = p_rgb.resize((w_base * 3, h_base * 3), Image.Resampling.NEAREST)
pilar_1152_path = os.path.join(out_dir, "pilar_mundo3_pixelart.png")
pilar_1152.save(pilar_1152_path)
print("Guardado pilar final:", pilar_1152_path, "Tamaño:", pilar_1152.size)

print("¡Proceso Pixel Art completado con éxito!")
