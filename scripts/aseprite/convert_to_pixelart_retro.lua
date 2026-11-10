-- scripts/aseprite/convert_to_pixelart_retro.lua
-- Genera versiones más pixeladas (estilo retro / 16-bit marcado) a resoluciones clásicas (384x216 y 288x162)

local input_path = "C:/Users/Arturo/.gemini/antigravity/brain/064ed210-b124-4a7a-9d5f-16dc2a6d7ab7/.user_uploaded/media_1794170492587_f3a2585c.jpg"
local output_dir = "C:/Users/Arturo/Documents/Respaldo godot/Assets escenarios/Nivel 1"

-- Version 1: 384x216 (Escala 3x a 1152x648) - Pixelado marcado retro muy legible
local spr1 = app.open(input_path)
if spr1 then
    spr1:resize(384, 216)
    app.command.ChangePixelFormat{
        format="indexed",
        dithering="bayer4x4",
        maxColors=32
    }
    spr1:saveCopyAs(output_dir .. "/nivel1_fondo_pixelart_mas_pixelado_384x216.png")
    
    -- Escalado con píxeles definidos (Nearest Neighbor) a 1152x648 para ver o montar directo en Godot
    spr1:resize(1152, 648)
    spr1:saveCopyAs(output_dir .. "/nivel1_fondo_pixelart_mas_pixelado_1152x648.png")
    spr1:close()
end

-- Version 2: 288x162 (Escala 4x a 1152x648) - Pixelado pronunciado estilo 8-bit/GBA
local spr2 = app.open(input_path)
if spr2 then
    spr2:resize(288, 162)
    app.command.ChangePixelFormat{
        format="indexed",
        dithering="bayer4x4",
        maxColors=24
    }
    spr2:saveCopyAs(output_dir .. "/nivel1_fondo_pixelart_muy_pixelado_288x162.png")
    
    spr2:resize(1152, 648)
    spr2:saveCopyAs(output_dir .. "/nivel1_fondo_pixelart_muy_pixelado_1152x648.png")
    spr2:close()
end

print("Generadas exitosamente las versiones con mayor pixelado.")
