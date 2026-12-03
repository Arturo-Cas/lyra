extends Node2D
class_name NivelSupervivencia

## Modo Supervivencia: El último bastión
## Aislado del Modo Historia. Reutiliza héroes, enemigos y tarjetas existentes.

const PANTALLA_ANCHO: float = 1152.0
const PANTALLA_ALTO: float = 648.0
const MAPA_COLUMNAS: int = 5
const MAPA_FILAS: int = 5
const MAPA_ANCHO: float = PANTALLA_ANCHO * MAPA_COLUMNAS # 5760
const MAPA_ALTO: float = PANTALLA_ALTO * MAPA_FILAS     # 3240
const CENTRO_MAPA: Vector2 = Vector2(MAPA_ANCHO * 0.5, MAPA_ALTO * 0.5)

const ESCENA_HEROE_LYRA: PackedScene = preload("res://escenas/Heroes/Lyra/Lyra.tscn")
const ESCENA_HEROE_PHAGOS: PackedScene = preload("res://escenas/Heroes/Phagos/Phagos.tscn")
const ESCENA_HEROE_AURA: PackedScene = preload("res://escenas/Heroes/Aura/Aura.tscn")
const ESCENA_ENEMIGO_BASE: PackedScene = preload("res://escenas/Enemigos/EnemigoTentaculos.tscn")
const ESCENA_ENEMIGO_MEDIO: PackedScene = preload("res://escenas/Enemigos/TromboVastago.tscn")
const ESCENA_ENEMIGO_FUERTE: PackedScene = preload("res://escenas/Enemigos/CorazaHematica.tscn")
const ESCENA_JEFE_1: PackedScene = preload("res://escenas/Enemigos/JefeMundo1.tscn")
const SCRIPT_PANTALLA_MEJORAS: GDScript = preload("res://Supervivencia/PantallaMejorasSupervivencia.gd")

const SHADER_SUELO: Shader = preload("res://Supervivencia/suelo_transicion.gdshader")
const TEX_AVATAR_LYRA: Texture2D = preload("res://sprites/UI/Avatares/avatar_lyra.png")
const TEX_AVATAR_PHAGOS: Texture2D = preload("res://sprites/UI/Avatares/avatar_phagos.png")
const TEX_AVATAR_AURA: Texture2D = preload("res://sprites/UI/Avatares/avatar_aura.png")
const TEX_HAB_LYRA_1: Texture2D = preload("res://sprites/UI/Habilidades/icono_desatada.png")
const TEX_HAB_LYRA_2: Texture2D = preload("res://sprites/UI/Habilidades/icono_rafaga.png")
const TEX_HAB_PHAGOS_1: Texture2D = preload("res://sprites/UI/Habilidades/icono_escudo.png")
const TEX_HAB_PHAGOS_2: Texture2D = preload("res://sprites/UI/Habilidades/icono_provocar.png")
const TEX_HAB_AURA_1: Texture2D = preload("res://sprites/UI/Habilidades/icono_curacion.png")
const TEX_HAB_AURA_2: Texture2D = preload("res://sprites/UI/Habilidades/icono_resonancia_escudo.png")
const SCRIPT_QUISTE: GDScript = preload("res://Supervivencia/QuisteEmboscada.gd")
const TEX_PISO_CALMADO: Texture2D = preload("res://Supervivencia/Piso calmado.webp")
const TEX_PISO_INTERMEDIO: Texture2D = preload("res://Supervivencia/Suelo Zona intermedia.webp")
const TEX_PISO_PELIGROSO: Texture2D = preload("res://Supervivencia/Suelo zona peligrosa.webp")
const TEX_PILAR_SHEET: Texture2D = preload("res://Supervivencia/Pilar_sheet.png")
const TEX_QUISTE_SHEET: Texture2D = preload("res://Supervivencia/Quiste_sheet.png")
const TEX_VESICULA_SHEET: Texture2D = preload("res://Supervivencia/Vesicula_sheet.png")
const TEX_CONTENCION_SHEET: Texture2D = preload("res://Supervivencia/Zona de contencion_sheet.png")

@onready var camara: Camera2D = $CamaraLibre
@onready var contenedor_suelo: ColorRect = $Suelo5x5
@onready var contenedor_entidades: Node2D = $EntidadesYSort
@onready var capa_niebla: Sprite2D = $CapaNiebla

@onready var interfaz_supervivencia: CanvasLayer = $InterfazSupervivencia
@onready var lbl_tiempo: Label = $HUDSupervivencia/BarraSuperior/LblTiempo
@onready var lbl_explorado: Label = $HUDSupervivencia/BarraSuperior/LblExplorado
@onready var lbl_puntos: Label = $HUDSupervivencia/BarraSuperior/LblPuntos
@onready var barra_celulas: ProgressBar = $HUDSupervivencia/BarraSuperior/BarraCelulas

@onready var btn_todos: Button = $HUDSupervivencia/BtnTodos

# Estado de cámara libre
var _arrastrando_camara: bool = false
var _ultimo_pos_puntero: Vector2 = Vector2.ZERO
var _touch_arrastre_id: int = -1
var _touch_inicio_pos: Vector2 = Vector2.ZERO
var _touch_fue_arrastre: bool = false

# Escuadrón y selección múltiple
var heroes_supervivencia: Array[CharacterBody2D] = []
var heroes_seleccionados: Array[CharacterBody2D] = []

# Niebla de guerra dinámica
var _imagen_niebla: Image
var _textura_niebla: ImageTexture
const NIEBLA_ESCALA: int = 16
const RADIO_VISION_PX: float = 340.0
var _celdas_exploradas: int = 0
var _total_celdas_niebla: int = 1
var _mapa_explorado: PackedByteArray = PackedByteArray()
var _posiciones_ocupadas: Array[Vector2] = []
var _timer_poi: float = 30.0

# Progreso de partida, oleadas y puntuación
var tiempo_sobrevivido: float = 0.0
var enemigos_eliminados: int = 0
var pois_completados: int = 0
var celulas_verdes: float = 0.0
var _timer_oleada: float = 4.0
var _timer_jefe: float = 120.0
var _indice_jefe: int = 0
var _ultimo_tap_boton: Dictionary = {}
var _cooldowns_hab1: Array[float] = [0.0, 0.0, 0.0]
var _cooldowns_hab2: Array[float] = [0.0, 0.0, 0.0]
var _reproductor_musica: AudioStreamPlayer = null

const MUSICA_MUNDO_1: String = "res://audio/Batalla mundo 1.wav"
const MUSICA_JEFE_1: String = "res://audio/Jefe mundo1.wav"
const MUSICA_MUNDO_2: String = "res://audio/Musica de fondo mundo 2.wav"
const MUSICA_JEFE_2: String = "res://audio/Jefe Xeno Cyst.wav"
const MUSICA_MUNDO_3: String = "res://audio/Musica de fondo niveles 11 al 13.wav"
const MUSICA_JEFE_3: String = "res://audio/Musica de fondo jefe final.wav"

func _ready() -> void:
	_configurar_navegacion_5x5()
	_configurar_musica()
	_configurar_camara()
	_conectar_hud()
	_generar_suelo_5x5()
	_inicializar_niebla()
	_generar_pilares_iniciales()
	_generar_puntos_de_interes()
	_instanciar_escuadron_inicial()

func _configurar_musica() -> void:
	_reproductor_musica = AudioStreamPlayer.new()
	_reproductor_musica.volume_db = -6.0
	add_child(_reproductor_musica)
	_reproductor_musica.finished.connect(func():
		if _reproductor_musica.stream != null:
			_reproductor_musica.play()
	)
	_cambiar_musica(MUSICA_MUNDO_1)

func _cambiar_musica(ruta: String) -> void:
	if _reproductor_musica == null or not ResourceLoader.exists(ruta):
		return
	var stream := load(ruta) as AudioStream
	if stream != null and _reproductor_musica.stream != stream:
		_reproductor_musica.stream = stream
		_reproductor_musica.play()

func _configurar_navegacion_5x5() -> void:
	var nav_region := NavigationRegion2D.new()
	var nav_poly := NavigationPolygon.new()
	var contorno := PackedVector2Array([
		Vector2(0, 0),
		Vector2(MAPA_ANCHO, 0),
		Vector2(MAPA_ANCHO, MAPA_ALTO),
		Vector2(0, MAPA_ALTO)
	])
	nav_poly.add_outline(contorno)
	nav_poly.make_polygons_from_outlines()
	nav_region.navigation_polygon = nav_poly
	add_child(nav_region)

func _configurar_camara() -> void:
	camara.position = CENTRO_MAPA
	camara.limit_left = 0
	camara.limit_top = 0
	camara.limit_right = int(MAPA_ANCHO)
	camara.limit_bottom = int(MAPA_ALTO)
	camara.make_current()

func _conectar_hud() -> void:
	btn_todos.pressed.connect(_seleccionar_todos)
	if interfaz_supervivencia != null:
		if interfaz_supervivencia.has_signal("heroe_seleccionado_por_interfaz"):
			interfaz_supervivencia.heroe_seleccionado_por_interfaz.connect(_seleccionar_heroe_indice)
		if interfaz_supervivencia.has_signal("habilidad_heroe_solicitada"):
			interfaz_supervivencia.habilidad_heroe_solicitada.connect(func(idx: int): _activar_habilidad_heroe(idx, false))
		if interfaz_supervivencia.has_signal("segunda_habilidad_heroe_solicitada"):
			interfaz_supervivencia.segunda_habilidad_heroe_solicitada.connect(func(idx: int): _activar_habilidad_heroe(idx, true))

func _activar_habilidad_heroe(idx: int, es_segunda: bool = false) -> void:
	if idx >= 0 and idx < heroes_supervivencia.size():
		var h := heroes_supervivencia[idx]
		if is_instance_valid(h):
			if es_segunda and h.has_method("activar_segunda_habilidad"):
				h.activar_segunda_habilidad()
			elif not es_segunda and h.has_method("activar_habilidad"):
				h.activar_habilidad()

func _seleccionar_heroe_indice(idx: int) -> void:
	if idx >= 0 and idx < heroes_supervivencia.size():
		var elegido := heroes_supervivencia[idx]
		if is_instance_valid(elegido):
			heroes_seleccionados = [elegido]
			for h in heroes_supervivencia:
				if is_instance_valid(h) and h.has_method("establecer_seleccionado"):
					h.establecer_seleccionado(h == elegido)
			var ahora := Time.get_ticks_msec() / 1000.0
			var anterior: float = _ultimo_tap_boton.get(idx, -10.0)
			if ahora - anterior <= 0.35:
				camara.position = elegido.position
				_limitar_camara()
			_ultimo_tap_boton[idx] = ahora

func _seleccionar_todos() -> void:
	heroes_seleccionados.clear()
	for h in heroes_supervivencia:
		if is_instance_valid(h):
			heroes_seleccionados.append(h)
			if h.has_method("establecer_seleccionado"):
				h.establecer_seleccionado(true)

func _generar_suelo_5x5() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_SUELO
	mat.set_shader_parameter("tex_calmado", TEX_PISO_CALMADO)
	mat.set_shader_parameter("tex_intermedio", TEX_PISO_INTERMEDIO)
	mat.set_shader_parameter("tex_peligroso", TEX_PISO_PELIGROSO)
	mat.set_shader_parameter("repeticiones", Vector2(5.0, 5.0))
	contenedor_suelo.material = mat

func _inicializar_niebla() -> void:
	var w: int = int(MAPA_ANCHO / NIEBLA_ESCALA)
	var h: int = int(MAPA_ALTO / NIEBLA_ESCALA)
	_total_celdas_niebla = w * h
	_mapa_explorado.resize(_total_celdas_niebla)
	_mapa_explorado.fill(0)
	_imagen_niebla = Image.create(w, h, false, Image.FORMAT_RGBA8)
	_imagen_niebla.fill(Color(0.03, 0.01, 0.05, 0.92))
	_textura_niebla = ImageTexture.create_from_image(_imagen_niebla)
	capa_niebla.texture = _textura_niebla
	capa_niebla.centered = false
	capa_niebla.position = Vector2.ZERO
	capa_niebla.scale = Vector2(NIEBLA_ESCALA, NIEBLA_ESCALA)
	capa_niebla.z_index = 50

func _despejar_niebla_en(pos_mundo: Vector2) -> void:
	if _imagen_niebla == null:
		return
	var cx: int = int(pos_mundo.x / NIEBLA_ESCALA)
	var cy: int = int(pos_mundo.y / NIEBLA_ESCALA)
	var r: int = int(RADIO_VISION_PX / NIEBLA_ESCALA)
	var w: int = _imagen_niebla.get_width()
	var h: int = _imagen_niebla.get_height()
	var cambio: bool = false
	for y in range(maxi(0, cy - r), mini(h, cy + r + 1)):
		for x in range(maxi(0, cx - r), mini(w, cx + r + 1)):
			var dist := Vector2(x - cx, y - cy).length()
			if dist <= r:
				var c := _imagen_niebla.get_pixel(x, y)
				if c.a > 0.0:
					var nuevo_a := clampf((dist - r * 0.65) / (r * 0.35), 0.0, 1.0) * 0.92
					if nuevo_a < c.a:
						var idx_celda: int = y * w + x
						if nuevo_a < 0.5 and _mapa_explorado[idx_celda] == 0:
							_mapa_explorado[idx_celda] = 1
							_celdas_exploradas += 1
						_imagen_niebla.set_pixel(x, y, Color(c.r, c.g, c.b, nuevo_a))
						cambio = true
	if cambio:
		_textura_niebla.update(_imagen_niebla)

func obtener_porcentaje_explorado() -> float:
	if _total_celdas_niebla <= 0:
		return 0.0
	return clampf(float(_celdas_exploradas) / float(_total_celdas_niebla) * 100.0, 0.0, 100.0)

func _es_posicion_libre(pos: Vector2, min_dist: float = 180.0) -> bool:
	for p in _posiciones_ocupadas:
		if p.distance_to(pos) < min_dist:
			return false
	return true

func _generar_pilares_iniciales() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(28):
		var pos := Vector2(rng.randf_range(260.0, MAPA_ANCHO - 260.0), rng.randf_range(240.0, MAPA_ALTO - 240.0))
		if pos.distance_to(CENTRO_MAPA) < 420.0 or not _es_posicion_libre(pos, 320.0):
			continue
		_posiciones_ocupadas.append(pos)
		_crear_pilar_translucido(pos)

func _crear_sprite_animado(sheet: Texture2D, num_frames: int = 15, fps: float = 10.0) -> AnimatedSprite2D:
	var anim := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.set_animation_loop("default", true)
	sf.set_animation_speed("default", fps)
	var fw: int = int(sheet.get_width() / float(num_frames))
	var fh: int = sheet.get_height()
	for i in range(num_frames):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(i * fw, 0, fw, fh)
		sf.add_frame("default", atlas)
	anim.sprite_frames = sf
	anim.play("default")
	return anim

func _crear_pilar_translucido(pos: Vector2) -> void:
	var pilar := StaticBody2D.new()
	pilar.position = pos
	
	var sprite := _crear_sprite_animado(TEX_PILAR_SHEET, 15, 10.0)
	sprite.scale = Vector2(0.85, 1.45) # Pilares más anchos y muy altos
	sprite.offset = Vector2(0, -145)
	pilar.add_child(sprite)
	
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 42.0
	col.shape = shape
	pilar.add_child(col)
	
	var area_trans := Area2D.new()
	var col_trans := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(160, 320)
	col_trans.shape = rect
	col_trans.position = Vector2(0, -170)
	area_trans.add_child(col_trans)
	pilar.add_child(area_trans)
	
	area_trans.body_entered.connect(func(body: Node2D):
		if body in heroes_supervivencia:
			sprite.modulate.a = 0.35
	)
	area_trans.body_exited.connect(func(body: Node2D):
		if body in heroes_supervivencia:
			sprite.modulate.a = 1.0
	)
	contenedor_entidades.add_child(pilar)

func _generar_puntos_de_interes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# Garantizar 3 Zonas de Contención cerca del anillo intermedio para encontrarlas pronto
	for k in range(3):
		var ang := k * (TAU / 3.0) + 0.4
		var pos_cerca := CENTRO_MAPA + Vector2(cos(ang), sin(ang)) * rng.randf_range(540.0, 760.0)
		_posiciones_ocupadas.append(pos_cerca)
		_crear_zona_contencion(pos_cerca)
	for i in range(36):
		var pos := Vector2(rng.randf_range(350.0, MAPA_ANCHO - 350.0), rng.randf_range(300.0, MAPA_ALTO - 300.0))
		if pos.distance_to(CENTRO_MAPA) < 480.0 or not _es_posicion_libre(pos, 190.0):
			continue
		_posiciones_ocupadas.append(pos)
		_instanciar_poi_por_indice(i, pos)

func _instanciar_poi_por_indice(indice: int, pos: Vector2) -> void:
	var tipos := [TEX_QUISTE_SHEET, TEX_VESICULA_SHEET, TEX_CONTENCION_SHEET]
	var tex: Texture2D = tipos[indice % tipos.size()]
	if tex == TEX_CONTENCION_SHEET:
		_crear_zona_contencion(pos)
	elif tex == TEX_QUISTE_SHEET:
		_crear_quiste_emboscada(pos)
	else:
		_crear_vesicula_recursos(pos)

func _crear_zona_contencion(pos: Vector2) -> void:
	var zona := _crear_sprite_animado(TEX_CONTENCION_SHEET, 15, 10.0)
	zona.position = pos
	zona.scale = Vector2(0.45, 0.34)
	zona.z_index = -1
	var barra := ProgressBar.new()
	barra.max_value = 3.0
	barra.value = 0.0
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(80, 10)
	barra.position = Vector2(-40, -70)
	zona.add_child(barra)
	zona.set_meta("progreso_contencion", 0.0)
	zona.add_to_group("zonas_contencion")
	contenedor_entidades.add_child(zona)

func _crear_vesicula_recursos(pos: Vector2) -> void:
	var vesicula := _crear_sprite_animado(TEX_VESICULA_SHEET, 15, 10.0)
	vesicula.position = pos
	vesicula.scale = Vector2(0.32, 0.32)
	vesicula.add_to_group("vesiculas")
	contenedor_entidades.add_child(vesicula)

func _soltar_celula_verde(pos: Vector2) -> void:
	var celula := Polygon2D.new()
	celula.polygon = PackedVector2Array([Vector2(0, -10), Vector2(8, -3), Vector2(6, 8), Vector2(-6, 8), Vector2(-8, -3)])
	celula.color = Color(0.25, 1.0, 0.35, 0.95)
	celula.position = pos
	celula.z_index = 5
	celula.add_to_group("celulas_verdes")
	contenedor_entidades.add_child(celula)

func _crear_quiste_emboscada(pos: Vector2) -> void:
	var quiste_body := StaticBody2D.new()
	quiste_body.set_script(SCRIPT_QUISTE)
	quiste_body.position = pos
	
	var col_body := CollisionShape2D.new()
	var shape_body := CircleShape2D.new()
	shape_body.radius = 36.0
	col_body.shape = shape_body
	quiste_body.add_child(col_body)
	
	var quiste := _crear_sprite_animado(TEX_QUISTE_SHEET, 15, 12.0)
	quiste.scale = Vector2(0.32, 0.32)
	quiste.pause()
	quiste.frame = 0
	quiste.sprite_frames.set_animation_loop("default", false)
	quiste_body.add_child(quiste)
	
	var barra := ProgressBar.new()
	barra.max_value = 150.0
	barra.value = 150.0
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(64, 8)
	barra.position = Vector2(-32, -55)
	quiste_body.add_child(barra)
	
	contenedor_entidades.add_child(quiste_body)
	quiste_body.configurar(heroes_supervivencia, contenedor_entidades, ESCENA_ENEMIGO_BASE, quiste, barra, func():
		pois_completados += 1
		celulas_verdes = minf(barra_celulas.max_value, celulas_verdes + 2.0)
	)

func _instanciar_escuadron_inicial() -> void:
	var offsets := [
		Vector2(0, -60),
		Vector2(-70, 50),
		Vector2(70, 50)
	]
	var ids := ["lyra", "phagos", "aura"]
	var escenas := [ESCENA_HEROE_LYRA, ESCENA_HEROE_PHAGOS, ESCENA_HEROE_AURA]
	var datos_escuadron: Array[Dictionary] = []
	if GestorGlobal != null and GestorGlobal.has_method("obtener_datos_escuadron"):
		datos_escuadron = GestorGlobal.obtener_datos_escuadron()
	for i in range(3):
		var h: CharacterBody2D = escenas[i].instantiate()
		h.position = CENTRO_MAPA + offsets[i]
		contenedor_entidades.add_child(h)
		var datos: Dictionary = datos_escuadron[i] if i < datos_escuadron.size() else _obtener_datos_heroe(ids[i])
		if i >= datos_escuadron.size():
			datos_escuadron.append(datos)
		if h.has_method("configurar_con_datos"):
			h.configurar_con_datos(datos)
		if h.has_method("establecer_seleccionado"):
			h.establecer_seleccionado(true)
		var idx_h: int = i
		if h.has_signal("habilidad_activada"):
			h.habilidad_activada.connect(func(_nom: String, recarga: float):
				_cooldowns_hab1[idx_h] = recarga
			)
		if h.has_signal("segunda_habilidad_activada"):
			h.segunda_habilidad_activada.connect(func(_nom: String, recarga: float):
				_cooldowns_hab2[idx_h] = recarga
			)
		heroes_supervivencia.append(h)
	heroes_seleccionados = heroes_supervivencia.duplicate()
	for h in heroes_supervivencia:
		_despejar_niebla_en(h.position)
	if interfaz_supervivencia != null:
		if interfaz_supervivencia.has_method("configurar_retratos"):
			interfaz_supervivencia.configurar_retratos(datos_escuadron)
		if interfaz_supervivencia.has_method("vincular_heroes"):
			interfaz_supervivencia.vincular_heroes(heroes_supervivencia)

func _obtener_datos_heroe(id_heroe: String) -> Dictionary:
	if GestorGlobal != null and GestorGlobal.has_method("obtener_datos_heroe"):
		var d = GestorGlobal.obtener_datos_heroe(id_heroe)
		if d is Dictionary and not d.is_empty():
			return d
	match id_heroe:
		"lyra":
			return {"id": "lyra", "nombre": "Lyra", "vida_max": 120.0, "dano": 18.0, "velocidad": 175.0}
		"phagos":
			return {"id": "phagos", "nombre": "Phagos", "vida_max": 220.0, "dano": 24.0, "velocidad": 145.0}
		"aura":
			return {"id": "aura", "nombre": "Aura", "vida_max": 110.0, "dano": 15.0, "velocidad": 165.0}
	return {"id": id_heroe, "nombre": id_heroe.capitalize()}

func _process(delta: float) -> void:
	tiempo_sobrevivido += delta
	for i in range(3):
		if _cooldowns_hab1[i] > 0.0:
			_cooldowns_hab1[i] = maxf(0.0, _cooldowns_hab1[i] - delta)
		if _cooldowns_hab2[i] > 0.0:
			_cooldowns_hab2[i] = maxf(0.0, _cooldowns_hab2[i] - delta)
	for h in heroes_supervivencia:
		if is_instance_valid(h):
			_despejar_niebla_en(h.position)
	_actualizar_oleadas(delta)
	_actualizar_jefe(delta)
	_actualizar_pois_dinamicos(delta)
	_actualizar_interacciones_pois(delta)
	_actualizar_audio_enemigos_por_camara()
	_actualizar_hud()

func _actualizar_jefe(delta: float) -> void:
	if _indice_jefe > 0:
		return
	_timer_jefe -= delta
	if _timer_jefe <= 0.0:
		_indice_jefe = 1
		_cambiar_musica(MUSICA_JEFE_1)
		if heroes_supervivencia.is_empty():
			return
		var ref := heroes_supervivencia[0]
		if not is_instance_valid(ref):
			return
		var jefe: Node2D = ESCENA_JEFE_1.instantiate()
		jefe.position = (ref.position + Vector2(360, 0)).clamp(Vector2(150, 150), Vector2(MAPA_ANCHO - 150, MAPA_ALTO - 150))
		jefe.tree_exited.connect(func():
			if is_inside_tree():
				_cambiar_musica(MUSICA_MUNDO_2)
				_mostrar_eleccion_tarjeta(true)
		)
		contenedor_entidades.add_child(jefe)

func _actualizar_interacciones_pois(delta: float) -> void:
	for nodo in contenedor_entidades.get_children():
		if not is_instance_valid(nodo) or not (nodo is Node2D):
			continue
		var pos_n := (nodo as Node2D).global_position
		if nodo.is_in_group("zonas_contencion"):
			var heroe_dentro := false
			for h in heroes_supervivencia:
				if is_instance_valid(h) and h.global_position.distance_to(pos_n) <= 105.0:
					heroe_dentro = true
					break
			if heroe_dentro:
				var prog: float = float(nodo.get_meta("progreso_contencion", 0.0)) + delta
				nodo.set_meta("progreso_contencion", prog)
				for hijo in nodo.get_children():
					if hijo is ProgressBar:
						hijo.value = prog
				if prog >= 3.0:
					pois_completados += 1
					for j in range(3):
						_soltar_celula_verde(pos_n + Vector2(randf_range(-40, 40), randf_range(-40, 40)))
					nodo.queue_free()
		elif nodo.is_in_group("vesiculas"):
			for h in heroes_supervivencia:
				if is_instance_valid(h) and h.global_position.distance_to(pos_n) <= 95.0:
					pois_completados += 1
					for j in range(3):
						_soltar_celula_verde(pos_n + Vector2(randf_range(-50, 50), randf_range(-50, 50)))
					nodo.queue_free()
					break
		elif nodo.is_in_group("celulas_verdes"):
			for h in heroes_supervivencia:
				if is_instance_valid(h):
					var dist := h.global_position.distance_to(pos_n)
					if dist <= 130.0:
						(nodo as Node2D).global_position = pos_n.lerp(h.global_position, delta * 8.0)
					if dist <= 32.0:
						celulas_verdes += 1.0
						nodo.queue_free()
						if celulas_verdes >= barra_celulas.max_value:
							celulas_verdes = 0.0
							barra_celulas.max_value += 5.0
							_mostrar_eleccion_tarjeta(false)
						break

func _mostrar_eleccion_tarjeta(es_tarjeta_heroe: bool = false) -> void:
	if get_node_or_null("PantallaMejorasSupervivencia") != null:
		return
	get_tree().paused = true
	var pantalla := CanvasLayer.new()
	pantalla.set_script(SCRIPT_PANTALLA_MEJORAS)
	pantalla.name = "PantallaMejorasSupervivencia"
	pantalla.set("numero_nivel", 6 if es_tarjeta_heroe else 1)
	pantalla.connect("mejora_seleccionada", _al_seleccionar_mejora_supervivencia)
	add_child(pantalla)

func _al_seleccionar_mejora_supervivencia(datos_mejora: Dictionary) -> void:
	get_tree().paused = false
	var tipo: String = datos_mejora.get("tipo", "")
	var magnitud: float = float(datos_mejora.get("magnitud", 0.0))
	for heroe in heroes_supervivencia:
		if heroe == null or not is_instance_valid(heroe):
			continue
		match tipo:
			"dano":
				if "poder_ataque" in heroe:
					heroe.poder_ataque = snapped(heroe.poder_ataque * (1.0 + magnitud), 0.1)
			"curacion":
				if heroe.has_method("curar_vida") and "vida_maxima" in heroe:
					heroe.curar_vida(heroe.vida_maxima * magnitud)
			"cadencia":
				if "tiempo_entre_ataques" in heroe:
					heroe.tiempo_entre_ataques = max(0.2, heroe.tiempo_entre_ataques / (1.0 + magnitud))
			"vida_maxima":
				if "vida_maxima" in heroe and "vida_actual" in heroe:
					var inc: float = heroe.vida_maxima * magnitud
					heroe.vida_maxima = snapped(heroe.vida_maxima + inc, 1.0)
					heroe.vida_actual = snapped(heroe.vida_actual + inc, 1.0)
					if heroe.has_method("actualizar_interfaz_visual"):
						heroe.actualizar_interfaz_visual()
			"robo_vida":
				if "bono_robo_vida_equipamiento" in heroe:
					heroe.bono_robo_vida_equipamiento += magnitud
	if tipo == "dron_aura" and get_node_or_null("DronAura") == null:
		var escena_dron = load("res://escenas/Heroes/Aura/DronAura.tscn")
		if escena_dron != null:
			var dron = escena_dron.instantiate()
			dron.name = "DronAura"
			add_child(dron)

func _actualizar_pois_dinamicos(delta: float) -> void:
	_timer_poi -= delta
	if _timer_poi <= 0.0:
		_timer_poi = 20.0
		var pos := Vector2(randf_range(350.0, MAPA_ANCHO - 350.0), randf_range(300.0, MAPA_ALTO - 300.0))
		if _es_posicion_libre(pos, 190.0):
			_posiciones_ocupadas.append(pos)
			_instanciar_poi_por_indice(randi() % 3, pos)

func _actualizar_audio_enemigos_por_camara() -> void:
	var pos_cam: Vector2 = camara.position
	for nodo in contenedor_entidades.get_children():
		if nodo is Node2D and nodo.is_in_group("enemigos"):
			var lejos: bool = (nodo as Node2D).global_position.distance_to(pos_cam) > 760.0
			for hijo in nodo.get_children():
				if hijo is AudioStreamPlayer or hijo is AudioStreamPlayer2D:
					hijo.volume_db = -80.0 if lejos else 0.0

func _actualizar_oleadas(delta: float) -> void:
	_timer_oleada -= delta
	if _timer_oleada <= 0.0:
		var explorado := obtener_porcentaje_explorado()
		var intervalo := clampf(9.0 - (tiempo_sobrevivido / 240.0) - (explorado / 60.0), 3.0, 9.0)
		_timer_oleada = intervalo
		_generar_oleada()

func _generar_oleada() -> void:
	if heroes_supervivencia.is_empty():
		return
	var objetivo: CharacterBody2D = heroes_supervivencia[randi() % heroes_supervivencia.size()]
	if not is_instance_valid(objetivo):
		return
	var cantidad := 1 + int(tiempo_sobrevivido / 75.0) + int(obtener_porcentaje_explorado() / 30.0)
	cantidad = mini(cantidad, 7)
	for i in range(cantidad):
		var angulo := randf() * TAU
		var pos_spawn := objetivo.position + Vector2(cos(angulo), sin(angulo)) * 410.0
		pos_spawn.x = clampf(pos_spawn.x, 80.0, MAPA_ANCHO - 80.0)
		pos_spawn.y = clampf(pos_spawn.y, 80.0, MAPA_ALTO - 80.0)
		var escena_enemigo := ESCENA_ENEMIGO_BASE
		if tiempo_sobrevivido > 210.0 and randf() < 0.30:
			escena_enemigo = ESCENA_ENEMIGO_FUERTE
		elif tiempo_sobrevivido > 90.0 and randf() < 0.40:
			escena_enemigo = ESCENA_ENEMIGO_MEDIO
		var enemigo: Node2D = escena_enemigo.instantiate()
		enemigo.position = pos_spawn
		enemigo.tree_exited.connect(func():
			if is_inside_tree():
				enemigos_eliminados += 1
				_soltar_celula_verde(enemigo.position)
		)
		contenedor_entidades.add_child(enemigo)

func _actualizar_hud() -> void:
	var mins := int(tiempo_sobrevivido) / 60
	var segs := int(tiempo_sobrevivido) % 60
	lbl_tiempo.text = "Tiempo: %02d:%02d" % [mins, segs]
	var pct := obtener_porcentaje_explorado()
	lbl_explorado.text = "Explorado: %d%%" % int(pct)
	var puntos := int(tiempo_sobrevivido * 10.0) + (enemigos_eliminados * 25) + int(pct * 50.0) + (pois_completados * 200)
	lbl_puntos.text = "Puntos: %d" % puntos
	barra_celulas.value = celulas_verdes

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_1:
			_seleccionar_heroe_indice(0)
		elif ke.keycode == KEY_2:
			_seleccionar_heroe_indice(1)
		elif ke.keycode == KEY_3:
			_seleccionar_heroe_indice(2)
		elif ke.keycode == KEY_4:
			_seleccionar_todos()
		elif ke.keycode == KEY_Q:
			_activar_habilidad_heroe(0, false)
		elif ke.keycode == KEY_A:
			_activar_habilidad_heroe(0, true)
		elif ke.keycode == KEY_W:
			_activar_habilidad_heroe(1, false)
		elif ke.keycode == KEY_S:
			_activar_habilidad_heroe(1, true)
		elif ke.keycode == KEY_E:
			_activar_habilidad_heroe(2, false)
		elif ke.keycode == KEY_D:
			_activar_habilidad_heroe(2, true)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_arrastrando_camara = mb.pressed
			_ultimo_pos_puntero = mb.position
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_ordenar_movimiento_escuadron(get_global_mouse_position())
	elif event is InputEventMouseMotion and _arrastrando_camara:
		var mm := event as InputEventMouseMotion
		var delta_pos := mm.position - _ultimo_pos_puntero
		_ultimo_pos_puntero = mm.position
		camara.position -= delta_pos / camara.zoom
		_limitar_camara()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _touch_arrastre_id == -1:
			_touch_arrastre_id = st.index
			_touch_inicio_pos = st.position
			_ultimo_pos_puntero = st.position
			_touch_fue_arrastre = false
		elif not st.pressed and st.index == _touch_arrastre_id:
			if not _touch_fue_arrastre:
				var mundo_pos := get_canvas_transform().affine_inverse() * st.position
				_ordenar_movimiento_escuadron(mundo_pos)
			_touch_arrastre_id = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _touch_arrastre_id:
			if sd.position.distance_to(_touch_inicio_pos) > 14.0:
				_touch_fue_arrastre = true
			if _touch_fue_arrastre:
				var delta_pos := sd.position - _ultimo_pos_puntero
				_ultimo_pos_puntero = sd.position
				camara.position -= delta_pos / camara.zoom
				_limitar_camara()

func _limitar_camara() -> void:
	camara.position.x = clampf(camara.position.x, PANTALLA_ANCHO * 0.5, MAPA_ANCHO - PANTALLA_ANCHO * 0.5)
	camara.position.y = clampf(camara.position.y, PANTALLA_ALTO * 0.5, MAPA_ALTO - PANTALLA_ALTO * 0.5)

func _ordenar_movimiento_escuadron(destino: Vector2) -> void:
	if heroes_seleccionados.is_empty():
		return
	if heroes_seleccionados.size() == 1:
		var h := heroes_seleccionados[0]
		if is_instance_valid(h) and h.has_method("ordenar_movimiento_a"):
			h.ordenar_movimiento_a(destino)
	else:
		var formacion := [Vector2(0, -45), Vector2(-50, 35), Vector2(50, 35)]
		for i in range(heroes_seleccionados.size()):
			var h := heroes_seleccionados[i]
			if is_instance_valid(h) and h.has_method("ordenar_movimiento_a"):
				h.ordenar_movimiento_a(destino + formacion[i % formacion.size()])
	# Deseleccionar automáticamente tras ordenar el movimiento (igual que en Modo Historia)
	heroes_seleccionados.clear()
	for h in heroes_supervivencia:
		if is_instance_valid(h) and h.has_method("establecer_seleccionado"):
			h.establecer_seleccionado(false)
