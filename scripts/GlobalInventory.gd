# GlobalInventory.gd
# Este script actúa como el gestor global de inventario, equipamiento de héroes
# y banco de materiales de mejora celular.
# Funciona como un Autoload (Singleton) o módulo central accesible desde cualquier escena.
extends Node

# --- SEÑALES DEL GESTOR DE INVENTARIO ---
# Qué hace: Comunica a la interfaz visual (Equipamiento.tscn) cualquier alteración de datos.
# Para qué sirve: Mantener actualizados los paneles de ranuras, listas de objetos y contadores de materiales.
# Cómo funciona: Se emiten con .emit() notificando a los listeners suscritos.
signal inventario_actualizado()
signal equipamiento_cambiado(id_heroe: String, indice_ranura: int, nuevo_item: Item)
signal materiales_actualizados()
signal monedas_atp_actualizadas(total_monedas: int)

# --- SISTEMA DE MONEDA BIOLÓGICA (CHISPAS DE ATP) ---
# Cantidad total de energía mitocondrial / monedas recolectadas
var monedas_atp: int = 150

# --- DEFINICIÓN DE MATERIALES DE MEJORA POR RAREZA ---
# Qué hace: Mantiene un diccionario de materiales celulares clasificados según las 4 rarezas del juego.
# Para qué sirve: Permitir al jugador acumular componentes biológicos arrojados por enemigos (drops)
#                 y usarlos para subir de nivel los artefactos del nivel 1 al 10.
# Cómo funciona: Un Diccionario cuyas claves corresponden al enum de rareza del Item.
var materiales_mejora: Dictionary = {
	Item.Rareza.COMUN: {
		"nombre": "Biomasa Común",
		"cantidad": 15,
		"color": Color(0.8, 0.8, 0.8, 1.0),
		"descripcion": "Fragmentos celulares estándar recolectados de patógenos básicos."
	},
	Item.Rareza.RARO: {
		"nombre": "Enzima Purificada",
		"cantidad": 8,
		"color": Color(0.2, 0.6, 1.0, 1.0),
		"descripcion": "Concentrado enzimático obtenido de agentes invasores avanzados."
	},
	Item.Rareza.EPICO: {
		"nombre": "Núcleo de Plásmido",
		"cantidad": 3,
		"color": Color(0.7, 0.2, 1.0, 1.0),
		"descripcion": "Estructura genética mutada de alta pureza catalítica."
	},
	Item.Rareza.LEGENDARIO: {
		"nombre": "Cromosoma Ancestral",
		"cantidad": 1,
		"color": Color(1.0, 0.75, 0.1, 1.0),
		"descripcion": "Reliquia celular mitocondrial con potencial adaptativo supremo."
	}
}

# --- LISTA DE OBJETOS EN EL INVENTARIO DISPONIBLE ---
# Qué hace: Almacena todos los artefactos no equipados en posesión del jugador.
# Para qué sirve: Permitir al usuario explorar sus objetos y asignarlos a las ranuras de sus héroes.
# Cómo funciona: Un arreglo tipado de instancias de Item.
var lista_items_inventario: Array[Item] = []

# --- SLOTS DE EQUIPAMIENTO POR HÉROE (3 SLOTS POR HÉROE) ---
# Qué hace: Mapea cada ID de héroe con un arreglo de tamaño FIJO (exactamente 3 posiciones).
# Para qué sirve: Gestionar qué artefacto tiene equipado cada héroe en cada una de sus 3 ranuras.
# Cómo funciona: Diccionario donde cada clave es el string 'id_heroe' y su valor es un Array de 3 elementos
#                (cada elemento es una instancia de Item o null si la ranura está vacía).
var equipamiento_heroes: Dictionary = {
	"lyra": [null, null, null],
	"macrofago": [null, null, null],
	"dendritica": [null, null, null],
	"neutrofilo": [null, null, null]
}

# Constante que define el costo base de materiales para subir de nivel un objeto.
const COSTO_MATERIAL_POR_NIVEL: int = 2

# --- CONTROL Y LÍMITES ESTRICTOS DE DROPS POR PARTIDA (RUN) ---
# Qué hace: Define los topes máximos y lleva el recuento de drops soltados en la partida actual.
# Para qué sirve: Evitar saturación en pantalla y balancear la progresión durante cada run.
# Cómo funciona:
# - Se definen constantes para los límites máximos (2 artefactos, 4 lotes de materiales).
# - Variables de conteo que se incrementan con cada drop registrado.
# - Métodos para consultar si se puede soltar más (`puede_soltar_material()`, `puede_soltar_artefacto()`)
#   y para reiniciar contadores al comenzar una nueva partida (`reiniciar_limites_partida()`).
const LIMITE_ARTEFACTOS_POR_PARTIDA: int = 2
const LIMITE_LOTES_MATERIALES_POR_PARTIDA: int = 4

var artefactos_soltados_partida: int = 0
var lotes_materiales_soltados_partida: int = 0


# --- CICLO DE VIDA E INICIALIZACIÓN DIDÁCTICA ---

# Función ejecutada al iniciar el juego en memoria.
# Qué hace: Inicializa el catálogo con objetos de prueba para que el jugador pueda interactuar de inmediato.
# Para qué sirve: Evitar arrancar con un inventario vacío durante el desarrollo y evaluación del juego.
# Cómo funciona: Genera objetos programáticamente con distintas rarezas, niveles y efectos pasivos.
func _ready() -> void:
	if not cargar_inventario_desde_disco():
		_inicializar_items_iniciales_prueba()
	print("[GlobalInventory] Gestor de inventario y equipamiento inicializado.")


# Función privada para poblar el inventario con los 5 nuevos artefactos biológicos y tecno-orgánicos.
func _inicializar_items_iniciales_prueba() -> void:
	lista_items_inventario.clear()
	for h in equipamiento_heroes:
		equipamiento_heroes[h] = [null, null, null]

	# 1. RARO (Tecno-Orgánico): Lente Bio-Óptica (Rango - Lyra y Aura)
	var lente: Item = Item.new()
	lente.id = "lente_bio_optica"
	lente.nombre = "Lente Bio-Óptica"
	lente.descripcion = "Dispositivo óptico implantable que afina la puntería celular aumentando el rango de ataque efectivo."
	lente.rareza = Item.Rareza.RARO
	lente.nivel = 1
	lente.roles_permitidos = [Item.RolCelular.RANGO]
	lente.tipo_efecto = Item.TipoEfecto.ALCANCE_EXTRA
	lente.valor_base_efecto = 35.0
	lente.incremento_por_nivel = 6.0
	if ResourceLoader.exists("res://sprites/Items/Iconos/lente_bio_optica.png"):
		lente.icono = load("res://sprites/Items/Iconos/lente_bio_optica.png")
	lista_items_inventario.append(lente)

	# 2. COMÚN (Biológico): Cápsula de Mielina Reforzada (Tanque - Phagos)
	var mielina: Item = Item.new()
	mielina.id = "capsula_mielina"
	mielina.nombre = "Cápsula de Mielina Reforzada"
	mielina.descripcion = "Recubrimiento lipídico orgánico que aísla las membranas vitales, mitigando el impacto de agresores."
	mielina.rareza = Item.Rareza.COMUN
	mielina.nivel = 1
	mielina.roles_permitidos = [Item.RolCelular.TANQUE]
	mielina.tipo_efecto = Item.TipoEfecto.MITIGACION
	mielina.valor_base_efecto = 8.0
	mielina.incremento_por_nivel = 1.5
	if ResourceLoader.exists("res://sprites/Items/Iconos/capsula_mielina.png"):
		mielina.icono = load("res://sprites/Items/Iconos/capsula_mielina.png")
	lista_items_inventario.append(mielina)

	# 3. COMÚN (Biológico): Núcleo Mitocondrial Mutado (Universal)
	var nucleo: Item = Item.new()
	nucleo.id = "nucleo_mitocondrial"
	nucleo.nombre = "Núcleo Mitocondrial Mutado"
	nucleo.descripcion = "Cúmulo organelar con hiperactividad de ATP que sobrecarga la resistencia celular aumentando la vida máxima."
	nucleo.rareza = Item.Rareza.COMUN
	nucleo.nivel = 1
	nucleo.roles_permitidos = [Item.RolCelular.TODOS]
	nucleo.tipo_efecto = Item.TipoEfecto.VIDA_MAXIMA
	nucleo.valor_base_efecto = 35.0
	nucleo.incremento_por_nivel = 8.0
	if ResourceLoader.exists("res://sprites/Items/Iconos/nucleo_mitocondrial.png"):
		nucleo.icono = load("res://sprites/Items/Iconos/nucleo_mitocondrial.png")
	lista_items_inventario.append(nucleo)

	# 4. ÉPICO (Biológico / Sanguíneo): Filo Vampírico (Universal)
	var filo: Item = Item.new()
	filo.id = "filo_vampirico"
	filo.nombre = "Filo Vampírico"
	filo.descripcion = "Daga bio-orgánica con canalículos carmesíes que extrae biomasa del patógeno asestado para regenerar salud."
	filo.rareza = Item.Rareza.EPICO
	filo.nivel = 1
	filo.roles_permitidos = [Item.RolCelular.TODOS]
	filo.tipo_efecto = Item.TipoEfecto.ROBO_DE_VIDA
	filo.valor_base_efecto = 16.0
	filo.incremento_por_nivel = 3.0
	if ResourceLoader.exists("res://sprites/Items/Iconos/filo_vampirico.png"):
		filo.icono = load("res://sprites/Items/Iconos/filo_vampirico.png")
	lista_items_inventario.append(filo)

	# 5. LEGENDARIO (Tecno-Orgánico Animado): Nano-Catalizador de Sinapsis (Universal)
	var nano: Item = Item.new()
	nano.id = "nano_catalizador"
	nano.nombre = "Nano-Catalizador de Sinapsis"
	nano.descripcion = "Microchip de aleación biónica acoplado a la red neuromuscular que dispara ciclos de ataque ultrarrápidos."
	nano.rareza = Item.Rareza.LEGENDARIO
	nano.nivel = 1
	nano.roles_permitidos = [Item.RolCelular.TODOS]
	nano.tipo_efecto = Item.TipoEfecto.VELOCIDAD_ATAQUE
	nano.valor_base_efecto = 28.0
	nano.incremento_por_nivel = 5.0
	if ResourceLoader.exists("res://sprites/Items/Iconos/nano_catalizador.png"):
		nano.icono = load("res://sprites/Items/Iconos/nano_catalizador.png")
	lista_items_inventario.append(nano)

	# Auto-equipar artefactos de prueba correspondientes a sus roles:
	equipar_item("lyra", 0, lente) # Lente en Lyra (Rango)
	equipar_item("macrofago", 0, mielina) # Mielina en Phagos (Tanque)


# --- FUNCIONES DE GESTIÓN DE EQUIPAMIENTO ---

# Función para consultar los 3 slots de un héroe.
# Qué hace: Retorna el arreglo de 3 elementos asignado al héroe, creándolo vacío si no existiera.
# Para qué sirve: Para que la interfaz de Equipamiento pinte las ranuras del personaje seleccionado.
# Cómo funciona: Consulta la clave en equipamiento_heroes.
func obtener_slots_heroe(id_heroe: String) -> Array:
	var clave_normalizada: String = id_heroe.to_lower().strip_edges()
	# Normalizamos nombres comunes a IDs canónicos si fuera necesario:
	match clave_normalizada:
		"lyra":
			clave_normalizada = "lyra"
		"phagos", "titán fagocito", "titan fagocito", "macrofago":
			clave_normalizada = "macrofago"
		"aura", "centinela dendrítica", "centinela dendritica", "dendritica":
			clave_normalizada = "dendritica"
		"zapador neutrófilo", "zapador neutrofilo", "neutrofilo":
			clave_normalizada = "neutrofilo"

	if not equipamiento_heroes.has(clave_normalizada):
		equipamiento_heroes[clave_normalizada] = [null, null, null]
	return equipamiento_heroes[clave_normalizada]


# Alias didáctico para obtener los objetos equipados de un héroe (por nombre o id).
func obtener_objetos_de_heroe(identificador_heroe: String) -> Array:
	return obtener_slots_heroe(identificador_heroe)


# Función para equipar un objeto en una ranura específica (0, 1 ó 2).
# Qué hace: Valida las restricciones de rol del héroe, retira el objeto anterior (si lo había),
#           lo coloca en la ranura solicitada y lo quita del inventario disponible.
# Para qué sirve: Cambiar y gestionar el equipamiento táctico de los héroes antes de la batalla.
# Cómo funciona:
# 1. Valida el índice de ranura (0 a 2).
# 2. Obtiene los roles celulares del héroe desde GestorGlobal.
# 3. Comprueba compatibilidad mediante item.es_compatible_con_rol().
# 4. Devuelve al inventario el objeto previamente equipado si existía.
# 5. Coloca el nuevo objeto, lo remueve de la lista del inventario y emite las señales.
func equipar_item(id_heroe: String, indice_ranura: int, item_a_equipar: Item) -> bool:
	if indice_ranura < 0 or indice_ranura > 2:
		push_error("[GlobalInventory] Índice de ranura inválido (debe ser 0, 1 o 2).")
		return false

	var slots: Array = obtener_slots_heroe(id_heroe)

	# Validamos restricciones de rol celular con los datos del héroe en GestorGlobal:
	var roles_heroe: Array = obtener_roles_de_heroe(id_heroe)
	if not item_a_equipar.es_compatible_con_rol(roles_heroe):
		push_warning("[GlobalInventory] El héroe '%s' no cumple las restricciones de rol para equipar '%s'." % [id_heroe, item_a_equipar.nombre])
		return false

	# Si ya había un objeto en esa ranura, lo desequipamos y lo devolvemos al inventario:
	if slots[indice_ranura] != null:
		var item_anterior: Item = slots[indice_ranura]
		lista_items_inventario.append(item_anterior)
		print("[GlobalInventory] Desequipado objeto previo: ", item_anterior.nombre)

	# Retiramos el nuevo objeto de la lista general del inventario:
	if item_a_equipar in lista_items_inventario:
		lista_items_inventario.erase(item_a_equipar)

	# Asignamos el objeto a la ranura del héroe:
	slots[indice_ranura] = item_a_equipar
	equipamiento_cambiado.emit(id_heroe, indice_ranura, item_a_equipar)
	inventario_actualizado.emit()
	guardar_inventario_en_disco()

	print("[GlobalInventory] Éxito: Héroe '%s' equipó '%s' en la ranura %d." % [id_heroe, item_a_equipar.nombre, indice_ranura])
	return true


# Función para desequipar un objeto de una ranura sin reemplazarlo por otro.
# Qué hace: Libera la ranura dejándola en null y devuelve el objeto a la lista de inventario.
# Para qué sirve: Desmontar equipamiento cuando el jugador lo desee.
# Cómo funciona: Valida existencia, reinserta en lista_items_inventario y pone slots[indice] = null.
func desequipar_item(id_heroe: String, indice_ranura: int) -> bool:
	if indice_ranura < 0 or indice_ranura > 2:
		return false

	var slots: Array = obtener_slots_heroe(id_heroe)
	if slots[indice_ranura] == null:
		return false

	var item_desequipado: Item = slots[indice_ranura]
	slots[indice_ranura] = null
	lista_items_inventario.append(item_desequipado)

	equipamiento_cambiado.emit(id_heroe, indice_ranura, null)
	inventario_actualizado.emit()
	guardar_inventario_en_disco()
	print("[GlobalInventory] Desequipado '%s' de la ranura %d de '%s'." % [item_desequipado.nombre, indice_ranura, id_heroe])
	return true


# --- MÉTODOS DE CONTROL DE LÍMITES POR PARTIDA ---

# Reinicia los contadores de drops al arrancar una nueva partida en el nivel de batalla.
# Qué hace: Pone a cero los contadores de artefactos y lotes de materiales soltados.
# Para qué sirve: Permitir que una nueva partida vuelva a tener su cupo de recompensas fresco.
# Cómo funciona: Asignación directa a 0.
func reiniciar_limites_partida() -> void:
	artefactos_soltados_partida = 0
	lotes_materiales_soltados_partida = 0
	print("[GlobalInventory] Contadores de drops reiniciados para una nueva partida (Límites: %d artefactos, %d materiales)." % [
		LIMITE_ARTEFACTOS_POR_PARTIDA,
		LIMITE_LOTES_MATERIALES_POR_PARTIDA
	])


# Consulta si aún se permite soltar otro lote de materiales en la partida activa.
# Qué hace: Compara 'lotes_materiales_soltados_partida' con 'LIMITE_LOTES_MATERIALES_POR_PARTIDA'.
# Para qué sirve: Que Enemigo.gd sepa si puede soltar materiales o debe ignorar la tirada.
func puede_soltar_material() -> bool:
	return lotes_materiales_soltados_partida < LIMITE_LOTES_MATERIALES_POR_PARTIDA


# Consulta si aún se permite soltar otro artefacto directo en la partida activa.
# Qué hace: Compara 'artefactos_soltados_partida' con 'LIMITE_ARTEFACTOS_POR_PARTIDA'.
# Para qué sirve: Que Enemigo.gd sepa si puede soltar un artefacto o debe ignorar la tirada.
func puede_soltar_artefacto() -> bool:
	return artefactos_soltados_partida < LIMITE_ARTEFACTOS_POR_PARTIDA


# Registra la generación de un lote de materiales en la partida activa.
# Qué hace: Incrementa en 1 el contador si no se ha alcanzado el límite.
# Para qué sirve: Bloquear la aparición de nuevos materiales una vez alcanzado el cupo.
# Cómo funciona: Incrementa la variable y retorna true si se pudo registrar.
func registrar_drop_material() -> bool:
	if not puede_soltar_material():
		return false
	lotes_materiales_soltados_partida += 1
	print("[GlobalInventory] Lote de materiales soltado (%d/%d en esta partida)." % [
		lotes_materiales_soltados_partida,
		LIMITE_LOTES_MATERIALES_POR_PARTIDA
	])
	return true


# Registra la generación de un artefacto directo en la partida activa.
# Qué hace: Incrementa en 1 el contador si no se ha alcanzado el límite.
# Para qué sirve: Bloquear la aparición de nuevos artefactos una vez alcanzado el cupo.
# Cómo funciona: Incrementa la variable y retorna true si se pudo registrar.
func registrar_drop_artefacto() -> bool:
	if not puede_soltar_artefacto():
		return false
	artefactos_soltados_partida += 1
	print("[GlobalInventory] Artefacto directo soltado (%d/%d en esta partida)." % [
		artefactos_soltados_partida,
		LIMITE_ARTEFACTOS_POR_PARTIDA
	])
	return true


# --- CONSULTA DE ROLES EXPANDIDOS (TAREA 1 DE FASE 10) ---

# Función para traducir el rol textual del héroe en GestorGlobal a roles del enum Item.RolCelular.
# Qué hace: Permite héroes de rol simple o de doble rol (ej. Lyra: Asesino / Tirador).
# Para qué sirve: Resolver compatibilidad con las restricciones de rol de cada Item.
# Cómo funciona: Evalúa el ID y la cadena 'rol' del catálogo de GestorGlobal.
func obtener_roles_de_heroe(id_heroe: String) -> Array:
	var roles_resueltos: Array = []
	var clave = id_heroe.to_lower().strip_edges()

	# Normalización de ID o nombre
	if clave == "lyra":
		roles_resueltos.append(Item.RolCelular.RANGO)
		roles_resueltos.append(Item.RolCelular.ASESINO)
	elif clave == "macrofago" or clave == "phagos":
		roles_resueltos.append(Item.RolCelular.TANQUE)
	elif clave == "dendritica" or clave == "aura":
		roles_resueltos.append(Item.RolCelular.RANGO)
		roles_resueltos.append(Item.RolCelular.SANADOR)
	else:
		roles_resueltos.append(Item.RolCelular.TODOS)

	return roles_resueltos


# --- SISTEMA DE MEJORA Y MATERIALES (UPGRADE DE ITEMS 1-10) ---

# Función para agregar un nuevo artefacto recolectado al inventario global disponible.
# Qué hace: Inserta la instancia del Item en la lista general de objetos no equipados y emite inventario_actualizado.
# Para qué sirve: Registrar drops directos de artefactos obtenidos en batalla para que aparezcan en la pantalla de Equipamiento.
# Cómo funciona: Valida que el objeto sea una instancia válida de Item, lo anexa a 'lista_items_inventario' y dispara la señal.
func agregar_artefacto(nuevo_item: Item) -> bool:
	if nuevo_item == null:
		push_error("[GlobalInventory] Intento de agregar un artefacto nulo al inventario.")
		return false

	lista_items_inventario.append(nuevo_item)
	inventario_actualizado.emit()
	guardar_inventario_en_disco()
	print("[GlobalInventory] ¡Nuevo artefacto almacenado en inventario!: %s (%s, Nivel %d)" % [
		nuevo_item.nombre,
		nuevo_item.obtener_texto_rareza(),
		nuevo_item.nivel
	])
	return true


# Función para consultar la cantidad disponible de un material según su rareza.
# Qué hace: Busca en el diccionario de materiales y devuelve el número entero acumulado.
# Para qué sirve: Comprobar si el jugador puede pagar la mejora de un artefacto.
# Cómo funciona: Devuelve la clave 'cantidad' del diccionario materiales_mejora[rareza].
func obtener_cantidad_material(rareza: Item.Rareza) -> int:
	if materiales_mejora.has(rareza):
		return int(materiales_mejora[rareza]["cantidad"])
	return 0


# Función para agregar materiales obtenidos (por ejemplo, al caer un drop de un patógeno).
# Qué hace: Suma la cantidad recibida a la reserva del jugador y emite la señal correspondiente.
# Para qué sirve: Recompensar las bajas de enemigos en combate arterial (Tarea 4).
# Cómo funciona: Incrementa la clave 'cantidad' del diccionario correspondiente con +=.
func agregar_material(rareza: Item.Rareza, cantidad: int) -> void:
	if cantidad <= 0:
		return

	if materiales_mejora.has(rareza):
		materiales_mejora[rareza]["cantidad"] += cantidad
		materiales_actualizados.emit()
		guardar_inventario_en_disco()
		print("[GlobalInventory] ¡Material obtenido! +%d de %s (Total: %d)" % [
			cantidad,
			materiales_mejora[rareza]["nombre"],
			materiales_mejora[rareza]["cantidad"]
		])


# Función para calcular el costo de material para mejorar un objeto al siguiente nivel.
# Qué hace: Retorna la cantidad de materiales requerida: 'nivel_actual * COSTO_MATERIAL_POR_NIVEL'.
# Para qué sirve: Exigir más materiales conforme el artefacto se vuelve más poderoso (niveles 1 a 10).
# Cómo funciona: Operación aritmética de multiplicación.
func calcular_costo_mejora(item: Item) -> int:
	if item == null or item.nivel >= 10:
		return 0
	return item.nivel * COSTO_MATERIAL_POR_NIVEL


func agregar_monedas_atp(cantidad: int) -> void:
	if cantidad <= 0:
		return
	monedas_atp += cantidad
	monedas_atp_actualizadas.emit(monedas_atp)
	guardar_inventario_en_disco()
	print("[GlobalInventory] +%d Chispas de ATP obtenidas. Total: %d" % [cantidad, monedas_atp])


func gastar_monedas_atp(cantidad: int) -> bool:
	if cantidad <= 0:
		return true
	if monedas_atp >= cantidad:
		monedas_atp -= cantidad
		monedas_atp_actualizadas.emit(monedas_atp)
		guardar_inventario_en_disco()
		print("[GlobalInventory] -%d Chispas de ATP gastadas. Restante: %d" % [cantidad, monedas_atp])
		return true
	return false


# Función auxiliar para comparar si dos ítems son del mismo tipo canónico (copias)
func son_items_identicos(a: Item, b: Item) -> bool:
	if a == null or b == null:
		return false
	# Coincidencia primaria por ID o por nombre normalizado
	if not a.id.is_empty() and a.id == b.id:
		return true
	if not a.nombre.is_empty() and a.nombre.strip_edges().to_lower() == b.nombre.strip_edges().to_lower():
		return true
	return false


# Cuenta cuántas copias adicionales del mismo ítem (mismo 'id' o nombre y distinto puntero) hay en el inventario
func contar_copias_disponibles(item_referencia: Item) -> int:
	if item_referencia == null:
		return 0
	var copias: int = 0
	for it in lista_items_inventario:
		if it != null and it != item_referencia and son_items_identicos(it, item_referencia):
			copias += 1
	return copias


# Calcula cuántas copias del mismo ítem se requieren para subir al siguiente nivel
func calcular_copias_requeridas(item: Item) -> int:
	if item == null or item.nivel >= 10:
		return 0
	match item.rareza:
		Item.Rareza.COMUN:
			# Escala: Nv1->2 (2 copias), Nv2->3 (3 copias), Nv3->4 (4 copias), etc.
			return item.nivel + 1
		Item.Rareza.RARO:
			# Escala: Nv1->2 (1 copia), Nv2->3 (2 copias), Nv3->4 (3 copias), etc.
			return item.nivel
		Item.Rareza.EPICO:
			# Escala: 1 copia hasta nivel 3, luego 2 copias
			return 1 if item.nivel <= 3 else 2
		Item.Rareza.LEGENDARIO:
			# Escala exclusiva: 1 copia fija por nivel
			return 1
		_:
			return 1


# Calcula el costo en Chispas de ATP (monedas) para subir al siguiente nivel
func calcular_costo_monedas_mejora(item: Item) -> int:
	if item == null or item.nivel >= 10:
		return 0
	var multiplicador_rareza: int = 1
	match item.rareza:
		Item.Rareza.COMUN:
			multiplicador_rareza = 10
		Item.Rareza.RARO:
			multiplicador_rareza = 25
		Item.Rareza.EPICO:
			multiplicador_rareza = 50
		Item.Rareza.LEGENDARIO:
			multiplicador_rareza = 100
	return item.nivel * multiplicador_rareza


# Función para mejorar el nivel de un objeto consumiendo copias duplicadas y Chispas de ATP
func mejorar_item(item: Item) -> bool:
	if item == null:
		return false

	if item.nivel >= 10:
		push_warning("[GlobalInventory] El artefacto ya está en su nivel máximo (10).")
		return false

	var copias_req: int = calcular_copias_requeridas(item)
	var copias_disp: int = contar_copias_disponibles(item)
	var costo_monedas: int = calcular_costo_monedas_mejora(item)

	if copias_disp < copias_req:
		push_warning("[GlobalInventory] No hay suficientes copias de '%s' (Requiere %d, tienes %d)." % [
			item.nombre, copias_req, copias_disp
		])
		return false

	if monedas_atp < costo_monedas:
		push_warning("[GlobalInventory] No hay suficientes Chispas de ATP (Requiere %d, tienes %d)." % [
			costo_monedas, monedas_atp
		])
		return false

	# Descontamos las copias duplicadas del inventario:
	var copias_a_eliminar: int = copias_req
	var idx: int = lista_items_inventario.size() - 1
	while idx >= 0 and copias_a_eliminar > 0:
		var it_candidato = lista_items_inventario[idx]
		if it_candidato != null and it_candidato != item and son_items_identicos(it_candidato, item):
			lista_items_inventario.remove_at(idx)
			copias_a_eliminar -= 1
		idx -= 1

	# Descontamos la moneda de juego:
	monedas_atp -= costo_monedas
	monedas_atp_actualizadas.emit(monedas_atp)

	# Subimos el nivel del artefacto:
	var exito: bool = item.mejorar_nivel()
	if exito:
		inventario_actualizado.emit()
		guardar_inventario_en_disco()
		print("[GlobalInventory] ¡%s subió al Nivel %d! Gastadas %d copias y %d ATP." % [
			item.nombre, item.nivel, copias_req, costo_monedas
		])
		return true

	return false


# --- AGREGACIÓN DE EFECTOS PASIVOS A LAS ESTADÍSTICAS DEL HÉROE EN COMBATE ---

# Función para calcular las bonificaciones acumuladas de las 3 ranuras de un héroe.
# Qué hace: Suma los efectos pasivos de los artefactos que tenga equipados.
# Para qué sirve: Para que Heroe.gd aplique en tiempo real las estadísticas (vida extra, mitigación, robo de vida, cadencia, etc.).
# Cómo funciona: Itera por los 3 slots, evalúa el tipo_efecto de cada Item no nulo y suma su valor actual.
func calcular_bonificaciones_heroe(id_heroe: String) -> Dictionary:
	var bonos: Dictionary = {
		"vida_maxima_extra": 0.0,
		"porcentaje_mitigacion": 0.0,
		"porcentaje_robo_vida": 0.0,
		"porcentaje_velocidad_ataque": 0.0,
		"porcentaje_reflejo_dano": 0.0,
		"rango_extra": 0.0
	}

	var slots: Array = obtener_slots_heroe(id_heroe)
	for obj in slots:
		if obj != null and obj is Item:
			var item: Item = obj as Item
			var val: float = item.obtener_valor_actual()
			match item.tipo_efecto:
				Item.TipoEfecto.VIDA_MAXIMA:
					bonos["vida_maxima_extra"] += val
				Item.TipoEfecto.MITIGACION:
					bonos["porcentaje_mitigacion"] += val
				Item.TipoEfecto.ROBO_DE_VIDA:
					bonos["porcentaje_robo_vida"] += val
				Item.TipoEfecto.VELOCIDAD_ATAQUE:
					bonos["porcentaje_velocidad_ataque"] += val
				Item.TipoEfecto.REFLEJO_DANO:
					bonos["porcentaje_reflejo_dano"] += val
				Item.TipoEfecto.ALCANCE_EXTRA:
					bonos["rango_extra"] += val

	return bonos


# ==============================================================================
# PERSISTENCIA EN DISCO DE INVENTARIO Y EQUIPAMIENTO
# ==============================================================================
const RUTA_GUARDADO_INVENTARIO: String = "user://inventario_equipamiento_celular.json"

func _serializar_item(item: Item) -> Dictionary:
	if item == null:
		return {}
	return {
		"id": item.id,
		"nombre": item.nombre,
		"descripcion": item.descripcion,
		"rareza": int(item.rareza),
		"nivel": item.nivel,
		"roles_permitidos": item.roles_permitidos,
		"tipo_efecto": int(item.tipo_efecto),
		"valor_base_efecto": item.valor_base_efecto,
		"incremento_por_nivel": item.incremento_por_nivel
	}


func _deserializar_item(d: Dictionary) -> Item:
	if d.is_empty():
		return null
	var item = Item.new()
	item.id = d.get("id", "item_cargado")
	item.nombre = d.get("nombre", "Artefacto")
	item.descripcion = d.get("descripcion", "")
	item.rareza = d.get("rareza", 0) as Item.Rareza
	item.nivel = int(d.get("nivel", 1))
	item.roles_permitidos = d.get("roles_permitidos", [Item.RolCelular.TODOS])
	item.tipo_efecto = d.get("tipo_efecto", 0) as Item.TipoEfecto
	item.valor_base_efecto = float(d.get("valor_base_efecto", 10.0))
	item.incremento_por_nivel = float(d.get("incremento_por_nivel", 2.0))
	
	# Restaurar icono desde la carpeta sprites/Items/Iconos/ según id
	var ruta_icono = "res://sprites/Items/Iconos/%s.png" % item.id
	if ResourceLoader.exists(ruta_icono):
		item.icono = load(ruta_icono)
	return item


func guardar_inventario_en_disco() -> void:
	var items_inv_serializados: Array = []
	for it in lista_items_inventario:
		if it != null:
			items_inv_serializados.append(_serializar_item(it))

	var equip_serializado: Dictionary = {}
	for hid in equipamiento_heroes:
		var arr: Array = equipamiento_heroes[hid]
		var slots_serializados: Array = []
		for it in arr:
			if it != null:
				slots_serializados.append(_serializar_item(it))
			else:
				slots_serializados.append({})
		equip_serializado[hid] = slots_serializados

	var materiales_serializados: Dictionary = {}
	for r in materiales_mejora:
		materiales_serializados[str(int(r))] = int(materiales_mejora[r].get("cantidad", 0))

	var payload: Dictionary = {
		"inventario": items_inv_serializados,
		"equipamiento": equip_serializado,
		"materiales": materiales_serializados,
		"monedas_atp": monedas_atp
	}

	var json_str = JSON.stringify(payload, "\t")
	var archivo = FileAccess.open(RUTA_GUARDADO_INVENTARIO, FileAccess.WRITE)
	if archivo != null:
		archivo.store_string(json_str)
		archivo.close()


func cargar_inventario_desde_disco() -> bool:
	if not FileAccess.file_exists(RUTA_GUARDADO_INVENTARIO):
		return false

	var archivo = FileAccess.open(RUTA_GUARDADO_INVENTARIO, FileAccess.READ)
	if archivo == null:
		return false
	var json_str = archivo.get_as_text()
	archivo.close()

	var json = JSON.new()
	if json.parse(json_str) == OK and json.data is Dictionary:
		var datos: Dictionary = json.data as Dictionary
		if datos.has("inventario") and datos["inventario"] is Array:
			lista_items_inventario.clear()
			for it_dict in datos["inventario"]:
				var it = _deserializar_item(it_dict)
				if it != null:
					lista_items_inventario.append(it)

		if datos.has("equipamiento") and datos["equipamiento"] is Dictionary:
			for hid in datos["equipamiento"]:
				var slots_guardados: Array = datos["equipamiento"][hid]
				var nuevos_slots: Array = [null, null, null]
				for idx in range(min(3, slots_guardados.size())):
					var d = slots_guardados[idx]
					if d is Dictionary and not d.is_empty():
						nuevos_slots[idx] = _deserializar_item(d)
				equipamiento_heroes[hid] = nuevos_slots

		if datos.has("materiales") and datos["materiales"] is Dictionary:
			for k_str in datos["materiales"]:
				var r_int = int(k_str) as Item.Rareza
				if materiales_mejora.has(r_int):
					materiales_mejora[r_int]["cantidad"] = int(datos["materiales"][k_str])

		if datos.has("monedas_atp"):
			monedas_atp = int(datos["monedas_atp"])
			monedas_atp_actualizadas.emit(monedas_atp)

		inventario_actualizado.emit()
		materiales_actualizados.emit()
		print("[GlobalInventory] Inventario y equipamiento restaurados desde disco.")
		return true

	return false
