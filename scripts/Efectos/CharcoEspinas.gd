# ==============================================================================
# SCRIPT DEL ÁREA DE TRAMPA: CharcoEspinas.gd
# ==============================================================================
# Controla el charco de espinas orgánicas con babas verde oscuro en el suelo.
# Deja las espinas cubriendo un área redonda moderada:
# - Ralentiza a los héroes que caminan sobre él.
# - Inflige daño periódico constante mientras permanezcan dentro.
# - Desaparece tras expirar su tiempo de vida con un desvanecimiento suave (Tween).
# ==============================================================================
extends Area2D

# --- CONFIGURACIÓN DE LA TRAMPA DE ESPINAS ---
@export_group("Parámetros del Charco de Espinas")
## Duración total en segundos que el charco permanece activo en el lecho arterial.
@export var tiempo_vida: float = 7.0

## Daño que inflige por cada tick a los héroes que pisen las espinas.
@export var dano_por_tick: float = 8.0

## Intervalo en segundos entre cada tick de daño.
@export var intervalo_dano: float = 0.65

## Factor de ralentización aplicado (0.45 = reduce la velocidad en un 55%).
@export var factor_ralentizacion: float = 0.45

# --- VARIABLES INTERNAS ---
var temporizador_tick: float = 0.0
var temporizador_vida_restante: float = 0.0
var desapareciendo: bool = false

@onready var sprite_charco: Sprite2D = $SpriteCharco

func _ready() -> void:
	temporizador_vida_restante = tiempo_vida
	z_index = 0
	y_sort_enabled = true
	
	# Efecto de brote / aparición elástica al formarse el charco:
	scale = Vector2(0.2, 0.2)
	modulate.a = 0.0
	var tween_aparicion: Tween = create_tween().set_parallel(true)
	tween_aparicion.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween_aparicion.tween_property(self, "modulate:a", 1.0, 0.2)

func _physics_process(delta: float) -> void:
	if desapareciendo:
		return

	if GestorGlobal != null and "crono_desatada_activa" in GestorGlobal and bool(GestorGlobal.get("crono_desatada_activa")):
		delta *= 0.22
		
	temporizador_vida_restante -= delta
	if temporizador_vida_restante <= 0.0:
		_desvanecer_y_destruir()
		return
		
	# Procesamos ticks de daño y ralentización a todos los cuerpos dentro del área
	temporizador_tick -= delta
	var debe_aplicar_dano: bool = false
	if temporizador_tick <= 0.0:
		temporizador_tick = intervalo_dano
		debe_aplicar_dano = true
		
	var dano_aplicado_en_tick: bool = false
	var cuerpos_en_area: Array[Node2D] = get_overlapping_bodies()
	for cuerpo in cuerpos_en_area:
		if cuerpo.is_in_group("heroes") or cuerpo.is_in_group("player"):
			# Aplicamos ralentización constante mientras se encuentre sobre las espinas
			if cuerpo.has_method("aplicar_ralentizacion"):
				cuerpo.aplicar_ralentizacion(factor_ralentizacion, 0.3)
				
			# Aplicamos daño periódico por tick
			if debe_aplicar_dano and cuerpo.has_method("recibir_dano"):
				cuerpo.recibir_dano(dano_por_tick)
				dano_aplicado_en_tick = true

	if dano_aplicado_en_tick and GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_embolia_pinchos_baba"):
		GestorGlobal.reproducir_sfx_embolia_pinchos_baba()

func _desvanecer_y_destruir() -> void:
	desapareciendo = true
	var tween_salida: Tween = create_tween().set_parallel(true)
	tween_salida.tween_property(self, "modulate:a", 0.0, 0.5)
	tween_salida.tween_property(self, "scale", Vector2(0.3, 0.3), 0.5)
	tween_salida.chain().tween_callback(queue_free)
