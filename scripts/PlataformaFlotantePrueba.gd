
extends Node2D
## Plataforma móvil / flotante para prueba
## Permite un balanceo flotante suave y visual para las islas,
## así como un viaje de aproximación desde fuera de la pantalla al activar la cámara panorámica.

@export var amplitud_flotacion: float = 2.0
@export var velocidad_flotacion: float = 1.4
@export var desfase_tiempo: float = 0.0

## Posición objetivo deseada (en el camino vertical conectado al piso)
@export var posicion_destino: Vector2 = Vector2.ZERO

## Posición de inicio fuera de pantalla (antes de alejar la cámara)
@export var posicion_fuera_pantalla: Vector2 = Vector2.ZERO

## Tiempo en segundos del viaje de entrada
@export var duracion_viaje: float = 1.8

var posicion_actual_base: Vector2
var tiempo_acumulado: float = 0.0
var tween_viaje: Tween = null
var esta_en_destino: bool = false
var esta_destruida: bool = false
var temporizador_regeneracion: float = 0.0
@export var tiempo_reaparecer_isla: float = 12.0 # Segundos antes de regenerarse y reaparecer

func _ready() -> void:
	if posicion_destino == Vector2.ZERO:
		posicion_destino = position
	
	# Si se definió posición inicial fuera de pantalla, comenzamos allí
	if posicion_fuera_pantalla != Vector2.ZERO:
		posicion_actual_base = posicion_fuera_pantalla
		position = posicion_fuera_pantalla
	else:
		posicion_actual_base = posicion_destino
		position = posicion_destino
	
	tiempo_acumulado = desfase_tiempo

func _physics_process(delta: float) -> void:
	if esta_destruida:
		# Monitorear activamente si algún héroe o enemigo intenta pisar o está en el vacío de esta isla destruida
		_hacer_caer_entidades_encima()

		# Si el jefe está en Fase 2 o superior, las islas quedan permanentemente retiradas
		var nodo_jefe = get_tree().current_scene.get_node_or_null("JefeFinalNihil")
		if nodo_jefe != null and "fase_actual" in nodo_jefe and nodo_jefe.fase_actual >= 2:
			return
		
		temporizador_regeneracion -= delta
		if temporizador_regeneracion <= 0.0:
			regenerar_isla()
		return

	tiempo_acumulado += delta * velocidad_flotacion
	var offset_y: float = sin(tiempo_acumulado) * amplitud_flotacion
	position = posicion_actual_base + Vector2(0.0, offset_y)

## Ordena a la isla viajar hacia su posición deseada
func viajar_a_destino() -> void:
	if esta_destruida:
		return
	if tween_viaje != null and tween_viaje.is_valid():
		tween_viaje.kill()
	
	esta_en_destino = true
	tween_viaje = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween_viaje.tween_property(self, "posicion_actual_base", posicion_destino, duracion_viaje)

## Retira la isla permanentemente (por ejemplo al entrar a la fase final del jefe)
func retirar_isla_definitiva() -> void:
	esta_destruida = true
	if tween_viaje != null and tween_viaje.is_valid():
		tween_viaje.kill()
	tween_viaje = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween_viaje.tween_property(self, "position:y", position.y + 350.0, 1.2)
	tween_viaje.tween_property(self, "modulate:a", 0.0, 1.2)
	await tween_viaje.finished
	visible = false

## Simula la destrucción o caída de la isla por el ataque del jefe
func destruir_o_caer() -> void:
	if esta_destruida:
		return
	esta_destruida = true
	temporizador_regeneracion = tiempo_reaparecer_isla
	if tween_viaje != null and tween_viaje.is_valid():
		tween_viaje.kill()
	
	# Si héroes, enemigos o trampas están sobre esta isla, caen al vacío y mueren inmediatamente
	_hacer_caer_entidades_encima()
	
	tween_viaje = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# Tiembla y cae hacia el abismo inferior
	var destino_caida: Vector2 = posicion_actual_base + Vector2(randf_range(-40.0, 40.0), 450.0)
	tween_viaje.tween_property(self, "position", destino_caida, 1.2)
	tween_viaje.parallel().tween_property(self, "rotation_degrees", randf_range(-35.0, 35.0), 1.2)
	tween_viaje.parallel().tween_property(self, "modulate:a", 0.0, 1.2)
	await tween_viaje.finished
	visible = false

## Reaparece y se regenera flotando de regreso
func regenerar_isla() -> void:
	# Si ya estamos en la fase final, no regenerar
	var nodo_jefe = get_tree().current_scene.get_node_or_null("JefeFinalNihil")
	if nodo_jefe != null and "fase_actual" in nodo_jefe and nodo_jefe.fase_actual >= 2:
		return
	
	esta_destruida = false
	visible = true
	rotation_degrees = 0.0
	position = posicion_destino + Vector2(0, 300.0)
	modulate.a = 0.0
	posicion_actual_base = posicion_destino
	
	if tween_viaje != null and tween_viaje.is_valid():
		tween_viaje.kill()
	
	print("[Isla] Regenerándose y ascendiendo de regreso a su posición...")
	tween_viaje = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween_viaje.tween_property(self, "position", posicion_destino, 2.0)
	tween_viaje.tween_property(self, "modulate:a", 1.0, 1.8)

## Comprueba si hay héroes, enemigos o estructuras sobre la superficie de la isla para eliminarlos al caer
func _hacer_caer_entidades_encima() -> void:
	_hacer_caer_heroes_encima()
	_hacer_caer_enemigos_y_estructuras_encima()

## Comprueba si hay héroes en la superficie de la isla para eliminarlos al caer
func _hacer_caer_heroes_encima() -> void:
	var _arbol_grp_133_1 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_133_1 != null:
		heroes = _arbol_grp_133_1.get_nodes_in_group("heroes")
	for h in heroes:
		if is_instance_valid(h) and not h.is_queued_for_deletion():
			# Usamos la posición objetivo fija de la isla en vez de la posición dinámica que cae al abismo
			var centro_x: float = posicion_destino.x if posicion_destino != Vector2.ZERO else posicion_actual_base.x
			var centro_y: float = posicion_destino.y if posicion_destino != Vector2.ZERO else posicion_actual_base.y
			var dx: float = absf(h.global_position.x - centro_x)
			var dy: float = h.global_position.y - centro_y
			if dx <= 75.0 and dy >= -40.0 and dy <= 30.0:
				print("[Isla] ¡Héroe ", h.name, " intentó cruzar o estaba sobre el vacío de la isla destruida ", name, "! Cayendo al vacío...")
				if h.has_method("caer_al_vacio"):
					h.caer_al_vacio()
				else:
					if "vida_actual" in h:
						h.vida_actual = 0.0
					if h.has_method("recibir_dano"):
						h.recibir_dano(99999.0)
					else:
						h.queue_free()

## Comprueba si hay enemigos, minas de espículo o huevos de coraza sobre la isla para hacerlos caer al abismo
func _hacer_caer_enemigos_y_estructuras_encima() -> void:
	var centro_x: float = posicion_destino.x if posicion_destino != Vector2.ZERO else posicion_actual_base.x
	var centro_y: float = posicion_destino.y if posicion_destino != Vector2.ZERO else posicion_actual_base.y

	# 1. Enemigos generales (grupo "enemigos")
	var _arbol_grp_159_2 := get_tree()
	var enemigos: Array[Node] = []
	if _arbol_grp_159_2 != null:
		enemigos = _arbol_grp_159_2.get_nodes_in_group("enemigos")
	for e in enemigos:
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			# No afectar a partes del jefe final, extremidades ni jefes de fase final
			if "es_extremidad_jefe" in e and e.es_extremidad_jefe:
				continue
			if e.name in ["Garra", "Tentaculo", "Ojo", "Vortice"]:
				continue
			if e.name.begins_with("JefeFinal") or e.name.begins_with("Vortice") or e.name.begins_with("Parte"):
				continue
			if "es_jefe_fase_final" in e and e.es_jefe_fase_final:
				continue
			
			var dx: float = absf(e.global_position.x - centro_x)
			var dy: float = e.global_position.y - centro_y
			if dx <= 80.0 and dy >= -45.0 and dy <= 35.0:
				print("[Isla] ¡Enemigo/Entidad ", e.name, " cayó al vacío de la isla ", name, "!")
				_eliminar_entidad_por_caida(e)

	# 2. Minas de Espículo (grupo "minas_espiculo") por si alguna no está en "enemigos"
	var _arbol_grp_179_3 := get_tree()
	var minas: Array[Node] = []
	if _arbol_grp_179_3 != null:
		minas = _arbol_grp_179_3.get_nodes_in_group("minas_espiculo")
	for m in minas:
		if is_instance_valid(m) and not m.is_queued_for_deletion():
			var dx: float = absf(m.global_position.x - centro_x)
			var dy: float = m.global_position.y - centro_y
			if dx <= 80.0 and dy >= -45.0 and dy <= 35.0:
				print("[Isla] ¡Mina de Espículo en isla destruida ", name, " cayendo al vacío!")
				_eliminar_entidad_por_caida(m)

	# 3. Huevos de Coraza Hemática (grupo "huevos_coraza")
	var _arbol_grp_189_4 := get_tree()
	var huevos: Array[Node] = []
	if _arbol_grp_189_4 != null:
		huevos = _arbol_grp_189_4.get_nodes_in_group("huevos_coraza")
	for h in huevos:
		if is_instance_valid(h) and not h.is_queued_for_deletion():
			var dx: float = absf(h.global_position.x - centro_x)
			var dy: float = h.global_position.y - centro_y
			if dx <= 80.0 and dy >= -45.0 and dy <= 35.0:
				print("[Isla] ¡Huevo de Coraza en isla destruida ", name, " cayendo al vacío!")
				_eliminar_entidad_por_caida(h)

## Ejecuta la animación de caída al abismo y posterior eliminación segura de cualquier entidad enemiga
func _eliminar_entidad_por_caida(entidad: Node2D) -> void:
	if entidad == null or not is_instance_valid(entidad) or entidad.is_queued_for_deletion():
		return
	
	# Salvaguarda estricta: Jamás eliminar las extremidades ni partes del jefe final
	if "es_extremidad_jefe" in entidad and entidad.es_extremidad_jefe:
		return
	if entidad.name in ["Garra", "Tentaculo", "Ojo", "Vortice"]:
		return
	if entidad.name.begins_with("JefeFinal"):
		return

	# Desactivamos procesamiento y colisiones inmediatamente
	entidad.set_process(false)
	entidad.set_physics_process(false)
	if "collision_layer" in entidad:
		entidad.collision_layer = 0
	if "collision_mask" in entidad:
		entidad.collision_mask = 0
	if entidad.is_in_group("enemigos"):
		entidad.remove_from_group("enemigos")
	if entidad.is_in_group("minas_espiculo"):
		entidad.remove_from_group("minas_espiculo")
	if entidad.is_in_group("huevos_coraza"):
		entidad.remove_from_group("huevos_coraza")

	# Si es una mina con héroe atrapado, liberarlo
	if "heroe_atrapado" in entidad and entidad.heroe_atrapado != null and is_instance_valid(entidad.heroe_atrapado):
		if entidad.heroe_atrapado.has_method("liberar_inmovilizacion"):
			entidad.heroe_atrapado.liberar_inmovilizacion()

	# Si estaba marcada como objetivo en GestorGlobal, limpiamos
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and "objetivo_enemigo_marcado" in gestor:
		if gestor.objetivo_enemigo_marcado == entidad:
			gestor.limpiar_objetivo_marcado()

	# Notificar muerte al nivel para conteos de oleadas si aplica
	var raiz_nivel = get_tree().current_scene
	if entidad.has_signal("enemigo_muerto"):
		entidad.enemigo_muerto.emit(entidad)
	elif entidad.has_signal("huevo_destruido") and raiz_nivel != null and raiz_nivel.has_method("_al_morir_enemigo"):
		raiz_nivel._al_morir_enemigo(entidad)

	# Animación visual de caída y desvanecimiento usando el árbol de escena para evitar fallo si entidad no está lista
	if not entidad.is_inside_tree():
		entidad.queue_free()
		return

	var tw = get_tree().create_tween()
	if tw != null:
		tw.set_parallel(true)
		tw.set_trans(Tween.TRANS_QUAD)
		tw.set_ease(Tween.EASE_IN)
		tw.tween_property(entidad, "position:y", entidad.position.y + 350.0, 1.0)
		tw.tween_property(entidad, "scale", entidad.scale * 0.1, 1.0)
		tw.tween_property(entidad, "modulate:a", 0.0, 1.0)
		tw.tween_property(entidad, "rotation_degrees", randf_range(-60.0, 60.0), 1.0)
		tw.chain().tween_callback(func():
			if is_instance_valid(entidad):
				entidad.queue_free()
		)
	else:
		entidad.queue_free()

## Restaura la isla si se reinicia la prueba
func restaurar_isla() -> void:
	esta_destruida = false
	visible = true
	modulate.a = 1.0
	rotation_degrees = 0.0
	position = posicion_actual_base

