extends Node2D
class_name PoderesSupervivencia

## Módulo auxiliar para los poderes de las tarjetas exclusivas de Supervivencia
## y la prevención del bug de escala infinita en enemigos curados por Nexo Ígneo.

const SCRIPT_QUEMADURA_ENEMIGO: GDScript = preload("res://Supervivencia/EfectoQuemaduraEnemigo.gd")
const SCRIPT_BARRA_CIRCULAR: GDScript = preload("res://Supervivencia/BarraCircular.gd")
const TEX_TORRE_SHEET: Texture2D = preload("res://Supervivencia/Torre_biomecanica_sheet.png")
const TEX_LAVA_SHEET: Texture2D = preload("res://Supervivencia/bola_pus_sheet.png")
const TEX_CHARCO_LAVA: Texture2D = preload("res://Supervivencia/charco_pus_sheet.png")
const TEX_COMIC_LYRA: Texture2D = preload("res://sprites/remake/lyra/evolution_idle/idle_0000.png")
const TEX_COMIC_PHAGOS: Texture2D = preload("res://sprites/remake/tank/idle/tank_idle_run_0.png")
const TEX_COMIC_AURA: Texture2D = preload("res://sprites/remake/support/attack/attack_0000.png")
const SFX_EXPLOSION: AudioStream = preload("res://audio/Explosion carta.wav")
const SFX_ZONA_LLAMAS: AudioStream = preload("res://Supervivencia/audios_opciones/zona_llamas_op1.wav")
const SFX_PIRAMIDES_ELEC: AudioStream = preload("res://audio/Piramide rayos.wav")
const SFX_PIRAMIDE_ACTIVADA: AudioStream = preload("res://sounds/turrok_passive.wav")
const SFX_PILAR_PUS: AudioStream = preload("res://Supervivencia/audios_opciones/pilar_pus_op1.wav")
const SFX_BARRA_CARGA: AudioStream = preload("res://Supervivencia/audios_opciones/barra_carga_op2.wav")
const SFX_PUS_SUELO: AudioStream = preload("res://Supervivencia/audios_opciones/pus_suelo_op3.wav")
const SFX_TARJETA_ELECTRICA: AudioStream = preload("res://audio/Tarjeta electrica.wav")
const SFX_ONDA_MORADA: AudioStream = preload("res://audio/Onda expansiva tarjeta.wav")
const SFX_CORTES_FRENESI: AudioStream = preload("res://audio/Cortes frenesi.wav")
const SFX_ACTIVACION_FRENESI: AudioStream = preload("res://sounds/Frenesi celular 2.wav")

var contenedor_entidades: Node2D = null
var heroes_ref: Array[CharacterBody2D] = []

# Flags y acumuladores de tarjetas exclusivas
var tiene_arcos_electricos: bool = false
var tiene_onda_morada: bool = false
var tiene_quinto_explosivo: bool = false
var tiene_contencion_ignea: bool = false
var tiene_triangulo_torres: bool = false

var nivel_arcos_electricos: int = 0
var nivel_onda_morada: int = 0
var nivel_quinto_explosivo: int = 0
var nivel_contencion_ignea: int = 0

var _timer_electrico: float = 4.5
var _timer_onda_morada: float = 5.5

# Triángulo de torres biomecánicas
var _torres_triangulo: Array[Node2D] = []
var _estado_triangulo: String = "inactivo" # inactivo, activo, recarga
var _timer_triangulo: float = 0.0
var _tiempo_carga_triangulo: float = 2.0
var _lineas_triangulo: Array[Line2D] = []
var _rayos_enemigos_triangulo: Dictionary = {}
var _player_piramides_loop: AudioStreamPlayer = null
var _player_barra_carga: AudioStreamPlayer = null
var _cooldown_sfx_barra_carga: float = 0.0

func _reproducir_sfx_mundo(stream: AudioStream, pos_mundo: Vector2, radio_max: float = 880.0, pitch: float = 1.0, extra_db: float = 0.0) -> void:
	if stream == null or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_2d()
	var factor_dist: float = 1.0
	if cam != null:
		var dist := pos_mundo.distance_to(cam.global_position)
		if dist > radio_max:
			return
		factor_dist = clampf(1.0 - (dist / radio_max) * 0.45, 0.35, 1.0)
	var vol_global: float = 1.0
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and "volumen_sfx" in gestor:
		vol_global = float(gestor.get("volumen_sfx"))
	var vol_final: float = vol_global * factor_dist
	if vol_final <= 0.01:
		return
	var sfx := AudioStreamPlayer.new()
	sfx.stream = stream
	var en_crono_sfx: bool = gestor != null and gestor.get("crono_desatada_activa") == true
	sfx.pitch_scale = pitch * (0.58 if en_crono_sfx else 1.0)
	sfx.volume_db = linear_to_db(vol_final) + extra_db
	add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()

# Qué hace: Reproduce el efecto de activación de Frenesí celular en Supervivencia.
# Para qué sirve: Confirma sonoramente el inicio de la habilidad conjunta durante la pausa cinematográfica.
# Cómo funciona: El reproductor usa el bus SFX y PROCESS_MODE_ALWAYS para seguir sonando mientras el árbol está pausado.
func _reproducir_sfx_activacion_frenesi() -> void:
	var reproductor := AudioStreamPlayer.new()
	reproductor.name = "ReproductorFrenesiCelular"
	reproductor.stream = SFX_ACTIVACION_FRENESI
	reproductor.bus = "SFX"
	reproductor.volume_db = 8.0
	reproductor.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(reproductor)
	reproductor.finished.connect(reproductor.queue_free)
	reproductor.play()

func reproducir_sfx_barra_carga(pos_mundo: Vector2, progreso_norm: float) -> void:
	if SFX_BARRA_CARGA == null or not is_inside_tree() or _cooldown_sfx_barra_carga > 0.0:
		return
	var cam := get_viewport().get_camera_2d()
	var factor_dist: float = 1.0
	if cam != null:
		var dist := pos_mundo.distance_to(cam.global_position)
		if dist > 900.0:
			return
		factor_dist = clampf(1.0 - (dist / 900.0) * 0.45, 0.35, 1.0)
	var vol_global: float = 1.0
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and "volumen_sfx" in gestor:
		vol_global = float(gestor.get("volumen_sfx"))
	var vol_final: float = vol_global * factor_dist
	if vol_final <= 0.01:
		return
	if _player_barra_carga == null or not is_instance_valid(_player_barra_carga):
		_player_barra_carga = AudioStreamPlayer.new()
		_player_barra_carga.stream = SFX_BARRA_CARGA
		add_child(_player_barra_carga)
	if _player_barra_carga.playing:
		return
	_player_barra_carga.pitch_scale = lerpf(0.92, 1.24, clampf(progreso_norm, 0.0, 1.0))
	_player_barra_carga.volume_db = linear_to_db(vol_final) - 10.0
	_player_barra_carga.play()
	_cooldown_sfx_barra_carga = 0.50

func _actualizar_sfx_piramides_bucle(activo: bool, centro_triangulo: Vector2) -> void:
	if not activo:
		if _player_piramides_loop != null and is_instance_valid(_player_piramides_loop) and _player_piramides_loop.playing:
			_player_piramides_loop.stop()
		return
	if SFX_PIRAMIDES_ELEC == null or not is_inside_tree():
		return
	if _player_piramides_loop == null or not is_instance_valid(_player_piramides_loop):
		_player_piramides_loop = AudioStreamPlayer.new()
		var stream_loop: AudioStream = SFX_PIRAMIDES_ELEC
		var raw_wav: AudioStream = SFX_PIRAMIDES_ELEC
		if raw_wav is AudioStreamWAV:
			var wav_dup := (raw_wav as AudioStreamWAV).duplicate() as AudioStreamWAV
			wav_dup.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav_dup.loop_begin = 0
			wav_dup.loop_end = int(round(wav_dup.get_length() * float(wav_dup.mix_rate)))
			stream_loop = wav_dup
		_player_piramides_loop.stream = stream_loop
		_player_piramides_loop.finished.connect(func():
			if _estado_triangulo == "activo" and is_instance_valid(_player_piramides_loop):
				_player_piramides_loop.play()
		)
		add_child(_player_piramides_loop)
	var cam := get_viewport().get_camera_2d()
	var factor_dist: float = 1.0
	if cam != null:
		var dist := centro_triangulo.distance_to(cam.global_position)
		factor_dist = clampf(1.0 - maxf(0.0, dist - 220.0) / 1450.0, 0.0, 1.0)
	var vol_global: float = 1.0
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and "volumen_sfx" in gestor:
		vol_global = float(gestor.get("volumen_sfx"))
	var vol_final: float = vol_global * factor_dist
	_player_piramides_loop.volume_db = -80.0 if vol_final <= 0.01 else linear_to_db(vol_final) - 3.5
	if not _player_piramides_loop.playing:
		_player_piramides_loop.play()

func _exit_tree() -> void:
	if _player_piramides_loop != null and is_instance_valid(_player_piramides_loop):
		_player_piramides_loop.stop()
	_limpiar_rayos_enemigos_triangulo()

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
	_cooldown_sfx_barra_carga = maxf(0.0, _cooldown_sfx_barra_carga - delta)
	_proteger_escala_enemigos()
	_procesar_orbes_electricos(delta)
	_procesar_ondas_moradas(delta)
	_procesar_ondas_fuego_particulas(delta)
	_procesar_ralentizaciones_y_stuns(delta)
	_procesar_triangulo_torres(delta)
	_procesar_lavas_y_charcos(delta)

	if tiene_arcos_electricos:
		var nv_arc: int = maxi(1, nivel_arcos_electricos)
		_timer_electrico -= delta
		if _timer_electrico <= 0.0:
			_timer_electrico = 4.5
			var num_orbes: int = 1 + nv_arc
			for h in _obtener_vivos():
				_reproducir_sfx_mundo(SFX_TARJETA_ELECTRICA, h.global_position, 950.0, randf_range(0.95, 1.06), -2.5)
				for k in range(num_orbes):
					_crear_orbe_electrico(h.global_position, randf() * TAU, nv_arc)

	if tiene_onda_morada:
		var nv_ond: int = maxi(1, nivel_onda_morada)
		_timer_onda_morada -= delta
		if _timer_onda_morada <= 0.0:
			_timer_onda_morada = maxf(2.6, 5.5 - 0.5 * float(nv_ond - 1))
			for h in _obtener_vivos():
				_crear_onda_morada(h.global_position, nv_ond)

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
func _crear_orbe_electrico(origen: Vector2, angulo: float, nivel: int = 1) -> void:
	var nv: int = maxi(1, nivel)
	var orbe := Node2D.new()
	orbe.position = origen
	orbe.z_index = 12
	orbe.add_to_group("orbes_electricos")
	orbe.set_meta("dir", Vector2(cos(angulo), sin(angulo)))
	orbe.set_meta("dist_recorrida", 0.0)
	orbe.set_meta("rebotes", 2 + nv)
	orbe.set_meta("dano", 34.0 * (1.0 + 0.35 * float(nv - 1)))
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
			_reproducir_sfx_mundo(SFX_TARJETA_ELECTRICA, impacto.global_position, 950.0, randf_range(1.02, 1.18), -3.0)
			golpeados.append(impacto)
			orbe.set_meta("golpeados", golpeados)
			if impacto.has_method("recibir_dano"):
				impacto.recibir_dano(float(orbe.get_meta("dano", 34.0)), null)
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
func _crear_onda_morada(origen: Vector2, nivel: int = 1) -> void:
	_reproducir_sfx_mundo(SFX_ONDA_MORADA, origen, 950.0, randf_range(0.95, 1.05), -3.0)
	var nv: int = maxi(1, nivel)
	var onda := Node2D.new()
	onda.position = origen
	onda.z_index = 3
	onda.add_to_group("ondas_moradas")
	onda.set_meta("radio", 22.0)
	onda.set_meta("radio_max", 225.0 + 35.0 * float(nv - 1))
	onda.set_meta("dano", 28.0 * (1.0 + 0.40 * float(nv - 1)))
	onda.set_meta("slow_factor", maxf(0.30, 0.55 - 0.05 * float(nv - 1)))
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
		var dano_o: float = float(onda.get_meta("dano", 28.0))
		var factor_slow: float = float(onda.get_meta("slow_factor", 0.55))
		var radio_max_o: float = float(onda.get_meta("radio_max", 225.0))
		for e in enemigos:
			if not golpeados.has(e) and (onda as Node2D).global_position.distance_to(e.global_position) <= r:
				golpeados.append(e)
				if e.has_method("recibir_dano"):
					e.recibir_dano(dano_o, null)
				_aplicar_ralentizacion(e, 3.0, factor_slow)
		onda.set_meta("golpeados", golpeados)
		if r >= radio_max_o:
			onda.queue_free()

func _aplicar_ralentizacion(enemigo: Node2D, duracion: float, factor: float) -> void:
	if not is_instance_valid(enemigo) or not ("velocidad_movimiento" in enemigo):
		return
	if enemigo.is_in_group("heroes") and enemigo.has_method("aplicar_ralentizacion"):
		enemigo.call("aplicar_ralentizacion", factor, duracion)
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
	var nv: int = maxi(1, nivel_quinto_explosivo)
	var cada_n: int = maxi(3, 5 - maxi(0, nv - 2))
	var contador: int = int(heroe.get_meta("contador_ataques_sup", 0)) + 1
	if contador < cada_n:
		heroe.set_meta("contador_ataques_sup", contador)
		return
	heroe.set_meta("contador_ataques_sup", 0)
	var raw_objetivo = heroe.get("enemigo_objetivo")
	if not (is_instance_valid(raw_objetivo) and raw_objetivo is Node2D):
		raw_objetivo = heroe.get("objetivo_actual")
	var objetivo: Node2D = raw_objetivo if (is_instance_valid(raw_objetivo) and raw_objetivo is Node2D) else null
	if objetivo == null:
		var best_d := 520.0
		for e in _obtener_enemigos_vivos():
			var d := heroe.global_position.distance_to(e.global_position)
			if d < best_d:
				best_d = d
				objetivo = e
	if objetivo == null:
		return
	var dano_exp: float = maxf(35.0, dano * 1.2) * (1.0 + 0.45 * float(nv - 1))
	var radio_exp: float = 135.0 + 25.0 * float(nv - 1)
	var dist_obj: float = heroe.global_position.distance_to(objetivo.global_position)
	if dist_obj > 95.0:
		# Si es ataque a distancia, sincronizar brevemente con la llegada del proyectil al enemigo
		var tw_ret := create_tween()
		tw_ret.tween_interval(clampf(dist_obj / 1400.0, 0.08, 0.25))
		tw_ret.tween_callback(func():
			if is_instance_valid(objetivo):
				_crear_explosion_area(objetivo.global_position, dano_exp, radio_exp)
		)
	else:
		_crear_explosion_area(objetivo.global_position, dano_exp, radio_exp)

func _crear_explosion_area(centro: Vector2, dano_area: float, radio_area: float = 135.0) -> void:
	for e in _obtener_enemigos_vivos():
		if e.global_position.distance_to(centro) <= radio_area and e.has_method("recibir_dano"):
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
		pts.append(Vector2(cos(a) * radio_area, sin(a) * radio_area))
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
	tw.tween_property(anillo_area, "radio", radio_area, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(anillo_area, "modulate:a", 0.0, 0.38)
	tw.chain().tween_interval(0.3)
	tw.chain().tween_callback(exp_node.queue_free)

# ==============================================================================
# CARTA 5: ONDAS EXPANSIVAS FORMADAS POR PARTÍCULAS DE FUEGO
# ==============================================================================
func lanzar_onda_fuego_particulas(pos: Vector2) -> void:
	if contenedor_entidades == null:
		return
	_reproducir_sfx_mundo(SFX_ZONA_LLAMAS, pos, 980.0, randf_range(0.92, 1.02), 4.5)
	for idx_f in range(3):
		var delay_f: float = 0.06 + float(idx_f) * 0.07
		var pitch_f: float = randf_range(0.86, 1.22)
		var tw_f := create_tween()
		tw_f.tween_interval(delay_f)
		tw_f.tween_callback(func():
			if is_inside_tree():
				_reproducir_sfx_mundo(SFX_ZONA_LLAMAS, pos, 980.0, pitch_f, 2.5)
		)
	var nv: int = maxi(1, nivel_contencion_ignea)
	var onda := Node2D.new()
	onda.position = pos
	onda.z_index = 6
	onda.add_to_group("ondas_fuego_particulas")
	onda.set_meta("radio_actual", 32.0)
	onda.set_meta("radio_max", 360.0 + 45.0 * float(nv - 1))
	onda.set_meta("dano", 85.0 * (1.0 + 0.35 * float(nv - 1)))
	onda.set_meta("burn_dps", 16.0 * (1.0 + 0.30 * float(nv - 1)))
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
		var dano_f: float = float(onda.get_meta("dano", 85.0))
		var burn_dps_f: float = float(onda.get_meta("burn_dps", 16.0))
		var radio_max_f: float = float(onda.get_meta("radio_max", 360.0))
		for e in enemigos:
			if not golpeados.has(e) and (onda as Node2D).global_position.distance_to(e.global_position) <= r:
				golpeados.append(e)
				if e.has_method("recibir_dano"):
					e.recibir_dano(dano_f, null)
				_aplicar_quemadura_a_enemigo(e, false, burn_dps_f)
		onda.set_meta("golpeados", golpeados)
		if r >= radio_max_f:
			onda.queue_free()

func _aplicar_quemadura_a_enemigo(enemigo: Node2D, es_pus: bool = false, dps_custom: float = 16.0) -> void:
	if not is_instance_valid(enemigo):
		return
	var existente: Node = enemigo.get_node_or_null("EfectoQuemaduraEnemigo")
	if existente != null:
		existente.set_meta("tiempo_restante", 5.0)
		if dps_custom > float(existente.get_meta("dano_seg", 16.0)):
			existente.set_meta("dano_seg", dps_custom)
		return
	var q := Node.new()
	q.name = "EfectoQuemaduraEnemigo"
	q.set_meta("tiempo_restante", 5.0)
	q.set_meta("dano_seg", dps_custom)
	q.set_meta("es_pus", es_pus)
	q.set_script(SCRIPT_QUEMADURA_ENEMIGO)
	enemigo.add_child(q)

# ==============================================================================
# PIRÁMIDES BIOMECÁNICAS EN MAPA (FUERA DEL CENTRO, FRECUENTES EN ZONA PELIGROSA)
# ==============================================================================
const MAPA_SUP_ANCHO: float = 5760.0
const MAPA_SUP_ALTO: float = 3240.0

func _distancia_normalizada_zona(pos: Vector2) -> float:
	var uv := Vector2(pos.x / MAPA_SUP_ANCHO, pos.y / MAPA_SUP_ALTO)
	var d := (uv - Vector2(0.5, 0.5)).abs() * 2.0
	return (d * Vector2(1.0, 0.85)).length()

func _esta_cerca_de_pilar(pos: Vector2, min_dist: float = 210.0) -> bool:
	if not is_inside_tree():
		return false
	var _arbol_grp_630_1 := get_tree()
	var _nodos_grp_630_1: Array[Node] = []
	if _arbol_grp_630_1 != null:
		_nodos_grp_630_1 = _arbol_grp_630_1.get_nodes_in_group("pilares_lava")
	for p in _nodos_grp_630_1:
		if is_instance_valid(p) and p is Node2D:
			if (p as Node2D).global_position.distance_to(pos) < min_dist:
				return true
	return false

func _buscar_posiciones_triangulo_mapa() -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var radio_tri: float = 490.0
	for intento in range(70):
		var exigir_peligro: bool = (intento < 52) # Mayor probabilidad en áreas de peligro
		var centro := Vector2(rng.randf_range(420.0, MAPA_SUP_ANCHO - 420.0), rng.randf_range(380.0, MAPA_SUP_ALTO - 380.0))
		var dist_c := _distancia_normalizada_zona(centro)
		if exigir_peligro and dist_c < 0.62:
			continue
		if not exigir_peligro and dist_c < 0.44:
			continue
		var ang_base := rng.randf_range(0.0, TAU)
		var angulos := [ang_base, ang_base + TAU / 3.0, ang_base + 2.0 * TAU / 3.0]
		var verts: Array[Vector2] = []
		var valido := true
		for i in range(3):
			var v := (centro + Vector2(cos(angulos[i]), sin(angulos[i])) * radio_tri).clamp(Vector2(210.0, 230.0), Vector2(MAPA_SUP_ANCHO - 210.0, MAPA_SUP_ALTO - 230.0))
			if _distancia_normalizada_zona(v) < 0.36 or _esta_cerca_de_pilar(v, 210.0):
				valido = false
				break
			verts.append(v)
		if valido:
			return verts

	# Respaldo seguro fuera del suelo central y separado de pilares
	var respaldo: Array[Vector2] = []
	for i in range(3):
		var base_ang := -PI * 0.5 + float(i) * (TAU / 3.0)
		var candidato: Vector2 = (Vector2(MAPA_SUP_ANCHO * 0.5, MAPA_SUP_ALTO * 0.5) + Vector2(cos(base_ang), sin(base_ang)) * 1250.0).clamp(Vector2(210.0, 230.0), Vector2(MAPA_SUP_ANCHO - 210.0, MAPA_SUP_ALTO - 230.0))
		for paso in range(12):
			if not _esta_cerca_de_pilar(candidato, 210.0):
				break
			candidato = (candidato + Vector2(cos(paso * 0.6), sin(paso * 0.6)) * 220.0).clamp(Vector2(210.0, 230.0), Vector2(MAPA_SUP_ANCHO - 210.0, MAPA_SUP_ALTO - 230.0))
		respaldo.append(candidato)
	return respaldo

func desplegar_triangulo_torres_mapa() -> void:
	if not _torres_triangulo.is_empty() or contenedor_entidades == null:
		return
	var posiciones := _buscar_posiciones_triangulo_mapa()
	for i in range(3):
		var pos := posiciones[i]
		var torre := Node2D.new()
		torre.position = pos
		torre.add_to_group("torres_triangulo")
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
		torre.set_meta("color_base_animacion", anim.modulate)

		var cuerpo_torre := StaticBody2D.new()
		cuerpo_torre.name = "ColisionPiramide"
		cuerpo_torre.collision_layer = 1
		cuerpo_torre.collision_mask = 0
		var colision_torre := CollisionShape2D.new()
		var forma_torre := CapsuleShape2D.new()
		forma_torre.radius = 42.0
		forma_torre.height = 176.0
		colision_torre.shape = forma_torre
		colision_torre.rotation = PI * 0.5
		colision_torre.position = Vector2(0.0, 86.0)
		cuerpo_torre.add_child(colision_torre)
		torre.add_child(cuerpo_torre)

		var bc := Node2D.new()
		bc.set_script(SCRIPT_BARRA_CIRCULAR)
		bc.set("max_value", _tiempo_carga_triangulo)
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

func _actualizar_rayo_enemigo_triangulo(enemigo: Node2D, origen: Vector2) -> void:
	var id_enemigo: int = enemigo.get_instance_id()
	var lineas: Array = _rayos_enemigos_triangulo.get(id_enemigo, [])
	if lineas.size() < 2 or not is_instance_valid(lineas[0]) or not is_instance_valid(lineas[1]):
		for linea_existente in lineas:
			if is_instance_valid(linea_existente):
				linea_existente.queue_free()
		var resplandor := Line2D.new()
		resplandor.name = "ResplandorRayoPiramide"
		resplandor.width = 8.0
		resplandor.default_color = Color(0.18, 0.82, 1.0, 0.48)
		resplandor.z_index = 9
		resplandor.antialiased = true
		contenedor_entidades.add_child(resplandor)
		var nucleo := Line2D.new()
		nucleo.name = "NucleoRayoPiramide"
		nucleo.width = 2.5
		nucleo.default_color = Color(0.9, 0.98, 1.0, 0.98)
		nucleo.z_index = 10
		nucleo.antialiased = true
		contenedor_entidades.add_child(nucleo)
		lineas = [resplandor, nucleo]
		_rayos_enemigos_triangulo[id_enemigo] = lineas

	var inicio: Vector2 = contenedor_entidades.to_local(origen)
	var fin: Vector2 = contenedor_entidades.to_local(enemigo.global_position)
	var perpendicular := (fin - inicio).orthogonal().normalized()
	var puntos := PackedVector2Array([inicio])
	for paso in range(1, 5):
		var progreso: float = float(paso) / 5.0
		puntos.append(inicio.lerp(fin, progreso) + perpendicular * randf_range(-8.0, 8.0))
	puntos.append(fin)
	for linea in lineas:
		linea.points = puntos


func _limpiar_rayos_enemigos_triangulo(ids_activos: Dictionary = {}) -> void:
	for id_enemigo in _rayos_enemigos_triangulo.keys():
		if ids_activos.has(id_enemigo):
			continue
		for linea in _rayos_enemigos_triangulo[id_enemigo]:
			if is_instance_valid(linea):
				linea.queue_free()
		_rayos_enemigos_triangulo.erase(id_enemigo)

func _reubicar_triangulo_aleatorio() -> void:
	var posiciones := _buscar_posiciones_triangulo_mapa()
	for i in range(3):
		var t: Node2D = _torres_triangulo[i]
		t.position = posiciones[i]
		t.set_meta("activada", false)
		t.set_meta("progreso", 0.0)
		var raw_bc = t.get_meta("barra")
		if is_instance_valid(raw_bc) and raw_bc is Node2D:
			raw_bc.set("max_value", _tiempo_carga_triangulo)
			raw_bc.set("value", 0.0)
		var raw_anim = t.get_meta("anim")
		if is_instance_valid(raw_anim) and raw_anim is AnimatedSprite2D:
			var a := raw_anim as AnimatedSprite2D
			a.pause()
			a.frame = 0
			var color_recarga := Color(0.5, 0.55, 0.65, 0.45)
			t.set_meta("color_base_animacion", color_recarga)
			a.modulate = color_recarga

func _actualizar_translucidez_piramides() -> void:
	for torre in _torres_triangulo:
		if not is_instance_valid(torre):
			continue
		var raw_anim = torre.get_meta("anim", null)
		if not is_instance_valid(raw_anim) or not raw_anim is AnimatedSprite2D:
			continue
		var color_base: Color = torre.get_meta("color_base_animacion", Color.WHITE)
		var detras: bool = false
		for heroe in _obtener_vivos():
			var posicion_local: Vector2 = torre.to_local(heroe.global_position)
			if absf(posicion_local.x) <= 170.0 and posicion_local.y >= -160.0 and posicion_local.y <= 45.0:
				detras = true
				break
		var alpha: float = 0.42 if detras else 1.0
		var color_final: Color = color_base
		color_final.a *= alpha
		raw_anim.modulate = color_final

func _procesar_triangulo_torres(delta: float) -> void:
	if _torres_triangulo.size() < 3:
		_limpiar_rayos_enemigos_triangulo()
		return
	if _estado_triangulo != "activo":
		_limpiar_rayos_enemigos_triangulo()
	var vivos := _obtener_vivos()
	_actualizar_translucidez_piramides()
	if _estado_triangulo == "inactivo":
		var activadas: int = 0
		for t in _torres_triangulo:
			if not is_instance_valid(t):
				continue
			if t.get_meta("activada", false) == true:
				activadas += 1
				continue
			var heroe_en_torre := false
			var centro_activacion: Vector2 = t.global_position + Vector2(0.0, 70.0)
			for h in vivos:
				if h.global_position.distance_to(centro_activacion) <= 165.0:
					heroe_en_torre = true
					var p: float = float(t.get_meta("progreso", 0.0)) + delta
					t.set_meta("progreso", p)
					var raw_bc = t.get_meta("barra")
					if is_instance_valid(raw_bc) and raw_bc is Node2D:
						raw_bc.set("value", p)
					if p < _tiempo_carga_triangulo:
						reproducir_sfx_barra_carga(t.global_position, p / maxf(0.1, _tiempo_carga_triangulo))
					if p >= _tiempo_carga_triangulo:
						t.set_meta("activada", true)
						_reproducir_sfx_mundo(SFX_PIRAMIDE_ACTIVADA, t.global_position, 1200.0, 1.0, 0.0)
						var raw_anim = t.get_meta("anim")
						if is_instance_valid(raw_anim) and raw_anim is AnimatedSprite2D:
							var anim := raw_anim as AnimatedSprite2D
							var color_activa := Color(1.1, 1.3, 1.2, 1.0)
							t.set_meta("color_base_animacion", color_activa)
							anim.modulate = color_activa
							anim.play("default")
					break
			if not heroe_en_torre:
				var p_act: float = float(t.get_meta("progreso", 0.0))
				if p_act > 0.0:
					var p_dec: float = maxf(0.0, p_act - delta * 0.45)
					t.set_meta("progreso", p_dec)
					var raw_bc = t.get_meta("barra")
					if is_instance_valid(raw_bc) and raw_bc is Node2D:
						raw_bc.set("value", p_dec)
		if activadas >= 3:
			_estado_triangulo = "activo"
			_timer_triangulo = 18.0 # Mayor duración activa
			for i in range(3):
				_lineas_triangulo[i].visible = true
			_actualizar_rayos_electricos_triangulo()
			var centro_ini: Vector2 = (_torres_triangulo[0].global_position + _torres_triangulo[1].global_position + _torres_triangulo[2].global_position) / 3.0
			_actualizar_sfx_piramides_bucle(true, centro_ini)
	elif _estado_triangulo == "activo":
		_timer_triangulo -= delta
		_actualizar_rayos_electricos_triangulo()
		var a := _torres_triangulo[0].global_position
		var b := _torres_triangulo[1].global_position
		var c := _torres_triangulo[2].global_position
		_actualizar_sfx_piramides_bucle(true, (a + b + c) / 3.0)
		for h in vivos:
			if Geometry2D.point_is_inside_triangle(h.global_position, a, b, c) and h.has_method("curar_vida"):
				h.curar_vida(16.0 * delta)
		var pts := [a, b, c]
		var enemigos_con_rayo: Dictionary = {}
		for e in _obtener_enemigos_vivos():
			var dentro_triangulo: bool = Geometry2D.point_is_inside_triangle(e.global_position, a, b, c)
			var recibir_dano_triangulo: bool = dentro_triangulo
			if dentro_triangulo:
				var origen_rayo: Vector2 = a
				var distancia_rayo: float = e.global_position.distance_squared_to(a)
				for punto_torre in [b, c]:
					var distancia_punto: float = e.global_position.distance_squared_to(punto_torre)
					if distancia_punto < distancia_rayo:
						distancia_rayo = distancia_punto
						origen_rayo = punto_torre
				_actualizar_rayo_enemigo_triangulo(e, origen_rayo)
				enemigos_con_rayo[e.get_instance_id()] = true
			for i in range(3):
				var seg_a: Vector2 = pts[i]
				var seg_b: Vector2 = pts[(i + 1) % 3]
				var cercano := Geometry2D.get_closest_point_to_segment(e.global_position, seg_a, seg_b)
				if e.global_position.distance_to(cercano) <= 30.0:
					_aplicar_stun(e, 1.6)
					recibir_dano_triangulo = true
			if recibir_dano_triangulo and e.has_method("recibir_dano"):
				e.recibir_dano(22.0 * delta, null)
		_limpiar_rayos_enemigos_triangulo(enemigos_con_rayo)
		if _timer_triangulo <= 0.0:
			_estado_triangulo = "recarga"
			_timer_triangulo = 60.0
			_tiempo_carga_triangulo = minf(12.5, _tiempo_carga_triangulo + 1.5)
			_actualizar_sfx_piramides_bucle(false, Vector2.ZERO)
			_limpiar_rayos_enemigos_triangulo()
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
					t.set_meta("color_base_animacion", Color.WHITE)
					a3.modulate = Color.WHITE
					a3.pause()
					a3.frame = 0

# ==============================================================================
# PILARES: LAVA PARABÓLICA Y CHARCOS DE LAVA
# ==============================================================================
func lanzar_lava_desde_pilar(pos_pilar: Vector2) -> void:
	if contenedor_entidades == null:
		return
	_reproducir_sfx_mundo(SFX_PILAR_PUS, pos_pilar, 920.0, randf_range(0.94, 1.06), 4.5)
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
	bola.set_meta("duracion", 1.55)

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
	anim.pause()
	anim.frame = 0
	anim.scale = Vector2(0.58, 0.58)
	bola.add_child(anim)
	bola.set_meta("anim_bola", anim)
	contenedor_entidades.add_child(bola)

func _crear_charco_lava(pos: Vector2) -> void:
	var charco := Node2D.new()
	charco.position = pos
	charco.z_index = -1
	charco.add_to_group("charcos_lava")
	charco.set_meta("vida_charco", 6.5)
	charco.set_meta("tick_dano", 0.0)
	_reproducir_sfx_mundo(SFX_PUS_SUELO, pos, 920.0, randf_range(0.95, 1.05), 4.0)

	var anim := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.set_animation_loop("default", true)
	sf.set_animation_speed("default", 10.0)
	var fw: int = int(TEX_CHARCO_LAVA.get_width() / 15.0)
	var fh: int = TEX_CHARCO_LAVA.get_height()
	for f in range(15):
		var atlas := AtlasTexture.new()
		atlas.atlas = TEX_CHARCO_LAVA
		atlas.region = Rect2(f * fw, 0, fw, fh)
		sf.add_frame("default", atlas)
	anim.sprite_frames = sf
	anim.play("default")
	anim.scale = Vector2(0.42, 0.32)
	charco.add_child(anim)
	contenedor_entidades.add_child(charco)

func _procesar_lavas_y_charcos(delta: float) -> void:
	if contenedor_entidades == null:
		return
	var g_cr := get_node_or_null("/root/GestorGlobal")
	var en_crono: bool = g_cr != null and g_cr.get("crono_desatada_activa") == true
	if en_crono:
		delta *= 0.22
	var vivos := _obtener_vivos()
	var enemigos := _obtener_enemigos_vivos()
	for n in contenedor_entidades.get_children():
		if not is_instance_valid(n):
			continue
		if n.is_in_group("lavas_volando"):
			var t: float = float(n.get_meta("t", 0.0)) + delta / float(n.get_meta("duracion", 1.55))
			n.set_meta("t", t)
			var orig: Vector2 = n.get_meta("origen", Vector2.ZERO)
			var dest: Vector2 = n.get_meta("destino", Vector2.ZERO)
			var tc := clampf(t, 0.0, 1.0)
			var arco := 4.0 * tc * (1.0 - tc) * 145.0
			(n as Node2D).position = orig.lerp(dest, tc) - Vector2(0.0, arco)
			var raw_anim_b = n.get_meta("anim_bola", null)
			if is_instance_valid(raw_anim_b) and raw_anim_b is AnimatedSprite2D:
				(raw_anim_b as AnimatedSprite2D).frame = clampi(int(pow(tc, 1.65) * 14.0), 0, 14)
			if tc >= 1.0:
				for e in enemigos:
					if e.global_position.distance_to(dest) <= 85.0:
						if e.has_method("recibir_dano"):
							e.recibir_dano(22.0, null)
						_aplicar_quemadura_a_enemigo(e, true)
						_aplicar_ralentizacion(e, 2.0, 0.58)
				for h in vivos:
					if h.global_position.distance_to(dest) <= 85.0:
						if h.has_method("recibir_dano"):
							h.recibir_dano(18.0, null)
						_aplicar_quemadura_a_enemigo(h, true)
						_aplicar_ralentizacion(h, 2.0, 0.58)
				_crear_charco_lava(dest)
				n.queue_free()
		elif n.is_in_group("charcos_lava"):
			for ch_c in n.get_children():
				if ch_c is AnimatedSprite2D:
					(ch_c as AnimatedSprite2D).speed_scale = 0.22 if en_crono else 1.0
			var v_c: float = float(n.get_meta("vida_charco", 0.0)) - delta
			n.set_meta("vida_charco", v_c)
			var tick: float = float(n.get_meta("tick_dano", 0.0)) - delta
			if tick <= 0.0:
				n.set_meta("tick_dano", 0.5)
				var pos_c: Vector2 = (n as Node2D).global_position
				for e in enemigos:
					if e.global_position.distance_to(pos_c) <= 85.0:
						if e.has_method("recibir_dano"):
							e.recibir_dano(10.0, null)
						_aplicar_quemadura_a_enemigo(e, true)
						_aplicar_ralentizacion(e, 1.5, 0.58)
				for h in vivos:
					if h.global_position.distance_to(pos_c) <= 85.0:
						if h.has_method("recibir_dano"):
							h.recibir_dano(8.0, null)
						_aplicar_quemadura_a_enemigo(h, true)
						_aplicar_ralentizacion(h, 1.5, 0.58)
			else:
				n.set_meta("tick_dano", tick)
			if v_c <= 0.8:
				(n as Node2D).modulate.a = clampf(v_c / 0.8, 0.0, 1.0)
			if v_c <= 0.0:
				n.queue_free()

# ==============================================================================
# HABILIDAD CONJUNTA DE LOS 3 HÉROES: PRESENTACIÓN CÓMIC + CORTES NEÓN SELECTIVOS
# ==============================================================================
const SHADER_PANEL_COMIC_STR: String = """
shader_type canvas_item;

uniform sampler2D hero_tex;
uniform float hero_aspect = 1.0;
uniform float screen_aspect = 1.7777;
uniform float left_top = 0.0;
uniform float left_bot = 0.0;
uniform float right_top = 1.0;
uniform float right_bot = 1.0;
uniform float center_x = 0.5;
uniform float slide_offset = 0.0;
uniform float fade_alpha = 0.0;
uniform vec4 panel_color : source_color = vec4(0.7, 0.2, 1.0, 1.0);

void fragment() {
	float x_l = mix(left_top, left_bot, UV.y);
	float x_r = mix(right_top, right_bot, UV.y);
	if (UV.x < x_l || UV.x > x_r || fade_alpha <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		// Fondo cómic translúcido con trama de puntos Ben-Day y líneas cinéticas
		vec2 p = FRAGCOORD.xy;
		float ang = 0.42;
		vec2 rot = vec2(p.x * cos(ang) - p.y * sin(ang), p.x * sin(ang) + p.y * cos(ang));
		vec2 cell = fract(rot / 16.0) - 0.5;
		float halftone = step(length(cell), 0.28);
		float raya = smoothstep(0.75, 0.98, sin((UV.y * 55.0 + UV.x * 14.0) * 3.14159));

		vec3 bg_col = panel_color.rgb * mix(0.28, 0.55, halftone) + panel_color.rgb * raya * 0.16;
		float bg_a = (0.34 + 0.10 * halftone) * fade_alpha;

		// Sprite del héroe grande y translúcido centrado en su viñeta
		float sprite_h = 0.80;
		float sprite_w = sprite_h * hero_aspect / max(0.2, screen_aspect);
		vec2 s_uv = vec2((UV.x - (center_x + slide_offset)) / sprite_w + 0.5, (UV.y - 0.52) / sprite_h + 0.5);
		vec4 out_col = vec4(bg_col, bg_a);
		if (s_uv.x >= 0.0 && s_uv.x <= 1.0 && s_uv.y >= 0.0 && s_uv.y <= 1.0) {
			vec4 tex_col = texture(hero_tex, s_uv);
			if (tex_col.a > 0.05) {
				// Tinte y contraste estilo cómic manteniendo translucidez
				vec3 ink_col = mix(tex_col.rgb, tex_col.rgb * 1.15 + panel_color.rgb * 0.22, 0.32);
				float lum = dot(ink_col, vec3(0.299, 0.587, 0.114));
				if (lum < 0.18) {
					ink_col *= 0.65;
				}
				float h_a = tex_col.a * 0.78 * fade_alpha;
				out_col.rgb = mix(out_col.rgb, ink_col, clamp(h_a * 1.15, 0.0, 0.92));
				out_col.a = max(out_col.a, h_a);
			}
		}

		// Marco interno blanco/negro estilo viñeta de cómic en bordes diagonales
		float dist_l = UV.x - x_l;
		float dist_r = x_r - UV.x;
		float dist_borde = min(dist_l, dist_r);
		if (dist_borde < 0.008 && x_l > 0.001 && x_r < 0.999) {
			out_col.rgb = mix(vec3(0.05, 0.05, 0.08), vec3(1.0), smoothstep(0.003, 0.006, dist_borde));
			out_col.a = max(out_col.a, 0.85 * fade_alpha);
		}
		COLOR = out_col;
	}
}
"""

var _shader_comic_cache: Shader = null

func ejecutar_habilidad_conjunta(participantes: Array[int], camara_pos: Vector2, al_terminar: Callable, dano_personalizado: float = -1.0) -> void:
	if participantes.is_empty():
		if al_terminar.is_valid():
			al_terminar.call()
		return

	_reproducir_sfx_activacion_frenesi()

	# Orden visual de las viñetas de cómic: si están los 3 vivos y cargados, Lyra (0) va en medio: [1, 0, 2]
	var orden_comic: Array[int] = []
	for candidato in [1, 0, 2]:
		if candidato in participantes:
			orden_comic.append(candidato)

	get_tree().paused = true
	var capa := CanvasLayer.new()
	capa.layer = 105
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(capa)

	var tam_vp: Vector2 = get_viewport().get_visible_rect().size
	if tam_vp.x <= 1.0 or tam_vp.y <= 1.0:
		tam_vp = Vector2(1152.0, 648.0)

	if _shader_comic_cache == null:
		_shader_comic_cache = Shader.new()
		_shader_comic_cache.code = SHADER_PANEL_COMIC_STR

	# Paneles cómic translúcidos con corte diagonal según cantidad de participantes (1, 2 o 3)
	var texturas_heroe := {
		0: TEX_COMIC_LYRA,
		1: TEX_COMIC_PHAGOS,
		2: TEX_COMIC_AURA
	}
	var colores_heroe := {
		0: Color(0.85, 0.25, 1.0, 1.0), # Lyra morado
		1: Color(0.18, 0.72, 1.0, 1.0), # Phagos azul
		2: Color(0.20, 0.95, 0.52, 1.0) # Aura verde
	}

	var bandas: Array = []
	var n_panels := orden_comic.size()
	if n_panels == 1:
		bandas = [[0.0, 0.0, 1.0, 1.0]]
	elif n_panels == 2:
		bandas = [
			[0.0, 0.0, 0.55, 0.45],
			[0.55, 0.45, 1.0, 1.0]
		]
	else:
		bandas = [
			[0.0, 0.0, 0.37, 0.29],
			[0.37, 0.29, 0.71, 0.63],
			[0.71, 0.63, 1.0, 1.0]
		]

	var materiales_comic: Array[ShaderMaterial] = []
	var divisores_comic: Array = []
	for k in range(n_panels):
		var id_h: int = orden_comic[k]
		var b: Array = bandas[k]
		var rect_p := ColorRect.new()
		rect_p.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect_p.color = Color.WHITE
		var mat := ShaderMaterial.new()
		mat.shader = _shader_comic_cache
		var tex: Texture2D = texturas_heroe[id_h]
		var asp: float = 1.0
		if tex != null and tex.get_height() > 0:
			asp = float(tex.get_width()) / float(tex.get_height())
		mat.set_shader_parameter("hero_tex", tex)
		mat.set_shader_parameter("hero_aspect", asp)
		mat.set_shader_parameter("screen_aspect", tam_vp.x / maxf(1.0, tam_vp.y))
		mat.set_shader_parameter("left_top", float(b[0]))
		mat.set_shader_parameter("left_bot", float(b[1]))
		mat.set_shader_parameter("right_top", float(b[2]))
		mat.set_shader_parameter("right_bot", float(b[3]))
		mat.set_shader_parameter("center_x", (float(b[0]) + float(b[1]) + float(b[2]) + float(b[3])) * 0.25)
		mat.set_shader_parameter("panel_color", colores_heroe[id_h])
		mat.set_shader_parameter("fade_alpha", 0.0)
		mat.set_shader_parameter("slide_offset", 0.0)
		rect_p.material = mat
		capa.add_child(rect_p)
		materiales_comic.append(mat)
		if k > 0:
			divisores_comic.append({"top": float(b[0]), "bot": float(b[1])})

	var lienzo := Control.new()
	lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(lienzo)

	# Dos cortes diagonales neón por cada héroe participante (solo visual, mismo daño)
	var specs_cortes := {
		0: [
			{"ini": Vector2(tam_vp.x * 0.10, tam_vp.y * 0.16), "fin": Vector2(tam_vp.x * 0.90, tam_vp.y * 0.78), "col": Color(0.95, 0.25, 1.45)},
			{"ini": Vector2(tam_vp.x * 0.16, tam_vp.y * 0.84), "fin": Vector2(tam_vp.x * 0.86, tam_vp.y * 0.20), "col": Color(0.95, 0.25, 1.45)}
		],
		1: [
			{"ini": Vector2(tam_vp.x * 0.88, tam_vp.y * 0.14), "fin": Vector2(tam_vp.x * 0.12, tam_vp.y * 0.78), "col": Color(0.18, 0.85, 1.65)},
			{"ini": Vector2(tam_vp.x * 0.08, tam_vp.y * 0.30), "fin": Vector2(tam_vp.x * 0.92, tam_vp.y * 0.56), "col": Color(0.18, 0.85, 1.65)}
		],
		2: [
			{"ini": Vector2(tam_vp.x * 0.06, tam_vp.y * 0.56), "fin": Vector2(tam_vp.x * 0.94, tam_vp.y * 0.38), "col": Color(0.22, 1.55, 0.65)},
			{"ini": Vector2(tam_vp.x * 0.82, tam_vp.y * 0.86), "fin": Vector2(tam_vp.x * 0.20, tam_vp.y * 0.12), "col": Color(0.22, 1.55, 0.65)}
		]
	}
	var cortes_activos: Array[Dictionary] = []
	for idx_c in range(orden_comic.size()):
		var id_heroe: int = orden_comic[idx_c]
		var par_cortes: Array = specs_cortes[id_heroe]
		for sub_i in range(par_cortes.size()):
			var sp: Dictionary = (par_cortes[sub_i] as Dictionary).duplicate()
			sp["t0"] = 0.50 + float(idx_c) * 0.08 + float(sub_i) * 0.05
			sp["sonado"] = false
			cortes_activos.append(sp)

	var duracion: float = 1.75
	var estado := {"t": 0.0}
	lienzo.draw.connect(func():
		var tam := lienzo.get_viewport_rect().size
		var p: float = clampf(estado["t"] / duracion, 0.0, 1.0)

		# Fondo tenue que permite ver el combate y resalta tanto el cómic como los cortes
		var alfa_fondo: float = 0.42
		if p < 0.10:
			alfa_fondo *= (p / 0.10)
		elif p > 0.82:
			alfa_fondo *= (1.0 - (p - 0.82) / 0.18)
		elif p >= 0.48:
			alfa_fondo = 0.64
		lienzo.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.02, 0.01, 0.05, alfa_fondo))

		# Líneas diagonales de viñeta de cómic (Fase 1: p < 0.50)
		if p < 0.50:
			var a_com: float = 1.0
			if p < 0.10:
				a_com = p / 0.10
			elif p > 0.40:
				a_com = 1.0 - (p - 0.40) / 0.10
			for div in divisores_comic:
				var p1 := Vector2(tam.x * float(div["top"]), 0.0)
				var p2 := Vector2(tam.x * float(div["bot"]), tam.y)
				lienzo.draw_line(p1, p2, Color(1.0, 1.0, 1.0, 0.92 * a_com), 11.0, true)
				lienzo.draw_line(p1, p2, Color(0.05, 0.05, 0.08, 0.96 * a_com), 5.0, true)
			# Marco superior e inferior estilo cómic
			lienzo.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.05, 0.05, 0.08, 0.85 * a_com), false, 8.0)
			if participantes.size() == 3:
				var col_oro := Color(1.0, 0.88, 0.25, 0.65 * a_com)
				lienzo.draw_rect(Rect2(Vector2(6, 6), tam - Vector2(12, 12)), col_oro, false, 4.0)
				for r_i in range(6):
					var y_r: float = tam.y * (0.12 + float(r_i) * 0.15)
					lienzo.draw_line(Vector2(0, y_r), Vector2(tam.x, y_r - 45.0), Color(1.0, 0.92, 0.45, 0.22 * a_com), 3.0, true)
		elif participantes.size() == 3 and p < 0.95:
			var p_ep: float = clampf((p - 0.50) / 0.45, 0.0, 1.0)
			var r_ep: float = lerpf(40.0, maxf(tam.x, tam.y) * 0.72, p_ep)
			var a_ep: float = (1.0 - p_ep) * 0.78
			lienzo.draw_arc(tam * 0.5, r_ep, 0.0, TAU, 64, Color(1.0, 0.88, 0.28, a_ep), 10.0, true)
			lienzo.draw_arc(tam * 0.5, r_ep * 0.68, 0.0, TAU, 48, Color(0.45, 0.95, 1.0, a_ep * 0.85), 6.0, true)

		# Cortes neón solo de los héroes participantes (Fase 2: p >= 0.50)
		for c in cortes_activos:
			var t0: float = float(c["t0"])
			if p >= t0:
				if not bool(c.get("sonado", false)):
					c["sonado"] = true
					if SFX_CORTES_FRENESI != null and is_inside_tree():
						var asp_c := AudioStreamPlayer.new()
						asp_c.process_mode = Node.PROCESS_MODE_ALWAYS
						asp_c.stream = SFX_CORTES_FRENESI
						var gest_c := get_node_or_null("/root/GestorGlobal")
						var v_c: float = float(gest_c.get("volumen_sfx")) if (gest_c != null and "volumen_sfx" in gest_c) else 1.0
						asp_c.volume_db = -80.0 if v_c <= 0.01 else linear_to_db(v_c) - 2.0
						asp_c.pitch_scale = randf_range(0.96, 1.06)
						add_child(asp_c)
						asp_c.finished.connect(asp_c.queue_free)
						asp_c.play()
				var prog: float = clampf((p - t0) / 0.14, 0.0, 1.0)
				var fade: float = clampf(1.0 - maxf(0.0, (p - (t0 + 0.18)) / 0.24), 0.0, 1.0)
				var p_ini: Vector2 = c["ini"]
				var p_fin: Vector2 = p_ini.lerp(c["fin"], prog)
				var mid: Vector2 = p_ini.lerp(p_fin, 0.5)
				var perp: Vector2 = (p_fin - p_ini).orthogonal().normalized()
				var grosor_centro: float = 42.0 * fade
				if grosor_centro > 1.0:
					var col_neon: Color = c["col"]
					col_neon.a = 0.85 * fade
					var poly_ext := PackedVector2Array([
						p_ini,
						mid + perp * grosor_centro,
						p_fin,
						mid - perp * grosor_centro
					])
					lienzo.draw_colored_polygon(poly_ext, col_neon)
					var poly_nuc := PackedVector2Array([
						p_ini,
						mid + perp * (grosor_centro * 0.42),
						p_fin,
						mid - perp * (grosor_centro * 0.42)
					])
					lienzo.draw_colored_polygon(poly_nuc, Color(1.0, 1.0, 1.0, 0.96 * fade))
	)

	var tw := capa.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(func(val: float):
		estado["t"] = val
		var p: float = clampf(val / duracion, 0.0, 1.0)
		var a_com: float = 0.0
		if p < 0.50:
			a_com = 1.0
			if p < 0.10:
				a_com = p / 0.10
			elif p > 0.40:
				a_com = 1.0 - (p - 0.40) / 0.10
		for idx_m in range(materiales_comic.size()):
			var mat := materiales_comic[idx_m]
			mat.set_shader_parameter("fade_alpha", a_com)
			var dir_slide: float = -1.0 if idx_m % 2 == 0 else 1.0
			var desl: float = lerpf(0.05 * dir_slide, -0.015 * dir_slide, clampf(p / 0.48, 0.0, 1.0))
			mat.set_shader_parameter("slide_offset", desl)
		if is_instance_valid(lienzo):
			lienzo.queue_redraw()
	, 0.0, duracion, duracion)
	tw.tween_callback(func():
		var arbol := get_tree()
		if arbol == null:
			return
		var dano_total: float = dano_personalizado if dano_personalizado >= 0.0 else (135.0 * float(participantes.size()))
		if participantes.size() == 3:
			dano_total *= 1.35
		var jefes_nihil_golpeados: Array = []
		for nodo in arbol.get_nodes_in_group("enemigos"):
			if is_instance_valid(nodo) and nodo is Node2D and not nodo.is_queued_for_deletion():
				if "vida_actual" in nodo and float(nodo.get("vida_actual")) <= 0.0:
					continue
				var n2d := nodo as Node2D
				if not n2d.is_visible_in_tree() or not nodo.has_method("recibir_dano"):
					continue
				if "jefe_padre" in nodo and nodo.get("jefe_padre") != null:
					var jp = nodo.get("jefe_padre")
					if jp in jefes_nihil_golpeados:
						continue
					if n2d.global_position.distance_to(camara_pos) <= 980.0:
						jefes_nihil_golpeados.append(jp)
						nodo.recibir_dano(dano_total, null)
				elif n2d.global_position.distance_to(camara_pos) <= 920.0:
					nodo.recibir_dano(dano_total, null)
		get_tree().paused = false
		capa.queue_free()
		if al_terminar.is_valid():
			al_terminar.call()
	)
