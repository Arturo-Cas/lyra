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


# --- DATOS PERSISTENTES DEL JUGADOR ---

# Catálogo completo de héroes disponibles en el juego.
# Para qué sirve: Almacena los atributos base y datos de cada personaje celular desbloqueable.
# Cómo funciona: Es un Diccionario (Dictionary) donde cada clave es el ID único del héroe y su valor
# contiene un diccionario anidado con sus estadísticas base y rol celular.
var catalogo_heroes: Dictionary = {
	"lyra": {
		"id": "lyra",
		"nombre": "Lyra",
		"rol": "Vigilante Linfocito",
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
		"rol": "Tanque Defensor",
		"vida_maxima": 180,
		"ataque": 12,
		"defensa": 12,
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
		"rol": "Soporte y Táctico",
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


# --- MÉTODOS DE CICLO DE VIDA ---

# Función que se ejecuta automáticamente cuando el nodo entra al árbol de la escena por primera vez.
# Qué hace: Valida la configuración y muestra un mensaje de confirmación en la consola.
# Para qué sirve: Asegurar que el Singleton está activo al iniciar el juego.
# Cómo funciona: Godot invoca `_ready()` en todos los Autoloads antes de cargar la escena principal.
func _ready() -> void:
	print("[GestorGlobal] Singleton inicializado con éxito.")
	print("[GestorGlobal] Escuadrón activo predeterminado: ", escuadron_seleccionado)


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
	var escena_raiz: Node = get_tree().current_scene
	if escena_raiz == null:
		return

	# Buscar contenedor adecuado en la escena (Entidades o raíz)
	var contenedor: Node = escena_raiz.get_node_or_null("Entidades")
	if contenedor == null:
		contenedor = escena_raiz

	var efecto_script = load("res://scripts/Efectos/EfectoImpacto.gd")
	if efecto_script != null and efecto_script.has_method("crear_impacto"):
		efecto_script.crear_impacto(contenedor, pos_global, color_particulas, cantidad)


