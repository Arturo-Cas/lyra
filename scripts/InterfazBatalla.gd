# ==============================================================================
# SCRIPT DE LA INTERFAZ DE BATALLA: InterfazBatalla.gd
# ==============================================================================
# Este script controla el HUD y la interfaz gráfica de usuario en pantalla durante el combate.
# Hereda de CanvasLayer, dibujándose en una capa visual inmune a la cámara del juego.
# ==============================================================================
extends CanvasLayer

const ScrollTactil = preload("res://scripts/ScrollTactil.gd")

# --- DEFINICIÓN DE SEÑALES ---
# Qué hace: Comunica eventos de selección de personaje y órdenes directas de habilidades.
# Para qué sirve: Desacoplar la interfaz gráfica de la lógica interna de combate y nivel.
# Cómo funciona: Se emiten pasando la referencia o identificador inmutable del héroe o su ranura fija.
signal heroe_seleccionado_por_interfaz(indice_ranura: int)
signal habilidad_heroe_solicitada(indice_ranura: int)
signal segunda_habilidad_heroe_solicitada(indice_ranura: int)
signal activar_habilidad_solicitada()
signal frenesi_celular_solicitado()

# --- REFERENCIAS A NODOS HIJOS MEDIANTE @onready ---
# Qué hace: Obtiene accesos directos a los componentes de cada héroe en la esquina superior derecha.
# Para qué sirve: Cada fila contiene los iconos de habilidad apilados a la IZQUIERDA (arriba principal, abajo secundaria)
#                 y el retrato ampliado a la DERECHA con su barra de salud.

# Fila del Héroe 1 (Ranura 0 fija - Lyra):
@onready var fila_heroe_1: HBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1
@onready var columna_hab_1: VBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaHabilidades1
@onready var panel_hab1_1: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaHabilidades1/PanelHabilidad1_1
@onready var boton_hab1_1: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaHabilidades1/PanelHabilidad1_1/BotonHabilidad1_1
@onready var sombreado_hab1_1: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaHabilidades1/PanelHabilidad1_1/SombreadoCooldown1_1
@onready var barra_hab1_1: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaHabilidades1/PanelHabilidad1_1/BarraCooldown1_1
@onready var etiqueta_hab1_1: Label = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaHabilidades1/PanelHabilidad1_1/EtiquetaCooldown1_1

@onready var panel_hab1_2: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaHabilidades1/PanelHabilidad1_2
@onready var boton_hab1_2: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaHabilidades1/PanelHabilidad1_2/BotonHabilidad1_2
@onready var sombreado_hab1_2: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaHabilidades1/PanelHabilidad1_2/SombreadoCooldown1_2
@onready var barra_hab1_2: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaHabilidades1/PanelHabilidad1_2/BarraCooldown1_2
@onready var etiqueta_hab1_2: Label = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaHabilidades1/PanelHabilidad1_2/EtiquetaCooldown1_2

@onready var columna_avatar_1: VBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaAvatar1
@onready var panel_retrato_1: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaAvatar1/PanelRetrato1
@onready var boton_heroe_1: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaAvatar1/PanelRetrato1/BotonHeroe1
@onready var marco_resalte_1: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaAvatar1/PanelRetrato1/MarcoResalte1
@onready var barra_vida_avatar_1: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaAvatar1/BarraVidaAvatar1

# Fila del Héroe 2 (Ranura 1 fija - Phagos):
@onready var fila_heroe_2: HBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2
@onready var columna_hab_2: VBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2
@onready var panel_hab2_1: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2/PanelHabilidad2_1
@onready var boton_hab2_1: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2/PanelHabilidad2_1/BotonHabilidad2_1
@onready var sombreado_hab2_1: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2/PanelHabilidad2_1/SombreadoCooldown2_1
@onready var barra_hab2_1: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2/PanelHabilidad2_1/BarraCooldown2_1
@onready var etiqueta_hab2_1: Label = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2/PanelHabilidad2_1/EtiquetaCooldown2_1

@onready var panel_hab2_2: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2/PanelHabilidad2_2
@onready var boton_hab2_2: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2/PanelHabilidad2_2/BotonHabilidad2_2
@onready var sombreado_hab2_2: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2/PanelHabilidad2_2/SombreadoCooldown2_2
@onready var barra_hab2_2: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2/PanelHabilidad2_2/BarraCooldown2_2
@onready var etiqueta_hab2_2: Label = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2/PanelHabilidad2_2/EtiquetaCooldown2_2

@onready var columna_avatar_2: VBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaAvatar2
@onready var panel_retrato_2: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaAvatar2/PanelRetrato2
@onready var boton_heroe_2: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaAvatar2/PanelRetrato2/BotonHeroe2
@onready var marco_resalte_2: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaAvatar2/PanelRetrato2/MarcoResalte2
@onready var barra_vida_avatar_2: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaAvatar2/BarraVidaAvatar2

# Fila del Héroe 3 (Ranura 2 fija - Aura):
@onready var fila_heroe_3: HBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3
@onready var columna_hab_3: VBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaHabilidades3
@onready var panel_hab3_1: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaHabilidades3/PanelHabilidad3_1
@onready var boton_hab3_1: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaHabilidades3/PanelHabilidad3_1/BotonHabilidad3_1
@onready var sombreado_hab3_1: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaHabilidades3/PanelHabilidad3_1/SombreadoCooldown3_1
@onready var barra_hab3_1: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaHabilidades3/PanelHabilidad3_1/BarraCooldown3_1
@onready var etiqueta_hab3_1: Label = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaHabilidades3/PanelHabilidad3_1/EtiquetaCooldown3_1

@onready var panel_hab3_2: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaHabilidades3/PanelHabilidad3_2
@onready var boton_hab3_2: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaHabilidades3/PanelHabilidad3_2/BotonHabilidad3_2
@onready var sombreado_hab3_2: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaHabilidades3/PanelHabilidad3_2/SombreadoCooldown3_2
@onready var barra_hab3_2: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaHabilidades3/PanelHabilidad3_2/BarraCooldown3_2
@onready var etiqueta_hab3_2: Label = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaHabilidades3/PanelHabilidad3_2/EtiquetaCooldown3_2

@onready var columna_avatar_3: VBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaAvatar3
@onready var panel_retrato_3: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaAvatar3/PanelRetrato3
@onready var boton_heroe_3: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaAvatar3/PanelRetrato3/BotonHeroe3
@onready var marco_resalte_3: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaAvatar3/PanelRetrato3/MarcoResalte3
@onready var barra_vida_avatar_3: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaAvatar3/BarraVidaAvatar3

# Propiedades de compatibilidad para evitar llamadas rotas:
var panel_habilidad_1: PanelContainer:
	get:
		return panel_hab1_1
var boton_habilidad_1: Button:
	get:
		return boton_hab1_1
var sombreado_cooldown_1: Panel:
	get:
		return sombreado_hab1_1
var barra_cooldown_1: ProgressBar:
	get:
		return barra_hab1_1
var etiqueta_cooldown_1: Label:
	get:
		return etiqueta_hab1_1

var panel_habilidad_2: PanelContainer:
	get:
		return panel_hab2_1
var boton_habilidad_2: Button:
	get:
		return boton_hab2_1
var sombreado_cooldown_2: Panel:
	get:
		return sombreado_hab2_1
var barra_cooldown_2: ProgressBar:
	get:
		return barra_hab2_1
var etiqueta_cooldown_2: Label:
	get:
		return etiqueta_hab2_1

var panel_habilidad_3: PanelContainer:
	get:
		return panel_hab3_1
var boton_habilidad_3: Button:
	get:
		return boton_hab3_1
var sombreado_cooldown_3: Panel:
	get:
		return sombreado_hab3_1
var barra_cooldown_3: ProgressBar:
	get:
		return barra_hab3_1
var etiqueta_cooldown_3: Label:
	get:
		return etiqueta_hab3_1

# --- MENÚ DE PAUSA Y CONTROL ---
@onready var boton_pausa: Button = $ControlRaiz/MargenSuperiorIzquierdo/HBoxSuperiorIzquierdo/BotonPausa
@onready var icono_moneda_hud: TextureRect = %IconoMonedaHUD
@onready var etiqueta_moneda_hud: Label = %EtiquetaMonedaHUD
@onready var menu_pausa: ColorRect = $MenuPausa
@onready var etiqueta_nivel_pausa: Label = $MenuPausa/PanelCentral/MargenPanel/ContenedorVertical/EtiquetaNivelPausa
@onready var boton_reanudar: Button = $MenuPausa/PanelCentral/MargenPanel/ContenedorVertical/BotonReanudar
@onready var boton_reiniciar: Button = $MenuPausa/PanelCentral/MargenPanel/ContenedorVertical/BotonReiniciar
@onready var boton_salir_menu: Button = $MenuPausa/PanelCentral/MargenPanel/ContenedorVertical/BotonSalir
var _indicador_notificacion_pausa: Panel = null
var _tween_pulso_pausa: Tween = null
var _etiqueta_aviso_inventario_pausa: Label = null

# --- SECUENCIA DE VICTORIA ---
@onready var contenedor_victoria: Control = $CapaVictoria/ContenedorVictoria
@onready var banner_victoria: TextureRect = $CapaVictoria/ContenedorVictoria/BannerVictoria
@onready var etiqueta_victoria: Label = $CapaVictoria/ContenedorVictoria/EtiquetaVictoria
@onready var fundido_negro: ColorRect = $CapaVictoria/ContenedorVictoria/FundidoNegro
@onready var panel_recompensas: PanelContainer = $CapaVictoria/ContenedorVictoria/PanelRecompensas
@onready var contenedor_items_victoria: HBoxContainer = $CapaVictoria/ContenedorVictoria/PanelRecompensas/MargenRecompensas/VBoxRecompensas/ContenedorItems
@onready var icono_xp_victoria: TextureRect = $CapaVictoria/ContenedorVictoria/PanelRecompensas/MargenRecompensas/VBoxRecompensas/HBoxRecursos/HBoxXP/IconoXP
@onready var etiqueta_xp_victoria: Label = $CapaVictoria/ContenedorVictoria/PanelRecompensas/MargenRecompensas/VBoxRecompensas/HBoxRecursos/HBoxXP/EtiquetaXP
@onready var icono_moneda_victoria: TextureRect = $CapaVictoria/ContenedorVictoria/PanelRecompensas/MargenRecompensas/VBoxRecompensas/HBoxRecursos/HBoxMonedas/IconoMonedaVictoria
@onready var etiqueta_monedas_victoria: Label = $CapaVictoria/ContenedorVictoria/PanelRecompensas/MargenRecompensas/VBoxRecompensas/HBoxRecursos/HBoxMonedas/EtiquetaMonedasVictoria
@onready var boton_continuar_victoria: Button = $CapaVictoria/ContenedorVictoria/BotonContinuar
var _callback_transicion_nivel: Callable = Callable()

# --- SECUENCIA DE DERROTA ---
@onready var capa_derrota: CanvasLayer = $CapaDerrota
@onready var contenedor_derrota: Control = $CapaDerrota/ContenedorDerrota
@onready var fundido_negro_derrota: ColorRect = $CapaDerrota/ContenedorDerrota/FundidoNegro
@onready var banner_derrota: TextureRect = $CapaDerrota/ContenedorDerrota/BannerDerrota
@onready var panel_derrota: PanelContainer = $CapaDerrota/ContenedorDerrota/PanelDerrota
@onready var boton_reiniciar_derrota: Button = $CapaDerrota/ContenedorDerrota/PanelDerrota/MargenDerrota/VBoxBotonesDerrota/BotonReiniciarDerrota
@onready var boton_salir_derrota: Button = $CapaDerrota/ContenedorDerrota/PanelDerrota/MargenDerrota/VBoxBotonesDerrota/BotonSalirDerrota

# Control de bloqueo de acciones al terminar partida:
var victoria_activa: bool = false
var derrota_activa: bool = false

# --- ARREGLOS DE NODOS AGRUPADOS POR RANURA FIJA (0, 1, 2) ---
var lista_filas: Array[HBoxContainer] = []
var lista_botones_heroes: Array[Button] = []
var lista_marcos: Array[Panel] = []
var lista_barras_vida_avatar: Array[ProgressBar] = []
var _barras_fantasma_avatar: Array[ProgressBar] = [null, null, null]
var _tweens_fantasma_avatar: Array[Tween] = [null, null, null]
var _vida_anterior_avatar: Array[float] = [-1.0, -1.0, -1.0]
var _estilos_fill_avatar: Array[StyleBoxFlat] = [null, null, null]
var _tweens_pulso_avatar: Array[Tween] = [null, null, null]
var _pulso_activo_avatar: Array[bool] = [false, false, false]
var _armadura_avatar: Array[ColorRect] = [null, null, null]
var _blindado_avatar: Array[bool] = [false, false, false]

# Listas Habilidad 1 (Principal - Arriba):
var lista_botones_hab_1: Array[Button] = []
var lista_sombreados_hab_1: Array[Panel] = []
var lista_barras_hab_1: Array[ProgressBar] = []
var lista_etiquetas_hab_1: Array[Label] = []

# Listas Habilidad 2 (Secundaria - Abajo):
var lista_botones_hab_2: Array[Button] = []
var lista_sombreados_hab_2: Array[Panel] = []
var lista_barras_hab_2: Array[ProgressBar] = []
var lista_etiquetas_hab_2: Array[Label] = []

# Referencias para compatibilidad histórica:
var lista_botones_habilidad: Array[Button] = []
var lista_sombreados: Array[Panel] = []
var lista_barras: Array[ProgressBar] = []
var lista_etiquetas: Array[Label] = []
var _anillos_evolucion: Array[Control] = []
var _brillos_evolucion_hab2: Array[Control] = []

# --- TEXTURAS PRECARGADAS DE AVATARES Y HABILIDADES ---
var TEXTURA_AVATAR_LYRA: Texture2D = _crear_avatar_pecho("res://sprites/remake/lyra/idle/lyra_dl_0.png")
var TEXTURA_AVATAR_PHAGOS: Texture2D = _crear_avatar_pecho("res://sprites/remake/tank/idle/tank_idle_run_0.png")
var TEXTURA_AVATAR_AURA: Texture2D = _crear_avatar_pecho("res://sprites/remake/support/idle/idle_0000.png")

static func _crear_avatar_pecho(ruta: String) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = load(ruta) as Texture2D
	atlas.region = Rect2(440.0, 110.0, 400.0, 320.0)
	return atlas

const TEXTURA_HAB_DESATADA = preload("res://sprites/UI/Habilidades/icono_desatada.png")
const TEXTURA_HAB_RAFAGA = preload("res://sprites/UI/Habilidades/icono_rafaga.png")
const TEXTURA_HAB_ESCUDO = preload("res://sprites/UI/Habilidades/icono_escudo.png")
const TEXTURA_HAB_PROVOCAR = preload("res://sprites/UI/Habilidades/icono_provocar.png")
const TEXTURA_HAB_CURACION = preload("res://sprites/UI/Habilidades/icono_curacion.png")
const TEXTURA_HAB_EXPANSION = preload("res://sprites/UI/Habilidades/icono_expansion.png")
const TEXTURA_HAB_RESONANCIA = preload("res://sprites/UI/Habilidades/icono_resonancia_escudo.png")
const RUTA_ICONO_FRENESI: String = "res://sprites/UI/Habilidades/icono_frenesi_celular.png"

var _barras_frenesi_avatares: Array[ProgressBar] = []
var _contenedor_frenesi: VBoxContainer = null
var _boton_frenesi: Button = null
var _barras_frenesi_totales: Array[ProgressBar] = []

# --- VINCULACIÓN FIJA E INMUTABLE POR RANURA / IDENTIDAD ---
# Qué hace: Mantiene referencias directas por ranura fija (tamaño fijo de 3 elementos) y por ID de héroe.
# Para qué sirve: Evitar el bug donde la muerte de un héroe desplazaba los controles de los sobrevivientes.
# Cómo funciona: ranuras_heroes[0] siempre será Lyra, ranuras_heroes[1] siempre será Phagos,
# ranuras_heroes[2] siempre será Aura. Cuando uno muere, su ranura se marca inactiva (null)
# pero las otras ranuras NUNCA cambian su posición ni sus teclas asignadas (1/Q, 2/W, 3/E).
var ranuras_heroes: Array[CharacterBody2D] = [null, null, null]
var diccionario_heroes_por_id: Dictionary = {}

## Ranura fija actualmente seleccionada en el mapa (-1 si ninguno está seleccionado).
var ranura_seleccionada: int = -1


# ==============================================================================
# CICLO DE VIDA: _ready()
# ==============================================================================
# Qué hace: Agrupa los elementos en listas y conecta los eventos de pulsación táctil y ratón.
# Para qué sirve: Inicializar la UI con los botones de habilidad apilados a la IZQUIERDA de los retratos.
func _ready() -> void:
	var panel_stats_script: GDScript = load("res://scripts/UI/PanelStatsHeroeHUD.gd") as GDScript
	if panel_stats_script != null:
		var panel_stats: Node = panel_stats_script.new()
		add_child(panel_stats)
	lista_filas = [fila_heroe_1, fila_heroe_2, fila_heroe_3]
	lista_botones_heroes = [boton_heroe_1, boton_heroe_2, boton_heroe_3]
	lista_marcos = [marco_resalte_1, marco_resalte_2, marco_resalte_3]
	lista_barras_vida_avatar = [barra_vida_avatar_1, barra_vida_avatar_2, barra_vida_avatar_3]

	lista_botones_hab_1 = [boton_hab1_1, boton_hab2_1, boton_hab3_1]
	lista_sombreados_hab_1 = [sombreado_hab1_1, sombreado_hab2_1, sombreado_hab3_1]
	lista_barras_hab_1 = [barra_hab1_1, barra_hab2_1, barra_hab3_1]
	lista_etiquetas_hab_1 = [etiqueta_hab1_1, etiqueta_hab2_1, etiqueta_hab3_1]

	lista_botones_hab_2 = [boton_hab1_2, boton_hab2_2, boton_hab3_2]
	lista_sombreados_hab_2 = [sombreado_hab1_2, sombreado_hab2_2, sombreado_hab3_2]
	lista_barras_hab_2 = [barra_hab1_2, barra_hab2_2, barra_hab3_2]
	lista_etiquetas_hab_2 = [etiqueta_hab1_2, etiqueta_hab2_2, etiqueta_hab3_2]

	# Compatibilidad:
	lista_botones_habilidad = lista_botones_hab_1
	lista_sombreados = lista_sombreados_hab_1
	lista_barras = lista_barras_hab_1
	lista_etiquetas = lista_etiquetas_hab_1

	# Asignar pivote al centro de los botones para efecto de escala / pulsación
	for boton_h in lista_botones_heroes:
		if boton_h != null:
			boton_h.pivot_offset = boton_h.custom_minimum_size / 2.0
	for boton_hab in lista_botones_hab_1:
		if boton_hab != null:
			boton_hab.pivot_offset = boton_hab.custom_minimum_size / 2.0
	for boton_hab in lista_botones_hab_2:
		if boton_hab != null:
			boton_hab.pivot_offset = boton_hab.custom_minimum_size / 2.0

	_agregar_etiquetas_teclas_pc()

	# Conectamos las señales 'pressed' y 'mouse_entered' vinculadas a cada ranura fija:
	for ranura in range(lista_botones_heroes.size()):
		var boton_h: Button = lista_botones_heroes[ranura]
		if boton_h != null:
			boton_h.pressed.connect(_al_pulsar_boton_heroe.bind(ranura))
			boton_h.mouse_entered.connect(_al_hover_boton)

	# Conectamos las señales 'pressed' y 'mouse_entered' de Habilidad 1 (Arriba - Principal):
	for ranura in range(lista_botones_hab_1.size()):
		var boton_hab: Button = lista_botones_hab_1[ranura]
		if boton_hab != null:
			boton_hab.pressed.connect(_al_pulsar_boton_habilidad_directo.bind(ranura))
			boton_hab.mouse_entered.connect(_al_hover_boton)

	# Conectamos las señales 'pressed' y 'mouse_entered' de Habilidad 2 (Abajo - Secundaria):
	for ranura in range(lista_botones_hab_2.size()):
		var boton_hab: Button = lista_botones_hab_2[ranura]
		if boton_hab != null:
			boton_hab.pressed.connect(_al_pulsar_boton_segunda_habilidad_directo.bind(ranura))
			boton_hab.mouse_entered.connect(_al_hover_boton)

	# Conexión del menú de pausa:
	if boton_pausa != null:
		boton_pausa.pivot_offset = boton_pausa.custom_minimum_size / 2.0
		boton_pausa.pressed.connect(_al_pulsar_pausa)
		boton_pausa.mouse_entered.connect(_al_hover_boton)
	if boton_reanudar != null:
		boton_reanudar.pressed.connect(reanudar_juego)
		boton_reanudar.mouse_entered.connect(_al_hover_boton)
	if boton_reiniciar != null:
		var btn_pausa: Button = get_node_or_null("ControlRaiz/MargenSuperiorIzquierdo/BotonPausa") as Button
		if btn_pausa == null:
			btn_pausa = find_child("BotonPausa", true, false) as Button
		if btn_pausa != null and not (OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")):
			var lbl_esc := Label.new()
			lbl_esc.text = "ESC"
			lbl_esc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl_esc.add_theme_font_size_override("font_size", 10)
			lbl_esc.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25, 1.0))
			lbl_esc.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			lbl_esc.offset_left = -26
			lbl_esc.offset_top = -15
			lbl_esc.offset_right = -3
			lbl_esc.offset_bottom = -2
			btn_pausa.add_child(lbl_esc)
		boton_reiniciar.pressed.connect(reiniciar_partida)
		boton_reiniciar.mouse_entered.connect(_al_hover_boton)
		var padre_botones: Node = boton_reiniciar.get_parent()
		if padre_botones != null:
			var boton_reiniciar_mundo: Button = boton_reiniciar.duplicate() as Button
			boton_reiniciar_mundo.name = "BotonReiniciarMundo"
			boton_reiniciar_mundo.text = tr("pause_restart_world")
			padre_botones.add_child(boton_reiniciar_mundo)
			padre_botones.move_child(boton_reiniciar_mundo, boton_reiniciar.get_index() + 1)
			boton_reiniciar_mundo.pressed.connect(_al_pulsar_reiniciar_mundo)
			boton_reiniciar_mundo.mouse_entered.connect(_al_hover_boton)
			_agregar_controles_volumen_pausa(padre_botones)
			_configurar_submenu_opciones_pausa(padre_botones as VBoxContainer)
			_reorganizar_pausa_dos_columnas()
	if boton_salir_menu != null:
		boton_salir_menu.pressed.connect(salir_al_menu_principal)
		boton_salir_menu.mouse_entered.connect(_al_hover_boton)

	var inv_global = get_node_or_null("/root/GlobalInventory")
	if inv_global != null:
		if inv_global.has_signal("monedas_atp_actualizadas"):
			inv_global.monedas_atp_actualizadas.connect(_al_actualizar_monedas_hud)
		if inv_global.has_signal("inventario_actualizado"):
			inv_global.inventario_actualizado.connect(_al_actualizar_inventario_pausa)
	_actualizar_contador_monedas_hud()

	_configurar_notificacion_inventario_pausa()
	_aplicar_escala_hud_movil()
	_crear_ui_frenesi_celular()
	_crear_anillos_evolucion_hud()


func _crear_anillos_evolucion_hud() -> void:
	var script_anillo := load("res://scripts/AnilloEvolucionHUD.gd") as GDScript
	var paneles := [panel_hab1_1, panel_hab2_1, panel_hab3_1]
	var ids := ["lyra", "macrofago", "dendritica"]
	_anillos_evolucion.clear()
	if script_anillo != null:
		for i in range(3):
			var p: PanelContainer = paneles[i]
			if p == null:
				_anillos_evolucion.append(null)
				continue
			var an := Control.new()
			an.set_script(script_anillo)
			an.set("id_heroe", ids[i])
			p.add_child(an)
			_anillos_evolucion.append(an)

	var script_brillo := load("res://scripts/BrilloEvolucionHab2HUD.gd") as GDScript
	var paneles_h2 := [panel_hab1_2, panel_hab2_2, panel_hab3_2]
	_brillos_evolucion_hab2.clear()
	if script_brillo != null:
		for i in range(3):
			var p2: PanelContainer = paneles_h2[i]
			if p2 == null:
				_brillos_evolucion_hab2.append(null)
				continue
			var br := Control.new()
			br.set_script(script_brillo)
			br.set("id_heroe", ids[i])
			p2.add_child(br)
			_brillos_evolucion_hab2.append(br)


func _aplicar_escala_hud_movil() -> void:
	if not (OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")):
		return
	var cont_tarjetas := get_node_or_null("ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas") as VBoxContainer
	if cont_tarjetas != null:
		cont_tarjetas.add_theme_constant_override("separation", 4)
	if boton_pausa != null:
		boton_pausa.custom_minimum_size *= 1.28
		boton_pausa.pivot_offset = boton_pausa.custom_minimum_size * 0.5
	for btn_h in lista_botones_heroes:
		if btn_h != null:
			btn_h.custom_minimum_size *= 1.20
			btn_h.pivot_offset = btn_h.custom_minimum_size * 0.5
	for btn_h1 in lista_botones_hab_1:
		if btn_h1 != null:
			btn_h1.custom_minimum_size *= 1.22
			btn_h1.pivot_offset = btn_h1.custom_minimum_size * 0.5
	for btn_h2 in lista_botones_hab_2:
		if btn_h2 != null:
			btn_h2.custom_minimum_size *= 1.22
			btn_h2.pivot_offset = btn_h2.custom_minimum_size * 0.5


# ==============================================================================
# VINCULACIÓN INMUTABLE DE HÉROES: vincular_heroes(heroes)
# ==============================================================================
# Qué hace:
# Registra cada héroe en una ranura FIJA (0, 1, 2) y en un diccionario indexado por su 'id_heroe' y 'nombre_heroe'.
#
# Para qué sirve en el contexto del juego:
# Cumplir con la regla inmutable: los controles NO se recorren al morir un personaje.
# Cada ranura mantiene de por vida la asignación de su personaje original.
#
# Cómo funciona:
# 1. Limpia y reserva exactamente 3 posiciones en 'ranuras_heroes'.
# 2. Asigna cada héroe a su índice fijo correspondiente (0: Lyra, 1: Phagos, 2: Aura).
# 3. Lo almacena en 'diccionario_heroes_por_id' usando claves estables (id_heroe, nombre en minúsculas).
# 4. Si el héroe muere, la ranura pasa a contener una referencia inválida/null, desactivando ese botón
#    sin alterar en lo absoluto los índices ni las referencias de los demás héroes.
func vincular_heroes(heroes: Array[CharacterBody2D]) -> void:
	ranuras_heroes = [null, null, null]
	diccionario_heroes_por_id.clear()

	for i in range(min(heroes.size(), 3)):
		var raw_heroe = heroes[i]
		if raw_heroe != null and is_instance_valid(raw_heroe) and not raw_heroe.is_queued_for_deletion():
			var heroe: CharacterBody2D = raw_heroe as CharacterBody2D
			if heroe == null:
				continue
			ranuras_heroes[i] = heroe
			if "id_heroe" in heroe:
				diccionario_heroes_por_id[heroe.id_heroe] = heroe
			if "nombre_heroe" in heroe:
				diccionario_heroes_por_id[heroe.nombre_heroe.to_lower()] = heroe
			if heroe.has_signal("habilidad_activada") and not heroe.has_meta("evo_signal_conectada"):
				heroe.set_meta("evo_signal_conectada", true)
				var slot_fijo: int = i
				heroe.habilidad_activada.connect(func(_n_h: String, _cd: float):
					if not is_instance_valid(heroe):
						return
					if slot_fijo < _anillos_evolucion.size() and _anillos_evolucion[slot_fijo] != null:
						if bool(_anillos_evolucion[slot_fijo].call("consumir_si_lista")) and heroe.has_method("activar_evolucion_habilidad_1"):
							heroe.call("activar_evolucion_habilidad_1")
				)

	print("[InterfazBatalla] Héroes vinculados en ranuras fijas e inmutables: ", ranuras_heroes)


# ==============================================================================
# NOTIFICACIÓN DE MUERTE DE HÉROE: notificar_muerte_heroe(heroe_instancia)
# ==============================================================================
# Qué hace:
# Desactiva visualmente los botones de la ranura de ese héroe específico sin desplazar las demás.
#
# Para qué sirve:
# Reflejar que el héroe ha caído: su retrato se atenúa en gris, sus botones de habilidad se apagan,
# y las teclas asignadas a los héroes vivos siguen intactas.
func notificar_muerte_heroe(heroe_instancia: CharacterBody2D) -> void:
	for ranura in range(ranuras_heroes.size()):
		var raw_slot = ranuras_heroes[ranura]
		var invalido: bool = raw_slot == null or not is_instance_valid(raw_slot)
		if invalido or raw_slot == heroe_instancia:
			if invalido or raw_slot == heroe_instancia:
				# Dejamos la ranura inactiva de manera explícita:
				ranuras_heroes[ranura] = null

				# Desactivamos los botones de esta ranura fija:
				if ranura < lista_botones_heroes.size() and lista_botones_heroes[ranura] != null:
					lista_botones_heroes[ranura].disabled = true
					lista_botones_heroes[ranura].modulate = Color(0.4, 0.4, 0.4, 0.6)
				if ranura < lista_marcos.size() and lista_marcos[ranura] != null:
					lista_marcos[ranura].visible = false

				# Habilidad 1 (Principal):
				if ranura < lista_botones_hab_1.size() and lista_botones_hab_1[ranura] != null:
					lista_botones_hab_1[ranura].disabled = true
					lista_botones_hab_1[ranura].modulate = Color(0.3, 0.3, 0.3, 0.5)
				if ranura < lista_sombreados_hab_1.size() and lista_sombreados_hab_1[ranura] != null:
					lista_sombreados_hab_1[ranura].visible = true
				if ranura < lista_etiquetas_hab_1.size() and lista_etiquetas_hab_1[ranura] != null:
					lista_etiquetas_hab_1[ranura].visible = true
					lista_etiquetas_hab_1[ranura].text = "CAÍDO"

				# Habilidad 2 (Secundaria):
				if ranura < lista_botones_hab_2.size() and lista_botones_hab_2[ranura] != null:
					lista_botones_hab_2[ranura].disabled = true
					lista_botones_hab_2[ranura].modulate = Color(0.3, 0.3, 0.3, 0.5)
				if ranura < lista_sombreados_hab_2.size() and lista_sombreados_hab_2[ranura] != null:
					lista_sombreados_hab_2[ranura].visible = true
				if ranura < lista_etiquetas_hab_2.size() and lista_etiquetas_hab_2[ranura] != null:
					lista_etiquetas_hab_2[ranura].visible = true
					lista_etiquetas_hab_2[ranura].text = "CAÍDO"

				if ranura_seleccionada == ranura:
					ranura_seleccionada = -1

				if raw_slot == heroe_instancia:
					print("[InterfazBatalla] Ranura fija ", ranura, " desactivada por baja del héroe. Las demás ranuras permanecen intactas.")


# ==============================================================================
# BUCLE DE PROCESAMIENTO: _process(delta)
# ==============================================================================
func _process(_delta: float) -> void:
	for ranura in range(lista_filas.size()):
		actualizar_cooldown_ranura(ranura)


# ==============================================================================
# ACTUALIZACIÓN DE COOLDOWN POR RANURA FIJA: actualizar_cooldown_ranura(ranura)
# ==============================================================================
func actualizar_cooldown_ranura(ranura: int) -> void:
	if ranura < 0 or ranura >= lista_filas.size():
		return

	var boton_h: Button = lista_botones_heroes[ranura] if ranura < lista_botones_heroes.size() else null

	var boton_h1: Button = lista_botones_hab_1[ranura] if ranura < lista_botones_hab_1.size() else null
	var sombra1: Panel = lista_sombreados_hab_1[ranura] if ranura < lista_sombreados_hab_1.size() else null
	var barra1: ProgressBar = lista_barras_hab_1[ranura] if ranura < lista_barras_hab_1.size() else null
	var etiqueta1: Label = lista_etiquetas_hab_1[ranura] if ranura < lista_etiquetas_hab_1.size() else null

	var boton_h2: Button = lista_botones_hab_2[ranura] if ranura < lista_botones_hab_2.size() else null
	var sombra2: Panel = lista_sombreados_hab_2[ranura] if ranura < lista_sombreados_hab_2.size() else null
	var barra2: ProgressBar = lista_barras_hab_2[ranura] if ranura < lista_barras_hab_2.size() else null
	var etiqueta2: Label = lista_etiquetas_hab_2[ranura] if ranura < lista_etiquetas_hab_2.size() else null
	var brillo_h2: Control = _brillos_evolucion_hab2[ranura] if ranura < _brillos_evolucion_hab2.size() else null

	# Verificamos si la ranura fija tiene un héroe vivo:
	var raw_heroe = ranuras_heroes[ranura] if ranura < ranuras_heroes.size() else null
	if raw_heroe == null or not is_instance_valid(raw_heroe) or raw_heroe.is_queued_for_deletion():
		if ranura < ranuras_heroes.size() and raw_heroe != null and not is_instance_valid(raw_heroe):
			ranuras_heroes[ranura] = null
		# HÉROE NO DISPONIBLE O CAÍDO:
		if boton_h != null and not boton_h.disabled:
			boton_h.disabled = true
			boton_h.modulate = Color(0.4, 0.4, 0.4, 0.6)
		if boton_h1 != null:
			boton_h1.disabled = true
			boton_h1.modulate = Color(0.35, 0.35, 0.35, 0.6)
		if sombra1 != null:
			sombra1.visible = true
		if barra1 != null:
			barra1.visible = false
		if etiqueta1 != null:
			etiqueta1.visible = true
			etiqueta1.text = "X"

		if boton_h2 != null:
			boton_h2.disabled = true
			boton_h2.modulate = Color(0.35, 0.35, 0.35, 0.6)
		if brillo_h2 != null and brillo_h2.has_method("actualizar_estado_visual"):
			brillo_h2.actualizar_estado_visual(false, true)
		if sombra2 != null:
			sombra2.visible = true
		if barra2 != null:
			barra2.visible = false
		if etiqueta2 != null:
			etiqueta2.visible = true
			etiqueta2.text = "X"

		if ranura < lista_barras_vida_avatar.size() and lista_barras_vida_avatar[ranura] != null:
			var barra_hp_muerta = lista_barras_vida_avatar[ranura]
			_actualizar_barra_vida_avatar(ranura, barra_hp_muerta, 0.0, barra_hp_muerta.max_value, false)
		return

	# HÉROE VIVO EN ESTA RANURA FIJA:
	var heroe: CharacterBody2D = raw_heroe as CharacterBody2D
	if boton_h != null and boton_h.disabled:
		boton_h.disabled = false
		boton_h.modulate = Color.WHITE
	# Actualizar la barra de vida secundaria del HUD:
	if ranura < lista_barras_vida_avatar.size() and lista_barras_vida_avatar[ranura] != null:
		var barra_hp = lista_barras_vida_avatar[ranura]
		var v_max: float = heroe.get("vida_maxima") if heroe.get("vida_maxima") != null else 100.0
		var v_act: float = heroe.get("vida_actual") if heroe.get("vida_actual") != null else 0.0
		var es_blindado: bool = ("inmunidad_santuario_activa" in heroe) and bool(heroe.get("inmunidad_santuario_activa"))
		_actualizar_barra_vida_avatar(ranura, barra_hp, v_act, v_max, es_blindado)

	# --------------------------------------------------------------------------
	# 1. HABILIDAD PRINCIPAL (ARRIBA)
	# --------------------------------------------------------------------------
	var esta_lista_1: bool = heroe.get("habilidad_lista") if heroe.get("habilidad_lista") != null else true
	var t_cd_1: float = heroe.get("tiempo_recarga_actual") if heroe.get("tiempo_recarga_actual") != null else 0.0
	var t_total_1: float = heroe.get("tiempo_recarga_habilidad") if heroe.get("tiempo_recarga_habilidad") != null else 8.0

	if ranura == 0:
		# Lyra - Desatada
		if boton_h1 != null:
			boton_h1.icon = TEXTURA_HAB_DESATADA
		if heroe.get("desatada_activa") == true:
			if boton_h1 != null:
				boton_h1.disabled = true
				boton_h1.modulate = Color(1.3, 0.5, 1.4, 1.0)
			if sombra1 != null:
				sombra1.visible = false
			if barra1 != null:
				barra1.visible = false
			if etiqueta1 != null:
				var t_des: float = heroe.get("temporizador_desatada") if heroe.get("temporizador_desatada") != null else 0.0
				etiqueta1.visible = true
				etiqueta1.text = "%.1fs" % t_des
		elif esta_lista_1 or t_cd_1 <= 0.0:
			if boton_h1 != null:
				boton_h1.disabled = false
				boton_h1.modulate = Color(1.0, 1.0, 1.0, 1.0)
			if sombra1 != null:
				sombra1.visible = false
			if barra1 != null:
				barra1.visible = false
			if etiqueta1 != null:
				etiqueta1.visible = false
		else:
			if boton_h1 != null:
				boton_h1.disabled = true
				boton_h1.modulate = Color(0.65, 0.65, 0.7, 0.85)
			if sombra1 != null:
				sombra1.visible = true
			if barra1 != null:
				barra1.visible = true
				barra1.max_value = t_total_1 if t_total_1 > 0.0 else 1.0
				barra1.value = t_cd_1
			if etiqueta1 != null:
				etiqueta1.visible = true
				etiqueta1.text = "%.1fs" % t_cd_1

	elif ranura == 1:
		# Phagos - Escudo Fagocítico
		if boton_h1 != null:
			boton_h1.icon = TEXTURA_HAB_ESCUDO
		if heroe.get("escudo_activo") == true:
			if boton_h1 != null:
				boton_h1.disabled = true
				boton_h1.modulate = Color(0.4, 0.9, 1.4, 1.0)
			if sombra1 != null:
				sombra1.visible = false
			if barra1 != null:
				barra1.visible = false
			if etiqueta1 != null:
				var t_esc: float = heroe.get("temporizador_escudo") if heroe.get("temporizador_escudo") != null else 0.0
				etiqueta1.visible = true
				etiqueta1.text = "%.1fs" % t_esc
		elif esta_lista_1 or t_cd_1 <= 0.0:
			if boton_h1 != null:
				boton_h1.disabled = false
				boton_h1.modulate = Color(1.0, 1.0, 1.0, 1.0)
			if sombra1 != null:
				sombra1.visible = false
			if barra1 != null:
				barra1.visible = false
			if etiqueta1 != null:
				etiqueta1.visible = false
		else:
			if boton_h1 != null:
				boton_h1.disabled = true
				boton_h1.modulate = Color(0.65, 0.65, 0.7, 0.85)
			if sombra1 != null:
				sombra1.visible = true
			if barra1 != null:
				barra1.visible = true
				barra1.max_value = t_total_1 if t_total_1 > 0.0 else 1.0
				barra1.value = t_cd_1
			if etiqueta1 != null:
				etiqueta1.visible = true
				etiqueta1.text = "%.1fs" % t_cd_1

	elif ranura == 2:
		# Aura - Aura Regenerativa
		if boton_h1 != null:
			boton_h1.icon = TEXTURA_HAB_CURACION
		var t_cur: float = heroe.get("_tiempo_curacion_restante") if heroe.get("_tiempo_curacion_restante") != null else 0.0
		if t_cur > 0.0:
			if boton_h1 != null:
				boton_h1.disabled = true
				boton_h1.modulate = Color(0.4, 1.4, 0.8, 1.0)
			if sombra1 != null:
				sombra1.visible = false
			if barra1 != null:
				barra1.visible = false
			if etiqueta1 != null:
				etiqueta1.visible = true
				etiqueta1.text = "%.1fs" % t_cur
		elif esta_lista_1 or t_cd_1 <= 0.0:
			if boton_h1 != null:
				boton_h1.disabled = false
				boton_h1.modulate = Color(1.0, 1.0, 1.0, 1.0)
			if sombra1 != null:
				sombra1.visible = false
			if barra1 != null:
				barra1.visible = false
			if etiqueta1 != null:
				etiqueta1.visible = false
		else:
			if boton_h1 != null:
				boton_h1.disabled = true
				boton_h1.modulate = Color(0.65, 0.65, 0.7, 0.85)
			if sombra1 != null:
				sombra1.visible = true
			if barra1 != null:
				barra1.visible = true
				barra1.max_value = t_total_1 if t_total_1 > 0.0 else 1.0
				barra1.value = t_cd_1
			if etiqueta1 != null:
				etiqueta1.visible = true
				etiqueta1.text = "%.1fs" % t_cd_1

	# --------------------------------------------------------------------------
	# 2. SEGUNDA HABILIDAD (ABAJO - INDEPENDIENTE)
	# --------------------------------------------------------------------------
	var tiene_segunda_act: bool = true
	if heroe.has_method("_tiene_mejora"):
		tiene_segunda_act = heroe._tiene_mejora("segunda_activable")

	if ranura == 0:
		# Lyra - Ráfaga de Flechas
		if boton_h2 != null:
			boton_h2.icon = TEXTURA_HAB_RAFAGA
		if not tiene_segunda_act:
			if brillo_h2 != null and brillo_h2.has_method("actualizar_estado_visual"):
				brillo_h2.actualizar_estado_visual(false, true)
			if boton_h2 != null:
				boton_h2.disabled = true
				boton_h2.modulate = Color(0.35, 0.35, 0.35, 0.45)
			if sombra2 != null:
				sombra2.visible = true
			if barra2 != null:
				barra2.visible = false
			if etiqueta2 != null:
				etiqueta2.visible = true
				etiqueta2.text = "🔒"
		else:
			var cd_raf: float = heroe.get("cooldown_rafaga_restante") if heroe.get("cooldown_rafaga_restante") != null else 0.0
			var cd_tot_raf: float = heroe.get("COOLDOWN_RAFAGA") if heroe.get("COOLDOWN_RAFAGA") != null else 6.0
			var en_raf: bool = heroe.get("ejecutando_rafaga") if heroe.get("ejecutando_rafaga") != null else false
			if brillo_h2 != null and brillo_h2.has_method("actualizar_estado_visual"):
				brillo_h2.actualizar_estado_visual(cd_raf > 0.0 and not en_raf, false)

			if en_raf:
				if boton_h2 != null:
					boton_h2.disabled = true
					boton_h2.modulate = Color(1.3, 0.6, 1.4, 1.0)
				if sombra2 != null:
					sombra2.visible = false
				if barra2 != null:
					barra2.visible = false
				if etiqueta2 != null:
					etiqueta2.visible = true
					etiqueta2.text = "..."
			elif cd_raf > 0.0:
				if boton_h2 != null:
					boton_h2.disabled = true
					boton_h2.modulate = Color(0.8, 0.4, 0.9, 0.7)
				if sombra2 != null:
					sombra2.visible = true
				if barra2 != null:
					barra2.visible = true
					barra2.max_value = cd_tot_raf if cd_tot_raf > 0.0 else 1.0
					barra2.value = cd_raf
				if etiqueta2 != null:
					etiqueta2.visible = true
					etiqueta2.text = "%.1fs" % cd_raf
			else:
				if boton_h2 != null:
					boton_h2.disabled = false
					boton_h2.modulate = Color(1.0, 1.0, 1.0, 1.0)
				if sombra2 != null:
					sombra2.visible = false
				if barra2 != null:
					barra2.visible = false
				if etiqueta2 != null:
					etiqueta2.visible = false

	elif ranura == 1:
		# Phagos - Provocación Celular (Taunt)
		if boton_h2 != null:
			boton_h2.icon = TEXTURA_HAB_PROVOCAR
		if not tiene_segunda_act:
			if brillo_h2 != null and brillo_h2.has_method("actualizar_estado_visual"):
				brillo_h2.actualizar_estado_visual(false, true)
			if boton_h2 != null:
				boton_h2.disabled = true
				boton_h2.modulate = Color(0.35, 0.35, 0.35, 0.45)
			if sombra2 != null:
				sombra2.visible = true
			if barra2 != null:
				barra2.visible = false
			if etiqueta2 != null:
				etiqueta2.visible = true
				etiqueta2.text = "🔒"
		else:
			var cd_taunt: float = heroe.get("cooldown_provocacion_restante") if heroe.get("cooldown_provocacion_restante") != null else 0.0
			var cd_tot_taunt: float = heroe.get("COOLDOWN_PROVOCACION") if heroe.get("COOLDOWN_PROVOCACION") != null else 6.0
			if brillo_h2 != null and brillo_h2.has_method("actualizar_estado_visual"):
				brillo_h2.actualizar_estado_visual(cd_taunt > 0.0, false)

			if cd_taunt > 0.0:
				if boton_h2 != null:
					boton_h2.disabled = true
					boton_h2.modulate = Color(0.9, 0.7, 0.3, 0.7)
				if sombra2 != null:
					sombra2.visible = true
				if barra2 != null:
					barra2.visible = true
					barra2.max_value = cd_tot_taunt if cd_tot_taunt > 0.0 else 1.0
					barra2.value = cd_taunt
				if etiqueta2 != null:
					etiqueta2.visible = true
					etiqueta2.text = "%.1fs" % cd_taunt
			else:
				if boton_h2 != null:
					boton_h2.disabled = false
					boton_h2.modulate = Color(1.0, 1.0, 1.0, 1.0)
				if sombra2 != null:
					sombra2.visible = false
				if barra2 != null:
					barra2.visible = false
				if etiqueta2 != null:
					etiqueta2.visible = false

	elif ranura == 2:
		# Aura - Escudo de Resonancia Vital
		if boton_h2 != null:
			boton_h2.icon = TEXTURA_HAB_RESONANCIA
		if not tiene_segunda_act:
			if brillo_h2 != null and brillo_h2.has_method("actualizar_estado_visual"):
				brillo_h2.actualizar_estado_visual(false, true)
			if boton_h2 != null:
				boton_h2.disabled = true
				boton_h2.modulate = Color(0.35, 0.35, 0.35, 0.45)
			if sombra2 != null:
				sombra2.visible = true
			if barra2 != null:
				barra2.visible = false
			if etiqueta2 != null:
				etiqueta2.visible = true
				etiqueta2.text = "🔒"
		else:
			var cd_esc: float = heroe.get("cooldown_escudo_aliados_restante") if heroe.get("cooldown_escudo_aliados_restante") != null else 0.0
			var cd_tot_esc: float = heroe.get("COOLDOWN_ESCUDO_ALIADOS_AURA") if heroe.get("COOLDOWN_ESCUDO_ALIADOS_AURA") != null else 14.0
			if brillo_h2 != null and brillo_h2.has_method("actualizar_estado_visual"):
				brillo_h2.actualizar_estado_visual(cd_esc > 0.0, false)

			if cd_esc > 0.0:
				if boton_h2 != null:
					boton_h2.disabled = true
					boton_h2.modulate = Color(0.3, 0.8, 0.7, 0.7)
				if sombra2 != null:
					sombra2.visible = true
				if barra2 != null:
					barra2.visible = true
					barra2.max_value = cd_tot_esc if cd_tot_esc > 0.0 else 1.0
					barra2.value = cd_esc
				if etiqueta2 != null:
					etiqueta2.visible = true
					etiqueta2.text = "%.1fs" % cd_esc
			else:
				if boton_h2 != null:
					boton_h2.disabled = false
					boton_h2.modulate = Color(1.0, 1.0, 1.0, 1.0)
				if sombra2 != null:
					sombra2.visible = false
				if barra2 != null:
					barra2.visible = false
				if etiqueta2 != null:
					etiqueta2.visible = false


# ==============================================================================
# CAPTURA DE TECLADO Y ATAJOS: _unhandled_key_input(event)
# ==============================================================================
# Asignaciones fijas e inmutables:
# - Ranura 0 (Lyra): Tecla 1 seleccionar / Tecla Q Hab 1 (Desatada) / Tecla A Hab 2 (Ráfaga)
# - Ranura 1 (Phagos): Tecla 2 seleccionar / Tecla W Hab 1 (Escudo) / Tecla S Hab 2 (Taunt)
# - Ranura 2 (Aura): Tecla 3 seleccionar / Tecla E Hab 1 (Curación) / Tecla D Hab 2 (Resonancia)
# - Tecla Espacio: Habilidad 1 del héroe seleccionado actualmente.
func _unhandled_key_input(event: InputEvent) -> void:
	# Si la victoria o la derrota están activas, bloqueamos estrictamente toda acción de los héroes:
	if victoria_activa or derrota_activa:
		return

	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		# Selección fija por número de ranura:
		if event.keycode == KEY_1 or event.keycode == KEY_KP_1:
			seleccionar_heroe_ranura(0)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_2 or event.keycode == KEY_KP_2:
			seleccionar_heroe_ranura(1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_3 or event.keycode == KEY_KP_3:
			seleccionar_heroe_ranura(2)
			get_viewport().set_input_as_handled()

		# Habilidades 1 (Principal - Arriba):
		elif event.keycode == KEY_Q:
			activar_habilidad_ranura_fija(0)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_W:
			activar_habilidad_ranura_fija(1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_E:
			activar_habilidad_ranura_fija(2)
			get_viewport().set_input_as_handled()

		# Habilidades 2 (Secundaria - Abajo):
		elif event.keycode == KEY_A:
			activar_segunda_habilidad_ranura_fija(0)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_S:
			activar_segunda_habilidad_ranura_fija(1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_D:
			activar_segunda_habilidad_ranura_fija(2)
			get_viewport().set_input_as_handled()

		# Tecla Espacio:
		elif event.keycode == KEY_SPACE:
			if ranura_seleccionada != -1:
				activar_habilidad_ranura_fija(ranura_seleccionada)
			else:
				activar_habilidad_ranura_fija(0)
			get_viewport().set_input_as_handled()

		# Tecla R (Frenesí celular):
		elif event.keycode == KEY_R:
			if _contenedor_frenesi != null and _contenedor_frenesi.visible:
				frenesi_celular_solicitado.emit()
				get_viewport().set_input_as_handled()


func _al_hover_boton() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("reproducir_sfx_hover"):
		gestor.reproducir_sfx_hover()


# ==============================================================================
# ACTIVACIÓN DIRECTA EN RANURA FIJA: activar_habilidad_ranura_fija(ranura)
# ==============================================================================
func activar_habilidad_ranura_fija(ranura: int) -> void:
	if victoria_activa or derrota_activa:
		return

	if ranura < 0 or ranura >= ranuras_heroes.size():
		return

	var raw_heroe = ranuras_heroes[ranura]

	# Si el héroe en esta ranura ya no existe o está muerto, se ignora la pulsación (no se recorre):
	if raw_heroe == null or not is_instance_valid(raw_heroe) or raw_heroe.is_queued_for_deletion():
		if raw_heroe != null and not is_instance_valid(raw_heroe):
			ranuras_heroes[ranura] = null
		print("[InterfazBatalla] Ranura fija ", ranura, " no puede activar habilidad: personaje caído o ausente.")
		return
	var heroe: CharacterBody2D = raw_heroe as CharacterBody2D

	# Emitimos la señal informando de la ranura fija para observadores externos si la requieren
	habilidad_heroe_solicitada.emit(ranura)

	if heroe.has_method("activar_habilidad"):
		var exito: bool = heroe.activar_habilidad()
		var gestor = get_node_or_null("/root/GestorGlobal")
		if exito:
			print("[InterfazBatalla] ¡Habilidad 1 del héroe en ranura fija ", ranura, " (", heroe.nombre_heroe, ") activada!")
			if gestor != null and gestor.has_method("reproducir_sfx_click"):
				gestor.reproducir_sfx_click()
		else:
			if gestor != null and gestor.has_method("reproducir_sfx_error_cooldown"):
				gestor.reproducir_sfx_error_cooldown()
		actualizar_cooldown_ranura(ranura)


# ==============================================================================
# ACTIVACIÓN DIRECTA DE SEGUNDA HABILIDAD EN RANURA FIJA: activar_segunda_habilidad_ranura_fija(ranura)
# ==============================================================================
func activar_segunda_habilidad_ranura_fija(ranura: int) -> void:
	if victoria_activa or derrota_activa:
		return

	if ranura < 0 or ranura >= ranuras_heroes.size():
		return

	var raw_heroe = ranuras_heroes[ranura]

	if raw_heroe == null or not is_instance_valid(raw_heroe) or raw_heroe.is_queued_for_deletion():
		if raw_heroe != null and not is_instance_valid(raw_heroe):
			ranuras_heroes[ranura] = null
		print("[InterfazBatalla] Ranura fija ", ranura, " no puede activar segunda habilidad: personaje caído o ausente.")
		return
	var heroe: CharacterBody2D = raw_heroe as CharacterBody2D

	segunda_habilidad_heroe_solicitada.emit(ranura)

	if heroe.has_method("activar_segunda_habilidad"):
		var exito: bool = heroe.activar_segunda_habilidad()
		var gestor = get_node_or_null("/root/GestorGlobal")
		if exito:
			print("[InterfazBatalla] ¡Segunda habilidad del héroe en ranura fija ", ranura, " (", heroe.nombre_heroe, ") activada!")
			if gestor != null and gestor.has_method("reproducir_sfx_click"):
				gestor.reproducir_sfx_click()
		else:
			if gestor != null and gestor.has_method("reproducir_sfx_error_cooldown"):
				gestor.reproducir_sfx_error_cooldown()
		actualizar_cooldown_ranura(ranura)


# ==============================================================================
# MANEJADOR DE CLIC EN ICONO DE HABILIDAD 1: _al_pulsar_boton_habilidad_directo(ranura)
# ==============================================================================
func _al_pulsar_boton_habilidad_directo(ranura: int) -> void:
	if ranura >= 0 and ranura < lista_botones_hab_1.size():
		animar_pulso_boton(lista_botones_hab_1[ranura])
	activar_habilidad_ranura_fija(ranura)


# ==============================================================================
# MANEJADOR DE CLIC EN ICONO DE HABILIDAD 2: _al_pulsar_boton_segunda_habilidad_directo(ranura)
# ==============================================================================
func _al_pulsar_boton_segunda_habilidad_directo(ranura: int) -> void:
	if ranura >= 0 and ranura < lista_botones_hab_2.size():
		animar_pulso_boton(lista_botones_hab_2[ranura])
	activar_segunda_habilidad_ranura_fija(ranura)


# ==============================================================================
# MANEJADOR DE CLIC EN RETRATO DE HÉROE: _al_pulsar_boton_heroe(ranura)
# ==============================================================================
func _al_pulsar_boton_heroe(ranura: int) -> void:
	if ranura >= 0 and ranura < lista_botones_heroes.size():
		animar_pulso_boton(lista_botones_heroes[ranura])
	seleccionar_heroe_ranura(ranura)


# ==============================================================================
# EFECTO DE PULSO / RETROALIMENTACIÓN TÁCTIL EN BOTONES
# ==============================================================================
func animar_pulso_boton(control_nodo: Control) -> void:
	if control_nodo == null or not is_instance_valid(control_nodo):
		return
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(control_nodo, "scale", Vector2(0.85, 0.85), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(control_nodo, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ==============================================================================
# SELECCIÓN DE HÉROE POR RANURA FIJA: seleccionar_heroe_ranura(ranura)
# ==============================================================================
func seleccionar_heroe_ranura(ranura: int) -> void:
	if ranura < 0 or ranura >= ranuras_heroes.size():
		return

	var raw_heroe = ranuras_heroes[ranura]
	if raw_heroe == null or not is_instance_valid(raw_heroe) or raw_heroe.is_queued_for_deletion():
		if raw_heroe != null and not is_instance_valid(raw_heroe):
			ranuras_heroes[ranura] = null
		print("[InterfazBatalla] No se puede seleccionar ranura fija ", ranura, ": héroe caído.")
		return
	var heroe: CharacterBody2D = raw_heroe as CharacterBody2D

	ranura_seleccionada = ranura
	actualizar_resalte_botones(ranura)
	heroe_seleccionado_por_interfaz.emit(ranura)


# Alias de compatibilidad:
func seleccionar_heroe(indice: int) -> void:
	seleccionar_heroe_ranura(indice)

func activar_habilidad_directa(indice: int) -> void:
	activar_habilidad_ranura_fija(indice)


# ==============================================================================
# RETROALIMENTACIÓN DE RESALTE: actualizar_resalte_botones(ranura_activa)
# ==============================================================================
func actualizar_resalte_botones(ranura_activa: int) -> void:
	ranura_seleccionada = ranura_activa

	for ranura in range(lista_botones_heroes.size()):
		var boton: Button = lista_botones_heroes[ranura]
		var marco: Panel = null
		if ranura < lista_marcos.size():
			marco = lista_marcos[ranura]

		var es_el_activo: bool = (ranura == ranura_activa)

		if marco != null:
			marco.visible = es_el_activo

		if boton != null and not boton.disabled:
			if es_el_activo:
				boton.modulate = Color(1.2, 1.15, 0.6, 1.0)
			else:
				boton.modulate = Color(0.85, 0.85, 0.85, 0.9)


func _actualizar_barra_vida_avatar(ranura: int, barra_hp: ProgressBar, v_act: float, v_max: float, blindado: bool = false) -> void:
	if barra_hp == null or ranura < 0 or ranura >= 3:
		return
	if _barras_fantasma_avatar[ranura] == null:
		var padre: Node = barra_hp.get_parent()
		if padre != null:
			var fantasma := ProgressBar.new()
			fantasma.name = "BarraVidaFantasmaAvatar_%d" % ranura
			fantasma.show_percentage = false
			fantasma.mouse_filter = Control.MOUSE_FILTER_IGNORE
			fantasma.layout_mode = barra_hp.layout_mode
			fantasma.anchors_preset = barra_hp.anchors_preset
			fantasma.anchor_left = barra_hp.anchor_left
			fantasma.anchor_top = barra_hp.anchor_top
			fantasma.anchor_right = barra_hp.anchor_right
			fantasma.anchor_bottom = barra_hp.anchor_bottom
			fantasma.offset_left = barra_hp.offset_left
			fantasma.offset_top = barra_hp.offset_top
			fantasma.offset_right = barra_hp.offset_right
			fantasma.offset_bottom = barra_hp.offset_bottom
			fantasma.custom_minimum_size = barra_hp.custom_minimum_size
			fantasma.size_flags_horizontal = barra_hp.size_flags_horizontal
			fantasma.size_flags_vertical = barra_hp.size_flags_vertical
			fantasma.max_value = v_max
			fantasma.value = v_act

			var estilo_fondo := StyleBoxFlat.new()
			estilo_fondo.bg_color = Color(0.08, 0.08, 0.10, 0.85)
			estilo_fondo.set_corner_radius_all(2)
			fantasma.add_theme_stylebox_override("background", estilo_fondo)

			var estilo_fantasma := StyleBoxFlat.new()
			estilo_fantasma.bg_color = Color(1.0, 0.88, 0.35, 0.95)
			estilo_fantasma.set_corner_radius_all(2)
			fantasma.add_theme_stylebox_override("fill", estilo_fantasma)

			var estilo_fill := StyleBoxFlat.new()
			estilo_fill.bg_color = Color(0.22, 0.85, 0.42, 1.0)
			estilo_fill.set_corner_radius_all(2)
			barra_hp.add_theme_stylebox_override("background", StyleBoxEmpty.new())
			barra_hp.add_theme_stylebox_override("fill", estilo_fill)

			_estilos_fill_avatar[ranura] = estilo_fill
			_barras_fantasma_avatar[ranura] = fantasma
			# Si está dentro de un Container, no podemos superponerlo como hermano sin ocupar espacio;
			# en su lugar lo hacemos hijo directo de barra_hp con show_behind_parent = true.
			fantasma.show_behind_parent = true
			fantasma.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			barra_hp.add_child(fantasma)

	barra_hp.max_value = v_max
	barra_hp.value = v_act

	var bf: ProgressBar = _barras_fantasma_avatar[ranura]
	if bf != null:
		bf.max_value = v_max
		if _vida_anterior_avatar[ranura] < 0.0:
			bf.value = v_act
		elif v_act < _vida_anterior_avatar[ranura]:
			if _tweens_fantasma_avatar[ranura] != null and _tweens_fantasma_avatar[ranura].is_valid():
				_tweens_fantasma_avatar[ranura].kill()
			var tw := create_tween()
			tw.tween_interval(0.18)
			tw.tween_property(bf, "value", v_act, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_tweens_fantasma_avatar[ranura] = tw
		elif v_act > _vida_anterior_avatar[ranura]:
			if _tweens_fantasma_avatar[ranura] != null and _tweens_fantasma_avatar[ranura].is_valid():
				_tweens_fantasma_avatar[ranura].kill()
			bf.value = v_act
	_vida_anterior_avatar[ranura] = v_act

	if blindado and _armadura_avatar[ranura] == null:
		var overlay := ColorRect.new()
		overlay.name = "ArmaduraMetalicaAvatar_%d" % ranura
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var sh := load("res://shaders/barra_blindada.gdshader")
		if sh != null:
			var mat := ShaderMaterial.new()
			mat.shader = sh
			overlay.material = mat
		barra_hp.add_child(overlay)
		_armadura_avatar[ranura] = overlay

	if _armadura_avatar[ranura] != null and is_instance_valid(_armadura_avatar[ranura]):
		_armadura_avatar[ranura].visible = blindado

	var estilo: StyleBoxFlat = _estilos_fill_avatar[ranura]
	if estilo != null:
		if blindado:
			if not _blindado_avatar[ranura]:
				_blindado_avatar[ranura] = true
				_pulso_activo_avatar[ranura] = false
				if _tweens_pulso_avatar[ranura] != null and _tweens_pulso_avatar[ranura].is_valid():
					_tweens_pulso_avatar[ranura].kill()
				estilo.bg_color = Color(0.56, 0.68, 0.78, 1.0)
				estilo.set_border_width_all(2)
				estilo.border_color = Color(0.90, 0.97, 1.0, 1.0)
			return
		elif _blindado_avatar[ranura]:
			_blindado_avatar[ranura] = false
			estilo.set_border_width_all(0)
			estilo.bg_color = Color(0.22, 0.85, 0.42, 1.0)

		var en_critico: bool = v_act > 0.0 and v_max > 0.0 and (v_act / v_max) <= 0.25
		if en_critico and not _pulso_activo_avatar[ranura]:
			_pulso_activo_avatar[ranura] = true
			if _tweens_pulso_avatar[ranura] != null and _tweens_pulso_avatar[ranura].is_valid():
				_tweens_pulso_avatar[ranura].kill()
			estilo.bg_color = Color(0.95, 0.18, 0.20, 1.0)
			var tw_p := create_tween().set_loops()
			tw_p.tween_property(estilo, "bg_color", Color(1.0, 0.52, 0.15, 1.0), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw_p.tween_property(estilo, "bg_color", Color(0.95, 0.18, 0.20, 1.0), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_tweens_pulso_avatar[ranura] = tw_p
		elif not en_critico and _pulso_activo_avatar[ranura]:
			_pulso_activo_avatar[ranura] = false
			if _tweens_pulso_avatar[ranura] != null and _tweens_pulso_avatar[ranura].is_valid():
				_tweens_pulso_avatar[ranura].kill()
			estilo.bg_color = Color(0.22, 0.85, 0.42, 1.0)


# ==============================================================================
# CONFIGURACIÓN DE RETRATOS Y TEXTOS DE HABILIDAD: configurar_retratos(datos_escuadron)
# ==============================================================================
func configurar_retratos(datos_escuadron: Array[Dictionary]) -> void:
	var iconos_atajo_1: Array[String] = ["[Q]", "[W]", "[E]"]
	var iconos_atajo_2: Array[String] = ["[A]", "[S]", "[D]"]
	var texturas_avatar: Array[Texture2D] = [TEXTURA_AVATAR_LYRA, TEXTURA_AVATAR_PHAGOS, TEXTURA_AVATAR_AURA]
	var texturas_hab_1: Array[Texture2D] = [TEXTURA_HAB_DESATADA, TEXTURA_HAB_ESCUDO, TEXTURA_HAB_CURACION]
	var texturas_hab_2: Array[Texture2D] = [TEXTURA_HAB_RAFAGA, TEXTURA_HAB_PROVOCAR, TEXTURA_HAB_RESONANCIA]
	var nombres_hab_1: Array[String] = ["Desatada", "Escudo Fagocítico", "Aura Regenerativa"]
	var nombres_hab_2: Array[String] = ["Ráfaga de Flechas", "Provocación Celular", "Escudo de Resonancia Vital"]

	for ranura in range(lista_filas.size()):
		var fila: HBoxContainer = lista_filas[ranura]
		var boton_retrato: Button = lista_botones_heroes[ranura]
		var boton_h1: Button = lista_botones_hab_1[ranura] if ranura < lista_botones_hab_1.size() else null
		var boton_h2: Button = lista_botones_hab_2[ranura] if ranura < lista_botones_hab_2.size() else null

		if fila == null:
			continue

		if ranura < datos_escuadron.size():
			var datos: Dictionary = datos_escuadron[ranura]
			var nombre: String = datos.get("nombre", "Héroe %d" % (ranura + 1))
			var rol: String = datos.get("rol", "")
			var hab1_nombre: String = nombres_hab_1[ranura] if ranura < nombres_hab_1.size() else datos.get("nombre_habilidad", "Habilidad 1")
			var hab2_nombre: String = nombres_hab_2[ranura] if ranura < nombres_hab_2.size() else "Segunda Habilidad"

			if boton_retrato != null:
				boton_retrato.text = ""
				if ranura < texturas_avatar.size():
					boton_retrato.icon = texturas_avatar[ranura]
				boton_retrato.tooltip_text = "[%d] %s (%s)" % [ranura + 1, nombre, tr(rol)]
				boton_retrato.disabled = false

			if boton_h1 != null:
				var atajo1: String = iconos_atajo_1[ranura] if ranura < iconos_atajo_1.size() else ""
				boton_h1.text = ""
				if ranura < texturas_hab_1.size():
					boton_h1.icon = texturas_hab_1[ranura]
				boton_h1.tooltip_text = tr("hud_skill_tooltip") % [tr(hab1_nombre), nombre, atajo1]
				boton_h1.disabled = false

			if boton_h2 != null:
				var atajo2: String = iconos_atajo_2[ranura] if ranura < iconos_atajo_2.size() else ""
				boton_h2.text = ""
				if ranura < texturas_hab_2.size():
					boton_h2.icon = texturas_hab_2[ranura]
				boton_h2.tooltip_text = tr("hud_skill_tooltip") % [tr(hab2_nombre), nombre, atajo2]
				boton_h2.disabled = false

			fila.visible = true
		else:
			fila.visible = false


func actualizar_panel_habilidad(_heroe_instancia: CharacterBody2D) -> void:
	pass


# ==============================================================================
# GESTIÓN DEL MENÚ DE PAUSA
# ==============================================================================
# Qué hace: Controla la congelación del árbol del juego, muestra el menú modal y gestiona
#           las tres acciones requeridas: Reanudar, Reiniciar nivel y Salir al Menú Principal.
# Para qué sirve: Permitir al jugador pausar la partida táctica en cualquier momento sin perder control.
# Cómo funciona: Activa get_tree().paused = true y visibiliza 'menu_pausa'. Como este CanvasLayer
# tiene process_mode en Node.PROCESS_MODE_ALWAYS / WHEN_PAUSED, sigue recibiendo eventos y procesando clics.
func _al_pulsar_pausa() -> void:
	pausar_juego()


func _agregar_controles_volumen_pausa(padre: Node) -> void:
	if padre == null:
		return
	var caja := VBoxContainer.new()
	caja.name = "ControlesVolumenPausa"
	caja.add_theme_constant_override("separation", 6)
	padre.add_child(caja)

	var gestor = get_node_or_null("/root/GestorGlobal")
	var v_mus: float = gestor.volumen_musica if gestor != null and "volumen_musica" in gestor else 1.0
	var v_sfx: float = gestor.volumen_sfx if gestor != null and "volumen_sfx" in gestor else 1.0

	_crear_slider_pausa(caja, tr("pause_music"), v_mus, func(v: float):
		var g = get_node_or_null("/root/GestorGlobal")
		if g != null and g.has_method("establecer_volumen_musica"):
			g.establecer_volumen_musica(v)
	)
	_crear_slider_pausa(caja, tr("opt_audio_sfx"), v_sfx, func(v: float):
		var g = get_node_or_null("/root/GestorGlobal")
		if g != null and g.has_method("establecer_volumen_sfx"):
			g.establecer_volumen_sfx(v)
	)


func _crear_slider_pausa(contenedor: Control, titulo: String, valor_inicial: float, al_cambiar: Callable) -> void:
	var lbl := Label.new()
	lbl.text = "%s: %d%%" % [titulo, int(round(valor_inicial * 100.0))]
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	contenedor.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = valor_inicial
	slider.custom_minimum_size = Vector2(220, 20)

	var estilo_fondo := StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0.08, 0.12, 0.18, 0.95)
	estilo_fondo.border_color = Color(0.20, 0.45, 0.65, 0.65)
	estilo_fondo.set_border_width_all(1)
	estilo_fondo.set_corner_radius_all(4)
	estilo_fondo.content_margin_top = 4
	estilo_fondo.content_margin_bottom = 4
	slider.add_theme_stylebox_override("slider", estilo_fondo)

	var estilo_fill := StyleBoxFlat.new()
	estilo_fill.bg_color = Color(0.22, 0.82, 0.96, 0.95)
	estilo_fill.set_corner_radius_all(4)
	slider.add_theme_stylebox_override("grabber_area", estilo_fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", estilo_fill)

	slider.value_changed.connect(func(nuevo_val: float):
		lbl.text = "%s: %d%%" % [titulo, int(round(nuevo_val * 100.0))]
		al_cambiar.call(nuevo_val)
	)
	contenedor.add_child(slider)


func _configurar_submenu_opciones_pausa(cont_vert: VBoxContainer) -> void:
	if cont_vert == null or cont_vert.get_node_or_null("SubmenuOpcionesPausa") != null:
		return
	var panel_central := get_node_or_null("MenuPausa/PanelCentral") as PanelContainer
	if panel_central != null:
		panel_central.custom_minimum_size = Vector2(330, 320)

	var btn_opciones := boton_reanudar.duplicate() as Button
	btn_opciones.name = "BotonOpcionesPausa"
	btn_opciones.text = tr("pause_options")
	btn_opciones.pressed.connect(func():
		_mostrar_submenu_opciones_pausa(true)
	)
	btn_opciones.mouse_entered.connect(_al_hover_boton)
	cont_vert.add_child(btn_opciones)
	if boton_salir_menu != null and boton_salir_menu.get_parent() == cont_vert:
		cont_vert.move_child(btn_opciones, boton_salir_menu.get_index())

	var caja_opc := VBoxContainer.new()
	caja_opc.name = "SubmenuOpcionesPausa"
	caja_opc.visible = false
	caja_opc.add_theme_constant_override("separation", 10)
	cont_vert.add_child(caja_opc)

	var vol_node := cont_vert.get_node_or_null("ControlesVolumenPausa")
	if vol_node != null:
		cont_vert.remove_child(vol_node)
		caja_opc.add_child(vol_node)

	var gestor = get_node_or_null("/root/GestorGlobal")
	var sel_on: bool = gestor.seleccion_constante_historia if gestor != null and "seleccion_constante_historia" in gestor else false

	var fila_sel := HBoxContainer.new()
	fila_sel.name = "SwitchSeleccionConstantePausa"
	fila_sel.add_theme_constant_override("separation", 6)
	caja_opc.add_child(fila_sel)

	var lbl_sel := Label.new()
	lbl_sel.text = tr("opt_const_sel_heroes")
	lbl_sel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_sel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_sel.add_theme_font_size_override("font_size", 12)
	lbl_sel.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	fila_sel.add_child(lbl_sel)

	var chk_sel := CheckButton.new()
	chk_sel.name = "CheckSwitch"
	chk_sel.focus_mode = Control.FOCUS_NONE
	chk_sel.button_pressed = sel_on
	chk_sel.mouse_entered.connect(_al_hover_boton)
	chk_sel.toggled.connect(func(activo: bool):
		var g = get_node_or_null("/root/GestorGlobal")
		if g != null:
			if g.has_method("reproducir_sfx_click"):
				g.reproducir_sfx_click()
			if g.has_method("establecer_seleccion_constante_historia"):
				g.establecer_seleccion_constante_historia(activo)
	)
	fila_sel.add_child(chk_sel)

	var btn_volver := boton_salir_menu.duplicate() as Button
	btn_volver.name = "BotonVolverOpcionesPausa"
	btn_volver.text = tr("menu_sub_back")
	btn_volver.mouse_entered.connect(_al_hover_boton)
	btn_volver.pressed.connect(func():
		_mostrar_submenu_opciones_pausa(false)
	)
	caja_opc.add_child(btn_volver)


func _mostrar_submenu_opciones_pausa(mostrar: bool) -> void:
	var cont_vert := get_node_or_null("MenuPausa/PanelCentral/MargenPanel/HBoxPausa/ContenedorVertical") as VBoxContainer
	if cont_vert == null:
		cont_vert = get_node_or_null("MenuPausa/PanelCentral/MargenPanel/ContenedorVertical") as VBoxContainer
	if cont_vert == null:
		return
	var btn_reiniciar_mundo := cont_vert.get_node_or_null("BotonReiniciarMundo") as Control
	var btn_opc := cont_vert.get_node_or_null("BotonOpcionesPausa") as Control
	var caja_opc := cont_vert.get_node_or_null("SubmenuOpcionesPausa") as Control
	for b in [boton_reanudar, boton_reiniciar, btn_reiniciar_mundo, btn_opc, boton_salir_menu]:
		if b != null:
			b.visible = not mostrar
	if caja_opc != null:
		caja_opc.visible = mostrar
		if mostrar:
			var gestor = get_node_or_null("/root/GestorGlobal")
			var chk_sel := caja_opc.get_node_or_null("SwitchSeleccionConstantePausa/CheckSwitch") as CheckButton
			if chk_sel != null and gestor != null and "seleccion_constante_historia" in gestor:
				chk_sel.set_pressed_no_signal(bool(gestor.seleccion_constante_historia))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if get_tree().paused:
			reanudar_juego()
		else:
			pausar_juego()
		get_viewport().set_input_as_handled()


func _al_pulsar_reiniciar_mundo() -> void:
	var arbol_rei: SceneTree = get_tree()
	var escena_actual: Node = arbol_rei.current_scene if arbol_rei != null else null
	var nivel_actual: int = 1
	if escena_actual != null and "numero_nivel_actual" in escena_actual:
		nivel_actual = int(escena_actual.numero_nivel_actual)
	var mundo: int = 1
	var nivel_destino: int = 1
	if nivel_actual >= 11:
		mundo = 3
		nivel_destino = 11
	elif nivel_actual >= 6:
		mundo = 2
		nivel_destino = 6

	var capa_modal := ColorRect.new()
	capa_modal.name = "ModalReiniciarMundo"
	capa_modal.color = Color(0.02, 0.04, 0.08, 0.78)
	capa_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(capa_modal)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa_modal.add_child(centro)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(480, 230)
	var estilo_panel := StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.07, 0.10, 0.16, 0.96)
	estilo_panel.border_color = Color(0.28, 0.72, 0.95, 0.9)
	estilo_panel.set_border_width_all(2)
	estilo_panel.set_corner_radius_all(10)
	estilo_panel.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", estilo_panel)
	centro.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var lbl_titulo := Label.new()
	lbl_titulo.text = tr("pause_restart_world_title") % mundo
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_font_size_override("font_size", 22)
	lbl_titulo.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	vbox.add_child(lbl_titulo)

	var lbl_desc := Label.new()
	lbl_desc.text = "¿Estás seguro de reiniciar el Mundo %d?\n\nRegresarás al Nivel %d y perderás las tarjetas que ya hayas elegido en este mundo (conservarás las de mundos anteriores)." % [mundo, nivel_destino]
	lbl_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.add_theme_font_size_override("font_size", 15)
	lbl_desc.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	vbox.add_child(lbl_desc)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	vbox.add_child(hbox)

	var btn_confirmar := boton_reiniciar.duplicate() as Button
	btn_confirmar.text = tr("pause_btn_confirm_restart")
	btn_confirmar.custom_minimum_size = Vector2(160, 42)
	var r_norm := StyleBoxFlat.new()
	r_norm.bg_color = Color(0.28, 0.08, 0.10, 0.90)
	r_norm.border_color = Color(0.90, 0.25, 0.30, 0.90)
	r_norm.set_border_width_all(2)
	r_norm.set_corner_radius_all(6)
	var r_hov := r_norm.duplicate() as StyleBoxFlat
	r_hov.bg_color = Color(0.45, 0.12, 0.16, 0.95)
	r_hov.border_color = Color(1.0, 0.45, 0.48, 1.0)
	var r_pres := r_norm.duplicate() as StyleBoxFlat
	r_pres.bg_color = Color(0.20, 0.05, 0.07, 0.95)
	btn_confirmar.add_theme_stylebox_override("normal", r_norm)
	btn_confirmar.add_theme_stylebox_override("hover", r_hov)
	btn_confirmar.add_theme_stylebox_override("pressed", r_pres)
	btn_confirmar.add_theme_color_override("font_color", Color(1.0, 0.85, 0.85))
	hbox.add_child(btn_confirmar)

	var btn_cancelar := boton_reiniciar.duplicate() as Button
	btn_cancelar.text = tr("opt_modal_btn_cancel")
	btn_cancelar.custom_minimum_size = Vector2(140, 42)
	var a_norm := StyleBoxFlat.new()
	a_norm.bg_color = Color(0.22, 0.16, 0.06, 0.90)
	a_norm.border_color = Color(0.85, 0.60, 0.20, 0.90)
	a_norm.set_border_width_all(2)
	a_norm.set_corner_radius_all(6)
	var a_hov := a_norm.duplicate() as StyleBoxFlat
	a_hov.bg_color = Color(0.36, 0.26, 0.09, 0.95)
	a_hov.border_color = Color(1.0, 0.82, 0.35, 1.0)
	var a_pres := a_norm.duplicate() as StyleBoxFlat
	a_pres.bg_color = Color(0.15, 0.11, 0.04, 0.95)
	btn_cancelar.add_theme_stylebox_override("normal", a_norm)
	btn_cancelar.add_theme_stylebox_override("hover", a_hov)
	btn_cancelar.add_theme_stylebox_override("pressed", a_pres)
	btn_cancelar.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75))
	hbox.add_child(btn_cancelar)

	btn_confirmar.pressed.connect(func():
		var gestor = get_node_or_null("/root/GestorGlobal")
		if gestor != null and gestor.has_method("reiniciar_mundo_actual"):
			nivel_destino = gestor.reiniciar_mundo_actual(nivel_actual)
		get_tree().paused = false
		if menu_pausa != null:
			menu_pausa.visible = false
		var ruta_nivel: String = "res://escenas/NivelBatalla.tscn" if nivel_destino == 1 else ("res://escenas/Nivel%d.tscn" % nivel_destino)
		capa_modal.queue_free()
		if ResourceLoader.exists(ruta_nivel):
			get_tree().change_scene_to_file(ruta_nivel)
		else:
			get_tree().reload_current_scene()
	)
	btn_cancelar.pressed.connect(capa_modal.queue_free)


func pausar_juego() -> void:
	_mostrar_submenu_opciones_pausa(false)
	_tarjeta_pausa_fijada = null
	_ocultar_popup_tarjeta_pausa()
	# Actualizar la información del nivel en el menú de pausa si no se había configurado:
	_actualizar_texto_nivel_pausa()
	_actualizar_notificacion_inventario_pausa()
	_actualizar_panel_tarjetas_pausa()
	if menu_pausa != null:
		menu_pausa.visible = true
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null:
		if gestor.has_method("reproducir_sfx_click"):
			gestor.reproducir_sfx_click()
		if gestor.has_method("atenuar_musica_victoria"):
			gestor.atenuar_musica_victoria(0.45)
	get_tree().paused = true
	print("[InterfazBatalla] Juego pausado.")


var _scroll_tarjetas_pausa: ScrollContainer = null
var _grid_tarjetas_pausa: GridContainer = null
var _lbl_sin_tarjetas_pausa: Label = null
var _panel_desc_tarjeta_pausa: PanelContainer = null
var _estilo_desc_pausa: StyleBoxFlat = null
var _lbl_desc_titulo_pausa: Label = null
var _lbl_desc_texto_pausa: Label = null
var _tarjeta_pausa_fijada: Control = null
var _ultimo_toque_popup_ms: int = 0


func _reorganizar_pausa_dos_columnas() -> void:
	var panel_central := get_node_or_null("MenuPausa/PanelCentral") as PanelContainer
	var margen := get_node_or_null("MenuPausa/PanelCentral/MargenPanel") as MarginContainer
	var cont_vert := get_node_or_null("MenuPausa/PanelCentral/MargenPanel/ContenedorVertical") as VBoxContainer
	if panel_central == null or margen == null or cont_vert == null:
		return
	if margen.get_node_or_null("HBoxPausa") != null:
		return

	panel_central.set_anchors_preset(Control.PRESET_CENTER)
	panel_central.custom_minimum_size = Vector2(740, 460)
	panel_central.offset_left = -370.0
	panel_central.offset_top = -230.0
	panel_central.offset_right = 370.0
	panel_central.offset_bottom = 230.0

	var hbox_pausa := HBoxContainer.new()
	hbox_pausa.name = "HBoxPausa"
	hbox_pausa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_pausa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox_pausa.add_theme_constant_override("separation", 20)
	margen.add_child(hbox_pausa)

	cont_vert.get_parent().remove_child(cont_vert)
	cont_vert.custom_minimum_size = Vector2(265, 0)
	cont_vert.size_flags_horizontal = Control.SIZE_FILL
	cont_vert.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox_pausa.add_child(cont_vert)

	var sep_vert := VSeparator.new()
	hbox_pausa.add_child(sep_vert)

	var col_der := VBoxContainer.new()
	col_der.name = "ColumnaTarjetasPausa"
	col_der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_der.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_der.add_theme_constant_override("separation", 10)
	hbox_pausa.add_child(col_der)

	var lbl_titulo_tarjetas := Label.new()
	lbl_titulo_tarjetas.text = tr("surv_cards_chosen_title")
	lbl_titulo_tarjetas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo_tarjetas.add_theme_font_size_override("font_size", 18)
	lbl_titulo_tarjetas.add_theme_color_override("font_color", Color(0.45, 0.90, 1.0, 1.0))
	col_der.add_child(lbl_titulo_tarjetas)

	var panel_lista := PanelContainer.new()
	panel_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var st_lista := StyleBoxFlat.new()
	st_lista.bg_color = Color(0.04, 0.07, 0.12, 0.85)
	st_lista.border_color = Color(0.25, 0.68, 0.92, 0.55)
	st_lista.set_border_width_all(1)
	st_lista.set_corner_radius_all(8)
	st_lista.set_content_margin_all(12)
	panel_lista.add_theme_stylebox_override("panel", st_lista)
	col_der.add_child(panel_lista)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel_lista.add_child(scroll)
	_scroll_tarjetas_pausa = scroll
	ScrollTactil.adjuntar(scroll, func() -> bool:
		return menu_pausa == null or not menu_pausa.visible
	)

	var vbox_scroll := VBoxContainer.new()
	vbox_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox_scroll.add_theme_constant_override("separation", 8)
	scroll.add_child(vbox_scroll)

	_lbl_sin_tarjetas_pausa = Label.new()
	_lbl_sin_tarjetas_pausa.text = tr("surv_no_cards_yet")
	_lbl_sin_tarjetas_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sin_tarjetas_pausa.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_sin_tarjetas_pausa.add_theme_font_size_override("font_size", 13)
	_lbl_sin_tarjetas_pausa.add_theme_color_override("font_color", Color(0.65, 0.72, 0.82, 0.9))
	vbox_scroll.add_child(_lbl_sin_tarjetas_pausa)

	_grid_tarjetas_pausa = GridContainer.new()
	_grid_tarjetas_pausa.name = "GridTarjetasPausa"
	_grid_tarjetas_pausa.columns = 4
	_grid_tarjetas_pausa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_tarjetas_pausa.add_theme_constant_override("h_separation", 10)
	_grid_tarjetas_pausa.add_theme_constant_override("v_separation", 10)
	vbox_scroll.add_child(_grid_tarjetas_pausa)

	_crear_popup_desc_tarjeta_pausa()


func _crear_popup_desc_tarjeta_pausa() -> void:
	if menu_pausa == null or _panel_desc_tarjeta_pausa != null:
		return
	_panel_desc_tarjeta_pausa = PanelContainer.new()
	_panel_desc_tarjeta_pausa.name = "PopupDescTarjetaPausa"
	_panel_desc_tarjeta_pausa.visible = false
	_panel_desc_tarjeta_pausa.z_index = 25
	_panel_desc_tarjeta_pausa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_desc_tarjeta_pausa.custom_minimum_size = Vector2(270, 0)

	_estilo_desc_pausa = StyleBoxFlat.new()
	_estilo_desc_pausa.bg_color = Color(0.05, 0.08, 0.14, 0.96)
	_estilo_desc_pausa.border_color = Color(0.35, 0.82, 1.0, 0.95)
	_estilo_desc_pausa.set_border_width_all(2)
	_estilo_desc_pausa.set_corner_radius_all(8)
	_estilo_desc_pausa.set_content_margin_all(12)
	_estilo_desc_pausa.shadow_color = Color(0.0, 0.0, 0.0, 0.7)
	_estilo_desc_pausa.shadow_size = 10
	_panel_desc_tarjeta_pausa.add_theme_stylebox_override("panel", _estilo_desc_pausa)

	var vbox_pop := VBoxContainer.new()
	vbox_pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox_pop.add_theme_constant_override("separation", 6)
	_panel_desc_tarjeta_pausa.add_child(vbox_pop)

	_lbl_desc_titulo_pausa = Label.new()
	_lbl_desc_titulo_pausa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_desc_titulo_pausa.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_desc_titulo_pausa.add_theme_font_size_override("font_size", 14)
	_lbl_desc_titulo_pausa.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0, 1.0))
	vbox_pop.add_child(_lbl_desc_titulo_pausa)

	_lbl_desc_texto_pausa = Label.new()
	_lbl_desc_texto_pausa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_desc_texto_pausa.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_desc_texto_pausa.custom_minimum_size = Vector2(246, 0)
	_lbl_desc_texto_pausa.add_theme_font_size_override("font_size", 12)
	_lbl_desc_texto_pausa.add_theme_color_override("font_color", Color(0.88, 0.93, 0.98, 1.0))
	vbox_pop.add_child(_lbl_desc_texto_pausa)

	menu_pausa.add_child(_panel_desc_tarjeta_pausa)
	menu_pausa.gui_input.connect(func(ev: InputEvent):
		if ScrollTactil.es_arrastre_o_reciente(_scroll_tarjetas_pausa):
			return
		var es_toque: bool = (ev is InputEventScreenTouch and not ev.pressed)
		var es_clic: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT)
		if es_toque or es_clic:
			var ahora: int = Time.get_ticks_msec()
			if ahora - _ultimo_toque_popup_ms < 220:
				return
			_tarjeta_pausa_fijada = null
			_ocultar_popup_tarjeta_pausa()
	)


func _mostrar_popup_tarjeta_pausa(slot: Control, item: Dictionary) -> void:
	if _panel_desc_tarjeta_pausa == null or not is_instance_valid(slot):
		return
	var titulo: String = str(item.get("titulo", "Tarjeta"))
	var cant: int = int(item.get("cantidad", 1))
	var desc: String = str(item.get("descripcion", ""))
	if item.get("es_estadistica", false) == true:
		var pct: int = int(round(float(item.get("porcentaje_acumulado", 0.0))))
		titulo = "%s (+%d%%)" % [titulo, pct]
	if cant >= 2:
		titulo = "%s (×%d)" % [titulo, cant]
	_lbl_desc_titulo_pausa.text = titulo
	var col_tema: Color = item.get("color_tema", Color(0.55, 0.92, 1.0, 1.0))
	_lbl_desc_titulo_pausa.add_theme_color_override("font_color", col_tema)
	if _estilo_desc_pausa != null:
		var col_borde: Color = item.get("color_borde", Color(0.35, 0.82, 1.0, 0.95))
		_estilo_desc_pausa.border_color = col_borde
	_lbl_desc_texto_pausa.text = desc
	_panel_desc_tarjeta_pausa.visible = true
	_panel_desc_tarjeta_pausa.reset_size()
	call_deferred("_posicionar_popup_tarjeta_pausa", slot)


func _posicionar_popup_tarjeta_pausa(slot: Control) -> void:
	if _panel_desc_tarjeta_pausa == null or not _panel_desc_tarjeta_pausa.visible or not is_instance_valid(slot):
		return
	_panel_desc_tarjeta_pausa.reset_size()
	var tam_vp: Vector2 = get_viewport().get_visible_rect().size
	var r_slot := slot.get_global_rect()
	var tam_pop := _panel_desc_tarjeta_pausa.size
	var px: float = clampf(r_slot.position.x + r_slot.size.x * 0.5 - tam_pop.x * 0.5, 14.0, maxf(14.0, tam_vp.x - tam_pop.x - 14.0))
	var py: float = r_slot.position.y - tam_pop.y - 8.0
	if py < 12.0:
		py = r_slot.position.y + r_slot.size.y + 8.0
	py = clampf(py, 12.0, maxf(12.0, tam_vp.y - tam_pop.y - 12.0))
	_panel_desc_tarjeta_pausa.global_position = Vector2(px, py)


func _ocultar_popup_tarjeta_pausa() -> void:
	if _panel_desc_tarjeta_pausa != null:
		_panel_desc_tarjeta_pausa.visible = false


func _resumen_visual_tarjeta_historia(m: Dictionary) -> Dictionary:
	var tipo: String = str(m.get("tipo", ""))
	var es_stat: bool = tipo in ["dano", "curacion", "cadencia", "vida_maxima", "robo_vida"]
	var icono_def: String = "★"
	var col_tema_def := Color(0.55, 0.92, 1.0, 1.0)
	var col_borde_def := Color(0.45, 0.85, 1.0, 0.9)
	var col_fondo_def := Color(0.06, 0.10, 0.16, 0.95)
	var ruta_tex_def: String = ""
	match tipo:
		"dano":
			icono_def = "⚔️"
			col_tema_def = Color(1.0, 0.35, 0.3, 1.0)
			col_borde_def = Color(1.4, 0.4, 0.35, 1.0)
			col_fondo_def = Color(0.12, 0.04, 0.06, 0.95)
		"curacion":
			icono_def = "🧪"
			col_tema_def = Color(0.3, 1.2, 0.5, 1.0)
			col_borde_def = Color(0.35, 1.4, 0.6, 1.0)
			col_fondo_def = Color(0.04, 0.12, 0.06, 0.95)
		"cadencia":
			icono_def = "⚡"
			col_tema_def = Color(0.35, 0.85, 1.4, 1.0)
			col_borde_def = Color(0.4, 1.0, 1.6, 1.0)
			col_fondo_def = Color(0.04, 0.08, 0.15, 0.95)
		"vida_maxima":
			icono_def = "🛡️"
			col_tema_def = Color(0.9, 0.75, 0.25, 1.0)
			col_borde_def = Color(1.3, 1.1, 0.3, 1.0)
			col_fondo_def = Color(0.14, 0.11, 0.04, 0.95)
		"robo_vida":
			icono_def = "🩸"
			col_tema_def = Color(1.3, 0.3, 0.85, 1.0)
			col_borde_def = Color(1.5, 0.4, 1.0, 1.0)
			col_fondo_def = Color(0.13, 0.04, 0.11, 0.95)
		"dron_aura":
			ruta_tex_def = "res://sprites/UI/Tarjetas/icono_dron_aura_nuevo.png"
			col_tema_def = Color(0.3, 1.25, 0.6, 1.0)
			col_borde_def = Color(0.35, 1.45, 0.7, 1.0)
			col_fondo_def = Color(0.03, 0.12, 0.07, 0.95)
		"enlace_escudo_compartido":
			ruta_tex_def = "res://sprites/UI/Tarjetas/icono_enlace_escudo.png"
			col_tema_def = Color(0.35, 0.85, 1.4, 1.0)
			col_borde_def = Color(0.45, 1.05, 1.6, 1.0)
			col_fondo_def = Color(0.04, 0.09, 0.15, 0.95)
		"sobrecarga_respuesta_inmune":
			ruta_tex_def = "res://sprites/UI/Tarjetas/icono_sobrecarga_inmune.png"
			col_tema_def = Color(1.3, 0.45, 0.2, 1.0)
			col_borde_def = Color(1.5, 0.6, 0.25, 1.0)
			col_fondo_def = Color(0.15, 0.04, 0.03, 0.95)
		"resonancia_pulso_curativo":
			ruta_tex_def = "res://sprites/UI/Tarjetas/icono_pulso_curativo_cadena.png"
			col_tema_def = Color(0.3, 1.35, 0.7, 1.0)
			col_borde_def = Color(0.4, 1.5, 0.85, 1.0)
			col_fondo_def = Color(0.04, 0.14, 0.08, 0.95)
		"sobrecarga_final":
			ruta_tex_def = "res://sprites/UI/Tarjetas/icono_sobrecarga_final.png"
			col_tema_def = Color(0.9, 0.45, 1.4, 1.0)
			col_borde_def = Color(1.15, 0.55, 1.6, 1.0)
			col_fondo_def = Color(0.12, 0.04, 0.16, 0.95)
		"bastion_acero_sinaptico":
			ruta_tex_def = "res://sprites/UI/Tarjetas/icono_bastion_acero.png"
			col_tema_def = Color(1.3, 1.1, 0.3, 1.0)
			col_borde_def = Color(1.5, 1.3, 0.4, 1.0)
			col_fondo_def = Color(0.15, 0.13, 0.03, 0.95)

	var mag: float = float(m.get("magnitud", 0.0))
	var pct: float = mag if tipo == "robo_vida" else mag * 100.0
	var ct = m.get("color_tema", null)
	var cb = m.get("color_borde", null)
	var cf = m.get("color_fondo", null)
	return {
		"tipo": tipo,
		"titulo": str(m.get("titulo", "Mejora")),
		"descripcion": str(m.get("descripcion", m.get("desc", ""))),
		"icono": str(m.get("icono", icono_def)),
		"icono_textura": str(m.get("icono_textura", ruta_tex_def)),
		"color_tema": ct if ct is Color else col_tema_def,
		"color_borde": cb if cb is Color else col_borde_def,
		"color_fondo": cf if cf is Color else col_fondo_def,
		"es_estadistica": es_stat,
		"porcentaje_acumulado": pct if es_stat else 0.0,
		"cantidad": 1
	}


func _actualizar_panel_tarjetas_pausa() -> void:
	_reorganizar_pausa_dos_columnas()
	if _grid_tarjetas_pausa == null:
		return
	for hijo in _grid_tarjetas_pausa.get_children():
		hijo.queue_free()

	var agrupadas: Dictionary = {}
	var orden_claves: Array[String] = []
	var g = get_node_or_null("/root/GestorGlobal")
	if g != null and "mejoras_seleccionadas_por_nivel" in g and not g.mejoras_seleccionadas_por_nivel.is_empty():
		var niveles: Array = g.mejoras_seleccionadas_por_nivel.keys()
		niveles.sort()
		for lvl in niveles:
			var m = g.mejoras_seleccionadas_por_nivel[lvl]
			if not (m is Dictionary):
				continue
			var item_base: Dictionary = _resumen_visual_tarjeta_historia(m)
			var clave: String = str(item_base.get("tipo", "")) + "|" + str(item_base.get("titulo", ""))
			if not agrupadas.has(clave):
				agrupadas[clave] = item_base
				orden_claves.append(clave)
			else:
				var previo: Dictionary = agrupadas[clave]
				previo["cantidad"] = int(previo.get("cantidad", 1)) + 1
				if previo.get("es_estadistica", false) == true:
					previo["porcentaje_acumulado"] = float(previo.get("porcentaje_acumulado", 0.0)) + float(item_base.get("porcentaje_acumulado", 0.0))

	var hay_tarjetas: bool = not orden_claves.is_empty()
	if _lbl_sin_tarjetas_pausa != null:
		_lbl_sin_tarjetas_pausa.visible = not hay_tarjetas
	_grid_tarjetas_pausa.visible = hay_tarjetas
	if not hay_tarjetas:
		return

	for clave in orden_claves:
		var item: Dictionary = agrupadas[clave]
		var slot := PanelContainer.new()
		var es_stat: bool = item.get("es_estadistica", false) == true
		slot.custom_minimum_size = Vector2(78, 86 if es_stat else 68)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP

		var st := StyleBoxFlat.new()
		var col_fondo: Color = item.get("color_fondo", Color(0.06, 0.10, 0.16, 0.95))
		var col_borde: Color = item.get("color_borde", Color(0.45, 0.85, 1.0, 0.9))
		st.bg_color = col_fondo
		st.border_color = col_borde
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		st.set_content_margin_all(6)
		slot.add_theme_stylebox_override("panel", st)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 3)
		slot.add_child(vbox)

		var ruta_tex: String = str(item.get("icono_textura", ""))
		if ruta_tex != "" and ResourceLoader.exists(ruta_tex):
			var tr := TextureRect.new()
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.custom_minimum_size = Vector2(46, 46)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture = load(ruta_tex)
			vbox.add_child(tr)
		else:
			var lbl_ico := Label.new()
			lbl_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl_ico.text = str(item.get("icono", "★"))
			lbl_ico.custom_minimum_size = Vector2(46, 42)
			lbl_ico.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_ico.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_ico.add_theme_font_size_override("font_size", 28)
			vbox.add_child(lbl_ico)

		if es_stat:
			var pct: int = int(round(float(item.get("porcentaje_acumulado", 0.0))))
			var lbl_pct := Label.new()
			lbl_pct.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl_pct.text = "+%d%%" % pct
			lbl_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_pct.add_theme_font_size_override("font_size", 13)
			var col_tema: Color = item.get("color_tema", Color(0.75, 0.95, 1.0, 1.0))
			lbl_pct.add_theme_color_override("font_color", col_tema)
			lbl_pct.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
			lbl_pct.add_theme_constant_override("outline_size", 2)
			vbox.add_child(lbl_pct)

		var cant: int = int(item.get("cantidad", 1))
		if cant >= 2:
			var capa_badge := Control.new()
			capa_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			capa_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			capa_badge.size_flags_vertical = Control.SIZE_EXPAND_FILL
			slot.add_child(capa_badge)

			var badge_cant := PanelContainer.new()
			badge_cant.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge_cant.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			badge_cant.offset_left = -28
			badge_cant.offset_top = -3
			badge_cant.offset_right = 4
			badge_cant.offset_bottom = 17
			var st_cant := StyleBoxFlat.new()
			st_cant.bg_color = Color(0.18, 0.10, 0.01, 0.96)
			st_cant.set_border_width_all(1)
			st_cant.border_color = Color(1.0, 0.85, 0.22, 1.0)
			st_cant.set_corner_radius_all(6)
			badge_cant.add_theme_stylebox_override("panel", st_cant)
			capa_badge.add_child(badge_cant)

			var lbl_cant := Label.new()
			lbl_cant.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl_cant.text = "×%d" % cant
			lbl_cant.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_cant.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl_cant.add_theme_font_size_override("font_size", 12)
			lbl_cant.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35, 1.0))
			lbl_cant.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
			lbl_cant.add_theme_constant_override("outline_size", 3)
			badge_cant.add_child(lbl_cant)

		slot.mouse_entered.connect(func():
			if _tarjeta_pausa_fijada == null:
				_mostrar_popup_tarjeta_pausa(slot, item)
		)
		slot.mouse_exited.connect(func():
			if _tarjeta_pausa_fijada == null:
				_ocultar_popup_tarjeta_pausa()
		)
		slot.gui_input.connect(func(ev: InputEvent):
			if ScrollTactil.es_arrastre_o_reciente(_scroll_tarjetas_pausa):
				return
			var es_soltar_toque: bool = (ev is InputEventScreenTouch and not ev.pressed)
			var es_soltar_clic: bool = (ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT)
			if es_soltar_toque or es_soltar_clic:
				if not Rect2(Vector2.ZERO, slot.size).has_point(ev.position):
					return
				var ahora: int = Time.get_ticks_msec()
				if ahora - _ultimo_toque_popup_ms < 220:
					slot.accept_event()
					return
				_ultimo_toque_popup_ms = ahora
				if _panel_desc_tarjeta_pausa != null and _panel_desc_tarjeta_pausa.visible and _tarjeta_pausa_fijada == slot:
					_tarjeta_pausa_fijada = null
					_ocultar_popup_tarjeta_pausa()
				else:
					_tarjeta_pausa_fijada = slot
					_mostrar_popup_tarjeta_pausa(slot, item)
				slot.accept_event()
		)

		_grid_tarjetas_pausa.add_child(slot)


## Configura el texto que se muestra en el menú de pausa identificando el nivel actual
func establecer_texto_nivel(texto: String) -> void:
	if etiqueta_nivel_pausa != null:
		etiqueta_nivel_pausa.text = texto


func _actualizar_texto_nivel_pausa() -> void:
	if etiqueta_nivel_pausa == null:
		return
	var padre = get_parent()
	if padre != null and "numero_nivel_actual" in padre:
		var num: int = int(padre.numero_nivel_actual)
		etiqueta_nivel_pausa.text = tr("pause_level_fmt") % num
	elif padre != null:
		var nombre_escena: String = padre.name
		if "Nivel" in nombre_escena:
			etiqueta_nivel_pausa.text = nombre_escena.to_upper()


# Qué hace: Crea el círculo rojo palpitante en la esquina del botón de pausa y el aviso en el menú pausa.
# Para qué sirve: Notificar al jugador que su inventario está lleno sin saturar el combate con mensajes ni sonidos.
# Cómo funciona: Reinicia la bandera de nivel en GestorGlobal, añade un Panel circular con Tween en bucle y un Label oculto en MenuPausa.
func _configurar_notificacion_inventario_pausa() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null:
		if gestor.has_method("reiniciar_notificacion_inventario_nivel"):
			gestor.reiniciar_notificacion_inventario_nivel()
		if gestor.has_signal("notificacion_inventario_lleno_cambiada"):
			if not gestor.notificacion_inventario_lleno_cambiada.is_connected(_al_cambiar_notificacion_inventario):
				gestor.notificacion_inventario_lleno_cambiada.connect(_al_cambiar_notificacion_inventario)

	if boton_pausa != null and _indicador_notificacion_pausa == null:
		_indicador_notificacion_pausa = Panel.new()
		_indicador_notificacion_pausa.name = "IndicadorNotificacionInventario"
		_indicador_notificacion_pausa.custom_minimum_size = Vector2(12, 12)
		_indicador_notificacion_pausa.size = Vector2(12, 12)
		_indicador_notificacion_pausa.pivot_offset = Vector2(6, 6)
		_indicador_notificacion_pausa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_indicador_notificacion_pausa.anchor_left = 1.0
		_indicador_notificacion_pausa.anchor_right = 1.0
		_indicador_notificacion_pausa.anchor_top = 0.0
		_indicador_notificacion_pausa.anchor_bottom = 0.0
		_indicador_notificacion_pausa.offset_left = -8.0
		_indicador_notificacion_pausa.offset_right = 4.0
		_indicador_notificacion_pausa.offset_top = -4.0
		_indicador_notificacion_pausa.offset_bottom = 8.0
		var st_circ := StyleBoxFlat.new()
		st_circ.bg_color = Color(0.98, 0.16, 0.18, 1.0)
		st_circ.border_color = Color(1.0, 0.85, 0.85, 0.95)
		st_circ.set_border_width_all(1)
		st_circ.set_corner_radius_all(6)
		_indicador_notificacion_pausa.add_theme_stylebox_override("panel", st_circ)
		_indicador_notificacion_pausa.visible = false
		boton_pausa.add_child(_indicador_notificacion_pausa)

	if etiqueta_nivel_pausa != null and etiqueta_nivel_pausa.get_parent() != null and _etiqueta_aviso_inventario_pausa == null:
		var cont_v := etiqueta_nivel_pausa.get_parent()
		_etiqueta_aviso_inventario_pausa = Label.new()
		_etiqueta_aviso_inventario_pausa.name = "AvisoInventarioLlenoPausa"
		_etiqueta_aviso_inventario_pausa.text = tr("pause_inventory_full")
		_etiqueta_aviso_inventario_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_etiqueta_aviso_inventario_pausa.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_etiqueta_aviso_inventario_pausa.custom_minimum_size = Vector2(260, 0)
		_etiqueta_aviso_inventario_pausa.add_theme_font_size_override("font_size", 11)
		_etiqueta_aviso_inventario_pausa.add_theme_color_override("font_color", Color(1.0, 0.45, 0.36, 1.0))
		_etiqueta_aviso_inventario_pausa.add_theme_color_override("font_outline_color", Color(0.15, 0.02, 0.02, 0.95))
		_etiqueta_aviso_inventario_pausa.add_theme_constant_override("outline_size", 2)
		_etiqueta_aviso_inventario_pausa.visible = false
		cont_v.add_child(_etiqueta_aviso_inventario_pausa)
		cont_v.move_child(_etiqueta_aviso_inventario_pausa, etiqueta_nivel_pausa.get_index() + 1)

	_actualizar_notificacion_inventario_pausa()


func _al_cambiar_notificacion_inventario(_activa: bool) -> void:
	_actualizar_notificacion_inventario_pausa()


func _al_actualizar_inventario_pausa() -> void:
	var inv_global = get_node_or_null("/root/GlobalInventory")
	var gestor = get_node_or_null("/root/GestorGlobal")
	if inv_global != null and inv_global.has_method("esta_inventario_lleno") and not inv_global.esta_inventario_lleno():
		if gestor != null and gestor.has_method("limpiar_notificacion_inventario_lleno"):
			gestor.limpiar_notificacion_inventario_lleno()
	_actualizar_notificacion_inventario_pausa()


func _actualizar_notificacion_inventario_pausa() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	var inv_global = get_node_or_null("/root/GlobalInventory")
	var esta_lleno: bool = (inv_global != null and inv_global.has_method("esta_inventario_lleno") and inv_global.esta_inventario_lleno())
	var activa: bool = (gestor != null and bool(gestor.notificacion_inventario_lleno_activa) and esta_lleno)

	if _etiqueta_aviso_inventario_pausa != null:
		_etiqueta_aviso_inventario_pausa.visible = activa

	if _indicador_notificacion_pausa != null:
		_indicador_notificacion_pausa.visible = activa
		if activa:
			if _tween_pulso_pausa == null or not _tween_pulso_pausa.is_valid():
				_indicador_notificacion_pausa.scale = Vector2.ONE
				_indicador_notificacion_pausa.modulate.a = 1.0
				_tween_pulso_pausa = _indicador_notificacion_pausa.create_tween()
				_tween_pulso_pausa.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				_tween_pulso_pausa.set_loops()
				_tween_pulso_pausa.tween_property(_indicador_notificacion_pausa, "scale", Vector2(1.32, 1.32), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				_tween_pulso_pausa.parallel().tween_property(_indicador_notificacion_pausa, "modulate:a", 0.65, 0.45)
				_tween_pulso_pausa.tween_property(_indicador_notificacion_pausa, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				_tween_pulso_pausa.parallel().tween_property(_indicador_notificacion_pausa, "modulate:a", 1.0, 0.45)
		else:
			if _tween_pulso_pausa != null and _tween_pulso_pausa.is_valid():
				_tween_pulso_pausa.kill()
			_tween_pulso_pausa = null


func reanudar_juego() -> void:
	_tarjeta_pausa_fijada = null
	_ocultar_popup_tarjeta_pausa()
	if menu_pausa != null:
		menu_pausa.visible = false
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null:
		if gestor.has_method("reproducir_sfx_click"):
			gestor.reproducir_sfx_click()
		if gestor.has_method("restaurar_musica_batalla"):
			gestor.restaurar_musica_batalla(0.5)
	get_tree().paused = false
	print("[InterfazBatalla] Juego reanudado.")


func reiniciar_partida() -> void:
	# Aseguramos despausar antes de recargar la escena para evitar que la nueva instancia quede congelada:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("reproducir_sfx_click"):
		gestor.reproducir_sfx_click()
	get_tree().paused = false
	print("[InterfazBatalla] Reiniciando nivel actual...")
	get_tree().reload_current_scene()


func salir_al_menu_principal() -> void:
	# Despausamos y regresamos al menú principal descartando el progreso del combate actual:
	get_tree().paused = false
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null:
		if gestor.has_method("reproducir_sfx_click"):
			gestor.reproducir_sfx_click()
		if gestor.has_method("detener_musica_batalla"):
			gestor.detener_musica_batalla(false)
		if gestor.has_method("reiniciar_estado_partida"):
			gestor.reiniciar_estado_partida()
	print("[InterfazBatalla] Saliendo al Menú Principal descartando progreso...")
	get_tree().change_scene_to_file("res://escenas/MenuPrincipal.tscn")


func _actualizar_banners_idioma() -> void:
	if TranslationServer.get_locale().begins_with("en"):
		banner_victoria.texture = preload("res://sprites/UI/Banners/texto_victory.png")
		banner_derrota.texture = preload("res://sprites/UI/Banners/texto_defeat.png")
	else:
		banner_victoria.texture = preload("res://sprites/UI/Banners/texto_victoria.png")
		banner_derrota.texture = preload("res://sprites/UI/Banners/texto_derrota.png")


# ==============================================================================
# SECUENCIA DE VICTORIA VISUAL: mostrar_victoria_y_fundido(...)
# ==============================================================================
# Qué hace:
# Muestra el texto central "¡VICTORIA!" con animación, oscurece la pantalla de fondo,
# despliega el botín ganado (items obtenidos, XP ganada y monedas ATP) y ofrece un botón
# "CONTINUAR" interactivo para que el jugador decida cuándo avanzar al siguiente nivel.
func mostrar_victoria_y_fundido(
	duracion_fade: float,
	callback_al_terminar: Callable,
	items_otorgados: Array = [],
	xp_ganada: int = 0,
	monedas_ganadas: int = 0,
	items_descartados_por_lleno: int = 0,
	evoluciones_desbloqueadas: Array = []
) -> void:
	_actualizar_banners_idioma()
	victoria_activa = true
	_callback_transicion_nivel = callback_al_terminar

	if boton_pausa != null:
		boton_pausa.visible = false
	if _contenedor_frenesi != null:
		_contenedor_frenesi.visible = false
	if menu_pausa != null:
		menu_pausa.visible = false

	if contenedor_victoria != null:
		contenedor_victoria.visible = true

	# Inicializamos todos los elementos de la ventana de victoria invisibles
	var nodo_banner_o_etiqueta: Control = banner_victoria if banner_victoria != null else etiqueta_victoria
	if nodo_banner_o_etiqueta != null:
		nodo_banner_o_etiqueta.visible = false
		nodo_banner_o_etiqueta.modulate.a = 0.0
	if panel_recompensas != null:
		panel_recompensas.visible = false
		panel_recompensas.modulate.a = 0.0
	if boton_continuar_victoria != null:
		boton_continuar_victoria.visible = false
		boton_continuar_victoria.modulate.a = 0.0

	# 1. Atenuación / oscurecimiento suave y progresivo de la pantalla
	# Permite ver a los héroes caminando lento hacia la derecha durante 2.5 segundos mientras se atenúa
	var tiempo_espera_marcha: float = 2.5
	var tiempo_fade_oscuro: float = 2.0
	if fundido_negro != null:
		fundido_negro.visible = true
		fundido_negro.modulate.a = 0.0
		var tween_fade: Tween = create_tween()
		tween_fade.tween_interval(0.5)
		tween_fade.tween_property(fundido_negro, "modulate:a", 1.0, tiempo_espera_marcha + tiempo_fade_oscuro).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# 2. Poblar datos del panel de recompensas
	_poblar_panel_victoria(items_otorgados, xp_ganada, monedas_ganadas, items_descartados_por_lleno, evoluciones_desbloqueadas)

	# 3. Tras caminar los héroes y atenuarse la pantalla, desplegar la ventana de victoria
	var tw_mostrar_ui: Tween = create_tween()
	tw_mostrar_ui.tween_interval(tiempo_espera_marcha + 0.6)
	tw_mostrar_ui.tween_callback(func():
		# Animación de entrada del Banner "¡VICTORIA!"
		if nodo_banner_o_etiqueta != null:
			nodo_banner_o_etiqueta.visible = true
			nodo_banner_o_etiqueta.scale = Vector2(0.7, 0.7)
			nodo_banner_o_etiqueta.pivot_offset = nodo_banner_o_etiqueta.size * 0.5
			var tween_texto: Tween = create_tween().set_parallel(true)
			tween_texto.tween_property(nodo_banner_o_etiqueta, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween_texto.tween_property(nodo_banner_o_etiqueta, "scale", Vector2(1.05, 1.05), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		# Despliegue del panel de recompensas
		if panel_recompensas != null:
			panel_recompensas.visible = true
			var tw_panel = create_tween()
			tw_panel.tween_property(panel_recompensas, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		# Despliegue del botón Continuar
		if boton_continuar_victoria != null:
			boton_continuar_victoria.visible = true
			if not boton_continuar_victoria.pressed.is_connected(_al_pulsar_continuar_victoria):
				boton_continuar_victoria.pressed.connect(_al_pulsar_continuar_victoria)
			var tw_btn = create_tween()
			tw_btn.tween_interval(0.3)
			tw_btn.tween_property(boton_continuar_victoria, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)


# ==============================================================================
# SECUENCIA DE DERROTA VISUAL: mostrar_derrota_y_fundido()
# ==============================================================================
# Qué hace:
# Despliega la ventana de Derrota con el banner estilizado "DERROTA", oscurece
# el fondo con un matiz carmesí sombrío y presenta únicamente dos opciones:
# 1. "REINTENTAR NIVEL" (reiniciar_partida)
# 2. "MENÚ PRINCIPAL" (salir_al_menu_principal)
func mostrar_derrota_y_fundido(duracion_fade: float = 1.0) -> void:
	_actualizar_banners_idioma()
	derrota_activa = true

	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("reproducir_sfx_derrota"):
		gestor.reproducir_sfx_derrota()

	if boton_pausa != null:
		boton_pausa.visible = false
	if _contenedor_frenesi != null:
		_contenedor_frenesi.visible = false
	if menu_pausa != null:
		menu_pausa.visible = false

	if contenedor_derrota != null:
		contenedor_derrota.visible = true

	# Conexión de botones de derrota
	if boton_reiniciar_derrota != null and not boton_reiniciar_derrota.pressed.is_connected(reiniciar_partida):
		boton_reiniciar_derrota.pressed.connect(reiniciar_partida)
	if boton_salir_derrota != null and not boton_salir_derrota.pressed.is_connected(salir_al_menu_principal):
		boton_salir_derrota.pressed.connect(salir_al_menu_principal)

	# 1. Animación del banner "DERROTA"
	if banner_derrota != null:
		banner_derrota.modulate.a = 0.0
		banner_derrota.scale = Vector2(0.65, 0.65)
		banner_derrota.pivot_offset = banner_derrota.size * 0.5

		var tween_banner: Tween = create_tween().set_parallel(true)
		tween_banner.tween_property(banner_derrota, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween_banner.tween_property(banner_derrota, "scale", Vector2(1.0, 1.0), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 2. Fundido oscuro
	if fundido_negro_derrota != null:
		fundido_negro_derrota.modulate.a = 0.0
		var tween_fade: Tween = create_tween()
		tween_fade.tween_interval(0.2)
		tween_fade.tween_property(fundido_negro_derrota, "modulate:a", 1.0, duracion_fade).set_trans(Tween.TRANS_LINEAR)

	# 3. Aparición suave del panel de opciones (Reintentar / Menú Principal)
	if panel_derrota != null:
		panel_derrota.modulate.a = 0.0
		var tw_panel = create_tween()
		tw_panel.tween_interval(0.5)
		tw_panel.tween_property(panel_derrota, "modulate:a", 1.0, 0.5)

	# 4. Consejo táctico en la 3.ª derrota consecutiva en el mismo nivel
	var nivel_actual: int = 1
	var escena_actual = get_tree().current_scene
	if escena_actual != null and "numero_nivel_actual" in escena_actual:
		nivel_actual = int(escena_actual.numero_nivel_actual)
	if gestor != null and gestor.has_method("registrar_derrota_nivel"):
		if bool(gestor.call("registrar_derrota_nivel", nivel_actual)):
			_mostrar_consejo_derrota()


func _mostrar_consejo_derrota() -> void:
	if contenedor_derrota == null:
		return
	var existente = contenedor_derrota.get_node_or_null("PanelConsejoTactico")
	if existente != null:
		existente.queue_free()

	var panel := PanelContainer.new()
	panel.name = "PanelConsejoTactico"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -330.0
	panel.offset_right = 330.0
	panel.offset_top = -145.0
	panel.offset_bottom = -35.0

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.16, 0.24, 0.94)
	estilo.border_color = Color(0.32, 0.82, 0.92, 0.95)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(10)
	estilo.content_margin_left = 18
	estilo.content_margin_right = 18
	estilo.content_margin_top = 12
	estilo.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", estilo)

	var lbl := Label.new()
	lbl.text = tr("defeat_tactical_advice")
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0, 1.0))
	panel.add_child(lbl)

	panel.modulate.a = 0.0
	contenedor_derrota.add_child(panel)
	var tw := create_tween()
	tw.tween_interval(0.75)
	tw.tween_property(panel, "modulate:a", 1.0, 0.45)


## Llena el panel de victoria con los sprites de los items, icono de XP y monedas
func _poblar_panel_victoria(items: Array, xp: int, monedas: int, items_descartados_por_lleno: int = 0, evoluciones_desbloqueadas: Array = []) -> void:
	# Cargar icono de XP
	if icono_xp_victoria != null and icono_xp_victoria.texture == null:
		var ruta_xp = "res://sprites/UI/icono_xp.png"
		if ResourceLoader.exists(ruta_xp):
			icono_xp_victoria.texture = load(ruta_xp)

	if etiqueta_xp_victoria != null:
		etiqueta_xp_victoria.text = "+%d XP" % xp

	# Cargar icono de monedas ATP
	if icono_moneda_victoria != null and icono_moneda_victoria.texture == null:
		var ruta_moneda = "res://sprites/Items/Moneda/chispa_atp.png"
		if ResourceLoader.exists(ruta_moneda):
			icono_moneda_victoria.texture = load(ruta_moneda)

	if etiqueta_monedas_victoria != null:
		etiqueta_monedas_victoria.text = "+%d ATP" % monedas

	# Cargar sprites de los items (sin texto, solo su sprite)
	if contenedor_items_victoria != null:
		for hijo in contenedor_items_victoria.get_children():
			hijo.queue_free()

		# Si el inventario estaba lleno y no se pudieron guardar algunos o todos los ítems
		if items_descartados_por_lleno > 0:
			var lbl_aviso_lleno: Label = Label.new()
			lbl_aviso_lleno.name = "AvisoInventarioLleno"
			lbl_aviso_lleno.text = tr("battle_inventory_full_discarded") % items_descartados_por_lleno
			lbl_aviso_lleno.add_theme_font_size_override("font_size", 11)
			lbl_aviso_lleno.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
			lbl_aviso_lleno.add_theme_constant_override("outline_size", 2)
			lbl_aviso_lleno.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.05))
			lbl_aviso_lleno.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			contenedor_items_victoria.add_child(lbl_aviso_lleno)

		for it in items:
			var rect_item: TextureRect = TextureRect.new()
			rect_item.custom_minimum_size = Vector2(40, 40)
			rect_item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect_item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rect_item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

			if it is Item and it.icono != null:
				rect_item.texture = it.icono
				rect_item.material = Item.crear_material_rareza(it.rareza)
			elif it is Item:
				var ruta_ic = "res://sprites/Items/Iconos/%s.png" % it.id
				if ResourceLoader.exists(ruta_ic):
					rect_item.texture = load(ruta_ic)
				rect_item.material = Item.crear_material_rareza(it.rareza)

			# Marco decorativo con el color de la rareza
			var marco: PanelContainer = PanelContainer.new()
			var estilo: StyleBoxFlat = StyleBoxFlat.new()
			var col_borde: Color = Color(0.7, 0.7, 0.7, 0.8)
			if it is Item:
				match it.rareza:
					Item.Rareza.COMUN:
						col_borde = Color(0.7, 0.75, 0.8, 0.9)
					Item.Rareza.RARO:
						col_borde = Color(0.2, 0.6, 1.0, 0.95)
					Item.Rareza.EPICO:
						col_borde = Color(0.75, 0.25, 0.95, 0.95)
					Item.Rareza.LEGENDARIO:
						col_borde = Color(1.0, 0.8, 0.15, 1.0)
					Item.Rareza.RELIQUIA:
						col_borde = Color(1.0, 0.22, 0.58, 1.0)
			estilo.bg_color = Color(0.08, 0.12, 0.18, 0.85)
			estilo.border_color = col_borde
			estilo.border_width_bottom = 2
			estilo.border_width_top = 2
			estilo.border_width_left = 2
			estilo.border_width_right = 2
			estilo.corner_radius_bottom_left = 6
			estilo.corner_radius_bottom_right = 6
			estilo.corner_radius_top_left = 6
			estilo.corner_radius_top_right = 6
			marco.add_theme_stylebox_override("panel", estilo)

			var margen: MarginContainer = MarginContainer.new()
			margen.add_theme_constant_override("margin_left", 4)
			margen.add_theme_constant_override("margin_right", 4)
			margen.add_theme_constant_override("margin_top", 4)
			margen.add_theme_constant_override("margin_bottom", 4)
			margen.add_child(rect_item)
			marco.add_child(margen)

			contenedor_items_victoria.add_child(marco)

	# Evoluciones de pasivas y 2.ª habilidad desbloqueadas en Modo Historia
	var vbox_recompensas: VBoxContainer = panel_recompensas.get_node_or_null("MargenRecompensas/VBoxRecompensas") as VBoxContainer if panel_recompensas != null else null
	if vbox_recompensas != null:
		var evo_prev: Node = vbox_recompensas.get_node_or_null("EvolucionesDesbloqueadasVictoria")
		if evo_prev != null:
			evo_prev.queue_free()
	if panel_recompensas != null:
		panel_recompensas.offset_left = -220.0
		panel_recompensas.offset_right = 220.0
		panel_recompensas.offset_top = -65.0
		panel_recompensas.offset_bottom = 145.0
	if vbox_recompensas != null and not evoluciones_desbloqueadas.is_empty():
		_agregar_evoluciones_desbloqueadas_victoria(vbox_recompensas, evoluciones_desbloqueadas)


func _extraer_nombre_evolucion_victoria(clave_titulo: String) -> String:
	var texto: String = tr(clave_titulo)
	var idx: int = texto.find(":")
	if idx != -1:
		return texto.substr(idx + 1).strip_edges()
	return texto.strip_edges()


func _agregar_evoluciones_desbloqueadas_victoria(contenedor: VBoxContainer, tiers_desbloqueados: Array) -> void:
	var heroes_info: Array[Dictionary] = [
		{"id": "lyra", "nombre": "Lyra", "color": Color(1.0, 0.38, 0.82, 1.0)},
		{"id": "macrofago", "nombre": "Phagos", "color": Color(0.30, 0.90, 1.0, 1.0)},
		{"id": "dendritica", "nombre": "Aura", "color": Color(0.42, 1.0, 0.58, 1.0)}
	]
	var datos_por_tier: Dictionary = {
		"pasiva_1": {
			"lyra": {"icono": "res://sprites/UI/Habilidades/icono_pasiva_lyra_maestria.png", "titulo_key": "hero_evo_lyra_p1_title"},
			"macrofago": {"icono": "res://sprites/UI/Habilidades/icono_pasiva_phagos_regeneracion.png", "titulo_key": "hero_evo_phagos_p1_title"},
			"dendritica": {"icono": "res://sprites/UI/Habilidades/icono_pasiva_expansion_aura.png", "titulo_key": "hero_evo_aura_p1_title"}
		},
		"pasiva_2": {
			"lyra": {"icono": "res://sprites/UI/Habilidades/icono_pasiva_lyra_supervivencia.png", "titulo_key": "hero_evo_lyra_p2_title"},
			"macrofago": {"icono": "res://sprites/UI/Habilidades/icono_pasiva_phagos_contraataque.png", "titulo_key": "hero_evo_phagos_p2_title"},
			"dendritica": {"icono": "res://sprites/UI/Habilidades/icono_pasiva_aura_vulnerabilidad.png", "titulo_key": "hero_evo_aura_p2_title"}
		},
		"segunda_activable": {
			"lyra": {"icono": "res://sprites/UI/Habilidades/icono_rafaga.png", "titulo_key": "hero_evo_lyra_a2_title"},
			"macrofago": {"icono": "res://sprites/UI/Habilidades/icono_provocar.png", "titulo_key": "hero_evo_phagos_a2_title"},
			"dendritica": {"icono": "res://sprites/UI/Habilidades/icono_resonancia_escudo.png", "titulo_key": "hero_evo_aura_a2_title"}
		}
	}

	var tiers_validos: Array[String] = []
	for tier_raw in tiers_desbloqueados:
		var tier: String = str(tier_raw)
		if datos_por_tier.has(tier) and not (tier in tiers_validos):
			tiers_validos.append(tier)
	if tiers_validos.is_empty():
		return

	if panel_recompensas != null:
		if tiers_validos.size() == 1:
			panel_recompensas.offset_left = -330.0
			panel_recompensas.offset_right = 330.0
			panel_recompensas.offset_top = -140.0
			panel_recompensas.offset_bottom = 160.0
		else:
			panel_recompensas.offset_left = -370.0
			panel_recompensas.offset_right = 370.0
			panel_recompensas.offset_top = -148.0
			panel_recompensas.offset_bottom = 162.0

	var seccion_evos := VBoxContainer.new()
	seccion_evos.name = "EvolucionesDesbloqueadasVictoria"
	seccion_evos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seccion_evos.add_theme_constant_override("separation", 6)
	contenedor.add_child(seccion_evos)

	var separador := HSeparator.new()
	separador.modulate = Color(1.0, 0.88, 0.30, 0.55)
	seccion_evos.add_child(separador)

	var titulo := Label.new()
	titulo.text = tr("surv_evo_unlocked_title")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 14)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30, 1.0))
	seccion_evos.add_child(titulo)

	var contenedor_filas := VBoxContainer.new()
	contenedor_filas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenedor_filas.add_theme_constant_override("separation", 8)

	if tiers_validos.size() > 1:
		var scroll := ScrollContainer.new()
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.custom_minimum_size = Vector2(0, 118)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.add_child(contenedor_filas)
		var script_scroll_tactil := load("res://scripts/ScrollTactil.gd")
		if script_scroll_tactil != null and script_scroll_tactil.has_method("adjuntar"):
			script_scroll_tactil.adjuntar(scroll)
		seccion_evos.add_child(scroll)
	else:
		seccion_evos.add_child(contenedor_filas)

	for tier in tiers_validos:
		var datos_tier: Dictionary = datos_por_tier[tier]
		var fila_iconos := HBoxContainer.new()
		fila_iconos.alignment = BoxContainer.ALIGNMENT_CENTER
		fila_iconos.add_theme_constant_override("separation", 18)
		contenedor_filas.add_child(fila_iconos)

		for h_info in heroes_info:
			var id_heroe: String = str(h_info["id"])
			if not datos_tier.has(id_heroe):
				continue
			var datos_evo: Dictionary = datos_tier[id_heroe]
			var color_heroe: Color = h_info["color"]

			var tarjeta := VBoxContainer.new()
			tarjeta.alignment = BoxContainer.ALIGNMENT_BEGIN
			tarjeta.custom_minimum_size = Vector2(160, 0)
			tarjeta.add_theme_constant_override("separation", 4)
			fila_iconos.add_child(tarjeta)

			var marco_icono := PanelContainer.new()
			marco_icono.custom_minimum_size = Vector2(54, 54)
			marco_icono.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			var estilo_icono := StyleBoxFlat.new()
			estilo_icono.bg_color = Color(0.05, 0.08, 0.14, 1.0)
			estilo_icono.border_color = color_heroe
			estilo_icono.set_border_width_all(3)
			estilo_icono.set_corner_radius_all(8)
			estilo_icono.set_content_margin_all(5)
			estilo_icono.shadow_color = Color(color_heroe.r, color_heroe.g, color_heroe.b, 0.90)
			estilo_icono.shadow_size = 8
			marco_icono.add_theme_stylebox_override("panel", estilo_icono)
			tarjeta.add_child(marco_icono)

			var icono_pasiva := TextureRect.new()
			icono_pasiva.custom_minimum_size = Vector2(40, 40)
			icono_pasiva.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icono_pasiva.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var ruta_icono: String = str(datos_evo.get("icono", ""))
			if ruta_icono != "" and ResourceLoader.exists(ruta_icono):
				icono_pasiva.texture = load(ruta_icono) as Texture2D
			marco_icono.add_child(icono_pasiva)

			var lbl_nombre_evo := Label.new()
			lbl_nombre_evo.text = _extraer_nombre_evolucion_victoria(str(datos_evo.get("titulo_key", "")))
			lbl_nombre_evo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_nombre_evo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl_nombre_evo.add_theme_font_size_override("font_size", 11)
			lbl_nombre_evo.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
			tarjeta.add_child(lbl_nombre_evo)

			var lbl_heroe := Label.new()
			lbl_heroe.text = str(h_info["nombre"])
			lbl_heroe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_heroe.add_theme_font_size_override("font_size", 10)
			lbl_heroe.add_theme_color_override("font_color", color_heroe)
			tarjeta.add_child(lbl_heroe)

			var pulso_borde := marco_icono.create_tween().set_loops()
			pulso_borde.tween_property(estilo_icono, "shadow_size", 15, 0.65).set_trans(Tween.TRANS_SINE)
			pulso_borde.tween_property(estilo_icono, "shadow_size", 8, 0.65).set_trans(Tween.TRANS_SINE)
			var pulso_icono := icono_pasiva.create_tween().set_loops()
			pulso_icono.tween_property(icono_pasiva, "modulate", Color(1.22, 1.22, 1.22, 1.0), 0.65).set_trans(Tween.TRANS_SINE)
			pulso_icono.tween_property(icono_pasiva, "modulate", Color.WHITE, 0.65).set_trans(Tween.TRANS_SINE)


## Invocado cuando el usuario pulsa el botón CONTINUAR
func _al_pulsar_continuar_victoria() -> void:
	if boton_continuar_victoria != null:
		boton_continuar_victoria.disabled = true
	if _callback_transicion_nivel.is_valid():
		_callback_transicion_nivel.call()


func _al_actualizar_monedas_hud(_nuevo_total: int) -> void:
	_actualizar_contador_monedas_hud()


func _actualizar_contador_monedas_hud() -> void:
	var inv_global = get_node_or_null("/root/GlobalInventory")
	if inv_global == null:
		return
	if etiqueta_moneda_hud != null:
		etiqueta_moneda_hud.text = "%d ATP" % inv_global.monedas_atp
	if icono_moneda_hud != null and icono_moneda_hud.texture == null:
		var ruta = "res://sprites/Items/Moneda/chispa_atp.png"
		if ResourceLoader.exists(ruta):
			icono_moneda_hud.texture = load(ruta)


func _agregar_etiquetas_teclas_pc() -> void:
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return

	var teclas_heroes: Array[String] = ["1", "2", "3"]
	var teclas_hab_1: Array[String] = ["Q", "W", "E"]
	var teclas_hab_2: Array[String] = ["A", "S", "D"]

	for i in range(min(lista_botones_heroes.size(), teclas_heroes.size())):
		_crear_etiqueta_tecla(lista_botones_heroes[i], teclas_heroes[i], 15)
	for i in range(min(lista_botones_hab_1.size(), teclas_hab_1.size())):
		_crear_etiqueta_tecla(lista_botones_hab_1[i], teclas_hab_1[i], 13)
	for i in range(min(lista_botones_hab_2.size(), teclas_hab_2.size())):
		_crear_etiqueta_tecla(lista_botones_hab_2[i], teclas_hab_2[i], 13)


func _crear_etiqueta_tecla(boton: Control, texto: String, tam_fuente: int) -> void:
	if boton == null:
		return
	var lbl := Label.new()
	lbl.text = texto
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", tam_fuente)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.25, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = Vector2(3, 1)
	boton.add_child(lbl)


# ==============================================================================
# UI DE FRENESÍ CELULAR: _crear_ui_frenesi_celular() y actualizar_frenesi_celular()
# ==============================================================================
# Qué hace:
# Construye las 3 barras individuales debajo de cada retrato y el botón activable
# de Frenesí celular con su barra tricolor debajo del bloque de tarjetas.
#
# Para qué sirve en el contexto del juego:
# Mostrar de forma clara cuánta energía tiene acumulada cada héroe (morado Lyra,
# azul Phagos, verde Aura) y cuándo está listo el poder (recarga + >=1 héroe al 100%).
#
# Cómo funciona:
# 1. Añade una ProgressBar delgada en cada ColumnaAvatar (1, 2 y 3).
# 2. Expande el margen derecho y añade ContenedorFrenesiCelular al final de
#    ContenedorVerticalTarjetas con BotonFrenesiCelular y BarraFrenesiTricolor.
func _crear_ui_frenesi_celular() -> void:
	var colores_heroes: Array[Color] = [
		Color(0.85, 0.28, 1.0, 0.95), # Lyra morado neón
		Color(0.22, 0.78, 1.0, 0.95), # Phagos azul neón
		Color(0.28, 0.98, 0.52, 0.95) # Aura verde neón
	]
	var columnas_avatar: Array[VBoxContainer] = [columna_avatar_1, columna_avatar_2, columna_avatar_3]
	_barras_frenesi_avatares.clear()

	for i in range(columnas_avatar.size()):
		var col: VBoxContainer = columnas_avatar[i]
		if col == null:
			_barras_frenesi_avatares.append(null)
			continue
		var barra := ProgressBar.new()
		barra.name = "BarraFrenesiAvatar%d" % (i + 1)
		barra.custom_minimum_size = Vector2(76, 5)
		barra.max_value = 100.0
		barra.value = 100.0
		barra.show_percentage = false
		barra.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var estilo_bg := StyleBoxFlat.new()
		estilo_bg.bg_color = Color(0.05, 0.06, 0.10, 0.85)
		estilo_bg.set_corner_radius_all(2)
		barra.add_theme_stylebox_override("background", estilo_bg)

		var estilo_fill := StyleBoxFlat.new()
		estilo_fill.bg_color = colores_heroes[i]
		estilo_fill.set_corner_radius_all(2)
		barra.add_theme_stylebox_override("fill", estilo_fill)

		col.add_child(barra)
		_barras_frenesi_avatares.append(barra)

	var margen_der := get_node_or_null("ControlRaiz/MargenSuperiorDerecho") as MarginContainer
	if margen_der != null:
		margen_der.offset_bottom = 470.0

	var cont_tarjetas := get_node_or_null("ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas") as VBoxContainer
	if cont_tarjetas == null:
		return

	_contenedor_frenesi = VBoxContainer.new()
	_contenedor_frenesi.name = "ContenedorFrenesiCelular"
	_contenedor_frenesi.size_flags_horizontal = Control.SIZE_SHRINK_END
	_contenedor_frenesi.mouse_filter = Control.MOUSE_FILTER_PASS
	_contenedor_frenesi.add_theme_constant_override("separation", 4)
	cont_tarjetas.add_child(_contenedor_frenesi)
	var arbol_ini: SceneTree = get_tree()
	var esc_ini := arbol_ini.current_scene if arbol_ini != null else null
	if esc_ini != null and "numero_nivel_actual" in esc_ini and int(esc_ini.get("numero_nivel_actual")) in [1, 2]:
		establecer_frenesi_visible(false)

	_boton_frenesi = Button.new()
	_boton_frenesi.name = "BotonFrenesiCelular"
	var es_movil_fren_ini: bool = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	_boton_frenesi.custom_minimum_size = Vector2(150, 62) if es_movil_fren_ini else Vector2(118, 48)
	_boton_frenesi.focus_mode = Control.FOCUS_NONE
	if ResourceLoader.exists(RUTA_ICONO_FRENESI):
		_boton_frenesi.icon = load(RUTA_ICONO_FRENESI) as Texture2D
	_boton_frenesi.expand_icon = true
	_boton_frenesi.text = "" if es_movil_fren_ini else "R"
	if es_movil_fren_ini:
		_boton_frenesi.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boton_frenesi.tooltip_text = "Frenesí celular (R): Requiere recarga de 40s y al menos 1 barra llena (morado/azul/verde). Solo participan héroes vivos y activos al 100%."
	_boton_frenesi.add_theme_color_override("font_color", Color(0.65, 0.95, 1.0, 1.0))

	var st_btn := StyleBoxFlat.new()
	st_btn.bg_color = Color(0.08, 0.05, 0.16, 0.94)
	st_btn.border_color = Color(0.45, 0.85, 1.0, 0.95)
	st_btn.set_border_width_all(2)
	st_btn.set_corner_radius_all(10)
	st_btn.content_margin_left = 8.0
	st_btn.content_margin_right = 8.0
	st_btn.content_margin_top = 4.0
	st_btn.content_margin_bottom = 4.0
	_boton_frenesi.add_theme_stylebox_override("normal", st_btn)
	_boton_frenesi.add_theme_stylebox_override("pressed", st_btn)
	_boton_frenesi.add_theme_stylebox_override("hover", st_btn)
	_boton_frenesi.add_theme_stylebox_override("disabled", st_btn)

	_boton_frenesi.pressed.connect(func():
		var gestor = get_node_or_null("/root/GestorGlobal")
		if gestor != null and gestor.has_method("reproducir_sfx_click"):
			gestor.reproducir_sfx_click()
		frenesi_celular_solicitado.emit()
	)
	_boton_frenesi.mouse_entered.connect(_al_hover_boton)
	_contenedor_frenesi.add_child(_boton_frenesi)

	var hbox_tricolor := HBoxContainer.new()
	hbox_tricolor.name = "BarraFrenesiTricolor"
	hbox_tricolor.custom_minimum_size = Vector2(118, 10)
	hbox_tricolor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox_tricolor.add_theme_constant_override("separation", 2)
	_contenedor_frenesi.add_child(hbox_tricolor)

	_barras_frenesi_totales.clear()
	for i in range(3):
		var sub_barra := ProgressBar.new()
		sub_barra.name = "BarraFrenesiTotal%d" % i
		sub_barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sub_barra.size_flags_vertical = Control.SIZE_FILL
		sub_barra.max_value = 100.0
		sub_barra.value = 100.0
		sub_barra.show_percentage = false
		sub_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var st_sub_bg := StyleBoxFlat.new()
		st_sub_bg.bg_color = Color(0.05, 0.06, 0.10, 0.88)
		st_sub_bg.set_corner_radius_all(3)
		sub_barra.add_theme_stylebox_override("background", st_sub_bg)

		var st_sub_fill := StyleBoxFlat.new()
		st_sub_fill.bg_color = colores_heroes[i]
		st_sub_fill.set_corner_radius_all(3)
		sub_barra.add_theme_stylebox_override("fill", st_sub_fill)

		hbox_tricolor.add_child(sub_barra)
		_barras_frenesi_totales.append(sub_barra)


func establecer_frenesi_visible(mostrar: bool) -> void:
	if _contenedor_frenesi != null:
		_contenedor_frenesi.visible = mostrar
		if mostrar:
			var cont_t := get_node_or_null("ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas") as Container
			if cont_t != null:
				cont_t.queue_sort()
			_contenedor_frenesi.queue_sort()
	for b in _barras_frenesi_avatares:
		if b != null:
			b.visible = mostrar


# Qué hace: Actualiza las barras de carga por héroe, la barra tricolor y el botón de Frenesí celular.
# Para qué sirve: Sincronizar la lógica del nivel con el estado visual del HUD.
# Cómo funciona: Asigna los porcentajes (0 si el héroe está caído/inactivo), muestra la recarga de 40s y habilita el botón si procede.
func actualizar_frenesi_celular(cargas: Array[float], activos: Array[bool], cooldown_restante: float, en_curso: bool) -> void:
	var hay_participante := false
	for i in range(3):
		var activo: bool = i < activos.size() and activos[i]
		var valor: float = cargas[i] if (activo and i < cargas.size()) else 0.0
		if activo and valor >= 100.0:
			hay_participante = true
		if i < _barras_frenesi_avatares.size() and _barras_frenesi_avatares[i] != null:
			_barras_frenesi_avatares[i].value = valor
		if i < _barras_frenesi_totales.size() and _barras_frenesi_totales[i] != null:
			_barras_frenesi_totales[i].value = valor

	if _boton_frenesi != null:
		var listo: bool = hay_participante and cooldown_restante <= 0.0 and not en_curso and not victoria_activa and not derrota_activa
		_boton_frenesi.disabled = not listo
		var es_movil_fren: bool = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
		if cooldown_restante > 0.0:
			_boton_frenesi.text = ("%ds" % int(ceilf(cooldown_restante))) if es_movil_fren else ("R (%ds)" % int(ceilf(cooldown_restante)))
		else:
			_boton_frenesi.text = "" if es_movil_fren else "R"
		_boton_frenesi.modulate = Color(1.2, 1.35, 1.5, 1.0) if listo else Color(0.65, 0.70, 0.80, 0.78)
