-- scripts/aseprite/convert_nuevo_fondo_pixelart_medio.lua
-- Procesa 'Nuevo fondo nivel 1.jpg' a Pixel Art medio conservando calidad y detalles para Godot

local input_path = "C:/Users/Arturo/Documents/Godot/lyra/Assets/Escenario/Referencias/Nuevo fondo nivel 1.jpg"
local output_dir = "C:/Users/Arturo/Documents/Godot/lyra/Assets/Escenario/Referencias/Nivel 1"

local spr = app.open(input_path)
if not spr then
    print("Error: No se pudo abrir la imagen.")
    return
end

-- 1. Redimensionamos a resolución intermedia pixel art (384x216, relación 16:9, escala 3x exacta a 1152x648)
-- Esto da un "pixelado medio": ni muy fino (alta resolución) ni muy grueso/chunky, manteniendo alta legibilidad
spr:resize(384, 216)

-- 2. Cuantización de paleta con dithering suave (Bayer 8x8 con 64 colores)
-- Preserva los degradados de la pared celular, el lecho vascular, los glóbulos y la aguja sin perder nitidez
app.command.ChangePixelFormat{
    format="indexed",
    dithering="bayer8x8",
    maxColors=64
}

-- Guardar versión nativa (384x216)
spr:saveCopyAs(output_dir .. "/nuevo_fondo_nivel1_pixelart_medio_384x216.png")

-- 3. Escalado limpio 3x con interpolación Nearest Neighbor (sin desenfoque) a 1152x648
spr:resize(1152, 648)
spr:saveCopyAs(output_dir .. "/nuevo_fondo_nivel1_pixelart_medio_1152x648.png")

spr:close()

-- También generamos una variante a 480x270 (escala 2.4x / 48 colores) como opción intermedia-fina
local spr2 = app.open(input_path)
if spr2 then
    spr2:resize(480, 270)
    app.command.ChangePixelFormat{
        format="indexed",
        dithering="bayer8x8",
        maxColors=64
    }
    spr2:resize(1152, 648)
    spr2:saveCopyAs(output_dir .. "/nuevo_fondo_nivel1_pixelart_medio_suave_1152x648.png")
    spr2:close()
end

print("Procesamiento de nuevo fondo finalizado con exito.")
