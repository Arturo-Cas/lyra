class_name HeroePhagos
extends "res://scripts/Heroe.gd"

## ==============================================================================
## Phagos.gd (Héroe Tanque Defensor - Integración con Spritesheets 48x48)
## ==============================================================================
## Gestiona:
## 1. Animaciones basadas en Spritesheets pixel art 48x48:
##    - "idle": 14 frames (Phagos assets Idle)
##    - "move": 8 frames (Phagos caminar)
##    - "attack": 6 frames (Phagos ataque / embestida con escudo)
## 2. Regla estricta de combate celular: Phagos sólo ataca cuando está 100% de pie
##    e inmóvil en el lecho vascular (sin orden de marcha activa y con velocidad cero).
## 3. Movimiento táctico gobernado por NavigationAgent2D con selección por interfaz.
## 4. Habilidad Insignia "Escudo Fagocítico" (Tecla [W] o icono en HUD):
##    - Despliega una bio-burbuja translúcida protectora con escala y pulso celular.
##    - Absorbe daño y mitiga ataques para proteger a los aliados y al propio Phagos.
## ==============================================================================

# --- CONSTANTES DE HOJAS DE SPRITES 48x48 ---
const TEXTURAS: Dictionary = {
	"idle": {
		"ruta": "res://Assets/Heroes/Phagos/Secuencias_48x48/Phagos assets Idle/spritesheet.png",
		"hframes": 14
	},
	"move": {
		"ruta": "res://Assets/Heroes/Phagos/Secuencias_48x48/Phagos caminar/spritesheet.png",
		"hframes": 8
	},
	"attack": {
		"ruta": "res://Assets/Heroes/Phagos/Secuencias_48x48/Phagos ataque/spritesheet.png",
		"hframes": 6
	}
}

# --- REFERENCIAS A NODOS ---
@onready var visual: Node2D = get_node_or_null("Visual")
@onready var sprite: Sprite2D = get_node_or_null("Visual/Sprite2D")
@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var escudo_nodo: Node2D = get_node_or_null("Visual/EscudoVisual")
@onready var escudo_sprite: Sprite2D = get_node_or_null("Visual/EscudoVisual/EscudoSprite")
@onready var hitbox_melee: Area2D = get_node_or_null("HitboxMelee")
@onready var sensor_enemigos: Area2D = get_node_or_null("SensorEnemigos")

# --- VARIABLES DE ESTADO Y CONTROL INTERNO ---
var texturas_cargadas: Dictionary = {}
var estado_actual_anim: String = ""
var atacando: bool = false
var _tween_escudo: Tween = null
var _arcos_enlace_activos: Array[Dictionary] = []
var _tiempo_anim_enlace: float = 0.0
var dano_aplicado_en_este_ataque: bool = false

# --- PASIVA 1: REGENERACIÓN POR BLOQUEOS EXITOSOS ---
var bloqueos_exitosos_acumulados: int = 0
const CANTIDAD_CURACION_POR_BLOQUEOS: float = 8.0 # Salud restaurada por cada bloqueo exitoso con escudo o defensa

# --- PASIVA 2: CONTRAATAQUE ENZIMÁTICO ---
const PORCENTAJE_REFLEJO_ACIDO: float = 0.35 # Devuelve el 35% del daño recibido
const FACTOR_RALENTIZACION_ACIDA: float = 0.65 # Reduce velocidad un 35% (velocidad al 65%)

# --- MEJORA DE HABILIDAD: REPULSIÓN PERIÓDICA CON ESCUDO ACTIVO ---
var temporizador_repulsion_periodica: float = 0.0
const INTERVALO_REPULSION_ESCUDO: float = 1.6 # Pulso de repulsión cada 1.6s

# --- SEGUNDA ACTIVABLE: PROVOCACIÓN CELULAR / TAUNT GLOBAL ---
var cooldown_provocacion_restante: float = 0.0
const COOLDOWN_PROVOCACION: float = 6.0
const RADIO_PROVOCACION: float = 9999.0 # Efecto global: atrae a todos los patógenos en el mapa sin importar la distancia

# --- PERKS MAYORES DE HÉROE (MUNDO 2 Y MUNDO 3) ---
# Bastión de Acero Sináptico (Mundo 3): 5 pulsos de choque al activar provocación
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

	# Configuración de nitidez pixel art
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if escudo_sprite != null:
		escudo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		escudo_sprite.modulate = Color(0.3, 0.8, 1.2, 0.0)

	if escudo_nodo != null:
		escudo_nodo.visible = false

	# Desactivamos monitoring en el hitbox de melee para evitar impactos accidentales fuera de tiempo
	if hitbox_melee != null:
		hitbox_melee.monitoring = false

	_precargar_texturas()

	# Escala base 1.5x para el contenedor visual
	if visual != null:
		visual.scale = Vector2(1.5, 1.5)

	if animation_player != null:
		animation_player.animation_finished.connect(_al_terminar_animacion)

	_cambiar_estado_sprite("idle")


func _physics_process(delta: float) -> void:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) or velocity.length_squared() < 4.0

	# Descontar cooldown de la segunda activable (Provocación / Taunt)
	if cooldown_provocacion_restante > 0.0:
		cooldown_provocacion_restante -= delta
		if cooldown_provocacion_restante < 0.0:
			cooldown_provocacion_restante = 0.0

	# Procesar pulsos del Bastión de Acero Sináptico (Perk Mundo 3)
	if pulsos_bastion_restantes > 0:
		temporizador_pulso_bastion -= delta
		if temporizador_pulso_bastion <= 0.0:
			pulsos_bastion_restantes -= 1
			temporizador_pulso_bastion = 1.5
			_emitir_pulso_bastion_sinaptico()

	# Sincronización continua de los rayos eléctricos de Enlace de Escudo hacia los aliados
	if not _arcos_enlace_activos.is_empty():
		if escudo_activo and temporizador_escudo > 0.0 and vida_actual > 0.0:
			_actualizar_arcos_enlace_electricos(delta)
		else:
			_limpiar_arcos_enlace()

	# Sincronización continua de la bio-burbuja del Escudo Fagocítico
	if escudo_activo and temporizador_escudo > 0.0:
		# Mejora de habilidad: repeler enemigos periódicamente mientras el escudo esté activo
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
			var pulso: float = 1.15 + sin(Time.get_ticks_msec() * 0.007) * 0.04
			escudo_nodo.scale = Vector2(pulso, pulso)

			# Modulación base de transparencia con fluctuación rítmica
			var alfa_base: float = 0.35 + sin(Time.get_ticks_msec() * 0.005) * 0.04

			# Parpadeo de advertencia cuando el escudo está a punto de expirar (< 1.2 segundos)
			if temporizador_escudo < 1.2:
				var parpadeo_on: bool = int(Time.get_ticks_msec() * 0.016) % 2 == 0
				escudo_sprite.modulate.a = alfa_base if parpadeo_on else 0.06
			else:
				escudo_sprite.modulate.a = alfa_base
	elif not escudo_activo:
		if escudo_nodo != null and escudo_nodo.visible and (_tween_escudo == null or not _tween_escudo.is_valid()):
			escudo_nodo.visible = false

	if not esta_totalmente_inmovil:
		# PRIORIDAD EXCLUSIVA: LOCOMOCIÓN
		# Si el jugador ordena moverse, la orden cancela inmediatamente el ataque en curso.
		# Se descuenta una breve penalización táctica (0.35s) para que no tarde mucho en volver a atacar.
		if atacando:
			atacando = false
			temporizador_ataque = minf(tiempo_entre_ataques, 0.35)

		listo_para_atacar = false

		if abs(velocity.x) > 0.01:
			orientar_personaje(velocity.x < 0.0)

		reproducir_caminata()
	else:
		# ESTANDO TOTALMENTE INMÓVIL EN EL SUELO:
		if not atacando:
			if enemigo_objetivo != null and is_instance_valid(enemigo_objetivo) and not enemigo_objetivo.is_queued_for_deletion():
				var dir_x: float = enemigo_objetivo.global_position.x - global_position.x
				if abs(dir_x) > 0.1:
					orientar_personaje(dir_x < 0.0)
			reproducir_idle()

	super._physics_process(delta)


## Sobrescritura de la rutina de combate: sólo procesa temporizador y ataca estando inmóvil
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

	# Solo ataca si tiene un enemigo vivo dentro de su alcance cuerpo a cuerpo (o en rango extendido de isla hacia extremidad)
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


## Ejecución de ataque cuerpo a cuerpo (embestida / golpe de escudo)
func ejecutar_ataque_a_objetivo(objetivo: Node2D) -> bool:
	var esta_totalmente_inmovil: bool = (not esta_moviendose) and velocity.is_zero_approx()
	if not esta_totalmente_inmovil or not listo_para_atacar or atacando:
		return false

	if objetivo == null or not is_instance_valid(objetivo) or objetivo.is_queued_for_deletion():
		return false

	# Orientar hacia el enemigo
	var dir_x: float = objetivo.global_position.x - global_position.x
	if abs(dir_x) > 0.1:
		orientar_personaje(dir_x < 0.0)

	atacando = true
	dano_aplicado_en_este_ataque = false
	_cambiar_estado_sprite("attack")

	# El impacto del golpe de escudo ocurre en el ápice de la embestida (0.16s)
	# Si el jugador cancela el movimiento antes del ápice, no se aplica daño gratuito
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

	# Se consume el tiempo de cadencia/enfriamiento del ataque
	temporizador_ataque = tiempo_entre_ataques
	listo_para_atacar = false
	return true


## Orden de movimiento táctico:
## Si Phagos está en mitad de su embestida con escudo y recibe una orden de marcha, se cancela el golpe de inmediato
## y se consume el tiempo de cadencia (temporizador_ataque) para que cuente como acción ejecutada.
func ordenar_movimiento_a(nuevo_destino: Vector2) -> void:
	if atacando:
		atacando = false
		temporizador_ataque = minf(tiempo_entre_ataques, 0.35)
		listo_para_atacar = false

	super.ordenar_movimiento_a(nuevo_destino)


# ==============================================================================
# HABILIDAD ACTIVA: ESCUDO FAGOCÍTICO
# ==============================================================================
func activar_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or vida_actual <= 0.0:
		return false

	if not habilidad_lista:
		return false

	habilidad_lista = false
	ejecutar_habilidad_phagos()
	habilidad_activada.emit("Escudo Fagocítico", duracion_escudo_phagos)
	return true


## Activación de la segunda habilidad activable e independiente: Provocación Celular (Taunt)
func activar_segunda_habilidad() -> bool:
	if acciones_desactivadas or modo_marcha_victoria or vida_actual <= 0.0:
		return false

	# Requiere tener desbloqueada la segunda activable (3 puntos)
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

	# Perk Mayor Mundo 2: Enlace de Escudo Compartido (mitigación a Lyra y Aura)
	if gestor != null and gestor.has_method("tiene_mejora_perk") and gestor.tiene_mejora_perk("enlace_escudo_compartido"):
		_proyectar_enlace_escudo_a_aliados()


## Segunda activable de Phagos: Provoca a todos los enemigos a nivel global para que lo tomen como objetivo
func ejecutar_provocacion_masiva() -> void:
	cooldown_provocacion_restante = COOLDOWN_PROVOCACION
	print("[Phagos] ¡PROVOCACIÓN CELULAR GLOBAL ACTIVADA! Todos los patógenos fijan a Phagos como objetivo.")

	# Perk Mayor Mundo 3: Bastión de Acero Sináptico (5 pulsos de onda de choque que aturden)
	var gestor_perk = get_node_or_null("/root/GestorGlobal")
	if gestor_perk != null and gestor_perk.has_method("reproducir_sfx_phagos_provocacion"):
		gestor_perk.reproducir_sfx_phagos_provocacion()
	if gestor_perk != null and gestor_perk.has_method("tiene_mejora_perk") and gestor_perk.tiene_mejora_perk("bastion_acero_sinaptico"):
		pulsos_bastion_restantes = 5
		temporizador_pulso_bastion = 0.0 # Primer pulso instantáneo
		print("[Phagos] ¡Bastión de Acero Sináptico activado! (5 pulsos de choque preparados)")

	var enemigos: Array[Node] = get_tree().get_nodes_in_group("enemigos")
	var cantidad_atraidos: int = 0
	for enemigo in enemigos:
		if enemigo is CharacterBody2D and is_instance_valid(enemigo) and not enemigo.is_queued_for_deletion():
			# Efecto global sin restricción de distancia
			if "objetivo_actual" in enemigo:
				enemigo.objetivo_actual = self
				cantidad_atraidos += 1
			if enemigo.has_method("forzar_objetivo"):
				enemigo.forzar_objetivo(self)

	# Efecto visual y texto de provocación
	var escena_raiz = get_tree().current_scene
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -38.0), "¡PROVOCACIÓN DEFENSIVA!", Color(1.3, 0.8, 0.2), 12)

	if gestor_perk != null and gestor_perk.has_method("generar_particulas_impacto"):
		gestor_perk.generar_particulas_impacto(global_position + Vector2(0, -18), Color(1.3, 0.95, 0.2, 1.0), 20)


## Proyecta enlace defensivo a los aliados mientras dure el escudo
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

	# Qué hace: Inicia el audio en bucle del enlace de escudo si se enlazó al menos un aliado vivo.
	# Para qué sirve: Acompañar con sonido continuo los rayos eléctricos mientras dure la habilidad.
	# Cómo funciona: Invoca GestorGlobal.iniciar_sfx_phagos_enlace() cuando enlazados > 0.
	if enlazados > 0:
		var gestor = get_node_or_null("/root/GestorGlobal")
		if gestor != null and gestor.has_method("iniciar_sfx_phagos_enlace"):
			gestor.iniciar_sfx_phagos_enlace()


## Qué hace: Crea un arco eléctrico doble (halo + núcleo brillante) vinculado dinámicamente a un aliado.
## Para qué sirve: Seguir en tiempo real a Phagos y al aliado con animación de corriente eléctrica.
## Cómo funciona: Instancia dos Line2D en la escena actual y registra la referencia en _arcos_enlace_activos.
func _crear_arco_electrico_enlace(aliado: Node2D) -> void:
	var escena_raiz = get_tree().current_scene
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


## Qué hace: Actualiza cada frame la geometría y animación eléctrica de los rayos de Enlace de Escudo.
## Para qué sirve: Lograr que los rayos sigan a Phagos y a los héroes en movimiento simulando electricidad viva.
## Cómo funciona: Calcula 11 puntos entre origen y destino con desplazamiento perpendicular sinusoidal + chispa aleatoria.
func _actualizar_arcos_enlace_electricos(delta: float) -> void:
	_tiempo_anim_enlace += delta
	var origen: Vector2 = global_position + Vector2(0.0, -18.0)
	var i: int = _arcos_enlace_activos.size() - 1
	while i >= 0:
		var item: Dictionary = _arcos_enlace_activos[i]
		var aliado: Node2D = item["aliado"]
		var halo: Line2D = item["halo"]
		var nucleo: Line2D = item["nucleo"]
		var vivo: bool = is_instance_valid(aliado) and not aliado.is_queued_for_deletion() and (not ("vida_actual" in aliado) or aliado.vida_actual > 0.0)
		if not vivo or not is_instance_valid(halo) or not is_instance_valid(nucleo):
			if is_instance_valid(halo):
				halo.queue_free()
			if is_instance_valid(nucleo):
				nucleo.queue_free()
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
			var env: float = sin(t * PI) # 0 en extremos, 1 en el centro
			var onda: float = sin(t * 10.0 - _tiempo_anim_enlace * 20.0 + fase) * 6.5 * env
			var chispa: float = randf_range(-3.5, 3.5) * env
			pts_halo.append(base + perp * (onda + chispa * 0.5))
			pts_nucleo.append(base + perp * (onda + chispa))

		halo.points = pts_halo
		nucleo.points = pts_nucleo
		i -= 1


## Qué hace: Libera todos los rayos de Enlace de Escudo activos y detiene su sonido en bucle.
## Para qué sirve: Limpiar el efecto visual y sonoro al expirar el escudo o salir de la escena.
## Cómo funciona: Recorre _arcos_enlace_activos, libera sus Line2D y llama a detener_sfx_phagos_enlace().
func _limpiar_arcos_enlace() -> void:
	for item in _arcos_enlace_activos:
		var halo: Line2D = item.get("halo")
		var nucleo: Line2D = item.get("nucleo")
		if is_instance_valid(halo):
			halo.queue_free()
		if is_instance_valid(nucleo):
			nucleo.queue_free()
	_arcos_enlace_activos.clear()
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("detener_sfx_phagos_enlace"):
		gestor.detener_sfx_phagos_enlace(true)


## Emite un pulso de choque sináptico que aturde y daña a patógenos en área
func _emitir_pulso_bastion_sinaptico() -> void:
	var escena_raiz = get_tree().current_scene
	if escena_raiz == null:
		return

	# Efecto visual: onda expansiva translúcida amarillenta con rayos
	var onda = Line2D.new()
	onda.width = 3.5
	onda.default_color = Color(1.4, 1.2, 0.3, 0.85)
	var pts: PackedVector2Array = PackedVector2Array()
	var segs: int = 24
	for i in range(segs + 1):
		var ang: float = float(i) * TAU / float(segs)
		# Variación en zigzag para sensación de choque eléctrico
		var r_var: float = 16.0 + (3.0 if i % 2 == 0 else -3.0)
		pts.append(Vector2(cos(ang) * r_var, sin(ang) * r_var))
	onda.points = pts
	onda.global_position = global_position + Vector2(0, -16)
	escena_raiz.add_child(onda)

	var tw = onda.create_tween()
	tw.set_parallel(true)
	tw.tween_property(onda, "scale", Vector2(10.0, 10.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(onda, "modulate:a", 0.0, 0.45)
	tw.finished.connect(onda.queue_free)

	# Impacto a enemigos dentro del radio (200px)
	var enemigos = get_tree().get_nodes_in_group("enemigos")
	for e in enemigos:
		if e is CharacterBody2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			if global_position.distance_to(e.global_position) <= 200.0:
				if e.has_method("aplicar_aturdimiento"):
					e.aplicar_aturdimiento(1.2)
				if e.has_method("recibir_dano"):
					e.recibir_dano(20.0, self)
				
				# Texto flotante de aturdimiento
				var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
				if script_num != null and script_num.has_method("crear_texto"):
					script_num.crear_texto(escena_raiz, e.global_position + Vector2(0.0, -26.0), "¡ATURDIDO!", Color(1.4, 1.2, 0.2), 11)


## Rechaza / empuja a los enemigos cercanos al activar el Escudo Fagocítico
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

	var escena_raiz = get_tree().current_scene
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -32.0), "¡RECHAZO FAGOCÍTICO!", Color(0.3, 0.9, 1.4), 12)


## Sobrescritura de recibir_dano para implementar Pasiva 1 (Regeneración pasiva sin necesidad de escudo) y Pasiva 2 (Reflejo solo con escudo)
func recibir_dano(cantidad: float, fuente_dano = null) -> void:
	var vida_previa: float = vida_actual
	var estaba_escudo_activo: bool = escudo_activo

	# Procesamiento de mitigación base de Heroe.gd
	super.recibir_dano(cantidad, fuente_dano)

	# Si Phagos sigue con vida tras recibir el impacto:
	if vida_actual > 0.0:
		# Pasiva 1: Probabilidad de curarse siempre activa (probabilidad moderada 22%, sin necesidad de escudo)
		if _tiene_mejora("pasiva_1"):
			if randf() < 0.22:
				curar_vida(CANTIDAD_CURACION_POR_BLOQUEOS)
				print("[Phagos] ¡Pasiva 1 activada! Regeneración celular autónoma: +%.1f HP" % CANTIDAD_CURACION_POR_BLOQUEOS)

		# Pasiva 2: Reflejar daño SOLO cuando su escudo esté activo (desbloqueable por 2 pts)
		if _tiene_mejora("pasiva_2") and estaba_escudo_activo:
			if ultimo_atacante != null and is_instance_valid(ultimo_atacante) and not ultimo_atacante.is_queued_for_deletion():
				var dist: float = global_position.distance_to(ultimo_atacante.global_position)
				if dist <= 75.0:
					var dano_recibido_real: float = max(1.0, vida_previa - vida_actual)
					var dano_onda_acida: float = max(2.0, dano_recibido_real * PORCENTAJE_REFLEJO_ACIDO)

					if ultimo_atacante.has_method("recibir_dano"):
						ultimo_atacante.recibir_dano(dano_onda_acida, self)

					if is_instance_valid(ultimo_atacante) and not ultimo_atacante.is_queued_for_deletion():
						if ultimo_atacante.has_method("aplicar_ralentizacion"):
							ultimo_atacante.aplicar_ralentizacion(FACTOR_RALENTIZACION_ACIDA, 2.0)

					_generar_onda_choque_acida(ultimo_atacante.global_position)


func _generar_onda_choque_acida(pos_atacante: Vector2) -> void:
	var escena_raiz = get_tree().current_scene
	if escena_raiz != null:
		var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
		if script_num != null and script_num.has_method("crear_texto"):
			script_num.crear_texto(escena_raiz, global_position + Vector2(0.0, -26.0), "¡ONDA ÁCIDA!", Color(1.2, 1.4, 0.2), 11)

	# Breve destello verdoso ácido en el sprite de Phagos
	if sprite != null:
		var tween_destello = create_tween()
		tween_destello.tween_property(sprite, "modulate", Color(0.8, 1.5, 0.4, 1.0), 0.08)
		tween_destello.tween_property(sprite, "modulate", Color.WHITE, 0.18)


func _desplegar_efecto_visual_escudo() -> void:
	if escudo_nodo == null or escudo_sprite == null:
		return

	if _tween_escudo and _tween_escudo.is_valid():
		_tween_escudo.kill()

	escudo_nodo.visible = true
	escudo_nodo.scale = Vector2(0.7, 0.7)
	escudo_sprite.modulate = Color(0.2, 0.75, 1.3, 0.0)

	_tween_escudo = create_tween()
	_tween_escudo.set_parallel(true)
	_tween_escudo.tween_property(escudo_nodo, "scale", Vector2(1.22, 1.22), 0.22)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_escudo.tween_property(escudo_sprite, "modulate", Color(0.25, 0.8, 1.25, 0.45), 0.2)
	_tween_escudo.chain().tween_property(escudo_nodo, "scale", Vector2(1.15, 1.15), 0.18)
	_tween_escudo.parallel().tween_property(escudo_sprite, "modulate:a", 0.35, 0.18)


func desactivar_escudo() -> void:
	escudo_activo = false
	_limpiar_arcos_enlace()
	if escudo_nodo and escudo_sprite:
		if _tween_escudo and _tween_escudo.is_valid():
			_tween_escudo.kill()
		_tween_escudo = create_tween()
		_tween_escudo.set_parallel(true)
		_tween_escudo.tween_property(escudo_nodo, "scale", Vector2(1.35, 1.35), 0.2)
		_tween_escudo.tween_property(escudo_sprite, "modulate:a", 0.0, 0.2)
		_tween_escudo.chain().tween_callback(func():
			if escudo_nodo:
				escudo_nodo.visible = false
		)


# ==============================================================================
# GESTIÓN DE ANIMACIONES Y SPRITESHEETS
# ==============================================================================
func reproducir_idle() -> void:
	if animation_player == null or atacando:
		return
	if animation_player.current_animation != "idle":
		_cambiar_estado_sprite("idle")


func reproducir_caminata() -> void:
	if animation_player == null:
		return
	if animation_player.current_animation != "move":
		_cambiar_estado_sprite("move")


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
		sprite.offset = Vector2(0, -18)
		sprite.frame = 0

	if animation_player != null and animation_player.has_animation(nuevo_estado):
		animation_player.play(nuevo_estado)


func _al_terminar_animacion(nombre_anim: StringName) -> void:
	if nombre_anim == &"attack":
		atacando = false
		if esta_moviendose or not velocity.is_zero_approx():
			reproducir_caminata()
		else:
			reproducir_idle()


func orientar_personaje(mirar_izquierda: bool) -> void:
	var signo: float = -1.5 if mirar_izquierda else 1.5
	if visual != null:
		visual.scale.x = signo
		visual.scale.y = 1.5
	if hitbox_melee != null:
		hitbox_melee.position.x = absf(hitbox_melee.position.x) * (1.0 if not mirar_izquierda else -1.0)


func _precargar_texturas() -> void:
	for nombre in TEXTURAS:
		var ruta: String = TEXTURAS[nombre]["ruta"]
		if ResourceLoader.exists(ruta):
			texturas_cargadas[nombre] = load(ruta)


## Consulta al GestorGlobal si Phagos tiene una habilidad o pasiva desbloqueada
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
