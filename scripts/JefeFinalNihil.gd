extends Node2D

## JefeFinalNihil.gd
##
## Controlador del Jefe Final (Nihil-Genome):
## 1. Vórtice Ocular colosal escalado en el abismo detrás del lecho arterial.
## 2. Extremidades: Tenaza (izquierda) y Garra (derecha) en Fase 1.
## 3. Anticipación con el ojo: El ojo mira con mayor anticipación y pausa antes del ataque.
## 4. Retardo antes del primer ataque al revelarse por primera vez.
## 5. Fase Final Dinámica (Niebla secuencial y guardianes):
##    - Al destruir ambos brazos, las islas se retiran definitivamente, el ojo desciende al suelo (Y=820)
##      y la cámara vuelve al zoom normal (1.0).
##    - Inicia en 50% de vida (1000/2000 HP).
##    - SUBFASE A: Vuelve la niebla/oscuridad. El ojo se vuelve translúcido/invulnerable.
##      Aparece el Jefe del Mundo 1 con barra de vida oficial y pocos enemigos comunes.
##    - Al derrotar a los enemigos y Jefe 1, se disipa la niebla y el ojo se vuelve vulnerable.
##    - SUBFASE B: Al llegar al 25% de vida (500 HP), vuelve la niebla y el ojo se vuelve invulnerable.
##      Aparece el Jefe del Mundo 2 (Xeno-Cyst) con barra de vida oficial y enemigos de todos los tipos.
##    - Al derrotar a los enemigos y Jefe 2, se disipa la niebla y el ojo se vuelve vulnerable hasta 0 HP.
##    - Al llegar a 0 HP: El ojo tiembla violentamente y se desvanece lentamente en la muerte.
## 6. Animación del ojo en fase final: Mira a ambos lados de forma más pausada y lenta.
## 7. Barras de salud integradas con el diseño elegante de jefes.

signal fase_cambiada(nueva_fase: int)
signal extremidad_destruida(nombre_parte: String)
signal jefe_derrotado

enum FaseJefe {
	FASE_0_ACECHO_NIEBLA,   # En penumbra, ojo tenue esporádico
	FASE_1_EXTREMIDADES,    # Cámara abierta, combate con Garra y Tenaza
	FASE_2_VORTICE_CERCANO, # Ojo en el suelo y guardianes secuenciales
	FASE_3_DERROTADO
}

enum SubfaseFinal {
	NINGUNA,
	NIEBLA_JEFE1,
	VULNERABLE_HASTA_25,
	NIEBLA_JEFE2,
	VULNERABLE_FINAL
}

var fase_actual: FaseJefe = FaseJefe.FASE_0_ACECHO_NIEBLA
var subfase_final: SubfaseFinal = SubfaseFinal.NINGUNA

# --- SALUD ---
var vida_max_extremidad: float = 1800.0
var vida_garra: float = 1800.0
var vida_tentaculo: float = 1800.0

var vida_max_vortice: float = 3600.0
var vida_vortice: float = 3600.0 # En Fase 0 y 1 tiene su vida completa al 100% (3600 HP). Se ajusta al 50% al entrar a Fase 2.

var garra_viva: bool = true
var tentaculo_vivo: bool = true
var ojo_vulnerable: bool = false

# Texturas del tentáculo y ojo
const TEXTURA_TENTACULO_COMPLETO = preload("res://sprites/Enemigos/JefeFinal/tentaculo_sheet.png")
const TEXTURA_TENTACULO_REPOSO = preload("res://sprites/Enemigos/JefeFinal/tentaculo_reposo_sheet.png")
const TEXTURA_VORTICE_ORIGINAL = preload("res://sprites/Enemigos/JefeFinal/vortice_sheet.png")
const TEXTURA_OJO_ANIMADO_16 = preload("res://sprites/Enemigos/JefeFinal/ojo_vortice_anim_sobrepuesto_exacto.png")

# Enemigos y guardianes
const ESCENA_JEFE_NIVEL5 = preload("res://escenas/Enemigos/JefeMundo1.tscn")
const ESCENA_JEFE_NIVEL10 = preload("res://escenas/Enemigos/XenoCyst.tscn")
const ESCENA_TENTACULOS = preload("res://escenas/Enemigos/EnemigoTentaculos.tscn")
const ESCENA_TROMBO = preload("res://escenas/Enemigos/TromboVastago.tscn")
const ESCENA_ESPICULO = preload("res://escenas/Enemigos/Espiculo.tscn")
const ESCENA_CORAZA = preload("res://escenas/Enemigos/CorazaHematica.tscn")
const ESCENA_NEXO_IGNEO = preload("res://escenas/Enemigos/NexoIgneo.tscn")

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

# Posiciones base acopladas directamente a Nihil-Genome (ajustadas al suelo ensanchado):
var posicion_base_vortice: Vector2 = Vector2(1024, 520)
var posicion_cercana_vortice: Vector2 = Vector2(1024, 740)

var posicion_base_garra: Vector2 = Vector2(1330, 560)
var posicion_base_tentaculo: Vector2 = Vector2(768, 560)

# Animaciones de spritesheets
var frame_garra: int = 0
var frame_tentaculo: int = 0
var frame_vortice: int = 0
var animando_indicador_ojo: bool = false
var timer_anim: float = 0.0

# Animación lenta del ojo en fase final
var timer_mirada_fase2: float = 0.0
var frame_mirada_fase2: int = 0
var timer_rayo_fase2: float = 6.0 # Temporizador para lanzar el rayo periódicamente en fase final
# Secuencia pausada mirando de lado a lado: 0..5 (der), 5..0 (centro), 0 (pausa), 8..13 (izq), 13..8 (centro), 0 (pausa)
const SECUENCIA_MIRADA_LENTA: Array[int] = [
	0, 0, 1, 2, 3, 4, 5, 5, 5, 4, 3, 2, 1, 0, 0, 0,
	8, 9, 10, 11, 12, 13, 13, 13, 12, 11, 10, 9, 8, 0, 0, 0
]

# Máquinas de estado de ataque
var tiempo_entre_ataques: float = 4.2
var timer_accion: float = 3.5 # Pausa de varios segundos antes del primer ataque
var turno_ataque_extremidad: int = 0 # 0 = suelo, 1 = isla
var extremidad_actual: int = 0
var ejecutando_ataque: bool = false

# Efecto esporádico del ojo en niebla (Fase 0)
var timer_parpadeo_ojo: float = 2.0
var timer_sonido_niebla: float = 0.8
var conteo_destellos_ojo_solo: int = 0
var parpadeando: bool = false

# Seguimiento de esbirros de subfase
var enemigos_subfase_activos: Array[Node] = []

func _ready() -> void:
	var gestor_enc := get_node_or_null("/root/GestorGlobal")
	if gestor_enc != null and gestor_enc.has_method("registrar_descubrimiento_enciclopedia"):
		gestor_enc.registrar_descubrimiento_enciclopedia("nihil_genome")
	nodo_vortice.position = posicion_base_vortice
	# Qué hace: Sitúa el cuerpo/vórtice del jefe con z_index absoluto 5 (por debajo de PisoPrimerPlano en z_index = 6).
	# Para qué sirve: Ocultar la parte inferior del jefe detrás del piso estirado, dejando visibles los brazos (z_as_relative=true -> 12).
	# Cómo funciona: Desactiva z_as_relative (que sumaba el z_index=4 del padre) y fija z_index = 5.
	nodo_vortice.z_as_relative = false
	nodo_vortice.z_index = 5
	nodo_garra.position = posicion_base_garra
	nodo_tentaculo.position = posicion_base_tentaculo

	if nodo_garra != null:
		nodo_garra.vida_maxima = vida_max_extremidad
		nodo_garra.vida_actual = vida_max_extremidad
		if "defensa" in nodo_garra:
			nodo_garra.defensa = 7.0
	if nodo_tentaculo != null:
		nodo_tentaculo.vida_maxima = vida_max_extremidad
		nodo_tentaculo.vida_actual = vida_max_extremidad
		if "defensa" in nodo_tentaculo:
			nodo_tentaculo.defensa = 7.0
	if nodo_vortice != null:
		nodo_vortice.vida_maxima = vida_max_vortice
		nodo_vortice.vida_actual = vida_max_vortice
		if "defensa" in nodo_vortice:
			nodo_vortice.defensa = 8.0
	_actualizar_ui()
	
	sprite_tentaculo.texture = TEXTURA_TENTACULO_REPOSO
	nodo_tentaculo.rotation = 0.0
	nodo_garra.rotation = 0.0
	
	# Qué hace: Mantiene ambos brazos fuera del grupo 'enemigos' y sin selección mientras dure la niebla (Fase 0).
	# Para qué sirve: Evitar que Lyra, Aura o el Dron detecten, ataquen y revelen los brazos antes de disipar la niebla.
	# Cómo funciona: Retira ambos nodos del grupo 'enemigos' (por si ExtremidadJefe._ready() los añadió) y desactiva input_pickable.
	if nodo_garra.is_in_group("enemigos"):
		nodo_garra.remove_from_group("enemigos")
	if nodo_tentaculo.is_in_group("enemigos"):
		nodo_tentaculo.remove_from_group("enemigos")
	nodo_garra.input_pickable = false
	nodo_tentaculo.input_pickable = false
	
	# En Fase 0 el jefe está oculto
	sprite_garra.modulate.a = 0.0
	sprite_tentaculo.modulate.a = 0.0
	sprite_vortice.modulate.a = 0.0
	if sprite_ojo_animado != null:
		sprite_ojo_animado.modulate.a = 0.0
		sprite_ojo_animado.frame = 0
	if sprite_ojo_aislado != null:
		sprite_ojo_aislado.modulate.a = 0.0
		sprite_ojo_aislado.visible = false
	
	linea_rayo.visible = false
	_actualizar_ui()

var _tween_ataque_crono: Tween = null

func _process(delta: float) -> void:
	var g_cr := get_node_or_null("/root/GestorGlobal")
	var factor_t: float = 0.22 if (g_cr != null and "crono_desatada_activa" in g_cr and bool(g_cr.get("crono_desatada_activa"))) else 1.0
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
		
		# Micro-vibración orgánica si no estamos en fase de muerte
		if sprite_ojo_animado != null and is_instance_valid(sprite_ojo_animado) and sprite_ojo_animado.visible and fase_actual != FaseJefe.FASE_3_DERROTADO:
			var ticks = Time.get_ticks_msec() * 0.006
			var vib_x = sin(ticks * 1.5) * 1.2
			var vib_y = cos(ticks * 2.0) * 1.5
			sprite_ojo_animado.position = Vector2(vib_x, vib_y)
		
		if sprite_garra != null and is_instance_valid(sprite_garra) and garra_viva:
			sprite_garra.frame = frame_garra
		if sprite_tentaculo != null and is_instance_valid(sprite_tentaculo) and tentaculo_vivo:
			sprite_tentaculo.frame = frame_tentaculo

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
		if not ojo_vulnerable:
			print("[JefeFinal] El Ojo es inmune durante la invasión de guardianes en la niebla.")
			return
		
		vida_vortice = vida_restante
		print("[JefeFinal] Ojo recibió daño. Vida restante: ", vida_vortice, " / ", vida_max_vortice)
		
		# Comprobar umbral de 25% (500 HP)
		if subfase_final == SubfaseFinal.VULNERABLE_HASTA_25 and vida_vortice <= (vida_max_vortice * 0.25):
			vida_vortice = vida_max_vortice * 0.25
			_iniciar_subfase_niebla_jefe2()
		elif subfase_final == SubfaseFinal.VULNERABLE_FINAL and vida_vortice <= 0.0:
			vida_vortice = 0.0
			derrotar_jefe()
			
	_actualizar_ui()

# --- CONTROL POR TECLADO PARA PRUEBAS DESACTIVADO ---
func _unhandled_input(_event: InputEvent) -> void:
	pass

func _aplicar_dano_depuracion() -> void:
	print("[JefeFinal] Tecla 'I' presionada: aplicando daño de prueba...")
	match fase_actual:
		FaseJefe.FASE_0_ACECHO_NIEBLA:
			iniciar_fase_1_extremidades()
		FaseJefe.FASE_1_EXTREMIDADES:
			if garra_viva:
				nodo_garra.recibir_dano(350.0)
			elif tentaculo_vivo:
				nodo_tentaculo.recibir_dano(350.0)
			else:
				iniciar_fase_2_vortice_cercano()
		FaseJefe.FASE_2_VORTICE_CERCANO:
			if subfase_final == SubfaseFinal.NIEBLA_JEFE1 or subfase_final == SubfaseFinal.NIEBLA_JEFE2:
				print("[JefeFinal] Eliminando enemigos de la subfase de niebla para avanzar...")
				for e in enemigos_subfase_activos:
					if is_instance_valid(e) and e.has_method("recibir_dano"):
						e.recibir_dano(99999.0)
			elif ojo_vulnerable:
				nodo_vortice.recibir_dano(250.0)

# --- FASE 0: ACECHO EN LA PENUMBRA DE LA NIEBLA ---
func _procesar_fase_0(delta: float) -> void:
	# Qué hace: Dispara periódicamente el sonido ambiental 'Niebla.wav' mientras dure la neblina inicial.
	# Para qué sirve: Mantener el sonido de la niebla independiente de la aparición visual del ojo.
	# Cómo funciona: Descuenta timer_sonido_niebla en Fase 0 y al llegar a 0 reproduce el audio y programa el siguiente intervalo.
	timer_sonido_niebla -= delta
	if timer_sonido_niebla <= 0.0:
		if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_niebla_nivel14"):
			GestorGlobal.reproducir_sfx_niebla_nivel14()
		timer_sonido_niebla = randf_range(5.5, 8.5)

	timer_parpadeo_ojo -= delta
	if timer_parpadeo_ojo <= 0.0 and not parpadeando:
		parpadeando = true
		_destello_ojo_niebla()

func _destello_ojo_niebla() -> void:
	if fase_actual != FaseJefe.FASE_0_ACECHO_NIEBLA:
		parpadeando = false
		return

	var pos_niebla_centro = Vector2(0, 150)
	
	if conteo_destellos_ojo_solo < 2:
		conteo_destellos_ojo_solo += 1
		print("[JefeFinal] Acecho niebla #%d: Destello de SOLO EL OJO..." % conteo_destellos_ojo_solo)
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
		print("[JefeFinal] Acecho niebla: Destello de OJO CON VÓRTICE mirando a los lados...")
		animando_indicador_ojo = true
		if sprite_ojo_animado != null:
			sprite_ojo_animado.position = pos_niebla_centro
			sprite_ojo_animado.visible = true
			sprite_ojo_animado.frame = 0
			
			var tw = create_tween()
			tw.tween_property(sprite_ojo_animado, "modulate:a", 0.40, 0.8).set_trans(Tween.TRANS_SINE)
			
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

# --- INDICADOR DE ATAQUE: EL OJO MIRA AL LADO DEL ATAQUE CON MAYOR ANTICIPACIÓN ---
func mirar_hacia_lado_ataque(lado: String) -> void:
	animando_indicador_ojo = true
	var frames_mirada: Array = [0, 1, 2, 3, 4, 5, 5, 5, 5, 5] if lado == "derecha" else [8, 9, 10, 11, 12, 13, 13, 13, 13, 13]
	
	for fr in frames_mirada:
		if sprite_ojo_animado != null:
			sprite_ojo_animado.frame = fr
		await get_tree().create_timer(0.11).timeout
	
	# Pausa con mayor anticipación fija hacia el objetivo
	await get_tree().create_timer(0.9).timeout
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
	# Qué hace: Cambia a la música del jefe final al disiparse la niebla y revelarse Nihil Genome.
	# Para qué sirve: Iniciar el tema principal de combate contra el jefe final del Nivel 14.
	# Cómo funciona: Invoca GestorGlobal.iniciar_musica_jefe_final_nihil() con transición suave.
	if GestorGlobal != null and GestorGlobal.has_method("iniciar_musica_jefe_final_nihil"):
		GestorGlobal.iniciar_musica_jefe_final_nihil()
	# Qué hace: Reproduce el rugido de Nihil Genome justo cuando el jefe se revela al disiparse la niebla.
	# Para qué sirve: Dar impacto sonoro a la aparición completa del jefe del Nivel 14.
	# Cómo funciona: Invoca GestorGlobal.reproducir_sfx_nihil_rugido_niebla() al entrar en FASE_1_EXTREMIDADES.
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_nihil_rugido_niebla"):
		GestorGlobal.reproducir_sfx_nihil_rugido_niebla()
	print("[JefeFinal] ¡INICIA FASE 1: NIHIL-GENOME REVELADO! Pausa inicial antes del primer ataque...")
	fase_cambiada.emit(1)
	
	# Qué hace: Desactiva el bloqueo físico temporal hacia las islas flotantes al iniciar la Fase 1.
	# Para qué sirve: Permitir que los héroes suban a ambas islas ahora que ya son visibles y están en posición.
	# Cómo funciona: Deshabilita los CollisionShape2D hijos de LimitesMundo/BloqueoIslasFase0 en la escena padre.
	var bloqueo_islas = get_parent().get_node_or_null("LimitesMundo/BloqueoIslasFase0")
	if bloqueo_islas != null:
		for hijo in bloqueo_islas.get_children():
			if hijo is CollisionShape2D:
				hijo.set_deferred("disabled", true)

	# Qué hace: Registra ambos brazos como enemigos atacables solo al revelarse el jefe en Fase 1.
	# Para qué sirve: Permitir que los héroes puedan fijar blanco y atacar a la Garra y al Tentáculo tras disipar la niebla.
	# Cómo funciona: Añade ambos nodos al grupo 'enemigos' y habilita su detección táctil/ratón (input_pickable).
	if nodo_garra != null and is_instance_valid(nodo_garra) and garra_viva:
		if not nodo_garra.is_in_group("enemigos"):
			nodo_garra.add_to_group("enemigos")
		nodo_garra.input_pickable = true
	if nodo_tentaculo != null and is_instance_valid(nodo_tentaculo) and tentaculo_vivo:
		if not nodo_tentaculo.is_in_group("enemigos"):
			nodo_tentaculo.add_to_group("enemigos")
		nodo_tentaculo.input_pickable = true

	# Retardo generoso antes de comenzar la ofensiva (3.5 segundos)
	timer_accion = 3.5
	ejecutando_ataque = false
	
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
			await get_tree().create_timer(1.2).timeout
			if turno_ataque_extremidad == 0:
				_ataque_suelo_garra()
				turno_ataque_extremidad = 1
			else:
				_ataque_isla_garra()
				turno_ataque_extremidad = 0
		1: # TENAZA (Izquierda)
			mirar_hacia_lado_ataque("izquierda")
			await get_tree().create_timer(1.2).timeout
			if turno_ataque_extremidad == 0:
				_ataque_suelo_tentaculo()
				turno_ataque_extremidad = 1
			else:
				_ataque_isla_tentaculo()
				turno_ataque_extremidad = 0
		2: # OJO CON VÓRTICE (Rayo cataclísmico potente)
			_ataque_barrido_rayo()

# --- ATAQUES DE LA GARRA DERECHA ---
func _ataque_suelo_garra() -> void:
	if not garra_viva or nodo_garra == null or not is_instance_valid(nodo_garra):
		return
	ejecutando_ataque = true
	print("[JefeFinal] Garra inclinándose y desgarrando el suelo con las garras desde la derecha hacia el centro...")
	
	var tw = create_tween().set_trans(Tween.TRANS_QUAD)
	_tween_ataque_crono = tw
	# 1. Se alza hacia la derecha preparando la estocada con las garras
	tw.tween_property(nodo_garra, "position", posicion_base_garra + Vector2(100, -90), 0.6)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 25.0, 0.6)
	
	# 2. Desciende con fuerza sobre el suelo derecho inclinándose hacia adentro
	tw.tween_callback(func():
		if is_instance_valid(nodo_garra) and "atacando_suelo" in nodo_garra:
			nodo_garra.atacando_suelo = true
	)
	tw.tween_property(nodo_garra, "position", Vector2(1920, 840), 0.4)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 65.0, 0.4)
	
	# 3. Arrastra y desgarra horizontalmente hacia el centro clavando las garras
	tw.tween_callback(func():
		_activar_dano_area(area_garra, true)
		# Qué hace: Reproduce el sonido de ataque de la garra al impactar el suelo.
		# Para qué sirve: Sincronizar el audio exactamente con el contacto del brazo contra el lecho.
		# Cómo funciona: Llama a GestorGlobal.reproducir_sfx_nihil_ataque_garra() al activar el daño.
		if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_nihil_ataque_garra"):
			GestorGlobal.reproducir_sfx_nihil_ataque_garra()
	)
	tw.tween_property(nodo_garra, "position", Vector2(1024, 840), 1.3)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 45.0, 1.3)
	tw.tween_callback(func():
		_activar_dano_area(area_garra, false)
		if is_instance_valid(nodo_garra) and "atacando_suelo" in nodo_garra:
			nodo_garra.atacando_suelo = false
	)
	
	# 4. Regreso a posición base en reposo
	tw.tween_interval(0.3)
	tw.tween_property(nodo_garra, "position", posicion_base_garra, 0.8).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 0.0, 0.8).set_ease(Tween.EASE_OUT)
	await tw.finished
	ejecutando_ataque = false

func _ataque_isla_garra() -> void:
	if not garra_viva or nodo_garra == null or not is_instance_valid(nodo_garra):
		return
	ejecutando_ataque = true
	var isla_objetivo = _obtener_siguiente_isla_a_destruir("derecha")
	var pos_isla = isla_objetivo.global_position if (isla_objetivo != null and is_instance_valid(isla_objetivo)) else Vector2(1560, 685)
	
	var tw = create_tween().set_trans(Tween.TRANS_CUBIC)
	_tween_ataque_crono = tw
	tw.tween_property(nodo_garra, "position", posicion_base_garra + Vector2(60, -120), 0.8).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 32.0, 0.8).set_ease(Tween.EASE_OUT)
	
	tw.tween_callback(func(): _activar_dano_area(area_garra, true))
	tw.tween_property(nodo_garra, "position", pos_isla, 0.45).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 55.0, 0.45).set_ease(Tween.EASE_IN)
	
	tw.tween_callback(func():
		_activar_dano_area(area_garra, false)
		if isla_objetivo != null and is_instance_valid(isla_objetivo) and isla_objetivo.has_method("destruir_o_caer"):
			if not ("esta_destruida" in isla_objetivo and isla_objetivo.esta_destruida):
				if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_nihil_isla_caida"):
					GestorGlobal.reproducir_sfx_nihil_isla_caida()
			isla_objetivo.destruir_o_caer()
	)
	tw.tween_interval(0.5)
	tw.tween_property(nodo_garra, "position", posicion_base_garra, 0.9).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(nodo_garra, "rotation_degrees", 0.0, 0.9).set_ease(Tween.EASE_OUT)
	await tw.finished
	ejecutando_ataque = false

# --- ATAQUES DEL TENTÁCULO IZQUIERDO ---
func _ataque_suelo_tentaculo() -> void:
	if not tentaculo_vivo or nodo_tentaculo == null or not is_instance_valid(nodo_tentaculo):
		return
	ejecutando_ataque = true
	if sprite_tentaculo != null and is_instance_valid(sprite_tentaculo):
		sprite_tentaculo.texture = TEXTURA_TENTACULO_COMPLETO
	
	var tw = create_tween().set_trans(Tween.TRANS_QUAD)
	_tween_ataque_crono = tw
	# 1. Se alza hacia la izquierda preparando el golpe
	tw.tween_property(nodo_tentaculo, "position", posicion_base_tentaculo + Vector2(-120, -100), 0.6)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", -25.0, 0.6)
	
	# 2. Se inclina más pronunciadamente hacia abajo apuntando las tenazas directamente al suelo izquierdo
	tw.tween_callback(func():
		if is_instance_valid(nodo_tentaculo) and "atacando_suelo" in nodo_tentaculo:
			nodo_tentaculo.atacando_suelo = true
	)
	tw.tween_property(nodo_tentaculo, "position", Vector2(260, 850), 0.5)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", -80.0, 0.5)
	
	# 3. Arrastra horizontalmente las tenazas mordiendo el suelo hasta el centro con fuerte inclinación
	tw.tween_callback(func():
		_activar_dano_area(area_tentaculo, true)
		# Qué hace: Reproduce el sonido de ataque de la tenaza al impactar el suelo.
		# Para qué sirve: Sincronizar el audio exactamente con el contacto del brazo tenaza contra el suelo.
		# Cómo funciona: Llama a GestorGlobal.reproducir_sfx_nihil_ataque_tenaza() al activar el daño.
		if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_nihil_ataque_tenaza"):
			GestorGlobal.reproducir_sfx_nihil_ataque_tenaza()
	)
	tw.tween_property(nodo_tentaculo, "position", Vector2(1024, 840), 1.4)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", -70.0, 1.4)
	tw.tween_callback(func():
		_activar_dano_area(area_tentaculo, false)
		if is_instance_valid(nodo_tentaculo) and "atacando_suelo" in nodo_tentaculo:
			nodo_tentaculo.atacando_suelo = false
	)
	
	# 4. Regreso a posición base en reposo
	tw.tween_interval(0.3)
	tw.tween_property(nodo_tentaculo, "position", posicion_base_tentaculo, 0.9).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", 0.0, 0.9).set_ease(Tween.EASE_OUT)
	await tw.finished
	if sprite_tentaculo != null and is_instance_valid(sprite_tentaculo):
		sprite_tentaculo.texture = TEXTURA_TENTACULO_REPOSO
	ejecutando_ataque = false

func _ataque_isla_tentaculo() -> void:
	if not tentaculo_vivo or nodo_tentaculo == null or not is_instance_valid(nodo_tentaculo):
		return
	ejecutando_ataque = true
	if sprite_tentaculo != null and is_instance_valid(sprite_tentaculo):
		sprite_tentaculo.texture = TEXTURA_TENTACULO_COMPLETO
	var isla_objetivo = _obtener_siguiente_isla_a_destruir("izquierda")
	var pos_isla = isla_objetivo.global_position if (isla_objetivo != null and is_instance_valid(isla_objetivo)) else Vector2(520, 685)
	
	var tw = create_tween().set_trans(Tween.TRANS_CUBIC)
	_tween_ataque_crono = tw
	tw.tween_property(nodo_tentaculo, "position", posicion_base_tentaculo + Vector2(-140, -120), 0.8).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", -35.0, 0.8).set_ease(Tween.EASE_OUT)
	
	tw.tween_callback(func(): _activar_dano_area(area_tentaculo, true))
	tw.tween_property(nodo_tentaculo, "position", pos_isla, 0.45).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", -55.0, 0.45).set_ease(Tween.EASE_IN)
	
	tw.tween_callback(func():
		_activar_dano_area(area_tentaculo, false)
		if isla_objetivo != null and is_instance_valid(isla_objetivo) and isla_objetivo.has_method("destruir_o_caer"):
			if not ("esta_destruida" in isla_objetivo and isla_objetivo.esta_destruida):
				if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_nihil_isla_caida"):
					GestorGlobal.reproducir_sfx_nihil_isla_caida()
			isla_objetivo.destruir_o_caer()
	)
	tw.tween_interval(0.5)
	tw.tween_property(nodo_tentaculo, "position", posicion_base_tentaculo, 0.9).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(nodo_tentaculo, "rotation_degrees", 0.0, 0.9).set_ease(Tween.EASE_OUT)
	await tw.finished
	if sprite_tentaculo != null and is_instance_valid(sprite_tentaculo):
		sprite_tentaculo.texture = TEXTURA_TENTACULO_REPOSO
	ejecutando_ataque = false

## Determina cuál isla atacar: elige de forma aleatoria entre las islas disponibles (superior o inferior)
## del lado especificado. Si una ya cayó, atacará la que continúe en pie.
func _obtener_siguiente_isla_a_destruir(lado: String) -> Node:
	var nodo_islas = get_parent().get_node_or_null("IslasFlotantes")
	if nodo_islas == null: return null
	
	var isla_sup: Node = null
	var isla_inf: Node = null
	
	if lado == "izquierda":
		isla_sup = nodo_islas.get_node_or_null("IslaIzqSuperior")
		isla_inf = nodo_islas.get_node_or_null("IslaIzqInferior")
	else:
		isla_sup = nodo_islas.get_node_or_null("IslaDerSuperior")
		isla_inf = nodo_islas.get_node_or_null("IslaDerInferior")
	
	var islas_disponibles: Array[Node] = []
	if isla_sup != null and is_instance_valid(isla_sup) and "esta_destruida" in isla_sup and not isla_sup.esta_destruida:
		islas_disponibles.append(isla_sup)
	if isla_inf != null and is_instance_valid(isla_inf) and "esta_destruida" in isla_inf and not isla_inf.esta_destruida:
		islas_disponibles.append(isla_inf)
	
	if not islas_disponibles.is_empty():
		return islas_disponibles[randi() % islas_disponibles.size()]
	
	return isla_sup if isla_sup != null else isla_inf

# --- ATAQUE 3: RAYO CATACLÍSMICO DEVORADOR ---
func _ataque_barrido_rayo() -> void:
	ejecutando_ataque = true
	print("[JefeFinal] Ojo cargando RAYO CATACLÍSMICO (120 px) desde el centro del ojo...")
	
	linea_rayo.visible = true
	linea_rayo.width = 16.0
	if GestorGlobal != null and GestorGlobal.has_method("iniciar_sfx_nihil_rayo"):
		GestorGlobal.iniciar_sfx_nihil_rayo()
	
	# Origen ubicado a ~2/3 de arriba hacia abajo del ojo (Y = -85 px en coords locales)
	var origen_local = Vector2(0, -85)
	var punto_inicio_suelo = Vector2(50, 900) - nodo_vortice.position
	var punto_fin_suelo = Vector2(1980, 890) - nodo_vortice.position
	
	linea_rayo.points = PackedVector2Array([origen_local, punto_inicio_suelo])
	
	var tw = create_tween()
	_tween_ataque_crono = tw
	# 1. Carga masiva: el rayo se expande a 120 px de grosor
	tw.tween_property(linea_rayo, "width", 120.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	var golpeados_rayo: Array = []
	# 2. Barrido devastador de izquierda a derecha (daña a todos los héroes en el suelo sin importar su altura Y)
	tw.tween_method(func(progreso: float):
		var punto_actual = punto_inicio_suelo.lerp(punto_fin_suelo, progreso)
		linea_rayo.points = PackedVector2Array([origen_local, punto_actual])
		area_rayo.position = punto_actual
		var x_rayo_mundo: float = nodo_vortice.global_position.x + punto_actual.x
		var _arbol_grp_673_1 := get_tree()
		var _nodos_grp_673_1: Array[Node] = []
		if _arbol_grp_673_1 != null:
			_nodos_grp_673_1 = _arbol_grp_673_1.get_nodes_in_group("heroes")
		for h in _nodos_grp_673_1:
			if not (h is CharacterBody2D) or not is_instance_valid(h) or h.is_queued_for_deletion():
				continue
			if "vida_actual" in h and float(h.vida_actual) <= 0.0:
				continue
			if h in golpeados_rayo:
				continue
			if "teletransportando" in h and h.teletransportando:
				continue
			var sobre_isla: bool = h.has_method("esta_sobre_isla_flotante") and str(h.esta_sobre_isla_flotante()) != ""
			if not sobre_isla and absf(h.global_position.x - x_rayo_mundo) <= 105.0:
				golpeados_rayo.append(h)
				if h.has_method("recibir_dano"):
					h.recibir_dano(35.0)
	, 0.0, 1.0, 3.4)
	
	# 3. Colapso del rayo
	tw.tween_callback(func():
		_activar_dano_area(area_rayo, false)
		if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_nihil_rayo"):
			GestorGlobal.detener_sfx_nihil_rayo(true)
	)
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
		if "teletransportando" in body and body.teletransportando:
			print("[JefeFinal] ¡Lyra esquivó el ataque con teletransporte/Ghost Dash!")
			return
		
		if body.has_method("recibir_dano"):
			# Daño potenciado: ataques directos de extremidades (Garra/Tenaza) hacen 55.0 de daño
			# y el Rayo Cataclísmico mantiene su daño masivo continuo de 35.0 por impacto.
			var dano_a_aplicar: float = 55.0
			if area_rayo != null and area_rayo.monitoring:
				dano_a_aplicar = 35.0
			body.recibir_dano(dano_a_aplicar)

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

# --- FASE 2: VÓRTICE CERCANO Y SUBFASES SECUENCIALES DE NIEBLA ---
func iniciar_fase_2_vortice_cercano() -> void:
	fase_actual = FaseJefe.FASE_2_VORTICE_CERCANO
	vida_vortice = vida_max_vortice * 0.50 # 50% de vida (1000 HP)
	ojo_vulnerable = false
	print("[JefeFinal] ¡INICIA FASE 2! El Ojo desciende al suelo (50% HP). Evacuando héroes de las islas...")
	fase_cambiada.emit(2)
	
	# Si hay héroes en las islas, evacuarlos al centro del suelo y esperar antes de retirar las islas
	_evacuar_heroes_y_retirar_islas()
	
	# En la fase final, la cámara regresa suavemente a la vista cercana (zoom normal 1.0)
	var cam = get_parent().get_node_or_null("CamaraPanoramica")
	if cam != null:
		if "duracion_transicion" in cam:
			cam.duracion_transicion = 5.5
		if cam.has_method("fijar_vista_panoramica"):
			cam.fijar_vista_panoramica(false)
	
	# Descenso muy suave y majestuoso del cuerpo/vórtice hacia el suelo (manteniendo z_index = 5 detrás de PisoPrimerPlano)
	var duracion_bajada: float = 6.0
	var tw = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(nodo_vortice, "position", posicion_cercana_vortice, duracion_bajada)
	tw.parallel().tween_property(sprite_vortice, "scale", Vector2(2.8, 2.8), duracion_bajada)
	if sprite_ojo_animado != null:
		tw.parallel().tween_property(sprite_ojo_animado, "scale", Vector2(2.8, 2.8), duracion_bajada)
	await tw.finished
	
	# Iniciar SUBFASE A: Niebla + Jefe 1 + Esbirros básicos
	_iniciar_subfase_niebla_jefe1()
	_actualizar_ui()

func _evacuar_heroes_y_retirar_islas() -> void:
	var _arbol_grp_783_2 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_783_2 != null:
		heroes = _arbol_grp_783_2.get_nodes_in_group("heroes")
	var heroes_en_islas: Array[Node2D] = []
	
	for h in heroes:
		if is_instance_valid(h) and not h.is_queued_for_deletion():
			var tiene_vida: bool = ("vida_actual" in h and h.vida_actual > 0.0) or (h.has_method("esta_con_vida") and h.esta_con_vida())
			if tiene_vida:
				# Si el héroe tiene el método esta_sobre_isla_flotante() o está a altura de isla (Y < 835)
				var en_isla: bool = false
				if h.has_method("esta_sobre_isla_flotante") and h.esta_sobre_isla_flotante() != "":
					en_isla = true
				elif h.global_position.y < 750.0:
					en_isla = true
				
				if en_isla:
					heroes_en_islas.append(h)
					print("[JefeFinal] Héroe detectado en isla flotante: ", h.name, " en ", h.global_position, ". Ordenando evacuación al suelo...")
					# Centro del suelo principal donde pueden reagruparse sin peligro de caída
					var pos_segura_suelo = Vector2(1024.0 + randf_range(-70.0, 70.0), 915.0)
					if h.has_method("ordenar_movimiento_a"):
						h.ordenar_movimiento_a(pos_segura_suelo)
	
	# Si no había héroes en las islas, podemos retirarlas de inmediato
	if heroes_en_islas.is_empty():
		var bloqueo_islas = get_parent().get_node_or_null("LimitesMundo/BloqueoIslasFase0")
		if bloqueo_islas != null:
			for hijo in bloqueo_islas.get_children():
				if hijo is CollisionShape2D:
					hijo.set_deferred("disabled", false)
		_retirar_islas_permanentemente()
		return
	
	# Monitorear a los héroes hasta que todos hayan bajado al suelo principal (o tiempo límite de seguridad)
	var tiempo_espera: float = 0.0
	var limite_tiempo: float = 6.0
	
	while tiempo_espera < limite_tiempo:
		await get_tree().create_timer(0.25).timeout
		tiempo_espera += 0.25
		
		var todos_en_suelo: bool = true
		for h in heroes_en_islas:
			if is_instance_valid(h) and not h.is_queued_for_deletion():
				var tiene_vida: bool = ("vida_actual" in h and h.vida_actual > 0.0) or (h.has_method("esta_con_vida") and h.esta_con_vida())
				if tiene_vida:
					var sigue_en_isla: bool = false
					if h.has_method("esta_sobre_isla_flotante") and h.esta_sobre_isla_flotante() != "":
						sigue_en_isla = true
					elif h.global_position.y < 835.0:
						sigue_en_isla = true
					
					if sigue_en_isla:
						todos_en_suelo = false
						# Reasegurar la orden de movimiento si se hubiera detenido
						if not ("esta_moviendose" in h and h.esta_moviendose):
							if h.has_method("ordenar_movimiento_a"):
								h.ordenar_movimiento_a(Vector2(1024.0 + randf_range(-60.0, 60.0), 915.0))
						break
		
		if todos_en_suelo:
			print("[JefeFinal] Todos los héroes han descendido de las islas al suelo principal con éxito.")
			break
	
	# Una vez todos abajo, retirar permanentemente las islas flotantes
	_retirar_islas_permanentemente()

func _retirar_islas_permanentemente() -> void:
	var nodo_islas = get_parent().get_node_or_null("IslasFlotantes")
	if nodo_islas == null: return
	for isla in nodo_islas.get_children():
		if isla.has_method("retirar_isla_definitiva"):
			isla.retirar_isla_definitiva()

func _iniciar_subfase_niebla_jefe1() -> void:
	subfase_final = SubfaseFinal.NIEBLA_JEFE1
	ojo_vulnerable = false
	if nodo_vortice.is_in_group("enemigos"):
		nodo_vortice.remove_from_group("enemigos")
	
	print("[JefeFinal] SUBFASE A: Vuelve la niebla. El ojo se vuelve translúcido e inmune.")
	_ajustar_niebla(true)
	
	# Ojo y vórtice se vuelven translúcidos detrás del suelo durante la niebla
	var tw = create_tween().set_parallel(true)
	tw.tween_property(sprite_vortice, "modulate:a", 0.18, 1.5)
	if sprite_ojo_animado != null:
		tw.tween_property(sprite_ojo_animado, "modulate:a", 0.22, 1.5)
	
	# Invocar al Jefe del Mundo 1 y pocos enemigos comunes
	_invocar_guardian_jefe1_y_esbirros()
	_actualizar_ui()

func _invocar_guardian_jefe1_y_esbirros() -> void:
	enemigos_subfase_activos.clear()
	var entidades = get_parent().get_node_or_null("Entidades")
	if entidades == null: entidades = get_parent()
	
	# 1. Jefe del Mundo 1
	if ESCENA_JEFE_NIVEL5 != null:
		var jefe1 = ESCENA_JEFE_NIVEL5.instantiate()
		var pos_suelo = Vector2(1024, 890)
		if "omitir_cinematica_inicial_hoyo" in jefe1:
			jefe1.omitir_cinematica_inicial_hoyo = true
		if "POSICION_SUELO_COMBATE" in jefe1:
			jefe1.set("POSICION_SUELO_COMBATE", pos_suelo)
		if "POSICION_HOYO" in jefe1:
			jefe1.set("POSICION_HOYO", pos_suelo + Vector2(0, -180))
		entidades.add_child(jefe1)
		jefe1.global_position = pos_suelo
		if "estado_actual" in jefe1:
			jefe1.set("estado_actual", 1) # COMBATE_NORMAL
		jefe1.scale = Vector2.ONE
		jefe1.modulate.a = 0.0
		
		# Aparición suave
		var tw_ap = jefe1.create_tween()
		tw_ap.tween_property(jefe1, "modulate:a", 1.0, 1.8).set_trans(Tween.TRANS_SINE)
		
		# Crear barra de salud dedicada
		_crear_barra_jefe_subordinado(jefe1, "MEGACARIOCITO ABERRANTE (MUNDO 1)")
		_registrar_enemigo_subfase(jefe1)
	
	# 2. Pocos enemigos comunes (2 tentáculos y 1 trombo)
	var spawns = [Vector2(700, 890), Vector2(1350, 900), Vector2(850, 915)]
	var tipos = [ESCENA_TENTACULOS, ESCENA_TENTACULOS, ESCENA_TROMBO]
	for idx in range(tipos.size()):
		var escena = tipos[idx]
		if escena != null:
			var e = escena.instantiate()
			entidades.add_child(e)
			e.global_position = spawns[idx]
			_registrar_enemigo_subfase(e)

func _iniciar_subfase_niebla_jefe2() -> void:
	subfase_final = SubfaseFinal.NIEBLA_JEFE2
	ojo_vulnerable = false
	if nodo_vortice.is_in_group("enemigos"):
		nodo_vortice.remove_from_group("enemigos")
	
	print("[JefeFinal] SUBFASE B: El ojo llegó a 25% HP. Vuelve la niebla, aparece Xeno-Cyst y variedad de enemigos.")
	_ajustar_niebla(true)
	
	var tw = create_tween().set_parallel(true)
	tw.tween_property(sprite_vortice, "modulate:a", 0.18, 1.5)
	if sprite_ojo_animado != null:
		tw.tween_property(sprite_ojo_animado, "modulate:a", 0.22, 1.5)
	
	_invocar_guardian_jefe2_y_esbirros()
	_actualizar_ui()

func _invocar_guardian_jefe2_y_esbirros() -> void:
	enemigos_subfase_activos.clear()
	var entidades = get_parent().get_node_or_null("Entidades")
	if entidades == null: entidades = get_parent()
	
	# 1. Jefe del Mundo 2 (Xeno-Cyst)
	if ESCENA_JEFE_NIVEL10 != null:
		var jefe2 = ESCENA_JEFE_NIVEL10.instantiate()
		entidades.add_child(jefe2)
		var pos_suelo = Vector2(1024, 880)
		if "posicion_inicial_jefe" in jefe2:
			jefe2.set("posicion_inicial_jefe", pos_suelo)
		jefe2.global_position = pos_suelo
		jefe2.scale = Vector2.ONE
		jefe2.modulate.a = 0.0
		
		# Aparición suave
		var tw_ap = jefe2.create_tween()
		tw_ap.tween_property(jefe2, "modulate:a", 1.0, 1.8).set_trans(Tween.TRANS_SINE)
		
		_crear_barra_jefe_subordinado(jefe2, "XENO-CYST // NÚCLEO CORRUPTOR (MUNDO 2)")
		_registrar_enemigo_subfase(jefe2)
	
	# 2. Enemigos de todos los tipos (Tentáculo, Trombo, Espículo, Coraza)
	var spawns = [Vector2(650, 890), Vector2(800, 910), Vector2(1250, 890), Vector2(1400, 915)]
	var tipos = [ESCENA_TENTACULOS, ESCENA_TROMBO, ESCENA_ESPICULO, ESCENA_CORAZA]
	for idx in range(tipos.size()):
		var escena = tipos[idx]
		if escena != null:
			var e = escena.instantiate()
			entidades.add_child(e)
			e.global_position = spawns[idx]
			_registrar_enemigo_subfase(e)

func _registrar_enemigo_subfase(enemigo: Node) -> void:
	enemigos_subfase_activos.append(enemigo)
	
	# También lo registramos en el nivel de batalla para mantener sincronía de enemigos activos si existe
	var nivel_padre = get_parent()
	if nivel_padre != null and "enemigos_en_batalla" in nivel_padre:
		if enemigo is CharacterBody2D and not (enemigo in nivel_padre.enemigos_en_batalla):
			nivel_padre.enemigos_en_batalla.append(enemigo)
	
	if enemigo.has_signal("enemigo_muerto"):
		enemigo.enemigo_muerto.connect(func(inst):
			enemigos_subfase_activos.erase(inst)
			_verificar_progreso_subfase()
		)
	elif enemigo.has_signal("tree_exited"):
		enemigo.tree_exited.connect(func():
			enemigos_subfase_activos.erase(enemigo)
			_verificar_progreso_subfase()
		)

func _verificar_progreso_subfase() -> void:
	# Limpiar instancias nulas
	enemigos_subfase_activos = enemigos_subfase_activos.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
	print("[JefeFinal] Enemigos restantes en la subfase actual: ", enemigos_subfase_activos.size())
	
	if enemigos_subfase_activos.is_empty():
		if subfase_final == SubfaseFinal.NIEBLA_JEFE1:
			_concluir_subfase_a_vulnerable(SubfaseFinal.VULNERABLE_HASTA_25)
		elif subfase_final == SubfaseFinal.NIEBLA_JEFE2:
			_concluir_subfase_a_vulnerable(SubfaseFinal.VULNERABLE_FINAL)

func _concluir_subfase_a_vulnerable(nueva_subfase: SubfaseFinal) -> void:
	subfase_final = nueva_subfase
	ojo_vulnerable = true
	nodo_vortice.add_to_group("enemigos")
	print("[JefeFinal] ¡Todos los enemigos de la niebla derrotados! Se disipa la niebla y el Ojo es VULNERABLE.")
	
	_ajustar_niebla(false)
	
	# Restaurar visibilidad plena del ojo y vórtice
	var tw = create_tween().set_parallel(true)
	tw.tween_property(sprite_vortice, "modulate:a", 1.0, 1.8)
	if sprite_ojo_animado != null:
		tw.tween_property(sprite_ojo_animado, "modulate:a", 1.0, 1.8)
	_actualizar_ui()
	_invocar_oleada_vulnerable()


func _invocar_oleada_vulnerable() -> void:
	var entidades = get_parent().get_node_or_null("Entidades")
	if entidades == null:
		entidades = get_parent()
	if entidades == null:
		return
	var nivel_padre = get_parent()
	var spawns_vol: Array[Vector2] = [
		Vector2(650, 890),
		Vector2(790, 900),
		Vector2(930, 910),
		Vector2(1080, 915),
		Vector2(1220, 900),
		Vector2(1360, 910)
	]
	var escenas_vol: Array[PackedScene] = [
		ESCENA_TENTACULOS,
		ESCENA_TROMBO,
		ESCENA_TENTACULOS,
		ESCENA_ESPICULO,
		ESCENA_CORAZA,
		ESCENA_NEXO_IGNEO
	]
	for idx_v in range(escenas_vol.size()):
		var esc = escenas_vol[idx_v]
		if esc != null:
			var enem = esc.instantiate()
			entidades.add_child(enem)
			enem.global_position = spawns_vol[idx_v]
			if nivel_padre != null and "enemigos_en_batalla" in nivel_padre and enem is CharacterBody2D:
				if not (enem in nivel_padre.enemigos_en_batalla):
					nivel_padre.enemigos_en_batalla.append(enem)

func _ajustar_niebla(activar: bool) -> void:
	# Nota: La música del jefe final continúa sonando con normalidad aunque regrese la niebla.
	var capa = get_parent().get_node_or_null("CapaNieblaOscuridad")
	if capa != null and capa.material is ShaderMaterial:
		var mat = capa.material as ShaderMaterial
		var tw = capa.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var destino: float = 1.0 if activar else 0.0
		tw.tween_property(mat, "shader_parameter/densidad_niebla", destino, 2.2)

func _procesar_fase_2(delta: float) -> void:
	var flotacion = sin(Time.get_ticks_msec() * 0.002) * 8.0
	nodo_vortice.position.y = posicion_cercana_vortice.y + flotacion
	
	# Si no está ejecutando un rayo o ataque, procesamos la animación de la mirada
	if not ejecutando_ataque and not animando_indicador_ojo and sprite_ojo_animado != null and sprite_ojo_animado.visible and fase_actual != FaseJefe.FASE_3_DERROTADO:
		timer_mirada_fase2 += delta
		if timer_mirada_fase2 >= 0.22: # ~4.5 FPS para una mirada pausada y atmosférica
			timer_mirada_fase2 = 0.0
			frame_mirada_fase2 = (frame_mirada_fase2 + 1) % SECUENCIA_MIRADA_LENTA.size()
			sprite_ojo_animado.frame = SECUENCIA_MIRADA_LENTA[frame_mirada_fase2]
	
	# Ataque del rayo en Fase Final
	if not ejecutando_ataque and fase_actual == FaseJefe.FASE_2_VORTICE_CERCANO:
		timer_rayo_fase2 -= delta
		if timer_rayo_fase2 <= 0.0:
			timer_rayo_fase2 = randf_range(7.0, 10.0)
			_ataque_barrido_rayo()

# --- CREACIÓN DE BARRA DE SALUD OFICIAL PARA JEFES SUBORDINADOS ---
func _crear_barra_jefe_subordinado(jefe_instancia: CharacterBody2D, nombre_mostrar: String) -> void:
	var canvas_nivel = get_parent().get_node_or_null("InterfazBatalla")
	var contenedor_padre: Node = canvas_nivel if canvas_nivel != null else panel_ui_jefe
	
	var panel = PanelContainer.new()
	panel.name = "BarraGuardián_" + str(jefe_instancia.get_instance_id())
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 30
	panel.custom_minimum_size = Vector2(520.0, 26.0)
	panel.position = Vector2((1152.0 - 520.0) * 0.5, 575.0) # Arriba de la barra de habilidades
	
	var estilo_fondo = StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0.08, 0.04, 0.05, 0.90)
	estilo_fondo.border_width_left = 1
	estilo_fondo.border_width_right = 1
	estilo_fondo.border_width_top = 1
	estilo_fondo.border_width_bottom = 1
	estilo_fondo.border_color = Color(0.85, 0.22, 0.28, 0.95)
	estilo_fondo.corner_radius_top_left = 4
	estilo_fondo.corner_radius_top_right = 4
	estilo_fondo.corner_radius_bottom_right = 4
	estilo_fondo.corner_radius_bottom_left = 4
	panel.add_theme_stylebox_override("panel", estilo_fondo)
	
	var vbox = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 1)
	panel.add_child(vbox)
	
	var label = Label.new()
	label.text = nombre_mostrar
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.90))
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	vbox.add_child(label)
	
	var progress = ProgressBar.new()
	progress.custom_minimum_size = Vector2(504.0, 7.0)
	progress.show_percentage = false
	progress.max_value = jefe_instancia.vida_maxima if "vida_maxima" in jefe_instancia else 1000.0
	progress.value = jefe_instancia.vida_actual if "vida_actual" in jefe_instancia else progress.max_value
	
	var estilo_fill = StyleBoxFlat.new()
	estilo_fill.bg_color = Color(0.90, 0.16, 0.24, 1.0)
	estilo_fill.corner_radius_top_left = 2
	estilo_fill.corner_radius_top_right = 2
	estilo_fill.corner_radius_bottom_right = 2
	estilo_fill.corner_radius_bottom_left = 2
	progress.add_theme_stylebox_override("fill", estilo_fill)
	
	var estilo_bar_bg = StyleBoxFlat.new()
	estilo_bar_bg.bg_color = Color(0.18, 0.08, 0.1, 0.9)
	estilo_bar_bg.corner_radius_top_left = 2
	estilo_bar_bg.corner_radius_top_right = 2
	estilo_bar_bg.corner_radius_bottom_right = 2
	estilo_bar_bg.corner_radius_bottom_left = 2
	progress.add_theme_stylebox_override("background", estilo_bar_bg)
	vbox.add_child(progress)
	
	if jefe_instancia.has_signal("dano_recibido"):
		jefe_instancia.dano_recibido.connect(func(vida_restante: float, _cant: float):
			progress.value = vida_restante
		)
	
	if jefe_instancia.has_signal("enemigo_muerto"):
		jefe_instancia.enemigo_muerto.connect(func(_j):
			var tw = panel.create_tween()
			tw.tween_property(panel, "modulate:a", 0.0, 0.8)
			tw.tween_callback(panel.queue_free)
		)
	
	contenedor_padre.add_child(panel)

# --- DERROTA Y MUERTE DEL JEFE FINAL ---
func derrotar_jefe() -> void:
	fase_actual = FaseJefe.FASE_3_DERROTADO
	ojo_vulnerable = false
	if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_nihil_rayo"):
		GestorGlobal.detener_sfx_nihil_rayo(true)
	print("[JefeFinal] ¡¡NIHIL-GENOME DERROTADO!! Iniciando temblor violento y desvanecimiento agónico.")
	_actualizar_ui()

	# Qué hace: Dispara el sonido de muerte de Nihil Genome a volumen alto durante toda su secuencia de derrota.
	# Para qué sirve: Acompañar el temblor violento y la disolución final del jefe del Nivel 14.
	# Cómo funciona: Invoca GestorGlobal.reproducir_sfx_nihil_muerte(5.0) sincronizado con los ~5.1s de animación.
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_nihil_muerte"):
		GestorGlobal.reproducir_sfx_nihil_muerte(5.0)
	
	# Desvanecer UI del jefe de inmediato
	if panel_ui_jefe != null:
		var tw_ui = panel_ui_jefe.create_tween()
		var vb = panel_ui_jefe.get_node_or_null("VBox")
		if vb != null: tw_ui.tween_property(vb, "modulate:a", 0.0, 1.0)
	
	# 1. Temblor violento y evidente (shake fuerte que se intensifica)
	var pos_muerte: Vector2 = nodo_vortice.position
	var tw_muerte = create_tween()
	var duracion_paso: float = 0.045
	var total_sacudidas: int = 50 # ~2.3 segundos de temblor evidente
	for i in range(total_sacudidas):
		var intensidad: float = lerp(16.0, 36.0, float(i) / float(total_sacudidas))
		var offset_shake = Vector2(randf_range(-intensidad, intensidad), randf_range(-intensidad * 0.75, intensidad * 0.75))
		tw_muerte.tween_property(nodo_vortice, "position", pos_muerte + offset_shake, duracion_paso)
	
	tw_muerte.tween_property(nodo_vortice, "position", pos_muerte, 0.08)
	await tw_muerte.finished
	
	# 2. Desvanecimiento y disolución paulatina en resplandor antes de la victoria
	var tw_disolver = create_tween().set_parallel(true)
	tw_disolver.tween_property(sprite_vortice, "modulate", Color(3.5, 3.5, 3.5, 0.0), 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if sprite_ojo_animado != null:
		tw_disolver.tween_property(sprite_ojo_animado, "modulate", Color(3.5, 3.5, 3.5, 0.0), 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if sprite_ojo_aislado != null and sprite_ojo_aislado.visible:
		tw_disolver.tween_property(sprite_ojo_aislado, "modulate", Color(3.5, 3.5, 3.5, 0.0), 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	
	# Leve temblor residual mientras se disuelve
	var tw_disolver_shake = create_tween()
	for i in range(30):
		var offset_shake = Vector2(randf_range(-12, 12), randf_range(-8, 8))
		tw_disolver_shake.tween_property(nodo_vortice, "position", pos_muerte + offset_shake, 0.09)
	tw_disolver_shake.tween_property(nodo_vortice, "position", pos_muerte, 0.1)
	
	await tw_disolver.finished
	visible = false
	if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_nihil_muerte"):
		GestorGlobal.detener_sfx_nihil_muerte()
	
	# Emitimos la señal de derrota tras completarse la secuencia visual de muerte
	jefe_derrotado.emit()

# --- INTERFAZ DE SALUD EN PANTALLA ---
func _actualizar_ui() -> void:
	if panel_ui_jefe == null: return
	panel_ui_jefe.visible = (fase_actual != FaseJefe.FASE_0_ACECHO_NIEBLA)
	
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
				label_estado.text = tr("nihil_status_phase_0")
			FaseJefe.FASE_1_EXTREMIDADES:
				label_estado.text = tr("nihil_status_phase_1")
			FaseJefe.FASE_2_VORTICE_CERCANO:
				match subfase_final:
					SubfaseFinal.NIEBLA_JEFE1:
						label_estado.text = tr("nihil_status_final_fog_world_1")
					SubfaseFinal.VULNERABLE_HASTA_25:
						label_estado.text = tr("nihil_status_vortex_exposed")
					SubfaseFinal.NIEBLA_JEFE2:
						label_estado.text = tr("nihil_status_final_fog_world_2")
					SubfaseFinal.VULNERABLE_FINAL:
						label_estado.text = tr("nihil_status_vortex_final")
			FaseJefe.FASE_3_DERROTADO:
				label_estado.text = tr("nihil_status_defeated")


func _exit_tree() -> void:
	if GestorGlobal != null:
		if GestorGlobal.has_method("detener_sfx_nihil_rayo"):
			GestorGlobal.detener_sfx_nihil_rayo(false)
		if GestorGlobal.has_method("detener_sfx_nihil_muerte"):
			GestorGlobal.detener_sfx_nihil_muerte()
