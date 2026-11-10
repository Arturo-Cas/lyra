-- scripts/aseprite/convert_to_pixelart.lua
-- Convierte el fondo a Pixel Art auténtico mediante cuantización de paleta y dithering ordenado en Aseprite

local input_path = "C:/Users/Arturo/.gemini/antigravity/brain/064ed210-b124-4a7a-9d5f-16dc2a6d7ab7/.user_uploaded/media_1794170492587_f3a2585c.jpg"
local output_dir = "C:/Users/Arturo/Documents/Respaldo godot/Assets escenarios/Nivel 1"

local spr = app.open(input_path)
if not spr then
    print("Error abriendo la imagen.")
    return
end

-- 1. Redimensionar a resolución nativa pixel art manteniendo relación de aspecto de pantalla (16:9 / 576x324 para escalar 2x perfecto a 1152x648)
-- Usamos 'bilinear' para muestreo suave inicial antes de la cuantización
local target_w = 576
local target_h = 324

spr:resize(target_w, target_h)

-- 2. Convertir a Indexed con paleta estilizada y dithering
-- En Aseprite podemos generar una paleta óptima de 48 colores que conserva los tonos orgánicos (rojos carmesí, rosas carnosos, dorados/ocres y el cian de la medicina)
app.command.ChangePixelFormat{
    format="indexed",
    dithering="bayer8x8",
    maxColors=48
}

-- Guardar la versión nativa pixel art (576x324)
spr:saveCopyAs(output_dir .. "/nivel1_fondo_pixelart_576x324.png")

-- 3. También generar la versión escalada con Nearest Neighbor (interpolación de píxel exacto) a 1152x648 lista para usar a pantalla completa directa en Godot
spr:resize(1152, 648)
spr:saveCopyAs(output_dir .. "/nivel1_fondo_pixelart_1152x648.png")

spr:close()
print("Conversion Pixel Art completada con exito.")
