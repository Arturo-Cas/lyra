-- scripts/aseprite/convert_fondo_enfermo_opcion1.lua
-- Procesa 'Fondo nivel 1 enfermo.jpg' con la Opción 1: Pixel Art fino/suave de alta fidelidad

local input_path = "C:/Users/Arturo/Documents/Godot/lyra/Assets/Escenario/Referencias/Fondo nivel 1 enfermo.jpg"
local output_dir = "C:/Users/Arturo/Documents/Godot/lyra/sprites/Escenarios/NivelEnfermo"

local spr = app.open(input_path)
if not spr then
    print("ERROR: No se pudo abrir la imagen original.")
    return
end

-- 1. Reducimos a resolución intermedia fina: 576x324 (relación 16:9 exacta, escala 2x exacta a 1152x648)
-- Esto permite el doble de definición horizontal y vertical respecto a 384x216, conservando filamentos finos y bordes
spr:resize(576, 324)

-- 2. Cuantización a 128 colores con tramado Bayer 8x8 suave
app.command.ChangePixelFormat{
    format="indexed",
    dithering="bayer8x8",
    maxColors=128
}

-- Guardar versión nativa (576x324)
spr:saveCopyAs(output_dir .. "/fondo_nivel_enfermo_pixelart_576x324.png")

-- 3. Escalado limpio 2x por Nearest Neighbor para visualización pixel art perfecta en 1152x648
spr:resize(1152, 648)
spr:saveCopyAs(output_dir .. "/fondo_nivel_enfermo_pixelart_1152x648.png")

spr:close()

print("Fondo enfermo procesado con exito en alta fidelidad (576x324 / 128 colores).")
