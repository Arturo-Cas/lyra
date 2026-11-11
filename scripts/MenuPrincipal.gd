# MenuPrincipal.gd
# Este script controla la lógica interactiva del Menú Principal del juego.
# Hereda de Control porque la raíz de la interfaz de usuario siempre utiliza nodos de la familia Control.
extends Control

# --- CONSTANTES DE RUTAS A ESCENAS ---
# Qué hace: Define las rutas fijas hacia las pantallas a las que podemos navegar desde aquí.
# Para qué sirve: Evita escribir cadenas de texto repetidas ("hardcoded") en varias partes del código,
# facilitando el mantenimiento si una escena cambia de nombre o ubicación.
# Cómo funciona: Se declaran como 'const' (constantes), lo que garantiza que sus valores no cambiarán durante la ejecución.
const RUTA_SELECCION_HEROES: String = "res://escenas/VentanaHeroes.tscn"
const RUTA_EQUIPAMIENTO: String = "res://escenas/Equipamiento.tscn"
const RUTA_NIVEL_BATALLA: String = "res://escenas/NivelBatalla.tscn"


# --- REFERENCIAS A NODOS HIJOS MEDIANTE @onready ---
# Qué hace: Obtiene y almacena en variables las referencias a los botones de la interfaz.
# Para qué sirve: Permite interactuar con los nodos del árbol (por ejemplo, conectar señales o cambiar textos)
# una vez que la escena esté completamente instanciada y lista en memoria.
# Cómo funciona: La palabra clave '@onready' retrasa la inicialización de la variable hasta que el nodo
# y todos sus descendientes hayan ejecutado su ciclo de vida '_ready()'. La notación '%' utiliza
# 'Unique Scene Names' (Nombres Únicos de Escena) o rutas directas relativas.
@onready var boton_iniciar_mision: Button = $ContenedorMargen/ContenedorVertical/ContenedorBotones/BotonIniciarMision
@onready var boton_seleccion_heroes: Button = $ContenedorMargen/ContenedorVertical/ContenedorBotones/BotonSeleccionHeroes
@onready var boton_equipamiento: Button = $ContenedorMargen/ContenedorVertical/ContenedorBotones/BotonEquipamiento
@onready var boton_salir: Button = $ContenedorMargen/ContenedorVertical/ContenedorBotones/BotonSalir
@onready var etiqueta_escuadron: Label = $ContenedorMargen/ContenedorVertical/EtiquetaEscuadronInfo


# --- MÉTODOS DE CICLO DE VIDA ---

# Función ejecutada automáticamente por Godot cuando el nodo raíz entra al árbol de la escena activa.
# Qué hace: Conecta los eventos de pulsación de los botones a sus respectivas funciones y actualiza la UI.
# Para qué sirve: Inicializar la pantalla del menú con datos en tiempo real del GestorGlobal.
# Cómo funciona: El método 'connect()' vincula la señal nativa 'pressed' (emitida al hacer clic)
# con un 'Callable' (función receptora en este script).
func _ready() -> void:
	# Conexión limpia de señales mediante código en lugar de la interfaz gráfica.
	boton_iniciar_mision.pressed.connect(_al_pulsar_iniciar_mision)
	boton_seleccion_heroes.pressed.connect(_al_pulsar_seleccion_heroes)
	boton_equipamiento.pressed.connect(_al_pulsar_equipamiento)
	boton_salir.pressed.connect(_al_pulsar_salir)
	
	# Actualizamos la etiqueta que muestra al jugador los héroes seleccionados actualmente en el Singleton.
	_actualizar_informacion_escuadron()


# --- FUNCIONES DE ACTUALIZACIÓN DE INTERFAZ ---

# Función privada para refrescar el texto informativo del escuadrón.
# Qué hace: Consulta al Singleton GestorGlobal los héroes activos y formatea una cadena de texto.
# Para qué sirve: Brindar retroalimentación visual inmediata al jugador de a quiénes lleva a la misión.
# Cómo funciona: Llama a 'GestorGlobal.obtener_datos_escuadron()', recorre el array resultante mediante
# un bucle 'for' y extrae el atributo 'nombre' de cada diccionario.
func _actualizar_informacion_escuadron() -> void:
	var heroes_activos: Array[Dictionary] = GestorGlobal.obtener_datos_escuadron()
	var nombres_heroes: Array[String] = []
	
	for datos_heroe in heroes_activos:
		# Extraemos el nombre y lo agregamos a nuestra lista temporal.
		nombres_heroes.append(datos_heroe.get("nombre", "Héroe"))
	
	# Si la lista tiene elementos, los unimos separados por comas; de lo contrario, advertimos.
	if nombres_heroes.size() > 0:
		etiqueta_escuadron.text = "Escuadrón activo: " + ", ".join(nombres_heroes)
	else:
		etiqueta_escuadron.text = "Escuadrón activo: Ninguno seleccionado (Requiere 3)"


# --- MÉTODOS RECEPTOR DE SEÑALES (CALLBACKS) ---

# Callback activado al presionar 'Iniciar Misión'.
# Qué hace: Valida si hay un escuadrón listo de 3 héroes y solicita la transición a la escena de batalla.
# Para qué sirve: Comenzar la partida cumpliendo la regla de negocio de diseño.
# Cómo funciona: Comprueba con un 'if' la cantidad de héroes en 'GestorGlobal.escuadron_seleccionado'.
# Si es correcto, usa '_cambiar_escena()' para invocar 'get_tree().change_scene_to_file()'.
func _al_pulsar_iniciar_mision() -> void:
	if GestorGlobal.escuadron_seleccionado.size() == 3:
		print("[MenuPrincipal] Escuadrón validado. Reiniciando estado volátil de partida e iniciando batalla...")
		if GestorGlobal.has_method("reiniciar_estado_partida"):
			GestorGlobal.reiniciar_estado_partida()
		_cambiar_escena(RUTA_NIVEL_BATALLA)
	else:
		push_warning("[MenuPrincipal] No se puede iniciar: Se requieren exactamente 3 héroes seleccionados.")


# Callback activado al presionar 'Héroes'.
# Qué hace: Cambia la escena activa hacia la pantalla interactiva de HÉROES (niveles, habilidades, escuadrón).
# Para qué sirve: Permitir al jugador gestionar habilidades, niveles y escuadrón.
# Cómo funciona: Delega el cambio de escena a la función auxiliar.
func _al_pulsar_seleccion_heroes() -> void:
	print("[MenuPrincipal] Navegando a la ventana de Héroes...")
	_cambiar_escena(RUTA_SELECCION_HEROES)


# Callback activado al presionar 'Equipamiento'.
# Qué hace: Cambia la escena activa hacia la pantalla del inventario y artefactos.
# Para qué sirve: Acceso a la preparación de artefactos biológicos antes de entrar a combate.
# Cómo funciona: Delega el cambio de escena a la función auxiliar.
func _al_pulsar_equipamiento() -> void:
	print("[MenuPrincipal] Navegando a la ventana de Equipamiento...")
	_cambiar_escena(RUTA_EQUIPAMIENTO)


# Callback activado al presionar 'Salir'.
# Qué hace: Cierra limpiamente la aplicación del juego.
# Para qué sirve: Darle al jugador el control para salir cuando lo desee.
# Cómo funciona: 'get_tree().quit()' notifica al motor que debe finalizar el bucle principal y liberar recursos.
func _al_pulsar_salir() -> void:
	print("[MenuPrincipal] Cerrando el juego...")
	get_tree().quit()


# --- FUNCIÓN AUXILIAR DE NAVEGACIÓN ---

# Función centralizada para gestionar la transición entre escenas.
# Qué hace: Verifica si el archivo de la escena existe físicamente antes de intentar cambiar a él.
# Para qué sirve: Previene caídas o errores fatales si una escena futura aún no ha sido creada.
# Cómo funciona: 'ResourceLoader.exists()' retorna un booleano (true/false). Si existe, ejecuta
# el método del árbol de escena 'get_tree().change_scene_to_file(ruta)', el cual descarga la escena actual
# y monta la nueva en memoria.
func _cambiar_escena(ruta_archivo: String) -> void:
	if ResourceLoader.exists(ruta_archivo):
		var resultado: Error = get_tree().change_scene_to_file(ruta_archivo)
		if resultado != OK:
			push_error("[MenuPrincipal] Error al intentar cargar la escena: %s" % ruta_archivo)
	else:
		push_warning("[MenuPrincipal] La escena '%s' aún no existe en el proyecto. Se implementará en una fase posterior." % ruta_archivo)

