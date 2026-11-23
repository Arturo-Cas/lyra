extends MainLoop

func _process(_delta):
	print("--- PROBANDO TRIANGULACION Y DESCOMPOSICION CONVEXA ---")
	
	# Probar con un polígono cóncavo de prueba
	var outline = PackedVector2Array([
		Vector2(0, 395), Vector2(45, 363), Vector2(90, 350), Vector2(135, 334),
		Vector2(180, 323), Vector2(225, 312), Vector2(270, 306), Vector2(315, 298),
		Vector2(360, 295), Vector2(405, 295), Vector2(450, 305), Vector2(495, 312),
		Vector2(540, 322), Vector2(585, 332), Vector2(630, 338), Vector2(675, 345),
		Vector2(720, 343), Vector2(765, 344), Vector2(810, 340), Vector2(855, 337),
		Vector2(900, 329), Vector2(945, 321), Vector2(990, 310), Vector2(1035, 310),
		Vector2(1080, 310), Vector2(1125, 314), Vector2(1152, 323), Vector2(1152, 648),
		Vector2(0, 648)
	])
	
	var nav_poly = NavigationPolygon.new()
	nav_poly.add_outline(outline)
	nav_poly.make_polygons_from_outlines()
	
	print("Resultado de make_polygons_from_outlines():")
	print("  Vertices count: ", nav_poly.get_vertices().size())
	print("  Polygon count: ", nav_poly.get_polygon_count())
	for i in range(nav_poly.get_polygon_count()):
		print("    Poly ", i, ": ", nav_poly.get_polygon(i))
		
	# Probar triangulación directa
	var tris = Geometry2D.triangulate_polygon(outline)
	print("Geometry2D.triangulate_polygon triangles count: ", tris.size() / 3)
	
	# Probar descomposición convexa
	var convex_polys = Geometry2D.decompose_polygon_in_convex(outline)
	print("Geometry2D.decompose_polygon_in_convex count: ", convex_polys.size())
	for i in range(convex_polys.size()):
		print("  Convex poly ", i, " pts: ", convex_polys[i].size())
		
	return true
