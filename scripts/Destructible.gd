extends StaticBody2D
class_name Destructible

# === CONFIGURACIÓN ===
@export_enum("tree", "rock", "crystal") var type: String = "tree"
@export var max_hits: int = 3
@export var drop_item: String = "wood"  # "wood", "stone", "crystal"
@export var drop_amount: int = 2

# === ESTADO ===
var hits_remaining: int
var is_broken := false

# === REFERENCIAS ===
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var collision: CollisionShape2D = $CollisionShape2D

signal item_dropped(item_type: String, amount: int, pos: Vector2)

func _ready() -> void:
	hits_remaining = max_hits
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	sprite.play("idle")

func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_attack") and not is_broken:
		take_hit()

func take_hit() -> void:
	hits_remaining -= 1

	# Shake effect
	_shake()

	# Change frame based on damage
	var frame_index := max_hits - hits_remaining
	var anim_name := "damaged_%d" % frame_index
	if sprite.sprite_frames.has_animation(anim_name):
		sprite.play(anim_name)

	if hits_remaining <= 0:
		_break()

func _shake() -> void:
	var original_pos := position
	for i in 4:
		position = original_pos + Vector2(randf_range(-3, 3), randf_range(-2, 2))
		await get_tree().create_timer(0.04).timeout
	position = original_pos

func _break() -> void:
	is_broken = true
	sprite.play("break")
	collision.disabled = true
	hurtbox.monitoring = false

	# Emit drops
	item_dropped.emit(drop_item, drop_amount, global_position)

	await get_tree().create_timer(0.5).timeout
	queue_free()
