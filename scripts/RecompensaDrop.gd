# RecompensaDrop.gd
# Este script controla la entidad física e interactiva de una recompensa caída en el mapa de batalla.
# Hereda de Area2D para detectar el contacto físico con los héroes celulares (Capa 2: Heroes).
# Soporta tanto Materiales de Mejora celular como Artefactos directos (Item.gd),
# con su respectivo halo/indicador visual cromático según su rareza, animación de flotación y recolección.
class_name RecompensaDrop
extends Area2D

# --- DEFINICIÓN DE SEÑALES ---
# Qué hace: Declara el evento emitido en el momento en que un héroe celular recoge el drop.
# Para qué sirve: Notificar al nivel o a sistemas externos sobre la recolección antes de que el nodo se libere.
# Cómo funciona: Se dispara con .emit() enviando tipo de drop, rareza y la instancia del Item o cantidad.
signal recompensa_recolectada(tipo_drop: TipoRecompensa, rareza: Item.Rareza, datos: Variant)

# --- ENUMERACIONES DEL SISTEMA DE DROPS ---
# Qué hace: Clasifica la recompensa en Material de Mejora o Artefacto directo.
# Para qué sirve: Determinar el icono, el comportamiento al ser recolectado y el destino en GlobalInventory.
# Cómo funciona: Un enum con dos valores descriptivos.
enum TipoRecompensa {
	MATERIAL_MEJORA,  # Componentes moleculares/virales para subir de nivel los artefactos
	ARTEFACTO_DIRECTO, # Un nuevo Item equipable listo para el inventario de héroes
	MONEDA_ATP        # Moneda del juego: Chispas de ATP / Bio-Llama mitocondrial
}

# --- PROPIEDADES CONFIGURABLES DEL DROP ---
var tipo_recompensa: TipoRecompensa = TipoRecompensa.MATERIAL_MEJORA
var rareza: Item.Rareza = Item.Rareza.COMUN
var cantidad_material: int = 1
var cantidad_monedas: int = 10
var artefacto_recompensa: Item = null

# --- PARÁMETROS DE ANIMACIÓN Y FLOTACIÓN ---
# Qué hace: Controla el efecto de oscilación vertical ("bobbing") y el halo giratorio/pulsante.
# Para qué sirve: Brindar retroalimentación visual atractiva de elemento coleccionable en el lecho vascular.
# Cómo funciona: Desplaza la posición Y local con una función matemática seno y actualiza la escala del halo.
var tiempo_acumulado: float = 0.0
var offset_y_base: float = 0.0
var ya_recolectado: bool = false
var _cooldown_aviso_inventario_lleno: float = 0.0

# Duración máxima en segundos que permanece el drop en el mapa antes de auto-recolectarse o disiparse.
# Para Bio-Rush, los drops no se pierden: si transcurren 25 segundos, son absorbidos automáticamente.
var tiempo_vida_restante: float = 25.0

# --- PROPIEDADES DE ATRACCIÓN MAGNÉTICA (IMÁN CELULAR) ---
# Radio de detección para atracción lenta hacia el héroe más cercano (píxeles):
var radio_atraccion_normal: float = 120.0
# Velocidad de aproximación lenta:
var velocidad_atraccion_normal: float = 140.0
# Bandera de absorción rápida de fin de partida (Victoria):
var modo_atraccion_victoria: bool = false
var velocidad_atraccion_victoria: float = 650.0

# --- REFERENCIAS A NODOS HIJOS (NOMENCLATURA EN ESPAÑOL) ---
# Qué hace: Acceso directo a los nodos visuales y físicos del drop.
# Para qué sirve: Modificar color, escala, partículas y colisión según la rareza.
# Cómo funciona: Se resuelven con @onready al agregarse a la escena.
@onready var colision_area: CollisionShape2D = $ColisionArea
@onready var sprite_icono: Sprite2D = $SpriteIcono
@onready var indicador_halo: Line2D = $IndicadorHalo
@onready var etiqueta_nombre: Label = $EtiquetaNombre
var _aviso_lleno_mostrado_este_item: bool = false


# ==============================================================================
# CICLO DE VIDA: _ready()
# ==============================================================================
# Qué hace: Configura capas de colisión (Capa 2: Heroes), conecta señales y crea nodos visuales si faltan.
# Para qué sirve: Garantizar funcionamiento inmediato tanto si se instancia desde escena como por código puro.
# Cómo funciona:
# 1. collision_layer = 0 (no bloquea física sólida).
# 2. collision_mask = 2 (detecta exclusivamente la Capa 2 de Godot: "Heroes").
# 3. Conecta 'body_entered' y 'area_entered' a las rutinas de recolección al contacto.
# 4. Inicia un Tween de aparición elástica (spawn bounce).
func _ready() -> void:
	# Registro en grupo para control colectivo (ej. en secuencia de victoria)
	add_to_group("drops_en_mapa")

	# --- CONFIGURACIÓN DE CAPAS FÍSICAS DE GODOT 4 ---
	# Capa 1: Obstáculos (1), Capa 2: Heroes (2), Capa 3: Enemigos (4)
	collision_layer = 0
	collision_mask = 2

	# Habilitamos ordenamiento de profundidad Y-Sort para que se dibuje correctamente entre entidades:
	y_sort_enabled = true
	z_index = 0

	# Conectamos las señales de detección para recoger el drop cuando un héroe pase por encima:
	if not body_entered.is_connected(_al_entrar_cuerpo):
		body_entered.connect(_al_entrar_cuerpo)
	if not area_entered.is_connected(_al_entrar_area):
		area_entered.connect(_al_entrar_area)

	# Si los nodos visuales o de colisión no fueron armados en escena, los construimos proceduralmente:
	_asegurar_estructura_nodos()

	# Refrescamos la estética gráfica según la rareza y tipo asignados:
	actualizar_aspecto_visual()

	# Animación de nacimiento: Pequeño salto elástico desde el punto donde murió el enemigo:
	_animar_aparicion_inicial()


# ==============================================================================
# BUCLE DE FÍSICA: _physics_process(delta)
# ==============================================================================
# Qué hace: Actualiza la animación senoidal de levitación y descuenta el tiempo de vida útil.
# Para qué sirve: Generar vida visual y evitar que los drops se acumulen indefinidamente.
# Cómo funciona:
# 1. Suma delta a 'tiempo_acumulado'.
# 2. Calcula 'sin(tiempo * frecuencia) * amplitud' y mueve el SpriteIcono en el eje Y.
# 3. Pulsa sutilmente la opacidad del IndicadorHalo.
# 4. Descuenta 'tiempo_vida_restante'; si se agota, absorbe automáticamente el drop para el jugador.
func _physics_process(delta: float) -> void:
	if ya_recolectado:
		return

	tiempo_acumulado += delta
	if _cooldown_aviso_inventario_lleno > 0.0:
		_cooldown_aviso_inventario_lleno -= delta

	# Efecto de levitación suave (amplitud: 4 píxeles, velocidad: 3.5 rad/s):
	if sprite_icono != null:
		sprite_icono.position.y = offset_y_base + sin(tiempo_acumulado * 3.5) * 4.0

	# Efecto de pulsación del halo de rareza:
	if indicador_halo != null:
		var pulsacion: float = 0.85 + sin(tiempo_acumulado * 5.0) * 0.15
		indicador_halo.scale = Vector2(pulsacion, pulsacion)

	# --- COMPORTAMIENTO DE IMÁN / ATRACCIÓN HACIA EL HÉROE MÁS CERCANO ---
	_procesar_atraccion_magnetica(delta)

	# Control del tiempo de persistencia en el suelo vascular:
	tiempo_vida_restante -= delta
	if tiempo_vida_restante <= 0.0:
		# Auto-recolección por absorción celular para que el jugador nunca pierda sus drops:
		recolectar_recompensa(null)


## Procesa la atracción física hacia el héroe más cercano (modo normal o modo victoria rápida)
func _procesar_atraccion_magnetica(delta: float) -> void:
	# Si es un artefacto y el inventario está lleno, no atrae magnéticamente al héroe
	if tipo_recompensa == TipoRecompensa.ARTEFACTO_DIRECTO:
		var inv_glob: Node = get_node_or_null("/root/GlobalInventory")
		if inv_glob != null and inv_glob.has_method("esta_inventario_lleno") and inv_glob.esta_inventario_lleno():
			return

	var heroe_cercano: Node2D = _obtener_heroe_mas_cercano()
	if heroe_cercano == null:
		return

	var dist: float = global_position.distance_to(heroe_cercano.global_position)

	if modo_atraccion_victoria:
		# Atracción veloz al finalizar la partida en victoria
		var dir: Vector2 = (heroe_cercano.global_position - global_position).normalized()
		global_position += dir * velocidad_atraccion_victoria * delta
		if dist <= 24.0:
			recolectar_recompensa(heroe_cercano)
	elif dist <= radio_atraccion_normal:
		# Atracción progresiva / magnética cuando el héroe está en rango
		# Aumenta suavemente la velocidad conforme está más cerca
		var factor_proximidad: float = clampf(1.0 - (dist / radio_atraccion_normal), 0.2, 1.0)
		var dir: Vector2 = (heroe_cercano.global_position - global_position).normalized()
		global_position += dir * (velocidad_atraccion_normal * (1.0 + factor_proximidad * 0.8)) * delta
		if dist <= 20.0:
			recolectar_recompensa(heroe_cercano)


## Localiza al héroe celular vivo más próximo en la escena
func _obtener_heroe_mas_cercano() -> Node2D:
	var _arbol_grp_173_1 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_173_1 != null:
		heroes = _arbol_grp_173_1.get_nodes_in_group("heroes")
	var mas_cercano: Node2D = null
	var menor_dist: float = INF

	for nodo in heroes:
		var h = nodo as Node2D
		if h != null and is_instance_valid(h) and not h.is_queued_for_deletion():
			# Si tiene variable vida_actual, verificar que esté vivo
			if "vida_actual" in h and h.vida_actual <= 0.0:
				continue
			var d: float = global_position.distance_to(h.global_position)
			if d < menor_dist:
				menor_dist = d
				mas_cercano = h

	return mas_cercano


## Activa el modo de absorción rápida magnética para todos los drops al ganar la partida
func activar_atraccion_victoria() -> void:
	modo_atraccion_victoria = true


# ==============================================================================
# CONFIGURADORES DIDÁCTICOS (TIPO MATERIAL Y TIPO ARTEFACTO)
# ==============================================================================

# Configura este drop como un Material de Mejora (Biomasa, Enzima, Plásmido o Cromosoma).
# Qué hace: Asigna el tipo MATERIAL_MEJORA, define la rareza y la cantidad soltada.
# Para qué sirve: Drops frecuentes de patógenos para alimentar el laboratorio de equipamiento.
# Cómo funciona: Almacena los valores y refresca la vista visual.
func configurar_como_material(rareza_drop: Item.Rareza, cantidad: int) -> void:
	tipo_recompensa = TipoRecompensa.MATERIAL_MEJORA
	rareza = rareza_drop
	cantidad_material = max(1, cantidad)
	artefacto_recompensa = null
	actualizar_aspecto_visual()


# Configura este drop como un Artefacto directo (Item completo para equipar).
# Qué hace: Asigna el tipo ARTEFACTO_DIRECTO y adopta la rareza del objeto recibido.
# Para qué sirve: Drops especiales poco frecuentes (común 70%, raro 20%, épico 8%, legendario 2%).
# Cómo funciona: Asigna 'artefacto_recompensa = item' y toma su rareza.
func configurar_como_artefacto(item: Item) -> void:
	tipo_recompensa = TipoRecompensa.ARTEFACTO_DIRECTO
	artefacto_recompensa = item
	if item != null:
		rareza = item.rareza
	actualizar_aspecto_visual()


func configurar_como_moneda(cantidad: int) -> void:
	tipo_recompensa = TipoRecompensa.MONEDA_ATP
	cantidad_monedas = max(1, cantidad)
	rareza = Item.Rareza.LEGENDARIO # Color dorado mítico para la bio-llama
	artefacto_recompensa = null
	actualizar_aspecto_visual()


# ==============================================================================
# ACTUALIZACIÓN DEL ASPECTO VISUAL E INDICADOR DE RAREZA
# ==============================================================================
# Qué hace: Modifica el color del halo, el texto informativo y el icono según el tipo y rareza.
# Para qué sirve: Cumplir con el indicador visual de rareza (Común: Blanco/Gris, Raro: Azul, Épico: Violeta, Legendario: Dorado).
# Cómo funciona: Consulta 'obtener_color_rareza()' y aplica modulate al IndicadorHalo y SpriteIcono.
func actualizar_aspecto_visual() -> void:
	var color_rareza: Color = obtener_color_rareza(rareza)

	# 1. Halo cromático circular de rareza:
	if indicador_halo != null:
		indicador_halo.default_color = color_rareza

	# 2. Etiqueta de texto descriptiva flotante (oculta por solicitud del usuario):
	if etiqueta_nombre != null:
		etiqueta_nombre.visible = false
	if etiqueta_nombre != null:
		etiqueta_nombre.modulate = color_rareza
		if tipo_recompensa == TipoRecompensa.MONEDA_ATP:
			etiqueta_nombre.text = "ATP +%d" % cantidad_monedas
			etiqueta_nombre.modulate = Color(1.0, 0.85, 0.2)
		elif tipo_recompensa == TipoRecompensa.MATERIAL_MEJORA:
			var nombre_mat: String = _obtener_nombre_material(rareza)
			etiqueta_nombre.text = "%s x%d" % [nombre_mat, cantidad_material]
		else:
			if artefacto_recompensa != null:
				etiqueta_nombre.text = "[%s] %s" % [artefacto_recompensa.obtener_texto_rareza(), artefacto_recompensa.nombre]
			else:
				etiqueta_nombre.text = "Artefacto Celular"

	# 3. Textura e icono del sprite:
	if sprite_icono != null:
		if tipo_recompensa == TipoRecompensa.MONEDA_ATP:
			var ruta_moneda = "res://sprites/Items/Moneda/chispa_atp.png"
			if ResourceLoader.exists(ruta_moneda):
				sprite_icono.texture = load(ruta_moneda)
				sprite_icono.scale = Vector2(1.1, 1.1)
				sprite_icono.modulate = Color.WHITE
				sprite_icono.material = null
		elif tipo_recompensa == TipoRecompensa.ARTEFACTO_DIRECTO and artefacto_recompensa != null and artefacto_recompensa.icono != null:
			sprite_icono.texture = artefacto_recompensa.icono
			sprite_icono.scale = Vector2(1.0, 1.0)
			sprite_icono.modulate = Color.WHITE
			sprite_icono.material = Item.crear_material_rareza(artefacto_recompensa.rareza)
		elif tipo_recompensa == TipoRecompensa.ARTEFACTO_DIRECTO and artefacto_recompensa != null:
			var ruta_icono_alt = "res://sprites/Items/Iconos/%s.png" % artefacto_recompensa.id
			if ResourceLoader.exists(ruta_icono_alt):
				sprite_icono.texture = load(ruta_icono_alt)
				sprite_icono.scale = Vector2(1.0, 1.0)
				sprite_icono.modulate = Color.WHITE
				sprite_icono.material = Item.crear_material_rareza(artefacto_recompensa.rareza)
			else:
				var tex_def = load("res://sprites/Items/Iconos/lente_bio_optica.png")
				sprite_icono.texture = tex_def
				sprite_icono.scale = Vector2(1.0, 1.0)
				sprite_icono.modulate = color_rareza
				sprite_icono.material = null
		elif tipo_recompensa == TipoRecompensa.MATERIAL_MEJORA:
			# Para materiales, usamos un sprite celular con tinte de rareza
			var ruta_mat = "res://sprites/Items/Iconos/nucleo_mitocondrial.png"
			if ResourceLoader.exists(ruta_mat):
				sprite_icono.texture = load(ruta_mat)
				sprite_icono.scale = Vector2(0.8, 0.8)
			sprite_icono.modulate = color_rareza
		else:
			var tex_default: Texture2D = load("res://sprites/Items/Iconos/lente_bio_optica.png")
			sprite_icono.texture = tex_default
			sprite_icono.scale = Vector2(1.0, 1.0)
			sprite_icono.modulate = color_rareza


# Retorna el Color de Godot asociado a cada rareza biológica.
func obtener_color_rareza(r: Item.Rareza) -> Color:
	match r:
		Item.Rareza.COMUN:
			return Color(0.85, 0.85, 0.90, 0.95) # Gris plateado / Blanco biológico
		Item.Rareza.RARO:
			return Color(0.20, 0.65, 1.00, 1.00) # Azul cian enzimático
		Item.Rareza.EPICO:
			return Color(0.75, 0.25, 1.00, 1.00) # Púrpura genético / Plásmido
		Item.Rareza.LEGENDARIO:
			return Color(1.00, 0.78, 0.15, 1.00) # Dorado ámbar mitocondrial
		Item.Rareza.RELIQUIA:
			return Color(1.00, 0.22, 0.58, 1.00) # Magenta / Carmesí Bioluminiscente #FF3894
		_:
			return Color.WHITE


# Retorna el nombre canónico del material registrado en GlobalInventory según su rareza.
func _obtener_nombre_material(r: Item.Rareza) -> String:
	match r:
		Item.Rareza.COMUN:
			return "Biomasa Celular"
		Item.Rareza.RARO:
			return "Enzima Purificada"
		Item.Rareza.EPICO:
			return "Núcleo de Plásmido"
		Item.Rareza.LEGENDARIO:
			return "Cromosoma Ancestral"
		Item.Rareza.RELIQUIA:
			return "Esencia Carmesí"
		_:
			return "Residuo Celular"


# ==============================================================================
# RUTINA DE DETECCIÓN Y RECOLECCIÓN
# ==============================================================================
# Qué hace: Escucha si un cuerpo perteneciente a la Capa 2 (Héroe) entra en contacto.
# Para qué sirve: Realizar la recolección física al caminar el héroe sobre el objeto.
# Cómo funciona: Filtra que el nodo pertenezca al grupo "heroes" o tenga el método 'curar_vida'.
func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if ya_recolectado:
		return

	if cuerpo.is_in_group("heroes") or cuerpo.has_method("ordenar_movimiento_a") or cuerpo is CharacterBody2D:
		recolectar_recompensa(cuerpo)


func _al_entrar_area(area: Area2D) -> void:
	if ya_recolectado:
		return
	var cuerpo_padre: Node = area.get_parent()
	if cuerpo_padre != null and cuerpo_padre.is_in_group("heroes"):
		recolectar_recompensa(cuerpo_padre as Node2D)


# ==============================================================================
# INTEGRACIÓN DIRECTA CON EL INVENTARIO GLOBAL (TAREA 2)
# ==============================================================================
# Qué hace: Suma los materiales o el artefacto directamente en GlobalInventory.
# Para qué sirve: Hacer que las recompensas queden guardadas en el inventario persistente del jugador.
# Cómo funciona:
# 1. Comprueba la bandera 'ya_recolectado' para prevenir doble cobro por frame.
# 2. Si es ARTEFACTO_DIRECTO y el inventario está lleno: no se recoge y muestra el aviso "¡Inventario lleno!".
# 3. Si es MATERIAL_MEJORA o MONEDA_ATP: se recolecta normalmente sin restricción de inventario.
# 4. Inicia una animación visual de absorción hacia arriba con Tween y luego llama a queue_free().
func recolectar_recompensa(recolector: Node2D) -> void:
	if ya_recolectado:
		return

	var inventario_global: Node = get_node_or_null("/root/GlobalInventory")

	# Si es un artefacto equipable y el inventario está lleno, rechazar recolección y avisar una sola vez por ítem
	if tipo_recompensa == TipoRecompensa.ARTEFACTO_DIRECTO:
		if inventario_global != null and inventario_global.has_method("esta_inventario_lleno") and inventario_global.esta_inventario_lleno():
			if not _aviso_lleno_mostrado_este_item:
				_aviso_lleno_mostrado_este_item = true
				_mostrar_aviso_inventario_lleno()
			var gestor = get_node_or_null("/root/GestorGlobal")
			if gestor != null and gestor.has_method("activar_notificacion_inventario_lleno"):
				gestor.activar_notificacion_inventario_lleno()
			return

	ya_recolectado = true

	# Qué hace: Dispara el sonido de recolección de ítems/monedas desde el pool global.
	# Para qué sirve: Garantizar que el audio siga sonando aunque este nodo de drop sea destruido tras la animación.
	# Cómo funciona: Llama a reproducir_sfx_recoger_recompensa() en GestorGlobal solo tras confirmar que la recompensa es recogible.
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_recoger_recompensa"):
		GestorGlobal.reproducir_sfx_recoger_recompensa()

	# Desactivamos la colisión física para no disparar eventos redundantes:
	if colision_area != null:
		colision_area.set_deferred("disabled", true)

	# 1. Registro directo en el Singleton GlobalInventory:
	if inventario_global != null:
		if tipo_recompensa == TipoRecompensa.MONEDA_ATP:
			if inventario_global.has_method("agregar_monedas_atp"):
				inventario_global.agregar_monedas_atp(cantidad_monedas)
			print("[RecompensaDrop] ¡Moneda recolectada! +%d Chispas de ATP por %s." % [
				cantidad_monedas,
				recolector.name if recolector != null else "Absorción"
			])
		elif tipo_recompensa == TipoRecompensa.MATERIAL_MEJORA:
			# Sumamos los materiales de mejora al banco global:
			inventario_global.agregar_material(rareza, cantidad_material)
			print("[RecompensaDrop] ¡Material recolectado! +%d de rareza %s por %s." % [
				cantidad_material,
				str(rareza),
				recolector.name if recolector != null else "Absorción"
			])
		elif tipo_recompensa == TipoRecompensa.ARTEFACTO_DIRECTO:
			# Si por alguna razón no se hubiera generado el artefacto, creamos uno congruente:
			if artefacto_recompensa == null:
				artefacto_recompensa = FabricaDeDrops.crear_artefacto_aleatorio(rareza)

			# Añadimos el artefacto al inventario general persistente del jugador:
			if artefacto_recompensa != null:
				if inventario_global.has_method("agregar_artefacto"):
					inventario_global.agregar_artefacto(artefacto_recompensa)
				else:
					inventario_global.lista_items_inventario.append(artefacto_recompensa)
					if inventario_global.has_signal("inventario_actualizado"):
						inventario_global.inventario_actualizado.emit()
				print("[RecompensaDrop] ¡Artefacto recolectado y guardado en GlobalInventory! '%s' (%s)." % [
					artefacto_recompensa.nombre,
					artefacto_recompensa.obtener_texto_rareza()
				])

	# Emitimos la señal para observadores locales:
	var datos_emitir: Variant = cantidad_material if tipo_recompensa == TipoRecompensa.MATERIAL_MEJORA else artefacto_recompensa
	recompensa_recolectada.emit(tipo_recompensa, rareza, datos_emitir)

	# 2. Animación visual de recolección (Tween de absorción con desvanecimiento):
	_animar_recoleccion_y_destruccion(recolector)


## Muestra un texto flotante emergente rojo/dorado sobre el drop indicando "¡Inventario lleno!"
func _mostrar_aviso_inventario_lleno() -> void:
	var script_num = load("res://scripts/Efectos/NumeroDanoFlotante.gd")
	if script_num != null and script_num.has_method("crear_texto"):
		var arbol_drop: SceneTree = get_tree()
		var escena_padre: Node = arbol_drop.current_scene if arbol_drop != null else null
		if escena_padre != null:
			script_num.crear_texto(escena_padre, global_position + Vector2(0, -10), "¡Inventario lleno!", Color(1.0, 0.4, 0.3), 13)
	# Pequeño rebote de rechazo en escala
	var tw = create_tween()
	tw.tween_property(self, "scale", Vector2(1.2, 0.85), 0.1)
	tw.tween_property(self, "scale", Vector2.ONE, 0.15)


# ==============================================================================
# ANIMACIONES Y RETROALIMENTACIÓN VISUAL CON TWEENS
# ==============================================================================

# Animación de aparición inicial: Pequeño impulso elástico tipo salto al brotar del enemigo.
func _animar_aparicion_inicial() -> void:
	scale = Vector2(0.2, 0.2)
	modulate.a = 0.0

	var tween_aparicion: Tween = create_tween().set_parallel(true)
	# Transición de escala con rebote elástico:
	tween_aparicion.tween_property(self, "scale", Vector2.ONE, 0.45)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Desvanecimiento de opacidad a 1.0:
	tween_aparicion.tween_property(self, "modulate:a", 1.0, 0.25)


# Animación de absorción: Se eleva suavemente hacia el héroe mientras se desvanece y achica.
func _animar_recoleccion_y_destruccion(recolector: Node2D) -> void:
	var tween_recogida: Tween = create_tween().set_parallel(true)

	# Elevación vertical de flotación bio-energética:
	var destino_y: float = global_position.y - 36.0
	if recolector != null and is_instance_valid(recolector):
		# Se mueve hacia el pecho del héroe que lo recogió:
		tween_recogida.tween_property(self, "global_position", recolector.global_position + Vector2(0, -20), 0.35)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		tween_recogida.tween_property(self, "global_position:y", destino_y, 0.35)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Encogimiento y desvanecimiento alfa:
	tween_recogida.tween_property(self, "scale", Vector2(0.1, 0.1), 0.35)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween_recogida.tween_property(self, "modulate:a", 0.0, 0.35)

	# Al terminar la animación, liberamos el nodo de memoria:
	tween_recogida.chain().tween_callback(queue_free)


# ==============================================================================
# CONSTRUCTOR PROCEDURAL DE RESPALDO: _asegurar_estructura_nodos()
# ==============================================================================
# Qué hace: Garantiza que ColisionArea, SpriteIcono, IndicadorHalo y EtiquetaNombre existan en el árbol.
# Para qué sirve: Evitar errores de referencia si la escena se instancia sin un archivo .tscn previo.
# Cómo funciona: Comprueba 'get_node_or_null()'; si falta un componente, lo instancia y le añade propiedades.
func _asegurar_estructura_nodos() -> void:
	# 1. Colisionador físico circular (radio 24 px para que sea cómodo de recoger al pasar):
	if colision_area == null:
		colision_area = CollisionShape2D.new()
		colision_area.name = "ColisionArea"
		var forma_circulo: CircleShape2D = CircleShape2D.new()
		forma_circulo.radius = 24.0
		colision_area.shape = forma_circulo
		add_child(colision_area)

	# 2. Halo indicador circular cromático (Line2D con 32 vértices):
	if indicador_halo == null:
		indicador_halo = Line2D.new()
		indicador_halo.name = "IndicadorHalo"
		indicador_halo.width = 2.5
		indicador_halo.default_color = Color.WHITE

		var puntos: PackedVector2Array = PackedVector2Array()
		var segmentos: int = 24
		var radio_halo: float = 16.0
		for i in range(segmentos + 1):
			var angulo: float = (float(i) / float(segmentos)) * TAU
			puntos.append(Vector2(cos(angulo), sin(angulo)) * radio_halo)
		indicador_halo.points = puntos
		add_child(indicador_halo)

	# 3. Sprite representativo del icono:
	if sprite_icono == null:
		sprite_icono = Sprite2D.new()
		sprite_icono.name = "SpriteIcono"
		var tex: Texture2D = load("res://icon.svg")
		sprite_icono.texture = tex
		sprite_icono.scale = Vector2(0.2, 0.2)
		add_child(sprite_icono)

	# 4. Etiqueta de texto flotante:
	if etiqueta_nombre == null:
		etiqueta_nombre = Label.new()
		etiqueta_nombre.name = "EtiquetaNombre"
		etiqueta_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiqueta_nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		etiqueta_nombre.position = Vector2(-75.0, -32.0)
		etiqueta_nombre.size = Vector2(150.0, 18.0)
		etiqueta_nombre.add_theme_font_size_override("font_size", 11)
		add_child(etiqueta_nombre)
