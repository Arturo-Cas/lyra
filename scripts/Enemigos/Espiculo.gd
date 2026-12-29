# ==============================================================================
# SCRIPT DEL ENEMIGO: Espiculo.gd
# ==============================================================================
# Bola con picos patógena del Mundo 2:
# 1. Desplazamiento exclusivo mediante saltos parabólicos en arco persiguiendo al héroe objetivo.
# 2. Daño por contacto pasivo: Si un héroe lo toca en el suelo, recibe daño de espinas.
# 3. Al caer del salto:
#    - Si cae sobre su objetivo (colisión directa en aterrizaje): Daño aumentado (impacto aplastante).
#    - Si cae cerca del objetivo (área media-alta):
#         * Reproduce animación de ataque.
#         * Lanza ráfaga 1: 4 espinas en cruz (+X, -X, +Y, -Y).
#         * Breve pausa, lanza ráfaga 2: 4 espinas en diagonal (45°, 135°, 225°, 315°).
#    - En CADA caída, engendra una MinaEspiculo en el suelo.
# 4. Soporta aparición cinemática por la vena (flujo desde el fondo del túnel con escala gradual).
# ==============================================================================
extends "res://scripts/Enemigo.gd"

# --- CONFIGURACIÓN DE COMBATE Y HABILIDADES ---
@export_group("Comportamiento de Espículo")
@export var altura_salto_parabola: float = 160.0
@export var velocidad_salto: float = 135.0
@export var tiempo_espera_entre_saltos: float = 0.8
@export var dano_impacto_aumentado: float = 45.0
@export var dano_contacto_pasivo: float = 12.0
@export var dano_espina: float = 16.0
@export var radio_cercania_ataque_distancia: float = 240.0
@export var radio_impacto_directo: float = 34.0
@export var velocidad_vena: float = 0.12 # ~8 segundos de recorrido continuo visible por la vena

@export var escena_mina: PackedScene = preload("res://escenas/Enemigos/MinaEspiculo.tscn")
@export var escena_proyectil_espina: PackedScene = preload("res://escenas/Enemigos/ProyectilEspinaEspiculo.tscn")

# Estados de la máquina de estados de Espículo
enum EstadoEspiculo { ESPERANDO, EN_SALTO, ATACANDO_RAFAGA, EN_VENA }
var estado_actual: EstadoEspiculo = EstadoEspiculo.ESPERANDO

# Control del salto en parábola
var pos_inicio_salto: Vector2 = Vector2.ZERO
var pos_destino_salto: Vector2 = Vector2.ZERO
var tiempo_vuelo_total: float = 1.0
var tiempo_vuelo_actual: float = 0.0
var temporizador_espera_salto: float = 0.5
var temporizador_contacto_dano: float = 0.0

# Animación y nodos
@onready var sprite_espiculo: Sprite2D = $SpriteEnemigo
@onready var area_contacto_espinas: Area2D = $AreaContactoEspinas
@onready var luz_vena: PointLight2D = get_node_or_null("LuzVena")

# Soporte para recorrido en la vena (Aparición)
var viaja_por_vena: bool = false
var progreso_vena: float = 0.0
var curva_vena: Curve2D = null

func _ready() -> void:
	id_enemigo = "espiculo"
	nombre_enemigo = "Espículo"
	vida_maxima = 160.0
	defensa = 3.0
	poder_ataque = dano_impacto_aumentado
	experiencia_al_morir = 12
	super._ready()
	
	if area_contacto_espinas != null:
		area_contacto_espinas.body_entered.connect(_on_contacto_body_entered)

## Configura al enemigo para que emerja recorriendo la vena desde el túnel
func iniciar_viaje_vena(curva: Curve2D) -> void:
	curva_vena = curva
	viaja_por_vena = true
	estado_actual = EstadoEspiculo.EN_VENA
	progreso_vena = 0.0
	scale = Vector2(0.18, 0.18)
	z_index = 5 # Dibujarse por encima del fondo del torrente durante el recorrido
	if barra_vida != null:
		barra_vida.visible = false
	if luz_vena != null:
		luz_vena.visible = true
		luz_vena.energy = 1.8
	if curva_vena != null:
		global_position = curva_vena.sample_baked(0.0)
	if animation_player != null and animation_player.has_animation("salto"):
		animation_player.play("salto")

func _physics_process(delta: float) -> void:
	var factor_t: float = _obtener_factor_tiempo_crono()
	var dt_e: float = delta * factor_t

	# Procesar retroceso y aturdimiento base heredado
	if esta_aturdido:
		super._physics_process(delta)
		return

	if animation_player != null:
		animation_player.speed_scale = factor_t

	# Si está en la cinemática de la vena
	if viaja_por_vena and curva_vena != null:
		progreso_vena += velocidad_vena * dt_e
		var len_curva: float = curva_vena.get_baked_length()
		var dist: float = progreso_vena * len_curva
		global_position = curva_vena.sample_baked(dist)
		
		# Crecimiento de escala desde 0.18 hasta 1.0
		var escala: float = lerpf(0.18, 1.0, clampf(progreso_vena, 0.0, 1.0))
		scale = Vector2(escala, escala)
		
		# Parpadeo de la luz bioluminiscente y destello del sprite de aviso mientras viaja
		var destello_pulso: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.015)
		if sprite_espiculo != null:
			sprite_espiculo.modulate = Color(1.0 + destello_pulso * 1.5, 0.7 + destello_pulso * 0.8, 0.7 + destello_pulso * 0.8, 0.95)
		if luz_vena != null:
			var pulso: float = 2.0 + sin(Time.get_ticks_msec() * 0.015) * 1.5
			luz_vena.energy = maxf(0.5, pulso)
			luz_vena.texture_scale = lerpf(1.2, 3.0, progreso_vena)
		
		# Leve giro flotante en el torrente
		rotation = sin(Time.get_ticks_msec() * 0.008) * 0.2
		
		if progreso_vena >= 1.0:
			viaja_por_vena = false
			rotation = 0.0
			scale = Vector2.ONE
			z_index = 0
			if sprite_espiculo != null:
				sprite_espiculo.modulate = Color.WHITE
			if barra_vida != null:
				barra_vida.visible = true
			# Fijar exactamente en el punto de salida (punto verde)
			global_position = curva_vena.sample_baked(len_curva)
			if luz_vena != null:
				var tw: Tween = create_tween()
				tw.tween_property(luz_vena, "energy", 0.0, 0.3)
				tw.tween_callback(func(): luz_vena.visible = false)
			estado_actual = EstadoEspiculo.ESPERANDO
			temporizador_espera_salto = 0.3
			print("[Espiculo] ¡Emergió con éxito en el punto verde exacto (", global_position, ") y entra en combate!")
			return

	# Daño por contacto continuo si algún héroe está tocando sus espinas en el suelo
	if estado_actual != EstadoEspiculo.EN_SALTO:
		temporizador_contacto_dano -= dt_e
		if temporizador_contacto_dano <= 0.0:
			temporizador_contacto_dano = 0.4
			_procesar_contacto_espinas()

	# Watchdog de seguridad: evitar que Espículo caiga al vacío por debajo del suelo del mapa
	var arbol_esp: SceneTree = get_tree()
	var nivel_escena = arbol_esp.current_scene if arbol_esp != null else null
	var es_escenario_bajo: bool = (global_position.y > 700.0) or (nivel_escena != null and "numero_nivel_actual" in nivel_escena and nivel_escena.numero_nivel_actual in [13, 14])
	var limite_y_maximo: float = 950.0 if es_escenario_bajo else 625.0
	if global_position.y > limite_y_maximo + 15.0:
		print("[Espiculo] ¡Watchdog! Espículo cayó fuera de límites a Y=%.1f. Reubicando en suelo..." % global_position.y)
		global_position.y = limite_y_maximo - 20.0
		if estado_actual == EstadoEspiculo.EN_SALTO:
			_finalizar_salto()

	match estado_actual:
		EstadoEspiculo.ESPERANDO:
			temporizador_espera_salto -= dt_e
			if temporizador_espera_salto <= 0.0:
				_iniciar_siguiente_salto()

		EstadoEspiculo.EN_SALTO:
			tiempo_vuelo_actual += dt_e
			var t: float = clampf(tiempo_vuelo_actual / tiempo_vuelo_total, 0.0, 1.0)
			
			# Traslación lineal en plano
			var pos_lineal: Vector2 = pos_inicio_salto.lerp(pos_destino_salto, t)
			# Arco parabólico vertical
			var arco: float = 4.0 * t * (1.0 - t) * altura_salto_parabola
			global_position = pos_lineal - Vector2(0.0, arco)
			
			# Orientación visual hacia donde salta
			if sprite_espiculo != null:
				sprite_espiculo.flip_h = (pos_destino_salto.x < pos_inicio_salto.x)

			if t >= 1.0:
				_finalizar_salto()

		EstadoEspiculo.ATACANDO_RAFAGA:
			# Durante el ataque de espinas se queda en el suelo reproduciendo la animación
			pass

## Escanea si hay algún héroe en contacto directo para dañarlo pasivamente
func _procesar_contacto_espinas() -> void:
	if area_contacto_espinas == null:
		return
	var bodies: Array[Node2D] = area_contacto_espinas.get_overlapping_bodies()
	for b in bodies:
		if b.is_in_group("heroes") or b.name in ["Lyra", "Phagos", "Aura"]:
			if b.has_method("recibir_dano"):
				b.recibir_dano(dano_contacto_pasivo, self)

func _on_contacto_body_entered(body: Node2D) -> void:
	if estado_actual == EstadoEspiculo.EN_SALTO:
		return
	if body.is_in_group("heroes") or body.name in ["Lyra", "Phagos", "Aura"]:
		if body.has_method("recibir_dano"):
			body.recibir_dano(dano_contacto_pasivo, self)

## Calcula hacia dónde saltar para perseguir a su objetivo
func _iniciar_siguiente_salto() -> void:
	var objetivo: Node2D = _obtener_heroe_objetivo()
	pos_inicio_salto = global_position
	
	if objetivo != null and is_instance_valid(objetivo):
		# Salto directo hacia la posición del héroe
		pos_destino_salto = objetivo.global_position
	else:
		# Salto hacia un punto aleatorio cercano si no hay objetivo detectado
		pos_destino_salto = global_position + Vector2(randf_range(-100, 100), randf_range(-60, 60))
	
	# Restricción dentro del área navegable o límites de pantalla del nivel
	var arbol_salto: SceneTree = get_tree()
	var nivel = arbol_salto.current_scene if arbol_salto != null else null
	var min_x: float = 50.0
	var max_x: float = 1100.0
	var min_y: float = 360.0
	var max_y: float = 615.0

	if nivel != null:
		if "limites_click_personalizados" in nivel and nivel.limites_click_personalizados.size != Vector2.ZERO:
			min_x = nivel.limites_click_personalizados.position.x + 25.0
			max_x = nivel.limites_click_personalizados.end.x - 25.0
			min_y = nivel.limites_click_personalizados.position.y + 10.0
			max_y = nivel.limites_click_personalizados.end.y - 15.0
		elif "numero_nivel_actual" in nivel and nivel.numero_nivel_actual in [13, 14]:
			min_x = 480.0
			max_x = 1560.0
			min_y = 840.0
			max_y = 940.0
		elif "posiciones_iniciales_personalizadas" in nivel and nivel.posiciones_iniciales_personalizadas.size() > 0 and nivel.posiciones_iniciales_personalizadas[0].y > 700.0:
			min_x = 480.0
			max_x = 1560.0
			min_y = 840.0
			max_y = 940.0

	pos_destino_salto.x = clampf(pos_destino_salto.x, min_x, max_x)
	pos_destino_salto.y = clampf(pos_destino_salto.y, min_y, max_y)

	# Si pos_inicio_salto quedó fuera de límites, asegurar que inicie dentro del suelo válido
	pos_inicio_salto.x = clampf(pos_inicio_salto.x, min_x, max_x)
	pos_inicio_salto.y = clampf(pos_inicio_salto.y, min_y, max_y)
	global_position = pos_inicio_salto

	var dist: float = pos_inicio_salto.distance_to(pos_destino_salto)
	tiempo_vuelo_total = maxf(0.65, dist / velocidad_salto)
	tiempo_vuelo_actual = 0.0
	estado_actual = EstadoEspiculo.EN_SALTO
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_espiculo_salto"):
		GestorGlobal.reproducir_sfx_espiculo_salto()
	
	if animation_player != null and animation_player.has_animation("salto"):
		animation_player.play("salto")

## Se ejecuta al culminar la parábola del salto
func _finalizar_salto() -> void:
	global_position = pos_destino_salto
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_espiculo_caida"):
		GestorGlobal.reproducir_sfx_espiculo_caida()
	
	# 1. HABILIDAD: Dejar SIEMPRE una mina en el suelo en cada caída
	_engendrar_mina_suelo()
	
	# 2. Evaluar colisión con el objetivo
	var objetivo: Node2D = _obtener_heroe_objetivo()
	var impacto_directo: bool = false
	var cerca_objetivo: bool = false
	
	if objetivo != null and is_instance_valid(objetivo):
		var dist_caida: float = global_position.distance_to(objetivo.global_position)
		if dist_caida <= radio_impacto_directo:
			impacto_directo = true
			if objetivo.has_method("recibir_dano"):
				objetivo.recibir_dano(dano_impacto_aumentado, self)
				print("[Espiculo] ¡APLASTAMIENTO! Cayó directo sobre %s infligiendo %.1f" % [objetivo.name, dano_impacto_aumentado])
		
		# Regla: El daño por caída es pasivo; SIEMPRE que caiga dentro del rango de ataque debe ejecutar su ataque de espinas
		if dist_caida <= radio_cercania_ataque_distancia:
			cerca_objetivo = true
	
	# Ejecutar el ataque de espinas si está dentro del alcance del objetivo
	if cerca_objetivo:
		_ejecutar_secuencia_ataque_espinas()
	else:
		# Esperar y volver a saltar si cayó fuera de rango
		estado_actual = EstadoEspiculo.ESPERANDO
		temporizador_espera_salto = tiempo_espera_entre_saltos
		if animation_player != null and animation_player.has_animation("salto"):
			animation_player.play("salto")

## Engendra la mina destructible con espinas inmovilizadoras (máximo 5 minas activas en pantalla)
func _engendrar_mina_suelo() -> void:
	if escena_mina == null:
		return
	
	# Verificar si ya existen 5 minas activas en la batalla
	var _arbol_grp_299_1 := get_tree()
	var minas_actuales: Array[Node] = []
	if _arbol_grp_299_1 != null:
		minas_actuales = _arbol_grp_299_1.get_nodes_in_group("minas_espiculo")
	var minas_vivas: int = 0
	for m in minas_actuales:
		if is_instance_valid(m) and not m.is_queued_for_deletion():
			minas_vivas += 1

	if minas_vivas >= 5:
		print("[Espiculo] Límite de 5 minas alcanzado (%d en campo). No se engendra más por ahora." % minas_vivas)
		return

	var mina: Area2D = escena_mina.instantiate()
	mina.global_position = global_position
	# Agregar al contenedor padre de entidades para que quede en el suelo
	get_parent().add_child(mina)
	print("[Espiculo] Soltó una mina espinada en el suelo en %s (Total activas: %d)" % [global_position, minas_vivas + 1])

func _esperar_tiempo_enemigo(duracion: float) -> void:
	var rest: float = duracion
	while rest > 0.0 and is_instance_valid(self) and is_inside_tree() and vida_actual > 0.0:
		await get_tree().physics_frame
		rest -= get_physics_process_delta_time() * _obtener_factor_tiempo_crono()

## Secuencia de dos ráfagas: 4 espinas en cruz, luego 4 espinas en diagonal
func _ejecutar_secuencia_ataque_espinas() -> void:
	estado_actual = EstadoEspiculo.ATACANDO_RAFAGA
	if animation_player != null and animation_player.has_animation("ataque"):
		animation_player.play("ataque")
	
	# Ráfaga 1: 4 espinas en cruz (+X, -X, +Y, -Y)
	_disparar_espinas([Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN])
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_espiculo_espinas"):
		GestorGlobal.reproducir_sfx_espiculo_espinas()
	
	# Breve espera antes del segundo ataque
	await _esperar_tiempo_enemigo(0.45)
	if not is_instance_valid(self) or vida_actual <= 0.0:
		return
		
	# Ráfaga 2: 4 espinas en diagonal (45°, 135°, 225°, 315°)
	var d1: Vector2 = Vector2(1, 1).normalized()
	var d2: Vector2 = Vector2(-1, 1).normalized()
	var d3: Vector2 = Vector2(1, -1).normalized()
	var d4: Vector2 = Vector2(-1, -1).normalized()
	_disparar_espinas([d1, d2, d3, d4])
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_espiculo_espinas"):
		GestorGlobal.reproducir_sfx_espiculo_espinas()
	
	# Espera breve para terminar animación y volver a perseguir
	await _esperar_tiempo_enemigo(0.35)
	if not is_instance_valid(self) or vida_actual <= 0.0:
		return
	
	estado_actual = EstadoEspiculo.ESPERANDO
	temporizador_espera_salto = tiempo_espera_entre_saltos

func _disparar_espinas(direcciones: Array[Vector2]) -> void:
	if escena_proyectil_espina == null:
		return
	for dir in direcciones:
		var p: Area2D = escena_proyectil_espina.instantiate()
		p.global_position = global_position
		if p.has_method("inicializar"):
			p.inicializar(dir, dano_espina, self)
		get_parent().add_child(p)

func _obtener_heroe_objetivo() -> Node2D:
	var _arbol_grp_365_2 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_365_2 != null:
		heroes = _arbol_grp_365_2.get_nodes_in_group("heroes")
	var mas_cercano: Node2D = null
	var menor_dist: float = 999999.0
	for h in heroes:
		if h is Node2D and is_instance_valid(h):
			var dist: float = global_position.distance_to(h.global_position)
			if dist < menor_dist:
				menor_dist = dist
				mas_cercano = h
	return mas_cercano
