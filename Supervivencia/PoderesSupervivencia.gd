extends Node2D
class_name PoderesSupervivencia

## Módulo auxiliar para los poderes de las tarjetas exclusivas de Supervivencia
## y la prevención del bug de escala infinita en enemigos curados por Nexo Ígneo.

const SCRIPT_QUEMADURA_ENEMIGO: GDScript = preload("res://Supervivencia/EfectoQuemaduraEnemigo.gd")
const SCRIPT_BARRA_CIRCULAR: GDScript = preload("res://Supervivencia/BarraCircular.gd")
const TEX_TORRE_SHEET: Texture2D = preload("res://Supervivencia/Torre_biomecanica_sheet.png")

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
	var exp_node := Node2D.new()
	exp_node.position = centro
	exp_node.z_index = 15
	var circ := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(20):
		var a := i * TAU / 20.0
		pts.append(Vector2(cos(a) * 120.0, sin(a) * 120.0))
	circ.polygon = pts
	circ.scale = Vector2(0.15, 0.15)
	circ.color = Color(1.5, 0.55, 0.12, 0.85)
	exp_node.add_child(circ)
	contenedor_entidades.add_child(exp_node)
	var tw := exp_node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(circ, "scale", Vector2(1.05, 1.05), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(circ, "modulate:a", 0.0, 0.25)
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
# CARTA 6: TRIÁNGULO DE TORRES BIOMECÁNICAS
# ==============================================================================
func desplegar_triangulo_torres(centro: Vector2) -> void:
	if not _torres_triangulo.is_empty() or contenedor_entidades == null:
		return
	var angulos := [-PI * 0.5, PI / 6.0, 5.0 * PI / 6.0]
	for i in range(3):
		var pos := (centro + Vector2(cos(angulos[i]), sin(angulos[i])) * 310.0).clamp(Vector2(140, 140), Vector2(5620, 3100))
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
		anim.play("default")
		anim.scale = Vector2(0.35, 0.35)
		anim.modulate = Color(0.6, 0.65, 0.7, 0.85)
		torre.add_child(anim)
		torre.set_meta("anim", anim)

		var bc := Node2D.new()
		bc.set_script(SCRIPT_BARRA_CIRCULAR)
		bc.set("max_value", 2.0)
		bc.set("value", 0.0)
		bc.set("radio", 48.0)
		bc.set("grosor", 8.0)
		bc.set("color_relleno", Color(0.25, 1.0, 0.75, 0.95))
		torre.add_child(bc)
		torre.set_meta("barra", bc)

		contenedor_entidades.add_child(torre)
		_torres_triangulo.append(torre)

	for i in range(3):
		var linea := Line2D.new()
		linea.width = 9.0
		linea.default_color = Color(0.3, 1.35, 0.9, 0.88)
		linea.visible = false
		linea.z_index = 4
		contenedor_entidades.add_child(linea)
		_lineas_triangulo.append(linea)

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
				if h.global_position.distance_to(t.global_position) <= 85.0:
					var p: float = float(t.get_meta("progreso", 0.0)) + delta
					t.set_meta("progreso", p)
					var raw_bc = t.get_meta("barra")
					if is_instance_valid(raw_bc) and raw_bc is Node2D:
						raw_bc.set("value", p)
					if p >= 2.0:
						t.set_meta("activada", true)
						var raw_anim = t.get_meta("anim")
						if is_instance_valid(raw_anim) and raw_anim is AnimatedSprite2D:
							(raw_anim as AnimatedSprite2D).modulate = Color(1.1, 1.35, 1.2, 1.0)
					break
		if activadas >= 3:
			_estado_triangulo = "activo"
			_timer_triangulo = 10.0
			for i in range(3):
				_lineas_triangulo[i].clear_points()
				_lineas_triangulo[i].add_point(_torres_triangulo[i].global_position)
				_lineas_triangulo[i].add_point(_torres_triangulo[(i + 1) % 3].global_position)
				_lineas_triangulo[i].visible = true
	elif _estado_triangulo == "activo":
		_timer_triangulo -= delta
		# Regeneración continua a héroes dentro del triángulo
		var a := _torres_triangulo[0].global_position
		var b := _torres_triangulo[1].global_position
		var c := _torres_triangulo[2].global_position
		for h in vivos:
			if Geometry2D.point_is_inside_triangle(h.global_position, a, b, c) and h.has_method("curar_vida"):
				h.curar_vida(14.0 * delta)
		# Rayos detienen y aturden enemigos que tocan los lados
		var pts := [a, b, c]
		for e in _obtener_enemigos_vivos():
			for i in range(3):
				var seg_a: Vector2 = pts[i]
				var seg_b: Vector2 = pts[(i + 1) % 3]
				var cercano := Geometry2D.get_closest_point_to_segment(e.global_position, seg_a, seg_b)
				if e.global_position.distance_to(cercano) <= 28.0:
					_aplicar_stun(e, 1.6)
					if e.has_method("recibir_dano"):
						e.recibir_dano(22.0 * delta, null)
		if _timer_triangulo <= 0.0:
			_estado_triangulo = "recarga"
			_timer_triangulo = 16.0
			for l in _lineas_triangulo:
				l.visible = false
			for t in _torres_triangulo:
				t.set_meta("activada", false)
				t.set_meta("progreso", 0.0)
				var raw_bc2 = t.get_meta("barra")
				if is_instance_valid(raw_bc2) and raw_bc2 is Node2D:
					raw_bc2.set("value", 0.0)
				var raw_anim2 = t.get_meta("anim")
				if is_instance_valid(raw_anim2) and raw_anim2 is AnimatedSprite2D:
					(raw_anim2 as AnimatedSprite2D).modulate = Color(0.45, 0.45, 0.55, 0.7)
	elif _estado_triangulo == "recarga":
		_timer_triangulo -= delta
		if _timer_triangulo <= 0.0:
			_estado_triangulo = "inactivo"
			for t in _torres_triangulo:
				var raw_anim3 = t.get_meta("anim")
				if is_instance_valid(raw_anim3) and raw_anim3 is AnimatedSprite2D:
					(raw_anim3 as AnimatedSprite2D).modulate = Color(0.6, 0.65, 0.7, 0.85)
