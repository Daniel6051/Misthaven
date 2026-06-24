extends Node2D

@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Camera2D
@onready var hud = $HUD
@onready var enemies_node: Node2D = $Enemies

func _ready() -> void:
	camera.reparent(player)
	camera.position = Vector2(0, -40)

	player.health_changed.connect(_on_player_health_changed)
	player.player_died.connect(_on_player_died)
	player.add_to_group("player")
	player.get_node("AttackArea").add_to_group("player_attack")

	_setup_background()
	_setup_enemies()
	_setup_hud()
	_setup_kill_zone()
	print("[Nivel 2] Llanura Susurrante cargada. ¡Más peligroso aquí!")

func _setup_background() -> void:
	# Ocultar fondo estático del .tscn si existe
	var static_bg = get_node_or_null("BrumaBG")
	if static_bg:
		static_bg.visible = false

	# CanvasLayer para el fondo (cubre toda la pantalla como en Nivel 1)
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	bg_layer.follow_viewport_enabled = false
	add_child(bg_layer)

	# Control raíz que ocupa toda la pantalla
	var root_ctrl := Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(root_ctrl)

	# Color de fondo base (naranja/violeta atardecer)
	var sky_base := ColorRect.new()
	sky_base.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky_base.color = Color(0.18, 0.10, 0.22)
	root_ctrl.add_child(sky_base)

	# Imagen de atardecer pixel art, completa y centrada (sin recortar ni hacer zoom)
	var sky_tex_node := TextureRect.new()
	sky_tex_node.texture = load("res://assets/sprites/bg_sunset.png")
	sky_tex_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sky_tex_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky_tex_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# --- AJUSTE DE ESCALA PARA EL FONDO GIGANTE ---
	sky_tex_node.scale = Vector2(0.5, 0.5)
	
	root_ctrl.add_child(sky_tex_node)

func _setup_kill_zone() -> void:
	# Zona de muerte debajo del mapa
	# Hay un hueco entre x=1400 y x=1600 — si el jugador cae ahí, muere
	var kill_area := Area2D.new()
	kill_area.name = "KillZone"
	var kill_shape := CollisionShape2D.new()
	var kill_rect := RectangleShape2D.new()
	kill_rect.size = Vector2(8000, 200)
	kill_shape.shape = kill_rect
	kill_area.add_child(kill_shape)
	kill_area.position = Vector2(2000, 900)
	add_child(kill_area)
	kill_area.body_entered.connect(func(body: Node2D) -> void:
		if body.is_in_group("player"):
			if body.global_position.x > 1380 and body.global_position.x < 1640:
				if body.has_method("take_damage"):
					body.take_damage(body.health, body.global_position)
			else:
				body.velocity = Vector2.ZERO
				body.position = Vector2(120, 630)
	)

func _setup_hud() -> void:
	var heart_container = hud.get_node("HeartContainer")
	for i in 5:
		var lbl := Label.new()
		lbl.text = "♥"
		lbl.add_theme_font_size_override("font_size", 26)
		lbl.add_theme_color_override("font_color", Color(0.9, 0.2, 0.2))
		heart_container.add_child(lbl)

	GameManager.inventory_updated.connect(_update_hud_inventory)
	_update_hud_inventory()

	var hint = hud.get_node("HintLabel")
	hint.text = "Nivel 2 – Los enemigos son más fuertes. ¡Llega al Corazón de la Bruma!"
	hint.visible = true
	await get_tree().create_timer(4.0).timeout
	if hint:
		hint.visible = false

func _update_hud_inventory() -> void:
	hud.get_node("InventoryPanel/VBox/WoodLabel").text   = "🪵 Madera: %d" % GameManager.get_item("wood")
	hud.get_node("InventoryPanel/VBox/StoneLabel").text  = "🪨 Piedra: %d" % GameManager.get_item("stone")
	hud.get_node("InventoryPanel/VBox/CrystalLabel").text = "💠 Cristal: %d" % GameManager.get_item("crystal")

func _setup_enemies() -> void:
	var enemy_configs := [
		{"node": "Wolf1",   "name": "Lobo",       "health": 4, "speed": 120.0, "damage": 1, "range": 220.0, "xp": 12},
		{"node": "Wolf2",   "name": "Lobo",       "health": 4, "speed": 120.0, "damage": 1, "range": 220.0, "xp": 12},
		{"node": "Bear1",   "name": "Oso",        "health": 6, "speed": 65.0,  "damage": 2, "range": 160.0, "xp": 18},
		{"node": "Bear2",   "name": "Oso",        "health": 6, "speed": 65.0,  "damage": 2, "range": 160.0, "xp": 18},
		{"node": "Wolf3",   "name": "Lobo",       "health": 4, "speed": 120.0, "damage": 1, "range": 220.0, "xp": 12},
		{"node": "BossOso", "name": "Oso Jefe",   "health": 12, "speed": 55.0, "damage": 3, "range": 200.0, "xp": 50},
	]

	for cfg in enemy_configs:
		var enemy: Enemy = enemies_node.get_node_or_null(cfg.node)
		if enemy == null:
			continue
		enemy.enemy_name    = cfg.name
		enemy.max_health    = cfg.health
		enemy.move_speed    = cfg.speed
		enemy.attack_damage = cfg.damage
		enemy.detection_range = cfg.range
		enemy.xp_value      = cfg.xp
		enemy.add_to_group("enemies")
		enemy.enemy_died.connect(_on_enemy_died)
		_build_enemy_visuals(enemy, cfg.name, cfg.health)

func _build_enemy_visuals(enemy: Enemy, type: String, hp: int) -> void:
	var is_boss := type == "Oso Jefe"

	# AnimatedSprite2D con sprites reales según el tipo de enemigo
	var spr := AnimatedSprite2D.new()
	spr.name = "EnemySprite"
	match type:
		"Lobo":
			spr.sprite_frames = _build_enemy_frames_animal("wolf", "Wolf")
		"Oso":
			spr.sprite_frames = _build_enemy_frames_animal("bear", "Bear")
		"Oso Jefe":
			spr.sprite_frames = _build_enemy_frames_animal("bear_boss", "BearBoss")
		_:
			spr.sprite_frames = _build_enemy_frames_animal("bear", "Bear")
	var sc := 6.0 if is_boss else 4.5
	spr.scale = Vector2(sc, sc)
	# Misma convención de canvas que el Orc: pies en fila 56/100 -> sprite_pos_y = -6*sc
	spr.position = Vector2(0, -6.0 * sc)
	spr.play("idle")
	enemy.add_child(spr)
	enemy.sprite = spr

	# Inicializar animaciones procedurales (pivot, base_scale, etc.)
	enemy.init_procedural_anim()

	var lbl := Label.new()
	lbl.text = type
	lbl.position = Vector2(-30, -90)
	lbl.add_theme_font_size_override("font_size", 10 if not is_boss else 13)
	lbl.add_theme_color_override("font_color", Color.YELLOW if is_boss else Color.WHITE)
	enemy.add_child(lbl)

	var bar_w := 55 if is_boss else 44
	var hp_bg := ColorRect.new()
	hp_bg.name = "HPBarBG"
	hp_bg.size = Vector2(bar_w, 7)
	hp_bg.position = Vector2(-bar_w / 2, -80)
	hp_bg.color = Color(0.1, 0.1, 0.1, 0.85)
	enemy.add_child(hp_bg)

	var hp_bar := ColorRect.new()
	hp_bar.name = "HPBar"
	hp_bar.size = Vector2(bar_w, 7)
	hp_bar.position = Vector2(-bar_w / 2, -80)
	hp_bar.color = Color(0.2, 0.85, 0.2)
	hp_bar.set_meta("full_width", float(bar_w))
	enemy.add_child(hp_bar)
	enemy.hp_bar_fill = hp_bar

	# Collision ajustada (Orc rows 42-56, scale 4.5-6.0)
	var col := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 18 if is_boss else 15
	shape.height = 42 if is_boss else 35
	col.shape = shape
	col.position = Vector2(0, -40 if is_boss else -33)
	enemy.add_child(col)

	# Detection zone
	var det := Area2D.new()
	det.name = "DetectionZone"
	var det_col := CollisionShape2D.new()
	var det_shape := CircleShape2D.new()
	det_shape.radius = enemy.detection_range
	det_col.shape = det_shape
	det.add_child(det_col)
	enemy.add_child(det)
	det.body_entered.connect(enemy._on_detection_body_entered)
	det.body_exited.connect(enemy._on_detection_body_exited)
	enemy.detection_zone = det

	# Attack zone
	var atk := Area2D.new()
	atk.name = "AttackZone"
	atk.add_to_group("enemy_attack")
	var atk_col := CollisionShape2D.new()
	atk_col.name = "CollisionShape2D"
	var atk_shape := CircleShape2D.new()
	atk_shape.radius = 55.0 if is_boss else 45.0
	atk_col.shape = atk_shape
	atk_col.disabled = true
	atk.add_child(atk_col)
	enemy.add_child(atk)
	enemy.attack_zone = atk
	enemy.attack_hitbox = atk_col

	# Hurtbox
	var hurt := Area2D.new()
	hurt.name = "Hurtbox"
	var hurt_col := CollisionShape2D.new()
	var hurt_shape := CapsuleShape2D.new()
	hurt_shape.radius = 20 if is_boss else 17
	hurt_shape.height = 44 if is_boss else 37
	hurt_col.shape = hurt_shape
	hurt_col.position = Vector2(0, -40 if is_boss else -33)
	hurt.add_child(hurt_col)
	enemy.add_child(hurt)
	hurt.area_entered.connect(func(area):
		if area.is_in_group("player_attack"):
			enemy.take_damage(1, area.global_position)
	)

func _build_enemy_frames_animal(folder: String, prefix: String) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")

	var anims := {
		"idle":    {"path": "res://assets/sprites/%s/%s-Idle.png" % [folder, prefix],     "frames": 4, "fps": 8,  "loop": true},
		"walk":    {"path": "res://assets/sprites/%s/%s-Walk.png" % [folder, prefix],     "frames": 6, "fps": 10, "loop": true},
		"attack":  {"path": "res://assets/sprites/%s/%s-Attack01.png" % [folder, prefix], "frames": 5, "fps": 14, "loop": false},
		"attack2": {"path": "res://assets/sprites/%s/%s-Attack02.png" % [folder, prefix], "frames": 5, "fps": 14, "loop": false},
		"hurt":    {"path": "res://assets/sprites/%s/%s-Hurt.png" % [folder, prefix],     "frames": 3, "fps": 12, "loop": false},
		"death":   {"path": "res://assets/sprites/%s/%s-Death.png" % [folder, prefix],    "frames": 5, "fps": 8,  "loop": false},
	}

	for anim_name in anims:
		var cfg = anims[anim_name]
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, cfg["fps"])
		sf.set_animation_loop(anim_name, cfg["loop"])
		var tex: Texture2D = load(cfg["path"])
		var fw: int = tex.get_width() / int(cfg["frames"])
		var fh: int = tex.get_height()
		for i in int(cfg["frames"]):
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame(anim_name, atlas)

	# "run" — frames de walk en orden alternado para sprint más dinámico
	var walk_tex: Texture2D = load("res://assets/sprites/%s/%s-Walk.png" % [folder, prefix])
	var walk_frames := 6
	var wfw: int = walk_tex.get_width() / walk_frames
	var wfh: int = walk_tex.get_height()
	sf.add_animation("run")
	sf.set_animation_speed("run", 18)
	sf.set_animation_loop("run", true)
	var run_order := [0, 2, 4, 1, 3, 5]
	for fi in run_order:
		var atlas := AtlasTexture.new()
		atlas.atlas = walk_tex
		atlas.region = Rect2(fi * wfw, 0, wfw, wfh)
		sf.add_frame("run", atlas)

	# "idle_blink" — idle con pausa larga en el último frame
	var idle_tex: Texture2D = load("res://assets/sprites/%s/%s-Idle.png" % [folder, prefix])
	var idle_frames := 4
	var ifw: int = idle_tex.get_width() / idle_frames
	var ifh: int = idle_tex.get_height()
	sf.add_animation("idle_blink")
	sf.set_animation_speed("idle_blink", 5)
	sf.set_animation_loop("idle_blink", true)
	for fi in idle_frames:
		var atlas := AtlasTexture.new()
		atlas.atlas = idle_tex
		atlas.region = Rect2(fi * ifw, 0, ifw, ifh)
		var dur := 0.4 if fi == idle_frames - 1 else 0.15
		sf.add_frame("idle_blink", atlas, dur)

	return sf

func _on_player_health_changed(new_health: int) -> void:
	var hearts = hud.get_node("HeartContainer").get_children()
	for i in hearts.size():
		var color = Color(0.9, 0.2, 0.2) if i < new_health else Color(0.3, 0.3, 0.3)
		hearts[i].add_theme_color_override("font_color", color)

func _on_player_died() -> void:
	print("[Nivel 2] El jugador murió. Mostrando pantalla de derrota...")
	_show_game_over()

func _show_game_over() -> void:
	var game_over = preload("res://scripts/GameOverScreen.gd").new()
	add_child(game_over)
	game_over.restart_requested.connect(func():
		get_tree().change_scene_to_file("res://scenes/Level2.tscn")
	)
	game_over.menu_requested.connect(func():
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)

func _on_enemy_died(drop_pos: Vector2, enemy_name: String) -> void:
	match enemy_name:
		"Lobo":     GameManager.add_item("stone", 1)
		"Oso":      GameManager.add_item("wood", 2)
		"Oso Jefe": GameManager.add_item("crystal", 3)
	_show_float_text(drop_pos, "+" + enemy_name)

func _show_float_text(pos: Vector2, text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos - Vector2(30, 40)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color.YELLOW)
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y - 50, 0.8)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.8)
	await tw.finished
	lbl.queue_free()

func _on_level_end_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		print("[Nivel 2] ¡Llegaste al Corazón de la Bruma! Fin del demo.")
		GameManager.save_game()
		_show_win_screen()

func _show_win_screen() -> void:
	var overlay := ColorRect.new()
	overlay.size = Vector2(1280, 720)
	overlay.color = Color(0, 0, 0, 0)
	overlay.z_index = 100
	add_child(overlay)

	var win_label := Label.new()
	win_label.text = "✦ MISTHAVEN ✦\n\nLa Bruma ha sido despejada.\n¡Gracias por jugar!\n\nMadera: %d  |  Piedra: %d  |  Cristal: %d" % [
		GameManager.get_item("wood"),
		GameManager.get_item("stone"),
		GameManager.get_item("crystal"),
	]
	win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	win_label.add_theme_font_size_override("font_size", 28)
	win_label.add_theme_color_override("font_color", Color(0.9, 0.8, 1.0))
	win_label.layout_mode = 1
	win_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	win_label.z_index = 101
	add_child(win_label)
	win_label.modulate.a = 0.0

	var tw := create_tween()
	tw.tween_property(overlay, "color:a", 1.0, 1.2)
	tw.parallel().tween_property(win_label, "modulate:a", 1.0, 1.5)
	await tw.finished

	await get_tree().create_timer(4.0).timeout
	GameManager.go_to_menu()
