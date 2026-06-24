extends Node2D

@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Camera2D
@onready var hud = $HUD
@onready var enemies_node: Node2D = $Enemies
@onready var collectibles_node: Node2D = $Collectibles

func _ready() -> void:
	# Conectar cámara al jugador
	camera.reparent(player)
	camera.position = Vector2(0, -40)

	# Fondo mejorado con parallax
	_setup_background()

	# Conectar señales del jugador
	player.health_changed.connect(_on_player_health_changed)
	player.player_died.connect(_on_player_died)
	player.add_to_group("player")
	player.get_node("AttackArea").add_to_group("player_attack")

	# Configurar enemigos
	_setup_enemies()

	# Configurar HUD
	_setup_hud()

	# Música de fondo (placeholder)
	print("[Nivel 1] Aldenveil cargado. ¡Que empiece la aventura!")
	_spawn_exit_portal()
	_setup_kill_zone()

	# Conectar el trigger de fin de nivel
	var level_end: Area2D = $LevelEndTrigger
	if level_end:
		level_end.body_entered.connect(_on_level_end_entered)

	# Quitar la pared de la bruma para que el jugador pueda pasar
	var bruma_door = get_node_or_null("Platforms/BrumaDoor")
	if bruma_door:
		bruma_door.queue_free()

func _setup_kill_zone() -> void:
	# Zona de muerte debajo del mapa
	# Hay un hueco entre x=1200 y x=1300 — si el jugador cae ahí, muere
	var kill_area := Area2D.new()
	kill_area.name = "KillZone"
	var kill_shape := CollisionShape2D.new()
	var kill_rect := RectangleShape2D.new()
	kill_rect.size = Vector2(6400, 200)
	kill_shape.shape = kill_rect
	kill_area.add_child(kill_shape)
	kill_area.position = Vector2(1600, 900)
	add_child(kill_area)
	kill_area.body_entered.connect(func(body: Node2D) -> void:
		if body.is_in_group("player"):
			if body.global_position.x > 1150 and body.global_position.x < 1350:
				if body.has_method("take_damage"):
					body.take_damage(body.health, body.global_position)
			else:
				body.velocity = Vector2.ZERO
				body.position = Vector2(120, 630)
	)

func _setup_background() -> void:
	# Ocultar SOLO la imagen del cielo estático, pero dejar los árboles (Background)
	var static_sky = get_node_or_null("Background/Sky")
	if static_sky:
		static_sky.visible = false

	# CanvasLayer para el fondo (siempre en pantalla, no afectado por cámara)
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	# NO usar follow_viewport para que cubra toda la pantalla siempre
	bg_layer.follow_viewport_enabled = false
	add_child(bg_layer)

	# Control raíz que ocupa toda la pantalla
	var root_ctrl := Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(root_ctrl)

	# Cielo de fondo (azul noche profundo)
	var sky := ColorRect.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.color = Color(0.08, 0.06, 0.18)
	root_ctrl.add_child(sky)

	# Gradiente de horizonte violeta
	var horizon := ColorRect.new()
	horizon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	horizon.custom_minimum_size = Vector2(0, 260)
	horizon.size_flags_vertical = Control.SIZE_SHRINK_END
	horizon.color = Color(0.18, 0.10, 0.28, 0.85)
	root_ctrl.add_child(horizon)

	# Luna con emoji
	var moon_lbl := Label.new()
	moon_lbl.text = "🌙"
	moon_lbl.add_theme_font_size_override("font_size", 52)
	moon_lbl.position = Vector2(860, 55)
	root_ctrl.add_child(moon_lbl)

	# Estrellas dispersas
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 40:
		var star := ColorRect.new()
		var sz := rng.randf_range(1.5, 3.5)
		star.size = Vector2(sz, sz)
		star.position = Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 400))
		star.color = Color(1.0, 1.0, 1.0, rng.randf_range(0.4, 0.9))
		root_ctrl.add_child(star)

	# Niebla en el suelo
	var fog := ColorRect.new()
	fog.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fog.custom_minimum_size = Vector2(0, 120)
	fog.color = Color(0.65, 0.55, 0.90, 0.22)
	root_ctrl.add_child(fog)

	# Textura de cielo semitransparente encima
	var sky_tex_node := TextureRect.new()
	sky_tex_node.texture = load("res://assets/sprites/bg_sky.png")
	sky_tex_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sky_tex_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky_tex_node.modulate = Color(1.0, 1.0, 1.0, 0.55)
	root_ctrl.add_child(sky_tex_node)

func _setup_hud() -> void:
	# Construir corazones
	var heart_container = hud.get_node("HeartContainer")
	for i in 5:
		var lbl := Label.new()
		lbl.text = "♥"
		lbl.add_theme_font_size_override("font_size", 26)
		lbl.add_theme_color_override("font_color", Color(0.9, 0.2, 0.2))
		heart_container.add_child(lbl)

	# Actualizar inventario
	GameManager.inventory_updated.connect(_update_hud_inventory)
	_update_hud_inventory()

	# Hint de controles — usamos Timer de nodo para no dejar corutinas huérfanas
	var hint = hud.get_node("HintLabel")
	hint.text = "← → Mover  |  ESPACIO Saltar  |  SHIFT Correr  |  Z / Click Atacar"
	hint.visible = true
	var hint_timer := Timer.new()
	hint_timer.wait_time = 5.0
	hint_timer.one_shot = true
	add_child(hint_timer)
	hint_timer.timeout.connect(func():
		if is_instance_valid(hint):
			hint.visible = false
		hint_timer.queue_free()
	)
	hint_timer.start()

func _update_hud_inventory() -> void:
	hud.get_node("InventoryPanel/VBox/WoodLabel").text   = "🪵 Madera: %d" % GameManager.get_item("wood")
	hud.get_node("InventoryPanel/VBox/StoneLabel").text  = "🪨 Piedra: %d" % GameManager.get_item("stone")
	hud.get_node("InventoryPanel/VBox/CrystalLabel").text = "💠 Cristal: %d" % GameManager.get_item("crystal")

func _setup_enemies() -> void:
	var enemy_configs := [
		{"node": "Fox1",  "name": "Zorro",  "health": 2, "speed": 90.0,  "damage": 1, "range": 180.0, "xp": 5},
		{"node": "Fox2",  "name": "Zorro",  "health": 2, "speed": 90.0,  "damage": 1, "range": 180.0, "xp": 5},
		{"node": "Bear1", "name": "Oso",    "health": 5, "speed": 60.0,  "damage": 2, "range": 150.0, "xp": 15},
		{"node": "Wolf1", "name": "Lobo",   "health": 3, "speed": 110.0, "damage": 1, "range": 200.0, "xp": 10},
		{"node": "Wolf2", "name": "Lobo",   "health": 3, "speed": 110.0, "damage": 1, "range": 200.0, "xp": 10},
	]

	for cfg in enemy_configs:
		var enemy: Enemy = enemies_node.get_node_or_null(cfg.node)
		if enemy == null:
			continue
		enemy.enemy_name  = cfg.name
		enemy.max_health  = cfg.health
		enemy.move_speed  = cfg.speed
		enemy.attack_damage = cfg.damage
		enemy.detection_range = cfg.range
		enemy.xp_value    = cfg.xp
		enemy.add_to_group("enemies")
		enemy.enemy_died.connect(_on_enemy_died)
		_build_enemy_visuals(enemy, cfg.name)

func _build_enemy_visuals(enemy: Enemy, type: String) -> void:
	# Configuración visual según tipo
	var visual_cfg := {}
	match type:
		"Zorro":
			visual_cfg = {"scale": Vector2(4.0, 4.0), "pos_y": -24, "color": Color.WHITE, "frames": _build_enemy_frames_animal("fox", "Fox")}
		"Lobo":
			visual_cfg = {"scale": Vector2(4.2, 4.2), "pos_y": -25, "color": Color.WHITE, "frames": _build_enemy_frames_animal("wolf", "Wolf")}
		"Oso":
			visual_cfg = {"scale": Vector2(5.0, 5.0), "pos_y": -30, "color": Color.WHITE, "frames": _build_enemy_frames_animal("bear", "Bear")}
		_:
			visual_cfg = {"scale": Vector2(4.0, 4.0), "pos_y": -24, "color": Color.WHITE, "frames": _build_enemy_frames_animal("fox", "Fox")}

	# AnimatedSprite2D con sprites reales de animales (32 Rogues)
	var spr := AnimatedSprite2D.new()
	spr.name = "EnemySprite"
	spr.sprite_frames = visual_cfg["frames"]
	spr.scale = visual_cfg["scale"]
	spr.position = Vector2(0, visual_cfg["pos_y"])
	spr.modulate = visual_cfg["color"]
	spr.play("idle")
	enemy.add_child(spr)
	enemy.sprite = spr

	# Inicializar animaciones procedurales (pivot, base_scale, etc.)
	enemy.init_procedural_anim()

	# Label con nombre
	var lbl := Label.new()
	lbl.text = type
	lbl.position = Vector2(-20, -85)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	enemy.add_child(lbl)

	# Barra de vida — fondo oscuro + relleno verde proporcional
	var hp_bg := ColorRect.new()
	hp_bg.name = "HPBarBG"
	hp_bg.size = Vector2(44, 6)
	hp_bg.position = Vector2(-22, -74)
	hp_bg.color = Color(0.1, 0.1, 0.1, 0.85)
	enemy.add_child(hp_bg)

	var hp_bar := ColorRect.new()
	hp_bar.name = "HPBar"
	hp_bar.size = Vector2(44, 6)
	hp_bar.position = Vector2(-22, -74)
	hp_bar.color = Color(0.2, 0.85, 0.2)
	hp_bar.set_meta("full_width", 44.0)
	enemy.add_child(hp_bar)
	enemy.hp_bar_fill = hp_bar

	# Collision ajustada al personaje real (Orc: rows 42-56, feet row 56)
	# scale≈4.0: sprite_pos=-24, col_center=-28, half_h=28
	var col := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 14
	shape.height = 28
	col.shape = shape
	col.position = Vector2(0, -28)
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
	atk_shape.radius = 55.0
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
	hurt_shape.radius = 16
	hurt_shape.height = 30
	hurt_col.shape = hurt_shape
	hurt_col.position = Vector2(0, -28)
	hurt.add_child(hurt_col)
	enemy.add_child(hurt)
	hurt.area_entered.connect(func(area):
		if area.is_in_group("player_attack"):
			enemy.take_damage(1, area.global_position)
	)

func _build_enemy_frames_animal(folder: String, prefix: String) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")

	# Animaciones base del spritesheet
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

	# "run" — reutiliza frames de walk pero en orden alternado para simular sprint
	# (frames 0,1,2,3,4,5 → 0,2,4,1,3,5 = zancada más dinámica)
	var walk_tex: Texture2D = load("res://assets/sprites/%s/%s-Walk.png" % [folder, prefix])
	var walk_frames := 6
	var wfw: int = walk_tex.get_width() / walk_frames
	var wfh: int = walk_tex.get_height()
	sf.add_animation("run")
	sf.set_animation_speed("run", 16)
	sf.set_animation_loop("run", true)
	var run_order := [0, 2, 4, 1, 3, 5]
	for fi in run_order:
		var atlas := AtlasTexture.new()
		atlas.atlas = walk_tex
		atlas.region = Rect2(fi * wfw, 0, wfw, wfh)
		sf.add_frame("run", atlas)

	# "idle_blink" — primeros 2 frames de idle + último frame más largo (pausa)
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
		# Último frame dura más (duración 0.4s vs 0.2s por defecto)
		var dur := 0.4 if fi == idle_frames - 1 else 0.15
		sf.add_frame("idle_blink", atlas, dur)

	return sf

func _on_player_health_changed(new_health: int) -> void:
	var hearts = hud.get_node("HeartContainer").get_children()
	for i in hearts.size():
		var color = Color(0.9, 0.2, 0.2) if i < new_health else Color(0.3, 0.3, 0.3)
		hearts[i].add_theme_color_override("font_color", color)

func _on_player_died() -> void:
	print("[Nivel 1] El jugador murió. Mostrando pantalla de derrota...")
	_show_game_over()

func _show_game_over() -> void:
	var game_over = preload("res://scripts/GameOverScreen.gd").new()
	add_child(game_over)
	game_over.restart_requested.connect(func():
		get_tree().change_scene_to_file("res://scenes/Level1.tscn")
	)
	game_over.menu_requested.connect(func():
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)

func _on_enemy_died(drop_pos: Vector2, enemy_name: String) -> void:
	# Dar recursos según tipo de enemigo
	match enemy_name:
		"Zorro":  GameManager.add_item("wood", 1)
		"Oso":    GameManager.add_item("wood", 3)
		"Lobo":   GameManager.add_item("stone", 1)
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
		print("[Nivel 1] ¡Llegaste a La Bruma! Cargando Nivel 2...")
		GameManager.save_game()
		# Fade to black
		var overlay := ColorRect.new()
		overlay.size = Vector2(1280, 720)
		overlay.color = Color(0, 0, 0, 0)
		overlay.z_index = 100
		add_child(overlay)
		var tw := create_tween()
		tw.tween_property(overlay, "color:a", 1.0, 0.8)
		await tw.finished
		GameManager.go_to_level(2)

func _spawn_exit_portal() -> void:
	# Crea un portal visual en la zona de salida
	var portal_lbl := Label.new()
	portal_lbl.text = "✦ ZONA 2 ✦"
	portal_lbl.position = Vector2(2840, 420)
	portal_lbl.add_theme_font_size_override("font_size", 22)
	portal_lbl.add_theme_color_override("font_color", Color(0.9, 0.8, 0.4))
	add_child(portal_lbl)
	# Efecto de parpadeo
	var tw := create_tween().set_loops()
	tw.tween_property(portal_lbl, "modulate:a", 0.3, 0.7)
	tw.tween_property(portal_lbl, "modulate:a", 1.0, 0.7)
