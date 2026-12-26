# ==============================================================================
# SCRIPT DEL PROYECTIL ORGÁNICO: ProyectilOrganico.gd
# ==============================================================================
# Este script controla el proyectil disparado por la ballesta celular de Lyra
# en su modo de combate a distancia.
# Hereda de Area2D para detectar colisiones espaciales contra patógenos (Capa 3).
# ==============================================================================
extends Area2D

# --- DEFINICIÓN DE SEÑALES ---
# Qué hace: Notifica cuando la saeta orgánica impacta contra una entidad patógena.
# Para qué sirve: Desencadenar efectos visuales, sonoros o registros de combate.
signal impacto_realizado(enemigo: Node2D, posicion_impacto: Vector2)

# --- CONFIGURACIONES DE VUELO Y COMBATE ---
## Velocidad de desplazamiento de la saeta en píxeles por segundo.
@export var velocidad_vuelo: float = 520.0

## Alcance máximo en píxeles que puede viajar antes de desintegrarse.
@export var distancia_maxima: float = 1200.0

## Cantidad de daño directo que inflige el proyectil al impactar.
var dano_impacto: float = 18.0

## Vector normalizado que define la trayectoria balística.
var direccion_vuelo: Vector2 = Vector2.RIGHT

## Distancia acumulada recorrida en el fotograma actual.
var distancia_recorrida: float = 0.0

## Bandera que indica si este disparo corresponde al 3er golpe (retroceso y aturdimiento).
var es_tercer_golpe: bool = false

## Bandera que indica si el disparo porta la toxina (durante la habilidad "Desatada").
var aplica_veneno: bool = false

## Bandera para la evolución "Lluvia Perforante": atraviesa enemigos sin destruirse al impactar.
var perforante: bool = false
var _enemigos_impactados_perforante: Dictionary = {}

## Bandera que indica si el proyectil fue disparado en estado "Desatada" (muta el haz a rojo brillante).
var modo_desatada: bool = false

## Referencia al héroe emisor del proyectil para aplicar robo de vida y efectos pasivos al impactar.
var heroe_emisor: CharacterBody2D = null

## Posición o nodo objetivo al que fue disparado el proyectil (para evitar impacto prematuro en jefes de gran colisión)
var objetivo_fijado: Node2D = null
var pos_inicial: Vector2 = Vector2.ZERO
var distancia_minima_impacto_jefe: float = 0.0

# --- REFERENCIAS A NODOS HIJOS ---
@onready var colision_proyectil: CollisionShape2D = $ColisionProyectil
@onready var linea_visual: Line2D = $LineaVisual
@onready var nucleo_organico: Line2D = $NucleoOrganico


# ==============================================================================
# CICLO DE VIDA: _ready()
# ==============================================================================
func _ready() -> void:
	# Asegurar que el proyectil se dibuje por encima de fondos, pisos y jefes
	z_index = 15
	z_as_relative = false

	# Capa de detección física:
	# collision_layer = 0 (el proyectil no bloquea a nadie físicamente).
	# collision_mask = 4 (Capa 3 de Godot: "Enemigos", en binario 0b0100 = 4).
	collision_layer = 0
	collision_mask = 4

	# Conectamos el evento nativo de superposición para cuerpos (CharacterBody2D) y áreas (Area2D como minas):
	if not body_entered.is_connected(_al_impactar_cuerpo):
		body_entered.connect(_al_impactar_cuerpo)
	if not area_entered.is_connected(_al_impactar_cuerpo):
		area_entered.connect(_al_impactar_cuerpo)

	# Actualizamos los colores visuales según los modificadores de combate:
	actualizar_apariencia_proyectil()


# ==============================================================================
# BUCLE DE FÍSICA: _physics_process(delta)
# ==============================================================================
func _physics_process(delta: float) -> void:
	var paso: float = velocidad_vuelo * delta
	global_position += direccion_vuelo * paso
	distancia_recorrida += paso

	# Si disparamos contra una extremidad colosal del jefe y ya alcanzamos la distancia mínima visible,
	# verificamos si estamos superpuestos con ella para resolver el impacto garantizado
	# (ya que body_entered solo se dispara una vez al cruzar el borde exterior).
	if distancia_minima_impacto_jefe > 0.0 and distancia_recorrida >= distancia_minima_impacto_jefe:
		if objetivo_fijado != null and is_instance_valid(objetivo_fijado):
			var dist_centro: float = global_position.distance_to(objetivo_fijado.global_position)
			# Si estamos dentro del área o cerca del blanco
			if dist_centro <= 180.0 or (has_overlapping_bodies() and objetivo_fijado in get_overlapping_bodies()):
				_al_impactar_cuerpo(objetivo_fijado)
				return

	# Si sobrepasa la distancia máxima efectiva, se desintegra:
	if distancia_recorrida >= distancia_maxima:
		queue_free()


# ==============================================================================
# DISPARO INICIALIZADOR: disparar(...)
# ==============================================================================
# Qué hace: Configura las variables balísticas y de pasivas antes de iniciar el vuelo.
# Para qué sirve: Recibir el daño, la dirección y si es el 3er ataque o está en modo Desatada.
func disparar(origen: Vector2, direccion: Vector2, dano: float, es_tercero: bool, con_veneno: bool, esta_desatada: bool = false, emisor: CharacterBody2D = null, objetivo: Node2D = null) -> void:
	global_position = origen
	pos_inicial = origen
	direccion_vuelo = direccion.normalized()
	dano_impacto = dano
	es_tercer_golpe = es_tercero
	aplica_veneno = con_veneno
	modo_desatada = esta_desatada or con_veneno
	heroe_emisor = emisor
	objetivo_fijado = objetivo
	rotation = direccion_vuelo.angle()

	# Si disparamos contra una extremidad colosal del jefe final, calculamos una distancia mínima de vuelo
	# para que el proyectil viaje visiblemente hacia ella y no sea devorado instantáneamente en el frame 0
	# por la gigantesca caja de colisión del jefe superpuesta con el jugador.
	if objetivo != null and is_instance_valid(objetivo) and ("es_extremidad_jefe" in objetivo and objetivo.es_extremidad_jefe):
		var pos_centro_colision: Vector2 = objetivo.global_position
		if objetivo.has_node("ColisionFisicaTentaculo"):
			pos_centro_colision = objetivo.get_node("ColisionFisicaTentaculo").global_position
		elif objetivo.has_node("ColisionFisicaGarra"):
			pos_centro_colision = objetivo.get_node("ColisionFisicaGarra").global_position
		elif objetivo.has_node("ColisionVortice"):
			pos_centro_colision = objetivo.get_node("ColisionVortice").global_position

		var dist_al_objetivo: float = origen.distance_to(pos_centro_colision)
		distancia_minima_impacto_jefe = clampf(dist_al_objetivo * 0.45, 40.0, 300.0)
	else:
		distancia_minima_impacto_jefe = 0.0

	actualizar_apariencia_proyectil()


# ==============================================================================
# RETROALIMENTACIÓN VISUAL: actualizar_apariencia_proyectil()
# ==============================================================================
# Qué hace: Modifica la escala y paleta de colores del proyectil según sus propiedades activas.
# Para qué sirve: Que el jugador distinga claramente a simple vista si el disparo lleva veneno o aturdimiento.
func actualizar_apariencia_proyectil() -> void:
	if linea_visual == null:
		return

	if modo_desatada:
		# --- VERSIÓN DESATADA: ROJO CARMESÍ BRILLANTE ---
		# En estado Desatada, la saeta y su rastro en Line2D mutan automáticamente a color rojo brillante bio-energético
		if es_tercer_golpe:
			# Tercer disparo en Desatada: Saeta pesada de energía letal carmesí intenso (HDR bloom)
			linea_visual.width = 6.0
			linea_visual.default_color = Color(2.2, 0.2, 0.35, 1.0)
			if nucleo_organico != null:
				nucleo_organico.width = 3.0
				nucleo_organico.default_color = Color(1.2, 1.0, 0.9, 1.0)
		else:
			# Disparo estándar en Desatada: Rastro rojo brillante con núcleo incandescente
			linea_visual.width = 5.0
			linea_visual.default_color = Color(2.0, 0.15, 0.25, 1.0)
			if nucleo_organico != null:
				nucleo_organico.width = 2.5
				nucleo_organico.default_color = Color(1.2, 0.9, 0.9, 1.0)
	elif es_tercer_golpe:
		# 3er Ataque normal: Saeta bio-energética más gruesa con tinte celeste/dorado de impacto pesado:
		linea_visual.width = 5.5
		linea_visual.default_color = Color(0.5, 1.1, 1.6, 1.0)
		if nucleo_organico != null:
			nucleo_organico.width = 2.8
			nucleo_organico.default_color = Color(1.2, 1.1, 0.7, 1.0)
	elif aplica_veneno:
		# Toxina bio-celular aislada: Tinte verde ácido
		linea_visual.width = 4.8
		linea_visual.default_color = Color(0.4, 1.6, 0.8, 1.0)
		if nucleo_organico != null:
			nucleo_organico.width = 2.4
			nucleo_organico.default_color = Color(1.4, 0.5, 1.3, 1.0)
	else:
		# Disparo normal de ballesta orgánica: Tinte cian biológico natural de alta visibilidad:
		linea_visual.width = 4.5
		linea_visual.default_color = Color(0.3, 1.0, 1.6, 1.0)
		if nucleo_organico != null:
			nucleo_organico.width = 2.2
			nucleo_organico.default_color = Color(1.2, 1.2, 1.2, 1.0)


# ==============================================================================
# RESOLUCIÓN DE IMPACTO: _al_impactar_cuerpo(cuerpo)
# ==============================================================================
# Qué hace: Aplica el daño y los efectos alterados al enemigo impactado y libera la saeta.
# Para qué sirve: Ejecutar la mecánica de knockback + aturdimiento (cada 3er disparo) o veneno (Desatada).
func _al_impactar_cuerpo(cuerpo: Node2D) -> void:
	if (cuerpo is CharacterBody2D or cuerpo is Area2D) and cuerpo.is_in_group("enemigos"):
		# Si el impacto es contra una extremidad colosal del jefe final y el proyectil aún no
		# ha recorrido la distancia mínima visible hacia ella, ignoramos la colisión prematura
		# para permitir que el proyectil viaje en el aire visiblemente hacia el objetivo.
		var es_jefe: bool = ("es_extremidad_jefe" in cuerpo and cuerpo.es_extremidad_jefe)
		if es_jefe and distancia_minima_impacto_jefe > 0.0 and distancia_recorrida < distancia_minima_impacto_jefe:
			return
		if perforante:
			var id_cuerpo: int = cuerpo.get_instance_id()
			if _enemigos_impactados_perforante.has(id_cuerpo):
				return
			_enemigos_impactados_perforante[id_cuerpo] = true

		# 1. Aplicamos el daño ofensivo directo al patógeno (con cálculo de impacto crítico si corresponde):
		var dano_final: float = dano_impacto
		if heroe_emisor != null and is_instance_valid(heroe_emisor) and heroe_emisor.has_method("calcular_dano_con_critico"):
			dano_final = heroe_emisor.calcular_dano_con_critico(dano_impacto, cuerpo.global_position)

		if cuerpo.has_method("recibir_dano"):
			cuerpo.recibir_dano(dano_final, heroe_emisor)

		# 2. Robo de vida pasivo por impacto exitoso del proyectil:
		if heroe_emisor != null and is_instance_valid(heroe_emisor):
			if heroe_emisor.has_method("aplicar_robo_de_vida"):
				heroe_emisor.aplicar_robo_de_vida(dano_final)

		# 3. Pasiva de 3er Ataque a distancia: Retroceso (knockback) y Aturdimiento breve:
		if es_tercer_golpe:
			if cuerpo.has_method("aplicar_retroceso"):
				# Empuje en la misma dirección vectorial del proyectil:
				cuerpo.aplicar_retroceso(direccion_vuelo * 170.0)
			if cuerpo.has_method("aplicar_aturdimiento"):
				# Aturdimiento breve de 1.0 segundo:
				cuerpo.aplicar_aturdimiento(1.0)
			print("[ProyectilOrganico] ¡Tercer ataque de ballesta conectó! Retroceso + Aturdimiento a: ", cuerpo.name)

		# 4. Pasiva de Veneno si está en estado Desatada:
		if aplica_veneno:
			if cuerpo.has_method("aplicar_veneno"):
				cuerpo.aplicar_veneno(16.0, 3.5)
			print("[ProyectilOrganico] ¡Disparo envenenado de Lyra Desatada intoxicó a: ", cuerpo.name)

		# 5. Efecto Legendario Rango: Rayo Conductor de Plasma Encadenado (Colimador Cuántico de ADN)
		if heroe_emisor != null and is_instance_valid(heroe_emisor):
			var bono_rayo: float = float(heroe_emisor.get("bono_rayo_plasma"))
			if bono_rayo > 0.0:
				var tirada_plasma: float = randf() * 100.0
				if tirada_plasma <= bono_rayo:
					_encadenar_rayo_plasma(cuerpo)

		# Notificamos la señal de impacto y destruimos el proyectil (salvo si es perforante):
		impacto_realizado.emit(cuerpo, global_position)
		if not perforante:
			queue_free()


## Busca el enemigo más cercano al objetivo impactado y dispara un relámpago de plasma que lo electrocuta
func _encadenar_rayo_plasma(enemigo_impactado: Node2D) -> void:
	if enemigo_impactado == null or not is_instance_valid(enemigo_impactado):
		return

	var arbol = get_tree()
	if arbol == null:
		return

	var lista_enemigos = arbol.get_nodes_in_group("enemigos")
	var siguiente_blanco: Node2D = null
	var distancia_minima: float = 240.0 # Rango de salto del rayo de plasma
	var pos_origen: Vector2 = enemigo_impactado.global_position

	for otro in lista_enemigos:
		if (otro is CharacterBody2D or otro is Area2D) and is_instance_valid(otro) and otro != enemigo_impactado and not otro.is_queued_for_deletion():
			if "vida_actual" in otro and otro.vida_actual > 0.0:
				var d: float = pos_origen.distance_to(otro.global_position)
				if d < distancia_minima:
					distancia_minima = d
					siguiente_blanco = otro

	if siguiente_blanco != null:
		var pos_destino: Vector2 = siguiente_blanco.global_position
		var dano_rayo: float = dano_impacto * 0.75 # 75% del daño del impacto directo

		if siguiente_blanco.has_method("recibir_dano"):
			siguiente_blanco.recibir_dano(dano_rayo, heroe_emisor)

		# Efecto visual de rayo de plasma relampagueante (Line2D procedural)
		_dibujar_rayo_plasma_visual(pos_origen, pos_destino)
		print("[Colimador Cuántico] ¡Rayo de plasma encadenado saltó de %s a %s causando %.1f de daño!" % [
			enemigo_impactado.name, siguiente_blanco.name, dano_rayo
		])


## Dibuja un haz de plasma zigzagueante con brillo cian/eléctrico entre dos puntos
func _dibujar_rayo_plasma_visual(inicio: Vector2, fin: Vector2) -> void:
	var arbol_raiz: SceneTree = get_tree()
	var escena_raiz = arbol_raiz.current_scene if arbol_raiz != null else null
	if escena_raiz == null:
		return

	var linea_plasma: Line2D = Line2D.new()
	linea_plasma.z_index = 6
	linea_plasma.width = 3.5
	linea_plasma.default_color = Color(0.3, 1.8, 2.5, 1.0) # Cian neón eléctrico sobre-saturado

	# Trazado procedural tipo rayo eléctrico con perturbación aleatoria (jitter)
	var puntos: PackedVector2Array = PackedVector2Array()
	var segmentos: int = 5
	var normal: Vector2 = (fin - inicio).orthogonal().normalized()
	puntos.append(inicio)
	for i in range(1, segmentos):
		var t: float = float(i) / float(segmentos)
		var p_base: Vector2 = inicio.lerp(fin, t)
		var offset_jitter: Vector2 = normal * randf_range(-10.0, 10.0)
		puntos.append(p_base + offset_jitter)
	puntos.append(fin)

	linea_plasma.points = puntos
	escena_raiz.add_child(linea_plasma)

	# Número flotante distintivo de daño eléctrico
	var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
	if script_num != null and script_num.has_method("crear_texto"):
		script_num.crear_texto(escena_raiz, fin + Vector2(0.0, -22.0), "⚡ RAYO PLASMA", Color(0.4, 2.0, 2.5), 11)

	# Chispas de impacto eléctrico
	var script_impacto = load("res://scripts/Efectos/EfectoImpacto.gd")
	if script_impacto != null and script_impacto.has_method("crear_impacto"):
		script_impacto.crear_impacto(escena_raiz, fin, Color(0.4, 1.8, 2.5), 10)

	# Desvanecimiento rápido con Tween
	var tw = linea_plasma.create_tween()
	tw.tween_property(linea_plasma, "modulate:a", 0.0, 0.22)
	tw.tween_callback(linea_plasma.queue_free)
