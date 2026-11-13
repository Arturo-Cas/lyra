
-- Generar sprite animado de la moneda: Chispa de ATP / Bio-Llama Dorada (6 frames, 32x32)
local spr = Sprite(32, 32, ColorMode.RGB)
local num_frames = 6
for i = 2, num_frames do
    spr:newFrame()
end

-- Paleta de colores cálidos y dorados para la bio-llama mitocondrial
local c_black = Color{r=15, g=10, b=5, a=255}
local c_dark_amber = Color{r=130, g=65, b=10, a=255}
local c_amber = Color{r=200, g=115, b=15, a=255}
local c_gold = Color{r=255, g=185, b=25, a=255}
local c_bright_gold = Color{r=255, g=225, b=70, a=255}
local c_core_white = Color{r=255, g=255, b=200, a=255}
local c_mote = Color{r=255, g=240, b=140, a=220}

local function draw_flame(frame_idx)
    app.activeFrame = spr.frames[frame_idx]
    local img = Image(32, 32, ColorMode.RGB)
    
    -- Oscilación y altura de la llama según frame
    local f = frame_idx - 1
    local tip_y = 6 + (f % 3)
    local tip_x = 16 + math.floor(math.sin(f * 1.05) * 2)
    local left_swell = math.floor(math.sin(f * 0.8) * 1.5)
    local right_swell = math.floor(math.cos(f * 0.8) * 1.5)

    -- Capa 1: Silueta exterior / contorno oscuro
    for y = 7, 26 do
        local progress = (y - 7) / 19.0
        local radius = 8.5 * math.sin(progress * 3.14159)
        local min_x = math.floor(16 - radius + (progress < 0.4 and left_swell or 0))
        local max_x = math.ceil(16 + radius + (progress < 0.4 and right_swell or 0))
        for x = min_x - 1, max_x + 1 do
            img:drawPixel(x, y, c_black)
        end
    end
    -- Punta superior
    img:drawPixel(tip_x, tip_y - 1, c_black)
    img:drawPixel(tip_x - 1, tip_y, c_black)
    img:drawPixel(tip_x + 1, tip_y, c_black)
    img:drawPixel(tip_x, tip_y, c_dark_amber)

    -- Capa 2: Resplandor ámbar exterior
    for y = 8, 25 do
        local progress = (y - 8) / 17.0
        local radius = 7.5 * math.sin(progress * 3.14159)
        local min_x = math.floor(16 - radius)
        local max_x = math.ceil(16 + radius)
        for x = min_x, max_x do
            img:drawPixel(x, y, c_amber)
        end
    end

    -- Capa 3: Cuerpo dorado brillante
    for y = 10, 24 do
        local progress = (y - 10) / 14.0
        local radius = 5.5 * math.sin(progress * 3.14159)
        local min_x = math.floor(16 - radius)
        local max_x = math.ceil(16 + radius)
        for x = min_x, max_x do
            img:drawPixel(x, y, c_gold)
        end
    end

    -- Capa 4: Zona interna de energía
    for y = 13, 22 do
        local progress = (y - 13) / 9.0
        local radius = 3.5 * math.sin(progress * 3.14159)
        local min_x = math.floor(16 - radius)
        local max_x = math.ceil(16 + radius)
        for x = min_x, max_x do
            img:drawPixel(x, y, c_bright_gold)
        end
    end

    -- Capa 5: Núcleo celular denso / chispa central blanca
    for y = 15, 19 do
        local progress = (y - 15) / 4.0
        local radius = 2.0 * math.sin(progress * 3.14159)
        local min_x = math.floor(16 - radius)
        local max_x = math.ceil(16 + radius)
        for x = min_x, max_x do
            img:drawPixel(x, y, c_core_white)
        end
    end

    -- Micro-chispas desprendiéndose hacia arriba
    local mote1_y = (20 - (f * 3)) % 22 + 4
    local mote1_x = 16 + math.floor(math.sin(f * 1.5) * 5)
    img:drawPixel(mote1_x, mote1_y, c_mote)

    local mote2_y = (15 - (f * 3 + 4)) % 22 + 4
    local mote2_x = 16 - math.floor(math.cos(f * 1.2) * 6)
    img:drawPixel(mote2_x, mote2_y, c_bright_gold)

    spr.cels[frame_idx].image = img
end

for i = 1, num_frames do
    draw_flame(i)
    spr.frames[i].duration = 0.1
end

-- Guardar icono estático (frame 1)
app.activeFrame = spr.frames[1]
spr:saveCopyAs('sprites/Items/Moneda/chispa_atp.png')

-- Guardar spritesheet animado
app.command.ExportSpriteSheet{
    ui=false,
    type=SpriteSheetType.HORIZONTAL,
    textureFilename='sprites/Items/Moneda/chispa_atp_spritesheet.png',
    dataFilename='sprites/Items/Moneda/chispa_atp.json'
}

-- Guardar cada frame individual para SpriteFrames de Godot
for i = 1, num_frames do
    app.activeFrame = spr.frames[i]
    spr:saveCopyAs(string.format('sprites/Items/Moneda/frame_%02d.png', i - 1))
end

spr:close()
print('Aseprite ATP Coin export done!')
