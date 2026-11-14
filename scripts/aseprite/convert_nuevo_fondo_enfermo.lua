-- scripts/aseprite/convert_nuevo_fondo_enfermo.lua
local input_path = "C:/Users/Arturo/Documents/Godot/lyra/Assets/Escenario/Referencias/Fondo nivel 1 enfermo sin jeringa 2.jpg"
local output_dir = "C:/Users/Arturo/Documents/Godot/lyra/sprites/Escenarios/NivelEnfermo"

local spr = app.open(input_path)
if not spr then
    print("ERROR: No se pudo abrir la nueva imagen: " .. input_path)
    return
end

print("Imagen abierta. Dimensiones originales: " .. spr.width .. "x" .. spr.height)

-- 1. Reducir a resolucion pixel art intermedia 576x324 (16:9, escala 2x exacta a 1152x648)
spr:resize(576, 324)

-- 2. Cuantizacion con paleta optimizada y tramado Bayer 8x8
app.command.ChangePixelFormat{
    format="indexed",
    dithering="bayer8x8",
    maxColors=64
}

-- Guardar copia nativa 576x324
spr:saveCopyAs(output_dir .. "/fondo_nivel_enfermo_pixelart_576x324.png")

-- 3. Escalado limpio 2x por Nearest Neighbor para Godot (1152x648)
spr:resize(1152, 648)
spr:saveCopyAs(output_dir .. "/fondo_nivel_enfermo_pixelart_1152x648.png")

spr:close()
print("Nuevo fondo procesado con exito.")
