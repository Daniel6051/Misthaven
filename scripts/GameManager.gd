extends Node

# === INVENTARIO ===
var inventory := {
	"wood": 0,
	"stone": 0,
	"crystal": 0,
	"berries": 0,
	"mushrooms": 0,
}

# === ESTADO GLOBAL ===
var current_level := 1
var player_health := 5
var bruma_cleared := false  # Si se despejó suficiente bruma en nivel 1

signal inventory_updated
signal level_loaded(level_num: int)

func _ready() -> void:
	print("[MISTHAVEN] GameManager iniciado")

# === INVENTARIO ===
func add_item(item_type: String, amount: int) -> void:
	if inventory.has(item_type):
		inventory[item_type] += amount
		print("[Inventario] +%d %s (total: %d)" % [amount, item_type, inventory[item_type]])
		inventory_updated.emit()

func get_item(item_type: String) -> int:
	return inventory.get(item_type, 0)

func remove_item(item_type: String, amount: int) -> bool:
	if inventory.get(item_type, 0) >= amount:
		inventory[item_type] -= amount
		inventory_updated.emit()
		return true
	return false

func has_items(requirements: Dictionary) -> bool:
	for item in requirements:
		if inventory.get(item, 0) < requirements[item]:
			return false
	return true

# === NAVEGACIÓN ENTRE NIVELES ===
func go_to_level(level_num: int) -> void:
	current_level = level_num
	level_loaded.emit(level_num)
	match level_num:
		1:
			get_tree().change_scene_to_file("res://scenes/Level1.tscn")
		2:
			get_tree().change_scene_to_file("res://scenes/Level2.tscn")

func go_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

# === GUARDAR PROGRESO SIMPLE ===
func save_game() -> void:
	var save_data := {
		"inventory": inventory,
		"current_level": current_level,
		"player_health": player_health,
	}
	var file := FileAccess.open("user://savegame.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data))
		file.close()

func load_game() -> void:
	if not FileAccess.file_exists("user://savegame.json"):
		return
	var file := FileAccess.open("user://savegame.json", FileAccess.READ)
	if file:
		var data = JSON.parse_string(file.get_as_text())
		file.close()
		if data:
			inventory = data.get("inventory", inventory)
			current_level = data.get("current_level", 1)
			player_health = data.get("player_health", 5)
