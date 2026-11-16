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

@export var vida_maxima: float = 60.0
@export var duracion_suelo: float = 10.0
@export var duracion_inmovilizacion: float = 3.0
@export var dano_continuo_por_segundo: float = 12.0
@export var intervalo_dano: float = 0.5

var vida_actual: float = 60.0
var tiempo_en_suelo: float = 0.0
var heroe_atrapado: CharacterBody2D = null
var tiempo_atrapado_restante: float = 0.0
var tiempo_acumulado_dano: float = 0.0
var activada: bool = false

@onready var sprite_mina: Sprite2D = $SpriteMina
@onready var barra_vida: ProgressBar = $BarraVida

func _ready() -> void:
	vida_actual = vida_maxima
	add_to_group("enemigos") # Permite que héroes la detecten y puedan atacarla/bajarle vida
	if barra_vida != null:
		barra_vida.max_value = vida_maxima
		barra_vida.value = vida_actual
		barra_vida.visible = false # Se muestra si recibe daño
	
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	# Pulso visual orgánico sutil
	if sprite_mina != null and not activada:
		var factor_pulso: float = 1.0 + sin(Time.get_ticks_msec() * 0.005) * 0.06
		sprite_mina.scale = Vector2(factor_pulso, factor_pulso)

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

## Permite a los héroes atacar y destruir la mina
func recibir_dano(cantidad: float, atacante: Node = null) -> void:
	vida_actual -= cantidad
	if barra_vida != null:
		barra_vida.visible = true
		barra_vida.value = max(0.0, vida_actual)
	
	# Parpadeo blanco de impacto
	if sprite_mina != null:
		var tw: Tween = create_tween()
		tw.tween_property(sprite_mina, "modulate", Color(2.0, 2.0, 2.0, 1.0), 0.06)
		tw.tween_property(sprite_mina, "modulate", Color.WHITE if not activada else Color(1.3, 0.4, 0.4, 1.0), 0.08)
	
	if vida_actual <= 0.0:
		if heroe_atrapado != null and is_instance_valid(heroe_atrapado):
			if heroe_atrapado.has_method("liberar_inmovilizacion"):
				heroe_atrapado.liberar_inmovilizacion()
		_destruir_mina()

func _destruir_mina() -> void:
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)
