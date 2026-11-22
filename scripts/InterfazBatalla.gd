# ==============================================================================
# SCRIPT DE LA INTERFAZ DE BATALLA: InterfazBatalla.gd
# ==============================================================================
# Este script controla el HUD y la interfaz gráfica de usuario en pantalla durante el combate.
# Hereda de CanvasLayer, dibujándose en una capa visual inmune a la cámara del juego.
# ==============================================================================
extends CanvasLayer

# --- DEFINICIÓN DE SEÑALES ---
# Qué hace: Comunica eventos de selección de personaje y órdenes directas de habilidades.
# Para qué sirve: Desacoplar la interfaz gráfica de la lógica interna de combate y nivel.
# Cómo funciona: Se emiten pasando la referencia o identificador inmutable del héroe o su ranura fija.
signal heroe_seleccionado_por_interfaz(indice_ranura: int)
signal habilidad_heroe_solicitada(indice_ranura: int)
signal activar_habilidad_solicitada()

# --- REFERENCIAS A NODOS HIJOS MEDIANTE @onready ---
# Qué hace: Obtiene accesos directos a los componentes de cada héroe en la esquina superior derecha.
# Para qué sirve: Cada fila contiene el icono de habilidad a la IZQUIERDA y el retrato a la DERECHA.

# Fila del Héroe 1 (Ranura 0 fija - Lyra):
@onready var fila_heroe_1: HBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1
@onready var panel_habilidad_1: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/PanelHabilidad1
@onready var boton_habilidad_1: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/PanelHabilidad1/BotonHabilidad1
@onready var sombreado_cooldown_1: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/PanelHabilidad1/SombreadoCooldown1
@onready var barra_cooldown_1: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/PanelHabilidad1/BarraCooldown1
@onready var etiqueta_cooldown_1: Label = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/PanelHabilidad1/EtiquetaCooldown1
@onready var columna_avatar_1: VBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaAvatar1
@onready var panel_retrato_1: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaAvatar1/PanelRetrato1
@onready var boton_heroe_1: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaAvatar1/PanelRetrato1/BotonHeroe1
@onready var marco_resalte_1: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaAvatar1/PanelRetrato1/MarcoResalte1
@onready var barra_vida_avatar_1: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe1/ColumnaAvatar1/BarraVidaAvatar1

# Fila del Héroe 2 (Ranura 1 fija - Phagos):
@onready var fila_heroe_2: HBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2
@onready var panel_habilidad_2: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/PanelHabilidad2
@onready var boton_habilidad_2: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/PanelHabilidad2/BotonHabilidad2
@onready var sombreado_cooldown_2: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/PanelHabilidad2/SombreadoCooldown2
@onready var barra_cooldown_2: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/PanelHabilidad2/BarraCooldown2
@onready var etiqueta_cooldown_2: Label = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/PanelHabilidad2/EtiquetaCooldown2
@onready var columna_avatar_2: VBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaAvatar2
@onready var panel_retrato_2: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaAvatar2/PanelRetrato2
@onready var boton_heroe_2: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaAvatar2/PanelRetrato2/BotonHeroe2
@onready var marco_resalte_2: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaAvatar2/PanelRetrato2/MarcoResalte2
@onready var barra_vida_avatar_2: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaAvatar2/BarraVidaAvatar2

# Fila del Héroe 3 (Ranura 2 fija - Aura):
@onready var fila_heroe_3: HBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3
@onready var panel_habilidad_3: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/PanelHabilidad3
@onready var boton_habilidad_3: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/PanelHabilidad3/BotonHabilidad3
@onready var sombreado_cooldown_3: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/PanelHabilidad3/SombreadoCooldown3
@onready var barra_cooldown_3: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/PanelHabilidad3/BarraCooldown3
@onready var etiqueta_cooldown_3: Label = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/PanelHabilidad3/EtiquetaCooldown3
@onready var columna_avatar_3: VBoxContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaAvatar3
@onready var panel_retrato_3: PanelContainer = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaAvatar3/PanelRetrato3
@onready var boton_heroe_3: Button = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaAvatar3/PanelRetrato3/BotonHeroe3
@onready var marco_resalte_3: Panel = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaAvatar3/PanelRetrato3/MarcoResalte3
@onready var barra_vida_avatar_3: ProgressBar = $ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe3/ColumnaAvatar3/BarraVidaAvatar3

# --- MENÚ DE PAUSA Y CONTROL ---
@onready var boton_pausa: Button = $ControlRaiz/MargenSuperiorIzquierdo/HBoxSuperiorIzquierdo/BotonPausa
@onready var icono_moneda_hud: TextureRect = %IconoMonedaHUD
@onready var etiqueta_moneda_hud: Label = %EtiquetaMonedaHUD
@onready var menu_pausa: ColorRect = $MenuPausa
@onready var etiqueta_nivel_pausa: Label = $MenuPausa/PanelCentral/MargenPanel/ContenedorVertical/EtiquetaNivelPausa
@onready var boton_reanudar: Button = $MenuPausa/PanelCentral/MargenPanel/ContenedorVertical/BotonReanudar
@onready var boton_reiniciar: Button = $MenuPausa/PanelCentral/MargenPanel/ContenedorVertical/BotonReiniciar
@onready var boton_salir_menu: Button = $MenuPausa/PanelCentral/MargenPanel/ContenedorVertical/BotonSalir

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
var lista_botones_habilidad: Array[Button] = []
var lista_sombreados: Array[Panel] = []
var lista_barras: Array[ProgressBar] = []
var lista_etiquetas: Array[Label] = []

# --- TEXTURAS PRECARGADAS DE AVATARES Y HABILIDADES ---
const TEXTURA_AVATAR_LYRA = preload("res://sprites/UI/Avatares/avatar_lyra.png")
const TEXTURA_AVATAR_PHAGOS = preload("res://sprites/UI/Avatares/avatar_phagos.png")
const TEXTURA_AVATAR_AURA = preload("res://sprites/UI/Avatares/avatar_aura.png")

const TEXTURA_HAB_DESATADA = preload("res://sprites/UI/Habilidades/icono_desatada.png")
const TEXTURA_HAB_RAFAGA = preload("res://sprites/UI/Habilidades/icono_rafaga.png")
const TEXTURA_HAB_ESCUDO = preload("res://sprites/UI/Habilidades/icono_escudo.png")
const TEXTURA_HAB_PROVOCAR = preload("res://sprites/UI/Habilidades/icono_provocar.png")
const TEXTURA_HAB_CURACION = preload("res://sprites/UI/Habilidades/icono_curacion.png")
const TEXTURA_HAB_EXPANSION = preload("res://sprites/UI/Habilidades/icono_expansion.png")
const TEXTURA_HAB_RESONANCIA = preload("res://sprites/UI/Habilidades/icono_resonancia_escudo.png")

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
# Para qué sirve: Inicializar la UI con los botones de habilidad al LADO IZQUIERDO de los retratos.
func _ready() -> void:
	lista_filas = [fila_heroe_1, fila_heroe_2, fila_heroe_3]
	lista_botones_heroes = [boton_heroe_1, boton_heroe_2, boton_heroe_3]
	lista_marcos = [marco_resalte_1, marco_resalte_2, marco_resalte_3]
	lista_barras_vida_avatar = [barra_vida_avatar_1, barra_vida_avatar_2, barra_vida_avatar_3]
	lista_botones_habilidad = [boton_habilidad_1, boton_habilidad_2, boton_habilidad_3]
	lista_sombreados = [sombreado_cooldown_1, sombreado_cooldown_2, sombreado_cooldown_3]
	lista_barras = [barra_cooldown_1, barra_cooldown_2, barra_cooldown_3]
	lista_etiquetas = [etiqueta_cooldown_1, etiqueta_cooldown_2, etiqueta_cooldown_3]

	# Asignar pivote al centro de los botones para efecto de escala / pulsación
	for boton_h in lista_botones_heroes:
		if boton_h != null:
			boton_h.pivot_offset = boton_h.custom_minimum_size / 2.0
	for boton_hab in lista_botones_habilidad:
		if boton_hab != null:
			boton_hab.pivot_offset = boton_hab.custom_minimum_size / 2.0

	# Conectamos las señales 'pressed' vinculadas a cada ranura fija:
	for ranura in range(lista_botones_heroes.size()):
		var boton_h: Button = lista_botones_heroes[ranura]
		if boton_h != null:
			boton_h.pressed.connect(_al_pulsar_boton_heroe.bind(ranura))

	# Conectamos las señales 'pressed' de los botones de habilidad (a la izquierda del retrato):
	for ranura in range(lista_botones_habilidad.size()):
		var boton_hab: Button = lista_botones_habilidad[ranura]
		if boton_hab != null:
			boton_hab.pressed.connect(_al_pulsar_boton_habilidad_directo.bind(ranura))

	# Conexión del menú de pausa:
	if boton_pausa != null:
		boton_pausa.pivot_offset = boton_pausa.custom_minimum_size / 2.0
		boton_pausa.pressed.connect(_al_pulsar_pausa)
	if boton_reanudar != null:
		boton_reanudar.pressed.connect(reanudar_juego)
	if boton_reiniciar != null:
		boton_reiniciar.pressed.connect(reiniciar_partida)
	if boton_salir_menu != null:
		boton_salir_menu.pressed.connect(salir_al_menu_principal)

	var inv_global = get_node_or_null("/root/GlobalInventory")
	if inv_global != null and inv_global.has_signal("monedas_atp_actualizadas"):
		inv_global.monedas_atp_actualizadas.connect(_al_actualizar_monedas_hud)
	_actualizar_contador_monedas_hud()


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
		var heroe: CharacterBody2D = heroes[i]
		if heroe != null and is_instance_valid(heroe):
			ranuras_heroes[i] = heroe
			if "id_heroe" in heroe:
				diccionario_heroes_por_id[heroe.id_heroe] = heroe
			if "nombre_heroe" in heroe:
				diccionario_heroes_por_id[heroe.nombre_heroe.to_lower()] = heroe

	print("[InterfazBatalla] Héroes vinculados en ranuras fijas e inmutables: ", ranuras_heroes)


# ==============================================================================
# NOTIFICACIÓN DE MUERTE DE HÉROE: notificar_muerte_heroe(heroe_instancia)
# ==============================================================================
# Qué hace:
# Desactiva visualmente los botones de la ranura de ese héroe específico sin desplazar las demás.
#
# Para qué sirve:
# Reflejar que el héroe ha caído: su retrato se atenúa en gris, su botón de habilidad se apaga,
# y las teclas asignadas a los héroes vivos siguen intactas.
func notificar_muerte_heroe(heroe_instancia: CharacterBody2D) -> void:
	for ranura in range(ranuras_heroes.size()):
		if ranuras_heroes[ranura] == heroe_instancia or ranuras_heroes[ranura] == null or not is_instance_valid(ranuras_heroes[ranura]):
			if ranuras_heroes[ranura] == heroe_instancia:
				# Dejamos la ranura inactiva de manera explícita:
				ranuras_heroes[ranura] = null

				# Desactivamos los botones de esta ranura fija:
				if ranura < lista_botones_heroes.size() and lista_botones_heroes[ranura] != null:
					lista_botones_heroes[ranura].disabled = true
					lista_botones_heroes[ranura].modulate = Color(0.4, 0.4, 0.4, 0.6)
				if ranura < lista_marcos.size() and lista_marcos[ranura] != null:
					lista_marcos[ranura].visible = false
				if ranura < lista_botones_habilidad.size() and lista_botones_habilidad[ranura] != null:
					lista_botones_habilidad[ranura].disabled = true
					lista_botones_habilidad[ranura].modulate = Color(0.3, 0.3, 0.3, 0.5)
				if ranura < lista_sombreados.size() and lista_sombreados[ranura] != null:
					lista_sombreados[ranura].visible = true
				if ranura < lista_etiquetas.size() and lista_etiquetas[ranura] != null:
					lista_etiquetas[ranura].visible = true
					lista_etiquetas[ranura].text = "CAÍDO"

				if ranura_seleccionada == ranura:
					ranura_seleccionada = -1

				print("[InterfazBatalla] Ranura fija ", ranura, " desactivada por baja del héroe. Las demás ranuras permanecen intactas.")


# ==============================================================================
# BUCLE DE PROCESAMIENTO: _process(delta)
# ==============================================================================
func _process(_delta: float) -> void:
	for ranura in range(lista_botones_habilidad.size()):
		actualizar_cooldown_ranura(ranura)


# ==============================================================================
# ACTUALIZACIÓN DE COOLDOWN POR RANURA FIJA: actualizar_cooldown_ranura(ranura)
# ==============================================================================
func actualizar_cooldown_ranura(ranura: int) -> void:
	if ranura < 0 or ranura >= lista_botones_habilidad.size():
		return

	var boton_hab: Button = lista_botones_habilidad[ranura]
	var sombra: Panel = lista_sombreados[ranura]
	var barra: ProgressBar = lista_barras[ranura]
	var etiqueta: Label = lista_etiquetas[ranura]
	var boton_h: Button = lista_botones_heroes[ranura]

	# Verificamos si la ranura fija tiene un héroe vivo:
	var heroe: CharacterBody2D = ranuras_heroes[ranura] if ranura < ranuras_heroes.size() else null

	if heroe == null or not is_instance_valid(heroe) or heroe.is_queued_for_deletion():
		# HÉROE NO DISPONIBLE O CAÍDO: Mantenemos la ranura fija desactivada:
		if boton_hab != null:
			boton_hab.disabled = true
			boton_hab.modulate = Color(0.35, 0.35, 0.35, 0.6)
		if boton_h != null and not boton_h.disabled:
			boton_h.disabled = true
			boton_h.modulate = Color(0.4, 0.4, 0.4, 0.6)
		if sombra != null:
			sombra.visible = true
		if barra != null:
			barra.visible = false
		if etiqueta != null:
			etiqueta.visible = true
			etiqueta.text = "X"
		if ranura < lista_barras_vida_avatar.size() and lista_barras_vida_avatar[ranura] != null:
			lista_barras_vida_avatar[ranura].value = 0.0
		return

	# HÉROE VIVO EN ESTA RANURA FIJA:
	# Actualizar la barra de vida secundaria del HUD:
	if ranura < lista_barras_vida_avatar.size() and lista_barras_vida_avatar[ranura] != null:
		var barra_hp = lista_barras_vida_avatar[ranura]
		var v_max: float = heroe.get("vida_maxima") if heroe.get("vida_maxima") != null else 100.0
		var v_act: float = heroe.get("vida_actual") if heroe.get("vida_actual") != null else 0.0
		barra_hp.max_value = v_max
		barra_hp.value = v_act

	var esta_lista: bool = heroe.get("habilidad_lista") if heroe.get("habilidad_lista") != null else true
	var tiempo_restante: float = heroe.get("tiempo_recarga_actual") if heroe.get("tiempo_recarga_actual") != null else 0.0
	var tiempo_total: float = heroe.get("tiempo_recarga_habilidad") if heroe.get("tiempo_recarga_habilidad") != null else 1.0

	# Caso especial Lyra en estado Desatada (sub-habilidad Ráfaga de Flechas):
	if ranura == 0 and heroe.has_method("es_lyra") and heroe.es_lyra() and heroe.get("desatada_activa") == true:
		if boton_hab != null:
			boton_hab.icon = TEXTURA_HAB_RAFAGA
		var tiene_segunda_act: bool = true
		if heroe.has_method("_tiene_mejora"):
			tiene_segunda_act = heroe._tiene_mejora("segunda_activable")

		if not tiene_segunda_act:
			# No la tiene desbloqueada aún
			if boton_hab != null:
				boton_hab.disabled = true
				boton_hab.modulate = Color(0.7, 0.4, 0.9, 0.6)
			if sombra != null:
				sombra.visible = false
			if barra != null:
				barra.visible = false
			if etiqueta != null:
				etiqueta.visible = false
			return

		var cd_rafaga: float = heroe.get("cooldown_rafaga_restante") if heroe.get("cooldown_rafaga_restante") != null else 0.0
		var cd_total_rafaga: float = heroe.get("COOLDOWN_RAFAGA") if heroe.get("COOLDOWN_RAFAGA") != null else 6.0
		var en_rafaga: bool = heroe.get("ejecutando_rafaga") if heroe.get("ejecutando_rafaga") != null else false

		if cd_rafaga > 0.0 or en_rafaga:
			if boton_hab != null:
				boton_hab.disabled = true
				boton_hab.modulate = Color(0.8, 0.4, 0.9, 0.7)
			if sombra != null:
				sombra.visible = true
			if barra != null:
				barra.visible = true
				barra.max_value = cd_total_rafaga
				barra.value = cd_rafaga
			if etiqueta != null:
				etiqueta.visible = true
				etiqueta.text = "%.1fs" % cd_rafaga if cd_rafaga > 0.0 else "..."
		else:
			if boton_hab != null:
				boton_hab.disabled = false
				boton_hab.modulate = Color(1.2, 0.4, 1.4, 1.0)
			if sombra != null:
				sombra.visible = false
			if barra != null:
				barra.visible = false
			if etiqueta != null:
				etiqueta.visible = false
		return
	elif ranura == 0 and heroe.has_method("es_lyra") and heroe.es_lyra():
		if boton_hab != null:
			boton_hab.icon = TEXTURA_HAB_DESATADA

	# Caso especial Phagos con escudo activo (segunda activable: Provocación Masiva):
	if ranura == 1 and heroe.get("escudo_activo") == true:
		if boton_hab != null:
			boton_hab.icon = TEXTURA_HAB_PROVOCAR
		var tiene_segunda_act_phagos: bool = true
		if heroe.has_method("_tiene_mejora"):
			tiene_segunda_act_phagos = heroe._tiene_mejora("segunda_activable")

		if not tiene_segunda_act_phagos:
			if boton_hab != null:
				boton_hab.disabled = true
				boton_hab.modulate = Color(0.4, 0.7, 1.0, 0.6)
			if sombra != null:
				sombra.visible = false
			if barra != null:
				barra.visible = false
			if etiqueta != null:
				etiqueta.visible = false
			return

		var cd_taunt: float = heroe.get("cooldown_provocacion_restante") if heroe.get("cooldown_provocacion_restante") != null else 0.0
		var cd_total_taunt: float = heroe.get("COOLDOWN_PROVOCACION") if heroe.get("COOLDOWN_PROVOCACION") != null else 6.0

		if cd_taunt > 0.0:
			if boton_hab != null:
				boton_hab.disabled = true
				boton_hab.modulate = Color(0.9, 0.7, 0.3, 0.7)
			if sombra != null:
				sombra.visible = true
			if barra != null:
				barra.visible = true
				barra.max_value = cd_total_taunt
				barra.value = cd_taunt
			if etiqueta != null:
				etiqueta.visible = true
				etiqueta.text = "%.1fs" % cd_taunt
		else:
			if boton_hab != null:
				boton_hab.disabled = false
				boton_hab.modulate = Color(1.3, 0.95, 0.3, 1.0)
			if sombra != null:
				sombra.visible = false
			if barra != null:
				barra.visible = false
			if etiqueta != null:
				etiqueta.visible = false
		return
	elif ranura == 1:
		if boton_hab != null:
			boton_hab.icon = TEXTURA_HAB_ESCUDO

	# Caso especial Aura con curación activa (segunda activable: Escudo de Resonancia Vital a aliados):
	var aura_curando: bool = false
	if ranura == 2 and heroe != null:
		var t_rest: float = heroe.get("_tiempo_curacion_restante") if heroe.get("_tiempo_curacion_restante") != null else 0.0
		aura_curando = (t_rest > 0.0)

	if ranura == 2 and aura_curando:
		if boton_hab != null:
			boton_hab.icon = TEXTURA_HAB_RESONANCIA
		var tiene_segunda_act_aura: bool = true
		if heroe.has_method("_tiene_mejora"):
			tiene_segunda_act_aura = heroe._tiene_mejora("segunda_activable")

		if not tiene_segunda_act_aura:
			if boton_hab != null:
				boton_hab.disabled = true
				boton_hab.modulate = Color(0.4, 1.0, 0.6, 0.6)
			if sombra != null:
				sombra.visible = false
			if barra != null:
				barra.visible = false
			if etiqueta != null:
				etiqueta.visible = false
			return

		var cd_escudo_aliados: float = heroe.get("cooldown_escudo_aliados_restante") if heroe.get("cooldown_escudo_aliados_restante") != null else 0.0
		var cd_total_escudo_aliados: float = heroe.get("COOLDOWN_ESCUDO_ALIADOS_AURA") if heroe.get("COOLDOWN_ESCUDO_ALIADOS_AURA") != null else 14.0

		if cd_escudo_aliados > 0.0:
			if boton_hab != null:
				boton_hab.disabled = true
				boton_hab.modulate = Color(0.3, 0.8, 0.7, 0.7)
			if sombra != null:
				sombra.visible = true
			if barra != null:
				barra.visible = true
				barra.max_value = cd_total_escudo_aliados
				barra.value = cd_escudo_aliados
			if etiqueta != null:
				etiqueta.visible = true
				etiqueta.text = "%.1fs" % cd_escudo_aliados
		else:
			if boton_hab != null:
				boton_hab.disabled = false
				boton_hab.modulate = Color(0.4, 1.5, 1.2, 1.0)
			if sombra != null:
				sombra.visible = false
			if barra != null:
				barra.visible = false
			if etiqueta != null:
				etiqueta.visible = false
		return
	elif ranura == 2:
		if boton_hab != null:
			boton_hab.icon = TEXTURA_HAB_CURACION

	if esta_lista or tiempo_restante <= 0.0:
		if sombra != null:
			sombra.visible = false
		if barra != null:
			barra.visible = false
		if etiqueta != null:
			etiqueta.visible = false
		if boton_hab != null:
			boton_hab.disabled = false
			boton_hab.modulate = Color(1.0, 1.0, 1.0, 1.0)
	else:
		if sombra != null:
			sombra.visible = true
		if barra != null:
			barra.visible = true
			barra.max_value = tiempo_total if tiempo_total > 0.0 else 1.0
			barra.value = tiempo_restante
		if etiqueta != null:
			etiqueta.visible = true
			etiqueta.text = "%.1fs" % tiempo_restante
		if boton_hab != null:
			boton_hab.disabled = true
			boton_hab.modulate = Color(0.65, 0.65, 0.7, 0.85)


# ==============================================================================
# CAPTURA DE TECLADO Y ATAJOS: _unhandled_key_input(event)
# ==============================================================================
# Asignaciones fijas e inmutables:
# - Ranura 0 (Lyra): Tecla 1 para seleccionar / Tecla Q para habilidad.
# - Ranura 1 (Phagos): Tecla 2 para seleccionar / Tecla W para habilidad.
# - Ranura 2 (Aura): Tecla 3 para seleccionar / Tecla E para habilidad.
# - Tecla Espacio: Habilidad del héroe seleccionado actualmente.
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

		# Habilidades directas fijas por tecla:
		elif event.keycode == KEY_Q:
			activar_habilidad_ranura_fija(0)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_W:
			activar_habilidad_ranura_fija(1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_E:
			activar_habilidad_ranura_fija(2)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_SPACE:
			if ranura_seleccionada != -1:
				activar_habilidad_ranura_fija(ranura_seleccionada)
			else:
				activar_habilidad_ranura_fija(0)
			get_viewport().set_input_as_handled()


# ==============================================================================
# ACTIVACIÓN DIRECTA EN RANURA FIJA: activar_habilidad_ranura_fija(ranura)
# ==============================================================================
func activar_habilidad_ranura_fija(ranura: int) -> void:
	if victoria_activa or derrota_activa:
		return

	if ranura < 0 or ranura >= ranuras_heroes.size():
		return

	var heroe: CharacterBody2D = ranuras_heroes[ranura]

	# Si el héroe en esta ranura ya no existe o está muerto, se ignora la pulsación (no se recorre):
	if heroe == null or not is_instance_valid(heroe) or heroe.is_queued_for_deletion():
		print("[InterfazBatalla] Ranura fija ", ranura, " no puede activar habilidad: personaje caído o ausente.")
		return

	# Emitimos la señal informando de la ranura fija para observadores externos si la requieren
	habilidad_heroe_solicitada.emit(ranura)

	if heroe.has_method("activar_habilidad"):
		var exito: bool = heroe.activar_habilidad()
		if exito:
			print("[InterfazBatalla] ¡Habilidad del héroe en ranura fija ", ranura, " (", heroe.nombre_heroe, ") activada!")
		actualizar_cooldown_ranura(ranura)


# ==============================================================================
# MANEJADOR DE CLIC EN ICONO DE HABILIDAD: _al_pulsar_boton_habilidad_directo(ranura)
# ==============================================================================
func _al_pulsar_boton_habilidad_directo(ranura: int) -> void:
	if ranura >= 0 and ranura < lista_botones_habilidad.size():
		animar_pulso_boton(lista_botones_habilidad[ranura])
	activar_habilidad_ranura_fija(ranura)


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

	var heroe: CharacterBody2D = ranuras_heroes[ranura]
	if heroe == null or not is_instance_valid(heroe) or heroe.is_queued_for_deletion():
		print("[InterfazBatalla] No se puede seleccionar ranura fija ", ranura, ": héroe caído.")
		return

	ranura_seleccionada = ranura
	heroe_seleccionado_por_interfaz.emit(ranura)
	actualizar_resalte_botones(ranura)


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


# ==============================================================================
# CONFIGURACIÓN DE RETRATOS Y TEXTOS DE HABILIDAD: configurar_retratos(datos_escuadron)
# ==============================================================================
func configurar_retratos(datos_escuadron: Array[Dictionary]) -> void:
	var iconos_atajo: Array[String] = ["[Q]", "[W]", "[E]"]
	var simbolos: Array[String] = ["⚡", "🛡️", "💚"]
	var texturas_avatar: Array[Texture2D] = [TEXTURA_AVATAR_LYRA, TEXTURA_AVATAR_PHAGOS, TEXTURA_AVATAR_AURA]
	var texturas_hab_base: Array[Texture2D] = [TEXTURA_HAB_DESATADA, TEXTURA_HAB_ESCUDO, TEXTURA_HAB_CURACION]

	for ranura in range(lista_filas.size()):
		var fila: HBoxContainer = lista_filas[ranura]
		var boton_retrato: Button = lista_botones_heroes[ranura]
		var boton_hab: Button = lista_botones_habilidad[ranura]

		if fila == null:
			continue

		if ranura < datos_escuadron.size():
			var datos: Dictionary = datos_escuadron[ranura]
			var nombre: String = datos.get("nombre", "Héroe %d" % (ranura + 1))
			var rol: String = datos.get("rol", "")
			var habilidad: String = datos.get("nombre_habilidad", "Habilidad")

			if boton_retrato != null:
				boton_retrato.text = ""
				if ranura < texturas_avatar.size():
					boton_retrato.icon = texturas_avatar[ranura]
				boton_retrato.tooltip_text = "[%d] %s (%s)" % [ranura + 1, nombre, rol]
				boton_retrato.disabled = false

			if boton_hab != null:
				var atajo: String = iconos_atajo[ranura] if ranura < iconos_atajo.size() else ""
				boton_hab.text = ""
				if ranura < texturas_hab_base.size():
					boton_hab.icon = texturas_hab_base[ranura]
				boton_hab.tooltip_text = "Activar %s de %s (Atajo: %s)" % [habilidad, nombre, atajo]
				boton_hab.disabled = false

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


func pausar_juego() -> void:
	# Actualizar la información del nivel en el menú de pausa si no se había configurado:
	_actualizar_texto_nivel_pausa()
	if menu_pausa != null:
		menu_pausa.visible = true
	get_tree().paused = true
	print("[InterfazBatalla] Juego pausado.")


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
		etiqueta_nivel_pausa.text = "NIVEL %d" % num
	elif padre != null:
		var nombre_escena: String = padre.name
		if "Nivel" in nombre_escena:
			etiqueta_nivel_pausa.text = nombre_escena.to_upper()


func reanudar_juego() -> void:
	if menu_pausa != null:
		menu_pausa.visible = false
	get_tree().paused = false
	print("[InterfazBatalla] Juego reanudado.")


func reiniciar_partida() -> void:
	# Aseguramos despausar antes de recargar la escena para evitar que la nueva instancia quede congelada:
	get_tree().paused = false
	print("[InterfazBatalla] Reiniciando nivel actual...")
	get_tree().reload_current_scene()


func salir_al_menu_principal() -> void:
	# Despausamos y regresamos al menú principal descartando el progreso del combate actual:
	get_tree().paused = false
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("reiniciar_estado_partida"):
		gestor.reiniciar_estado_partida()
	print("[InterfazBatalla] Saliendo al Menú Principal descartando progreso...")
	get_tree().change_scene_to_file("res://escenas/MenuPrincipal.tscn")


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
	monedas_ganadas: int = 0
) -> void:
	victoria_activa = true
	_callback_transicion_nivel = callback_al_terminar

	if boton_pausa != null:
		boton_pausa.visible = false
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
	_poblar_panel_victoria(items_otorgados, xp_ganada, monedas_ganadas)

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
	derrota_activa = true

	if boton_pausa != null:
		boton_pausa.visible = false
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


## Llena el panel de victoria con los sprites de los items, icono de XP y monedas
func _poblar_panel_victoria(items: Array, xp: int, monedas: int) -> void:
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

		for it in items:
			var rect_item: TextureRect = TextureRect.new()
			rect_item.custom_minimum_size = Vector2(40, 40)
			rect_item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect_item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rect_item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

			if it is Item and it.icono != null:
				rect_item.texture = it.icono
			elif it is Item:
				var ruta_ic = "res://sprites/Items/Iconos/%s.png" % it.id
				if ResourceLoader.exists(ruta_ic):
					rect_item.texture = load(ruta_ic)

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


