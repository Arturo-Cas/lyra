extends Node2D
class_name NivelSupervivencia

## Modo Supervivencia: El último bastión
## Aislado del Modo Historia. Reutiliza héroes, enemigos y tarjetas existentes.

const PANTALLA_ANCHO: float = 1152.0
const PANTALLA_ALTO: float = 648.0
const MAPA_COLUMNAS: int = 5
const MAPA_FILAS: int = 5
const MAPA_ANCHO: float = PANTALLA_ANCHO * MAPA_COLUMNAS # 5760
const MAPA_ALTO: float = PANTALLA_ALTO * MAPA_FILAS     # 3240
const CENTRO_MAPA: Vector2 = Vector2(MAPA_ANCHO * 0.5, MAPA_ALTO * 0.5)
const MARGEN_JUGABLE: float = 16.0
const EXCEDENTE_CAMARA_PX: float = 400.0
const MULTIPLICADOR_RADIO_EXPLOSION_ELITE: float = 1.5
const DANO_BASE_EXPLOSION_ELITE: float = 18.0
const QUEMADURA_BASE_EXPLOSION_ELITE: float = 16.0
const PORCENTAJE_BONO_DANO_FRENESI_SUP: float = 0.30

const ESCENA_HEROE_LYRA: PackedScene = preload("res://Supervivencia/LyraSupervivencia.tscn")
const ESCENA_HEROE_PHAGOS: PackedScene = preload("res://Supervivencia/PhagosSupervivencia.tscn")
const ESCENA_HEROE_AURA: PackedScene = preload("res://Supervivencia/AuraSupervivencia.tscn")
const ESCENA_ENEMIGO_BASE: PackedScene = preload("res://escenas/Enemigos/EnemigoTentaculos.tscn")
const ESCENA_ENEMIGO_MEDIO: PackedScene = preload("res://escenas/Enemigos/TromboVastago.tscn")
const ESCENA_ENEMIGO_ESPICULO: PackedScene = preload("res://Supervivencia/EspiculoSupervivencia.tscn")
const ESCENA_ENEMIGO_FUERTE: PackedScene = preload("res://escenas/Enemigos/CorazaHematica.tscn")
const ESCENA_ENEMIGO_NEXO: PackedScene = preload("res://escenas/Enemigos/NexoIgneo.tscn")
const ESCENA_BOLA_FUEGO_ELITE: PackedScene = preload("res://escenas/Enemigos/BolaFuegoNexo.tscn")
const ESCENA_JEFE_1: PackedScene = preload("res://Supervivencia/JefeMundo1Supervivencia.tscn")
const ESCENA_JEFE_2: PackedScene = preload("res://Supervivencia/XenoCystSupervivencia.tscn")
const ESCENA_JEFE_3: PackedScene = preload("res://Supervivencia/JefeFinalNihilSupervivencia.tscn")
const SCRIPT_PANTALLA_MEJORAS: GDScript = preload("res://Supervivencia/PantallaMejorasSupervivencia.gd")
const SCRIPT_TUTORIAL_SUP: GDScript = preload("res://Supervivencia/TutorialSupervivencia.gd")
const SCRIPT_BARRA_CIRCULAR: GDScript = preload("res://Supervivencia/BarraCircular.gd")
const SCRIPT_BARRA_VIDA_ENEMIGO: GDScript = preload("res://scripts/Enemigos/BarraVidaEnemigo.gd")
const SCRIPT_QUEMADURA_ENEMIGO: GDScript = preload("res://Supervivencia/EfectoQuemaduraEnemigo.gd")
const SCRIPT_PODERES: GDScript = preload("res://Supervivencia/PoderesSupervivencia.gd")

const SHADER_SUELO: Shader = preload("res://Supervivencia/suelo_transicion.gdshader")
const TEX_AVATAR_LYRA: Texture2D = preload("res://sprites/UI/Avatares/avatar_lyra.png")
const TEX_AVATAR_PHAGOS: Texture2D = preload("res://sprites/UI/Avatares/avatar_phagos.png")
const TEX_AVATAR_AURA: Texture2D = preload("res://sprites/UI/Avatares/avatar_aura.png")
const TEX_HAB_LYRA_1: Texture2D = preload("res://sprites/UI/Habilidades/icono_desatada.png")
const TEX_HAB_LYRA_2: Texture2D = preload("res://sprites/UI/Habilidades/icono_rafaga.png")
const TEX_HAB_PHAGOS_1: Texture2D = preload("res://sprites/UI/Habilidades/icono_escudo.png")
const TEX_HAB_PHAGOS_2: Texture2D = preload("res://sprites/UI/Habilidades/icono_provocar.png")
const TEX_HAB_AURA_1: Texture2D = preload("res://sprites/UI/Habilidades/icono_curacion.png")
const TEX_HAB_AURA_2: Texture2D = preload("res://sprites/UI/Habilidades/icono_resonancia_escudo.png")
const SCRIPT_QUISTE: GDScript = preload("res://Supervivencia/QuisteEmboscada.gd")
const SCRIPT_QUISTE_GIGANTE: GDScript = preload("res://Supervivencia/QuisteGiganteContencion.gd")
const SFX_REVIVIR: AudioStream = preload("res://sounds/revive_sound.ogg")
const SFX_CLICK_SELECCION: AudioStream = preload("res://audio/ui/seleccion_heroe_op2.wav")
const SFX_VESICULA: AudioStream = preload("res://Supervivencia/audios_opciones/vesicula_op3.wav")
const TEX_PISO_CALMADO: Texture2D = preload("res://Supervivencia/Piso calmado.webp")
const TEX_PISO_INTERMEDIO: Texture2D = preload("res://Supervivencia/Suelo Zona intermedia.webp")
const TEX_PISO_PELIGROSO: Texture2D = preload("res://Supervivencia/Suelo zona peligrosa.webp")
const TEX_PILAR_SHEET: Texture2D = preload("res://Supervivencia/Pilar_sheet.png")
const TEX_QUISTE_SHEET: Texture2D = preload("res://Supervivencia/Quiste_sheet.png")
const TEX_VESICULA_SHEET: Texture2D = preload("res://Supervivencia/Vesicula_sheet.png")
const TEX_CONTENCION_CIAN_SHEET: Texture2D = preload("res://Supervivencia/Zona de contencion_sheet.png")
const TEX_CONTENCION_SHEET: Texture2D = preload("res://Supervivencia/Zona_contencion_roja_sheet.png")
const TEX_TUMBA: Texture2D = preload("res://Supervivencia/tumba.png")
const TEX_CRUZ_CURA_SHEET: Texture2D = preload("res://Supervivencia/cruz_cura_sheet.png")
const TEX_ICONO_ESCUADRON: Texture2D = preload("res://Supervivencia/icono_escuadron.png")
const TEX_ICONO_CONJUNTA: Texture2D = preload("res://Supervivencia/icono_conjunta.png")

@onready var camara: Camera2D = $CamaraLibre
@onready var contenedor_suelo: ColorRect = $Suelo5x5
@onready var contenedor_entidades: Node2D = $EntidadesYSort
@onready var capa_niebla: Sprite2D = $CapaNiebla

@onready var interfaz_supervivencia: CanvasLayer = $InterfazSupervivencia
@onready var lbl_tiempo: Label = $HUDSupervivencia/PanelSuperior/BarraSuperior/LblTiempo
@onready var lbl_explorado: Label = $HUDSupervivencia/PanelSuperior/BarraSuperior/LblExplorado
@onready var lbl_puntos: Label = $HUDSupervivencia/PanelSuperior/BarraSuperior/LblPuntos
@onready var lbl_revivir: Label = $HUDSupervivencia/PanelSuperior/BarraSuperior/LblRevivir
@onready var barra_celulas: ProgressBar = $HUDSupervivencia/PanelSuperior/BarraSuperior/BarraCelulas
@onready var panel_tooltip_hud: PanelContainer = $HUDSupervivencia/PanelTooltipHUD
@onready var lbl_tooltip_hud: Label = $HUDSupervivencia/PanelTooltipHUD/LblTooltipHUD

@onready var btn_todos: Button = $HUDSupervivencia/BtnTodos
@onready var btn_conjunta: Button = $HUDSupervivencia/ContenedorConjunta/BtnConjunta
@onready var barra_conjunta_0: ProgressBar = $HUDSupervivencia/ContenedorConjunta/BarraConjuntaTriColor/BarraConjunta0
@onready var barra_conjunta_1: ProgressBar = $HUDSupervivencia/ContenedorConjunta/BarraConjuntaTriColor/BarraConjunta1
@onready var barra_conjunta_2: ProgressBar = $HUDSupervivencia/ContenedorConjunta/BarraConjuntaTriColor/BarraConjunta2
@onready var indicador_jefe: PanelContainer = $HUDSupervivencia/IndicadorJefeFuera
@onready var lbl_indicador_jefe: Label = $HUDSupervivencia/IndicadorJefeFuera/LblIndicadorJefe
@onready var panel_fin: PanelContainer = $HUDSupervivencia/PanelFinSupervivencia
@onready var lbl_titulo_fin: Label = $HUDSupervivencia/PanelFinSupervivencia/VBoxFin/LblTituloFin
@onready var lbl_resumen_fin: Label = $HUDSupervivencia/PanelFinSupervivencia/VBoxFin/LblResumenFin
@onready var btn_reintentar: Button = $HUDSupervivencia/PanelFinSupervivencia/VBoxFin/BtnReintentar
@onready var btn_menu_principal: Button = $HUDSupervivencia/PanelFinSupervivencia/VBoxFin/BtnMenuPrincipal

const SCRIPT_LISTA_RECORDS_SUPERVIVENCIA: Script = preload("res://scripts/ListaRecordsSupervivencia.gd")

# Estado de cámara libre
const UMBRAL_ARRASTRE_CAMARA_PX: float = 12.0
const TIEMPO_MAX_TAP_MOVIMIENTO_MSEC: int = 350
const AMORTIGUACION_INERCIA_CAMARA: float = 8.5
const VELOCIDAD_MAX_INERCIA_CAMARA: float = 2800.0
var _arrastrando_camara: bool = false
var _ultimo_pos_raton: Vector2 = Vector2.ZERO
var _ultimo_pos_touch: Vector2 = Vector2.ZERO
var _touch_arrastre_id: int = -1
var _touch_inicio_pos: Vector2 = Vector2.ZERO
var _touch_inicio_msec: int = 0
var _touch_fue_arrastre: bool = false
var _drag_camara_pendiente: Vector2 = Vector2.ZERO
var _velocidad_inercia_camara: Vector2 = Vector2.ZERO
var _ultimo_drag_camara_msec: int = 0
var _siguiendo_escuadron_camara: bool = false
var _heroes_seguidos_camara: Array[CharacterBody2D] = []

# Escuadrón y selección múltiple
var heroes_supervivencia: Array[CharacterBody2D] = []
var heroes_seleccionados: Array[CharacterBody2D] = []
var _seleccion_es_multiple: bool = false

# Niebla de guerra dinámica
var _imagen_niebla: Image
var _textura_niebla: ImageTexture
const NIEBLA_ESCALA: int = 16
const RADIO_VISION_PX: float = 340.0
var _celdas_exploradas: int = 0
var _total_celdas_niebla: int = 1
var _mapa_explorado: PackedByteArray = PackedByteArray()
var _posiciones_ocupadas: Array[Vector2] = []
var _timer_poi: float = 30.0

# Progreso de partida, oleadas y puntuación
var tiempo_sobrevivido: float = 0.0
var enemigos_eliminados: int = 0
var pois_completados: int = 0
var celulas_verdes: float = 0.0
var _timer_oleada: float = 8.0
var _timer_jefe: float = 120.0
var _indice_jefe: int = 0
var _contador_oleadas_nexo: int = 0
var _apariciones_por_tipo_jefe: Array[int] = [0, 0, 0]
var _jefes_activos: Array[Node2D] = []
var _topes_rotos_jefe: int = 0
var _cola_tarjetas_heroe: Array[int] = []
var _ultimo_tap_boton: Dictionary = {}
var _cooldowns_hab1: Array[float] = [0.0, 0.0, 0.0]
var _cooldowns_hab2: Array[float] = [0.0, 0.0, 0.0]
var _reproductor_musica: AudioStreamPlayer = null
var _tween_cambio_musica: Tween = null
var _ruta_musica_actual: String = ""
var _jefes_aparecidos_para_musica: int = 0
var _musica_qui_activa: bool = false
var _ruta_musica_previa_quiste: String = ""
var _poderes: Node2D = null
var _tarjetas_comunes_elegidas: int = 0
var _ids_exclusivas_elegidas: Array[String] = []
var _pilares_activos_lava: bool = true
var _revivir_restantes: int = 3
var _hito_50_alcanzado: bool = false
var _hito_100_alcanzado: bool = false
var _indicadores_tumbas: Array[PanelContainer] = []
var _indicadores_zonas: Array[PanelContainer] = []
var _indicadores_cc: Array[PanelContainer] = []
var _item_revivir_peligro_generado: bool = false

# Modificadores de tarjetas Sacrificio / Recompensa
var _mult_carga_frenesi_sup: float = 1.0
var _mult_cooldown_frenesi_sup: float = 1.0
var _mult_cooldown_hab_sup: float = 1.0
var _mult_curacion_sacrificio_sup: float = 1.0
var _ataques_quemadura_sup: bool = false
var _regen_pasiva_sacrificio_sup: float = 0.0

# --- EVENTO DE CONTENCIÓN CRÍTICA (CON RELOJ) ---
const RADIO_CONTENCION_CRITICA: float = 820.0
const INTERVALO_CONTENCION_CRITICA: float = 150.0
const DURACION_ESPERA_CONTENCION: float = 45.0
const DURACION_DESAFIO_CONTENCION: float = 60.0

var _timer_contencion_critica: float = INTERVALO_CONTENCION_CRITICA
var _estado_cc: int = 0 # 0: Inactivo, 1: Esperando entrada (45s), 2: Cuenta atrás 5s, 3: Activo (60s)
var _centro_cc: Vector2 = Vector2.ZERO
var _timer_cc_espera: float = 45.0
var _timer_cc_inicio: float = 5.0
var _timer_cc_desafio: float = 60.0
var _apariciones_quiste_gigante_cc: int = 0
var _nivel_aparicion_quiste_cc: int = 0
var _timer_onda_quiste_cc: float = 0.0
var _intervalo_onda_quiste_cc: float = 0.0
var _dano_onda_quiste_cc: float = 0.0
var _dps_quemadura_onda_quiste_cc: float = 0.0
var _cc_jefe1_spawneado: bool = false
var _cc_jefe2_spawneado: bool = false
var _nodo_area_cc: Node2D = null
var _nodo_niebla_cc: ColorRect = null
var _pilares_cc: Array[StaticBody2D] = []
var _quiste_cc: Node2D = null
var _enemigos_congelados_cc: Array[Dictionary] = []
var _enemigos_internos_cc: Array[Node2D] = []
var _panel_reloj_cc: PanelContainer = null
var _lbl_reloj_cc: Label = null
var _lbl_conteo_cc: Label = null

const SHADER_VESICULA_MORADA: Shader = preload("res://shaders/vesicula_morada.gdshader")
const SFX_VESICULA_MORADA_RUTA: String = "res://audio/vesicula_morada_opcion1.wav"
var _tooltip_activo_control: Control = null
var _cargas_conjuntas: Array[float] = [100.0, 100.0, 100.0] # Disponible al inicio de la partida
var _cooldown_conjunta: float = 0.0
var _conjunta_en_curso: bool = false
var _perks_activos_supervivencia: Dictionary = {}
var _conteo_cartas_elegidas: Dictionary = {}
var _bajas_lyra_supervivencia: int = 0
var _cargas_sobrecarga_inmune_sup: int = 0
const MAX_CARGAS_SOBRECARGA_NV1: int = 15
const MAX_CARGAS_SOBRECARGA_NV2: int = 25
var _resumen_tarjetas_elegidas: Dictionary = {}
var _orden_tarjetas_elegidas: Array[String] = []
var _nihil_derrotados_sup: int = 0
var _recompensas_otorgadas: bool = false

const MUSICA_MUNDO_1: String = "res://audio/Batalla mundo 1.wav"
const MUSICA_JEFE_1: String = "res://audio/Jefe mundo1.wav"
const MUSICA_MUNDO_2: String = "res://audio/Musica de fondo mundo 2.wav"
const MUSICA_JEFE_2: String = "res://audio/Jefe Xeno Cyst.wav"
const MUSICA_MUNDO_3: String = "res://audio/Musica de fondo niveles 11 al 13.wav"
const MUSICA_JEFE_3: String = "res://audio/Musica de fondo jefe final.wav"
const MUSICA_SUPERVIVENCIA: String = "res://audio/Musica supervivencia.mp3"
const MUSICA_QUISTE_GIGANTE: String = "res://audio/Musica de quiste gigante.mp3"
const MUSICAS_COMBATE_SUPERVIVENCIA: Array[String] = [
	MUSICA_MUNDO_1,
	MUSICA_JEFE_1,
	MUSICA_MUNDO_2,
	MUSICA_JEFE_2,
	MUSICA_MUNDO_3,
	MUSICA_JEFE_3
]

func _ready() -> void:
	# Traducir los textos definidos directamente en la escena al idioma activo.
	if lbl_titulo_fin != null:
		lbl_titulo_fin.text = tr("survival_end_title")
	if btn_reintentar != null:
		btn_reintentar.text = tr("battle_retry")
	if btn_menu_principal != null:
		btn_menu_principal.text = tr("battle_main_menu")
	var gestor_evo := get_node_or_null("/root/GestorGlobal")
	if gestor_evo != null and "crono_desatada_activa" in gestor_evo:
		gestor_evo.set("crono_desatada_activa", false)
	_configurar_navegacion_5x5()
	_configurar_musica()
	_configurar_camara()
	_conectar_hud()
	_generar_suelo_5x5()
	_inicializar_niebla()
	_generar_pilares_iniciales()
	_generar_puntos_de_interes()
	_instanciar_escuadron_inicial()
	_poderes = Node2D.new()
	_poderes.set_script(SCRIPT_PODERES)
	add_child(_poderes)
	if _poderes.has_method("inicializar"):
		_poderes.call("inicializar", contenedor_entidades, heroes_supervivencia)
	if _poderes.has_method("desplegar_triangulo_torres_mapa"):
		_poderes.call("desplegar_triangulo_torres_mapa")
	contenedor_entidades.child_entered_tree.connect(_al_entrar_entidad_supervivencia)
	call_deferred("_verificar_tutorial_primera_vez")


func _exit_tree() -> void:
	var gestor_evo := get_node_or_null("/root/GestorGlobal")
	if gestor_evo != null:
		if gestor_evo.has_method("detener_todos_sfx_bucle"):
			gestor_evo.detener_todos_sfx_bucle()
		if "crono_desatada_activa" in gestor_evo:
			gestor_evo.set("crono_desatada_activa", false)
			if gestor_evo.has_method("establecer_crono_audio"):
				gestor_evo.call("establecer_crono_audio", false)
	var arbol := get_tree()
	if arbol != null:
		for n_fx in arbol.get_nodes_in_group("fx_crono_desatada"):
			if is_instance_valid(n_fx):
				n_fx.queue_free()


func _verificar_tutorial_primera_vez() -> void:
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor == null:
		return
	if gestor.get("tutorial_supervivencia_visto") == true:
		return
	var tut := CanvasLayer.new()
	tut.set_script(SCRIPT_TUTORIAL_SUP)
	tut.connect("tutorial_cerrado", func():
		if "tutorial_supervivencia_visto" in gestor:
			gestor.set("tutorial_supervivencia_visto", true)
			if gestor.has_method("guardar_progreso_en_disco"):
				gestor.call("guardar_progreso_en_disco")
	)
	add_child(tut)

func _al_entrar_entidad_supervivencia(nodo: Node) -> void:
	# Detectar flechas de Ráfaga de Flechas de Lyra para contarlas como ataques básicos en Supervivencia
	if nodo is Area2D and ("Proyectil" in nodo.name or (nodo.get_script() != null and "Proyectil" in str(nodo.get_script().resource_path))):
		call_deferred("_verificar_flecha_rafaga_lyra", nodo)
	if (nodo is CharacterBody2D or nodo.has_method("aplicar_escalado_tiempo") or nodo.is_in_group("enemigos")) and not nodo.is_in_group("heroes"):
		call_deferred("_escalar_enemigo_por_tiempo", nodo)
	if (nodo is CharacterBody2D or nodo.is_in_group("enemigos")) and not nodo.get_meta("elite_probabilidad_evaluada_sup", false):
		nodo.set_meta("elite_probabilidad_evaluada_sup", true)
		call_deferred("_intentar_aplicar_elite_automatico", nodo)


func _intentar_aplicar_elite_automatico(nodo: Node) -> void:
	if not is_instance_valid(nodo) or nodo.is_queued_for_deletion() or nodo.is_in_group("heroes") or not nodo.is_in_group("enemigos"):
		return
	if nodo.get_meta("es_elite_supervivencia", false) or randf() >= _obtener_probabilidad_elite_enemigo():
		return
	var elite: Node2D = nodo as Node2D
	if elite == null:
		return
	var modificador: String = _aplicar_modificador_elite_supervivencia(elite)
	_conectar_explosion_elite(elite, modificador)


func _cambiar_musica_por_aparicion_jefe() -> void:
	_jefes_aparecidos_para_musica += 1
	var opciones: Array[String] = MUSICAS_COMBATE_SUPERVIVENCIA.duplicate()
	if _jefes_aparecidos_para_musica >= 2:
		opciones.append(MUSICA_SUPERVIVENCIA)
	if opciones.size() > 1 and opciones.has(_ruta_musica_actual):
		opciones.erase(_ruta_musica_actual)
	var ruta: String = opciones[randi_range(0, opciones.size() - 1)]
	_cambiar_musica(ruta)


func _escalar_enemigo_por_tiempo(nodo: Node) -> void:
	if not is_instance_valid(nodo) or nodo.is_queued_for_deletion():
		return
	if nodo.has_meta("escalado_tiempo_sup") or nodo.is_in_group("heroes"):
		return
	var es_jefe_root: bool = nodo.has_method("aplicar_escalado_tiempo")
	if not es_jefe_root and not nodo.is_in_group("enemigos"):
		return
	# No escalar subnodos internos de un jefe que ya gestiona su propio escalado desde la raíz (ej. Nihil Genome)
	var p_actual: Node = nodo.get_parent()
	while p_actual != null and p_actual != contenedor_entidades:
		if p_actual.has_method("aplicar_escalado_tiempo"):
			return
		p_actual = p_actual.get_parent()
	# No escalar minas por número de golpes
	if "golpes_para_destruir" in nodo:
		nodo.set_meta("escalado_tiempo_sup", true)
		return
	nodo.set_meta("escalado_tiempo_sup", true)
	var minutos: float = maxf(0.0, tiempo_sobrevivido / 60.0)
	if minutos <= 0.05:
		return
	# Escalado continuo por tiempo (sin tope rígido) + salto adicional al derrotar jefes y Nihil
	var nivel_tope: float = float(_topes_rotos_jefe)
	var bono_nihil: float = float(_nihil_derrotados_sup)

	# Solo los enemigos generados por el Quiste reciben este factor extra, combinado aquí con el escalado normal por tiempo.
	var mult_quiste: float = maxf(1.0, float(nodo.get_meta("multiplicador_estadisticas_quiste_cc", 1.0)))
	var mult_ritmo_quiste: float = 1.0 + (mult_quiste - 1.0) * 0.5
	# Curva suave en dos fases: 0–5 min crece al 40%, a partir del min 5 a ritmo normal (sin salto brusco)
	var minutos_efectivos: float = minf(minutos, 5.0) * 0.4 + maxf(0.0, minutos - 5.0)
	var mult_vida: float = (1.0 + minutos_efectivos * (0.22 + 0.12 * bono_nihil) + nivel_tope * 0.18) * mult_quiste
	var mult_dano: float = (1.0 + minutos_efectivos * (0.09 + 0.05 * bono_nihil) + nivel_tope * 0.08) * mult_quiste
	var mult_vel: float = minf(1.65, 1.0 + minutos_efectivos * (0.02 + 0.012 * bono_nihil) + nivel_tope * 0.015) * mult_ritmo_quiste
	var mult_cad: float = minf(1.55, 1.0 + minutos_efectivos * (0.02 + 0.01 * bono_nihil) + nivel_tope * 0.012) * mult_ritmo_quiste
	var mult_cad_aplicado: float = minf(1.0 / 0.65, mult_cad)
	var bono_defensa: float = floorf((minutos_efectivos * (0.45 + 0.25 * bono_nihil) + nivel_tope * 0.5) * mult_quiste)
	nodo.set_meta("multiplicador_vida_escalado_sup", mult_vida)
	nodo.set_meta("multiplicador_dano_escalado_sup", mult_dano)
	nodo.set_meta("multiplicador_vel_escalado_sup", mult_vel)
	nodo.set_meta("multiplicador_cadencia_escalado_sup", mult_cad_aplicado)
	_escalar_enfriamientos_enemigo(nodo, mult_cad_aplicado)
	if es_jefe_root:
		nodo.call("aplicar_escalado_tiempo", mult_vida, mult_dano, mult_vel, bono_defensa, mult_cad_aplicado)
		return
	var es_split_trombo: bool = ("nivel_division" in nodo and int(nodo.get("nivel_division")) > 1)
	if not es_split_trombo:
		if "vida_maxima_original" in nodo:
			nodo.set("vida_maxima_original", snapped(float(nodo.get("vida_maxima_original")) * mult_vida, 1.0))
		if "vida_maxima" in nodo and "vida_actual" in nodo:
			var nueva_vida: float = snapped(float(nodo.get("vida_maxima")) * mult_vida, 1.0)
			nodo.set("vida_maxima", nueva_vida)
			nodo.set("vida_actual", nueva_vida)
			var barra_v = nodo.get_node_or_null("BarraVida")
			if barra_v == null:
				barra_v = nodo.get("barra_vida") if "barra_vida" in nodo else null
			if barra_v != null and is_instance_valid(barra_v) and "max_value" in barra_v:
				barra_v.set("max_value", nueva_vida)
				barra_v.set("value", nueva_vida)
	if "poder_ataque" in nodo:
		nodo.set("poder_ataque", snapped(float(nodo.get("poder_ataque")) * mult_dano, 0.5))
	if "dano_bola_fuego" in nodo:
		nodo.set("dano_bola_fuego", snapped(float(nodo.get("dano_bola_fuego")) * mult_dano, 0.5))
	for prop_dano in ["dano_contacto_pasivo", "dano_espina", "dano_impacto_aumentado"]:
		if prop_dano in nodo:
			nodo.set(prop_dano, snapped(float(nodo.get(prop_dano)) * mult_dano, 0.5))
	if "defensa" in nodo:
		nodo.set("defensa", snapped((float(nodo.get("defensa")) + bono_defensa) * mult_quiste, 0.5))
	if "velocidad_movimiento" in nodo:
		var vel_actual: float = float(nodo.get("velocidad_movimiento"))
		if vel_actual > 0.0:
			nodo.set("velocidad_movimiento", snapped(vel_actual * mult_vel, 1.0))
	if "velocidad_embestida" in nodo:
		nodo.set("velocidad_embestida", snapped(float(nodo.get("velocidad_embestida")) * minf(1.35, mult_vel), 1.0))
	if "velocidad_salto" in nodo:
		nodo.set("velocidad_salto", snapped(float(nodo.get("velocidad_salto")) * mult_vel, 1.0))
	if "velocidad_vuelo" in nodo:
		nodo.set("velocidad_vuelo", snapped(float(nodo.get("velocidad_vuelo")) * mult_vel, 1.0))


func _escalar_enfriamientos_enemigo(nodo: Node, mult_cadencia: float) -> void:
	# La pausa mínima del 65% evita que habilidades muy rápidas pierdan su ventana de respuesta.
	# Al reducir también el temporizador activo en la misma proporción, el beneficio empieza sin reiniciar la habilidad.
	var escalados: Array = [
		["tiempo_entre_ataques", ["temporizador_ataque", "timer_accion"]],
		["tiempo_espera_entre_saltos", ["temporizador_espera_salto"]],
		["tiempo_carga_ataque", ["temporizador_estado"]],
		["tiempo_fatiga", []],
		["intervalo_poner_huevo", ["temporizador_huevo"]],
		["duracion_puesta_huevo", ["temporizador_estado_puesta"]],
		["tiempo_recarga_cura", ["cooldown_cura"]],
		["tiempo_recarga_desplazamiento", ["cooldown_desplazamiento"]],
		["tiempo_recarga_ataque", ["cooldown_ataque"]],
		["cadencia_ataque", ["temporizador_disparo"]],
		["intervalo_eclosion", ["temporizador_eclosion"]],
		["intervalo_ataque_distancia", ["temporizador_ataque_distancia"]],
		["intervalo_recarga_embestidas", ["temporizador_recarga_embestidas"]]
	]
	for datos in escalados:
		var propiedad_tiempo: String = datos[0]
		if propiedad_tiempo not in nodo:
			continue
		var tiempo_anterior: float = float(nodo.get(propiedad_tiempo))
		if tiempo_anterior <= 0.0:
			continue
		var tiempo_nuevo: float = maxf(tiempo_anterior * 0.65, tiempo_anterior / mult_cadencia)
		nodo.set(propiedad_tiempo, tiempo_nuevo)
		var factor_tiempo: float = tiempo_nuevo / tiempo_anterior
		for propiedad_temporizador in datos[1]:
			if propiedad_temporizador in nodo:
				var restante: float = float(nodo.get(propiedad_temporizador))
				if restante > 0.0:
					nodo.set(propiedad_temporizador, restante * factor_tiempo)


func _verificar_flecha_rafaga_lyra(proyectil: Node) -> void:
	if not is_instance_valid(proyectil) or heroes_supervivencia.is_empty():
		return
	var raw_lyra = heroes_supervivencia[0]
	if is_instance_valid(raw_lyra) and not raw_lyra.is_queued_for_deletion() and raw_lyra.get("ejecutando_rafaga") == true:
		var lyra := raw_lyra as CharacterBody2D
		var dano_rafaga: float = float(lyra.get("poder_ataque")) * 0.85
		var inc_carga: float = clampf(dano_rafaga / 14.0, 2.2, 5.2)
		_cargas_conjuntas[0] = minf(100.0, _cargas_conjuntas[0] + inc_carga)
		if _poderes != null and _poderes.has_method("al_atacar_heroe"):
			_poderes.call("al_atacar_heroe", lyra, dano_rafaga)

func _configurar_musica() -> void:
	_reproductor_musica = AudioStreamPlayer.new()
	_reproductor_musica.volume_db = -6.0
	if AudioServer.get_bus_index("Musica") != -1:
		_reproductor_musica.bus = "Musica"
	add_child(_reproductor_musica)
	_reproductor_musica.finished.connect(func():
		if _reproductor_musica.stream != null:
			_reproductor_musica.play()
	)
	_cambiar_musica(MUSICA_SUPERVIVENCIA)

func _cambiar_musica(ruta: String) -> void:
	if _musica_qui_activa and ruta != MUSICA_QUISTE_GIGANTE:
		_ruta_musica_previa_quiste = ruta
		return
	if _reproductor_musica == null:
		return
	if not ResourceLoader.exists(ruta):
		push_warning("[Supervivencia] No se encontró la pista de música: %s" % ruta)
		return
	var stream := load(ruta) as AudioStream
	if stream == null:
		push_warning("[Supervivencia] No se pudo cargar la pista de música: %s" % ruta)
		return
	if ruta == _ruta_musica_actual and _reproductor_musica.playing:
		return
	if _tween_cambio_musica != null and _tween_cambio_musica.is_valid():
		_tween_cambio_musica.kill()
	_ruta_musica_actual = ruta
	if not _reproductor_musica.playing:
		_reproductor_musica.stream = stream
		_reproductor_musica.volume_db = -40.0
		_reproductor_musica.play()
		_tween_cambio_musica = create_tween()
		_tween_cambio_musica.tween_property(_reproductor_musica, "volume_db", -6.0, 0.8)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		return
	_tween_cambio_musica = create_tween()
	_tween_cambio_musica.tween_property(_reproductor_musica, "volume_db", -40.0, 0.55)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_cambio_musica.tween_callback(func():
		if is_instance_valid(_reproductor_musica) and _ruta_musica_actual == ruta:
			_reproductor_musica.stream = stream
			_reproductor_musica.play()
	)
	_tween_cambio_musica.tween_property(_reproductor_musica, "volume_db", -6.0, 0.75)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _actualizar_escala_elite_supervivencia() -> void:
	if contenedor_entidades == null:
		return
	for nodo in contenedor_entidades.get_children():
		if not is_instance_valid(nodo) or nodo.is_queued_for_deletion() or not nodo is Node2D or not nodo.has_meta("factor_escala_elite_sup"):
			continue
		var escala_aplicada: Vector2 = nodo.get_meta("escala_elite_aplicada_sup", nodo.scale)
		if not nodo.scale.is_equal_approx(escala_aplicada):
			nodo.scale *= float(nodo.get_meta("factor_escala_elite_sup", 1.0))
			nodo.set_meta("escala_elite_aplicada_sup", nodo.scale)

func _configurar_navegacion_5x5() -> void:
	var nav_region := NavigationRegion2D.new()
	var nav_poly := NavigationPolygon.new()
	var contorno := PackedVector2Array([
		Vector2(MARGEN_JUGABLE, MARGEN_JUGABLE),
		Vector2(MAPA_ANCHO - MARGEN_JUGABLE, MARGEN_JUGABLE),
		Vector2(MAPA_ANCHO - MARGEN_JUGABLE, MAPA_ALTO - MARGEN_JUGABLE),
		Vector2(MARGEN_JUGABLE, MAPA_ALTO - MARGEN_JUGABLE)
	])
	nav_poly.add_outline(contorno)
	nav_poly.make_polygons_from_outlines()
	nav_region.navigation_polygon = nav_poly
	add_child(nav_region)
	_crear_limites_fisicos_margen()

func _crear_limites_fisicos_margen() -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.name = "LimitesMargenJugable"
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	var grosor: float = 80.0
	var configs := [
		[Vector2(MAPA_ANCHO * 0.5, MARGEN_JUGABLE - grosor * 0.5), Vector2(MAPA_ANCHO, grosor)],
		[Vector2(MAPA_ANCHO * 0.5, MAPA_ALTO - MARGEN_JUGABLE + grosor * 0.5), Vector2(MAPA_ANCHO, grosor)],
		[Vector2(MARGEN_JUGABLE - grosor * 0.5, MAPA_ALTO * 0.5), Vector2(grosor, MAPA_ALTO)],
		[Vector2(MAPA_ANCHO - MARGEN_JUGABLE + grosor * 0.5, MAPA_ALTO * 0.5), Vector2(grosor, MAPA_ALTO)],
	]
	for cfg in configs:
		var col := CollisionShape2D.new()
		var shp := RectangleShape2D.new()
		shp.size = cfg[1]
		col.shape = shp
		col.position = cfg[0]
		cuerpo.add_child(col)
	add_child(cuerpo)

func _configurar_camara() -> void:
	camara.position = CENTRO_MAPA
	# Excedente reducido en los 4 lados sobre la niebla permanente (NieblaPermanenteBordes) para despejar el HUD.
	var margen_cam: int = 175
	camara.limit_left = -margen_cam
	camara.limit_top = -margen_cam
	camara.limit_right = int(MAPA_ANCHO) + margen_cam
	camara.limit_bottom = int(MAPA_ALTO) + margen_cam
	camara.make_current()

func _conectar_hud() -> void:
	var es_movil_hud: bool = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	btn_todos.icon = TEX_ICONO_ESCUADRON
	btn_todos.text = "" if es_movil_hud else "4"
	if es_movil_hud:
		btn_todos.custom_minimum_size = Vector2(110.0, 52.0) * 1.24
		btn_todos.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var cont_tarjetas: Control = null
		if interfaz_supervivencia != null:
			cont_tarjetas = interfaz_supervivencia.get_node_or_null("ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas") as Control
		if cont_tarjetas != null:
			btn_todos.reparent(cont_tarjetas)
			btn_todos.size_flags_horizontal = Control.SIZE_SHRINK_END
		var cont_conj := btn_conjunta.get_parent() as Control
		if cont_conj != null:
			cont_conj.anchor_top = 1.0
			cont_conj.anchor_bottom = 1.0
			cont_conj.offset_left = -146.0
			cont_conj.offset_right = -12.0
			cont_conj.offset_top = -96.0
			cont_conj.offset_bottom = -12.0
	btn_todos.pressed.connect(_seleccionar_todos)
	btn_conjunta.icon = TEX_ICONO_CONJUNTA
	btn_conjunta.text = "" if es_movil_hud else "R"
	if es_movil_hud:
		btn_conjunta.custom_minimum_size *= 1.24
		btn_conjunta.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_conjunta.tooltip_text = "Frenesí celular (R): Requiere recarga de 40s y al menos 1 barra llena (morado/azul/verde). Solo participan héroes vivos al 100%."
	btn_conjunta.pressed.connect(_activar_habilidad_conjunta)
	btn_reintentar.pressed.connect(func():
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	if btn_menu_principal != null:
		btn_menu_principal.pressed.connect(func():
			if interfaz_supervivencia != null and interfaz_supervivencia.has_method("salir_al_menu_principal"):
				interfaz_supervivencia.salir_al_menu_principal()
			else:
				get_tree().paused = false
				if GestorGlobal != null and GestorGlobal.has_method("reiniciar_estado_partida"):
					GestorGlobal.reiniciar_estado_partida()
				get_tree().change_scene_to_file("res://escenas/MenuPrincipal.tscn")
		)
	_conectar_tooltips_hud()
	if interfaz_supervivencia != null:
		if interfaz_supervivencia.has_signal("heroe_seleccionado_por_interfaz"):
			interfaz_supervivencia.heroe_seleccionado_por_interfaz.connect(_seleccionar_heroe_indice)
		if interfaz_supervivencia.has_signal("habilidad_heroe_solicitada"):
			interfaz_supervivencia.habilidad_heroe_solicitada.connect(func(idx: int): _activar_habilidad_heroe(idx, false))
		if interfaz_supervivencia.has_signal("segunda_habilidad_heroe_solicitada"):
			interfaz_supervivencia.segunda_habilidad_heroe_solicitada.connect(func(idx: int): _activar_habilidad_heroe(idx, true))
	if GestorGlobal != null and GestorGlobal.has_signal("ajustes_jugabilidad_cambiados"):
		if not GestorGlobal.ajustes_jugabilidad_cambiados.is_connected(_al_cambiar_ajustes_jugabilidad_sup):
			GestorGlobal.ajustes_jugabilidad_cambiados.connect(_al_cambiar_ajustes_jugabilidad_sup)

func _conectar_tooltips_hud() -> void:
	var items := [
		[lbl_tiempo, "Tiempo Sobrevivido: Duración total de esta incursión en El Último Bastión."],
		[lbl_explorado, "Mapa Explorado: Porcentaje de niebla despejada en las 25 pantallas (5×5).\n• 50%: Revela la dirección de las Zonas de Contención.\n• 100%: Aparece una Vesícula morada brillante frente a los héroes con 1 carta de héroe a elegir entre 3 al azar y 1 objeto de revivir."],
		[lbl_puntos, "Puntuación: Suma tiempo, bajas, exploración y puntos de interés completados."],
		[lbl_revivir, "Resurrecciones Restantes: Solo puedes revivir héroes caídos hasta 3 veces por partida."],
		[barra_celulas, "Células Verdes: Llénala al 100% recogiendo orbes para elegir una tarjeta de mejora."]
	]
	for item in items:
		var ctrl: Control = item[0]
		var texto: String = item[1]
		ctrl.mouse_entered.connect(func():
			_tooltip_activo_control = ctrl
			lbl_tooltip_hud.text = tr(texto)
			panel_tooltip_hud.visible = true
		)
		ctrl.mouse_exited.connect(func():
			if _tooltip_activo_control == ctrl:
				_tooltip_activo_control = null
				panel_tooltip_hud.visible = false
		)
		ctrl.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
				if _tooltip_activo_control == ctrl and panel_tooltip_hud.visible:
					_tooltip_activo_control = null
					panel_tooltip_hud.visible = false
				else:
					_tooltip_activo_control = ctrl
					lbl_tooltip_hud.text = tr(texto)
					panel_tooltip_hud.visible = true
		)

func _activar_habilidad_heroe(idx: int, es_segunda: bool = false) -> void:
	if idx >= 0 and idx < heroes_supervivencia.size():
		var raw_h = heroes_supervivencia[idx]
		if is_instance_valid(raw_h) and not raw_h.is_queued_for_deletion():
			var h := raw_h as CharacterBody2D
			if es_segunda and h.has_method("activar_segunda_habilidad"):
				h.activar_segunda_habilidad()
			elif not es_segunda and h.has_method("activar_habilidad"):
				h.activar_habilidad()

func _al_cambiar_ajustes_jugabilidad_sup() -> void:
	if GestorGlobal == null:
		return
	if "camara_seguimiento_multiple" in GestorGlobal and not bool(GestorGlobal.camara_seguimiento_multiple):
		_siguiendo_escuadron_camara = false
	if "seleccion_constante_supervivencia" in GestorGlobal and not bool(GestorGlobal.seleccion_constante_supervivencia):
		_deseleccionar_todos_heroes()


func _actualizar_resalte_seleccion_hud(indice_individual: int) -> void:
	if interfaz_supervivencia != null and interfaz_supervivencia.has_method("actualizar_resalte_botones"):
		interfaz_supervivencia.actualizar_resalte_botones(indice_individual)
	if btn_todos != null:
		if _seleccion_es_multiple and not heroes_seleccionados.is_empty():
			btn_todos.modulate = Color(1.25, 1.18, 0.58, 1.0)
		else:
			btn_todos.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _deseleccionar_todos_heroes() -> void:
	heroes_seleccionados.clear()
	_seleccion_es_multiple = false
	for h in heroes_supervivencia:
		if is_instance_valid(h) and h.has_method("establecer_seleccionado"):
			h.establecer_seleccionado(false)
	_actualizar_resalte_seleccion_hud(-1)


func _seleccionar_heroe_indice(idx: int) -> void:
	if idx >= 0 and idx < heroes_supervivencia.size():
		var raw_elegido = heroes_supervivencia[idx]
		if is_instance_valid(raw_elegido) and not raw_elegido.is_queued_for_deletion():
			var elegido := raw_elegido as CharacterBody2D
			var ahora := Time.get_ticks_msec() / 1000.0
			var anterior: float = _ultimo_tap_boton.get(idx, -10.0)
			var seleccion_constante: bool = GestorGlobal != null and "seleccion_constante_supervivencia" in GestorGlobal and bool(GestorGlobal.seleccion_constante_supervivencia)
			if seleccion_constante and not _seleccion_es_multiple and heroes_seleccionados.size() == 1 and heroes_seleccionados[0] == elegido and (ahora - anterior > 0.35):
				_ultimo_tap_boton[idx] = ahora
				_deseleccionar_todos_heroes()
				return
			heroes_seleccionados = [elegido]
			_seleccion_es_multiple = false
			_reproducir_sonido_click_seleccion()
			for raw_h in heroes_supervivencia:
				if is_instance_valid(raw_h) and raw_h.has_method("establecer_seleccionado"):
					raw_h.establecer_seleccionado(raw_h == elegido)
			_actualizar_resalte_seleccion_hud(idx)
			if ahora - anterior <= 0.35:
				_siguiendo_escuadron_camara = false
				_drag_camara_pendiente = Vector2.ZERO
				_velocidad_inercia_camara = Vector2.ZERO
				camara.position = elegido.position
				_limitar_camara()
			_ultimo_tap_boton[idx] = ahora

func _seleccionar_todos() -> void:
	var vivos_actuales: Array[CharacterBody2D] = []
	for h in heroes_supervivencia:
		if not is_instance_valid(h) or h.is_queued_for_deletion():
			continue
		if "vida_actual" in h and float(h.get("vida_actual")) <= 0.0:
			continue
		vivos_actuales.append(h)
	var seleccion_constante: bool = GestorGlobal != null and "seleccion_constante_supervivencia" in GestorGlobal and bool(GestorGlobal.seleccion_constante_supervivencia)
	if seleccion_constante and _seleccion_es_multiple and heroes_seleccionados.size() == vivos_actuales.size() and not vivos_actuales.is_empty():
		_deseleccionar_todos_heroes()
		return
	heroes_seleccionados = vivos_actuales
	if not heroes_seleccionados.is_empty():
		_reproducir_sonido_click_seleccion()
	for h in heroes_seleccionados:
		if h.has_method("establecer_seleccionado"):
			h.establecer_seleccionado(true)
	_seleccion_es_multiple = not heroes_seleccionados.is_empty()
	_actualizar_resalte_seleccion_hud(-1)

func _generar_suelo_5x5() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_SUELO
	mat.set_shader_parameter("tex_calmado", TEX_PISO_CALMADO)
	mat.set_shader_parameter("tex_intermedio", TEX_PISO_INTERMEDIO)
	mat.set_shader_parameter("tex_peligroso", TEX_PISO_PELIGROSO)
	mat.set_shader_parameter("repeticiones", Vector2(5.0, 5.0))
	contenedor_suelo.material = mat
	if not _item_revivir_peligro_generado:
		_item_revivir_peligro_generado = true
		_generar_item_revivir_peligro()

func _generar_item_revivir_peligro() -> void:
	var esquinas_peligro: Array[Vector2] = [
		Vector2(PANTALLA_ANCHO * 0.5, PANTALLA_ALTO * 0.5),
		Vector2(PANTALLA_ANCHO * 4.5, PANTALLA_ALTO * 0.5),
		Vector2(PANTALLA_ANCHO * 0.5, PANTALLA_ALTO * 4.5),
		Vector2(PANTALLA_ANCHO * 4.5, PANTALLA_ALTO * 4.5)
	]
	var pos: Vector2 = esquinas_peligro[randi() % esquinas_peligro.size()]
	var nodo := Node2D.new()
	nodo.position = pos
	nodo.z_index = 4
	nodo.add_to_group("items_revivir_peligro")
	var halo := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a := (float(i) / 16.0) * TAU
		pts.append(Vector2(cos(a), sin(a)) * 28.0)
	halo.polygon = pts
	halo.color = Color(0.25, 1.0, 0.55, 0.28)
	nodo.add_child(halo)
	var lbl := Label.new()
	lbl.text = "⚕️"
	lbl.add_theme_font_size_override("font_size", 32)
	lbl.position = Vector2(-18, -22)
	nodo.add_child(lbl)
	contenedor_entidades.add_child(nodo)

func _inicializar_niebla() -> void:
	var w: int = int(MAPA_ANCHO / NIEBLA_ESCALA)
	var h: int = int(MAPA_ALTO / NIEBLA_ESCALA)
	_total_celdas_niebla = w * h
	_mapa_explorado.resize(_total_celdas_niebla)
	_mapa_explorado.fill(0)
	_imagen_niebla = Image.create(w, h, false, Image.FORMAT_RGBA8)
	_imagen_niebla.fill(Color(0.03, 0.01, 0.05, 0.92))
	_textura_niebla = ImageTexture.create_from_image(_imagen_niebla)
	capa_niebla.texture = _textura_niebla
	capa_niebla.centered = false
	capa_niebla.position = Vector2.ZERO
	capa_niebla.scale = Vector2(NIEBLA_ESCALA, NIEBLA_ESCALA)
	capa_niebla.z_index = 50

	# Shader en capa_niebla: usa la misma escala FBM de mundo y paleta que la niebla permanente exterior,
	# y se desvanece suavemente hacia los 4 bordes para que nunca se note un corte recto.
	var sh_niebla_sup := Shader.new()
	sh_niebla_sup.code = """shader_type canvas_item;
uniform vec2 tamano_mapa = vec2(5760.0, 3240.0);
uniform vec4 color_abismo_profundo : source_color = vec4(0.010, 0.004, 0.018, 1.0);
uniform vec4 color_niebla_media : source_color = vec4(0.055, 0.022, 0.078, 0.94);
uniform vec4 color_nube_roja_fondo : source_color = vec4(0.46, 0.055, 0.115, 0.42);
uniform vec4 color_nube_roja_frontal : source_color = vec4(0.86, 0.14, 0.22, 0.48);
uniform float velocidad_niebla = 0.055;
uniform float velocidad_rojo = 0.050;
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = rot * p * 2.02 + vec2(13.7, 29.3);
		a *= 0.5;
	}
	return v;
}
void fragment() {
	vec4 mask = texture(TEXTURE, UV);
	if (mask.a <= 0.01) {
		COLOR = vec4(0.0);
	} else {
		vec2 pos_mundo = UV * tamano_mapa;
		vec2 p_fbm = pos_mundo / 340.0;
		float n1 = fbm(p_fbm + vec2(TIME * velocidad_niebla, TIME * velocidad_niebla * 0.4));
		float n2 = fbm(p_fbm * 1.45 - vec2(TIME * velocidad_rojo, -TIME * velocidad_rojo * 0.45));
		vec3 col = mix(color_abismo_profundo.rgb, color_niebla_media.rgb, smoothstep(0.22, 0.78, n1));
		float rojo_bg = smoothstep(0.38, 0.82, n2);
		float rojo_fg = smoothstep(0.55, 0.90, n1 * 0.45 + n2 * 0.55);
		col = mix(col, color_nube_roja_fondo.rgb, rojo_bg * color_nube_roja_fondo.a);
		col = mix(col, color_nube_roja_frontal.rgb, rojo_fg * color_nube_roja_frontal.a);

		// Desvanecimiento suave hacia el borde exterior para eliminar el corte de CapaNiebla
		vec2 d_min = pos_mundo;
		vec2 d_max = tamano_mapa - pos_mundo;
		float dist_interior = min(min(d_min.x, d_max.x), min(d_min.y, d_max.y));
		float fade_borde = smoothstep(0.0, 95.0, dist_interior + (n1 - 0.5) * 32.0);
		COLOR = vec4(col, mask.a * fade_borde);
	}
}"""
	var mat_niebla_sup := ShaderMaterial.new()
	mat_niebla_sup.shader = sh_niebla_sup
	mat_niebla_sup.set_shader_parameter("tamano_mapa", Vector2(MAPA_ANCHO, MAPA_ALTO))
	capa_niebla.material = mat_niebla_sup

	# Niebla permanente exterior unificada (en espacio de mundo, sin estiramientos ni cortes rectos).
	# Comparte estética/FBM con la niebla explorable pero añade una sutil veta carmesí/ámbar en el borde.
	var margen_ext: float = EXCEDENTE_CAMARA_PX + 120.0
	var tamano_total := Vector2(MAPA_ANCHO + margen_ext * 2.0, MAPA_ALTO + margen_ext * 2.0)

	var fondo_ext := ColorRect.new()
	fondo_ext.name = "FondoExcedente5x5"
	fondo_ext.position = Vector2(-margen_ext, -margen_ext)
	fondo_ext.size = tamano_total
	fondo_ext.color = Color(0.015, 0.008, 0.025, 1.0)
	fondo_ext.z_index = -20
	fondo_ext.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo_ext)

	var sh_borde := Shader.new()
	sh_borde.code = """shader_type canvas_item;
uniform vec2 tamano_mapa = vec2(5760.0, 3240.0);
uniform float margen_ext = 520.0;
uniform float radio_esquina = 210.0;
uniform float multiplicador_alpha = 1.0;
uniform float sellar_borde_externo = 0.0;
uniform vec4 color_abismo_profundo : source_color = vec4(0.010, 0.004, 0.018, 1.0);
uniform vec4 color_niebla_media : source_color = vec4(0.075, 0.022, 0.068, 0.96);
uniform vec4 color_nube_roja_fondo : source_color = vec4(0.46, 0.055, 0.115, 0.55);
uniform vec4 color_nube_roja_frontal : source_color = vec4(0.86, 0.14, 0.22, 0.65);
uniform vec4 color_veta_borde : source_color = vec4(1.0, 0.28, 0.18, 1.0);
uniform float velocidad_niebla = 0.055;
uniform float velocidad_rojo = 0.050;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = rot * p * 2.02 + vec2(13.7, 29.3);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 tamano_total = tamano_mapa + vec2(margen_ext * 2.0);
	vec2 pos_mundo = UV * tamano_total - vec2(margen_ext);

	// Distancia exacta al borde recto (para sellar el corte físico del suelo)
	vec2 d_min = -pos_mundo;
	vec2 d_max = pos_mundo - tamano_mapa;
	float dist_rect = max(max(d_min.x, d_max.x), max(d_min.y, d_max.y));

	// Distancia con esquinas redondeadas para disimular las 4 puntas cuadradas
	vec2 mitad = tamano_mapa * 0.5;
	vec2 p_rel = abs(pos_mundo - mitad) - (mitad - vec2(radio_esquina));
	float dist_redondeada = length(max(p_rel, vec2(0.0))) + min(max(p_rel.x, p_rel.y), 0.0) - radio_esquina;

	// Salida rápida dentro del mapa jugable para ahorrar GPU
	if (dist_redondeada < -165.0 && dist_rect < -165.0) {
		COLOR = vec4(0.0);
	} else {
		// Escala isotrópica de mundo (sin estiramientos)
		vec2 p_fbm = pos_mundo / 340.0;
		float n_forma = fbm(pos_mundo / 560.0 + vec2(4.2, 8.7)); // Irregularidad amplia fija
		float n1 = fbm(p_fbm + vec2(TIME * velocidad_niebla, TIME * velocidad_niebla * 0.4));
		float n2 = fbm(p_fbm * 1.45 - vec2(TIME * velocidad_rojo, -TIME * velocidad_rojo * 0.45));
		float n3 = fbm(p_fbm * 2.6 + vec2(-TIME * velocidad_rojo * 0.6, TIME * velocidad_niebla * 0.7));
		float n_borde = mix(n1, n2, 0.5);

		// Combina irregularidad fija (entrantes/salientes naturales) + movimiento orgánico de niebla
		float desplazamiento = (n_forma - 0.5) * 95.0 + (n_borde - 0.5) * 58.0;
		float dist_org = dist_redondeada + 26.0 + desplazamiento;
		float alpha = smoothstep(-58.0, 4.0, dist_org);

		// Sello garantizado en el corte recto físico de Suelo5x5 para que nunca se vea la costura
		float opacidad_sello = smoothstep(-8.0, 2.0, dist_rect);
		alpha = max(alpha, opacidad_sello);

		// Composición volumétrica coherente con la niebla explorable pero ligeramente más carmesí/densa
		vec3 col = mix(color_abismo_profundo.rgb, color_niebla_media.rgb, smoothstep(0.22, 0.78, n1));
		float rojo_bg = smoothstep(0.36, 0.80, n2);
		float rojo_fg = smoothstep(0.52, 0.88, n1 * 0.45 + n2 * 0.55);
		col = mix(col, color_nube_roja_fondo.rgb, rojo_bg * color_nube_roja_fondo.a);
		col = mix(col, color_nube_roja_frontal.rgb, rojo_fg * color_nube_roja_frontal.a);

		// Distintivo orgánico de zona intransitable: filamentos carmesí/ámbar respirando en la niebla
		float cresta = 1.0 - abs(n3 * 2.0 - 1.0);
		float filamentos = pow(clamp(cresta, 0.0, 1.0), 5.0);
		float mascara_ext = smoothstep(-25.0, 55.0, dist_org);
		float pulso = 0.72 + 0.28 * sin(TIME * 1.6 + n1 * 5.0 + n2 * 3.0);
		col += color_veta_borde.rgb * (filamentos * mascara_ext * pulso * 0.34);

		// Oscurecimiento suave muy profundo al alejarse mucho del mapa
		float lejania = smoothstep(140.0, 420.0, dist_rect);
		col = mix(col, color_abismo_profundo.rgb, lejania * 0.45);

		float alpha_out = alpha * multiplicador_alpha;
		// En la capa superior, solo afuera del área jugable (dist_rect >= 0, donde no hay personajes)
		// sube suavemente a 1.0 para fundirse sin costuras con el desvanecimiento de CapaNiebla.
		if (sellar_borde_externo > 0.5) {
			float sello_ext = smoothstep(-14.0, 8.0, dist_rect);
			alpha_out = mix(alpha_out, 1.0, sello_ext);
		}
		COLOR = vec4(col, alpha_out);
	}
}"""
	# Capa base opaca (debajo de héroes/enemigos z=0, encima de Suelo5x5 z=-10):
	# Oculta siempre el corte recto del suelo sin tapar nunca a héroes ni enemigos.
	var mat_borde_base := ShaderMaterial.new()
	mat_borde_base.shader = sh_borde
	mat_borde_base.set_shader_parameter("tamano_mapa", Vector2(MAPA_ANCHO, MAPA_ALTO))
	mat_borde_base.set_shader_parameter("margen_ext", margen_ext)
	mat_borde_base.set_shader_parameter("multiplicador_alpha", 1.0)
	var borde_base := ColorRect.new()
	borde_base.name = "NieblaPermanenteBordesBase"
	borde_base.position = Vector2(-margen_ext, -margen_ext)
	borde_base.size = tamano_total
	borde_base.z_index = -2
	borde_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	borde_base.material = mat_borde_base
	add_child(borde_base)

	# Capa superior translúcida sutil (encima de entidades y niebla explorable):
	# Da sensación de inmersión en la niebla cuando un personaje la roza sin ocultarlo.
	var mat_borde_bruma := ShaderMaterial.new()
	mat_borde_bruma.shader = sh_borde
	mat_borde_bruma.set_shader_parameter("tamano_mapa", Vector2(MAPA_ANCHO, MAPA_ALTO))
	mat_borde_bruma.set_shader_parameter("margen_ext", margen_ext)
	mat_borde_bruma.set_shader_parameter("multiplicador_alpha", 0.24)
	# Mantener en 0.0 para que la capa superior no recorte la punta de los pilares altos fuera de y=0;
	# el borde recto del suelo (Suelo5x5, z=-10) ya queda sellado al 100% por NieblaPermanenteBordesBase (z=-2).
	mat_borde_bruma.set_shader_parameter("sellar_borde_externo", 0.0)
	var borde_bruma := ColorRect.new()
	borde_bruma.name = "NieblaPermanenteBordesBruma"
	borde_bruma.position = Vector2(-margen_ext, -margen_ext)
	borde_bruma.size = tamano_total
	borde_bruma.z_index = 51
	borde_bruma.mouse_filter = Control.MOUSE_FILTER_IGNORE
	borde_bruma.material = mat_borde_bruma
	add_child(borde_bruma)

func _despejar_niebla_en(pos_mundo: Vector2) -> void:
	if _imagen_niebla == null:
		return
	var cx: int = int(pos_mundo.x / NIEBLA_ESCALA)
	var cy: int = int(pos_mundo.y / NIEBLA_ESCALA)
	var r: int = int(RADIO_VISION_PX / NIEBLA_ESCALA)
	var w: int = _imagen_niebla.get_width()
	var h: int = _imagen_niebla.get_height()
	var cambio: bool = false
	for y in range(maxi(0, cy - r), mini(h, cy + r + 1)):
		for x in range(maxi(0, cx - r), mini(w, cx + r + 1)):
			var dist := Vector2(x - cx, y - cy).length()
			if dist <= r:
				var c := _imagen_niebla.get_pixel(x, y)
				if c.a > 0.0:
					var nuevo_a := clampf((dist - r * 0.65) / (r * 0.35), 0.0, 1.0) * 0.92
					if nuevo_a < c.a:
						var idx_celda: int = y * w + x
						if nuevo_a < 0.85 and _mapa_explorado[idx_celda] == 0:
							_mapa_explorado[idx_celda] = 1
							_celdas_exploradas += 1
						_imagen_niebla.set_pixel(x, y, Color(c.r, c.g, c.b, nuevo_a))
						cambio = true
	if cambio:
		if _total_celdas_niebla > 0 and _celdas_exploradas < _total_celdas_niebla and float(_celdas_exploradas) / float(_total_celdas_niebla) >= 0.95:
			_celdas_exploradas = _total_celdas_niebla
			_mapa_explorado.fill(1)
			_imagen_niebla.fill(Color(0.0, 0.0, 0.0, 0.0))
		_textura_niebla.update(_imagen_niebla)

func obtener_porcentaje_explorado() -> float:
	if _total_celdas_niebla <= 0:
		return 0.0
	var real: float = float(_celdas_exploradas) / float(_total_celdas_niebla)
	return clampf((real / 0.95) * 100.0, 0.0, 100.0)

func _es_posicion_libre(pos: Vector2, min_dist: float = 180.0) -> bool:
	for p in _posiciones_ocupadas:
		if p.distance_to(pos) < min_dist:
			return false
	return true

func _posicion_lejos_de_pilares(pos: Vector2, min_dist: float = 155.0) -> bool:
	var _arbol_grp_923_1 := get_tree()
	var _nodos_grp_923_1: Array[Node] = []
	if _arbol_grp_923_1 != null:
		_nodos_grp_923_1 = _arbol_grp_923_1.get_nodes_in_group("pilares_lava")
	for p in _nodos_grp_923_1:
		if is_instance_valid(p) and p is Node2D:
			if (p as Node2D).global_position.distance_to(pos) < min_dist:
				return false
	return true

func _obtener_posicion_segura_sin_pilar(pos_deseada: Vector2, min_dist: float = 155.0) -> Vector2:
	var pos_clamped := pos_deseada.clamp(Vector2(110.0, 110.0), Vector2(MAPA_ANCHO - 110.0, MAPA_ALTO - 110.0))
	if _posicion_lejos_de_pilares(pos_clamped, min_dist):
		return pos_clamped
	var radios_prueba: Array[float] = [min_dist + 25.0, min_dist + 80.0, min_dist + 150.0]
	for radio: float in radios_prueba:
		for paso in range(12):
			var ang: float = float(paso) * (TAU / 12.0)
			var cand: Vector2 = (pos_clamped + Vector2(cos(ang), sin(ang)) * radio).clamp(Vector2(110.0, 110.0), Vector2(MAPA_ANCHO - 110.0, MAPA_ALTO - 110.0))
			if _posicion_lejos_de_pilares(cand, min_dist):
				return cand
	return pos_clamped

func obtener_posicion_nexo_supervivencia(pos_actual: Vector2 = Vector2.ZERO) -> Vector2:
	var heroes := _obtener_heroes_vivos()
	var limites_min := Vector2(500.0, 500.0)
	var limites_max := Vector2(MAPA_ANCHO - 500.0, MAPA_ALTO - 500.0)
	var mejor_posicion: Vector2 = CENTRO_MAPA
	var mejor_puntuacion: float = -1.0

	for _intento in range(64):
		var origen: Vector2 = CENTRO_MAPA
		if not heroes.is_empty():
			origen = heroes[randi() % heroes.size()].global_position
		var candidato: Vector2 = (origen + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(900.0, 1450.0)).clamp(limites_min, limites_max)
		if pos_actual != Vector2.ZERO and candidato.distance_to(pos_actual) < 450.0:
			continue
		if not _posicion_lejos_de_pilares(candidato, 235.0) or not _es_posicion_libre(candidato, 220.0):
			continue

		var distancia_heroe: float = INF
		for heroe in heroes:
			distancia_heroe = minf(distancia_heroe, candidato.distance_to(heroe.global_position))

		var distancia_nexo: float = INF
		for nodo in contenedor_entidades.get_children():
			if not is_instance_valid(nodo) or not (nodo is Node2D) or not ("id_enemigo" in nodo):
				continue
			if str(nodo.get("id_enemigo")) == "nexo_igneo" and float(nodo.get("vida_actual")) > 0.0:
				distancia_nexo = minf(distancia_nexo, candidato.distance_to((nodo as Node2D).global_position))

		var puntuacion := minf(distancia_heroe, distancia_nexo)
		if puntuacion > mejor_puntuacion:
			mejor_puntuacion = puntuacion
			mejor_posicion = candidato
		if distancia_heroe >= 850.0 and distancia_nexo >= 500.0:
			return candidato

	if mejor_puntuacion >= 0.0:
		return mejor_posicion
	return _obtener_posicion_segura_sin_pilar(CENTRO_MAPA, 235.0)

func _generar_pilares_iniciales() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(28):
		var pos := Vector2(rng.randf_range(260.0, MAPA_ANCHO - 260.0), rng.randf_range(240.0, MAPA_ALTO - 240.0))
		if pos.distance_to(CENTRO_MAPA) < 420.0 or not _es_posicion_libre(pos, 320.0):
			continue
		_posiciones_ocupadas.append(pos)
		_crear_pilar_translucido(pos)

func _crear_sprite_animado(sheet: Texture2D, num_frames: int = 15, fps: float = 10.0) -> AnimatedSprite2D:
	var anim := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.set_animation_loop("default", true)
	sf.set_animation_speed("default", fps)
	var fw: int = int(sheet.get_width() / float(num_frames))
	var fh: int = sheet.get_height()
	for i in range(num_frames):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(i * fw, 0, fw, fh)
		sf.add_frame("default", atlas)
	anim.sprite_frames = sf
	anim.play("default")
	return anim

func _crear_pilar_translucido(pos: Vector2) -> void:
	var pilar := StaticBody2D.new()
	pilar.position = pos
	pilar.add_to_group("pilares_lava")
	pilar.set_meta("timer_lava", randf_range(5.0, 11.0))
	
	var sprite := _crear_sprite_animado(TEX_PILAR_SHEET, 15, 10.0)
	sprite.scale = Vector2(0.85, 1.45) # Pilares más anchos y muy altos
	sprite.offset = Vector2(0, -145)
	pilar.add_child(sprite)
	pilar.set_meta("sprite_pilar", sprite)
	
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 42.0
	col.shape = shape
	pilar.add_child(col)
	contenedor_entidades.add_child(pilar)

func _generar_puntos_de_interes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# Garantizar 3 Zonas de Contención cerca del anillo intermedio sin pegarse a pilares
	for k in range(3):
		var ang := k * (TAU / 3.0) + 0.4
		var pos_cerca := CENTRO_MAPA + Vector2(cos(ang), sin(ang)) * rng.randf_range(540.0, 760.0)
		for _t in range(8):
			if _es_posicion_libre(pos_cerca, 220.0) and _posicion_lejos_de_pilares(pos_cerca, 235.0):
				break
			pos_cerca = CENTRO_MAPA + Vector2(cos(ang + rng.randf_range(-0.35, 0.35)), sin(ang + rng.randf_range(-0.35, 0.35))) * rng.randf_range(540.0, 820.0)
		_posiciones_ocupadas.append(pos_cerca)
		_crear_zona_contencion(pos_cerca)
	for i in range(36):
		var pos := Vector2(rng.randf_range(350.0, MAPA_ANCHO - 350.0), rng.randf_range(300.0, MAPA_ALTO - 300.0))
		if pos.distance_to(CENTRO_MAPA) < 480.0 or not _es_posicion_libre(pos, 220.0) or not _posicion_lejos_de_pilares(pos, 235.0):
			continue
		_posiciones_ocupadas.append(pos)
		_instanciar_poi_por_indice(i, pos)

func _instanciar_poi_por_indice(indice: int, pos: Vector2) -> void:
	var tipos := [TEX_QUISTE_SHEET, TEX_VESICULA_SHEET, TEX_CONTENCION_SHEET]
	var tex: Texture2D = tipos[indice % tipos.size()]
	if tex == TEX_CONTENCION_SHEET:
		_crear_zona_contencion(pos)
	elif tex == TEX_QUISTE_SHEET:
		_crear_quiste_emboscada(pos)
	else:
		_crear_vesicula_recursos(pos)

func _crear_zona_contencion(pos: Vector2) -> void:
	var es_ignea: bool = _poderes != null and _poderes.get("tiene_contencion_ignea") == true
	var tex_z: Texture2D = TEX_CONTENCION_SHEET if es_ignea else TEX_CONTENCION_CIAN_SHEET
	var zona := _crear_sprite_animado(tex_z, 15, 10.0)
	zona.position = pos
	zona.scale = Vector2(0.45, 0.34)
	zona.z_index = -1
	var barra := Node2D.new()
	barra.set_script(SCRIPT_BARRA_CIRCULAR)
	barra.set("max_value", 6.0)
	barra.set("value", 0.0)
	barra.set("radio", 150.0)
	barra.set("grosor", 22.0)
	barra.set("color_relleno", Color(1.0, 0.38, 0.08, 0.95) if es_ignea else Color(0.22, 0.95, 1.0, 0.95))
	barra.z_index = 2
	zona.add_child(barra)
	zona.set_meta("barra_circular", barra)
	zona.set_meta("progreso_contencion", 0.0)
	zona.set_meta("activada_fuego", false)
	zona.set_meta("ondas_restantes", 0)
	zona.set_meta("timer_onda", 0.0)
	zona.add_to_group("zonas_contencion")
	contenedor_entidades.add_child(zona)

func _convertir_zonas_contencion_a_rojas() -> void:
	var fw: int = int(TEX_CONTENCION_SHEET.get_width() / 15.0)
	var fh: int = TEX_CONTENCION_SHEET.get_height()
	var sf := SpriteFrames.new()
	sf.set_animation_loop("default", true)
	sf.set_animation_speed("default", 10.0)
	for i in range(15):
		var atlas := AtlasTexture.new()
		atlas.atlas = TEX_CONTENCION_SHEET
		atlas.region = Rect2(i * fw, 0, fw, fh)
		sf.add_frame("default", atlas)
	for nodo in contenedor_entidades.get_children():
		if nodo is AnimatedSprite2D and nodo.is_in_group("zonas_contencion"):
			var z := nodo as AnimatedSprite2D
			z.sprite_frames = sf
			z.play("default")
			var raw_bc_z = z.get_meta("barra_circular", null)
			if is_instance_valid(raw_bc_z) and raw_bc_z is Node2D:
				(raw_bc_z as Node2D).set("color_relleno", Color(1.0, 0.38, 0.08, 0.95))

func _soltar_cruz_cura(pos: Vector2) -> void:
	var cruz := _crear_sprite_animado(TEX_CRUZ_CURA_SHEET, 8, 12.0)
	cruz.position = pos
	cruz.scale = Vector2(0.95, 0.95)
	cruz.z_index = 5
	cruz.add_to_group("cruces_cura")
	contenedor_entidades.add_child(cruz)

func _crear_vesicula_recursos(pos: Vector2) -> void:
	var vesicula := _crear_sprite_animado(TEX_VESICULA_SHEET, 15, 10.0)
	vesicula.position = pos
	vesicula.scale = Vector2(0.32, 0.32)
	vesicula.add_to_group("vesiculas")
	contenedor_entidades.add_child(vesicula)

func _soltar_celula_verde(pos: Vector2) -> void:
	var celula := Polygon2D.new()
	celula.polygon = PackedVector2Array([Vector2(0, -10), Vector2(8, -3), Vector2(6, 8), Vector2(-6, 8), Vector2(-8, -3)])
	celula.color = Color(0.25, 1.0, 0.35, 0.95)
	celula.position = pos
	celula.z_index = 5
	celula.add_to_group("celulas_verdes")
	contenedor_entidades.add_child(celula)

func _soltar_orbe_morado(pos: Vector2) -> void:
	var orbe := Polygon2D.new()
	orbe.polygon = PackedVector2Array([Vector2(0, -10), Vector2(8, -3), Vector2(6, 8), Vector2(-6, 8), Vector2(-8, -3)])
	orbe.color = Color(0.75, 0.28, 1.0, 0.96)
	orbe.position = pos
	orbe.z_index = 5
	orbe.add_to_group("orbes_morados")
	contenedor_entidades.add_child(orbe)

func _crear_quiste_emboscada(pos: Vector2) -> void:
	var quiste_body := CharacterBody2D.new()
	quiste_body.set_script(SCRIPT_QUISTE)
	quiste_body.position = pos
	
	var col_body := CollisionShape2D.new()
	var shape_body := CircleShape2D.new()
	shape_body.radius = 36.0
	col_body.shape = shape_body
	quiste_body.add_child(col_body)
	
	var quiste := _crear_sprite_animado(TEX_QUISTE_SHEET, 15, 12.0)
	quiste.scale = Vector2(0.32, 0.32)
	quiste.pause()
	quiste.frame = 0
	quiste.sprite_frames.set_animation_loop("default", false)
	quiste_body.add_child(quiste)
	
	var barra := ProgressBar.new()
	barra.set_script(SCRIPT_BARRA_VIDA_ENEMIGO)
	barra.max_value = 150.0
	barra.value = 150.0
	barra.show_percentage = false
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.custom_minimum_size = Vector2(64, 8)
	barra.position = Vector2(-32, -55)
	quiste_body.add_child(barra)
	
	contenedor_entidades.add_child(quiste_body)
	quiste_body.configurar(heroes_supervivencia, contenedor_entidades, ESCENA_ENEMIGO_BASE, quiste, barra, func():
		pois_completados += 1
		celulas_verdes = minf(barra_celulas.max_value, celulas_verdes + 2.0)
	)

var _datos_escuadron_cache: Array[Dictionary] = []
var _jefe_activo: Node2D = null
var _nivel_tarjeta_pendiente: int = 1

func _instanciar_escuadron_inicial() -> void:
	var offsets := [
		Vector2(0, -60),
		Vector2(-70, 50),
		Vector2(70, 50)
	]
	var ids := ["lyra", "phagos", "aura"]
	if GestorGlobal != null and GestorGlobal.has_method("obtener_datos_escuadron"):
		_datos_escuadron_cache = GestorGlobal.obtener_datos_escuadron()
	heroes_supervivencia.clear()
	for i in range(3):
		if i >= _datos_escuadron_cache.size():
			_datos_escuadron_cache.append(_obtener_datos_heroe(ids[i]))
		var h := _crear_heroe_en_ranura(i, CENTRO_MAPA + offsets[i])
		heroes_supervivencia.append(h)
	heroes_seleccionados = heroes_supervivencia.duplicate()
	_seleccion_es_multiple = not heroes_seleccionados.is_empty()
	_actualizar_resalte_seleccion_hud(-1)
	for h in heroes_supervivencia:
		_despejar_niebla_en(h.position)
	if interfaz_supervivencia != null:
		if interfaz_supervivencia.has_method("configurar_retratos"):
			interfaz_supervivencia.configurar_retratos(_datos_escuadron_cache)
		if interfaz_supervivencia.has_method("vincular_heroes"):
			interfaz_supervivencia.vincular_heroes(heroes_supervivencia)

func _crear_heroe_en_ranura(idx: int, pos: Vector2) -> CharacterBody2D:
	var escenas := [ESCENA_HEROE_LYRA, ESCENA_HEROE_PHAGOS, ESCENA_HEROE_AURA]
	var h: CharacterBody2D = escenas[idx].instantiate()
	h.position = pos
	contenedor_entidades.add_child(h)
	var datos: Dictionary = _datos_escuadron_cache[idx]
	if h.has_method("configurar_con_datos"):
		h.configurar_con_datos(datos)
	if "poder_ataque" in h:
		# Guardar el ataque inicial antes de que las tarjetas de la partida acumulen mejoras sobre el héroe.
		var poder_base_frenesi: float = float(h.get("poder_ataque_base")) if "poder_ataque_base" in h else float(h.get("poder_ataque"))
		h.set_meta("poder_ataque_base_frenesi_sup", poder_base_frenesi)
	if h.has_method("establecer_seleccionado"):
		h.establecer_seleccionado(false)
	if _mult_curacion_sacrificio_sup < 0.999:
		h.set_meta("mult_curacion_sup", _mult_curacion_sacrificio_sup)
	if h.has_signal("habilidad_activada"):
		h.habilidad_activada.connect(func(_nom: String, recarga: float):
			_cooldowns_hab1[idx] = recarga * _mult_cooldown_hab_sup
			_activar_efectos_copia2_heroe(idx, h, false)
		)
	if h.has_signal("segunda_habilidad_activada"):
		h.segunda_habilidad_activada.connect(func(_nom: String, recarga: float):
			_cooldowns_hab2[idx] = recarga * _mult_cooldown_hab_sup
			_activar_efectos_copia2_heroe(idx, h, true)
		)
	if h.has_signal("heroe_muerto"):
		h.heroe_muerto.connect(func(heroe_caido: CharacterBody2D):
			if not is_instance_valid(heroe_caido) or heroe_caido.has_meta("ya_murio_sup"):
				return
			heroe_caido.set_meta("ya_murio_sup", true)
			if idx >= 0 and idx < heroes_supervivencia.size() and heroes_supervivencia[idx] == heroe_caido:
				_al_caer_heroe(idx, heroe_caido.global_position, heroe_caido)
		)
	if h.has_signal("ataque_ejecutado"):
		h.ataque_ejecutado.connect(func(dano: float, _pos_o: Vector2):
			# Carga intermedia equilibrada para la Habilidad Conjunta
			var inc_carga: float = clampf(dano / 14.0, 2.2, 5.2) * _mult_carga_frenesi_sup
			_cargas_conjuntas[idx] = minf(100.0, _cargas_conjuntas[idx] + inc_carga)
			if _ataques_quemadura_sup and "enemigo_objetivo" in h and is_instance_valid(h.enemigo_objetivo):
				_aplicar_quemadura_a_enemigo(h.enemigo_objetivo as Node2D)
			if _poderes != null and _poderes.has_method("al_atacar_heroe"):
				_poderes.call("al_atacar_heroe", h, dano)
		)
	return h

func _obtener_heroes_vivos() -> Array[CharacterBody2D]:
	var vivos: Array[CharacterBody2D] = []
	for h in heroes_supervivencia:
		if is_instance_valid(h) and not h.is_queued_for_deletion():
			vivos.append(h)
	return vivos

func _al_caer_heroe(idx: int, pos_caida: Vector2, heroe_caido: CharacterBody2D = null) -> void:
	var ref_caido: CharacterBody2D = heroe_caido
	if idx >= 0 and idx < heroes_supervivencia.size():
		if ref_caido == null and is_instance_valid(heroes_supervivencia[idx]):
			ref_caido = heroes_supervivencia[idx]
		if heroes_supervivencia[idx] == null:
			return
		heroes_supervivencia[idx] = null
	var sel_limpio: Array[CharacterBody2D] = []
	for raw_sel in heroes_seleccionados:
		if is_instance_valid(raw_sel) and not raw_sel.is_queued_for_deletion() and raw_sel != ref_caido:
			sel_limpio.append(raw_sel as CharacterBody2D)
	heroes_seleccionados = sel_limpio
	if heroes_seleccionados.is_empty():
		_seleccion_es_multiple = false
		_actualizar_resalte_seleccion_hud(-1)
	if interfaz_supervivencia != null and interfaz_supervivencia.has_method("notificar_muerte_heroe") and is_instance_valid(ref_caido):
		interfaz_supervivencia.notificar_muerte_heroe(ref_caido)
	if _revivir_restantes > 0:
		var ya_hay_tumba := false
		for n in contenedor_entidades.get_children():
			if n.is_in_group("tumbas_heroes") and int(n.get_meta("idx_heroe", -1)) == idx:
				ya_hay_tumba = true
				break
		if not ya_hay_tumba:
			_crear_tumba_heroe(idx, pos_caida)
	if _obtener_heroes_vivos().is_empty():
		_mostrar_fin_supervivencia()

func _crear_tumba_heroe(idx: int, pos: Vector2) -> void:
	var tumba := Node2D.new()
	tumba.position = pos
	tumba.z_index = -1
	tumba.add_to_group("tumbas_heroes")
	tumba.set_meta("idx_heroe", idx)
	tumba.set_meta("progreso_revivir", 0.0)
	
	# Barra circular grande y llamativa en el suelo
	var barra := Node2D.new()
	barra.set_script(SCRIPT_BARRA_CIRCULAR)
	barra.set("max_value", 3.5)
	barra.set("value", 0.0)
	barra.set("radio", 58.0)
	barra.set("grosor", 10.0)
	barra.set("color_relleno", Color(0.15, 0.95, 1.0, 0.98))
	tumba.add_child(barra)
	tumba.set_meta("barra_circular", barra)
	
	# Sprite de la tumba creada en Aseprite
	var sprite_tumba := Sprite2D.new()
	sprite_tumba.texture = TEX_TUMBA
	sprite_tumba.scale = Vector2(1.0, 1.0)
	sprite_tumba.position = Vector2(0, -10)
	tumba.add_child(sprite_tumba)
	
	contenedor_entidades.add_child(tumba)

func _mostrar_fin_supervivencia() -> void:
	if panel_fin.visible or _recompensas_otorgadas:
		return
	get_tree().paused = true
	var mins := int(tiempo_sobrevivido) / 60
	var segs := int(tiempo_sobrevivido) % 60
	var pct := int(obtener_porcentaje_explorado())
	var puntos := int(tiempo_sobrevivido * 10.0) + (enemigos_eliminados * 25) + int(pct * 50.0) + (pois_completados * 200)

	GestorGlobal.registrar_puntaje_supervivencia(puntos)
	var datos_rec: Dictionary = _otorgar_recompensas_supervivencia(puntos)
	lbl_resumen_fin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var texto_tiempo: String = tr("survival_end_time") % ["%02d:%02d" % [mins, segs]]
	var texto_enemigos: String = tr("survival_end_enemies") % [enemigos_eliminados]
	var texto_explorado: String = tr("survival_end_explored") % [pct]
	var texto_puntos_interes: String = tr("survival_end_poi") % [pois_completados]
	var texto_puntuacion: String = tr("survival_end_total") % [puntos]
	lbl_resumen_fin.text = "%s   •   %s\n%s   •   %s\n\n%s" % [
		texto_tiempo,
		texto_enemigos,
		texto_explorado,
		texto_puntos_interes,
		texto_puntuacion
	]
	_asegurar_scroll_panel_fin()
	_actualizar_lista_records_supervivencia()
	_construir_recompensas_visuales_fin(datos_rec)

	var hud_sup := panel_fin.get_parent()
	var fundido := hud_sup.get_node_or_null("FundidoFinSupervivencia") as ColorRect
	if fundido == null and hud_sup != null:
		fundido = ColorRect.new()
		fundido.name = "FundidoFinSupervivencia"
		fundido.process_mode = Node.PROCESS_MODE_ALWAYS
		fundido.set_anchors_preset(Control.PRESET_FULL_RECT)
		fundido.color = Color(0.02, 0.02, 0.05, 0.0)
		fundido.mouse_filter = Control.MOUSE_FILTER_STOP
		hud_sup.add_child(fundido)
	if fundido != null and hud_sup != null:
		fundido.z_index = 199
		hud_sup.move_child(fundido, hud_sup.get_child_count() - 1)
		hud_sup.move_child(panel_fin, hud_sup.get_child_count() - 1)

	panel_fin.z_index = 200
	panel_fin.modulate.a = 0.0
	panel_fin.visible = true
	if fundido != null:
		var tw_f := create_tween()
		tw_f.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw_f.tween_property(fundido, "color:a", 0.84, 1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw_f.tween_property(panel_fin, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		panel_fin.modulate.a = 1.0


func _obtener_vbox_fin() -> VBoxContainer:
	var vbox := panel_fin.get_node_or_null("VBoxFin") as VBoxContainer
	if vbox == null:
		vbox = panel_fin.get_node_or_null("ScrollFin/VBoxFin") as VBoxContainer
	return vbox

func _asegurar_scroll_panel_fin() -> void:
	if panel_fin == null or panel_fin.get_node_or_null("ScrollFin") != null:
		return
	var vbox_fin := panel_fin.get_node_or_null("VBoxFin") as VBoxContainer
	if vbox_fin == null:
		return
	panel_fin.custom_minimum_size = Vector2(640, 520)
	var scroll := ScrollContainer.new()
	scroll.name = "ScrollFin"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.follow_focus = true
	panel_fin.add_child(scroll)
	vbox_fin.reparent(scroll)
	vbox_fin.alignment = BoxContainer.ALIGNMENT_BEGIN
	vbox_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_fin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

func _actualizar_lista_records_supervivencia() -> void:
	var vbox_fin := _obtener_vbox_fin()
	if vbox_fin == null:
		return
	var lista := vbox_fin.get_node_or_null("ListaRecordsSupervivencia")
	if lista == null:
		lista = SCRIPT_LISTA_RECORDS_SUPERVIVENCIA.new()
		lista.name = "ListaRecordsSupervivencia"
		vbox_fin.add_child(lista)
	if lista.has_method("actualizar"):
		lista.call("actualizar")
	if btn_reintentar != null and btn_reintentar.get_parent() == vbox_fin:
		vbox_fin.move_child(lista, btn_reintentar.get_index())


func _construir_recompensas_visuales_fin(datos_rec: Dictionary) -> void:
	var vbox_fin := _obtener_vbox_fin()
	if vbox_fin == null:
		return
	var st_panel := StyleBoxFlat.new()
	st_panel.bg_color = Color(0.05, 0.08, 0.14, 0.96)
	st_panel.border_color = Color(0.32, 0.78, 1.0, 0.90)
	st_panel.set_border_width_all(2)
	st_panel.set_corner_radius_all(14)
	st_panel.set_content_margin_all(22)
	panel_fin.add_theme_stylebox_override("panel", st_panel)

	var ant := vbox_fin.get_node_or_null("PanelRecompensasFin")
	if ant != null:
		ant.queue_free()

	var panel_rec := PanelContainer.new()
	panel_rec.name = "PanelRecompensasFin"
	panel_rec.mouse_filter = Control.MOUSE_FILTER_PASS
	var st_r := StyleBoxFlat.new()
	st_r.bg_color = Color(0.03, 0.05, 0.10, 0.90)
	st_r.border_color = Color(0.25, 0.55, 0.80, 0.55)
	st_r.set_border_width_all(1)
	st_r.set_corner_radius_all(10)
	st_r.set_content_margin_all(12)
	panel_rec.add_theme_stylebox_override("panel", st_r)
	vbox_fin.add_child(panel_rec)
	if btn_reintentar != null and btn_reintentar.get_parent() == vbox_fin:
		vbox_fin.move_child(panel_rec, btn_reintentar.get_index())

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel_rec.add_child(vb)

	var hbox_rec := HBoxContainer.new()
	hbox_rec.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_rec.add_theme_constant_override("separation", 24)
	vb.add_child(hbox_rec)

	# Monedas ATP
	var hb_atp := HBoxContainer.new()
	hb_atp.add_theme_constant_override("separation", 6)
	hbox_rec.add_child(hb_atp)
	if ResourceLoader.exists("res://sprites/Items/Moneda/chispa_atp.png"):
		var tr_atp := TextureRect.new()
		tr_atp.custom_minimum_size = Vector2(26, 26)
		tr_atp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_atp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_atp.texture = load("res://sprites/Items/Moneda/chispa_atp.png")
		hb_atp.add_child(tr_atp)
	var lbl_atp := Label.new()
	lbl_atp.text = "+%d ATP" % int(datos_rec.get("monedas", 0))
	lbl_atp.add_theme_font_size_override("font_size", 15)
	lbl_atp.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
	hb_atp.add_child(lbl_atp)

	# Experiencia XP
	var hb_xp := HBoxContainer.new()
	hb_xp.add_theme_constant_override("separation", 6)
	hbox_rec.add_child(hb_xp)
	var badge_xp := Label.new()
	badge_xp.text = "★ XP"
	badge_xp.add_theme_font_size_override("font_size", 14)
	badge_xp.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	hb_xp.add_child(badge_xp)
	var lbl_xp := Label.new()
	lbl_xp.text = "+%d" % int(datos_rec.get("xp", 0))
	lbl_xp.add_theme_font_size_override("font_size", 14)
	lbl_xp.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	hb_xp.add_child(lbl_xp)

	# Ítems obtenidos con iconos
	var hbox_items := HBoxContainer.new()
	hbox_items.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_items.add_theme_constant_override("separation", 12)
	vb.add_child(hbox_items)

	var items_arr: Array = datos_rec.get("items", [])
	for it_raw in items_arr:
		var it: Item = it_raw as Item
		if it == null:
			continue
		var vb_it := VBoxContainer.new()
		vb_it.alignment = BoxContainer.ALIGNMENT_CENTER
		vb_it.add_theme_constant_override("separation", 4)
		hbox_items.add_child(vb_it)

		var marco := PanelContainer.new()
		marco.custom_minimum_size = Vector2(56, 56)
		marco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		marco.mouse_filter = Control.MOUSE_FILTER_PASS
		var st_m := StyleBoxFlat.new()
		st_m.bg_color = Color(0.06, 0.08, 0.14, 0.95)
		st_m.border_color = it.obtener_color_rareza()
		st_m.set_border_width_all(2)
		st_m.set_corner_radius_all(8)
		st_m.set_content_margin_all(5)
		marco.add_theme_stylebox_override("panel", st_m)
		vb_it.add_child(marco)

		var tr_it := TextureRect.new()
		tr_it.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_it.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_it.texture = it.icono
		marco.add_child(tr_it)

		var lbl_it := Label.new()
		lbl_it.text = "%s\n(%s)" % [tr(it.nombre), tr(it.obtener_texto_rareza())]
		lbl_it.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_it.add_theme_font_size_override("font_size", 11)
		lbl_it.add_theme_color_override("font_color", it.obtener_color_rareza().lightened(0.2))
		vb_it.add_child(lbl_it)

	var evoluciones_nuevas: Array = datos_rec.get("evoluciones", [])
	if not evoluciones_nuevas.is_empty():
		_agregar_evoluciones_desbloqueadas_fin(vb, evoluciones_nuevas)


func _agregar_evoluciones_desbloqueadas_fin(contenedor: VBoxContainer, evoluciones: Array) -> void:
	var datos_por_heroe: Dictionary = {
		"lyra": {"nombre": "Lyra", "icono": TEX_HAB_LYRA_1, "color": Color(1.0, 0.38, 0.82, 1.0)},
		"macrofago": {"nombre": "Phagos", "icono": TEX_HAB_PHAGOS_1, "color": Color(0.30, 0.90, 1.0, 1.0)},
		"dendritica": {"nombre": "Aura", "icono": TEX_HAB_AURA_1, "color": Color(0.42, 1.0, 0.58, 1.0)}
	}
	var evoluciones_validas: Array[String] = []
	for id_raw in evoluciones:
		var id_heroe: String = str(id_raw)
		if not datos_por_heroe.has(id_heroe):
			push_warning("No hay icono de evolución configurado para el héroe: %s" % id_heroe)
			continue
		evoluciones_validas.append(id_heroe)
	if evoluciones_validas.is_empty():
		return

	panel_fin.offset_top = -290.0
	panel_fin.offset_bottom = 290.0

	var fila_evoluciones := VBoxContainer.new()
	fila_evoluciones.name = "EvolucionesDesbloqueadasFin"
	fila_evoluciones.add_theme_constant_override("separation", 6)
	contenedor.add_child(fila_evoluciones)

	var titulo := Label.new()
	titulo.text = tr("surv_evo_unlocked_title")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 14)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30, 1.0))
	fila_evoluciones.add_child(titulo)

	var fila_iconos := HBoxContainer.new()
	fila_iconos.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_iconos.add_theme_constant_override("separation", 14)
	fila_evoluciones.add_child(fila_iconos)

	for id_heroe in evoluciones_validas:
		var datos: Dictionary = datos_por_heroe[id_heroe]
		var elemento := VBoxContainer.new()
		elemento.alignment = BoxContainer.ALIGNMENT_CENTER
		elemento.add_theme_constant_override("separation", 3)
		fila_iconos.add_child(elemento)

		var marco_icono := PanelContainer.new()
		marco_icono.custom_minimum_size = Vector2(54, 54)
		marco_icono.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var estilo_icono := StyleBoxFlat.new()
		estilo_icono.bg_color = Color(0.05, 0.08, 0.14, 1.0)
		estilo_icono.border_color = datos["color"]
		estilo_icono.set_border_width_all(3)
		estilo_icono.set_corner_radius_all(8)
		estilo_icono.set_content_margin_all(5)
		estilo_icono.shadow_color = Color(datos["color"].r, datos["color"].g, datos["color"].b, 0.85)
		estilo_icono.shadow_size = 8
		marco_icono.add_theme_stylebox_override("panel", estilo_icono)
		elemento.add_child(marco_icono)

		var icono_habilidad := TextureRect.new()
		icono_habilidad.custom_minimum_size = Vector2(40, 40)
		icono_habilidad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono_habilidad.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icono_habilidad.texture = datos["icono"]
		marco_icono.add_child(icono_habilidad)

		var etiqueta_heroe := Label.new()
		etiqueta_heroe.text = str(datos["nombre"])
		etiqueta_heroe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiqueta_heroe.add_theme_font_size_override("font_size", 11)
		etiqueta_heroe.add_theme_color_override("font_color", datos["color"])
		elemento.add_child(etiqueta_heroe)

		var pulso_borde := marco_icono.create_tween().set_loops()
		pulso_borde.tween_property(estilo_icono, "shadow_size", 14, 0.65).set_trans(Tween.TRANS_SINE)
		pulso_borde.tween_property(estilo_icono, "shadow_size", 8, 0.65).set_trans(Tween.TRANS_SINE)


func _otorgar_recompensas_supervivencia(puntos: int) -> Dictionary:
	if _recompensas_otorgadas:
		return {}
	_recompensas_otorgadas = true

	var monedas_atp: int = clampi(int(float(puntos) / 120.0), 10, 450)
	var xp_escuadron: int = clampi(int(float(puntos) / 75.0), 15, 450)

	var inv := get_node_or_null("/root/GlobalInventory")
	if inv != null and inv.has_method("agregar_monedas_atp"):
		inv.call("agregar_monedas_atp", monedas_atp)

	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("otorgar_experiencia_escuadron"):
		gestor.call("otorgar_experiencia_escuadron", xp_escuadron)
	var evoluciones_nuevas: Array[String] = []
	if gestor != null and gestor.has_method("desbloquear_evolucion_heroe") and puntos >= 12000:
		if _nihil_derrotados_sup >= 1 and _desbloquear_evolucion_si_nueva(gestor, "lyra"):
			evoluciones_nuevas.append("lyra")
		if _topes_rotos_jefe >= 1 and _desbloquear_evolucion_si_nueva(gestor, "macrofago"):
			evoluciones_nuevas.append("macrofago")
		if obtener_porcentaje_explorado() >= 100 and _desbloquear_evolucion_si_nueva(gestor, "dendritica"):
			evoluciones_nuevas.append("dendritica")

	var rarezas_a_dar: Array[Item.Rareza] = []
	if puntos < 2500:
		rarezas_a_dar.append(Item.Rareza.RARO if randf() < 0.08 else Item.Rareza.COMUN)
	elif puntos < 7500:
		rarezas_a_dar.append(Item.Rareza.EPICO if randf() < 0.10 else Item.Rareza.RARO)
	elif puntos < 15000:
		rarezas_a_dar.append(Item.Rareza.LEGENDARIO if randf() < 0.08 else Item.Rareza.EPICO)
		rarezas_a_dar.append(Item.Rareza.RARO if randf() < 0.50 else Item.Rareza.COMUN)
	else:
		if _nihil_derrotados_sup >= 1:
			rarezas_a_dar.append(Item.Rareza.LEGENDARIO)
			rarezas_a_dar.append(Item.Rareza.EPICO)
		else:
			rarezas_a_dar.append(Item.Rareza.LEGENDARIO if randf() < 0.10 else Item.Rareza.EPICO)
			rarezas_a_dar.append(Item.Rareza.RARO)

	var items_gen: Array[Item] = []
	for r in rarezas_a_dar:
		var item_gen: Item = FabricaDeDrops.crear_artefacto_aleatorio(r)
		if item_gen != null:
			if inv != null and inv.has_method("agregar_artefacto"):
				inv.call("agregar_artefacto", item_gen)
			items_gen.append(item_gen)

	return {"monedas": monedas_atp, "xp": xp_escuadron, "items": items_gen, "evoluciones": evoluciones_nuevas}


func _desbloquear_evolucion_si_nueva(gestor: Node, id_heroe: String) -> bool:
	var ya_desbloqueada: bool = gestor.has_method("esta_evolucion_desbloqueada") and bool(gestor.call("esta_evolucion_desbloqueada", id_heroe))
	gestor.call("desbloquear_evolucion_heroe", id_heroe)
	return not ya_desbloqueada

func _obtener_datos_heroe(id_heroe: String) -> Dictionary:
	if GestorGlobal != null and GestorGlobal.has_method("obtener_datos_heroe"):
		var d = GestorGlobal.obtener_datos_heroe(id_heroe)
		if d is Dictionary and not d.is_empty():
			return d
	match id_heroe:
		"lyra":
			return {"id": "lyra", "nombre": "Lyra", "vida_max": 120.0, "dano": 18.0, "velocidad": 175.0}
		"phagos":
			return {"id": "phagos", "nombre": "Phagos", "vida_max": 220.0, "dano": 24.0, "velocidad": 145.0}
		"aura":
			return {"id": "aura", "nombre": "Aura", "vida_max": 110.0, "dano": 15.0, "velocidad": 165.0}
	return {"id": id_heroe, "nombre": id_heroe.capitalize()}

var _tiempo_anim_enlace_copia2: float = 0.0
var _arcos_enlace_copia2: Array[Dictionary] = []

func _process(delta: float) -> void:
	tiempo_sobrevivido += delta
	_actualizar_arcos_enlace_copia2(delta)
	_actualizar_escala_elite_supervivencia()
	_actualizar_penalizacion_quieto_sup(delta)
	if _cooldown_conjunta > 0.0:
		_cooldown_conjunta = maxf(0.0, _cooldown_conjunta - delta)
	for i in range(3):
		if _cooldowns_hab1[i] > 0.0:
			_cooldowns_hab1[i] = maxf(0.0, _cooldowns_hab1[i] - delta)
		if _cooldowns_hab2[i] > 0.0:
			_cooldowns_hab2[i] = maxf(0.0, _cooldowns_hab2[i] - delta)
	for h in heroes_supervivencia:
		if is_instance_valid(h):
			_despejar_niebla_en(h.position)
			if _regen_pasiva_sacrificio_sup > 0.0 and "vida_actual" in h and "vida_maxima" in h and float(h.vida_actual) > 0.0 and float(h.vida_actual) < float(h.vida_maxima):
				h.vida_actual = minf(float(h.vida_maxima), float(h.vida_actual) + _regen_pasiva_sacrificio_sup * delta)
				if h.has_method("actualizar_interfaz_visual"):
					h.actualizar_interfaz_visual()
	_actualizar_contencion_critica(delta)
	if _estado_cc != 3:
		_actualizar_oleadas(delta)
		_actualizar_jefe(delta)
	else:
		_limitar_heroes_en_contencion_critica()
	_actualizar_pilares_lava(delta)
	_actualizar_transparencia_pilares()
	_actualizar_pois_dinamicos(delta)
	_actualizar_interacciones_pois(delta)
	_actualizar_audio_enemigos_por_camara()
	_actualizar_camara_libre(delta)
	_actualizar_camara_seguimiento_escuadron(delta)
	_actualizar_indicador_jefe_fuera_camara()
	_actualizar_indicadores_fuera_camara_grupo("tumbas_heroes", _indicadores_tumbas, tr("surv_ind_tomb"), Color(0.75, 0.85, 1.0, 0.95), Color(0.18, 0.24, 0.36, 0.88), "tumba")
	_actualizar_indicadores_fuera_camara_grupo("eventos_contencion_critica", _indicadores_cc, tr("surv_ind_containment"), Color(1.0, 0.35, 0.62, 0.98), Color(0.28, 0.06, 0.16, 0.92), "contencion")
	if obtener_porcentaje_explorado() >= 50.0:
		_actualizar_indicadores_fuera_camara_grupo("zonas_contencion", _indicadores_zonas, "", Color(0.35, 0.95, 1.0, 0.95), Color(0.08, 0.22, 0.28, 0.88), "contencion")
	_actualizar_hud()

func _actualizar_transparencia_pilares() -> void:
	var entidades_trans: Array[Node2D] = []
	for h in _obtener_heroes_vivos():
		entidades_trans.append(h)
	for n in contenedor_entidades.get_children():
		if is_instance_valid(n) and n is Node2D and n.is_in_group("enemigos"):
			if not ("vida_actual" in n and float(n.get("vida_actual")) <= 0.0):
				entidades_trans.append(n as Node2D)
	for p in contenedor_entidades.get_children():
		if not is_instance_valid(p) or not p.is_in_group("pilares_lava"):
			continue
		var raw_sp = p.get_meta("sprite_pilar", null)
		if not is_instance_valid(raw_sp) or not (raw_sp is AnimatedSprite2D):
			continue
		var sp: AnimatedSprite2D = raw_sp
		var pos_p: Vector2 = (p as Node2D).global_position
		var alguien_detras := false
		for ent in entidades_trans:
			var pos_e: Vector2 = ent.global_position
			if absf(pos_e.x - pos_p.x) <= 95.0 and pos_e.y < pos_p.y + 10.0 and pos_e.y >= pos_p.y - 310.0:
				alguien_detras = true
				break
		sp.modulate.a = 0.35 if alguien_detras else 1.0

func _actualizar_indicador_jefe_fuera_camara() -> void:
	if not is_instance_valid(_jefe_activo):
		indicador_jefe.visible = false
		return
	var pos_cam: Vector2 = camara.position
	var delta_jefe: Vector2 = _jefe_activo.global_position - pos_cam
	var half_w: float = PANTALLA_ANCHO * 0.5
	var half_h: float = PANTALLA_ALTO * 0.5
	if absf(delta_jefe.x) <= half_w - 30.0 and absf(delta_jefe.y) <= half_h - 30.0:
		indicador_jefe.visible = false
		return
	indicador_jefe.visible = true
	var dir: Vector2 = delta_jefe.normalized()
	var sx: float = (half_w - 68.0) / maxf(absf(dir.x), 0.001)
	var sy: float = (half_h - 52.0) / maxf(absf(dir.y), 0.001)
	var esc: float = minf(sx, sy)
	var pos_pant: Vector2 = Vector2(half_w, half_h) + dir * esc
	indicador_jefe.position = pos_pant - indicador_jefe.size * 0.5
	var flecha := "➤"
	var ang := rad_to_deg(dir.angle())
	if ang >= -22.5 and ang < 22.5: flecha = "➡"
	elif ang >= 22.5 and ang < 67.5: flecha = "↘"
	elif ang >= 67.5 and ang < 112.5: flecha = "⬇"
	elif ang >= 112.5 and ang < 157.5: flecha = "↙"
	elif ang >= 157.5 or ang < -157.5: flecha = "⬅"
	elif ang >= -157.5 and ang < -112.5: flecha = "↖"
	elif ang >= -112.5 and ang < -67.5: flecha = "⬆"
	elif ang >= -67.5 and ang < -22.5: flecha = "↗"
	lbl_indicador_jefe.text = "%s %s" % [flecha, tr("surv_ind_boss")]

func _actualizar_indicadores_fuera_camara_grupo(grupo: String, pool: Array[PanelContainer], etiqueta: String, col_borde: Color, col_fondo: Color, tipo_icono: String) -> void:
	var _arbol_grp_1765_2 := get_tree()
	var nodos: Array[Node] = []
	if _arbol_grp_1765_2 != null:
		nodos = _arbol_grp_1765_2.get_nodes_in_group(grupo)
	var pos_cam: Vector2 = camara.position
	var half_w: float = PANTALLA_ANCHO * 0.5
	var half_h: float = PANTALLA_ALTO * 0.5
	var usados: int = 0
	for n in nodos:
		if not is_instance_valid(n) or not (n is Node2D):
			continue
		var delta_n: Vector2 = (n as Node2D).global_position - pos_cam
		if absf(delta_n.x) <= half_w - 30.0 and absf(delta_n.y) <= half_h - 30.0:
			continue
		var ind: PanelContainer
		if usados < pool.size():
			ind = pool[usados]
		else:
			ind = PanelContainer.new()
			ind.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = col_fondo
			sb.border_color = col_borde
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(8)
			sb.content_margin_left = 6
			sb.content_margin_right = 6
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
			ind.add_theme_stylebox_override("panel", sb)
			var hbox := HBoxContainer.new()
			hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hbox.add_theme_constant_override("separation", 4)
			if tipo_icono == "tumba":
				var tex_rect := TextureRect.new()
				tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				tex_rect.texture = TEX_TUMBA
				tex_rect.custom_minimum_size = Vector2(20, 20)
				tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				hbox.add_child(tex_rect)
			elif tipo_icono == "contencion":
				var tex_rect := TextureRect.new()
				tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var atlas := AtlasTexture.new()
				atlas.atlas = TEX_CONTENCION_CIAN_SHEET
				atlas.region = Rect2(0, 0, TEX_CONTENCION_CIAN_SHEET.get_width() / 15.0, TEX_CONTENCION_CIAN_SHEET.get_height())
				tex_rect.texture = atlas
				tex_rect.custom_minimum_size = Vector2(28, 22)
				tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				hbox.add_child(tex_rect)
			if not etiqueta.is_empty():
				var lbl := Label.new()
				lbl.name = "LblInd"
				lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				lbl.add_theme_font_size_override("font_size", 13)
				lbl.add_theme_color_override("font_color", col_borde)
				hbox.add_child(lbl)
			ind.add_child(hbox)
			$HUDSupervivencia.add_child(ind)
			pool.append(ind)
		usados += 1
		ind.visible = true
		var dir: Vector2 = delta_n.normalized()
		var sx: float = (half_w - 72.0) / maxf(absf(dir.x), 0.001)
		var sy: float = (half_h - 56.0) / maxf(absf(dir.y), 0.001)
		var esc: float = minf(sx, sy)
		var pos_pant: Vector2 = Vector2(half_w, half_h) + dir * esc
		ind.position = pos_pant - ind.size * 0.5
		if not etiqueta.is_empty():
			var flecha := "➤"
			var ang := rad_to_deg(dir.angle())
			if ang >= -22.5 and ang < 22.5: flecha = "➡"
			elif ang >= 22.5 and ang < 67.5: flecha = "↘"
			elif ang >= 67.5 and ang < 112.5: flecha = "⬇"
			elif ang >= 112.5 and ang < 157.5: flecha = "↙"
			elif ang >= 157.5 or ang < -157.5: flecha = "⬅"
			elif ang >= -157.5 and ang < -112.5: flecha = "↖"
			elif ang >= -112.5 and ang < -67.5: flecha = "⬆"
			elif ang >= -67.5 and ang < -22.5: flecha = "↗"
			var lbl_ind := ind.find_child("LblInd", true, false) as Label
			if lbl_ind != null:
				lbl_ind.text = "%s %s" % [flecha, etiqueta]
		var rect_ind := Rect2(ind.position, ind.size)
		var toca_hud := (ind.position.x + ind.size.x >= PANTALLA_ANCHO - 200.0 and ind.position.y <= 460.0)
		if not toca_hud:
			for c in $HUDSupervivencia.get_children():
				if c is Control and (c as Control).visible:
					if c == panel_tooltip_hud or c == panel_fin or c == indicador_jefe:
						continue
					if _indicadores_tumbas.has(c) or _indicadores_zonas.has(c) or _indicadores_cc.has(c):
						continue
					if rect_ind.intersects((c as Control).get_global_rect()):
						toca_hud = true
						break
		ind.modulate.a = 0.58 if toca_hud else 1.0
	for i in range(usados, pool.size()):
		if is_instance_valid(pool[i]):
			pool[i].visible = false

func _activar_hito_100_exploracion() -> void:
	# Destello de luz en pantalla
	var flash := ColorRect.new()
	flash.color = Color(0.92, 0.72, 1.0, 0.85)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUDSupervivencia.add_child(flash)
	var tw_f := create_tween()
	tw_f.tween_property(flash, "modulate:a", 0.0, 0.9)
	tw_f.tween_callback(flash.queue_free)

	# Cartel "100%" centrado en la pantalla visible del jugador
	var lbl_100 := Label.new()
	lbl_100.text = "100% EXPLORADO"
	lbl_100.add_theme_font_size_override("font_size", 54)
	lbl_100.add_theme_color_override("font_color", Color(0.92, 0.55, 1.0, 1.0))
	lbl_100.add_theme_color_override("font_outline_color", Color(0.12, 0.02, 0.22, 1.0))
	lbl_100.add_theme_constant_override("outline_size", 6)
	lbl_100.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_100.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_100.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUDSupervivencia.add_child(lbl_100)
	lbl_100.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lbl_100.offset_left = -280.0
	lbl_100.offset_right = 280.0
	lbl_100.offset_top = -40.0
	lbl_100.offset_bottom = 40.0
	var tw_l := create_tween()
	tw_l.tween_interval(1.6)
	tw_l.tween_property(lbl_100, "modulate:a", 0.0, 0.6)
	tw_l.tween_callback(lbl_100.queue_free)

	# Sonido de vesícula morada
	var sfx_morada := AudioStreamWAV.load_from_file(SFX_VESICULA_MORADA_RUTA)
	if sfx_morada != null:
		var asp := AudioStreamPlayer.new()
		asp.stream = sfx_morada
		asp.volume_db = -3.0
		add_child(asp)
		asp.play()
		asp.finished.connect(asp.queue_free)

	# Generar 1 vesícula morada brillante frente a los héroes
	var vivos := _obtener_heroes_vivos()
	var pos_spawn := camara.position + Vector2(180.0, 0.0)
	if not vivos.is_empty():
		var h0: CharacterBody2D = vivos[0]
		pos_spawn = h0.global_position + Vector2(190.0, 0.0)
		pos_spawn.x = clampf(pos_spawn.x, 120.0, MAPA_ANCHO - 120.0)
		pos_spawn.y = clampf(pos_spawn.y, 120.0, MAPA_ALTO - 120.0)
	var ves := _crear_sprite_animado(TEX_VESICULA_SHEET, 15, 10.0)
	ves.position = pos_spawn
	ves.scale = Vector2(0.42, 0.32)
	ves.z_index = 2
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_VESICULA_MORADA
	ves.material = mat
	ves.set_meta("es_morada", true)
	ves.add_to_group("vesiculas")
	contenedor_entidades.add_child(ves)

func _actualizar_pilares_lava(delta: float) -> void:
	if not _pilares_activos_lava or _poderes == null:
		return
	var g_cr := get_node_or_null("/root/GestorGlobal")
	if g_cr != null and g_cr.get("crono_desatada_activa") == true:
		delta *= 0.22
	var vivos := _obtener_heroes_vivos()
	if vivos.is_empty():
		return
	for p in contenedor_entidades.get_children():
		if not is_instance_valid(p) or not p.is_in_group("pilares_lava"):
			continue
		var t_lava: float = float(p.get_meta("timer_lava", 8.0)) - delta
		if t_lava <= 0.0:
			var factor_freq: float = maxf(0.32, 1.0 - float(_topes_rotos_jefe) * 0.14)
			p.set_meta("timer_lava", randf_range(7.0, 12.5) * factor_freq)
			var pos_p := (p as Node2D).global_position
			var cerca := false
			for h in vivos:
				if h.global_position.distance_to(pos_p) <= 950.0:
					cerca = true
					break
			if cerca and _poderes.has_method("lanzar_lava_desde_pilar"):
				_poderes.call("lanzar_lava_desde_pilar", pos_p)
		else:
			p.set_meta("timer_lava", t_lava)

func _registrar_aparicion_jefe(tipo_jefe: int) -> bool:
	if tipo_jefe < 0 or tipo_jefe >= _apariciones_por_tipo_jefe.size():
		return false
	_apariciones_por_tipo_jefe[tipo_jefe] += 1
	var aparicion: int = _apariciones_por_tipo_jefe[tipo_jefe]
	var minutos: float = maxf(0.0, tiempo_sobrevivido / 60.0)
	if aparicion <= 1 and minutos < 3.0:
		return false
	var probabilidad_elite: float = minf(0.85, 0.25 + float(maxi(0, aparicion - 1)) * 0.15 + minutos * 0.04)
	return randf() < probabilidad_elite


func _actualizar_penalizacion_quieto_sup(delta: float) -> void:
	for h in _obtener_heroes_vivos():
		if h == null or not is_instance_valid(h):
			continue
		if not h.has_meta("_ancla_quieto_sup"):
			h.set_meta("_ancla_quieto_sup", h.global_position)
			h.set_meta("_tiempo_quieto_sup", 0.0)
			h.set_meta("multiplicador_dano_quieto_sup", 1.0)
			continue
		var ancla: Vector2 = h.get_meta("_ancla_quieto_sup")
		if h.global_position.distance_to(ancla) >= 70.0:
			h.set_meta("_ancla_quieto_sup", h.global_position)
			h.set_meta("_tiempo_quieto_sup", 0.0)
			h.set_meta("multiplicador_dano_quieto_sup", 1.0)
		else:
			var t_q: float = float(h.get_meta("_tiempo_quieto_sup", 0.0)) + delta
			h.set_meta("_tiempo_quieto_sup", t_q)
			var mult_q: float = 1.0
			if t_q >= 9.0:
				mult_q = 2.0
			elif t_q >= 6.0:
				mult_q = 1.5
			h.set_meta("multiplicador_dano_quieto_sup", mult_q)


func _actualizar_jefe(delta: float) -> void:
	# Mantener lista limpia de jefes activos y seleccionar el principal para el indicador
	var activos_limpios: Array[Node2D] = []
	for j_ex in _jefes_activos:
		if is_instance_valid(j_ex) and not j_ex.is_queued_for_deletion():
			activos_limpios.append(j_ex)
	_jefes_activos = activos_limpios
	_jefe_activo = _jefes_activos.back() if not _jefes_activos.is_empty() else null

	# El temporizador del siguiente jefe corre siempre, incluso si el jefe anterior sigue vivo
	_timer_jefe -= delta
	if _timer_jefe <= 0.0:
		var vivos := _obtener_heroes_vivos()
		if vivos.is_empty():
			return
		_timer_jefe = 120.0
		var ref := vivos[0]
		var ciclo := _indice_jefe % 3
		_indice_jefe += 1
		var es_elite_jefe: bool = _registrar_aparicion_jefe(ciclo)
		if ciclo == 0:
			_pilares_activos_lava = true # Activa ataques de lava de los pilares desde el Jefe 1 en adelante
		var escenas_jefes := [ESCENA_JEFE_1, ESCENA_JEFE_2, ESCENA_JEFE_3]
		var niveles_tarjeta := [6, 11, 11]

		var jefe: Node2D = escenas_jefes[ciclo].instantiate()
		jefe.set_meta("elite_probabilidad_evaluada_sup", true)
		if ciclo == 2:
			# Nihil Genome siempre aparece desde la parte superior del mapa
			var x_nihil: float = clampf(ref.position.x + randf_range(-240.0, 240.0), 380.0, MAPA_ANCHO - 380.0)
			jefe.position = _obtener_posicion_segura_sin_pilar(Vector2(x_nihil, 185.0), 185.0)
		else:
			jefe.position = _obtener_posicion_segura_sin_pilar((ref.position + Vector2(360, 0)).clamp(Vector2(150, 150), Vector2(MAPA_ANCHO - 150, MAPA_ALTO - 150)), 185.0)
		_jefes_activos.append(jefe)
		_jefe_activo = jefe
		var nivel_tarjeta: int = niveles_tarjeta[ciclo]
		jefe.tree_exited.connect(func():
			if is_inside_tree():
				if is_instance_valid(jefe):
					_verificar_baja_lyra_supervivencia(jefe)
					_jefes_activos.erase(jefe)
				var limpios: Array[Node2D] = []
				for j_v in _jefes_activos:
					if is_instance_valid(j_v) and not j_v.is_queued_for_deletion():
						limpios.append(j_v)
				_jefes_activos = limpios
				_jefe_activo = _jefes_activos.back() if not _jefes_activos.is_empty() else null

				# Cualquier jefe que muere rompe el tope actual de escalado enemigo
				_topes_rotos_jefe += 1
				if is_instance_valid(jefe) and "vida_vortice" in jefe and float(jefe.get("vida_vortice")) <= 0.0:
					_nihil_derrotados_sup += 1
					var inv_rel := get_node_or_null("/root/GlobalInventory")
					if inv_rel != null and inv_rel.has_method("agregar_artefacto"):
						var ids_pos: Array = inv_rel.obtener_ids_items_poseidos() if inv_rel.has_method("obtener_ids_items_poseidos") else []
						var reliquia: Item = FabricaDeDrops.intentar_drop_reliquia_nihil(0.15, ids_pos)
						if reliquia != null:
							inv_rel.agregar_artefacto(reliquia)
							print("[Supervivencia] ¡RELIQUIA OBTENIDA DE NIHIL! -> ", reliquia.nombre)
							var script_num := load("res://scripts/Efectos/NumeroDanoFlotante.gd")
							if script_num != null and script_num.has_method("crear_texto") and jefe is Node2D:
								script_num.crear_texto(self, (jefe as Node2D).global_position + Vector2(0, -60), "%s: %s" % [tr("relic_obtained_toast"), tr(reliquia.nombre)], Color(1.0, 0.22, 0.58, 1.0), 16)
				print("[Supervivencia] ¡Jefe eliminado! Tope de escalado enemigo ampliado a nivel %d." % _topes_rotos_jefe)

				if get_node_or_null("PantallaMejorasSupervivencia") == null and not panel_fin.visible:
					_nivel_tarjeta_pendiente = nivel_tarjeta
					_mostrar_eleccion_tarjeta(true)
				else:
					_cola_tarjetas_heroe.append(nivel_tarjeta)
		)
		contenedor_entidades.add_child(jefe)
		_cambiar_musica_por_aparicion_jefe()
		if es_elite_jefe:
			var modificador_jefe: String = _aplicar_modificador_elite_supervivencia(jefe)
			_conectar_explosion_elite(jefe, modificador_jefe)
		if interfaz_supervivencia != null and interfaz_supervivencia.has_method("registrar_barra_jefe"):
			interfaz_supervivencia.registrar_barra_jefe(jefe)

func _actualizar_interacciones_pois(delta: float) -> void:
	for nodo in contenedor_entidades.get_children():
		if not is_instance_valid(nodo) or not (nodo is Node2D):
			continue
		var pos_n := (nodo as Node2D).global_position
		if nodo.get_meta("es_elite_supervivencia", false):
			var armadura_actual: float = float(nodo.get_meta("bono_armadura_elite_sup", 0.0))
			var armadura_escalada: float = 12.0 * _obtener_escala_eficacia_elite()
			if armadura_escalada > armadura_actual:
				if "defensa" in nodo:
					nodo.set("defensa", float(nodo.get("defensa")) + armadura_escalada - armadura_actual)
				nodo.set_meta("bono_armadura_elite_sup", armadura_escalada)
		if nodo.is_in_group("ondas_impacto_elite"):
			var radio_anterior: float = float(nodo.get_meta("radio_actual", 24.0))
			var radio: float = radio_anterior + delta * float(nodo.get_meta("velocidad_expansion", 380.0))
			var radio_max: float = float(nodo.get_meta("radio_max", 220.0))
			nodo.set_meta("radio_actual", radio)
			var anillo_elite = nodo.get_meta("anillo_visual", null)
			if is_instance_valid(anillo_elite):
				anillo_elite.set("radio", minf(radio, radio_max))
			var golpeados_elite: Array = nodo.get_meta("golpeados", [])
			for heroe in _obtener_heroes_vivos():
				if not golpeados_elite.has(heroe) and heroe.global_position.distance_to(pos_n) <= radio:
					golpeados_elite.append(heroe)
					if heroe.has_method("recibir_dano"):
						heroe.recibir_dano(float(nodo.get_meta("dano", 16.0)), nodo.get_meta("propietario_elite", null))
					if heroe.has_method("aplicar_aturdimiento"):
						heroe.call("aplicar_aturdimiento", float(nodo.get_meta("duracion_aturdimiento", 0.75)))
			nodo.set_meta("golpeados", golpeados_elite)
			if radio >= radio_max:
				nodo.queue_free()
			continue
		elif nodo.is_in_group("zonas_contencion"):
			var ya_activada: bool = nodo.get_meta("activada_fuego", false) == true
			if not ya_activada:
				var heroe_dentro := false
				for h in _obtener_heroes_vivos():
					if h.global_position.distance_to(pos_n) <= 115.0:
						heroe_dentro = true
						break
				if heroe_dentro:
					var prog: float = float(nodo.get_meta("progreso_contencion", 0.0)) + delta
					nodo.set_meta("progreso_contencion", prog)
					var bc = nodo.get_meta("barra_circular", null)
					if bc != null and is_instance_valid(bc):
						bc.set("value", prog)
					if prog < 6.0 and _poderes != null and _poderes.has_method("reproducir_sfx_barra_carga"):
						_poderes.call("reproducir_sfx_barra_carga", pos_n, prog / 6.0)
					if prog >= 6.0:
						pois_completados += 1
						for j in range(4):
							_soltar_celula_verde(pos_n + Vector2(randf_range(-55, 55), randf_range(-45, 45)))
						for c in range(2):
							_soltar_cruz_cura(pos_n + Vector2(randf_range(-65, 65), randf_range(-45, 45)))
						if bc != null and is_instance_valid(bc):
							bc.visible = false
						var es_ignea_z: bool = _poderes != null and _poderes.get("tiene_contencion_ignea") == true
						if es_ignea_z:
							var nv_ign_z: int = maxi(1, int(_poderes.get("nivel_contencion_ignea")))
							nodo.set_meta("activada_fuego", true)
							nodo.set_meta("ondas_restantes", 3 + nv_ign_z)
							nodo.set_meta("timer_onda", 0.05)
						else:
							nodo.queue_free()
				else:
					var prog_act: float = float(nodo.get_meta("progreso_contencion", 0.0))
					if prog_act > 0.0:
						var prog_dec: float = maxf(0.0, prog_act - delta * 0.45)
						nodo.set_meta("progreso_contencion", prog_dec)
						var bc = nodo.get_meta("barra_circular", null)
						if bc != null and is_instance_valid(bc):
							bc.set("value", prog_dec)
			else:
				var timer_o: float = float(nodo.get_meta("timer_onda", 0.0)) - delta
				var restantes: int = int(nodo.get_meta("ondas_restantes", 0))
				if timer_o <= 0.0 and restantes > 0:
					nodo.set_meta("ondas_restantes", restantes - 1)
					nodo.set_meta("timer_onda", 1.1)
					if _poderes != null and _poderes.has_method("lanzar_onda_fuego_particulas"):
						_poderes.call("lanzar_onda_fuego_particulas", pos_n)
					if restantes - 1 <= 0:
						var tw_fin := nodo.create_tween()
						tw_fin.tween_interval(1.6)
						tw_fin.tween_callback(nodo.queue_free)
				else:
					nodo.set_meta("timer_onda", timer_o)
		elif nodo.is_in_group("ondas_fuego"):
			var radio_actual: float = float(nodo.get_meta("radio_actual", 30.0)) + delta * 210.0
			nodo.set_meta("radio_actual", radio_actual)
			var raw_anillo_f = nodo.get_meta("anillo_visual", null)
			if is_instance_valid(raw_anillo_f) and raw_anillo_f is Node2D:
				(raw_anillo_f as Node2D).set("radio", radio_actual)
			var golpeados: Array = nodo.get_meta("golpeados", [])
			for e in contenedor_entidades.get_children():
				if e is Node2D and e.is_in_group("enemigos") and not golpeados.has(e):
					if (e as Node2D).global_position.distance_to(pos_n) <= radio_actual:
						golpeados.append(e)
						if e.has_method("recibir_dano"):
							e.recibir_dano(85.0, null)
						_aplicar_quemadura_a_enemigo(e as Node2D)
			nodo.set_meta("golpeados", golpeados)
			if radio_actual >= 360.0:
				nodo.queue_free()
		elif nodo.is_in_group("ondas_fuego_visual"):
			var radio_v: float = float(nodo.get_meta("radio_actual", 25.0)) + delta * 240.0
			var radio_max_v: float = float(nodo.get_meta("radio_max", 145.0))
			nodo.set_meta("radio_actual", radio_v)
			var raw_anillo_v = nodo.get_meta("anillo_visual", null)
			if is_instance_valid(raw_anillo_v) and raw_anillo_v is Node2D:
				(raw_anillo_v as Node2D).set("radio", radio_v)
			if radio_v >= radio_max_v:
				nodo.queue_free()
		elif nodo.is_in_group("monedas_atp_suelo"):
			if nodo.get_meta("en_vuelo", false) == true:
				continue
			for h in _obtener_heroes_vivos():
				var dist_m := h.global_position.distance_to(pos_n)
				if dist_m <= 130.0:
					(nodo as Node2D).global_position = pos_n.lerp(h.global_position, delta * 8.0)
				if dist_m <= 36.0:
					var cant_atp: int = int(nodo.get_meta("valor_atp", 30))
					var inv_m := get_node_or_null("/root/GlobalInventory")
					if inv_m != null and inv_m.has_method("agregar_monedas_atp"):
						inv_m.call("agregar_monedas_atp", cant_atp)
					_mostrar_texto_flotante_cc(pos_n, "+%d ATP" % cant_atp, Color(1.0, 0.88, 0.25))
					nodo.queue_free()
					break
		elif nodo.is_in_group("artefactos_suelo_cc"):
			if nodo.get_meta("en_vuelo", false) == true:
				continue
			for h in _obtener_heroes_vivos():
				var dist_a := h.global_position.distance_to(pos_n)
				if dist_a <= 130.0:
					(nodo as Node2D).global_position = pos_n.lerp(h.global_position, delta * 8.0)
				if dist_a <= 42.0:
					var item_obj: Item = nodo.get_meta("item_drop", null) as Item
					if item_obj != null:
						var inv_a := get_node_or_null("/root/GlobalInventory")
						if inv_a != null and inv_a.has_method("agregar_artefacto"):
							inv_a.call("agregar_artefacto", item_obj)
						_mostrar_texto_flotante_cc(pos_n, "★ %s (%s)" % [item_obj.nombre, item_obj.obtener_texto_rareza()], item_obj.obtener_color_rareza())
					nodo.queue_free()
					break
		elif nodo.is_in_group("cruces_cura"):
			for h in _obtener_heroes_vivos():
				var dist_c := h.global_position.distance_to(pos_n)
				if dist_c <= 115.0:
					(nodo as Node2D).global_position = pos_n.lerp(h.global_position, delta * 8.0)
				if dist_c <= 36.0:
					for hv in _obtener_heroes_vivos():
						if hv.has_method("curar_vida"):
							hv.curar_vida(55.0)
					nodo.queue_free()
					break
		elif nodo.is_in_group("items_revivir_peligro"):
			if nodo.get_meta("en_vuelo", false) == true:
				continue
			for h in _obtener_heroes_vivos():
				if h.global_position.distance_to(pos_n) <= 75.0:
					if _hay_heroe_muerto():
						_revivir_aliado_por_carta()
					else:
						_revivir_restantes += 1
					nodo.queue_free()
					break
		elif nodo.is_in_group("vesiculas"):
			for h in heroes_supervivencia:
				if is_instance_valid(h) and h.global_position.distance_to(pos_n) <= 95.0:
					pois_completados += 1
					if _poderes != null and _poderes.has_method("_reproducir_sfx_mundo"):
						_poderes.call("_reproducir_sfx_mundo", SFX_VESICULA, pos_n, 1000.0, randf_range(0.96, 1.06), -5.5)
					if nodo.get_meta("es_morada", false) == true:
						_nivel_tarjeta_pendiente = 6
						_mostrar_eleccion_tarjeta(true)
						var nodo_rev := Node2D.new()
						nodo_rev.z_index = 5
						nodo_rev.add_to_group("items_revivir_peligro")
						var halo_r := Polygon2D.new()
						var pts_r := PackedVector2Array()
						for i_r in range(16):
							var a_r := (float(i_r) / 16.0) * TAU
							pts_r.append(Vector2(cos(a_r), sin(a_r)) * 28.0)
						halo_r.polygon = pts_r
						halo_r.color = Color(0.25, 1.0, 0.55, 0.30)
						nodo_rev.add_child(halo_r)
						var lbl_r := Label.new()
						lbl_r.text = "⚕️"
						lbl_r.add_theme_font_size_override("font_size", 32)
						lbl_r.position = Vector2(-18, -22)
						nodo_rev.add_child(lbl_r)
						_lanzar_recompensa_parabola(nodo_rev, pos_n, pos_n + Vector2(randf_range(-90, 90), randf_range(-90, 90)))
					else:
						for j in range(3):
							_soltar_celula_verde(pos_n + Vector2(randf_range(-50, 50), randf_range(-50, 50)))
						for k in range(randi_range(1, 2)):
							_soltar_orbe_morado(pos_n + Vector2(randf_range(-45, 45), randf_range(-45, 45)))
					nodo.queue_free()
					break
		elif nodo.is_in_group("tumbas_heroes"):
			if nodo.get_meta("revivida", false) == true or _revivir_restantes <= 0:
				continue
			var heroe_encima := false
			for h in _obtener_heroes_vivos():
				if h.global_position.distance_to(pos_n) <= 85.0:
					heroe_encima = true
					break
			if heroe_encima:
				var prog_r: float = float(nodo.get_meta("progreso_revivir", 0.0)) + delta
				nodo.set_meta("progreso_revivir", prog_r)
				var bc_r = nodo.get_meta("barra_circular", null)
				if bc_r != null and is_instance_valid(bc_r):
					bc_r.set("value", prog_r)
				if prog_r < 3.5 and _poderes != null and _poderes.has_method("reproducir_sfx_barra_carga"):
					_poderes.call("reproducir_sfx_barra_carga", pos_n, prog_r / 3.5)
				if prog_r >= 3.5:
					nodo.set_meta("revivida", true)
					var idx_rev: int = int(nodo.get_meta("idx_heroe", 0))
					if idx_rev >= 0 and idx_rev < heroes_supervivencia.size() and heroes_supervivencia[idx_rev] == null:
						_revivir_restantes = maxi(0, _revivir_restantes - 1)
						var revivido := _crear_heroe_en_ranura(idx_rev, pos_n)
						if revivido.has_method("curar_vida") and "vida_maxima" in revivido:
							revivido.set("vida_actual", float(revivido.get("vida_maxima")) * 0.6)
							if revivido.has_method("actualizar_interfaz_visual"):
								revivido.actualizar_interfaz_visual()
						heroes_supervivencia[idx_rev] = revivido
						_aplicar_inmunidad_revivir(revivido)
						_reproducir_sonido_revivir()
						if interfaz_supervivencia != null and interfaz_supervivencia.has_method("vincular_heroes"):
							interfaz_supervivencia.vincular_heroes(heroes_supervivencia)
						_sincronizar_heroe_revivido_en_seleccion(revivido)
					_limpiar_tumbas_si_sin_resurrecciones()
					nodo.queue_free()
		elif nodo.is_in_group("celulas_verdes"):
			if nodo.get_meta("en_vuelo", false) == true:
				continue
			for h in heroes_supervivencia:
				if is_instance_valid(h):
					var dist := h.global_position.distance_to(pos_n)
					if dist <= 130.0:
						(nodo as Node2D).global_position = pos_n.lerp(h.global_position, delta * 8.0)
					if dist <= 32.0:
						celulas_verdes += 1.0
						nodo.queue_free()
						if celulas_verdes >= barra_celulas.max_value:
							celulas_verdes = 0.0
							barra_celulas.max_value += 5.0
							_mostrar_eleccion_tarjeta(false)
						break
		elif nodo.is_in_group("orbes_morados"):
			if nodo.get_meta("en_vuelo", false) == true:
				continue
			for h in heroes_supervivencia:
				if is_instance_valid(h):
					var dist := h.global_position.distance_to(pos_n)
					if dist <= 130.0:
						(nodo as Node2D).global_position = pos_n.lerp(h.global_position, delta * 8.0)
					if dist <= 32.0:
						for idx_c in range(_cargas_conjuntas.size()):
							_cargas_conjuntas[idx_c] = minf(100.0, _cargas_conjuntas[idx_c] + 15.0)
						_actualizar_ui_conjunta()
						nodo.queue_free()
						break

func _mostrar_eleccion_tarjeta(es_tarjeta_heroe: bool = false) -> void:
	if get_node_or_null("PantallaMejorasSupervivencia") != null:
		return
	get_tree().paused = true
	var pantalla := CanvasLayer.new()
	pantalla.set_script(SCRIPT_PANTALLA_MEJORAS)
	pantalla.name = "PantallaMejorasSupervivencia"
	var num_nivel_pantalla: int = 1
	if es_tarjeta_heroe:
		num_nivel_pantalla = _nivel_tarjeta_pendiente
	else:
		_tarjetas_comunes_elegidas += 1
		if _tarjetas_comunes_elegidas % 4 == 0:
			num_nivel_pantalla = 99 # Cada 4ta tarjeta común: exclusiva de Supervivencia
	var excluidas_pantalla: Array[String] = _ids_exclusivas_elegidas.duplicate()
	if not _hay_heroe_muerto() and not excluidas_pantalla.has("revivir_aliado"):
		excluidas_pantalla.append("revivir_aliado")
	if _revivir_restantes <= 0 and not excluidas_pantalla.has("sacrificio_contencion"):
		excluidas_pantalla.append("sacrificio_contencion")
	pantalla.set("ids_excluidos", excluidas_pantalla)
	pantalla.set("conteo_cartas_elegidas", _conteo_cartas_elegidas)
	pantalla.set("numero_nivel", num_nivel_pantalla)
	pantalla.connect("mejora_seleccionada", _al_seleccionar_mejora_supervivencia)
	add_child(pantalla)

func _limpiar_tumbas_si_sin_resurrecciones() -> void:
	if _revivir_restantes > 0 or contenedor_entidades == null:
		return
	for t_rem in contenedor_entidades.get_children():
		if is_instance_valid(t_rem) and t_rem.is_in_group("tumbas_heroes"):
			t_rem.queue_free()


func _hay_heroe_muerto() -> bool:
	for i in range(heroes_supervivencia.size()):
		var raw_h = heroes_supervivencia[i]
		if not is_instance_valid(raw_h) or raw_h.is_queued_for_deletion() or ("vida_actual" in raw_h and float(raw_h.get("vida_actual")) <= 0.0):
			return true
	return false

func _aplicar_inmunidad_revivir(heroe: CharacterBody2D) -> void:
	if not is_instance_valid(heroe):
		return
	heroe.set("es_inmune_al_dano", true)
	heroe.set("temporizador_inmunidad", 3.0)
	var tw := heroe.create_tween()
	for _i in range(6):
		tw.tween_property(heroe, "modulate:a", 0.45, 0.25)
		tw.tween_property(heroe, "modulate:a", 1.0, 0.25)
	tw.tween_callback(func():
		if is_instance_valid(heroe):
			heroe.set("es_inmune_al_dano", false)
			heroe.set("temporizador_inmunidad", 0.0)
			heroe.modulate.a = 1.0
	)


func _reproducir_sonido_revivir() -> void:
	if SFX_REVIVIR == null or not is_inside_tree():
		return
	var asp := AudioStreamPlayer.new()
	asp.process_mode = Node.PROCESS_MODE_ALWAYS
	asp.stream = SFX_REVIVIR
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and "volumen_sfx" in gestor:
		var vol: float = float(gestor.get("volumen_sfx"))
		asp.volume_db = -80.0 if vol <= 0.01 else linear_to_db(vol)
	add_child(asp)
	asp.finished.connect(asp.queue_free)
	asp.play()


func _reproducir_sonido_click_seleccion() -> void:
	if SFX_CLICK_SELECCION == null or not is_inside_tree():
		return
	var asp := AudioStreamPlayer.new()
	asp.process_mode = Node.PROCESS_MODE_ALWAYS
	asp.stream = SFX_CLICK_SELECCION
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and "volumen_sfx" in gestor:
		var vol: float = float(gestor.get("volumen_sfx"))
		asp.volume_db = -80.0 if vol <= 0.01 else linear_to_db(vol) - 6.0
	else:
		asp.volume_db = -6.0
	add_child(asp)
	asp.finished.connect(asp.queue_free)
	asp.play()


func _sincronizar_heroe_revivido_en_seleccion(heroe_revivido: CharacterBody2D) -> void:
	if not is_instance_valid(heroe_revivido) or heroe_revivido.is_queued_for_deletion():
		return
	if not _seleccion_es_multiple or heroes_seleccionados.is_empty():
		return
	if not heroes_seleccionados.has(heroe_revivido):
		heroes_seleccionados.append(heroe_revivido)
	if heroe_revivido.has_method("establecer_seleccionado"):
		heroe_revivido.establecer_seleccionado(true)
	if _siguiendo_escuadron_camara and not _heroes_seguidos_camara.has(heroe_revivido):
		_heroes_seguidos_camara.append(heroe_revivido)
	_actualizar_resalte_seleccion_hud(-1)


func _revivir_aliado_por_carta() -> void:
	for i in range(heroes_supervivencia.size()):
		var raw_h = heroes_supervivencia[i]
		var esta_caido: bool = (not is_instance_valid(raw_h)) or raw_h.is_queued_for_deletion() or ("vida_actual" in raw_h and float(raw_h.get("vida_actual")) <= 0.0)
		if esta_caido:
			var pos_rev: Vector2 = CENTRO_MAPA
			for n in contenedor_entidades.get_children():
				if is_instance_valid(n) and n.is_in_group("tumbas_heroes") and int(n.get_meta("idx_heroe", -1)) == i:
					pos_rev = (n as Node2D).position
					n.queue_free()
					break
			if pos_rev == CENTRO_MAPA:
				var vivos := _obtener_heroes_vivos()
				if not vivos.is_empty():
					pos_rev = vivos[0].global_position + Vector2(68.0, 0.0)
			pos_rev = _obtener_posicion_segura_sin_pilar(pos_rev, 145.0)
			if is_instance_valid(raw_h) and not raw_h.is_queued_for_deletion() and "vida_actual" in raw_h:
				var h := raw_h as CharacterBody2D
				h.set("vida_actual", float(h.get("vida_maxima")) * 0.75)
				if h.has_method("actualizar_interfaz_visual"):
					h.actualizar_interfaz_visual()
			else:
				var revivido := _crear_heroe_en_ranura(i, pos_rev)
				if "vida_maxima" in revivido:
					revivido.set("vida_actual", float(revivido.get("vida_maxima")) * 0.75)
					if revivido.has_method("actualizar_interfaz_visual"):
						revivido.actualizar_interfaz_visual()
				heroes_supervivencia[i] = revivido
			_aplicar_inmunidad_revivir(heroes_supervivencia[i])
			_reproducir_sonido_revivir()
			if interfaz_supervivencia != null and interfaz_supervivencia.has_method("vincular_heroes"):
				interfaz_supervivencia.vincular_heroes(heroes_supervivencia)
			_sincronizar_heroe_revivido_en_seleccion(heroes_supervivencia[i])
			return

func tiene_perk_supervivencia(id_perk: String) -> bool:
	return int(_perks_activos_supervivencia.get(id_perk, 0)) > 0


func obtener_nivel_perk_supervivencia(id_perk: String) -> int:
	return int(_perks_activos_supervivencia.get(id_perk, 0))


func _verificar_baja_lyra_supervivencia(enemigo: Node2D) -> void:
	if not is_inside_tree() or not is_instance_valid(enemigo):
		return
	if "vida_actual" in enemigo and float(enemigo.get("vida_actual")) > 0.0:
		return
	var nv_sob: int = obtener_nivel_perk_supervivencia("sobrecarga_respuesta_inmune")
	if nv_sob <= 0:
		return
	var max_cargas: int = MAX_CARGAS_SOBRECARGA_NV2 if nv_sob >= 2 else MAX_CARGAS_SOBRECARGA_NV1
	if _cargas_sobrecarga_inmune_sup >= max_cargas:
		return
	var atacante = enemigo.get("ultimo_heroe_atacante")
	if not is_instance_valid(atacante):
		return
	var id_a: String = str(atacante.get("id_heroe")).to_lower() if "id_heroe" in atacante else ""
	var nom_a: String = str(atacante.get("nombre_heroe")).to_lower() if "nombre_heroe" in atacante else ""
	if nv_sob >= 2 or id_a == "lyra" or nom_a.contains("lyra"):
		_bajas_lyra_supervivencia += 1
		var req_bajas: int = 2 if nv_sob >= 2 else 3
		var inc_dano: float = 3.0 if nv_sob >= 2 else 1.5
		var inc_vel: float = 0.10 if nv_sob >= 2 else 0.05
		if _bajas_lyra_supervivencia >= req_bajas:
			_bajas_lyra_supervivencia -= req_bajas
			_cargas_sobrecarga_inmune_sup += 1
			for h in _obtener_heroes_vivos():
				if h.has_method("aplicar_sobrecarga_inmune"):
					h.aplicar_sobrecarga_inmune(inc_dano, inc_vel)
			if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_sobrecarga_inmune"):
				GestorGlobal.reproducir_sfx_sobrecarga_inmune()

func _crear_arcos_enlace_copia2(origen_nodo: CharacterBody2D, aliados: Array, duracion: float) -> void:
	if not is_instance_valid(origen_nodo):
		return
	for raw_a in aliados:
		if raw_a == origen_nodo or not is_instance_valid(raw_a):
			continue
		var aliado := raw_a as Node2D
		if aliado == null:
			continue
		var linea_halo := Line2D.new()
		linea_halo.name = "EnlaceEscudoCopia2Halo"
		linea_halo.width = 6.0
		linea_halo.default_color = Color(0.25, 1.05, 1.65, 0.72)
		linea_halo.begin_cap_mode = Line2D.LINE_CAP_ROUND
		linea_halo.end_cap_mode = Line2D.LINE_CAP_ROUND
		linea_halo.z_index = 12
		add_child(linea_halo)
		var linea_nucleo := Line2D.new()
		linea_nucleo.name = "EnlaceEscudoCopia2Nucleo"
		linea_nucleo.width = 2.2
		linea_nucleo.default_color = Color(0.85, 1.85, 2.0, 0.95)
		linea_nucleo.begin_cap_mode = Line2D.LINE_CAP_ROUND
		linea_nucleo.end_cap_mode = Line2D.LINE_CAP_ROUND
		linea_nucleo.z_index = 13
		add_child(linea_nucleo)
		_arcos_enlace_copia2.append({
			"origen": origen_nodo,
			"aliado": aliado,
			"halo": linea_halo,
			"nucleo": linea_nucleo,
			"fase": randf_range(0.0, TAU),
			"restante": duracion
		})
	_actualizar_arcos_enlace_copia2(0.0)

func _actualizar_arcos_enlace_copia2(delta: float) -> void:
	if _arcos_enlace_copia2.is_empty():
		return
	_tiempo_anim_enlace_copia2 += delta
	var i: int = _arcos_enlace_copia2.size() - 1
	while i >= 0:
		var item: Dictionary = _arcos_enlace_copia2[i]
		item["restante"] = float(item.get("restante", 0.0)) - delta
		var raw_origen = item.get("origen")
		var raw_aliado = item.get("aliado")
		var raw_halo = item.get("halo")
		var raw_nucleo = item.get("nucleo")
		var origen_vivo: bool = is_instance_valid(raw_origen) and not raw_origen.is_queued_for_deletion() and (not ("vida_actual" in raw_origen) or float(raw_origen.vida_actual) > 0.0)
		var aliado_vivo: bool = is_instance_valid(raw_aliado) and not raw_aliado.is_queued_for_deletion() and (not ("vida_actual" in raw_aliado) or float(raw_aliado.vida_actual) > 0.0)
		if float(item["restante"]) <= 0.0 or not origen_vivo or not aliado_vivo or not is_instance_valid(raw_halo) or not is_instance_valid(raw_nucleo):
			if is_instance_valid(raw_halo):
				raw_halo.queue_free()
			if is_instance_valid(raw_nucleo):
				raw_nucleo.queue_free()
			_arcos_enlace_copia2.remove_at(i)
			i -= 1
			continue
		var origen_pos: Vector2 = (raw_origen as Node2D).global_position + Vector2(0.0, -18.0)
		var destino_pos: Vector2 = (raw_aliado as Node2D).global_position + Vector2(0.0, -18.0)
		var dir: Vector2 = destino_pos - origen_pos
		var dist: float = dir.length()
		var perp: Vector2 = Vector2(-dir.y, dir.x).normalized() if dist > 1.0 else Vector2.UP
		var fase: float = float(item["fase"])
		var pts_halo := PackedVector2Array()
		var pts_nucleo := PackedVector2Array()
		var segs: int = 10
		for s in range(segs + 1):
			var t: float = float(s) / float(segs)
			var base: Vector2 = origen_pos.lerp(destino_pos, t)
			var env: float = sin(t * PI)
			var onda: float = sin(t * 10.0 - _tiempo_anim_enlace_copia2 * 20.0 + fase) * 6.5 * env
			var chispa: float = randf_range(-3.5, 3.5) * env
			pts_halo.append(base + perp * (onda + chispa * 0.5))
			pts_nucleo.append(base + perp * (onda + chispa))
		(raw_halo as Line2D).points = pts_halo
		(raw_nucleo as Line2D).points = pts_nucleo
		i -= 1
	if _arcos_enlace_copia2.is_empty():
		var g_enl := get_node_or_null("/root/GestorGlobal")
		if g_enl != null and g_enl.has_method("detener_sfx_phagos_enlace"):
			g_enl.detener_sfx_phagos_enlace(true)

func _activar_efectos_copia2_heroe(idx_emisor: int, emisor: CharacterBody2D, es_segunda: bool) -> void:
	if not is_inside_tree() or not is_instance_valid(emisor):
		return
	var vivos := _obtener_heroes_vivos()
	if not es_segunda:
		if idx_emisor != 1 and obtener_nivel_perk_supervivencia("enlace_escudo_compartido") >= 2:
			if GestorGlobal != null and GestorGlobal.has_method("iniciar_sfx_phagos_enlace"):
				GestorGlobal.iniciar_sfx_phagos_enlace()
			for h_a in vivos:
				if h_a.has_method("aplicar_enlace_escudo"):
					h_a.aplicar_enlace_escudo(7.0, 0.60)
			_crear_arcos_enlace_copia2(emisor, vivos, 7.0)
		if idx_emisor != 0 and obtener_nivel_perk_supervivencia("sobrecarga_final") >= 2:
			for h_a in vivos:
				if h_a.has_method("activar_sobrecarga_final"):
					h_a.activar_sobrecarga_final(6.0, 0.65, 0.50)
	else:
		if idx_emisor != 2 and obtener_nivel_perk_supervivencia("resonancia_pulso_curativo") >= 2:
			if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_aura_resonancia_cadena"):
				GestorGlobal.reproducir_sfx_aura_resonancia_cadena()
			for h_a in vivos:
				if h_a.has_method("aplicar_resonancia_vital"):
					h_a.aplicar_resonancia_vital(7.5, 0.35, true)
				if h_a.has_method("curar_vida") and "vida_maxima" in h_a:
					h_a.curar_vida(float(h_a.get("vida_maxima")) * 0.45)
		if idx_emisor != 1 and obtener_nivel_perk_supervivencia("bastion_acero_sinaptico") >= 2:
			var tw_pulsos := emisor.create_tween()
			for idx_p in range(8):
				if idx_p > 0:
					tw_pulsos.tween_interval(1.5)
				tw_pulsos.tween_callback(func():
					if not is_inside_tree() or not is_instance_valid(emisor):
						return
					if "vida_actual" in emisor and float(emisor.get("vida_actual")) <= 0.0:
						return
					_emitir_pulso_bastion_compartido(emisor)
				)


func _emitir_pulso_bastion_compartido(emisor: CharacterBody2D) -> void:
	if not is_instance_valid(emisor) or contenedor_entidades == null:
		return
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("reproducir_sfx_phagos_bastion_sinaptico"):
		gestor.reproducir_sfx_phagos_bastion_sinaptico()
	var onda := Line2D.new()
	onda.width = 3.5
	onda.default_color = Color(1.4, 1.2, 0.3, 0.85)
	var pts := PackedVector2Array()
	var segs: int = 24
	for i in range(segs + 1):
		var ang: float = float(i) * TAU / float(segs)
		var r_var: float = 16.0 + (3.0 if i % 2 == 0 else -3.0)
		pts.append(Vector2(cos(ang) * r_var, sin(ang) * r_var))
	onda.points = pts
	onda.global_position = emisor.global_position + Vector2(0, -16)
	onda.z_index = 8
	contenedor_entidades.add_child(onda)
	var tw := onda.create_tween()
	tw.set_parallel(true)
	tw.tween_property(onda, "scale", Vector2(10.0, 10.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(onda, "modulate:a", 0.0, 0.45)
	tw.chain().tween_callback(onda.queue_free)
	var _arbol_grp_2650_3 := get_tree()
	var _nodos_grp_2650_3: Array[Node] = []
	if _arbol_grp_2650_3 != null:
		_nodos_grp_2650_3 = _arbol_grp_2650_3.get_nodes_in_group("enemigos")
	for e in _nodos_grp_2650_3:
		if e is Node2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			if emisor.global_position.distance_to((e as Node2D).global_position) <= 200.0:
				if e.has_method("aplicar_aturdimiento"):
					e.aplicar_aturdimiento(1.8)
				if e.has_method("recibir_dano"):
					e.recibir_dano(36.0, emisor)


func _registrar_tarjeta_pausa(datos_mejora: Dictionary) -> void:
	var id_m: String = str(datos_mejora.get("id", ""))
	var tipo: String = str(datos_mejora.get("tipo", ""))
	if id_m == "":
		id_m = tipo
	var tipos_stat := ["dano", "cadencia", "vida_maxima", "robo_vida", "vel_mov_18"]
	var es_stat: bool = tipo in tipos_stat
	var mag_raw: float = float(datos_mejora.get("magnitud", 0.0))
	var mag_pct: float = mag_raw if tipo == "robo_vida" else mag_raw * 100.0
	if _resumen_tarjetas_elegidas.has(id_m):
		var entrada: Dictionary = _resumen_tarjetas_elegidas[id_m]
		entrada["cantidad"] = int(entrada.get("cantidad", 1)) + 1
		if es_stat:
			entrada["porcentaje_acumulado"] = float(entrada.get("porcentaje_acumulado", 0.0)) + mag_pct
		else:
			var desc_nueva: String = str(datos_mejora.get("descripcion", ""))
			if desc_nueva != "":
				entrada["descripcion"] = desc_nueva
		_resumen_tarjetas_elegidas[id_m] = entrada
	else:
		_orden_tarjetas_elegidas.append(id_m)
		_resumen_tarjetas_elegidas[id_m] = {
			"id": id_m,
			"titulo": str(datos_mejora.get("titulo", id_m)),
			"descripcion": str(datos_mejora.get("descripcion", "")),
			"icono": str(datos_mejora.get("icono", "★")),
			"icono_textura": str(datos_mejora.get("icono_textura", "")),
			"color_tema": datos_mejora.get("color_tema", Color(0.75, 0.95, 1.0, 1.0)),
			"color_borde": datos_mejora.get("color_borde", Color(0.45, 0.85, 1.0, 0.9)),
			"color_fondo": datos_mejora.get("color_fondo", Color(0.06, 0.10, 0.16, 0.95)),
			"es_estadistica": es_stat,
			"porcentaje_acumulado": mag_pct if es_stat else 0.0,
			"cantidad": 1
		}
	if interfaz_supervivencia != null and interfaz_supervivencia.has_method("actualizar_tarjetas_pausa"):
		var lista: Array[Dictionary] = []
		for k_id in _orden_tarjetas_elegidas:
			lista.append(_resumen_tarjetas_elegidas[k_id])
		interfaz_supervivencia.actualizar_tarjetas_pausa(lista)

func _al_seleccionar_mejora_supervivencia(datos_mejora: Dictionary) -> void:
	var pausa_activa: bool = interfaz_supervivencia != null and interfaz_supervivencia.menu_pausa != null and interfaz_supervivencia.menu_pausa.visible
	if not pausa_activa:
		get_tree().paused = false
	var id_m: String = datos_mejora.get("id", "")
	var tipo: String = datos_mejora.get("tipo", "")
	var magnitud: float = float(datos_mejora.get("magnitud", 0.0))
	var clave_conteo: String = id_m if id_m != "" else tipo
	var conteo_nuevo: int = int(_conteo_cartas_elegidas.get(clave_conteo, 0)) + 1
	_conteo_cartas_elegidas[clave_conteo] = conteo_nuevo
	_registrar_tarjeta_pausa(datos_mejora)
	for heroe in heroes_supervivencia:
		if heroe == null or not is_instance_valid(heroe):
			continue
		match tipo:
			"dano":
				if "poder_ataque" in heroe:
					heroe.poder_ataque = snapped(heroe.poder_ataque * (1.0 + magnitud), 0.1)
				if "poder_ataque_base" in heroe:
					heroe.poder_ataque_base = snapped(heroe.poder_ataque_base * (1.0 + magnitud), 0.1)
			"curacion":
				if heroe.has_method("curar_vida") and "vida_maxima" in heroe:
					heroe.curar_vida(heroe.vida_maxima * magnitud)
			"cadencia":
				if "tiempo_entre_ataques" in heroe:
					heroe.tiempo_entre_ataques = max(0.2, heroe.tiempo_entre_ataques / (1.0 + magnitud))
				if "tiempo_ataques_base" in heroe:
					heroe.tiempo_ataques_base = max(0.2, heroe.tiempo_ataques_base / (1.0 + magnitud))
			"vida_maxima":
				if "vida_maxima" in heroe and "vida_actual" in heroe:
					var inc: float = heroe.vida_maxima * magnitud
					heroe.vida_maxima = snapped(heroe.vida_maxima + inc, 1.0)
					heroe.vida_actual = snapped(heroe.vida_actual + inc, 1.0)
					if heroe.has_method("actualizar_interfaz_visual"):
						heroe.actualizar_interfaz_visual()
			"robo_vida":
				if "bono_robo_vida_equipamiento" in heroe:
					heroe.bono_robo_vida_equipamiento += magnitud
			"vel_mov_18":
				if "velocidad_movimiento" in heroe:
					heroe.velocidad_movimiento = snapped(heroe.velocidad_movimiento * (1.0 + magnitud), 1.0)
				if "velocidad_movimiento_base" in heroe:
					heroe.velocidad_movimiento_base = snapped(heroe.velocidad_movimiento_base * (1.0 + magnitud), 1.0)
			"pacto_frenesi_vital":
				if "vida_maxima" in heroe and "vida_actual" in heroe:
					heroe.vida_maxima = maxf(25.0, snapped(heroe.vida_maxima * 0.80, 1.0))
					heroe.vida_actual = minf(heroe.vida_actual, heroe.vida_maxima)
					if heroe.has_method("actualizar_interfaz_visual"):
						heroe.actualizar_interfaz_visual()
			"adrenalina_sinaptica":
				if "defensa" in heroe:
					heroe.defensa = snapped(heroe.defensa * 0.60, 0.1) if heroe.defensa > 0.5 else heroe.defensa - 2.0
				if "poder_ataque" in heroe:
					heroe.poder_ataque = snapped(heroe.poder_ataque * 1.35, 0.1)
				if "poder_ataque_base" in heroe:
					heroe.poder_ataque_base = snapped(heroe.poder_ataque_base * 1.35, 0.1)
				if "tiempo_entre_ataques" in heroe:
					heroe.tiempo_entre_ataques = max(0.18, heroe.tiempo_entre_ataques / 1.20)
				if "tiempo_ataques_base" in heroe:
					heroe.tiempo_ataques_base = max(0.18, heroe.tiempo_ataques_base / 1.20)
			"metabolismo_desbocado":
				if "velocidad_movimiento" in heroe:
					heroe.velocidad_movimiento = maxf(55.0, snapped(heroe.velocidad_movimiento * 0.75, 1.0))
				if "velocidad_movimiento_base" in heroe:
					heroe.velocidad_movimiento_base = maxf(55.0, snapped(heroe.velocidad_movimiento_base * 0.75, 1.0))
				if "bono_robo_vida_equipamiento" in heroe:
					heroe.bono_robo_vida_equipamiento += 30.0
				if "bono_probabilidad_critico" in heroe:
					heroe.bono_probabilidad_critico += 0.25
			"sacrificio_contencion":
				if "poder_ataque" in heroe:
					heroe.poder_ataque = snapped(heroe.poder_ataque * 1.25, 0.1)
				if "poder_ataque_base" in heroe:
					heroe.poder_ataque_base = snapped(heroe.poder_ataque_base * 1.25, 0.1)
			"sobrecarga_toxica":
				if "vida_maxima" in heroe and "vida_actual" in heroe:
					heroe.vida_maxima = maxf(25.0, snapped(heroe.vida_maxima * 0.85, 1.0))
					heroe.vida_actual = minf(heroe.vida_actual, heroe.vida_maxima)
					if heroe.has_method("actualizar_interfaz_visual"):
						heroe.actualizar_interfaz_visual()
				if "alcance_distancia" in heroe:
					heroe.alcance_distancia = snapped(heroe.alcance_distancia * 1.20, 1.0)
				if "alcance_cuerpo_a_cuerpo" in heroe:
					heroe.alcance_cuerpo_a_cuerpo = snapped(heroe.alcance_cuerpo_a_cuerpo * 1.20, 1.0)
			"tributo_bastion":
				if "poder_ataque" in heroe:
					heroe.poder_ataque = maxf(4.0, snapped(heroe.poder_ataque * 0.85, 0.1))
				if "poder_ataque_base" in heroe:
					heroe.poder_ataque_base = maxf(4.0, snapped(heroe.poder_ataque_base * 0.85, 0.1))
				if "vida_maxima" in heroe and "vida_actual" in heroe:
					var inc_tb: float = heroe.vida_maxima * 0.45
					heroe.vida_maxima = snapped(heroe.vida_maxima + inc_tb, 1.0)
					heroe.vida_actual = snapped(heroe.vida_actual + inc_tb, 1.0)
					if heroe.has_method("actualizar_interfaz_visual"):
						heroe.actualizar_interfaz_visual()
	if tipo == "pacto_frenesi_vital":
		_mult_carga_frenesi_sup += 0.50
		_mult_cooldown_frenesi_sup = maxf(0.35, _mult_cooldown_frenesi_sup * 0.70)
		_cooldown_conjunta = minf(_cooldown_conjunta, 40.0 * _mult_cooldown_frenesi_sup)
	elif tipo == "sacrificio_contencion":
		_revivir_restantes = maxi(0, _revivir_restantes - 1)
		if lbl_revivir != null:
			lbl_revivir.text = "✚ %d/3" % _revivir_restantes
		_limpiar_tumbas_si_sin_resurrecciones()
		_mult_cooldown_hab_sup = maxf(0.30, _mult_cooldown_hab_sup * 0.65)
		for i_cd in range(3):
			_cooldowns_hab1[i_cd] *= 0.65
			_cooldowns_hab2[i_cd] *= 0.65
	elif tipo == "sobrecarga_toxica":
		_mult_curacion_sacrificio_sup *= 0.85
		_ataques_quemadura_sup = true
		for h_q in heroes_supervivencia:
			if is_instance_valid(h_q):
				h_q.set_meta("mult_curacion_sup", _mult_curacion_sacrificio_sup)
	elif tipo == "tributo_bastion":
		_regen_pasiva_sacrificio_sup += 4.5
	if tipo == "arcos_electricos" and _poderes != null:
		_poderes.set("tiene_arcos_electricos", true)
		_poderes.set("nivel_arcos_electricos", conteo_nuevo)
	elif tipo == "onda_morada" and _poderes != null:
		_poderes.set("tiene_onda_morada", true)
		_poderes.set("nivel_onda_morada", conteo_nuevo)
	elif tipo == "quinto_explosivo" and _poderes != null:
		_poderes.set("tiene_quinto_explosivo", true)
		_poderes.set("nivel_quinto_explosivo", conteo_nuevo)
	elif tipo == "contencion_ignea" and _poderes != null:
		_poderes.set("tiene_contencion_ignea", true)
		_poderes.set("nivel_contencion_ignea", conteo_nuevo)
		_convertir_zonas_contencion_a_rojas()
	elif tipo == "revivir_aliado":
		_ids_exclusivas_elegidas.append(id_m)
		_revivir_aliado_por_carta()
	elif tipo == "enlace_escudo_compartido":
		_perks_activos_supervivencia["enlace_escudo_compartido"] = conteo_nuevo
		if heroes_supervivencia.size() > 1 and is_instance_valid(heroes_supervivencia[1]):
			var phagos := heroes_supervivencia[1]
			if phagos.get("escudo_activo") == true and phagos.has_method("_proyectar_enlace_escudo_a_aliados"):
				phagos.call("_proyectar_enlace_escudo_a_aliados")
	elif tipo == "sobrecarga_respuesta_inmune":
		_perks_activos_supervivencia["sobrecarga_respuesta_inmune"] = conteo_nuevo
	elif tipo == "resonancia_pulso_curativo":
		_perks_activos_supervivencia["resonancia_pulso_curativo"] = conteo_nuevo
	elif tipo == "sobrecarga_final":
		_perks_activos_supervivencia["sobrecarga_final"] = conteo_nuevo
		if heroes_supervivencia.size() > 0 and is_instance_valid(heroes_supervivencia[0]):
			var lyra_h := heroes_supervivencia[0]
			if lyra_h.get("desatada_activa") == true:
				var t_rest: float = float(lyra_h.get("temporizador_desatada"))
				var crit_sf: float = 0.65 if conteo_nuevo >= 2 else 0.35
				var vel_sf: float = 0.50 if conteo_nuevo >= 2 else 0.30
				for h in _obtener_heroes_vivos():
					if h.has_method("activar_sobrecarga_final"):
						h.activar_sobrecarga_final(maxf(1.0, t_rest), crit_sf, vel_sf)
	elif tipo == "bastion_acero_sinaptico":
		_perks_activos_supervivencia["bastion_acero_sinaptico"] = conteo_nuevo
	elif tipo == "dron_aura":
		_perks_activos_supervivencia["dron_aura"] = conteo_nuevo
		var escena_dron = load("res://escenas/Heroes/Aura/DronAura.tscn")
		if escena_dron != null:
			if get_node_or_null("DronAura") == null:
				var dron = escena_dron.instantiate()
				dron.name = "DronAura"
				add_child(dron)
			elif get_node_or_null("DronAura2") == null and conteo_nuevo >= 2:
				var dron2 = escena_dron.instantiate()
				dron2.name = "DronAura2"
				add_child(dron2)
				dron2.set("temporizador_curacion", 0.25)
				dron2.set("temporizador_disparo", 0.15)
				var vivos_d := _obtener_heroes_vivos()
				if not vivos_d.is_empty():
					dron2.global_position = vivos_d[0].global_position + Vector2(-72.0, -130.0)
	if not _cola_tarjetas_heroe.is_empty() and not panel_fin.visible:
		_nivel_tarjeta_pendiente = _cola_tarjetas_heroe.pop_front()
		call_deferred("_mostrar_eleccion_tarjeta", true)

func _actualizar_pois_dinamicos(delta: float) -> void:
	_timer_poi -= delta
	if _timer_poi <= 0.0:
		_timer_poi = 20.0
		for _intento in range(6):
			var pos := Vector2(randf_range(350.0, MAPA_ANCHO - 350.0), randf_range(300.0, MAPA_ALTO - 300.0))
			if _es_posicion_libre(pos, 220.0) and _posicion_lejos_de_pilares(pos, 235.0):
				_posiciones_ocupadas.append(pos)
				_instanciar_poi_por_indice(randi() % 3, pos)
				break

func _actualizar_audio_enemigos_por_camara() -> void:
	var pos_cam: Vector2 = camara.position
	for nodo in contenedor_entidades.get_children():
		if nodo is Node2D and nodo.is_in_group("enemigos"):
			var lejos: bool = (nodo as Node2D).global_position.distance_to(pos_cam) > 760.0
			for hijo in nodo.get_children():
				if hijo is AudioStreamPlayer or hijo is AudioStreamPlayer2D:
					hijo.volume_db = -80.0 if lejos else 0.0

func _actualizar_oleadas(delta: float) -> void:
	_timer_oleada -= delta
	if _timer_oleada <= 0.0:
		var explorado := obtener_porcentaje_explorado()
		var intervalo := clampf(12.0 - (tiempo_sobrevivido / 260.0) - (explorado / 70.0), 4.0, 12.0)
		_timer_oleada = intervalo
		_generar_oleada()

func _obtener_probabilidad_elite_enemigo() -> float:
	var minutos: float = tiempo_sobrevivido / 60.0
	var probabilidad_actual: float = clampf(0.14 + minutos * 0.04, 0.14, 0.70)
	var factor_probabilidad_temprana: float = lerpf(0.5, 1.0, clampf(tiempo_sobrevivido / 120.0, 0.0, 1.0))
	return probabilidad_actual * factor_probabilidad_temprana * 0.75

func _generar_oleada() -> void:
	var vivos := _obtener_heroes_vivos()
	if vivos.is_empty():
		return
	_contador_oleadas_nexo += 1
	var cantidad_nexos: int = 1 if _indice_jefe >= 2 or _contador_oleadas_nexo % 2 == 0 else 0
	var objetivo: CharacterBody2D = vivos[randi() % vivos.size()]
	var cantidad := 1 + int(tiempo_sobrevivido / 105.0) + int(obtener_porcentaje_explorado() / 35.0)
	cantidad = mini(cantidad, 5)
	for i in range(cantidad):
		var pos_spawn := Vector2.ZERO
		for _intento in range(10):
			var angulo: float = randf() * TAU
			var cand: Vector2 = (objetivo.position + Vector2(cos(angulo), sin(angulo)) * 410.0).clamp(Vector2(110.0, 110.0), Vector2(MAPA_ANCHO - 110.0, MAPA_ALTO - 110.0))
			if _posicion_lejos_de_pilares(cand, 155.0):
				pos_spawn = cand
				break
		if pos_spawn == Vector2.ZERO:
			var angulo_res := randf() * TAU
			pos_spawn = _obtener_posicion_segura_sin_pilar(objetivo.position + Vector2(cos(angulo_res), sin(angulo_res)) * 410.0, 155.0)
		var escena_enemigo := ESCENA_ENEMIGO_BASE
		var roll := randf()
		if tiempo_sobrevivido > 135.0 and roll < 0.28:
			escena_enemigo = ESCENA_ENEMIGO_FUERTE
		elif tiempo_sobrevivido > 65.0 and roll < 0.50:
			escena_enemigo = ESCENA_ENEMIGO_ESPICULO
		elif tiempo_sobrevivido > 35.0 and roll < 0.72:
			escena_enemigo = ESCENA_ENEMIGO_MEDIO
		var enemigo: Node2D = escena_enemigo.instantiate()
		enemigo.position = pos_spawn
		var es_elite: bool = randf() < _obtener_probabilidad_elite_enemigo()
		enemigo.set_meta("elite_probabilidad_evaluada_sup", true)
		contenedor_entidades.add_child(enemigo)
		var mod_elite: String = _aplicar_modificador_elite_supervivencia(enemigo) if es_elite else ""
		enemigo.tree_exited.connect(func():
			if is_inside_tree():
				_verificar_baja_lyra_supervivencia(enemigo)
				enemigos_eliminados += 1
				if es_elite:
					if mod_elite == "Explosivo al morir":
						var mult_dano_elite: float = float(enemigo.get_meta("multiplicador_dano_escalado_sup", 1.0))
						_detonar_elite_explosivo(enemigo.position, mult_dano_elite)
					for _c in range(randi_range(3, 5)):
						_soltar_celula_verde(enemigo.position + Vector2(randf_range(-35.0, 35.0), randf_range(-35.0, 35.0)))
				else:
					_soltar_celula_verde(enemigo.position)
		)

	for _i in range(cantidad_nexos):
		var nexo: Node2D = ESCENA_ENEMIGO_NEXO.instantiate() as Node2D
		nexo.position = obtener_posicion_nexo_supervivencia()
		nexo.tree_exited.connect(func():
			if is_inside_tree():
				_verificar_baja_lyra_supervivencia(nexo)
				enemigos_eliminados += 1
				_soltar_celula_verde(nexo.position)
		)
		contenedor_entidades.add_child(nexo)


func _aplicar_modificador_elite_supervivencia(enemigo: Node2D) -> String:
	var mods: Array[String] = ["Vampírico", "Veloz", "Acorazado", "Explosivo al morir"]
	var elegido: String = mods[randi() % mods.size()]
	var color_elite := Color.WHITE
	var escala_elite: float = 1.55
	var multiplicador_vida_modificador: float = 1.0

	match elegido:
		"Vampírico":
			color_elite = Color(1.0, 0.30, 0.70, 1.0)
			multiplicador_vida_modificador = 1.45
			if "vida_maxima" in enemigo:
				enemigo.vida_maxima *= 1.45
				enemigo.vida_actual = enemigo.vida_maxima
			if "poder_ataque" in enemigo:
				enemigo.poder_ataque *= 1.20
			var timer_vamp := Timer.new()
			timer_vamp.wait_time = 1.0
			timer_vamp.autostart = true
			timer_vamp.timeout.connect(func():
				if is_instance_valid(enemigo) and "vida_actual" in enemigo and "vida_maxima" in enemigo:
					if enemigo.vida_actual > 0.0 and enemigo.vida_actual < enemigo.vida_maxima:
						var mult_vida_elite: float = float(enemigo.get_meta("multiplicador_vida_escalado_sup", 1.0))
						enemigo.vida_actual = minf(enemigo.vida_maxima, enemigo.vida_actual + 4.0 * mult_vida_elite)
			)
			enemigo.add_child(timer_vamp)
		"Veloz":
			color_elite = Color(0.25, 0.95, 1.0, 1.0)
			escala_elite = 1.45
			multiplicador_vida_modificador = 1.20
			if "velocidad_movimiento" in enemigo:
				enemigo.velocidad_movimiento *= 1.55
			if "velocidad_persecucion" in enemigo:
				enemigo.velocidad_persecucion *= 1.55
			if "vida_maxima" in enemigo:
				enemigo.vida_maxima *= 1.20
				enemigo.vida_actual = enemigo.vida_maxima
		"Acorazado":
			color_elite = Color(1.0, 0.82, 0.22, 1.0)
			escala_elite = 1.70
			multiplicador_vida_modificador = 2.20
			if "vida_maxima" in enemigo:
				enemigo.vida_maxima *= 2.20
				enemigo.vida_actual = enemigo.vida_maxima
			if "velocidad_movimiento" in enemigo:
				enemigo.velocidad_movimiento *= 0.88
		"Explosivo al morir":
			color_elite = Color(1.0, 0.45, 0.12, 1.0)
			multiplicador_vida_modificador = 1.35
			if "vida_maxima" in enemigo:
				enemigo.vida_maxima *= 1.35
				enemigo.vida_actual = enemigo.vida_maxima

	if "vida_max_vortice" in enemigo and "vida_vortice" in enemigo:
		var vida_jefe: float = float(enemigo.get("vida_max_vortice")) * multiplicador_vida_modificador
		enemigo.set("vida_max_vortice", vida_jefe)
		enemigo.set("vida_vortice", vida_jefe)
		enemigo.set("vida_actual", vida_jefe)
		for parte in [enemigo.get_node_or_null("VorticeOcular"), enemigo.get_node_or_null("CuerpoVortice")]:
			if is_instance_valid(parte):
				parte.set("vida_maxima", vida_jefe)
				parte.set("vida_actual", vida_jefe)
		if enemigo.has_method("_actualizar_ui"):
			enemigo.call("_actualizar_ui")

	var factor_escala_elite: float = escala_elite * 1.2
	enemigo.scale *= factor_escala_elite
	enemigo.set_meta("factor_escala_elite_sup", factor_escala_elite)
	enemigo.set_meta("escala_elite_aplicada_sup", enemigo.scale)
	enemigo.modulate = color_elite

	var lbl := Label.new()
	lbl.text = "★ " + tr(elegido)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-65.0, -58.0)
	lbl.size = Vector2(130.0, 22.0)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", color_elite)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	lbl.add_theme_constant_override("outline_size", 3)
	enemigo.add_child(lbl)
	_configurar_caracteristicas_elite(enemigo)
	return elegido


func _obtener_escala_eficacia_elite() -> float:
	return 1.0 + minf(tiempo_sobrevivido / 600.0, 1.5)


func _configurar_caracteristicas_elite(enemigo: Node2D) -> void:
	if enemigo.has_meta("caracteristicas_elite_sup_configuradas"):
		return
	enemigo.set_meta("caracteristicas_elite_sup_configuradas", true)
	enemigo.set_meta("es_elite_supervivencia", true)

	var escala_eficacia: float = _obtener_escala_eficacia_elite()
	var bono_armadura: float = 12.0 * escala_eficacia
	enemigo.set_meta("bono_armadura_elite_sup", bono_armadura)
	if "defensa" in enemigo:
		enemigo.set("defensa", float(enemigo.get("defensa")) + bono_armadura)

	var timer_fuego := Timer.new()
	timer_fuego.name = "TimerRafagaElite"
	timer_fuego.one_shot = false
	timer_fuego.wait_time = clampf(8.0 / escala_eficacia, 3.8, 8.0)
	timer_fuego.timeout.connect(func():
		if is_instance_valid(enemigo) and not enemigo.is_queued_for_deletion() and _enemigo_elite_sigue_vivo(enemigo):
			_lanzar_rafaga_fuego_elite(enemigo)
			timer_fuego.wait_time = clampf(8.0 / _obtener_escala_eficacia_elite(), 3.8, 8.0)
	)
	enemigo.add_child(timer_fuego)
	timer_fuego.start(randf_range(1.8, timer_fuego.wait_time))

	var timer_onda := Timer.new()
	timer_onda.name = "TimerOndaElite"
	timer_onda.one_shot = false
	timer_onda.wait_time = clampf(13.0 / escala_eficacia, 6.0, 13.0)
	timer_onda.timeout.connect(func():
		if is_instance_valid(enemigo) and not enemigo.is_queued_for_deletion() and _enemigo_elite_sigue_vivo(enemigo):
			_crear_onda_impacto_elite(enemigo)
			timer_onda.wait_time = clampf(13.0 / _obtener_escala_eficacia_elite(), 6.0, 13.0)
	)
	enemigo.add_child(timer_onda)
	timer_onda.start(randf_range(3.0, timer_onda.wait_time))


func _enemigo_elite_sigue_vivo(enemigo: Node) -> bool:
	return not ("vida_actual" in enemigo) or float(enemigo.get("vida_actual")) > 0.0


func _lanzar_rafaga_fuego_elite(enemigo: Node2D) -> void:
	var escala_eficacia: float = _obtener_escala_eficacia_elite()
	var multiplicador_dano: float = maxf(1.0, float(enemigo.get_meta("multiplicador_dano_escalado_sup", 1.0))) * escala_eficacia
	var origen: Vector2 = enemigo.global_position
	var angulo_base: float = randf() * TAU
	var distancia: float = 900.0 * escala_eficacia
	for i in range(10):
		var direccion := Vector2.RIGHT.rotated(angulo_base + TAU * float(i) / 10.0)
		var proyectil := ESCENA_BOLA_FUEGO_ELITE.instantiate() as Node2D
		proyectil.set("dano_quemadura_por_segundo", 9.0 * multiplicador_dano)
		proyectil.set("llamas_rojas", true)
		proyectil.set("modulate", Color(1.8, 0.12, 0.18, 1.0))
		contenedor_entidades.add_child(proyectil)
		proyectil.call("lanzar", origen, origen + direccion * distancia, 22.0 * multiplicador_dano, enemigo)


func _crear_onda_impacto_elite(enemigo: Node2D) -> void:
	var escala_eficacia: float = _obtener_escala_eficacia_elite()
	var multiplicador_dano: float = maxf(1.0, float(enemigo.get_meta("multiplicador_dano_escalado_sup", 1.0))) * escala_eficacia
	var onda := Node2D.new()
	onda.name = "OndaElite"
	onda.position = enemigo.global_position
	onda.z_index = 2
	onda.add_to_group("ondas_impacto_elite")
	onda.set_meta("radio_actual", 24.0)
	onda.set_meta("radio_max", 220.0 * escala_eficacia)
	onda.set_meta("velocidad_expansion", 380.0 * escala_eficacia)
	onda.set_meta("dano", 16.0 * multiplicador_dano)
	onda.set_meta("duracion_aturdimiento", clampf(0.18 * escala_eficacia, 0.18, 0.35))
	onda.set_meta("propietario_elite", enemigo)
	onda.set_meta("golpeados", [])

	var anillo := Node2D.new()
	anillo.set_script(SCRIPT_BARRA_CIRCULAR)
	anillo.set("max_value", 1.0)
	anillo.set("value", 1.0)
	anillo.set("radio", 24.0)
	anillo.set("grosor", 15.0)
	anillo.set("color_fondo", Color(1.0, 0.84, 0.08, 0.04))
	anillo.set("color_relleno", Color(1.0, 0.82, 0.05, 0.46))
	onda.add_child(anillo)
	onda.set_meta("anillo_visual", anillo)
	contenedor_entidades.add_child(onda)


func _conectar_explosion_elite(enemigo: Node2D, modificador: String) -> void:
	if modificador != "Explosivo al morir":
		return
	enemigo.tree_exited.connect(func():
		if is_inside_tree() and is_instance_valid(enemigo):
			var multiplicador_dano: float = float(enemigo.get_meta("multiplicador_dano_escalado_sup", 1.0))
			_detonar_elite_explosivo(enemigo.global_position, multiplicador_dano)
	)


func _detonar_elite_explosivo(pos: Vector2, multiplicador_dano: float = 1.0) -> void:
	_lanzar_onda_fuego_solo_visual(pos, 135.0 * MULTIPLICADOR_RADIO_EXPLOSION_ELITE)
	for h in _obtener_heroes_vivos():
		if h.position.distance_to(pos) <= 130.0 * MULTIPLICADOR_RADIO_EXPLOSION_ELITE and h.has_method("recibir_dano"):
			h.recibir_dano(DANO_BASE_EXPLOSION_ELITE * multiplicador_dano)
			_aplicar_quemadura_a_enemigo(h, QUEMADURA_BASE_EXPLOSION_ELITE * multiplicador_dano)


func _lanzar_onda_fuego_solo_visual(pos: Vector2, radio_max: float = 140.0) -> void:
	var onda := Node2D.new()
	onda.position = pos
	onda.z_index = 2
	onda.add_to_group("ondas_fuego_visual")
	onda.set_meta("radio_actual", 24.0)
	onda.set_meta("radio_max", radio_max)
	var anillo := Node2D.new()
	anillo.set_script(SCRIPT_BARRA_CIRCULAR)
	anillo.set("max_value", 1.0)
	anillo.set("value", 1.0)
	anillo.set("radio", 24.0)
	anillo.set("grosor", 12.0)
	anillo.set("color_fondo", Color(1.0, 0.25, 0.05, 0.0))
	anillo.set("color_relleno", Color(1.0, 0.45, 0.08, 0.85))
	onda.add_child(anillo)
	onda.set_meta("anillo_visual", anillo)
	contenedor_entidades.add_child(onda)

func _lanzar_onda_fuego(pos: Vector2) -> void:
	var onda := Node2D.new()
	onda.position = pos
	onda.z_index = 2
	onda.add_to_group("ondas_fuego")
	onda.set_meta("radio_actual", 35.0)
	onda.set_meta("golpeados", [])
	var anillo := Node2D.new()
	anillo.set_script(SCRIPT_BARRA_CIRCULAR)
	anillo.set("max_value", 1.0)
	anillo.set("value", 1.0)
	anillo.set("radio", 35.0)
	anillo.set("grosor", 14.0)
	anillo.set("color_fondo", Color(1.0, 0.25, 0.05, 0.0))
	anillo.set("color_relleno", Color(1.0, 0.45, 0.08, 0.85))
	onda.add_child(anillo)
	onda.set_meta("anillo_visual", anillo)
	contenedor_entidades.add_child(onda)


# ==============================================================================
# EVENTO DE CONTENCIÓN CRÍTICA (CON RELOJ)
# ==============================================================================
func _asegurar_ui_contencion_critica() -> void:
	var hud := get_node_or_null("HUDSupervivencia")
	if hud == null:
		return
	if _panel_reloj_cc == null:
		_panel_reloj_cc = PanelContainer.new()
		_panel_reloj_cc.name = "PanelRelojContencion"
		_panel_reloj_cc.anchor_left = 0.5
		_panel_reloj_cc.anchor_right = 0.5
		_panel_reloj_cc.anchor_top = 0.0
		_panel_reloj_cc.anchor_bottom = 0.0
		_panel_reloj_cc.offset_left = -215.0
		_panel_reloj_cc.offset_right = 215.0
		_panel_reloj_cc.offset_top = 64.0
		_panel_reloj_cc.offset_bottom = 102.0
		_panel_reloj_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.14, 0.04, 0.10, 0.90)
		st.border_color = Color(1.0, 0.30, 0.55, 0.95)
		st.set_border_width_all(2)
		st.set_corner_radius_all(10)
		st.set_content_margin_all(6)
		_panel_reloj_cc.add_theme_stylebox_override("panel", st)
		_panel_reloj_cc.visible = false
		hud.add_child(_panel_reloj_cc)

		_lbl_reloj_cc = Label.new()
		_lbl_reloj_cc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl_reloj_cc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl_reloj_cc.add_theme_font_size_override("font_size", 15)
		_lbl_reloj_cc.add_theme_color_override("font_color", Color(1.0, 0.88, 0.94, 1.0))
		_panel_reloj_cc.add_child(_lbl_reloj_cc)

	if _lbl_conteo_cc == null:
		_lbl_conteo_cc = Label.new()
		_lbl_conteo_cc.name = "LblConteoInicioCC"
		_lbl_conteo_cc.set_anchors_preset(Control.PRESET_CENTER)
		_lbl_conteo_cc.offset_left = -160.0
		_lbl_conteo_cc.offset_right = 160.0
		_lbl_conteo_cc.offset_top = -80.0
		_lbl_conteo_cc.offset_bottom = 80.0
		_lbl_conteo_cc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl_conteo_cc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl_conteo_cc.add_theme_font_size_override("font_size", 76)
		_lbl_conteo_cc.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35, 1.0))
		_lbl_conteo_cc.add_theme_color_override("font_outline_color", Color(0.18, 0.02, 0.08, 0.98))
		_lbl_conteo_cc.add_theme_constant_override("outline_size", 8)
		_lbl_conteo_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lbl_conteo_cc.visible = false
		hud.add_child(_lbl_conteo_cc)


func _actualizar_contencion_critica(delta: float) -> void:
	_asegurar_ui_contencion_critica()
	_actualizar_ondas_fuego_quiste_cc(delta)
	if _estado_cc == 0:
		_timer_contencion_critica -= delta
		if _timer_contencion_critica <= 0.0:
			_timer_contencion_critica = INTERVALO_CONTENCION_CRITICA
			_iniciar_aparicion_contencion_critica()
		return

	if _estado_cc == 1 or _estado_cc == 2:
		var hay_heroe_dentro := false
		for h in _obtener_heroes_vivos():
			if h.global_position.distance_to(_centro_cc) <= RADIO_CONTENCION_CRITICA:
				hay_heroe_dentro = true
				break

		if hay_heroe_dentro:
			if _estado_cc == 1:
				_estado_cc = 2
				_timer_cc_inicio = 5.0
				if is_instance_valid(_nodo_area_cc):
					_nodo_area_cc.set("palpitando", true)
			_timer_cc_inicio -= delta
			if _lbl_conteo_cc != null:
				_lbl_conteo_cc.visible = true
				_lbl_conteo_cc.text = str(maxi(1, int(ceilf(_timer_cc_inicio))))
			if _panel_reloj_cc != null and _lbl_reloj_cc != null:
				_panel_reloj_cc.visible = true
				_lbl_reloj_cc.text = tr("surv_cc_starting")
			if _timer_cc_inicio <= 0.0:
				_comenzar_desafio_contencion_critica()
		else:
			if _estado_cc == 2:
				_estado_cc = 1
				if is_instance_valid(_nodo_area_cc):
					_nodo_area_cc.set("palpitando", false)
				if _lbl_conteo_cc != null:
					_lbl_conteo_cc.visible = false
			_timer_cc_espera -= delta
			if _panel_reloj_cc != null and _lbl_reloj_cc != null:
				_panel_reloj_cc.visible = true
				_lbl_reloj_cc.text = tr("surv_cc_wait") % maxi(0, int(ceilf(_timer_cc_espera)))
			if _timer_cc_espera <= 0.0:
				_cancelar_contencion_sin_iniciar()
	elif _estado_cc == 3:
		_timer_cc_desafio -= delta
		var transcurrido: float = DURACION_DESAFIO_CONTENCION - _timer_cc_desafio
		# Desde la segunda aparición, el temporizador lanza ondas durante el desafío y reduce su pausa en cada nivel.
		if _nivel_aparicion_quiste_cc >= 2 and _timer_cc_desafio > 0.0:
			_timer_onda_quiste_cc -= delta
			if _timer_onda_quiste_cc <= 0.0:
				_crear_onda_fuego_quiste_cc()
				_timer_onda_quiste_cc = _intervalo_onda_quiste_cc
		if _panel_reloj_cc != null and _lbl_reloj_cc != null:
			_panel_reloj_cc.visible = true
			_lbl_reloj_cc.text = tr("surv_cc_active") % maxi(0, int(ceilf(_timer_cc_desafio)))
		if transcurrido >= 30.0 and not _cc_jefe1_spawneado:
			_cc_jefe1_spawneado = true
			_spawnear_jefe_contencion_critica(ESCENA_JEFE_1, 0)
		if transcurrido >= 45.0 and not _cc_jefe2_spawneado:
			_cc_jefe2_spawneado = true
			_spawnear_jefe_contencion_critica(ESCENA_JEFE_2, 1)
		if _timer_cc_desafio <= 0.0:
			_finalizar_contencion_critica_derrota()


func _crear_onda_fuego_quiste_cc() -> void:
	# Crea un anillo de fuego con su daño y quemadura propios para que cada onda conserve los valores de su aparición.
	var onda := Node2D.new()
	onda.name = "OndaFuegoQuisteGigante"
	onda.position = _centro_cc
	onda.z_index = 2
	onda.add_to_group("ondas_fuego_quiste_cc")
	onda.set_meta("radio_actual", 24.0)
	onda.set_meta("radio_max", RADIO_CONTENCION_CRITICA)
	onda.set_meta("dano", _dano_onda_quiste_cc)
	onda.set_meta("dps_quemadura", _dps_quemadura_onda_quiste_cc)
	onda.set_meta("golpeados", [])

	var anillo := Node2D.new()
	anillo.set_script(SCRIPT_BARRA_CIRCULAR)
	anillo.set("max_value", 1.0)
	anillo.set("value", 1.0)
	anillo.set("radio", 24.0)
	anillo.set("grosor", 16.0)
	anillo.set("color_fondo", Color(1.0, 0.18, 0.02, 0.0))
	anillo.set("color_relleno", Color(1.0, 0.28, 0.04, 0.9))
	onda.add_child(anillo)
	onda.set_meta("anillo_visual", anillo)
	contenedor_entidades.add_child(onda)


func _actualizar_ondas_fuego_quiste_cc(delta: float) -> void:
	if contenedor_entidades == null:
		return
	for onda in contenedor_entidades.get_children():
		if not is_instance_valid(onda) or not onda.is_in_group("ondas_fuego_quiste_cc"):
			continue
		var radio_anterior: float = float(onda.get_meta("radio_actual", 24.0))
		var radio: float = radio_anterior + delta * 300.0
		var radio_max: float = float(onda.get_meta("radio_max", RADIO_CONTENCION_CRITICA))
		onda.set_meta("radio_actual", radio)
		var anillo: Node2D = onda.get_meta("anillo_visual", null)
		if is_instance_valid(anillo):
			anillo.set("radio", minf(radio, radio_max))

		var golpeados: Array = onda.get_meta("golpeados", [])
		var dano: float = float(onda.get_meta("dano", 18.0))
		var dps_quemadura: float = float(onda.get_meta("dps_quemadura", 16.0))
		for heroe in _obtener_heroes_vivos():
			var distancia: float = heroe.global_position.distance_to(onda.global_position)
			# Solo golpea al cruzar el borde del anillo; el margen cubre el grosor visual sin volver a impactar dentro.
			var cruzo_onda: bool = distancia <= radio and (distancia > radio_anterior - 24.0 or radio_anterior <= 24.0)
			if not golpeados.has(heroe) and cruzo_onda:
				golpeados.append(heroe)
				if heroe.has_method("recibir_dano"):
					heroe.recibir_dano(dano)
					_aplicar_quemadura_a_enemigo(heroe, dps_quemadura)
		onda.set_meta("golpeados", golpeados)
		if radio >= radio_max:
			onda.queue_free()


func _iniciar_aparicion_contencion_critica() -> void:
	var pos_cand := Vector2(randf_range(950.0, MAPA_ANCHO - 950.0), randf_range(950.0, MAPA_ALTO - 950.0))
	for _i in range(10):
		var c := Vector2(randf_range(950.0, MAPA_ANCHO - 950.0), randf_range(950.0, MAPA_ALTO - 950.0))
		if _posicion_lejos_de_pilares(c, 220.0):
			pos_cand = c
			break
	_centro_cc = pos_cand
	_estado_cc = 1
	_timer_cc_espera = DURACION_ESPERA_CONTENCION
	_cc_jefe1_spawneado = false
	_cc_jefe2_spawneado = false

	_nodo_area_cc = Node2D.new()
	_nodo_area_cc.name = "AreaContencionCritica"
	_nodo_area_cc.position = _centro_cc
	_nodo_area_cc.z_index = 1
	_nodo_area_cc.add_to_group("eventos_contencion_critica")
	var script_area := GDScript.new()
	script_area.source_code = """extends Node2D
var radio: float = 820.0
var palpitando: bool = false
var _t: float = 0.0
func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
func _draw() -> void:
	var esc_alpha: float = 1.0
	var esc_rad: float = 1.0
	if palpitando:
		esc_alpha = 0.72 + 0.45 * sin(_t * 7.0)
		esc_rad = 1.0 + 0.025 * sin(_t * 7.0)
	var r: float = radio * esc_rad
	draw_circle(Vector2.ZERO, r, Color(0.95, 0.16, 0.38, clampf(0.22 * esc_alpha, 0.08, 0.48)))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 96, Color(1.0, 0.36, 0.58, clampf(0.85 * esc_alpha, 0.3, 1.0)), 6.0, true)
"""
	script_area.reload()
	_nodo_area_cc.set_script(script_area)
	_nodo_area_cc.set("radio", RADIO_CONTENCION_CRITICA)
	contenedor_entidades.add_child(_nodo_area_cc)
	_spawnear_quiste_gigante_cc()
	if is_instance_valid(_quiste_cc) and _quiste_cc.has_method("establecer_modo_espera"):
		_quiste_cc.call("establecer_modo_espera", true)


func _cancelar_contencion_sin_iniciar() -> void:
	_estado_cc = 0
	if is_instance_valid(_quiste_cc) and _quiste_cc.has_method("escupir_oleada_elite_y_desaparecer"):
		_quiste_cc.call("escupir_oleada_elite_y_desaparecer", func(enem_elite: Node2D):
			if is_instance_valid(enem_elite):
				_configurar_elite_quiste_cc(enem_elite)
				enem_elite.tree_exited.connect(func():
					if is_inside_tree():
						_verificar_baja_lyra_supervivencia(enem_elite)
						enemigos_eliminados += 1
						for _c in range(randi_range(3, 5)):
							_soltar_celula_verde(enem_elite.position + Vector2(randf_range(-35.0, 35.0), randf_range(-35.0, 35.0)))
				)
		)
	_quiste_cc = null
	if is_instance_valid(_nodo_area_cc):
		_nodo_area_cc.queue_free()
	_nodo_area_cc = null
	if _panel_reloj_cc != null:
		_panel_reloj_cc.visible = false
	if _lbl_conteo_cc != null:
		_lbl_conteo_cc.visible = false


func _comenzar_desafio_contencion_critica() -> void:
	_estado_cc = 3
	_ruta_musica_previa_quiste = _ruta_musica_actual
	_musica_qui_activa = true
	_cambiar_musica(MUSICA_QUISTE_GIGANTE)
	_timer_cc_desafio = DURACION_DESAFIO_CONTENCION
	_timer_onda_quiste_cc = _intervalo_onda_quiste_cc
	if _lbl_conteo_cc != null:
		_lbl_conteo_cc.visible = false
	if is_instance_valid(_nodo_area_cc):
		_nodo_area_cc.set("palpitando", false)
		if _nodo_area_cc.is_in_group("eventos_contencion_critica"):
			_nodo_area_cc.remove_from_group("eventos_contencion_critica")

	# Mover a cualquier héroe rezagado al interior del área para no quedar atrapado fuera de los pilares
	for h in _obtener_heroes_vivos():
		var dist_h: float = h.global_position.distance_to(_centro_cc)
		if dist_h > RADIO_CONTENCION_CRITICA - 70.0:
			var dir_in := (h.global_position - _centro_cc).normalized()
			if dir_in == Vector2.ZERO:
				dir_in = Vector2.RIGHT
			h.global_position = _centro_cc + dir_in * (RADIO_CONTENCION_CRITICA - 90.0)

	_congelar_enemigos_externos_cc()
	_crear_niebla_contencion_critica()
	_crear_pilares_contencion_critica()
	if is_instance_valid(_quiste_cc) and _quiste_cc.has_method("establecer_modo_espera"):
		_quiste_cc.call("establecer_modo_espera", false)
	else:
		_spawnear_quiste_gigante_cc()


func _limitar_heroes_en_contencion_critica() -> void:
	var limite: float = RADIO_CONTENCION_CRITICA - 22.0
	for h in _obtener_heroes_vivos():
		var offset: Vector2 = h.global_position - _centro_cc
		if offset.length() > limite:
			h.global_position = _centro_cc + offset.normalized() * limite


func _crear_niebla_contencion_critica() -> void:
	if is_instance_valid(_nodo_niebla_cc):
		_nodo_niebla_cc.queue_free()
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec2 centro_px = vec2(2880.0, 1620.0);
uniform float radio_px = 440.0;
uniform vec2 tamano_mapa = vec2(5760.0, 3240.0);
void fragment() {
	vec2 pos = UV * tamano_mapa;
	float d = distance(pos, centro_px);
	float alpha = smoothstep(radio_px - 8.0, radio_px + 28.0, d) * 0.93;
	COLOR = vec4(0.03, 0.01, 0.06, alpha);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("centro_px", _centro_cc)
	mat.set_shader_parameter("radio_px", RADIO_CONTENCION_CRITICA)
	mat.set_shader_parameter("tamano_mapa", Vector2(MAPA_ANCHO, MAPA_ALTO))

	_nodo_niebla_cc = ColorRect.new()
	_nodo_niebla_cc.name = "NieblaContencionCritica"
	_nodo_niebla_cc.position = Vector2.ZERO
	_nodo_niebla_cc.size = Vector2(MAPA_ANCHO, MAPA_ALTO)
	_nodo_niebla_cc.z_index = 52
	_nodo_niebla_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nodo_niebla_cc.material = mat
	add_child(_nodo_niebla_cc)


func _crear_pilares_contencion_critica() -> void:
	_pilares_cc.clear()
	var total_pilares: int = 60
	for i in range(total_pilares):
		var ang: float = (float(i) / float(total_pilares)) * TAU
		var pos_p: Vector2 = _centro_cc + Vector2(cos(ang), sin(ang)) * (RADIO_CONTENCION_CRITICA + 24.0)
		var pilar := StaticBody2D.new()
		pilar.position = pos_p
		var sprite := _crear_sprite_animado(TEX_PILAR_SHEET, 15, 10.0)
		sprite.scale = Vector2(0.85, 1.45)
		sprite.offset = Vector2(0, -145)
		sprite.modulate = Color(1.0, 0.72, 0.85, 1.0)
		pilar.add_child(sprite)
		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 48.0
		col.shape = shape
		pilar.add_child(col)
		contenedor_entidades.add_child(pilar)
		_pilares_cc.append(pilar)


func _congelar_enemigos_externos_cc() -> void:
	_enemigos_congelados_cc.clear()
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("limpiar_objetivo_marcado"):
		gestor.limpiar_objetivo_marcado()
	for n in contenedor_entidades.get_children():
		if not is_instance_valid(n) or not (n is Node2D):
			continue
		if n.is_in_group("enemigos"):
			var entry := {
				"nodo": n,
				"process_mode": n.process_mode,
				"layer": n.get("collision_layer") if "collision_layer" in n else 0,
				"mask": n.get("collision_mask") if "collision_mask" in n else 0,
				"alpha": (n as Node2D).modulate.a
			}
			_enemigos_congelados_cc.append(entry)
			n.remove_from_group("enemigos")
			if "collision_layer" in n:
				n.set("collision_layer", 0)
			if "collision_mask" in n:
				n.set("collision_mask", 0)
			n.process_mode = Node.PROCESS_MODE_DISABLED
			var tw := create_tween()
			tw.tween_property(n, "modulate:a", 0.0, 0.55)


func _descongelar_enemigos_externos_cc() -> void:
	for entry in _enemigos_congelados_cc:
		var n = entry.get("nodo", null)
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.process_mode = int(entry.get("process_mode", Node.PROCESS_MODE_INHERIT))
			if "collision_layer" in n:
				n.set("collision_layer", int(entry.get("layer", 4)))
			if "collision_mask" in n:
				n.set("collision_mask", int(entry.get("mask", 1)))
			n.add_to_group("enemigos")
			var tw := create_tween()
			tw.tween_property(n, "modulate:a", float(entry.get("alpha", 1.0)), 0.45)
	_enemigos_congelados_cc.clear()


func _spawnear_quiste_gigante_cc() -> void:
	_apariciones_quiste_gigante_cc += 1
	_nivel_aparicion_quiste_cc = _apariciones_quiste_gigante_cc
	# La primera llegada conserva los valores originales; cada llegada posterior aumenta vida, fuerza y volumen de la oleada.
	var escalones_dificultad: int = _nivel_aparicion_quiste_cc - 1
	var multiplicador_vida_quiste: float = 1.0 + 0.5 * float(escalones_dificultad)
	var multiplicador_estadisticas: float = 1.0 + 0.2 * float(escalones_dificultad)
	var cantidad_enemigos_lote: int = 3 + escalones_dificultad
	var intervalo_generacion: float = maxf(4.5, 7.5 - 0.5 * float(escalones_dificultad))
	var probabilidad_elite: float = maxf(minf(0.70, 0.12 * float(escalones_dificultad)), _obtener_probabilidad_elite_enemigo())
	var cantidad_elites_derrota: int = 5 + escalones_dificultad * 2
	var escalones_ondas: int = maxi(0, _nivel_aparicion_quiste_cc - 2)
	_intervalo_onda_quiste_cc = maxf(3.0, 12.0 - 3.0 * float(escalones_ondas))
	_dano_onda_quiste_cc = 18.0 + 8.0 * float(escalones_ondas)
	_dps_quemadura_onda_quiste_cc = 16.0 + 4.0 * float(escalones_ondas)

	var quiste := CharacterBody2D.new()
	quiste.set_script(SCRIPT_QUISTE_GIGANTE)
	quiste.position = _centro_cc
	quiste.set_meta("elite_probabilidad_evaluada_sup", true)

	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 74.0
	col.shape = sh
	quiste.add_child(col)

	var anim := _crear_sprite_animado(TEX_QUISTE_SHEET, 15, 12.0)
	anim.scale = Vector2(0.85, 0.85)
	anim.modulate = Color(1.0, 0.55, 0.72, 1.0)
	anim.pause()
	anim.frame = 0
	anim.sprite_frames.set_animation_loop("default", false)
	quiste.add_child(anim)

	var barra := ProgressBar.new()
	barra.set_script(SCRIPT_BARRA_VIDA_ENEMIGO)
	barra.name = "BarraVida"
	var vida_quiste: float = (2800.0 + tiempo_sobrevivido * 5.0) * multiplicador_vida_quiste
	barra.max_value = vida_quiste
	barra.value = vida_quiste
	barra.show_percentage = false
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.custom_minimum_size = Vector2(140, 12)
	barra.position = Vector2(-70, -110)
	quiste.add_child(barra)

	contenedor_entidades.add_child(quiste)
	_quiste_cc = quiste
	_enemigos_internos_cc.clear()

	var escenas_cc: Array[PackedScene] = [
		ESCENA_ENEMIGO_BASE,
		ESCENA_ENEMIGO_MEDIO,
		ESCENA_ENEMIGO_ESPICULO,
		ESCENA_ENEMIGO_FUERTE
	]
	quiste.call("configurar",
		vida_quiste,
		contenedor_entidades,
		escenas_cc,
		anim,
		barra,
		_centro_cc,
		RADIO_CONTENCION_CRITICA,
		_finalizar_contencion_critica_victoria,
		func(enem_generado: Node2D):
			if is_instance_valid(enem_generado):
				_enemigos_internos_cc.append(enem_generado)
				enem_generado.set_meta("multiplicador_estadisticas_quiste_cc", multiplicador_estadisticas)
	)
	quiste.call("configurar_progresion",
		cantidad_enemigos_lote,
		intervalo_generacion,
		probabilidad_elite,
		cantidad_elites_derrota,
		func(enemigo_elite: Node2D):
			_configurar_elite_quiste_cc(enemigo_elite)
	)


func _spawnear_jefe_contencion_critica(escena_jefe: PackedScene, tipo_jefe: int) -> void:
	if escena_jefe == null:
		return
	var jefe: Node2D = escena_jefe.instantiate()
	var ang: float = randf() * TAU
	jefe.position = _centro_cc + Vector2(cos(ang), sin(ang)) * 185.0
	jefe.set_meta("jefe_evento_contencion", true)
	jefe.set_meta("elite_probabilidad_evaluada_sup", true)
	var es_elite_jefe: bool = _registrar_aparicion_jefe(tipo_jefe)
	contenedor_entidades.add_child(jefe)
	if es_elite_jefe:
		var modificador_jefe: String = _aplicar_modificador_elite_supervivencia(jefe)
		_conectar_explosion_elite(jefe, modificador_jefe)
	_enemigos_internos_cc.append(jefe)


func _limpiar_estructura_contencion_critica() -> void:
	if is_instance_valid(_nodo_area_cc):
		_nodo_area_cc.queue_free()
	_nodo_area_cc = null
	if is_instance_valid(_nodo_niebla_cc):
		_nodo_niebla_cc.queue_free()
	_nodo_niebla_cc = null
	for p in _pilares_cc:
		if is_instance_valid(p):
			p.queue_free()
	_pilares_cc.clear()
	if _panel_reloj_cc != null:
		_panel_reloj_cc.visible = false
	if _lbl_conteo_cc != null:
		_lbl_conteo_cc.visible = false
	_quiste_cc = null


func _finalizar_contencion_critica_victoria() -> void:
	if _estado_cc != 3:
		return
	_estado_cc = 0
	_restaurar_musica_tras_quiste()
	var origen_recompensas: Vector2 = _centro_cc
	_soltar_recompensas_contencion_critica(origen_recompensas)
	for ei in _enemigos_internos_cc:
		if is_instance_valid(ei) and not ei.is_queued_for_deletion():
			# La limpieza al ganar no debe activar el modificador «Explosivo al morir».
			ei.set_meta("suprimir_explosion_quiste_cc", true)
			if ei.is_in_group("enemigos"):
				ei.remove_from_group("enemigos")
			var tw_e := create_tween()
			tw_e.tween_property(ei, "modulate:a", 0.0, 0.35)
			tw_e.tween_callback(ei.queue_free)
	_enemigos_internos_cc.clear()
	_limpiar_estructura_contencion_critica()
	_descongelar_enemigos_externos_cc()

	# Encolar 1 tarjeta común y 1 tarjeta de héroe (6 u 11) tras ver caer el botín.
	var tier_heroe: int = 6 if randf() < 0.5 else 11
	_cola_tarjetas_heroe.append(1)
	_cola_tarjetas_heroe.append(tier_heroe)
	get_tree().create_timer(1.05).timeout.connect(func():
		if is_inside_tree() and not panel_fin.visible and get_node_or_null("PantallaMejorasSupervivencia") == null:
			if not _cola_tarjetas_heroe.is_empty():
				_nivel_tarjeta_pendiente = _cola_tarjetas_heroe.pop_front()
				_mostrar_eleccion_tarjeta(true)
	)


func _restaurar_musica_tras_quiste() -> void:
	_musica_qui_activa = false
	var ruta_regreso: String = _ruta_musica_previa_quiste
	_ruta_musica_previa_quiste = ""
	if not ruta_regreso.is_empty():
		_cambiar_musica(ruta_regreso)


func _finalizar_contencion_critica_derrota() -> void:
	if _estado_cc != 3:
		return
	_estado_cc = 0
	_restaurar_musica_tras_quiste()
	if is_instance_valid(_quiste_cc) and _quiste_cc.has_method("escupir_oleada_elite_y_desaparecer"):
		_quiste_cc.call("escupir_oleada_elite_y_desaparecer", func(enem_elite: Node2D):
			if is_instance_valid(enem_elite):
				_configurar_elite_quiste_cc(enem_elite)
				enem_elite.tree_exited.connect(func():
					if is_inside_tree():
						_verificar_baja_lyra_supervivencia(enem_elite)
						enemigos_eliminados += 1
						for _c in range(randi_range(3, 5)):
							_soltar_celula_verde(enem_elite.position + Vector2(randf_range(-35.0, 35.0), randf_range(-35.0, 35.0)))
				)
		)
	_enemigos_internos_cc.clear()
	_limpiar_estructura_contencion_critica()
	_descongelar_enemigos_externos_cc()


func _configurar_elite_quiste_cc(enemigo_elite: Node2D) -> void:
	if not is_instance_valid(enemigo_elite):
		return
	# Reutiliza el modificador élite habitual y conecta su explosión al morir para élites aleatorias y de fracaso.
	var modificador_elite: String = _aplicar_modificador_elite_supervivencia(enemigo_elite)
	enemigo_elite.tree_exited.connect(func():
		if is_inside_tree() and modificador_elite == "Explosivo al morir" and not enemigo_elite.get_meta("suprimir_explosion_quiste_cc", false):
			var multiplicador_dano: float = float(enemigo_elite.get_meta("multiplicador_dano_escalado_sup", 1.0))
			_detonar_elite_explosivo(enemigo_elite.position, multiplicador_dano)
	)


func _soltar_recompensas_contencion_critica(origen: Vector2) -> void:
	# Orbes verdes (9)
	for _v in range(9):
		var c_v := Polygon2D.new()
		c_v.polygon = PackedVector2Array([Vector2(0, -10), Vector2(8, -3), Vector2(6, 8), Vector2(-6, 8), Vector2(-8, -3)])
		c_v.color = Color(0.25, 1.0, 0.35, 0.95)
		c_v.z_index = 5
		c_v.add_to_group("celulas_verdes")
		_lanzar_recompensa_parabola(c_v, origen, _destino_loot_cc(origen, 220.0))

	# Orbes morados (4)
	for _m in range(4):
		var c_m := Polygon2D.new()
		c_m.polygon = PackedVector2Array([Vector2(0, -10), Vector2(8, -3), Vector2(6, 8), Vector2(-6, 8), Vector2(-8, -3)])
		c_m.color = Color(0.75, 0.28, 1.0, 0.96)
		c_m.z_index = 5
		c_m.add_to_group("orbes_morados")
		_lanzar_recompensa_parabola(c_m, origen, _destino_loot_cc(origen, 210.0))

	# Monedas ATP del juego (5 monedas de 30 ATP)
	var tex_moneda: Texture2D = load("res://sprites/Items/Moneda/chispa_atp.png") as Texture2D
	for _a in range(5):
		var moneda := Node2D.new()
		moneda.z_index = 5
		moneda.add_to_group("monedas_atp_suelo")
		moneda.set_meta("valor_atp", 30)
		if tex_moneda != null:
			var sp_m := Sprite2D.new()
			sp_m.texture = tex_moneda
			sp_m.scale = Vector2(0.42, 0.42)
			moneda.add_child(sp_m)
		else:
			var lbl_m := Label.new()
			lbl_m.text = "🪙"
			lbl_m.add_theme_font_size_override("font_size", 24)
			lbl_m.position = Vector2(-12, -16)
			moneda.add_child(lbl_m)
		_lanzar_recompensa_parabola(moneda, origen, _destino_loot_cc(origen, 210.0))

	# Objeto raro aleatorio garantizado con alta probabilidad de ser legendario
	var roll_r := randf()
	var rareza_obj: Item.Rareza = Item.Rareza.LEGENDARIO if roll_r < 0.45 else (Item.Rareza.EPICO if roll_r < 0.75 else Item.Rareza.RARO)
	var item_drop: Item = FabricaDeDrops.crear_artefacto_aleatorio(rareza_obj)
	if item_drop != null:
		var nodo_item := Node2D.new()
		nodo_item.z_index = 6
		nodo_item.add_to_group("artefactos_suelo_cc")
		nodo_item.set_meta("item_drop", item_drop)
		var halo_i := Polygon2D.new()
		var pts_i := PackedVector2Array()
		for idx_p in range(16):
			var ang_p := (float(idx_p) / 16.0) * TAU
			pts_i.append(Vector2(cos(ang_p), sin(ang_p)) * 26.0)
		halo_i.polygon = pts_i
		var col_r: Color = item_drop.obtener_color_rareza()
		halo_i.color = Color(col_r.r, col_r.g, col_r.b, 0.38)
		nodo_item.add_child(halo_i)
		if item_drop.icono != null:
			var sp_i := Sprite2D.new()
			sp_i.texture = item_drop.icono
			var max_dim: float = maxf(float(item_drop.icono.get_width()), float(item_drop.icono.get_height()))
			var esc_i: float = 42.0 / maxf(1.0, max_dim)
			sp_i.scale = Vector2(esc_i, esc_i)
			nodo_item.add_child(sp_i)
		_lanzar_recompensa_parabola(nodo_item, origen, _destino_loot_cc(origen, 175.0))

	# Objeto de revivir un héroe
	var nodo_rev := Node2D.new()
	nodo_rev.z_index = 5
	nodo_rev.add_to_group("items_revivir_peligro")
	var halo_r := Polygon2D.new()
	var pts_r := PackedVector2Array()
	for i_r in range(16):
		var a_r := (float(i_r) / 16.0) * TAU
		pts_r.append(Vector2(cos(a_r), sin(a_r)) * 28.0)
	halo_r.polygon = pts_r
	halo_r.color = Color(0.25, 1.0, 0.55, 0.30)
	nodo_rev.add_child(halo_r)
	var lbl_r := Label.new()
	lbl_r.text = "⚕️"
	lbl_r.add_theme_font_size_override("font_size", 32)
	lbl_r.position = Vector2(-18, -22)
	nodo_rev.add_child(lbl_r)
	_lanzar_recompensa_parabola(nodo_rev, origen, _destino_loot_cc(origen, 165.0))


func _destino_loot_cc(origen: Vector2, radio_max: float) -> Vector2:
	var ang: float = randf() * TAU
	var dist: float = randf_range(65.0, radio_max)
	return origen + Vector2(cos(ang), sin(ang)) * dist


func _lanzar_recompensa_parabola(nodo: Node2D, origen: Vector2, destino: Vector2) -> void:
	nodo.position = origen + Vector2(0.0, -28.0)
	nodo.set_meta("en_vuelo", true)
	contenedor_entidades.add_child(nodo)
	var pico: Vector2 = origen.lerp(destino, 0.5) + Vector2(0.0, -85.0)
	var tw := nodo.create_tween()
	tw.tween_property(nodo, "position", pico, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(nodo, "position", destino, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if is_instance_valid(nodo):
			nodo.set_meta("en_vuelo", false)
	)


func _mostrar_texto_flotante_cc(pos: Vector2, texto: String, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = texto
	lbl.position = pos + Vector2(-90.0, -40.0)
	lbl.size = Vector2(180.0, 28.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.z_index = 60
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	lbl.add_theme_constant_override("outline_size", 4)
	contenedor_entidades.add_child(lbl)
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 42.0, 1.1)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.1)
	tw.chain().tween_callback(lbl.queue_free)

func _aplicar_quemadura_a_enemigo(enemigo: Node2D, dps_custom: float = 16.0) -> void:
	if not is_instance_valid(enemigo):
		return
	var existente: Node = enemigo.get_node_or_null("EfectoQuemaduraEnemigo")
	if existente != null:
		existente.set_meta("tiempo_restante", 5.0)
		if dps_custom > float(existente.get_meta("dano_seg", 16.0)):
			existente.set_meta("dano_seg", dps_custom)
		return
	var q := Node.new()
	q.name = "EfectoQuemaduraEnemigo"
	q.set_meta("tiempo_restante", 5.0)
	q.set_meta("dano_seg", dps_custom)
	q.set_script(SCRIPT_QUEMADURA_ENEMIGO)
	enemigo.add_child(q)

func _actualizar_hud() -> void:
	var mins := int(tiempo_sobrevivido) / 60
	var segs := int(tiempo_sobrevivido) % 60
	lbl_tiempo.text = "⏱ %02d:%02d" % [mins, segs]
	var pct := obtener_porcentaje_explorado()
	if not _hito_50_alcanzado and pct >= 50.0:
		_hito_50_alcanzado = true
	if not _hito_100_alcanzado and pct >= 100.0:
		_hito_100_alcanzado = true
		_activar_hito_100_exploracion()
	lbl_explorado.text = "🗺 %d%%" % int(pct)
	var puntos := int(tiempo_sobrevivido * 10.0) + (enemigos_eliminados * 25) + int(pct * 50.0) + (pois_completados * 200)
	lbl_puntos.text = "★ %d pts" % puntos
	lbl_revivir.text = "✚ %d/3" % _revivir_restantes
	barra_celulas.value = celulas_verdes
	_actualizar_ui_conjunta()

func _obtener_participantes_conjunta() -> Array[int]:
	var participantes: Array[int] = []
	for i in range(3):
		if i < heroes_supervivencia.size() and is_instance_valid(heroes_supervivencia[i]) and _cargas_conjuntas[i] >= 100.0:
			var h := heroes_supervivencia[i]
			if not ("vida_actual" in h and float(h.get("vida_actual")) <= 0.0):
				participantes.append(i)
	return participantes

func _actualizar_ui_conjunta() -> void:
	if interfaz_supervivencia != null and interfaz_supervivencia.has_method("actualizar_barras_conjuntas"):
		interfaz_supervivencia.actualizar_barras_conjuntas(_cargas_conjuntas)
	if barra_conjunta_0 != null:
		barra_conjunta_0.value = _cargas_conjuntas[0]
	if barra_conjunta_1 != null:
		barra_conjunta_1.value = _cargas_conjuntas[1]
	if barra_conjunta_2 != null:
		barra_conjunta_2.value = _cargas_conjuntas[2]
	var participantes := _obtener_participantes_conjunta()
	var lista: bool = (not participantes.is_empty()) and _cooldown_conjunta <= 0.0 and not _conjunta_en_curso
	var es_movil_hud: bool = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	if _cooldown_conjunta > 0.0:
		btn_conjunta.text = ("%ds" % int(ceilf(_cooldown_conjunta))) if es_movil_hud else ("R (%ds)" % int(ceilf(_cooldown_conjunta)))
	else:
		btn_conjunta.text = "" if es_movil_hud else "R"
	btn_conjunta.disabled = not lista
	btn_conjunta.modulate = Color(1.2, 1.35, 1.5, 1.0) if lista else Color(0.65, 0.7, 0.8, 0.75)

func _activar_habilidad_conjunta() -> void:
	if _conjunta_en_curso or _cooldown_conjunta > 0.0:
		return
	var participantes := _obtener_participantes_conjunta()
	if participantes.is_empty():
		return
	if _poderes == null or not _poderes.has_method("ejecutar_habilidad_conjunta"):
		return
	_conjunta_en_curso = true
	var dano_frenesi: float = 0.0
	for idx_p in participantes:
		_cargas_conjuntas[idx_p] = 0.0
		var raw_hp = heroes_supervivencia[idx_p] if idx_p < heroes_supervivencia.size() else null
		if is_instance_valid(raw_hp) and not raw_hp.is_queued_for_deletion() and "poder_ataque" in raw_hp:
			var poder_actual: float = float(raw_hp.get("poder_ataque"))
			var poder_base: float = poder_actual
			if "poder_ataque_base" in raw_hp:
				poder_base = float(raw_hp.get("poder_ataque_base"))
			poder_base = float(raw_hp.get_meta("poder_ataque_base_frenesi_sup", poder_base))
			var bono_ataque: float = maxf(0.0, poder_actual - poder_base)
			var poder_base_aplicado: float = minf(poder_actual, poder_base)
			# Frenesí conserva el ataque inicial y solo incorpora el 30% del daño positivo acumulado o temporal.
			dano_frenesi += maxf(10.0, poder_base_aplicado + bono_ataque * PORCENTAJE_BONO_DANO_FRENESI_SUP) * 9.0
		else:
			dano_frenesi += 135.0
	_cooldown_conjunta = 40.0 * _mult_cooldown_frenesi_sup
	_actualizar_ui_conjunta()
	_poderes.call("ejecutar_habilidad_conjunta", participantes, camara.position, func():
		_conjunta_en_curso = false
	, dano_frenesi)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reiniciar_estado_arrastre_camara()

func _reiniciar_estado_arrastre_camara() -> void:
	_arrastrando_camara = false
	_touch_arrastre_id = -1
	_touch_fue_arrastre = false
	_drag_camara_pendiente = Vector2.ZERO
	_velocidad_inercia_camara = Vector2.ZERO

func _limpiar_touch_si_huerfano(idx_soltado: int) -> void:
	if _touch_arrastre_id == idx_soltado:
		_touch_arrastre_id = -1
		_touch_fue_arrastre = false
		_drag_camara_pendiente = Vector2.ZERO

func _procesar_drag_touch_camara(sd: InputEventScreenDrag) -> void:
	var delta_pos: Vector2 = sd.position - _ultimo_pos_touch
	_ultimo_pos_touch = sd.position
	if not _touch_fue_arrastre:
		if sd.position.distance_to(_touch_inicio_pos) <= UMBRAL_ARRASTRE_CAMARA_PX:
			return
		_touch_fue_arrastre = true
		_siguiendo_escuadron_camara = false
		_velocidad_inercia_camara = Vector2.ZERO
	_siguiendo_escuadron_camara = false
	_drag_camara_pendiente -= delta_pos / camara.zoom
	_ultimo_drag_camara_msec = Time.get_ticks_msec()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed and st.index == _touch_arrastre_id:
			# Si el dedo se suelta sobre un botón o panel de UI, _unhandled_input no lo verá; limpiar al final del frame.
			call_deferred("_limpiar_touch_si_huerfano", st.index)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _touch_arrastre_id != -1 and sd.index == _touch_arrastre_id and not get_tree().paused:
			_procesar_drag_touch_camara(sd)
			if _touch_fue_arrastre:
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and not mb.pressed and _arrastrando_camara:
			_arrastrando_camara = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_1:
			_seleccionar_heroe_indice(0)
		elif ke.keycode == KEY_2:
			_seleccionar_heroe_indice(1)
		elif ke.keycode == KEY_3:
			_seleccionar_heroe_indice(2)
		elif ke.keycode == KEY_4:
			_seleccionar_todos()
		elif ke.keycode == KEY_R:
			_activar_habilidad_conjunta()
		elif ke.keycode == KEY_Q:
			_activar_habilidad_heroe(0, false)
		elif ke.keycode == KEY_A:
			_activar_habilidad_heroe(0, true)
		elif ke.keycode == KEY_W:
			_activar_habilidad_heroe(1, false)
		elif ke.keycode == KEY_S:
			_activar_habilidad_heroe(1, true)
		elif ke.keycode == KEY_E:
			_activar_habilidad_heroe(2, false)
		elif ke.keycode == KEY_D:
			_activar_habilidad_heroe(2, true)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# -1 corresponde a eventos emulados desde pantalla táctil (InputEvent.DEVICE_ID_EMULATION).
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.device != -1:
			_arrastrando_camara = mb.pressed
			_ultimo_pos_raton = mb.position
			if mb.pressed:
				_siguiendo_escuadron_camara = false
				_drag_camara_pendiente = Vector2.ZERO
				_velocidad_inercia_camara = Vector2.ZERO
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and mb.device != -1:
			_ordenar_movimiento_escuadron(get_global_mouse_position())
	elif event is InputEventMouseMotion and _arrastrando_camara:
		var mm := event as InputEventMouseMotion
		if mm.device != -1:
			_siguiendo_escuadron_camara = false
			var delta_pos := mm.position - _ultimo_pos_raton
			_ultimo_pos_raton = mm.position
			_drag_camara_pendiente -= delta_pos / camara.zoom
			_ultimo_drag_camara_msec = Time.get_ticks_msec()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _touch_arrastre_id == -1 or _touch_arrastre_id == st.index:
				_touch_arrastre_id = st.index
				_touch_inicio_pos = st.position
				_touch_inicio_msec = Time.get_ticks_msec()
				_ultimo_pos_touch = st.position
				_touch_fue_arrastre = false
				_drag_camara_pendiente = Vector2.ZERO
				_velocidad_inercia_camara = Vector2.ZERO
		elif st.index == _touch_arrastre_id:
			var fue_arrastre := _touch_fue_arrastre
			var duracion_tap_msec := Time.get_ticks_msec() - _touch_inicio_msec
			_touch_arrastre_id = -1
			_touch_fue_arrastre = false
			if not fue_arrastre and st.device != -1 and duracion_tap_msec <= TIEMPO_MAX_TAP_MOVIMIENTO_MSEC:
				var mundo_pos := get_canvas_transform().affine_inverse() * st.position
				_ordenar_movimiento_escuadron(mundo_pos)

func _actualizar_camara_libre(delta: float) -> void:
	if camara == null:
		return
	var en_arrastre_activo: bool = _arrastrando_camara or _touch_fue_arrastre
	if en_arrastre_activo:
		if _drag_camara_pendiente != Vector2.ZERO:
			var pos_antes: Vector2 = camara.position
			camara.position += _drag_camara_pendiente
			_limitar_camara()
			var desplazamiento_real: Vector2 = camara.position - pos_antes
			_drag_camara_pendiente = Vector2.ZERO
			if delta > 0.0005:
				var vel_inst: Vector2 = (desplazamiento_real / delta).limit_length(VELOCIDAD_MAX_INERCIA_CAMARA)
				_velocidad_inercia_camara = _velocidad_inercia_camara.lerp(vel_inst, 0.55)
		elif (Time.get_ticks_msec() - _ultimo_drag_camara_msec) > 85:
			_velocidad_inercia_camara = _velocidad_inercia_camara.lerp(Vector2.ZERO, clampf(delta * 18.0, 0.0, 1.0))
	elif _velocidad_inercia_camara.length_squared() > 9.0:
		if _siguiendo_escuadron_camara:
			_velocidad_inercia_camara = Vector2.ZERO
			return
		var pos_prev: Vector2 = camara.position
		camara.position += _velocidad_inercia_camara * delta
		_limitar_camara()
		if absf(camara.position.x - pos_prev.x) < 0.01 and absf(_velocidad_inercia_camara.x) > 1.0:
			_velocidad_inercia_camara.x = 0.0
		if absf(camara.position.y - pos_prev.y) < 0.01 and absf(_velocidad_inercia_camara.y) > 1.0:
			_velocidad_inercia_camara.y = 0.0
		_velocidad_inercia_camara *= exp(-AMORTIGUACION_INERCIA_CAMARA * delta)
	else:
		_velocidad_inercia_camara = Vector2.ZERO

func _actualizar_camara_seguimiento_escuadron(delta: float) -> void:
	if not _siguiendo_escuadron_camara or _arrastrando_camara or _touch_fue_arrastre or _touch_arrastre_id != -1:
		return
	var suma_pos := Vector2.ZERO
	var vivos: int = 0
	var alguno_caminando: bool = false
	for h in _heroes_seguidos_camara:
		if not is_instance_valid(h) or h.is_queued_for_deletion():
			continue
		if "vida_actual" in h and float(h.get("vida_actual")) <= 0.0:
			continue
		suma_pos += h.position
		vivos += 1
		if "esta_moviendose" in h and bool(h.get("esta_moviendose")):
			alguno_caminando = true
	if vivos == 0 or not alguno_caminando:
		_siguiendo_escuadron_camara = false
		return
	var centro_escuadron: Vector2 = suma_pos / float(vivos)
	camara.position = camara.position.lerp(centro_escuadron, clampf(delta * 6.0, 0.0, 1.0))
	_limitar_camara()

func _limitar_camara() -> void:
	var vista := get_viewport_rect().size
	if vista.x <= 0.0 or vista.y <= 0.0:
		vista = Vector2(PANTALLA_ANCHO, PANTALLA_ALTO)
	var mitad_vista := (vista * 0.5) / camara.zoom
	var min_x := float(camara.limit_left) + mitad_vista.x
	var max_x := float(camara.limit_right) - mitad_vista.x
	var min_y := float(camara.limit_top) + mitad_vista.y
	var max_y := float(camara.limit_bottom) - mitad_vista.y
	camara.position.x = clampf(camara.position.x, min_x, maxf(min_x, max_x))
	camara.position.y = clampf(camara.position.y, min_y, maxf(min_y, max_y))

func _crear_botones_prueba() -> void:
	var hud := get_node_or_null("HUDSupervivencia")
	if hud == null:
		return
	var caja := VBoxContainer.new()
	caja.name = "ContenedorBotonesPrueba"
	caja.position = Vector2(16, 74)
	caja.add_theme_constant_override("separation", 4)
	hud.add_child(caja)

	var btn_tiempo := Button.new()
	btn_tiempo.name = "BtnPruebaTiempoJefe"
	btn_tiempo.text = "[T] +Tiempo / Jefe"
	btn_tiempo.focus_mode = Control.FOCUS_NONE
	btn_tiempo.pressed.connect(_prueba_adelantar_tiempo_jefe)
	caja.add_child(btn_tiempo)

	var btn_dano := Button.new()
	btn_dano.name = "BtnPruebaDanarTodos"
	btn_dano.text = "[K] Daño Todos"
	btn_dano.focus_mode = Control.FOCUS_NONE
	btn_dano.pressed.connect(_prueba_danar_todos_enemigos)
	caja.add_child(btn_dano)

func _prueba_adelantar_tiempo_jefe() -> void:
	tiempo_sobrevivido += 120.0
	_timer_jefe = 0.0
	_actualizar_jefe(0.01)
	_actualizar_hud()

func _prueba_danar_todos_enemigos() -> void:
	var _arbol_grp_4195_4 := get_tree()
	var _nodos_grp_4195_4: Array[Node] = []
	if _arbol_grp_4195_4 != null:
		_nodos_grp_4195_4 = _arbol_grp_4195_4.get_nodes_in_group("enemigos")
	for n in _nodos_grp_4195_4:
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			continue
		if "vida_actual" in n and float(n.get("vida_actual")) <= 0.0:
			continue
		if n.has_method("recibir_dano"):
			n.recibir_dano(400.0, null)

func _ordenar_movimiento_escuadron(destino: Vector2) -> void:
	var validos: Array[CharacterBody2D] = []
	for raw_sel in heroes_seleccionados:
		if not is_instance_valid(raw_sel) or raw_sel.is_queued_for_deletion():
			continue
		if "vida_actual" in raw_sel and float(raw_sel.get("vida_actual")) <= 0.0:
			continue
		validos.append(raw_sel as CharacterBody2D)
	heroes_seleccionados = validos
	if heroes_seleccionados.is_empty():
		_seleccion_es_multiple = false
		return
	set_meta("bloqueo_marcado_frame", Engine.get_process_frames())
	var min_lim := Vector2(MARGEN_JUGABLE + 20.0, MARGEN_JUGABLE + 38.0)
	var max_lim := Vector2(MAPA_ANCHO - MARGEN_JUGABLE - 20.0, MAPA_ALTO - MARGEN_JUGABLE - 20.0)
	var destino_acotado: Vector2 = destino.clamp(min_lim, max_lim)
	var alguno_ordenado: bool = false
	if heroes_seleccionados.size() == 1:
		var h := heroes_seleccionados[0]
		if h.has_method("ordenar_movimiento_a"):
			h.ordenar_movimiento_a(destino_acotado)
			if "esta_moviendose" in h and bool(h.get("esta_moviendose")):
				alguno_ordenado = true
	else:
		var formacion := [Vector2(0, -45), Vector2(-50, 35), Vector2(50, 35)]
		for i in range(heroes_seleccionados.size()):
			var h := heroes_seleccionados[i]
			if h.has_method("ordenar_movimiento_a"):
				var pos_h: Vector2 = (destino_acotado + formacion[i % formacion.size()]).clamp(min_lim, max_lim)
				h.ordenar_movimiento_a(pos_h)
				if "esta_moviendose" in h and bool(h.get("esta_moviendose")):
					alguno_ordenado = true
	var permitir_seguimiento: bool = GestorGlobal != null and "camara_seguimiento_multiple" in GestorGlobal and bool(GestorGlobal.camara_seguimiento_multiple)
	if _seleccion_es_multiple and alguno_ordenado and permitir_seguimiento:
		_heroes_seguidos_camara = validos.duplicate()
		_siguiendo_escuadron_camara = true
	else:
		_siguiendo_escuadron_camara = false
	var seleccion_constante: bool = GestorGlobal != null and "seleccion_constante_supervivencia" in GestorGlobal and bool(GestorGlobal.seleccion_constante_supervivencia)
	if not seleccion_constante:
		# Deseleccionar automáticamente tras ordenar el movimiento (igual que en Modo Historia)
		_deseleccionar_todos_heroes()
