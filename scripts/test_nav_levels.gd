extends MainLoop

func _process(_delta):
	print("--- INICIANDO TEST ---")
	for lvl_num in range(6, 11):
		test_level(lvl_num)
	return true

func test_level(num: int):
	print("\n=== PROBANDO NIVEL %d ===" % num)
	var scene_path = "res://escenas/Nivel%d.tscn" % num
	var scene_res = load(scene_path)
	if scene_res == null:
		print("ERROR: No se pudo cargar %s" % scene_path)
		return
	var scene = scene_res.instantiate()
	var nav_reg: NavigationRegion2D = scene.get_node_or_null("RegionNavegacion")
	if nav_reg == null:
		print("ERROR: Nivel %d no tiene RegionNavegacion" % num)
	else:
		var np: NavigationPolygon = nav_reg.navigation_polygon
		if np == null:
			print("ERROR: RegionNavegacion no tiene navigation_polygon!")
		else:
			print("NavigationPolygon Nivel %d: vertices=%d, polygons=%d, outlines=%d" % [
				num, np.get_vertices().size(), np.get_polygon_count(), np.get_outline_count()
			])
			for p in range(np.get_polygon_count()):
				var poly = np.get_polygon(p)
				print("  Polygon %d (len %d): %s" % [p, poly.size(), str(poly)])
				# Check convexity:
				var verts = []
				for idx in poly:
					verts.append(np.get_vertices()[idx])
				var is_c = Geometry2D.is_polygon_clockwise(verts)
				print("    Clockwise: %s" % str(is_c))

	# Buscar StaticBody2D
	var bodies = []
	_buscar_static_bodies(scene, bodies)
	for b in bodies:
		print("  StaticBody: %s, layer=%d, mask=%d, pos=%s" % [b.name, b.collision_layer, b.collision_mask, str(b.position)])
		for c in b.get_children():
			if c is CollisionShape2D:
				print("    ColShape: %s, shape=%s" % [c.name, c.shape])
			elif c is CollisionPolygon2D:
				print("    ColPoly: %s, pts=%d" % [c.name, c.polygon.size()])

func _buscar_static_bodies(node: Node, lista: Array):
	if node is StaticBody2D:
		lista.append(node)
	for child in node.get_children():
		_buscar_static_bodies(child, lista)
