extends PanelContainer
class_name PanelStatsHeroeHUD

## Tarjeta compacta en la esquina superior izquierda que muestra el avatar y
## estadísticas en vivo del héroe seleccionado. Se oculta si no hay selección.

var _avatar: TextureRect = null
var _lbl_nombre: Label = null
var _lbl_hp: Label = null
var _lbl_atk: Label = null
var _lbl_def: Label = null
var _lbl_vel_atk: Label = null
var _estilo: StyleBoxFlat = null
var _heroe_actual: Node = null
var _id_avatar_cargado: String = ""

const AVATARES := {
	"lyra": "res://sprites/remake/lyra/idle/lyra_dl_0.png",
	"macrofago": "res://sprites/remake/tank/idle/tank_idle_run_0.png",
	"phagos": "res://sprites/remake/tank/idle/tank_idle_run_0.png",
	"dendritica": "res://sprites/remake/support/idle/idle_0000.png",
	"aura": "res://sprites/remake/support/idle/idle_0000.png",
}

static func _crear_avatar_pecho(ruta: String) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = load(ruta) as Texture2D
	atlas.region = Rect2(440.0, 110.0, 400.0, 320.0)
	return atlas

const COLORES_BORDE := {
	"lyra": Color(0.75, 0.35, 1.0, 0.92),
	"macrofago": Color(0.25, 0.78, 1.0, 0.92),
	"phagos": Color(0.25, 0.78, 1.0, 0.92),
	"dendritica": Color(0.25, 0.95, 0.55, 0.92),
	"aura": Color(0.25, 0.95, 0.55, 0.92),
}


func _ready() -> void:
	name = "PanelStatsHeroeHUD"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(14.0, 62.0)
	custom_minimum_size = Vector2(236.0, 74.0)
	visible = false

	_estilo = StyleBoxFlat.new()
	_estilo.bg_color = Color(0.05, 0.08, 0.14, 0.48)
	_estilo.border_color = Color(0.45, 0.75, 1.0, 0.72)
	_estilo.set_border_width_all(2)
	_estilo.set_corner_radius_all(8)
	_estilo.set_content_margin_all(7)
	add_theme_stylebox_override("panel", _estilo)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 9)
	add_child(hbox)

	var marco_avatar := PanelContainer.new()
	marco_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_av := StyleBoxFlat.new()
	st_av.bg_color = Color(0.08, 0.12, 0.20, 0.50)
	st_av.border_color = Color(1.0, 1.0, 1.0, 0.25)
	st_av.set_border_width_all(1)
	st_av.set_corner_radius_all(6)
	st_av.set_content_margin_all(2)
	marco_avatar.add_theme_stylebox_override("panel", st_av)
	hbox.add_child(marco_avatar)

	_avatar = TextureRect.new()
	_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avatar.custom_minimum_size = Vector2(52.0, 52.0)
	_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marco_avatar.add_child(_avatar)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 2)
	hbox.add_child(vbox)

	_lbl_nombre = Label.new()
	_lbl_nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_nombre.add_theme_font_size_override("font_size", 13)
	_lbl_nombre.add_theme_color_override("font_color", Color(1.0, 0.94, 0.65))
	vbox.add_child(_lbl_nombre)

	var grid := GridContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 1)
	vbox.add_child(grid)

	_lbl_hp = _crear_label_stat(Color(0.45, 1.0, 0.55))
	_lbl_atk = _crear_label_stat(Color(1.0, 0.55, 0.45))
	_lbl_def = _crear_label_stat(Color(0.55, 0.85, 1.0))
	_lbl_vel_atk = _crear_label_stat(Color(1.0, 0.90, 0.42))
	grid.add_child(_lbl_hp)
	grid.add_child(_lbl_atk)
	grid.add_child(_lbl_def)
	grid.add_child(_lbl_vel_atk)


func _crear_label_stat(color: Color) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _process(_delta: float) -> void:
	var arbol := get_tree()
	if arbol == null:
		return
	var sel: Node = null
	for h in arbol.get_nodes_in_group("heroes"):
		if is_instance_valid(h) and not h.is_queued_for_deletion():
			if "esta_seleccionado" in h and bool(h.esta_seleccionado):
				sel = h
				break
	if sel == null:
		visible = false
		_heroe_actual = null
		return
	visible = true
	_heroe_actual = sel

	var id_h: String = str(sel.get("id_heroe")).to_lower() if "id_heroe" in sel else ""
	if id_h != _id_avatar_cargado:
		_id_avatar_cargado = id_h
		var ruta: String = str(AVATARES.get(id_h, ""))
		if ruta != "" and ResourceLoader.exists(ruta):
			_avatar.texture = _crear_avatar_pecho(ruta)
		elif "sprite_personaje" in sel and sel.sprite_personaje is Sprite2D and sel.sprite_personaje.texture != null:
			_avatar.texture = sel.sprite_personaje.texture
		else:
			_avatar.texture = null
		_estilo.border_color = COLORES_BORDE.get(id_h, Color(0.45, 0.75, 1.0, 0.88))

	_lbl_nombre.text = str(sel.get("nombre_heroe")) if "nombre_heroe" in sel else id_h.capitalize()
	var hp_act: float = float(sel.get("vida_actual")) if "vida_actual" in sel else 0.0
	var hp_max: float = float(sel.get("vida_maxima")) if "vida_maxima" in sel else 0.0
	var atk: float = float(sel.get("poder_ataque")) if "poder_ataque" in sel else 0.0
	var def: float = float(sel.get("defensa")) if "defensa" in sel else 0.0
	var cd_atk: float = float(sel.get("tiempo_entre_ataques")) if "tiempo_entre_ataques" in sel else 0.0

	_lbl_hp.text = "HP: %d/%d" % [int(round(hp_act)), int(round(hp_max))]
	_lbl_atk.text = "ATK: %.1f" % atk
	_lbl_def.text = "DEF: %.1f" % def
	_lbl_vel_atk.text = "VEL: %.2fs" % cd_atk
