extends MainLoop

func _process(_delta):
	print("--- GENERADOR DE RECURSOS NAVIGATIONPOLYGON COMPLETOS ---")
	
	var data = {
		"Nivel1": PackedVector2Array([
			Vector2(1150.0, 455.6), Vector2(1039.5, 412.6), Vector2(1014.8, 365.8),
			Vector2(1018.1, 340.5), Vector2(738.0, 327.8), Vector2(423.0, 351.8),
			Vector2(406.1, 375.9), Vector2(396.0, 363.2), Vector2(408.4, 349.3),
			Vector2(266.6, 340.5), Vector2(228.4, 358.2), Vector2(166.5, 358.2),
			Vector2(5.6, 429.0), Vector2(54.0, 506.2), Vector2(145.1, 524.0),
			Vector2(271.1, 605.0), Vector2(364.5, 640.4), Vector2(867.4, 631.5),
			Vector2(905.6, 573.3), Vector2(940.5, 549.3), Vector2(1032.8, 516.4),
			Vector2(1147.5, 503.7)
		]),
		"Nivel2_4": PackedVector2Array([
			Vector2(0.0, 417.7), Vector2(74.2, 564.5), Vector2(162.0, 592.3),
			Vector2(214.9, 635.3), Vector2(921.4, 634.1), Vector2(955.1, 598.6),
			Vector2(982.1, 597.4), Vector2(995.6, 579.7), Vector2(1005.8, 591.0),
			Vector2(1020.4, 569.5), Vector2(1024.9, 584.7), Vector2(1063.1, 579.7),
			Vector2(1081.1, 558.1), Vector2(1046.2, 474.6), Vector2(1059.8, 426.5),
			Vector2(977.6, 339.2), Vector2(408.4, 335.4), Vector2(273.4, 348.0),
			Vector2(235.1, 368.3), Vector2(164.2, 370.8), Vector2(160.9, 383.5),
			Vector2(153.0, 374.6), Vector2(64.1, 416.4)
		]),
		"Nivel6": PackedVector2Array([
			Vector2(2.2, 386.0), Vector2(9.0, 640.4), Vector2(1121.6, 641.7),
			Vector2(1150.9, 618.9), Vector2(1138.5, 317.7), Vector2(1006.9, 307.5),
			Vector2(783.0, 346.8), Vector2(695.2, 345.5), Vector2(434.2, 294.9),
			Vector2(337.5, 292.4), Vector2(87.8, 344.2)
		]),
		"Nivel7_8": PackedVector2Array([
			Vector2(1134.0, 325.3), Vector2(1030.5, 312.6), Vector2(750.4, 353.1),
			Vector2(357.8, 312.6), Vector2(88.9, 396.1), Vector2(21.4, 436.6),
			Vector2(9.0, 463.2), Vector2(9.0, 626.5), Vector2(307.1, 629.0),
			Vector2(335.2, 644.2), Vector2(1140.8, 630.3)
		]),
		"Nivel9_10": PackedVector2Array([
			Vector2(0, 242), Vector2(45, 248), Vector2(90, 260), Vector2(135, 265),
			Vector2(180, 272), Vector2(225, 274), Vector2(270, 280), Vector2(315, 288),
			Vector2(360, 290), Vector2(405, 292), Vector2(450, 302), Vector2(495, 308),
			Vector2(540, 318), Vector2(585, 330), Vector2(630, 328), Vector2(675, 338),
			Vector2(720, 342), Vector2(765, 352), Vector2(810, 355), Vector2(855, 362),
			Vector2(900, 370), Vector2(945, 372), Vector2(990, 378), Vector2(1035, 385),
			Vector2(1080, 396), Vector2(1125, 404), Vector2(1152, 410), Vector2(1152, 648),
			Vector2(0, 648)
		])
	}
	
	for key in data.keys():
		var outline: PackedVector2Array = data[key]
		var np = NavigationPolygon.new()
		np.add_outline(outline)
		np.make_polygons_from_outlines()
		
		print("\n===============================")
		print("RESOURCE FORMAT FOR: ", key)
		print("===============================")
		
		# Generar string de vertices
		var verts_str = "vertices = PackedVector2Array("
		var verts = np.get_vertices()
		for i in range(verts.size()):
			var v = verts[i]
			verts_str += str(v.x) + ", " + str(v.y)
			if i < verts.size() - 1:
				verts_str += ", "
		verts_str += ")"
		print(verts_str)
		
		# Generar string de polygons
		var polys_str = "polygons = Array[PackedInt32Array](["
		for p in range(np.get_polygon_count()):
			var poly = np.get_polygon(p)
			polys_str += "PackedInt32Array("
			for pi in range(poly.size()):
				polys_str += str(poly[pi])
				if pi < poly.size() - 1:
					polys_str += ", "
			polys_str += ")"
			if p < np.get_polygon_count() - 1:
				polys_str += ", "
		polys_str += "])"
		print(polys_str)
		
		# Generar string de outlines
		var outline_str = "outlines = Array[PackedVector2Array]([PackedVector2Array("
		for i in range(outline.size()):
			var o = outline[i]
			outline_str += str(o.x) + ", " + str(o.y)
			if i < outline.size() - 1:
				outline_str += ", "
		outline_str += ")])"
		print(outline_str)
	
	return true
