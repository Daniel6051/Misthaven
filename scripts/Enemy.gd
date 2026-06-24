extends CharacterBody2D
class_name Enemy

# =====================================================================
# === CONFIGURACIÓN DEL ENEMIGO =======================================
# =====================================================================
# Todos los @export se pueden cambiar desde el Inspector de Godot
# o desde Level1.gd / Level2.gd en _setup_enemies()

@export var enemy_name: String = "Enemigo"

# --- VIDA ---
# max_health: cuántos golpes aguanta antes de morir
@export var max_health: int = 3         # 🔧 MODIFICA AQUÍ la vida máxima del enemigo

# --- VELOCIDAD DE MOVIMIENTO ---
# move_speed: velocidad en píxeles/segundo al patrullar y perseguir
@export var move_speed: float = 80.0   # 🔧 MODIFICA AQUÍ la velocidad del enemigo

# --- DAÑO DE ATAQUE ---
# attack_damage: puntos de daño que hace al jugador por golpe
@export var attack_damage: int = 1     # 🔧 MODIFICA AQUÍ el daño del enemigo

# --- RANGO DE DETECCIÓN ---
# detection_range: radio en px para detectar al jugador
@export var detection_range: float = 200.0  # 🔧 MODIFICA AQUÍ el rango de visión

# --- RANGO DE ATAQUE ---
# attack_range: distancia mínima para comenzar a atacar
@export var attack_range: float = 50.0     # 🔧 MODIFICA AQUÍ el rango de ataque

# --- COOLDOWN DE ATAQUE ---
# attack_cooldown: segundos entre ataques consecutivos
@export var attack_cooldown: float = 1.2   # 🔧 MODIFICA AQUÍ el tiempo entre ataques

# --- DROPS ---
# drop_wood / drop_stone: si el enemigo suelta recursos al morir
@export var drop_wood: bool = false        # 🔧 true = suelta madera al morir
@export var drop_stone: bool = false       # 🔧 true = suelta piedra al morir

# --- XP ---
# xp_value: experiencia que otorga al morir
@export var xp_value: int = 10            # 🔧 MODIFICA AQUÍ la XP que da al morir

# =====================================================================

# === ESTADO ===
enum State { PATROL, CHASE, ATTACK, HURT, DEAD }
var state := State.PATROL
var health: int
var attack_timer := 0.0
var patrol_dir := 1
var patrol_timer := 0.0
var knockback := Vector2.ZERO
var is_invulnerable := false
const HURT_INVULN_TIME := 0.35

# === ANIMACIONES PROCEDURALES ===
var attack_alt := false
var alert_played := false
var chase_speed_mult := 1.0

# Tiempo acumulado para oscilaciones
var _anim_time := 0.0
var _walk_time := 0.0
var _idle_time := 0.0

# Escala base del sprite (guardada al crear, nunca perdida)
var _base_scale := Vector2.ONE

# Estado interno de animación procedural
var _was_on_floor := true
var _land_squash_t := 0.0      # 0..1 timer de squash al aterrizar
var _hurt_shake_t := 0.0       # timer de sacudida por daño
var _hurt_shake_dir := 1.0
var _attack_windup_t := 0.0    # timer de anticipación de ataque
var _tween_running := false    # para no apilar tweens de alerta

# Referencia al nodo raíz visual (para rotación/offset sin mover colisión)
var _visual_pivot: Node2D = null

# === REFERENCIAS ===
var sprite: AnimatedSprite2D = null
var hp_bar_fill: ColorRect = null
var detection_zone: Area2D = null
var attack_zone: Area2D = null
var attack_hitbox: CollisionShape2D = null

const GRAVITY := 980.0
var player_ref: CharacterBody2D = null

signal enemy_died(drop_pos: Vector2, enemy_name: String)

func _ready() -> void:
	health = max_health

# Llamado desde Level1/2 después de agregar el sprite
func init_procedural_anim() -> void:
	if sprite == null:
		return
	_base_scale = sprite.scale.abs()
	# Crear un nodo pivot para rotaciones procedurales sin afectar colisión
	_visual_pivot = Node2D.new()
	_visual_pivot.name = "VisualPivot"
	# Reparentar el sprite al pivot
	var old_pos: Vector2 = sprite.position
	sprite.reparent(_visual_pivot)
	sprite.position = old_pos
	add_child(_visual_pivot)

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return

	var on_floor: bool = is_on_floor()

	# Aterrizaje: detectar cuando toca suelo
	if on_floor and not _was_on_floor:
		_on_land()
	_was_on_floor = on_floor

	if not on_floor:
		velocity.y += GRAVITY * delta

	if attack_timer > 0:
		attack_timer -= delta

	match state:
		State.PATROL:
			_patrol(delta)
		State.CHASE:
			_chase(delta)
		State.ATTACK:
			_do_attack(delta)
		State.HURT:
			_apply_knockback(delta)

	move_and_slide()
	_update_animation(delta)
	_update_procedural(delta)

# ─── ESTADO ─────────────────────────────────────────────────────────────────

func _patrol(delta: float) -> void:
	patrol_timer -= delta
	if patrol_timer <= 0:
		patrol_dir *= -1
		patrol_timer = randf_range(1.5, 3.0)

	velocity.x = patrol_dir * (move_speed * 0.5)
	if sprite:
		sprite.flip_h = patrol_dir < 0

	if is_on_wall():
		patrol_dir *= -1

	alert_played = false
	chase_speed_mult = 1.0

func _chase(_delta: float) -> void:
	if player_ref == null:
		state = State.PATROL
		return

	var dist: float = global_position.distance_to(player_ref.global_position)
	if dist > detection_range * 1.5:
		state = State.PATROL
		player_ref = null
		alert_played = false
		return

	if dist <= attack_range:
		state = State.ATTACK
		return

	if not alert_played:
		alert_played = true
		_play_alert_animation()

	# Aceleración al acercarse
	if dist < attack_range * 2.5:
		chase_speed_mult = move_toward(chase_speed_mult, 1.4, _delta * 2.0)
	else:
		chase_speed_mult = move_toward(chase_speed_mult, 1.0, _delta * 1.5)

	var dir: float = sign(player_ref.global_position.x - global_position.x)
	velocity.x = dir * move_speed * chase_speed_mult
	if sprite:
		sprite.flip_h = dir < 0

func _do_attack(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0, 400 * delta)

	if player_ref == null:
		state = State.PATROL
		return

	var dist: float = global_position.distance_to(player_ref.global_position)
	if dist > attack_range * 1.5:
		state = State.CHASE
		return

	if attack_timer <= 0:
		attack_timer = attack_cooldown
		_execute_attack()

func _execute_attack() -> void:
	var anim: String = "attack2" if attack_alt else "attack"
	attack_alt = !attack_alt

	# Windup: retroceso visual antes de golpear
	_attack_windup_t = 1.0

	if sprite:
		sprite.play(anim)
	if attack_hitbox:
		attack_hitbox.disabled = false
	if player_ref and global_position.distance_to(player_ref.global_position) <= attack_range:
		if player_ref.has_method("take_damage"):
			player_ref.take_damage(attack_damage, global_position)
	await get_tree().create_timer(0.2).timeout
	if attack_hitbox:
		attack_hitbox.disabled = true

func _apply_knockback(delta: float) -> void:
	if knockback != Vector2.ZERO:
		velocity += knockback
		knockback = knockback.move_toward(Vector2.ZERO, 600 * delta)
	else:
		state = State.CHASE if player_ref else State.PATROL

# ─── ANIMACIÓN DE SPRITES ───────────────────────────────────────────────────

func _update_animation(delta: float) -> void:
	if sprite == null:
		return
	if state == State.DEAD or state == State.ATTACK:
		return

	if state == State.HURT:
		sprite.play("hurt")
		sprite.speed_scale = 1.0
		_idle_time = 0.0
		_walk_time = 0.0
	elif state == State.CHASE or abs(velocity.x) > 10:
		# Walk speed scale proporcional a velocidad real
		var speed_ratio: float = abs(velocity.x) / (move_speed * 1.4)
		var target_scale: float = lerp(1.0, 1.9, clamp(speed_ratio, 0.0, 1.0))
		sprite.speed_scale = lerp(sprite.speed_scale, target_scale, delta * 10.0)
		if sprite.animation != "walk":
			sprite.play("walk")
		_idle_time = 0.0
	else:
		sprite.speed_scale = lerp(sprite.speed_scale, 1.0, delta * 5.0)
		if sprite.animation != "idle":
			sprite.play("idle")

# ─── ANIMACIONES PROCEDURALES (squash, lean, bounce, shake) ─────────────────

func _update_procedural(delta: float) -> void:
	if sprite == null or _visual_pivot == null:
		return
	if state == State.DEAD:
		return

	_anim_time += delta
	var spd: float = abs(velocity.x)

	# ── Squash & Stretch al aterrizar ──
	if _land_squash_t > 0.0:
		_land_squash_t = max(0.0, _land_squash_t - delta * 5.5)

	# ── Shake por daño ──
	if _hurt_shake_t > 0.0:
		_hurt_shake_t = max(0.0, _hurt_shake_t - delta * 8.0)

	# ── Windup de ataque ──
	if _attack_windup_t > 0.0:
		_attack_windup_t = max(0.0, _attack_windup_t - delta * 6.0)

	# ── Calcular escala final ──
	var scale_x: float = _base_scale.x
	var scale_y: float = _base_scale.y

	# Squash al aterrizar
	if _land_squash_t > 0.0:
		var sq: float = sin(_land_squash_t * PI)
		scale_x *= 1.0 + sq * 0.28   # se ensancha
		scale_y *= 1.0 - sq * 0.22   # se achata

	# Bounce vertical al caminar (rebote de pasos)
	if spd > 8.0 and is_on_floor() and state != State.HURT:
		_walk_time += delta * (spd / move_speed) * 14.0
		var bounce_amt: float = clamp(spd / (move_speed * 1.4), 0.0, 1.0)
		var bounce: float = abs(sin(_walk_time)) * bounce_amt
		# Squash en el piso, stretch en el aire del paso
		scale_y *= 1.0 + bounce * 0.10
		scale_x *= 1.0 - bounce * 0.07
	else:
		_walk_time = 0.0

	# Respiración en idle
	if state == State.PATROL and spd < 10.0:
		_idle_time += delta
		var breath: float = sin(_idle_time * 2.2) * 0.018
		scale_y *= 1.0 + breath
		scale_x *= 1.0 - breath * 0.5

	# Windup de ataque: retroceso de escala (se comprime antes de golpear)
	if _attack_windup_t > 0.0:
		var w: float = sin(_attack_windup_t * PI)
		scale_x *= 1.0 - w * 0.20
		scale_y *= 1.0 + w * 0.20

	# Aplicar escala respetando flip
	var flip_sign: float = -1.0 if sprite.flip_h else 1.0
	sprite.scale = Vector2(scale_x * flip_sign, scale_y)

	# ── Inclinación (lean) al correr ──
	var target_rot: float = 0.0
	if state == State.CHASE and spd > 15.0 and is_on_floor():
		# CORRECCIÓN: tipo float explícito para evitar error de inferencia Variant
		var lean_ratio: float = clamp(spd / (move_speed * 1.4), 0.0, 1.0)
		var lean_dir: float = sign(velocity.x)
		target_rot = lean_dir * lean_ratio * 0.18   # ~10° máximo
	_visual_pivot.rotation = lerp(_visual_pivot.rotation, target_rot, delta * 8.0)

	# ── Offset vertical por bounce (el pivot sube/baja) ──
	var vert_offset: float = 0.0
	if spd > 8.0 and is_on_floor() and state != State.HURT:
		var bounce_ratio: float = clamp(spd / (move_speed * 1.4), 0.0, 1.0)
		vert_offset = -abs(sin(_walk_time)) * bounce_ratio * 4.0
	_visual_pivot.position.y = lerp(_visual_pivot.position.y, vert_offset, delta * 14.0)

	# ── Sacudida horizontal por daño ──
	if _hurt_shake_t > 0.0:
		var shake_amt: float = _hurt_shake_t * 6.0
		_visual_pivot.position.x = sin(_anim_time * 60.0) * shake_amt * _hurt_shake_dir
	else:
		_visual_pivot.position.x = lerp(_visual_pivot.position.x, 0.0, delta * 18.0)

func _on_land() -> void:
	# Squash al tocar el suelo después de un salto/caída
	_land_squash_t = 1.0

# ─── ALERTA AL DETECTAR ─────────────────────────────────────────────────────

func _play_alert_animation() -> void:
	if sprite == null or _tween_running:
		return
	_tween_running = true

	# Flash amarillo
	sprite.modulate = Color(1.0, 1.0, 0.2)
	await get_tree().create_timer(0.07).timeout
	if not is_instance_valid(sprite):
		_tween_running = false
		return
	sprite.modulate = Color.WHITE

	# "Pop" de escala: el pivot se agranda y vuelve
	if _visual_pivot:
		var tw := create_tween()
		tw.tween_property(_visual_pivot, "scale", Vector2(1.3, 0.75), 0.07)
		tw.tween_property(_visual_pivot, "scale", Vector2(0.85, 1.3), 0.08)
		tw.tween_property(_visual_pivot, "scale", Vector2(1.0, 1.0), 0.12)
		await tw.finished

	_tween_running = false

# ─── DAÑO Y MUERTE ──────────────────────────────────────────────────────────

func take_damage(amount: int, source_pos: Vector2) -> void:
	if state == State.DEAD or is_invulnerable:
		return
	is_invulnerable = true
	health -= amount
	state = State.HURT

	var dir: Vector2 = (global_position - source_pos).normalized()
	knockback = dir * 300.0

	# Sacudida procedural
	_hurt_shake_t = 1.0
	_hurt_shake_dir = sign(dir.x) if dir.x != 0 else 1.0

	# Flash rojo
	if sprite:
		sprite.modulate = Color(1.0, 0.25, 0.25)
	await get_tree().create_timer(0.08).timeout
	if is_instance_valid(sprite):
		sprite.modulate = Color.WHITE

	_update_hp_bar()

	if health <= 0:
		_die()
		return

	if player_ref:
		state = State.CHASE
	await get_tree().create_timer(HURT_INVULN_TIME - 0.08).timeout
	is_invulnerable = false

func _update_hp_bar() -> void:
	if hp_bar_fill == null:
		return
	var pct: float = clamp(float(health) / float(max_health), 0.0, 1.0)
	var full_w: float = hp_bar_fill.get_meta("full_width", 44.0)
	hp_bar_fill.size.x = full_w * pct
	if pct > 0.6:
		hp_bar_fill.color = Color(0.2, 0.85, 0.2)
	elif pct > 0.3:
		hp_bar_fill.color = Color(0.95, 0.75, 0.1)
	else:
		hp_bar_fill.color = Color(0.95, 0.15, 0.15)

func _die() -> void:
	state = State.DEAD
	if sprite:
		sprite.speed_scale = 1.0
		sprite.play("death")

	# Animación de muerte procedural: girar y hundirse
	if _visual_pivot:
		var face_sign: float = -1.0 if (sprite and sprite.flip_h) else 1.0
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_visual_pivot, "rotation", face_sign * 1.4, 0.5)
		tw.tween_property(_visual_pivot, "position:y", 30.0, 0.6)
		tw.tween_property(sprite, "modulate:a", 0.0, 0.55)

	enemy_died.emit(global_position, enemy_name)
	await get_tree().create_timer(0.65).timeout
	queue_free()

# ─── SEÑALES ────────────────────────────────────────────────────────────────

func _on_detection_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_ref = body
		if state == State.PATROL:
			state = State.CHASE

func _on_detection_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		if state != State.DEAD:
			state = State.PATROL
		player_ref = null
		alert_played = false
