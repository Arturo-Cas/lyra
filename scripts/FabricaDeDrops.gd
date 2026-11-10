# FabricaDeDrops.gd
# Este script provee funciones estáticas utilitarias para la generación balanceada
# de artefactos celulares (Item.gd) y el cálculo matemático de probabilidades de drops.
# Actúa como una fábrica de objetos que alimenta tanto el script base de enemigos (Enemigo.gd)
# como el sistema de instanciación en el mapa de batalla.
class_name FabricaDeDrops
extends RefCounted

# ==============================================================================
# TABLA DE PROBABILIDADES DE RAREZA PARA ARTEFACTOS DIRECTOS
# ==============================================================================
# Según el documento de diseño y los requerimientos de la Fase 11:
# - Común: 70% (0.00 <= tirada < 0.70)
# - Raro: 20%  (0.70 <= tirada < 0.90)
# - Épico: 8%  (0.90 <= tirada < 0.98)
# - Legendario: 2% (0.98 <= tirada <= 1.00)
const PROB_ARTEFACTO_COMUN: float = 0.70
const PROB_ARTEFACTO_RARO: float = 0.20
const PROB_ARTEFACTO_EPICO: float = 0.08
const PROB_ARTEFACTO_LEGENDARIO: float = 0.02

# ==============================================================================
# CÁLCULO DE RAREZA ALEATORIA PARA ARTEFACTOS
# ==============================================================================
# Qué hace: Ejecuta una tirada probabilística ponderada con randf() entre 0.0 y 1.0.
# Para qué sirve: Determinar la categoría de calidad del artefacto otorgado como recompensa.
# Cómo funciona:
# Compara el valor aleatorio contra los umbrales acumulativos de probabilidad:
# - tirada < 0.70 -> COMUN (70%)
# - tirada < 0.90 -> RARO (20%)
# - tirada < 0.98 -> EPICO (8%)
# - tirada >= 0.98 -> LEGENDARIO (2%)
static func calcular_rareza_artefacto_aleatoria() -> Item.Rareza:
	var tirada: float = randf()
	if tirada < 0.70:
		return Item.Rareza.COMUN
	elif tirada < 0.90:
		return Item.Rareza.RARO
	elif tirada < 0.98:
		return Item.Rareza.EPICO
	else:
		return Item.Rareza.LEGENDARIO


# ==============================================================================
# CÁLCULO DE RAREZA PARA MATERIALES DE MEJORA CELULAR
# ==============================================================================
# Qué hace: Realiza una tirada ponderada adaptada a materiales moleculares.
# Para qué sirve: Otorgar componentes celulares acordes a su dificultad biológica:
# - Común (Biomasa Celular): 55%
# - Raro (Enzima Purificada): 25%
# - Épico (Núcleo de Plásmido): 15%
# - Legendario (Cromosoma Ancestral): 5%
static func calcular_rareza_material_aleatoria() -> Item.Rareza:
	var tirada: float = randf()
	if tirada < 0.55:
		return Item.Rareza.COMUN
	elif tirada < 0.80:
		return Item.Rareza.RARO
	elif tirada < 0.95:
		return Item.Rareza.EPICO
	else:
		return Item.Rareza.LEGENDARIO


# ==============================================================================
# GENERADOR DE ARTEFACTOS PROCEDURALES BIO-RUSH
# ==============================================================================
# Qué hace: Crea una nueva instancia de Item.gd configurada con valores armónicos a su rareza.
# Para qué sirve: Producir artefactos variados y balanceados que el jugador puede equipar de inmediato.
# Cómo funciona:
# 1. Elige aleatoriamente una de las plantillas bio-temáticas según el tipo de efecto pasivo.
# 2. Ajusta las estadísticas base (valor_base_efecto e incremento_por_nivel) según el multiplicador de rareza:
#    - Común: 1.0x
#    - Raro: 1.4x
#    - Épico: 1.9x
#    - Legendario: 2.5x
# 3. Retorna la instancia de Item lista para registrarse en el inventario o asignarse a un drop.
static func crear_artefacto_aleatorio(rareza_deseada: Item.Rareza) -> Item:
	var nuevo_item: Item = Item.new()
	nuevo_item.rareza = rareza_deseada
	nuevo_item.nivel = 1

	# Factor multiplicador de potencia según la calidad del artefacto:
	var factor_potencia: float = 1.0
	match rareza_deseada:
		Item.Rareza.COMUN:
			factor_potencia = 1.0
		Item.Rareza.RARO:
			factor_potencia = 1.4
		Item.Rareza.EPICO:
			factor_potencia = 1.9
		Item.Rareza.LEGENDARIO:
			factor_potencia = 2.5

	# Seleccionamos aleatoriamente uno de los 5 tipos de efectos pasivos del juego:
	var tipos_disponibles: Array[Item.TipoEfecto] = [
		Item.TipoEfecto.VIDA_MAXIMA,
		Item.TipoEfecto.MITIGACION,
		Item.TipoEfecto.ROBO_DE_VIDA,
		Item.TipoEfecto.VELOCIDAD_ATAQUE,
		Item.TipoEfecto.REFLEJO_DANO
	]
	var efecto_elegido: Item.TipoEfecto = tipos_disponibles.pick_random()
	nuevo_item.tipo_efecto = efecto_elegido

	# Configuración temática de nombre, descripción y roles según el efecto elegido:
	match efecto_elegido:
		Item.TipoEfecto.VIDA_MAXIMA:
			nuevo_item.id = "bio_vigor_%d" % randi_range(100, 999)
			nuevo_item.nombre = _generar_nombre_artefacto("Núcleo de Vigor", rareza_deseada)
			nuevo_item.descripcion = "Estructura celular que refuerza el citoplasma aumentando los puntos de vida máxima."
			nuevo_item.roles_permitidos = [Item.RolCelular.TODOS]
			nuevo_item.valor_base_efecto = 20.0 * factor_potencia
			nuevo_item.incremento_por_nivel = 4.0 * factor_potencia

		Item.TipoEfecto.MITIGACION:
			nuevo_item.id = "bio_coraza_%d" % randi_range(100, 999)
			nuevo_item.nombre = _generar_nombre_artefacto("Membrana Endurecida", rareza_deseada)
			nuevo_item.descripcion = "Capa biológica reforzada que absorbe y disipa el impacto físico de los patógenos."
			nuevo_item.roles_permitidos = [Item.RolCelular.TANQUE, Item.RolCelular.TODOS]
			nuevo_item.valor_base_efecto = 8.0 * factor_potencia
			nuevo_item.incremento_por_nivel = 1.8 * factor_potencia

		Item.TipoEfecto.ROBO_DE_VIDA:
			nuevo_item.id = "bio_vampirico_%d" % randi_range(100, 999)
			nuevo_item.nombre = _generar_nombre_artefacto("Filo Parasitario", rareza_deseada)
			nuevo_item.descripcion = "Micro-agujas enzimáticas que absorben lípidos del patógeno asaltado para restaurar salud."
			nuevo_item.roles_permitidos = [Item.RolCelular.ASESINO, Item.RolCelular.TIRADOR]
			nuevo_item.valor_base_efecto = 6.0 * factor_potencia
			nuevo_item.incremento_por_nivel = 1.5 * factor_potencia

		Item.TipoEfecto.VELOCIDAD_ATAQUE:
			nuevo_item.id = "bio_cinetico_%d" % randi_range(100, 999)
			nuevo_item.nombre = _generar_nombre_artefacto("Catalizador Metabólico", rareza_deseada)
			nuevo_item.descripcion = "Acelera los neurotransmisores químicos permitiendo ciclos de ataque mucho más veloces."
			nuevo_item.roles_permitidos = [Item.RolCelular.TODOS]
			nuevo_item.valor_base_efecto = 10.0 * factor_potencia
			nuevo_item.incremento_por_nivel = 2.0 * factor_potencia

		Item.TipoEfecto.REFLEJO_DANO:
			nuevo_item.id = "bio_reflejo_%d" % randi_range(100, 999)
			nuevo_item.nombre = _generar_nombre_artefacto("Espina Reactiva", rareza_deseada)
			nuevo_item.descripcion = "Fibras cristalizadas que devuelven parte del choque recibido directamente al agresor."
			nuevo_item.roles_permitidos = [Item.RolCelular.TANQUE, Item.RolCelular.ASESINO]
			nuevo_item.valor_base_efecto = 12.0 * factor_potencia
			nuevo_item.incremento_por_nivel = 2.2 * factor_potencia

	return nuevo_item


# Generador de nombres temáticos según la rareza biológica.
static func _generar_nombre_artefacto(base: String, r: Item.Rareza) -> String:
	match r:
		Item.Rareza.COMUN:
			return "%s Celular" % base
		Item.Rareza.RARO:
			return "%s Purificado" % base
		Item.Rareza.EPICO:
			return "%s Plasmídico" % base
		Item.Rareza.LEGENDARIO:
			return "%s Ancestral Supremo" % base
		_:
			return base

