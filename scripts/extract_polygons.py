import cv2
import numpy as np
import os

images_info = [
    {
        "name": "Nivel 1",
        "shot": r"C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795389568168_9e85d98e.jpg",
        "bg": r"sprites\Escenarios\Nivel1\nuevo_fondo_nivel1_pixelart_medio_1152x648.png",
        "out": "debug_walkable_nivel1.png"
    },
    {
        "name": "Niveles 2 al 4",
        "shot": r"C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795389710269_83c11643.jpg",
        "bg": r"sprites\Escenarios\NivelEnfermo\fondo_nivel_enfermo_pixelart_1152x648.png",
        "out": "debug_walkable_nivel2_4.png"
    },
    {
        "name": "Nivel 6",
        "shot": r"C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795389885462_9cc79521.jpg",
        "bg": r"sprites\Escenarios\Mundo2\fondo_nivel6_1152x648.png",
        "out": "debug_walkable_nivel6.png"
    },
    {
        "name": "Nivel 7 y 8",
        "shot": r"C:\Users\Arturo\.gemini\antigravity\brain\f3b9a365-4545-44b5-9b4e-810a816c6222\.user_uploaded\media_1795390031445_fc5f626f.jpg",
        "bg": r"sprites\Escenarios\Mundo2\fondo_nivel7_1152x648.png",
        "out": "debug_walkable_nivel7_8.png"
    }
]

sift = cv2.SIFT_create()

results = {}

for item in images_info:
    print(f"\n==================== Procesando {item['name']} ====================")
    shot_bgr = cv2.imread(item["shot"])
    bg_bgr = cv2.imread(item["bg"])
    
    # 1. Feature matching between shot and bg
    kp1, des1 = sift.detectAndCompute(shot_bgr, None)
    kp2, des2 = sift.detectAndCompute(bg_bgr, None)
    
    bf = cv2.BFMatcher()
    matches = bf.knnMatch(des1, des2, k=2)
    good = [m for m, n in matches if m.distance < 0.75 * n.distance]
    
    src_pts = np.float32([kp1[m.queryIdx].pt for m in good]).reshape(-1, 1, 2)
    dst_pts = np.float32([kp2[m.trainIdx].pt for m in good]).reshape(-1, 1, 2)
    
    M, inliers = cv2.estimateAffine2D(src_pts, dst_pts, cv2.RANSAC)
    print(f"Matches: {len(good)}, Inliers: {np.sum(inliers)}")
    print("M:\n", M)
    
    # 2. Detect green line in shot
    hsv = cv2.cvtColor(shot_bgr, cv2.COLOR_BGR2HSV)
    green_mask = cv2.inRange(hsv, np.array([35, 100, 100]), np.array([85, 255, 255]))
    
    # Dilate green line to close small gaps in drawing
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    dilated = cv2.dilate(green_mask, kernel, iterations=2)
    
    # Flood-fill outside from (0,0) and borders
    h, w = dilated.shape
    flood = np.zeros((h+2, w+2), np.uint8)
    filled = (255 - dilated).copy()
    cv2.floodFill(filled, flood, (0, 0), 0)
    cv2.floodFill(filled, flood, (w-1, 0), 0)
    cv2.floodFill(filled, flood, (0, h-1), 0)
    cv2.floodFill(filled, flood, (w-1, h-1), 0)
    
    # Also include the green boundary itself into the walkable interior:
    # OR filled with green_mask so the boundary is the outer edge of the green stroke
    walkable_mask = cv2.bitwise_or(filled, green_mask)
    
    # Find outer contour of walkable region
    contours, _ = cv2.findContours(walkable_mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    largest_contour = max(contours, key=cv2.contourArea)
    print(f"Contorno exterior: puntos={len(largest_contour)}, area={cv2.contourArea(largest_contour)}")
    
    # Simplify polygon using approxPolyDP
    epsilon = 0.005 * cv2.arcLength(largest_contour, True)
    approx = cv2.approxPolyDP(largest_contour, epsilon, True)
    print(f"Puntos simplificados: {len(approx)}")
    
    # Transform points to 1152x648 BG space
    pts_shot = approx.astype(np.float32)
    pts_bg = cv2.transform(pts_shot, M).reshape(-1, 2)
    
    # Clamp to valid screen bounds [0..1152], [0..648]
    pts_bg[:, 0] = np.clip(pts_bg[:, 0], 0, 1152)
    pts_bg[:, 1] = np.clip(pts_bg[:, 1], 0, 648)
    
    # Round to 1 decimal place or integer
    pts_bg = np.round(pts_bg, 1)
    results[item["name"]] = pts_bg
    
    print(f"Coordenadas en BG ({len(pts_bg)} vertices):")
    for pt in pts_bg:
        print(f"  Vector2({pt[0]:.1f}, {pt[1]:.1f}),")
    
    # Draw on BG to verify visual alignment
    debug_img = bg_bgr.copy()
    overlay = bg_bgr.copy()
    pts_int = pts_bg.astype(np.int32).reshape((-1, 1, 2))
    cv2.fillPoly(overlay, [pts_int], (0, 220, 0))
    cv2.addWeighted(overlay, 0.4, debug_img, 0.6, 0, debug_img)
    cv2.polylines(debug_img, [pts_int], True, (0, 255, 0), 2)
    for p in pts_int:
        cv2.circle(debug_img, tuple(p[0]), 4, (0, 0, 255), -1)
    
    cv2.imwrite(item["out"], debug_img)
    print(f"Imagen de verificación guardada en: {item['out']}")
