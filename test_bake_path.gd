@tool
extends SceneTree

func _init():
	var map = NavigationServer2D.map_create()
	NavigationServer2D.map_set_active(map, true)
	
	var region = NavigationServer2D.region_create()
	NavigationServer2D.region_set_map(region, map)
	
	var pts = PackedVector2Array([
		Vector2(0, 280), Vector2(150, 285), Vector2(250, 325), Vector2(450, 335),
		Vector2(750, 330), Vector2(950, 330), Vector2(1050, 290), Vector2(1152, 230),
		Vector2(1152, 648), Vector2(0, 648)
	])
	pts.reverse()
	
	var nav_poly = NavigationPolygon.new()
	nav_poly.add_outline(pts)
	var source_data = NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.bake_from_source_geometry_data(nav_poly, source_data)
	
	NavigationServer2D.region_set_navigation_polygon(region, nav_poly)
	NavigationServer2D.map_force_update(map)
	
	var path = NavigationServer2D.map_get_path(map, Vector2(210, 400), Vector2(500, 450), true)
	print("RESULT PATH length = ", path.size())
	print("PATH points: ", path)
	quit()
