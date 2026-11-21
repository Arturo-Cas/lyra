extends Sprite2D

## Script controlador para el fondo animado del Mundo 3.
## Utiliza un bucle de vaivén / respiración orgánica (Ping-Pong) sobre 27 fotogramas nítidos
## (0 -> 26 -> 0). Esto elimina por completo el corte abrupto, el "salto de zoom"
## y cualquier desenfoque, logrando un ciclo de pulso neuronal perfectamente fluido.

const RUTA_FRAMES: String = "res://sprites/Escenarios/Mundo3/FondoAnimadoFrames/frame_"
const CUADROS_BASE: int = 27
const FPS: float = 12.0 # Velocidad óptima fluida

var frames_texturas: Array[Texture2D] = []
var indice_secuencia: int = 0
var temporizador: float = 0.0

# Secuencia ping-pong: 0..26 seguido de 25..1
var secuencia: Array[int] = []

func _ready() -> void:
	# 1. Cargar las texturas limpias (0 a 26)
	for i in range(CUADROS_BASE):
		var ruta = "%s%02d.png" % [RUTA_FRAMES, i]
		if ResourceLoader.exists(ruta):
			var tex = load(ruta) as Texture2D
			frames_texturas.append(tex)
		else:
			push_warning("[FondoAnimado] No se encontró el frame: " + ruta)
	
	# 2. Construir la secuencia de vaivén perfecta: 0..26, luego 25..1
	for i in range(CUADROS_BASE):
		secuencia.append(i)
	for i in range(CUADROS_BASE - 2, 0, -1):
		secuencia.append(i)
	
	if frames_texturas.size() > 0:
		texture = frames_texturas[0]
		centered = false
		visible = true

func _process(delta: float) -> void:
	if frames_texturas.is_empty() or secuencia.is_empty():
		return
	
	temporizador += delta
	var intervalo: float = 1.0 / FPS
	if temporizador >= intervalo:
		var pasos = int(temporizador / intervalo)
		temporizador = fmod(temporizador, intervalo)
		indice_secuencia = (indice_secuencia + pasos) % secuencia.size()
		var frame_id = secuencia[indice_secuencia]
		if frame_id < frames_texturas.size():
			texture = frames_texturas[frame_id]
