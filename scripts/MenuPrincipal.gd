# MenuPrincipal.gd
# Este script controla la lógica interactiva del Menú Principal del juego INMUNIS: EL ÚLTIMO BASTIÓN.
extends Control

# --- CONSTANTES DE RUTAS A ESCENAS ---
const RUTA_SELECCION_HEROES: String = "res://escenas/VentanaHeroes.tscn"
const RUTA_EQUIPAMIENTO: String = "res://escenas/Equipamiento.tscn"
const RUTA_NIVEL_BATALLA: String = "res://escenas/NivelBatalla.tscn"

# --- REFERENCIAS A NODOS DE INTERFAZ ---
@onready var boton_iniciar_mision: Button = $ContenedorBotones/BotonIniciarMision
@onready var boton_seleccion_heroes: Button = $ContenedorBotones/BotonSeleccionHeroes
@onready var boton_opciones: Button = $ContenedorBotones/BotonOpciones
@onready var boton_salir: Button = $ContenedorBotones/BotonSalir
@onready var etiqueta_escuadron: Label = $EtiquetaEscuadron

# --- REFERENCIAS A ANIMACIONES Y LOGO ---
@onready var celulas_logo: Node2D = $ContenedorLogo/CelulasFondoLogo
@onready var sprite_logo: TextureRect = $ContenedorLogo/SpriteLogoInmunis

var _tiempo_acumulado: float = 0.0
var _pos_base_logo: Vector2 = Vector2.ZERO


# --- CICLO DE VIDA ---
func _ready() -> void:
	# Conectar botones
	boton_iniciar_mision.pressed.connect(_al_pulsar_iniciar_mision)
	boton_seleccion_heroes.pressed.connect(_al_pulsar_seleccion_heroes)
	boton_opciones.pressed.connect(_al_pulsar_opciones)
	boton_salir.pressed.connect(_al_pulsar_salir)
	
	# Guardar posición base para flotación suave del logo
	_pos_base_logo = sprite_logo.position
	
	_actualizar_informacion_escuadron()


func _process(delta: float) -> void:
	_tiempo_acumulado += delta
	
	# Ondulación orgánica muy sutil del logo y sus células acompañantes
	if is_instance_valid(sprite_logo):
		sprite_logo.position.y = _pos_base_logo.y + sin(_tiempo_acumulado * 1.5) * 3.5
		
	if is_instance_valid(celulas_logo):
		celulas_logo.position.y = 95.0 + sin(_tiempo_acumulado * 1.5) * 3.5


# --- ACTUALIZACIÓN DE INTERFAZ ---
func _actualizar_informacion_escuadron() -> void:
	var heroes_activos: Array[Dictionary] = GestorGlobal.obtener_datos_escuadron()
	var nombres_heroes: Array[String] = []
	
	for datos_heroe in heroes_activos:
		nombres_heroes.append(datos_heroe.get("nombre", "Héroe"))
	
	if nombres_heroes.size() > 0:
		etiqueta_escuadron.text = "Escuadrón activo: " + ", ".join(nombres_heroes)
	else:
		etiqueta_escuadron.text = "Escuadrón activo: Ninguno seleccionado (Requiere 3)"


# --- CALLBACKS DE BOTONES ---
func _al_pulsar_iniciar_mision() -> void:
	if GestorGlobal.escuadron_seleccionado.size() == 3:
		print("[MenuPrincipal] Escuadrón validado. Reiniciando estado volátil de partida e iniciando batalla...")
		if GestorGlobal.has_method("reiniciar_estado_partida"):
			GestorGlobal.reiniciar_estado_partida()
		_cambiar_escena(RUTA_NIVEL_BATALLA)
	else:
		push_warning("[MenuPrincipal] No se puede iniciar: Se requieren exactamente 3 héroes seleccionados.")


func _al_pulsar_seleccion_heroes() -> void:
	print("[MenuPrincipal] Navegando a la ventana de Héroes...")
	_cambiar_escena(RUTA_SELECCION_HEROES)


func _al_pulsar_opciones() -> void:
	print("[MenuPrincipal] Presionado Opciones...")


func _al_pulsar_salir() -> void:
	print("[MenuPrincipal] Cerrando el juego...")
	get_tree().quit()


# --- NAVEGACIÓN ---
func _cambiar_escena(ruta_archivo: String) -> void:
	if ResourceLoader.exists(ruta_archivo):
		var resultado: Error = get_tree().change_scene_to_file(ruta_archivo)
		if resultado != OK:
			push_error("[MenuPrincipal] Error al intentar cargar la escena: %s" % ruta_archivo)
	else:
		push_warning("[MenuPrincipal] La escena '%s' aún no existe en el proyecto." % ruta_archivo)
