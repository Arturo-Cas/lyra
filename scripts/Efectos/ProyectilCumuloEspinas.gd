# ==============================================================================
# SCRIPT DEL PROYECTIL EN PARÁBOLA: ProyectilCumuloEspinas.gd
# ==============================================================================
# Controla el lanzamiento parabólico del cúmulo de espinas orgánicas con babas verde oscuro.
# Sale de la boca del Jefe del Mundo 1 y es proyectado hacia un héroe aleatorio:
# - Vuelo parabólico en arco (sube y luego desciende simulando gravedad).
# - Velocidad moderada permitiendo tiempo de reacción táctica al jugador.
# - Rota orgánicamente en el aire durante el vuelo.
# - Al impactar el suelo en las coordenadas objetivo, engendra el CharcoEspinas.
# ==============================================================================
extends Node2D

# --- REFERENCIAS Y CONFIGURACIÓN ---
@export var escena_charco: PackedScene = preload("res://escenas/Efectos/CharcoEspinas.tscn")
@export var altura_maxima_arco: float = 75.0 # Elevación máxima de la parábola
@export var velocidad_vuelo: float = 240.0    # Moderada para permitir esquivar

var posicion_origen: Vector2 = Vector2.ZERO
var posicion_destino: Vector2 = Vector2.ZERO
var tiempo_total_vuelo: float = 1.0
var tiempo_transcurrido: float = 0.0

@onready var sprite_proyectil: Sprite2D = $SpriteProyectil

func configurar_tiro(origen: Vector2, destino: Vector2) -> void:
	posicion_origen = origen
	posicion_destino = destino
	global_position = origen
	
	var distancia: float = origen.distance_to(destino)
	tiempo_total_vuelo = max(0.85, distancia / velocidad_vuelo)
	tiempo_transcurrido = 0.0

func _process(delta: float) -> void:
	if GestorGlobal != null and "crono_desatada_activa" in GestorGlobal and bool(GestorGlobal.get("crono_desatada_activa")):
		delta *= 0.22
	tiempo_transcurrido += delta
	var t: float = clampf(tiempo_transcurrido / tiempo_total_vuelo, 0.0, 1.0)
	
	# Desplazamiento lineal en X e Y plano:
	var pos_lineal: Vector2 = posicion_origen.lerp(posicion_destino, t)
	
	# Parábola de elevación en Y: 4 * t * (1 - t) vale 0 en t=0 y t=1, y 1 en t=0.5
	var arco_altura: float = 4.0 * t * (1.0 - t) * altura_maxima_arco
	global_position = pos_lineal - Vector2(0.0, arco_altura)
	
	# Rotación continua del proyectil en el aire
	if sprite_proyectil != null:
		sprite_proyectil.rotation += 8.0 * delta
		
	# Al culminar el vuelo e impactar el suelo:
	if t >= 1.0:
		_impactar_suelo()

func _impactar_suelo() -> void:
	if escena_charco != null:
		var nuevo_charco = escena_charco.instantiate() as Area2D
		if nuevo_charco != null:
			# Lo añadimos al árbol (en el nivel / entidades)
			get_parent().add_child(nuevo_charco)
			nuevo_charco.global_position = posicion_destino
			print("[ProyectilCumuloEspinas] ¡Impacto en el suelo! Charco de espinas desplegado en: ", posicion_destino)
	
	queue_free()
