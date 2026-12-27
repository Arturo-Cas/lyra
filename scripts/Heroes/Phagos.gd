class_name HeroePhagos
extends "res://scripts/Heroe.gd"

@onready var animated_sprite_2d: AnimatedSprite2D = $Visual/AnimatedSprite2D

## ==============================================================================
## Phagos.gd (Héroe Tanque Defensor - Sistema con AnimatedSprite2D)
## ==============================================================================
## Gestiona:
## 1. Animaciones con AnimatedSprite2D (nombres iguales: idle, move, attack)
## 2. Regla estricta de combate: sólo ataca cuando está 100% inmóvil.
## 3. Movimiento táctico con NavigationAgent2D.
## 4. Habilidad "Escudo Fagocítico" + Provocación + pasivas.
## ==============================================================================

# --- REFERENCIAS A NODOS ---
@onready var visual: Node2D = get_node_or_null("Visual")
@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var escudo_nodo: Node2D = get_node_or_null("Visual/EscudoVisual")
@onready var escudo_sprite: Sprite2D = get_node_or_null("Visual/EscudoVisual/EscudoSprite")
@onready var hitbox_melee: Area2D = get_node_or_null("HitboxMelee")
@onready var sensor_enemigos: Area2D = get_node_or_null("SensorEnemigos")

# --- VARIABLES DE ESTADO Y CONTROL INTERNO ---
var estado_actual_anim: String = ""
var atacando: bool = false
var _tween_escudo: Tween = null
var _arcos_enlace_activos: Array[Dictionary] = []
var _tiempo_anim_enlace: float = 0.0
var dano_aplicado_en_este_ataque: bool = false

# Escala base del sprite (para respetar el valor del editor)
var escala_base_sprite: Vector2 = Vector2.ONE
var escala_base_visual: Vector2 = Vector2.ONE

# --- PASIVA 1: REGENERACIÓN POR BLOQUEOS EXITOSOS ---
var bloqueos_exitosos_acumulados: int = 0
const CANTIDAD_CURACION_POR_BLOQUEOS: float = 8.0
const GANANCIA_DEF_FAGOCITOSIS_ADAPTATIVA: float = 0.2
const TOPE_DEF_FAGOCITOSIS_ADAPTATIVA: float = 10.0

# --- PASIVA 2: CONTRAATAQUE ENZIMÁTICO ---
const PORCENTAJE_REFLEJO_ACIDO: float = 0.35
const FACTOR_RALENTIZACION_ACIDA: float = 0.65

# --- MEJORA DE HABILIDAD: REPULSIÓN PERIÓDICA CON ESCUDO ACTIVO ---
var temporizador_repulsion_periodica: float = 0.0
const INTERVALO_REPULSION_ESCUDO: float = 1.6

# --- SEGUNDA ACTIVABLE: PROVOCACIÓN CELULAR / TAUNT GLOBAL ---
var cooldown_provocacion_restante: float = 0.0
const COOLDOWN_PROVOCACION: float = 6.0
const RADIO_PROVOCACION: float = 9999.0

# --- PERKS MAYORES DE HÉROE ---
var pulsos_bastion_restantes: int = 0
var temporizador_pulso_bastion: float = 0.0

func _ready() -> void:
	id_heroe = "macrofago"
	nombre_heroe = "Phagos"
	rol_heroe = "Tanque Defensor"
	nombre_habilidad = "Escudo Fagocítico"
	duracion_escudo_phagos = 5.0
	tiempo_recarga_habilidad = 10.0
	tiempo_entre_ataques = 1.55
	alcance_cuerpo_a_cuerpo = 52.0
	alcance_distancia = 0.0
	super._ready()

	# Configuración de AnimatedSprite2D
	if animated_sprite_2d != null:
		animated_sprite_2d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		escala_base_sprite = animated_sprite_2d.scale
		if not animated_sprite_2d.animation_finished.is_connected(_al_terminar_animacion):
			animated_sprite_2d.animation_finished.connect(_al_terminar_animacion)

	if visual != null:
		escala_base_visual = visual.scale

	if escudo_sprite != null:
		escudo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		escudo_sprite.modulate = Color(0.3, 0.8, 1.2, 0.0)
	if escudo_nodo != null:
		escudo_nodo.visible = false

	if hitbox_melee != null:
		hitbox_melee.monitoring = false

	_cambiar_estado_sprite("idle")


func _physics_process(delta: float) -> void:
	if modo_marcha_victoria:
		atacando = false
		orientar_personaje(false)
		reproducir_caminata()
		super._physics_process(delta)
		return

	var esta_totalmente_inmovil: bool = (not esta_moviendose) or velocity.length_squared() < 4.0

	if cooldown_provocacion_restante > 0.0:
		cooldown_provocacion_restante -= delta
		if cooldown_provocacion_restante < 0.0:
			cooldown_provocacion_restante = 0.0

	if pulsos_bastion_restantes > 0:
		temporizador_pulso_bastion -= delta
		if temporizador_pulso_bastion <= 0.0:
			pulsos_bastion_restantes -= 1
			temporizador_pulso_bastion = 1.5
			_emitir_pulso_bastion_sinaptico()

	if not _arcos_enlace_activos.is_empty():
		if escudo_activo and temporizador_escudo > 0.0 and vida_actual > 0.0:
			_actualizar_arcos_enlace_electricos(delta)
		else:
			_limpiar_arcos_enlace()

	if escudo_activo and temporizador_escudo > 0.0:
		if _tiene_mejora("mejora_activable"):
			temporizador_repulsion_periodica -= delta
			if temporizador_repulsion_periodica <= 0.0:
				temporizador_repulsion_periodica = INTERVALO_REPULSION_ESCUDO
				var gestor = get_node_or_null("/root/GestorGlobal")
				if gestor != null and gestor.has_method("reproducir_sfx_phagos_repulsion"):
					gestor.reproducir_sfx_phagos_repulsion()
				_rechazar_enemigos_cercanos(85.0, 160.0)
		if escudo_nodo != null and not escudo_nodo.visible:
			escudo_nodo.visible = true
		if escudo_nodo != null and escudo_sprite != null:
			var pulso: float = 1.85 + sin(Time.get_ticks_msec() * 0.007) * 0.06
			escudo_nodo.scale = Vector2(pulso, pulso)
			var alfa_base: float = 0.35 + sin(Time.get_ticks_msec() * 0.005) * 0.04
			if temporizador_escudo < 1.2:
				var parpadeo_on: bool = int(Time.get_ticks_msec() * 0.016) % 2 == 0
				escudo_sprite.modulate.a = alfa_base if parpadeo_on else 0.06
			else:
				escudo_sprite.modulate.a = alfa_base
	elif not escudo_activo:
		if escudo_nodo != null and escudo_nodo.visible and (_tween_escudo == null or not _tween_escudo.is_valid()):
			escudo_nodo.visible = false

	if not esta_totalmente_inmovil:
		if atacando:
			atacando = false
			temporizador_ataque = minf(tiempo_entre_ataques, 0.35)
		listo_para_atacar = false
		if abs(velocity.x) > 0.01:
			orientar_personaje(velocity.x < 0.0)
		reproducir_caminata()
	else:
		if not atacando:
			if enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
				var dir_x: float = enemigo_objetivo.global_position.x - global_position.x
				if abs(dir_x) > 0.1:
					orientar_personaje(dir_x < 0.0)
			reproducir_idle()

	if _titan_inamovible_activo and is_instance_valid(_aro_titan_visual) and scale.x > 0.01:
		_aro_titan_visual.scale = _escala_orig_titan / scale

	super._physics_process(delta)


func procesar_estado_combate(delta: float) -> void:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) or velocity.length_squared() < 4.0
	if not esta_totalmente_inmovil:
		listo_para_atacar = false
		return

	if temporizador_ataque > 0.0:
		temporizador_ataque -= delta
		if temporizador_ataque <= 0.0:
			temporizador_ataque = 0.0
			listo_para_atacar = true
	else:
		listo_para_atacar = true

	if listo_para_atacar and not atacando and enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
		if has_method("puede_atacar_a_enemigo") and not call("puede_atacar_a_enemigo", enemigo_objetivo):
			enemigo_objetivo = null
			return
		var dist: float = enemigo_objetivo.obtener_distancia_a_punto(global_position) if enemigo_objetivo.has_method("obtener_distancia_a_punto") else global_position.distance_to(enemigo_objetivo.global_position)
		var rango_mele: float = alcance_cuerpo_a_cuerpo
		var en_isla: bool = false
		if has_method("esta_sobre_isla_flotante") and call("esta_sobre_isla_flotante") != "":
			en_isla = true
			rango_mele = maxf(rango_mele, 450.0)
		if dist <= rango_mele or (en_isla and "es_extremidad_jefe" in enemigo_objetivo and enemigo_objetivo.es_extremidad_jefe):
			ejecutar_ataque_a_objetivo(enemigo_objetivo)


func ejecutar_ataque_a_objetivo(objetivo: Node2D) -> bool:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()
	if not esta_totalmente_inmovil or not listo_para_atacar or atacando:
		return false
	if objetivo == null or not is_instance_valid(objetivo) or objetivo.is_queued_for_deletion():
		return false

	var dir_x: float = objetivo.global_position.x - global_position.x
	if abs(dir_x) > 0.1:
		orientar_personaje(dir_x < 0.0)

	atacando = true
	dano_aplicado_en_este_ataque = false
	_cambiar_estado_sprite("attack")

	var objetivo_ref: Node2D = objetivo
	var temporizador_impacto = get_tree().create_timer(0.16)
	temporizador_impacto.timeout.connect(func():
		if atacando and not dano_aplicado_en_este_ataque and objetivo_ref != null and is_instance_valid(objetivo_ref) and not objetivo_ref.is_queued_for_deletion():
			if objetivo_ref.has_method("recibir_dano"):
				objetivo_ref.recibir_dano(poder_ataque, self)
				dano_aplicado_en_este_ataque = true
				aplicar_robo_de_vida(poder_ataque)
				if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_phagos_ataque"):
					GestorGlobal.reproducir_sfx_phagos_ataque()
				ataque_ejecutado.emit(poder_ataque, global_position)
	)

	temporizador_ataque = tiempo_entre_ataques
	listo_para_atacar = false
	return true


func ordenar_movimiento_a(nuevo_destino: Vector2) -> void:
	if temporizador_aturdimiento_elite > 0.0:
		return
	if atacando:
		atacando = false
		temporizador_ataque = minf(tiempo_entre_ataques, 0.35)
		listo_para_atacar = false
	super.ordenar_movimiento_a(nuevo_destino)


# ==============================================================================
# HABILIDAD ACTIVA: ESCUDO FAGOCÍTICO
# ==============================================================================
func activar_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or vida_actual <= 0.0 or temporizador_aturdimiento_elite > 0.0:
		return false
	if not habilidad_lista:
		return false
	habilidad_lista = false
	ejecutar_habilidad_phagos()
	habilidad_activada.emit("Escudo Fagocítico", duracion_escudo_phagos)
	return true


func activar_segunda_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or vida_actual <= 0.0 or temporizador_aturdimiento_elite > 0.0:
		return false
	if not _tiene_mejora("segunda_activable"):
		print("[Phagos] Segunda activable (Provocación) no desbloqueada aún.")
		return false
	if cooldown_provocacion_restante > 0.0:
		print("[Phagos] Provocación en recarga: %.1fs restantes." % cooldown_provocacion_restante)
		return false
	ejecutar_provocacion_masiva()
	segunda_habilidad_activada.emit("Provocación Celular", COOLDOWN_PROVOCACION)
	return true


func ejecutar_habilidad_phagos() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("reproducir_sfx_phagos_escudo"):
		gestor.reproducir_sfx_phagos_escudo()
	escudo_activo = true
	temporizador_escudo = duracion_escudo_phagos
	tiempo_recarga_actual = duracion_escudo_phagos + tiempo_recarga_habilidad
	temporizador_repulsion_periodica = INTERVALO_REPULSION_ESCUDO
	_desplegar_efecto_visual_escudo()
	_rechazar_enemigos_cercanos()
	print("[Phagos] ¡Escudo Fagocítico desplegado! Protección activa por %.1fs" % duracion_escudo_phagos)
	if gestor != null and gestor.has_method("tiene_mejora_perk") and gestor.tiene_mejora_perk("enlace_escudo_compartido"):
		_proyectar_enlace_escudo_a_aliados()


func _obtener_escena_actual() -> Node:
	if not is_inside_tree():
		return null
	var arbol: SceneTree = get_tree()
	return arbol.current_scene if arbol != null else null

func ejecutar_provocacion_masiva() -> void:
	cooldown_provocacion_restante = COOLDOWN_PROVOCACION
	aplicar_reloj_mitosis_hab2()
	print("[Phagos] ¡PROVOCACIÓN CELULAR GLOBAL ACTIVADA! Todos los patógenos fijan a Phagos como objetivo.")
	var gestor_perk = get_node_or_null("/root/GestorGlobal")
	if gestor_perk != null and gestor_perk.has_method("reproducir_sfx_phagos_provocacion"):
		gestor_perk.reproducir_sfx_phagos_provocacion()
	if gestor_perk != null and gestor_perk.has_method("tiene_mejora_perk") and gestor_perk.tiene_mejora_perk("bastion_acero_sinaptico"):
		pulsos_bastion_restantes = 5
		temporizador_pulso_bastion = 0.0
		print("[Phagos] ¡Bastión de Acero Sináptico activado! (5 pulsos de choque preparados)")
	var enemigos: Array[Node] = get_tree().get_nodes_in_group("enemigos")
	var cantidad_atraidos: int = 0
	var evo_a2: bool = gestor_perk != null and gestor_perk.has_method("esta_evolucion_habilidad_activa") and gestor_perk.esta_evolucion_habilidad_activa("macrofago", "segunda_activable")
	var radio_atraccion: float = 220.0
	var cantidad_arrastrados: int = 0
	for enemigo in enemigos:
		if enemigo is CharacterBody2D and is_instance_valid(enemigo) and not enemigo.is_queued_for_deletion():
			if "objetivo_actual" in enemigo:
				enemigo.objetivo_actual = self
				cantidad_atraidos += 1
			if enemigo.has_method("forzar_objetivo"):
				enemigo.forzar_objetivo(self)
			if evo_a2:
				var es_jefe: bool = ("es_extremidad_jefe" in enemigo and bool(enemigo.es_extremidad_jefe))
				if not es_jefe:
					var dist: float = global_position.distance_to(enemigo.global_position)
					if dist <= radio_atraccion and dist > 28.0:
						cantidad_arrastrados += 1
						var dir_hacia_phagos: Vector2 = (enemigo.global_position - global_position).normalized()
						var destino_pull: Vector2 = global_position + dir_hacia_phagos * 32.0
						var tw_pull := enemigo.create_tween()
						tw_pull.tween_property(enemigo, "global_position", destino_pull, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# Evolución (Atracción Gravitacional): armadura temporal por cada enemigo arrastrado + inmunidad a CC para aliados
	if evo_a2:
		var duracion_buff_grav: float = 4.5
		if cantidad_arrastrados > 0:
			var bono_def: float = float(cantidad_arrastrados) * 2.0
			defensa += bono_def
			var t_def := get_tree().create_timer(duracion_buff_grav)
			t_def.timeout.connect(func():
				if is_instance_valid(self):
					defensa = maxf(0.0, defensa - bono_def)
			)
		for aliado in get_tree().get_nodes_in_group("heroes"):
			if aliado is Node2D and is_instance_valid(aliado) and not aliado.is_queued_for_deletion():
				if "vida_actual" in aliado and float(aliado.vida_actual) <= 0.0:
					continue
				if aliado.has_method("otorgar_inmunidad_inmovilizacion"):
					aliado.otorgar_inmunidad_inmovilizacion(duracion_buff_grav)
		var escena_raiz = _obtener_escena_actual()
		if escena_raiz != null:
			var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
			if script_num != null and script_num.has_method("crear_texto"):
				var texto_prov: String = "¡ATRACCIÓN! (+%.0f DEF)" % (float(cantidad_arrastrados) * 2.0) if cantidad_arrastrados > 0 else "¡INMUNE CC!"
				script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -38.0), texto_prov, Color(1.3, 0.8, 0.2), 12)
	if gestor_perk != null and gestor_perk.has_method("generar_particulas_impacto"):
		gestor_perk.generar_particulas_impacto(global_position + Vector2(0, -18), Color(1.3, 0.95, 0.2, 1.0), 20)


func _proyectar_enlace_escudo_a_aliados() -> void:
	_limpiar_arcos_enlace()
	var heroes: Array[Node] = get_tree().get_nodes_in_group("heroes")
	var enlazados: int = 0
	for h in heroes:
		if h != self and h is CharacterBody2D and is_instance_valid(h) and not h.is_queued_for_deletion():
			if "vida_actual" in h and h.vida_actual <= 0.0:
				continue
			if h.has_method("aplicar_enlace_escudo"):
				h.aplicar_enlace_escudo(duracion_escudo_phagos, 0.35)
				_crear_arco_electrico_enlace(h)
				enlazados += 1
	if enlazados > 0:
		var gestor = get_node_or_null("/root/GestorGlobal")
		if gestor != null and gestor.has_method("iniciar_sfx_phagos_enlace"):
			gestor.iniciar_sfx_phagos_enlace()


func _crear_arco_electrico_enlace(aliado: Node2D) -> void:
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz == null:
		return
	var linea_halo := Line2D.new()
	linea_halo.name = "EnlaceEscudoHalo"
	linea_halo.width = 6.0
	linea_halo.default_color = Color(0.25, 1.05, 1.65, 0.72)
	linea_halo.begin_cap_mode = Line2D.LINE_CAP_ROUND
	linea_halo.end_cap_mode = Line2D.LINE_CAP_ROUND
	linea_halo.z_index = 12
	escena_raiz.add_child(linea_halo)
	var linea_nucleo := Line2D.new()
	linea_nucleo.name = "EnlaceEscudoNucleo"
	linea_nucleo.width = 2.2
	linea_nucleo.default_color = Color(0.85, 1.85, 2.0, 0.95)
	linea_nucleo.begin_cap_mode = Line2D.LINE_CAP_ROUND
	linea_nucleo.end_cap_mode = Line2D.LINE_CAP_ROUND
	linea_nucleo.z_index = 13
	escena_raiz.add_child(linea_nucleo)
	_arcos_enlace_activos.append({
		"aliado": aliado,
		"halo": linea_halo,
		"nucleo": linea_nucleo,
		"fase": randf_range(0.0, TAU)
	})
	_actualizar_arcos_enlace_electricos(0.0)


func _actualizar_arcos_enlace_electricos(delta: float) -> void:
	var tenia_arcos: bool = not _arcos_enlace_activos.is_empty()
	_tiempo_anim_enlace += delta
	var origen: Vector2 = global_position + Vector2(0.0, -18.0)
	var i: int = _arcos_enlace_activos.size() - 1
	while i >= 0:
		var item: Dictionary = _arcos_enlace_activos[i]
		var raw_aliado = item.get("aliado")
		var raw_halo = item.get("halo")
		var raw_nucleo = item.get("nucleo")
		var vivo: bool = is_instance_valid(raw_aliado) and not raw_aliado.is_queued_for_deletion() and (not ("vida_actual" in raw_aliado) or raw_aliado.vida_actual > 0.0)
		if not vivo or not is_instance_valid(raw_halo) or not is_instance_valid(raw_nucleo):
			if is_instance_valid(raw_halo):
				raw_halo.queue_free()
			if is_instance_valid(raw_nucleo):
				raw_nucleo.queue_free()
			_arcos_enlace_activos.remove_at(i)
			i -= 1
			continue
		var aliado: Node2D = raw_aliado as Node2D
		var halo: Line2D = raw_halo as Line2D
		var nucleo: Line2D = raw_nucleo as Line2D
		if not is_instance_valid(aliado) or not is_instance_valid(halo) or not is_instance_valid(nucleo):
			if is_instance_valid(raw_halo):
				raw_halo.queue_free()
			if is_instance_valid(raw_nucleo):
				raw_nucleo.queue_free()
			_arcos_enlace_activos.remove_at(i)
			i -= 1
			continue
		var destino: Vector2 = aliado.global_position + Vector2(0.0, -18.0)
		var dir: Vector2 = destino - origen
		var dist: float = dir.length()
		var perp: Vector2 = Vector2(-dir.y, dir.x).normalized() if dist > 1.0 else Vector2.UP
		var fase: float = item["fase"]
		var pts_halo := PackedVector2Array()
		var pts_nucleo := PackedVector2Array()
		var segs: int = 10
		for s in range(segs + 1):
			var t: float = float(s) / float(segs)
			var base: Vector2 = origen.lerp(destino, t)
			var env: float = sin(t * PI)
			var onda: float = sin(t * 10.0 - _tiempo_anim_enlace * 20.0 + fase) * 6.5 * env
			var chispa: float = randf_range(-3.5, 3.5) * env
			pts_halo.append(base + perp * (onda + chispa * 0.5))
			pts_nucleo.append(base + perp * (onda + chispa))
		halo.points = pts_halo
		nucleo.points = pts_nucleo
		i -= 1
	if tenia_arcos and _arcos_enlace_activos.is_empty():
		var g_enl = get_node_or_null("/root/GestorGlobal")
		if g_enl != null and g_enl.has_method("detener_sfx_phagos_enlace"):
			g_enl.detener_sfx_phagos_enlace(true)


func _limpiar_arcos_enlace(desvanecer_sfx: bool = true) -> void:
	for item in _arcos_enlace_activos:
		var raw_halo = item.get("halo")
		var raw_nucleo = item.get("nucleo")
		if is_instance_valid(raw_halo):
			raw_halo.queue_free()
		if is_instance_valid(raw_nucleo):
			raw_nucleo.queue_free()
	_arcos_enlace_activos.clear()
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("detener_sfx_phagos_enlace"):
		gestor.detener_sfx_phagos_enlace(desvanecer_sfx)


func _exit_tree() -> void:
	_limpiar_arcos_enlace(false)


func _emitir_pulso_bastion_sinaptico() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("reproducir_sfx_phagos_bastion_sinaptico"):
		gestor.reproducir_sfx_phagos_bastion_sinaptico()
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz == null:
		return
	var onda = Line2D.new()
	onda.name = "OndaBastionSinaptico"
	onda.z_as_relative = false
	onda.z_index = 18
	onda.width = 4.5
	onda.closed = true
	onda.joint_mode = Line2D.LINE_JOINT_ROUND
	onda.default_color = Color(1.0, 0.92, 0.25, 0.95)
	var pts: PackedVector2Array = PackedVector2Array()
	var segs: int = 24
	for i in range(segs):
		var ang: float = float(i) * TAU / float(segs)
		var r_var: float = 18.0 + (3.5 if i % 2 == 0 else -3.5)
		pts.append(Vector2(cos(ang) * r_var, sin(ang) * r_var))
	onda.points = pts
	onda.global_position = global_position + Vector2(0, -16)

	var onda_nucleo = Line2D.new()
	onda_nucleo.width = 2.0
	onda_nucleo.closed = true
	onda_nucleo.joint_mode = Line2D.LINE_JOINT_ROUND
	onda_nucleo.default_color = Color(1.0, 1.0, 0.85, 0.95)
	onda_nucleo.points = pts
	onda.add_child(onda_nucleo)

	escena_raiz.add_child(onda)
	var tw = onda.create_tween()
	tw.set_parallel(true)
	tw.tween_property(onda, "scale", Vector2(10.5, 10.5), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(onda, "modulate:a", 0.0, 0.45)
	tw.chain().tween_callback(onda.queue_free)
	var enemigos = get_tree().get_nodes_in_group("enemigos")
	for e in enemigos:
		if e is CharacterBody2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			if global_position.distance_to(e.global_position) <= 200.0:
				if e.has_method("aplicar_aturdimiento"):
					e.aplicar_aturdimiento(1.2)
				if e.has_method("recibir_dano"):
					e.recibir_dano(20.0, self)
				var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
				if script_num != null and script_num.has_method("crear_texto"):
					script_num.crear_texto(escena_raiz, e.global_position + Vector2(0.0, -26.0), "¡ATURDIDO!", Color(1.4, 1.2, 0.2), 11)


func _rechazar_enemigos_cercanos(radio: float = 85.0, fuerza_empuje: float = 190.0) -> void:
	var enemigos: Array[Node] = get_tree().get_nodes_in_group("enemigos")
	for enemigo in enemigos:
		if enemigo is CharacterBody2D and is_instance_valid(enemigo) and not enemigo.is_queued_for_deletion():
			var dist: float = global_position.distance_to(enemigo.global_position)
			if dist <= radio:
				var dir: Vector2 = global_position.direction_to(enemigo.global_position)
				if dir == Vector2.ZERO:
					dir = Vector2.RIGHT
				if enemigo.has_method("aplicar_retroceso"):
					enemigo.aplicar_retroceso(dir * fuerza_empuje)
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -32.0), "¡RECHAZO FAGOCÍTICO!", Color(0.3, 0.9, 1.4), 12)


func recibir_dano(cantidad: float, fuente_dano = null) -> void:
	var vida_previa: float = vida_actual
	var estaba_escudo_activo: bool = escudo_activo
	super.recibir_dano(cantidad, fuente_dano)
	if vida_actual > 0.0:
		if _tiene_mejora("pasiva_1"):
			var evo_p1: bool = GestorGlobal != null and GestorGlobal.has_method("esta_evolucion_habilidad_activa") and GestorGlobal.esta_evolucion_habilidad_activa("macrofago", "pasiva_1")
			if randf() < 0.12:
				curar_vida(CANTIDAD_CURACION_POR_BLOQUEOS)
				if evo_p1 and randf() < 0.50:
					var g_fago := get_node_or_null("/root/GestorGlobal")
					var bono_def_actual: float = float(g_fago.bono_defensa_fagocitosis_adaptativa) if (g_fago != null and "bono_defensa_fagocitosis_adaptativa" in g_fago) else 0.0
					if bono_def_actual < TOPE_DEF_FAGOCITOSIS_ADAPTATIVA:
						var aumento_def: float = minf(GANANCIA_DEF_FAGOCITOSIS_ADAPTATIVA, TOPE_DEF_FAGOCITOSIS_ADAPTATIVA - bono_def_actual)
						defensa += aumento_def
						if g_fago != null and "bono_defensa_fagocitosis_adaptativa" in g_fago:
							g_fago.bono_defensa_fagocitosis_adaptativa = bono_def_actual + aumento_def
						print("[Phagos] ¡Fagocitosis Adaptativa! +%.1f HP y armadura permanente +%.1f (Bono: %.1f/%.1f | Total DEF: %.1f)" % [CANTIDAD_CURACION_POR_BLOQUEOS, aumento_def, bono_def_actual + aumento_def, TOPE_DEF_FAGOCITOSIS_ADAPTATIVA, defensa])
			if evo_p1 and vida_actual <= vida_maxima * 0.35 and not has_meta("regen_emergencia_fagocitosis"):
				set_meta("regen_emergencia_fagocitosis", true)
				var tw_reg := create_tween()
				for _i in range(4):
					tw_reg.tween_interval(1.0)
					tw_reg.tween_callback(func():
						if is_instance_valid(self) and vida_actual > 0.0:
							curar_vida(6.0)
					)
				tw_reg.tween_callback(func():
					if is_instance_valid(self):
						remove_meta("regen_emergencia_fagocitosis")
				)
		if _tiene_mejora("pasiva_2") and estaba_escudo_activo:
			var evo_p2: bool = GestorGlobal != null and GestorGlobal.has_method("esta_evolucion_habilidad_activa") and GestorGlobal.esta_evolucion_habilidad_activa("macrofago", "pasiva_2")
			var radio_corrosion: float = 110.0
			var dano_recibido_real: float = max(1.0, vida_previa - vida_actual)
			var dano_onda_acida: float = max(2.0, dano_recibido_real * PORCENTAJE_REFLEJO_ACIDO)
			if evo_p2:
				_emitir_onda_corrosion_virulenta(radio_corrosion)
			for e in get_tree().get_nodes_in_group("enemigos"):
				if e is CharacterBody2D and is_instance_valid(e) and not e.is_queued_for_deletion():
					if global_position.distance_to(e.global_position) <= radio_corrosion:
						if e.has_method("recibir_dano"):
							e.recibir_dano(dano_onda_acida, self)
						if is_instance_valid(e) and not e.is_queued_for_deletion():
							if e.has_method("aplicar_ralentizacion"):
								e.aplicar_ralentizacion(FACTOR_RALENTIZACION_ACIDA, 2.0)
							if evo_p2 and e.has_method("aplicar_reduccion_dano_phagos"):
								e.aplicar_reduccion_dano_phagos(4.0, 0.65)
			_generar_onda_choque_acida(global_position)


func _emitir_onda_corrosion_virulenta(radio: float = 110.0) -> void:
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz == null:
		return
	var onda := Line2D.new()
	onda.name = "OndaCorrosionVirulenta"
	onda.z_as_relative = false
	onda.z_index = 18
	onda.width = 4.5
	onda.closed = true
	onda.joint_mode = Line2D.LINE_JOINT_ROUND
	onda.default_color = Color(1.0, 0.95, 0.12, 0.95)
	var pts := PackedVector2Array()
	for i in range(28):
		var ang: float = float(i) * TAU / 28.0
		pts.append(Vector2(cos(ang) * 18.0, sin(ang) * 18.0))
	onda.points = pts
	onda.global_position = global_position + Vector2(0.0, -14.0)
	escena_raiz.add_child(onda)
	var factor_escala: float = maxf(1.0, radio / 18.0)
	var tw := onda.create_tween().set_parallel(true)
	tw.tween_property(onda, "scale", Vector2(factor_escala, factor_escala), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(onda, "modulate:a", 0.0, 0.38)
	tw.chain().tween_callback(onda.queue_free)


func _generar_onda_choque_acida(pos_atacante: Vector2) -> void:
	var escena_raiz = _obtener_escena_actual()
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -26.0), "¡ONDA ÁCIDA!", Color(1.2, 1.4, 0.2), 11)
	if animated_sprite_2d != null:
		var tween_destello = create_tween()
		tween_destello.tween_property(animated_sprite_2d, "modulate", Color(0.8, 1.5, 0.4, 1.0), 0.08)
		tween_destello.tween_property(animated_sprite_2d, "modulate", Color.WHITE, 0.18)


func _desplegar_efecto_visual_escudo() -> void:
	if escudo_nodo == null or escudo_sprite == null:
		return
	if _tween_escudo and _tween_escudo.is_valid():
		_tween_escudo.kill()
	escudo_nodo.visible = true
	escudo_nodo.scale = Vector2(0.7, 0.7)
	escudo_sprite.modulate = Color(0.2, 0.75, 1.3, 0.0)
	escudo_nodo.scale = Vector2(1.85, 1.85)
	_tween_escudo = create_tween()
	_tween_escudo.set_parallel(true)
	_tween_escudo.tween_property(escudo_nodo, "scale", Vector2(1.95, 1.95), 0.22)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_escudo.tween_property(escudo_sprite, "modulate", Color(0.25, 0.8, 1.25, 0.45), 0.2)
	_tween_escudo.chain().tween_property(escudo_nodo, "scale", Vector2(1.85, 1.85), 0.18)
	_tween_escudo.parallel().tween_property(escudo_sprite, "modulate:a", 0.35, 0.18)


func desactivar_escudo() -> void:
	escudo_activo = false
	_limpiar_arcos_enlace()
	if escudo_nodo and escudo_sprite:
		if _tween_escudo and _tween_escudo.is_valid():
			_tween_escudo.kill()
		_tween_escudo = create_tween()
		_tween_escudo.set_parallel(true)
		_tween_escudo.tween_property(escudo_nodo, "scale", Vector2(2.1, 2.1), 0.2)
		_tween_escudo.tween_property(escudo_sprite, "modulate:a", 0.0, 0.2)
		_tween_escudo.chain().tween_callback(func():
			if escudo_nodo:
				escudo_nodo.visible = false
		)


# ==============================================================================
# GESTIÓN DE ANIMACIONES CON ANIMATEDSPRITE2D
# ==============================================================================
func reproducir_idle() -> void:
	if animated_sprite_2d == null or atacando:
		return
	if animated_sprite_2d.animation != "idle":
		_cambiar_estado_sprite("idle")


func reproducir_caminata() -> void:
	if animated_sprite_2d == null:
		return
	if modo_marcha_victoria:
		atacando = false
	if animated_sprite_2d.animation != "move" or not animated_sprite_2d.is_playing():
		_cambiar_estado_sprite("move")


func _cambiar_estado_sprite(nuevo_estado: String) -> void:
	if estado_actual_anim == nuevo_estado and animated_sprite_2d != null and animated_sprite_2d.is_playing():
		return
	estado_actual_anim = nuevo_estado
	if animated_sprite_2d == null:
		return
	if animated_sprite_2d.sprite_frames == null or not animated_sprite_2d.sprite_frames.has_animation(nuevo_estado):
		return

	# Ajuste de offset según animación (puedes tunearlo)
	if nuevo_estado == "attack":
		animated_sprite_2d.offset = Vector2(0, -18)
	else:
		animated_sprite_2d.offset = Vector2(0, -16)

	animated_sprite_2d.scale = escala_base_sprite
	animated_sprite_2d.play(nuevo_estado)


func _al_terminar_animacion() -> void:
	if atacando:
		atacando = false
		if esta_moviendose or not velocity.is_zero_approx():
			reproducir_caminata()
		else:
			reproducir_idle()


func orientar_personaje(mirar_izquierda: bool) -> void:
	if visual == null:
		return
	var magnitud_x: float = abs(escala_base_visual.x)
	var signo: float = -magnitud_x if mirar_izquierda else magnitud_x
	visual.scale.x = signo
	visual.scale.y = escala_base_visual.y
	if hitbox_melee != null:
		hitbox_melee.position.x = absf(hitbox_melee.position.x) * (1.0 if not mirar_izquierda else -1.0)


func _tiene_mejora(clave: String) -> bool:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor == null:
		return true
	var datos: Dictionary = gestor.asegurar_datos_progreso_heroe("macrofago")
	match clave:
		"pasiva_1":
			return bool(datos.get("pasiva_1_desbloqueada", false))
		"pasiva_2":
			return bool(datos.get("pasiva_2_desbloqueada", false))
		"mejora_activable":
			return bool(datos.get("mejora_activable_desbloqueada", false))
		"segunda_activable":
			return bool(datos.get("segunda_activable_desbloqueada", false))
	return false


var _titan_inamovible_activo: bool = false
var _aro_titan_visual: Line2D = null
var _bono_dano_titan_activo: float = 0.0
var _escala_orig_titan: Vector2 = Vector2.ONE
var _tween_crecimiento_titan: Tween = null

func aplicar_ralentizacion(factor: float = 0.5, duracion: float = 1.0) -> void:
	if _titan_inamovible_activo:
		return
	super.aplicar_ralentizacion(factor, duracion)

func activar_evolucion_habilidad_1() -> void:
	if not is_inside_tree() or _titan_inamovible_activo:
		return
	_titan_inamovible_activo = true
	var dur_evo: float = duracion_escudo_phagos + 3.0
	if escudo_activo:
		temporizador_escudo = maxf(temporizador_escudo, dur_evo)
		tiempo_recarga_actual = temporizador_escudo + tiempo_recarga_habilidad
		for arco in _arcos_enlace_activos:
			var al = arco.get("aliado")
			if is_instance_valid(al) and al.has_method("aplicar_enlace_escudo"):
				al.aplicar_enlace_escudo(dur_evo, 0.35)
	_bono_dano_titan_activo = maxf(6.0, poder_ataque * 0.35)
	poder_ataque += _bono_dano_titan_activo
	_escala_orig_titan = scale
	esta_ralentizado = false
	factor_ralentizacion = 1.0
	var g_sfx := get_node_or_null("/root/GestorGlobal")
	if g_sfx != null and g_sfx.has_method("reproducir_sfx_phagos_titan_crecer"):
		g_sfx.call("reproducir_sfx_phagos_titan_crecer")
	if _tween_crecimiento_titan != null and _tween_crecimiento_titan.is_valid():
		_tween_crecimiento_titan.kill()
	_tween_crecimiento_titan = create_tween()
	_tween_crecimiento_titan.tween_property(self, "scale", _escala_orig_titan * 1.24, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_crecimiento_titan.tween_property(self, "scale", _escala_orig_titan * 1.08, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_crecimiento_titan.tween_property(self, "scale", _escala_orig_titan * 1.42, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_crecimiento_titan.tween_property(self, "scale", _escala_orig_titan * 1.26, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_crecimiento_titan.tween_property(self, "scale", _escala_orig_titan * 1.55, 0.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_aro_titan_visual = Line2D.new()
	_aro_titan_visual.width = 4.0
	_aro_titan_visual.default_color = Color(1.3, 0.88, 0.22, 0.55)
	var pts := PackedVector2Array()
	for idx_p in range(33):
		var ang := float(idx_p) * TAU / 32.0
		pts.append(Vector2(cos(ang), sin(ang)) * 280.0)
	_aro_titan_visual.points = pts
	_aro_titan_visual.z_index = -1
	add_child(_aro_titan_visual)
	if not ataque_ejecutado.is_connected(_al_golpear_titan_inamovible):
		ataque_ejecutado.connect(_al_golpear_titan_inamovible)
	var tw := create_tween()
	var pasos: int = int(ceilf(dur_evo / 0.25))
	for _i in range(pasos):
		tw.tween_callback(func():
			if not is_instance_valid(self) or not _titan_inamovible_activo:
				return
			for e in get_tree().get_nodes_in_group("enemigos"):
				if e is Node2D and is_instance_valid(e) and not e.is_queued_for_deletion():
					if global_position.distance_to((e as Node2D).global_position) <= 280.0 and e.has_method("aplicar_ralentizacion"):
						e.aplicar_ralentizacion(0.40, 0.55)
		)
		tw.tween_interval(0.25)
	tw.tween_callback(func():
		if is_instance_valid(self):
			_titan_inamovible_activo = false
			if _tween_crecimiento_titan != null and _tween_crecimiento_titan.is_valid():
				_tween_crecimiento_titan.kill()
			var tw_shrink := create_tween()
			tw_shrink.tween_property(self, "scale", _escala_orig_titan, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if _bono_dano_titan_activo > 0.0:
				poder_ataque = maxf(poder_ataque_base, poder_ataque - _bono_dano_titan_activo)
				_bono_dano_titan_activo = 0.0
			if is_instance_valid(_aro_titan_visual):
				_aro_titan_visual.queue_free()
				_aro_titan_visual = null
			if ataque_ejecutado.is_connected(_al_golpear_titan_inamovible):
				ataque_ejecutado.disconnect(_al_golpear_titan_inamovible)
	)

func _al_golpear_titan_inamovible(dano: float, pos_obj: Vector2) -> void:
	if not _titan_inamovible_activo or not is_inside_tree():
		return
	var centro_golpe: Vector2 = global_position if pos_obj.is_zero_approx() else pos_obj
	var onda := Line2D.new()
	onda.width = 4.0
	onda.default_color = Color(1.4, 0.92, 0.20, 0.90)
	var pts_o := PackedVector2Array()
	for i in range(25):
		var a := float(i) * TAU / 24.0
		pts_o.append(Vector2(cos(a), sin(a)) * 22.0)
	onda.points = pts_o
	onda.global_position = centro_golpe
	onda.z_index = 10
	get_parent().add_child(onda)
	var tw_o := onda.create_tween().set_parallel(true)
	tw_o.tween_property(onda, "scale", Vector2(7.5, 7.5), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_o.tween_property(onda, "modulate:a", 0.0, 0.32)
	tw_o.chain().tween_callback(onda.queue_free)
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e is Node2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			if centro_golpe.distance_to((e as Node2D).global_position) <= 165.0:
				if e.has_method("aplicar_aturdimiento"):
					e.aplicar_aturdimiento(0.9)
				if e.has_method("recibir_dano"):
					e.recibir_dano(dano * 0.65, self)
