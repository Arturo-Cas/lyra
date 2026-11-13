# FabricaDeDrops.gd
# Este script provee funciones estáticas utilitarias para la generación balanceada
# de artefactos celulares (Item.gd) y el cálculo matemático de probabilidades de drops.
# Actúa como una fábrica de objetos que alimenta tanto el script base de enemigos (Enemigo.gd)
# como el sistema de instanciación en el mapa de batalla.
class_name FabricaDeDrops
extends RefCounted

# ==============================================================================
# TABLA DE PROBABILIDADES DE RAREZA PARA ARTEFACTOS DIRECTOS (CALIBRADAS PARA PRUEBAS)
# ==============================================================================
# Para pruebas dinámicas elevadas:
# - Común: 40% (0.00 <= tirada < 0.40)
# - Raro: 30%  (0.40 <= tirada < 0.70)
# - Épico: 20% (0.70 <= tirada < 0.90)
# - Legendario: 10% (0.90 <= tirada <= 1.00)
const PROB_ARTEFACTO_COMUN: float = 0.40
const PROB_ARTEFACTO_RARO: float = 0.30
const PROB_ARTEFACTO_EPICO: float = 0.20
const PROB_ARTEFACTO_LEGENDARIO: float = 0.10

# ==============================================================================
# CÁLCULO DE RAREZA ALEATORIA PARA ARTEFACTOS
# ==============================================================================
static func calcular_rareza_artefacto_aleatoria() -> Item.Rareza:
	var tirada: float = randf()
	if tirada < 0.40:
		return Item.Rareza.COMUN
	elif tirada < 0.70:
		return Item.Rareza.RARO
	elif tirada < 0.90:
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

	# Seleccionamos aleatoriamente uno de los 6 tipos de efectos pasivos del juego:
	var tipos_disponibles: Array[Item.TipoEfecto] = [
		Item.TipoEfecto.VIDA_MAXIMA,
		Item.TipoEfecto.MITIGACION,
		Item.TipoEfecto.ROBO_DE_VIDA,
		Item.TipoEfecto.VELOCIDAD_ATAQUE,
		Item.TipoEfecto.REFLEJO_DANO,
		Item.TipoEfecto.ALCANCE_EXTRA
	]
	var efecto_elegido: Item.TipoEfecto = tipos_disponibles.pick_random()
	nuevo_item.tipo_efecto = efecto_elegido

	# Configuración temática de nombre, descripción, roles e icono oficial según el efecto:
	match efecto_elegido:
		Item.TipoEfecto.VIDA_MAXIMA:
			nuevo_item.id = "nucleo_mitocondrial"
			nuevo_item.nombre = "Núcleo Mitocondrial Mutado"
			nuevo_item.descripcion = "Cúmulo organelar con hiperactividad de ATP que sobrecarga la resistencia celular aumentando la vida máxima."
			nuevo_item.roles_permitidos = [Item.RolCelular.TODOS]
			nuevo_item.valor_base_efecto = 35.0 * factor_potencia
			nuevo_item.incremento_por_nivel = 8.0 * factor_potencia
			if ResourceLoader.exists("res://sprites/Items/Iconos/nucleo_mitocondrial.png"):
				nuevo_item.icono = load("res://sprites/Items/Iconos/nucleo_mitocondrial.png")

		Item.TipoEfecto.MITIGACION:
			nuevo_item.id = "capsula_mielina"
			nuevo_item.nombre = "Cápsula de Mielina Reforzada"
			nuevo_item.descripcion = "Recubrimiento lipídico orgánico que aísla las membranas vitales, mitigando el impacto de agresores."
			nuevo_item.roles_permitidos = [Item.RolCelular.TANQUE]
			nuevo_item.valor_base_efecto = 8.0 * factor_potencia
			nuevo_item.incremento_por_nivel = 1.5 * factor_potencia
			if ResourceLoader.exists("res://sprites/Items/Iconos/capsula_mielina.png"):
				nuevo_item.icono = load("res://sprites/Items/Iconos/capsula_mielina.png")

		Item.TipoEfecto.ROBO_DE_VIDA:
			nuevo_item.id = "filo_vampirico"
			nuevo_item.nombre = "Filo Vampírico"
			nuevo_item.descripcion = "Daga bio-orgánica con canalículos carmesíes que extrae biomasa del patógeno asestado para regenerar salud."
			nuevo_item.roles_permitidos = [Item.RolCelular.TODOS]
			nuevo_item.valor_base_efecto = 14.0 * factor_potencia
			nuevo_item.incremento_por_nivel = 2.5 * factor_potencia
			if ResourceLoader.exists("res://sprites/Items/Iconos/filo_vampirico.png"):
				nuevo_item.icono = load("res://sprites/Items/Iconos/filo_vampirico.png")

		Item.TipoEfecto.VELOCIDAD_ATAQUE:
			nuevo_item.id = "nano_catalizador"
			nuevo_item.nombre = "Nano-Catalizador de Sinapsis"
			nuevo_item.descripcion = "Microchip de aleación biónica acoplado a la red neuromuscular que dispara ciclos de ataque ultrarrápidos."
			nuevo_item.roles_permitidos = [Item.RolCelular.TODOS]
			nuevo_item.valor_base_efecto = 24.0 * factor_potencia
			nuevo_item.incremento_por_nivel = 4.0 * factor_potencia
			if ResourceLoader.exists("res://sprites/Items/Iconos/nano_catalizador.png"):
				nuevo_item.icono = load("res://sprites/Items/Iconos/nano_catalizador.png")

		Item.TipoEfecto.ALCANCE_EXTRA:
			nuevo_item.id = "lente_bio_optica"
			nuevo_item.nombre = "Lente Bio-Óptica"
			nuevo_item.descripcion = "Dispositivo óptico implantable que afina la puntería celular aumentando el rango de ataque efectivo."
			nuevo_item.roles_permitidos = [Item.RolCelular.RANGO]
			nuevo_item.valor_base_efecto = 35.0 * factor_potencia
			nuevo_item.incremento_por_nivel = 6.0 * factor_potencia
			if ResourceLoader.exists("res://sprites/Items/Iconos/lente_bio_optica.png"):
				nuevo_item.icono = load("res://sprites/Items/Iconos/lente_bio_optica.png")

		Item.TipoEfecto.REFLEJO_DANO:
			nuevo_item.id = "bio_reflejo_%d" % randi_range(100, 999)
			nuevo_item.nombre = _generar_nombre_artefacto("Espina Reactiva", rareza_deseada)
			nuevo_item.descripcion = "Fibras cristalizadas que devuelven parte del choque recibido directamente al agresor."
			nuevo_item.roles_permitidos = [Item.RolCelular.TANQUE, Item.RolCelular.ASESINO]
			nuevo_item.valor_base_efecto = 12.0 * factor_potencia
			nuevo_item.incremento_por_nivel = 2.2 * factor_potencia

	return nuevo_item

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

