# FabricaDeDrops.gd
# Este script provee funciones estáticas utilitarias para la generación balanceada
# de artefactos celulares (Item.gd) y el cálculo matemático de probabilidades de drops.
# Actúa como una fábrica de objetos que alimenta tanto el script base de enemigos (Enemigo.gd)
# como el sistema de instanciación en el mapa de batalla y el catálogo del inventario.
class_name FabricaDeDrops
extends RefCounted

# ==============================================================================
# TABLA DE PROBABILIDADES DE RAREZA POR MUNDOS (CAMPAÑA DE 15 NIVELES, 3 MUNDOS)
# ==============================================================================
# - Mundo 1 (Niveles 1 a 5): Épico 0%, Legendario 0%. Común 85%, Raro 15%.
# - Mundo 2 (Niveles 6 a 10): Común 60%, Raro 30%, Épico 10%, Legendario 0%.
# - Mundo 3 (Niveles 11 a 15): Común 35%, Raro 35%, Épico 20%, Legendario 10%.

## Obtiene el número de mundo (1, 2 o 3) según el nivel (1-15)
static func obtener_mundo_segun_nivel(numero_nivel: int) -> int:
	if numero_nivel <= 5:
		return 1
	elif numero_nivel <= 10:
		return 2
	else:
		return 3


## Calcula la rareza de un artefacto respetando la progresión de mundos
static func calcular_rareza_artefacto_para_mundo(mundo: int) -> Item.Rareza:
	var tirada: float = randf()
	match mundo:
		1:
			# Mundo 1: Solo Comunes y Raros (Épicos y Legendarios 0%)
			if tirada < 0.85:
				return Item.Rareza.COMUN
			else:
				return Item.Rareza.RARO
		2:
			# Mundo 2: Más presencia de Raros y primeros Épicos (Legendarios 0%)
			if tirada < 0.60:
				return Item.Rareza.COMUN
			elif tirada < 0.90:
				return Item.Rareza.RARO
			else:
				return Item.Rareza.EPICO
		_:
			# Mundo 3: Alta presencia de Raros, Épicos y Legendarios
			if tirada < 0.35:
				return Item.Rareza.COMUN
			elif tirada < 0.70:
				return Item.Rareza.RARO
			elif tirada < 0.90:
				return Item.Rareza.EPICO
			else:
				return Item.Rareza.LEGENDARIO


# ==============================================================================
# CÁLCULO DE RAREZA ALEATORIA PARA ARTEFACTOS (COMPATIBILIDAD DIRECTA)
# ==============================================================================
static func calcular_rareza_artefacto_aleatoria(numero_nivel: int = 1) -> Item.Rareza:
	var mundo = obtener_mundo_segun_nivel(numero_nivel)
	return calcular_rareza_artefacto_para_mundo(mundo)


# ==============================================================================
# CÁLCULO DE RAREZA PARA MATERIALES DE MEJORA CELULAR
# ==============================================================================
static func calcular_rareza_material_aleatoria(numero_nivel: int = 1) -> Item.Rareza:
	var mundo = obtener_mundo_segun_nivel(numero_nivel)
	var tirada: float = randf()
	match mundo:
		1:
			if tirada < 0.85:
				return Item.Rareza.COMUN
			else:
				return Item.Rareza.RARO
		2:
			if tirada < 0.60:
				return Item.Rareza.COMUN
			elif tirada < 0.90:
				return Item.Rareza.RARO
			else:
				return Item.Rareza.EPICO
		_:
			if tirada < 0.40:
				return Item.Rareza.COMUN
			elif tirada < 0.75:
				return Item.Rareza.RARO
			elif tirada < 0.92:
				return Item.Rareza.EPICO
			else:
				return Item.Rareza.LEGENDARIO


# ==============================================================================
# CATÁLOGO MAESTRO DE LOS 22 ARTEFACTOS BIOLÓGICOS Y TECNO-ORGÁNICOS
# ==============================================================================
static func obtener_catalogo_maestro() -> Array[Dictionary]:
	return [
		# --- COMUNES (Gris) - Efectos pasivos elementales únicos ---
		{
			"id": "nucleo_mitocondrial",
			"nombre": "Núcleo Mitocondrial Mutado",
			"descripcion": "Cúmulo organelar con hiperactividad de ATP que sobrecarga la reserva vital celular.",
			"rareza": Item.Rareza.COMUN,
			"roles": [Item.RolCelular.TODOS],
			"tipo": Item.TipoEfecto.VIDA_MAXIMA,
			"base": 40.0,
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
		},
		{
			"id": "membrana_plasmatica",
			"nombre": "Membrana Plasmática Densa",
			"descripcion": "Bicapa fosfolipídica estabilizadora que provee un escudo biológico al comenzar cada sala de batalla.",
			"rareza": Item.Rareza.COMUN,
			"roles": [Item.RolCelular.TANQUE],
			"tipo": Item.TipoEfecto.ESCUDO_INICIO_SALA,
			"base": 30.0,
			"inc": 6.0,
			"icono": "res://sprites/Items/Iconos/membrana_plasmatica.png"
		},
		{
			"id": "ribosoma_sintetico",
			"nombre": "Ribosoma Sintético Activo",
			"descripcion": "Factor ribosomal bio-acelerado que sintetiza enzimas regenerativas continuas por segundo.",
			"rareza": Item.Rareza.COMUN,
			"roles": [Item.RolCelular.SANADOR],
			"tipo": Item.TipoEfecto.REGENERACION_VIDA,
			"base": 1.5,
			"inc": 0.4,
			"icono": "res://sprites/Items/Iconos/ribosoma_sintetico.png"
		},
		{
			"id": "espora_toxica",
			"nombre": "Espora Citotóxica",
			"descripcion": "Concentrado alcaloide que recubre las armas asestando toxinas corrosivas periódicas a los patógenos.",
			"rareza": Item.Rareza.COMUN,
			"roles": [Item.RolCelular.ASESINO],
			"tipo": Item.TipoEfecto.VENENO_AL_GOLPEAR,
			"base": 15.0,
			"inc": 2.5,
			"icono": "res://sprites/Items/Iconos/espora_toxica.png"
		},
		{
			"id": "flagelo_motriz",
			"nombre": "Flagelo Motriz Acelerador",
			"descripcion": "Estructura filamentosa oscilante que agiliza la velocidad de desplazamiento cinemático por el mapa.",
			"rareza": Item.Rareza.COMUN,
			"roles": [Item.RolCelular.TODOS],
			"tipo": Item.TipoEfecto.VELOCIDAD_MOVIMIENTO,
			"base": 12.0,
			"inc": 2.0,
			"icono": "res://sprites/Items/Iconos/flagelo_motriz.png"
		},

		# --- RAROS (Azul) - Mecánicas tácticas especializadas únicas ---
		{
			"id": "lente_bio_optica",
			"nombre": "Lente Bio-Óptica",
			"descripcion": "Dispositivo óptico implantable que afina la puntería celular aumentando el rango de ataque efectivo.",
			"rareza": Item.Rareza.RARO,
			"roles": [Item.RolCelular.RANGO],
			"tipo": Item.TipoEfecto.ALCANCE_EXTRA,
			"base": 40.0,
			"inc": 7.0,
			"icono": "res://sprites/Items/Iconos/lente_bio_optica.png"
		},
		{
			"id": "quitina_endurecida",
			"nombre": "Quitina Endurecida",
			"descripcion": "Placa exo-celular mineralizada que devuelve parte de la fuerza de impacto al patógeno agresor.",
			"rareza": Item.Rareza.RARO,
			"roles": [Item.RolCelular.TANQUE],
			"tipo": Item.TipoEfecto.REFLEJO_DANO,
			"base": 18.0,
			"inc": 3.0,
			"icono": "res://sprites/Items/Iconos/quitina_endurecida.png"
		},
		{
			"id": "antena_quimiotactica",
			"nombre": "Antena Quimiotáctica",
			"descripcion": "Receptor sensorial de rastreo molecular que optimiza la cadencia de tiro de ataques a distancia.",
			"rareza": Item.Rareza.RARO,
			"roles": [Item.RolCelular.RANGO],
			"tipo": Item.TipoEfecto.CADENCIA_TIRO_RANGO,
			"base": 14.0,
			"inc": 2.5,
			"icono": "res://sprites/Items/Iconos/antena_quimiotactica.png"
		},
		{
			"id": "glandula_serica",
			"nombre": "Glándula Sérica Regenerativa",
			"descripcion": "Vesícula secretora que emite pulsos sanadores periódicos cada 5 segundos al portador y sus aliados.",
			"rareza": Item.Rareza.RARO,
			"roles": [Item.RolCelular.SANADOR],
			"tipo": Item.TipoEfecto.AURA_CURACION_PERIODICA,
			"base": 18.0,
			"inc": 4.0,
			"icono": "res://sprites/Items/Iconos/glandula_serica.png"
		},
		{
			"id": "aguijon_perforante",
			"nombre": "Aguijón Bio-Perforante",
			"descripcion": "Filamento estilete hipodérmico capaz de perforar y neutralizar las defensas naturales del patógeno.",
			"rareza": Item.Rareza.RARO,
			"roles": [Item.RolCelular.ASESINO],
			"tipo": Item.TipoEfecto.PENETRACION_DEFENSA,
			"base": 20.0,
			"inc": 3.5,
			"icono": "res://sprites/Items/Iconos/aguijon_perforante.png"
		},
		{
			"id": "coraza_citoplasmatica",
			"nombre": "Coraza Citoplasmática",
			"descripcion": "Entramado fibroso protector que otorga probabilidad de asestar impactos críticos letales.",
			"rareza": Item.Rareza.RARO,
			"roles": [Item.RolCelular.TODOS],
			"tipo": Item.TipoEfecto.PROB_CRITICO,
			"base": 10.0,
			"inc": 2.0,
			"icono": "res://sprites/Items/Iconos/coraza_citoplasmatica.png"
		},

		# --- ÉPICOS (Púrpura) - Efecto primario potente + atributo secundario balanceado ---
		{
			"id": "filo_vampirico",
			"nombre": "Filo Vampírico",
			"descripcion": "Daga bio-orgánica con canalículos carmesíes que absorbe biomasa enemiga para regenerar salud del portador.",
			"rareza": Item.Rareza.EPICO,
			"roles": [Item.RolCelular.TODOS],
			"tipo": Item.TipoEfecto.ROBO_DE_VIDA,
			"base": 14.0,
			"inc": 2.5,
			"tipo_sec": Item.TipoEfecto.VELOCIDAD_ATAQUE,
			"base_sec": 3.0,
			"inc_sec": 0.5,
			"icono": "res://sprites/Items/Iconos/filo_vampirico.png"
		},
		{
			"id": "espina_osteoclastica",
			"nombre": "Espina Osteoclástica",
			"descripcion": "Proyección biomineral reactiva que, al recibir un impacto, detona una onda de choque celular dañina.",
			"rareza": Item.Rareza.EPICO,
			"roles": [Item.RolCelular.TANQUE],
			"tipo": Item.TipoEfecto.ESPINA_CONTRAGOLPE,
			"base": 25.0,
			"inc": 4.0,
			"tipo_sec": Item.TipoEfecto.MITIGACION,
			"base_sec": 3.0,
			"inc_sec": 0.5,
			"icono": "res://sprites/Items/Iconos/espina_osteoclastica.png"
		},
		{
			"id": "prisma_focal_reticular",
			"nombre": "Prisma Focal Reticular",
			"descripcion": "Cristal bio-lumínico que combina aceleración balística de proyectiles con daño incrementado.",
			"rareza": Item.Rareza.EPICO,
			"roles": [Item.RolCelular.RANGO],
			"tipo": Item.TipoEfecto.CADENCIA_Y_DANO_RANGO,
			"base": 18.0,
			"inc": 3.0,
			"tipo_sec": Item.TipoEfecto.ALCANCE_EXTRA,
			"base_sec": 15.0,
			"inc_sec": 3.0,
			"icono": "res://sprites/Items/Iconos/prisma_focal_reticular.png"
		},
		{
			"id": "vesicula_fagocitica",
			"nombre": "Vesícula Fagocítica Vital",
			"descripcion": "Organelo catalítico que activa un brote masivo de regeneración de salud cuando la vida cae por debajo del 30%.",
			"rareza": Item.Rareza.EPICO,
			"roles": [Item.RolCelular.SANADOR],
			"tipo": Item.TipoEfecto.CAMPO_REGENERATIVO_CRITICO,
			"base": 8.0,
			"inc": 1.5,
			"tipo_sec": Item.TipoEfecto.VIDA_MAXIMA,
			"base_sec": 25.0,
			"inc_sec": 5.0,
			"icono": "res://sprites/Items/Iconos/vesicula_fagocitica.png"
		},
		{
			"id": "garra_proteolitica",
			"nombre": "Garra Proteolítica",
			"descripcion": "Garras catalíticas hiper-afiladas que potencian descomunalmente el multiplicador de daño en impactos críticos.",
			"rareza": Item.Rareza.EPICO,
			"roles": [Item.RolCelular.ASESINO],
			"tipo": Item.TipoEfecto.DANOS_CRITICOS_AUMENTADOS,
			"base": 35.0,
			"inc": 6.0,
			"tipo_sec": Item.TipoEfecto.PROB_CRITICO,
			"base_sec": 4.0,
			"inc_sec": 0.8,
			"icono": "res://sprites/Items/Iconos/garra_proteolitica.png"
		},

		# --- LEGENDARIOS (Dorado) - Efecto supremo de juego + atributo secundario de prestigio ---
		{
			"id": "nano_catalizador",
			"nombre": "Nano-Catalizador de Sinapsis",
			"descripcion": "Microchip biónico de aceleración sináptica que desata ráfagas continuas de velocidad de ataque y movimiento.",
			"rareza": Item.Rareza.LEGENDARIO,
			"roles": [Item.RolCelular.TODOS],
			"tipo": Item.TipoEfecto.VELOCIDAD_ATAQUE,
			"base": 22.0,
			"inc": 3.5,
			"tipo_sec": Item.TipoEfecto.VELOCIDAD_MOVIMIENTO,
			"base_sec": 5.0,
			"inc_sec": 1.0,
			"icono": "res://sprites/Items/Iconos/nano_catalizador.png"
		},
		{
			"id": "bastion_fagocitico_alfa",
			"nombre": "Bastión Fagocítico Alfa",
			"descripcion": "Mega-estructura defensiva que despliega un domo de invulnerabilidad temporal al recibir daño mortal.",
			"rareza": Item.Rareza.LEGENDARIO,
			"roles": [Item.RolCelular.TANQUE],
			"tipo": Item.TipoEfecto.INVULNERABILIDAD_TEMPORAL,
			"base": 2.5,
			"inc": 0.5,
			"tipo_sec": Item.TipoEfecto.MITIGACION,
			"base_sec": 5.0,
			"inc_sec": 1.0,
			"icono": "res://sprites/Items/Iconos/bastion_fagocitico_alfa.png"
		},
		{
			"id": "colimador_cuantico_adn",
			"nombre": "Colimador Cuántico de ADN",
			"descripcion": "Dispositivo cuántico que polariza los proyectiles a distancia permitiendo encadenar rayos de plasma entre patógenos.",
			"rareza": Item.Rareza.LEGENDARIO,
			"roles": [Item.RolCelular.RANGO],
			"tipo": Item.TipoEfecto.RAYO_CONDUCTOR_PLASMA,
			"base": 25.0,
			"inc": 4.0,
			"tipo_sec": Item.TipoEfecto.ALCANCE_EXTRA,
			"base_sec": 20.0,
			"inc_sec": 4.0,
			"icono": "res://sprites/Items/Iconos/colimador_cuantico_adn.png"
		},
		{
			"id": "flor_de_regeneracion_primaria",
			"nombre": "Flor de Regeneración Primaria",
			"descripcion": "Reliquia botánico-celular: cada 10 segundos genera una Burbuja Esmeralda protectora que dura 6s y absorbe daño igual a un porcentaje de la vida máxima.",
			"rareza": Item.Rareza.LEGENDARIO,
			"roles": [Item.RolCelular.SANADOR],
			"tipo": Item.TipoEfecto.BURBUJA_SALVAVIDAS,
			"base": 25.0,
			"inc": 3.0,
			"tipo_sec": Item.TipoEfecto.VIDA_MAXIMA,
			"base_sec": 30.0,
			"inc_sec": 6.0,
			"icono": "res://sprites/Items/Iconos/flor_de_regeneracion_primaria.png"
		},
		{
			"id": "aguijon_quimera_letal",
			"nombre": "Aguijón Quimera Letal",
			"descripcion": "Reliquia de camuflaje biológico para Asesinos: otorga probabilidad al matar un patógeno de volverse invisible e inalcanzable por 2 segundos.",
			"rareza": Item.Rareza.LEGENDARIO,
			"roles": [Item.RolCelular.ASESINO],
			"tipo": Item.TipoEfecto.INVISIBILIDAD_AL_MATAR,
			"base": 12.0,
			"inc": 2.5,
			"tipo_sec": Item.TipoEfecto.VELOCIDAD_ATAQUE,
			"base_sec": 2.0,
			"inc_sec": 0.5,
			"icono": "res://sprites/Items/Iconos/aguijon_quimera_letal.png"
		},

		# --- 3 NUEVOS LEGENDARIOS UNIVERSALES ---
		{
			"id": "sifon_toxina_celular",
			"nombre": "Sifón de Toxina Celular",
			"descripcion": "Artefacto universal: cuando muere un enemigo afectado por Veneno, Vulnerabilidad Enzimática o Quemadura, cura al portador.",
			"rareza": Item.Rareza.LEGENDARIO,
			"roles": [Item.RolCelular.TODOS],
			"tipo": Item.TipoEfecto.SIFON_ESTADOS_AL_MATAR,
			"base": 22.0,
			"inc": 5.0,
			"tipo_sec": Item.TipoEfecto.ROBO_DE_VIDA,
			"base_sec": 4.0,
			"inc_sec": 0.8,
			"icono": "res://sprites/Items/Iconos/sifon_toxina_celular.png"
		},
		{
			"id": "reloj_mitosis_acelerada",
			"nombre": "Reloj de Mitosis Acelerada",
			"descripcion": "Artefacto universal: cada vez que el portador usa su 2.ª habilidad, reduce el enfriamiento restante de su 1.ª habilidad.",
			"rareza": Item.Rareza.LEGENDARIO,
			"roles": [Item.RolCelular.TODOS],
			"tipo": Item.TipoEfecto.REDUCIR_CD_HAB1_CON_HAB2,
			"base": 15.0,
			"inc": 2.5,
			"tipo_sec": Item.TipoEfecto.VELOCIDAD_ATAQUE,
			"base_sec": 6.0,
			"inc_sec": 1.2,
			"icono": "res://sprites/Items/Iconos/reloj_mitosis_acelerada.png"
		},
		{
			"id": "nucleo_egida_reactiva",
			"nombre": "Núcleo de Égida Reactiva",
			"descripcion": "Artefacto universal: mientras el portador tenga cualquier escudo activo, aumenta su daño de ataque y velocidad de ataque.",
			"rareza": Item.Rareza.LEGENDARIO,
			"roles": [Item.RolCelular.TODOS],
			"tipo": Item.TipoEfecto.OVERDRIVE_CON_ESCUDO,
			"base": 15.0,
			"inc": 2.5,
			"tipo_sec": Item.TipoEfecto.MITIGACION,
			"base_sec": 4.0,
			"inc_sec": 0.8,
			"icono": "res://sprites/Items/Iconos/nucleo_egida_reactiva.png"
		},

		# --- RELIQUIAS ÚNICAS DE HÉROE (Magenta / Carmesí Bioluminiscente #FF3894) ---
		{
			"id": "corazon_hemoglobina_carmesi",
			"nombre": "Corazón de Hemoglobina Carmesí",
			"descripcion": "Reliquia exclusiva de Lyra: convierte un porcentaje de la vida máxima en daño adicional. Sinergia total con Cosecha Desatada.",
			"rareza": Item.Rareza.RELIQUIA,
			"roles": [Item.RolCelular.TODOS],
			"heroe_exclusivo": "lyra",
			"tipo": Item.TipoEfecto.DANO_POR_VIDA_MAX,
			"base": 4.0,
			"inc": 0.75,
			"tipo_sec": Item.TipoEfecto.VIDA_MAXIMA,
			"base_sec": 35.0,
			"inc_sec": 8.0,
			"icono": "res://sprites/Items/Iconos/corazon_hemoglobina_carmesi.png"
		},
		{
			"id": "coraza_queratina_regenerativa",
			"nombre": "Coraza de Queratina Regenerativa",
			"descripcion": "Reliquia exclusiva de Phagos: regenera vida por segundo según la defensa y libera un pulso dañino proporcional a la defensa al recibir golpes.",
			"rareza": Item.Rareza.RELIQUIA,
			"roles": [Item.RolCelular.TODOS],
			"heroe_exclusivo": "macrofago",
			"tipo": Item.TipoEfecto.REGEN_Y_PULSO_POR_DEFENSA,
			"base": 20.0,
			"inc": 4.0,
			"tipo_sec": Item.TipoEfecto.DEFENSA_EXTRA,
			"base_sec": 4.0,
			"inc_sec": 1.0,
			"icono": "res://sprites/Items/Iconos/coraza_queratina_regenerativa.png"
		},
		{
			"id": "esfera_resonancia_pura",
			"nombre": "Esfera de Resonancia Pura",
			"descripcion": "Reliquia exclusiva de Aura: prolonga la duración de los escudos y otorga a los aliados protegidos reducción de enfriamiento según la vel. de ataque de Aura.",
			"rareza": Item.Rareza.RELIQUIA,
			"roles": [Item.RolCelular.TODOS],
			"heroe_exclusivo": "dendritica",
			"tipo": Item.TipoEfecto.ESCUDO_DURACION_Y_CD_VEL,
			"base": 20.0,
			"inc": 4.0,
			"tipo_sec": Item.TipoEfecto.VELOCIDAD_ATAQUE,
			"base_sec": 12.0,
			"inc_sec": 2.5,
			"icono": "res://sprites/Items/Iconos/esfera_resonancia_pura.png"
		}
	]


# ==============================================================================
# CREACIÓN DE INSTANCIA DE ITEM A PARTIR DE UN DICCIONARIO
# ==============================================================================
static func instanciar_item_desde_datos(d: Dictionary, nivel_inicial: int = 1) -> Item:
	var nuevo_item: Item = Item.new()
	nuevo_item.id = d["id"]
	nuevo_item.nombre = d["nombre"]
	nuevo_item.descripcion = d["descripcion"]
	nuevo_item.rareza = d["rareza"]
	nuevo_item.nivel = nivel_inicial
	nuevo_item.roles_permitidos = d["roles"]
	nuevo_item.heroe_exclusivo = str(d.get("heroe_exclusivo", ""))
	nuevo_item.tipo_efecto = d["tipo"]
	nuevo_item.valor_base_efecto = d["base"]
	nuevo_item.incremento_por_nivel = d["inc"]

	if d.has("tipo_sec"):
		nuevo_item.tipo_efecto_secundario = d["tipo_sec"]
		nuevo_item.valor_base_secundario = d.get("base_sec", 0.0)
		nuevo_item.incremento_secundario_por_nivel = d.get("inc_sec", 0.0)

	if ResourceLoader.exists(d["icono"]):
		nuevo_item.icono = load(d["icono"])
	return nuevo_item


# ==============================================================================
# CREACIÓN DE ARTEFACTO ALEATORIO (CATÁLOGO OFICIAL)
# ==============================================================================
static func crear_artefacto_aleatorio(rareza_deseada: Item.Rareza) -> Item:
	var candidatos: Array[Dictionary] = []
	for d in obtener_catalogo_maestro():
		if d["rareza"] == rareza_deseada:
			candidatos.append(d)

	if candidatos.is_empty():
		for d in obtener_catalogo_maestro():
			if d["rareza"] == Item.Rareza.COMUN:
				candidatos.append(d)

	var elegido: Dictionary = candidatos.pick_random()
	return instanciar_item_desde_datos(elegido, 1)


## Intenta soltar una Reliquia única de héroe al derrotar a Nihil (baja probabilidad).
## Prioriza reliquias que el jugador aún no posea antes de repetir.
static func intentar_drop_reliquia_nihil(probabilidad: float = 0.15, ids_poseidos: Array = []) -> Item:
	if randf() > probabilidad:
		return null
	var todas: Array[Dictionary] = []
	var no_poseidas: Array[Dictionary] = []
	for d in obtener_catalogo_maestro():
		if d.get("rareza") == Item.Rareza.RELIQUIA:
			todas.append(d)
			if not (str(d.get("id", "")) in ids_poseidos):
				no_poseidas.append(d)
	if todas.is_empty():
		return null
	var pool: Array[Dictionary] = no_poseidas if not no_poseidas.is_empty() else todas
	return instanciar_item_desde_datos(pool.pick_random(), 1)
