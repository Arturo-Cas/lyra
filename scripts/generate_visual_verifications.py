import cv2
import numpy as np

M_canonical = np.array([
    [1152.0 / 1024.0, 0.0, 0.0],
    [0.0, 648.0 / 512.0, -21.0 * (648.0 / 512.0)]
], dtype=np.float32)

images = [
    ("Nivel 1", r"C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795389568168_9e85d98e.jpg", r"sprites\Escenarios\Nivel1\nuevo_fondo_nivel1_pixelart_medio_1152x648.png"),
    ("Niveles 2 al 4", r"C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795389710269_83c11643.jpg", r"sprites\Escenarios\NivelEnfermo\fondo_nivel_enfermo_pixelart_1152x648.png"),
    ("Nivel 6", r"C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795389885462_9cc79521.jpg", r"sprites\Escenarios\Mundo2\fondo_nivel6_1152x648.png"),
    ("Nivel 7 y 8", r"C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795390031445_fc5f626f.jpg", r"sprites\Escenarios\Mundo2\fondo_nivel7_1152x648.png"),
]

polygons_extracted = {}

for name, shot_path, bg_path in images:
    shot = cv2.imread(shot_path)
    bg = cv2.imread(bg_path)
    
    # Extract green line
    hsv = cv2.cvtColor(shot, cv2.COLOR_BGR2HSV)
    green_mask = cv2.inRange(hsv, np.array([35, 100, 100]), np.array([85, 255, 255]))
    
    # Close any small gaps
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    dilated = cv2.dilate(green_mask, kernel, iterations=2)
    
    # Flood-fill outside from corners
    h, w = dilated.shape
    flood = np.zeros((h+2, w+2), np.uint8)
    filled = (255 - dilated).copy()
    for seed in [(0, 0), (w-1, 0), (0, h-1), (w-1, h-1), (w//2, 0)]:
        cv2.floodFill(filled, flood, seed, 0)
    
    walkable_mask = cv2.bitwise_or(filled, green_mask)
    
    contours, _ = cv2.findContours(walkable_mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    largest = max(contours, key=cv2.contourArea)
    
    # Simplify with tolerance that preserves curves well
    epsilon = 0.0035 * cv2.arcLength(largest, True)
    approx = cv2.approxPolyDP(largest, epsilon, True)
    
    # Transform to 1152x648 using M_canonical
    pts_shot = approx.astype(np.float32)
    pts_bg = cv2.transform(pts_shot, M_canonical).reshape(-1, 2)
    
    # Clamp
    pts_bg[:, 0] = np.clip(pts_bg[:, 0], 0, 1152)
    pts_bg[:, 1] = np.clip(pts_bg[:, 1], 0, 648)
    pts_bg = np.round(pts_bg, 1)
    
    polygons_extracted[name] = pts_bg
    
    # Render overlay on BG
    vis = bg.copy()
    overlay = bg.copy()
    pts_int = pts_bg.astype(np.int32).reshape((-1, 1, 2))
    cv2.fillPoly(overlay, [pts_int], (0, 200, 0))
    cv2.addWeighted(overlay, 0.45, vis, 0.55, 0, vis)
    cv2.polylines(vis, [pts_int], True, (0, 255, 0), 3)
    for idx, p in enumerate(pts_int):
        cv2.circle(vis, tuple(p[0]), 5, (0, 0, 255), -1)
        cv2.putText(vis, str(idx), (p[0][0] + 4, p[0][1] - 4), cv2.FONT_HERSHEY_SIMPLEX, 0.4, (255, 255, 255), 1)
    
    out_name = f"verify_{name.replace(' ', '_')}.png"
    cv2.imwrite(out_name, vis)
    print(f"=== {name} ({len(pts_bg)} puntos) guardado en {out_name} ===")

