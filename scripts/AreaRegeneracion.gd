# ==============================================================================
# SCRIPT DEL ÁREA DE REGENERACIÓN: AreaRegeneracion.gd
# ==============================================================================
# Este script controla el campo celular bio-regenerativo generado por Aura.
# Hereda de Area2D, permitiendo detectar héroes aliados dentro de su radio
# e impartir pulsos periódicos de curación durante su tiempo de vida activo.
# ==============================================================================
extends Area2D

# --- DEFINICIÓN DE SEÑALES ---
# Qué hace: Declara señales para eventos de regeneración y finalización del área.
# Para qué sirve: Notificar a otros nodos y sistemas visuales/auditivos cuando un aliado es curado.
# Cómo funciona: Se emite pasando la referencia del héroe curado y los puntos de salud restaurados.
signal aliado_curado(heroe: CharacterBody2D, puntos_salud: float)
signal area_expirada(posicion_area: Vector2)

# --- VARIABLES CONFIGURABLES DE LA REGENERACIÓN ---
# Qué hace: Define la duración, radio, cadencia de curación y cantidad de salud recuperada.
# Para qué sirve: Calibrar balance y efectividad del soporte de Aura.
# Cómo funciona: Temporizadores numéricos que se descuentan en el ciclo de física.

## Duración total en segundos que el área curativa permanece activa en el escenario.
@export var duracion_total: float = 6.0

## Radio en píxeles del círculo de regeneración.
@export var radio_regeneracion: float = 110.0

## Cantidad de puntos de vida que restaura a cada aliado por pulso.
@export var curacion_por_pulso: float = 8.0

## Intervalo en segundos entre cada pulso sucesivo de curación.
@export var intervalo_pulso: float = 1.0

## Temporizador que cuenta el tiempo restante total del área antes de expirar.
var tiempo_restante: float = 6.0

## Temporizador que mide la cuenta regresiva para el siguiente pulso curativo.
var temporizador_pulso: float = 0.0

# --- REFERENCIAS A NODOS HIJOS (ESTRUCTURA EN ESPAÑOL) ---
@onready var colision_area: CollisionShape2D = $ColisionArea
@onready var anillo_visual: Line2D = $AnilloVisual


# ==============================================================================
# CICLO DE VIDA: _ready()
# ==============================================================================
# Qué hace: Configura las capas físicas de detección y prepara la visualización del círculo.
# Para qué sirve: Garantizar que el área solo interactúe con los héroes aliados (Capa 2: Heroes).
# Cómo funciona:
# 1. Configura collision_layer = 0 y collision_mask = 2 (Capa 2: Heroes).
# 2. Inicializa los temporizadores y la forma geométrica del colisionador si existe.
func _ready() -> void:
	# Capa 2: Heroes (0b0010 = 2).
	collision_layer = 0
	collision_mask = 2

	tiempo_restante = duracion_total
	temporizador_pulso = 0.0 # Emite un primer pulso de curación inmediatamente al activarse.

	# Ajustamos la forma de colisión al radio configurado si es CircleShape2D:
	if colision_area != null and colision_area.shape is CircleShape2D:
		(colision_area.shape as CircleShape2D).radius = radio_regeneracion

	# Si no hay un nodo visual existente, lo construimos proceduralmente como un anillo bio-esmeralda:
	if anillo_visual == null:
		anillo_visual = Line2D.new()
		anillo_visual.name = "AnilloVisual"
		anillo_visual.width = 3.0
		anillo_visual.default_color = Color(0.2, 1.0, 0.45, 0.85) # Verde esmeralda bio-celular
		
		var puntos_anillo: PackedVector2Array = PackedVector2Array()
		var segmentos: int = 32
		for i in range(segmentos + 1):
			var angulo: float = (float(i) / float(segmentos)) * TAU
			puntos_anillo.append(Vector2(cos(angulo), sin(angulo)) * radio_regeneracion)
		anillo_visual.points = puntos_anillo
		add_child(anillo_visual)


# ==============================================================================
# INICIALIZADOR: configurar_area(origen, duracion, radio, curacion)
# ==============================================================================
# Qué hace: Configura los parámetros iniciales de regeneración antes de integrarse al SceneTree.
# Para qué sirve: Adaptar el área según las estadísticas específicas de Aura.
# Cómo funciona: Asigna las variables numéricas y posiciona el nodo en el mundo global.
func configurar_area(origen: Vector2, duracion: float, radio: float, curacion: float) -> void:
	global_position = origen
	duracion_total = duracion
	tiempo_restante = duracion
	radio_regeneracion = radio
	curacion_por_pulso = curacion


# ==============================================================================
# BUCLE DE FÍSICA: _physics_process(delta)
# ==============================================================================
# Qué hace: Descuenta los temporizadores de pulso y de vida útil del área.
# Para qué sirve: Emitir pulsos periódicos de curación y autodestruir el nodo al expirar su tiempo.
# Cómo funciona:
# 1. Descuenta delta de 'tiempo_restante'. Al llegar a <= 0, emite 'area_expirada' y llama a queue_free().
# 2. Descuenta delta de 'temporizador_pulso'. Al llegar a <= 0, ejecuta 'emitir_pulso_curativo()'.
func _physics_process(delta: float) -> void:
	# 1. Control del ciclo de vida total del área:
	tiempo_restante -= delta
	if tiempo_restante <= 0.0:
		area_expirada.emit(global_position)
		queue_free()
		return

	# 2. Control del pulso de regeneración periódica:
	temporizador_pulso -= delta
	if temporizador_pulso <= 0.0:
		temporizador_pulso = intervalo_pulso
		emitir_pulso_curativo()

	# Efecto visual suave de pulso o parpadeo en el anillo exterior:
	if anillo_visual != null:
		var factor_brillo: float = 0.7 + 0.3 * sin(tiempo_restante * 5.0)
		anillo_visual.default_color.a = factor_brillo


# ==============================================================================
# RUTINA DE CURACIÓN: emitir_pulso_curativo()
# ==============================================================================
# Qué hace: Detecta todos los cuerpos que se superponen con el área y aplica regeneración de salud.
# Para qué sirve: Cumplir la mecánica de curar a todos los aliados dentro del radio.
# Cómo funciona:
# 1. Utiliza 'get_overlapping_bodies()' para obtener los CharacterBody2D en la Capa 2 ("heroes").
# 2. Itera sobre cada aliado con un bucle 'for'.
# 3. Invoca el método 'curar_vida(curacion_por_pulso)' en cada héroe vivo detectado.
# 4. Emite la señal 'aliado_curado' para cada objetivo alcanzado.
func emitir_pulso_curativo() -> void:
	# Obtenemos todos los cuerpos físicos que colisionan con esta Area2D en este instante:
	var cuerpos_dentro: Array[Node2D] = get_overlapping_bodies()

	for cuerpo in cuerpos_dentro:
		# Verificamos que sea un héroe válido, vivo y con el método para restaurar salud:
		if cuerpo is CharacterBody2D and cuerpo.is_in_group("heroes"):
			if cuerpo.has_method("curar_vida"):
				cuerpo.curar_vida(curacion_por_pulso)
				aliado_curado.emit(cuerpo, curacion_por_pulso)
				print("[AreaRegeneracion] Héroe aliado ", cuerpo.name, " regeneró +", curacion_por_pulso, " PV.")

