import os
from PIL import Image, ImageEnhance, ImageFilter

# Definir rutas
SRC_DIR = r"C:\Users\Arturo\Documents\Godot\lyra\Assets\Escenario\Referencias\Nivel 1"
SRC_FILE = os.path.join(SRC_DIR, "Nivel 1 referenia.jpg")
DST_DIR = r"C:\Users\Arturo\Documents\Godot\lyra\Assets\Environments\Nivel_1"
DST_FILE = os.path.join(DST_DIR, "fondo_nivel_1.png")

TARGET_WIDTH = 480
TARGET_HEIGHT = 270

def process_background():
    if not os.path.exists(SRC_FILE):
        print(f"Error: No se encontró la imagen de referencia en {SRC_FILE}")
        return

    os.makedirs(DST_DIR, exist_ok=True)

    print(f"Abriendo imagen original: {SRC_FILE}")
    img = Image.open(SRC_FILE).convert("RGB")
    orig_w, orig_h = img.size
    print(f"Resolución original: {orig_w}x{orig_h}")

    # Relación de aspecto objetivo 16:9 (480 / 270 = 16 / 9 = ~1.7778)
    target_aspect = TARGET_WIDTH / TARGET_HEIGHT
    orig_aspect = orig_w / orig_h

    # Recortar al centro para cuadrar a 16:9 exacto antes de reescalar
    if orig_aspect > target_aspect:
        # La imagen es más ancha que 16:9
        new_w = int(round(orig_h * target_aspect))
        offset_x = (orig_w - new_w) // 2
        crop_box = (offset_x, 0, offset_x + new_w, orig_h)
        img_cropped = img.crop(crop_box)
    else:
        # La imagen es más alta que 16:9
        new_h = int(round(orig_w / target_aspect))
        offset_y = (orig_h - new_h) // 2
        crop_box = (0, offset_y, orig_w, offset_y + new_h)
        img_cropped = img.crop(crop_box)

    print(f"Área recortada a relación 16:9: {img_cropped.size}")

    # Ajuste leve de contraste y saturación para realzar tonos carmesí y reflejos metálicos/cian
    enhancer_contrast = ImageEnhance.Contrast(img_cropped)
    img_enhanced = enhancer_contrast.enhance(1.08)

    enhancer_color = ImageEnhance.Color(img_enhanced)
    img_enhanced = enhancer_color.enhance(1.12)

    # Redimensionamiento estricto a 480x270 usando Nearest Neighbor (NEAREST)
    img_pixelated = img_enhanced.resize((TARGET_WIDTH, TARGET_HEIGHT), resample=Image.Resampling.NEAREST)

    # Cuantización / Limpieza para reducir ruido de compresión JPG y unificar paleta pixel art (256 colores nítidos)
    # Se convierte a paleta adaptativa sin difusión (dither=Image.Dither.NONE) para mantener bordes nítidos
    img_clean_p = img_pixelated.quantize(colors=256, dither=Image.Dither.NONE)
    img_final = img_clean_p.convert("RGB")

    print(f"Guardando fondo procesado en: {DST_FILE}")
    img_final.save(DST_FILE, format="PNG", optimize=True)
    print("¡Procesamiento completado con éxito!")
    print(f"Archivo generado: {DST_FILE} ({TARGET_WIDTH}x{TARGET_HEIGHT} px)")

if __name__ == "__main__":
    process_background()
