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
# CREACIÓN DE ARTEFACTO ALEATORIO (CATÁLOGO OFICIAL)
# ==============================================================================
# Cada uno de los 5 ítems oficiales tiene asignada su rareza, rol y efecto canónicos:
# 1. nucleo_mitocondrial: COMÚN (Gris), TODOS, Vida Máxima
# 2. capsula_mielina:     COMÚN (Gris), TANQUE, Mitigación
# 3. lente_bio_optica:    RARO (Azul), RANGO, Alcance Extra
# 4. filo_vampirico:      ÉPICO (Púrpura), TODOS, Robo de Vida
# 5. nano_catalizador:    LEGENDARIO (Dorado), TODOS, Velocidad de Ataque
static func crear_artefacto_aleatorio(rareza_deseada: Item.Rareza) -> Item:
	var items_candidatos: Array[Dictionary] = []
	
	match rareza_deseada:
		Item.Rareza.COMUN:
			items_candidatos = [
				{
					"id": "nucleo_mitocondrial",
					"nombre": "Núcleo Mitocondrial Mutado",
					"descripcion": "Cúmulo organelar con hiperactividad de ATP que sobrecarga la resistencia celular aumentando la vida máxima.",
					"rareza": Item.Rareza.COMUN,
					"roles": [Item.RolCelular.TODOS],
					"tipo": Item.TipoEfecto.VIDA_MAXIMA,
					"base": 35.0,
					"inc": 8.0,
					"icono": "res://sprites/Items/Iconos/nucleo_mitocondrial.png"
				},
				{
					"id": "capsula_mielina",
					"nombre": "Cápsula de Mielina Reforzada",
					"descripcion": "Recubrimiento lipídico orgánico que aísla las membranas vitales, mitigando el impacto de agresores.",
					"rareza": Item.Rareza.COMUN,
					"roles": [Item.RolCelular.TANQUE],
					"tipo": Item.TipoEfecto.MITIGACION,
					"base": 8.0,
					"inc": 1.5,
					"icono": "res://sprites/Items/Iconos/capsula_mielina.png"
				}
			]
		Item.Rareza.RARO:
			items_candidatos = [
				{
					"id": "lente_bio_optica",
					"nombre": "Lente Bio-Óptica",
					"descripcion": "Dispositivo óptico implantable que afina la puntería celular aumentando el rango de ataque efectivo.",
					"rareza": Item.Rareza.RARO,
					"roles": [Item.RolCelular.RANGO],
					"tipo": Item.TipoEfecto.ALCANCE_EXTRA,
					"base": 35.0,
					"inc": 6.0,
					"icono": "res://sprites/Items/Iconos/lente_bio_optica.png"
				}
			]
		Item.Rareza.EPICO:
			items_candidatos = [
				{
					"id": "filo_vampirico",
					"nombre": "Filo Vampírico",
					"descripcion": "Daga bio-orgánica con canalículos carmesíes que extrae biomasa del patógeno asestado para regenerar salud.",
					"rareza": Item.Rareza.EPICO,
					"roles": [Item.RolCelular.TODOS],
					"tipo": Item.TipoEfecto.ROBO_DE_VIDA,
					"base": 16.0,
					"inc": 3.0,
					"icono": "res://sprites/Items/Iconos/filo_vampirico.png"
				}
			]
		Item.Rareza.LEGENDARIO:
			items_candidatos = [
				{
					"id": "nano_catalizador",
					"nombre": "Nano-Catalizador de Sinapsis",
					"descripcion": "Microchip de aleación biónica acoplado a la red neuromuscular que dispara ciclos de ataque ultrarrápidos.",
					"rareza": Item.Rareza.LEGENDARIO,
					"roles": [Item.RolCelular.TODOS],
					"tipo": Item.TipoEfecto.VELOCIDAD_ATAQUE,
					"base": 28.0,
					"inc": 5.0,
					"icono": "res://sprites/Items/Iconos/nano_catalizador.png"
				}
			]

	if items_candidatos.is_empty():
		return crear_artefacto_aleatorio(Item.Rareza.COMUN)

	var d: Dictionary = items_candidatos.pick_random()
	var nuevo_item: Item = Item.new()
	nuevo_item.id = d["id"]
	nuevo_item.nombre = d["nombre"]
	nuevo_item.descripcion = d["descripcion"]
	nuevo_item.rareza = d["rareza"]
	nuevo_item.nivel = 1
	nuevo_item.roles_permitidos = d["roles"]
	nuevo_item.tipo_efecto = d["tipo"]
	nuevo_item.valor_base_efecto = d["base"]
	nuevo_item.incremento_por_nivel = d["inc"]
	if ResourceLoader.exists(d["icono"]):
		nuevo_item.icono = load(d["icono"])

	return nuevo_item
