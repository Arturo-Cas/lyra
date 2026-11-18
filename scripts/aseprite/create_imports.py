import os
import hashlib

files = [
    ('fondo_mundo3_pixelart_1152x648.png', 'uid://m3fondo1152x648'),
    ('limite_mundo3_pixelart_1152x648.png', 'uid://m3limite1152x64'),
    ('pilar_mundo3_pixelart.png', 'uid://m3pilar1152x648')
]

dir_path = r'C:\Users\Arturo\Documents\Godot\lyra\sprites\Escenarios\Mundo3'
for fname, uid in files:
    full_path = os.path.join(dir_path, fname)
    res_path = f'res://sprites/Escenarios/Mundo3/{fname}'
    md5 = hashlib.md5(res_path.encode('utf-8')).hexdigest()
    ctex_path = f'res://.godot/imported/{fname}-{md5}.ctex'
    content = f'''[remap]

importer="texture"
type="CompressedTexture2D"
uid="{uid}"
path="{ctex_path}"
metadata={{
"vram_texture": false
}}

[deps]

source_file="{res_path}"
dest_files=["{ctex_path}"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
'''
    import_path = full_path + '.import'
    with open(import_path, 'w', encoding='utf-8') as f:
        f.write(content)
    print('Created:', import_path)
