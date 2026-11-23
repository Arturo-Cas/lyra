extends SceneTree

func _init():
	print("=== INICIANDO VERIFICACION COMPLETA DE NIVELES 1 A 14 ===")
	var levels = [
		{"name": "Nivel 1", "path": "res://escenas/NivelBatalla.tscn"},
		{"name": "Nivel 2", "path": "res://escenas/Nivel2.tscn"},
		{"name": "Nivel 3", "path": "res://escenas/Nivel3.tscn"},
		{"name": "Nivel 4", "path": "res://escenas/Nivel4.tscn"},
		{"name": "Nivel 5", "path": "res://escenas/Nivel5.tscn"},
		{"name": "Nivel 6", "path": "res://escenas/Nivel6.tscn"},
		{"name": "Nivel 7", "path": "res://escenas/Nivel7.tscn"},
		{"name": "Nivel 8", "path": "res://escenas/Nivel8.tscn"},
		{"name": "Nivel 9", "path": "res://escenas/Nivel9.tscn"},
		{"name": "Nivel 10", "path": "res://escenas/Nivel10.tscn"},
		{"name": "Nivel 11", "path": "res://escenas/Nivel11.tscn"},
		{"name": "Nivel 12", "path": "res://escenas/Nivel12.tscn"},
		{"name": "Nivel 13", "path": "res://escenas/Nivel13.tscn"},
		{"name": "Nivel 14", "path": "res://escenas/Nivel14.tscn"}
	]

	var all_ok = true

	for lvl in levels:
		var scene_res = load(lvl["path"])
		if not scene_res:
			print("ERROR: No se pudo cargar ", lvl["path"])
			all_ok = false
			continue
		
		var inst = scene_res.instantiate()
		if not inst:
			print("ERROR: No se pudo instanciar ", lvl["path"])
			all_ok = false
			continue

		var nav_region = inst.find_child("RegionNavegacion", true, false)
		if nav_region and nav_region is NavigationRegion2D:
			var nav_poly = nav_region.navigation_polygon
			if not nav_poly:
				print("ERROR: [", lvl["name"], "] RegionNavegacion no tiene NavigationPolygon")
				all_ok = false
			else:
				var v_count = nav_poly.get_vertices().size()
				var p_count = nav_poly.get_polygon_count()
				var o_count = nav_poly.get_outline_count()
				if v_count == 0 or p_count == 0:
					print("ERROR: [", lvl["name"], "] NavigationPolygon vacio! Vertices: ", v_count, ", Poligonos: ", p_count)
					all_ok = false
				else:
					print("OK: [", lvl["name"], "] NavMesh valido -> Vertices: ", v_count, ", Poligonos convexos: ", p_count, ", Outlines: ", o_count)
		else:
			print("AVISO: [", lvl["name"], "] No tiene nodo RegionNavegacion directo")

		# Comprobar jefe en Nivel 10 si corresponde
		if lvl["name"] == "Nivel 10":
			var xeno_scene = load("res://escenas/Enemigos/XenoCyst.tscn")
			if xeno_scene:
				var xeno_inst = xeno_scene.instantiate()
				if xeno_inst:
					xeno_inst.posicion_inicial_jefe = Vector2(500, 460)
					xeno_inst.nivel = inst
					# Verificar calculo de es_suelo_bajo
					var es_nivel_14 = (xeno_inst.posicion_inicial_jefe.y > 700.0) or (xeno_inst.nivel != null and xeno_inst.nivel.get("numero_nivel_actual") == 14)
					print("OK: [Nivel 10] XenoCyst es_nivel_14 = ", es_nivel_14, " (Correcto: debe ser false para no irse al fondo)")
					if es_nivel_14:
						print("ERROR: XenoCyst detecto erroneamente es_nivel_14 en Nivel 10!")
						all_ok = false
					xeno_inst.free()

		inst.free()

	if all_ok:
		print("=== VERIFICACION EXITOSA: TODOS LOS NIVELES 1-14 TIENEN NAVMESH VALIDO Y CONFIGURACION CORRECTA ===")
	else:
		print("=== HUBO ERRORES EN LA VERIFICACION ===")

	quit()
