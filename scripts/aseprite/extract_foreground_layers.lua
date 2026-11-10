-- scripts/aseprite/extract_foreground_layers.lua
-- Script automatizado para Aseprite ejecutado en modo batch o GUI

local input_path = "C:/Users/Arturo/.gemini/antigravity/brain/064ed210-b124-4a7a-9d5f-16dc2a6d7ab7/.user_uploaded/media_1794170492587_f3a2585c.jpg"
local output_dir = "C:/Users/Arturo/Documents/Respaldo godot/Assets escenarios/Nivel 1"

local spr = app.activeSprite
if not spr then
    spr = app.open(input_path)
end

if not spr then
    print("Error: No se pudo abrir la imagen de entrada.")
    return
end

local w = spr.width
local h = spr.height

local base_layer = spr.layers[1]
local base_cel = base_layer:cel(1)
local src_img = base_cel.image

local spec = spr.spec
local img_left_organ   = Image(spec)
local img_right_cells  = Image(spec)
local img_top_veins    = Image(spec)
local img_side_vein    = Image(spec)
local img_background   = Image(spec)

local function get_rgb(pixel)
    return app.pixelColor.rgbaR(pixel), app.pixelColor.rgbaG(pixel), app.pixelColor.rgbaB(pixel)
end

-- 1. Esquina inferior izquierda (masa orgánica y ramitas doradas)
local function is_fg_left(x, y)
    if x <= 220 and y >= (545 + (x * 0.45)) then
        return true
    end
    if x > 220 and x <= 285 and y >= (645 + (x - 220) * 0.5) then
        return true
    end
    -- Ramita seca dorada saliendo del órgano
    if x >= 250 and x <= 360 and y >= 615 and y <= 660 then
        local p = src_img:getPixel(x, y)
        local r, g, b = get_rgb(p)
        if r > 110 and g > 70 and b < 70 and g > b then
            return true
        end
    end
    -- Borde de vena inferior izquierda
    if x <= 50 and y >= 475 and y <= 620 then
        local p = src_img:getPixel(x, y)
        local r, g, b = get_rgb(p)
        if (r > 60 and g < 30 and b < 30) or (r > 100 and g < 50) then
            return true
        end
    end
    return false
end

-- 2. Esquina inferior derecha (células esferoidales / membrana)
local function is_fg_right(x, y)
    if x >= 760 and y >= 560 then
        local dx = x - 760
        local boundary_y = 660 - (dx * 0.38)
        if y >= boundary_y then
            return true
        end
    end
    if x >= 930 and y >= 500 then
        local p = src_img:getPixel(x, y)
        local r, g, b = get_rgb(p)
        if r > 70 and g < 35 and b < 35 then
            return true
        end
    end
    return false
end

-- 3. Vena cilíndrica frontal del techo y ramificaciones
local function is_fg_top_veins(x, y)
    if x >= 530 and x <= 830 and y <= 150 then
        local mid_y = 60 + 50 * math.sin(((x - 530) / 300) * 3.14159)
        if math.abs(y - mid_y) <= 38 then
            return true
        end
    end
    if x >= 680 and x <= 830 and y >= 50 and y <= 215 then
        local p = src_img:getPixel(x, y)
        local r, g, b = get_rgb(p)
        if r > 95 and g > 55 and (g - b) > 15 then
            return true
        end
    end
    return false
end

-- 4. Vena vertical derecha
local function is_fg_side_vein(x, y)
    if x >= 840 and x <= 950 and y >= 110 and y <= 480 then
        local p = src_img:getPixel(x, y)
        local r, g, b = get_rgb(p)
        if r > 65 and g < 45 and b < 45 then
            return true
        end
    end
    if x >= 870 and x <= 1010 and y >= 60 and y <= 170 then
        local p = src_img:getPixel(x, y)
        local r, g, b = get_rgb(p)
        if (r > 100 and g > 60 and (g - b) > 15) or (r > 70 and g < 35 and b < 35) then
            return true
        end
    end
    return false
end

-- Clasificar cada pixel
for it in src_img:pixels() do
    local x = it.x
    local y = it.y
    local col = it()

    if is_fg_left(x, y) then
        img_left_organ:drawPixel(x, y, col)
    elseif is_fg_right(x, y) then
        img_right_cells:drawPixel(x, y, col)
    elseif is_fg_top_veins(x, y) then
        img_top_veins:drawPixel(x, y, col)
    elseif is_fg_side_vein(x, y) then
        img_side_vein:drawPixel(x, y, col)
    else
        img_background:drawPixel(x, y, col)
    end
end

local function export_image(img, file_name)
    local temp_spr = Sprite(w, h, spr.colorMode)
    if #spr.palettes > 0 then
        temp_spr:setPalette(spr.palettes[1])
    end
    local l = temp_spr.layers[1]
    temp_spr:newCel(l, 1, img, Point(0, 0))
    local out_path = output_dir .. "/" .. file_name
    temp_spr:saveCopyAs(out_path)
    temp_spr:close()
    print("Exportado: " .. out_path)
end

print("Iniciando exportacion...")
export_image(img_left_organ,  "foreground_left.png")
export_image(img_right_cells, "foreground_right.png")
export_image(img_top_veins,   "foreground_veins.png")
export_image(img_side_vein,   "foreground_side.png")
export_image(img_background,  "background_base.png")

print("Exportacion completada exitosamente.")
