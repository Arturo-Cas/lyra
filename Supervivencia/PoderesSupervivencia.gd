extends Node2D
class_name PoderesSupervivencia

## Módulo auxiliar para los poderes de las tarjetas exclusivas de Supervivencia
## y la prevención del bug de escala infinita en enemigos curados por Nexo Ígneo.

const SCRIPT_QUEMADURA_ENEMIGO: GDScript = preload("res://Supervivencia/EfectoQuemaduraEnemigo.gd")
const SCRIPT_BARRA_CIRCULAR: GDScript = preload("res://Supervivencia/BarraCircular.gd")
const TEX_TORRE_SHEET: Texture2D = preload("res://Supervivencia/Torre_biomecanica_sheet.png")
const TEX_LAVA_SHEET: Texture2D = preload("res://Supervivencia/lava_sheet.png")
const SFX_EXPLOSION: AudioStream = preload("res://Supervivencia/explosion_carta4.wav")

var contenedor_entidades: Node2D = null
var heroes_ref: Array[CharacterBody2D] = []

# Flags y acumuladores de tarjetas exclusivas
var tiene_arcos_electricos: bool = false
var tiene_onda_morada: bool = false
var tiene_quinto_explosivo: bool = false
var tiene_contencion_ignea: bool = false
var tiene_triangulo_torres: bool = false

var _timer_electrico: float = 4.5
var _timer_onda_morada: float = 5.5

# Triángulo de torres biomecánicas
var _torres_triangulo: Array[Node2D] = []
var _estado_triangulo: String = "inactivo" # inactivo, activo, recarga
var _timer_triangulo: float = 0.0
var _lineas_triangulo: Array[Line2D] = []

func inicializar(p_contenedor: Node2D, p_heroes: Array[CharacterBody2D]) -> void:
	contenedor_entidades = p_contenedor
	heroes_ref = p_heroes

func _obtener_vivos() -> Array[CharacterBody2D]:
	var v: Array[CharacterBody2D] = []
	for h in heroes_ref:
		if is_instance_valid(h) and not h.is_queued_for_deletion():
			v.append(h)
	return v

func _obtener_enemigos_vivos() -> Array[Node2D]:
	var res: Array[Node2D] = []
	if contenedor_entidades == null:
		return res
	for n in contenedor_entidades.get_children():
		if is_instance_valid(n) and n is Node2D and n.is_in_group("enemigos"):
			if not ("vida_actual" in n and float(n.get("vida_actual")) <= 0.0):
				res.append(n as Node2D)
	return res

func _process(delta: float) -> void:
	_proteger_escala_enemigos()
	_procesar_orbes_electricos(delta)
	_procesar_ondas_moradas(delta)
	_procesar_ondas_fuego_particulas(delta)
	_procesar_ralentizaciones_y_stuns(delta)
	_procesar_triangulo_torres(delta)
	_procesar_lavas_y_charcos(delta)

	if tiene_arcos_electricos:
		_timer_electrico -= delta
		if _timer_electrico <= 0.0:
			_timer_electrico = 4.5
			for h in _obtener_vivos():
				for k in range(2):
					_crear_orbe_electrico(h.global_position, randf() * TAU)

	if tiene_onda_morada:
		_timer_onda_morada -= delta
		if _timer_onda_morada <= 0.0:
			_timer_onda_morada = 5.5
			for h in _obtener_vivos():
				_crear_onda_morada(h.global_position)

func _proteger_escala_enemigos() -> void:
	# Evita que AnimacionCuracionEnemigo infle la escala indefinidamente cuando varios Nexo Ígneo curan
	if contenedor_entidades == null:
		return
	for n in contenedor_entidades.get_children():
		if not is_instance_valid(n) or not n.is_in_group("enemigos"):
			continue
		for hijo in n.get_children():
			if hijo is Sprite2D or hijo is AnimatedSprite2D:
				if not hijo.has_meta("escala_base_segura"):
					hijo.set_meta("escala_base_segura", hijo.scale)
				var base: Vector2 = hijo.get_meta("escala_base_segura")
				if hijo.scale.x > base.x * 1.35 or hijo.scale.y > base.y * 1.35:
					hijo.scale = base * 1.15

# ==============================================================================
# CARTA 2: ORBES ELÉCTRICOS CON 3 REBOTES
# ==============================================================================
func _crear_orbe_electrico(origen: Vector2, angulo: float) -> void:
	var orbe := Node2D.new()
	orbe.position = origen
	orbe.z_index = 12
	orbe.add_to_group("orbes_electricos")
	orbe.set_meta("dir", Vector2(cos(angulo), sin(angulo)))
	orbe.set_meta("dist_recorrida", 0.0)
	orbe.set_meta("rebotes", 3)
	orbe.set_meta("golpeados", [])
	orbe.set_meta("objetivo_rebote", null)

	var ext := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(12):
		var a := i * TAU / 12.0
		pts.append(Vector2(cos(a) * 11.0, sin(a) * 11.0))
	ext.polygon = pts
	ext.color = Color(0.25, 0.85, 1.5, 0.9)
	orbe.add_child(ext)
	var core := Polygon2D.new()
	core.polygon = pts
	core.scale = Vector2(0.55, 0.55)
	core.color = Color(0.85, 0.98, 1.0, 1.0)
	orbe.add_child(core)
	contenedor_entidades.add_child(orbe)

func _procesar_orbes_electricos(delta: float) -> void:
	if contenedor_entidades == null:
		return
	var enemigos := _obtener_enemigos_vivos()
	for orbe in contenedor_entidades.get_children():
		if not is_instance_valid(orbe) or not orbe.is_in_group("orbes_electricos"):
			continue
		var dir: Vector2 = orbe.get_meta("dir", Vector2.RIGHT)
		var raw_obj = orbe.get_meta("objetivo_rebote", null)
		if is_instance_valid(raw_obj) and raw_obj is Node2D:
			var obj: Node2D = raw_obj
			dir = (orbe as Node2D).global_position.direction_to(obj.global_position)
			orbe.set_meta("dir", dir)
		var paso := dir * 235.0 * delta
		(orbe as Node2D).position += paso
		var dist_rec: float = float(orbe.get_meta("dist_recorrida", 0.0)) + paso.length()
		orbe.set_meta("dist_recorrida", dist_rec)

		var golpeados: Array = orbe.get_meta("golpeados", [])
		var impacto: Node2D = null
		for e in enemigos:
			if not golpeados.has(e) and (orbe as Node2D).global_position.distance_to(e.global_position) <= 30.0:
				impacto = e
				break
		if impacto != null:
			golpeados.append(impacto)
			orbe.set_meta("golpeados", golpeados)
			if impacto.has_method("recibir_dano"):
				impacto.recibir_dano(34.0, null)
			var reb: int = int(orbe.get_meta("rebotes", 0))
			if reb > 0:
				orbe.set_meta("rebotes", reb - 1)
				orbe.set_meta("dist_recorrida", 0.0)
				var sig: Node2D = null
				var best_d: float = 280.0
				for e2 in enemigos:
					if not golpeados.has(e2):
						var d2 := (orbe as Node2D).global_position.distance_to(e2.global_position)
						if d2 < best_d:
							best_d = d2
							sig = e2
				if sig != null:
					orbe.set_meta("objetivo_rebote", sig)
				else:
					orbe.queue_free()
			else:
				orbe.queue_free()
		elif dist_rec >= 320.0:
			orbe.queue_free()

# ==============================================================================
# CARTA 3: ONDA MORADA NEÓN RALENTIZADORA
# ==============================================================================
func _crear_onda_morada(origen: Vector2) -> void:
	var onda := Node2D.new()
	onda.position = origen
	onda.z_index = 3
	onda.add_to_group("ondas_moradas")
	onda.set_meta("radio", 22.0)
	onda.set_meta("golpeados", [])
	var anillo := Node2D.new()
	anillo.set_script(SCRIPT_BARRA_CIRCULAR)
	anillo.set("max_value", 1.0)
	anillo.set("value", 1.0)
	anillo.set("radio", 22.0)
	anillo.set("grosor", 8.0)
	anillo.set("color_fondo", Color(0, 0, 0, 0))
	anillo.set("color_relleno", Color(0.88, 0.22, 1.45, 0.88))
	onda.add_child(anillo)
	onda.set_meta("anillo", anillo)
	contenedor_entidades.add_child(onda)

func _procesar_ondas_moradas(delta: float) -> void:
	if contenedor_entidades == null:
		return
	var enemigos := _obtener_enemigos_vivos()
	for onda in contenedor_entidades.get_children():
		if not is_instance_valid(onda) or not onda.is_in_group("ondas_moradas"):
			continue
		var r: float = float(onda.get_meta("radio", 22.0)) + delta * 240.0
		onda.set_meta("radio", r)
		var raw_anillo = onda.get_meta("anillo", null)
		if is_instance_valid(raw_anillo) and raw_anillo is Node2D:
			(raw_anillo as Node2D).set("radio", r)
		var golpeados: Array = onda.get_meta("golpeados", [])
		for e in enemigos:
			if not golpeados.has(e) and (onda as Node2D).global_position.distance_to(e.global_position) <= r:
				golpeados.append(e)
				if e.has_method("recibir_dano"):
					e.recibir_dano(28.0, null)
				_aplicar_ralentizacion(e, 3.0, 0.55)
		onda.set_meta("golpeados", golpeados)
		if r >= 225.0:
			onda.queue_free()

func _aplicar_ralentizacion(enemigo: Node2D, duracion: float, factor: float) -> void:
	if not is_instance_valid(enemigo) or not ("velocidad_movimiento" in enemigo):
		return
	if not enemigo.has_meta("vel_orig_sup"):
		enemigo.set_meta("vel_orig_sup", float(enemigo.get("velocidad_movimiento")))
	var base_v: float = float(enemigo.get_meta("vel_orig_sup"))
	enemigo.set("velocidad_movimiento", base_v * factor)
	enemigo.set_meta("timer_slow_sup", duracion)
	if "modulate" in enemigo:
		enemigo.modulate = Color(0.85, 0.55, 1.35, 1.0)

func _aplicar_stun(enemigo: Node2D, duracion: float) -> void:
	if not is_instance_valid(enemigo) or not ("velocidad_movimiento" in enemigo):
		return
	if not enemigo.has_meta("vel_orig_sup"):
		enemigo.set_meta("vel_orig_sup", float(enemigo.get("velocidad_movimiento")))
	enemigo.set("velocidad_movimiento", 0.0)
	enemigo.set_meta("timer_stun_sup", duracion)
	if "modulate" in enemigo:
		enemigo.modulate = Color(0.55, 1.25, 1.45, 1.0)

func _procesar_ralentizaciones_y_stuns(delta: float) -> void:
	for e in _obtener_enemigos_vivos():
		var en_stun := false
		if e.has_meta("timer_stun_sup"):
			var ts: float = float(e.get_meta("timer_stun_sup")) - delta
			if ts > 0.0:
				e.set_meta("timer_stun_sup", ts)
				en_stun = true
			else:
				e.remove_meta("timer_stun_sup")
				if e.has_meta("vel_orig_sup"):
					e.set("velocidad_movimiento", float(e.get_meta("vel_orig_sup")))
				if "modulate" in e:
					e.modulate = Color.WHITE
		if not en_stun and e.has_meta("timer_slow_sup"):
			var tsl: float = float(e.get_meta("timer_slow_sup")) - delta
			if tsl > 0.0:
				e.set_meta("timer_slow_sup", tsl)
			else:
				e.remove_meta("timer_slow_sup")
				if e.has_meta("vel_orig_sup"):
					e.set("velocidad_movimiento", float(e.get_meta("vel_orig_sup")))
				if "modulate" in e:
					e.modulate = Color.WHITE

# ==============================================================================
# CARTA 4: QUINTO ATAQUE EXPLOSIVO EN ÁREA
# ==============================================================================
func al_atacar_heroe(heroe: CharacterBody2D, dano: float) -> void:
	if not tiene_quinto_explosivo or not is_instance_valid(heroe):
		return
	var contador: int = int(heroe.get_meta("contador_ataques_sup", 0)) + 1
	if contador < 5:
		heroe.set_meta("contador_ataques_sup", contador)
		return
	heroe.set_meta("contador_ataques_sup", 0)
	var raw_objetivo = heroe.get("objetivo_actual")
	var objetivo: Node2D = raw_objetivo if (is_instance_valid(raw_objetivo) and raw_objetivo is Node2D) else null
	if not is_instance_valid(objetivo):
		var best_d := 450.0
		for e in _obtener_enemigos_vivos():
			var d := heroe.global_position.distance_to(e.global_position)
			if d < best_d:
				best_d = d
				objetivo = e
	var centro_exp := objetivo.global_position if is_instance_valid(objetivo) else heroe.global_position
	_crear_explosion_area(centro_exp, maxf(32.0, dano * 1.15))

func _crear_explosion_area(centro: Vector2, dano_area: float) -> void:
	for e in _obtener_enemigos_vivos():
		if e.global_position.distance_to(centro) <= 135.0 and e.has_method("recibir_dano"):
			e.recibir_dano(dano_area, null)

	# Audio de explosión (silenciado si está muy lejos de la cámara)
	var cam := get_viewport().get_camera_2d()
	if cam == null or centro.distance_to(cam.global_position) <= 820.0:
		var sfx := AudioStreamPlayer.new()
		sfx.stream = SFX_EXPLOSION
		sfx.volume_db = -5.0
		add_child(sfx)
		sfx.finished.connect(sfx.queue_free)
		sfx.play()

	var exp_node := Node2D.new()
	exp_node.position = centro
	exp_node.z_index = 15

	# Anillo marcado del radio de daño en área (135 px)
	var anillo_area := Node2D.new()
	anillo_area.set_script(SCRIPT_BARRA_CIRCULAR)
	anillo_area.set("max_value", 1.0)
	anillo_area.set("value", 1.0)
	anillo_area.set("radio", 20.0)
	anillo_area.set("grosor", 8.0)
	anillo_area.set("color_fondo", Color(0, 0, 0, 0))
	anillo_area.set("color_relleno", Color(1.5, 0.35, 0.08, 0.95))
	exp_node.add_child(anillo_area)

	# Núcleo de fuego brillante
	var circ := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(20):
		var a := i * TAU / 20.0
		pts.append(Vector2(cos(a) * 135.0, sin(a) * 135.0))
	circ.polygon = pts
	circ.scale = Vector2(0.12, 0.12)
	circ.color = Color(1.6, 0.55, 0.1, 0.88)
	exp_node.add_child(circ)

	# Partículas de fuego y chispas
	var chispas := CPUParticles2D.new()
	chispas.emitting = true
	chispas.one_shot = true
	chispas.explosiveness = 0.95
	chispas.amount = 28
	chispas.lifetime = 0.45
	chispas.spread = 180.0
	chispas.gravity = Vector2(0, 80.0)
	chispas.initial_velocity_min = 90.0
	chispas.initial_velocity_max = 260.0
	chispas.scale_amount_min = 3.5
	chispas.scale_amount_max = 7.0
	chispas.color = Color(1.4, 0.55, 0.1, 0.95)
	exp_node.add_child(chispas)

	contenedor_entidades.add_child(exp_node)
	var tw := exp_node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(circ, "scale", Vector2(1.0, 1.0), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(circ, "modulate:a", 0.0, 0.38)
	tw.tween_property(anillo_area, "radio", 135.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(anillo_area, "modulate:a", 0.0, 0.38)
	tw.chain().tween_interval(0.3)
	tw.chain().tween_callback(exp_node.queue_free)

# ==============================================================================
# CARTA 5: ONDAS EXPANSIVAS FORMADAS POR PARTÍCULAS DE FUEGO
# ==============================================================================
func lanzar_onda_fuego_particulas(pos: Vector2) -> void:
	if contenedor_entidades == null:
		return
	var onda := Node2D.new()
	onda.position = pos
	onda.z_index = 6
	onda.add_to_group("ondas_fuego_particulas")
	onda.set_meta("radio_actual", 32.0)
	onda.set_meta("golpeados", [])
	# 32 llamas individuales dispuestas en círculo que se expanden juntas formando la onda
	var llamas: Array[Node2D] = []
	for i in range(32):
		var ang := i * TAU / 32.0
		var llama := Node2D.new()
		llama.position = Vector2(cos(ang), sin(ang)) * 32.0
		var ext := Polygon2D.new()
		ext.polygon = PackedVector2Array([Vector2(-9, 6), Vector2(-11, -6), Vector2(0, -24), Vector2(11, -6), Vector2(9, 6)])
		ext.color = Color(1.3, 0.35, 0.05, 0.9)
		llama.add_child(ext)
		var nuc := Polygon2D.new()
		nuc.polygon = PackedVector2Array([Vector2(-5, 4), Vector2(-6, -4), Vector2(0, -15), Vector2(6, -4), Vector2(5, 4)])
		nuc.color = Color(1.5, 0.92, 0.35, 0.95)
		llama.add_child(nuc)
		onda.add_child(llama)
		llamas.append(llama)
	onda.set_meta("llamas_anillo", llamas)
	contenedor_entidades.add_child(onda)

func _procesar_ondas_fuego_particulas(delta: float) -> void:
	if contenedor_entidades == null:
		return
	var enemigos := _obtener_enemigos_vivos()
	for onda in contenedor_entidades.get_children():
		if not is_instance_valid(onda) or not onda.is_in_group("ondas_fuego_particulas"):
			continue
		var r: float = float(onda.get_meta("radio_actual", 32.0)) + delta * 185.0
		onda.set_meta("radio_actual", r)
		var llamas: Array = onda.get_meta("llamas_anillo", [])
		for i in range(llamas.size()):
			var raw_l = llamas[i]
			if is_instance_valid(raw_l) and raw_l is Node2D:
				var l: Node2D = raw_l
				var ang := float(i) * TAU / float(llamas.size()) + r * 0.004
				l.position = Vector2(cos(ang), sin(ang)) * r
				var pulso := 0.85 + 0.25 * sin(r * 0.08 + float(i))
				l.scale = Vector2(pulso, pulso)
		var golpeados: Array = onda.get_meta("golpeados", [])
		for e in enemigos:
			if not golpeados.has(e) and (onda as Node2D).global_position.distance_to(e.global_position) <= r:
				golpeados.append(e)
				if e.has_method("recibir_dano"):
					e.recibir_dano(85.0, null)
				_aplicar_quemadura_a_enemigo(e)
		onda.set_meta("golpeados", golpeados)
		if r >= 360.0:
			onda.queue_free()

func _aplicar_quemadura_a_enemigo(enemigo: Node2D) -> void:
	if not is_instance_valid(enemigo):
		return
	var existente: Node = enemigo.get_node_or_null("EfectoQuemaduraEnemigo")
	if existente != null:
		existente.set_meta("tiempo_restante", 5.0)
		return
	var q := Node.new()
	q.name = "EfectoQuemaduraEnemigo"
	q.set_meta("tiempo_restante", 5.0)
	q.set_meta("dano_seg", 16.0)
	q.set_script(SCRIPT_QUEMADURA_ENEMIGO)
	enemigo.add_child(q)

# ==============================================================================
# CARTA 6: TRIÁNGULO DE TORRES BIOMECÁNICAS (GRANDES, SEPARADAS Y TELETRANSPORTABLES)
# ==============================================================================
func desplegar_triangulo_torres(centro: Vector2) -> void:
	if not _torres_triangulo.is_empty() or contenedor_entidades == null:
		return
	var angulos := [-PI * 0.5, PI / 6.0, 5.0 * PI / 6.0]
	var centro_clamped := centro.clamp(Vector2(650, 650), Vector2(5110, 2590))
	for i in range(3):
		var pos := centro_clamped + Vector2(cos(angulos[i]), sin(angulos[i])) * 490.0
		var torre := Node2D.new()
		torre.position = pos
		torre.set_meta("activada", false)
		torre.set_meta("progreso", 0.0)

		var anim := AnimatedSprite2D.new()
		var sf := SpriteFrames.new()
		sf.set_animation_loop("default", true)
		sf.set_animation_speed("default", 10.0)
		var fw: int = int(TEX_TORRE_SHEET.get_width() / 15.0)
		var fh: int = TEX_TORRE_SHEET.get_height()
		for f in range(15):
			var atlas := AtlasTexture.new()
			atlas.atlas = TEX_TORRE_SHEET
			atlas.region = Rect2(f * fw, 0, fw, fh)
			sf.add_frame("default", atlas)
		anim.sprite_frames = sf
		anim.pause() # Desactivadas pero listas: sin animación, color normal
		anim.frame = 0
		anim.scale = Vector2(0.76, 0.76)
		anim.modulate = Color.WHITE
		torre.add_child(anim)
		torre.set_meta("anim", anim)

		var bc := Node2D.new()
		bc.set_script(SCRIPT_BARRA_CIRCULAR)
		bc.set("max_value", 2.0)
		bc.set("value", 0.0)
		bc.set("radio", 72.0)
		bc.set("grosor", 10.0)
		bc.set("color_relleno", Color(0.25, 1.0, 0.75, 0.95))
		torre.add_child(bc)
		torre.set_meta("barra", bc)

		contenedor_entidades.add_child(torre)
		_torres_triangulo.append(torre)

	for i in range(3):
		var linea := Line2D.new()
		linea.width = 10.0
		linea.default_color = Color(0.35, 1.4, 1.05, 0.92)
		linea.visible = false
		linea.z_index = 4
		contenedor_entidades.add_child(linea)
		_lineas_triangulo.append(linea)

func _actualizar_rayos_electricos_triangulo() -> void:
	for i in range(3):
		var l: Line2D = _lineas_triangulo[i]
		var p_a: Vector2 = _torres_triangulo[i].global_position
		var p_b: Vector2 = _torres_triangulo[(i + 1) % 3].global_position
		var perp := (p_b - p_a).orthogonal().normalized()
		l.clear_points()
		l.add_point(p_a)
		for s in range(1, 8):
			var t := float(s) / 8.0
			var jitter := perp * randf_range(-16.0, 16.0)
			l.add_point(p_a.lerp(p_b, t) + jitter)
		l.add_point(p_b)
		l.width = randf_range(7.5, 12.5)

func _reubicar_triangulo_aleatorio() -> void:
	var nuevo_centro := Vector2(randf_range(650.0, 5110.0), randf_range(650.0, 2590.0))
	var angulos := [-PI * 0.5, PI / 6.0, 5.0 * PI / 6.0]
	for i in range(3):
		var t: Node2D = _torres_triangulo[i]
		t.position = nuevo_centro + Vector2(cos(angulos[i]), sin(angulos[i])) * 490.0
		t.set_meta("activada", false)
		t.set_meta("progreso", 0.0)
		var raw_bc = t.get_meta("barra")
		if is_instance_valid(raw_bc) and raw_bc is Node2D:
			raw_bc.set("value", 0.0)
		var raw_anim = t.get_meta("anim")
		if is_instance_valid(raw_anim) and raw_anim is AnimatedSprite2D:
			var a := raw_anim as AnimatedSprite2D
			a.pause()
			a.frame = 0
			a.modulate = Color(0.5, 0.55, 0.65, 0.45) # Opacas y sin animación en recarga

func _procesar_triangulo_torres(delta: float) -> void:
	if _torres_triangulo.size() < 3:
		return
	var vivos := _obtener_vivos()
	if _estado_triangulo == "inactivo":
		var activadas: int = 0
		for t in _torres_triangulo:
			if not is_instance_valid(t):
				continue
			if bool(t.get_meta("activada", false)):
				activadas += 1
				continue
			for h in vivos:
				if h.global_position.distance_to(t.global_position) <= 105.0:
					var p: float = float(t.get_meta("progreso", 0.0)) + delta
					t.set_meta("progreso", p)
					var raw_bc = t.get_meta("barra")
					if is_instance_valid(raw_bc) and raw_bc is Node2D:
						raw_bc.set("value", p)
					if p >= 2.0:
						t.set_meta("activada", true)
						var raw_anim = t.get_meta("anim")
						if is_instance_valid(raw_anim) and raw_anim is AnimatedSprite2D:
							var anim := raw_anim as AnimatedSprite2D
							anim.modulate = Color(1.1, 1.3, 1.2, 1.0)
							anim.play("default")
					break
		if activadas >= 3:
			_estado_triangulo = "activo"
			_timer_triangulo = 18.0 # Mayor duración activa
			for i in range(3):
				_lineas_triangulo[i].visible = true
			_actualizar_rayos_electricos_triangulo()
	elif _estado_triangulo == "activo":
		_timer_triangulo -= delta
		_actualizar_rayos_electricos_triangulo()
		var a := _torres_triangulo[0].global_position
		var b := _torres_triangulo[1].global_position
		var c := _torres_triangulo[2].global_position
		for h in vivos:
			if Geometry2D.point_is_inside_triangle(h.global_position, a, b, c) and h.has_method("curar_vida"):
				h.curar_vida(16.0 * delta)
		var pts := [a, b, c]
		for e in _obtener_enemigos_vivos():
			for i in range(3):
				var seg_a: Vector2 = pts[i]
				var seg_b: Vector2 = pts[(i + 1) % 3]
				var cercano := Geometry2D.get_closest_point_to_segment(e.global_position, seg_a, seg_b)
				if e.global_position.distance_to(cercano) <= 30.0:
					_aplicar_stun(e, 1.6)
					if e.has_method("recibir_dano"):
						e.recibir_dano(22.0 * delta, null)
		if _timer_triangulo <= 0.0:
			_estado_triangulo = "recarga"
			_timer_triangulo = 18.0
			for l in _lineas_triangulo:
				l.visible = false
			_reubicar_triangulo_aleatorio()
	elif _estado_triangulo == "recarga":
		_timer_triangulo -= delta
		if _timer_triangulo <= 0.0:
			_estado_triangulo = "inactivo"
			for t in _torres_triangulo:
				var raw_anim3 = t.get_meta("anim")
				if is_instance_valid(raw_anim3) and raw_anim3 is AnimatedSprite2D:
					var a3 := raw_anim3 as AnimatedSprite2D
					a3.modulate = Color.WHITE # No opacas al quedar listas
					a3.pause()
					a3.frame = 0

# ==============================================================================
# PILARES: LAVA PARABÓLICA Y CHARCOS DE LAVA
# ==============================================================================
func lanzar_lava_desde_pilar(pos_pilar: Vector2) -> void:
	if contenedor_entidades == null:
		return
	var origen := pos_pilar + Vector2(0.0, -255.0)
	var ang := randf() * TAU
	var dist := randf_range(160.0, 340.0)
	var destino := (pos_pilar + Vector2(cos(ang), sin(ang)) * dist).clamp(Vector2(100, 100), Vector2(5660, 3140))

	var bola := Node2D.new()
	bola.position = origen
	bola.z_index = 14
	bola.add_to_group("lavas_volando")
	bola.set_meta("origen", origen)
	bola.set_meta("destino", destino)
	bola.set_meta("t", 0.0)
	bola.set_meta("duracion", 1.15)

	var anim := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.set_animation_loop("default", false)
	sf.set_animation_speed("default", 13.0)
	var fw: int = int(TEX_LAVA_SHEET.get_width() / 15.0)
	var fh: int = TEX_LAVA_SHEET.get_height()
	for f in range(15):
		var atlas := AtlasTexture.new()
		atlas.atlas = TEX_LAVA_SHEET
		atlas.region = Rect2(f * fw, 0, fw, fh)
		sf.add_frame("default", atlas)
	anim.sprite_frames = sf
	anim.play("default")
	anim.scale = Vector2(0.26, 0.26)
	bola.add_child(anim)
	contenedor_entidades.add_child(bola)

func _crear_charco_lava(pos: Vector2) -> void:
	var charco := Node2D.new()
	charco.position = pos
	charco.z_index = -1
	charco.add_to_group("charcos_lava")
	charco.set_meta("vida_charco", 6.5)
	charco.set_meta("tick_dano", 0.0)

	var base := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(18):
		var a := i * TAU / 18.0
		pts.append(Vector2(cos(a) * 52.0, sin(a) * 34.0))
	base.polygon = pts
	base.color = Color(1.3, 0.35, 0.04, 0.78)
	charco.add_child(base)

	var nucleo := Polygon2D.new()
	nucleo.polygon = pts
	nucleo.scale = Vector2(0.62, 0.62)
	nucleo.color = Color(1.5, 0.85, 0.15, 0.9)
	charco.add_child(nucleo)
	contenedor_entidades.add_child(charco)

func _procesar_lavas_y_charcos(delta: float) -> void:
	if contenedor_entidades == null:
		return
	var vivos := _obtener_vivos()
	var enemigos := _obtener_enemigos_vivos()
	for n in contenedor_entidades.get_children():
		if not is_instance_valid(n):
			continue
		if n.is_in_group("lavas_volando"):
			var t: float = float(n.get_meta("t", 0.0)) + delta / float(n.get_meta("duracion", 1.15))
			n.set_meta("t", t)
			var orig: Vector2 = n.get_meta("origen", Vector2.ZERO)
			var dest: Vector2 = n.get_meta("destino", Vector2.ZERO)
			var tc := clampf(t, 0.0, 1.0)
			var arco := 4.0 * tc * (1.0 - tc) * 145.0
			(n as Node2D).position = orig.lerp(dest, tc) - Vector2(0.0, arco)
			if tc >= 1.0:
				for e in enemigos:
					if e.global_position.distance_to(dest) <= 55.0:
						if e.has_method("recibir_dano"):
							e.recibir_dano(22.0, null)
						_aplicar_quemadura_a_enemigo(e)
				for h in vivos:
					if h.global_position.distance_to(dest) <= 55.0 and h.has_method("recibir_dano"):
						h.recibir_dano(18.0, null)
				_crear_charco_lava(dest)
				n.queue_free()
		elif n.is_in_group("charcos_lava"):
			var v_c: float = float(n.get_meta("vida_charco", 0.0)) - delta
			n.set_meta("vida_charco", v_c)
			var tick: float = float(n.get_meta("tick_dano", 0.0)) - delta
			if tick <= 0.0:
				n.set_meta("tick_dano", 0.5)
				var pos_c: Vector2 = (n as Node2D).global_position
				for e in enemigos:
					if e.global_position.distance_to(pos_c) <= 52.0:
						if e.has_method("recibir_dano"):
							e.recibir_dano(10.0, null)
						_aplicar_quemadura_a_enemigo(e)
				for h in vivos:
					if h.global_position.distance_to(pos_c) <= 52.0 and h.has_method("recibir_dano"):
						h.recibir_dano(8.0, null)
			else:
				n.set_meta("tick_dano", tick)
			if v_c <= 0.8:
				(n as Node2D).modulate.a = clampf(v_c / 0.8, 0.0, 1.0)
			if v_c <= 0.0:
				n.queue_free()
