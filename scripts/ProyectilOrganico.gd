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
signal impacto_realizado(enemigo: CharacterBody2D, posicion_impacto: Vector2)

# --- CONFIGURACIONES DE VUELO Y COMBATE ---
## Velocidad de desplazamiento de la saeta en píxeles por segundo.
@export var velocidad_vuelo: float = 520.0

## Alcance máximo en píxeles que puede viajar antes de desintegrarse.
@export var distancia_maxima: float = 400.0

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

## Bandera que indica si el proyectil fue disparado en estado "Desatada" (muta el haz a rojo brillante).
var modo_desatada: bool = false

## Referencia al héroe emisor del proyectil para aplicar robo de vida y efectos pasivos al impactar.
var heroe_emisor: CharacterBody2D = null

# --- REFERENCIAS A NODOS HIJOS ---
@onready var colision_proyectil: CollisionShape2D = $ColisionProyectil
@onready var linea_visual: Line2D = $LineaVisual
@onready var nucleo_organico: Line2D = $NucleoOrganico


# ==============================================================================
# CICLO DE VIDA: _ready()
# ==============================================================================
func _ready() -> void:
	# Capa de detección física:
	# collision_layer = 0 (el proyectil no bloquea a nadie físicamente).
	# collision_mask = 4 (Capa 3 de Godot: "Enemigos", en binario 0b0100 = 4).
	collision_layer = 0
	collision_mask = 4

	# Conectamos el evento nativo de superposición:
	if not body_entered.is_connected(_al_impactar_cuerpo):
		body_entered.connect(_al_impactar_cuerpo)

	# Actualizamos los colores visuales según los modificadores de combate:
	actualizar_apariencia_proyectil()


# ==============================================================================
# BUCLE DE FÍSICA: _physics_process(delta)
# ==============================================================================
func _physics_process(delta: float) -> void:
	var paso: float = velocidad_vuelo * delta
	global_position += direccion_vuelo * paso
	distancia_recorrida += paso

	# Si sobrepasa la distancia máxima efectiva, se desintegra:
	if distancia_recorrida >= distancia_maxima:
		queue_free()


# ==============================================================================
# DISPARO INICIALIZADOR: disparar(...)
# ==============================================================================
# Qué hace: Configura las variables balísticas y de pasivas antes de iniciar el vuelo.
# Para qué sirve: Recibir el daño, la dirección y si es el 3er ataque o está en modo Desatada.
func disparar(origen: Vector2, direccion: Vector2, dano: float, es_tercero: bool, con_veneno: bool, esta_desatada: bool = false, emisor: CharacterBody2D = null) -> void:
	global_position = origen
	direccion_vuelo = direccion.normalized()
	dano_impacto = dano
	es_tercer_golpe = es_tercero
	aplica_veneno = con_veneno
	modo_desatada = esta_desatada or con_veneno
	heroe_emisor = emisor
	rotation = direccion_vuelo.angle()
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
			linea_visual.width = 4.8
			linea_visual.default_color = Color(1.8, 0.15, 0.25, 1.0)
			if nucleo_organico != null:
				nucleo_organico.width = 2.0
				nucleo_organico.default_color = Color(1.0, 0.9, 0.8, 1.0)
		else:
			# Disparo estándar en Desatada: Rastro rojo brillante con núcleo incandescente
			linea_visual.width = 3.6
			linea_visual.default_color = Color(1.6, 0.1, 0.2, 1.0)
			if nucleo_organico != null:
				nucleo_organico.width = 1.6
				nucleo_organico.default_color = Color(1.0, 0.8, 0.8, 1.0)
	elif es_tercer_golpe:
		# 3er Ataque normal: Saeta bio-energética más gruesa con tinte celeste/dorado de impacto pesado:
		linea_visual.width = 4.5
		linea_visual.default_color = Color(0.4, 0.9, 1.3, 1.0)
		if nucleo_organico != null:
			nucleo_organico.width = 1.5
			nucleo_organico.default_color = Color(1.0, 0.95, 0.6, 1.0)
	elif aplica_veneno:
		# Toxina bio-celular aislada: Tinte verde ácido
		linea_visual.width = 3.5
		linea_visual.default_color = Color(0.3, 1.3, 0.6, 1.0)
		if nucleo_organico != null:
			nucleo_organico.width = 1.5
			nucleo_organico.default_color = Color(1.2, 0.4, 1.1, 1.0)
	else:
		# Disparo normal de ballesta orgánica: Tinte cian biológico natural:
		linea_visual.width = 2.5
		linea_visual.default_color = Color(0.2, 0.75, 1.0, 0.9)
		if nucleo_organico != null:
			nucleo_organico.width = 1.5
			nucleo_organico.default_color = Color(1.0, 1.0, 1.0, 0.9)


# ==============================================================================
# RESOLUCIÓN DE IMPACTO: _al_impactar_cuerpo(cuerpo)
# ==============================================================================
# Qué hace: Aplica el daño y los efectos alterados al enemigo impactado y libera la saeta.
# Para qué sirve: Ejecutar la mecánica de knockback + aturdimiento (cada 3er disparo) o veneno (Desatada).
func _al_impactar_cuerpo(cuerpo: Node2D) -> void:
	if cuerpo is CharacterBody2D and cuerpo.is_in_group("enemigos"):
		# 1. Aplicamos el daño ofensivo directo al patógeno:
		if cuerpo.has_method("recibir_dano"):
			cuerpo.recibir_dano(dano_impacto, heroe_emisor)

		# 2. Robo de vida pasivo por impacto exitoso del proyectil:
		if heroe_emisor != null and is_instance_valid(heroe_emisor):
			if heroe_emisor.has_method("aplicar_robo_de_vida"):
				heroe_emisor.aplicar_robo_de_vida(dano_impacto)

		# 3. Pasiva de 3er Ataque a distancia: Retroceso (knockback) y Aturdimiento breve:
		if es_tercer_golpe:
			if cuerpo.has_method("aplicar_retroceso"):
				# Empuje en la misma dirección vectorial del proyectil:
				cuerpo.aplicar_retroceso(direccion_vuelo * 170.0)
			if cuerpo.has_method("aplicar_aturdimiento"):
				# Aturdimiento breve de 1.0 segundo:
				cuerpo.aplicar_aturdimiento(1.0)
			print("[ProyectilOrganico] ¡Tercer ataque de ballesta conectó! Retroceso + Aturdimiento a: ", cuerpo.name)

		# 3. Pasiva de Veneno si está en estado Desatada:
		if aplica_veneno:
			if cuerpo.has_method("aplicar_veneno"):
				cuerpo.aplicar_veneno(16.0, 3.5)
			print("[ProyectilOrganico] ¡Disparo envenenado de Lyra Desatada intoxicó a: ", cuerpo.name)

		# Notificamos la señal de impacto y destruimos el proyectil:
		impacto_realizado.emit(cuerpo as CharacterBody2D, global_position)
		queue_free()

