extends Node2D

## JefeFinalNihilSupervivencia.gd
## Versión exclusiva para Modo Supervivencia:
## - Aparece desde la parte superior del mapa y persigue al héroe más cercano.
## - Brazos (Garra / Tenaza) barren el suelo hacia el héroe más cercano en área (sin plataformas).
## - Ojo dispara el rayo cataclísmico hacia el suelo, creciendo hasta detonar una explosión en todo el mapa
##   (dañando héroes y demás enemigos, excepto a Nihil Genome).
## - Se vuelve translúcido en su cuerpo/ojo cuando un héroe pasa por detrás (sus brazos permanecen opacos).
## - Se puede derrotar atacando Ojo (100% daño), Brazos (100% daño al brazo y al jefe) o Cuerpo (40% daño por blindaje).
## - Al destruir ambos brazos, el ojo permanece en el cuerpo y sigue persiguiendo y usando el rayo explosivo.

signal fase_cambiada(nueva_fase: int)
signal extremidad_destruida(nombre_parte: String)
signal jefe_derrotado

enum FaseJefe {
	FASE_0_ACECHO_NIEBLA,
	FASE_1_EXTREMIDADES,
	FASE_2_VORTICE_CERCANO,
	FASE_3_DERROTADO
}

var fase_actual: FaseJefe = FaseJefe.FASE_1_EXTREMIDADES

# --- SALUD ---
var vida_max_extremidad: float = 1200.0
var vida_garra: float = 1200.0
var vida_tentaculo: float = 1200.0

var vida_max_vortice: float = 4000.0
var vida_vortice: float = 4000.0
var vida_actual: float = 4000.0
var escala_dano_sup: float = 1.0
var velocidad_persecucion: float = 64.0
var ultimo_heroe_atacante: Node = null

var garra_viva: bool = true
var tentaculo_vivo: bool = true

const TEXTURA_TENTACULO_COMPLETO = preload("res://sprites/Enemigos/JefeFinal/tentaculo_sheet.png")
const TEXTURA_TENTACULO_REPOSO = preload("res://sprites/Enemigos/JefeFinal/tentaculo_reposo_sheet.png")
const SFX_EXPLOSION_RAYO: AudioStream = preload("res://Supervivencia/explosion_carta4.wav")

@onready var nodo_vortice: CharacterBody2D = $VorticeOcular
@onready var nodo_cuerpo: CharacterBody2D = $CuerpoVortice
@onready var sprite_vortice: Sprite2D = $VorticeOcular/SpriteVortice
@onready var sprite_ojo_animado: Sprite2D = $VorticeOcular.get_node_or_null("SpriteOjoAnimado")
@onready var sprite_ojo_aislado: Sprite2D = $VorticeOcular.get_node_or_null("SpriteOjoAislado")
@onready var linea_rayo: Line2D = $VorticeOcular/LineaRayo
@onready var area_rayo: Area2D = $VorticeOcular/LineaRayo/AreaDanoRayo

@onready var nodo_garra: CharacterBody2D = $Garra
@onready var sprite_garra: Sprite2D = $Garra/SpriteGarra
@onready var area_garra: Area2D = $Garra/AreaDanoGarra

@onready var nodo_tentaculo: CharacterBody2D = $Tentaculo
@onready var sprite_tentaculo: Sprite2D = $Tentaculo/SpriteTentaculo
@onready var area_tentaculo: Area2D = $Tentaculo/AreaDanoTentaculo

@onready var panel_ui_jefe: CanvasLayer = $UI_Jefe

var posicion_base_vortice: Vector2 = Vector2(0, -40)
var posicion_base_garra: Vector2 = Vector2(180, 10)
var posicion_base_tentaculo: Vector2 = Vector2(-180, 10)

var frame_garra: int = 0
var frame_tentaculo: int = 0
var frame_vortice: int = 0
var animando_indicador_ojo: bool = false
var timer_anim: float = 0.0

var timer_mirada_fase2: float = 0.0
var frame_mirada_fase2: int = 0
const SECUENCIA_MIRADA_LENTA: Array[int] = [
	0, 0, 1, 2, 3, 4, 5, 5, 5, 4, 3, 2, 1, 0, 0, 0,
	8, 9, 10, 11, 12, 13, 13, 13, 12, 11, 10, 9, 8, 0, 0, 0
]

var tiempo_entre_ataques: float = 3.6
var timer_accion: float = 2.0
var multiplicador_cadencia_sup: float = 1.0
var ejecutando_ataque: bool = false

var _golpeados_ataque_actual: Array[Node2D] = []
var _nodo_impacto_rayo: Node2D = null

func _ready() -> void:
	var gestor_enc := get_node_or_null("/root/GestorGlobal")
	if gestor_enc != null and gestor_enc.has_method("registrar_descubrimiento_enciclopedia"):
		gestor_enc.registrar_descubrimiento_enciclopedia("nihil_genome")
	nodo_vortice.position = posicion_base_vortice
	nodo_vortice.z_as_relative = true
	nodo_vortice.z_index = 0
	if nodo_cuerpo != null:
		nodo_cuerpo.position = posicion_base_vortice + Vector2(0, 45)
	nodo_garra.position = posicion_base_garra
	nodo_tentaculo.position = posicion_base_tentaculo

	sprite_tentaculo.texture = TEXTURA_TENTACULO_REPOSO
	nodo_tentaculo.rotation = 0.0
	nodo_garra.rotation = 0.0

	for parte in [nodo_vortice, nodo_cuerpo, nodo_garra, nodo_tentaculo]:
		if parte != null:
			if not parte.is_in_group("enemigos"):
				parte.add_to_group("enemigos")
			parte.input_pickable = true
			parte.set("vida_maxima", vida_max_vortice if (parte == nodo_vortice or parte == nodo_cuerpo) else vida_max_extremidad)
			parte.set("vida_actual", vida_vortice if (parte == nodo_vortice or parte == nodo_cuerpo) else vida_max_extremidad)

	sprite_garra.modulate.a = 1.0
	sprite_tentaculo.modulate.a = 1.0
	sprite_vortice.modulate.a = 1.0
	if sprite_ojo_animado != null:
		sprite_ojo_animado.visible = true
		sprite_ojo_animado.modulate.a = 1.0
		sprite_ojo_animado.frame = 0
	if sprite_ojo_aislado != null:
		sprite_ojo_aislado.modulate.a = 0.0
		sprite_ojo_aislado.visible = false

	linea_rayo.visible = false
	fase_actual = FaseJefe.FASE_1_EXTREMIDADES
	timer_accion = 1.8
	ejecutando_ataque = false
	_actualizar_ui()

var _tween_ataque_crono: Tween = null

func _process(delta: float) -> void:
	if fase_actual == FaseJefe.FASE_3_DERROTADO:
		return
	var g_cr := get_node_or_null("/root/GestorGlobal")
	var factor_t: float = 0.22 if (g_cr != null and g_cr.get("crono_desatada_activa") == true) else 1.0
	delta *= factor_t
	if _tween_ataque_crono != null and _tween_ataque_crono.is_valid():
		_tween_ataque_crono.set_speed_scale(factor_t)

	# 1. Animación continua de spritesheets
	timer_anim += delta
	if timer_anim >= 0.14:
		timer_anim = 0.0
		frame_garra = (frame_garra + 1) % 6
		frame_tentaculo = (frame_tentaculo + 1) % 9

		if sprite_vortice != null and is_instance_valid(sprite_vortice):
			frame_vortice = (frame_vortice + 1) % 9
			sprite_vortice.frame = frame_vortice

		if sprite_ojo_animado != null and is_instance_valid(sprite_ojo_animado) and sprite_ojo_animado.visible:
			var ticks: float = Time.get_ticks_msec() * 0.006
			sprite_ojo_animado.position = Vector2(sin(ticks * 1.5) * 1.2, cos(ticks * 2.0) * 1.5)

		if sprite_garra != null and is_instance_valid(sprite_garra) and garra_viva:
			sprite_garra.frame = frame_garra
		if sprite_tentaculo != null and is_instance_valid(sprite_tentaculo) and tentaculo_vivo:
			sprite_tentaculo.frame = frame_tentaculo

	# Mirada orgánica lenta cuando no hay ataque activo
	if not ejecutando_ataque and not animando_indicador_ojo and sprite_ojo_animado != null and sprite_ojo_animado.visible:
		timer_mirada_fase2 += delta
		if timer_mirada_fase2 >= 0.24:
			timer_mirada_fase2 = 0.0
			frame_mirada_fase2 = (frame_mirada_fase2 + 1) % SECUENCIA_MIRADA_LENTA.size()
			sprite_ojo_animado.frame = SECUENCIA_MIRADA_LENTA[frame_mirada_fase2]

	# 2. Persecución activa hacia el héroe más cercano (siempre se queda en el cuerpo aun sin brazos)
	if not ejecutando_ataque:
		var objetivo_cercano := _obtener_heroe_mas_cercano_a(global_position)
		if objetivo_cercano != null:
			var dist := global_position.distance_to(objetivo_cercano.global_position)
			if dist > 165.0:
				global_position = global_position.move_toward(objetivo_cercano.global_position, velocidad_persecucion * delta)

	# 3. Translucidez cuando algún héroe vivo queda tapado detrás del cuerpo o los brazos
	_actualizar_transparencia_heroes_detras(delta)

	# 4. Selección de ataque periódico
	if not ejecutando_ataque:
		timer_accion -= delta
		if timer_accion <= 0.0:
			timer_accion = tiempo_entre_ataques if (garra_viva or tentaculo_vivo) else 3.2 / multiplicador_cadencia_sup
			_ejecutar_siguiente_ataque()

func _obtener_heroes_vivos() -> Array[Node2D]:
	var vivos: Array[Node2D] = []
	var _arbol_grp_188_1 := get_tree()
	var _nodos_grp_188_1: Array[Node] = []
	if _arbol_grp_188_1 != null:
		_nodos_grp_188_1 = _arbol_grp_188_1.get_nodes_in_group("heroes")
	for h in _nodos_grp_188_1:
		if is_instance_valid(h) and not h.is_queued_for_deletion() and h is Node2D:
			var h2d := h as Node2D
			if not h2d.visible or h2d.process_mode == Node.PROCESS_MODE_DISABLED:
				continue
			if "vida_actual" in h and float(h.get("vida_actual")) <= 0.0:
				continue
			if "esta_muerto" in h and h.get("esta_muerto") == true:
				continue
			vivos.append(h2d)
	return vivos

func _obtener_heroe_mas_cercano_a(pos_origen: Vector2) -> Node2D:
	var mejor: Node2D = null
	var mejor_dist: float = 999999.0
	for h in _obtener_heroes_vivos():
		var d: float = pos_origen.distance_to(h.global_position)
		if d < mejor_dist:
			mejor_dist = d
			mejor = h
	return mejor

func _actualizar_transparencia_heroes_detras(delta: float) -> void:
	var heroes := _obtener_heroes_vivos()
	var pos_v: Vector2 = nodo_vortice.global_position
	var tapando_cuerpo := false

	for h in heroes:
		var pos_h: Vector2 = h.global_position
		if absf(pos_h.x - pos_v.x) <= 200.0 and pos_h.y >= pos_v.y - 200.0 and pos_h.y <= pos_v.y + 135.0:
			tapando_cuerpo = true
			break

	var alfa_cuerpo_obj: float = 0.35 if tapando_cuerpo else 1.0
	var vel_fade: float = delta * 8.0
	if is_instance_valid(sprite_vortice):
		sprite_vortice.modulate.a = move_toward(sprite_vortice.modulate.a, alfa_cuerpo_obj, vel_fade)
	if is_instance_valid(sprite_ojo_animado):
		sprite_ojo_animado.modulate.a = move_toward(sprite_ojo_animado.modulate.a, alfa_cuerpo_obj, vel_fade)
	if garra_viva and is_instance_valid(sprite_garra):
		sprite_garra.modulate.a = 1.0
	if tentaculo_vivo and is_instance_valid(sprite_tentaculo):
		sprite_tentaculo.modulate.a = 1.0


func aplicar_escalado_tiempo(mult_vida: float, mult_dano: float, mult_vel: float, _bono_defensa: float, mult_cadencia: float = 1.0) -> void:
	vida_max_vortice = snapped(vida_max_vortice * mult_vida, 1.0)
	vida_vortice = vida_max_vortice
	vida_actual = vida_vortice
	vida_max_extremidad = snapped(vida_max_extremidad * mult_vida, 1.0)
	vida_garra = vida_max_extremidad
	vida_tentaculo = vida_max_extremidad
	escala_dano_sup = mult_dano
	velocidad_persecucion = snapped(velocidad_persecucion * mult_vel, 1.0)
	multiplicador_cadencia_sup = clampf(mult_cadencia, 1.0, 1.0 / 0.65)
	for parte in [nodo_vortice, nodo_cuerpo, nodo_garra, nodo_tentaculo]:
		if parte != null and is_instance_valid(parte):
			var v_m: float = vida_max_vortice if (parte == nodo_vortice or parte == nodo_cuerpo) else vida_max_extremidad
			parte.set("vida_maxima", v_m)
			parte.set("vida_actual", v_m)
	_actualizar_ui()

# --- RECEPTOR DE DAÑO DESDE ExtremidadJefeSupervivencia.gd ---
func recibir_dano_extremidad(nombre_parte: String, cantidad_efectiva: float, vida_restante: float) -> void:
	if fase_actual == FaseJefe.FASE_3_DERROTADO:
		return

	if nombre_parte == "Garra":
		vida_garra = vida_restante
		vida_vortice = maxf(0.0, vida_vortice - cantidad_efectiva)
		if vida_garra <= 0.0 and garra_viva:
			destruir_garra()
	elif nombre_parte == "Tentaculo":
		vida_tentaculo = vida_restante
		vida_vortice = maxf(0.0, vida_vortice - cantidad_efectiva)
		if vida_tentaculo <= 0.0 and tentaculo_vivo:
			destruir_tentaculo()
	elif nombre_parte == "Ojo" or nombre_parte == "Cuerpo":
		vida_vortice = maxf(0.0, vida_vortice - cantidad_efectiva)

	vida_actual = vida_vortice
	if is_instance_valid(nodo_vortice):
		nodo_vortice.set("vida_actual", vida_vortice)
	if is_instance_valid(nodo_cuerpo):
		nodo_cuerpo.set("vida_actual", vida_vortice)

	_actualizar_ui()

	if vida_vortice <= 0.0 and fase_actual != FaseJefe.FASE_3_DERROTADO:
		derrotar_jefe()

func mirar_hacia_lado_ataque(lado: String) -> void:
	if sprite_ojo_animado == null or not is_instance_valid(sprite_ojo_animado) or fase_actual == FaseJefe.FASE_3_DERROTADO:
		return
	animando_indicador_ojo = true
	var frames_secuencia := [0, 1, 2, 3, 4, 5] if lado == "derecha" else [0, 8, 9, 10, 11, 12, 13]
	var tw := create_tween()
	for f in frames_secuencia:
		tw.tween_callback(func():
			if is_instance_valid(sprite_ojo_animado):
				sprite_ojo_animado.frame = f
		)
		tw.tween_interval(0.07)
	tw.tween_callback(func(): animando_indicador_ojo = false)

func _ejecutar_siguiente_ataque() -> void:
	if fase_actual == FaseJefe.FASE_3_DERROTADO:
		return
	var opciones: Array[int] = []
	if garra_viva:
		opciones.append(0)
	if tentaculo_vivo:
		opciones.append(1)
	opciones.append(2)

	var eleccion: int = opciones[randi() % opciones.size()]
	match eleccion:
		0:
			_realizar_ataque_brazo(true)
		1:
			_realizar_ataque_brazo(false)
		2:
			_ataque_rayo_explosivo_suelo()

# --- ATAQUES DE BRAZOS: BARRIDO POR EL SUELO HACIA EL HÉROE MÁS CERCANO AL BRAZO ---
func _realizar_ataque_brazo(es_garra: bool) -> void:
	var arm: CharacterBody2D = nodo_garra if es_garra else nodo_tentaculo
	var area_arm: Area2D = area_garra if es_garra else area_tentaculo
	var pos_base: Vector2 = posicion_base_garra if es_garra else posicion_base_tentaculo
	var viva: bool = garra_viva if es_garra else tentaculo_vivo
	if not viva or not is_instance_valid(arm):
		return

	var objetivo := _obtener_heroe_mas_cercano_a(arm.global_position)
	if objetivo == null:
		return

	ejecutando_ataque = true
	_golpeados_ataque_actual.clear()
	mirar_hacia_lado_ataque("derecha" if es_garra else "izquierda")
	if not es_garra and is_instance_valid(sprite_tentaculo):
		sprite_tentaculo.texture = TEXTURA_TENTACULO_COMPLETO

	# Calculamos trayectoria local en el suelo pasando justo por la posición del héroe objetivo
	var pos_obj_local: Vector2 = to_local(objetivo.global_position)
	var vector_alcance: Vector2 = pos_obj_local - pos_base
	if vector_alcance.length() > 540.0:
		pos_obj_local = pos_base + vector_alcance.normalized() * 540.0

	var offset_punta: Vector2 = Vector2(105.0, 20.0) if es_garra else Vector2(-105.0, 20.0)
	var centro_impacto: Vector2 = pos_obj_local - offset_punta
	var p_inicio_suelo: Vector2 = centro_impacto + Vector2(125.0 if es_garra else -125.0, -18.0)
	var p_fin_suelo: Vector2 = centro_impacto + Vector2(-135.0 if es_garra else 135.0, 18.0)

	var ang_prep: float = 25.0 if es_garra else -25.0
	var ang_golpe_ini: float = 62.0 if es_garra else -78.0
	var ang_golpe_fin: float = 42.0 if es_garra else -64.0

	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	_tween_ataque_crono = tw
	# 1. Alza el brazo telegrafiando el ataque
	tw.tween_property(arm, "position", pos_base + Vector2(95.0 if es_garra else -95.0, -105.0), 0.52)
	tw.parallel().tween_property(arm, "rotation_degrees", ang_prep, 0.52)

	# 2. Clava el brazo en el suelo al costado del héroe más cercano
	tw.tween_callback(func():
		if is_instance_valid(arm) and "atacando_suelo" in arm:
			arm.set("atacando_suelo", true)
	)
	tw.tween_property(arm, "position", p_inicio_suelo, 0.36).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(arm, "rotation_degrees", ang_golpe_ini, 0.36)

	# 3. Barre un tramo del suelo arrastrando el área de daño sobre el objetivo y cualquiera en el camino
	tw.tween_callback(func():
		if fase_actual == FaseJefe.FASE_3_DERROTADO:
			return
		_activar_dano_area(area_arm, true)
		_aplicar_dano_barrido_brazo(arm)
		if GestorGlobal != null:
			if es_garra and GestorGlobal.has_method("reproducir_sfx_nihil_ataque_garra"):
				GestorGlobal.reproducir_sfx_nihil_ataque_garra()
			elif not es_garra and GestorGlobal.has_method("reproducir_sfx_nihil_ataque_tenaza"):
				GestorGlobal.reproducir_sfx_nihil_ataque_tenaza()
	)
	tw.tween_method(func(prog: float):
		if not is_instance_valid(arm) or fase_actual == FaseJefe.FASE_3_DERROTADO:
			return
		arm.position = p_inicio_suelo.lerp(p_fin_suelo, prog)
		arm.rotation_degrees = lerpf(ang_golpe_ini, ang_golpe_fin, prog)
		_aplicar_dano_barrido_brazo(arm)
	, 0.0, 1.0, 0.90)

	tw.tween_callback(func():
		_activar_dano_area(area_arm, false)
		if is_instance_valid(arm) and "atacando_suelo" in arm:
			arm.set("atacando_suelo", false)
	)

	# 4. Regresa a posición base
	tw.tween_interval(0.22)
	tw.tween_property(arm, "position", pos_base, 0.70).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(arm, "rotation_degrees", 0.0, 0.70).set_ease(Tween.EASE_OUT)
	await tw.finished

	if not es_garra and is_instance_valid(sprite_tentaculo):
		sprite_tentaculo.texture = TEXTURA_TENTACULO_REPOSO
	ejecutando_ataque = false

func _aplicar_dano_barrido_brazo(arm: CharacterBody2D) -> void:
	if fase_actual == FaseJefe.FASE_3_DERROTADO or not is_instance_valid(arm):
		return
	var punta_global: Vector2 = arm.to_global(Vector2(105.0, 20.0) if arm == nodo_garra else Vector2(-105.0, 20.0))
	for h in _obtener_heroes_vivos():
		if h in _golpeados_ataque_actual:
			continue
		if "teletransportando" in h and h.get("teletransportando") == true:
			continue
		if h.global_position.distance_to(punta_global) <= 155.0:
			_golpeados_ataque_actual.append(h)
			if h.has_method("recibir_dano"):
				h.recibir_dano(52.0 * escala_dano_sup)

# --- ATAQUE DE OJO: RAYO HACIA EL SUELO QUE CRECE HASTA EXPLOSIÓN GLOBAL ---
func _ataque_rayo_explosivo_suelo() -> void:
	if fase_actual == FaseJefe.FASE_3_DERROTADO or not is_instance_valid(nodo_vortice):
		return
	ejecutando_ataque = true
	animando_indicador_ojo = true
	if is_instance_valid(sprite_ojo_animado):
		sprite_ojo_animado.frame = 0

	linea_rayo.visible = true
	linea_rayo.width = 16.0
	if GestorGlobal != null and GestorGlobal.has_method("iniciar_sfx_nihil_rayo"):
		GestorGlobal.iniciar_sfx_nihil_rayo()

	var origen_local := Vector2(0.0, -85.0)
	var impacto_local := Vector2(0.0, 125.0)
	linea_rayo.points = PackedVector2Array([origen_local, impacto_local])
	area_rayo.position = impacto_local

	var impacto_global: Vector2 = nodo_vortice.to_global(impacto_local)
	_crear_indicador_carga_rayo(impacto_global)

	var duracion_carga: float = 2.45
	var estado := {"radio": 20.0, "tick": 0.0}
	var tw := create_tween()
	_tween_ataque_crono = tw
	tw.tween_method(func(prog: float):
		if fase_actual == FaseJefe.FASE_3_DERROTADO or not is_instance_valid(nodo_vortice):
			return
		var pos_imp: Vector2 = nodo_vortice.to_global(impacto_local)
		var radio_actual: float = lerpf(20.0, 195.0, prog * prog)
		estado["radio"] = radio_actual
		linea_rayo.width = lerpf(16.0, 148.0, prog)
		var jitter := Vector2(randf_range(-4.0, 4.0) * prog, 0.0)
		linea_rayo.points = PackedVector2Array([origen_local, impacto_local + jitter])
		if is_instance_valid(_nodo_impacto_rayo):
			_nodo_impacto_rayo.global_position = pos_imp
			_nodo_impacto_rayo.set_meta("radio", radio_actual)
			_nodo_impacto_rayo.set_meta("progreso", prog)
			_nodo_impacto_rayo.queue_redraw()
	, 0.0, 1.0, duracion_carga)

	tw.tween_callback(func():
		if fase_actual == FaseJefe.FASE_3_DERROTADO:
			return
		if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_nihil_rayo"):
			GestorGlobal.detener_sfx_nihil_rayo(true)
		_detonar_explosion_mapa_rayo(nodo_vortice.to_global(impacto_local))
	)
	tw.tween_property(linea_rayo, "width", 0.0, 0.28)
	await tw.finished

	if is_instance_valid(_nodo_impacto_rayo):
		_nodo_impacto_rayo.queue_free()
		_nodo_impacto_rayo = null
	if is_instance_valid(linea_rayo):
		linea_rayo.visible = false
	animando_indicador_ojo = false
	ejecutando_ataque = false

func _crear_indicador_carga_rayo(pos_global: Vector2) -> void:
	if is_instance_valid(_nodo_impacto_rayo):
		_nodo_impacto_rayo.queue_free()
	var nodo := Node2D.new()
	nodo.name = "ImpactoCargaRayoNihil"
	nodo.z_index = 6
	nodo.global_position = pos_global
	nodo.set_meta("radio", 20.0)
	nodo.set_meta("progreso", 0.0)
	nodo.draw.connect(func():
		var r: float = float(nodo.get_meta("radio", 20.0))
		var p: float = float(nodo.get_meta("progreso", 0.0))
		nodo.draw_circle(Vector2.ZERO, r, Color(0.95, 0.08, 0.38, 0.28 + p * 0.26))
		nodo.draw_circle(Vector2.ZERO, r * 0.62, Color(1.0, 0.35, 0.58, 0.45 + p * 0.30))
		nodo.draw_circle(Vector2.ZERO, r * 0.30, Color(1.0, 0.94, 0.96, 0.85))
		nodo.draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(1.0, 0.45, 0.68, 0.92), 4.0 + p * 5.0)
	)
	if get_parent() != null:
		get_parent().add_child(nodo)
	else:
		add_child(nodo)
	_nodo_impacto_rayo = nodo

func _detonar_explosion_mapa_rayo(origen_global: Vector2) -> void:
	if not is_inside_tree() or fase_actual == FaseJefe.FASE_3_DERROTADO:
		return

	var arbol_ex := get_tree()
	var destino_ex: Node = arbol_ex.current_scene if (arbol_ex != null and arbol_ex.current_scene != null) else get_parent()
	if destino_ex == null:
		return

	# Audio de explosión
	if SFX_EXPLOSION_RAYO != null:
		var asp := AudioStreamPlayer.new()
		asp.stream = SFX_EXPLOSION_RAYO
		var g_ex := get_node_or_null("/root/GestorGlobal")
		if g_ex != null and g_ex.get("crono_desatada_activa") == true:
			asp.pitch_scale = 0.58
		asp.volume_db = 2.0
		destino_ex.add_child(asp)
		asp.play()
		asp.finished.connect(asp.queue_free)

	# Destello visual en pantalla completa
	var capa_flash := CanvasLayer.new()
	capa_flash.layer = 96
	destino_ex.add_child(capa_flash)
	var flash := ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(1.0, 0.25, 0.48, 0.68)
	capa_flash.add_child(flash)
	var tw_f := capa_flash.create_tween()
	tw_f.tween_property(flash, "color:a", 0.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_f.tween_callback(capa_flash.queue_free)

	# Onda expansiva en el suelo
	var onda := Node2D.new()
	onda.z_index = 12
	onda.global_position = origen_global
	onda.set_meta("radio", 60.0)
	onda.set_meta("alfa", 0.95)
	onda.draw.connect(func():
		var r: float = float(onda.get_meta("radio", 60.0))
		var a: float = float(onda.get_meta("alfa", 0.95))
		onda.draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(1.0, 0.32, 0.55, a), 18.0)
		onda.draw_circle(Vector2.ZERO, r * 0.25, Color(1.0, 0.85, 0.90, a * 0.45))
	)
	if get_parent() != null:
		get_parent().add_child(onda)
		var tw_o := onda.create_tween()
		tw_o.tween_method(func(val: float):
			if is_instance_valid(onda):
				onda.set_meta("radio", lerpf(80.0, 2600.0, val))
				onda.set_meta("alfa", 1.0 - val)
				onda.queue_redraw()
		, 0.0, 1.0, 0.75)
		tw_o.tween_callback(onda.queue_free)

	# Daño global en todo el mapa a héroes y a los demás enemigos (excepto Nihil Genome)
	for h in _obtener_heroes_vivos():
		if "teletransportando" in h and h.get("teletransportando") == true:
			continue
		if h.has_method("recibir_dano"):
			h.recibir_dano(48.0 * escala_dano_sup)

	var _arbol_grp_557_2 := get_tree()
	var _nodos_grp_557_2: Array[Node] = []
	if _arbol_grp_557_2 != null:
		_nodos_grp_557_2 = _arbol_grp_557_2.get_nodes_in_group("enemigos")
	for e in _nodos_grp_557_2:
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		if e == nodo_vortice or e == nodo_cuerpo or e == nodo_garra or e == nodo_tentaculo or e.get_parent() == self:
			continue
		if "vida_actual" in e and float(e.get("vida_actual")) <= 0.0:
			continue
		if e.has_method("recibir_dano"):
			e.recibir_dano(135.0, null)

func _activar_dano_area(area: Area2D, activa: bool) -> void:
	if area == null:
		return
	area.monitoring = activa
	area.monitorable = activa

func _on_area_dano_body_entered(body: Node2D) -> void:
	if fase_actual == FaseJefe.FASE_3_DERROTADO:
		return
	if body.is_in_group("heroes") or body.is_in_group("aliados"):
		if body in _golpeados_ataque_actual:
			return
		if "teletransportando" in body and bool(body.get("teletransportando")):
			return
		_golpeados_ataque_actual.append(body)
		if body.has_method("recibir_dano"):
			body.recibir_dano(52.0)

# --- DESTRUCCIÓN DE EXTREMIDADES (SIN BAJAR EL OJO DEL CUERPO) ---
func destruir_garra() -> void:
	if not garra_viva:
		return
	garra_viva = false
	extremidad_destruida.emit("Garra")
	if is_instance_valid(nodo_garra):
		if nodo_garra.is_in_group("enemigos"):
			nodo_garra.remove_from_group("enemigos")
		nodo_garra.input_pickable = false
		_activar_dano_area(area_garra, false)
		var tw := create_tween()
		tw.tween_property(nodo_garra, "modulate:a", 0.0, 1.0)
		tw.parallel().tween_property(nodo_garra, "position:y", posicion_base_garra.y + 120.0, 1.0)
		await tw.finished
		if is_instance_valid(nodo_garra):
			nodo_garra.visible = false
	_verificar_sin_brazos()

func destruir_tentaculo() -> void:
	if not tentaculo_vivo:
		return
	tentaculo_vivo = false
	extremidad_destruida.emit("Tentaculo")
	if is_instance_valid(nodo_tentaculo):
		if nodo_tentaculo.is_in_group("enemigos"):
			nodo_tentaculo.remove_from_group("enemigos")
		nodo_tentaculo.input_pickable = false
		_activar_dano_area(area_tentaculo, false)
		var tw := create_tween()
		tw.tween_property(nodo_tentaculo, "modulate:a", 0.0, 1.0)
		tw.parallel().tween_property(nodo_tentaculo, "position:y", posicion_base_tentaculo.y + 120.0, 1.0)
		await tw.finished
		if is_instance_valid(nodo_tentaculo):
			nodo_tentaculo.visible = false
	_verificar_sin_brazos()

func _verificar_sin_brazos() -> void:
	if not garra_viva and not tentaculo_vivo and fase_actual == FaseJefe.FASE_1_EXTREMIDADES:
		fase_actual = FaseJefe.FASE_2_VORTICE_CERCANO
		fase_cambiada.emit(2)
		_actualizar_ui()

# --- DERROTA Y MUERTE ---
func derrotar_jefe() -> void:
	if fase_actual == FaseJefe.FASE_3_DERROTADO:
		return
	fase_actual = FaseJefe.FASE_3_DERROTADO
	vida_actual = 0.0
	vida_vortice = 0.0
	garra_viva = false
	tentaculo_vivo = false
	ejecutando_ataque = false

	_activar_dano_area(area_garra, false)
	_activar_dano_area(area_tentaculo, false)
	_activar_dano_area(area_rayo, false)
	if is_instance_valid(linea_rayo):
		linea_rayo.visible = false
	if is_instance_valid(_nodo_impacto_rayo):
		_nodo_impacto_rayo.queue_free()
		_nodo_impacto_rayo = null

	for parte in [nodo_vortice, nodo_cuerpo, nodo_garra, nodo_tentaculo]:
		if is_instance_valid(parte):
			if GestorGlobal != null and "objetivo_enemigo_marcado" in GestorGlobal:
				var marcado = GestorGlobal.objetivo_enemigo_marcado
				if marcado == parte or (marcado != null and not is_instance_valid(marcado)):
					GestorGlobal.limpiar_objetivo_marcado()
			if parte.is_in_group("enemigos"):
				parte.remove_from_group("enemigos")
			parte.input_pickable = false
			parte.set("vida_actual", 0.0)

	if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_nihil_rayo"):
		GestorGlobal.detener_sfx_nihil_rayo(true)
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_nihil_muerte"):
		GestorGlobal.reproducir_sfx_nihil_muerte(5.0)
	_actualizar_ui()

	if panel_ui_jefe != null:
		var tw_ui := panel_ui_jefe.create_tween()
		var vb := panel_ui_jefe.get_node_or_null("VBox")
		if vb != null:
			tw_ui.tween_property(vb, "modulate:a", 0.0, 0.8)

	var pos_muerte: Vector2 = nodo_vortice.position
	var tw_muerte := create_tween()
	for i in range(36):
		var intensidad: float = lerpf(14.0, 32.0, float(i) / 36.0)
		var off := Vector2(randf_range(-intensidad, intensidad), randf_range(-intensidad * 0.75, intensidad * 0.75))
		tw_muerte.tween_property(nodo_vortice, "position", pos_muerte + off, 0.045)
	tw_muerte.tween_property(nodo_vortice, "position", pos_muerte, 0.08)
	await tw_muerte.finished

	var tw_disolver := create_tween().set_parallel(true)
	tw_disolver.tween_property(sprite_vortice, "modulate", Color(3.5, 3.5, 3.5, 0.0), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if sprite_ojo_animado != null:
		tw_disolver.tween_property(sprite_ojo_animado, "modulate", Color(3.5, 3.5, 3.5, 0.0), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if is_instance_valid(nodo_garra) and nodo_garra.visible:
		tw_disolver.tween_property(nodo_garra, "modulate:a", 0.0, 1.0)
	if is_instance_valid(nodo_tentaculo) and nodo_tentaculo.visible:
		tw_disolver.tween_property(nodo_tentaculo, "modulate:a", 0.0, 1.0)
	await tw_disolver.finished

	visible = false
	if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_nihil_muerte"):
		GestorGlobal.detener_sfx_nihil_muerte()
	jefe_derrotado.emit()
	queue_free()

func _actualizar_ui() -> void:
	if panel_ui_jefe == null:
		return
	panel_ui_jefe.visible = false
	return
	var barra_total: ProgressBar = panel_ui_jefe.get_node_or_null("VBox/BarraVidaTotal")
	var barra_garra_ui: ProgressBar = panel_ui_jefe.get_node_or_null("VBox/HBox/BarraGarra")
	var barra_tentaculo_ui: ProgressBar = panel_ui_jefe.get_node_or_null("VBox/HBox/BarraTentaculo")
	var label_estado: Label = panel_ui_jefe.get_node_or_null("VBox/LabelEstado")

	if barra_total != null:
		barra_total.max_value = vida_max_vortice
		barra_total.value = maxf(0.0, vida_vortice)
	if barra_garra_ui != null:
		barra_garra_ui.max_value = vida_max_extremidad
		barra_garra_ui.value = vida_garra if garra_viva else 0.0
	if barra_tentaculo_ui != null:
		barra_tentaculo_ui.max_value = vida_max_extremidad
		barra_tentaculo_ui.value = vida_tentaculo if tentaculo_vivo else 0.0
	if label_estado != null:
		if fase_actual == FaseJefe.FASE_3_DERROTADO:
			label_estado.text = "¡NIHIL-GENOME DERROTADO!"
		elif not garra_viva and not tentaculo_vivo:
			label_estado.text = "SIN BRAZOS: ATACA EL OJO (100%) O EL CUERPO BLINDADO"
		else:
			label_estado.text = "ATACA EL OJO O BRAZOS (100%) O EL CUERPO RESISTENTE"


func _exit_tree() -> void:
	if GestorGlobal != null:
		if GestorGlobal.has_method("detener_sfx_nihil_rayo"):
			GestorGlobal.detener_sfx_nihil_rayo(false)
		if GestorGlobal.has_method("detener_sfx_nihil_muerte"):
			GestorGlobal.detener_sfx_nihil_muerte()
