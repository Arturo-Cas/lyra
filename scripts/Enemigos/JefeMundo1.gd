# ==============================================================================
# SCRIPT DEL JEFE DEL MUNDO 1: JefeMundo1.gd
# ==============================================================================
# Controla el comportamiento y las estadísticas del Primer Jefe del Mundo 1.
# Hereda de Enemigo.gd, cumpliendo las reglas didácticas y de arquitectura en español:
# - Gran tamaño y presencia imponente en pantalla.
# - Gran reserva de vida y alto poder de ataque.
# - Fase de furia al descender al 50% de su vida máxima.
# - Ataque a distancia periódico: abre la boca y dispara un cúmulo de espinas
#   en parábola hacia un héroe aleatorio, dejando un charco de espinas y baba verde
#   que ralentiza y daña con el tiempo a los héroes que lo pisen.
# ==============================================================================
extends "res://scripts/Enemigo.gd"

# --- CONFIGURACIONES DEL JEFE ---
@export_group("Configuración de Jefe")
## Título visual o nombre descriptivo del jefe patógeno.
@export var titulo_jefe: String = "Megacariocito Aberrante"

## Intervalo en segundos entre cada ataque a distancia de espinas.
@export var intervalo_ataque_distancia: float = 6.0

## Escena del proyectil parabólico con espinas y baba verde oscuro.
@export var escena_proyectil_espinas: PackedScene = preload("res://escenas/Efectos/ProyectilCumuloEspinas.tscn")

## Bandera de control para activar la fase de furia una sola vez.
var en_furia: bool = false

## Temporizador regresivo para el ataque a distancia de espinas.
var temporizador_ataque_distancia: float = 4.0

## Indica si el jefe está ocupado realizando la animación de ataque a distancia.
var ejecutando_ataque_distancia: bool = false

# --- REFERENCIAS A NODOS HIJOS ---
@onready var reproductor_animacion: AnimationPlayer = $AnimationPlayer
@onready var sprite_jefe: Sprite2D = $SpriteEnemigo

func _ready() -> void:
	# Asignamos estadísticas base de jefe de mundo:
	nombre_enemigo = titulo_jefe
	vida_maxima = 850.0
	vida_actual = vida_maxima
	poder_ataque = 28.0
	velocidad_movimiento = 55.0
	experiencia_al_morir = 150
	alcance_ataque = 55.0
	
	# Invocamos la inicialización del script padre (Enemigo.gd):
	super._ready()
	
	# Conectamos señal de fin de animación para volver a caminar/idle:
	if reproductor_animacion != null:
		reproductor_animacion.animation_finished.connect(_al_terminar_animacion)
		if reproductor_animacion.has_animation("caminar"):
			reproductor_animacion.play("caminar")

func _physics_process(delta: float) -> void:
	if vida_actual <= 0.0 or is_queued_for_deletion():
		return
		
	# Si está ejecutando la animación de ataque a distancia, se queda inmóvil en el sitio:
	if ejecutando_ataque_distancia:
		velocity = Vector2.ZERO
		return
		
	# Procesar temporizador de ataque a distancia:
	temporizador_ataque_distancia -= delta
	if temporizador_ataque_distancia <= 0.0:
		temporizador_ataque_distancia = intervalo_ataque_distancia * (0.75 if en_furia else 1.0)
		_iniciar_ataque_distancia()
		return
		
	super._physics_process(delta)

## Inicia la animación de apertura de boca y ataque a distancia
func _iniciar_ataque_distancia() -> void:
	var heroes_vivos: Array[Node] = _obtener_heroes_vivos()
	if heroes_vivos.is_empty():
		return
		
	ejecutando_ataque_distancia = true
	velocity = Vector2.ZERO
	esta_moviendose = false
	
	if reproductor_animacion != null and reproductor_animacion.has_animation("ataque_distancia"):
		reproductor_animacion.play("ataque_distancia")

## Llamado por track de método en la animación cuando el jefe abre la boca al máximo
func disparar_cumulo_espinas() -> void:
	if escena_proyectil_espinas == null:
		return
		
	var heroes_vivos: Array[Node] = _obtener_heroes_vivos()
	if heroes_vivos.is_empty():
		return
		
	# Selección de un héroe COMPLETAMENTE ALEATORIO (independiente del objetivo de persecución):
	var heroe_aleatorio: Node2D = heroes_vivos.pick_random() as Node2D
	if heroe_aleatorio == null:
		return
		
	var nuevo_proyectil = escena_proyectil_espinas.instantiate()
	if nuevo_proyectil != null:
		# Añadimos el proyectil al nivel (padre del jefe o contenedor de entidades)
		get_parent().add_child(nuevo_proyectil)
		
		# Punto de origen: la boca del jefe (~40 px por encima de su base)
		var punto_boca: Vector2 = global_position + Vector2(0.0, -42.0)
		var punto_destino: Vector2 = heroe_aleatorio.global_position
		
		nuevo_proyectil.configurar_tiro(punto_boca, punto_destino)
		print("[JefeMundo1] ¡Arroja cúmulo de espinas desde la boca hacia %s en: %s!" % [heroe_aleatorio.name, punto_destino])

func _al_terminar_animacion(nombre_anim: StringName) -> void:
	if nombre_anim == &"ataque_distancia":
		ejecutando_ataque_distancia = false
		if reproductor_animacion != null and reproductor_animacion.has_animation("caminar"):
			reproductor_animacion.play("caminar")

func _obtener_heroes_vivos() -> Array[Node]:
	var lista_vivos: Array[Node] = []
	var nodos = get_tree().get_nodes_in_group("heroes")
	for h in nodos:
		if h is CharacterBody2D and is_instance_valid(h) and not h.is_queued_for_deletion():
			if "vida_actual" in h and h.vida_actual > 0.0:
				lista_vivos.append(h)
	return lista_vivos

func recibir_dano(cantidad: float, atacante_heroe = null) -> void:
	super.recibir_dano(cantidad, atacante_heroe)
	
	# Activación de fase 2 / furia si la vida desciende por debajo de la mitad (50%):
	if not en_furia and vida_actual <= (vida_maxima * 0.5):
		en_furia = true
		_activar_fase_furia()

func _activar_fase_furia() -> void:
	# En fase de furia el jefe acelera su paso, aumenta ataque e intensifica su cadencia a distancia:
	velocidad_movimiento = 85.0
	poder_ataque = 36.0
	if sprite_jefe != null:
		var tween_furia: Tween = create_tween()
		tween_furia.tween_property(sprite_jefe, "modulate", Color(1.3, 0.6, 0.6, 1.0), 0.5)
