# ==============================================================================
# SCRIPT DE CORRIENTE BIOLÓGICA DE PARTÍCULAS: TorrenteSanguineoVena.gd
# ==============================================================================
# Mueve partículas translúcidas de glóbulos rojos y plasma flotante a lo largo
# de la trayectoria de la gran vena (curva orgánica) hacia la derecha.
# ==============================================================================
extends Node2D

@export var textura_globulo: Texture2D
@export var textura_plasma: Texture2D
@export var cantidad_globulos: int = 24
@export var velocidad_flujo: float = 85.0
## Si se asignan puntos personalizados en el inspector, se usan en vez de los puntos por defecto de Nivel 6
@export var puntos_trayectoria_personalizados: Array[Vector2] = []

# Curva guía exacta definida por la línea y punto verde del conductor:
# Comienza en el fondo del túnel (x ~ 215, y ~ 181), recorre el conductor y culmina exactamente en el punto verde (x = 827, y = 260)
var puntos_trayectoria: Array[Vector2] = [
	Vector2(215.0, 181.0),
	Vector2(260.0, 224.0),
	Vector2(305.0, 248.0),
	Vector2(350.0, 269.0),
	Vector2(395.0, 283.0),
	Vector2(440.0, 289.0),
	Vector2(485.0, 297.0),
	Vector2(530.0, 299.0),
	Vector2(575.0, 311.0),
	Vector2(620.0, 307.0),
	Vector2(665.0, 295.0),
	Vector2(710.0, 284.0),
	Vector2(755.0, 279.0),
	Vector2(800.0, 272.0),
	Vector2(827.0, 260.0)
]

var curva_torrente: Curve2D = Curve2D.new()
var lista_celulas: Array[Dictionary] = []

func _ready() -> void:
	var pts: Array[Vector2] = puntos_trayectoria_personalizados if puntos_trayectoria_personalizados.size() > 1 else puntos_trayectoria
	for p in pts:
		curva_torrente.add_point(p)

	# Instanciamos los glóbulos y motas de plasma flotantes
	for i in range(cantidad_globulos):
		var sp: Sprite2D = Sprite2D.new()
		var es_plasma: bool = (i % 3 == 0)
		sp.texture = textura_plasma if (es_plasma and textura_plasma != null) else textura_globulo
		
		var escala_rnd: float = randf_range(0.35, 0.7) if not es_plasma else randf_range(0.5, 0.9)
		sp.scale = Vector2(escala_rnd, escala_rnd)
		sp.modulate = Color(1.0, 0.85, 0.9, randf_range(0.35, 0.65)) if es_plasma else Color(1.0, 0.7, 0.75, randf_range(0.45, 0.75))
		
		add_child(sp)
		
		# Offset lateral perpendicular a la vena para darle grosor al flujo
		var ancho_flujo: float = randf_range(-14.0, 14.0)
		# Progreso a lo largo de la curva (0.0 a 1.0)
		var progreso_inicial: float = float(i) / float(cantidad_globulos) + randf_range(-0.02, 0.02)
		var vel_personal: float = velocidad_flujo * randf_range(0.85, 1.2)
		
		lista_celulas.append({
			"nodo": sp,
			"distancia": progreso_inicial * curva_torrente.get_baked_length(),
			"velocidad": vel_personal,
			"offset_y": ancho_flujo,
			"rotacion_vel": randf_range(-1.5, 1.5)
		})

func obtener_curva() -> Curve2D:
	if curva_torrente.get_point_count() == 0:
		var pts: Array[Vector2] = puntos_trayectoria_personalizados if puntos_trayectoria_personalizados.size() > 1 else puntos_trayectoria
		for p in pts:
			curva_torrente.add_point(p)
	return curva_torrente

func _process(delta: float) -> void:
	var long_total: float = curva_torrente.get_baked_length()
	if long_total <= 0.0:
		return
		
	for cel in lista_celulas:
		cel["distancia"] += cel["velocidad"] * delta
		if cel["distancia"] > long_total:
			cel["distancia"] -= long_total
			cel["offset_y"] = randf_range(-14.0, 14.0)
			
		var pos_base: Vector2 = curva_torrente.sample_baked(cel["distancia"])
		# Ligero balanceo orgánico transversal
		var balanceo: float = sin(Time.get_ticks_msec() * 0.003 + cel["offset_y"]) * 4.0
		var raw_nodo = cel.get("nodo")
		if is_instance_valid(raw_nodo):
			var nodo: Sprite2D = raw_nodo as Sprite2D
			nodo.position = pos_base + Vector2(0.0, cel["offset_y"] + balanceo)
			nodo.rotation += cel["rotacion_vel"] * delta
