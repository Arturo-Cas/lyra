# VentanaHeroes.gd
# Pantalla dedicada a la gestión visual, niveles, experiencia y árbol de habilidades de los Héroes.
# Cuenta con vista animada del busto de los personajes (Idle), barras de nivel/XP,
# botones interactivos para desbloquear pasivas y activables con puntos de habilidad,
# y la opción de configurar o resetear puntos para pruebas.
extends Control

const RUTA_MENU_PRINCIPAL: String = "res://escenas/MenuPrincipal.tscn"

# Referencias a los datos de animación de busto de cada héroe
const DATOS_BUSTOS: Dictionary = {
	"lyra": {
		"ruta": "res://sprites/Heroes/LyraChibi/Secuencias_48x48/Idle/spritesheet.png",
		"hframes": 22,
		"escala": Vector2(4.5, 4.5),
		"offset": Vector2(0, 30), # Enfoca de los hombros hacia arriba
		"fps": 12.0
	},
	"macrofago": {
		"ruta": "res://Assets/Heroes/Phagos/Secuencias_48x48/Phagos assets Idle/spritesheet.png",
		"hframes": 14,
		"escala": Vector2(4.2, 4.2),
		"offset": Vector2(0, 32),
		"fps": 10.0
	},
	"dendritica": {
		"ruta": "res://Assets/Heroes/Aura/Secuencias_48x48/Aura Idle/spritesheet.png",
		"hframes": 10,
		"escala": Vector2(4.5, 4.5),
		"offset": Vector2(0, 30),
		"fps": 10.0
	}
}

# IDs de los tres héroes disponibles
const LISTA_HEROES: Array[String] = ["lyra", "macrofago", "dendritica"]
var heroe_seleccionado_id: String = "lyra"

# Referencias a nodos UI principales
@onready var boton_volver: Button = %BotonVolver
@onready var contenedor_pestanas_heroes: HBoxContainer = %ContenedorPestanasHeroes
@onready var etiqueta_nombre: Label = %EtiquetaNombreHeroe
@onready var etiqueta_rol: Label = %EtiquetaRolHeroe
@onready var sprite_busto: Sprite2D = %SpriteBustoHeroe
@onready var etiqueta_nivel: Label = %EtiquetaNivel
@onready var barra_experiencia: ProgressBar = %BarraExperiencia
@onready var etiqueta_xp_texto: Label = %EtiquetaXPTexto
@onready var etiqueta_puntos_disp: Label = %EtiquetaPuntosDisponibles
@onready var boton_resetear_puntos: Button = %BotonResetearPuntos
@onready var boton_resetear_nivel: Button = %BotonResetearNivel
@onready var boton_subir_nivel_prueba: Button = %BotonSubirNivelPrueba

# Estadísticas base escaladas
@onready var etiqueta_hp: Label = %EtiquetaHP
@onready var etiqueta_ataque: Label = %EtiquetaAtaque
@onready var etiqueta_defensa: Label = %EtiquetaDefensa
@onready var etiqueta_cadencia: Label = %EtiquetaCadencia

# Paneles de habilidades y pasivas
@onready var boton_comprar_pasiva1: Button = %BotonComprarPasiva1
@onready var boton_comprar_pasiva2: Button = %BotonComprarPasiva2
@onready var boton_comprar_mejora_act: Button = %BotonComprarMejoraActivable
@onready var boton_comprar_segunda_act: Button = %BotonComprarSegundaActivable

@onready var etiqueta_pasiva1_titulo: Label = %EtiquetaPasiva1Titulo
@onready var etiqueta_pasiva1_desc: Label = %EtiquetaPasiva1Desc
@onready var etiqueta_pasiva2_titulo: Label = %EtiquetaPasiva2Titulo
@onready var etiqueta_pasiva2_desc: Label = %EtiquetaPasiva2Desc
@onready var etiqueta_act1_titulo: Label = %EtiquetaAct1Titulo
@onready var etiqueta_act1_desc: Label = %EtiquetaAct1Desc
@onready var etiqueta_act2_titulo: Label = %EtiquetaAct2Titulo
@onready var etiqueta_act2_desc: Label = %EtiquetaAct2Desc

# Variables de animación de sprite
var _tiempo_anim: float = 0.0
var _frame_actual: int = 0
var _hframes_actual: int = 1
var _fps_actual: float = 10.0


func _ready() -> void:
	boton_volver.pressed.connect(_al_pulsar_volver)
	boton_resetear_puntos.pressed.connect(_al_pulsar_resetear)
	if boton_resetear_nivel != null:
		boton_resetear_nivel.pressed.connect(_al_pulsar_resetear_nivel)
	if boton_subir_nivel_prueba != null:
		boton_subir_nivel_prueba.pressed.connect(_al_pulsar_subir_nivel_prueba)

	boton_comprar_pasiva1.pressed.connect(func(): _intentar_compra("pasiva_1"))
	boton_comprar_pasiva2.pressed.connect(func(): _intentar_compra("pasiva_2"))
	boton_comprar_mejora_act.pressed.connect(func(): _intentar_compra("mejora_activable"))
	boton_comprar_segunda_act.pressed.connect(func(): _intentar_compra("segunda_activable"))

	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null:
		if gestor.has_signal("habilidades_heroe_actualizadas"):
			gestor.habilidades_heroe_actualizadas.connect(_al_actualizar_habilidades_heroe)
		if gestor.has_signal("heroe_experiencia_actualizada"):
			gestor.heroe_experiencia_actualizada.connect(_al_actualizar_xp_heroe)
		if gestor.has_signal("heroe_subio_nivel"):
			gestor.heroe_subio_nivel.connect(_al_subir_nivel_heroe)

	_configurar_pestanas_heroes()
	seleccionar_heroe("lyra")


func _process(delta: float) -> void:
	# Animar el busto de idle en tiempo real de forma fluida
	if sprite_busto != null and _hframes_actual > 1:
		_tiempo_anim += delta
		var duracion_frame: float = 1.0 / max(1.0, _fps_actual)
		if _tiempo_anim >= duracion_frame:
			_tiempo_anim -= duracion_frame
			_frame_actual = (_frame_actual + 1) % _hframes_actual
			sprite_busto.frame = _frame_actual


func _configurar_pestanas_heroes() -> void:
	for hijo in contenedor_pestanas_heroes.get_children():
		hijo.queue_free()

	var gestor = get_node_or_null("/root/GestorGlobal")
	for id_h in LISTA_HEROES:
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(140, 42)
		btn.text = id_h.capitalize()
		if gestor != null and gestor.catalogo_heroes.has(id_h):
			btn.text = gestor.catalogo_heroes[id_h].get("nombre", id_h.capitalize())

		# Captura del ID en el lambda
		var hid_fijo: String = id_h
		btn.pressed.connect(func(): seleccionar_heroe(hid_fijo))
		contenedor_pestanas_heroes.add_child(btn)


func seleccionar_heroe(id_h: String) -> void:
	heroe_seleccionado_id = id_h
	_cargar_busto_heroe(id_h)
	_refrescar_datos_heroe()


func _cargar_busto_heroe(id_h: String) -> void:
	if not DATOS_BUSTOS.has(id_h) or sprite_busto == null:
		return

	var d: Dictionary = DATOS_BUSTOS[id_h]
	var ruta: String = d["ruta"]
	if ResourceLoader.exists(ruta):
		sprite_busto.texture = load(ruta)
		sprite_busto.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_hframes_actual = d["hframes"]
		_fps_actual = d["fps"]
		sprite_busto.hframes = _hframes_actual
		sprite_busto.vframes = 1
		sprite_busto.frame = 0
		_frame_actual = 0
		_tiempo_anim = 0.0

		sprite_busto.scale = d["escala"]
		sprite_busto.position = d["offset"]


func _refrescar_datos_heroe() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor == null:
		return

	var datos_progreso: Dictionary = gestor.asegurar_datos_progreso_heroe(heroe_seleccionado_id)
	var datos_catalogo: Dictionary = gestor.catalogo_heroes.get(heroe_seleccionado_id, {})

	etiqueta_nombre.text = datos_catalogo.get("nombre", heroe_seleccionado_id.capitalize())
	etiqueta_rol.text = datos_catalogo.get("rol", "Héroe Celular")

	var nivel: int = int(datos_progreso.get("nivel", 1))
	var xp: int = int(datos_progreso.get("experiencia", 0))
	var xp_req: int = gestor.obtener_xp_requerida_para_siguiente_nivel(nivel)
	var pts_disp: int = int(datos_progreso.get("puntos_habilidad_disponibles", 0))

	etiqueta_nivel.text = "NIVEL %d / 10" % nivel
	if nivel >= 10:
		barra_experiencia.max_value = 1
		barra_experiencia.value = 1
		etiqueta_xp_texto.text = "¡NIVEL MÁXIMO!"
	else:
		barra_experiencia.max_value = xp_req if xp_req > 0 else 100
		barra_experiencia.value = xp
		etiqueta_xp_texto.text = "%d / %d XP" % [xp, xp_req]

	etiqueta_puntos_disp.text = "PUNTOS DISPONIBLES: %d" % pts_disp

	# Estadísticas escaladas
	var stats = gestor.obtener_estadisticas_escaladas(heroe_seleccionado_id)
	etiqueta_hp.text = "❤️ Vida Máx: %d" % int(stats.get("vida_maxima", 100))
	etiqueta_ataque.text = "⚔️ Poder Ataque: %.1f" % float(stats.get("ataque", 18))
	etiqueta_defensa.text = "🛡️ Defensa: %d" % int(stats.get("defensa", 5))
	var tiempo_atq: float = float(datos_catalogo.get("tiempo_entre_ataques", 1.0)) * float(stats.get("multiplicador_tiempo_ataque", 1.0))
	etiqueta_cadencia.text = "⚡ Cadencia: %.2fs" % tiempo_atq

	# Configurar textos y botones según el héroe seleccionado
	_actualizar_paneles_habilidades(datos_progreso, pts_disp)


func _actualizar_paneles_habilidades(datos_progreso: Dictionary, pts_disp: int) -> void:
	match heroe_seleccionado_id:
		"lyra":
			etiqueta_pasiva1_titulo.text = "Pasiva 1: Maestría Táctica (Arco & Daga)"
			etiqueta_pasiva1_desc.text = "Combina ambas armas: cada 3er ataque a distancia hace retroceder e inmoviliza al objetivo por 1.0s, y cada 3er ataque cuerpo a cuerpo lo envenena. En modo Desatada todos los ataques envenenan."

			etiqueta_pasiva2_titulo.text = "Pasiva 2: Escudo de Supervivencia Celular"
			etiqueta_pasiva2_desc.text = "Al recibir un golpe letal que fuera a derrotar a Lyra, la salva dejándola con 1 PV y despliega un escudo protector morado con rayos que la vuelve completamente inmune al daño durante 3.0s."

			etiqueta_act1_titulo.text = "Activable: Desatada (Base Nivel 1) + Mejora"
			etiqueta_act1_desc.text = "Entra en frenesí bioluminiscente aumentando daño y velocidad.\nMejora (3 pts): Al dar orden de movimiento lejana (> rango a distancia), Lyra se teletransporta instantáneamente al destino."

			etiqueta_act2_titulo.text = "Segunda Activable: Ráfaga Sucesiva de Flechas"
			etiqueta_act2_desc.text = "Disponible sólo mientras Lyra esté Desatada: desata una rápida sucesión de 5 flechas direccionadas de alto impacto hacia el blanco."

		"macrofago":
			etiqueta_pasiva1_titulo.text = "Pasiva 1: Regeneración Fagocítica Permanente"
			etiqueta_pasiva1_desc.text = "Tiene una probabilidad permanente del 22% de restaurar salud al recibir cualquier impacto, sin necesidad de tener el escudo activo."

			etiqueta_pasiva2_titulo.text = "Pasiva 2: Contraataque Ácido con Escudo"
			etiqueta_pasiva2_desc.text = "Mientras el Escudo Fagocítico esté activo, devuelve un 35% del daño recibido en cuerpo a cuerpo y ralentiza al atacante."

			etiqueta_act1_titulo.text = "Activable: Escudo Fagocítico (Base Nivel 1) + Mejora"
			etiqueta_act1_desc.text = "Crea una bio-burbuja protectora que absorbe daño y mitiga ataques.\nMejora (3 pts): El efecto de repeler y empujar a los enemigos cercanos se activa periódicamente cada 1.6s mientras el escudo esté activo."

			etiqueta_act2_titulo.text = "Segunda Activable: Provocación Celular (Taunt)"
			etiqueta_act2_desc.text = "Disponible sólo mientras el Escudo esté activo: emite un pulso que fuerza a todos los patógenos en un área grande (240px) a fijar a Phagos como objetivo de ataque."

		"dendritica":
			etiqueta_pasiva1_titulo.text = "Pasiva 1: Resonancia Vital de Emergencia"
			etiqueta_pasiva1_desc.text = "Cuando sus compañeros aliados O la propia Aura bajan del 30% de vida, proyecta un escudo bioenergético de emergencia y otorga +15% de velocidad."

			etiqueta_pasiva2_titulo.text = "Pasiva 2: Vulnerabilidad Enzimática"
			etiqueta_pasiva2_desc.text = "Su ataque básico tiene una probabilidad (20%) de dejar vulnerable al enemigo, aumentando todo el daño que reciba de Aura y sus aliados un 15%."

			etiqueta_act1_titulo.text = "Activable: Aura Regenerativa (Base Nivel 1) + Mejora"
			etiqueta_act1_desc.text = "Crea un área celular en el suelo que cura a Aura y a todos los aliados dentro.\nMejora (3 pts): El área de curación ralentiza un 45% a todo enemigo que entre en ella."

			etiqueta_act2_titulo.text = "Segunda Activable: Expansión de Curación (+150%)"
			etiqueta_act2_desc.text = "Disponible sólo mientras el Aura esté activa: expande el área de curación y ralentización un 150% (radio 2.5x) para cubrir casi todo el lecho vascular."

	# Estado de botones
	_configurar_boton_habilidad(boton_comprar_pasiva1, datos_progreso.get("pasiva_1_desbloqueada", false), 2, pts_disp)
	_configurar_boton_habilidad(boton_comprar_pasiva2, datos_progreso.get("pasiva_2_desbloqueada", false), 2, pts_disp)
	_configurar_boton_habilidad(boton_comprar_mejora_act, datos_progreso.get("mejora_activable_desbloqueada", false), 3, pts_disp)
	_configurar_boton_habilidad(boton_comprar_segunda_act, datos_progreso.get("segunda_activable_desbloqueada", false), 3, pts_disp)


func _configurar_boton_habilidad(btn: Button, desbloqueada: bool, costo: int, pts_disp: int) -> void:
	if btn == null:
		return
	if desbloqueada:
		btn.text = "ADQUIRIDA ✓"
		btn.disabled = true
		btn.modulate = Color(0.4, 1.4, 0.6, 1.0)
	else:
		btn.text = "Desbloquear (%d pts)" % costo
		if pts_disp >= costo:
			btn.disabled = false
			btn.modulate = Color(1.2, 1.0, 0.4, 1.0)
		else:
			btn.disabled = true
			btn.modulate = Color(0.6, 0.6, 0.6, 0.7)


func _intentar_compra(tipo_habilidad: String) -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("desbloquear_habilidad"):
		gestor.desbloquear_habilidad(heroe_seleccionado_id, tipo_habilidad)


func _al_pulsar_resetear() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("restablecer_puntos_habilidad"):
		gestor.restablecer_puntos_habilidad(heroe_seleccionado_id)


func _al_pulsar_resetear_nivel() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("restablecer_nivel_heroe"):
		gestor.restablecer_nivel_heroe(heroe_seleccionado_id)
		_refrescar_datos_heroe()


func _al_pulsar_subir_nivel_prueba() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("subir_nivel_heroe_prueba"):
		gestor.subir_nivel_heroe_prueba(heroe_seleccionado_id)
		_refrescar_datos_heroe()


func _al_actualizar_habilidades_heroe(id_h: String) -> void:
	if id_h == heroe_seleccionado_id:
		_refrescar_datos_heroe()


func _al_actualizar_xp_heroe(id_h: String, _exp_act: int, _exp_req: int) -> void:
	if id_h == heroe_seleccionado_id:
		_refrescar_datos_heroe()


func _al_subir_nivel_heroe(id_h: String, _nuevo_nivel: int) -> void:
	if id_h == heroe_seleccionado_id:
		_refrescar_datos_heroe()


func _al_pulsar_volver() -> void:
	get_tree().change_scene_to_file(RUTA_MENU_PRINCIPAL)
