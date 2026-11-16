# ==============================================================================
# SCRIPT DEL PROYECTIL PERFORANTE: ProyectilPerforante.gd
# ==============================================================================
# Este script controla el comportamiento de la saeta / proyectil táctico disparado
# por Lyra en su habilidad especial.
# Hereda de Area2D, la clase predilecta de Godot 4 para proyectiles y sensores que
# detectan superposiciones espaciales sin aplicar respuestas de empuje físico rígido.
# ==============================================================================
extends Area2D

# --- DEFINICIÓN DE SEÑALES ---
# Qué hace: Declara el evento de impacto con un enemigo.
# Para qué sirve: Notificar a otros sistemas o reproducir efectos cuando la saeta alcanza un objetivo.
# Cómo funciona: Se emite pasando el nodo del enemigo impactado y la posición global del impacto.
signal enemigo_atravesado(enemigo: Node2D, posicion_impacto: Vector2)

# --- VARIABLES CONFIGURABLES DEL PROYECTIL ---
# Qué hace: Define la velocidad, alcance máximo, daño y vector de desplazamiento del proyectil.
# Para qué sirve: Calibrar la física, la trayectoria balística y el impacto de la habilidad de Lyra.
# Cómo funciona: Variables numéricas multiplicadas por delta en cada fotograma del ciclo de física.

## Velocidad de avance de la saeta en píxeles por segundo.
@export var velocidad_vuelo: float = 650.0

## Daño que inflige a cada enemigo que atraviesa.
@export var dano_perforante: float = 35.0

## Distancia máxima que recorrerá el proyectil antes de autodestruirse.
@export var distancia_maxima: float = 600.0

## Vector director normalizado hacia donde viaja la saeta.
var direccion_vuelo: Vector2 = Vector2.RIGHT

## Distancia acumulada recorrida desde el punto de disparo.
var distancia_recorrida: float = 0.0

## Arreglo que almacena los enemigos ya dañados para garantizar que cada uno reciba daño una sola vez al ser atravesado.
var enemigos_impactados: Array[Node2D] = []

# --- REFERENCIAS A NODOS HIJOS (ESTRUCTURA EN ESPAÑOL) ---
@onready var colision_proyectil: CollisionShape2D = $ColisionProyectil
@onready var linea_visual: Line2D = $LineaVisual


# ==============================================================================
# CICLO DE VIDA: _ready()
# ==============================================================================
# Qué hace: Inicializa la configuración de detección física y conecta la señal de superposición.
# Para qué sirve: Configurar las capas de detección para que el proyectil solo detecte a la Capa 3 (Enemigos).
# Cómo funciona:
# 1. Configura collision_layer = 0 (no es un cuerpo que otros detecten) y collision_mask = 4 (Capa 3: Enemigos).
# 2. Conecta la señal nativa body_entered a la función receptora '_al_colisionar_cuerpo'.
func _ready() -> void:
	# Capa 3: Enemigos (en binario: 0b0100 = 4).
	collision_layer = 0
	collision_mask = 4

	# Conectamos la detección de cuerpos físicos y áreas:
	if not body_entered.is_connected(_al_colisionar_cuerpo):
		body_entered.connect(_al_colisionar_cuerpo)
	if not area_entered.is_connected(_al_colisionar_cuerpo):
		area_entered.connect(_al_colisionar_cuerpo)

	# Si no se asignó una línea visual desde la escena, la creamos proceduralmente:
	if linea_visual == null:
		var nueva_linea: Line2D = Line2D.new()
		nueva_linea.name = "LineaVisual"
		nueva_linea.width = 3.0
		nueva_linea.default_color = Color(0.2, 0.9, 1.0, 0.95) # Celeste cian bio-energético
		nueva_linea.add_point(Vector2(-12.0, 0.0))
		nueva_linea.add_point(Vector2(12.0, 0.0))
		add_child(nueva_linea)


# ==============================================================================
# BUCLE DE FÍSICA: _physics_process(delta)
# ==============================================================================
# Qué hace: Desplaza el proyectil en línea recta a lo largo de su vector de dirección.
# Para qué sirve: Simular el vuelo balístico del disparo a gran velocidad.
# Cómo funciona:
# 1. Multiplica la velocidad por delta para obtener el paso del fotograma.
# 2. Traslada la posición global.
# 3. Suma el tramo a 'distancia_recorrida'. Si supera 'distancia_maxima', se autodestruye con queue_free().
func _physics_process(delta: float) -> void:
	var paso: float = velocidad_vuelo * delta
	global_position += direccion_vuelo * paso
	distancia_recorrida += paso

	# Si superó su alcance máximo, liberamos el proyectil de la memoria:
	if distancia_recorrida >= distancia_maxima:
		queue_free()


# ==============================================================================
# INICIALIZADOR: disparar(origen, direccion, dano)
# ==============================================================================
# Qué hace: Configura las condiciones de lanzamiento del proyectil antes de entrar al árbol o comenzar a moverse.
# Para qué sirve: Inicializar la orientación, posición y daño configurado del disparo táctico.
# Cómo funciona:
# 1. Asigna 'global_position = origen'.
# 2. Normaliza el vector recibido para asegurar velocidad uniforme.
# 3. Rota el nodo proyectil para apuntar hacia la trayectoria (rotation = direccion_vuelo.angle()).
func disparar(origen: Vector2, direccion: Vector2, dano: float) -> void:
	global_position = origen
	direccion_vuelo = direccion.normalized()
	dano_perforante = dano
	rotation = direccion_vuelo.angle()


# ==============================================================================
# RESPUESTA DE IMPACTO: _al_colisionar_cuerpo(cuerpo)
# ==============================================================================
# Qué hace: Procesa la colisión con un enemigo atravesándolo y aplicándole daño perforante.
# Para qué sirve: Cumplir con la mecánica de disparo directo con daño perforante (atraviesa múltiples patógenos).
# Cómo funciona:
# 1. Comprueba si el cuerpo es una instancia de CharacterBody2D perteneciente al grupo "enemigos".
# 2. Si el enemigo ya está en 'enemigos_impactados', se descarta para no aplicar daño duplicado al mismo cuerpo.
# 3. Llama a 'recibir_dano(dano_perforante)' en el enemigo impactado.
# 4. Agrega al enemigo al registro 'enemigos_impactados' y emite la señal 'enemigo_atravesado'.
# 5. NO destruye el proyectil: continúa su vuelo recto atravesando a todos los patógenos en su línea.
func _al_colisionar_cuerpo(cuerpo: Node2D) -> void:
	# Verificamos si el cuerpo colisionado es un enemigo válido:
	if (cuerpo is CharacterBody2D or cuerpo is Area2D) and cuerpo.is_in_group("enemigos"):
		# Verificamos que no haya sido ya impactado por este mismo proyectil:
		if not (cuerpo in enemigos_impactados):
			enemigos_impactados.append(cuerpo)

			# Aplicamos el daño perforante directo:
			if cuerpo.has_method("recibir_dano"):
				cuerpo.recibir_dano(dano_perforante)

			# Emitimos señal para sonido o partículas:
			enemigo_atravesado.emit(cuerpo, global_position)
			print("[ProyectilPerforante] Enemigo atravesado: ", cuerpo.name, " con daño perforante: ", dano_perforante)

