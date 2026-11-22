extends Sprite2D

## Script controlador para el fondo animado del Nivel 5.
## Carga e itera en bucle continuo y suave (ida y vuelta / ping-pong) sobre los fotogramas
## extraídos del GIF "Nuevo fondo nivel 5", eliminando cualquier corte o salto brusco al final.

const RUTA_FRAMES: String = "res://sprites/Escenarios/JefeMundo1/FondoAnimadoFrames/frame_"
const CUADROS_BASE: int = 30
const FPS: float = 10.0 # 100ms por cuadro = 10 FPS

var secuencia_frames: Array[Texture2D] = []
var indice_secuencia: int = 0
var temporizador: float = 0.0

func _ready() -> void:
	var frames_cargados: Array[Texture2D] = []
	for i in range(CUADROS_BASE):
		var ruta = "%s%02d.png" % [RUTA_FRAMES, i]
		if ResourceLoader.exists(ruta):
			var tex = load(ruta) as Texture2D
			frames_cargados.append(tex)
		else:
			push_warning("[FondoAnimadoNivel5] No se encontró el frame: " + ruta)

	if frames_cargados.is_empty():
		return

	# Construimos la secuencia en bucle fluido perfecto:
	# Recorre del frame 0 al 29 y luego regresa del 28 al 1.
	# De esta forma la animación respira de ida y vuelta continuamente sin saltos bruscos.
	secuencia_frames.clear()
	for i in range(frames_cargados.size()):
		secuencia_frames.append(frames_cargados[i])
	for i in range(frames_cargados.size() - 2, 0, -1):
		secuencia_frames.append(frames_cargados[i])

	texture = secuencia_frames[0]
	centered = false
	visible = true

func _process(delta: float) -> void:
	if secuencia_frames.is_empty():
		return

	temporizador += delta
	var intervalo: float = 1.0 / FPS
	if temporizador >= intervalo:
		var pasos = int(temporizador / intervalo)
		temporizador = fmod(temporizador, intervalo)
		indice_secuencia = (indice_secuencia + pasos) % secuencia_frames.size()
		texture = secuencia_frames[indice_secuencia]
