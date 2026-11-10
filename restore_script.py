with open("scripts/Heroes/LyraPruebaArco.gd", "r", encoding="utf-8") as f:
    code = f.read()

# 1. Update node references to include sprite_aura
old_refs = """@onready var visual: Node2D = $Visual
@onready var sprite: Sprite2D = $Visual/Sprite2D"""

new_refs = """@onready var visual: Node2D = $Visual
@onready var sprite: Sprite2D = $Visual/Sprite2D
@onready var sprite_aura: Sprite2D = $Visual/SpriteAura"""

code = code.replace(old_refs, new_refs, 1)

# 2. Update state variables to include es_desatada
old_state = """# --- ESTADO INTERNO ---
@export_group("Modo Desatada (Prueba)")
@export var modo_desatada: bool = true ## Activa el conjunto de animaciones y comportamiento de Lyra Desatada"""

new_state = """# --- ESTADO INTERNO ---
@export_group("Modo Desatada (Prueba)")
@export var modo_desatada: bool = true ## Activa el conjunto de animaciones y comportamiento de Lyra Desatada
@export var es_desatada: bool = true ## Controla si el aura aditiva brillante está activa

var tiempo_aura: float = 0.0 ## Acumulador de tiempo para la pulsación suave del aura"""

code = code.replace(old_state, new_state, 1)

# 3. Update _physics_process to process aura
old_phys = """func _physics_process(_delta: float) -> void:
\t_procesar_movimiento()
\t_actualizar_objetivo_enemigo()
\t_determinar_estado_animacion()
\t_actualizar_overlay_info()"""

new_phys = """func _physics_process(delta: float) -> void:
\t_procesar_movimiento()
\t_actualizar_objetivo_enemigo()
\t_determinar_estado_animacion()
\t_actualizar_aura(delta)
\t_actualizar_overlay_info()"""

code = code.replace(old_phys, new_phys, 1)

# 4. Update _unhandled_input to support F key (and keep Space / T)
old_input = """func _unhandled_input(event: InputEvent) -> void:
\tif event is InputEventKey and event.pressed and not event.echo:
\t\tif event.keycode == KEY_SPACE or event.keycode == KEY_T:
\t\t\talternar_modo_desatada()"""

new_input = """func _unhandled_input(event: InputEvent) -> void:
\tif event is InputEventKey and event.pressed and not event.echo:
\t\tif event.keycode == KEY_SPACE or event.keycode == KEY_T or event.keycode == KEY_F:
\t\t\talternar_modo_desatada()"""

code = code.replace(old_input, new_input, 1)

# 5. Update alternar_modo_desatada to toggle both modo_desatada and es_desatada
old_alt = """## Alterna en tiempo de ejecución entre Lyra Base y Lyra Desatada
func alternar_modo_desatada() -> void:
\tmodo_desatada = not modo_desatada
\tataque_siguiente = ""
\testado_actual = "" # Forzar refresco
\t_determinar_estado_animacion()"""

new_alt = """## Alterna en tiempo de ejecución entre Lyra Base y Lyra Desatada
func alternar_modo_desatada() -> void:
\tmodo_desatada = not modo_desatada
\tes_desatada = modo_desatada
\tataque_siguiente = ""
\testado_actual = "" # Forzar refresco
\t_determinar_estado_animacion()"""

code = code.replace(old_alt, new_alt, 1)

# 6. Update _cambiar_estado to sync texture, hframes, vframes, and frame with sprite_aura
old_cambiar = """\t# Configurar textura y hframes correspondientes en el Sprite2D único
\tif texturas_cargadas.has(nuevo_estado):
\t\tsprite.texture = texturas_cargadas[nuevo_estado]
\t\tsprite.hframes = TEXTURAS[nuevo_estado]["hframes"]
\t\tsprite.vframes = 1
\t\tsprite.frame = 0"""

new_cambiar = """\t# Configurar textura y hframes correspondientes en el Sprite2D principal y en SpriteAura
\tif texturas_cargadas.has(nuevo_estado):
\t\tsprite.texture = texturas_cargadas[nuevo_estado]
\t\tsprite.hframes = TEXTURAS[nuevo_estado]["hframes"]
\t\tsprite.vframes = 1
\t\tsprite.frame = 0

\t\tif sprite_aura:
\t\t\tsprite_aura.texture = sprite.texture
\t\t\tsprite_aura.hframes = sprite.hframes
\t\t\tsprite_aura.vframes = sprite.vframes
\t\t\tsprite_aura.frame = sprite.frame"""

code = code.replace(old_cambiar, new_cambiar, 1)

# 7. Add _actualizar_aura method right before _actualizar_objetivo_enemigo
aura_func = """## Sincroniza y modula el aura aditiva brillante de Lyra Desatada
func _actualizar_aura(delta: float) -> void:
\tif not sprite_aura:
\t\treturn

\tif not es_desatada:
\t\tsprite_aura.visible = false
\t\treturn

\t# Sincronización exacta de fotograma y textura con el sprite principal
\tsprite_aura.visible = true
\tsprite_aura.texture = sprite.texture
\tsprite_aura.hframes = sprite.hframes
\tsprite_aura.vframes = sprite.vframes
\tsprite_aura.frame = sprite.frame
\tsprite_aura.offset = sprite.offset
\tsprite_aura.flip_h = sprite.flip_h
\tsprite_aura.flip_v = sprite.flip_v

\t# Pequeño pulso de opacidad y respiración en el aura (frecuencia ~4 Hz)
\ttiempo_aura += delta * 4.0
\tvar factor_pulso: float = (sin(tiempo_aura) + 1.0) * 0.5 # Rango [0.0, 1.0]
\tvar alpha_aura: float = lerpf(0.40, 0.75, factor_pulso)
\tsprite_aura.modulate = Color(0.7, 0.2, 1.0, alpha_aura)

\t# Escala ligeramente ampliada entre 6% y 9% para dar efecto de campo energético
\tvar factor_escala: float = lerpf(1.06, 1.09, factor_pulso)
\tsprite_aura.scale = Vector2(factor_escala, factor_escala)


"""

target_before = """## Localiza el enemigo más cercano dentro del sensor de detección
func _actualizar_objetivo_enemigo() -> void:"""

code = code.replace(target_before, aura_func + target_before, 1)

# 8. Update info overlay text
old_overlay_ctrls = """"Controles: [WASD / Flechas] Moverse | [ESPACIO / T] Alternar Modo Desatada\\n\\n" +"""
new_overlay_ctrls = """"Controles: [WASD / Flechas] Moverse | [F / ESPACIO / T] Alternar Modo Desatada\\n\\n" +"""
code = code.replace(old_overlay_ctrls, new_overlay_ctrls, 1)

# Update info text with actual frame counts
old_rules = """\t\t("  • [DESATADA] En movimiento -> DESATADA_RUN (13 frames)\\n" +
\t\t "  • [DESATADA] Detenida 50px <= d <= 200px -> DESATADA_ATTACK_RANGED (Arco 2, 19 frames)\\n" +
\t\t "  • [DESATADA] Detenida d < 50px -> DESATADA_ATTACK_MELEE (Daga respaldo)\\n" +
\t\t "  • [DESATADA] Detenida d > 200px / sin enemigo -> DESATADA_IDLE (9 frames)\\n" if modo_desatada else"""

new_rules = """\t\t("  • [DESATADA] Aura aditiva: ACTIVA (Pulsando) | SpriteAura 1.08x\\n" +
\t\t "  • [DESATADA] En movimiento -> DESATADA_RUN (Morado, 6 frames)\\n" +
\t\t "  • [DESATADA] Detenida 50px <= d <= 200px -> DESATADA_ATTACK_RANGED (Arco 2, 19 frames)\\n" +
\t\t "  • [DESATADA] Detenida d < 50px -> DESATADA_ATTACK_MELEE (Daga respaldo)\\n" +
\t\t "  • [DESATADA] Detenida d > 200px / sin enemigo -> DESATADA_IDLE (Morado, 11 frames)\\n" if es_desatada else"""

code = code.replace(old_rules, new_rules, 1)

with open("scripts/Heroes/LyraPruebaArco.gd", "w", encoding="utf-8", newline="\n") as f:
    f.write(code)

print("LyraPruebaArco.gd successfully updated!")
