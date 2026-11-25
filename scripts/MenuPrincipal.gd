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

# --- REFERENCIA AL CONTENEDOR DEL LOGO Y CÉLULAS ---
@onready var contenedor_logo: Control = $ContenedorLogo

# --- REFERENCIAS A HÉROES EN EL PEDESTAL ---
@onready var sprite_lyra: Sprite2D = $PedestalHeroe/SpriteLyra
@onready var sprite_phagos: Sprite2D = $PedestalHeroe/SpritePhagos
@onready var sprite_aura: Sprite2D = $PedestalHeroe/SpriteAura

var _tiempo_acumulado: float = 0.0
var _pos_base_contenedor_logo: Vector2 = Vector2.ZERO

# Parámetros para rotación de héroes en el pedestal (cada 8 segundos con transición suave)
var _indice_heroe_actual: int = 0
var _tiempo_rotacion_heroe: float = 0.0
const INTERVALO_ROTACION_HEROE: float = 8.0
const DURACION_TRANSICION_HEROE: float = 0.8
var _tween_heroe: Tween = null


# --- CICLO DE VIDA ---
func _ready() -> void:
	# Conectar botones y sonido de click táctil
	var botones: Array[Button] = [boton_iniciar_mision, boton_seleccion_heroes, boton_opciones, boton_salir]
	for btn in botones:
		if is_instance_valid(btn):
			btn.button_down.connect(_al_presionar_boton_menu)
			btn.mouse_entered.connect(_al_hover_boton_menu)

	boton_iniciar_mision.pressed.connect(_al_pulsar_iniciar_mision)
	boton_seleccion_heroes.pressed.connect(_al_pulsar_seleccion_heroes)
	boton_opciones.pressed.connect(_al_pulsar_opciones)
	boton_salir.pressed.connect(_al_pulsar_salir)
	
	if is_instance_valid(contenedor_logo):
		_pos_base_contenedor_logo = contenedor_logo.position
	
	# Inicializar héroe visible (Lyra primero)
	_mostrar_heroe_activo(0)

	# Iniciar música persistente en los menús
	if GestorGlobal != null and GestorGlobal.has_method("iniciar_musica_menus"):
		GestorGlobal.iniciar_musica_menus()


func _al_presionar_boton_menu() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
		GestorGlobal.reproducir_sfx_click()

func _al_hover_boton_menu() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_hover"):
		GestorGlobal.reproducir_sfx_hover()


func _process(delta: float) -> void:
	_tiempo_acumulado += delta
	_tiempo_rotacion_heroe += delta
	
	# Ondulación orgánica conjunta del logo y sus células acompañantes
	if is_instance_valid(contenedor_logo):
		contenedor_logo.position.y = _pos_base_contenedor_logo.y + sin(_tiempo_acumulado * 1.5) * 4.0
		
	# Rotación de héroes en la plataforma iluminada cada 4 segundos
	if _tiempo_rotacion_heroe >= INTERVALO_ROTACION_HEROE:
		_tiempo_rotacion_heroe = 0.0
		_indice_heroe_actual = (_indice_heroe_actual + 1) % 3
		_mostrar_heroe_activo(_indice_heroe_actual)


func _mostrar_heroe_activo(indice: int) -> void:
	# 0 = Lyra, 1 = Phagos, 2 = Aura
	var lista_heroes: Array[Sprite2D] = [sprite_lyra, sprite_phagos, sprite_aura]
	
	if _tween_heroe and _tween_heroe.is_valid():
		_tween_heroe.kill()
		
	_tween_heroe = create_tween().set_parallel(true)
	
	for i in range(lista_heroes.size()):
		var heroe: Sprite2D = lista_heroes[i]
		if is_instance_valid(heroe):
			heroe.visible = true
			if i == indice:
				_tween_heroe.tween_property(heroe, "modulate:a", 1.0, DURACION_TRANSICION_HEROE).from(heroe.modulate.a)
			else:
				if heroe.modulate.a > 0.0:
					_tween_heroe.tween_property(heroe, "modulate:a", 0.0, DURACION_TRANSICION_HEROE).from(heroe.modulate.a)
				else:
					heroe.modulate.a = 0.0


# --- CALLBACKS DE BOTONES ---
func _al_pulsar_iniciar_mision() -> void:
	if GestorGlobal.escuadron_seleccionado.size() == 3:
		print("[MenuPrincipal] Escuadrón validado. Reiniciando estado volátil de partida e iniciando batalla...")
		if GestorGlobal.has_method("detener_musica_menus"):
			GestorGlobal.detener_musica_menus(true)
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
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()


# --- NAVEGACIÓN ---
func _cambiar_escena(ruta_archivo: String) -> void:
	if ResourceLoader.exists(ruta_archivo):
		var resultado: Error = get_tree().change_scene_to_file(ruta_archivo)
		if resultado != OK:
			push_error("[MenuPrincipal] Error al intentar cargar la escena: %s" % ruta_archivo)
	else:
		push_warning("[MenuPrincipal] La escena '%s' aún no existe en el proyecto." % ruta_archivo)
