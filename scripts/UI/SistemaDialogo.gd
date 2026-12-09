extends CanvasLayer
class_name SistemaDialogo

## ==============================================================================
## SISTEMA DE DIÁLOGOS REUTILIZABLE (SistemaDialogo.gd)
## ==============================================================================
## Muestra una caja de diálogo en la parte inferior de la pantalla con:
## - Retrato animado (AnimatedSprite2D) o imagen estática (TextureRect) en la esquina inferior izquierda.
## - Nombre del hablante con color distintivo.
## - Texto con efecto máquina de escribir (typewriter).
## - Avance mediante clic/toque o tecla ui_accept (Espacio / Enter).
## Funciona incluso con el árbol pausado (PROCESS_MODE_ALWAYS).
## ==============================================================================

signal dialogo_finalizado

const VELOCIDAD_TEXTO: float = 45.0 # Caracteres por segundo

@onready var contenedor_raiz: Control = $ContenedorRaiz
@onready var retrato_animado: AnimatedSprite2D = $ContenedorRaiz/PanelRetrato/CentroRetrato/RetratoAnimado
@onready var retrato_estatico: TextureRect = $ContenedorRaiz/PanelRetrato/RetratoEstatico
@onready var lbl_nombre: Label = $ContenedorRaiz/PanelTexto/Margen/VBox/LblNombre
@onready var lbl_texto: RichTextLabel = $ContenedorRaiz/PanelTexto/Margen/VBox/LblTexto
@onready var lbl_continuar: Label = $ContenedorRaiz/PanelTexto/Margen/VBox/LblContinuar

var _lineas: Array = []
var _indice_actual: int = 0
var _activo: bool = false
var _escribiendo: bool = false
var _caracteres_visibles_float: float = 0.0
var _tiempo_parpadeo: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	if contenedor_raiz:
		contenedor_raiz.visible = false


func _process(delta: float) -> void:
	if not _activo:
		return

	if _escribiendo:
		_caracteres_visibles_float += VELOCIDAD_TEXTO * delta
		var total: int = lbl_texto.get_total_character_count()
		if int(_caracteres_visibles_float) >= total:
			lbl_texto.visible_characters = total
			_escribiendo = false
			if lbl_continuar:
				lbl_continuar.visible = true
		else:
			lbl_texto.visible_characters = int(_caracteres_visibles_float)
	else:
		if lbl_continuar:
			_tiempo_parpadeo += delta * 4.0
			lbl_continuar.modulate.a = 0.5 + 0.5 * sin(_tiempo_parpadeo)


func _input(event: InputEvent) -> void:
	if not _activo:
		return

	var avanzar: bool = false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		avanzar = true
	elif event is InputEventScreenTouch and event.pressed:
		avanzar = true
	elif event.is_action_pressed("ui_accept"):
		avanzar = true

	if avanzar:
		get_viewport().set_input_as_handled()
		_manejar_avance()


## Inicia una secuencia de diálogo.
## Cada elemento de `lineas` es un Dictionary con:
## - "nombre": String (ej. "Aura", "Phagos", "Lyra")
## - "texto": String
## - "color": Color (opcional)
## - "sprite_frames": SpriteFrames (opcional, usa animación "idle" o la indicada en "animacion")
## - "animacion": String (opcional, por defecto "idle")
## - "textura": Texture2D (opcional, si se usa imagen estática en lugar de SpriteFrames)
func iniciar_dialogo(lineas: Array) -> void:
	if lineas.is_empty():
		emit_signal("dialogo_finalizado")
		return

	_lineas = lineas
	_indice_actual = 0
	_activo = true
	if contenedor_raiz:
		contenedor_raiz.visible = true
	_mostrar_linea_actual()


func _mostrar_linea_actual() -> void:
	if _indice_actual >= _lineas.size():
		_finalizar_dialogo()
		return

	var datos: Dictionary = _lineas[_indice_actual]
	var nombre: String = datos.get("nombre", "")
	var texto: String = datos.get("texto", "")
	var color_nombre: Color = datos.get("color", Color.WHITE)

	lbl_nombre.text = tr(nombre)
	lbl_nombre.modulate = color_nombre

	lbl_texto.text = tr(texto)
	lbl_texto.visible_characters = 0
	_caracteres_visibles_float = 0.0
	_escribiendo = true

	if lbl_continuar:
		lbl_continuar.visible = false

	# Configurar retrato (animado o estático)
	var frames: SpriteFrames = datos.get("sprite_frames", null)
	var textura: Texture2D = datos.get("textura", null)
	var es_remake_heroe: bool = false
	var es_nihil: bool = false

	if frames == null:
		var nombre_lower: String = str(datos.get("nombre", "")).to_lower()
		if "lyra" in nombre_lower:
			frames = _obtener_frames_heroe_remake("lyra")
			es_remake_heroe = true
		elif "phagos" in nombre_lower:
			frames = _obtener_frames_heroe_remake("phagos")
			es_remake_heroe = true
		elif "aura" in nombre_lower:
			frames = _obtener_frames_heroe_remake("aura")
			es_remake_heroe = true
		elif "xeno" in nombre_lower:
			frames = _obtener_frames_jefe_sheet("xeno", "res://sprites/Enemigos/XenoCyst/xeno_flotando_sheet.png", 15, 8.0)
		elif "nihil" in nombre_lower:
			frames = _obtener_frames_jefe_sheet("nihil", "res://sprites/Enemigos/JefeFinal/ojo_pupila_anim_sheet.png", 16, 8.0)
			es_nihil = true

	if frames != null and retrato_animado != null:
		retrato_estatico.visible = false
		retrato_animado.visible = true
		if es_remake_heroe:
			retrato_animado.scale = Vector2(0.28, 0.28)
			retrato_animado.position = Vector2(0, 38)
		elif es_nihil:
			retrato_animado.scale = Vector2(1.5, 1.5)
			retrato_animado.position = Vector2.ZERO
		else:
			retrato_animado.scale = Vector2(2.2, 2.2)
			retrato_animado.position = Vector2.ZERO
		retrato_animado.sprite_frames = frames
		var anim: String = datos.get("animacion", "idle")
		if frames.has_animation(anim):
			retrato_animado.play(anim)
		elif frames.get_animation_names().size() > 0:
			retrato_animado.play(frames.get_animation_names()[0])
	elif textura != null and retrato_estatico != null:
		retrato_animado.visible = false
		retrato_estatico.visible = true
		retrato_estatico.texture = textura
		if datos.get("retrato_completo", false):
			retrato_estatico.offset_left = -70.0
			retrato_estatico.offset_top = -110.0
			retrato_estatico.offset_right = 70.0
			retrato_estatico.offset_bottom = 110.0
		else:
			retrato_estatico.offset_left = -20.0
			retrato_estatico.offset_top = -55.0
			retrato_estatico.offset_right = 20.0
			retrato_estatico.offset_bottom = 110.0
	else:
		retrato_animado.visible = false
		retrato_estatico.visible = false


var _cache_frames_remake: Dictionary = {}

func _obtener_frames_heroe_remake(clave: String) -> SpriteFrames:
	if _cache_frames_remake.has(clave):
		return _cache_frames_remake[clave]
	var config: Dictionary = {
		"lyra": {"patron": "res://sprites/remake/lyra/idle/lyra_dl_%d.png", "cantidad": 10, "fps": 8.0},
		"phagos": {"patron": "res://sprites/remake/tank/idle/tank_idle_run_%d.png", "cantidad": 18, "fps": 10.0},
		"aura": {"patron": "res://sprites/remake/support/idle/idle_%04d.png", "cantidad": 5, "fps": 6.0},
	}
	if not config.has(clave):
		return null
	var d: Dictionary = config[clave]
	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.set_animation_loop(&"idle", true)
	sf.set_animation_speed(&"idle", d["fps"])
	for i in range(d["cantidad"]):
		var tex := load(d["patron"] % i) as Texture2D
		if tex != null:
			sf.add_frame(&"idle", tex)
	for i in range(int(d["cantidad"]) - 2, 0, -1):
		var tex_rev := load(d["patron"] % i) as Texture2D
		if tex_rev != null:
			sf.add_frame(&"idle", tex_rev)
	_cache_frames_remake[clave] = sf
	return sf


func _obtener_frames_jefe_sheet(clave: String, ruta_sheet: String, hframes: int, fps: float) -> SpriteFrames:
	if _cache_frames_remake.has(clave):
		return _cache_frames_remake[clave]
	var tex := load(ruta_sheet) as Texture2D
	if tex == null or hframes <= 0:
		return null
	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.set_animation_loop(&"idle", true)
	sf.set_animation_speed(&"idle", fps)
	var ancho_frame: float = float(tex.get_width()) / float(hframes)
	var alto_frame: float = float(tex.get_height())
	for i in range(hframes):
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(i * ancho_frame, 0.0, ancho_frame, alto_frame)
		sf.add_frame(&"idle", atlas)
	_cache_frames_remake[clave] = sf
	return sf


func _manejar_avance() -> void:
	if _escribiendo:
		lbl_texto.visible_characters = lbl_texto.get_total_character_count()
		_escribiendo = false
		if lbl_continuar:
			lbl_continuar.visible = true
	else:
		_indice_actual += 1
		_mostrar_linea_actual()


func _finalizar_dialogo() -> void:
	_activo = false
	_escribiendo = false
	if contenedor_raiz:
		contenedor_raiz.visible = false
	emit_signal("dialogo_finalizado")
