# ==============================================================================
# SCRIPT DE LA HEROÍNA LYRA: Lyra.gd (SISTEMA HÍBRIDO CON SPRITESHEETS 48x48)
# ==============================================================================
# Este script gestiona a Lyra en combate celular activo, implementando fielmente
# su diseño y sistema de combate híbrido:
#
# 1. Regla de Oro:
#    - NADIE ataca mientras camina. Solo puede atacar al estar completamente quieta.
#
# 2. Sistema de Combate Híbrido:
#    - Modo a distancia (Arco Orgánico):
#      * Dispara a enemigos dentro de alcance_distancia (50px < d <= 200px).
#      * Pasiva: Cada 3er ataque a distancia aplica retroceso (knockback) y aturdimiento breve (1.0s).
#    - Modo cuerpo a cuerpo (Daga Biológica):
#      * Ataca a enemigos en proximidad íntima (d <= alcance_cuerpo_a_cuerpo = 50px).
#      * Pasiva: El 1er ataque y cada 3er ataque melee envenenan al objetivo (DoT celular).
#
# 3. Habilidad Activa "Desatada":
#    - Se activa mediante el botón táctico en la UI.
#    - Transforma a Lyra a su estado desatado con sprites morados y aura bioluminiscente.
#    - Aumenta daño (+50%), velocidad de movimiento (+40%) y cadencia de ataque.
#    - Mantiene las pasivas base (y todos sus ataques envenenan).
#    - Sub-habilidad de Ráfaga de Flechas: mientras dure el estado Desatada, el botón
#      de habilidad permite desatar una sucesión rápida de flechas direccionadas al blanco.
# ==============================================================================
extends "res://scripts/Heroe.gd"
class_name HeroinaLyra

# --- CONSTANTES DE CONFIGURACIÓN DE SPRITESHEETS ---
const TEXTURAS: Dictionary = {
	"idle": {
		"ruta": "res://sprites/Heroes/LyraChibi/Secuencias_48x48/Idle/spritesheet.png",
		"hframes": 22
	},
	"walk": {
		"ruta": "res://sprites/Heroes/LyraChibi/Secuencias_48x48/Walk/spritesheet.png",
		"hframes": 15
	},
	"transformacion_arco": {
		"ruta": "res://sprites/Heroes/LyraChibi/Transformacion_Combate/spritesheet_transformacion.png",
		"hframes": 7
	},
	"transformacion_daga": {
		"ruta": "res://sprites/Heroes/LyraChibi/Transformacion_Combate/spritesheet_transformacion.png",
		"hframes": 7
	},
	"attack_ranged": {
		"ruta": "res://sprites/Heroes/LyraChibi/SecuenciaAtaqueArco_48x48/secuencia_ataque_arco_sheet.png",
		"hframes": 7
	},
	"attack_melee": {
		"ruta": "res://sprites/Heroes/LyraChibi/Secuencias_48x48/Attack_Dagger/spritesheet.png",
		"hframes": 7
	},
	# --- MODO LYRA DESATADA ---
	"desatada_idle": {
		"ruta": "res://sprites/Heroes/LyraChibi/Lyra desatada morado Idle/spritesheet.png",
		"hframes": 11
	},
	"desatada_run": {
		"ruta": "res://sprites/Heroes/LyraChibi/Lyra desatada morado correr/spritesheet.png",
		"hframes": 6
	},
	"desatada_attack_ranged": {
		"ruta": "res://sprites/Heroes/LyraChibi/Lyra desatada morado arco/spritesheet.png",
		"hframes": 39
	},
	"desatada_attack_melee": {
		"ruta": "res://sprites/Heroes/LyraChibi/Lyra desatada morado daga/spritesheet.png",
		"hframes": 20
	}
}

# --- RECURSOS PRECARGADOS ---
const ESCENA_PROYECTIL = preload("res://escenas/ProyectilOrganico.tscn")
const SHADER_AURA_ORGANICA = preload("res://shaders/aura_organica.gdshader")

# --- REFERENCIAS A NODOS ---
@onready var visual: Node2D = get_node_or_null("Visual")
@onready var sprite: Sprite2D = get_node_or_null("Visual/Sprite2D")
@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var punto_disparo: Marker2D = get_node_or_null("PuntoDisparo")
@onready var hitbox_melee: Area2D = get_node_or_null("HitboxMelee")
@onready var sensor_enemigos: Area2D = get_node_or_null("SensorEnemigos")
@onready var aura_desatada: CPUParticles2D = get_node_or_null("AuraDesatada")

# --- VARIABLES DE CONTROL INTERNO ---
var material_aura: ShaderMaterial = null
var texturas_cargadas: Dictionary = {}
var estado_actual_anim: String = ""

## Control de la sub-habilidad de ráfaga de flechas en estado Desatada
var ejecutando_rafaga: bool = false
var flechas_restantes_rafaga: int = 0
var temporizador_rafaga: float = 0.0
const INTERVALO_FLECHA_RAFAGA: float = 0.12 # Intervalo rápido y fluido entre cada flecha
const TOTAL_FLECHAS_RAFAGA: int = 5

## Tiempo de recarga específico para la Ráfaga de Flechas en modo Desatada
const COOLDOWN_RAFAGA: float = 6.0
var cooldown_rafaga_restante: float = 0.0

## Control de teletransportación para mejora de Desatada
var teletransportando: bool = false


func _ready() -> void:
	# Ajustamos los rangos exactos de combate de Lyra:
	# Alcance cuerpo a cuerpo con suficiente tolerancia (55px) para conectar con la daga de inmediato
	alcance_cuerpo_a_cuerpo = 55.0
	alcance_distancia = 200.0

	super._ready()

	# Forzar filtro Nearest Neighbor para pixel art nítido
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_inicializar_shader_aura()
	_precargar_texturas()

	# Asegurar que el aura de partículas inicie inactiva
	if aura_desatada != null:
		aura_desatada.emitting = false
		aura_desatada.visible = false

	# Desactivamos monitoring en el hitbox de melee para evitar impactos accidentales
	if hitbox_melee != null:
		hitbox_melee.monitoring = false

	if animation_player != null:
		animation_player.animation_finished.connect(_al_terminar_animacion)

	# Escala base 1.5x para el contenedor visual
	if visual != null:
		visual.scale = Vector2(1.5, 1.5)

	_cambiar_estado_sprite("idle")


func _physics_process(delta: float) -> void:
	# Verificamos si Lyra se está moviendo activamente
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()

	# Reducción del enfriamiento específico de la ráfaga
	if cooldown_rafaga_restante > 0.0:
		cooldown_rafaga_restante -= delta
		if cooldown_rafaga_restante <= 0.0:
			cooldown_rafaga_restante = 0.0

	if not esta_totalmente_inmovil:
		# PRIORIDAD EXCLUSIVA: LOCOMOCIÓN
		# Regla estricta: nadie ataca mientras camina.
		listo_para_atacar = false
		if modo_combate_actual != ModoCombate.REPOSO:
			modo_combate_actual = ModoCombate.REPOSO

		# Detenemos cualquier ráfaga en curso si el jugador ordenó moverse
		ejecutando_rafaga = false

		# Orientación horizontal basada en la velocidad de desplazamiento
		if abs(velocity.x) > 0.01:
			orientar_personaje(velocity.x < 0.0)

		# Reproducimos animación de marcha
		reproducir_caminata()
	else:
		# ESTANDO TOTALMENTE INMÓVIL EN EL SUELO:
		if ejecutando_rafaga:
			_procesar_rafaga_flechas(delta)
		else:
			# Si tiene un enemigo vivo dentro de su alcance, orientarse hacia él
			if enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
				var dir_x: float = enemigo_objetivo.global_position.x - global_position.x
				if abs(dir_x) > 0.1:
					orientar_personaje(dir_x < 0.0)

			# Retorno a reposo si no hay ataque en reproducción
			reproducir_idle()

	# Ejecutamos la lógica táctica heredada de Heroe.gd (enfriamientos, venenos, llegada a destino)
	super._physics_process(delta)

	_actualizar_aura_material()


## Sobrescritura de la rutina de combate: solo se descuenta temporizador y se ataca estando inmóvil
func procesar_estado_combate(delta: float) -> void:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()

	if not esta_totalmente_inmovil or ejecutando_rafaga:
		listo_para_atacar = false
		return

	# Reducción de enfriamiento de ataque
	if temporizador_ataque > 0.0:
		temporizador_ataque -= delta
		if temporizador_ataque <= 0.0:
			temporizador_ataque = 0.0
			listo_para_atacar = true
	else:
		listo_para_atacar = true

	# Solo ataca si tiene un enemigo vivo estrictamente dentro del rango de combate
	if enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
		if has_method("puede_atacar_a_enemigo") and not call("puede_atacar_a_enemigo", enemigo_objetivo):
			enemigo_objetivo = null
			cambiar_modo_combate(ModoCombate.REPOSO)
			return

		var dist: float = enemigo_objetivo.obtener_distancia_a_punto(global_position) if enemigo_objetivo.has_method("obtener_distancia_a_punto") else global_position.distance_to(enemigo_objetivo.global_position)
		var rango_dist_disp: float = alcance_distancia
		var en_isla: bool = false
		if has_method("esta_sobre_isla_flotante") and call("esta_sobre_isla_flotante") != "":
			en_isla = true
			rango_dist_disp = maxf(rango_dist_disp, 450.0)
		
		var es_jefe: bool = ("es_extremidad_jefe" in enemigo_objetivo and enemigo_objetivo.es_extremidad_jefe)
		
		# --- PRIORIDAD INMEDIATA MELEE (DAGA) ---
		# En cuanto un enemigo entra en rango melee (<= alcance_cuerpo_a_cuerpo):
		# Nota: si el enemigo es una extremidad de jefe (Ojo o brazos no atacando suelo directo),
		# Lyra no intenta darle con daga cuerpo a cuerpo salvo que esté realmente encima y sea permitido,
		# pero para el Ojo o brazos en Fase 2 siempre ataca con arco a distancia.
		var debe_usar_daga: bool = (dist <= alcance_cuerpo_a_cuerpo) and not es_jefe
		if debe_usar_daga:
			if modo_combate_actual != ModoCombate.CUERPO_DAGA:
				modo_combate_actual = ModoCombate.CUERPO_DAGA
				if animation_player != null:
					var anim_actual = animation_player.current_animation
					if anim_actual in ["attack_ranged", "desatada_attack_ranged"]:
						animation_player.stop()
				# Solo se salta el enfriamiento al momento de la transición arco -> daga
				temporizador_ataque = 0.0
				listo_para_atacar = true

			if listo_para_atacar:
				ejecutar_ataque_a_objetivo(enemigo_objetivo)
		elif dist <= rango_dist_disp:
			if modo_combate_actual != ModoCombate.DISTANCIA_BALLESTA and modo_combate_actual != ModoCombate.CUERPO_DAGA:
				cambiar_modo_combate(ModoCombate.DISTANCIA_BALLESTA)
			if listo_para_atacar:
				ejecutar_ataque_a_objetivo(enemigo_objetivo)


## Sobrescritura del ataque a objetivo: implementa el sistema híbrido y pasivas de Lyra
func ejecutar_ataque_a_objetivo(objetivo: Node2D) -> bool:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()
	if not esta_totalmente_inmovil or not listo_para_atacar or ejecutando_rafaga:
		return false

	if objetivo == null or not is_instance_valid(objetivo) or objetivo.is_queued_for_deletion():
		return false

	var distancia: float = objetivo.obtener_distancia_a_punto(global_position) if objetivo.has_method("obtener_distancia_a_punto") else global_position.distance_to(objetivo.global_position)
	var es_jefe: bool = ("es_extremidad_jefe" in objetivo and objetivo.es_extremidad_jefe)

	# Orientar hacia el enemigo
	var dir_x: float = objetivo.global_position.x - global_position.x
	if abs(dir_x) > 0.1:
		orientar_personaje(dir_x < 0.0)

	var en_isla: bool = false
	if has_method("esta_sobre_isla_flotante") and call("esta_sobre_isla_flotante") != "":
		en_isla = true
	var rango_max_disp: float = maxf(alcance_distancia, 450.0) if en_isla else alcance_distancia

	if distancia <= alcance_cuerpo_a_cuerpo and not es_jefe:
		# ======================================================================
		# MODO CUERPO A CUERPO (DAGA BIOLÓGICA)
		# ======================================================================
		modo_combate_actual = ModoCombate.CUERPO_DAGA
		reproducir_animacion_ataque_daga()
		if desatada_activa:
			# En modo Desatada, los primeros ~0.42s corresponden a la formación de la daga roja;
			# sincronizamos el sonido (0.39s) para que entre justo después de crearla (duración anim: 0.80s)
			var t_sfx = get_tree().create_timer(0.42)
			t_sfx.timeout.connect(func():
				if is_instance_valid(self) and vida_actual > 0.0 and not esta_moviendose:
					if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_lyra_mele"):
						GestorGlobal.reproducir_sfx_lyra_mele()
			)
		else:
			if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_lyra_mele"):
				GestorGlobal.reproducir_sfx_lyra_mele()

		contador_ataques_melee += 1
		# Pasiva 1 unificada: Cada 3er ataque melee envenena al objetivo (desbloqueable por 2 puntos de habilidad):
		var tiene_pasiva_combate: bool = _tiene_mejora("pasiva_1")
		var es_tercer_golpe: bool = (contador_ataques_melee % 3 == 0)
		var debe_envenenar: bool = (tiene_pasiva_combate and es_tercer_golpe) or (tiene_pasiva_combate and desatada_activa)

		if objetivo.has_method("recibir_dano"):
			objetivo.recibir_dano(poder_ataque, self)

		aplicar_robo_de_vida(poder_ataque)

		if debe_envenenar and objetivo.has_method("aplicar_veneno"):
			objetivo.aplicar_veneno(45.0, 3.5)
			print("[Lyra] ¡Corte de Daga envenenó a %s! (Golpe #%d | Desatada: %s)" % [objetivo.name, contador_ataques_melee, desatada_activa])
	elif distancia <= rango_max_disp:
		# ======================================================================
		# MODO A DISTANCIA (ARCO ORGÁNICO)
		# ======================================================================
		modo_combate_actual = ModoCombate.DISTANCIA_BALLESTA
		reproducir_animacion_disparo_ballesta()

		contador_ataques_distancia += 1
		# Pasiva 1: Cada 3er ataque a distancia hace retroceder e inmoviliza/aturde al objetivo por 1.0s.
		# El ataque a distancia NUNCA envenena (el veneno es exclusivo del ataque cuerpo a cuerpo con daga).
		var tiene_pasiva_combate_distancia: bool = _tiene_mejora("pasiva_1")
		var es_tercer_disparo: bool = (contador_ataques_distancia % 3 == 0) and tiene_pasiva_combate_distancia

		# Disparo del proyectil orgánico: nunca lleva veneno
		var veneno_en_proyectil: bool = false
		_disparar_proyectil_hacia(objetivo, poder_ataque, es_tercer_disparo, veneno_en_proyectil)
	else:
		# Fuera de rango de combate
		modo_combate_actual = ModoCombate.REPOSO
		return false

	ataque_ejecutado.emit(poder_ataque, global_position)
	temporizador_ataque = tiempo_entre_ataques
	listo_para_atacar = false
	return true


## Obtiene la posición global precisa de spawn del proyectil según el modo y estado
func _obtener_posicion_disparo() -> Vector2:
	var mirar_izq: bool = (visual != null and visual.scale.x < 0.0)
	var signo_x: float = -1.0 if mirar_izq else 1.0

	if desatada_activa:
		# En modo Desatada, el arco con energía roja se ubica más elevado y adelantado:
		# En coordenadas locales: X = 25.0 * signo_x, Y = -23.0
		return global_position + Vector2(25.0 * signo_x, -23.0)
	else:
		if punto_disparo != null:
			return punto_disparo.global_position
		return global_position + Vector2(25.0 * signo_x, -23.0)


## Instancia y dispara un proyectil hacia el objetivo
func _disparar_proyectil_hacia(objetivo: Node2D, dano: float, es_tercero: bool, con_veneno: bool) -> void:
	if ESCENA_PROYECTIL == null:
		return

	var instancia_saeta = ESCENA_PROYECTIL.instantiate() as Area2D
	if instancia_saeta == null:
		return

	# Buscar ContenedorProyectiles en la escena para asignación limpia con z-index adecuado
	var arbol = get_tree()
	var contenedor_proyectiles = null
	if arbol != null and arbol.current_scene != null:
		contenedor_proyectiles = arbol.current_scene.get_node_or_null("ContenedorProyectiles")

	if contenedor_proyectiles != null:
		contenedor_proyectiles.add_child(instancia_saeta)
	else:
		var contenedor = get_parent()
		if contenedor != null:
			contenedor.add_child(instancia_saeta)
		elif arbol != null and arbol.current_scene != null:
			arbol.current_scene.add_child(instancia_saeta)

	var spawn_pos: Vector2 = _obtener_posicion_disparo()
	var centro_objetivo: Vector2 = objetivo.global_position
	if objetivo.has_node("ColisionVortice"):
		centro_objetivo = objetivo.get_node("ColisionVortice").global_position
	elif objetivo.has_node("ColisionFisicaTentaculo"):
		centro_objetivo = objetivo.get_node("ColisionFisicaTentaculo").global_position
	elif objetivo.has_node("ColisionFisicaGarra"):
		centro_objetivo = objetivo.get_node("ColisionFisicaGarra").global_position
	elif objetivo.has_node("ColisionCircular"):
		centro_objetivo = objetivo.get_node("ColisionCircular").global_position
	elif objetivo.has_node("CollisionShape2D"):
		centro_objetivo = objetivo.get_node("CollisionShape2D").global_position
	elif not (objetivo is Area2D):
		centro_objetivo += Vector2(0.0, -14.0)

	var dir_disparo: Vector2 = spawn_pos.direction_to(centro_objetivo)

	if instancia_saeta.has_method("disparar"):
		instancia_saeta.disparar(spawn_pos, dir_disparo, dano, es_tercero, con_veneno, desatada_activa, self, objetivo)
	else:
		instancia_saeta.global_position = spawn_pos
		instancia_saeta.direccion_vuelo = dir_disparo
		instancia_saeta.rotation = dir_disparo.angle()

	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_lyra_arco"):
		GestorGlobal.reproducir_sfx_lyra_arco()


# ==============================================================================
# HABILIDAD ACTIVA Y SUB-HABILIDAD "RÁFAGA DE FLECHAS" (MODO DESATADA)
# ==============================================================================

## Sobrescritura de activar_habilidad():
## Activación primaria: entrar al estado Desatada (cooldown de 9s se inicia al expirar).
func activar_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or vida_actual <= 0.0:
		return false

	if desatada_activa or not habilidad_lista:
		return false

	habilidad_lista = false
	ejecutar_habilidad_desatada()
	tiempo_recarga_actual = 0.0
	habilidad_activada.emit("Desatada", duracion_desatada)
	return true


## Activación de la segunda habilidad activable e independiente: Ráfaga de Flechas
func activar_segunda_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or vida_actual <= 0.0:
		return false

	# Requiere tener desbloqueada la segunda activable (3 pts):
	if not _tiene_mejora("segunda_activable"):
		print("[Lyra] La segunda activable (Ráfaga de Flechas) no está desbloqueada aún.")
		return false

	# Si está en cooldown o ya ejecutando, no hace nada
	if ejecutando_rafaga or cooldown_rafaga_restante > 0.0:
		return false

	# Regla estricta: No se activa la ráfaga si Lyra está caminando
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()
	if not esta_totalmente_inmovil:
		print("[Lyra] No puede lanzar ráfaga mientras camina.")
		return false

	# Regla estricta: Requiere tener un enemigo objetivo válido vivo dentro del alcance de combate
	actualizar_enemigo_en_rango()
	if enemigo_objetivo == null or not is_instance_valid(enemigo_objetivo) or enemigo_objetivo.is_queued_for_deletion():
		print("[Lyra] Ráfaga no activada: no hay ningún enemigo en rango.")
		return false

	var dist: float = enemigo_objetivo.obtener_distancia_a_punto(global_position) if enemigo_objetivo.has_method("obtener_distancia_a_punto") else global_position.distance_to(enemigo_objetivo.global_position)
	var es_jefe: bool = ("es_extremidad_jefe" in enemigo_objetivo and enemigo_objetivo.es_extremidad_jefe)
	var en_isla_rafaga: bool = (has_method("esta_sobre_isla_flotante") and call("esta_sobre_isla_flotante") != "")
	var rango_max_rafaga: float = maxf(alcance_distancia, 450.0) if (en_isla_rafaga and es_jefe) else alcance_distancia
	if dist > rango_max_rafaga:
		print("[Lyra] Ráfaga no activada: enemigo fuera del alcance de distancia.")
		return false

	iniciar_rafaga_flechas()
	segunda_habilidad_activada.emit("Ráfaga de Flechas", COOLDOWN_RAFAGA)
	return true


## Inicia la sucesión rápida de flechas direccionadas
func iniciar_rafaga_flechas() -> void:
	ejecutando_rafaga = true
	cooldown_rafaga_restante = COOLDOWN_RAFAGA
	flechas_restantes_rafaga = TOTAL_FLECHAS_RAFAGA
	temporizador_rafaga = 0.0 # Dispara la primera inmediatamente
	var anim_ataque: String = "desatada_attack_ranged" if desatada_activa else "attack_ranged"
	_cambiar_estado_sprite(anim_ataque)
	if animation_player != null:
		# Sincronizamos la velocidad de animación a la ráfaga (más rápida)
		animation_player.speed_scale = 1.8
	print("[Lyra] ¡Iniciando RÁFAGA DE FLECHAS! (Cooldown: ", COOLDOWN_RAFAGA, "s)")


## Procesa los disparos secuenciales de la ráfaga
func _procesar_rafaga_flechas(delta: float) -> void:
	temporizador_rafaga -= delta
	if temporizador_rafaga <= 0.0 and flechas_restantes_rafaga > 0:
		temporizador_rafaga = INTERVALO_FLECHA_RAFAGA
		flechas_restantes_rafaga -= 1

		# Buscar objetivo en rango o apuntar de frente
		var objetivo_blanco: Node2D = enemigo_objetivo if (enemigo_objetivo != null and is_instance_valid(enemigo_objetivo)) else null
		if objetivo_blanco == null:
			# Escaneo rápido si el anterior murió durante la ráfaga
			actualizar_enemigo_en_rango()
			objetivo_blanco = enemigo_objetivo

		if objetivo_blanco != null and is_instance_valid(objetivo_blanco):
			var dir_x: float = objetivo_blanco.global_position.x - global_position.x
			if abs(dir_x) > 0.1:
				orientar_personaje(dir_x < 0.0)
			# Las flechas a distancia nunca aplican veneno
			_disparar_proyectil_hacia(objetivo_blanco, poder_ataque * 0.85, (flechas_restantes_rafaga == 0), false)
		else:
			# Si durante la ráfaga el enemigo murió y no hay otro en rango, cancelamos la ráfaga
			flechas_restantes_rafaga = 0

		if flechas_restantes_rafaga <= 0:
			ejecutando_rafaga = false
			if animation_player != null:
				animation_player.speed_scale = 1.0
			# Forzamos transición inmediata para evitar quedar congelada en frame terminal
			estado_actual_anim = ""
			if desatada_activa:
				if esta_moviendose or not velocity.is_zero_approx():
					_cambiar_estado_sprite("desatada_run")
				else:
					_cambiar_estado_sprite("desatada_idle")
			else:
				if esta_moviendose or not velocity.is_zero_approx():
					_cambiar_estado_sprite("walk")
				else:
					_cambiar_estado_sprite("idle")
			if sprite != null:
				sprite.visible = true
				sprite.modulate.a = 1.0


## Disparo balístico al frente si no hay objetivo seleccionado
func _disparar_proyectil_ciego(dano: float, es_tercero: bool, con_veneno: bool) -> void:
	if ESCENA_PROYECTIL == null:
		return
	var instancia_saeta = ESCENA_PROYECTIL.instantiate() as Area2D
	if instancia_saeta == null:
		return

	var arbol = get_tree()
	var contenedor_proyectiles = null
	if arbol != null and arbol.current_scene != null:
		contenedor_proyectiles = arbol.current_scene.get_node_or_null("ContenedorProyectiles")

	if contenedor_proyectiles != null:
		contenedor_proyectiles.add_child(instancia_saeta)
	else:
		var contenedor = get_parent()
		if contenedor != null:
			contenedor.add_child(instancia_saeta)
		elif arbol != null and arbol.current_scene != null:
			arbol.current_scene.add_child(instancia_saeta)

	var spawn_pos: Vector2 = _obtener_posicion_disparo()
	var dir_disparo: Vector2 = Vector2(-1.0 if (visual != null and visual.scale.x < 0.0) else 1.0, 0.0)

	if instancia_saeta.has_method("disparar"):
		instancia_saeta.disparar(spawn_pos, dir_disparo, dano, es_tercero, con_veneno, desatada_activa, self)

	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_lyra_arco"):
		GestorGlobal.reproducir_sfx_lyra_arco()


## Activación primaria de Desatada
func ejecutar_habilidad_desatada() -> void:
	super.ejecutar_habilidad_desatada()
	# Coloración limpia (el aura y shader acompañan la silueta)
	modulate = Color.WHITE
	if esta_moviendose:
		_cambiar_estado_sprite("desatada_run")
	else:
		_cambiar_estado_sprite("desatada_idle")

	# Perk Mayor Mundo 3: Sobrecarga Final (Crítico y velocidad a todo el escuadrón)
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("reproducir_sfx_lyra_desatada"):
		gestor.reproducir_sfx_lyra_desatada()
	if gestor != null and gestor.has_method("tiene_mejora_perk") and gestor.tiene_mejora_perk("sobrecarga_final"):
		var heroes = get_tree().get_nodes_in_group("heroes")
		for h in heroes:
			if h != null and is_instance_valid(h) and h.has_method("activar_sobrecarga_final"):
				h.activar_sobrecarga_final(duracion_desatada, 0.35, 0.30)


## Desactivación de Desatada: inicia el enfriamiento de la habilidad completa
func desactivar_desatada() -> void:
	super.desactivar_desatada()
	ejecutando_rafaga = false
	if animation_player != null:
		animation_player.speed_scale = 1.0
	tiempo_recarga_actual = tiempo_recarga_habilidad
	habilidad_lista = false

	# Desactivar Sobrecarga Final en el escuadrón
	var heroes = get_tree().get_nodes_in_group("heroes")
	for h in heroes:
		if h != null and is_instance_valid(h) and h.has_method("desactivar_sobrecarga_final"):
			h.desactivar_sobrecarga_final()

	if esta_moviendose:
		_cambiar_estado_sprite("walk")
	else:
		_cambiar_estado_sprite("idle")


# ==============================================================================
# GESTIÓN DE ANIMACIONES Y SPRITESHEETS
# ==============================================================================

## Sobrescribe la reproducción de reposo (Idle)
func reproducir_idle() -> void:
	if animation_player == null or ejecutando_rafaga:
		return
	var anim_idle: String = "desatada_idle" if desatada_activa else "idle"
	var anim_actual: String = animation_player.current_animation
	var ataques_activos: Array = ["desatada_attack_ranged", "desatada_attack_melee", "attack_ranged", "attack_melee"]
	if animation_player.is_playing() and (anim_actual in ataques_activos):
		return
	if anim_actual != anim_idle:
		_cambiar_estado_sprite(anim_idle)


## Sobrescribe la reproducción de caminata (Walk)
func reproducir_caminata() -> void:
	if animation_player == null:
		return
	var anim_walk: String = "desatada_run" if desatada_activa else "walk"
	var anim_actual: String = animation_player.current_animation
	if anim_actual != anim_walk:
		_cambiar_estado_sprite(anim_walk)


## Sobrescribe la animación de disparo a distancia
func reproducir_animacion_disparo_ballesta() -> void:
	var anim_ataque: String = "desatada_attack_ranged" if desatada_activa else "attack_ranged"
	_cambiar_estado_sprite(anim_ataque)


## Sobrescribe la animación de ataque cuerpo a cuerpo
func reproducir_animacion_ataque_daga() -> void:
	var anim_ataque: String = "desatada_attack_melee" if desatada_activa else "attack_melee"
	_cambiar_estado_sprite(anim_ataque)


## Cambia la hoja de sprites, ajusta hframes, offsets y arranca la animación
func _cambiar_estado_sprite(nuevo_estado: String) -> void:
	if estado_actual_anim == nuevo_estado and animation_player != null and animation_player.is_playing():
		return

	estado_actual_anim = nuevo_estado

	if sprite != null and TEXTURAS.has(nuevo_estado):
		var datos = TEXTURAS[nuevo_estado]
		if texturas_cargadas.has(nuevo_estado):
			sprite.texture = texturas_cargadas[nuevo_estado]
		else:
			sprite.texture = load(datos["ruta"])
		sprite.hframes = datos["hframes"]
		sprite.vframes = 1
		sprite.frame = 0

		# Ajuste de offset y escala interna del Sprite2D:
		# Las hojas originales de ataque base (arco y daga) tienen una escala nativa menor (~28px)
		# comparada con idle/walk (44px). Aplicamos una compensación de escala (1.5x) en el Sprite2D
		# para igualar su proporción anatómica exacta con idle y walk.
		if nuevo_estado in ["attack_ranged", "attack_melee"]:
			sprite.scale = Vector2(1.5, 1.5)
			if nuevo_estado == "attack_ranged":
				sprite.offset = Vector2(0, -18)
			else:
				sprite.offset = Vector2(0, -16)
		else:
			# Para animaciones desatadas:
			# desatada_attack_melee tiene una postura agachada de ataque donde el personaje se dibuja ~10% más compacto (38px vs 42px).
			# Aplicamos una ligera escala compensatoria de 1.1x para que coincida en tamaño visual exacto con idle, walk y arco.
			if nuevo_estado == "desatada_attack_melee":
				sprite.scale = Vector2(1.1, 1.1)
				sprite.offset = Vector2(-4, -23)
			else:
				sprite.scale = Vector2(1.0, 1.0)
				if nuevo_estado == "desatada_attack_ranged":
					sprite.offset = Vector2(-8, -26)
				else:
					sprite.offset = Vector2(0, -17)

	if animation_player != null and animation_player.has_animation(nuevo_estado):
		animation_player.play(nuevo_estado)


## Fin de animación no cíclica: volver a reposo o caminata
func _al_terminar_animacion(nombre_anim: StringName) -> void:
	if nombre_anim in [&"attack_ranged", &"attack_melee", &"desatada_attack_ranged", &"desatada_attack_melee"]:
		if ejecutando_rafaga:
			# Durante la ráfaga de flechas, si la animación termina antes de agotar los proyectiles,
			# reiniciamos el clip de ataque para mantener la fluidez visual
			var anim_rafaga: String = "desatada_attack_ranged" if desatada_activa else "attack_ranged"
			if animation_player != null and animation_player.has_animation(anim_rafaga):
				animation_player.play(anim_rafaga)
			return
		if esta_moviendose or not velocity.is_zero_approx():
			modo_combate_actual = ModoCombate.REPOSO
			reproducir_caminata()
		else:
			var sigue_con_blanco: bool = (enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion())
			if not sigue_con_blanco:
				modo_combate_actual = ModoCombate.REPOSO
			reproducir_idle()


## Sobrescritura de orientación horizontal con escala aumentada 1.5x
func orientar_personaje(mirar_izquierda: bool) -> void:
	var signo: float = -1.5 if mirar_izquierda else 1.5
	if visual != null:
		visual.scale.x = signo
		visual.scale.y = 1.5
	if punto_disparo != null:
		punto_disparo.position.x = absf(punto_disparo.position.x) * (1.0 if not mirar_izquierda else -1.0)


## Precarga de texturas
func _precargar_texturas() -> void:
	for nombre in TEXTURAS:
		var ruta: String = TEXTURAS[nombre]["ruta"]
		if ResourceLoader.exists(ruta):
			texturas_cargadas[nombre] = load(ruta)


## Prepara el shader de aura bioluminiscente para Lyra Desatada
func _inicializar_shader_aura() -> void:
	if SHADER_AURA_ORGANICA != null:
		material_aura = ShaderMaterial.new()
		material_aura.shader = SHADER_AURA_ORGANICA
		material_aura.set_shader_parameter("color_flama_centro", Color(0.12, 0.55, 1.15, 0.85))
		material_aura.set_shader_parameter("color_flama_borde", Color(0.02, 0.18, 0.65, 0.0))
		material_aura.set_shader_parameter("multiplicador_brillo", 1.35)
		material_aura.set_shader_parameter("velocidad_ascenso", 3.2)
		material_aura.set_shader_parameter("velocidad_turbulencia", 3.8)
		material_aura.set_shader_parameter("escala_ruido", 14.0)
		material_aura.set_shader_parameter("distancia_desborde", 6.0)


## Asigna o retira el ShaderMaterial del Sprite2D según si Lyra está desatada
func _actualizar_aura_material() -> void:
	var debe_tener_aura: bool = desatada_activa and estado_actual_anim.begins_with("desatada_")

	# Las partículas azules quedan desactivadas para mantener limpia la animación
	if aura_desatada != null:
		if aura_desatada.visible or aura_desatada.emitting:
			aura_desatada.emitting = false
			aura_desatada.visible = false

	if sprite == null:
		return

	# Qué hace: Prioriza el brillo morado en el contorno mientras Sobrecarga Final esté activa.
	# Para qué sirve: Mostrar el contorno morado también en Lyra Desatada en lugar de sobreescribirlo.
	# Cómo funciona: Si sobrecarga_final_activa es true y el material actual no es _material_contorno_sobrecarga,
	#                 reaplica _aplicar_contorno_sobrecarga_final().
	if sobrecarga_final_activa:
		if sprite.material != _material_contorno_sobrecarga or _material_contorno_sobrecarga == null:
			_aplicar_contorno_sobrecarga_final()
		return

	if debe_tener_aura:
		if sprite.material != material_aura:
			sprite.material = material_aura
		# Si Lyra está invisible, atenuar el aura a una presencia sutil y etérea
		if material_aura != null:
			material_aura.set_shader_parameter("multiplicador_brillo", 0.5 if esta_invisible else 1.35)
	else:
		if sprite.material != null:
			sprite.material = null


## Consulta al GestorGlobal si Lyra tiene una habilidad o pasiva desbloqueada
func _tiene_mejora(clave: String) -> bool:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor == null:
		return true # Respaldo si no hay gestor cargado
	var datos: Dictionary = gestor.asegurar_datos_progreso_heroe("lyra")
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


## Sobrescritura de ordenar_movimiento_a para soportar teletransportación en modo Desatada
func ordenar_movimiento_a(nuevo_destino: Vector2) -> void:
	if teletransportando:
		return

	# Si la sub-habilidad de ráfaga estaba en curso, se cancela por orden de marcha
	if ejecutando_rafaga:
		ejecutando_rafaga = false
		if animation_player != null:
			animation_player.speed_scale = 1.0

	var distancia_a_destino: float = global_position.distance_to(nuevo_destino)
	var tiene_mejora_teleport: bool = _tiene_mejora("mejora_activable")

	# Condición: Solo se teletransporta si está en estado Desatada, tiene la mejora comprada (3 pts)
	# y la distancia supera su rango de ataque a distancia (> alcance_distancia = 200px):
	if desatada_activa and tiene_mejora_teleport and distancia_a_destino > alcance_distancia:
		_ejecutar_teletransportacion_desatada(nuevo_destino)
	else:
		super.ordenar_movimiento_a(nuevo_destino)


## Realiza la teletransportación con ilusión de "Efecto Espejismo / Ghost Dash" (after-images residuales de velocidad y viento)
func _ejecutar_teletransportacion_desatada(destino_final: Vector2) -> void:
	teletransportando = true
	esta_moviendose = false
	velocity = Vector2.ZERO

	var origen: Vector2 = global_position
	var trayecto: Vector2 = destino_final - origen
	var distancia: float = trayecto.length()
	var direccion_norm: Vector2 = trayecto.normalized() if distancia > 0.001 else Vector2.RIGHT

	# Orientar el sprite hacia la dirección del salto hipersónico
	if visual != null and abs(direccion_norm.x) > 0.1:
		visual.scale.x = -1.5 if direccion_norm.x < 0.0 else 1.5

	# Número de sombras / espejismos escalonados según la distancia recorrida
	var num_sombras: int = clampi(int(distancia / 45.0), 3, 6)

	# 1. Generar ráfaga de espejismos residuales (After-Images) a lo largo del trayecto
	var parent_escena: Node = get_parent()
	if parent_escena != null and sprite != null and sprite.texture != null:
		for i in range(num_sombras + 1):
			var t: float = float(i) / float(num_sombras)
			var pos_sombra: Vector2 = origen.lerp(destino_final, t)
			_crear_espejismo_residual(pos_sombra, t, direccion_norm)

	# 2. Desplazamiento ultra-rápido de Lyra (Ghost Dash de 0.08 segundos)
	var tween_dash = create_tween()
	if visual != null:
		# Estiramiento horizontal aerodinámico para acentuar la ráfaga de viento / velocidad
		var escala_base_x: float = visual.scale.x
		tween_dash.set_parallel(true)
		tween_dash.tween_property(self, "global_position", destino_final, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween_dash.tween_property(visual, "scale", Vector2(escala_base_x * 1.35, 1.15), 0.04)
		tween_dash.tween_property(visual, "modulate", Color(0.4, 0.8, 1.5, 0.6), 0.04)

	await tween_dash.finished

	# Asegurar posición final y sincronizar navegación
	global_position = destino_final
	posicion_objetivo = destino_final
	if agente_navegacion != null:
		agente_navegacion.target_position = destino_final

	# 3. Retorno y recuperación elástica del cuerpo físico al frenar
	var tween_frenada = create_tween()
	if visual != null:
		var escala_final_x: float = -1.5 if (visual.scale.x < 0.0) else 1.5
		tween_frenada.set_parallel(true)
		tween_frenada.tween_property(visual, "scale", Vector2(escala_final_x, 1.5), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween_frenada.tween_property(visual, "modulate", Color.WHITE, 0.09)

	await tween_frenada.finished

	teletransportando = false
	reproducir_idle()
	print("[Lyra] ¡Ghost Dash completado con espejismos residuales a: ", destino_final)


## Crea un sprite de sombra espectral (After-image) con estela de viento etérea
func _crear_espejismo_residual(pos: Vector2, factor_progreso: float, dir_avance: Vector2) -> void:
	if sprite == null or sprite.texture == null:
		return
	var parent_escena: Node = get_parent()
	if parent_escena == null:
		return

	var sombra: Sprite2D = Sprite2D.new()
	sombra.texture = sprite.texture
	sombra.hframes = sprite.hframes
	sombra.vframes = sprite.vframes
	sombra.frame = sprite.frame
	sombra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sombra.global_position = pos + sprite.position
	sombra.scale = visual.scale if visual != null else Vector2(1.5, 1.5)
	sombra.z_index = z_index - 1

	# Color espectral bio-luminiscente: degradado cian-índigo / bruma de viento etérea
	var color_espectral: Color = Color(0.2, 0.8, 1.0, 0.65).lerp(Color(0.8, 0.3, 1.0, 0.5), factor_progreso)
	sombra.modulate = color_espectral

	parent_escena.add_child(sombra)

	# Desvanecimiento escalonado con leve arrastre de viento hacia atrás
	var duracion_desvanecer: float = 0.22 + factor_progreso * 0.08
	var tween_sombra = sombra.create_tween()
	tween_sombra.set_parallel(true)
	# Leve deriva de aire en la dirección opuesta al avance
	tween_sombra.tween_property(sombra, "global_position", sombra.global_position - dir_avance * 6.0, duracion_desvanecer).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween_sombra.tween_property(sombra, "modulate:a", 0.0, duracion_desvanecer).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween_sombra.tween_property(sombra, "scale", sombra.scale * 1.08, duracion_desvanecer)
	tween_sombra.finished.connect(func():
		if is_instance_valid(sombra):
			sombra.queue_free()
	)
