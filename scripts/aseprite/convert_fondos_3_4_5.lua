-- scripts/aseprite/convert_fondos_3_4_5.lua
-- Procesa 'Fondo nivel 1 enfermo.jpg' y 'Fondo para jefe mundo 1.jpg' al estilo Pixel Art establecido para Godot

local ref_dir = "C:/Users/Arturo/Documents/Godot/lyra/Assets/Escenario/Referencias"
local sprites_dir = "C:/Users/Arturo/Documents/Godot/lyra/sprites/Escenarios"

local function procesar_fondo(nombre_origen, carpeta_salida, nombre_base)
    local input_path = ref_dir .. "/" .. nombre_origen
    print("Abriendo: " .. input_path)
    local spr = app.open(input_path)
    if not spr then
        print("ERROR: No se pudo abrir: " .. input_path)
        return
    end

    local out_dir = sprites_dir .. "/" .. carpeta_salida

    -- 1. Redimensionar a resolución base pixel art 384x216 (16:9, escala exacta 3x para 1152x648)
    spr:resize(384, 216)

    -- 2. Cuantización de paleta con dithering Bayer 8x8 a 64 colores
    app.command.ChangePixelFormat{
        format="indexed",
        dithering="bayer8x8",
        maxColors=64
    }

    -- Guardar copia nativa 384x216
    local native_path = out_dir .. "/" .. nombre_base .. "_384x216.png"
    spr:saveCopyAs(native_path)
    print("Guardado: " .. native_path)

    -- 3. Escalado nítido Nearest Neighbor a 1152x648 para Godot
    spr:resize(1152, 648)
    local full_path = out_dir .. "/" .. nombre_base .. "_1152x648.png"
    spr:saveCopyAs(full_path)
    print("Guardado: " .. full_path)

    spr:close()
end

procesar_fondo("Fondo nivel 1 enfermo.jpg", "NivelEnfermo", "fondo_nivel_enfermo_pixelart")
procesar_fondo("Fondo para jefe mundo 1.jpg", "JefeMundo1", "fondo_jefe_mundo1_pixelart")

print("Conversion de fondos completada con exito.")
