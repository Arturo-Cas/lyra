# Item.gd
# Este script define el recurso base para los objetos y artefactos equipables en el juego.
# Hereda de Resource, lo que permite que cada objeto sea serializado, guardado en disco
# como un archivo .tres o instanciado dinámicamente en memoria con datos personalizables.
class_name Item
extends Resource

# --- ENUMERACIONES DEL SISTEMA DE OBJETOS ---
# Qué hace: Define conjuntos de constantes con nombre para categorizar objetos por rareza, tipo de efecto pasivo y roles celulares.
# Para qué sirve: Prevenir errores tipográficos, garantizar consistencia de datos y facilitar la lectura en el Inspector de Godot.
# Cómo funciona: Un enum asigna automáticamente un número entero secuencial (0, 1, 2...) a cada identificador.

## Rareza del objeto. Determina su calidad general, multiplicador de estadísticas y color representativo en la interfaz.
enum Rareza {
	COMUN,      # Nivel estándar de artefacto celular (Gris / Blanco)
	RARO,       # Artefacto purificado de calidad superior (Azul / Cian)
	EPICO,      # Estructura molecular avanzada (Violeta / Púrpura)
	LEGENDARIO  # Reliquia genética perfecta de máxima potencia (Dorado / Naranja)
}

## Efectos pasivos que un objeto puede otorgar al héroe celular que lo equipe.
enum TipoEfecto {
	NINGUNO,               # Sin efecto pasivo
	VIDA_MAXIMA,           # Incrementa la salud base máxima del héroe
	MITIGACION,            # Reduce el daño entrante porcentualmente o en valor plano (defensa extra)
	ROBO_DE_VIDA,          # Restaura una fracción del daño asestado al golpear al patógeno
	VELOCIDAD_ATAQUE,      # Disminuye el tiempo de enfriamiento entre ataques sucesivos
	REFLEJO_DANO,          # Devuelve un porcentaje del daño recibido directamente al atacante
	ALCANCE_EXTRA          # Aumenta el rango de ataque efectivo (cuerpo a cuerpo y distancia)
}

# --- ALIAS EN INGLÉS PARA COMPATIBILIDAD DIDÁCTICA ---
# Permite acceder a las mismas constantes usando la nomenclatura EffectType y nombres en inglés.
const EffectType = {
	"NONE": TipoEfecto.NINGUNO,
	"HEALTH_BOOST": TipoEfecto.VIDA_MAXIMA,
	"DAMAGE_REDUCTION": TipoEfecto.MITIGACION,
	"LIFE_STEAL": TipoEfecto.ROBO_DE_VIDA,
	"ATTACK_SPEED": TipoEfecto.VELOCIDAD_ATAQUE,
	"DAMAGE_REFLECT": TipoEfecto.REFLEJO_DANO,
	"EXTRA_RANGE": TipoEfecto.ALCANCE_EXTRA
}

## Roles y especialidades celulares compatibles con el sistema de equipamiento y héroes.
enum RolCelular {
	TODOS,     # Compatible con cualquier héroe sin importar su rol
	TANQUE,    # Unidades de alta resistencia y absorción de daño (ej. Phagos)
	SANADOR,   # Unidades de soporte biológico y curación (ej. Aura)
	ASESINO,   # Unidades de alta letalidad y movilidad en corto alcance
	TIRADOR,   # Especialistas en hostigamiento balístico a distancia
	MAGO       # Especialistas en alteraciones moleculares y daño bio-químico
}


# --- PROPIEDADES BASE DEL OBJETO EXPORTADAS ---
# Qué hace: Expone las características del artefacto en el Inspector para que puedan editarse visualmente.
# Para qué sirve: Permitir la creación de múltiples recursos .tres o configuración en tiempo de ejecución.
# Cómo funciona: Usamos anotaciones @export y @export_range para restringir valores dentro de límites válidos.

@export_group("Identificación y Visual")
## Identificador único del objeto en formato de texto (ej. "escudo_quitina", "membrana_ferrea").
@export var id: String = "item_base"

## Nombre para mostrar en pantalla dentro de los menús y la interfaz.
@export var nombre: String = "Artefacto Celular"

## Descripción didáctica de su origen biológico y propiedades.
@export_multiline var descripcion: String = "Un componente bio-molecular que mejora las capacidades celulares."

## Icono o textura representativa para la interfaz de inventario.
@export var icono: Texture2D = null

@export_group("Calidad y Nivel")
## Rareza del objeto según el enum Rareza (Común, Raro, Épico, Legendario).
@export var rareza: Rareza = Rareza.COMUN

## Nivel actual del objeto. Rango estricto de nivel 1 a 10 según lo estipulado en la Tarea 2 de la Fase 10.
@export_range(1, 10) var nivel: int = 1

@export_group("Restricciones de Rol")
## Lista de roles que pueden equipar este objeto. Si incluye RolCelular.TODOS o está vacío, cualquier héroe puede usarlo.
@export var roles_permitidos: Array = [RolCelular.TODOS]

@export_group("Efecto Pasivo y Estadísticas")
## Tipo de beneficio pasivo que confiere el objeto al portador.
@export var tipo_efecto: TipoEfecto = TipoEfecto.NINGUNO

## Valor base del efecto al nivel 1 (por ejemplo: +20 de vida, +15% de velocidad de ataque, etc.).
@export var valor_base_efecto: float = 10.0

## Incremento del valor de la estadística por cada nivel que se mejore el objeto (del nivel 1 al 10).
@export var incremento_por_nivel: float = 2.0


# --- MÉTODOS DIDÁCTICOS Y DE CÁLCULO ---

# Función para calcular el valor total del efecto considerando el nivel actual del objeto.
# Qué hace: Aplica una fórmula lineal matemática: 'valor_base + (nivel - 1) * incremento_por_nivel'.
# Para qué sirve: Escalar progresivamente las estadísticas del artefacto al ser mejorado por materiales.
# Cómo funciona: Multiplica el incremento por la cantidad de mejoras obtenidas y lo suma a la base.
func obtener_valor_actual() -> float:
	return valor_base_efecto + float(nivel - 1) * incremento_por_nivel


# Alias para compatibilidad con código que invoque get_total_effect_value().
func get_total_effect_value() -> float:
	return obtener_valor_actual()


# Propiedad virtual / getter para acceder a tipo_efecto mediante effect_type.
var effect_type: int:
	get:
		return tipo_efecto as int
	set(valor):
		tipo_efecto = valor as TipoEfecto


# Función para verificar si un héroe específico puede equipar este objeto según sus roles.
# Qué hace: Compara los roles del héroe con la lista de 'roles_permitidos'.
# Para qué sirve: Cumplir con las restricciones de rol (ej. un escudo exclusivo para Tanques).
# Cómo funciona:
# 1. Si la lista contiene 'RolCelular.TODOS' o está vacía, retorna true de inmediato.
# 2. Si no, itera por cada rol del héroe y verifica si coincide con alguno de los roles permitidos.
func es_compatible_con_rol(roles_del_heroe: Array) -> bool:
	# Si no hay restricciones o acepta a todos, es universal:
	if roles_permitidos.is_empty() or roles_permitidos.has(RolCelular.TODOS):
		return true
	
	# Si el héroe no posee roles definidos pero el objeto exige uno específico:
	if roles_del_heroe.is_empty():
		return false
	
	# Revisamos si al menos uno de los roles del héroe coincide con los roles permitidos:
	for rol in roles_del_heroe:
		if roles_permitidos.has(rol):
			return true
	
	return false


# Función para obtener el color representativo según la rareza del objeto.
# Qué hace: Mapea cada valor del enum Rareza a un objeto Color de Godot.
# Para qué sirve: Tinte visual en bordes de ranuras, texto de nombres o fondos de tarjeta en el menú.
# Cómo funciona: Estructura condicional match (el equivalente en GDScript a un switch).
func obtener_color_rareza() -> Color:
	match rareza:
		Rareza.COMUN:
			return Color(0.8, 0.8, 0.8, 1.0) # Gris plateado
		Rareza.RARO:
			return Color(0.2, 0.6, 1.0, 1.0) # Azul celeste
		Rareza.EPICO:
			return Color(0.7, 0.2, 1.0, 1.0) # Púrpura biológico
		Rareza.LEGENDARIO:
			return Color(1.0, 0.75, 0.1, 1.0) # Dorado ámbar
		_:
			return Color.WHITE


# Función para obtener el nombre textual de la rareza en español.
# Qué hace: Convierte el enum a una cadena legible para el usuario.
# Para qué sirve: Mostrar "Común", "Raro", "Épico" o "Legendario" en la interfaz gráfica.
# Cómo funciona: Evaluación con match.
func obtener_texto_rareza() -> String:
	match rareza:
		Rareza.COMUN:
			return "Común"
		Rareza.RARO:
			return "Raro"
		Rareza.EPICO:
			return "Épico"
		Rareza.LEGENDARIO:
			return "Legendario"
		_:
			return "Desconocido"


# Función para obtener el texto descriptivo de los roles compatibles con este artefacto.
# Qué hace: Traduce los enums en 'roles_permitidos' a etiquetas legibles (ej. "[Universal]", "[Tanque]", "[Asesino / Tirador]").
# Para qué sirve: Brindar retroalimentación visual inmediata al jugador sobre qué clases celulares pueden equipar el objeto.
# Cómo funciona: Itera sobre 'roles_permitidos' o evalúa si está vacío/contiene 'TODOS'.
func obtener_texto_roles_permitidos() -> String:
	if roles_permitidos.is_empty() or roles_permitidos.has(RolCelular.TODOS):
		return "[Universal]"

	var lista_textos: Array[String] = []
	for rol in roles_permitidos:
		match rol:
			RolCelular.TANQUE:
				lista_textos.append("Tanque")
			RolCelular.SANADOR:
				lista_textos.append("Sanador")
			RolCelular.ASESINO:
				lista_textos.append("Asesino")
			RolCelular.TIRADOR:
				lista_textos.append("Tirador")
			RolCelular.MAGO:
				lista_textos.append("Mago")
			RolCelular.TODOS:
				return "[Universal]"

	if lista_textos.is_empty():
		return "[Universal]"

	return "[%s]" % " / ".join(lista_textos)


# Función para obtener la descripción formateada del efecto pasivo.
# Qué hace: Construye un texto comprensible indicando la magnitud del beneficio según el nivel actual.
# Para qué sirve: Retroalimentación didáctica clara al inspeccionar el objeto en el inventario.
# Cómo funciona: Evalúa el tipo de efecto y formatea la cadena con el valor devuelto por obtener_valor_actual().
func obtener_descripcion_efecto() -> String:
	var valor: float = obtener_valor_actual()
	match tipo_efecto:
		TipoEfecto.VIDA_MAXIMA:
			return "+%d Puntos de Vida Máxima" % int(valor)
		TipoEfecto.MITIGACION:
			return "+%.1f%% de Mitigación de Daño" % valor
		TipoEfecto.ROBO_DE_VIDA:
			return "+%.1f%% de Robo de Vida Celular" % valor
		TipoEfecto.VELOCIDAD_ATAQUE:
			return "+%.1f%% de Velocidad de Ataque" % valor
		TipoEfecto.REFLEJO_DANO:
			return "+%.1f%% de Reflejo de Daño Recibido" % valor
		TipoEfecto.ALCANCE_EXTRA:
			return "+%d Px de Rango de Ataque" % int(valor)
		_:
			return "Sin efecto pasivo especial"


# Función para mejorar el nivel del objeto (upgrade de nivel 1 a 10).
# Qué hace: Incrementa en 1 la propiedad nivel siempre que sea menor al nivel máximo (10).
# Para qué sirve: Consumir materiales de mejora para potenciar artefactos existentes.
# Cómo funciona: Comprueba con un 'if' que nivel < 10 antes de sumar. Retorna true si subió de nivel.
func mejorar_nivel() -> bool:
	if nivel < 10:
		nivel += 1
		print("[Item] ", nombre, " ha subido al Nivel ", nivel, "! Efecto actual: ", obtener_descripcion_efecto())
		return true
	else:
		push_warning("[Item] " + nombre + " ya ha alcanzado el nivel máximo (Nivel 10).")
		return false
