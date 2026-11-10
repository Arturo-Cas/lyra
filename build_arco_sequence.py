import os
from PIL import Image

# -------------------------------------------------------------------------
# BUILD SECUENCIA ATAQUE ARCO LYRA (48x48 NEAREST NEIGHBOR)
# -------------------------------------------------------------------------

SRC_DIR = "Assets/Heroes/LyraChibi/Referencias/Secuencia ataque arco Lyra"
OUT_DIRS = [
    "Assets/Heroes/LyraChibi/SecuenciaAtaqueArco_48x48",
    "sprites/Heroes/LyraChibi/SecuenciaAtaqueArco_48x48",
]

for out_dir in OUT_DIRS:
    os.makedirs(out_dir, exist_ok=True)

# Frames mapping: source file -> sequential name, and eye coordinates
FRAMES_DATA = [
    {
        "src": "ezgif-frame-001.png",
        "seq_name": "frame_001.png",
        "orig_name": "ezgif-frame-001.png",
        "eyes": [(26, 20), (29, 21), (30, 21)],
        "connections": [],
    },
    {
        "src": "ezgif-frame-004.png",
        "seq_name": "frame_002.png",
        "orig_name": "ezgif-frame-004.png",
        "eyes": [(26, 20), (29, 21), (30, 21)],
        "connections": [],
    },
    {
        "src": "ezgif-frame-007.png",
        "seq_name": "frame_003.png",
        "orig_name": "ezgif-frame-007.png",
        "eyes": [(25, 21), (29, 21)],
        "connections": [((4, 24), (25, 20, 28))], # connect bow tip to limb
    },
    {
        "src": "ezgif-frame-009.png",
        "seq_name": "frame_004.png",
        "orig_name": "ezgif-frame-009.png",
        "eyes": [(25, 21), (29, 21)],
        "connections": [((4, 24), (25, 20, 28))], # connect bow tip to limb
    },
    {
        "src": "ezgif-frame-011.png",
        "seq_name": "frame_005.png",
        "orig_name": "ezgif-frame-011.png",
        "eyes": [(29, 21), (30, 21)],
        "connections": [
            ((3, 26), (25, 20, 28)), # connect outer bow tip
            ((20, 22), (35, 30, 38)), # string upper segment
            ((21, 29), (35, 30, 38)), # string lower segment
        ],
    },
    {
        "src": "ezgif-frame-015.png",
        "seq_name": "frame_006.png",
        "orig_name": "ezgif-frame-015.png",
        "eyes": [(29, 20), (32, 20), (33, 20)],
        "connections": [],
    },
    {
        "src": "ezgif-frame-020.png",
        "seq_name": "frame_007.png",
        "orig_name": "ezgif-frame-020.png",
        "eyes": [(29, 19), (32, 20), (33, 20)],
        "connections": [],
    },
]

# Scale: 720p square box [246, 0, 966, 720] -> 48x48 Nearest Neighbor (integer ratio 15:1)
BOX = (246, 0, 966, 720)

def is_bg(r, g, b):
    # Pure white or near-white background
    if min(r, g, b) >= 210:
        return True
    # Pale compression noise / light fringe
    if min(r, g, b) >= 170 and (max(r, g, b) - min(r, g, b) < 32):
        return True
    if min(r, g, b) >= 185 and max(r, g, b) < 220 and (max(r, g, b) - min(r, g, b) < 20):
        return True
    return False

def is_cyan_energy(r, g, b):
    # Cyan projectile energy trail
    return b > 210 and g > 190 and r < 210 and (b - r > 30)

processed_frames = []

for item in FRAMES_DATA:
    src_path = os.path.join(SRC_DIR, item["src"])
    im_raw = Image.open(src_path).convert("RGBA")
    
    # 1. Scaled with Nearest Neighbor strictly
    c_48 = im_raw.crop(BOX).resize((48, 48), Image.Resampling.NEAREST)
    pix = c_48.load()
    
    eye_set = set(item["eyes"])
    
    # 2. Extract character & eliminate background
    out = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    for y in range(48):
        for x in range(48):
            r, g, b, a = pix[x, y]
            
            if (x, y) in eye_set:
                # Reserved pure white strictly for eyes
                out.putpixel((x, y), (255, 255, 255, 255))
            elif is_bg(r, g, b):
                if is_cyan_energy(r, g, b):
                    out.putpixel((x, y), (r, g, b, 255))
                else:
                    out.putpixel((x, y), (0, 0, 0, 0))
            else:
                # Non-eye character pixel: strictly clamp away #FFFFFF
                if r >= 250 and g >= 250 and b >= 250:
                    r, g, b = 240, 235, 240
                out.putpixel((x, y), (r, g, b, 255))
                
    # 3. Clean face void inside hood around eyes
    for y in range(18, 23):
        for x in range(25, 35):
            if (x, y) not in eye_set and out.getpixel((x, y))[3] > 0:
                pr, pg, pb, pa = out.getpixel((x, y))
                if max(pr, pg, pb) < 45 or ((x, y) == (31, 20) and item["src"] == "ezgif-frame-001.png"):
                    out.putpixel((x, y), (10, 8, 14, 255))
                    
    # 4. Apply outline connections (bow limbs / string)
    for pos, col in item["connections"]:
        out.putpixel(pos, (col[0], col[1], col[2], 255))
        
    # 5. Sanitize perimeter outlines: close outlines and remove compression fade on borders
    out_pix = out.load()
    for y in range(48):
        for x in range(48):
            if out_pix[x, y][3] > 0 and (x, y) not in eye_set:
                # Check if it is a border pixel
                is_border = any(
                    x+dx < 0 or x+dx >= 48 or y+dy < 0 or y+dy >= 48 or out_pix[x+dx, y+dy][3] == 0
                    for dx, dy in [(-1,0), (1,0), (0,-1), (0,1)]
                )
                if is_border:
                    r, g, b, _ = out_pix[x, y]
                    # If this border pixel is a faded pale compression artifact
                    if min(r, g, b) > 130 and not is_cyan_energy(r, g, b):
                        # Close the dark outline
                        out.putpixel((x, y), (20, 14, 24, 255))
                        
    # 6. Verify constraints
    # A. Size must be 48x48
    assert out.size == (48, 48), f"Error: Size {out.size} != (48, 48)"
    
    # B. Pure white must be EXCLUSIVELY in the eyes
    pure_white_coords = [
        (x, y) for y in range(48) for x in range(48)
        if out.getpixel((x, y)) == (255, 255, 255, 255)
    ]
    for pt in pure_white_coords:
        assert pt in eye_set, f"Error: Non-eye pixel {pt} is pure white in {item['seq_name']}"
    assert len(pure_white_coords) == len(eye_set), f"Missing eye pixels in {item['seq_name']}"
    
    # C. Transparent background check
    assert out.getpixel((0, 0)) == (0, 0, 0, 0)
    assert out.getpixel((47, 0)) == (0, 0, 0, 0)
    assert out.getpixel((0, 47)) == (0, 0, 0, 0)
    assert out.getpixel((47, 47)) == (0, 0, 0, 0)
    
    processed_frames.append((item, out))

# -------------------------------------------------------------------------
# SAVE PROCESSED FILES
# -------------------------------------------------------------------------
for out_dir in OUT_DIRS:
    for item, img in processed_frames:
        # Save sequential filename (frame_001.png, frame_002.png, ...)
        p_seq = os.path.join(out_dir, item["seq_name"])
        img.save(p_seq)
        
        # Also save original filename alias (ezgif-frame-001.png, ...)
        p_orig = os.path.join(out_dir, item["orig_name"])
        img.save(p_orig)
        
    # Generate horizontal sprite sheet (7 frames * 48 = 336px wide by 48px high)
    sheet = Image.new("RGBA", (48 * len(processed_frames), 48), (0, 0, 0, 0))
    for idx, (_, img) in enumerate(processed_frames):
        sheet.paste(img, (idx * 48, 0))
    sheet_path = os.path.join(out_dir, "secuencia_ataque_arco_sheet.png")
    sheet.save(sheet_path)
    
    # Generate 4x preview for easy visual inspection
    preview = sheet.resize((sheet.width * 4, sheet.height * 4), Image.Resampling.NEAREST)
    preview.save(os.path.join(out_dir, "preview_secuencia_ataque_arco_4x.png"))
    
    print(f"Exported {len(processed_frames)} frames + sprite sheet to: {out_dir}")

print("All frames successfully processed and verified!")

