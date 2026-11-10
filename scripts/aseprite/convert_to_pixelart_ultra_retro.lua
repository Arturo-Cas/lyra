-- scripts/aseprite/convert_to_pixelart_ultra_retro.lua
-- Genera versiones ultra pixeladas (192x108 escala 6x y 144x81 escala 8x) con paletas reducidas

local input_path = "C:/Users/Arturo/.gemini/antigravity/brain/064ed210-b124-4a7a-9d5f-16dc2a6d7ab7/.user_uploaded/media_1794170492587_f3a2585c.jpg"
local output_dir = "C:/Users/Arturo/Documents/Respaldo godot/Assets escenarios/Nivel 1"

-- Nivel 1: 192x108 (Escala 6x a 1152x648) - Píxeles muy grandes, estilo retro NES / Game Boy Advance baja resolución
local spr1 = app.open(input_path)
if spr1 then
    spr1:resize(192, 108)
    app.command.ChangePixelFormat{
        format="indexed",
        dithering="bayer4x4",
        maxColors=16
    }
    spr1:saveCopyAs(output_dir .. "/nivel1_fondo_pixelart_ultra_192x108.png")
    
    -- Escalado directo 6x con Nearest Neighbor para previsualizar en pantalla completa
    spr1:resize(1152, 648)
    spr1:saveCopyAs(output_dir .. "/nivel1_fondo_pixelart_ultra_1152x648.png")
    spr1:close()
end

-- Nivel 2: 144x81 (Escala 8x a 1152x648) - Extremo píxel 'chunky', estilo pico-8 / micro-retro
local spr2 = app.open(input_path)
if spr2 then
    spr2:resize(144, 81)
    app.command.ChangePixelFormat{
        format="indexed",
        dithering="bayer2x2",
        maxColors=16
    }
    spr2:saveCopyAs(output_dir .. "/nivel1_fondo_pixelart_extremo_144x81.png")
    
    -- Escalado directo 8x con Nearest Neighbor
    spr2:resize(1152, 648)
    spr2:saveCopyAs(output_dir .. "/nivel1_fondo_pixelart_extremo_1152x648.png")
    spr2:close()
end

print("Versiones ultra y extremo pixeladas generadas exitosamente.")
