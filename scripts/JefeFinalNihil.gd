extends Node2D

## JefeFinalNihil.gd
##
## Controlador del Jefe Final (Nihil-Genome):
## 1. Vórtice Ocular colosal escalado a Vector2(2.5, 2.5), centrado en el abismo entre las 4 islas.
## 2. Extremidad Izquierda (Tenaza / dragón) acoplada al cuerpo en reposo (tentáculo oculto detrás del jefe).
##    Al atacar, se extiende e inclina hacia abajo barriendo con las tenazas.
## 3. Extremidad Derecha (Garra) acoplada al lado derecho del cuerpo en reposo.
## 4. Ambas extremidades y el vórtice usan `ExtremidadJefe.gd` con colisiones extendidas para permitir
##    que héroes a melee (como Phagos) las ataquen desde las islas o cuando bajan.
## 5. Rayo Cataclísmico destructor de 120 px de grosor.
## 6. Piso modular en primer plano (z_index = 6) para que el jefe quede sumergido en el abismo detrás del borde.

signal fase_cambiada(nueva_fase: int)
signal extremidad_destruida(nombre_parte: String)
signal jefe_derrotado

enum FaseJefe {
	FASE_0_ACECHO_NIEBLA,   # En penumbra, ojo tenue esporádico
	FASE_1_EXTREMIDADES,    # Cámara abierta, combate con Garra y Tenaza
	FASE_2_VORTICE_CERCANO, # Extremidades destruidas, el vórtice baja al suelo y spawnean los 2 jefes
	FASE_3_DERROTADO
}

var fase_actual: FaseJefe = FaseJefe.FASE_0_ACECHO_NIEBLA

# --- SALUD ---
var vida_max_extremidad: float = 1000.0
var vida_garra: float = 1000.0
var vida_tentaculo: float = 1000.0

var vida_max_vortice: float = 2000.0
var vida_vortice: float = 2000.0

var garra_viva: bool = true
var tentaculo_vivo: bool = true

# Texturas del tentáculo y ojo
const TEXTURA_TENTACULO_COMPLETO = preload("res://sprites/Enemigos/JefeFinal/tentaculo_sheet.png")
const TEXTURA_TENTACULO_REPOSO = preload("res://sprites/Enemigos/JefeFinal/tentaculo_reposo_sheet.png")
const TEXTURA_VORTICE_ORIGINAL = preload("res://sprites/Enemigos/JefeFinal/vortice_sheet.png")
const TEXTURA_OJO_ANIMADO_16 = preload("res://sprites/Enemigos/JefeFinal/ojo_vortice_anim_sobrepuesto_exacto.png")

# --- NODOS HIJOS ---
@onready var nodo_vortice: CharacterBody2D = $VorticeOcular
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

# Referencias a los jefes invocados en Fase 2
const ESCENA_JEFE_NIVEL5 = preload("res://escenas/Enemigos/JefeMundo1.tscn")
const ESCENA_JEFE_NIVEL10 = preload("res://escenas/Enemigos/XenoCyst.tscn")

# Posiciones base acopladas directamente a Nihil-Genome:
# Vórtice centrado a (1024, 600)
var posicion_base_vortice: Vector2 = Vector2(1024, 600)
var posicion_cercana_vortice: Vector2 = Vector2(1024, 760)

# Garra pegada al lado derecho del torso del monstruo (posicionada en su hueco anatómico)
var posicion_base_garra: Vector2 = Vector2(1330, 640)

# Tenaza pegada al lado izquierdo del torso del monstruo
var posicion_base_tentaculo: Vector2 = Vector2(768, 640)

# Animaciones de spritesheets
var frame_garra: int = 0
var frame_tentaculo: int = 0
var frame_vortice: int = 0
var frame_ojo_indicador: int = 0
var animando_indicador_ojo: bool = false
var timer_anim: float = 0.0

# Máquinas de estado de ataque
var tiempo_entre_ataques: float = 4.2
var timer_accion: float = 2.0
var turno_ataque_extremidad: int = 0 # 0 = suelo, 1 = isla
var extremidad_actual: int = 0 # 0 = garra, 1 = tentaculo, 2 = ojo
var ejecutando_ataque: bool = false

# Efecto esporádico del ojo en niebla (Fase 0)
var timer_parpadeo_ojo: float = 2.0
var conteo_destellos_ojo_solo: int = 0
var parpadeando: bool = false

func _ready() -> void:
	nodo_vortice.position = posicion_base_vortice
	nodo_garra.position = posicion_base_garra
	nodo_tentaculo.position = posicion_base_tentaculo
	
	# Tentáculo inicia con textura de reposo (cuello oculto tras el vórtice)
	sprite_tentaculo.texture = TEXTURA_TENTACULO_REPOSO
	nodo_tentaculo.rotation = 0.0
	nodo_garra.rotation = 0.0
	
	# Aseguramos que las extremidades pertenezcan al grupo "enemigos"
	nodo_garra.add_to_group("enemigos")
	nodo_tentaculo.add_to_group("enemigos")
	
	# En Fase 0 (acecho), todo el jefe permanece oculto tras la niebla y la penumbra
	sprite_garra.modulate.a = 0.0
	sprite_tentaculo.modulate.a = 0.0
	sprite_vortice.modulate.a = 0.0
	if sprite_ojo_animado != null:
		sprite_ojo_animado.modulate.a = 0.0
		sprite_ojo_animado.frame = 0 # Frame neutral mirando al frente
	if sprite_ojo_aislado != null:
		sprite_ojo_aislado.modulate.a = 0.0
		sprite_ojo_aislado.visible = false
	
	linea_rayo.visible = false
	_actualizar_ui()

func _process(delta: float) -> void:
	# 1. Animación continua de spritesheets a ~7-8 fps
	timer_anim += delta
	if timer_anim >= 0.14:
		timer_anim = 0.0
		frame_garra = (frame_garra + 1) % 6 # Garra en loop de 6 frames
		frame_tentaculo = (frame_tentaculo + 1) % 9
		
		# Vórtice de fondo cicla siempre continuo
		if sprite_vortice != null:
			frame_vortice = (frame_vortice + 1) % 9
			sprite_vortice.frame = frame_vortice
		
		# Micro-vibración orgánica armónica para que el ojo acompañe el latido/respiración del vórtice
		if sprite_ojo_animado != null and sprite_ojo_animado.visible:
			var ticks = Time.get_ticks_msec() * 0.006
			var vib_x = sin(ticks * 1.5) * 1.2
			var vib_y = cos(ticks * 2.0) * 1.5
			sprite_ojo_animado.position = Vector2(vib_x, vib_y)
		
		if sprite_garra != null: sprite_garra.frame = frame_garra
		if sprite_tentaculo != null: sprite_tentaculo.frame = frame_tentaculo

	# 2. Lógica según la Fase
	match fase_actual:
		FaseJefe.FASE_0_ACECHO_NIEBLA:
			_procesar_fase_0(delta)
		FaseJefe.FASE_1_EXTREMIDADES:
			_procesar_fase_1(delta)
		FaseJefe.FASE_2_VORTICE_CERCANO:
			_procesar_fase_2(delta)

# --- RECEPTOR DE DAÑO DESDE ExtremidadJefe.gd ---
func recibir_dano_extremidad(nombre_parte: String, _cantidad: float, vida_restante: float) -> void:
	if nombre_parte == "Garra":
		vida_garra = vida_restante
		if vida_garra <= 0.0 and garra_viva:
			destruir_garra()
	elif nombre_parte == "Tentaculo":
		vida_tentaculo = vida_restante
		if vida_tentaculo <= 0.0 and tentaculo_vivo:
			destruir_tentaculo()
	elif nombre_parte == "Ojo":
		vida_vortice = vida_restante
		if vida_vortice <= 0.0 and fase_actual == FaseJefe.FASE_2_VORTICE_CERCANO:
			derrotar_jefe()
	_actualizar_ui()

# --- CONTROL POR TECLADO PARA PRUEBAS (Tecla 'I') ---
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_I:
			_aplicar_dano_depuracion()

func _aplicar_dano_depuracion() -> void:
	print("[JefeFinal] Tecla 'I' presionada: aplicando daño de prueba...")
	match fase_actual:
		FaseJefe.FASE_0_ACECHO_NIEBLA:
			iniciar_fase_1_extremidades()
		FaseJefe.FASE_1_EXTREMIDADES:
			if garra_viva:
				nodo_garra.recibir_dano(250.0)
			elif tentaculo_vivo:
				nodo_tentaculo.recibir_dano(250.0)
			else:
				iniciar_fase_2_vortice_cercano()
		FaseJefe.FASE_2_VORTICE_CERCANO:
			nodo_vortice.recibir_dano(400.0)

# --- FASE 0: ACECHO EN LA PENUMBRA DE LA NIEBLA ---
func _procesar_fase_0(delta: float) -> void:
	timer_parpadeo_ojo -= delta
	if timer_parpadeo_ojo <= 0.0 and not parpadeando:
		parpadeando = true
		_destello_ojo_niebla()

func _destello_ojo_niebla() -> void:
	# Al inicio (Fase 0):
	# La cámara está en posicion_normal (1024, 828).
	# Para que el ojo y el vórtice sean claramente visibles y centrados en la visión con la niebla:
	var pos_niebla_centro = Vector2(0, 150) # Desplaza hacia abajo en coordenadas locales de VorticeOcular (Y global: 600 + 150 = 750)
	
	if conteo_destellos_ojo_solo < 2:
		conteo_destellos_ojo_solo += 1
		print("[JefeFinal] Acecho niebla #%d: Destello de SOLO EL OJO (centrado en visión)..." % conteo_destellos_ojo_solo)
		if sprite_ojo_aislado != null:
			sprite_ojo_aislado.position = pos_niebla_centro
			sprite_ojo_aislado.visible = true
			sprite_ojo_aislado.modulate.a = 0.0
			var tw = create_tween()
			tw.tween_property(sprite_ojo_aislado, "modulate:a", 0.45, 1.1).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(0.6)
			tw.tween_property(sprite_ojo_aislado, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
			await tw.finished
			sprite_ojo_aislado.visible = false
			sprite_ojo_aislado.position = Vector2.ZERO
	else:
		print("[JefeFinal] Acecho niebla: Destello de OJO CON VÓRTICE mirando a los lados (centrado en visión)...")
		animando_indicador_ojo = true
		if sprite_ojo_animado != null:
			sprite_ojo_animado.position = pos_niebla_centro
			sprite_ojo_animado.visible = true
			sprite_ojo_animado.frame = 0
			
			var tw = create_tween()
			tw.tween_property(sprite_ojo_animado, "modulate:a", 0.40, 0.8).set_trans(Tween.TRANS_SINE)
			
			# Animar los 16 frames de la secuencia mirando a derecha e izquierda
			for fr in range(16):
				tw.tween_callback(func():
					if sprite_ojo_animado != null:
						sprite_ojo_animado.frame = fr
				)
				tw.tween_interval(0.12)
			
			tw.tween_property(sprite_ojo_animado, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_SINE)
			await tw.finished
			
			animando_indicador_ojo = false
			sprite_ojo_animado.frame = 0
			sprite_ojo_animado.position = Vector2.ZERO

	parpadeando = false
	timer_parpadeo_ojo = randf_range(2.5, 4.0)

# --- INDICADOR DE ATAQUE: EL OJO MIRA AL LADO DEL ATAQUE ---
func mirar_hacia_lado_ataque(lado: String) -> void:
	# lado: "derecha" (Garra) o "izquierda" (Tentaculo)
	animando_indicador_ojo = true
	
	# Frames de mirada en la animación sobrepuesta:
	# Derecha: 0 -> 1 -> 2 -> 3 -> 4 -> 5 (mira fijamente a la derecha)
	# Izquierda: 8 -> 9 -> 10 -> 11 -> 12 -> 13 (mira fijamente a la izquierda)
	var frames_mirada: Array = [0, 1, 2, 3, 4, 5, 5, 5] if lado == "derecha" else [8, 9, 10, 11, 12, 13, 13, 13]
	
	for fr in frames_mirada:
		if sprite_ojo_animado != null:
			sprite_ojo_animado.frame = fr
		await get_tree().create_timer(0.09).timeout
	
	# Mantiene la mirada fija durante el arranque del ataque y luego regresa suavemente al centro (frame 0)
	await get_tree().create_timer(0.4).timeout
	animando_indicador_ojo = false
	if sprite_ojo_animado != null:
		sprite_ojo_animado.frame = 0

# --- TRANSICIÓN A FASE 1: DESVANECER NIEBLA Y REVELAR AL JEFE ---
func activar_fase_combate() -> void:
	iniciar_fase_1_extremidades()

func iniciar_fase_1_extremidades() -> void:
	if fase_actual != FaseJefe.FASE_0_ACECHO_NIEBLA:
		return
	
	fase_actual = FaseJefe.FASE_1_EXTREMIDADES
	print("[JefeFinal] ¡INICIA FASE 1: NIHIL-GENOME REVELADO EN EL ABISMO!")
	fase_cambiada.emit(1)
	
	var tw = create_tween().set_parallel(true)
	tw.tween_property(sprite_garra, "modulate:a", 1.0, 1.8)
	tw.tween_property(sprite_tentaculo, "modulate:a", 1.0, 1.8)
	tw.tween_property(sprite_vortice, "modulate:a", 1.0, 1.8)
	if sprite_ojo_animado != null:
		sprite_ojo_animado.visible = true
		sprite_ojo_animado.frame = 0
		tw.tween_property(sprite_ojo_animado, "modulate:a", 1.0, 1.8)
	_actualizar_ui()

# --- FASE 1: COMBATE DE EXTREMIDADES Y RAYO ---
func _procesar_fase_1(delta: float) -> void:
	if ejecutando_ataque:
		return
	
	timer_accion -= delta
	if timer_accion <= 0.0:
		timer_accion = tiempo_entre_ataques
		_ejecutar_siguiente_ataque()

func _ejecutar_siguiente_ataque() -> void:
	var opciones: Array = []
	if garra_viva: opciones.append(0)
	if tentaculo_vivo: opciones.append(1)
	opciones.append(2)
	
	extremidad_actual = opciones[randi() % opciones.size()]
	
	match extremidad_actual:
		0: # GARRA (Derecha)
			mirar_hacia_lado_ataque("derecha")
			await get_tree().create_timer(0.7).timeout
			if turno_ataque_extremidad == 0:
				_ataque_suelo_garra()
				turno_ataque_extremidad = 1
			else:
				_ataque_isla_garra()
				turno_ataque_extremidad = 0
		1: # TENAZA (Izquierda)
			mirar_hacia_lado_ataque("izquierda")
			await get_tree().create_timer(0.7).timeout
			if turno_ataque_extremidad == 0:
				_ataque_suelo_tentaculo()
				turno_ataque_extremidad = 1
			else:
				_ataque_isla_tentaculo()
				turno_ataque_extremidad = 0
		2: # OJO CON VÓRTICE (Rayo cataclísmico potente de 120 px)
			_ataque_barrido_rayo()

# --- ATAQUES DE LA GARRA DERECHA ---
func _ataque_suelo_garra() -> void:
	ejecutando_ataque = true
	print("[JefeFinal] Garra inclinándose y desgarrando el suelo con las garras desde la derecha hacia el centro...")
	
	var tw = create_tween().set_trans(Tween.TRANS_QUAD)
	# 1. Se alza hacia la derecha preparando la estocada con las garras
	tw.tween_property(nodo_garra, "position", posicion_base_garra + Vector2(100, -90), 0.6)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 25.0, 0.6)
	
	# 2. Desciende con fuerza sobre el suelo derecho inclinándose hacia adentro (apuntando las garras hacia el suelo/centro)
	tw.tween_callback(func():
		if "atacando_suelo" in nodo_garra:
			nodo_garra.atacando_suelo = true
	)
	tw.tween_property(nodo_garra, "position", Vector2(1920, 880), 0.4)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 65.0, 0.4)
	
	# 3. Arrastra y desgarra horizontalmente hacia el centro clavando las garras
	tw.tween_callback(func(): _activar_dano_area(area_garra, true))
	tw.tween_property(nodo_garra, "position", Vector2(1024, 880), 1.3)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 45.0, 1.3)
	tw.tween_callback(func():
		_activar_dano_area(area_garra, false)
		if "atacando_suelo" in nodo_garra:
			nodo_garra.atacando_suelo = false
	)
	
	# 4. Retorna a su posición y rotación base
	tw.tween_property(nodo_garra, "position", posicion_base_garra, 0.9)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 0.0, 0.9)
	await tw.finished
	ejecutando_ataque = false

func _ataque_isla_garra() -> void:
	ejecutando_ataque = true
	print("[JefeFinal] Garra atacando y derribando una isla derecha...")
	
	var isla_target_nombre = "IslaDerSuperior" if randf() > 0.5 else "IslaDerInferior"
	var nodo_isla = get_parent().get_node_or_null("IslasFlotantes/" + isla_target_nombre)
	var pos_isla = Vector2(1560, 685) if isla_target_nombre == "IslaDerSuperior" else Vector2(1560, 775)
	
	var tw = create_tween().set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(nodo_garra, "position", pos_isla + Vector2(50, -70), 0.7)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 30.0, 0.7)
	tw.tween_property(nodo_garra, "position", pos_isla, 0.3)
	tw.tween_callback(func():
		if nodo_isla != null and nodo_isla.has_method("destruir_o_caer"):
			nodo_isla.destruir_o_caer()
	)
	tw.tween_interval(0.4)
	tw.tween_property(nodo_garra, "position", posicion_base_garra, 1.0)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 0.0, 1.0)
	await tw.finished
	ejecutando_ataque = false

# --- ATAQUES DE LA TENAZA IZQUIERDA ---
func _ataque_suelo_tentaculo() -> void:
	ejecutando_ataque = true
	print("[JefeFinal] Tenaza extendiéndose e inclinándose hacia el suelo principal...")
	
	# Al atacar, muestra el tentáculo completo
	sprite_tentaculo.texture = TEXTURA_TENTACULO_COMPLETO
	
	var tw = create_tween().set_trans(Tween.TRANS_QUAD)
	# 1. Se alza hacia la izquierda preparando el golpe
	tw.tween_property(nodo_tentaculo, "position", posicion_base_tentaculo + Vector2(-120, -100), 0.6)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", -25.0, 0.6)
	
	# 2. Se inclina más pronunciadamente hacia abajo apuntando las tenazas directamente al suelo
	tw.tween_callback(func():
		if "atacando_suelo" in nodo_tentaculo:
			nodo_tentaculo.atacando_suelo = true
	)
	tw.tween_property(nodo_tentaculo, "position", Vector2(260, 890), 0.5)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", -80.0, 0.5)
	
	# 3. Arrastra horizontalmente las tenazas mordiendo el suelo hasta el centro con fuerte inclinación
	tw.tween_callback(func(): _activar_dano_area(area_tentaculo, true))
	tw.tween_property(nodo_tentaculo, "position", Vector2(1024, 880), 1.4)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", -70.0, 1.4)
	tw.tween_callback(func():
		_activar_dano_area(area_tentaculo, false)
		if "atacando_suelo" in nodo_tentaculo:
			nodo_tentaculo.atacando_suelo = false
	)
	
	# 4. Regresa y se vuelve a acoplar al monstruo en reposo
	tw.tween_property(nodo_tentaculo, "position", posicion_base_tentaculo, 0.9)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", 0.0, 0.9)
	await tw.finished
	
	# Vuelve al sprite de reposo con tentáculo oculto
	sprite_tentaculo.texture = TEXTURA_TENTACULO_REPOSO
	ejecutando_ataque = false

func _ataque_isla_tentaculo() -> void:
	ejecutando_ataque = true
	print("[JefeFinal] Tenaza aprisionando y derribando una isla izquierda...")
	
	sprite_tentaculo.texture = TEXTURA_TENTACULO_COMPLETO
	
	var isla_target_nombre = "IslaIzqSuperior" if randf() > 0.5 else "IslaIzqInferior"
	var nodo_isla = get_parent().get_node_or_null("IslasFlotantes/" + isla_target_nombre)
	var pos_isla = Vector2(520, 685) if isla_target_nombre == "IslaIzqSuperior" else Vector2(515, 775)
	
	var tw = create_tween().set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(nodo_tentaculo, "position", pos_isla + Vector2(-50, -80), 0.7)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", -30.0, 0.7)
	tw.tween_property(nodo_tentaculo, "position", pos_isla, 0.3)
	tw.tween_callback(func():
		if nodo_isla != null and nodo_isla.has_method("destruir_o_caer"):
			nodo_isla.destruir_o_caer()
	)
	tw.tween_interval(0.4)
	tw.tween_property(nodo_tentaculo, "position", posicion_base_tentaculo, 1.0)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", 0.0, 1.0)
	await tw.finished
	
	sprite_tentaculo.texture = TEXTURA_TENTACULO_REPOSO
	ejecutando_ataque = false

# --- ATAQUE BARRIDO DE RAYO CATACLÍSMICO (OJO CON VÓRTICE) ---
func _ataque_barrido_rayo() -> void:
	ejecutando_ataque = true
	print("[JefeFinal] Ojo cargando RAYO CATACLÍSMICO (120 px) sobre el suelo principal...")
	
	linea_rayo.visible = true
	linea_rayo.width = 16.0
	
	var origen_local = Vector2(0, 0)
	var punto_inicio_suelo = Vector2(50, 900) - nodo_vortice.position
	var punto_fin_suelo = Vector2(1980, 890) - nodo_vortice.position
	
	linea_rayo.points = PackedVector2Array([origen_local, punto_inicio_suelo])
	
	var tw = create_tween()
	# 1. Carga masiva: el rayo se expande a 120 px de grosor
	tw.tween_property(linea_rayo, "width", 120.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	# 2. Barrido devastador de izquierda a derecha
	tw.tween_callback(func(): _activar_dano_area(area_rayo, true))
	tw.tween_method(func(progreso: float):
		var punto_actual = punto_inicio_suelo.lerp(punto_fin_suelo, progreso)
		linea_rayo.points = PackedVector2Array([origen_local, punto_actual])
		area_rayo.position = punto_actual
	, 0.0, 1.0, 3.4)
	
	# 3. Colapso del rayo
	tw.tween_callback(func(): _activar_dano_area(area_rayo, false))
	tw.tween_property(linea_rayo, "width", 0.0, 0.3)
	await tw.finished
	linea_rayo.visible = false
	ejecutando_ataque = false

func _activar_dano_area(area: Area2D, activa: bool) -> void:
	if area == null: return
	area.monitoring = activa
	area.monitorable = activa

func _on_area_dano_body_entered(body: Node2D) -> void:
	if body.is_in_group("heroes") or body.is_in_group("aliados"):
		# Si Lyra está en plena teletransportación / Ghost Dash y esquivó el ataque, no sufre daño
		if "teletransportando" in body and body.teletransportando:
			print("[JefeFinal] ¡Lyra esquivó el ataque con teletransporte/Ghost Dash!")
			return
		
		if body.has_method("recibir_dano"):
			body.recibir_dano(30.0)
			print("[JefeFinal] ¡Ataque impactó a héroe: ", body.name, "!")

# --- DESTRUCCIÓN DE EXTREMIDADES ---
func destruir_garra() -> void:
	garra_viva = false
	print("[JefeFinal] ¡GARRA DESTRUIDA!")
	extremidad_destruida.emit("Garra")
	var tw = create_tween()
	tw.tween_property(nodo_garra, "modulate:a", 0.0, 1.2)
	tw.parallel().tween_property(nodo_garra, "position:y", posicion_base_garra.y + 150.0, 1.2)
	await tw.finished
	nodo_garra.visible = false
	if nodo_garra.is_in_group("enemigos"):
		nodo_garra.remove_from_group("enemigos")
	_verificar_transicion_fase_2()

func destruir_tentaculo() -> void:
	tentaculo_vivo = false
	print("[JefeFinal] ¡TENAZA DESTRUIDA!")
	extremidad_destruida.emit("Tentaculo")
	var tw = create_tween()
	tw.tween_property(nodo_tentaculo, "modulate:a", 0.0, 1.2)
	tw.parallel().tween_property(nodo_tentaculo, "position:y", posicion_base_tentaculo.y + 150.0, 1.2)
	await tw.finished
	nodo_tentaculo.visible = false
	if nodo_tentaculo.is_in_group("enemigos"):
		nodo_tentaculo.remove_from_group("enemigos")
	_verificar_transicion_fase_2()

func _verificar_transicion_fase_2() -> void:
	if not garra_viva and not tentaculo_vivo and fase_actual == FaseJefe.FASE_1_EXTREMIDADES:
		iniciar_fase_2_vortice_cercano()

# --- FASE 2: VÓRTICE CERCANO Y SPAWN DE LOS DOS JEFES ---
func iniciar_fase_2_vortice_cercano() -> void:
	fase_actual = FaseJefe.FASE_2_VORTICE_CERCANO
	print("[JefeFinal] ¡INICIA FASE 2! El Vórtice Ocular desciende y convoca a los Jefes de Nivel 5 y 10.")
	fase_cambiada.emit(2)
	
	# Habilitar colisión del vórtice para recibir daño
	nodo_vortice.add_to_group("enemigos")
	
	# En la fase final, la cámara regresa automáticamente a la vista cercana (zoom normal 1.0)
	var cam = get_parent().get_node_or_null("CamaraPanoramica")
	if cam != null and cam.has_method("fijar_vista_panoramica"):
		cam.fijar_vista_panoramica(false)
	
	var tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(nodo_vortice, "position", posicion_cercana_vortice, 2.5)
	tw.parallel().tween_property(sprite_vortice, "scale", Vector2(2.8, 2.8), 2.5)
	if sprite_ojo_animado != null:
		tw.parallel().tween_property(sprite_ojo_animado, "scale", Vector2(2.8, 2.8), 2.5)
	await tw.finished
	
	_invocar_jefes_guardianes()
	_actualizar_ui()

func _procesar_fase_2(_delta: float) -> void:
	var flotacion = sin(Time.get_ticks_msec() * 0.002) * 8.0
	nodo_vortice.position.y = posicion_cercana_vortice.y + flotacion

func _invocar_jefes_guardianes() -> void:
	var entidades = get_parent().get_node_or_null("Entidades")
	if entidades == null:
		entidades = get_parent()
	
	if ESCENA_JEFE_NIVEL5 != null:
		var jefe5 = ESCENA_JEFE_NIVEL5.instantiate()
		var pos_suelo_jefe5 = Vector2(760, 890)
		if "omitir_cinematica_inicial_hoyo" in jefe5:
			jefe5.omitir_cinematica_inicial_hoyo = true
		if "POSICION_SUELO_COMBATE" in jefe5:
			jefe5.set("POSICION_SUELO_COMBATE", pos_suelo_jefe5)
		if "POSICION_HOYO" in jefe5:
			jefe5.set("POSICION_HOYO", pos_suelo_jefe5 + Vector2(0, -180))
		entidades.add_child(jefe5)
		jefe5.global_position = pos_suelo_jefe5
		if "estado_actual" in jefe5:
			jefe5.set("estado_actual", 1) # COMBATE_NORMAL
		jefe5.scale = Vector2.ONE
		jefe5.modulate.a = 1.0
		print("[JefeFinal] Guardián de Nivel 5 invocado sobre el suelo principal en ", jefe5.global_position)
	
	if ESCENA_JEFE_NIVEL10 != null:
		var jefe10 = ESCENA_JEFE_NIVEL10.instantiate()
		entidades.add_child(jefe10)
		var pos_suelo_jefe10 = Vector2(1180, 880)
		if "posicion_inicial_jefe" in jefe10:
			jefe10.set("posicion_inicial_jefe", pos_suelo_jefe10)
		jefe10.global_position = pos_suelo_jefe10
		jefe10.scale = Vector2.ONE
		jefe10.modulate.a = 1.0
		print("[JefeFinal] Guardián de Nivel 10 invocado sobre el suelo principal en ", jefe10.global_position)

func derrotar_jefe() -> void:
	fase_actual = FaseJefe.FASE_3_DERROTADO
	print("[JefeFinal] ¡¡EL JEFE FINAL HA SIDO DERROTADO!!")
	jefe_derrotado.emit()
	
	var tw = create_tween()
	tw.tween_property(sprite_vortice, "modulate", Color(4.0, 4.0, 4.0, 1.0), 0.5)
	tw.tween_property(self, "modulate:a", 0.0, 1.5)
	await tw.finished
	visible = false

# --- INTERFAZ DE SALUD EN PANTALLA ---
func _actualizar_ui() -> void:
	if panel_ui_jefe == null: return
	
	var barra_total: ProgressBar = panel_ui_jefe.get_node_or_null("VBox/BarraVidaTotal")
	var barra_garra_ui: ProgressBar = panel_ui_jefe.get_node_or_null("VBox/HBox/BarraGarra")
	var barra_tentaculo_ui: ProgressBar = panel_ui_jefe.get_node_or_null("VBox/HBox/BarraTentaculo")
	var label_estado: Label = panel_ui_jefe.get_node_or_null("VBox/LabelEstado")
	
	var vida_total_max = vida_max_extremidad * 2.0 + vida_max_vortice
	var vida_total_actual = (vida_garra if garra_viva else 0.0) + (vida_tentaculo if tentaculo_vivo else 0.0) + vida_vortice
	
	if barra_total != null:
		barra_total.max_value = vida_total_max
		barra_total.value = vida_total_actual
	
	if barra_garra_ui != null:
		barra_garra_ui.max_value = vida_max_extremidad
		barra_garra_ui.value = vida_garra if garra_viva else 0.0
	
	if barra_tentaculo_ui != null:
		barra_tentaculo_ui.max_value = vida_max_extremidad
		barra_tentaculo_ui.value = vida_tentaculo if tentaculo_vivo else 0.0
	
	if label_estado != null:
		match fase_actual:
			FaseJefe.FASE_0_ACECHO_NIEBLA:
				label_estado.text = "FASE 0: ACECHANDO EN LA NIEBLA (Presiona 'O' para iniciar combate)"
			FaseJefe.FASE_1_EXTREMIDADES:
				label_estado.text = "FASE 1: ATACA LAS EXTREMIDADES (Haz clic en ellas o presiona 'I')"
			FaseJefe.FASE_2_VORTICE_CERCANO:
				label_estado.text = "FASE 2: VÓRTICE EXPUESTO Y GUARDIANES (Ataca el ojo o presiona 'I')"
			FaseJefe.FASE_3_DERROTADO:
				label_estado.text = "¡JEFE FINAL DERROTADO!"
