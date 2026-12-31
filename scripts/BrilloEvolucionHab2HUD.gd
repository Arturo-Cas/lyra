extends Control

## Borde luminoso sutil del color del héroe para la 2.ª habilidad en combate
## cuando su evolución ("segunda_activable") está desbloqueada y la habilidad base comprada.

const COLORES_HEROES: Dictionary = {
	"lyra": Color(1.0, 0.38, 0.82, 1.0),
	"macrofago": Color(0.30, 0.90, 1.0, 1.0),
	"dendritica": Color(0.42, 1.0, 0.58, 1.0)
}

var id_heroe: String = ""
var evolucion_activa: bool = false
var en_cooldown: bool = false
var oculto_por_estado: bool = false
var _color_heroe: Color = Color(1.0, 0.88, 0.30, 1.0)
var _tiempo_anim: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 5
	_color_heroe = COLORES_HEROES.get(id_heroe, Color(1.0, 0.88, 0.30, 1.0))
	actualizar_estado_desbloqueo()


func actualizar_estado_desbloqueo() -> void:
	_color_heroe = COLORES_HEROES.get(id_heroe, Color(1.0, 0.88, 0.30, 1.0))
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("esta_evolucion_habilidad_activa"):
		evolucion_activa = bool(gestor.call("esta_evolucion_habilidad_activa", id_heroe, "segunda_activable"))
	else:
		evolucion_activa = false
	visible = evolucion_activa and not oculto_por_estado
	queue_redraw()


func actualizar_estado_visual(esta_en_cd: bool, esta_bloqueado_o_muerto: bool) -> void:
	if esta_bloqueado_o_muerto:
		oculto_por_estado = true
		if visible:
			visible = false
		return
	oculto_por_estado = false
	var cambio: bool = (en_cooldown != esta_en_cd)
	en_cooldown = esta_en_cd
	var debe_mostrar: bool = evolucion_activa and not oculto_por_estado
	if visible != debe_mostrar:
		visible = debe_mostrar
		cambio = true
	if cambio:
		queue_redraw()


func _process(delta: float) -> void:
	if not evolucion_activa or oculto_por_estado:
		return
	var arbol := get_tree()
	if arbol == null or arbol.paused:
		return
	if not en_cooldown:
		_tiempo_anim += delta
		queue_redraw()


func _draw() -> void:
	if not evolucion_activa or oculto_por_estado:
		return
	var r := Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0))
	if r.size.x <= 4.0 or r.size.y <= 4.0:
		return
	if en_cooldown:
		# Atenuado en recarga para no estorbar la lectura del cooldown
		var col_cd := Color(_color_heroe.r, _color_heroe.g, _color_heroe.b, 0.35)
		draw_rect(r, col_cd, false, 1.8)
		return
	var pulso: float = 0.72 + 0.28 * sin(_tiempo_anim * 3.8)
	var col_halo := Color(_color_heroe.r, _color_heroe.g, _color_heroe.b, 0.26 * pulso)
	var col_borde := Color(_color_heroe.r, _color_heroe.g, _color_heroe.b, 0.90 * pulso)
	draw_rect(r.grow(2.5), col_halo, false, 5.0)
	draw_rect(r, col_borde, false, 2.2)
