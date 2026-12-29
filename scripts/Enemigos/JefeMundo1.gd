# ==============================================================================
# SCRIPT DEL JEFE DEL MUNDO 1: JefeMundo1.gd
# ==============================================================================
# Controla el comportamiento cinemático y las fases tácticas del Primer Jefe del Mundo 1:
# 1. Entrada Cinemática desde el Fondo del Hoyo:
#    - Spawnea en el centro del hoyo (576, 200), pequeño y translúcido.
#    - Va creciendo y aumentando su opacidad mientras desciende flotando hacia el lecho arterial.
# 2. Efecto de Flotación Continua y Sombra Dinámica:
#    - Flota suavemente arriba y abajo mediante una función senoidal.
#    - La sombra en el suelo se contrae y expande en sentido inverso a la altura.
# 3. Fases por Vida:
#    - <= 75% HP: Vuela a refugiarse arriba en el hoyo (fuera del lecho transitable).
#      Lanza de 5 a 7 ataques a distancia continuos mientras aparecen enemigos básicos (4 tentáculos y 1 trombo).
#    - <= 50% HP: Vuelve a subir al hoyo y repite el bombardeo (5 a 7 ataques) e invocación.
#    - <= 25% HP: Se detiene brevemente, tiembla violentamente con animación de ataque,
#      y realiza 4 embestidas brutales en línea recta pasando de largo hasta los límites del mapa.
#      En cada embestida inflige daño en área a todos los héroes que toque en su trayectoria.
#      Entre cada embestida invoca oleadas de enemigos básicos (posibilidad de 1 trombo aleatorio).
# ==============================================================================
extends "res://scripts/Enemigo.gd"

# --- FASES DEL JEFE ---
enum EstadoJefe {
	ENTRANDO_HOYO,
	COMBATE_NORMAL,
	BOMBARDEO_HOYO,
	PREPARANDO_EMBESTIDA,
	EMBESTIENDO,
	DERROTADO
}

var estado_actual: EstadoJefe = EstadoJefe.ENTRANDO_HOYO

# --- CONFIGURACIONES DEL JEFE ---
@export_group("Configuración de Jefe")
@export var titulo_jefe: String = "Megacariocito Aberrante"
@export var intervalo_ataque_distancia: float = 5.5
@export var intervalo_recarga_embestidas: float = 14.0
@export var escena_proyectil_espinas: PackedScene = preload("res://escenas/Efectos/ProyectilCumuloEspinas.tscn")
@export var escena_tentaculos: PackedScene = preload("res://escenas/Enemigos/EnemigoTentaculos.tscn")
@export var escena_trombo: PackedScene = preload("res://escenas/Enemigos/TromboVastago.tscn")

# Coordenada del hoyo en el fondo superior (configurables según el nivel o jefe invocador)
var POSICION_HOYO: Vector2 = Vector2(576.0, 195.0)
var POSICION_SUELO_COMBATE: Vector2 = Vector2(576.0, 420.0)
var omitir_cinematica_inicial_hoyo: bool = false

# Control de Fases de vida
var fase_75_activada: bool = false
var fase_50_activada: bool = false
var fase_25_activada: bool = false

# Ataques a distancia durante bombardeo en el hoyo
var ataques_bombardeo_restantes: int = 0
var temporizador_cadencia_bombardeo: float = 0.0

# Embestidas extremas (Fase 25%)
var embestidas_restantes: int = 0
var vector_direccion_embestida: Vector2 = Vector2.ZERO
var velocidad_embestida_actual: float = 780.0
var temporizador_vibracion_embestida: float = 0.0
var heroes_golpeados_embestida: Array[Node] = []
var tiempo_embestida_transcurrido: float = 0.0
var temporizador_recarga_embestidas: float = 0.0
var _tween_hoyo: Tween = null
var _collision_mask_original: int = 0
var _mask_guardada: bool = false

# Flotación
var tiempo_flotacion: float = 0.0
var desfase_flotacion_y: float = 0.0

# Banderas de combate
var ejecutando_ataque: bool = false
var es_ataque_distancia_activo: bool = false
var temporizador_ataque_distancia: float = 4.0

# Nodos hijos
@onready var reproductor_animacion: AnimationPlayer = $AnimationPlayer
@onready var sprite_jefe: Sprite2D = $SpriteEnemigo
@onready var sombra_suelo: Sprite2D = $SombraSuelo
@onready var area_embestida: Area2D = $AreaDanoEmbestida

var balance_nivel_5_activo: bool = false


# Qué hace: Aplica el ajuste de daño reservado al encuentro del Nivel 5 de Historia.
# Para qué sirve: Facilita el cierre del Mundo 1 sin cambiar las apariciones del jefe en otros modos o niveles.
# Cómo funciona: NivelBatalla llama este método únicamente cuando numero_nivel_actual es 5.
func aplicar_balance_nivel_5() -> void:
	balance_nivel_5_activo = true
	poder_ataque = 27.0


func _ready() -> void:
	nombre_enemigo = titulo_jefe
	es_jefe = true
	vida_maxima = 1200.0
	vida_actual = vida_maxima
	poder_ataque = 32.0
	velocidad_movimiento = 60.0
	experiencia_al_morir = 250
	alcance_ataque = 70.0
	
	super._ready()
	
	# Desactivamos temporalmente colisiones de embestida
	if area_embestida != null:
		area_embestida.monitoring = false
	
	if reproductor_animacion != null:
		reproductor_animacion.animation_finished.connect(_al_terminar_animacion)
		if reproductor_animacion.has_animation("caminar"):
			reproductor_animacion.play("caminar")
			
	# Iniciamos la cinemática de salida desde el fondo del hoyo si no está omitida
	if not omitir_cinematica_inicial_hoyo:
		_iniciar_salida_desde_hoyo()
	else:
		estado_actual = EstadoJefe.COMBATE_NORMAL
		scale = Vector2.ONE
		modulate.a = 1.0

func _iniciar_salida_desde_hoyo() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_embolia_inicio"):
		GestorGlobal.reproducir_sfx_embolia_inicio()
	estado_actual = EstadoJefe.ENTRANDO_HOYO
	global_position = POSICION_HOYO
	scale = Vector2(0.2, 0.2)
	modulate.a = 0.15
	if sombra_suelo != null:
		sombra_suelo.scale = Vector2(0.3, 0.3)
		sombra_suelo.modulate.a = 0.2
		
	# Tween suave que va creciendo, haciéndose visible y bajando hacia el lecho arterial
	var tween_entrada: Tween = create_tween().set_parallel(true)
	tween_entrada.tween_property(self, "scale", Vector2.ONE, 3.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween_entrada.tween_property(self, "modulate:a", 1.0, 2.5)
	tween_entrada.tween_property(self, "global_position", POSICION_SUELO_COMBATE, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if sombra_suelo != null:
		tween_entrada.tween_property(sombra_suelo, "scale", Vector2(1.6, 1.3), 3.2)
		tween_entrada.tween_property(sombra_suelo, "modulate:a", 1.0, 2.8)
		
	tween_entrada.chain().tween_callback(func():
		estado_actual = EstadoJefe.COMBATE_NORMAL
		print("[JefeMundo1] ¡Ha emergido del hoyo y aterriza en el lecho arterial!")
	)

func _physics_process(delta: float) -> void:
	if vida_actual <= 0.0 or is_queued_for_deletion():
		return

	var factor_t: float = _obtener_factor_tiempo_crono()
	var dt_jefe: float = delta * factor_t
	if reproductor_animacion != null:
		reproductor_animacion.speed_scale = factor_t
	if _tween_hoyo != null and _tween_hoyo.is_valid():
		_tween_hoyo.set_speed_scale(factor_t)

	# Procesamiento de Flotación continua del sprite
	_procesar_efecto_flotacion(dt_jefe)
	
	match estado_actual:
		EstadoJefe.ENTRANDO_HOYO:
			# Durante la cinemática de entrada no se mueve por física
			velocity = Vector2.ZERO
			return
			
		EstadoJefe.COMBATE_NORMAL:
			_procesar_combate_normal(dt_jefe, delta)
			
		EstadoJefe.BOMBARDEO_HOYO:
			_procesar_bombardeo_hoyo(dt_jefe)
			
		EstadoJefe.PREPARANDO_EMBESTIDA:
			_procesar_preparacion_embestida(dt_jefe)
			
		EstadoJefe.EMBESTIENDO:
			_procesar_ejecucion_embestida(dt_jefe)

## Efecto de flotación armónica y sombra que reacciona
func _procesar_efecto_flotacion(delta: float) -> void:
	tiempo_flotacion += delta * 2.8
	desfase_flotacion_y = sin(tiempo_flotacion) * 10.0
	if sprite_jefe != null:
		sprite_jefe.position.y = -64.0 + desfase_flotacion_y
	if sombra_suelo != null:
		# La sombra se reduce sutilmente cuando el jefe flota más alto
		var factor_sombra: float = 1.0 - (desfase_flotacion_y / 50.0)
		sombra_suelo.scale = Vector2(1.6, 1.3) * clampf(factor_sombra, 0.8, 1.2)

func _procesar_combate_normal(delta: float, delta_base: float = -1.0) -> void:
	if delta_base < 0.0:
		delta_base = delta
	if ejecutando_ataque:
		velocity = Vector2.ZERO
		return

	# En fase crítica (<=25% HP), tras completar las 3 embestidas, recarga para volver a embestir
	if fase_25_activada:
		temporizador_recarga_embestidas -= delta
		if temporizador_recarga_embestidas <= 0.0:
			_activar_fase_embestidas()
			return
		
	temporizador_ataque_distancia -= delta
	if temporizador_ataque_distancia <= 0.0:
		temporizador_ataque_distancia = intervalo_ataque_distancia
		_iniciar_ataque_distancia()
		return
		
	super._physics_process(delta_base)

## Ataque Mele
func ejecutar_ataque() -> bool:
	if estado_actual != EstadoJefe.COMBATE_NORMAL:
		return false
	var resultado: bool = super.ejecutar_ataque()
	if resultado:
		ejecutando_ataque = true
		es_ataque_distancia_activo = false
		velocity = Vector2.ZERO
		esta_moviendose = false
		if reproductor_animacion != null and reproductor_animacion.has_animation("ataque_distancia"):
			reproductor_animacion.play("ataque_distancia")
		if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_embolia_mordida"):
			GestorGlobal.reproducir_sfx_embolia_mordida()
	return resultado

## Ataque Distancia
func _iniciar_ataque_distancia() -> void:
	var heroes_vivos: Array[Node] = _obtener_heroes_vivos()
	if heroes_vivos.is_empty():
		return
		
	ejecutando_ataque = true
	es_ataque_distancia_activo = true
	velocity = Vector2.ZERO
	esta_moviendose = false
	
	if reproductor_animacion != null and reproductor_animacion.has_animation("ataque_distancia"):
		reproductor_animacion.play("ataque_distancia")

func disparar_cumulo_espinas() -> void:
	if not es_ataque_distancia_activo and estado_actual != EstadoJefe.BOMBARDEO_HOYO:
		return
	if escena_proyectil_espinas == null:
		return
		
	var heroes_vivos: Array[Node] = _obtener_heroes_vivos()
	if heroes_vivos.is_empty():
		return
		
	var heroe_aleatorio: Node2D = heroes_vivos.pick_random() as Node2D
	if heroe_aleatorio == null:
		return
		
	var nuevo_proyectil = escena_proyectil_espinas.instantiate()
	if nuevo_proyectil != null:
		get_parent().add_child(nuevo_proyectil)
		var punto_boca: Vector2 = global_position + Vector2(0.0, -56.0)
		var punto_destino: Vector2 = heroe_aleatorio.global_position
		nuevo_proyectil.configurar_tiro(punto_boca, punto_destino)
		if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_embolia_escupitajo"):
			GestorGlobal.reproducir_sfx_embolia_escupitajo()
		print("[JefeMundo1] ¡Arroja gran cúmulo de espinas hacia %s!" % heroe_aleatorio.name)

func _al_terminar_animacion(nombre_anim: StringName) -> void:
	if nombre_anim == &"ataque_distancia":
		ejecutando_ataque = false
		es_ataque_distancia_activo = false
		if estado_actual == EstadoJefe.COMBATE_NORMAL and reproductor_animacion != null and reproductor_animacion.has_animation("caminar"):
			reproductor_animacion.play("caminar")

# ==============================================================================
# FASES DE VIDA (<=75%, <=50%, <=25%)
# ==============================================================================
func recibir_dano(cantidad: float, atacante_heroe = null) -> void:
	if estado_actual == EstadoJefe.DERROTADO:
		return
		
	# Si este golpe acabará con el jefe, interceptamos para ejecutar el temblor y desvanecimiento cinemático
	var dano_recibido_calc: float = max(1.0, cantidad - defensa)
	if (vida_actual - dano_recibido_calc) <= 0.0:
		_ejecutar_muerte_cinematica(atacante_heroe)
		return
		
	super.recibir_dano(cantidad, atacante_heroe)
	
	var pct_vida: float = (vida_actual / vida_maxima) * 100.0
	
	# Fase 1: <= 75% vida
	if not fase_75_activada and pct_vida <= 75.0 and pct_vida > 50.0:
		fase_75_activada = true
		_activar_fase_vuelo_hoyo()
		return
		
	# Fase 2: <= 50% vida
	if not fase_50_activada and pct_vida <= 50.0 and pct_vida > 25.0:
		fase_50_activada = true
		_activar_fase_vuelo_hoyo()
		return
		
	# Fase 3: <= 25% vida (Furia y 4 embestidas extremas)
	if not fase_25_activada and pct_vida <= 25.0:
		fase_25_activada = true
		_activar_fase_embestidas()
		return

## El jefe vuela arriba al hoyo y bombardea
func _activar_fase_vuelo_hoyo() -> void:
	print("[JefeMundo1] ¡Fase activa! Flotando hacia el hoyo superior para bombardeo de espinas.")
	estado_actual = EstadoJefe.ENTRANDO_HOYO
	velocity = Vector2.ZERO
	ejecutando_ataque = false
	
	# Vuela hacia el hoyo
	if _tween_hoyo != null and _tween_hoyo.is_valid():
		_tween_hoyo.kill()
	_tween_hoyo = create_tween()
	_tween_hoyo.tween_property(self, "global_position", POSICION_HOYO, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_hoyo.chain().tween_callback(func():
		if estado_actual != EstadoJefe.ENTRANDO_HOYO:
			return
		estado_actual = EstadoJefe.BOMBARDEO_HOYO
		# Aleatorio entre 5 y 7 ataques a distancia
		ataques_bombardeo_restantes = randi_range(5, 7)
		temporizador_cadencia_bombardeo = 0.5
		# Invocar oleada de soporte: 4 tentáculos y 1 trombo
		_invocar_oleada_soporte(4, 1)
	)

func _procesar_bombardeo_hoyo(delta: float) -> void:
	velocity = Vector2.ZERO
	temporizador_cadencia_bombardeo -= delta
	
	if temporizador_cadencia_bombardeo <= 0.0:
		if ataques_bombardeo_restantes > 0:
			ataques_bombardeo_restantes -= 1
			temporizador_cadencia_bombardeo = 1.3
			es_ataque_distancia_activo = true
			if reproductor_animacion != null and reproductor_animacion.has_animation("ataque_distancia"):
				reproductor_animacion.play("ataque_distancia")
		else:
			# Fin de bombardeo, descender al combate normal
			estado_actual = EstadoJefe.ENTRANDO_HOYO
			ejecutando_ataque = false
			es_ataque_distancia_activo = false
			if _tween_hoyo != null and _tween_hoyo.is_valid():
				_tween_hoyo.kill()
			_tween_hoyo = create_tween()
			_tween_hoyo.tween_property(self, "global_position", POSICION_SUELO_COMBATE, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			_tween_hoyo.chain().tween_callback(func():
				if estado_actual != EstadoJefe.ENTRANDO_HOYO:
					return
				estado_actual = EstadoJefe.COMBATE_NORMAL
				ejecutando_ataque = false
				es_ataque_distancia_activo = false
				temporizador_ataque_distancia = intervalo_ataque_distancia
				if reproductor_animacion != null and reproductor_animacion.has_animation("caminar"):
					reproductor_animacion.play("caminar")
			)

# ==============================================================================
# FASE 25%: 3 EMBESTIDAS EXTREMAS DE LADO A LADO
# ==============================================================================
func _activar_fase_embestidas() -> void:
	print("[JefeMundo1] ¡¡ALERTA!! Fase crítica (<=25%): 3 Embestidas de pared a pared iniciadas.")
	if _tween_hoyo != null and _tween_hoyo.is_valid():
		_tween_hoyo.kill()
	ejecutando_ataque = false
	es_ataque_distancia_activo = false
	embestidas_restantes = 3
	# Conserva el daño original en otras apariciones y usa 36.0 solo en el Nivel 5.
	poder_ataque = 36.0 if balance_nivel_5_activo else 42.0
	# Modulación rojiza de furia extrema
	if sprite_jefe != null:
		var tw = create_tween()
		tw.tween_property(sprite_jefe, "modulate", Color(1.4, 0.45, 0.45, 1.0), 0.4)
	
	_preparar_siguiente_embestida()

func _preparar_siguiente_embestida() -> void:
	if embestidas_restantes <= 0:
		# Regreso al combate normal en furia, restauración de la máscara física y reinicio del cooldown de embestidas
		estado_actual = EstadoJefe.COMBATE_NORMAL
		temporizador_recarga_embestidas = intervalo_recarga_embestidas
		if _mask_guardada:
			collision_mask = _collision_mask_original
		_asegurar_posicion_en_suelo_navegable()
		if area_embestida != null:
			area_embestida.monitoring = false
		if reproductor_animacion != null and reproductor_animacion.has_animation("caminar"):
			reproductor_animacion.play("caminar")
		return
		
	estado_actual = EstadoJefe.PREPARANDO_EMBESTIDA
	velocity = Vector2.ZERO
	temporizador_vibracion_embestida = 1.1
	heroes_golpeados_embestida.clear()
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_embolia_carga_embestida"):
		GestorGlobal.reproducir_sfx_embolia_carga_embestida()
	
	# Animación de ataque (boca abierta) fija durante la preparación
	if reproductor_animacion != null and reproductor_animacion.has_animation("ataque_distancia"):
		reproductor_animacion.play("ataque_distancia")
		
	# Oleada de refuerzos entre embestidas (1 trombo aleatorio y tentáculos)
	var cant_trombos = 1 if randf() < 0.6 else 0
	_invocar_oleada_soporte(randi_range(1, 2), cant_trombos)

func _procesar_preparacion_embestida(delta: float) -> void:
	velocity = Vector2.ZERO
	temporizador_vibracion_embestida -= delta
	
	# Vibración/temblor
	if sprite_jefe != null:
		sprite_jefe.position.x = randf_range(-4.0, 4.0)
		
	if temporizador_vibracion_embestida <= 0.0:
		if sprite_jefe != null:
			sprite_jefe.position.x = 0.0
		_iniciar_lanzamiento_embestida()

func _iniciar_lanzamiento_embestida() -> void:
	var heroes_vivos: Array[Node] = _obtener_heroes_vivos()
	if heroes_vivos.is_empty():
		estado_actual = EstadoJefe.COMBATE_NORMAL
		if _mask_guardada:
			collision_mask = _collision_mask_original
		return

	# Qué hace: Busca al héroe vivo más alejado del jefe para fijar la trayectoria de embestida.
	# Para qué sirve: Obligar al jugador a reposicionarse a larga distancia en lugar de quedarse en un borde seguro.
	# Cómo funciona: Compara la distancia al cuadrado contra cada héroe vivo y conserva el de mayor distancia.
	var heroe_elegido: Node2D = heroes_vivos[0] as Node2D
	var dist_max_sq: float = -1.0
	for h in heroes_vivos:
		var nodo_h := h as Node2D
		if nodo_h == null:
			continue
		var d_sq: float = global_position.distance_squared_to(nodo_h.global_position)
		if d_sq > dist_max_sq:
			dist_max_sq = d_sq
			heroe_elegido = nodo_h

	vector_direccion_embestida = global_position.direction_to(heroe_elegido.global_position).normalized()
	if vector_direccion_embestida == Vector2.ZERO:
		vector_direccion_embestida = Vector2.RIGHT

	# Qué hace: Limita la máscara física del cuerpo a la capa 1 (paredes) durante la embestida.
	# Para qué sirve: Evitar que move_and_collide() detenga al jefe al chocar contra el cuerpo de un héroe,
	#                 permitiendo que siga en línea recta hasta la pared mientras AreaDanoEmbestida aplica el daño.
	if not _mask_guardada:
		_collision_mask_original = collision_mask
		_mask_guardada = true
	collision_mask = 1

	estado_actual = EstadoJefe.EMBESTIENDO
	embestidas_restantes -= 1
	tiempo_embestida_transcurrido = 0.0
	
	if area_embestida != null:
		area_embestida.monitoring = true
		
	print("[JefeMundo1] ¡¡EMBISTIENDO CON TODO hacia %s! Embestidas restantes: %d" % [heroe_elegido.name, embestidas_restantes])

func _procesar_ejecucion_embestida(delta: float) -> void:
	tiempo_embestida_transcurrido += delta

	# Movimiento a velocidad extrema en línea recta pasando de largo
	velocity = vector_direccion_embestida * velocidad_embestida_actual
	
	# Orientación visual
	if vector_direccion_embestida.x != 0.0 and sprite_jefe != null:
		sprite_jefe.flip_h = vector_direccion_embestida.x < 0.0
		
	# Detección de daño en área a todos los héroes tocados durante la embestida
	if area_embestida != null:
		var cuerpos = area_embestida.get_overlapping_bodies()
		for c in cuerpos:
			if (c.is_in_group("heroes") or c.is_in_group("player")) and not heroes_golpeados_embestida.has(c):
				heroes_golpeados_embestida.append(c)
				if c.has_method("recibir_dano"):
					var mult_embestida: float = 0.70 if balance_nivel_5_activo else 1.25
					var dano_embestida: float = poder_ataque * mult_embestida
					c.recibir_dano(dano_embestida)
					print("[JefeMundo1] ¡IMPACTO DE EMBESTIDA en %s por %.1f de daño!" % [c.name, dano_embestida])
	
	# Qué hace: Desplaza al jefe en línea recta cinemática pura ignorando paredes internas y cuerpos de héroes.
	# Para qué sirve: Garantizar que la embestida nunca se quede trabada al chocar con un héroe o borde irregular,
	#                 recorriendo todo el trayecto hasta los límites de la arena.
	global_position += velocity * delta

	var es_nivel_suelo_bajo: bool = POSICION_SUELO_COMBATE.y > 700.0
	var min_y_limite: float = 800.0 if es_nivel_suelo_bajo else 310.0
	var max_y_limite: float = 950.0 if es_nivel_suelo_bajo else 620.0
	var max_x_limite: float = 1950.0 if es_nivel_suelo_bajo else 1112.0

	var saliendo_desde_hoyo: bool = (global_position.y < min_y_limite and vector_direccion_embestida.y > 0.0)
	var fuera_pantalla: bool = (not saliendo_desde_hoyo) and tiempo_embestida_transcurrido >= 0.12 and (
		global_position.x <= 40.0 or global_position.x >= max_x_limite or global_position.y <= min_y_limite or global_position.y >= max_y_limite
	)
	
	if fuera_pantalla or tiempo_embestida_transcurrido >= 2.2:
		# Llegó al límite de la arena: detener brevemente, ajustar dentro del área navegable y preparar la siguiente embestida
		velocity = Vector2.ZERO
		global_position.x = clampf(global_position.x, 55.0, max_x_limite - 18.0)
		global_position.y = clampf(global_position.y, min_y_limite + 14.0, max_y_limite - 10.0)
		var centro_arena := Vector2(max_x_limite * 0.5, (min_y_limite + max_y_limite) * 0.5)
		global_position = global_position.move_toward(centro_arena, 20.0)
		_asegurar_posicion_en_suelo_navegable(centro_arena)
		_preparar_siguiente_embestida()


## Qué hace: Garantiza que el jefe quede ubicado dentro del polígono de navegación válido del suelo.
## Para qué sirve: Evitar que tras una embestida en línea recta quede atascado en una pared o zona sin suelo.
## Cómo funciona: Consulta el punto navegable más cercano en NavigationServer2D y reubica al jefe si quedó fuera.
func _asegurar_posicion_en_suelo_navegable(centro_referencia: Vector2 = POSICION_SUELO_COMBATE) -> void:
	var mundo := get_world_2d()
	if mundo == null:
		return
	var nav_map: RID = mundo.get_navigation_map()
	if not nav_map.is_valid():
		return
	var punto_suelo: Vector2 = NavigationServer2D.map_get_closest_point(nav_map, global_position)
	if punto_suelo != Vector2.ZERO and global_position.distance_to(punto_suelo) > 6.0:
		global_position = punto_suelo.move_toward(centro_referencia, 18.0)

# ==============================================================================
# INVOCACIÓN DE ENEMIGOS BÁSICOS DE SOPORTE
# ==============================================================================
func _invocar_oleada_soporte(cant_tentaculos: int, cant_trombos: int) -> void:
	var arbol: SceneTree = get_tree()
	var raiz_nivel = arbol.current_scene if arbol != null else null
	if raiz_nivel == null:
		return

	var es_nivel_5: bool = ("numero_nivel_actual" in raiz_nivel and int(raiz_nivel.numero_nivel_actual) == 5)
	if es_nivel_5:
		cant_tentaculos = maxi(1, int(cant_tentaculos / 2))
		cant_trombos = maxi(0, cant_trombos - 1)
		
	var contenedor = raiz_nivel.get_node_or_null("Entidades")
	if contenedor == null:
		contenedor = get_parent()
		
	# Spawns adaptados al suelo transitable amplio del Nivel 5
	var es_nivel_suelo_bajo: bool = POSICION_SUELO_COMBATE.y > 700.0
	var y_spawn_1 = 880.0 if es_nivel_suelo_bajo else 475.0
	var y_spawn_2 = 910.0 if es_nivel_suelo_bajo else 525.0
	var puntos_spawn = [
		Vector2(250.0 if es_nivel_suelo_bajo else 160.0, y_spawn_1), # Extremo izquierdo del suelo
		Vector2(1650.0 if es_nivel_suelo_bajo else 1040.0, y_spawn_1), # Extremo derecho del suelo
		Vector2(320.0 if es_nivel_suelo_bajo else 190.0, y_spawn_2), # Extremo izquierdo alterno
		Vector2(1580.0 if es_nivel_suelo_bajo else 1010.0, y_spawn_2) # Extremo derecho alterno
	]
	
	# Invocar tentáculos
	if escena_tentaculos != null:
		for i in range(cant_tentaculos):
			var tent = escena_tentaculos.instantiate() as CharacterBody2D
			if tent != null:
				contenedor.add_child(tent)
				tent.global_position = puntos_spawn[i % puntos_spawn.size()] + Vector2(randf_range(-20, 20), randf_range(-20, 20))
				if raiz_nivel.has_method("_al_morir_enemigo") and tent.has_signal("enemigo_muerto"):
					tent.enemigo_muerto.connect(raiz_nivel._al_morir_enemigo)
				if es_nivel_5 and raiz_nivel.has_method("_aplicar_balance_dano_niveles_3_a_5"):
					raiz_nivel._aplicar_balance_dano_niveles_3_a_5(tent)
				if "enemigos_en_batalla" in raiz_nivel:
					raiz_nivel.enemigos_en_batalla.append(tent)
					
	# Invocar trombos
	if escena_trombo != null and cant_trombos > 0:
		for i in range(cant_trombos):
			var trombo = escena_trombo.instantiate() as CharacterBody2D
			if trombo != null:
				contenedor.add_child(trombo)
				trombo.global_position = puntos_spawn[(i + 1) % puntos_spawn.size()]
				if raiz_nivel.has_method("_al_morir_enemigo") and trombo.has_signal("enemigo_muerto"):
					trombo.enemigo_muerto.connect(raiz_nivel._al_morir_enemigo)
				if es_nivel_5 and raiz_nivel.has_method("_aplicar_balance_dano_niveles_3_a_5"):
					raiz_nivel._aplicar_balance_dano_niveles_3_a_5(trombo)
				if "enemigos_en_batalla" in raiz_nivel:
					raiz_nivel.enemigos_en_batalla.append(trombo)

func _obtener_heroes_vivos() -> Array[Node]:
	var lista_vivos: Array[Node] = []
	var _arbol_grp_589_1 := get_tree()
	var nodos: Array[Node] = []
	if _arbol_grp_589_1 != null:
		nodos = _arbol_grp_589_1.get_nodes_in_group("heroes")
	for h in nodos:
		if h is CharacterBody2D and is_instance_valid(h) and not h.is_queued_for_deletion():
			if "vida_actual" in h and h.vida_actual > 0.0:
				lista_vivos.append(h)
	return lista_vivos


## Secuencia cinemática de muerte con temblor evidente y desvanecimiento progresivo
func _ejecutar_muerte_cinematica(atacante_heroe = null) -> void:
	if estado_actual == EstadoJefe.DERROTADO:
		return
	if _tween_hoyo != null and _tween_hoyo.is_valid():
		_tween_hoyo.kill()
	estado_actual = EstadoJefe.DERROTADO
	vida_actual = 0.0
	velocity = Vector2.ZERO
	ejecutando_ataque = false
	es_ataque_distancia_activo = false
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_embolia_muerte"):
		GestorGlobal.reproducir_sfx_embolia_muerte(3.2)
	
	print("[JefeMundo1] ¡Megacariocito Aberrante derrotado! Iniciando temblor violento y desvanecimiento...")
	
	# Desactivamos colisiones para no estorbar a los héroes
	collision_layer = 0
	collision_mask = 0
	if is_in_group("enemigos"):
		remove_from_group("enemigos")
	if area_embestida != null:
		area_embestida.monitoring = false
	if area_deteccion != null:
		area_deteccion.monitoring = false

	var arbol_escena := get_tree()
	var raiz_nivel: Node = arbol_escena.current_scene if arbol_escena != null else null
	if raiz_nivel == null or not raiz_nivel.has_method("al_caer_vida_jefe_nivel_5"):
		var anc: Node = get_parent()
		while anc != null:
			if anc.has_method("al_caer_vida_jefe_nivel_5"):
				raiz_nivel = anc
				break
			anc = anc.get_parent()
	if raiz_nivel != null and "numero_nivel_actual" in raiz_nivel and int(raiz_nivel.get("numero_nivel_actual")) == 5:
		if raiz_nivel.has_method("al_caer_vida_jefe_nivel_5"):
			raiz_nivel.call("al_caer_vida_jefe_nivel_5")
	
	procesar_drop_materiales()
	if atacante_heroe != null and is_instance_valid(atacante_heroe):
		ultimo_heroe_atacante = atacante_heroe
	if ultimo_heroe_atacante != null and is_instance_valid(ultimo_heroe_atacante):
		if ultimo_heroe_atacante.has_method("notificar_enemigo_eliminado"):
			ultimo_heroe_atacante.notificar_enemigo_eliminado(self)
	_otorgar_experiencia_a_asesino()
	
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and "objetivo_enemigo_marcado" in gestor:
		if gestor.objetivo_enemigo_marcado == self:
			gestor.limpiar_objetivo_marcado()
	
	if barra_vida != null and is_instance_valid(barra_vida):
		barra_vida.visible = false
	
	# Temblor evidente y desvanecimiento SIMULTÁNEO
	var pos_sprite_base: Vector2 = sprite_jefe.position if sprite_jefe != null else Vector2(0, -64)
	var duracion_muerte: float = 3.2
	
	# Tween paralelo para desvanecimiento de sprite, sombra y tinte
	var tw_desvanecer = create_tween().set_parallel(true)
	if sprite_jefe != null:
		# Se desvanece de manera continua y progresiva a 0 durante todo el temblor
		tw_desvanecer.tween_property(sprite_jefe, "modulate:a", 0.0, duracion_muerte).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		# Tinte ligeramente rojizo/anaranjado de daño agónico mientras se desvanece
		tw_desvanecer.tween_property(sprite_jefe, "modulate:r", 1.5, duracion_muerte * 0.5)
		tw_desvanecer.tween_property(sprite_jefe, "scale", sprite_jefe.scale * 1.08, duracion_muerte)
	if sombra_suelo != null:
		tw_desvanecer.tween_property(sombra_suelo, "modulate:a", 0.0, duracion_muerte * 0.85)
	
	# Temblor que se ejecuta al mismo tiempo que el desvanecimiento
	if sprite_jefe != null:
		var tw_temblor = create_tween()
		var paso_tiempo: float = 0.05
		var cantidad_sacudidas: int = int(duracion_muerte / paso_tiempo)
		for i in range(cantidad_sacudidas):
			# La intensidad del temblor se mantiene evidente y aumenta hacia el clímax
			var factor_progreso: float = float(i) / float(cantidad_sacudidas)
			var intensidad: float = lerp(14.0, 32.0, factor_progreso)
			var offset = Vector2(randf_range(-intensidad, intensidad), randf_range(-intensidad * 0.65, intensidad * 0.65))
			tw_temblor.tween_property(sprite_jefe, "position", pos_sprite_base + offset, paso_tiempo)
		tw_temblor.tween_property(sprite_jefe, "position", pos_sprite_base, 0.05)
	
	await tw_desvanecer.finished
	if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_embolia_muerte"):
		GestorGlobal.detener_sfx_embolia_muerte()
	
	# Emitimos enemigo_muerto al terminar la animación para dar paso a la victoria
	enemigo_muerto.emit(self)
	queue_free()
