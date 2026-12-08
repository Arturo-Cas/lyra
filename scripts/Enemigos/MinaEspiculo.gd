# ==============================================================================
# SCRIPT DE LA MINA DE ESPÍCULO: MinaEspiculo.gd
# ==============================================================================
# Trampa orgánica colocada en el suelo por Espículo tras cada salto:
# - Duración larga en el suelo (ej. 25 segundos) si nadie la pisa.
# - Barra de vida destructible si los héroes la atacan.
# - Si un héroe la pisa:
#   * Se activa y lo inmoviliza por un tiempo (ej. 4 segundos).
#   * Le inflige daño continuo (DoT cada 0.5s) mientras esté atrapado.
#   * Al terminar la inmovilización, la mina se consume y desaparece.
# ==============================================================================
extends Area2D

@export var golpes_para_destruir: int = 2
@export var duracion_suelo: float = 10.0
@export var duracion_inmovilizacion: float = 3.0
@export var dano_continuo_por_segundo: float = 12.0
@export var intervalo_dano: float = 0.5

var vida_maxima: float = 2.0
var vida_actual: float = 2.0
var tiempo_en_suelo: float = 0.0
var heroe_atrapado: CharacterBody2D = null
var tiempo_atrapado_restante: float = 0.0
var tiempo_acumulado_dano: float = 0.0
var activada: bool = false
var circulo_objetivo_rojo: Node2D = null
var esta_marcado_como_objetivo: bool = false

@onready var sprite_mina: Sprite2D = $SpriteMina
@onready var barra_vida: ProgressBar = $BarraVida

func _ready() -> void:
	vida_maxima = float(golpes_para_destruir)
	vida_actual = vida_maxima
	add_to_group("enemigos") # Permite que héroes la detecten y puedan atacarla/bajarle vida
	add_to_group("minas_espiculo") # Grupo para limitar el máximo activo a 5
	input_pickable = true
	_inicializar_circulo_objetivo_rojo()
	if barra_vida != null:
		barra_vida.max_value = vida_maxima
		barra_vida.value = vida_actual
		barra_vida.visible = false # Se muestra si recibe daño
	
	body_entered.connect(_on_body_entered)

## Detección de clic o toque directo sobre la mina para marcarla como objetivo prioritario
func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		# Si hay un héroe seleccionado actualmente para moverlo, no se puede seleccionar como objetivo
		var arbol_mina: SceneTree = get_tree()
		var nivel_actual = arbol_mina.current_scene if arbol_mina != null else null
		if nivel_actual != null and "heroe_seleccionado" in nivel_actual and nivel_actual.heroe_seleccionado != null:
			return

		var gestor = get_node_or_null("/root/GestorGlobal")
		if gestor != null and "fijar_objetivo_marcado" in gestor:
			if gestor.objetivo_enemigo_marcado == self:
				gestor.limpiar_objetivo_marcado()
			else:
				gestor.fijar_objetivo_marcado(self)
		get_viewport().set_input_as_handled()

## Activa o desactiva visualmente el indicador rojo de objetivo manual
func establecer_marcado_como_objetivo(marcado: bool) -> void:
	esta_marcado_como_objetivo = marcado
	if circulo_objetivo_rojo != null:
		circulo_objetivo_rojo.visible = marcado

## Inicializa la flecha roja indicadora de objetivo manual sobre la mina
func _inicializar_circulo_objetivo_rojo() -> void:
	if circulo_objetivo_rojo == null:
		var script_flecha = load("res://scripts/Efectos/FlechaObjetivoRojo.gd")
		if script_flecha != null:
			circulo_objetivo_rojo = script_flecha.new()
		else:
			circulo_objetivo_rojo = Node2D.new()
		circulo_objetivo_rojo.name = "FlechaObjetivoRojo"
		add_child(circulo_objetivo_rojo)

	if circulo_objetivo_rojo.has_method("configurar_altura"):
		circulo_objetivo_rojo.configurar_altura(-26.0)

	circulo_objetivo_rojo.visible = esta_marcado_como_objetivo

func _process(delta: float) -> void:
	if GestorGlobal != null and "crono_desatada_activa" in GestorGlobal and bool(GestorGlobal.get("crono_desatada_activa")):
		delta *= 0.22
	# Animación orgánica de palpitación (sístole y diástole biológica)
	if sprite_mina != null and not activada:
		var tiempo: float = Time.get_ticks_msec() * 0.001
		var ciclo_latido: float = fmod(tiempo * 1.8, 1.0)
		var factor_latido: float = 1.0
		if ciclo_latido < 0.18:
			factor_latido = 1.0 + sin((ciclo_latido / 0.18) * PI) * 0.22
		elif ciclo_latido < 0.36:
			factor_latido = 1.0 + sin(((ciclo_latido - 0.18) / 0.18) * PI) * 0.14
		sprite_mina.scale = Vector2(factor_latido, factor_latido)

	if activada and heroe_atrapado != null and is_instance_valid(heroe_atrapado):
		tiempo_atrapado_restante -= delta
		tiempo_acumulado_dano += delta
		
		# Aplicar daño continuo cada medio segundo
		if tiempo_acumulado_dano >= intervalo_dano:
			tiempo_acumulado_dano -= intervalo_dano
			var cantidad_dano: float = dano_continuo_por_segundo * intervalo_dano
			if heroe_atrapado.has_method("recibir_dano"):
				var atacante = self if is_instance_valid(self) else null
				heroe_atrapado.recibir_dano(cantidad_dano, atacante)
		
		# Mantener al héroe sobre la mina
		heroe_atrapado.global_position = heroe_atrapado.global_position.move_toward(global_position, 100.0 * delta)
		
		if tiempo_atrapado_restante <= 0.0:
			if heroe_atrapado.has_method("liberar_inmovilizacion"):
				heroe_atrapado.liberar_inmovilizacion()
			_destruir_mina()
			return
	elif not activada:
		tiempo_en_suelo += delta
		if tiempo_en_suelo >= duracion_suelo:
			_destruir_mina()

func _on_body_entered(body: Node2D) -> void:
	if activada:
		return
	
	if body.is_in_group("heroes") or body.name in ["Lyra", "Phagos", "Aura"] or body.has_method("inmovilizar"):
		if body.has_method("es_inmune_a_trampas") and body.es_inmune_a_trampas():
			# El héroe salió recientemente de una inmovilización y goza de inmunidad temporal contra trampas
			return
		_activar_trampa(body)

func _activar_trampa(heroe: CharacterBody2D) -> void:
	activada = true
	heroe_atrapado = heroe
	tiempo_atrapado_restante = duracion_inmovilizacion
	tiempo_acumulado_dano = 0.0
	
	if heroe.has_method("inmovilizar"):
		heroe.inmovilizar(duracion_inmovilizacion)
	
	# Efecto visual: la trampa se crispa y agarra
	if sprite_mina != null:
		var tw: Tween = create_tween()
		tw.tween_property(sprite_mina, "modulate", Color(1.4, 0.4, 0.4, 1.0), 0.2)
		tw.tween_property(sprite_mina, "scale", Vector2(1.2, 1.2), 0.15)
		tw.tween_property(sprite_mina, "scale", Vector2(1.0, 1.0), 0.15)
	print("[MinaEspiculo] ¡Héroe %s cayó en la trampa espinada!" % heroe.name)

## Permite a los héroes atacar y destruir la mina (se destruye con exactamente 2 golpes)
func recibir_dano(_cantidad: float = 1.0, _atacante: Node = null) -> void:
	vida_actual -= 1.0
	if barra_vida != null:
		barra_vida.visible = true
		barra_vida.value = max(0.0, vida_actual)
	
	# Parpadeo blanco de impacto y sacudida
	if sprite_mina != null:
		var tw: Tween = create_tween()
		tw.tween_property(sprite_mina, "modulate", Color(2.2, 2.2, 2.2, 1.0), 0.06)
		tw.tween_property(sprite_mina, "modulate", Color.WHITE if not activada else Color(1.3, 0.4, 0.4, 1.0), 0.08)
	
	if vida_actual <= 0.0:
		if heroe_atrapado != null and is_instance_valid(heroe_atrapado):
			if heroe_atrapado.has_method("liberar_inmovilizacion"):
				heroe_atrapado.liberar_inmovilizacion()
		_destruir_mina()

func _destruir_mina() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and "objetivo_enemigo_marcado" in gestor:
		if gestor.objetivo_enemigo_marcado == self:
			gestor.limpiar_objetivo_marcado()
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)
