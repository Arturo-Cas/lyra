class_name Nivel1
extends "res://scripts/NivelBatalla.gd"

## ==============================================================================
## SCRIPT DE GESTIÓN DEL ESCENARIO: nivel_1.gd (Nivel 1 / NivelBatalla)
## ==============================================================================
## Gestiona la arena de combate biológica del Nivel 1 en vista lateral (perspectiva 3/4).
##
## Características principales:
## 1. Delimitación del Área Transitable (Suelo orgánico inferior):
##    - Resolución interna del escenario: 480x270 píxeles.
##    - Área del suelo transitable: Y entre 160.0 y 250.0 px.
##    - Extensión horizontal transitable: X entre 20.0 y 460.0 px.
## 2. Límites de Movimiento y Colisiones Perimetrales:
##    - Pared superior del suelo (bloquea el paso hacia las paredes del fondo biológico).
##    - Pared inferior, izquierda y derecha para contener a héroes y enemigos.
##    - Asignadas a la capa física 1 ("Obstaculos") con colisión bidireccional sólida.
## 3. Renderizado y Profundidad con Y-Sort:
##    - Garantiza que el nodo contenedor de personajes (Entidades, ContenedorEscuadron,
##      ContenedorEnemigos) tenga y_sort_enabled = true.
##    - Si un enemigo o héroe camina "más arriba" en el suelo que otro (menor Y),
##      se renderiza automáticamente detrás de él simulando profundidad 3/4.
## 4. Fondo Visual y Respaldo Limpio:
##    - Configura e inicializa el fondo estático pixel art (res://Assets/Environments/Nivel_1/fondo_nivel_1.png)
##      a 480x270 con escala 1:1, centrado y con textura Nearest nítida.
##    - Oculta los ColorRects provisionales de la arteria para dar prioridad al arte final.
## ==============================================================================

# --- CONSTANTES DE LÍMITES DEL SUELO BIOLÓGICO (480x270) ---
const SUELO_Y_MIN: float = 160.0 ## Límite superior del suelo (base de las paredes de fondo)
const SUELO_Y_MAX: float = 250.0 ## Límite inferior del suelo (margen inferior de la pantalla)
const SUELO_X_MIN: float = 20.0  ## Límite lateral izquierdo
const SUELO_X_MAX: float = 460.0 ## Límite lateral derecho

const RUTA_TEXTURA_FONDO: String = "res://Assets/Environments/Nivel_1/fondo_nivel_1.png"
const ESCENA_SISTEMA_DIALOGO: PackedScene = preload("res://escenas/UI/SistemaDialogo.tscn")

# --- POSICIONES DE DESPLIEGUE ADAPTADAS AL SUELO 3/4 (Nivel 1) ---
const POSICIONES_SUELO_NIVEL_1: Array[Vector2] = [
	Vector2(65.0, 185.0), # Ranura 0: Flanco superior del suelo
	Vector2(45.0, 205.0), # Ranura 1: Vanguardia central del suelo
	Vector2(65.0, 225.0)  # Ranura 2: Flanco inferior del suelo
]

const PUNTOS_SPAWN_SUELO_NIVEL_1: Array[Vector2] = [
	Vector2(440.0, 180.0), # Extremo derecho superior del suelo
	Vector2(445.0, 205.0), # Extremo derecho centro del suelo
	Vector2(440.0, 235.0), # Extremo derecho inferior del suelo
	Vector2(380.0, 170.0), # Apoyo flanco superior
	Vector2(380.0, 240.0)  # Apoyo flanco inferior
]

# Referencias a nodos perimetrales generados dinámicamente
var limites_suelo_estaticos: Node2D = null
var sprite_fondo_nivel1: Sprite2D = null


# ==============================================================================
# CICLO DE VIDA: _ready()
# ==============================================================================
func _ready() -> void:
	print("[Nivel 1] Inicializando gestor de escenario para NivelBatalla (Vista 3/4)...")

	# 1. Configuración y limpieza del Fondo Visual
	_configurar_fondo_escenario()

	# 2. Configurar Y-Sorting estricto en los contenedores de entidades
	_asegurar_ordenamiento_y_sort()

	# 3. Configurar colisiones perimetrales del suelo transitable (Y = 160 a Y = 250)
	_construir_limites_suelo_3_cuartos()

	# 4. Llamar a la inicialización base de NivelBatalla (escuadrón, oleadas, interfaz, etc.)
	super._ready()

	# 5. Reajustar posiciones iniciales del escuadrón a la zona del suelo plano
	_reposicionar_escuadron_en_suelo()

	# 6. Historia Nivel 1: Lyra aún no está en el cuerpo; solo Phagos y Aura
	_desactivar_lyra_en_nivel_1()

	# 7. Pausar oleadas e iniciar el diálogo de introducción
	if temporizador_oleadas != null:
		temporizador_oleadas.stop()
	_iniciar_dialogo_intro_nivel_1()

	print("[Nivel 1] Escenario de batalla configurado exitosamente: Suelo transitable Y=[%d, %d]." % [int(SUELO_Y_MIN), int(SUELO_Y_MAX)])


# ==============================================================================
# 1. CONFIGURACIÓN DEL FONDO VISUAL
# ==============================================================================
## Configura el Sprite2D del fondo para que cubra exactamente los 480x270 píxeles
## de la arena biológica con filtrado Nearest y limpia duplicados o ColorRects obsoletos.
func _configurar_fondo_escenario() -> void:
	# Ocultamos o desactivamos los fondos de rectángulos rojos provisionales de AreaArterial
	var fondo_arteria: ColorRect = get_node_or_null("AreaArterial/FondoArteria") as ColorRect
	if fondo_arteria != null:
		fondo_arteria.visible = false

	for pared_nombre in ["ParedSuperiorVisual", "ParedInferiorVisual", "ParedIzquierdaVisual", "ParedDerechaVisual"]:
		var pared_visual: ColorRect = get_node_or_null("AreaArterial/" + pared_nombre) as ColorRect
		if pared_visual != null:
			pared_visual.visible = false

	# Verificamos si existe el nodo FondoNivel1 en la raíz
	sprite_fondo_nivel1 = get_node_or_null("FondoNivel1") as Sprite2D
	if sprite_fondo_nivel1 == null:
		sprite_fondo_nivel1 = Sprite2D.new()
		sprite_fondo_nivel1.name = "FondoNivel1"
		add_child(sprite_fondo_nivel1)
		# Lo enviamos al fondo absoluto de la jerarquía visual
		move_child(sprite_fondo_nivel1, 0)

	# Asignar la textura del fondo procesado
	if ResourceLoader.exists(RUTA_TEXTURA_FONDO):
		var tex: Texture2D = load(RUTA_TEXTURA_FONDO) as Texture2D
		sprite_fondo_nivel1.texture = tex
	
	# Ajustar posición y pivote centrado en la pantalla 480x270 (centro = 240, 135)
	# Si la ventana corre a 1152x648 con stretch mode canvas_items, 480x270 escala perfecto
	sprite_fondo_nivel1.centered = true
	sprite_fondo_nivel1.position = Vector2(240.0, 135.0)
	sprite_fondo_nivel1.scale = Vector2.ONE
	sprite_fondo_nivel1.z_index = -10 # Garantiza que esté siempre detrás de todos los personajes
	sprite_fondo_nivel1.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


# ==============================================================================
# 2. ORDENAMIENTO DE PROFUNDIDAD VERTICAL (Y-SORTING)
# ==============================================================================
## Asegura que tanto la raíz de entidades como sus subcontenedores tengan Y-Sort activo.
## De esta forma, si una entidad camina con un valor menor de Y (más arriba en el suelo),
## se renderiza detrás de otra entidad con mayor Y (más abajo / más cerca de la cámara).
func _asegurar_ordenamiento_y_sort() -> void:
	y_sort_enabled = true

	if entidades != null:
		entidades.y_sort_enabled = true

	if contenedor_escuadron != null:
		contenedor_escuadron.y_sort_enabled = true

	var obstaculos: Node2D = get_node_or_null("Entidades/ObstaculosEstaticos") as Node2D
	if obstaculos != null:
		obstaculos.y_sort_enabled = true

	if contenedor_enemigos != null:
		contenedor_enemigos.y_sort_enabled = true


# ==============================================================================
# 3. COLISIONES PERIMETRALES DEL SUELO (VISTA LATERAL 3/4)
# ==============================================================================
## Bloquea a personajes y enemigos para que solo transiten entre Y = 160 y Y = 250,
## impidiendo subir a las paredes del fondo orgánico o salirse de la pantalla inferior.
func _construir_limites_suelo_3_cuartos() -> void:
	limites_suelo_estaticos = get_node_or_null("LimitesSueloNivel1") as Node2D
	if limites_suelo_estaticos != null:
		limites_suelo_estaticos.queue_free()

	limites_suelo_estaticos = Node2D.new()
	limites_suelo_estaticos.name = "LimitesSueloNivel1"
	add_child(limites_suelo_estaticos)

	var ancho_total: float = 480.0
	var alto_total: float = 270.0
	var grosor_muro: float = 40.0

	# 1. Pared Superior del Suelo (Impide subir a las paredes del fondo por encima de Y = 160)
	# Centro en X = 240, Y = SUELO_Y_MIN - (grosor_muro / 2) = 160 - 20 = 140
	_crear_muro_estatico(
		"MuroSuperiorFondo",
		Vector2(ancho_total * 0.5, SUELO_Y_MIN - (grosor_muro * 0.5)),
		Vector2(ancho_total + (grosor_muro * 2.0), grosor_muro)
	)

	# 2. Pared Inferior del Suelo (Impide salir por la parte inferior por debajo de Y = 250)
	# Centro en X = 240, Y = SUELO_Y_MAX + (grosor_muro / 2) = 250 + 20 = 270
	_crear_muro_estatico(
		"MuroInferiorSuelo",
		Vector2(ancho_total * 0.5, SUELO_Y_MAX + (grosor_muro * 0.5)),
		Vector2(ancho_total + (grosor_muro * 2.0), grosor_muro)
	)

	# 3. Pared Lateral Izquierda
	# Cubre verticalmente la franja del suelo
	var alto_franja_suelo: float = SUELO_Y_MAX - SUELO_Y_MIN
	var centro_y_suelo: float = SUELO_Y_MIN + (alto_franja_suelo * 0.5)
	_crear_muro_estatico(
		"MuroIzquierdoSuelo",
		Vector2(SUELO_X_MIN - (grosor_muro * 0.5), centro_y_suelo),
		Vector2(grosor_muro, alto_franja_suelo + (grosor_muro * 2.0))
	)

	# 4. Pared Lateral Derecha
	_crear_muro_estatico(
		"MuroDerechoSuelo",
		Vector2(SUELO_X_MAX + (grosor_muro * 0.5), centro_y_suelo),
		Vector2(grosor_muro, alto_franja_suelo + (grosor_muro * 2.0))
	)


## Helper para construir un StaticBody2D perimetral en la capa física 1 ("Obstaculos")
func _crear_muro_estatico(nombre_muro: String, pos: Vector2, tamano: Vector2) -> StaticBody2D:
	var cuerpo: StaticBody2D = StaticBody2D.new()
	cuerpo.name = nombre_muro
	cuerpo.position = pos
	cuerpo.collision_layer = 1 # Capa 1: Obstaculos
	cuerpo.collision_mask = 0  # Es estático pasivo

	var colision: CollisionShape2D = CollisionShape2D.new()
	colision.name = "Shape_" + nombre_muro
	var rect_shape: RectangleShape2D = RectangleShape2D.new()
	rect_shape.size = tamano
	colision.shape = rect_shape

	cuerpo.add_child(colision)
	limites_suelo_estaticos.add_child(cuerpo)
	return cuerpo


# ==============================================================================
# 4. MALLA DE NAVEGACIÓN ADAPTADA AL SUELO 3/4
# ==============================================================================
## Sobrescribe la malla de navegación arterial para restringir el pathfinding
## exclusivamente a la zona plana transitable del Nivel 1.
func _configurar_malla_navegacion() -> void:
	if region_navegacion == null:
		return

	var nav_poly: NavigationPolygon = NavigationPolygon.new()

	# Contorno del suelo transitable con margen interior de seguridad
	var contorno_suelo: PackedVector2Array = PackedVector2Array([
		Vector2(SUELO_X_MIN + 4.0, SUELO_Y_MIN + 4.0),
		Vector2(SUELO_X_MAX - 4.0, SUELO_Y_MIN + 4.0),
		Vector2(SUELO_X_MAX - 4.0, SUELO_Y_MAX - 4.0),
		Vector2(SUELO_X_MIN + 4.0, SUELO_Y_MAX - 4.0)
	])
	nav_poly.add_outline(contorno_suelo)

	nav_poly.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_poly.parsed_collision_mask = 1 # Capa 1: Obstáculos
	nav_poly.agent_radius = 12.0

	var datos_fuente: NavigationMeshSourceGeometryData2D = NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.parse_source_geometry_data(nav_poly, datos_fuente, self)
	NavigationServer2D.bake_from_source_geometry_data(nav_poly, datos_fuente)

	region_navegacion.navigation_polygon = nav_poly
	print("[Nivel 1] Malla de navegación adaptada al suelo (Y=[%d, %d])." % [int(SUELO_Y_MIN), int(SUELO_Y_MAX)])


# ==============================================================================
# 5. POSICIONAMIENTO INICIAL DEL ESCUADRÓN EN EL SUELO
# ==============================================================================
## Reposiciona a los héroes instanciados dentro del rango de Y [160, 250] del suelo.
func _reposicionar_escuadron_en_suelo() -> void:
	for i in range(ranuras_escuadron.size()):
		var heroe: CharacterBody2D = ranuras_escuadron[i]
		if heroe != null and is_instance_valid(heroe):
			if i < POSICIONES_SUELO_NIVEL_1.size():
				heroe.position = POSICIONES_SUELO_NIVEL_1[i]
			else:
				heroe.position = Vector2(50.0 + (i * 20.0), 200.0)
			
			# Orientar al héroe mirando hacia el centro/derecha de la arena
			if heroe.has_method("orientar_personaje"):
				heroe.orientar_personaje(false)

			print("[Nivel 1] Héroe %s ubicado en el suelo orgánico: %s" % [heroe.name, str(heroe.position)])


# ==============================================================================
# 6. ENTRADA Y CLAMPING DE DESTINO EN EL SUELO
# ==============================================================================
## Restringe el clic de movimiento a la franja del suelo orgánico para que los
## héroes no intenten desplazarse hacia el fondo biológico ni fuera de la arena.
func _unhandled_input(event: InputEvent) -> void:
	if victoria_activada:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if heroe_seleccionado == null:
			return

		var destino_suelo: Vector2 = get_global_mouse_position()

		# Clamping estricto a la zona del suelo transitable (Y: 160-250, X: 20-460)
		var destino_acotado: Vector2 = Vector2(
			clamp(destino_suelo.x, SUELO_X_MIN + 6.0, SUELO_X_MAX - 6.0),
			clamp(destino_suelo.y, SUELO_Y_MIN + 6.0, SUELO_Y_MAX - 6.0)
		)

		# Proyectar sobre la malla de navegación si está disponible
		if region_navegacion != null:
			var mapa_rid: RID = region_navegacion.get_navigation_map()
			var punto_cercano: Vector2 = NavigationServer2D.map_get_closest_point(mapa_rid, destino_acotado)
			if punto_cercano != Vector2.ZERO:
				# Verificar que el punto proyectado no sobrepase el suelo superior
				destino_acotado = punto_cercano
				destino_acotado.y = clamp(destino_acotado.y, SUELO_Y_MIN + 4.0, SUELO_Y_MAX - 4.0)

		if heroe_seleccionado.has_method("ordenar_movimiento_a"):
			heroe_seleccionado.ordenar_movimiento_a(destino_acotado)
			deseleccionar_heroe_actual()
			get_viewport().set_input_as_handled()
			print("[Nivel 1] Movimiento ordenado hacia suelo: ", destino_acotado)


# ==============================================================================
# 7. GENERACIÓN DE ENEMIGOS EN EL ÁREA DEL SUELO
# ==============================================================================
## Sobrescribe la generación de oleadas para que los patógenos emerjan siempre
## dentro del lecho transitable del suelo plano inferior (Y = 160 a 250).
func _al_disparar_oleada() -> void:
	if victoria_activada:
		return

	if oleadas_totales > 0 and numero_oleada_actual >= oleadas_totales:
		if temporizador_oleadas != null and not temporizador_oleadas.is_stopped():
			temporizador_oleadas.stop()
		return

	numero_oleada_actual += 1
	print("[Nivel 1] Oleada #%d generándose en el suelo del Nivel 1..." % numero_oleada_actual)

	for i in range(enemigos_por_oleada):
		var plantilla_enemigo: PackedScene = escena_enemigo if escena_enemigo != null else ESCENA_ENEMIGO
		var nuevo_enemigo: CharacterBody2D = plantilla_enemigo.instantiate() as CharacterBody2D
		if nuevo_enemigo == null:
			continue

		nuevo_enemigo.name = "Enemigo_N1_O%d_P%d" % [numero_oleada_actual, i + 1]

		var indice_spawn: int = (numero_oleada_actual + i) % PUNTOS_SPAWN_SUELO_NIVEL_1.size()
		var punto_spawn: Vector2 = PUNTOS_SPAWN_SUELO_NIVEL_1[indice_spawn]

		if contenedor_enemigos == null:
			_preparar_contenedor_enemigos()

		contenedor_enemigos.add_child(nuevo_enemigo)
		nuevo_enemigo.global_position = punto_spawn

		if nuevo_enemigo.has_signal("enemigo_muerto"):
			nuevo_enemigo.enemigo_muerto.connect(_al_morir_enemigo)

		enemigos_en_batalla.append(nuevo_enemigo)
		print("[Nivel 1] Patógeno %s situado en el suelo en %s" % [nuevo_enemigo.name, str(punto_spawn)])

	if oleadas_totales > 0 and numero_oleada_actual >= oleadas_totales:
		if temporizador_oleadas != null:
			temporizador_oleadas.stop()


# ==============================================================================
# HISTORIA NIVEL 1: INTRO SIN LYRA Y DIÁLOGO INICIAL
# ==============================================================================
func _desactivar_lyra_en_nivel_1() -> void:
	if ranuras_escuadron.size() > 0 and ranuras_escuadron[0] != null:
		var lyra: CharacterBody2D = ranuras_escuadron[0]
		heroes_en_batalla.erase(lyra)
		ranuras_escuadron[0] = null
		lyra.queue_free()


func _obtener_retrato_heroe(indice_ranura: int, ruta_avatar_respaldo: String) -> Dictionary:
	var resultado: Dictionary = {}
	if indice_ranura < ranuras_escuadron.size() and ranuras_escuadron[indice_ranura] != null:
		var heroe: Node = ranuras_escuadron[indice_ranura]
		var anim_sprite: AnimatedSprite2D = heroe.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if anim_sprite != null and anim_sprite.sprite_frames != null:
			resultado["sprite_frames"] = anim_sprite.sprite_frames
			resultado["animacion"] = "idle"
			return resultado
		var sprite: Sprite2D = heroe.get_node_or_null("SpritePersonaje") as Sprite2D
		if sprite != null and sprite.texture != null:
			resultado["textura"] = sprite.texture
			return resultado

	if ResourceLoader.exists(ruta_avatar_respaldo):
		resultado["textura"] = load(ruta_avatar_respaldo)
	return resultado


func _iniciar_dialogo_intro_nivel_1() -> void:
	var dialogo: SistemaDialogo = ESCENA_SISTEMA_DIALOGO.instantiate() as SistemaDialogo
	add_child(dialogo)

	var retrato_aura: Dictionary = _obtener_retrato_heroe(2, "res://sprites/UI/Avatares/avatar_aura.png")
	var retrato_phagos: Dictionary = _obtener_retrato_heroe(1, "res://sprites/UI/Avatares/avatar_phagos.png")

	var color_aura: Color = Color(0.35, 0.95, 0.75)
	var color_phagos: Color = Color(0.4, 0.75, 1.0)

	var lineas: Array = [
		_crear_linea("Aura", "Inserción completada. Hemos atravesado la pared vascular... ya hay presencia viral en el tejido, aunque por ahora parece contenida.", color_aura, retrato_aura),
		_crear_linea("Phagos", "Fantástico. Nada como empezar el día patrullando entre patógenos. ¿Alguna señal de las defensas locales?", color_phagos, retrato_phagos),
		_crear_linea("Aura", "Muy poca actividad, Phagos. Si dejamos que esto avance hacia las zonas más profundas, la infección podría volverse incontrolable.", color_aura, retrato_aura),
		_crear_linea("Phagos", "Entonces cortémosla de raíz antes de que empeore. Calibremos los sistemas rápido... hoy no vamos a perder a este paciente.", color_phagos, retrato_phagos)
	]

	dialogo.dialogo_finalizado.connect(func():
		dialogo.queue_free()
		_iniciar_generador_oleadas()
	)
	dialogo.iniciar_dialogo(lineas)


func _crear_linea(nombre: String, texto: String, color: Color, retrato: Dictionary) -> Dictionary:
	var linea: Dictionary = {
		"nombre": nombre,
		"texto": texto,
		"color": color
	}
	if retrato.has("sprite_frames"):
		linea["sprite_frames"] = retrato["sprite_frames"]
		linea["animacion"] = retrato.get("animacion", "idle")
	elif retrato.has("textura"):
		linea["textura"] = retrato["textura"]
	return linea
