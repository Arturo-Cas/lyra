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
	},
	Item.Rareza.RELIQUIA: {
		"nombre": "Esencia Carmesí",
		"cantidad": 0,
		"color": Color(1.0, 0.22, 0.58, 1.0),
		"descripcion": "Esencia bioluminiscente extraída de Nihil para potenciar reliquias de héroe."
	}
}

# --- LISTA DE OBJETOS EN EL INVENTARIO DISPONIBLE ---
# Qué hace: Almacena todos los artefactos no equipados en posesión del jugador.
# Para qué sirve: Permitir al usuario explorar sus objetos y asignarlos a las ranuras de sus héroes.
# Cómo funciona: Un arreglo tipado de instancias de Item con capacidad máxima definida por CAPACIDAD_MAXIMA_INVENTARIO.
const CAPACIDAD_MAXIMA_INVENTARIO: int = 120
var lista_items_inventario: Array[Item] = []

## Consulta si el inventario de artefactos ya ha alcanzado su capacidad máxima
func esta_inventario_lleno() -> bool:
	return lista_items_inventario.size() >= CAPACIDAD_MAXIMA_INVENTARIO

## Devuelve el espacio restante disponible en el inventario
func obtener_espacio_disponible_inventario() -> int:
	return max(0, CAPACIDAD_MAXIMA_INVENTARIO - lista_items_inventario.size())

## Registro de IDs de artefactos descubiertos/desbloqueados en el códice celular.
var items_descubiertos: Dictionary = {}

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
	cargar_inventario_desde_disco()
	print("[GlobalInventory] Gestor de inventario y equipamiento inicializado.")


# Función privada para poblar el inventario con el catálogo completo de 22 artefactos para pruebas.
func _inicializar_items_iniciales_prueba() -> void:
	lista_items_inventario.clear()
	items_descubiertos.clear()
	for h in equipamiento_heroes:
		equipamiento_heroes[h] = [null, null, null]

	# Instanciar todos los ítems del catálogo maestro oficial
	var catalogo: Array[Dictionary] = FabricaDeDrops.obtener_catalogo_maestro()
	var item_lente: Item = null
	var item_mielina: Item = null

	for d in catalogo:
		var item: Item = FabricaDeDrops.instanciar_item_desde_datos(d, 1)
		lista_items_inventario.append(item)
		items_descubiertos[item.id] = true
		if item.id == "lente_bio_optica":
			item_lente = item
		elif item.id == "capsula_mielina":
			item_mielina = item

	# Auto-equipar artefactos de prueba correspondientes a sus roles:
	if item_lente != null:
		equipar_item("lyra", 0, item_lente) # Lente en Lyra (Rango)
	if item_mielina != null:
		equipar_item("macrofago", 0, item_mielina) # Mielina en Phagos (Tanque)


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
# Comprueba si el héroe ya tiene equipado un objeto del mismo tipo en otra ranura.
# Permite reemplazar una copia por otra en la misma ranura indicando 'ignorar_ranura'.
func heroe_tiene_item_equipado(id_heroe: String, item_ref: Item, ignorar_ranura: int = -1) -> bool:
	if item_ref == null:
		return false
	var slots: Array = obtener_slots_heroe(id_heroe)
	for i in range(slots.size()):
		if i == ignorar_ranura:
			continue
		if slots[i] != null and son_items_identicos(slots[i], item_ref):
			return true
	return false


func equipar_item(id_heroe: String, indice_ranura: int, item_a_equipar: Item) -> bool:
	if indice_ranura < 0 or indice_ranura > 2:
		push_error("[GlobalInventory] Índice de ranura inválido (debe ser 0, 1 o 2).")
		return false
	if item_a_equipar == null:
		return false

	var slots: Array = obtener_slots_heroe(id_heroe)

	# Evita equipar más de una copia del mismo objeto en distintas ranuras del mismo héroe:
	if heroe_tiene_item_equipado(id_heroe, item_a_equipar, indice_ranura):
		push_warning("[GlobalInventory] El héroe '%s' ya tiene equipado '%s' en otra ranura." % [id_heroe, item_a_equipar.nombre])
		return false

	# Validamos restricciones de héroe exclusivo y rol celular:
	var roles_heroe: Array = obtener_roles_de_heroe(id_heroe)
	if not item_a_equipar.es_compatible_con_heroe(id_heroe, roles_heroe):
		push_warning("[GlobalInventory] El héroe '%s' no cumple las restricciones para equipar '%s'." % [id_heroe, item_a_equipar.nombre])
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
# Qué hace: Inserta la instancia del Item en la lista general de objetos no equipados si hay espacio disponible (máx. 60).
# Para qué sirve: Registrar drops directos de artefactos obtenidos en batalla para que aparezcan en la pantalla de Equipamiento.
# Cómo funciona: Valida que el objeto sea una instancia válida de Item y que no se supere CAPACIDAD_MAXIMA_INVENTARIO.
func agregar_artefacto(nuevo_item: Item) -> bool:
	if nuevo_item == null:
		push_error("[GlobalInventory] Intento de agregar un artefacto nulo al inventario.")
		return false

	if esta_inventario_lleno():
		push_warning("[GlobalInventory] Inventario lleno (%d/%d). No se puede añadir '%s'." % [
			lista_items_inventario.size(),
			CAPACIDAD_MAXIMA_INVENTARIO,
			nuevo_item.nombre
		])
		return false

	lista_items_inventario.append(nuevo_item)
	items_descubiertos[nuevo_item.id] = true
	inventario_actualizado.emit()
	guardar_inventario_en_disco()
	print("[GlobalInventory] ¡Nuevo artefacto almacenado en inventario! (%d/%d): %s (%s, Nivel %d)" % [
		lista_items_inventario.size(),
		CAPACIDAD_MAXIMA_INVENTARIO,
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


## Comprueba si un artefacto ha sido descubierto/desbloqueado por el jugador
func esta_item_descubierto(item_id: String) -> bool:
	if items_descubiertos.has(item_id):
		return bool(items_descubiertos[item_id])
	# Búsqueda alternativa en inventario activo o equipamiento
	for it in lista_items_inventario:
		if it != null and it.id == item_id:
			items_descubiertos[item_id] = true
			return true
	for hid in equipamiento_heroes:
		for it in equipamiento_heroes[hid]:
			if it != null and it.id == item_id:
				items_descubiertos[item_id] = true
				return true
	return false


## Marca un artefacto como descubierto
func registrar_item_descubierto(item_id: String) -> void:
	if not item_id.is_empty():
		items_descubiertos[item_id] = true
		guardar_inventario_en_disco()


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
			# Escala progresiva: Nv1->2 (2 copias), Nv2->3 (3 copias), Nv3->4 (4 copias), ..., Nv9->10 (10 copias)
			return item.nivel + 1
		Item.Rareza.RELIQUIA:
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
			multiplicador_rareza = 60
		Item.Rareza.RARO:
			multiplicador_rareza = 150
		Item.Rareza.EPICO:
			multiplicador_rareza = 300
		Item.Rareza.LEGENDARIO:
			multiplicador_rareza = 600
		Item.Rareza.RELIQUIA:
			multiplicador_rareza = 900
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


# --- SISTEMA DE VENTA DE COPIAS / ARTEFACTOS POR CHISPAS DE ATP ---

# Calcula el precio de venta en Chispas de ATP de un artefacto según su rareza y nivel
func calcular_precio_venta(item: Item) -> int:
	if item == null:
		return 0
	var precio_base: int = 20
	match item.rareza:
		Item.Rareza.COMUN:
			precio_base = 20
		Item.Rareza.RARO:
			precio_base = 50
		Item.Rareza.EPICO:
			precio_base = 120
		Item.Rareza.LEGENDARIO:
			precio_base = 250
		Item.Rareza.RELIQUIA:
			precio_base = 500
	# Si el objeto fue mejorado, otorga un 50% de valor extra por cada nivel superior al 1
	var multiplicador_nivel: float = 1.0 + (item.nivel - 1) * 0.5
	return int(round(precio_base * multiplicador_nivel))


# Vende una instancia de artefacto del inventario otorgando monedas ATP
func vender_item(item: Item) -> bool:
	if item == null:
		return false
	# No se puede vender si está equipado en algún héroe
	if not (item in lista_items_inventario):
		push_warning("[GlobalInventory] No se puede vender un artefacto que está equipado.")
		return false

	var ganancia_atp: int = calcular_precio_venta(item)
	lista_items_inventario.erase(item)
	monedas_atp += ganancia_atp
	monedas_atp_actualizadas.emit(monedas_atp)
	inventario_actualizado.emit()
	guardar_inventario_en_disco()
	print("[GlobalInventory] Vendido '%s' (Rareza: %s, Nv. %d) por +%d ATP. Total ATP: %d." % [
		item.nombre, item.obtener_texto_rareza(), item.nivel, ganancia_atp, monedas_atp
	])
	return true


# Qué hace: Vende múltiples artefactos del inventario en un solo lote otorgando la suma de monedas ATP.
# Para qué sirve: Permitir vender varios objetos seleccionados de golpe sin escrituras repetidas a disco.
# Cómo funciona: Filtra los ítems válidos en lista_items_inventario, suma su precio de venta, los elimina y guarda una sola vez.
func vender_items_lote(items: Array) -> int:
	var ganancia_total: int = 0
	var vendidos: int = 0
	for item in items:
		if item is Item and item in lista_items_inventario:
			ganancia_total += calcular_precio_venta(item)
			lista_items_inventario.erase(item)
			vendidos += 1
	if vendidos <= 0:
		return 0
	monedas_atp += ganancia_total
	monedas_atp_actualizadas.emit(monedas_atp)
	inventario_actualizado.emit()
	guardar_inventario_en_disco()
	print("[GlobalInventory] Vendidos %d objetos en lote por +%d ATP. Total ATP: %d." % [
		vendidos, ganancia_total, monedas_atp
	])
	return vendidos


# Qué hace: Borra todos los ítems, equipamiento, materiales y monedas ATP en memoria y disco.
# Para qué sirve: Permitir reiniciar el inventario desde cero desde la pantalla de Opciones.
# Cómo funciona: Limpia lista_items_inventario y equipamiento_heroes, pone monedas y materiales en 0 y guarda.
func borrar_todo_el_inventario() -> void:
	monedas_atp = 0
	for r in materiales_mejora.keys():
		if materiales_mejora[r] is Dictionary:
			materiales_mejora[r]["cantidad"] = 0
	lista_items_inventario.clear()
	for id_h in equipamiento_heroes.keys():
		equipamiento_heroes[id_h] = [null, null, null]
	artefactos_soltados_partida = 0
	lotes_materiales_soltados_partida = 0
	guardar_inventario_en_disco()
	monedas_atp_actualizadas.emit(monedas_atp)
	materiales_actualizados.emit()
	inventario_actualizado.emit()
	print("[GlobalInventory] Todo el inventario, equipamiento y monedas ATP fueron borrados.")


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
		"rango_extra": 0.0,
		"regeneracion_vida": 0.0,
		"escudo_inicial": 0.0,
		"prob_critico": 0.0,
		"velocidad_movimiento": 0.0,
		"penetracion_defensa": 0.0,
		"cadencia_rango": 0.0,
		"aura_curacion": 0.0,
		"prob_veneno": 0.0,
		"espina_onda": 0.0,
		"impacto_balistico": 0.0,
		"brote_critico": 0.0,
		"dano_critico": 0.0,
		"domo_anti_muerte": 0.0,
		"rayo_plasma": 0.0,
		"burbuja_salvavidas": 0.0,
		"prob_invisibilidad_matar": 0.0,
		"defensa_extra": 0.0,
		"dano_por_vida_max": 0.0,
		"regen_pulso_por_defensa": 0.0,
		"escudo_duracion_cd_vel": 0.0,
		"sifon_estados_al_matar": 0.0,
		"reducir_cd_hab1_con_hab2": 0.0,
		"overdrive_con_escudo": 0.0
	}

	var slots: Array = obtener_slots_heroe(id_heroe)
	for obj in slots:
		if obj != null and obj is Item:
			var item: Item = obj as Item
			_aplicar_efecto_a_bonos(item.tipo_efecto, item.obtener_valor_actual(), bonos)
			if item.tipo_efecto_secundario != Item.TipoEfecto.NINGUNO and item.valor_base_secundario > 0.0:
				_aplicar_efecto_a_bonos(item.tipo_efecto_secundario, item.obtener_valor_secundario_actual(), bonos)

	return bonos


func _aplicar_efecto_a_bonos(tipo: Item.TipoEfecto, val: float, bonos: Dictionary) -> void:
	match tipo:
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
		Item.TipoEfecto.REGENERACION_VIDA:
			bonos["regeneracion_vida"] += val
		Item.TipoEfecto.ESCUDO_INICIO_SALA:
			bonos["escudo_inicial"] += val
		Item.TipoEfecto.PROB_CRITICO:
			bonos["prob_critico"] += val
		Item.TipoEfecto.VELOCIDAD_MOVIMIENTO:
			bonos["velocidad_movimiento"] += val
		Item.TipoEfecto.PENETRACION_DEFENSA:
			bonos["penetracion_defensa"] += val
		Item.TipoEfecto.CADENCIA_TIRO_RANGO:
			bonos["cadencia_rango"] += val
		Item.TipoEfecto.AURA_CURACION_PERIODICA:
			bonos["aura_curacion"] += val
		Item.TipoEfecto.VENENO_AL_GOLPEAR:
			bonos["prob_veneno"] += val
		Item.TipoEfecto.ESPINA_CONTRAGOLPE:
			bonos["espina_onda"] += val
		Item.TipoEfecto.CADENCIA_Y_DANO_RANGO:
			bonos["impacto_balistico"] += val
		Item.TipoEfecto.CAMPO_REGENERATIVO_CRITICO:
			bonos["brote_critico"] += val
		Item.TipoEfecto.DANOS_CRITICOS_AUMENTADOS:
			bonos["dano_critico"] += val
		Item.TipoEfecto.INVULNERABILIDAD_TEMPORAL:
			bonos["domo_anti_muerte"] += val
		Item.TipoEfecto.RAYO_CONDUCTOR_PLASMA:
			bonos["rayo_plasma"] += val
		Item.TipoEfecto.BURBUJA_SALVAVIDAS:
			bonos["burbuja_salvavidas"] += val
		Item.TipoEfecto.INVISIBILIDAD_AL_MATAR:
			bonos["prob_invisibilidad_matar"] += val
		Item.TipoEfecto.DEFENSA_EXTRA:
			bonos["defensa_extra"] += val
		Item.TipoEfecto.DANO_POR_VIDA_MAX:
			bonos["dano_por_vida_max"] += val
		Item.TipoEfecto.REGEN_Y_PULSO_POR_DEFENSA:
			bonos["regen_pulso_por_defensa"] += val
		Item.TipoEfecto.ESCUDO_DURACION_Y_CD_VEL:
			bonos["escudo_duracion_cd_vel"] += val
		Item.TipoEfecto.SIFON_ESTADOS_AL_MATAR:
			bonos["sifon_estados_al_matar"] += val
		Item.TipoEfecto.REDUCIR_CD_HAB1_CON_HAB2:
			bonos["reducir_cd_hab1_con_hab2"] += val
		Item.TipoEfecto.OVERDRIVE_CON_ESCUDO:
			bonos["overdrive_con_escudo"] += val


# ==============================================================================
# PERSISTENCIA EN DISCO DE INVENTARIO Y EQUIPAMIENTO
# ==============================================================================
const RUTA_GUARDADO_INVENTARIO: String = "user://inventario_equipamiento_celular.json"

func obtener_ruta_inventario_sesion(slot: int = -1) -> String:
	var s: int = slot
	if s < 1:
		var gg := get_node_or_null("/root/GestorGlobal")
		s = int(gg.sesion_activa) if gg != null and "sesion_activa" in gg else 1
	s = clampi(s, 1, 3)
	return "user://inventario_equipamiento_celular_slot_%d.json" % s


func _migrar_inventario_legado_a_slot_1() -> void:
	var ruta_slot_1: String = obtener_ruta_inventario_sesion(1)
	if not FileAccess.file_exists(ruta_slot_1) and FileAccess.file_exists(RUTA_GUARDADO_INVENTARIO):
		var orig := FileAccess.open(RUTA_GUARDADO_INVENTARIO, FileAccess.READ)
		var dest := FileAccess.open(ruta_slot_1, FileAccess.WRITE)
		if orig != null and dest != null:
			dest.store_string(orig.get_as_text())
			dest.flush()
			orig.close()
			dest.close()


func reiniciar_inventario_en_memoria() -> void:
	lista_items_inventario.clear()
	items_descubiertos.clear()
	for hid in equipamiento_heroes:
		equipamiento_heroes[hid] = [null, null, null]
	materiales_mejora[Item.Rareza.COMUN]["cantidad"] = 15
	materiales_mejora[Item.Rareza.RARO]["cantidad"] = 8
	materiales_mejora[Item.Rareza.EPICO]["cantidad"] = 3
	materiales_mejora[Item.Rareza.LEGENDARIO]["cantidad"] = 1
	if materiales_mejora.has(Item.Rareza.RELIQUIA):
		materiales_mejora[Item.Rareza.RELIQUIA]["cantidad"] = 0
	monedas_atp = 150
	monedas_atp_actualizadas.emit(monedas_atp)
	inventario_actualizado.emit()
	materiales_actualizados.emit()


func obtener_ids_items_poseidos() -> Array[String]:
	var ids: Array[String] = []
	for it in lista_items_inventario:
		if it != null and not (it.id in ids):
			ids.append(it.id)
	for hid in equipamiento_heroes:
		var arr: Array = equipamiento_heroes[hid]
		for it in arr:
			if it != null and not (it.id in ids):
				ids.append(it.id)
	return ids


func cargar_inventario_para_sesion(slot: int) -> bool:
	_migrar_inventario_legado_a_slot_1()
	reiniciar_inventario_en_memoria()
	return cargar_inventario_desde_disco(slot)


func borrar_inventario_sesion(slot: int) -> void:
	var ruta: String = obtener_ruta_inventario_sesion(slot)
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))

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
		"heroe_exclusivo": item.heroe_exclusivo,
		"tipo_efecto": int(item.tipo_efecto),
		"valor_base_efecto": item.valor_base_efecto,
		"incremento_por_nivel": item.incremento_por_nivel,
		"tipo_efecto_secundario": int(item.tipo_efecto_secundario),
		"valor_base_secundario": item.valor_base_secundario,
		"incremento_secundario_por_nivel": item.incremento_secundario_por_nivel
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
	item.heroe_exclusivo = str(d.get("heroe_exclusivo", ""))
	if item.heroe_exclusivo == "":
		for ref_d in FabricaDeDrops.obtener_catalogo_maestro():
			if str(ref_d.get("id", "")) == item.id and ref_d.has("heroe_exclusivo"):
				item.heroe_exclusivo = str(ref_d.get("heroe_exclusivo", ""))
				break
	item.tipo_efecto = d.get("tipo_efecto", 0) as Item.TipoEfecto
	item.valor_base_efecto = float(d.get("valor_base_efecto", 10.0))
	item.incremento_por_nivel = float(d.get("incremento_por_nivel", 2.0))
	if item.valor_base_efecto >= 99.9 and item.incremento_por_nivel == 0.0:
		for ref_d in FabricaDeDrops.obtener_catalogo_maestro():
			if str(ref_d.get("id", "")) == item.id:
				item.valor_base_efecto = float(ref_d.get("base", item.valor_base_efecto))
				item.incremento_por_nivel = float(ref_d.get("inc", item.incremento_por_nivel))
				break
	item.tipo_efecto_secundario = d.get("tipo_efecto_secundario", 0) as Item.TipoEfecto
	item.valor_base_secundario = float(d.get("valor_base_secundario", 0.0))
	item.incremento_secundario_por_nivel = float(d.get("incremento_secundario_por_nivel", 0.0))
	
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
		"monedas_atp": monedas_atp,
		"items_descubiertos": items_descubiertos
	}

	var json_str = JSON.stringify(payload, "\t")
	var archivo = FileAccess.open(obtener_ruta_inventario_sesion(), FileAccess.WRITE)
	if archivo != null:
		archivo.store_string(json_str)
		archivo.close()


func cargar_inventario_desde_disco(slot: int = -1) -> bool:
	_migrar_inventario_legado_a_slot_1()
	var ruta_inv: String = obtener_ruta_inventario_sesion(slot)
	if not FileAccess.file_exists(ruta_inv):
		return false

	var archivo = FileAccess.open(ruta_inv, FileAccess.READ)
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

		if datos.has("items_descubiertos") and datos["items_descubiertos"] is Dictionary:
			items_descubiertos = datos["items_descubiertos"]
		else:
			items_descubiertos = {}
			for it in lista_items_inventario:
				if it != null:
					items_descubiertos[it.id] = true
			for hid in equipamiento_heroes:
				for it in equipamiento_heroes[hid]:
					if it != null:
						items_descubiertos[it.id] = true

		inventario_actualizado.emit()
		materiales_actualizados.emit()
		print("[GlobalInventory] Inventario y equipamiento restaurados desde disco.")
		return true

	return false
