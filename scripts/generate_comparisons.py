import cv2
import numpy as np
import scripts.generate_visual_verifications as g

M_canonical = np.array([
    [1152.0 / 1024.0, 0.0, 0.0],
    [0.0, 648.0 / 512.0, -21.0 * (648.0 / 512.0)]
], dtype=np.float32)
M_inv = cv2.invertAffineTransform(M_canonical)

images = [
    ('Nivel 1', r'C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795389568168_9e85d98e.jpg'),
    ('Niveles 2 al 4', r'C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795389710269_83c11643.jpg'),
    ('Nivel 6', r'C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795389885462_9cc79521.jpg'),
    ('Nivel 7 y 8', r'C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795390031445_fc5f626f.jpg')
]

for name, shot_path in images:
    shot = cv2.imread(shot_path)
    poly = g.polygons_extracted[name]
    poly_shot = cv2.transform(poly.reshape(-1, 1, 2).astype(np.float32), M_inv).reshape(-1, 2).astype(np.int32)
    comp = shot.copy()
    cv2.polylines(comp, [poly_shot], True, (255, 0, 255), 2)
    out_comp = f"compare_{name.replace(' ', '_')}.png"
    cv2.imwrite(out_comp, comp)
    print(f"Guardado {out_comp} para comparar trazo de usuario vs polígono.")
