extends ColorRect

## Capa de Niebla y Oscuridad Pre-Jefe
## Inicia el escenario en tinieblas y niebla densa, iluminando únicamente el lecho principal.
## Con la tecla 'O' se disipa suavemente la niebla mediante un Tween, revelando el abismo,
## las neuronas de fondo y el espacio reservado para el jefe final.

@export var duracion_disipacion: float = 2.5
var niebla_activa: bool = true
var tween_niebla: Tween

func _ready() -> void:
	# Aseguramos que inicie al 100% de densidad
	if material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("densidad_niebla", 1.0)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_O:
			alternar_niebla()
			get_viewport().set_input_as_handled()

func alternar_niebla() -> void:
	disipar_niebla(niebla_activa)

## Disipa o restaura la niebla programáticamente o por evento
func disipar_niebla(disipar: bool) -> void:
	niebla_activa = not disipar
	
	if material is ShaderMaterial:
		var mat = material as ShaderMaterial
		if tween_niebla != null and tween_niebla.is_valid():
			tween_niebla.kill()
		
		tween_niebla = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		
		var destino_densidad: float = 0.0 if not niebla_activa else 1.0
		var estado_texto: String = "DISIPANDO niebla (Revelando Jefe)" if not niebla_activa else "RESTAURANDO niebla y oscuridad"
		print("[CapaNieblaOscuridad] Cambio de niebla -> ", estado_texto)
		
		# Animamos el parámetro 'densidad_niebla' del shader
		tween_niebla.tween_property(mat, "shader_parameter/densidad_niebla", destino_densidad, duracion_disipacion)
		
		# Si se disipa la niebla, alejamos la cámara panorámica y notificamos al Jefe Final
		if not niebla_activa:
			var cam = get_parent().get_node_or_null("CamaraPanoramica")
			if cam != null and cam.has_method("fijar_vista_panoramica"):
				cam.fijar_vista_panoramica(true)
			
			var nodo_jefe = get_parent().get_node_or_null("JefeFinalNihil")
			if nodo_jefe != null and nodo_jefe.has_method("activar_fase_combate"):
				nodo_jefe.activar_fase_combate()
