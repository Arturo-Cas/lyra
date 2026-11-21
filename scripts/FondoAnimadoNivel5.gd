extends Sprite2D

## Script controlador para el fondo animado del Nivel 5.
## Carga e itera en bucle sobre los fotogramas nítidos extraídos del GIF "Nuevo fondo nivel 5".

const RUTA_FRAMES: String = "res://sprites/Escenarios/JefeMundo1/FondoAnimadoFrames/frame_"
const CUADROS_BASE: int = 30
const FPS: float = 10.0 # 100ms por cuadro = 10 FPS

var frames_texturas: Array[Texture2D] = []
var indice_frame: int = 0
var temporizador: float = 0.0

func _ready() -> void:
	for i in range(CUADROS_BASE):
		var ruta = "%s%02d.png" % [RUTA_FRAMES, i]
		if ResourceLoader.exists(ruta):
			var tex = load(ruta) as Texture2D
			frames_texturas.append(tex)
		else:
			push_warning("[FondoAnimadoNivel5] No se encontró el frame: " + ruta)

	if frames_texturas.size() > 0:
		texture = frames_texturas[0]
		centered = false
		visible = true

func _process(delta: float) -> void:
	if frames_texturas.is_empty():
		return

	temporizador += delta
	var intervalo: float = 1.0 / FPS
	if temporizador >= intervalo:
		var pasos = int(temporizador / intervalo)
		temporizador = fmod(temporizador, intervalo)
		indice_frame = (indice_frame + pasos) % frames_texturas.size()
		texture = frames_texturas[indice_frame]
