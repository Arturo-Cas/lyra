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
	LEGENDARIO, # Reliquia genética perfecta de máxima potencia (Dorado / Naranja)
	RELIQUIA    # Reliquia única exclusiva de héroe (Magenta / Carmesí Bioluminiscente #FF3894)
}

## Efectos pasivos que un objeto puede otorgar al héroe celular que lo equipe.
enum TipoEfecto {
	NINGUNO,                     # Sin efecto pasivo
	VIDA_MAXIMA,                 # Incrementa la salud base máxima del héroe
	MITIGACION,                  # Reduce el daño entrante porcentualmente
	ROBO_DE_VIDA,                # Restaura una fracción del daño asestado al golpear al patógeno
	VELOCIDAD_ATAQUE,            # Disminuye el tiempo de enfriamiento entre ataques sucesivos
	REFLEJO_DANO,                # Devuelve un porcentaje del daño recibido directamente al atacante
	ALCANCE_EXTRA,               # Aumenta el rango de ataque efectivo
	REGENERACION_VIDA,           # Regenera vida por segundo continuamente
	ESCUDO_INICIO_SALA,          # Concede un escudo biológico al comenzar cada nivel/sala
	PROB_CRITICO,                # Probabilidad de asestar daño crítico (150% de daño)
	VELOCIDAD_MOVIMIENTO,        # Aumenta la velocidad de desplazamiento cinemático
	PENETRACION_DEFENSA,         # Ignora un porcentaje de la defensa del patógeno
	CADENCIA_TIRO_RANGO,         # Aumenta la cadencia específica de ataques balísticos
	AURA_CURACION_PERIODICA,     # Pulso regenerativo que sana al héroe y aliados cercanos cada 5s
	VENENO_AL_GOLPEAR,           # Probabilidad de infectar con toxina corrosiva periódica
	ESPINA_CONTRAGOLPE,          # Al recibir un impacto, detona una onda de choque celular
	CADENCIA_Y_DANO_RANGO,       # Aumenta el poder de impacto a distancia
	CAMPO_REGENERATIVO_CRITICO,  # Si la salud cae a <30%, otorga un brote masivo de regeneración
	DANOS_CRITICOS_AUMENTADOS,   # Multiplicador aumentado para impactos letales
	INVULNERABILIDAD_TEMPORAL,   # Al recibir daño letal, se activa un domo celular de invulnerabilidad
	RAYO_CONDUCTOR_PLASMA,       # Los proyectiles tienen probabilidad de encadenar un rayo a otro patógeno
	BURBUJA_SALVAVIDAS,          # Crea un escudo que absorbe un porcentaje de la vida máxima cada 12s
	INVISIBILIDAD_AL_MATAR,      # Probabilidad al matar de volverse invisible e inalcanzable temporalmente
	DEFENSA_EXTRA,               # Incrementa la defensa plana del portador
	DANO_POR_VIDA_MAX,           # Añade daño de ataque equivalente a un % de la vida máxima (Reliquia de Lyra)
	REGEN_Y_PULSO_POR_DEFENSA,   # Regenera PV/s según % de defensa y devuelve pulso de daño al recibir golpe (Reliquia de Phagos)
	ESCUDO_DURACION_Y_CD_VEL,    # Extiende duración de escudos y reduce CD de aliados con escudo según % Vel. Ataque (Reliquia de Aura)
	SIFON_ESTADOS_AL_MATAR,      # Al morir un enemigo envenenado, vulnerable o quemado, cura al portador
	REDUCIR_CD_HAB1_CON_HAB2,    # Al activar la 2.ª habilidad, reduce el enfriamiento restante de la 1.ª habilidad
	OVERDRIVE_CON_ESCUDO         # Mientras tenga cualquier escudo activo, otorga +% de daño y +% vel. de ataque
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
	"EXTRA_RANGE": TipoEfecto.ALCANCE_EXTRA,
	"INVISIBILITY_ON_KILL": TipoEfecto.INVISIBILIDAD_AL_MATAR
}

## Roles celulares compatibles con el sistema de equipamiento y héroes.
## Simplificado según requerimiento a los 4 roles canónicos:
## Rango (ataque a distancia), Tanque (resistencia), Sanador (soporte), Asesino (letalidad)
enum RolCelular {
	TODOS,     # Universal: compatible con cualquier héroe
	RANGO,     # Especialistas en combate a distancia (Lyra y Aura)
	TANQUE,    # Unidades de absorción de daño y defensa (Phagos)
	SANADOR,   # Unidades de curación y soporte (Aura)
	ASESINO    # Unidades de alta letalidad y daño cuerpo a cuerpo (Lyra)
}

# Alias antiguos para compatibilidad con serialización previa
const TIRADOR = RolCelular.RANGO
const MAGO = RolCelular.TODOS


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
## Si no está vacío, restringe el objeto exclusivamente a un héroe ("lyra", "macrofago", "dendritica").
@export var heroe_exclusivo: String = ""

@export_group("Efecto Pasivo y Estadísticas")
## Tipo de beneficio pasivo que confiere el objeto al portador.
@export var tipo_efecto: TipoEfecto = TipoEfecto.NINGUNO

## Valor base del efecto al nivel 1 (por ejemplo: +20 de vida, +15% de velocidad de ataque, etc.).
@export var valor_base_efecto: float = 10.0

## Incremento del valor de la estadística por cada nivel que se mejore el objeto (del nivel 1 al 10).
@export var incremento_por_nivel: float = 2.0

@export_group("Efecto Secundario (Épicos y Legendarios)")
## Tipo de estadística secundaria añadida.
@export var tipo_efecto_secundario: TipoEfecto = TipoEfecto.NINGUNO

## Valor base del atributo secundario.
@export var valor_base_secundario: float = 0.0

## Incremento por nivel del atributo secundario.
@export var incremento_secundario_por_nivel: float = 0.0


# --- MÉTODOS DIDÁCTICOS Y DE CÁLCULO ---

# Función para calcular el valor total del efecto considerando el nivel actual del objeto.
# Qué hace: Aplica una fórmula lineal matemática: 'valor_base + (nivel - 1) * incremento_por_nivel'.
# Para qué sirve: Escalar progresivamente las estadísticas del artefacto al ser mejorado por materiales.
# Cómo funciona: Multiplica el incremento por la cantidad de mejoras obtenidas y lo suma a la base.
func obtener_valor_actual() -> float:
	return valor_base_efecto + float(nivel - 1) * incremento_por_nivel


## Calcula el valor total de la estadística secundaria para artefactos Épicos y Legendarios
func obtener_valor_secundario_actual() -> float:
	if tipo_efecto_secundario == TipoEfecto.NINGUNO or valor_base_secundario <= 0.0:
		return 0.0
	return valor_base_secundario + float(nivel - 1) * incremento_secundario_por_nivel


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
	if roles_permitidos.is_empty():
		return true

	for rol_permitido in roles_permitidos:
		var rol_p_int: int = int(rol_permitido)
		if rol_p_int == int(RolCelular.TODOS):
			return true
		for rol_h in roles_del_heroe:
			if int(rol_h) == rol_p_int:
				return true

	return false


func es_compatible_con_heroe(id_heroe: String, roles_del_heroe: Array) -> bool:
	if heroe_exclusivo != "":
		var norm: String = id_heroe.to_lower().strip_edges()
		if norm == "phagos" or norm == "titán fagocito" or norm == "titan fagocito":
			norm = "macrofago"
		elif norm == "aura" or norm == "centinela dendrítica" or norm == "centinela dendritica":
			norm = "dendritica"
		var excl: String = heroe_exclusivo.to_lower().strip_edges()
		if norm != excl:
			return false
	return es_compatible_con_rol(roles_del_heroe)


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
		Rareza.RELIQUIA:
			return Color(1.0, 0.22, 0.58, 1.0) # Magenta / Carmesí Bioluminiscente #FF3894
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
		Rareza.RELIQUIA:
			return "Reliquia"
		_:
			return "Desconocido"


# Función para obtener el texto descriptivo de los roles compatibles con este artefacto.
# Qué hace: Traduce los enums en 'roles_permitidos' a etiquetas legibles (ej. "[Universal]", "[Tanque]", "[Asesino / Tirador]").
# Para qué sirve: Brindar retroalimentación visual inmediata al jugador sobre qué clases celulares pueden equipar el objeto.
# Cómo funciona: Itera sobre 'roles_permitidos' o evalúa si está vacío/contiene 'TODOS'.
func obtener_texto_roles_permitidos() -> String:
	if heroe_exclusivo != "":
		match heroe_exclusivo.to_lower().strip_edges():
			"lyra":
				return "[Lyra]"
			"macrofago", "phagos":
				return "[Phagos]"
			"dendritica", "aura":
				return "[Aura]"
			_:
				return "[%s]" % heroe_exclusivo.capitalize()
	if roles_permitidos.is_empty():
		return "[Universal]"

	var lista_textos: Array[String] = []
	for rol in roles_permitidos:
		var rol_int: int = int(rol)
		match rol_int:
			int(RolCelular.RANGO):
				lista_textos.append("Rango")
			int(RolCelular.TANQUE):
				lista_textos.append("Tanque")
			int(RolCelular.SANADOR):
				lista_textos.append("Sanador")
			int(RolCelular.ASESINO):
				lista_textos.append("Asesino")
			int(RolCelular.TODOS):
				return "[Universal]"

	if lista_textos.is_empty():
		return "[Universal]"

	return "[%s]" % " / ".join(lista_textos)


# Función para obtener la descripción formateada del efecto pasivo.
# Qué hace: Construye un texto comprensible indicando la magnitud del beneficio según el nivel actual.
# Para qué sirve: Retroalimentación didáctica clara al inspeccionar el objeto en el inventario.
# Cómo funciona: Evalúa el tipo de efecto y formatea la cadena con el valor devuelto por obtener_valor_actual().
func _formatear_efecto(tipo: TipoEfecto, val: float) -> String:
	match tipo:
		TipoEfecto.VIDA_MAXIMA:
			return tr("+%d Salud Máxima") % int(val)
		TipoEfecto.MITIGACION:
			return tr("+%.1f%% Mitigación") % val
		TipoEfecto.ROBO_DE_VIDA:
			return tr("+%.1f%% Robo de Vida") % val
		TipoEfecto.VELOCIDAD_ATAQUE:
			return tr("+%.1f%% Vel. Ataque") % val
		TipoEfecto.REFLEJO_DANO:
			return tr("+%.1f%% Reflejo Daño") % val
		TipoEfecto.ALCANCE_EXTRA:
			return tr("+%d Px Alcance") % int(val)
		TipoEfecto.REGENERACION_VIDA:
			return tr("+%.1f Regeneración/s") % val
		TipoEfecto.ESCUDO_INICIO_SALA:
			return tr("+%d Escudo Inicial") % int(val)
		TipoEfecto.PROB_CRITICO:
			return tr("+%.1f%% Prob. Crítico") % val
		TipoEfecto.VELOCIDAD_MOVIMIENTO:
			return tr("+%.1f%% Vel. Movimiento") % val
		TipoEfecto.PENETRACION_DEFENSA:
			return tr("+%.1f%% Penetr. Defensa") % val
		TipoEfecto.CADENCIA_TIRO_RANGO:
			return tr("+%.1f%% Velocidad de ataque") % val
		TipoEfecto.AURA_CURACION_PERIODICA:
			return tr("+%d Pulso Sanador Aliados") % int(val)
		TipoEfecto.VENENO_AL_GOLPEAR:
			return tr("%.1f%% Prob. Toxina Celular") % val
		TipoEfecto.ESPINA_CONTRAGOLPE:
			return tr("+%.1f%% Onda Choque Reactiva") % val
		TipoEfecto.CADENCIA_Y_DANO_RANGO:
			return tr("+%.1f%% Impacto Balístico") % val
		TipoEfecto.CAMPO_REGENERATIVO_CRITICO:
			return tr("Brote Vital <30%% HP (+%.1f HP/s)") % val
		TipoEfecto.DANOS_CRITICOS_AUMENTADOS:
			return tr("+%.1f%% Daño Crítico") % val
		TipoEfecto.INVULNERABILIDAD_TEMPORAL:
			return tr("Domo Anti-Muerte (%.1fs invul.)") % val
		TipoEfecto.RAYO_CONDUCTOR_PLASMA:
			return tr("%.1f%% Rayo Plasma Encadenado") % val
		TipoEfecto.BURBUJA_SALVAVIDAS:
			return tr("Burbuja Esmeralda c/10s (Absorbe %d%% HP por 6s)") % int(val)
		TipoEfecto.INVISIBILIDAD_AL_MATAR:
			return tr("%.1f%% Invisibilidad 2s al matar") % val
		TipoEfecto.DEFENSA_EXTRA:
			return tr("+%d Defensa") % int(val)
		TipoEfecto.DANO_POR_VIDA_MAX:
			return tr("item_fx_hp_to_atk") % val
		TipoEfecto.REGEN_Y_PULSO_POR_DEFENSA:
			return tr("item_fx_def_regen_pulse") % val
		TipoEfecto.ESCUDO_DURACION_Y_CD_VEL:
			return tr("item_fx_shield_dur_cd") % val
		TipoEfecto.SIFON_ESTADOS_AL_MATAR:
			return tr("item_fx_status_siphon") % int(val)
		TipoEfecto.REDUCIR_CD_HAB1_CON_HAB2:
			return tr("item_fx_hab2_cd_hab1") % val
		TipoEfecto.OVERDRIVE_CON_ESCUDO:
			return tr("item_fx_shield_overdrive") % [val, val * 0.65]
		_:
			return tr("Sin efecto especial")


func obtener_descripcion_efecto() -> String:
	var texto_primario: String = _formatear_efecto(tipo_efecto, obtener_valor_actual())
	if tipo_efecto_secundario != TipoEfecto.NINGUNO and valor_base_secundario > 0.0:
		var texto_sec: String = _formatear_efecto(tipo_efecto_secundario, obtener_valor_secundario_actual())
		return "%s | %s" % [texto_primario, texto_sec]
	return texto_primario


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


const RUTA_SHADER_RAREZA: String = "res://shaders/rareza_item_brillo.gdshader"
static var _cache_shader_rareza: Shader = null
static var _cache_materiales_rareza: Dictionary = {}

## Devuelve un ShaderMaterial compartido que añade un halo/contorno del color de rareza
## (y pulso + destello diagonal en Legendario y Reliquia) sin teñir los colores del ícono.
static func crear_material_rareza(r: Rareza) -> ShaderMaterial:
	var clave: int = int(r)
	if _cache_materiales_rareza.has(clave):
		var existente = _cache_materiales_rareza[clave]
		if existente is ShaderMaterial:
			return existente as ShaderMaterial
	if _cache_shader_rareza == null and ResourceLoader.exists(RUTA_SHADER_RAREZA):
		_cache_shader_rareza = load(RUTA_SHADER_RAREZA) as Shader
	if _cache_shader_rareza == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = _cache_shader_rareza
	match r:
		Rareza.COMUN:
			mat.set_shader_parameter("color_rareza", Color(0.82, 0.85, 0.90, 0.85))
			mat.set_shader_parameter("intensidad_borde", 0.50)
			mat.set_shader_parameter("velocidad_pulso", 0.0)
			mat.set_shader_parameter("fuerza_shimmer", 0.0)
			mat.set_shader_parameter("grosor_halo", 1.0)
		Rareza.RARO:
			mat.set_shader_parameter("color_rareza", Color(0.22, 0.65, 1.0, 0.95))
			mat.set_shader_parameter("intensidad_borde", 0.85)
			mat.set_shader_parameter("velocidad_pulso", 0.0)
			mat.set_shader_parameter("fuerza_shimmer", 0.0)
			mat.set_shader_parameter("grosor_halo", 1.15)
		Rareza.EPICO:
			mat.set_shader_parameter("color_rareza", Color(0.75, 0.25, 1.0, 1.0))
			mat.set_shader_parameter("intensidad_borde", 1.05)
			mat.set_shader_parameter("velocidad_pulso", 2.2)
			mat.set_shader_parameter("fuerza_shimmer", 0.0)
			mat.set_shader_parameter("grosor_halo", 1.25)
		Rareza.LEGENDARIO:
			mat.set_shader_parameter("color_rareza", Color(1.0, 0.78, 0.14, 1.0))
			mat.set_shader_parameter("intensidad_borde", 1.25)
			mat.set_shader_parameter("velocidad_pulso", 3.2)
			mat.set_shader_parameter("fuerza_shimmer", 0.42)
			mat.set_shader_parameter("grosor_halo", 1.4)
		Rareza.RELIQUIA:
			mat.set_shader_parameter("color_rareza", Color(1.0, 0.22, 0.58, 1.0))
			mat.set_shader_parameter("intensidad_borde", 1.55)
			mat.set_shader_parameter("velocidad_pulso", 4.4)
			mat.set_shader_parameter("fuerza_shimmer", 0.60)
			mat.set_shader_parameter("grosor_halo", 1.6)
	_cache_materiales_rareza[clave] = mat
	return mat
