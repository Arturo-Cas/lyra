# ==============================================================================
# SCRIPT DEL ENEMIGO: NexoIgneo.gd
# ==============================================================================
# Nexo Ígneo (Mundo 3 - Soporte Sanador / Artillero de Fuego):
# 1. Movimiento nulo convencional: No camina. Se desplaza mediante teletransporte bajo tierra.
#    - Ejecuta animación 'bajo_tierra' (inmersión), cambia de posición a otro punto válido del mapa,
#      y emerge con la segunda mitad de 'bajo_tierra'.
# 2. Habilidad de Soporte (Cura Global):
#    - Busca activamente al aliado enemigo vivo con menor porcentaje de vida.
#    - Ejecuta animación 'cura' y restaura vida a dicho aliado independientemente de la distancia.
# 3. Ataque de Fuego (Bola de Fuego Parabólica):
#    - Lanza una bola de fuego desde su cabeza en parábola hacia un héroe en rango.
#    - Al impactar, inflige daño directo y aplica quemadura continua (DoT).
# 4. Estado Idle cuando no está en enfriamiento de habilidades ni atacando.
# ==============================================================================
extends "res://scripts/Enemigo.gd"

# --- CONFIGURACIÓN DE COMBATE ---
@export_group("Habilidades de Nexo Ígneo")
@export var rango_ataque_fuego: float = 9999.0 # Rango de ataque global
@export var tiempo_recarga_cura: float = 6.0
@export var cantidad_cura_aliado: float = 50.0
@export var tiempo_recarga_desplazamiento: float = 9.0
@export var tiempo_recarga_ataque: float = 3.2
@export var dano_bola_fuego: float = 20.0

@export var escena_bola_fuego: PackedScene = preload("res://escenas/Enemigos/BolaFuegoNexo.tscn")

# Máquina de estados
enum EstadoNexo { IDLE, CURANDO, ATACANDO, BAJO_TIERRA_ENTRANDO, BAJO_TIERRA_SALIENDO }
var estado_actual: EstadoNexo = EstadoNexo.IDLE

var cooldown_cura: float = 3.0 # Inicia con pequeño retardo para no curar inmediatamente al nacer
var cooldown_desplazamiento: float = 5.0
var cooldown_ataque: float = 1.5

var punto_destino_teletransporte: Vector2 = Vector2.ZERO
var tiempo_en_estado_accion: float = 0.0 # Watchdog de seguridad para evitar bloqueos de estado

@onready var sprite_nexo: Sprite2D = $SpriteEnemigo

func _ready() -> void:
	id_enemigo = "nexo_igneo"
	nombre_enemigo = "Nexo Ígneo"
	vida_maxima = 220.0
	defensa = 2.0
	poder_ataque = dano_bola_fuego
	experiencia_al_morir = 15
	super._ready()
	
	# Conectar señal de fin de animación
	if animation_player != null:
		animation_player.animation_finished.connect(_on_animation_player_animation_finished)
	
	# Fijar la escala correcta del sprite (evita que Enemigo.gd lo sobreescriba con 1.5x)
	if sprite_nexo != null:
		sprite_nexo.scale = Vector2(0.62, 0.62)
	
	# Aseguramos que la velocidad de navegación física normal sea cero para que no camine
	velocidad_movimiento = 0.0


## Qué hace: Anula cualquier intento de empuje o retroceso sobre Nexo Ígneo.
## Para qué sirve: Al estar enraizado bajo tierra, no debe desplazarse por impactos de flechas o escudos.
## Cómo funciona: Sobrescribe el método base de Enemigo.gd y fuerza velocidad_retroceso a Vector2.ZERO.
func aplicar_retroceso(_impulso: Vector2) -> void:
	velocidad_retroceso = Vector2.ZERO

## Qué hace: Sobrescribe e inhabilita por completo la rutina de persecución y anti-atasco de Enemigo.gd.
## Para qué sirve: Evitar que la clase padre active 'esta_moviendose = true' al tener velocidad_movimiento = 0
##                 y dispare el empujón de desatasco (global_position += dir_hacia_centro * 3.5) que hacía
##                 que el Nexo Ígneo se deslizara lentamente hacia el centro del mapa.
## Cómo funciona: Al redefinir procesar_movimiento_hacia_objetivo() en la subclase, super._physics_process()
##                 invoca esta versión en lugar de la base, manteniendo velocity y esta_moviendose en cero.
func procesar_movimiento_hacia_objetivo() -> void:
	velocity = Vector2.ZERO
	esta_moviendose = false
	_tiempo_atascado_pared = 0.0

## Qué hace: Sobrescribe e inhabilita el ataque cuerpo a cuerpo genérico heredado de Enemigo.gd.
## Para qué sirve: Garantizar que Nexo Ígneo utilice exclusivamente su IA propia (bola de fuego, cura global
##                 y teletransporte bajo tierra) sin disparar golpes melee base cuando un héroe se acerca.
## Cómo funciona: Mantiene 'listo_para_atacar' en false y omite la lógica de combate cuerpo a cuerpo base.
func procesar_estado_combate(_delta: float) -> void:
	listo_para_atacar = false

func _physics_process(delta: float) -> void:
	if vida_actual <= 0.0:
		return

	# Qué hace: Anula cualquier velocidad física o retroceso residual en cada frame de física.
	# Para qué sirve: Garantizar que Nexo Ígneo permanezca 100% fijo mientras está enraizado en el suelo.
	velocity = Vector2.ZERO
	velocidad_retroceso = Vector2.ZERO

	var factor_t: float = _obtener_factor_tiempo_crono()
	var dt_n: float = delta * factor_t
	if animation_player != null:
		animation_player.speed_scale = factor_t

	# Procesar aturdimiento y DoT base de Enemigo.gd
	if esta_aturdido:
		super._physics_process(delta)
		velocity = Vector2.ZERO
		velocidad_retroceso = Vector2.ZERO
		return
	
	# Llamar a la lógica de estado/efectos de Enemigo.gd
	super._physics_process(delta)
	velocity = Vector2.ZERO
	velocidad_retroceso = Vector2.ZERO
	
	# Siempre actualizar cooldowns
	if cooldown_cura > 0.0: cooldown_cura -= dt_n
	if cooldown_desplazamiento > 0.0: cooldown_desplazamiento -= dt_n
	if cooldown_ataque > 0.0: cooldown_ataque -= dt_n
	
	# Temporizador watchdog: si pasa más de 2.2 segundos en un estado que no sea IDLE, regresar a IDLE
	if estado_actual != EstadoNexo.IDLE:
		tiempo_en_estado_accion += dt_n
		if tiempo_en_estado_accion >= 2.2:
			print("[NexoIgneo] Watchdog: Recuperando estado IDLE tras posible bloqueo en estado: ", estado_actual)
			estado_actual = EstadoNexo.IDLE
			tiempo_en_estado_accion = 0.0
			if animation_player != null and animation_player.has_animation("idle"):
				animation_player.play("idle")
	else:
		tiempo_en_estado_accion = 0.0
	
	match estado_actual:
		EstadoNexo.IDLE:
			_procesar_ia_idle()
		EstadoNexo.CURANDO:
			pass
		EstadoNexo.ATACANDO:
			pass
		EstadoNexo.BAJO_TIERRA_ENTRANDO:
			pass
		EstadoNexo.BAJO_TIERRA_SALIENDO:
			pass

func _procesar_ia_idle() -> void:
	# 1. Prioridad: Desplazamiento si un héroe está demasiado cerca (< 120px) o por cooldown
	if cooldown_desplazamiento <= 0.0:
		if _heroe_cercano_peligro() or randf() < 0.35:
			_iniciar_desplazamiento_bajo_tierra()
			return
	
	# 2. Prioridad: Curar a un aliado si está disponible y algún aliado necesita vida
	if cooldown_cura <= 0.0:
		var aliado_herido = _obtener_aliado_mas_herido()
		if aliado_herido != null:
			_iniciar_cura(aliado_herido)
			return
	
	# 3. Prioridad: Ataque a distancia si hay un héroe en rango
	if cooldown_ataque <= 0.0:
		var heroe_en_rango = _obtener_heroe_en_rango()
		if heroe_en_rango != null:
			_iniciar_ataque(heroe_en_rango)
			return
	
	# Si nada está activo, asegurar animación idle
	if animation_player != null and animation_player.current_animation != "idle":
		animation_player.play("idle")

func _heroe_cercano_peligro() -> bool:
	var _arbol_grp_168_1 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_168_1 != null:
		heroes = _arbol_grp_168_1.get_nodes_in_group("heroes")
	for h in heroes:
		if is_instance_valid(h):
			var tiene_vida: bool = ("vida_actual" in h and h.vida_actual > 0.0) or (h.has_method("esta_con_vida") and h.esta_con_vida())
			if tiene_vida and global_position.distance_to(h.global_position) < 130.0:
				return true
	return false

func _obtener_heroe_en_rango() -> Node2D:
	var _arbol_grp_177_2 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_177_2 != null:
		heroes = _arbol_grp_177_2.get_nodes_in_group("heroes")
	var mas_cercano: Node2D = null
	var menor_dist: float = INF
	for h in heroes:
		if is_instance_valid(h):
			var tiene_vida: bool = ("vida_actual" in h and h.vida_actual > 0.0) or (h.has_method("esta_con_vida") and h.esta_con_vida())
			if tiene_vida:
				var dist: float = global_position.distance_to(h.global_position)
				if dist <= menor_dist:
					menor_dist = dist
					mas_cercano = h
	return mas_cercano

func _obtener_aliado_mas_herido() -> CharacterBody2D:
	var nivel = get_parent()
	while nivel != null and not ("enemigos_en_batalla" in nivel):
		nivel = nivel.get_parent()
	
	var aliados: Array = []
	if nivel != null and "enemigos_en_batalla" in nivel:
		aliados = nivel.enemigos_en_batalla
	else:
		var _arbol_grp_199_3 := get_tree()
		aliados = []
		if _arbol_grp_199_3 != null:
			aliados = _arbol_grp_199_3.get_nodes_in_group("enemigos")
	
	var mas_herido: CharacterBody2D = null
	var menor_porcentaje: float = 0.85 # Solo cura si tiene menos del 85% de vida
	
	for al in aliados:
		if is_instance_valid(al) and al != self:
			var tiene_vida: bool = ("vida_actual" in al and al.vida_actual > 0.0) or (al.has_method("esta_con_vida") and al.esta_con_vida())
			if tiene_vida and al.has_method("curar"):
				var max_hp: float = al.vida_maxima if "vida_maxima" in al else 100.0
				var cur_hp: float = al.vida_actual if "vida_actual" in al else 100.0
				var pct = cur_hp / maxf(1.0, max_hp)
				if pct < menor_porcentaje:
					menor_porcentaje = pct
					mas_herido = al
				
	return mas_herido

# --- ACCIONES ---

func _esperar_tiempo_nexo(duracion: float) -> bool:
	var rest: float = duracion
	while rest > 0.0 and is_instance_valid(self) and is_inside_tree() and vida_actual > 0.0:
		await get_tree().physics_frame
		rest -= get_physics_process_delta_time() * _obtener_factor_tiempo_crono()
	return is_instance_valid(self) and vida_actual > 0.0

func _iniciar_cura(aliado_objetivo: CharacterBody2D) -> void:
	estado_actual = EstadoNexo.CURANDO
	cooldown_cura = tiempo_recarga_cura
	
	if animation_player != null:
		animation_player.play("cura")
	
	# Programar el efecto de cura en el momento álgido de la animación (~0.8s)
	if await _esperar_tiempo_nexo(0.8):
		if is_instance_valid(aliado_objetivo) and ("vida_actual" in aliado_objetivo and aliado_objetivo.vida_actual > 0.0):
			if aliado_objetivo.has_method("curar"):
				aliado_objetivo.curar(cantidad_cura_aliado)
				_crear_efecto_visual_cura(aliado_objetivo.global_position)
				if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_nexo_igneo_cura"):
					GestorGlobal.reproducir_sfx_nexo_igneo_cura()

func _iniciar_ataque(heroe_objetivo: Node2D) -> void:
	estado_actual = EstadoNexo.ATACANDO
	cooldown_ataque = tiempo_recarga_ataque
	
	# Girar sprite hacia el objetivo
	if sprite_nexo != null:
		sprite_nexo.flip_h = (heroe_objetivo.global_position.x < global_position.x)
	
	if animation_player != null:
		animation_player.play("ataque")
	
	# Lanzar la bola de fuego en el punto de lanzamiento del orificio de la cabeza (~0.6s)
	if await _esperar_tiempo_nexo(0.6):
		var target_pos = heroe_objetivo.global_position if is_instance_valid(heroe_objetivo) else global_position + Vector2(150, 0)
		_disparar_bola_fuego(target_pos)

func _disparar_bola_fuego(destino: Vector2) -> void:
	if escena_bola_fuego == null:
		return
	# Qué hace: Dispara el efecto sonoro de ataque del Nexo Ígneo al lanzar la bola de fuego.
	# Para qué sirve: Sincronizar el sonido con la salida del proyectil desde la cabeza del enemigo.
	# Cómo funciona: Verifica de forma segura que GestorGlobal exista y tenga el método antes de llamarlo.
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_nexo_igneo_ataque"):
		GestorGlobal.reproducir_sfx_nexo_igneo_ataque()
	var proyectil = escena_bola_fuego.instantiate()
	var origen = global_position + Vector2(0, -38) # Desde el orificio con llama en la cabeza
	get_parent().add_child(proyectil)
	proyectil.lanzar(origen, destino, dano_bola_fuego, self)

func _iniciar_desplazamiento_bajo_tierra() -> void:
	estado_actual = EstadoNexo.BAJO_TIERRA_ENTRANDO
	cooldown_desplazamiento = tiempo_recarga_desplazamiento
	
	# Calcular nuevo punto de destino en suelo válido
	punto_destino_teletransporte = _calcular_nuevo_punto_suelo()
	
	if animation_player != null:
		animation_player.play("bajo_tierra")
	
	# Qué hace: Dispara el efecto sonoro de enterrarse y emerger en otra ubicación.
	# Para qué sirve: Acompañar la animación 'bajo_tierra' cuando el Nexo Ígneo se sumerge y reaparece.
	# Cómo funciona: Llama al reproductor centralizado en GestorGlobal si está disponible en el árbol.
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_nexo_igneo_enterrar"):
		GestorGlobal.reproducir_sfx_nexo_igneo_enterrar()
	
	# La primera mitad de bajo_tierra (inmersión) dura ~0.75s
	get_tree().create_timer(0.75).timeout.connect(func():
		if is_instance_valid(self) and vida_actual > 0.0:
			global_position = punto_destino_teletransporte
			estado_actual = EstadoNexo.BAJO_TIERRA_SALIENDO
	)

func _calcular_nuevo_punto_suelo() -> Vector2:
	var nivel_supervivencia: Node = get_parent()
	while nivel_supervivencia != null:
		if nivel_supervivencia.has_method("obtener_posicion_nexo_supervivencia"):
			var posicion_supervivencia: Vector2 = nivel_supervivencia.call("obtener_posicion_nexo_supervivencia", global_position)
			return posicion_supervivencia
		nivel_supervivencia = nivel_supervivencia.get_parent()

	var nivel = get_parent()
	while nivel != null and not ("puntos_spawn_personalizados" in nivel):
		nivel = nivel.get_parent()
	
	# Detectar si el nivel actual maneja suelo bajo (Nivel 13, 14 o Y > 700)
	var es_suelo_bajo: bool = false
	if global_position.y > 680.0:
		es_suelo_bajo = true
	elif nivel != null and "numero_nivel_actual" in nivel and nivel.numero_nivel_actual in [13, 14]:
		es_suelo_bajo = true
	elif nivel != null and "posiciones_iniciales_personalizadas" in nivel and nivel.posiciones_iniciales_personalizadas.size() > 0 and nivel.posiciones_iniciales_personalizadas[0].y > 700.0:
		es_suelo_bajo = true
	
	# Recopilar otros Nexos Ígneos vivos en el escenario
	var otros_nexos: Array[Node2D] = []
	var _arbol_grp_317_4 := get_tree()
	var enemigos: Array[Node] = []
	if _arbol_grp_317_4 != null:
		enemigos = _arbol_grp_317_4.get_nodes_in_group("enemigos")
	for e in enemigos:
		if is_instance_valid(e) and e != self and ("id_enemigo" in e and e.id_enemigo == "nexo_igneo"):
			if "vida_actual" in e and e.vida_actual > 0.0:
				otros_nexos.append(e)
	
	# Candidatos desde puntos_spawn_personalizados si existen
	var candidatos: Array[Vector2] = []
	if nivel != null and "puntos_spawn_personalizados" in nivel and nivel.puntos_spawn_personalizados.size() > 0:
		for p in nivel.puntos_spawn_personalizados:
			candidatos.append(p)
			candidatos.append(p + Vector2(randf_range(-45, 45), randf_range(-25, 25)))
	
	# Candidatos adicionales bien distribuidos según la altura del escenario
	if es_suelo_bajo:
		var puntos_suelo_bajo: Array[Vector2] = [
			Vector2(550.0, 910.0),
			Vector2(700.0, 890.0),
			Vector2(850.0, 920.0),
			Vector2(1024.0, 910.0),
			Vector2(1180.0, 890.0),
			Vector2(1340.0, 920.0),
			Vector2(1480.0, 900.0),
			Vector2(920.0, 880.0),
			Vector2(1100.0, 930.0)
		]
		candidatos.append_array(puntos_suelo_bajo)
	else:
		var puntos_suelo_mundo3: Array[Vector2] = [
			Vector2(120.0, 480.0),
			Vector2(180.0, 540.0),
			Vector2(320.0, 560.0),
			Vector2(520.0, 520.0),
			Vector2(700.0, 500.0),
			Vector2(850.0, 520.0),
			Vector2(980.0, 540.0),
			Vector2(1060.0, 550.0),
			Vector2(450.0, 460.0),
			Vector2(620.0, 440.0)
		]
		candidatos.append_array(puntos_suelo_mundo3)
	
	# Evaluar cada candidato: debe estar lejos de mi posición actual y lejos de otros Nexos
	var mejor_punto: Vector2 = Vector2.ZERO
	var mejor_puntuacion: float = -999999.0
	
	# Mezclar orden de candidatos para dar variabilidad
	candidatos.shuffle()
	
	for cand in candidatos:
		var dist_a_mi: float = global_position.distance_to(cand)
		# Regla 1: Descartar si está a menos de 180px de mi posición actual
		if dist_a_mi < 180.0:
			continue
		
		# Regla 2: Comprobar distancia con otros Nexos Ígneos (mínimo 200px)
		var dist_a_otro_nexo: float = 9999.0
		for otro in otros_nexos:
			var d = otro.global_position.distance_to(cand)
			if d < dist_a_otro_nexo:
				dist_a_otro_nexo = d
		
		if dist_a_otro_nexo < 180.0:
			continue
		
		# Puntuación equilibrada: premiar distancia respecto a mí y a otros nexos
		var puntuacion = dist_a_mi * 0.5 + dist_a_otro_nexo * 1.0 + randf_range(0, 100)
		if puntuacion > mejor_puntuacion:
			mejor_puntuacion = puntuacion
			mejor_punto = cand
	
	if mejor_punto != Vector2.ZERO:
		return mejor_punto
	
	# Fallback si ningún candidato cumplió los filtros estrictos
	for cand in candidatos:
		if global_position.distance_to(cand) >= 120.0:
			return cand
	
	# Si todo falla, enviar al extremo opuesto
	if es_suelo_bajo:
		var opuesto_x = 1400.0 if global_position.x < 1024.0 else 600.0
		return Vector2(opuesto_x, randf_range(880.0, 930.0))
	else:
		var opuesto_x = 1000.0 if global_position.x < 576.0 else 160.0
		return Vector2(opuesto_x, randf_range(480.0, 560.0))

func _crear_efecto_visual_cura(pos_aliado: Vector2) -> void:
	# Haz bio-energético doble de sanación desde Nexo Ígneo hacia el aliado
	var contenedor_rayo = Node2D.new()
	contenedor_rayo.name = "RayoCuracionNexo"
	contenedor_rayo.z_index = 15
	get_parent().add_child(contenedor_rayo)

	var p_origen = global_position + Vector2(0, -25)
	var p_destino = pos_aliado + Vector2(0, -15)

	# 1. Haz exterior verde esmeralda brillante (Glow)
	var linea_glow = Line2D.new()
	linea_glow.width = 9.0
	linea_glow.default_color = Color(0.2, 2.2, 0.5, 0.9)
	linea_glow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	linea_glow.end_cap_mode = Line2D.LINE_CAP_ROUND
	linea_glow.add_point(p_origen)
	linea_glow.add_point(p_destino)
	contenedor_rayo.add_child(linea_glow)

	# 2. Núcleo central blanco-verde incandescente
	var linea_core = Line2D.new()
	linea_core.width = 3.5
	linea_core.default_color = Color(0.9, 2.5, 1.2, 1.0)
	linea_core.begin_cap_mode = Line2D.LINE_CAP_ROUND
	linea_core.end_cap_mode = Line2D.LINE_CAP_ROUND
	linea_core.add_point(p_origen)
	linea_core.add_point(p_destino)
	contenedor_rayo.add_child(linea_core)

	# 3. Destellos circulares en origen y destino
	var destello_origen = Line2D.new()
	destello_origen.width = 14.0
	destello_origen.default_color = Color(0.4, 2.4, 0.7, 0.85)
	destello_origen.begin_cap_mode = Line2D.LINE_CAP_ROUND
	destello_origen.end_cap_mode = Line2D.LINE_CAP_ROUND
	destello_origen.add_point(p_origen)
	destello_origen.add_point(p_origen + Vector2(0.1, 0.0))
	contenedor_rayo.add_child(destello_origen)

	var destello_destino = Line2D.new()
	destello_destino.width = 16.0
	destello_destino.default_color = Color(0.3, 2.4, 0.6, 0.85)
	destello_destino.begin_cap_mode = Line2D.LINE_CAP_ROUND
	destello_destino.end_cap_mode = Line2D.LINE_CAP_ROUND
	destello_destino.add_point(p_destino)
	destello_destino.add_point(p_destino + Vector2(0.1, 0.0))
	contenedor_rayo.add_child(destello_destino)

	var tw = contenedor_rayo.create_tween()
	tw.set_parallel(true)
	tw.tween_property(linea_glow, "width", 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(linea_core, "width", 0.5, 0.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(destello_origen, "width", 2.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(destello_destino, "width", 2.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(contenedor_rayo, "modulate:a", 0.0, 0.58).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(contenedor_rayo.queue_free)

# Llamado al terminar animaciones
func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name in ["cura", "ataque", "bajo_tierra"]:
		estado_actual = EstadoNexo.IDLE
		tiempo_en_estado_accion = 0.0
		if animation_player != null:
			animation_player.play("idle")
