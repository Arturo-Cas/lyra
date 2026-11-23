extends MainLoop

func _process(_delta):
	print("--- DESCOMPOSICION CONVEXA DE LOS 4 POLIGONOS ---")
	
	var polys = {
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
		])
	}
	
	for key in polys.keys():
		var outline: PackedVector2Array = polys[key]
		var np: NavigationPolygon = NavigationPolygon.new()
		np.add_outline(outline)
		np.make_polygons_from_outlines()
		print("\n*** ", key, " ***")
		print("Vertices: ", np.get_vertices().size(), " | Polygons: ", np.get_polygon_count())
		for i in range(np.get_polygon_count()):
			print("  Poly ", i, ": ", np.get_polygon(i))
	
	return true
