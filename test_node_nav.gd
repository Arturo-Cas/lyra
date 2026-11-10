extends Node2D

func _ready():
	var agent = NavigationAgent2D.new()
	add_child(agent)
	
	# wait 2 physics frames
	await get_tree().physics_frame
	await get_tree().physics_frame
	
	agent.target_position = Vector2(500, 450)
	print("Hero current pos: ", $Entidades/ContenedorEscuadron.get_child(0).global_position)
	print("Hero target pos: ", agent.target_position)
	print("Agent is target reachable: ", agent.is_target_reachable())
	print("Agent next path pos: ", agent.get_next_path_position())
	var nav_map = get_world_2d().navigation_map
	var path = NavigationServer2D.map_get_path(nav_map, Vector2(210, 400), Vector2(500, 450), true)
	print("Path from map: ", path)
	get_tree().quit()
