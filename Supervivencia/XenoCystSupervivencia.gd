# ==============================================================================
# SCRIPT DEL JEFE XENO-CYST (MUNDO 2 - NIVEL 10): XenoCyst.gd
# ==============================================================================
# Controla todas las fases, partes subordinadas (estrellas y ojos flotantes),
# transiciones visuales de raíz a forma libre y patrones tácticos de combate.
# ==============================================================================
extends "res://scripts/Enemigo.gd"

enum FaseJefe {
	APARECIENDO,
	FASE_1_ENRAIZADO,
	TRANSICIONANDO_FORMA_LIBRE,
	FASE_2_FORMA_LIBRE,
	DERROTADO
}

var fase_actual: FaseJefe = FaseJefe.APARECIENDO

# Escenas de partes y esbirros
@export var escena_estrella: PackedScene = preload("res://escenas/Enemigos/EstrellaXenoCyst.tscn")
@export var escena_ojo: PackedScene = preload("res://escenas/Enemigos/OjoFlotanteXenoCyst.tscn")
@export var escena_trombo: PackedScene = preload("res://escenas/Enemigos/TromboVastago.tscn")
@export var escena_tentaculos: PackedScene = preload("res://escenas/Enemigos/EnemigoTentaculos.tscn")
@export var escena_coraza: PackedScene = preload("res://escenas/Enemigos/CorazaHematica.tscn")
@export var escena_espiculo: PackedScene = preload("res://escenas/Enemigos/Espiculo.tscn")

# Colecciones de partes vivas
var estrellas_activas: Array[Node] = []
var ojos_activos: Array[Node] = []

# Temporizadores de Fase 1
var temporizador_orden_ataque: float = 24.0
var temporizador_ataque_heroe_ojo: float = 8.0
var temporizador_reubicacion_fase1: float = 16.0
var reubicandose_fase1: bool = false
var _tween_reubicacion: Tween = null

# Variables de Fase 2 (Forma libre <= 50% HP)
var posicion_inicial_jefe: Vector2 = Vector2(500, 460)
var tiempo_patron_fase2: float = 4.0
var patron_fase2_actual: int = 0 # 0 = Orden/Spawn, 1 = Caida, 2 = Rayo persecutor
var en_movimiento_especial: bool = false

# Rayo persecutor (Movimiento 3)
var duracion_rayo_restante: float = 0.0
var heroe_objetivo_rayo: Node = null
var punto_impacto_suelo_rayo: Vector2 = Vector2.ZERO
var velocidad_persecucion_rayo: float = 145.0 # Ligeramente menor a la velocidad de héroes como Aura (200.0)
var escala_dano_sup: float = 1.0
var multiplicador_cadencia_sup: float = 1.0
var tiempo_entre_tics_rayo: float = 0.0
var tiempo_busqueda_objetivo_rayo: float = 0.0

# Líneas y efectos
@onready var sprite_enraizado: Sprite2D = $SpriteEnraizado
@onready var sprite_bola: Sprite2D = $SpriteBola
@onready var anim_enraizado: AnimationPlayer = $AnimEnraizado
@onready var anim_bola: AnimationPlayer = $AnimBola
@onready var contenedor_rayos_ojos: Node2D = $RayosOjos
@onready var luz_ojo_central: PointLight2D = $LuzOjoCentral
@onready var rayo_ataque_linea: Line2D = $RayoAtaqueLinea
@onready var rayo_ataque_nucleo: Line2D = $RayoAtaqueNucleo
@onready var rayos_secundarios: Line2D = $RayoSecundario

func _ready() -> void:
	nombre_enemigo = "Xeno-Cyst"
	es_jefe = true
	vida_maxima = 2800.0
	vida_actual = vida_maxima
	poder_ataque = 40.0
	velocidad_movimiento = 0.0 # Enraizado al inicio
	defensa = 4.0
	experiencia_al_morir = 600

	super._ready()

	# Configurar visibilidad inicial: aparece haciéndose visible poco a poco
	modulate.a = 0.0
	sprite_enraizado.visible = true
	sprite_enraizado.modulate.a = 1.0
	sprite_bola.visible = false
	sprite_bola.modulate.a = 0.0
	if luz_ojo_central:
		luz_ojo_central.energy = 0.0

	if anim_enraizado and anim_enraizado.has_animation("idle_enraizado"):
		anim_enraizado.play("idle_enraizado")

	# Generar partes satélite (estrellas y ojos flotantes)
	call_deferred("_inicializar_partes")

	# Animación de aparición gradual (fade in)
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_xeno_cyst_aparicion"):
		GestorGlobal.reproducir_sfx_xeno_cyst_aparicion()
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 3.0)
	tw.tween_callback(func():
		fase_actual = FaseJefe.FASE_1_ENRAIZADO
		print("[Xeno-Cyst] Emergió completamente y comienza el combate enraizado.")
	)

func _inicializar_partes() -> void:
	posicion_inicial_jefe = global_position
	var contenedor = get_parent()
	if contenedor == null:
		contenedor = self

	# 1. Crear las 4 estrellas protectoras en las 4 esquinas
	if escena_estrella != null:
		for i in range(4):
			var estrella = escena_estrella.instantiate()
			contenedor.add_child(estrella)
			estrella.global_position = global_position + Vector2(-60 + (i % 2) * 120, -50 + (i / 2) * 90)
			estrella.configurar(self, i)
			estrella.estrella_destruida.connect(_al_destruirse_estrella)
			estrellas_activas.append(estrella)

	# 2. Crear los ojos flotantes (4 ojos que orbitan sin patrón)
	if escena_ojo != null:
		for i in range(4):
			var ojo = escena_ojo.instantiate()
			contenedor.add_child(ojo)
			ojo.global_position = global_position + Vector2(cos(i * PI/2), sin(i * PI/2)) * 110
			ojo.configurar(self, i)
			ojo.ojo_destruido.connect(_al_destruirse_ojo)
			ojos_activos.append(ojo)

func _al_destruirse_estrella(estrella) -> void:
	estrellas_activas.erase(estrella)
	print("[Xeno-Cyst] Estrella protectora destruida. Restantes: ", estrellas_activas.size())

func _al_destruirse_ojo(ojo) -> void:
	ojos_activos.erase(ojo)
	print("[Xeno-Cyst] Ojo flotante destruido. Restantes: ", ojos_activos.size())

var _tween_fase2_actual: Tween = null
var _tween_onda_actual: Tween = null

func _physics_process(delta: float) -> void:
	# Qué hace: Anula movimiento físico, retrocesos y colisiones de desplazamiento mientras está enraizado o en transición.
	# Para qué sirve: Evitar que Xeno-Cyst sea empujado o desplazado levemente por colisiones cuando está enraizado.
	velocity = Vector2.ZERO
	velocidad_retroceso = Vector2.ZERO
	if fase_actual == FaseJefe.DERROTADO or vida_actual <= 0.0:
		return
	var dt_x: float = delta * _obtener_factor_tiempo_crono()
	procesar_veneno(dt_x)
	if has_method("procesar_quemadura"):
		call("procesar_quemadura", dt_x)


## Qué hace: Garantiza inmunidad total al empuje/knockback (Regla 5 de DISENO.md).
func aplicar_retroceso(_impulso: Vector2) -> void:
	velocidad_retroceso = Vector2.ZERO


func _process(delta: float) -> void:
	var factor_t: float = _obtener_factor_tiempo_crono()
	delta *= factor_t
	if _tween_reubicacion != null and _tween_reubicacion.is_valid():
		_tween_reubicacion.set_speed_scale(factor_t)
	if _tween_fase2_actual != null and _tween_fase2_actual.is_valid():
		_tween_fase2_actual.set_speed_scale(factor_t)
	if _tween_onda_actual != null and _tween_onda_actual.is_valid():
		_tween_onda_actual.set_speed_scale(factor_t)
	if anim_bola != null:
		anim_bola.speed_scale = factor_t
	_actualizar_rayos_morados_a_ojos()

	match fase_actual:
		FaseJefe.FASE_1_ENRAIZADO:
			_procesar_fase_1(delta)
			# Revisar umbral del 50% de vida
			if (vida_actual / vida_maxima) <= 0.50:
				_iniciar_transicion_forma_libre()

		FaseJefe.FASE_2_FORMA_LIBRE:
			_procesar_fase_2(delta)

# ==============================================================================
# RAYOS MORADOS QUE UNEN A LOS OJOS FLOTANTES
# ==============================================================================
func _actualizar_rayos_morados_a_ojos() -> void:
	if contenedor_rayos_ojos == null:
		return

	# Limpiar líneas previas o reutilizarlas
	var hijos_rayos = contenedor_rayos_ojos.get_children()
	var idx = 0
	var centro = to_local(global_position + Vector2(0, -35))

	for ojo in ojos_activos:
		if is_instance_valid(ojo):
			var pos_ojo_local = to_local(ojo.global_position)
			var linea: Line2D = null
			if idx < hijos_rayos.size():
				linea = hijos_rayos[idx] as Line2D
			else:
				linea = Line2D.new()
				linea.width = 2.0
				linea.default_color = Color(1.2, 0.4, 1.8, 0.75) # Morado brillante
				contenedor_rayos_ojos.add_child(linea)

			linea.clear_points()
			linea.add_point(centro)
			# Jitter orgánico de energía eléctrica
			var mid = (centro + pos_ojo_local) * 0.5
			var normal = (pos_ojo_local - centro).orthogonal().normalized()
			var jitter = normal * randf_range(-4.0, 4.0)
			linea.add_point(mid + jitter)
			linea.add_point(pos_ojo_local)
			linea.visible = true
			idx += 1

	# Ocultar líneas sobrantes
	for i in range(idx, hijos_rayos.size()):
		hijos_rayos[i].visible = false

# ==============================================================================
# SISTEMA DE INTERCEPCIÓN DE ATAQUES POR ESTRELLAS Y DERROTA
# ==============================================================================
func recibir_dano(cantidad: float, atacante_heroe = null) -> void:
	if fase_actual == FaseJefe.APARECIENDO or fase_actual == FaseJefe.DERROTADO:
		return

	# Si hay estrellas activas y el ataque proviene de un atacante directo o proyectil,
	# una estrella disponible puede interceptar el ataque colocándose frente a él.
	if estrellas_activas.size() > 0 and atacante_heroe != null and is_instance_valid(atacante_heroe):
		# Buscar una estrella disponible que pueda bloquear este ataque
		var estrella_bloqueadora: Node = null
		for est in estrellas_activas:
			if is_instance_valid(est) and est.has_method("intentar_bloquear"):
				if est.heroe_bloqueado_actual == null or est.heroe_bloqueado_actual == atacante_heroe:
					estrella_bloqueadora = est
					break

		if estrella_bloqueadora != null:
			# La estrella intercepta el golpe, recibe el daño ella misma y cancela el daño a Xeno-Cyst
			estrella_bloqueadora.intentar_bloquear(atacante_heroe)
			estrella_bloqueadora.recibir_dano(cantidad, atacante_heroe)
			print("[Xeno-Cyst] Ataque de ", atacante_heroe.name, " interceptado por estrella protectora.")
			return

	# Si este golpe acabará con Xeno-Cyst, interceptar para reproducir la muerte cinemática
	var dano_calc: float = maxf(1.0, cantidad - defensa)
	if (vida_actual - dano_calc) <= 0.0:
		_ejecutar_muerte_cinematica(atacante_heroe)
		return

	# Si no hubo estrellas disponibles o el ataque penetró las defensas:
	super.recibir_dano(cantidad, atacante_heroe)

	# Respaldo por si super.recibir_dano lo redujo a 0
	if vida_actual <= 0.0:
		_ejecutar_muerte_cinematica(atacante_heroe)


func _ejecutar_muerte_cinematica(atacante_heroe = null) -> void:
	if fase_actual == FaseJefe.DERROTADO:
		return
	if _tween_reubicacion != null and _tween_reubicacion.is_valid():
		_tween_reubicacion.kill()
	reubicandose_fase1 = false
	fase_actual = FaseJefe.DERROTADO
	vida_actual = 0.0
	velocity = Vector2.ZERO
	en_movimiento_especial = false
	duracion_rayo_restante = 0.0

	if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_xeno_cyst_rayo"):
		GestorGlobal.detener_sfx_xeno_cyst_rayo(false)

	collision_layer = 0
	collision_mask = 0
	if is_in_group("enemigos"):
		remove_from_group("enemigos")

	_destruir_subordinados()

	procesar_drop_materiales()
	if atacante_heroe != null and is_instance_valid(atacante_heroe):
		ultimo_heroe_atacante = atacante_heroe
	if ultimo_heroe_atacante != null and is_instance_valid(ultimo_heroe_atacante):
		if ultimo_heroe_atacante.has_method("notificar_enemigo_eliminado"):
			ultimo_heroe_atacante.notificar_enemigo_eliminado(self)
	_otorgar_experiencia_a_asesino()

	if GestorGlobal != null and "objetivo_enemigo_marcado" in GestorGlobal:
		if GestorGlobal.objetivo_enemigo_marcado == self:
			GestorGlobal.limpiar_objetivo_marcado()

	if barra_vida != null and is_instance_valid(barra_vida):
		barra_vida.visible = false

	var duracion_muerte: float = 2.5
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_xeno_cyst_muerte"):
		duracion_muerte = GestorGlobal.reproducir_sfx_xeno_cyst_muerte()

	# Desvanecimiento progresivo y temblor hasta que el audio de muerte termine por completo
	var tw_desvanecer := create_tween().set_parallel(true)
	tw_desvanecer.tween_property(self, "modulate:a", 0.0, duracion_muerte).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_desvanecer.tween_property(self, "scale", scale * 1.06, duracion_muerte)

	var pos_base: Vector2 = position
	var tw_temblor := create_tween()
	var paso: float = 0.05
	var sacudidas: int = maxi(1, int(duracion_muerte / paso))
	for i in range(sacudidas):
		var prog: float = float(i) / float(sacudidas)
		var amp: float = lerpf(8.0, 22.0, prog)
		tw_temblor.tween_property(self, "position", pos_base + Vector2(randf_range(-amp, amp), randf_range(-amp * 0.5, amp * 0.5)), paso)
	tw_temblor.tween_property(self, "position", pos_base, 0.05)

	await tw_desvanecer.finished
	enemigo_muerto.emit(self)
	queue_free()

func _destruir_subordinados() -> void:
	for ojo in ojos_activos:
		if is_instance_valid(ojo) and not ojo.is_queued_for_deletion():
			ojo.queue_free()
	ojos_activos.clear()

	for est in estrellas_activas:
		if is_instance_valid(est) and not est.is_queued_for_deletion():
			est.queue_free()
	estrellas_activas.clear()

	if rayo_ataque_linea: rayo_ataque_linea.visible = false
	if rayo_ataque_nucleo: rayo_ataque_nucleo.visible = false
	if rayos_secundarios: rayos_secundarios.visible = false
	if contenedor_rayos_ojos:
		for hijo in contenedor_rayos_ojos.get_children():
			hijo.queue_free()

# ==============================================================================
# LÓGICA DE FASE 1: ENRAIZADO
# ==============================================================================
func _procesar_fase_1(delta: float) -> void:
	if reubicandose_fase1:
		return

	temporizador_reubicacion_fase1 -= delta
	if temporizador_reubicacion_fase1 <= 0.0:
		temporizador_reubicacion_fase1 = randf_range(15.0, 20.0) / multiplicador_cadencia_sup
		_iniciar_reubicacion_fase1()
		return

	temporizador_orden_ataque -= delta
	if temporizador_orden_ataque <= 0.0:
		temporizador_orden_ataque = randf_range(22.0, 28.0) / multiplicador_cadencia_sup
		_ejecutar_llamada_u_orden()

	temporizador_ataque_heroe_ojo -= delta
	if temporizador_ataque_heroe_ojo <= 0.0:
		temporizador_ataque_heroe_ojo = randf_range(9.0, 13.0) / multiplicador_cadencia_sup
		_ordenar_ojo_atacar_heroe_cercano()


## Qué hace: Desvanece gradualmente a Xeno-Cyst en Fase 1 y lo hace reaparecer en otra zona válida del mapa.
## Para qué sirve: Añadir dinamismo táctico en la fase enraizada obligando al jugador a reposicionar su escuadrón.
## Cómo funciona: Ejecuta un Tween de fade-out (1.5s), calcula un nuevo punto navegable lejano al actual,
##                reubica al jefe y ejecuta un fade-in gradual (1.8s) igual que su aparición inicial.
func _iniciar_reubicacion_fase1() -> void:
	if fase_actual != FaseJefe.FASE_1_ENRAIZADO or vida_actual <= 0.0:
		return
	reubicandose_fase1 = true
	if _tween_reubicacion != null and _tween_reubicacion.is_valid():
		_tween_reubicacion.kill()

	_tween_reubicacion = create_tween()
	_tween_reubicacion.tween_property(self, "modulate:a", 0.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_reubicacion.tween_callback(func():
		if fase_actual != FaseJefe.FASE_1_ENRAIZADO or vida_actual <= 0.0:
			reubicandose_fase1 = false
			return
		var nueva_pos: Vector2 = _elegir_nueva_posicion_fase1()
		global_position = nueva_pos
		posicion_inicial_jefe = nueva_pos
		if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_xeno_cyst_aparicion"):
			GestorGlobal.reproducir_sfx_xeno_cyst_aparicion()
	)
	_tween_reubicacion.tween_property(self, "modulate:a", 1.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_reubicacion.tween_callback(func():
		reubicandose_fase1 = false
	)


func _elegir_nueva_posicion_fase1() -> Vector2:
	var ang := randf() * TAU
	var dist := randf_range(220.0, 360.0)
	var elegido := (global_position + Vector2(cos(ang), sin(ang)) * dist).clamp(Vector2(160.0, 160.0), Vector2(5600.0, 3080.0))
	var mundo := get_world_2d()
	if mundo != null:
		var nav_map: RID = mundo.get_navigation_map()
		if nav_map.is_valid():
			var punto_nav: Vector2 = NavigationServer2D.map_get_closest_point(nav_map, elegido)
			if punto_nav != Vector2.ZERO:
				elegido = punto_nav
	return elegido

## Da la orden a los ojos de atacar el muro y genera una oleada de enemigos (si se cumplen las condiciones de población)
func _ejecutar_llamada_u_orden() -> void:
	print("[Xeno-Cyst] ¡Grito de llamada emitido!")
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_xeno_cyst_llamada"):
		GestorGlobal.reproducir_sfx_xeno_cyst_llamada()
	# Efecto visual: Crece un poco como si gritara y luego vuelve a su tamaño original (sin palpitar en bucle)
	var tw = create_tween()
	tw.tween_property(self, "scale", Vector2(1.25, 1.25), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Ordenar a los ojos activos volar hacia el muro para atacarlo
	for ojo in ojos_activos:
		if is_instance_valid(ojo) and ojo.has_method("ordenar_atacar_muro"):
			ojo.ordenar_atacar_muro(8.0)

	# Solo puede llamar más enemigos si hay CERO espículos y COMO MÁXIMO UN solo enemigo coraza
	if _puede_invocar_oleada():
		_invocar_oleada_orden()
	else:
		print("[Xeno-Cyst] Llamada de refuerzos bloqueada por presencia de espículos o exceso de corazas.")

func _puede_invocar_oleada() -> bool:
	var conteo_espiculo: int = 0
	var conteo_coraza: int = 0

	var _arbol_grp_427_1 := get_tree()
	var enemigos: Array[Node] = []
	if _arbol_grp_427_1 != null:
		enemigos = _arbol_grp_427_1.get_nodes_in_group("enemigos")
	for e in enemigos:
		if not is_instance_valid(e) or e == self:
			continue
		if "vida_actual" in e and e.vida_actual <= 0.0:
			continue

		var id_e: String = ""
		if "id_enemigo" in e:
			id_e = str(e.id_enemigo).to_lower()
		var nom_e: String = e.name.to_lower()

		if id_e == "espiculo" or nom_e.find("espiculo") != -1:
			conteo_espiculo += 1
		elif id_e == "coraza_hematica" or nom_e.find("coraza") != -1:
			conteo_coraza += 1

	print("[Xeno-Cyst] Verificación de invocación: Espículos = %d (requiere 0), Corazas = %d (requiere <= 1)" % [conteo_espiculo, conteo_coraza])
	# Cero espículos y máximo 1 coraza
	return (conteo_espiculo == 0) and (conteo_coraza <= 1)

func _ordenar_ojo_atacar_heroe_cercano() -> void:
	var _arbol_grp_449_2 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_449_2 != null:
		heroes = _arbol_grp_449_2.get_nodes_in_group("heroes")
	var heroe_cercano: Node = null
	var min_dist = 999999.0
	for h in heroes:
		if is_instance_valid(h) and ("vida_actual" not in h or h.vida_actual > 0.0):
			var d = global_position.distance_to(h.global_position)
			if d < min_dist:
				min_dist = d
				heroe_cercano = h

	if heroe_cercano != null and ojos_activos.size() > 0:
		# Tomar un ojo aleatorio
		var ojo_elegido = ojos_activos.pick_random()
		if is_instance_valid(ojo_elegido) and ojo_elegido.has_method("ordenar_atacar_heroe"):
			ojo_elegido.ordenar_atacar_heroe(heroe_cercano, 7.0)

func _invocar_oleada_orden() -> void:
	var contenedor = get_parent()
	if contenedor == null: return

	var lista_a_generar: Array[PackedScene] = []
	# 2 trombo vástago
	if escena_trombo:
		lista_a_generar.append(escena_trombo)
		lista_a_generar.append(escena_trombo)
	# 3 tentáculos básicos
	if escena_tentaculos:
		lista_a_generar.append(escena_tentaculos)
		lista_a_generar.append(escena_tentaculos)
		lista_a_generar.append(escena_tentaculos)
	# 1 coraza o 1 espículo (aleatorio, nunca ambos)
	if randf() > 0.5:
		if escena_coraza: lista_a_generar.append(escena_coraza)
	else:
		if escena_espiculo: lista_a_generar.append(escena_espiculo)

	# Posiciones de spawn desde la parte inferior (alrededor de Xeno-Cyst)
	for i in range(lista_a_generar.size()):
		var esc = lista_a_generar[i]
		var nuevo_enemigo = esc.instantiate()
		contenedor.add_child(nuevo_enemigo)
		var offset_spawn = Vector2(randf_range(-140.0, 140.0), randf_range(20.0, 60.0))
		var pos_generada = global_position + offset_spawn
		
		pos_generada.x = clampf(pos_generada.x, 80.0, 5680.0)
		pos_generada.y = clampf(pos_generada.y, 80.0, 3160.0)
		
		nuevo_enemigo.global_position = pos_generada
		# Si el enemigo invocado es un Espículo o similar, forzar su posición inicial al suelo principal
		if "pos_destino_salto" in nuevo_enemigo:
			nuevo_enemigo.pos_destino_salto = pos_generada
		if nuevo_enemigo.has_signal("enemigo_muerto"):
			var nivel = _obtener_escena_actual()
			if nivel != null and nivel.has_method("_al_morir_enemigo"):
				nuevo_enemigo.enemigo_muerto.connect(nivel._al_morir_enemigo)

# ==============================================================================
# TRANSICIÓN DE RAÍCES A FORMA LIBRE (35% HP)
# ==============================================================================
func _iniciar_transicion_forma_libre() -> void:
	fase_actual = FaseJefe.TRANSICIONANDO_FORMA_LIBRE
	print("[Xeno-Cyst] ¡Desprendiéndose de sus raíces! Iniciando transición suave...")

	# 1. Empieza a temblar violentamente
	var pos_original = position
	var tw_shake = create_tween()
	tw_shake.set_loops(18)
	tw_shake.tween_callback(func():
		position = pos_original + Vector2(randf_range(-4, 4), randf_range(-4, 4))
	).set_delay(0.05)

	# 2. Poco a poco desvanece el sprite de las raíces mientras aparece la bola morada
	sprite_bola.visible = true
	sprite_bola.modulate.a = 0.0
	if anim_bola and anim_bola.has_animation("flotando"):
		anim_bola.play("flotando")

	var tw_trans = create_tween()
	tw_trans.tween_interval(0.4)
	tw_trans.parallel().tween_property(sprite_enraizado, "modulate:a", 0.0, 2.0)
	tw_trans.parallel().tween_property(sprite_bola, "modulate:a", 1.0, 2.0)
	tw_trans.tween_callback(func():
		position = pos_original
		sprite_enraizado.visible = false
		fase_actual = FaseJefe.FASE_2_FORMA_LIBRE
		tiempo_patron_fase2 = 2.0 / multiplicador_cadencia_sup
		print("[Xeno-Cyst] ¡Forma libre desatada! Ahora vuela libremente.")
	)

# ==============================================================================
# LÓGICA DE FASE 2: FORMA LIBRE
# ==============================================================================
func _procesar_fase_2(delta: float) -> void:
	if en_movimiento_especial:
		if duracion_rayo_restante > 0.0:
			_procesar_rayo_persecutor(delta)
		return

	# Flotación suave dentro del mapa 5x5 sin límites fijos del Modo Historia
	position.y += sin(Time.get_ticks_msec() * 0.003) * 0.5
	global_position.x = clampf(global_position.x, 160.0, 5600.0)
	global_position.y = clampf(global_position.y, 160.0, 3080.0)

	tiempo_patron_fase2 -= delta
	if tiempo_patron_fase2 <= 0.0:
		_ejecutar_siguiente_movimiento_fase2()

func _ejecutar_siguiente_movimiento_fase2() -> void:
	en_movimiento_especial = true
	match patron_fase2_actual:
		0:
			_movimiento_1_llamada_fondo()
		1:
			_movimiento_2_caida_precipitada()
		2:
			_movimiento_3_rayo_persecutor()

	patron_fase2_actual = (patron_fase2_actual + 1) % 3

func _obtener_heroe_mas_cercano() -> Node2D:
	var best: Node2D = null
	var best_d := 999999.0
	var _arbol_grp_571_3 := get_tree()
	var _nodos_grp_571_3: Array[Node] = []
	if _arbol_grp_571_3 != null:
		_nodos_grp_571_3 = _arbol_grp_571_3.get_nodes_in_group("heroes")
	for h in _nodos_grp_571_3:
		if is_instance_valid(h) and not h.is_queued_for_deletion() and h is Node2D:
			var d := global_position.distance_to((h as Node2D).global_position)
			if d < best_d:
				best_d = d
				best = h as Node2D
	return best

# MOVIMIENTO 1: Retrocede a distancia moderada y llama una oleada
func _movimiento_1_llamada_fondo() -> void:
	var tw = create_tween()
	_tween_fase2_actual = tw
	var ref_pos := global_position
	var heroe_cercano := _obtener_heroe_mas_cercano()
	if heroe_cercano != null:
		ref_pos = heroe_cercano.global_position
	var ang := randf() * TAU
	var pos_retorno := (ref_pos + Vector2(cos(ang), sin(ang)) * randf_range(220.0, 320.0)).clamp(Vector2(180.0, 180.0), Vector2(5580.0, 3060.0))
	tw.tween_property(self, "global_position", pos_retorno, 1.2 / multiplicador_cadencia_sup).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		_ejecutar_llamada_u_orden()
	)
	tw.tween_interval(1.5 / multiplicador_cadencia_sup)
	tw.tween_callback(func():
		en_movimiento_especial = false
		tiempo_patron_fase2 = randf_range(3.5, 5.0) / multiplicador_cadencia_sup
	)

# MOVIMIENTO 2: Caída precipitada cerca de los héroes en parábola
func _movimiento_2_caida_precipitada() -> void:
	var pos_inicio = global_position
	var ref_pos := global_position
	var heroe_cercano := _obtener_heroe_mas_cercano()
	if heroe_cercano != null:
		ref_pos = heroe_cercano.global_position
	var ang := randf() * TAU
	var pos_destino := (ref_pos + Vector2(cos(ang), sin(ang)) * randf_range(120.0, 260.0)).clamp(Vector2(180.0, 180.0), Vector2(5580.0, 3060.0))

	var pos_cumbre = (pos_inicio + pos_destino) * 0.5 + Vector2(0, -180)

	var tw = create_tween()
	_tween_fase2_actual = tw
	# Elevarse y caer en arco parabólico
	tw.tween_property(self, "global_position", pos_cumbre, 0.7 / multiplicador_cadencia_sup).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", pos_destino, 0.45 / multiplicador_cadencia_sup).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_impactar_suelo_y_crear_onda(pos_destino)
	)
	tw.tween_interval(1.2 / multiplicador_cadencia_sup)
	tw.tween_callback(func():
		en_movimiento_especial = false
		tiempo_patron_fase2 = randf_range(3.5, 5.0) / multiplicador_cadencia_sup
	)

func _impactar_suelo_y_crear_onda(pos_impacto: Vector2) -> void:
	var contenedor = get_parent()
	if contenedor == null: return

	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_xeno_cyst_caida"):
		GestorGlobal.reproducir_sfx_xeno_cyst_caida()

	# 1. Efecto visual de suelo quebrado (grietas con Line2D en cruz orgánica)
	for i in range(8):
		var grieta = Line2D.new()
		grieta.width = 3.0
		grieta.default_color = Color(0.12, 0.05, 0.08, 0.9)
		var dir = Vector2.RIGHT.rotated(i * (TAU / 8.0) + randf_range(-0.2, 0.2))
		var p1 = dir * randf_range(15, 25)
		var p2 = p1 + dir.rotated(randf_range(-0.4, 0.4)) * randf_range(20, 35)
		grieta.points = PackedVector2Array([Vector2.ZERO, p1, p2])
		grieta.global_position = pos_impacto
		contenedor.add_child(grieta)
		var tw_g = grieta.create_tween()
		tw_g.tween_interval(4.0)
		tw_g.tween_property(grieta, "modulate:a", 0.0, 1.5)
		tw_g.tween_callback(grieta.queue_free)

	# 2. Onda expansiva con perspectiva y profundidad isométrica (elipse translúcida con gradiente de desvanecimiento)
	var onda = Area2D.new()
	onda.collision_layer = 0
	onda.collision_mask = 2
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 10.0
	col.shape = shape
	onda.add_child(col)
	onda.global_position = pos_impacto
	contenedor.add_child(onda)

	# Elipse 2.5D con relación de aspecto de suelo arterial (scale.y = 0.52 para simular profundidad de perspectiva)
	var nodo_visual_onda = Node2D.new()
	nodo_visual_onda.scale = Vector2(1.0, 0.52)
	onda.add_child(nodo_visual_onda)

	# Aro exterior translúcido y brillante
	var aro_exterior = Line2D.new()
	aro_exterior.width = 10.0
	aro_exterior.default_color = Color(1.8, 0.25, 0.35, 0.65)
	var pts_ext: Array[Vector2] = []
	for a in range(33):
		var ang = a * (TAU / 32.0)
		pts_ext.append(Vector2(cos(ang), sin(ang)))
	aro_exterior.points = PackedVector2Array(pts_ext)
	nodo_visual_onda.add_child(aro_exterior)

	# Aro interior de pulso energético con mayor transparencia
	var aro_interior = Line2D.new()
	aro_interior.width = 5.0
	aro_interior.default_color = Color(1.9, 0.7, 0.8, 0.45)
	aro_interior.points = PackedVector2Array(pts_ext)
	nodo_visual_onda.add_child(aro_interior)

	# Disco semi-transparente de onda de choque
	var disco = Polygon2D.new()
	var pts_poly: Array[Vector2] = []
	for a in range(32):
		var ang = a * (TAU / 32.0)
		pts_poly.append(Vector2(cos(ang), sin(ang)))
	disco.polygon = PackedVector2Array(pts_poly)
	disco.color = Color(1.0, 0.15, 0.25, 0.18) # Muy translúcido
	nodo_visual_onda.add_child(disco)

	var radio_max_x: float = 1250.0
	var entidades_danadas: Array[Node] = []

	var tw_onda = create_tween()
	_tween_onda_actual = tw_onda
	tw_onda.tween_method(func(r: float):
		shape.radius = r
		var progreso: float = clampf(r / radio_max_x, 0.0, 1.0)
		var alfa_fade: float = 1.0 - progreso
		aro_exterior.scale = Vector2(r, r)
		aro_exterior.width = maxf(2.0, 14.0 * alfa_fade)
		aro_exterior.default_color.a = 0.9 * alfa_fade
		aro_interior.scale = Vector2(maxf(0.0, r * 0.82), maxf(0.0, r * 0.82))
		aro_interior.width = maxf(1.5, 8.0 * alfa_fade)
		aro_interior.default_color.a = 0.75 * alfa_fade
		disco.scale = Vector2(r, r)
		disco.color.a = 0.22 * alfa_fade

		# Colisiones en espacio elíptico (X con radio r, Y con radio r * 0.52 para simular profundidad real)
		var radio_y = r * 0.52
		var _arbol_grp_713_4 := get_tree()
		var heroes: Array[Node] = []
		if _arbol_grp_713_4 != null:
			heroes = _arbol_grp_713_4.get_nodes_in_group("heroes")
		for h in heroes:
			if is_instance_valid(h) and not (h in entidades_danadas):
				var delta_pos = h.global_position - pos_impacto
				var dist_elip = (delta_pos.x * delta_pos.x) / (r * r) + (delta_pos.y * delta_pos.y) / (radio_y * radio_y)
				if dist_elip <= 1.0:
					entidades_danadas.append(h)
					if h.has_method("recibir_dano"):
						h.recibir_dano(28.0 * escala_dano_sup)

		var nivel = _obtener_escena_actual()
		if nivel != null and "muro_defensa" in nivel and nivel.muro_defensa != null:
			var muro = nivel.muro_defensa
			if is_instance_valid(muro) and not (muro in entidades_danadas):
				var pos_m = muro.obtener_punto_ataque_cercano(pos_impacto) if muro.has_method("obtener_punto_ataque_cercano") else muro.global_position
				var delta_m = pos_m - pos_impacto
				var dist_elip_m = (delta_m.x * delta_m.x) / (r * r) + (delta_m.y * delta_m.y) / (radio_y * radio_y)
				if dist_elip_m <= 1.0:
					entidades_danadas.append(muro)
					if muro.has_method("recibir_dano"):
						muro.recibir_dano(32.0)
	, 10.0, radio_max_x, 1.1)
	tw_onda.parallel().tween_property(nodo_visual_onda, "modulate:a", 0.0, 1.1)
	tw_onda.tween_callback(onda.queue_free)

# MOVIMIENTO 3: Rayo rojo grueso continuo que persigue al héroe con velocidad finita y destruye el suelo
func _movimiento_3_rayo_persecutor() -> void:
	heroe_objetivo_rayo = _buscar_heroe_mas_cercano()
	if heroe_objetivo_rayo == null:
		en_movimiento_especial = false
		tiempo_patron_fase2 = 2.0 / multiplicador_cadencia_sup
		return

	duracion_rayo_restante = 6.0
	tiempo_entre_tics_rayo = 0.0
	tiempo_busqueda_objetivo_rayo = 0.0

	# El rayo impacta inicialmente en el suelo frente al jefe o hacia el héroe
	punto_impacto_suelo_rayo = global_position + Vector2(0, 80)

	# Brillo rojo en el ojo
	if luz_ojo_central:
		luz_ojo_central.color = Color(1.8, 0.1, 0.1, 1.0)
		luz_ojo_central.energy = 2.8

	if anim_bola and anim_bola.has_animation("ataque"):
		anim_bola.play("ataque")

	if rayo_ataque_linea:
		rayo_ataque_linea.width = 24.0 # Mucho más grueso
		rayo_ataque_linea.visible = true
	if rayo_ataque_nucleo:
		rayo_ataque_nucleo.width = 8.0 # Núcleo grueso blanco/rosado
		rayo_ataque_nucleo.visible = true
	if rayos_secundarios:
		rayos_secundarios.width = 4.0
		rayos_secundarios.visible = true

	if GestorGlobal != null and GestorGlobal.has_method("iniciar_sfx_xeno_cyst_rayo"):
		GestorGlobal.iniciar_sfx_xeno_cyst_rayo()

func _obtener_escena_actual() -> Node:
	if not is_inside_tree():
		return null
	var arbol: SceneTree = get_tree()
	return arbol.current_scene if arbol != null else null

func _procesar_rayo_persecutor(delta: float) -> void:
	duracion_rayo_restante -= delta

	# Re-evaluar continuamente el héroe vivo más cercano cada 0.5s para cambiar de objetivo si se aleja
	tiempo_busqueda_objetivo_rayo -= delta
	if tiempo_busqueda_objetivo_rayo <= 0.0:
		tiempo_busqueda_objetivo_rayo = 0.5 / multiplicador_cadencia_sup
		heroe_objetivo_rayo = _buscar_heroe_mas_cercano_a_posicion(punto_impacto_suelo_rayo)

	# El punto de impacto en el suelo viaja hacia el héroe objetivo con velocidad fija (145 px/s, más lento que los 200 px/s de Aura)
	var pos_destino_objetivo = punto_impacto_suelo_rayo
	if heroe_objetivo_rayo != null and is_instance_valid(heroe_objetivo_rayo):
		pos_destino_objetivo = heroe_objetivo_rayo.global_position

	punto_impacto_suelo_rayo = punto_impacto_suelo_rayo.move_toward(pos_destino_objetivo, velocidad_persecucion_rayo * delta)

	var origen = to_local(global_position + Vector2(0, -35))
	var destino = to_local(punto_impacto_suelo_rayo)

	# Actualizar geometría del rayo principal grueso
	if rayo_ataque_linea:
		rayo_ataque_linea.clear_points()
		rayo_ataque_linea.add_point(origen)
		rayo_ataque_linea.add_point(destino)

	if rayo_ataque_nucleo:
		rayo_ataque_nucleo.clear_points()
		rayo_ataque_nucleo.add_point(origen)
		rayo_ataque_nucleo.add_point(destino)

	# Pequeños rayos rojos eléctricos que rodean al rayo principal
	if rayos_secundarios:
		rayos_secundarios.clear_points()
		rayos_secundarios.add_point(origen)
		var pasos = 6
		for p in range(1, pasos):
			var t = float(p) / pasos
			var pt = origen.lerp(destino, t)
			var perp = (destino - origen).orthogonal().normalized()
			pt += perp * randf_range(-22.0, 22.0)
			rayos_secundarios.add_point(pt)
		rayos_secundarios.add_point(destino)

	# Daño y destrucción de suelo periódica
	tiempo_entre_tics_rayo -= delta
	if tiempo_entre_tics_rayo <= 0.0:
		tiempo_entre_tics_rayo = 0.25 / multiplicador_cadencia_sup
		# Destruir el suelo en el punto de contacto
		_dejar_marca_suelo_destruido(punto_impacto_suelo_rayo)

		# Dañar a cualquier héroe que esté colisionando con el punto de impacto del rayo (radio 32 px)
		var _arbol_grp_831_5 := get_tree()
		var heroes: Array[Node] = []
		if _arbol_grp_831_5 != null:
			heroes = _arbol_grp_831_5.get_nodes_in_group("heroes")
		for h in heroes:
			if is_instance_valid(h) and ("vida_actual" in h and h.vida_actual > 0.0):
				if punto_impacto_suelo_rayo.distance_to(h.global_position) <= 32.0:
					if h.has_method("recibir_dano"):
						h.recibir_dano(26.0 * escala_dano_sup)

	if duracion_rayo_restante <= 0.0:
		_finalizar_rayo_persecutor()

func aplicar_escalado_tiempo(mult_vida: float, mult_dano: float, mult_vel: float, bono_defensa: float, mult_cadencia: float = 1.0) -> void:
	vida_maxima = snapped(vida_maxima * mult_vida, 1.0)
	vida_actual = vida_maxima
	poder_ataque = snapped(poder_ataque * mult_dano, 0.5)
	escala_dano_sup = mult_dano
	defensa = snapped(defensa + bono_defensa, 0.5)
	velocidad_persecucion_rayo = snapped(velocidad_persecucion_rayo * minf(1.5, mult_vel), 1.0)
	# Reduce los temporizadores actuales y conserva el factor para los próximos ciclos de sus patrones.
	multiplicador_cadencia_sup = clampf(mult_cadencia, 1.0, 1.0 / 0.65)
	var factor_tiempo: float = 1.0 / multiplicador_cadencia_sup
	temporizador_orden_ataque *= factor_tiempo
	temporizador_ataque_heroe_ojo *= factor_tiempo
	temporizador_reubicacion_fase1 *= factor_tiempo
	tiempo_patron_fase2 *= factor_tiempo
	tiempo_entre_tics_rayo *= factor_tiempo
	tiempo_busqueda_objetivo_rayo *= factor_tiempo
	if barra_vida != null:
		barra_vida.max_value = vida_maxima
		barra_vida.value = vida_actual


func _dejar_marca_suelo_destruido(pos_mundo: Vector2) -> void:
	var contenedor = get_parent()
	if contenedor == null: return
	var marca = Polygon2D.new()
	marca.polygon = PackedVector2Array([Vector2(-6, -4), Vector2(6, -4), Vector2(7, 5), Vector2(-5, 5)])
	marca.color = Color(0.2, 0.04, 0.04, 0.85)
	marca.global_position = pos_mundo
	contenedor.add_child(marca)
	var tw = marca.create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(marca, "modulate:a", 0.0, 1.0)
	tw.tween_callback(marca.queue_free)

func _finalizar_rayo_persecutor() -> void:
	duracion_rayo_restante = 0.0
	if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_xeno_cyst_rayo"):
		GestorGlobal.detener_sfx_xeno_cyst_rayo(true)
	if rayo_ataque_linea: rayo_ataque_linea.visible = false
	if rayo_ataque_nucleo: rayo_ataque_nucleo.visible = false
	if rayos_secundarios: rayos_secundarios.visible = false
	if luz_ojo_central:
		luz_ojo_central.energy = 0.0

	if anim_bola and anim_bola.has_animation("flotando"):
		anim_bola.play("flotando")

	en_movimiento_especial = false
	tiempo_patron_fase2 = randf_range(3.5, 5.0) / multiplicador_cadencia_sup


func _exit_tree() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("detener_sfx_xeno_cyst_rayo"):
		GestorGlobal.detener_sfx_xeno_cyst_rayo(false)
	super._exit_tree()

func _buscar_heroe_mas_cercano() -> Node:
	return _buscar_heroe_mas_cercano_a_posicion(global_position)

func _buscar_heroe_mas_cercano_a_posicion(pos_origen: Vector2) -> Node:
	var arbol := get_tree()
	if arbol == null:
		return null
	var heroes = arbol.get_nodes_in_group("heroes")
	var mas_cercano: Node = null
	var min_dist: float = 999999.0
	for h in heroes:
		if is_instance_valid(h) and ("vida_actual" not in h or h.vida_actual > 0.0):
			var d = pos_origen.distance_to(h.global_position)
			if d < min_dist:
				min_dist = d
				mas_cercano = h
	return mas_cercano
