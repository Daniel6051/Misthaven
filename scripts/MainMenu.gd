extends Control

func _ready() -> void:
	# Animación de entrada
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 1.2)

func _on_play_pressed() -> void:
	# Fade out y cargar nivel 1
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	GameManager.go_to_level(1)

func _on_quit_pressed() -> void:
	get_tree().quit()

func _input(event: InputEvent) -> void:
	# Enter también inicia el juego
	if event.is_action_pressed("ui_accept"):
		_on_play_pressed()
