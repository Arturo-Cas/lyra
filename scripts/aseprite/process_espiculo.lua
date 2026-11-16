
local spr = app.open('sprites/Enemigos/Espiculo/espiculo_base_sheet.png')
if spr then
    app.command.ChangePixelFormat{
        format='indexed',
        dithering='none',
        maxColors=32
    }
    app.command.ChangePixelFormat{ format='rgb' }
    spr:saveCopyAs('sprites/Enemigos/Espiculo/espiculo_spritesheet.png')
    spr:close()
    print('Espiculo sheet processed with Aseprite.')
end

local mina = app.open('sprites/Enemigos/Espiculo/mina_base.png')
if mina then
    app.command.ChangePixelFormat{
        format='indexed',
        dithering='none',
        maxColors=24
    }
    app.command.ChangePixelFormat{ format='rgb' }
    mina:saveCopyAs('sprites/Enemigos/Espiculo/mina_espiculo.png')
    mina:close()
    print('Mina processed with Aseprite.')
end
