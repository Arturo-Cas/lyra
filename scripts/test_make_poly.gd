extends MainLoop

func _process(_delta):
	print("--- PROBANDO MAKE_POLYGONS_FROM_OUTLINES ---")
	for lvl_num in [6, 7, 8, 9, 10]:
		var scene_res = load("res://escenas/Nivel%d.tscn" % lvl_num)
		var scene = scene_res.instantiate()
		var nav_reg: NavigationRegion2D = scene.get_node("RegionNavegacion")
		var np: NavigationPolygon = nav_reg.navigation_polygon
		print("Nivel %d ANTES: vertices=%d, polygons=%d" % [lvl_num, np.get_vertices().size(), np.get_polygon_count()])
		
		# Probar make_polygons_from_outlines
		np.make_polygons_from_outlines()
		print("Nivel %d DESPUES: vertices=%d, polygons=%d" % [lvl_num, np.get_vertices().size(), np.get_polygon_count()])
		for p in range(np.get_polygon_count()):
			var poly = np.get_polygon(p)
			print("  Poly %d: %s" % [p, str(poly)])
	return true
