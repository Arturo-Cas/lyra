extends Control

## Borde de carga de 90s alrededor del botón de la 1.ª habilidad.
## Al completarse, brilla con luces neón multicolores indicando que la Evolución está lista.

const DURACION_CARGA: float = 90.0

var id_heroe: String = ""
var desbloqueada: bool = false
var carga: float = 90.0 # Llena al iniciar para pruebas
var _tiempo_anim: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 5
	actualizar_estado_desbloqueo()


func actualizar_estado_desbloqueo() -> void:
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("esta_evolucion_desbloqueada"):
		desbloqueada = bool(gestor.call("esta_evolucion_desbloqueada", id_heroe))
	if gestor != null and id_heroe != "" and "evolucion_cargas_campana" in gestor:
		if gestor.evolucion_cargas_campana.has(id_heroe):
			carga = clampf(float(gestor.evolucion_cargas_campana[id_heroe]), 0.0, DURACION_CARGA)
	visible = desbloqueada
	queue_redraw()


func consumir_si_lista() -> bool:
	if not desbloqueada or carga < DURACION_CARGA:
		return false
	carga = 0.0
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and id_heroe != "" and "evolucion_cargas_campana" in gestor:
		gestor.evolucion_cargas_campana[id_heroe] = carga
	queue_redraw()
	return true


func _process(delta: float) -> void:
	if not desbloqueada:
		return
	if get_tree().paused:
		return
	if carga < DURACION_CARGA:
		carga = minf(DURACION_CARGA, carga + delta)
		var gestor := get_node_or_null("/root/GestorGlobal")
		if gestor != null and id_heroe != "" and "evolucion_cargas_campana" in gestor:
			gestor.evolucion_cargas_campana[id_heroe] = carga
	_tiempo_anim += delta
	queue_redraw()


func _draw() -> void:
	if not desbloqueada:
		return
	var r := Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0))
	if r.size.x <= 4.0 or r.size.y <= 4.0:
		return
	var frac: float = clampf(carga / DURACION_CARGA, 0.0, 1.0)
	if frac < 1.0:
		draw_rect(r, Color(0.15, 0.25, 0.35, 0.45), false, 2.5)
		var perim: float = 2.0 * (r.size.x + r.size.y)
		var rem: float = perim * frac
		var col_prog := Color(0.25, 0.88, 1.0, 0.92)
		var pts := PackedVector2Array([
			r.position,
			Vector2(r.end.x, r.position.y),
			r.end,
			Vector2(r.position.x, r.end.y),
			r.position
		])
		for i in range(4):
			if rem <= 0.0:
				break
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var seg_len: float = a.distance_to(b)
			if rem >= seg_len:
				draw_line(a, b, col_prog, 3.0, true)
				rem -= seg_len
			else:
				draw_line(a, a.lerp(b, rem / maxf(0.001, seg_len)), col_prog, 3.0, true)
				rem = 0.0
	else:
		var pulso: float = 0.78 + 0.22 * sin(_tiempo_anim * 7.5)
		var col1 := Color.from_hsv(fmod(_tiempo_anim * 0.75, 1.0), 0.95, 1.0, 0.98 * pulso)
		var col2 := Color.from_hsv(fmod(_tiempo_anim * 0.75 + 0.35, 1.0), 0.95, 1.0, 0.45 * pulso)
		draw_rect(r.grow(3.0), col2, false, 6.0)
		var esquinas := [
			r.position,
			Vector2(r.end.x, r.position.y),
			r.end,
			Vector2(r.position.x, r.end.y),
			r.position
		]
		var pts_rayo := PackedVector2Array()
		for i in range(4):
			var a: Vector2 = esquinas[i]
			var b: Vector2 = esquinas[i + 1]
			var dir: Vector2 = (b - a).normalized()
			var norm: Vector2 = Vector2(-dir.y, dir.x)
			var segs: int = 8
			for s in range(segs):
				var u: float = float(s) / float(segs)
				var onda: float = sin(_tiempo_anim * 16.0 + float(i) * 2.1 + float(s) * 1.4) * 2.2
				pts_rayo.append(a.lerp(b, u) + norm * onda)
		pts_rayo.append(r.position)
		draw_polyline(pts_rayo, col1, 2.5, true)
