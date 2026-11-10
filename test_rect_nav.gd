@tool
extends SceneTree

func _init():
	var map = NavigationServer2D.map_create()
	NavigationServer2D.map_set_active(map, true)
	
	var region = NavigationServer2D.region_create()
	NavigationServer2D.region_set_map(region, map)
	
	var nav_poly = NavigationPolygon.new()
	# Simple rectangle from (0,0) to (1000, 1000)
	var pts = PackedVector2Array([
		Vector2(0, 0), Vector2(1000, 0), Vector2(1000, 1000), Vector2(0, 1000)
	])
	# Clockwise: (0,0) -> (1000,0) -> (1000,1000) -> (0,1000) is clockwise in screen coordinates (+Y down)
	# Wait! In screen coordinates:
	# (0,0) to (1000,0) is right (+X)
	# (1000,0) to (1000,1000) is down (+Y)
	# That is CLOCKWISE!
	print("Pts clockwise: ", Geometry2D.is_polygon_clockwise(pts))
	nav_poly.add_outline(pts)
	
	var source_data = NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.bake_from_source_geometry_data(nav_poly, source_data)
	print("Polygons baked: ", nav_poly.get_polygon_count())
	for i in range(nav_poly.get_polygon_count()):
		print("P", i, ": ", nav_poly.get_polygon(i))
	
	NavigationServer2D.region_set_navigation_polygon(region, nav_poly)
	NavigationServer2D.map_force_update(map)
	
	var path = NavigationServer2D.map_get_path(map, Vector2(100, 100), Vector2(500, 500), true)
	print("Rectangle path: ", path)
	quit()
