extends CanvasLayer

# Pantalla de Game Over que se muestra encima del nivel cuando el jugador muere.
# Se crea dinámicamente desde Level1.gd y Level2.gd.
# Muestra un overlay rojo semitransparente con texto y dos botones.

signal restart_requested
signal menu_requested

func _ready() -> void:
	layer = 10  # Por encima del HUD (layer 1)
	_build_ui()

func _build_ui() -> void:
	# --- Overlay rojo semitransparente ---
	var overlay := ColorRect.new()
	overlay.color = Color(0.55, 0.0, 0.0, 0.72)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	# --- Contenedor central vertical ---
	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.custom_minimum_size = Vector2(400, 260)
	vbox.position -= Vector2(200, 130)
	vbox.add_theme_constant_override("separation", 24)
	add_child(vbox)

	# --- Título "HAS PERDIDO" ---
	var title := Label.new()
	title.text = "✝  HAS PERDIDO  ✝"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.85))
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(title)

	# --- Subtítulo ---
	var subtitle := Label.new()
	subtitle.text = "La oscuridad te ha consumido..."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.9, 0.7, 0.7, 0.9))
	vbox.add_child(subtitle)

	# --- Separador visual ---
	var sep := HSeparator.new()
	sep.custom_minimum_size = Vector2(320, 4)
	sep.add_theme_color_override("color", Color(1.0, 0.3, 0.3, 0.6))
	vbox.add_child(sep)

	# --- Contenedor de botones ---
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 20)
	vbox.add_child(hbox)

	# --- Botón Reiniciar nivel ---
	var btn_restart := Button.new()
	btn_restart.text = "⟳  Reiniciar nivel"
	btn_restart.custom_minimum_size = Vector2(180, 52)
	btn_restart.add_theme_font_size_override("font_size", 18)
	_style_button(btn_restart, Color(0.75, 0.1, 0.1), Color(0.95, 0.2, 0.2))
	btn_restart.pressed.connect(_on_restart_pressed)
	hbox.add_child(btn_restart)

	# --- Botón Menú principal ---
	var btn_menu := Button.new()
	btn_menu.text = "⌂  Menú principal"
	btn_menu.custom_minimum_size = Vector2(180, 52)
	btn_menu.add_theme_font_size_override("font_size", 18)
	_style_button(btn_menu, Color(0.18, 0.18, 0.25), Color(0.28, 0.28, 0.42))
	btn_menu.pressed.connect(_on_menu_pressed)
	hbox.add_child(btn_menu)

	# Animación de entrada: fade in del overlay
	overlay.modulate.a = 0.0
	vbox.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 1.0, 0.6)
	tw.tween_property(vbox, "modulate:a", 1.0, 0.8).set_delay(0.2)

func _style_button(btn: Button, normal_color: Color, hover_color: Color) -> void:
	var style_normal := StyleBoxFlat.new()
	style_normal.bg_color = normal_color
	style_normal.corner_radius_top_left    = 8
	style_normal.corner_radius_top_right   = 8
	style_normal.corner_radius_bottom_left = 8
	style_normal.corner_radius_bottom_right = 8
	style_normal.border_width_left   = 2
	style_normal.border_width_right  = 2
	style_normal.border_width_top    = 2
	style_normal.border_width_bottom = 2
	style_normal.border_color = hover_color.lightened(0.15)

	var style_hover := StyleBoxFlat.new()
	style_hover.bg_color = hover_color
	style_hover.corner_radius_top_left    = 8
	style_hover.corner_radius_top_right   = 8
	style_hover.corner_radius_bottom_left = 8
	style_hover.corner_radius_bottom_right = 8
	style_hover.border_width_left   = 2
	style_hover.border_width_right  = 2
	style_hover.border_width_top    = 2
	style_hover.border_width_bottom = 2
	style_hover.border_color = Color.WHITE

	var style_pressed := StyleBoxFlat.new()
	style_pressed.bg_color = normal_color.darkened(0.15)
	style_pressed.corner_radius_top_left    = 8
	style_pressed.corner_radius_top_right   = 8
	style_pressed.corner_radius_bottom_left = 8
	style_pressed.corner_radius_bottom_right = 8

	btn.add_theme_stylebox_override("normal",  style_normal)
	btn.add_theme_stylebox_override("hover",   style_hover)
	btn.add_theme_stylebox_override("pressed", style_pressed)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)

func _on_restart_pressed() -> void:
	restart_requested.emit()

func _on_menu_pressed() -> void:
	menu_requested.emit()
