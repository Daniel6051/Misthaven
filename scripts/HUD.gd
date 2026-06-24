extends CanvasLayer

@onready var hearts_container: HBoxContainer = $HeartContainer
@onready var wood_label: Label = $InventoryPanel/VBox/WoodLabel
@onready var stone_label: Label = $InventoryPanel/VBox/StoneLabel
@onready var crystal_label: Label = $InventoryPanel/VBox/CrystalLabel
@onready var inventory_panel: PanelContainer = $InventoryPanel
@onready var hint_label: Label = $HintLabel

var heart_full_color := Color(0.9, 0.2, 0.2)
var heart_empty_color := Color(0.3, 0.3, 0.3)
var max_hearts := 5
var heart_labels: Array = []

func _ready() -> void:
	_build_hearts()
	_update_inventory()
	GameManager.inventory_updated.connect(_update_inventory)
	# Show control hint briefly
	hint_label.text = "← → Mover  |  ESPACIO Saltar  |  SHIFT Correr  |  Z / Click Atacar"
	await get_tree().create_timer(4.0).timeout
	if hint_label:
		hint_label.visible = false

func _build_hearts() -> void:
	for child in hearts_container.get_children():
		child.queue_free()
	heart_labels.clear()

	for i in max_hearts:
		var lbl := Label.new()
		lbl.text = "♥"
		lbl.add_theme_font_size_override("font_size", 28)
		lbl.add_theme_color_override("font_color", heart_full_color)
		hearts_container.add_child(lbl)
		heart_labels.append(lbl)

func update_health(new_health: int) -> void:
	for i in heart_labels.size():
		var color := heart_full_color if i < new_health else heart_empty_color
		heart_labels[i].add_theme_color_override("font_color", color)

func _update_inventory() -> void:
	wood_label.text   = "🪵 Madera: %d" % GameManager.get_item("wood")
	stone_label.text  = "🪨 Piedra: %d" % GameManager.get_item("stone")
	crystal_label.text = "💠 Cristal: %d" % GameManager.get_item("crystal")

func show_pickup_message(text: String) -> void:
	hint_label.text = text
	hint_label.visible = true
	await get_tree().create_timer(2.0).timeout
	if hint_label:
		hint_label.visible = false
