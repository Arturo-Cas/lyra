# GestorGlobal.gd
# Este script actúa como un Singleton (Autoload) en Godot.
# Un Singleton es un objeto único que persiste en la memoria durante toda la ejecución del juego,
# sin destruirse cuando cambiamos de escena (por ejemplo, al pasar del Menú Principal a la Batalla).
extends Node

# --- DEFINICIÓN DE SEÑALES ---
# Las señales permiten notificar a otras escenas (como la interfaz de usuario) cuando algo cambia,
# sin acoplar directamente el código entre sí (patrón observador).

# Señal emitida cuando la selección del escuadrón cambia (por ejemplo, se añade o quita un héroe).
signal escuadron_actualizado(nuevo_escuadron: Array)

# Señal emitida cuando el inventario de artefactos cambia.
signal inventario_actualizado(nuevos_artefactos: Array)

# Señal emitida cuando cambia el estado de la notificación de inventario lleno en el botón/menú pausa.
signal notificacion_inventario_lleno_cambiada(activa: bool)

# Señal emitida cuando cambian los ajustes de cámara o selección de héroes.
signal ajustes_jugabilidad_cambiados()

const VENTANA_CONFIRMACION_ATRAS_MS: int = 2000
var _ultimo_atras_android_msec: int = -1
var _version_aviso_atras_android: int = 0
var _aviso_atras_android: CanvasLayer


# --- DATOS PERSISTENTES DEL JUGADOR ---

# Catálogo completo de héroes disponibles en el juego.
# Para qué sirve: Almacena los atributos base y datos de cada personaje celular desbloqueable.
# Cómo funciona: Es un Diccionario (Dictionary) donde cada clave es el ID único del héroe y su valor
# contiene un diccionario anidado con sus estadísticas base y rol celular.
var catalogo_heroes: Dictionary = {
	"lyra": {
		"id": "lyra",
		"nombre": "Lyra",
		"rol": "Rango / Asesino",
		"vida_maxima": 100,
		"ataque": 18,
		"defensa": 5,
		"alcance_cuerpo_a_cuerpo": 40.0,
		"alcance_distancia": 220.0,
		"nombre_habilidad": "Desatada",
		"tiempo_recarga_habilidad": 9.0,
		"escena_tscn": "res://escenas/Heroes/Lyra/Lyra.tscn",
		"descripcion": "Anticuerpo asesino T con brazo orgánico transformable (ballesta/daga). En estado Desatada potencia sus atributos y todos sus ataques envenenan."
	},
	"macrofago": {
		"id": "macrofago",
		"nombre": "Phagos",
		"rol": "Tanque",
		"vida_maxima": 155,
		"ataque": 12,
		"defensa": 9,
		"alcance_cuerpo_a_cuerpo": 50.0,
		"alcance_distancia": 0.0,
		"nombre_habilidad": "Escudo Fagocítico",
		"tiempo_recarga_habilidad": 10.0,
		"escena_tscn": "res://escenas/Heroes/Phagos/Phagos.tscn",
		"descripcion": "Unidad de gran tamaño y resistencia diseñada para absorber daño mediante su escudo biológico y neutralizar patógenos de frente."
	},
	"dendritica": {
		"id": "dendritica",
		"nombre": "Aura",
		"rol": "Rango / Sanador",
		"vida_maxima": 85,
		"ataque": 14,
		"defensa": 4,
		"alcance_cuerpo_a_cuerpo": 35.0,
		"alcance_distancia": 180.0,
		"nombre_habilidad": "Aura Regenerativa",
		"tiempo_recarga_habilidad": 12.0,
		"escena_tscn": "res://escenas/Heroes/Aura/Aura.tscn",
		"descripcion": "Detecta antígenos y emite un área celular de regeneración que cura a los aliados dentro de su radio."
	},
	"neutrofilo": {
		"id": "neutrofilo",
		"nombre": "Zapador Neutrófilo",
		"rol": "Daño Explosivo",
		"vida_maxima": 90,
		"ataque": 22,
		"defensa": 3,
		"alcance_cuerpo_a_cuerpo": 45.0,
		"alcance_distancia": 140.0,
		"descripcion": "Atacante rápido de choque que inflige altas ráfagas de daño a costa de su propia integridad."
	}
}

# Lista de IDs de los héroes actualmente seleccionados para el escuadrón de combate.
# Para qué sirve: Almacenar los 3 héroes que entrarán a la misión tras elegirlos en la pantalla de selección.
# Cómo funciona: Un Array tipado que por regla de diseño tendrá como máximo 3 elementos.
# Lo inicializamos con 3 por defecto para pruebas iniciales inmediatas.
var escuadron_seleccionado: Array[String] = ["lyra", "macrofago", "dendritica"]

# Inventario de artefactos y mejoras celulares obtenidas.
# Para qué sirve: Llevar el registro del equipamiento y componentes recolectados en misiones.
# Cómo funciona: Un Array donde cada elemento representa un objeto o reliquia biológica.
var inventario_artefactos: Array = []

# Progreso general del jugador (nivel alcanzado, biomoléculas o recursos).
# Para qué sirve: Mantener el estado de la campaña y la moneda del juego para mejoras.
# Cómo funciona: Un Diccionario con variables clave del perfil.
var progreso_jugador: Dictionary = {
	"nivel_maximo_desbloqueado": 1,
	"biomoleculas": 0,
	"misiones_completadas": 0
}

# --- SISTEMA DE PROGRESIÓN Y EXPERIENCIA DE HÉROES (ESCALABLE) ---
# Diccionario que guarda el nivel, experiencia, puntos de habilidad y habilidades desbloqueadas por héroe.
# Estructura escalable: cualquier héroe en 'catalogo_heroes' tiene su entrada aquí.
const RUTA_GUARDADO_PROGRESO: String = "user://progreso_heroes_celular.json"
const RUTA_GUARDADO_RECORDS_SUPERVIVENCIA: String = "user://records_supervivencia.json"
const TOTAL_SESIONES: int = 3
const TOTAL_NIVELES_CAMPANA: int = 14
const TOTAL_ENTRADAS_ENCICLOPEDIA: int = 8
const NIVEL_MAXIMO_HEROE_PROGRESO: int = 10
var sesion_activa: int = 1

var progreso_heroes: Dictionary = {
	"lyra": {
		"nivel": 1,
		"experiencia": 0,
		"puntos_habilidad_disponibles": 1,
		"puntos_habilidad_totales": 1,
		"pasiva_1_desbloqueada": false, # Ataques combinados: 3er tiro arco (retroceso/stun) + 3er corte daga (veneno) (2 pts)
		"pasiva_2_desbloqueada": false, # Escudo de Supervivencia Celular ante golpe letal (2 pts)
		"mejora_activable_desbloqueada": false, # Teletransporte en modo desatada (3 pts)
		"segunda_activable_desbloqueada": false # Ráfaga de flechas (3 pts)
	},
	"macrofago": {
		"nivel": 1,
		"experiencia": 0,
		"puntos_habilidad_disponibles": 1,
		"puntos_habilidad_totales": 1,
		"pasiva_1_desbloqueada": false, # Probabilidad de curarse siempre activa (2 pts)
		"pasiva_2_desbloqueada": false, # Reflejo de daño mientras el escudo esté activo (2 pts)
		"mejora_activable_desbloqueada": false, # Repeler enemigos periódicamente mientras el escudo esté activo (3 pts)
		"segunda_activable_desbloqueada": false # Taunt en área grande mientras escudo activo (3 pts)
	},
	"dendritica": {
		"nivel": 1,
		"experiencia": 0,
		"puntos_habilidad_disponibles": 1,
		"puntos_habilidad_totales": 1,
		"pasiva_1_desbloqueada": false, # Escudo proyector para aliados y para ella misma al tener poca vida (2 pts)
		"pasiva_2_desbloqueada": false, # Probabilidad de vulnerabilidad enzimática en ataque básico (2 pts)
		"mejora_activable_desbloqueada": false, # Área de curación ralentiza a los enemigos dentro (3 pts)
		"segunda_activable_desbloqueada": false # Área crece +150% (3 pts)
	}
}

# Costos estándar de puntos de habilidad:
const COSTO_PUNTOS_PASIVA_1: int = 2
const COSTO_PUNTOS_PASIVA_2: int = 2
const COSTO_PUNTOS_MEJORA_ACTIVABLE: int = 3
const COSTO_PUNTOS_SEGUNDA_ACTIVABLE: int = 3

# Tabla de experiencia requerida para pasar de (Nivel N) a (Nivel N + 1). Nivel máximo = 10.
# Calibrado para campaña de 15 niveles (alcanzando nivel 10 en los últimos niveles del juego):
# Nivel 1 -> 2: 120 XP
# Nivel 2 -> 3: 250 XP
# Nivel 3 -> 4: 420 XP
# Nivel 4 -> 5: 650 XP
# Nivel 5 -> 6: 950 XP
# Nivel 6 -> 7: 1350 XP
# Nivel 7 -> 8: 1850 XP
# Nivel 8 -> 9: 2500 XP
# Nivel 9 -> 10: 3300 XP
const TABLA_XP_NIVELES: Array[int] = [
	0,    # Nivel 0 (no usado)
	120,  # Nivel 1 a 2
	250,  # Nivel 2 a 3
	420,  # Nivel 3 a 4
	650,  # Nivel 4 a 5
	950,  # Nivel 5 a 6
	1350, # Nivel 6 a 7
	1850, # Nivel 7 a 8
	2500, # Nivel 8 a 9
	3300  # Nivel 9 a 10
]

signal heroe_subio_nivel(id_heroe: String, nuevo_nivel: int)
signal heroe_experiencia_actualizada(id_heroe: String, exp_actual: int, exp_requerida: int)
signal habilidades_heroe_actualizadas(id_heroe: String)

## Emitida cuando el jugador marca manualmente a un enemigo u objetivo como blanco prioritario (o null si se desmarca)
signal objetivo_marcado_cambiado(nuevo_objetivo: Node2D)


# --- SISTEMA DE DIFICULTAD DEL MODO HISTORIA ---
enum DificultadHistoria {
	NORMAL = 0,
	DIFICIL = 1,
	SEPTICEMIA = 2
}

const MODS_DIFICULTAD: Dictionary = {
	DificultadHistoria.NORMAL: {
		"clave": "normal",
		"nombre": "Contagio",
		"nombre_key": "diff_contagion",
		"vida": 1.0,
		"dano": 1.0,
		"defensa": 1.0,
		"velocidad": 1.0,
		"cadencia_ataque": 1.0,
		"cantidad": 1.0,
		"recompensa_xp": 1.0,
		"prob_drop": 1.0,
		"color": Color(0.32, 0.85, 0.58, 1.0)
	},
	DificultadHistoria.DIFICIL: {
		"clave": "dificil",
		"nombre": "Infección",
		"nombre_key": "diff_infection",
		"vida": 1.45,
		"dano": 1.30,
		"defensa": 1.20,
		"velocidad": 1.10,
		"cadencia_ataque": 0.90,
		"cantidad": 1.20,
		"recompensa_xp": 1.25,
		"prob_drop": 1.15,
		"color": Color(1.0, 0.68, 0.22, 1.0)
	},
	DificultadHistoria.SEPTICEMIA: {
		"clave": "septicemia",
		"nombre": "Septicemia",
		"nombre_key": "diff_septicemia",
		"vida": 2.0,
		"dano": 1.65,
		"defensa": 1.40,
		"velocidad": 1.20,
		"cadencia_ataque": 0.80,
		"cantidad": 1.40,
		"recompensa_xp": 1.50,
		"prob_drop": 1.30,
		"color": Color(0.95, 0.22, 0.30, 1.0)
	}
}

var dificultad_actual: int = DificultadHistoria.NORMAL
var dificultades_completadas: Dictionary = {
	"normal": false,
	"dificil": false,
	"septicemia": false
}

func obtener_mods_dificultad_actual() -> Dictionary:
	return MODS_DIFICULTAD.get(dificultad_actual, MODS_DIFICULTAD[DificultadHistoria.NORMAL])

func obtener_nombre_dificultad(dificultad: int = -1) -> String:
	var d: int = dificultad_actual if dificultad < 0 else dificultad
	var mods: Dictionary = MODS_DIFICULTAD.get(d, MODS_DIFICULTAD[DificultadHistoria.NORMAL])
	var clave_tr: String = str(mods.get("nombre_key", ""))
	if clave_tr != "":
		return tr(clave_tr)
	return str(mods.get("nombre", "Contagio"))

func obtener_color_dificultad(dificultad: int = -1) -> Color:
	var d: int = dificultad_actual if dificultad < 0 else dificultad
	var mods: Dictionary = MODS_DIFICULTAD.get(d, MODS_DIFICULTAD[DificultadHistoria.NORMAL])
	return mods.get("color", Color(0.32, 0.85, 0.58, 1.0))

func esta_dificultad_desbloqueada(dificultad: int) -> bool:
	if dificultad == DificultadHistoria.DIFICIL:
		return bool(dificultades_completadas.get("normal", false))
	if dificultad == DificultadHistoria.SEPTICEMIA:
		return bool(dificultades_completadas.get("dificil", false))
	return true

func establecer_dificultad_actual(dificultad: int) -> bool:
	if not esta_dificultad_desbloqueada(dificultad):
		return false
	dificultad_actual = clampi(dificultad, DificultadHistoria.NORMAL, DificultadHistoria.SEPTICEMIA)
	return true

func marcar_dificultad_completada(dificultad: int = -1) -> void:
	var d: int = dificultad_actual if dificultad < 0 else dificultad
	var mods: Dictionary = MODS_DIFICULTAD.get(d, MODS_DIFICULTAD[DificultadHistoria.NORMAL])
	var clave: String = str(mods.get("clave", "normal"))
	dificultades_completadas[clave] = true
	guardar_progreso_en_disco()

# --- ESTADO VOLÁTIL DE LA PARTIDA EN CURSO ---
# Guarda el estado de salud de los héroes entre niveles durante una partida corrida.
# Si el héroe murió (vida <= 0.0), no volverá a aparecer en el siguiente nivel.
var estado_vida_escuadron: Dictionary = {}

# Guarda la mejora de estadística/perk seleccionada por nivel para que no se vuelva a pedir al reiniciar nivel
var mejoras_seleccionadas_por_nivel: Dictionary = {}

# Estado persistente de Frenesí celular entre niveles del Modo Historia
var frenesi_cargas_campana: Array[float] = [100.0, 100.0, 100.0]
var frenesi_cooldown_campana: float = 0.0

# Estado persistente de carga de evolución de la 1.ª habilidad entre niveles del Modo Historia
var evolucion_cargas_campana: Dictionary = {}
# Bono persistente de vida máxima por Cosecha Desatada (Lyra) durante la partida actual
var bono_hp_cosecha_desatada: float = 0.0
var bono_defensa_fagocitosis_adaptativa: float = 0.0

# Instantáneas de Frenesí celular y Evolución al iniciar cada mundo (niveles 1, 6, 11)
var snapshots_inicio_mundo: Dictionary = {}

# Contador de derrotas en el mismo nivel y aumento oculto de XP (1 subida de nivel)
var derrotas_en_nivel_actual: int = 0
var nivel_ultimo_intento: int = -1
var boost_xp_oculto_activo: bool = false

## Referencia al enemigo u objetivo marcado manualmente por el jugador con clic
var objetivo_enemigo_marcado: Node2D = null:
	set(valor):
		if valor != null and not is_instance_valid(valor):
			valor = null
		if objetivo_enemigo_marcado != valor:
			# Notificamos al objetivo previo para que apague su indicador si correspondía
			if objetivo_enemigo_marcado != null and is_instance_valid(objetivo_enemigo_marcado) and objetivo_enemigo_marcado.has_method("establecer_marcado_como_objetivo"):
				objetivo_enemigo_marcado.establecer_marcado_como_objetivo(false)
			objetivo_enemigo_marcado = valor
			if objetivo_enemigo_marcado != null and is_instance_valid(objetivo_enemigo_marcado) and objetivo_enemigo_marcado.has_method("establecer_marcado_como_objetivo"):
				objetivo_enemigo_marcado.establecer_marcado_como_objetivo(true)
			objetivo_marcado_cambiado.emit(objetivo_enemigo_marcado)

## Permite fijar o deseleccionar el objetivo manual
func fijar_objetivo_marcado(enemigo: Node2D) -> void:
	if enemigo == objetivo_enemigo_marcado:
		# Si se vuelve a tocar el mismo objetivo, lo alternamos o mantenemos activo
		return
	objetivo_enemigo_marcado = enemigo

## Limpia el objetivo marcado (por ejemplo al morir el enemigo o cambiar de nivel)
func limpiar_objetivo_marcado() -> void:
	objetivo_enemigo_marcado = null


# --- SISTEMA DE AUDIO SFX ---
const SFX_CLICK_BOTON: AudioStream = preload("res://audio/ui/click_boton.wav")
const SFX_HOVER_BOTON: AudioStream = preload("res://audio/ui/hover_boton.wav")
const SFX_ERROR_COOLDOWN: AudioStream = preload("res://audio/ui/error_cooldown.wav")
const SFX_COOLDOWN_LISTO: AudioStream = preload("res://audio/ui/cooldown_listo.wav")
const SFX_SCROLL_HEROE: AudioStream = preload("res://audio/ui/scroll_heroe.wav")
const SFX_SELECCION_CARTA_HEROE: AudioStream = preload("res://audio/ui/seleccion_carta_heroe.wav")
const SFX_HOVER_OBJETO: AudioStream = preload("res://audio/ui/hover_objeto.wav")
const SFX_SELECCION_OBJETO: AudioStream = preload("res://audio/ui/seleccion_objeto.wav")
const SFX_DERROTA: AudioStream = preload("res://audio/ui/Derrota.wav")

const SFX_ATAQUE_DRON_AURA: AudioStream = preload("res://audio/Laser Dron.wav")
const SFX_DRON_CURACION: AudioStream = preload("res://audio/Cura dron.wav")
const SFX_ATAQUE_LASER_AURA: AudioStream = preload("res://audio/heroes/Ataque_laser_Aura.wav")
const SFX_CURACION_AURA: AudioStream = preload("res://sounds/effect_recover.wav")
const SFX_ESCUDO_AURA: AudioStream = preload("res://audio/heroes/Escudo_Aura.wav")
const SFX_RESONANCIA_CADENA_AURA: AudioStream = preload("res://audio/Resonancia en cadena.wav")
const SFX_ATAQUE_ARCO_LYRA: AudioStream = preload("res://audio/Flecha 2 Lyra.wav")
const SFX_ATAQUE_MELE_LYRA: AudioStream = preload("res://audio/Ataque daga 2 Lyra.mp3")
const SFX_LYRA_DESATADA: AudioStream = preload("res://audio/heroes/Transformacion_Desatada_Lyra.wav")
const SFX_VENENO_LYRA: AudioStream = preload("res://audio/heroes/lyra_veneno_loop_opcion1.wav")
const SFX_LYRA_ESCUDO_ACT: AudioStream = preload("res://audio/Escudo salva vida Lyra.wav")
const SFX_LYRA_ESCUDO_LOOP: AudioStream = preload("res://audio/Escudo salva vida Lyra.wav")
const SFX_ATAQUE_MELE_PHAGOS: AudioStream = preload("res://audio/Golpe Phagos.wav")
const SFX_PHAGOS_ESCUDO: AudioStream = preload("res://sounds/barrier.wav")
const SFX_PHAGOS_ENLACE_ESCUDO: AudioStream = preload("res://audio/Phagos enlace de escudo.wav")
const SFX_PHAGOS_PROVOCACION: AudioStream = preload("res://audio/heroes/Provocacion_Phagos.wav")
const SFX_PHAGOS_REPULSION: AudioStream = preload("res://audio/heroes/phagos_repulsion.wav")
const SFX_PHAGOS_BASTION_SINAPTICO: AudioStream = preload("res://sounds/thunder_hit.ogg")
const SFX_TROMBO_DIVISION: AudioStream = preload("res://audio/enemigos/trombo_choque_division_opcion2.wav")
const SFX_RECOGER_RECOMPENSA: AudioStream = preload("res://audio/Recoger items-monedas.wav")
const SFX_SOBRECARGA_INMUNE: AudioStream = preload("res://audio/heroes/sobrecarga_inmune.wav")
const SFX_SUBIR_NIVEL_HEROE: AudioStream = preload("res://sounds/level_up_sound.ogg")
var _ultimo_sfx_subir_nivel_ms: int = 0
var _ultimo_sfx_sobrecarga_ms: int = 0
const SFX_EMBOLIA_MORDIDA: AudioStream = preload("res://audio/Mordida Embolia Abisal.mp3")
const SFX_EMBOLIA_INICIO: AudioStream = preload("res://audio/Sonidos inicio Megacariocito Abisal.mp3")
const SFX_EMBOLIA_CARGA_EMBESTIDA: AudioStream = preload("res://audio/enemigos/jefe_grunido_temblor_opcion2.wav")
const SFX_EMBOLIA_MUERTE: AudioStream = preload("res://audio/Muerte megacariocito.mp3")
const SFX_NIHIL_MUERTE: AudioStream = preload("res://audio/Muerte Nihil Genome.mp3")
const SFX_EMBOLIA_ESCUPITAJO: AudioStream = preload("res://audio/Baba venenosa Jefe 1.wav")
const SFX_EMBOLIA_PINCHOS_BABA: AudioStream = preload("res://audio/enemigos/jefe_dano_pinchos_org_opcion3.wav")
const SFX_ESPICULO_SALTO: AudioStream = preload("res://audio/Salto Espiculo.wav")
const SFX_ESPICULO_CAIDA: AudioStream = preload("res://audio/Caida Espiculo.wav")
const SFX_ESPICULO_ESPINAS: AudioStream = preload("res://audio/Ataque a distancia Espiculo.ogg")
const SFX_CORAZA_EMBESTIDA: AudioStream = preload("res://audio/Embestida coraza.wav")
const SFX_CORAZA_GOLPE: AudioStream = preload("res://audio/Golpe coraza.wav")
const SFX_CORAZA_PONER_HUEVO: AudioStream = preload("res://audio/Poner huevo coraza.wav")
const SFX_HUEVO_ECLOSION: AudioStream = preload("res://audio/Eclosion de huevo.wav")
const SFX_XENO_CYST_CAIDA: AudioStream = preload("res://audio/Caida Xeno Cyst.wav")
const SFX_XENO_CYST_APARICION: AudioStream = preload("res://audio/Apararicion Xeno Cyst.mp3")
const SFX_XENO_CYST_RAYO: AudioStream = preload("res://audio/Rayo Xeno Cyst.mp3")
const SFX_XENO_CYST_LLAMADA: AudioStream = preload("res://audio/Llamada Xeno Cyst.mp3")
const SFX_OJO_XENO_CYST_LASER: AudioStream = preload("res://audio/Laser ojos Xeno Cyst.wav")
const SFX_XENO_CYST_MUERTE: AudioStream = preload("res://audio/Muerte Xeno Cyst.mp3")
const SFX_NEXO_IGNEO_ATAQUE: AudioStream = preload("res://audio/Ataque Nexo igneo.wav")
const SFX_NEXO_IGNEO_ENTERRAR: AudioStream = preload("res://audio/Enterrar nexo igneo.ogg")
const SFX_NEXO_IGNEO_QUEMADURA: AudioStream = preload("res://audio/Quemadura Nexo igneo.ogg")
const SFX_NEXO_IGNEO_CURA: AudioStream = preload("res://audio/Cura Nexo igneo.wav")
const SFX_NIHIL_RUGIDO_NIEBLA: AudioStream = preload("res://audio/Rugido Nihil Genome.mp3")
const SFX_NIEBLA_NIVEL_14: AudioStream = preload("res://audio/Niebla.wav")
const SFX_NIHIL_ATAQUE_TENAZA: AudioStream = preload("res://audio/Ataque tenaza.wav")
const SFX_NIHIL_ATAQUE_GARRA: AudioStream = preload("res://audio/Ataque garra.wav")
const SFX_NIHIL_ISLA_CAIDA: AudioStream = preload("res://audio/Isla caida.wav")
const SFX_NIHIL_RAYO: AudioStream = preload("res://audio/Rayo Nihil Genome.mp3")

const MUSICA_MENUS: AudioStream = preload("res://audio/MenuInicio/Menu inicio.wav")
const MUSICA_MENUS_ALTERNATIVA: AudioStream = preload("res://audio/Musica menu inicio 2.mp3")
const MUSICA_BATALLA_MUNDO_1: AudioStream = preload("res://audio/Batalla mundo 1.wav")
const MUSICA_JEFE_MUNDO_1: AudioStream = preload("res://audio/Jefe mundo1.wav")
const MUSICA_BATALLA_MUNDO_2: AudioStream = preload("res://audio/Musica de fondo mundo 2.wav")
const MUSICA_JEFE_MUNDO_2: AudioStream = preload("res://audio/Jefe Xeno Cyst.wav")
const MUSICA_BATALLA_MUNDO_3: AudioStream = preload("res://audio/Musica de fondo niveles 11 al 13.wav")
const MUSICA_NIEBLA_NIVEL_14: AudioStream = preload("res://audio/Musica de fondo niebla.wav")
const MUSICA_JEFE_FINAL_NIHIL: AudioStream = preload("res://audio/Musica de fondo jefe final.wav")

const VOLUMEN_MUSICA_MENUS_DB: float = -6.5
const VOLUMEN_MUSICA_BATALLA_DB: float = -6.5
const VOLUMEN_MUSICA_BATALLA_MUNDO_3_DB: float = -1.0
const VOLUMEN_MUSICA_JEFE_DB: float = -11.0
const VOLUMEN_MUSICA_JEFE_MUNDO_2_DB: float = -3.5
const VOLUMEN_MUSICA_JEFE_FINAL_DB: float = -2.5
const VOLUMEN_MUSICA_ATENUADA_DB: float = -26.0

const POOL_SFX_GAMEPLAY_TAMANO: int = 16

var _reproductor_sfx_ui: AudioStreamPlayer = null
var _pool_sfx_gameplay: Array[AudioStreamPlayer] = []
var _indice_pool_sfx: int = 0
var _reproductor_musica_menus: AudioStreamPlayer = null
var _tween_musica_menus: Tween = null
var _seleccion_pista_menu_pendiente: bool = true
var _reproductor_musica_batalla: AudioStreamPlayer = null
var _reproductor_musica_niebla_b: AudioStreamPlayer = null
const RUTA_AJUSTES_AUDIO: String = "user://ajustes_audio.cfg"
const RUTA_AJUSTES_GENERALES: String = "user://ajustes_generales.cfg"
var idioma_actual: String = "es"
var selector_idioma_inicial_completado: bool = false
var camara_seguimiento_multiple: bool = false
var seleccion_constante_historia: bool = false
var seleccion_constante_supervivencia: bool = false
var volumen_musica: float = 1.0
var volumen_sfx: float = 1.0
var _niebla_musica_canal_b_activo: bool = false
var _niebla_crossfade_en_curso: bool = false
var _tween_niebla_crossfade: Tween = null
var _musica_batalla_activa: bool = false
var _volumen_objetivo_batalla_actual: float = VOLUMEN_MUSICA_BATALLA_DB
var _tween_musica_batalla: Tween = null
var _reproductor_sfx_aura_curacion: AudioStreamPlayer = null
var _curacion_aura_activa: bool = false
var _tween_curacion_aura: Tween = null
var _reproductor_sfx_veneno_lyra: AudioStreamPlayer = null
var _veneno_lyra_activo: bool = false
var _tween_veneno_lyra: Tween = null
var _enemigos_envenenados_sfx: Dictionary = {}
const VOLUMEN_SFX_VENENO_DB: float = -12.0
const CANTIDAD_MEJORES_PUNTAJES_SUPERVIVENCIA: int = 5
var _reproductor_sfx_quemadura_nexo: AudioStreamPlayer = null
var _quemadura_nexo_activa: bool = false
var _tween_quemadura_nexo: Tween = null
var _heroes_quemados_nexo_sfx: Dictionary = {}
const VOLUMEN_SFX_QUEMADURA_NEXO_DB: float = -5.0
var _reproductor_sfx_nihil_rugido: AudioStreamPlayer = null
var _tween_nihil_rugido: Tween = null
const VOLUMEN_SFX_NIHIL_RUGIDO_DB: float = 6.5
var _reproductor_sfx_niebla_n14: AudioStreamPlayer = null
var _tween_niebla_n14: Tween = null
const VOLUMEN_SFX_NIEBLA_N14_DB: float = -3.0
var _reproductor_sfx_escudo_lyra: AudioStreamPlayer = null
var _escudo_lyra_activo: bool = false
var _tween_escudo_lyra: Tween = null
const VOLUMEN_SFX_ESCUDO_LYRA_DB: float = -4.0
var _reproductor_sfx_xeno_cyst_rayo: AudioStreamPlayer = null
var _xeno_cyst_rayo_activo: bool = false
var _tween_xeno_cyst_rayo: Tween = null
const VOLUMEN_SFX_XENO_CYST_RAYO_DB: float = -3.0
const INICIO_SOSTENIDO_XENO_CYST_RAYO_SEG: float = 0.95
var _reproductor_sfx_nihil_rayo: AudioStreamPlayer = null
var _nihil_rayo_activo: bool = false
var _tween_nihil_rayo: Tween = null
const VOLUMEN_SFX_NIHIL_RAYO_DB: float = 3.5
var _reproductor_sfx_dron_aura: AudioStreamPlayer = null
var _reproductor_sfx_dron_cura: AudioStreamPlayer = null
var _dron_cura_activo: bool = false
var _tween_dron_cura: Tween = null
const VOLUMEN_SFX_DRON_CURA_DB: float = -13.5
var _reproductor_sfx_phagos_enlace: AudioStreamPlayer = null
var _phagos_enlace_activo: bool = false
var _tween_phagos_enlace: Tween = null
const VOLUMEN_SFX_PHAGOS_ENLACE_DB: float = -3.0

func _inicializar_audio_ui() -> void:
	_asegurar_buses_audio()
	_cargar_ajustes_audio()
	_reproductor_sfx_ui = AudioStreamPlayer.new()
	_reproductor_sfx_ui.bus = "SFX"
	_reproductor_sfx_ui.name = "ReproductorSfxUI"
	_reproductor_sfx_ui.bus = "Master"
	_reproductor_sfx_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_reproductor_sfx_ui)

	_pool_sfx_gameplay.clear()
	for i in range(POOL_SFX_GAMEPLAY_TAMANO):
		var canal: AudioStreamPlayer = AudioStreamPlayer.new()
		canal.bus = "SFX"
		canal.name = "ReproductorSfxGameplay_%d" % i
		canal.bus = "Master"
		add_child(canal)
		_pool_sfx_gameplay.append(canal)

	_reproductor_musica_menus = AudioStreamPlayer.new()
	_reproductor_musica_menus.name = "ReproductorMusicaMenus"
	_reproductor_musica_menus.bus = "Musica"
	_reproductor_musica_menus.volume_db = VOLUMEN_MUSICA_MENUS_DB
	if MUSICA_MENUS != null:
		_reproductor_musica_menus.stream = MUSICA_MENUS
	add_child(_reproductor_musica_menus)

	_reproductor_musica_batalla = AudioStreamPlayer.new()
	_reproductor_musica_batalla.name = "ReproductorMusicaBatalla"
	_reproductor_musica_batalla.bus = "Musica"
	_reproductor_musica_batalla.volume_db = VOLUMEN_MUSICA_BATALLA_DB
	_reproductor_musica_batalla.process_mode = Node.PROCESS_MODE_ALWAYS
	_reproductor_musica_batalla.finished.connect(func():
		if _musica_batalla_activa and _reproductor_musica_batalla != null:
			if _reproductor_musica_batalla.stream == MUSICA_NIEBLA_NIVEL_14:
				_reproducir_siguiente_bucle_niebla_atenuado()
			else:
				_reproductor_musica_batalla.play()
	)
	add_child(_reproductor_musica_batalla)

	_reproductor_musica_niebla_b = AudioStreamPlayer.new()
	_reproductor_musica_niebla_b.name = "ReproductorMusicaNieblaB"
	_reproductor_musica_niebla_b.bus = "Master"
	_reproductor_musica_niebla_b.volume_db = VOLUMEN_MUSICA_BATALLA_DB
	_reproductor_musica_niebla_b.process_mode = Node.PROCESS_MODE_ALWAYS
	if MUSICA_NIEBLA_NIVEL_14 != null:
		_reproductor_musica_niebla_b.stream = MUSICA_NIEBLA_NIVEL_14
	add_child(_reproductor_musica_niebla_b)

	_reproductor_sfx_aura_curacion = AudioStreamPlayer.new()
	_reproductor_sfx_aura_curacion.name = "ReproductorSfxAuraCuracion"
	_reproductor_sfx_aura_curacion.bus = "Master"
	_reproductor_sfx_aura_curacion.volume_db = -3.0
	if SFX_CURACION_AURA != null:
		_reproductor_sfx_aura_curacion.stream = SFX_CURACION_AURA
	_reproductor_sfx_aura_curacion.finished.connect(func():
		if _curacion_aura_activa and _reproductor_sfx_aura_curacion != null:
			_reproductor_sfx_aura_curacion.play()
	)
	add_child(_reproductor_sfx_aura_curacion)

	_reproductor_sfx_veneno_lyra = AudioStreamPlayer.new()
	_reproductor_sfx_veneno_lyra.name = "ReproductorSfxVenenoLyra"
	_reproductor_sfx_veneno_lyra.bus = "Master"
	_reproductor_sfx_veneno_lyra.volume_db = VOLUMEN_SFX_VENENO_DB
	if SFX_VENENO_LYRA != null:
		_reproductor_sfx_veneno_lyra.stream = SFX_VENENO_LYRA
	_reproductor_sfx_veneno_lyra.finished.connect(func():
		if _veneno_lyra_activo and _reproductor_sfx_veneno_lyra != null:
			_reproductor_sfx_veneno_lyra.play()
	)
	add_child(_reproductor_sfx_veneno_lyra)

	_reproductor_sfx_quemadura_nexo = AudioStreamPlayer.new()
	_reproductor_sfx_quemadura_nexo.name = "ReproductorSfxQuemaduraNexo"
	_reproductor_sfx_quemadura_nexo.bus = "Master"
	_reproductor_sfx_quemadura_nexo.volume_db = VOLUMEN_SFX_QUEMADURA_NEXO_DB
	if SFX_NEXO_IGNEO_QUEMADURA != null:
		_reproductor_sfx_quemadura_nexo.stream = SFX_NEXO_IGNEO_QUEMADURA
	_reproductor_sfx_quemadura_nexo.finished.connect(func():
		if _quemadura_nexo_activa and _reproductor_sfx_quemadura_nexo != null:
			_reproductor_sfx_quemadura_nexo.play()
	)
	add_child(_reproductor_sfx_quemadura_nexo)

	_reproductor_sfx_nihil_rugido = AudioStreamPlayer.new()
	_reproductor_sfx_nihil_rugido.name = "ReproductorSfxNihilRugido"
	_reproductor_sfx_nihil_rugido.bus = "Master"
	_reproductor_sfx_nihil_rugido.volume_db = VOLUMEN_SFX_NIHIL_RUGIDO_DB
	if SFX_NIHIL_RUGIDO_NIEBLA != null:
		_reproductor_sfx_nihil_rugido.stream = SFX_NIHIL_RUGIDO_NIEBLA
	add_child(_reproductor_sfx_nihil_rugido)

	_configurar_bus_niebla_eco()

	_reproductor_sfx_niebla_n14 = AudioStreamPlayer.new()
	_reproductor_sfx_niebla_n14.name = "ReproductorSfxNieblaN14"
	_reproductor_sfx_niebla_n14.bus = "NieblaEco" if AudioServer.get_bus_index("NieblaEco") != -1 else "Master"
	_reproductor_sfx_niebla_n14.volume_db = VOLUMEN_SFX_NIEBLA_N14_DB
	if SFX_NIEBLA_NIVEL_14 != null:
		_reproductor_sfx_niebla_n14.stream = SFX_NIEBLA_NIVEL_14
	add_child(_reproductor_sfx_niebla_n14)

	_configurar_bus_nihil_rayo()

	_reproductor_sfx_nihil_rayo = AudioStreamPlayer.new()
	_reproductor_sfx_nihil_rayo.name = "ReproductorSfxNihilRayo"
	_reproductor_sfx_nihil_rayo.bus = "NihilRayo" if AudioServer.get_bus_index("NihilRayo") != -1 else "Master"
	_reproductor_sfx_nihil_rayo.pitch_scale = 0.72
	_reproductor_sfx_nihil_rayo.volume_db = VOLUMEN_SFX_NIHIL_RAYO_DB
	if SFX_NIHIL_RAYO != null:
		_reproductor_sfx_nihil_rayo.stream = SFX_NIHIL_RAYO
	_reproductor_sfx_nihil_rayo.finished.connect(func():
		if _nihil_rayo_activo and _reproductor_sfx_nihil_rayo != null:
			_reproductor_sfx_nihil_rayo.play(INICIO_SOSTENIDO_XENO_CYST_RAYO_SEG)
	)
	add_child(_reproductor_sfx_nihil_rayo)

	_reproductor_sfx_phagos_enlace = AudioStreamPlayer.new()
	_reproductor_sfx_phagos_enlace.name = "ReproductorSfxPhagosEnlace"
	_reproductor_sfx_phagos_enlace.bus = "Master"
	_reproductor_sfx_phagos_enlace.volume_db = VOLUMEN_SFX_PHAGOS_ENLACE_DB
	if SFX_PHAGOS_ENLACE_ESCUDO != null:
		_reproductor_sfx_phagos_enlace.stream = SFX_PHAGOS_ENLACE_ESCUDO
	_reproductor_sfx_phagos_enlace.finished.connect(func():
		if _phagos_enlace_activo and _reproductor_sfx_phagos_enlace != null:
			_reproductor_sfx_phagos_enlace.play()
	)
	add_child(_reproductor_sfx_phagos_enlace)

	_reproductor_sfx_escudo_lyra = AudioStreamPlayer.new()
	_reproductor_sfx_escudo_lyra.name = "ReproductorSfxEscudoLyra"
	_reproductor_sfx_escudo_lyra.bus = "Master"
	_reproductor_sfx_escudo_lyra.volume_db = VOLUMEN_SFX_ESCUDO_LYRA_DB
	if SFX_LYRA_ESCUDO_LOOP != null:
		_reproductor_sfx_escudo_lyra.stream = SFX_LYRA_ESCUDO_LOOP
	_reproductor_sfx_escudo_lyra.finished.connect(func():
		if _escudo_lyra_activo and _reproductor_sfx_escudo_lyra != null:
			_reproductor_sfx_escudo_lyra.play()
	)
	add_child(_reproductor_sfx_escudo_lyra)

	_reproductor_sfx_xeno_cyst_rayo = AudioStreamPlayer.new()
	_reproductor_sfx_xeno_cyst_rayo.name = "ReproductorSfxXenoCystRayo"
	_reproductor_sfx_xeno_cyst_rayo.bus = "Master"
	_reproductor_sfx_xeno_cyst_rayo.volume_db = VOLUMEN_SFX_XENO_CYST_RAYO_DB
	if SFX_XENO_CYST_RAYO != null:
		_reproductor_sfx_xeno_cyst_rayo.stream = SFX_XENO_CYST_RAYO
	_reproductor_sfx_xeno_cyst_rayo.finished.connect(func():
		if _xeno_cyst_rayo_activo and _reproductor_sfx_xeno_cyst_rayo != null:
			var dur: float = SFX_XENO_CYST_RAYO.get_length() if SFX_XENO_CYST_RAYO != null else 0.0
			var inicio_sostenido: float = clampf(maxf(INICIO_SOSTENIDO_XENO_CYST_RAYO_SEG, dur * 0.58), 0.70, maxf(dur - 0.30, 0.70))
			if dur > inicio_sostenido + 0.15:
				_reproductor_sfx_xeno_cyst_rayo.play(inicio_sostenido)
			else:
				_reproductor_sfx_xeno_cyst_rayo.play()
	)
	add_child(_reproductor_sfx_xeno_cyst_rayo)

	_reproductor_sfx_dron_aura = AudioStreamPlayer.new()
	_reproductor_sfx_dron_aura.name = "ReproductorSfxDronAura"
	_reproductor_sfx_dron_aura.bus = "Master"
	if SFX_ATAQUE_DRON_AURA != null:
		_reproductor_sfx_dron_aura.stream = SFX_ATAQUE_DRON_AURA
	add_child(_reproductor_sfx_dron_aura)

	_reproductor_sfx_dron_cura = AudioStreamPlayer.new()
	_reproductor_sfx_dron_cura.name = "ReproductorSfxDronCura"
	_reproductor_sfx_dron_cura.bus = "Master"
	_reproductor_sfx_dron_cura.volume_db = VOLUMEN_SFX_DRON_CURA_DB
	if SFX_DRON_CURACION != null:
		_reproductor_sfx_dron_cura.stream = SFX_DRON_CURACION
	_reproductor_sfx_dron_cura.finished.connect(func():
		if _dron_cura_activo and _reproductor_sfx_dron_cura != null:
			_reproductor_sfx_dron_cura.play()
	)
	add_child(_reproductor_sfx_dron_cura)


func _process(_delta: float) -> void:
	if _nihil_rayo_activo and _reproductor_sfx_nihil_rayo != null and _reproductor_sfx_nihil_rayo.playing and SFX_NIHIL_RAYO != null:
		var dur_n: float = SFX_NIHIL_RAYO.get_length()
		var ini_n: float = clampf(maxf(INICIO_SOSTENIDO_XENO_CYST_RAYO_SEG, dur_n * 0.58), 0.70, maxf(dur_n - 0.30, 0.70))
		var fin_n: float = dur_n - 0.14
		if dur_n > ini_n + 0.25 and _reproductor_sfx_nihil_rayo.get_playback_position() >= fin_n:
			_reproductor_sfx_nihil_rayo.seek(ini_n)

	if not _xeno_cyst_rayo_activo or _reproductor_sfx_xeno_cyst_rayo == null or not _reproductor_sfx_xeno_cyst_rayo.playing:
		return
	if SFX_XENO_CYST_RAYO == null:
		return
	var dur: float = SFX_XENO_CYST_RAYO.get_length()
	var inicio_sostenido: float = clampf(maxf(INICIO_SOSTENIDO_XENO_CYST_RAYO_SEG, dur * 0.58), 0.70, maxf(dur - 0.30, 0.70))
	var fin_sostenido: float = dur - 0.14
	if dur > inicio_sostenido + 0.25 and _reproductor_sfx_xeno_cyst_rayo.get_playback_position() >= fin_sostenido:
		_reproductor_sfx_xeno_cyst_rayo.seek(inicio_sostenido)

## Conserva la música en submenús y permite elegir una pista nueva al entrar al menú principal.
func iniciar_musica_menus(elegir_pista_aleatoria: bool = false) -> void:
	detener_musica_batalla(false)
	if _reproductor_musica_menus == null:
		return
	var seleccionar_pista_nueva: bool = elegir_pista_aleatoria and _seleccion_pista_menu_pendiente
	if _reproductor_musica_menus.playing and not seleccionar_pista_nueva:
		if _tween_musica_menus == null or not _tween_musica_menus.is_valid():
			_reproductor_musica_menus.volume_db = VOLUMEN_MUSICA_MENUS_DB
		return
	if _tween_musica_menus != null and _tween_musica_menus.is_valid():
		_tween_musica_menus.kill()

	var musica_objetivo: AudioStream = _reproductor_musica_menus.stream
	if seleccionar_pista_nueva or musica_objetivo == null:
		musica_objetivo = MUSICA_MENUS
		_seleccion_pista_menu_pendiente = false

	if musica_objetivo == null:
		push_warning("[GestorGlobal] No hay una pista de música de menú disponible.")
		return

	if _reproductor_musica_menus.playing:
		_tween_musica_menus = create_tween()
		_tween_musica_menus.tween_property(_reproductor_musica_menus, "volume_db", -40.0, 0.5)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween_musica_menus.tween_callback(func():
			if is_instance_valid(_reproductor_musica_menus):
				_reproductor_musica_menus.stream = musica_objetivo
				_reproductor_musica_menus.play()
		)
	else:
		_reproductor_musica_menus.stream = musica_objetivo
		_reproductor_musica_menus.volume_db = -40.0
		_reproductor_musica_menus.play()
		_tween_musica_menus = create_tween()

	_tween_musica_menus.tween_property(_reproductor_musica_menus, "volume_db", VOLUMEN_MUSICA_MENUS_DB, 0.7)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Detiene la música de menús con un desvanecimiento suave (fade-out) cuando comienza la partida
func detener_musica_menus(desvanecer: bool = true) -> void:
	_seleccion_pista_menu_pendiente = true
	if _tween_musica_menus != null and _tween_musica_menus.is_valid():
		_tween_musica_menus.kill()
	if _reproductor_musica_menus == null or not _reproductor_musica_menus.playing:
		return
	if desvanecer:
		_tween_musica_menus = create_tween()
		_tween_musica_menus.tween_property(_reproductor_musica_menus, "volume_db", -40.0, 0.6)
		_tween_musica_menus.tween_callback(func():
			if is_instance_valid(_reproductor_musica_menus):
				_reproductor_musica_menus.stop()
				_reproductor_musica_menus.volume_db = VOLUMEN_MUSICA_MENUS_DB
		)
	else:
		_reproductor_musica_menus.stop()
		_reproductor_musica_menus.volume_db = VOLUMEN_MUSICA_MENUS_DB

## Qué hace: Actualiza la música de fondo correspondiente al nivel actual (1-4 -> Mundo 1, 5 -> Jefe 1, 6-9 -> Mundo 2, 10 -> Jefe 2, 11-13 -> Mundo 3).
## Para qué sirve: Reproducir la pista ambiental de cada mundo con continuidad entre niveles y transiciones suaves.
## Cómo funciona: Selecciona la pista y volumen según numero_nivel; si difiere de la actual o está detenida, la inicia con fade-in de 1.5s.
func actualizar_musica_nivel(numero_nivel: int) -> void:
	var pista_objetivo: AudioStream = null
	var vol_objetivo: float = VOLUMEN_MUSICA_BATALLA_DB
	if numero_nivel >= 1 and numero_nivel <= 4:
		pista_objetivo = MUSICA_BATALLA_MUNDO_1
		vol_objetivo = VOLUMEN_MUSICA_BATALLA_DB
	elif numero_nivel == 5:
		pista_objetivo = MUSICA_JEFE_MUNDO_1
		vol_objetivo = VOLUMEN_MUSICA_JEFE_DB
	elif numero_nivel >= 6 and numero_nivel <= 9:
		pista_objetivo = MUSICA_BATALLA_MUNDO_2
		vol_objetivo = VOLUMEN_MUSICA_BATALLA_DB
	elif numero_nivel == 10:
		pista_objetivo = MUSICA_JEFE_MUNDO_2
		vol_objetivo = VOLUMEN_MUSICA_JEFE_MUNDO_2_DB
	elif numero_nivel >= 11 and numero_nivel <= 13:
		pista_objetivo = MUSICA_BATALLA_MUNDO_3
		vol_objetivo = VOLUMEN_MUSICA_BATALLA_MUNDO_3_DB
	elif numero_nivel == 14:
		pista_objetivo = MUSICA_NIEBLA_NIVEL_14
		vol_objetivo = VOLUMEN_MUSICA_BATALLA_DB

	_volumen_objetivo_batalla_actual = vol_objetivo

	if pista_objetivo != null and _reproductor_musica_batalla != null:
		_musica_batalla_activa = true
		if _tween_musica_batalla != null and _tween_musica_batalla.is_valid():
			_tween_musica_batalla.kill()

		if _reproductor_musica_batalla.stream != pista_objetivo or not _reproductor_musica_batalla.playing:
			_reproductor_musica_batalla.stream = pista_objetivo
			_reproductor_musica_batalla.volume_db = -35.0
			_reproductor_musica_batalla.play()

		_tween_musica_batalla = create_tween()
		_tween_musica_batalla.tween_property(_reproductor_musica_batalla, "volume_db", _volumen_objetivo_batalla_actual, 1.5)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		detener_musica_batalla(true)

## Qué hace: Inicia en bucle la música de combate del jefe final Nihil Genome tras disiparse la niebla.
## Para qué sirve: Reemplazar la música de niebla por el tema del jefe final cuando este se revela en el Nivel 14.
## Cómo funciona: Detiene el fade anterior si existe, asigna MUSICA_JEFE_FINAL_NIHIL al reproductor de batalla y hace fade-in.
func iniciar_musica_jefe_final_nihil() -> void:
	if MUSICA_JEFE_FINAL_NIHIL == null or _reproductor_musica_batalla == null:
		return
	_volumen_objetivo_batalla_actual = VOLUMEN_MUSICA_JEFE_FINAL_DB
	_musica_batalla_activa = true
	if _tween_musica_batalla != null and _tween_musica_batalla.is_valid():
		_tween_musica_batalla.kill()
	if _reproductor_musica_batalla.stream != MUSICA_JEFE_FINAL_NIHIL or not _reproductor_musica_batalla.playing:
		_reproductor_musica_batalla.stream = MUSICA_JEFE_FINAL_NIHIL
		_reproductor_musica_batalla.volume_db = -30.0
		_reproductor_musica_batalla.play()
	_tween_musica_batalla = create_tween()
	_tween_musica_batalla.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_musica_batalla.tween_property(_reproductor_musica_batalla, "volume_db", _volumen_objetivo_batalla_actual, 1.4)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Atenúa gradualmente la música de batalla (victoria, derrota o pausa)
func atenuar_musica_victoria(duracion: float = 2.2) -> void:
	if _reproductor_musica_batalla == null or not _reproductor_musica_batalla.playing:
		return
	if _tween_musica_batalla != null and _tween_musica_batalla.is_valid():
		_tween_musica_batalla.kill()
	_tween_musica_batalla = create_tween()
	_tween_musica_batalla.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_musica_batalla.tween_property(_reproductor_musica_batalla, "volume_db", VOLUMEN_MUSICA_ATENUADA_DB, duracion)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Restaura gradualmente el volumen normal de la música de batalla (por ejemplo al salir de pausa)
func restaurar_musica_batalla(duracion: float = 0.6) -> void:
	if _reproductor_musica_batalla == null or not _reproductor_musica_batalla.playing:
		return
	if _tween_musica_batalla != null and _tween_musica_batalla.is_valid():
		_tween_musica_batalla.kill()
	_tween_musica_batalla = create_tween()
	_tween_musica_batalla.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_musica_batalla.tween_property(_reproductor_musica_batalla, "volume_db", _volumen_objetivo_batalla_actual, duracion)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Detiene todos los sonidos en bucle o sostenidos de combate (al cambiar/reiniciar nivel o salir)
func detener_todos_sfx_bucle() -> void:
	detener_sfx_aura_curacion(false)
	detener_sfx_veneno_lyra(false)
	detener_sfx_quemadura_nexo(false)
	detener_sfx_nihil_rugido_niebla(false)
	detener_sfx_niebla_nivel14(false)
	detener_sfx_nihil_muerte()
	detener_sfx_embolia_muerte()
	detener_sfx_nihil_rayo(false)
	detener_sfx_phagos_enlace(false)
	detener_sfx_escudo_lyra(false)
	detener_sfx_xeno_cyst_rayo(false)
	detener_sfx_dron_cura(false)
	if _reproductor_sfx_dron_aura != null:
		_reproductor_sfx_dron_aura.stop()

## Detiene la música de batalla de forma inmediata o con desvanecimiento suave
func detener_musica_batalla(desvanecer: bool = true) -> void:
	detener_todos_sfx_bucle()
	_musica_batalla_activa = false
	_niebla_musica_canal_b_activo = false
	_niebla_crossfade_en_curso = false
	if _tween_niebla_crossfade != null and _tween_niebla_crossfade.is_valid():
		_tween_niebla_crossfade.kill()
	if _reproductor_musica_niebla_b != null and _reproductor_musica_niebla_b.playing:
		if desvanecer:
			var tw_b = create_tween()
			tw_b.tween_property(_reproductor_musica_niebla_b, "volume_db", -40.0, 0.5)
			tw_b.finished.connect(func():
				if not _musica_batalla_activa and _reproductor_musica_niebla_b != null:
					_reproductor_musica_niebla_b.stop()
					_reproductor_musica_niebla_b.volume_db = VOLUMEN_MUSICA_BATALLA_DB
			)
		else:
			_reproductor_musica_niebla_b.stop()
			_reproductor_musica_niebla_b.volume_db = VOLUMEN_MUSICA_BATALLA_DB
	if _tween_musica_batalla != null and _tween_musica_batalla.is_valid():
		_tween_musica_batalla.kill()
	if _reproductor_musica_batalla == null or not _reproductor_musica_batalla.playing:
		return
	if desvanecer:
		_tween_musica_batalla = create_tween()
		_tween_musica_batalla.tween_property(_reproductor_musica_batalla, "volume_db", -40.0, 0.5)
		_tween_musica_batalla.finished.connect(func():
			if not _musica_batalla_activa and _reproductor_musica_batalla != null:
				_reproductor_musica_batalla.stop()
				_reproductor_musica_batalla.volume_db = VOLUMEN_MUSICA_BATALLA_DB
		)
	else:
		_reproductor_musica_batalla.stop()
		_reproductor_musica_batalla.volume_db = VOLUMEN_MUSICA_BATALLA_DB

## Reproduce el sonido de click de interfaz suave y táctil
func reproducir_sfx_click() -> void:
	if _reproductor_sfx_ui != null and SFX_CLICK_BOTON != null:
		_reproductor_sfx_ui.volume_db = -4.5
		_reproductor_sfx_ui.stream = SFX_CLICK_BOTON
		_reproductor_sfx_ui.pitch_scale = randf_range(0.98, 1.02)
		_reproductor_sfx_ui.play()

## Reproduce el sonido de hover sobre botones
func reproducir_sfx_hover() -> void:
	if _reproductor_sfx_ui != null and SFX_HOVER_BOTON != null:
		_reproductor_sfx_ui.volume_db = -5.0
		_reproductor_sfx_ui.stream = SFX_HOVER_BOTON
		_reproductor_sfx_ui.pitch_scale = randf_range(0.98, 1.03)
		_reproductor_sfx_ui.play()

## Reproduce el sonido de transición/scroll al cambiar de héroe en el menú
func reproducir_sfx_scroll_heroe() -> void:
	if _reproductor_sfx_ui != null and SFX_SCROLL_HEROE != null:
		_reproductor_sfx_ui.volume_db = -4.5
		_reproductor_sfx_ui.stream = SFX_SCROLL_HEROE
		_reproductor_sfx_ui.pitch_scale = randf_range(0.97, 1.03)
		_reproductor_sfx_ui.play()

## Reproduce el sonido suave al pasar el cursor sobre un objeto del inventario/equipo
func reproducir_sfx_hover_objeto() -> void:
	if _reproductor_sfx_ui != null and SFX_HOVER_OBJETO != null:
		_reproductor_sfx_ui.volume_db = -6.0
		_reproductor_sfx_ui.stream = SFX_HOVER_OBJETO
		_reproductor_sfx_ui.pitch_scale = randf_range(0.97, 1.03)
		_reproductor_sfx_ui.play()

## Reproduce el sonido táctil al seleccionar un objeto del inventario/equipo
func reproducir_sfx_seleccion_objeto() -> void:
	if _reproductor_sfx_ui != null and SFX_SELECCION_OBJETO != null:
		_reproductor_sfx_ui.volume_db = -4.0
		_reproductor_sfx_ui.stream = SFX_SELECCION_OBJETO
		_reproductor_sfx_ui.pitch_scale = randf_range(0.98, 1.02)
		_reproductor_sfx_ui.play()

## Reproduce el error de intento en cooldown
func reproducir_sfx_error_cooldown() -> void:
	if _reproductor_sfx_ui != null and SFX_ERROR_COOLDOWN != null:
		_reproductor_sfx_ui.volume_db = 0.0
		_reproductor_sfx_ui.stream = SFX_ERROR_COOLDOWN
		_reproductor_sfx_ui.pitch_scale = randf_range(0.96, 1.02)
		_reproductor_sfx_ui.play()

## Reproduce la campana cuando una habilidad termina su recarga
func reproducir_sfx_cooldown_listo() -> void:
	if _reproductor_sfx_ui != null and SFX_COOLDOWN_LISTO != null:
		_reproductor_sfx_ui.volume_db = 0.0
		_reproductor_sfx_ui.stream = SFX_COOLDOWN_LISTO
		_reproductor_sfx_ui.pitch_scale = 1.0
		_reproductor_sfx_ui.play()

## Reproduce un sonido potente y resonante al seleccionar una carta fuerte de héroe (niveles 6 y 11)
func reproducir_sfx_carta_heroe() -> void:
	if _reproductor_sfx_ui != null and SFX_SELECCION_CARTA_HEROE != null:
		_reproductor_sfx_ui.volume_db = 0.0
		_reproductor_sfx_ui.stream = SFX_SELECCION_CARTA_HEROE
		_reproductor_sfx_ui.pitch_scale = 1.0
		_reproductor_sfx_ui.play()

## Reproduce el sonido solemne de derrota y atenúa suavemente la música de batalla
func reproducir_sfx_derrota() -> void:
	atenuar_musica_victoria(1.2)
	if _reproductor_sfx_ui != null and SFX_DERROTA != null:
		_reproductor_sfx_ui.volume_db = 2.0
		_reproductor_sfx_ui.stream = SFX_DERROTA
		_reproductor_sfx_ui.pitch_scale = 1.0
		_reproductor_sfx_ui.play()

## Selecciona un canal libre del pool de gameplay para evitar que los ataques entre héroes se corten entre sí
func _reproducir_sfx_en_pool(recurso: AudioStream, pitch_min: float = 0.97, pitch_max: float = 1.03, vol_db: float = 0.0, es_no_heroe: bool = false) -> void:
	if recurso == null or _pool_sfx_gameplay.is_empty():
		return
	var canal_libre: AudioStreamPlayer = null
	for canal in _pool_sfx_gameplay:
		if canal != null and not canal.playing:
			canal_libre = canal
			break
	if canal_libre == null:
		canal_libre = _pool_sfx_gameplay[_indice_pool_sfx]
		_indice_pool_sfx = (_indice_pool_sfx + 1) % _pool_sfx_gameplay.size()
	if canal_libre != null:
		var pitch_base: float = randf_range(pitch_min, pitch_max)
		canal_libre.set_meta("crono_no_heroe", es_no_heroe)
		canal_libre.set_meta("pitch_base_crono", pitch_base)
		canal_libre.stream = recurso
		canal_libre.volume_db = vol_db
		canal_libre.pitch_scale = pitch_base * (0.58 if (es_no_heroe and crono_desatada_activa) else 1.0)
		canal_libre.play()

## Reproduce el disparo del dron de Aura en su canal dedicado (sin compresión ni interferencia del pool)
func reproducir_sfx_aura_dron() -> void:
	if _reproductor_sfx_dron_aura != null and SFX_ATAQUE_DRON_AURA != null:
		_reproductor_sfx_dron_aura.stream = SFX_ATAQUE_DRON_AURA
		_reproductor_sfx_dron_aura.volume_db = -12.0
		_reproductor_sfx_dron_aura.pitch_scale = randf_range(0.97, 1.03)
		_reproductor_sfx_dron_aura.play()

## Inicia el bucle continuo de curación del dron de Aura mientras cura a un héroe
func iniciar_sfx_dron_cura() -> void:
	if _reproductor_sfx_dron_cura == null or SFX_DRON_CURACION == null:
		return
	if _dron_cura_activo and _reproductor_sfx_dron_cura.playing:
		return
	_dron_cura_activo = true
	if _tween_dron_cura != null and _tween_dron_cura.is_valid():
		_tween_dron_cura.kill()
	_reproductor_sfx_dron_cura.volume_db = -24.0
	_reproductor_sfx_dron_cura.play()
	_tween_dron_cura = create_tween()
	_tween_dron_cura.tween_property(_reproductor_sfx_dron_cura, "volume_db", VOLUMEN_SFX_DRON_CURA_DB, 0.15)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Detiene el sonido de curación del dron de Aura al terminar de curar
func detener_sfx_dron_cura(desvanecer: bool = true) -> void:
	_dron_cura_activo = false
	if _tween_dron_cura != null and _tween_dron_cura.is_valid():
		_tween_dron_cura.kill()
	if _reproductor_sfx_dron_cura == null:
		return
	if not desvanecer:
		_reproductor_sfx_dron_cura.stop()
		_reproductor_sfx_dron_cura.volume_db = VOLUMEN_SFX_DRON_CURA_DB
		return
	if not _reproductor_sfx_dron_cura.playing:
		return
	_tween_dron_cura = create_tween()
	_tween_dron_cura.tween_property(_reproductor_sfx_dron_cura, "volume_db", -36.0, 0.25)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_dron_cura.finished.connect(func():
		if not _dron_cura_activo and _reproductor_sfx_dron_cura != null:
			_reproductor_sfx_dron_cura.stop()
			_reproductor_sfx_dron_cura.volume_db = VOLUMEN_SFX_DRON_CURA_DB
	)

## Reproduce el rayo láser desintegrador de Aura
func reproducir_sfx_aura_rayo() -> void:
	_reproducir_sfx_en_pool(SFX_ATAQUE_LASER_AURA, 0.98, 1.02, 1.0)

## Reproduce el despliegue del Escudo de Resonancia Vital de Aura
func reproducir_sfx_aura_escudo() -> void:
	_reproducir_sfx_en_pool(SFX_ESCUDO_AURA, 0.98, 1.02, 2.5)

## Reproduce el sonido del perk Resonancia en Cadena de Aura (Mundo 3)
func reproducir_sfx_aura_resonancia_cadena() -> void:
	_reproducir_sfx_en_pool(SFX_RESONANCIA_CADENA_AURA, 0.98, 1.02, 3.0)

## Inicia el bucle continuo de sanación de Aura durante el tiempo que dure su área activa
func iniciar_sfx_aura_curacion() -> void:
	if _reproductor_sfx_aura_curacion == null or SFX_CURACION_AURA == null:
		return
	_curacion_aura_activa = true
	if _tween_curacion_aura != null and _tween_curacion_aura.is_valid():
		_tween_curacion_aura.kill()
	if not _reproductor_sfx_aura_curacion.playing:
		_reproductor_sfx_aura_curacion.volume_db = -24.0
		_reproductor_sfx_aura_curacion.play()
	_tween_curacion_aura = create_tween()
	_tween_curacion_aura.tween_property(_reproductor_sfx_aura_curacion, "volume_db", -3.0, 0.25)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Sube el volumen del sonido de curación de Aura solo durante su primer bucle cuando se activa su evolución
func potenciar_primer_bucle_sfx_aura_curacion() -> void:
	if _reproductor_sfx_aura_curacion == null or SFX_CURACION_AURA == null:
		return
	_curacion_aura_activa = true
	if _tween_curacion_aura != null and _tween_curacion_aura.is_valid():
		_tween_curacion_aura.kill()
	if not _reproductor_sfx_aura_curacion.playing:
		_reproductor_sfx_aura_curacion.play()
	_reproductor_sfx_aura_curacion.volume_db = 4.0
	var duracion_bucle: float = maxf(0.25, SFX_CURACION_AURA.get_length())
	_tween_curacion_aura = create_tween()
	_tween_curacion_aura.tween_interval(duracion_bucle)
	_tween_curacion_aura.tween_callback(func():
		if _curacion_aura_activa and is_instance_valid(_reproductor_sfx_aura_curacion):
			_reproductor_sfx_aura_curacion.volume_db = -3.0
	)

## Detiene con desvanecimiento suave el bucle de sanación de Aura al terminar la habilidad
func detener_sfx_aura_curacion(desvanecer: bool = true) -> void:
	_curacion_aura_activa = false
	if _tween_curacion_aura != null and _tween_curacion_aura.is_valid():
		_tween_curacion_aura.kill()
	if _reproductor_sfx_aura_curacion == null:
		return
	if not desvanecer:
		_reproductor_sfx_aura_curacion.stop()
		_reproductor_sfx_aura_curacion.volume_db = -3.0
		return
	if not _reproductor_sfx_aura_curacion.playing:
		return
	_tween_curacion_aura = create_tween()
	_tween_curacion_aura.tween_property(_reproductor_sfx_aura_curacion, "volume_db", -36.0, 0.35)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_curacion_aura.finished.connect(func():
		if not _curacion_aura_activa and _reproductor_sfx_aura_curacion != null:
			_reproductor_sfx_aura_curacion.stop()
			_reproductor_sfx_aura_curacion.volume_db = -3.0
	)

## Reproduce el ataque con arco y flecha de Lyra
func reproducir_sfx_lyra_arco() -> void:
	_reproducir_sfx_en_pool(SFX_ATAQUE_ARCO_LYRA, 0.96, 1.04, -2.0)

## Reproduce el doble golpe rápido con daga de Lyra
func reproducir_sfx_lyra_mele() -> void:
	_reproducir_sfx_en_pool(SFX_ATAQUE_MELE_LYRA, 0.97, 1.03, -10.5)

## Reproduce la transformación de Lyra a su estado Desatada (volumen bajo)
func reproducir_sfx_lyra_desatada() -> void:
	_reproducir_sfx_en_pool(SFX_LYRA_DESATADA, 0.98, 1.02, -8.0)

## Reproduce el sonido de la 1ra habilidad de Lyra con volumen alto y efecto de eco al activar su evolución
func reproducir_sfx_lyra_desatada_evolucion() -> void:
	_reproducir_sfx_en_pool(SFX_LYRA_DESATADA, 0.98, 1.02, 1.5)
	if not is_inside_tree():
		return
	var t_eco1 := get_tree().create_timer(0.15)
	t_eco1.timeout.connect(func():
		if is_inside_tree():
			_reproducir_sfx_en_pool(SFX_LYRA_DESATADA, 0.97, 1.01, -6.0)
	)
	var t_eco2 := get_tree().create_timer(0.30)
	t_eco2.timeout.connect(func():
		if is_inside_tree():
			_reproducir_sfx_en_pool(SFX_LYRA_DESATADA, 0.96, 1.00, -13.0)
	)

## Inicia el sonido del escudo salvavidas de Lyra mientras esté activo
func iniciar_sfx_escudo_lyra() -> void:
	if _reproductor_sfx_escudo_lyra == null or SFX_LYRA_ESCUDO_LOOP == null:
		return
	_escudo_lyra_activo = true
	if _tween_escudo_lyra != null and _tween_escudo_lyra.is_valid():
		_tween_escudo_lyra.kill()
	_reproductor_sfx_escudo_lyra.stream = SFX_LYRA_ESCUDO_LOOP
	_reproductor_sfx_escudo_lyra.volume_db = VOLUMEN_SFX_ESCUDO_LYRA_DB
	_reproductor_sfx_escudo_lyra.play()

## Detiene el bucle de rayos del escudo salvavidas de Lyra cuando expira
func detener_sfx_escudo_lyra(desvanecer: bool = true) -> void:
	_escudo_lyra_activo = false
	if _tween_escudo_lyra != null and _tween_escudo_lyra.is_valid():
		_tween_escudo_lyra.kill()
	if _reproductor_sfx_escudo_lyra == null:
		return
	if not desvanecer:
		_reproductor_sfx_escudo_lyra.stop()
		_reproductor_sfx_escudo_lyra.volume_db = VOLUMEN_SFX_ESCUDO_LYRA_DB
		return
	if not _reproductor_sfx_escudo_lyra.playing:
		return
	_tween_escudo_lyra = create_tween()
	_tween_escudo_lyra.tween_property(_reproductor_sfx_escudo_lyra, "volume_db", -36.0, 0.25)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_escudo_lyra.finished.connect(func():
		if not _escudo_lyra_activo and _reproductor_sfx_escudo_lyra != null:
			_reproductor_sfx_escudo_lyra.stop()
			_reproductor_sfx_escudo_lyra.volume_db = VOLUMEN_SFX_ESCUDO_LYRA_DB
	)

## Registra un enemigo envenenado y enciende el bucle continuo de veneno a volumen bajo
func registrar_enemigo_envenenado(enemigo: Node) -> void:
	if enemigo == null or not is_instance_valid(enemigo):
		return
	_enemigos_envenenados_sfx[enemigo.get_instance_id()] = weakref(enemigo)
	if _reproductor_sfx_veneno_lyra == null or SFX_VENENO_LYRA == null:
		return
	if _veneno_lyra_activo and _reproductor_sfx_veneno_lyra.playing:
		return
	_veneno_lyra_activo = true
	if _tween_veneno_lyra != null and _tween_veneno_lyra.is_valid():
		_tween_veneno_lyra.kill()
	_reproductor_sfx_veneno_lyra.volume_db = -28.0
	_reproductor_sfx_veneno_lyra.play()
	_tween_veneno_lyra = create_tween()
	_tween_veneno_lyra.tween_property(_reproductor_sfx_veneno_lyra, "volume_db", VOLUMEN_SFX_VENENO_DB, 0.25)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Desregistra un enemigo que dejó de estar envenenado o murió; si no quedan otros, apaga el bucle
func desregistrar_enemigo_envenenado(enemigo: Node) -> void:
	if enemigo != null:
		_enemigos_envenenados_sfx.erase(enemigo.get_instance_id())
	var ids_invalidos: Array = []
	for id_e in _enemigos_envenenados_sfx.keys():
		var wr: WeakRef = _enemigos_envenenados_sfx[id_e]
		var obj: Object = wr.get_ref() if wr != null else null
		if obj == null or not is_instance_valid(obj) or (obj is Node and obj.is_queued_for_deletion()):
			ids_invalidos.append(id_e)
	for id_e in ids_invalidos:
		_enemigos_envenenados_sfx.erase(id_e)
	if _enemigos_envenenados_sfx.is_empty():
		detener_sfx_veneno_lyra(true)

## Detiene el bucle continuo de veneno con desvanecimiento suave o inmediato
func detener_sfx_veneno_lyra(desvanecer: bool = true) -> void:
	_veneno_lyra_activo = false
	if not desvanecer:
		_enemigos_envenenados_sfx.clear()
	if _tween_veneno_lyra != null and _tween_veneno_lyra.is_valid():
		_tween_veneno_lyra.kill()
	if _reproductor_sfx_veneno_lyra == null:
		return
	if not desvanecer:
		_reproductor_sfx_veneno_lyra.stop()
		_reproductor_sfx_veneno_lyra.volume_db = VOLUMEN_SFX_VENENO_DB
		return
	if not _reproductor_sfx_veneno_lyra.playing:
		return
	_tween_veneno_lyra = create_tween()
	_tween_veneno_lyra.tween_property(_reproductor_sfx_veneno_lyra, "volume_db", -36.0, 0.3)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_veneno_lyra.finished.connect(func():
		if not _veneno_lyra_activo and _reproductor_sfx_veneno_lyra != null:
			_reproductor_sfx_veneno_lyra.stop()
			_reproductor_sfx_veneno_lyra.volume_db = VOLUMEN_SFX_VENENO_DB
	)

func _asegurar_buses_audio() -> void:
	if AudioServer.get_bus_index("Musica") == -1:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Musica")
		AudioServer.set_bus_send(idx, "Master")
	if AudioServer.get_bus_index("SFX") == -1:
		var idx_sfx: int = AudioServer.bus_count
		AudioServer.add_bus(idx_sfx)
		AudioServer.set_bus_name(idx_sfx, "SFX")
		AudioServer.set_bus_send(idx_sfx, "Master")


func establecer_volumen_musica(valor: float) -> void:
	volumen_musica = clampf(valor, 0.0, 1.0)
	var idx: int = AudioServer.get_bus_index("Musica")
	if idx != -1:
		AudioServer.set_bus_mute(idx, volumen_musica <= 0.01)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(volumen_musica, 0.0001)))
	_guardar_ajustes_audio()


func establecer_volumen_sfx(valor: float) -> void:
	volumen_sfx = clampf(valor, 0.0, 1.0)
	var idx: int = AudioServer.get_bus_index("SFX")
	if idx != -1:
		AudioServer.set_bus_mute(idx, volumen_sfx <= 0.01)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(volumen_sfx, 0.0001)))
	for hijo in get_children():
		if hijo is AudioStreamPlayer and hijo != _reproductor_musica_menus and hijo != _reproductor_musica_batalla and hijo != _reproductor_musica_niebla_b:
			hijo.bus = "SFX"
	_guardar_ajustes_audio()


func _guardar_ajustes_audio() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volumen_musica", volumen_musica)
	cfg.set_value("audio", "volumen_sfx", volumen_sfx)
	cfg.save(RUTA_AJUSTES_AUDIO)


func _cargar_ajustes_audio() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_AJUSTES_AUDIO) == OK:
		volumen_musica = clampf(float(cfg.get_value("audio", "volumen_musica", 1.0)), 0.0, 1.0)
		volumen_sfx = clampf(float(cfg.get_value("audio", "volumen_sfx", 1.0)), 0.0, 1.0)
	establecer_volumen_musica(volumen_musica)
	establecer_volumen_sfx(volumen_sfx)


## Reproduce el golpe cuerpo a cuerpo de Phagos
func reproducir_sfx_phagos_ataque() -> void:
	_reproducir_sfx_en_pool(SFX_ATAQUE_MELE_PHAGOS, 0.96, 1.04)

var phagos_titan_sfx_opcion: int = 1

## Reproduce el despliegue del escudo de Phagos
func reproducir_sfx_phagos_escudo() -> void:
	_reproducir_sfx_en_pool(SFX_PHAGOS_ESCUDO, 0.98, 1.02)

## Reproduce el sonido de crecimiento de Titán Inamovible de Phagos (opciones 1, 2 o 3)
func reproducir_sfx_phagos_titan_crecer() -> void:
	var idx: int = clampi(phagos_titan_sfx_opcion, 1, 3)
	var ruta: String = "res://audio/heroes/phagos_titan_crecer_opcion%d.wav" % idx
	var stream: AudioStream = null
	if ResourceLoader.exists(ruta):
		stream = ResourceLoader.load(ruta) as AudioStream
	if stream == null:
		stream = AudioStreamWAV.load_from_file(ruta)
	if stream != null:
		_reproducir_sfx_en_pool(stream, 0.99, 1.01, 14.0)

# Qué hace: Reproduce el sonido de recolección al recoger monedas ATP, materiales o artefactos caídos.
# Para qué sirve: Dar retroalimentación auditiva inmediata cuando el jugador recoge recompensas de enemigos derrotados.
# Cómo funciona: Envía SFX_RECOGER_RECOMPENSA al pool global de audio con una leve variación de tono.
func reproducir_sfx_recoger_recompensa() -> void:
	_reproducir_sfx_en_pool(SFX_RECOGER_RECOMPENSA, 0.96, 1.05, -15.0)

# Qué hace: Reproduce el sonido de subida de estadística de la tarjeta "Sobrecarga Inmune" de Lyra.
# Para qué sirve: Indicar auditivamente cada acumulación permanente de daño y velocidad de ataque cada 3 bajas.
# Cómo funciona: Envía SFX_SOBRECARGA_INMUNE (opción 3 aprobada) al pool con volumen moderado y anti-solapamiento.
func reproducir_sfx_sobrecarga_inmune() -> void:
	var ahora_ms: int = Time.get_ticks_msec()
	if ahora_ms - _ultimo_sfx_sobrecarga_ms < 150:
		return
	_ultimo_sfx_sobrecarga_ms = ahora_ms
	_reproducir_sfx_en_pool(SFX_SOBRECARGA_INMUNE, 0.98, 1.03, -8.0)

# Qué hace: Reproduce el sonido de subida de nivel de un héroe.
# Para qué sirve: Dar retroalimentación auditiva cálida cuando un héroe sube de nivel (por XP o en pruebas).
# Cómo funciona: Usa un enfriamiento corto de 150 ms para evitar que se superponga 3 veces si todo el escuadrón sube a la vez.
func reproducir_sfx_subir_nivel_heroe() -> void:
	var ahora_ms: int = Time.get_ticks_msec()
	if ahora_ms - _ultimo_sfx_subir_nivel_ms < 150:
		return
	_ultimo_sfx_subir_nivel_ms = ahora_ms
	_reproducir_sfx_en_pool(SFX_SUBIR_NIVEL_HEROE, 0.98, 1.02, -1.0)

## Qué hace: Inicia el bucle continuo del sonido de Enlace de Escudo de Phagos.
## Para qué sirve: Mantener el audio eléctrico activo mientras dure el enlace defensivo con los aliados.
## Cómo funciona: Reproduce ReproductorSfxPhagosEnlace con fade-in de 0.15s y lo repite al terminar.
func iniciar_sfx_phagos_enlace() -> void:
	if _reproductor_sfx_phagos_enlace == null or SFX_PHAGOS_ENLACE_ESCUDO == null:
		return
	if _phagos_enlace_activo and _reproductor_sfx_phagos_enlace.playing:
		return
	_phagos_enlace_activo = true
	if _tween_phagos_enlace != null and _tween_phagos_enlace.is_valid():
		_tween_phagos_enlace.kill()
	_reproductor_sfx_phagos_enlace.volume_db = -24.0
	_reproductor_sfx_phagos_enlace.play()
	_tween_phagos_enlace = create_tween()
	_tween_phagos_enlace.tween_property(_reproductor_sfx_phagos_enlace, "volume_db", VOLUMEN_SFX_PHAGOS_ENLACE_DB, 0.15)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Qué hace: Detiene el bucle continuo del sonido de Enlace de Escudo de Phagos.
## Para qué sirve: Apagar el sonido cuando expira el escudo, muere Phagos o se sale de batalla.
## Cómo funciona: Si desvanecer es true, atenúa a -36 dB en 0.25s antes de hacer stop().
func detener_sfx_phagos_enlace(desvanecer: bool = true) -> void:
	_phagos_enlace_activo = false
	if _tween_phagos_enlace != null and _tween_phagos_enlace.is_valid():
		_tween_phagos_enlace.kill()
	if _reproductor_sfx_phagos_enlace == null:
		return
	if not desvanecer:
		_reproductor_sfx_phagos_enlace.stop()
		_reproductor_sfx_phagos_enlace.volume_db = VOLUMEN_SFX_PHAGOS_ENLACE_DB
		return
	if not _reproductor_sfx_phagos_enlace.playing:
		return
	_tween_phagos_enlace = create_tween()
	_tween_phagos_enlace.tween_property(_reproductor_sfx_phagos_enlace, "volume_db", -36.0, 0.25)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_phagos_enlace.finished.connect(func():
		if not _phagos_enlace_activo and _reproductor_sfx_phagos_enlace != null:
			_reproductor_sfx_phagos_enlace.stop()
			_reproductor_sfx_phagos_enlace.volume_db = VOLUMEN_SFX_PHAGOS_ENLACE_DB
	)

## Reproduce el choque y división de la pasiva Inercia Hemática del Trombo Vástago
func reproducir_sfx_trombo_division() -> void:
	_reproducir_sfx_en_pool(SFX_TROMBO_DIVISION, 0.94, 1.06, -12.0, true)

## Reproduce el ataque básico de mordida del jefe Embolia Abisal
func reproducir_sfx_embolia_mordida() -> void:
	_reproducir_sfx_en_pool(SFX_EMBOLIA_MORDIDA, 0.96, 1.04, -6.0, true)

## Reproduce el sonido de entrada/aparición antes de que emerja el jefe del Mundo 1
func reproducir_sfx_embolia_inicio() -> void:
	_reproducir_sfx_en_pool(SFX_EMBOLIA_INICIO, 1.0, 1.0, -2.0, true)

## Reproduce el gruñido vibrante durante la carga de embestida del jefe del Mundo 1
func reproducir_sfx_embolia_carga_embestida() -> void:
	_reproducir_sfx_en_pool(SFX_EMBOLIA_CARGA_EMBESTIDA, 0.97, 1.03, -7.0, true)

## Reproduce el escupitajo acuoso de baba venenosa del jefe del Mundo 1
func reproducir_sfx_embolia_escupitajo() -> void:
	_reproducir_sfx_en_pool(SFX_EMBOLIA_ESCUPITAJO, 0.94, 1.06, 4.0, true)

## Reproduce el sonido orgánico de pinchos cuando un héroe pisa la baba con espinas
func reproducir_sfx_embolia_pinchos_baba() -> void:
	_reproducir_sfx_en_pool(SFX_EMBOLIA_PINCHOS_BABA, 0.94, 1.06, -8.0, true)

## Reproduce el sonido de salto del enemigo Espículo
func reproducir_sfx_espiculo_salto() -> void:
	_reproducir_sfx_en_pool(SFX_ESPICULO_SALTO, 0.94, 1.06, 6.0, true)

## Reproduce el sonido de caída/impacto en el suelo del enemigo Espículo
func reproducir_sfx_espiculo_caida() -> void:
	_reproducir_sfx_en_pool(SFX_ESPICULO_CAIDA, 0.94, 1.06, -5.5, true)

## Reproduce el sonido de disparo de espinas a distancia del enemigo Espículo
func reproducir_sfx_espiculo_espinas() -> void:
	_reproducir_sfx_en_pool(SFX_ESPICULO_ESPINAS, 0.94, 1.06, -10.0, true)

## Reproduce el sonido de inicio de embestida de Coraza Hemática
func reproducir_sfx_coraza_embestida() -> void:
	_reproducir_sfx_en_pool(SFX_CORAZA_EMBESTIDA, 0.95, 1.05, 3.0, true)

## Reproduce el sonido de impacto/golpe de Coraza Hemática contra su objetivo
func reproducir_sfx_coraza_golpe() -> void:
	_reproducir_sfx_en_pool(SFX_CORAZA_GOLPE, 0.95, 1.05, 3.0, true)

## Reproduce el sonido al depositar un huevo de Coraza Hemática
func reproducir_sfx_coraza_poner_huevo() -> void:
	_reproducir_sfx_en_pool(SFX_CORAZA_PONER_HUEVO, 0.94, 1.06, -2.0, true)

## Reproduce el sonido cuando el huevo de Coraza Hemática se abre y deja salir enemigos
func reproducir_sfx_huevo_eclosion() -> void:
	_reproducir_sfx_en_pool(SFX_HUEVO_ECLOSION, 0.94, 1.06, -2.0, true)

## Reproduce el sonido de caída al suelo con onda expansiva del jefe Xeno-Cyst
func reproducir_sfx_xeno_cyst_caida() -> void:
	_reproducir_sfx_en_pool(SFX_XENO_CYST_CAIDA, 0.96, 1.04, 4.0, true)

## Reproduce el sonido de aparición gradual del jefe Xeno-Cyst en el mapa
func reproducir_sfx_xeno_cyst_aparicion() -> void:
	_reproducir_sfx_en_pool(SFX_XENO_CYST_APARICION, 1.0, 1.0, -2.0, true)

## Reproduce el grito de llamada de refuerzos del jefe Xeno-Cyst
func reproducir_sfx_xeno_cyst_llamada() -> void:
	_reproducir_sfx_en_pool(SFX_XENO_CYST_LLAMADA, 0.97, 1.03, -2.0, true)

## Reproduce el disparo láser de los ojos flotantes de Xeno-Cyst
func reproducir_sfx_ojo_xeno_cyst_laser() -> void:
	_reproducir_sfx_en_pool(SFX_OJO_XENO_CYST_LASER, 0.95, 1.05, -10.0, true)

## Reproduce el sonido de muerte de Xeno-Cyst y devuelve su duración exacta en segundos
func reproducir_sfx_xeno_cyst_muerte() -> float:
	_reproducir_sfx_en_pool(SFX_XENO_CYST_MUERTE, 1.0, 1.0, -1.5, true)
	if SFX_XENO_CYST_MUERTE != null:
		return maxf(SFX_XENO_CYST_MUERTE.get_length(), 1.5)
	return 2.5

## Qué hace: Reproduce el sonido de ataque de bola de fuego del Nexo Ígneo usando el pool de gameplay.
## Para qué sirve: Dar retroalimentación sonora cuando el Nexo Ígneo dispara su proyectil ígneo.
## Cómo funciona: Invoca _reproducir_sfx_en_pool() con ligera variación de tono (0.95-1.05) para evitar repetición plana.
func reproducir_sfx_nexo_igneo_ataque() -> void:
	_reproducir_sfx_en_pool(SFX_NEXO_IGNEO_ATAQUE, 0.95, 1.05, -2.0, true)

## Qué hace: Reproduce el sonido de inmersión y reaparición subterránea del Nexo Ígneo.
## Para qué sirve: Indicar auditivamente cuando el Nexo Ígneo se entierra para cambiar de ubicación en el mapa.
## Cómo funciona: Invoca _reproducir_sfx_en_pool() con variación de tono sutil (0.96-1.04) sobre el pool de gameplay.
func reproducir_sfx_nexo_igneo_enterrar() -> void:
	_reproducir_sfx_en_pool(SFX_NEXO_IGNEO_ENTERRAR, 0.96, 1.04, -2.0, true)

## Qué hace: Reproduce el sonido de la habilidad de curación del Nexo Ígneo usando el pool de gameplay.
## Para qué sirve: Dar retroalimentación sonora cuando el Nexo Ígneo sana a un aliado enemigo con su haz curativo.
## Cómo funciona: Invoca _reproducir_sfx_en_pool() con variación de tono sutil (0.96-1.04) para mantener frescura auditiva.
func reproducir_sfx_nexo_igneo_cura() -> void:
	_reproducir_sfx_en_pool(SFX_NEXO_IGNEO_CURA, 0.96, 1.04, -2.0, true)

## Qué hace: Registra un héroe afectado por la quemadura del Nexo Ígneo y activa su sonido continuo.
## Para qué sirve: Mantener sonando el crepitar de quemadura mientras al menos un héroe esté ardiendo, sin duplicar capas.
## Cómo funciona: Guarda una WeakRef del héroe por instance_id y arranca _reproductor_sfx_quemadura_nexo con fade-in.
func registrar_heroe_quemado_nexo(heroe: Node) -> void:
	if heroe == null or not is_instance_valid(heroe):
		return
	_heroes_quemados_nexo_sfx[heroe.get_instance_id()] = weakref(heroe)
	if _reproductor_sfx_quemadura_nexo == null or SFX_NEXO_IGNEO_QUEMADURA == null:
		return
	if _quemadura_nexo_activa and _reproductor_sfx_quemadura_nexo.playing:
		return
	_quemadura_nexo_activa = true
	if _tween_quemadura_nexo != null and _tween_quemadura_nexo.is_valid():
		_tween_quemadura_nexo.kill()
	_reproductor_sfx_quemadura_nexo.volume_db = -26.0
	_reproductor_sfx_quemadura_nexo.play()
	_tween_quemadura_nexo = create_tween()
	_tween_quemadura_nexo.tween_property(_reproductor_sfx_quemadura_nexo, "volume_db", VOLUMEN_SFX_QUEMADURA_NEXO_DB, 0.2)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Qué hace: Desregistra un héroe cuya quemadura terminó o que fue derrotado.
## Para qué sirve: Apagar suavemente el sonido de quemadura cuando ningún héroe sigue bajo el efecto.
## Cómo funciona: Limpia el instance_id y referencias inválidas del diccionario; si queda vacío, llama a detener_sfx_quemadura_nexo().
func desregistrar_heroe_quemado_nexo(heroe: Node) -> void:
	if heroe != null:
		_heroes_quemados_nexo_sfx.erase(heroe.get_instance_id())
	var ids_invalidos: Array = []
	for id_h in _heroes_quemados_nexo_sfx.keys():
		var wr: WeakRef = _heroes_quemados_nexo_sfx[id_h]
		var obj: Object = wr.get_ref() if wr != null else null
		if obj == null or not is_instance_valid(obj) or (obj is Node and obj.is_queued_for_deletion()):
			ids_invalidos.append(id_h)
	for id_h in ids_invalidos:
		_heroes_quemados_nexo_sfx.erase(id_h)
	if _heroes_quemados_nexo_sfx.is_empty():
		detener_sfx_quemadura_nexo(true)

## Qué hace: Detiene el bucle de sonido de quemadura del Nexo Ígneo de forma suave o inmediata.
## Para qué sirve: Evitar cortes bruscos al expirar la quemadura o detenerla limpiamente al cambiar de escena.
## Cómo funciona: Si desvanecer es true, interpola volume_db a -36 dB en 0.25s antes de hacer stop().
func detener_sfx_quemadura_nexo(desvanecer: bool = true) -> void:
	_quemadura_nexo_activa = false
	if not desvanecer:
		_heroes_quemados_nexo_sfx.clear()
	if _tween_quemadura_nexo != null and _tween_quemadura_nexo.is_valid():
		_tween_quemadura_nexo.kill()
	if _reproductor_sfx_quemadura_nexo == null:
		return
	if not desvanecer:
		_reproductor_sfx_quemadura_nexo.stop()
		_reproductor_sfx_quemadura_nexo.volume_db = VOLUMEN_SFX_QUEMADURA_NEXO_DB
		return
	if not _reproductor_sfx_quemadura_nexo.playing:
		return
	_tween_quemadura_nexo = create_tween()
	_tween_quemadura_nexo.tween_property(_reproductor_sfx_quemadura_nexo, "volume_db", -36.0, 0.25)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_quemadura_nexo.finished.connect(func():
		if not _quemadura_nexo_activa and _reproductor_sfx_quemadura_nexo != null:
			_reproductor_sfx_quemadura_nexo.stop()
			_reproductor_sfx_quemadura_nexo.volume_db = VOLUMEN_SFX_QUEMADURA_NEXO_DB
	)

## Qué hace: Reproduce el rugido de Nihil Genome durante la fase de neblina inicial del Nivel 14.
## Para qué sirve: Anunciar la aparición del ojo entre la niebla y mantener la tensión cada vez que asoma.
## Cómo funciona: Usa un AudioStreamPlayer dedicado evitando superponer dos rugidos simultáneos.
func reproducir_sfx_nihil_rugido_niebla() -> void:
	if _reproductor_sfx_nihil_rugido == null or SFX_NIHIL_RUGIDO_NIEBLA == null:
		return
	if _reproductor_sfx_nihil_rugido.playing:
		return
	if _tween_nihil_rugido != null and _tween_nihil_rugido.is_valid():
		_tween_nihil_rugido.kill()
	_reproductor_sfx_nihil_rugido.volume_db = VOLUMEN_SFX_NIHIL_RUGIDO_DB
	_reproductor_sfx_nihil_rugido.play()

## Qué hace: Detiene el rugido de Nihil Genome cuando se disipa la neblina o al salir del nivel.
## Para qué sirve: Garantizar que el rugido deje de sonar en cuanto termina la etapa de neblina.
## Cómo funciona: Si desvanecer es true, atenúa suavemente el volumen en 0.45s antes de hacer stop().
func detener_sfx_nihil_rugido_niebla(desvanecer: bool = true) -> void:
	if _tween_nihil_rugido != null and _tween_nihil_rugido.is_valid():
		_tween_nihil_rugido.kill()
	if _reproductor_sfx_nihil_rugido == null or not _reproductor_sfx_nihil_rugido.playing:
		return
	if desvanecer:
		_tween_nihil_rugido = create_tween()
		_tween_nihil_rugido.tween_property(_reproductor_sfx_nihil_rugido, "volume_db", -38.0, 0.45)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween_nihil_rugido.finished.connect(func():
			if _reproductor_sfx_nihil_rugido != null:
				_reproductor_sfx_nihil_rugido.stop()
				_reproductor_sfx_nihil_rugido.volume_db = VOLUMEN_SFX_NIHIL_RUGIDO_DB
		)
	else:
		_reproductor_sfx_nihil_rugido.stop()
		_reproductor_sfx_nihil_rugido.volume_db = VOLUMEN_SFX_NIHIL_RUGIDO_DB

## Qué hace: Reinicia la música de la niebla tras terminar completa, entrando con una atenuación suave (fade-in).
## Para qué sirve: Suavizar el ataque inicial de cada repetición después de que el audio concluye por completo.
## Cómo funciona: Arranca el reproductor desde 0.0s en -30 dB y sube gradualmente al volumen objetivo en 0.85s.
func _reproducir_siguiente_bucle_niebla_atenuado() -> void:
	if not _musica_batalla_activa or _reproductor_musica_batalla == null:
		return
	if _tween_musica_batalla != null and _tween_musica_batalla.is_valid():
		_tween_musica_batalla.kill()
	_reproductor_musica_batalla.volume_db = -30.0
	_reproductor_musica_batalla.play(0.0)
	_tween_musica_batalla = create_tween()
	_tween_musica_batalla.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_musica_batalla.tween_property(_reproductor_musica_batalla, "volume_db", _volumen_objetivo_batalla_actual, 0.85)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Qué hace: Configura un bus de audio dedicado ('NieblaEco') con retardo (eco) y reverberación larga.
## Para qué sirve: Alargar la cola final del sonido 'Niebla.wav' con eco envolvente sin afectar otros audios.
## Cómo funciona: Crea el bus en AudioServer si no existe, lo envía a 'Master' y adjunta AudioEffectDelay + AudioEffectReverb.
func _configurar_bus_niebla_eco() -> void:
	if AudioServer.get_bus_index("NieblaEco") != -1:
		return
	var idx: int = AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, "NieblaEco")
	AudioServer.set_bus_send(idx, "Master")

	var efecto_eco := AudioEffectDelay.new()
	efecto_eco.tap1_active = true
	efecto_eco.tap1_delay_ms = 320.0
	efecto_eco.tap1_level_db = -8.0
	efecto_eco.tap2_active = true
	efecto_eco.tap2_delay_ms = 640.0
	efecto_eco.tap2_level_db = -14.0
	efecto_eco.feedback_active = true
	efecto_eco.feedback_delay_ms = 420.0
	efecto_eco.feedback_level_db = -14.0
	AudioServer.add_bus_effect(idx, efecto_eco)

	var efecto_reverb := AudioEffectReverb.new()
	efecto_reverb.room_size = 0.85
	efecto_reverb.damping = 0.80
	efecto_reverb.spread = 0.85
	efecto_reverb.wet = 0.42
	efecto_reverb.dry = 0.82
	AudioServer.add_bus_effect(idx, efecto_reverb)

	# Qué hace: Filtra las frecuencias agudas en la salida del bus 'NieblaEco'.
	# Para qué sirve: Cumplir la regla de diseño sonoro eliminando cualquier silbido o chirrido metálico
	#                 al final de la cola del eco y la reverberación.
	# Cómo funciona: Aplica un filtro pasa-bajos suave en 1750 Hz para conservar solo calidez y cuerpo grave.
	var filtro_calido := AudioEffectLowPassFilter.new()
	filtro_calido.cutoff_hz = 1750.0
	filtro_calido.resonance = 0.5
	AudioServer.add_bus_effect(idx, filtro_calido)

## Qué hace: Reproduce el sonido ambiental periódico de la neblina del Nivel 14.
## Para qué sirve: Dar atmósfera sonora mientras la niebla cubre el escenario en la Fase 0.
## Cómo funciona: Usa un AudioStreamPlayer dedicado evitando superponer dos reproducciones simultáneas.
func reproducir_sfx_niebla_nivel14() -> void:
	if _reproductor_sfx_niebla_n14 == null or SFX_NIEBLA_NIVEL_14 == null:
		return
	if _reproductor_sfx_niebla_n14.playing:
		return
	if _tween_niebla_n14 != null and _tween_niebla_n14.is_valid():
		_tween_niebla_n14.kill()
	_reproductor_sfx_niebla_n14.volume_db = VOLUMEN_SFX_NIEBLA_N14_DB
	_reproductor_sfx_niebla_n14.play()

## Qué hace: Detiene el sonido de la neblina del Nivel 14 de forma suave o inmediata.
## Para qué sirve: Limpiar el audio si se sale del nivel o se reinicia la batalla.
## Cómo funciona: Si desvanecer es true, atenúa en 0.45s antes de hacer stop().
func detener_sfx_niebla_nivel14(desvanecer: bool = true) -> void:
	if _tween_niebla_n14 != null and _tween_niebla_n14.is_valid():
		_tween_niebla_n14.kill()
	if _reproductor_sfx_niebla_n14 == null or not _reproductor_sfx_niebla_n14.playing:
		return
	if desvanecer:
		_tween_niebla_n14 = create_tween()
		_tween_niebla_n14.tween_property(_reproductor_sfx_niebla_n14, "volume_db", -38.0, 0.45)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween_niebla_n14.finished.connect(func():
			if _reproductor_sfx_niebla_n14 != null:
				_reproductor_sfx_niebla_n14.stop()
				_reproductor_sfx_niebla_n14.volume_db = VOLUMEN_SFX_NIEBLA_N14_DB
		)
	else:
		_reproductor_sfx_niebla_n14.stop()
		_reproductor_sfx_niebla_n14.volume_db = VOLUMEN_SFX_NIEBLA_N14_DB

## Qué hace: Configura el bus dedicado 'NihilRayo' con filtro pasa-bajos y reverberación colosal.
## Para qué sirve: Transformar la copia del rayo en un sonido masivo, grave y sin frecuencias agudas chirriantes.
## Cómo funciona: Crea el bus en AudioServer, lo envía a 'Master' y adjunta LowPassFilter (1650 Hz) + Reverb amplio.
func _configurar_bus_nihil_rayo() -> void:
	if AudioServer.get_bus_index("NihilRayo") != -1:
		return
	var idx: int = AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, "NihilRayo")
	AudioServer.set_bus_send(idx, "Master")

	var filtro := AudioEffectLowPassFilter.new()
	filtro.cutoff_hz = 1650.0
	filtro.resonance = 0.45
	AudioServer.add_bus_effect(idx, filtro)

	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.85
	reverb.damping = 0.78
	reverb.spread = 0.85
	reverb.wet = 0.42
	reverb.dry = 0.85
	AudioServer.add_bus_effect(idx, reverb)

## Qué hace: Inicia el sonido colosal y sostenido del Rayo Cataclísmico de Nihil Genome.
## Para qué sirve: Acompañar la carga y el barrido completo del rayo del jefe final del Nivel 14.
## Cómo funciona: Reproduce ReproductorSfxNihilRayo (pitch 0.72 en bus 'NihilRayo') con fade-in de 0.15s.
func iniciar_sfx_nihil_rayo() -> void:
	if _reproductor_sfx_nihil_rayo == null or SFX_NIHIL_RAYO == null:
		return
	_nihil_rayo_activo = true
	if _tween_nihil_rayo != null and _tween_nihil_rayo.is_valid():
		_tween_nihil_rayo.kill()
	_reproductor_sfx_nihil_rayo.volume_db = -24.0
	_reproductor_sfx_nihil_rayo.play(0.0)
	_tween_nihil_rayo = create_tween()
	_tween_nihil_rayo.tween_property(_reproductor_sfx_nihil_rayo, "volume_db", VOLUMEN_SFX_NIHIL_RAYO_DB, 0.15)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Qué hace: Detiene el sonido del rayo de Nihil Genome con desvanecimiento suave o inmediato.
## Para qué sirve: Finalizar el audio limpiamente al colapsar el rayo o al derrotar/salir del jefe.
## Cómo funciona: Si desvanecer es true, atenúa a -36 dB en 0.35s antes de hacer stop().
func detener_sfx_nihil_rayo(desvanecer: bool = true) -> void:
	_nihil_rayo_activo = false
	if _tween_nihil_rayo != null and _tween_nihil_rayo.is_valid():
		_tween_nihil_rayo.kill()
	if _reproductor_sfx_nihil_rayo == null:
		return
	if not desvanecer:
		_reproductor_sfx_nihil_rayo.stop()
		_reproductor_sfx_nihil_rayo.volume_db = VOLUMEN_SFX_NIHIL_RAYO_DB
		return
	if not _reproductor_sfx_nihil_rayo.playing:
		return
	_tween_nihil_rayo = create_tween()
	_tween_nihil_rayo.tween_property(_reproductor_sfx_nihil_rayo, "volume_db", -36.0, 0.35)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_nihil_rayo.finished.connect(func():
		if not _nihil_rayo_activo and _reproductor_sfx_nihil_rayo != null:
			_reproductor_sfx_nihil_rayo.stop()
			_reproductor_sfx_nihil_rayo.volume_db = VOLUMEN_SFX_NIHIL_RAYO_DB
	)

## Qué hace: Reproduce el sonido de ataque al suelo del brazo tenaza de Nihil Genome.
## Para qué sirve: Dar impacto sonoro cuando la tenaza izquierda golpea y desgarra el suelo.
## Cómo funciona: Usa el pool de gameplay con ligera variación de tono (0.96-1.04).
func reproducir_sfx_nihil_ataque_tenaza() -> void:
	_reproducir_sfx_en_pool(SFX_NIHIL_ATAQUE_TENAZA, 0.96, 1.04, 4.5, true)

## Qué hace: Reproduce el sonido de ataque al suelo del brazo de garra de Nihil Genome.
## Para qué sirve: Dar impacto sonoro cuando la garra derecha entra en contacto con el suelo.
## Cómo funciona: Usa el pool de gameplay con ligera variación de tono (0.96-1.04).
func reproducir_sfx_nihil_ataque_garra() -> void:
	_reproducir_sfx_en_pool(SFX_NIHIL_ATAQUE_GARRA, 0.96, 1.04, 4.5, true)

## Qué hace: Reproduce el sonido de derrumbe cuando Nihil Genome tira una plataforma flotante.
## Para qué sirve: Reforzar auditivamente la caída y destrucción de la isla en el Nivel 14.
## Cómo funciona: Usa el pool de gameplay con variación de tono sutil (0.97-1.03).
func reproducir_sfx_nihil_isla_caida() -> void:
	_reproducir_sfx_en_pool(SFX_NIHIL_ISLA_CAIDA, 0.97, 1.03, 1.0, true)

## Inicia el bucle continuo del rayo de Xeno-Cyst mientras el rayo permanezca activo
func iniciar_sfx_xeno_cyst_rayo() -> void:
	if _reproductor_sfx_xeno_cyst_rayo == null or SFX_XENO_CYST_RAYO == null:
		return
	_xeno_cyst_rayo_activo = true
	if _tween_xeno_cyst_rayo != null and _tween_xeno_cyst_rayo.is_valid():
		_tween_xeno_cyst_rayo.kill()
	_reproductor_sfx_xeno_cyst_rayo.volume_db = -24.0
	_reproductor_sfx_xeno_cyst_rayo.play(0.0)
	_tween_xeno_cyst_rayo = create_tween()
	_tween_xeno_cyst_rayo.tween_property(_reproductor_sfx_xeno_cyst_rayo, "volume_db", VOLUMEN_SFX_XENO_CYST_RAYO_DB, 0.12)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Detiene el sonido continuo del rayo de Xeno-Cyst al finalizar o morir el jefe
func detener_sfx_xeno_cyst_rayo(desvanecer: bool = true) -> void:
	_xeno_cyst_rayo_activo = false
	if _tween_xeno_cyst_rayo != null and _tween_xeno_cyst_rayo.is_valid():
		_tween_xeno_cyst_rayo.kill()
	if _reproductor_sfx_xeno_cyst_rayo == null:
		return
	if not desvanecer:
		_reproductor_sfx_xeno_cyst_rayo.stop()
		_reproductor_sfx_xeno_cyst_rayo.volume_db = VOLUMEN_SFX_XENO_CYST_RAYO_DB
		return
	if not _reproductor_sfx_xeno_cyst_rayo.playing:
		return
	_tween_xeno_cyst_rayo = create_tween()
	_tween_xeno_cyst_rayo.tween_property(_reproductor_sfx_xeno_cyst_rayo, "volume_db", -36.0, 0.25)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_xeno_cyst_rayo.finished.connect(func():
		if not _xeno_cyst_rayo_activo and _reproductor_sfx_xeno_cyst_rayo != null:
			_reproductor_sfx_xeno_cyst_rayo.stop()
			_reproductor_sfx_xeno_cyst_rayo.volume_db = VOLUMEN_SFX_XENO_CYST_RAYO_DB
	)

var _reproductor_embolia_muerte: AudioStreamPlayer = null
var _tween_embolia_muerte: Tween = null
var _embolia_muerte_activa: bool = false
var _reproductor_nihil_muerte: AudioStreamPlayer = null
var _tween_nihil_muerte: Tween = null
var _nihil_muerte_activa: bool = false

## Reproduce el sonido de muerte del jefe Megacariocito Aberrante sosteniéndolo y atenuándolo hasta que desaparece
func reproducir_sfx_embolia_muerte(duracion_desvanecimiento: float = 3.2) -> void:
	detener_sfx_embolia_muerte()
	if SFX_EMBOLIA_MUERTE == null:
		return
	_embolia_muerte_activa = true
	_reproductor_embolia_muerte = AudioStreamPlayer.new()
	_reproductor_embolia_muerte.name = "ReproductorSfxEmboliaMuerte"
	_reproductor_embolia_muerte.bus = "Master"
	_reproductor_embolia_muerte.stream = SFX_EMBOLIA_MUERTE
	_reproductor_embolia_muerte.volume_db = 5.0
	add_child(_reproductor_embolia_muerte)

	_reproductor_embolia_muerte.finished.connect(func():
		# Al terminar, vuelve a reproducirse conservando la atenuación actual del Tween
		if _embolia_muerte_activa and is_instance_valid(_reproductor_embolia_muerte):
			_reproductor_embolia_muerte.play()
	)
	_reproductor_embolia_muerte.play()

	var tiempo_sostenido: float = minf(0.9, maxf(duracion_desvanecimiento * 0.3, 0.1))
	var tiempo_caida: float = maxf(duracion_desvanecimiento - tiempo_sostenido, 0.2)
	_tween_embolia_muerte = create_tween()
	_tween_embolia_muerte.tween_interval(tiempo_sostenido)
	_tween_embolia_muerte.tween_property(_reproductor_embolia_muerte, "volume_db", -34.0, tiempo_caida)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_embolia_muerte.tween_callback(detener_sfx_embolia_muerte)

## Detiene inmediatamente el sonido de muerte del jefe al terminar su desaparición
func detener_sfx_embolia_muerte() -> void:
	_embolia_muerte_activa = false
	if _tween_embolia_muerte != null and _tween_embolia_muerte.is_valid():
		_tween_embolia_muerte.kill()
	_tween_embolia_muerte = null
	if _reproductor_embolia_muerte != null and is_instance_valid(_reproductor_embolia_muerte):
		_reproductor_embolia_muerte.stop()
		_reproductor_embolia_muerte.queue_free()
	_reproductor_embolia_muerte = null

## Qué hace: Reproduce el sonido de muerte del jefe final Nihil Genome a volumen alto durante su agonía y disolución.
## Para qué sirve: Dar impacto sonoro contundente a la derrota de Nihil Genome en el Nivel 14.
## Cómo funciona: Crea un AudioStreamPlayer dedicado a 6.0 dB, lo sostiene durante el temblor y lo atenúa al final.
func reproducir_sfx_nihil_muerte(duracion_desvanecimiento: float = 5.0) -> void:
	detener_sfx_nihil_muerte()
	if SFX_NIHIL_MUERTE == null:
		return
	_nihil_muerte_activa = true
	_reproductor_nihil_muerte = AudioStreamPlayer.new()
	_reproductor_nihil_muerte.name = "ReproductorSfxNihilMuerte"
	_reproductor_nihil_muerte.bus = "Master"
	_reproductor_nihil_muerte.stream = SFX_NIHIL_MUERTE
	_reproductor_nihil_muerte.volume_db = 6.0
	add_child(_reproductor_nihil_muerte)

	_reproductor_nihil_muerte.finished.connect(func():
		if _nihil_muerte_activa and is_instance_valid(_reproductor_nihil_muerte):
			_reproductor_nihil_muerte.play()
	)
	_reproductor_nihil_muerte.play()

	var tiempo_sostenido: float = minf(2.2, maxf(duracion_desvanecimiento * 0.45, 0.2))
	var tiempo_caida: float = maxf(duracion_desvanecimiento - tiempo_sostenido, 0.3)
	_tween_nihil_muerte = create_tween()
	_tween_nihil_muerte.tween_interval(tiempo_sostenido)
	_tween_nihil_muerte.tween_property(_reproductor_nihil_muerte, "volume_db", -34.0, tiempo_caida)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween_nihil_muerte.tween_callback(detener_sfx_nihil_muerte)

## Qué hace: Detiene y libera el reproductor de muerte de Nihil Genome.
## Para qué sirve: Evitar fugas o que el sonido quede activo al terminar la secuencia o salir del nivel.
## Cómo funciona: Detiene el tween activo, para el AudioStreamPlayer y lo libera con queue_free().
func detener_sfx_nihil_muerte() -> void:
	_nihil_muerte_activa = false
	if _tween_nihil_muerte != null and _tween_nihil_muerte.is_valid():
		_tween_nihil_muerte.kill()
	_tween_nihil_muerte = null
	if _reproductor_nihil_muerte != null and is_instance_valid(_reproductor_nihil_muerte):
		_reproductor_nihil_muerte.stop()
		_reproductor_nihil_muerte.queue_free()
	_reproductor_nihil_muerte = null

## Reproduce la provocación / atracción de enemigos de Phagos
func reproducir_sfx_phagos_provocacion() -> void:
	_reproducir_sfx_en_pool(SFX_PHAGOS_PROVOCACION, 0.97, 1.03)

## Reproduce la onda de choque / repulsión de Phagos
func reproducir_sfx_phagos_repulsion() -> void:
	_reproducir_sfx_en_pool(SFX_PHAGOS_REPULSION, 0.97, 1.03)

## Reproduce el pulso eléctrico de la tarjeta Bastión Sináptico de Phagos
func reproducir_sfx_phagos_bastion_sinaptico() -> void:
	_reproducir_sfx_en_pool(SFX_PHAGOS_BASTION_SINAPTICO, 0.96, 1.04)


# --- MÉTODOS DE CICLO DE VIDA ---

# Función que se ejecuta automáticamente cuando el nodo entra al árbol de la escena por primera vez.
# Qué hace: Valida la configuración y muestra un mensaje de confirmación en la consola.
# Para qué sirve: Asegurar que el Singleton está activo al iniciar el juego.
# Cómo funciona: Godot invoca `_ready()` en todos los Autoloads antes de cargar la escena principal.
func _ready() -> void:
	if OS.get_name() == "Android":
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
		get_tree().quit_on_go_back = false
		get_tree().auto_accept_quit = false
	_cargar_idioma()
	_inicializar_audio_ui()
	cargar_progreso_desde_disco()
	cargar_records_supervivencia()
	print("[GestorGlobal] Singleton inicializado con éxito.")
	print("[GestorGlobal] Escuadrón activo predeterminado: ", escuadron_seleccionado)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and OS.get_name() == "Android":
		_manejar_solicitud_atras_android()


func _manejar_solicitud_atras_android() -> void:
	var ahora_msec: int = Time.get_ticks_msec()
	if _ultimo_atras_android_msec >= 0 and ahora_msec - _ultimo_atras_android_msec <= VENTANA_CONFIRMACION_ATRAS_MS:
		_ultimo_atras_android_msec = -1
		_ocultar_aviso_atras_android()
		get_tree().quit()
		return

	_ultimo_atras_android_msec = ahora_msec
	_version_aviso_atras_android += 1
	var version_aviso: int = _version_aviso_atras_android
	_mostrar_aviso_atras_android()
	get_tree().create_timer(float(VENTANA_CONFIRMACION_ATRAS_MS) / 1000.0).timeout.connect(
		_al_terminar_ventana_confirmacion_atras.bind(version_aviso)
	)


func _mostrar_aviso_atras_android() -> void:
	if _aviso_atras_android == null:
		_aviso_atras_android = CanvasLayer.new()
		_aviso_atras_android.layer = 100

		var centro := CenterContainer.new()
		centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_aviso_atras_android.add_child(centro)

		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(300, 0)
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color(0.025, 0.07, 0.11, 0.96)
		estilo.border_width_left = 2
		estilo.border_width_top = 2
		estilo.border_width_right = 2
		estilo.border_width_bottom = 2
		estilo.border_color = Color(0.3, 0.77, 0.94, 0.95)
		estilo.corner_radius_top_left = 12
		estilo.corner_radius_top_right = 12
		estilo.corner_radius_bottom_right = 12
		estilo.corner_radius_bottom_left = 12
		estilo.shadow_color = Color(0, 0, 0, 0.5)
		estilo.shadow_size = 8
		panel.add_theme_stylebox_override("panel", estilo)
		centro.add_child(panel)

		var margen := MarginContainer.new()
		margen.add_theme_constant_override("margin_left", 20)
		margen.add_theme_constant_override("margin_top", 14)
		margen.add_theme_constant_override("margin_right", 20)
		margen.add_theme_constant_override("margin_bottom", 14)
		panel.add_child(margen)

		var etiqueta := Label.new()
		etiqueta.text = tr("mobile_exit_back_prompt")
		etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		etiqueta.add_theme_color_override("font_color", Color(0.9, 0.97, 1))
		etiqueta.add_theme_font_size_override("font_size", 17)
		margen.add_child(etiqueta)

		add_child(_aviso_atras_android)

	_aviso_atras_android.visible = true


func _ocultar_aviso_atras_android() -> void:
	if is_instance_valid(_aviso_atras_android):
		_aviso_atras_android.visible = false


func _al_terminar_ventana_confirmacion_atras(version_aviso: int) -> void:
	if version_aviso != _version_aviso_atras_android:
		return
	_ultimo_atras_android_msec = -1
	_ocultar_aviso_atras_android()


func establecer_idioma(codigo_idioma: String) -> void:
	idioma_actual = codigo_idioma
	TranslationServer.set_locale(codigo_idioma)
	var cfg := ConfigFile.new()
	cfg.load(RUTA_AJUSTES_GENERALES)
	cfg.set_value("general", "idioma", codigo_idioma)
	cfg.set_value("general", "selector_idioma_inicial_completado", true)
	cfg.save(RUTA_AJUSTES_GENERALES)
	selector_idioma_inicial_completado = true


func _cargar_idioma() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_AJUSTES_GENERALES) == OK:
		var guardado: String = str(cfg.get_value("general", "idioma", "es"))
		idioma_actual = guardado
		selector_idioma_inicial_completado = bool(cfg.get_value("general", "selector_idioma_inicial_completado", false))
		camara_seguimiento_multiple = bool(cfg.get_value("jugabilidad", "camara_seguimiento_multiple", false))
		seleccion_constante_historia = bool(cfg.get_value("jugabilidad", "seleccion_constante_historia", false))
		seleccion_constante_supervivencia = bool(cfg.get_value("jugabilidad", "seleccion_constante_supervivencia", false))
		TranslationServer.set_locale(guardado)


func establecer_camara_seguimiento_multiple(activo: bool) -> void:
	camara_seguimiento_multiple = activo
	var cfg := ConfigFile.new()
	cfg.load(RUTA_AJUSTES_GENERALES)
	cfg.set_value("jugabilidad", "camara_seguimiento_multiple", activo)
	cfg.save(RUTA_AJUSTES_GENERALES)
	ajustes_jugabilidad_cambiados.emit()


func establecer_seleccion_constante_historia(activo: bool) -> void:
	seleccion_constante_historia = activo
	var cfg := ConfigFile.new()
	cfg.load(RUTA_AJUSTES_GENERALES)
	cfg.set_value("jugabilidad", "seleccion_constante_historia", activo)
	cfg.save(RUTA_AJUSTES_GENERALES)
	ajustes_jugabilidad_cambiados.emit()


func establecer_seleccion_constante_supervivencia(activo: bool) -> void:
	seleccion_constante_supervivencia = activo
	var cfg := ConfigFile.new()
	cfg.load(RUTA_AJUSTES_GENERALES)
	cfg.set_value("jugabilidad", "seleccion_constante_supervivencia", activo)
	cfg.save(RUTA_AJUSTES_GENERALES)
	ajustes_jugabilidad_cambiados.emit()


# --- FUNCIONES DE GESTIÓN DEL ESCUADRÓN ---

# Función para seleccionar o reemplazar los héroes del escuadrón.
# Qué hace: Recibe un array de IDs de héroes y valida que cumpla las reglas antes de guardarlo.
# Para qué sirve: Asegura que la regla de negocio de "exactamente 3 héroes" se respete.
# Cómo funciona: Utiliza condicionales `if` para revisar la longitud del array y la existencia de los IDs.
func establecer_escuadron(nuevos_heroes: Array[String]) -> bool:
	# Verificamos que el tamaño sea exactamente de 3 héroes según lo estipulado en DISENO.md.
	if nuevos_heroes.size() != 3:
		push_warning("[GestorGlobal] El escuadrón debe tener exactamente 3 héroes.")
		return false
	
	# Verificamos mediante un bucle `for` que cada ID exista realmente dentro del catálogo de héroes.
	for heroe_id in nuevos_heroes:
		if not catalogo_heroes.has(heroe_id):
			push_error("[GestorGlobal] El héroe con ID '%s' no existe en el catálogo." % heroe_id)
			return false
	
	# Asignamos el nuevo escuadrón y emitimos la señal para actualizar cualquier interfaz abierta.
	escuadron_seleccionado = nuevos_heroes.duplicate()
	escuadron_actualizado.emit(escuadron_seleccionado)
	print("[GestorGlobal] Nuevo escuadrón configurado: ", escuadron_seleccionado)
	return true


# Función para consultar los datos completos de los héroes en el escuadrón actual.
# Qué hace: Transforma la lista de IDs seleccionados en una lista con todos sus datos estadísticos.
# Para qué sirve: Para que la escena de batalla o la de equipamiento lean directamente toda la información.
# Cómo funciona: Itera por cada ID en `escuadron_seleccionado` y extrae su diccionario del catálogo.
func obtener_datos_escuadron() -> Array[Dictionary]:
	var datos_completos: Array[Dictionary] = []
	for heroe_id in escuadron_seleccionado:
		if catalogo_heroes.has(heroe_id):
			datos_completos.append(catalogo_heroes[heroe_id])
	return datos_completos


# ==============================================================================
# CONSULTA DE ESCENA ESPECIALIZADA: obtener_escena_heroe(id_heroe) -> PackedScene
# ==============================================================================
# Qué hace: Busca y devuelve la escena específica (PackedScene) de un héroe si está definida en el catálogo.
# Para qué sirve: Permite que el sistema de despliegue en NivelBatalla instancie automáticamente
#                 escenas especializadas (como la escena modular de Lyra: Lyra.tscn) en lugar de la genérica Heroe.tscn.
# Cómo funciona:
# 1. Consulta si el héroe existe en 'catalogo_heroes' mediante catalogo_heroes.has(id_heroe).
# 2. Revisa si contiene la clave "escena_tscn".
# 3. Verifica con ResourceLoader.exists() que el archivo exista realmente en la ruta de recursos.
# 4. Carga la escena mediante load() y la retorna tipada como PackedScene. Si no existe, retorna null.
func obtener_escena_heroe(id_heroe: String) -> PackedScene:
	if catalogo_heroes.has(id_heroe):
		var datos_heroe: Dictionary = catalogo_heroes[id_heroe]
		if datos_heroe.has("escena_tscn"):
			var ruta_escena: String = str(datos_heroe["escena_tscn"])
			if ResourceLoader.exists(ruta_escena):
				return load(ruta_escena) as PackedScene
			else:
				push_warning("[GestorGlobal] Advertencia: La escena '%s' no se encontró en disco." % ruta_escena)
	return null


# --- FUNCIONES DE INVENTARIO Y PROGRESO ---

# Función para añadir un nuevo artefacto al inventario.
# Qué hace: Inserta un nuevo elemento al arreglo de artefactos.
# Para qué sirve: Recompensar al jugador tras vencer bacterias o completar niveles.
# Cómo funciona: `append()` añade el elemento al final del Array y luego se emite la señal correspondiente.
func agregar_artefacto(artefacto: Dictionary) -> void:
	inventario_artefactos.append(artefacto)
	inventario_actualizado.emit(inventario_artefactos)
	print("[GestorGlobal] Artefacto añadido: ", artefacto.get("nombre", "Desconocido"))


# Función para sumar biomoléculas (moneda del juego).
# Qué hace: Incrementa el contador de biomoléculas verificando que la cantidad sea positiva.
# Para qué sirve: Economía del juego.
# Cómo funciona: Aplica una suma acumulativa con el operador `+=`.
func sumar_biomoleculas(cantidad: int) -> void:
	if cantidad > 0:
		progreso_jugador["biomoleculas"] += cantidad
		print("[GestorGlobal] Biomoléculas actuales: ", progreso_jugador["biomoleculas"])


# ==============================================================================
# RETROALIMENTACIÓN DE COMBATE: GENERADOR DE PARTÍCULAS DE IMPACTO
# ==============================================================================
## Genera un estallido de partículas pixel art en la posición de impacto contra un enemigo.
## - Lyra arco base: Azul cian brillante (Color(0.2, 0.7, 1.3))
## - Lyra daga base: Verde bio-ácido (Color(0.25, 1.2, 0.4))
## - Lyra desatada (arco o daga): Rojo carmesí intenso (Color(1.6, 0.15, 0.25))
## - Aura rayo: Verde bio-luminiscente (Color(0.3, 1.25, 0.45))
## - Phagos escudo/embestida: Dorado radiante (Color(1.3, 0.95, 0.2))
func generar_particulas_impacto(pos_global: Vector2, color_particulas: Color, cantidad: int = 14) -> void:
	var arbol: SceneTree = get_tree()
	var escena_raiz: Node = arbol.current_scene if arbol != null else null
	if escena_raiz == null:
		return

	# Buscar contenedor adecuado en la escena (Entidades o raíz)
	var contenedor: Node = escena_raiz.get_node_or_null("Entidades")
	if contenedor == null:
		contenedor = escena_raiz

	var efecto_script = load("res://scripts/Efectos/EfectoImpacto.gd")
	if efecto_script != null and efecto_script.has_method("crear_impacto"):
		efecto_script.crear_impacto(contenedor, pos_global, color_particulas, cantidad)


# ==============================================================================
# MÉTODOS DEL SISTEMA DE EXPERIENCIA Y HABILIDADES ESCALABLE
# ==============================================================================

## Asegura que un héroe tenga su entrada de progresión inicializada (escalabilidad para futuros héroes)
func asegurar_datos_progreso_heroe(id_h: String) -> Dictionary:
	if not progreso_heroes.has(id_h):
		progreso_heroes[id_h] = {
			"nivel": 1,
			"experiencia": 0,
			"puntos_habilidad_disponibles": 1,
			"puntos_habilidad_totales": 1,
			"pasiva_1_desbloqueada": false,
			"pasiva_2_desbloqueada": false,
			"mejora_activable_desbloqueada": false,
			"segunda_activable_desbloqueada": false
		}
	return progreso_heroes[id_h]


## Devuelve la cantidad de experiencia necesaria para pasar del nivel actual al siguiente
func obtener_xp_requerida_para_siguiente_nivel(nivel_actual: int) -> int:
	if nivel_actual >= 10:
		return 0 # Nivel máximo
	if nivel_actual < TABLA_XP_NIVELES.size():
		return TABLA_XP_NIVELES[nivel_actual]
	return 2600 + (nivel_actual - 9) * 600


## Otorga experiencia a un héroe específico (ej. al matar a un enemigo)
func otorgar_experiencia_a_heroe(id_h: String, cantidad_xp: int) -> void:
	if cantidad_xp <= 0:
		return
	var datos: Dictionary = asegurar_datos_progreso_heroe(id_h)
	var nivel_actual: int = int(datos.get("nivel", 1))
	if nivel_actual >= 10:
		return # Nivel máximo alcanzado

	var xp_efectiva: int = cantidad_xp
	if boost_xp_oculto_activo:
		xp_efectiva = int(round(float(cantidad_xp) * 2.5))

	var xp_actual: int = int(datos.get("experiencia", 0)) + xp_efectiva
	var subio: bool = false

	while nivel_actual < 10:
		var xp_req: int = obtener_xp_requerida_para_siguiente_nivel(nivel_actual)
		if xp_actual >= xp_req:
			xp_actual -= xp_req
			nivel_actual += 1
			datos["nivel"] = nivel_actual
			datos["puntos_habilidad_disponibles"] = int(datos.get("puntos_habilidad_disponibles", 0)) + 1
			datos["puntos_habilidad_totales"] = int(datos.get("puntos_habilidad_totales", 0)) + 1
			subio = true
			if boost_xp_oculto_activo:
				boost_xp_oculto_activo = false
			heroe_subio_nivel.emit(id_h, nivel_actual)
			print("[GestorGlobal] ¡Héroe '%s' subió a Nivel %d! Puntos disponibles: %d" % [id_h, nivel_actual, datos["puntos_habilidad_disponibles"]])
		else:
			break

	datos["experiencia"] = xp_actual
	if subio:
		reproducir_sfx_subir_nivel_heroe()
	var xp_req_final: int = obtener_xp_requerida_para_siguiente_nivel(nivel_actual)
	heroe_experiencia_actualizada.emit(id_h, xp_actual, xp_req_final)
	guardar_progreso_en_disco()


## Otorga experiencia colectiva por igual a los 3 héroes del escuadrón activo (ej. al terminar nivel)
func otorgar_experiencia_escuadron(cantidad_xp: int) -> void:
	print("[GestorGlobal] Otorgando %d XP a cada héroe del escuadrón: %s" % [cantidad_xp, escuadron_seleccionado])
	for heroe_id in escuadron_seleccionado:
		otorgar_experiencia_a_heroe(heroe_id, cantidad_xp)


## Intenta comprar / desbloquear una habilidad o pasiva con puntos de habilidad
func desbloquear_habilidad(id_h: String, tipo_habilidad: String) -> bool:
	var datos: Dictionary = asegurar_datos_progreso_heroe(id_h)
	var puntos_disp: int = int(datos.get("puntos_habilidad_disponibles", 0))

	var costo: int = 0
	var campo_clave: String = ""

	match tipo_habilidad:
		"pasiva_1":
			costo = COSTO_PUNTOS_PASIVA_1
			campo_clave = "pasiva_1_desbloqueada"
		"pasiva_2":
			costo = COSTO_PUNTOS_PASIVA_2
			campo_clave = "pasiva_2_desbloqueada"
		"mejora_activable":
			costo = COSTO_PUNTOS_MEJORA_ACTIVABLE
			campo_clave = "mejora_activable_desbloqueada"
		"segunda_activable":
			costo = COSTO_PUNTOS_SEGUNDA_ACTIVABLE
			campo_clave = "segunda_activable_desbloqueada"
		_:
			push_warning("[GestorGlobal] Tipo de habilidad desconocido: " + tipo_habilidad)
			return false

	if bool(datos.get(campo_clave, false)):
		push_warning("[GestorGlobal] La habilidad '%s' ya está desbloqueada para %s." % [tipo_habilidad, id_h])
		return false

	if puntos_disp < costo:
		push_warning("[GestorGlobal] Puntos insuficientes para desbloquear '%s' (Requiere %d, tienes %d)." % [tipo_habilidad, costo, puntos_disp])
		return false

	datos["puntos_habilidad_disponibles"] = puntos_disp - costo
	datos[campo_clave] = true
	habilidades_heroe_actualizadas.emit(id_h)
	guardar_progreso_en_disco()
	print("[GestorGlobal] Habilidad '%s' desbloqueada con éxito para %s. Puntos restantes: %d" % [tipo_habilidad, id_h, datos["puntos_habilidad_disponibles"]])
	return true


## Restablece los puntos de habilidad invertidos por el héroe (útil para pruebas y calibración)
func restablecer_puntos_habilidad(id_h: String) -> void:
	var datos: Dictionary = asegurar_datos_progreso_heroe(id_h)
	var total_puntos: int = int(datos.get("puntos_habilidad_totales", int(datos.get("nivel", 1))))
	datos["pasiva_1_desbloqueada"] = false
	datos["pasiva_2_desbloqueada"] = false
	datos["mejora_activable_desbloqueada"] = false
	datos["segunda_activable_desbloqueada"] = false
	datos["puntos_habilidad_disponibles"] = total_puntos
	datos["puntos_habilidad_totales"] = total_puntos
	habilidades_heroe_actualizadas.emit(id_h)
	guardar_progreso_en_disco()
	print("[GestorGlobal] Puntos de habilidad restablecidos para %s. Puntos devueltos: %d" % [id_h, total_puntos])


## Sube de nivel a un héroe directamente o a todos los héroes (función para modo pruebas)
func subir_nivel_heroe_prueba(id_h: String = "") -> void:
	var heroes_a_subir: Array[String] = []
	if id_h != "" and catalogo_heroes.has(id_h):
		heroes_a_subir.append(id_h)
	else:
		heroes_a_subir = ["lyra", "macrofago", "dendritica"]

	for id_heroe_subir in heroes_a_subir:
		var datos: Dictionary = asegurar_datos_progreso_heroe(id_heroe_subir)
		var nivel_actual: int = int(datos.get("nivel", 1))
		if nivel_actual < 10:
			datos["nivel"] = nivel_actual + 1
			datos["experiencia"] = 0
			datos["puntos_habilidad_disponibles"] = int(datos.get("puntos_habilidad_disponibles", 0)) + 1
			datos["puntos_habilidad_totales"] = int(datos.get("puntos_habilidad_totales", 0)) + 1
			
			var req: int = obtener_xp_requerida_para_siguiente_nivel(datos["nivel"])
			reproducir_sfx_subir_nivel_heroe()
			heroe_subio_nivel.emit(id_heroe_subir, datos["nivel"])
			heroe_experiencia_actualizada.emit(id_heroe_subir, 0, req)
			habilidades_heroe_actualizadas.emit(id_heroe_subir)
			print("[GestorGlobal] ¡Pruebas: %s subió a Nivel %d! Puntos disp: %d" % [
				id_heroe_subir, datos["nivel"], datos["puntos_habilidad_disponibles"]
			])
		else:
			print("[GestorGlobal] %s ya se encuentra en el nivel máximo (10)." % id_heroe_subir)

	guardar_progreso_en_disco()


## Restablece el nivel y experiencia del héroe a Nivel 1 (función para modo pruebas)
func restablecer_nivel_heroe(id_h: String) -> void:
	var datos: Dictionary = asegurar_datos_progreso_heroe(id_h)
	datos["nivel"] = 1
	datos["experiencia"] = 0
	datos["puntos_habilidad_disponibles"] = 1
	datos["puntos_habilidad_totales"] = 1
	datos["pasiva_1_desbloqueada"] = false
	datos["pasiva_2_desbloqueada"] = false
	datos["mejora_activable_desbloqueada"] = false
	datos["segunda_activable_desbloqueada"] = false
	heroe_subio_nivel.emit(id_h, 1)
	heroe_experiencia_actualizada.emit(id_h, 0, TABLA_XP_NIVELES[1])
	habilidades_heroe_actualizadas.emit(id_h)
	guardar_progreso_en_disco()
	print("[GestorGlobal] ¡Nivel y experiencia restablecidos a Nivel 1 para %s!" % id_h)


## Calcula los multiplicadores o valores de estadísticas escaladas según el nivel actual del héroe (1 a 10)
## En cada nivel se incrementa proporcionalmente vida máxima, ataque, cadencia y defensa:
func obtener_estadisticas_escaladas(id_h: String) -> Dictionary:
	var stats_base: Dictionary = {}
	if catalogo_heroes.has(id_h):
		stats_base = catalogo_heroes[id_h]

	var nivel_h: int = 1
	if progreso_heroes.has(id_h):
		nivel_h = clampi(int(progreso_heroes[id_h].get("nivel", 1)), 1, 10)

	var vida_base: float = float(stats_base.get("vida_maxima", 100.0))
	var ataque_base: float = float(stats_base.get("ataque", 18.0))
	var defensa_base: float = float(stats_base.get("defensa", 5.0))
	var cadencia_base: float = 1.0

	# Incremento por nivel adicional:
	# +7% vida por nivel
	# +6% ataque por nivel
	# +1 defensa por nivel
	# +2.5% velocidad de ataque por nivel (reduce tiempo_entre_ataques)
	var factor_nivel: float = float(nivel_h - 1)

	var vida_escalada: float = vida_base * (1.0 + (factor_nivel * 0.07))
	var ataque_escalado: float = ataque_base * (1.0 + (factor_nivel * 0.06))
	var defensa_escalada: float = defensa_base + (factor_nivel * 1.0)
	var cadencia_mult: float = 1.0 / (1.0 + (factor_nivel * 0.025))

	return {
		"nivel": nivel_h,
		"vida_maxima": vida_escalada,
		"ataque": ataque_escalado,
		"defensa": defensa_escalada,
		"multiplicador_tiempo_ataque": cadencia_mult
	}


## Reinicia el estado transitorio de la partida (salud de héroes y mejoras de nivel elegidas)
## Se invoca al iniciar una partida nueva o al salir al Menú Principal.
func reiniciar_estado_partida() -> void:
	estado_vida_escuadron.clear()
	mejoras_seleccionadas_por_nivel.clear()
	contador_bajas_lyra = 0
	sobrecarga_inmune_acumulada_cargas = 0
	bono_hp_cosecha_desatada = 0.0
	bono_defensa_fagocitosis_adaptativa = 0.0
	frenesi_cargas_campana = [100.0, 100.0, 100.0]
	frenesi_cooldown_campana = 0.0
	evolucion_cargas_campana.clear()
	snapshots_inicio_mundo.clear()
	limpiar_derrotas_y_boost_nivel()
	reiniciar_notificacion_inventario_nivel()
	print("[GestorGlobal] Estado de partida (vidas de héroes y perks elegidos) reiniciado.")


func registrar_derrota_nivel(numero_nivel: int) -> bool:
	if nivel_ultimo_intento != numero_nivel:
		nivel_ultimo_intento = numero_nivel
		derrotas_en_nivel_actual = 0
		boost_xp_oculto_activo = false
	derrotas_en_nivel_actual += 1
	if derrotas_en_nivel_actual == 3:
		boost_xp_oculto_activo = true
		return true
	return false


func limpiar_derrotas_y_boost_nivel() -> void:
	derrotas_en_nivel_actual = 0
	nivel_ultimo_intento = -1
	boost_xp_oculto_activo = false


func guardar_snapshot_inicio_mundo(nivel: int) -> void:
	if nivel != 1 and nivel != 6 and nivel != 11:
		return
	if snapshots_inicio_mundo.has(nivel):
		return
	snapshots_inicio_mundo[nivel] = {
		"frenesi_cargas": frenesi_cargas_campana.duplicate(),
		"frenesi_cooldown": frenesi_cooldown_campana,
		"evolucion_cargas": evolucion_cargas_campana.duplicate(true)
	}


func reiniciar_mundo_actual(nivel_actual: int) -> int:
	var nivel_inicio: int = 1
	if nivel_actual >= 11:
		nivel_inicio = 11
	elif nivel_actual >= 6:
		nivel_inicio = 6
	var claves_borrar: Array = []
	for lvl in mejoras_seleccionadas_por_nivel.keys():
		if int(lvl) >= nivel_inicio:
			claves_borrar.append(lvl)
	for k in claves_borrar:
		mejoras_seleccionadas_por_nivel.erase(k)
	estado_vida_escuadron.clear()
	if snapshots_inicio_mundo.has(nivel_inicio):
		var snap: Dictionary = snapshots_inicio_mundo[nivel_inicio]
		var cargas_snap = snap.get("frenesi_cargas", [100.0, 100.0, 100.0])
		if cargas_snap is Array and cargas_snap.size() == 3:
			frenesi_cargas_campana = [float(cargas_snap[0]), float(cargas_snap[1]), float(cargas_snap[2])]
		frenesi_cooldown_campana = float(snap.get("frenesi_cooldown", 0.0))
		var evo_snap = snap.get("evolucion_cargas", {})
		if evo_snap is Dictionary:
			evolucion_cargas_campana = evo_snap.duplicate(true)
	elif nivel_inicio == 1:
		frenesi_cargas_campana = [100.0, 100.0, 100.0]
		frenesi_cooldown_campana = 0.0
		evolucion_cargas_campana.clear()
	return nivel_inicio


# --- NOTIFICACIÓN DE INVENTARIO LLENO POR NIVEL ---
var aviso_inventario_lleno_mostrado_nivel: bool = false
var notificacion_inventario_lleno_activa: bool = false

## Qué hace: Reinicia el aviso y la notificación de inventario lleno al iniciar un nuevo nivel.
## Para qué sirve: Garantizar que el texto flotante de inventario lleno salga como máximo una vez por nivel jugado.
## Cómo funciona: Restablece ambas banderas y emite notificacion_inventario_lleno_cambiada(false).
func reiniciar_notificacion_inventario_nivel() -> void:
	aviso_inventario_lleno_mostrado_nivel = false
	if notificacion_inventario_lleno_activa:
		notificacion_inventario_lleno_activa = false
		notificacion_inventario_lleno_cambiada.emit(false)

## Qué hace: Activa la notificación de inventario lleno en el menú pausa y su indicador rojo en el botón de pausa.
## Para qué sirve: Avisar al jugador sin interrumpir el combate con spam de textos ni sonidos falsos de recolección.
## Cómo funciona: Marca notificacion_inventario_lleno_activa = true y emite la señal si no estaba activa.
func activar_notificacion_inventario_lleno() -> void:
	if not notificacion_inventario_lleno_activa:
		notificacion_inventario_lleno_activa = true
		notificacion_inventario_lleno_cambiada.emit(true)

func limpiar_notificacion_inventario_lleno() -> void:
	if notificacion_inventario_lleno_activa:
		notificacion_inventario_lleno_activa = false
		notificacion_inventario_lleno_cambiada.emit(false)


## Verifica si el escuadrón tiene una mejora especial activa obtenida en algún nivel
func tiene_mejora_perk(id_perk: String) -> bool:
	for lvl in mejoras_seleccionadas_por_nivel:
		var d = mejoras_seleccionadas_por_nivel[lvl]
		if d is Dictionary and str(d.get("id", "")) == id_perk:
			return true
	return false


# --- SISTEMA DE SOBRECARGA DE RESPUESTA INMUNE (LYRA: CADA 3 BAJAS) ---
var contador_bajas_lyra: int = 0
var sobrecarga_inmune_acumulada_cargas: int = 0
const MAX_CARGAS_SOBRECARGA_INMUNE: int = 15
const BONO_DANO_SOBRECARGA_INMUNE: float = 1.5
const BONO_VEL_ATAQUE_SOBRECARGA_INMUNE: float = 0.05

func registrar_baja_por_lyra() -> void:
	if not tiene_mejora_perk("sobrecarga_respuesta_inmune"):
		return
	if sobrecarga_inmune_acumulada_cargas >= MAX_CARGAS_SOBRECARGA_INMUNE:
		return
	contador_bajas_lyra += 1
	print("[GestorGlobal] Baja #%d registrada para Lyra (Sobrecarga de Respuesta Inmune)" % contador_bajas_lyra)
	if contador_bajas_lyra >= 3:
		contador_bajas_lyra = 0
		activar_sobrecarga_inmune_escuadron()


## Qué hace: Acumula una carga permanente de Sobrecarga Inmune (+1.5 daño, +0.05 vel. ataque, máx. 15 cargas) para todo el escuadrón.
## Para qué sirve: Recompensar cada 3 bajas de Lyra con progreso permanente equilibrado para ella y sus aliados.
## Cómo funciona: Incrementa sobrecarga_inmune_acumulada_cargas hasta MAX_CARGAS_SOBRECARGA_INMUNE y aplica el bono fijo a cada héroe vivo en escena.
func activar_sobrecarga_inmune_escuadron() -> void:
	if sobrecarga_inmune_acumulada_cargas >= MAX_CARGAS_SOBRECARGA_INMUNE:
		return
	sobrecarga_inmune_acumulada_cargas += 1
	reproducir_sfx_sobrecarga_inmune()
	print("[GestorGlobal] ¡¡SOBRECARGA INMUNE PERMANENTE #%d/%d!! (+%.1f daño, +%.2f vel. ataque a todo el escuadrón)" % [sobrecarga_inmune_acumulada_cargas, MAX_CARGAS_SOBRECARGA_INMUNE, BONO_DANO_SOBRECARGA_INMUNE, BONO_VEL_ATAQUE_SOBRECARGA_INMUNE])
	var arbol = Engine.get_main_loop() as SceneTree
	if arbol != null:
		var heroes = arbol.get_nodes_in_group("heroes")
		for h in heroes:
			if h != null and is_instance_valid(h) and h.has_method("aplicar_sobrecarga_inmune"):
				h.aplicar_sobrecarga_inmune(BONO_DANO_SOBRECARGA_INMUNE, BONO_VEL_ATAQUE_SOBRECARGA_INMUNE)


# --- ESTADO DE CAMPAÑA GUARDADA (CONTINUAR / NUEVA PARTIDA) ---
var campana_guardada: Dictionary = {}

## Qué hace: Guarda el punto de control de la campaña al iniciar un nivel (nivel, vidas, tarjetas y cargas).
## Para qué sirve: Permitir que el botón "Continuar" del menú principal retome el nivel exacto desde su inicio.
## Cómo funciona: Almacena una copia del estado de partida en campana_guardada y lo persiste en disco.
func guardar_campana_actual(ruta_escena: String, numero_nivel: int) -> void:
	if ruta_escena.is_empty():
		return
	campana_guardada = {
		"ruta_escena": ruta_escena,
		"numero_nivel": numero_nivel,
		"estado_vida_escuadron": estado_vida_escuadron.duplicate(true),
		"mejoras_seleccionadas_por_nivel": mejoras_seleccionadas_por_nivel.duplicate(true),
		"contador_bajas_lyra": contador_bajas_lyra,
		"sobrecarga_inmune_acumulada_cargas": sobrecarga_inmune_acumulada_cargas,
		"bono_hp_cosecha_desatada": bono_hp_cosecha_desatada,
		"bono_defensa_fagocitosis_adaptativa": bono_defensa_fagocitosis_adaptativa,
		"frenesi_cargas_campana": frenesi_cargas_campana.duplicate(),
		"frenesi_cooldown_campana": frenesi_cooldown_campana,
		"dificultad_actual": dificultad_actual
	}
	guardar_progreso_en_disco()

## Consulta si existe una campaña en curso válida para mostrar el botón "Continuar".
func tiene_campana_guardada() -> bool:
	if campana_guardada.is_empty():
		return false
	var ruta: String = str(campana_guardada.get("ruta_escena", ""))
	return not ruta.is_empty() and ResourceLoader.exists(ruta)

## Restaura en memoria el estado guardado de campaña y devuelve la ruta de la escena del nivel.
func restaurar_campana_guardada() -> String:
	if not tiene_campana_guardada():
		return ""
	reiniciar_estado_partida()
	var vidas = campana_guardada.get("estado_vida_escuadron", {})
	if vidas is Dictionary:
		estado_vida_escuadron = vidas.duplicate(true)
	var mejoras = campana_guardada.get("mejoras_seleccionadas_por_nivel", {})
	if mejoras is Dictionary:
		mejoras_seleccionadas_por_nivel.clear()
		for k in mejoras:
			mejoras_seleccionadas_por_nivel[int(k)] = mejoras[k].duplicate(true) if mejoras[k] is Dictionary else mejoras[k]
	contador_bajas_lyra = int(campana_guardada.get("contador_bajas_lyra", 0))
	sobrecarga_inmune_acumulada_cargas = int(campana_guardada.get("sobrecarga_inmune_acumulada_cargas", 0))
	bono_hp_cosecha_desatada = float(campana_guardada.get("bono_hp_cosecha_desatada", 0.0))
	bono_defensa_fagocitosis_adaptativa = float(campana_guardada.get("bono_defensa_fagocitosis_adaptativa", 0.0))
	var cargas_guardadas = campana_guardada.get("frenesi_cargas_campana", [100.0, 100.0, 100.0])
	if cargas_guardadas is Array and cargas_guardadas.size() >= 3:
		frenesi_cargas_campana = [
			float(cargas_guardadas[0]),
			float(cargas_guardadas[1]),
			float(cargas_guardadas[2])
		]
	frenesi_cooldown_campana = float(campana_guardada.get("frenesi_cooldown_campana", 0.0))
	dificultad_actual = clampi(int(campana_guardada.get("dificultad_actual", DificultadHistoria.NORMAL)), DificultadHistoria.NORMAL, DificultadHistoria.SEPTICEMIA)
	return str(campana_guardada.get("ruta_escena", ""))

## Limpia la campaña guardada (por ejemplo al iniciar Nueva Partida o completar la historia).
func limpiar_campana_guardada() -> void:
	campana_guardada.clear()
	guardar_progreso_en_disco()


## Qué hace: Restablece el progreso, las evoluciones de héroes y la campaña en memoria y disco.
## Para qué sirve: Permitir reiniciar el juego desde cero desde la pantalla de Opciones.
## Cómo funciona: Reinicia el progreso del juego, conserva los récords locales de Supervivencia y guarda en JSON.
func borrar_todo_el_progreso() -> void:
	progreso_jugador = {
		"nivel_maximo_desbloqueado": 1,
		"biomoleculas": 0,
		"misiones_completadas": 0
	}
	for id_h in progreso_heroes.keys():
		progreso_heroes[id_h] = {
			"nivel": 1,
			"experiencia": 0,
			"puntos_habilidad_disponibles": 1,
			"puntos_habilidad_totales": 1,
			"pasiva_1_desbloqueada": false,
			"pasiva_2_desbloqueada": false,
			"mejora_activable_desbloqueada": false,
			"segunda_activable_desbloqueada": false
		}
		habilidades_heroe_actualizadas.emit(id_h)
		heroe_experiencia_actualizada.emit(id_h, 0, obtener_xp_requerida_para_siguiente_nivel(1))
	evoluciones_habilidad_desbloqueadas = {
		"lyra": false,
		"macrofago": false,
		"dendritica": false
	}
	dificultad_actual = DificultadHistoria.NORMAL
	dificultades_completadas = {
		"normal": false,
		"dificil": false,
		"septicemia": false
	}
	escuadron_seleccionado = ["lyra", "macrofago", "dendritica"]
	escuadron_actualizado.emit(escuadron_seleccionado)
	reiniciar_estado_partida()
	campana_guardada.clear()
	guardar_progreso_en_disco()
	print("[GestorGlobal] Progreso y evoluciones reiniciados; se conservaron los récords de Supervivencia.")


# ==============================================================================
# PERSISTENCIA EN DISCO (JSON)
# ==============================================================================

var enciclopedia_descubierta: Dictionary = {}
var tutorial_supervivencia_visto: bool = false
var mejores_puntajes_supervivencia: Array[int] = []
var crono_desatada_activa: bool = false
const FACTOR_CRONO_DESATADA: float = 0.22

func obtener_factor_tiempo_enemigo() -> float:
	return FACTOR_CRONO_DESATADA if crono_desatada_activa else 1.0

func establecer_crono_audio(activo: bool) -> void:
	var f_audio: float = 0.58 if activo else 1.0
	if _reproductor_musica_batalla != null and is_instance_valid(_reproductor_musica_batalla):
		_reproductor_musica_batalla.pitch_scale = 0.62 if activo else 1.0
	if _reproductor_musica_niebla_b != null and is_instance_valid(_reproductor_musica_niebla_b):
		_reproductor_musica_niebla_b.pitch_scale = 0.62 if activo else 1.0
	for rep in [_reproductor_sfx_niebla_n14, _reproductor_sfx_xeno_cyst_rayo, _reproductor_sfx_nihil_rugido, _reproductor_sfx_quemadura_nexo, _reproductor_embolia_muerte, _reproductor_nihil_muerte]:
		if rep != null and is_instance_valid(rep):
			rep.pitch_scale = f_audio
	if _reproductor_sfx_nihil_rayo != null and is_instance_valid(_reproductor_sfx_nihil_rayo):
		_reproductor_sfx_nihil_rayo.pitch_scale = 0.72 * (0.62 if activo else 1.0)
	for canal in _pool_sfx_gameplay:
		if canal != null and is_instance_valid(canal) and canal.playing:
			if bool(canal.get_meta("crono_no_heroe", false)):
				var p_b: float = float(canal.get_meta("pitch_base_crono", 1.0))
				canal.pitch_scale = p_b * f_audio
var evoluciones_habilidad_desbloqueadas: Dictionary = {
	"lyra": false,
	"macrofago": false,
	"dendritica": false
}

func esta_evolucion_desbloqueada(id_heroe: String) -> bool:
	return bool(evoluciones_habilidad_desbloqueadas.get(id_heroe, false))

func desbloquear_evolucion_heroe(id_heroe: String) -> void:
	if id_heroe == "" or bool(evoluciones_habilidad_desbloqueadas.get(id_heroe, false)):
		return
	evoluciones_habilidad_desbloqueadas[id_heroe] = true
	guardar_progreso_en_disco()

## Devuelve true si la evolución del tier ("pasiva_1", "pasiva_2", "segunda_activable")
## está desbloqueada por progreso de dificultad del Modo Historia (en cascada):
## - Contagio (normal) o superior -> pasiva_1
## - Infección (dificil) o superior -> pasiva_2
## - Septicemia -> segunda_activable
func esta_evolucion_tier_desbloqueada(tipo: String) -> bool:
	var normal_ok: bool = bool(dificultades_completadas.get("normal", false))
	var dificil_ok: bool = bool(dificultades_completadas.get("dificil", false))
	var septi_ok: bool = bool(dificultades_completadas.get("septicemia", false))
	match tipo:
		"pasiva_1":
			return normal_ok or dificil_ok or septi_ok
		"pasiva_2":
			return dificil_ok or septi_ok
		"segunda_activable":
			return septi_ok
	return false

## Devuelve true si la evolución de pasiva/activa2 está desbloqueada Y el héroe
## ya compró la habilidad/pasiva base correspondiente.
func esta_evolucion_habilidad_activa(id_heroe: String, tipo: String) -> bool:
	if not esta_evolucion_tier_desbloqueada(tipo):
		return false
	var id_norm: String = id_heroe
	if id_norm == "phagos":
		id_norm = "macrofago"
	elif id_norm == "aura":
		id_norm = "dendritica"
	var datos: Dictionary = progreso_heroes.get(id_norm, {})
	match tipo:
		"pasiva_1":
			return bool(datos.get("pasiva_1_desbloqueada", false))
		"pasiva_2":
			return bool(datos.get("pasiva_2_desbloqueada", false))
		"segunda_activable":
			return bool(datos.get("segunda_activable_desbloqueada", false))
	return false

func registrar_descubrimiento_enciclopedia(id_entrada: String) -> void:
	if id_entrada == "" or bool(enciclopedia_descubierta.get(id_entrada, false)):
		return
	enciclopedia_descubierta[id_entrada] = true
	guardar_progreso_en_disco()

func esta_descubierto_enciclopedia(id_entrada: String) -> bool:
	return bool(enciclopedia_descubierta.get(id_entrada, false))


func obtener_ruta_progreso_sesion(slot: int = -1) -> String:
	var s: int = clampi(sesion_activa if slot < 1 else slot, 1, TOTAL_SESIONES)
	return "user://progreso_heroes_celular_slot_%d.json" % s


func obtener_ruta_records_sesion(slot: int = -1) -> String:
	var s: int = clampi(sesion_activa if slot < 1 else slot, 1, TOTAL_SESIONES)
	return "user://records_supervivencia_slot_%d.json" % s


func _migrar_guardado_legado_a_slot_1() -> void:
	var ruta_prog_1: String = obtener_ruta_progreso_sesion(1)
	if not FileAccess.file_exists(ruta_prog_1) and FileAccess.file_exists(RUTA_GUARDADO_PROGRESO):
		var orig := FileAccess.open(RUTA_GUARDADO_PROGRESO, FileAccess.READ)
		var dest := FileAccess.open(ruta_prog_1, FileAccess.WRITE)
		if orig != null and dest != null:
			dest.store_string(orig.get_as_text())
			dest.flush()
			orig.close()
			dest.close()
	var ruta_rec_1: String = obtener_ruta_records_sesion(1)
	if not FileAccess.file_exists(ruta_rec_1) and FileAccess.file_exists(RUTA_GUARDADO_RECORDS_SUPERVIVENCIA):
		var orig_r := FileAccess.open(RUTA_GUARDADO_RECORDS_SUPERVIVENCIA, FileAccess.READ)
		var dest_r := FileAccess.open(ruta_rec_1, FileAccess.WRITE)
		if orig_r != null and dest_r != null:
			dest_r.store_string(orig_r.get_as_text())
			dest_r.flush()
			orig_r.close()
			dest_r.close()


func reiniciar_estado_progreso_en_memoria() -> void:
	progreso_jugador = {
		"nivel_maximo_desbloqueado": 1,
		"biomoleculas": 0,
		"misiones_completadas": 0
	}
	escuadron_seleccionado = ["lyra", "macrofago", "dendritica"]
	campana_guardada = {}
	enciclopedia_descubierta = {}
	tutorial_supervivencia_visto = false
	mejores_puntajes_supervivencia = []
	evoluciones_habilidad_desbloqueadas = {
		"lyra": false,
		"macrofago": false,
		"dendritica": false
	}
	dificultad_actual = DificultadHistoria.NORMAL
	dificultades_completadas = {
		"normal": false,
		"dificil": false,
		"septicemia": false
	}
	for id_h in progreso_heroes:
		progreso_heroes[id_h] = {
			"nivel": 1,
			"experiencia": 0,
			"puntos_habilidad_disponibles": 1,
			"puntos_habilidad_totales": 1,
			"pasiva_1_desbloqueada": false,
			"pasiva_2_desbloqueada": false,
			"mejora_activable_desbloqueada": false,
			"segunda_activable_desbloqueada": false
		}


func seleccionar_sesion(slot: int) -> void:
	_migrar_guardado_legado_a_slot_1()
	sesion_activa = clampi(slot, 1, TOTAL_SESIONES)
	reiniciar_estado_progreso_en_memoria()
	cargar_progreso_desde_disco()
	cargar_records_supervivencia()
	var inv := get_node_or_null("/root/GlobalInventory")
	if inv != null and inv.has_method("cargar_inventario_para_sesion"):
		inv.cargar_inventario_para_sesion(sesion_activa)
	print("[GestorGlobal] Sesión activa cambiada a Slot %d." % sesion_activa)


func borrar_sesion(slot: int) -> void:
	var s: int = clampi(slot, 1, TOTAL_SESIONES)
	for ruta in [obtener_ruta_progreso_sesion(s), obtener_ruta_records_sesion(s)]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	var inv := get_node_or_null("/root/GlobalInventory")
	if inv != null and inv.has_method("borrar_inventario_sesion"):
		inv.borrar_inventario_sesion(s)
	if s == sesion_activa:
		reiniciar_estado_progreso_en_memoria()
		if inv != null and inv.has_method("reiniciar_inventario_en_memoria"):
			inv.reiniciar_inventario_en_memoria()
	print("[GestorGlobal] Sesión %d eliminada." % s)


func calcular_porcentaje_progreso_datos(datos: Dictionary) -> float:
	if datos.is_empty():
		return 0.0
	# 1. Campaña — 14 niveles del Modo Historia (35%) - sin contar ítems
	var pj: Dictionary = datos.get("progreso_jugador", {}) if datos.get("progreso_jugador", {}) is Dictionary else {}
	var nivel_max: int = int(pj.get("nivel_maximo_desbloqueado", 1))
	var misiones_comp: int = int(pj.get("misiones_completadas", 0))
	var niveles_completados: float = float(clampi(maxi(misiones_comp, nivel_max - 1), 0, TOTAL_NIVELES_CAMPANA))
	var pct_campana: float = (niveles_completados / float(TOTAL_NIVELES_CAMPANA)) * 35.0

	# 2. Dificultades y Evoluciones de Historia en cascada: 9 evoluciones (Pasiva 1, Pasiva 2, 2.ª Hab.) (25%)
	var difs: Dictionary = datos.get("dificultades_completadas", {}) if datos.get("dificultades_completadas", {}) is Dictionary else {}
	var normal_ok: bool = bool(difs.get("normal", false))
	var dificil_ok: bool = bool(difs.get("dificil", false))
	var septi_ok: bool = bool(difs.get("septicemia", false))
	var tiers_evo_historia: int = 0
	if normal_ok or dificil_ok or septi_ok:
		tiers_evo_historia += 1 # Evoluciones Pasiva 1 (3 héroes)
	if dificil_ok or septi_ok:
		tiers_evo_historia += 1 # Evoluciones Pasiva 2 (3 héroes)
	if septi_ok:
		tiers_evo_historia += 1 # Evoluciones 2.ª Habilidad (3 héroes)
	var pct_dificultades_evo: float = (float(tiers_evo_historia) / 3.0) * 25.0

	# 3. Evoluciones de 1.ª habilidad en Supervivencia (15%)
	var evos: Dictionary = datos.get("evoluciones_habilidad_desbloqueadas", {}) if datos.get("evoluciones_habilidad_desbloqueadas", {}) is Dictionary else {}
	var evos_comp: int = 0
	for id_h in ["lyra", "macrofago", "dendritica"]:
		if bool(evos.get(id_h, false)):
			evos_comp += 1
	var pct_evoluciones: float = (float(evos_comp) / 3.0) * 15.0

	# 4. Enciclopedia celular descubierta (15%)
	var enc: Dictionary = datos.get("enciclopedia_descubierta", {}) if datos.get("enciclopedia_descubierta", {}) is Dictionary else {}
	var descubiertos: int = 0
	for k in enc:
		if bool(enc[k]):
			descubiertos += 1
	var pct_enciclopedia: float = (float(clampi(descubiertos, 0, TOTAL_ENTRADAS_ENCICLOPEDIA)) / float(TOTAL_ENTRADAS_ENCICLOPEDIA)) * 15.0

	# 5. Nivel de los héroes (10%)
	var ph: Dictionary = datos.get("progreso_heroes", {}) if datos.get("progreso_heroes", {}) is Dictionary else {}
	var suma_nivel: float = 0.0
	for id_h in ["lyra", "macrofago", "dendritica"]:
		var d_h: Dictionary = ph.get(id_h, {}) if ph.get(id_h, {}) is Dictionary else {}
		var nv: int = clampi(int(d_h.get("nivel", 1)), 1, NIVEL_MAXIMO_HEROE_PROGRESO)
		suma_nivel += float(nv - 1) / float(NIVEL_MAXIMO_HEROE_PROGRESO - 1)
	var pct_heroes: float = (suma_nivel / 3.0) * 10.0

	return clampf(pct_campana + pct_dificultades_evo + pct_evoluciones + pct_enciclopedia + pct_heroes, 0.0, 100.0)


func obtener_resumen_sesion(slot: int) -> Dictionary:
	_migrar_guardado_legado_a_slot_1()
	var s: int = clampi(slot, 1, TOTAL_SESIONES)
	var ruta: String = obtener_ruta_progreso_sesion(s)
	if not FileAccess.file_exists(ruta):
		return {
			"ocupada": false,
			"porcentaje": 0.0,
			"nivel_maximo": 1,
			"misiones_completadas": 0
		}
	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if archivo == null:
		return {
			"ocupada": false,
			"porcentaje": 0.0,
			"nivel_maximo": 1,
			"misiones_completadas": 0
		}
	var json := JSON.new()
	var err: Error = json.parse(archivo.get_as_text())
	archivo.close()
	if err != OK or not json.data is Dictionary:
		return {
			"ocupada": false,
			"porcentaje": 0.0,
			"nivel_maximo": 1,
			"misiones_completadas": 0
		}
	var datos: Dictionary = json.data as Dictionary
	var pj: Dictionary = datos.get("progreso_jugador", {}) if datos.get("progreso_jugador", {}) is Dictionary else {}
	return {
		"ocupada": true,
		"porcentaje": calcular_porcentaje_progreso_datos(datos),
		"nivel_maximo": int(pj.get("nivel_maximo_desbloqueado", 1)),
		"misiones_completadas": int(pj.get("misiones_completadas", 0))
	}


func guardar_progreso_en_disco() -> void:
	var payload: Dictionary = {
		"progreso_heroes": progreso_heroes,
		"progreso_jugador": progreso_jugador,
		"escuadron_seleccionado": escuadron_seleccionado,
		"campana_guardada": campana_guardada,
		"enciclopedia_descubierta": enciclopedia_descubierta,
		"tutorial_supervivencia_visto": tutorial_supervivencia_visto,
		"mejores_puntajes_supervivencia": mejores_puntajes_supervivencia,
		"evoluciones_habilidad_desbloqueadas": evoluciones_habilidad_desbloqueadas,
		"dificultades_completadas": dificultades_completadas
	}

	var json_str: String = JSON.stringify(payload, "\t")
	var archivo = FileAccess.open(obtener_ruta_progreso_sesion(), FileAccess.WRITE)
	if archivo != null:
		archivo.store_string(json_str)
		archivo.flush()
		var error_escritura: Error = archivo.get_error()
		archivo.close()
		if error_escritura != OK:
			push_error("[GestorGlobal] No se pudo escribir el progreso en disco: %s" % error_string(error_escritura))
	else:
		push_warning("[GestorGlobal] No se pudo abrir archivo para guardar progreso.")


func cargar_progreso_desde_disco() -> void:
	_migrar_guardado_legado_a_slot_1()
	var ruta_progreso: String = obtener_ruta_progreso_sesion()
	if not FileAccess.file_exists(ruta_progreso):
		return

	var archivo = FileAccess.open(ruta_progreso, FileAccess.READ)
	if archivo == null:
		return

	var json_str: String = archivo.get_as_text()
	archivo.close()

	var json = JSON.new()
	var err = json.parse(json_str)
	if err == OK and json.data is Dictionary:
		var datos_guardados: Dictionary = json.data as Dictionary
		if datos_guardados.has("progreso_heroes") and datos_guardados["progreso_heroes"] is Dictionary:
			for id_h in datos_guardados["progreso_heroes"]:
				progreso_heroes[id_h] = datos_guardados["progreso_heroes"][id_h]
		if datos_guardados.has("progreso_jugador") and datos_guardados["progreso_jugador"] is Dictionary:
			progreso_jugador.merge(datos_guardados["progreso_jugador"], true)
		if datos_guardados.has("escuadron_seleccionado") and datos_guardados["escuadron_seleccionado"] is Array:
			var esc: Array = datos_guardados["escuadron_seleccionado"]
			if esc.size() == 3:
				escuadron_seleccionado.clear()
				for h in esc:
					escuadron_seleccionado.append(str(h))
		if datos_guardados.has("campana_guardada") and datos_guardados["campana_guardada"] is Dictionary:
			campana_guardada = datos_guardados["campana_guardada"].duplicate(true)
		if datos_guardados.has("enciclopedia_descubierta") and datos_guardados["enciclopedia_descubierta"] is Dictionary:
			enciclopedia_descubierta = datos_guardados["enciclopedia_descubierta"].duplicate(true)
		if datos_guardados.has("tutorial_supervivencia_visto"):
			tutorial_supervivencia_visto = bool(datos_guardados["tutorial_supervivencia_visto"])
		if datos_guardados.has("mejores_puntajes_supervivencia"):
			var puntajes_guardados: Variant = datos_guardados["mejores_puntajes_supervivencia"]
			mejores_puntajes_supervivencia = _normalizar_puntajes_supervivencia(puntajes_guardados, "archivo de progreso")
		if datos_guardados.has("evoluciones_habilidad_desbloqueadas") and datos_guardados["evoluciones_habilidad_desbloqueadas"] is Dictionary:
			evoluciones_habilidad_desbloqueadas.merge(datos_guardados["evoluciones_habilidad_desbloqueadas"], true)
		if datos_guardados.has("dificultades_completadas") and datos_guardados["dificultades_completadas"] is Dictionary:
			dificultades_completadas.merge(datos_guardados["dificultades_completadas"], true)
		print("[GestorGlobal] Progreso de héroes cargado exitosamente desde disco.")


func registrar_puntaje_supervivencia(puntos: int) -> void:
	if puntos < 0:
		push_error("[GestorGlobal] No se puede registrar una puntuación negativa de Supervivencia.")
		return

	mejores_puntajes_supervivencia.append(puntos)
	mejores_puntajes_supervivencia.sort()
	mejores_puntajes_supervivencia.reverse()
	if mejores_puntajes_supervivencia.size() > CANTIDAD_MEJORES_PUNTAJES_SUPERVIVENCIA:
		mejores_puntajes_supervivencia.resize(CANTIDAD_MEJORES_PUNTAJES_SUPERVIVENCIA)
	guardar_records_supervivencia()
	guardar_progreso_en_disco()


func _normalizar_puntajes_supervivencia(datos: Variant, fuente: String) -> Array[int]:
	if not datos is Array:
		push_warning("[GestorGlobal] Los puntajes de Supervivencia en %s no tienen un formato válido." % fuente)
		return []

	var puntajes_validos: Array[int] = []
	var hay_puntaje_invalido: bool = false
	for valor in datos:
		if typeof(valor) == TYPE_INT and int(valor) >= 0:
			puntajes_validos.append(int(valor))
		elif typeof(valor) == TYPE_FLOAT:
			var puntaje_float: float = float(valor)
			if not is_nan(puntaje_float) and not is_inf(puntaje_float) and puntaje_float >= 0.0 and puntaje_float <= 9007199254740991.0 and puntaje_float == floorf(puntaje_float):
				puntajes_validos.append(int(puntaje_float))
			else:
				hay_puntaje_invalido = true
		else:
			hay_puntaje_invalido = true

	puntajes_validos.sort()
	puntajes_validos.reverse()
	if puntajes_validos.size() > CANTIDAD_MEJORES_PUNTAJES_SUPERVIVENCIA:
		puntajes_validos.resize(CANTIDAD_MEJORES_PUNTAJES_SUPERVIVENCIA)
	if hay_puntaje_invalido:
		push_warning("[GestorGlobal] Se ignoraron puntajes inválidos en %s." % fuente)
	return puntajes_validos


func guardar_records_supervivencia() -> void:
	var datos: Dictionary = {"mejores_puntajes": mejores_puntajes_supervivencia}
	var archivo := FileAccess.open(obtener_ruta_records_sesion(), FileAccess.WRITE)
	if archivo == null:
		push_error("[GestorGlobal] No se pudo abrir el archivo de récords de Supervivencia para guardar.")
		return

	archivo.store_string(JSON.stringify(datos, "\t"))
	archivo.flush()
	var error_escritura: Error = archivo.get_error()
	archivo.close()
	if error_escritura != OK:
		push_error("[GestorGlobal] No se pudieron guardar los récords de Supervivencia: %s" % error_string(error_escritura))


func cargar_records_supervivencia() -> void:
	var ruta_records: String = obtener_ruta_records_sesion()
	if not FileAccess.file_exists(ruta_records):
		if not mejores_puntajes_supervivencia.is_empty():
			guardar_records_supervivencia()
		return

	var archivo := FileAccess.open(ruta_records, FileAccess.READ)
	if archivo == null:
		push_error("[GestorGlobal] No se pudo abrir el archivo de récords de Supervivencia.")
		return

	var contenido: String = archivo.get_as_text()
	archivo.close()
	var json := JSON.new()
	var error_parseo: Error = json.parse(contenido)
	if error_parseo != OK or not json.data is Dictionary:
		push_error("[GestorGlobal] El archivo de récords de Supervivencia contiene JSON inválido.")
		return

	var puntajes_guardados: Variant = json.data.get("mejores_puntajes", null)
	if not puntajes_guardados is Array:
		push_error("[GestorGlobal] El archivo de récords de Supervivencia tiene un formato inválido.")
		return

	mejores_puntajes_supervivencia = _normalizar_puntajes_supervivencia(puntajes_guardados, "archivo de récords")
