# ==============================================================================
# SCRIPT DE LA PANTALLA DE SELECCIÓN DE MEJORAS: PantallaSeleccionMejoras.gd
# ==============================================================================
# Muestra un modal interactivo con 3 cartas verticales de estadísticas/perks
# estilizadas proceduralmente en Godot 4 con StyleBoxFlat y efectos de brillo/animación.
# - En Nivel 6 (Inicio Mundo 2): Ofrece las 3 mejoras mayores de héroe (Dron, Enlace, Sobrecarga).
# - En Nivel 11 (Inicio Mundo 3): Ofrece las 3 mejoras supremas de héroe (Resonancia, Sobrecarga Final, Bastión).
# - En los demás niveles: Ofrece 3 mejoras biológicas regulares aleatorias.
# ==============================================================================
extends CanvasLayer

signal mejora_seleccionada(datos_mejora: Dictionary)

## Nivel actual en el que se despliega la pantalla (99 = Tarjetas exclusivas de Supervivencia)
var numero_nivel: int = 1
var ids_excluidos: Array[String] = []
var conteo_cartas_elegidas: Dictionary = {}

const MEJORAS_SUPERVIVENCIA: Array[Dictionary] = [
	{
		"id": "vel_mov_18",
		"titulo": "IMPULSO SINÁPTICO",
		"valor": "+18% Vel. Movimiento",
		"descripcion": "Aumenta de forma permanente un 18% la velocidad de desplazamiento de todo el escuadrón para esquivar peligros y recorrer el mapa más rápido.",
		"icono": "💨",
		"color_tema": Color(0.35, 0.95, 1.3, 1.0),
		"color_borde": Color(0.45, 1.15, 1.5, 1.0),
		"color_fondo": Color(0.04, 0.11, 0.16, 0.95),
		"tipo": "vel_mov_18",
		"magnitud": 0.18
	},
	{
		"id": "arcos_electricos",
		"titulo": "ARCOS BIOELÉCTRICOS",
		"valor": "2 Orbes Eléctricos (3 Rebotes)",
		"descripcion": "Cada héroe libera automáticamente 2 esferas de energía eléctrica que persiguen patógenos cercanos y saltan hasta 3 veces entre objetivos.",
		"icono": "⚡",
		"color_tema": Color(0.3, 1.1, 1.5, 1.0),
		"color_borde": Color(0.45, 1.3, 1.7, 1.0),
		"color_fondo": Color(0.03, 0.08, 0.18, 0.95),
		"tipo": "arcos_electricos",
		"magnitud": 1.0
	},
	{
		"id": "onda_morada",
		"titulo": "PULSO NEÓN CORROSIVO",
		"valor": "Onda Ralentizadora",
		"descripcion": "Cada héroe emite periódicamente anillos de energía neón a su alrededor que infligen daño en área y ralentizan el avance enemigo.",
		"icono": "🟣",
		"color_tema": Color(1.1, 0.35, 1.5, 1.0),
		"color_borde": Color(1.3, 0.45, 1.7, 1.0),
		"color_fondo": Color(0.11, 0.03, 0.16, 0.95),
		"tipo": "onda_morada",
		"magnitud": 1.0
	},
	{
		"id": "quinto_explosivo",
		"titulo": "CARGA DETONANTE",
		"valor": "5º Ataque Explosivo",
		"descripcion": "Cada quinto ataque de tus héroes provoca una violenta detonación al impactar, castigando al blanco y a los enemigos agrupados cerca.",
		"icono": "💥",
		"color_tema": Color(1.4, 0.65, 0.2, 1.0),
		"color_borde": Color(1.6, 0.8, 0.3, 1.0),
		"color_fondo": Color(0.16, 0.06, 0.03, 0.95),
		"tipo": "quinto_explosivo",
		"magnitud": 1.0
	},
	{
		"id": "contencion_ignea",
		"titulo": "CONTENCIÓN ÍGNEA",
		"valor": "Zonas de Fuego Masivo",
		"descripcion": "Transforma las Zonas de Contención en núcleos ígneos; al completarlas estallan en múltiples oleadas de llamas que incendian la zona.",
		"icono": "🔥",
		"color_tema": Color(1.5, 0.35, 0.15, 1.0),
		"color_borde": Color(1.7, 0.48, 0.2, 1.0),
		"color_fondo": Color(0.18, 0.04, 0.03, 0.95),
		"tipo": "contencion_ignea",
		"magnitud": 1.0
	},
	{
		"id": "revivir_aliado",
		"titulo": "RESURRECCIÓN CELULAR",
		"valor": "Revive 1 Aliado (Sin Costo)",
		"descripcion": "Reanima de inmediato a un compañero caído con el 75% de su salud máxima sin consumir cargas del límite de 3 resurrecciones. Única por partida.",
		"icono": "⚕️",
		"color_tema": Color(0.3, 1.4, 0.85, 1.0),
		"color_borde": Color(0.45, 1.6, 1.0, 1.0),
		"color_fondo": Color(0.03, 0.14, 0.11, 0.95),
		"tipo": "revivir_aliado",
		"magnitud": 1.0
	}
]

# --- MEJORAS MAYORES DE HÉROE (INICIO MUNDO 2: NIVEL 6) ---
const MEJORAS_MUNDO_2: Array[Dictionary] = [
	{
		"id": "dron_aura",
		"titulo": "DRON DE AURA",
		"heroe": "Aura",
		"color_heroe": Color(0.25, 1.3, 0.6),
		"valor": "Dron Bio-Médico & Ofensivo",
		"descripcion": "Un dron sobrevuela encima del escuadrón. Cura periódicamente al aliado más herido con pulsos restauradores y, cuando no está curando, dispara rayos láser verdes a los patógenos.",
		"icono_textura": "res://sprites/UI/Tarjetas/icono_dron_aura_nuevo.png",
		"color_tema": Color(0.3, 1.25, 0.6, 1.0),
		"color_borde": Color(0.35, 1.45, 0.7, 1.0),
		"color_fondo": Color(0.03, 0.12, 0.07, 0.95),
		"tipo": "dron_aura",
		"magnitud": 1.0
	},
	{
		"id": "enlace_escudo_compartido",
		"titulo": "ENLACE DE ESCUDO",
		"heroe": "Phagos",
		"color_heroe": Color(0.35, 0.85, 1.4),
		"valor": "Mitigación Grupal +35%",
		"descripcion": "Al activar el Escudo Fagocítico, Phagos proyecta un enlace bioeléctrico hacia Lyra y Aura que les otorga un 35% de mitigación de daño mientras dure su barrera defensiva.",
		"icono_textura": "res://sprites/UI/Tarjetas/icono_enlace_escudo.png",
		"color_tema": Color(0.35, 0.85, 1.4, 1.0),
		"color_borde": Color(0.45, 1.05, 1.6, 1.0),
		"color_fondo": Color(0.04, 0.09, 0.15, 0.95),
		"tipo": "enlace_escudo_compartido",
		"magnitud": 0.35
	},
	{
		"id": "sobrecarga_respuesta_inmune",
		"titulo": "SOBRECARGA INMUNE",
		"heroe": "Lyra",
		"color_heroe": Color(1.3, 0.45, 0.2),
		"valor": "+1.5 Daño & +0.05 Vel. Ataque (Permanente / 3 Bajas)",
		"descripcion": "Cada vez que Lyra elimina a 3 enemigos, ella y sus aliados ganan permanentemente +1.5 puntos de daño de ataque y +0.05 de velocidad de ataque (acumulable).",
		"icono_textura": "res://sprites/UI/Tarjetas/icono_sobrecarga_inmune.png",
		"color_tema": Color(1.3, 0.45, 0.2, 1.0),
		"color_borde": Color(1.5, 0.6, 0.25, 1.0),
		"color_fondo": Color(0.15, 0.04, 0.03, 0.95),
		"tipo": "sobrecarga_respuesta_inmune",
		"magnitud": 3.0
	}
]

# --- MEJORAS SUPREMAS DE HÉROE (INICIO MUNDO 3: NIVEL 11) ---
const MEJORAS_MUNDO_3: Array[Dictionary] = [
	{
		"id": "resonancia_pulso_curativo",
		"titulo": "RESONANCIA EN CADENA",
		"heroe": "Aura",
		"color_heroe": Color(0.25, 1.3, 0.6),
		"valor": "Cura 25% + Anti-Inmovilización",
		"descripcion": "Al activar el Escudo de Resonancia Vital, Aura restaura instantáneamente un 25% de vida máxima a todos los aliados y les otorga inmunidad total contra aturdimientos, minas e inmovilización por 6s.",
		"icono_textura": "res://sprites/UI/Tarjetas/icono_pulso_curativo_cadena.png",
		"color_tema": Color(0.3, 1.35, 0.7, 1.0),
		"color_borde": Color(0.4, 1.5, 0.85, 1.0),
		"color_fondo": Color(0.04, 0.14, 0.08, 0.95),
		"tipo": "resonancia_pulso_curativo",
		"magnitud": 0.25
	},
	{
		"id": "sobrecarga_final",
		"titulo": "SOBRECARGA FINAL",
		"heroe": "Lyra",
		"color_heroe": Color(0.9, 0.45, 1.4),
		"valor": "+35% Crítico & +30% Velocidad",
		"descripcion": "Al activar el estado Desatada, Lyra propaga su frenesí a todo el escuadrón, otorgando +35% de probabilidad de golpe crítico (1.75x daño) y +30% de velocidad de movimiento mientras dure.",
		"icono_textura": "res://sprites/UI/Tarjetas/icono_sobrecarga_final.png",
		"color_tema": Color(0.9, 0.45, 1.4, 1.0),
		"color_borde": Color(1.15, 0.55, 1.6, 1.0),
		"color_fondo": Color(0.12, 0.04, 0.16, 0.95),
		"tipo": "sobrecarga_final",
		"magnitud": 0.35
	},
	{
		"id": "bastion_acero_sinaptico",
		"titulo": "BASTIÓN SINÁPTICO",
		"heroe": "Phagos",
		"color_heroe": Color(1.3, 1.1, 0.3),
		"valor": "5 Pulsos de Choque Aturdidores",
		"descripcion": "Al activar Provocación Celular, Phagos libera 5 ondas de choque bioeléctricas periódicas que aturden a los patógenos cercanos e infligen daño por descarga en área.",
		"icono_textura": "res://sprites/UI/Tarjetas/icono_bastion_acero.png",
		"color_tema": Color(1.3, 1.1, 0.3, 1.0),
		"color_borde": Color(1.5, 1.3, 0.4, 1.0),
		"color_fondo": Color(0.15, 0.13, 0.03, 0.95),
		"tipo": "bastion_acero_sinaptico",
		"magnitud": 5.0
	}
]

# --- CATÁLOGO DE MEJORAS REGULARES ---
const MEJORAS_DISPONIBLES: Array[Dictionary] = [
	{
		"id": "dano_5",
		"titulo": "POTENCIA CELULAR",
		"valor": "+5% Daño",
		"descripcion": "Incrementa el daño de ataque de todos los héroes un 5%.",
		"icono": "⚔️",
		"color_tema": Color(1.0, 0.35, 0.3, 1.0),
		"color_borde": Color(1.4, 0.4, 0.35, 1.0),
		"color_fondo": Color(0.12, 0.04, 0.06, 0.95),
		"tipo": "dano",
		"magnitud": 0.05
	},
	{
		"id": "curacion_20",
		"titulo": "REGENERACIÓN",
		"valor": "Recuperar 20% Vida",
		"descripcion": "Restaura instantáneamente un 20% de la vida máxima a todo el escuadrón.",
		"icono": "🧪",
		"color_tema": Color(0.3, 1.2, 0.5, 1.0),
		"color_borde": Color(0.35, 1.4, 0.6, 1.0),
		"color_fondo": Color(0.04, 0.12, 0.06, 0.95),
		"tipo": "curacion",
		"magnitud": 0.20
	},
	{
		"id": "cadencia_5",
		"titulo": "CINETISMO ACTIVO",
		"valor": "+5% Vel. Ataque",
		"descripcion": "Acelera la cadencia de disparo y ataque un 5%.",
		"icono": "⚡",
		"color_tema": Color(0.35, 0.85, 1.4, 1.0),
		"color_borde": Color(0.4, 1.0, 1.6, 1.0),
		"color_fondo": Color(0.04, 0.08, 0.15, 0.95),
		"tipo": "cadencia",
		"magnitud": 0.05
	},
	{
		"id": "vida_max_10",
		"titulo": "MEMBRANA REFORZADA",
		"valor": "+10% Vida Máx.",
		"descripcion": "Aumenta la vida máxima un 10% y cura la cantidad añadida.",
		"icono": "🛡️",
		"color_tema": Color(0.9, 0.75, 0.25, 1.0),
		"color_borde": Color(1.3, 1.1, 0.3, 1.0),
		"color_fondo": Color(0.14, 0.11, 0.04, 0.95),
		"tipo": "vida_maxima",
		"magnitud": 0.10
	},
	{
		"id": "robo_vida_5",
		"titulo": "FAGOCITOSIS VITAL",
		"valor": "+5% Robo de Vida",
		"descripcion": "Cada impacto recupera salud proporcional al daño infligido.",
		"icono": "🩸",
		"color_tema": Color(1.3, 0.3, 0.85, 1.0),
		"color_borde": Color(1.5, 0.4, 1.0, 1.0),
		"color_fondo": Color(0.13, 0.04, 0.11, 0.95),
		"tipo": "robo_vida",
		"magnitud": 5.0
	},
	{
		"id": "pacto_frenesi_vital",
		"titulo": "PACTO DE FRENESÍ VITAL",
		"valor": "-20% Vida Máx. | +50% Carga & -30% CD Frenesí",
		"descripcion": "Sacrifica de forma permanente un 20% de la vida máxima del escuadrón durante la partida. A cambio, las barras de Frenesí Celular se llenan un 50% más rápido y su tiempo de recarga se reduce un 30%.",
		"icono": "💜",
		"color_tema": Color(1.15, 0.28, 1.45, 1.0),
		"color_borde": Color(1.35, 0.42, 1.65, 1.0),
		"color_fondo": Color(0.14, 0.03, 0.16, 0.96),
		"tipo": "pacto_frenesi_vital",
		"magnitud": 0.20
	},
	{
		"id": "adrenalina_sinaptica",
		"titulo": "ADRENALINA SINÁPTICA",
		"valor": "-40% Defensa | +35% Daño & +20% Vel. Ataque",
		"descripcion": "Reduce de forma permanente la defensa del escuadrón durante la partida. A cambio, otorga +35% de daño y +20% de velocidad de ataque a todos los héroes.",
		"icono": "💢",
		"color_tema": Color(1.5, 0.32, 0.38, 1.0),
		"color_borde": Color(1.7, 0.45, 0.48, 1.0),
		"color_fondo": Color(0.17, 0.03, 0.05, 0.96),
		"tipo": "adrenalina_sinaptica",
		"magnitud": 0.35
	},
	{
		"id": "metabolismo_desbocado",
		"titulo": "METABOLISMO DESBOCADO",
		"valor": "-25% Vel. Mov. | +30% Robo Vida & +25% Crítico",
		"descripcion": "Sacrifica un 25% de la velocidad de movimiento del escuadrón de forma permanente. A cambio, otorga +30% de robo de vida y +25% de probabilidad crítica en todos los ataques.",
		"icono": "🦇",
		"color_tema": Color(1.25, 0.22, 0.72, 1.0),
		"color_borde": Color(1.45, 0.35, 0.85, 1.0),
		"color_fondo": Color(0.15, 0.03, 0.10, 0.96),
		"tipo": "metabolismo_desbocado",
		"magnitud": 0.25
	},
	{
		"id": "sacrificio_contencion",
		"titulo": "SACRIFICIO DE CONTENCIÓN",
		"valor": "-1 Resurrección | -35% CD Habilidades & +25% Daño",
		"descripcion": "Reduce en 1 el límite de resurrecciones disponibles en la partida. A cambio, reduce un 35% el tiempo de recarga de todas las habilidades activables y aumenta el daño un 25%.",
		"icono": "⏳",
		"color_tema": Color(1.35, 0.55, 0.22, 1.0),
		"color_borde": Color(1.55, 0.70, 0.32, 1.0),
		"color_fondo": Color(0.16, 0.06, 0.03, 0.96),
		"tipo": "sacrificio_contencion",
		"magnitud": 0.25
	},
	{
		"id": "sobrecarga_toxica",
		"titulo": "SOBRECARGA TÓXICA",
		"valor": "-15% Vida Máx. & Cura | Ataques Ígneos +20% Alcance",
		"descripcion": "Sacrifica de forma permanente un 15% de la vida máxima y de la curación recibida. A cambio, todos los ataques aplican quemadura continua y aumentan su alcance un 20%.",
		"icono": "☣️",
		"color_tema": Color(0.75, 1.35, 0.25, 1.0),
		"color_borde": Color(0.95, 1.55, 0.38, 1.0),
		"color_fondo": Color(0.08, 0.14, 0.03, 0.96),
		"tipo": "sobrecarga_toxica",
		"magnitud": 0.15
	},
	{
		"id": "tributo_bastion",
		"titulo": "TRIBUTO DEL BASTIÓN",
		"valor": "-15% Daño | +45% Vida Máx. & Regeneración",
		"descripcion": "Sacrifica un 15% del daño básico del escuadrón durante la partida. A cambio, aumenta de forma permanente un 45% la vida máxima y otorga regeneración constante de salud.",
		"icono": "🏰",
		"color_tema": Color(0.95, 0.80, 0.28, 1.0),
		"color_borde": Color(1.25, 1.05, 0.40, 1.0),
		"color_fondo": Color(0.13, 0.10, 0.03, 0.96),
		"tipo": "tributo_bastion",
		"magnitud": 0.45
	}
]

var fondo_oscuro: ColorRect = null
var contenedor_principal: Control = null
var contenedor_cartas: HBoxContainer = null
var titulo_pantalla: Label = null
var subtitulo_pantalla: Label = null
var cartas_instanciadas: Array[Control] = []
var seleccion_bloqueada: bool = false


func _init() -> void:
	layer = 120 # Por encima del HUD habitual
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_construir_interfaz_visual()
	_generar_tres_opciones()


func _construir_interfaz_visual() -> void:
	# Fondo atenuador con tinte biológico
	fondo_oscuro = ColorRect.new()
	fondo_oscuro.name = "FondoOscuro"
	fondo_oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo_oscuro.color = Color(0.02, 0.01, 0.04, 0.82)
	add_child(fondo_oscuro)

	contenedor_principal = Control.new()
	contenedor_principal.name = "ContenedorPrincipal"
	contenedor_principal.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenedor_principal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(contenedor_principal)

	var cabecera = VBoxContainer.new()
	cabecera.name = "Cabecera"
	cabecera.set_anchors_preset(Control.PRESET_TOP_WIDE)
	cabecera.offset_top = 28.0
	cabecera.offset_bottom = 110.0
	cabecera.alignment = BoxContainer.ALIGNMENT_CENTER
	cabecera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenedor_principal.add_child(cabecera)

	titulo_pantalla = Label.new()
	titulo_pantalla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_pantalla.add_theme_font_size_override("font_size", 24)
	titulo_pantalla.add_theme_color_override("font_color", Color(1.2, 1.2, 1.2, 1.0))
	titulo_pantalla.add_theme_color_override("font_shadow_color", Color(0.1, 0.6, 0.9, 0.8))
	titulo_pantalla.add_theme_constant_override("shadow_offset_x", 0)
	titulo_pantalla.add_theme_constant_override("shadow_offset_y", 2)
	cabecera.add_child(titulo_pantalla)

	subtitulo_pantalla = Label.new()
	subtitulo_pantalla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo_pantalla.add_theme_font_size_override("font_size", 13)
	subtitulo_pantalla.add_theme_color_override("font_color", Color(0.75, 0.85, 0.95, 0.9))
	cabecera.add_child(subtitulo_pantalla)

	# Textos adaptativos según el nivel
	if numero_nivel == 99:
		titulo_pantalla.text = "¡TARJETA EXCLUSIVA DE SUPERVIVENCIA!"
		titulo_pantalla.add_theme_color_override("font_color", Color(0.4, 1.4, 1.2, 1.0))
		subtitulo_pantalla.text = "Elige 1 poder especial único para el modo El Último Bastión"
	elif numero_nivel == 6 or numero_nivel == 11:
		titulo_pantalla.text = "¡JEFE DERROTADO! MEJORA DE HÉROE"
		titulo_pantalla.add_theme_color_override("font_color", Color(1.35, 1.15, 0.35, 1.0))
		subtitulo_pantalla.text = "Selecciona 1 MEJORA DE HÉROE para potenciar las capacidades de tu escuadrón"
	else:
		titulo_pantalla.text = "MUTACIÓN CELULAR ADAPTATIVA"
		subtitulo_pantalla.text = "Selecciona 1 mejora biológica para potenciar a tu escuadrón"

	contenedor_cartas = HBoxContainer.new()
	contenedor_cartas.name = "ContenedorCartas"
	contenedor_cartas.set_anchors_preset(Control.PRESET_CENTER)
	contenedor_cartas.custom_minimum_size = Vector2(920, 440)
	contenedor_cartas.alignment = BoxContainer.ALIGNMENT_CENTER
	contenedor_cartas.add_theme_constant_override("separation", 28)
	contenedor_cartas.offset_left = -460
	contenedor_cartas.offset_top = -185
	contenedor_cartas.offset_right = 460
	contenedor_cartas.offset_bottom = 255
	contenedor_principal.add_child(contenedor_cartas)


func _obtener_datos_para_copia(datos: Dictionary, copia_num: int) -> Dictionary:
	var copia: Dictionary = datos.duplicate()
	if copia_num < 2:
		return copia
	var id_m: String = str(copia.get("id", ""))
	match id_m:
		"dron_aura":
			copia["valor"] = "2º Dron Bio-Médico (Activo sin Aura)"
			copia["descripcion"] = "Despliega un SEGUNDO dron autónomo junto al primero. Ambos siguen curando aliados y disparando rayos láser verdes aunque Aura caiga."
		"enlace_escudo_compartido":
			copia["valor"] = "Mitigación +60% (Compartida al Escuadrón)"
			copia["descripcion"] = "Potencia el Enlace de Escudo (60% mitigación, +2.0s). Además, aunque Phagos esté muerto, cuando otro héroe use su 1.ª habilidad aplicará este escudo al grupo."
		"sobrecarga_respuesta_inmune":
			copia["valor"] = "+3.0 Daño & +0.10 Vel. (Bajas de Cualquier Héroe)"
			copia["descripcion"] = "Cada 2 bajas otorga +3.0 de daño y +0.10 de velocidad de ataque permanente al escuadrón. Contabiliza bajas de cualquier héroe vivo aunque Lyra esté muerta."
		"resonancia_pulso_curativo":
			copia["valor"] = "Cura 45% + Escudo (Compartida al Escuadrón)"
			copia["descripcion"] = "Restaura 45% de vida máxima al grupo (+35% vel. y 10s anti-inmovilización). Aunque Aura esté muerta, cualquier héroe que use su 2.ª habilidad activa esta curación."
		"sobrecarga_final":
			copia["valor"] = "+65% Crítico & +50% Vel. (Compartida)"
			copia["descripcion"] = "Otorga +65% de probabilidad crítica y +50% de velocidad al grupo. Aunque Lyra esté muerta, usar cualquier 1.ª habilidad activa este efecto en los héroes vivos."
		"bastion_acero_sinaptico":
			copia["valor"] = "8 Pulsos + Onda Compartida"
			copia["descripcion"] = "Phagos libera 8 pulsos bioeléctricos. Además, aunque Phagos esté muerto, cuando otro héroe use su 2.ª habilidad emitirá una onda que aturde y daña enemigos."
		"arcos_electricos":
			var num_orbes: int = 1 + copia_num
			var num_rebotes: int = 2 + copia_num
			var pct_dano: int = int(round((1.0 + 0.35 * float(copia_num - 1)) * 100.0))
			copia["valor"] = "%d Orbes (%d Rebotes, %d%% Daño)" % [num_orbes, num_rebotes, pct_dano]
			copia["descripcion"] = "Potencia la descarga: cada héroe lanza %d esferas bioeléctricas que rebotan hasta %d veces infligiendo un %d%% del daño eléctrico base." % [num_orbes, num_rebotes, pct_dano]
		"onda_morada":
			var cd: float = maxf(2.6, 5.5 - 0.5 * float(copia_num - 1))
			var radio_px: int = int(round(225.0 + 35.0 * float(copia_num - 1)))
			var pct_onda: int = int(round((1.0 + 0.40 * float(copia_num - 1)) * 100.0))
			var ralent_pct: int = int(round((1.0 - maxf(0.30, 0.55 - 0.05 * float(copia_num - 1))) * 100.0))
			copia["valor"] = "Onda %dpx (-%d%% Vel, %d%% Daño)" % [radio_px, ralent_pct, pct_onda]
			copia["descripcion"] = "Aumenta la frecuencia a %.1fs y expande los anillos neón hasta %d px, aplicando %d%% de daño y un %d%% de ralentización." % [cd, radio_px, pct_onda, ralent_pct]
		"quinto_explosivo":
			var cada_n: int = maxi(3, 5 - maxi(0, copia_num - 2))
			var pct_exp: int = int(round((1.0 + 0.45 * float(copia_num - 1)) * 100.0))
			var radio_exp: int = int(round(135.0 + 25.0 * float(copia_num - 1)))
			copia["valor"] = "%dº Ataque Explosivo (%d%% Daño)" % [cada_n, pct_exp]
			copia["descripcion"] = "Reduce el conteo a cada %d ataques y amplía la detonación a %d px de radio con un %d%% de poder explosivo." % [cada_n, radio_exp, pct_exp]
		"contencion_ignea":
			var ondas: int = 3 + copia_num
			var radio_fuego: int = int(round(360.0 + 45.0 * float(copia_num - 1)))
			var pct_fuego: int = int(round((1.0 + 0.35 * float(copia_num - 1)) * 100.0))
			copia["valor"] = "%d Ondas Ígneas (%d%% Daño)" % [ondas, pct_fuego]
			copia["descripcion"] = "Intensifica las Zonas de Contención: liberan %d oleadas de llamas de %d px de alcance con %d%% de daño ígneo y quemadura." % [ondas, radio_fuego, pct_fuego]
	return copia


func _generar_tres_opciones() -> void:
	var seleccionadas: Array[Dictionary] = []
	if numero_nivel == 99:
		var disponibles: Array[Dictionary] = []
		for m in MEJORAS_SUPERVIVENCIA:
			if not ids_excluidos.has(m.get("id", "")):
				disponibles.append(m)
		disponibles.shuffle()
		for i in range(min(3, disponibles.size())):
			seleccionadas.append(disponibles[i])
		if seleccionadas.size() < 3:
			var relleno: Array[Dictionary] = MEJORAS_DISPONIBLES.duplicate()
			relleno.shuffle()
			for r in relleno:
				if seleccionadas.size() >= 3:
					break
				seleccionadas.append(r)
	elif numero_nivel == 6 or numero_nivel == 11:
		var pool_primario: Array[Dictionary] = MEJORAS_MUNDO_2 if numero_nivel == 6 else MEJORAS_MUNDO_3
		var pool_secundario: Array[Dictionary] = MEJORAS_MUNDO_3 if numero_nivel == 6 else MEJORAS_MUNDO_2
		var ids_usados: Array[String] = []
		for m in pool_primario:
			var id_m: String = str(m.get("id", ""))
			if int(conteo_cartas_elegidas.get(id_m, 0)) < 2:
				seleccionadas.append(m)
				ids_usados.append(id_m)
		if seleccionadas.size() < 3:
			var sec_barajado: Array[Dictionary] = pool_secundario.duplicate()
			sec_barajado.shuffle()
			for m in sec_barajado:
				if seleccionadas.size() >= 3:
					break
				var id_s: String = str(m.get("id", ""))
				if int(conteo_cartas_elegidas.get(id_s, 0)) < 2 and not ids_usados.has(id_s):
					seleccionadas.append(m)
					ids_usados.append(id_s)
		if seleccionadas.size() < 3:
			var relleno_h: Array[Dictionary] = MEJORAS_DISPONIBLES.duplicate()
			relleno_h.shuffle()
			for r in relleno_h:
				if seleccionadas.size() >= 3:
					break
				var id_r: String = str(r.get("id", ""))
				if not ids_usados.has(id_r):
					seleccionadas.append(r)
					ids_usados.append(id_r)
	else:
		var opciones_barajadas: Array[Dictionary] = MEJORAS_DISPONIBLES.duplicate()
		opciones_barajadas.shuffle()
		for i in range(min(3, opciones_barajadas.size())):
			seleccionadas.append(opciones_barajadas[i])

	for i in range(seleccionadas.size()):
		var datos_base: Dictionary = seleccionadas[i]
		var id_sel: String = str(datos_base.get("id", ""))
		var copia_num: int = int(conteo_cartas_elegidas.get(id_sel, 0)) + 1
		var datos_carta: Dictionary = _obtener_datos_para_copia(datos_base, copia_num)
		var carta: Control = _crear_carta_vertical(datos_carta, i, copia_num)
		contenedor_cartas.add_child(carta)
		cartas_instanciadas.append(carta)


func _crear_carta_vertical(datos: Dictionary, indice: int, copia_num: int = 1) -> Control:
	var tarjeta = PanelContainer.new()
	tarjeta.name = "CartaMejora_%d" % indice
	tarjeta.custom_minimum_size = Vector2(264, 420)
	tarjeta.pivot_offset = Vector2(132, 210)
	tarjeta.mouse_filter = Control.MOUSE_FILTER_PASS

	var color_borde: Color = datos.get("color_borde", Color.CYAN)
	var color_fondo: Color = datos.get("color_fondo", Color(0.08, 0.08, 0.12, 0.95))
	var color_tema: Color = datos.get("color_tema", Color.WHITE)

	# Estilo normal de la tarjeta
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = color_fondo
	style_normal.set_border_width_all(2)
	style_normal.border_color = color_borde.darkened(0.15)
	style_normal.set_corner_radius_all(14)
	style_normal.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	style_normal.shadow_size = 14
	style_normal.shadow_offset = Vector2(0, 6)
	tarjeta.add_theme_stylebox_override("panel", style_normal)

	# Contenedor interno con márgenes
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tarjeta.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	# Si es tarjeta de héroe, mostrar distintivo superior de héroe
	if datos.has("heroe"):
		var pnl_heroe = PanelContainer.new()
		var st_heroe = StyleBoxFlat.new()
		var col_h: Color = datos.get("color_heroe", color_tema)
		st_heroe.bg_color = col_h.darkened(0.7)
		st_heroe.set_border_width_all(1)
		st_heroe.border_color = col_h
		st_heroe.set_corner_radius_all(6)
		pnl_heroe.add_theme_stylebox_override("panel", st_heroe)

		var lbl_heroe = Label.new()
		lbl_heroe.text = "★ HÉROE: %s ★" % str(datos.get("heroe", "")).to_upper()
		lbl_heroe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_heroe.add_theme_font_size_override("font_size", 11)
		lbl_heroe.add_theme_color_override("font_color", col_h)
		pnl_heroe.add_child(lbl_heroe)
		vbox.add_child(pnl_heroe)

	# Icono (textura pixel art personalizada si existe, o emoji si es regular)
	if datos.has("icono_textura") and ResourceLoader.exists(datos["icono_textura"]):
		var tex_rect = TextureRect.new()
		tex_rect.texture = load(datos["icono_textura"])
		tex_rect.custom_minimum_size = Vector2(56, 56)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		vbox.add_child(tex_rect)
	else:
		var icono_label = Label.new()
		icono_label.text = datos.get("icono", "★")
		icono_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icono_label.add_theme_font_size_override("font_size", 38)
		vbox.add_child(icono_label)

	# Título de la tarjeta
	var lbl_titulo = Label.new()
	lbl_titulo.text = datos.get("titulo", "MEJORA")
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_titulo.add_theme_font_size_override("font_size", 13)
	lbl_titulo.add_theme_color_override("font_color", color_tema)
	vbox.add_child(lbl_titulo)

	# Línea decorativa
	var separador = ColorRect.new()
	separador.custom_minimum_size = Vector2(0, 2)
	separador.color = color_borde * 0.7
	vbox.add_child(separador)

	# Badge de valor destacado (ej. Mitigación Grupal +35%)
	var panel_badge = PanelContainer.new()
	var style_badge = StyleBoxFlat.new()
	style_badge.bg_color = color_tema.darkened(0.75)
	style_badge.set_border_width_all(1)
	style_badge.border_color = color_tema
	style_badge.set_corner_radius_all(6)
	panel_badge.add_theme_stylebox_override("panel", style_badge)

	var lbl_valor = Label.new()
	lbl_valor.text = datos.get("valor", "+10%")
	lbl_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_valor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_valor.add_theme_font_size_override("font_size", 12)
	lbl_valor.add_theme_color_override("font_color", Color(1.3, 1.3, 1.3, 1.0))
	panel_badge.add_child(lbl_valor)
	vbox.add_child(panel_badge)

	# Descripción explicativa
	var lbl_desc = Label.new()
	lbl_desc.text = datos.get("descripcion", "")
	lbl_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_desc.add_theme_font_size_override("font_size", 11)
	lbl_desc.add_theme_color_override("font_color", Color(0.85, 0.9, 0.95, 0.88))
	vbox.add_child(lbl_desc)

	# Botón interactivo de selección
	var btn_seleccionar = Button.new()
	btn_seleccionar.text = "EQUIPAR" if datos.has("heroe") else "MUTAR"
	btn_seleccionar.custom_minimum_size = Vector2(0, 34)
	btn_seleccionar.focus_mode = Control.FOCUS_NONE

	var btn_style_norm = StyleBoxFlat.new()
	btn_style_norm.bg_color = color_borde.darkened(0.45)
	btn_style_norm.set_border_width_all(1)
	btn_style_norm.border_color = color_borde
	btn_style_norm.set_corner_radius_all(8)
	btn_seleccionar.add_theme_stylebox_override("normal", btn_style_norm)

	var btn_style_hover = StyleBoxFlat.new()
	btn_style_hover.bg_color = color_borde
	btn_style_hover.set_border_width_all(2)
	btn_style_hover.border_color = Color.WHITE
	btn_style_hover.set_corner_radius_all(8)
	btn_seleccionar.add_theme_stylebox_override("hover", btn_style_hover)
	btn_seleccionar.add_theme_color_override("font_hover_color", Color(0.05, 0.05, 0.05, 1.0))
	btn_seleccionar.add_theme_font_size_override("font_size", 12)
	vbox.add_child(btn_seleccionar)

	# Conexión del botón
	btn_seleccionar.pressed.connect(_al_pulsar_carta.bind(datos, tarjeta))

	# Conexiones para efecto hover en la tarjeta entera
	tarjeta.mouse_entered.connect(_al_entrar_raton_carta.bind(tarjeta, style_normal, color_borde))
	tarjeta.mouse_exited.connect(_al_salir_raton_carta.bind(tarjeta, style_normal, color_borde.darkened(0.15)))

	# Insignia llamativa de número de copia (Copia 2, 3, ...) en todas las cartas repetidas
	if copia_num >= 2:
		var capa_badge = Control.new()
		capa_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		capa_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		capa_badge.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tarjeta.add_child(capa_badge)

		var badge_copia = PanelContainer.new()
		badge_copia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_copia.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge_copia.offset_left = -54
		badge_copia.offset_top = 6
		badge_copia.offset_right = -6
		badge_copia.offset_bottom = 42
		var st_copia = StyleBoxFlat.new()
		st_copia.bg_color = Color(0.20, 0.12, 0.02, 0.96)
		st_copia.set_border_width_all(2)
		st_copia.border_color = Color(1.0, 0.85, 0.22, 1.0)
		st_copia.set_corner_radius_all(10)
		st_copia.shadow_color = Color(1.0, 0.78, 0.15, 0.55)
		st_copia.shadow_size = 8
		badge_copia.add_theme_stylebox_override("panel", st_copia)
		capa_badge.add_child(badge_copia)

		var lbl_copia = Label.new()
		lbl_copia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_copia.text = "×%d" % copia_num
		lbl_copia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_copia.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_copia.add_theme_font_size_override("font_size", 20)
		lbl_copia.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35, 1.0))
		lbl_copia.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.0, 1.0))
		lbl_copia.add_theme_constant_override("outline_size", 4)
		badge_copia.add_child(lbl_copia)

	# Animación de entrada escalonada
	tarjeta.scale = Vector2(0.85, 0.85)
	tarjeta.modulate = Color(1.0, 1.0, 1.0, 0.0)

	var tween_in = tarjeta.create_tween()
	tween_in.tween_interval(float(indice) * 0.1)
	tween_in.parallel().tween_property(tarjeta, "scale", Vector2.ONE, 0.4)
	tween_in.parallel().tween_property(tarjeta, "modulate:a", 1.0, 0.3)

	return tarjeta


func _al_entrar_raton_carta(tarjeta: PanelContainer, style: StyleBoxFlat, color_borde_resaltado: Color) -> void:
	if seleccion_bloqueada:
		return
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("reproducir_sfx_hover"):
		gestor.reproducir_sfx_hover()
	style.border_color = color_borde_resaltado
	style.set_border_width_all(3)
	tarjeta.z_index = 5

	var tween = tarjeta.create_tween()
	tween.tween_property(tarjeta, "scale", Vector2(1.04, 1.04), 0.15)


func _al_salir_raton_carta(tarjeta: PanelContainer, style: StyleBoxFlat, color_borde_normal: Color) -> void:
	if seleccion_bloqueada:
		return
	style.border_color = color_borde_normal
	style.set_border_width_all(2)
	tarjeta.z_index = 0

	var tween = tarjeta.create_tween()
	tween.tween_property(tarjeta, "scale", Vector2.ONE, 0.15)


func _al_pulsar_carta(datos_mejora: Dictionary, tarjeta_pulsada: PanelContainer) -> void:
	if seleccion_bloqueada:
		return
	seleccion_bloqueada = true
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null:
		if datos_mejora.has("heroe") and gestor.has_method("reproducir_sfx_carta_heroe"):
			gestor.reproducir_sfx_carta_heroe()
		elif gestor.has_method("reproducir_sfx_cooldown_listo"):
			gestor.reproducir_sfx_cooldown_listo()

	# Desvanecer las otras cartas
	var tw_fade = create_tween()
	for carta in cartas_instanciadas:
		if carta != tarjeta_pulsada:
			tw_fade.parallel().tween_property(carta, "modulate:a", 0.0, 0.25)
			tw_fade.parallel().tween_property(carta, "scale", Vector2(0.8, 0.8), 0.25)

	# Resaltar la tarjeta elegida
	var tw_sel = tarjeta_pulsada.create_tween()
	tw_sel.tween_property(tarjeta_pulsada, "scale", Vector2(1.1, 1.1), 0.2)
	tw_sel.tween_property(tarjeta_pulsada, "modulate:a", 0.0, 0.3)

	var tw_fondo = fondo_oscuro.create_tween()
	tw_fondo.tween_property(fondo_oscuro, "color:a", 0.0, 0.35)

	await tw_sel.finished

	# Emitir señal con los datos elegidos y liberar la interfaz
	mejora_seleccionada.emit(datos_mejora)
	queue_free()
