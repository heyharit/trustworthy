class_name Player
extends CharacterBody2D
## Player — Snappy, responsive arcade character controller.
## Built for instantaneous game feel like Level Devil.

const SPEED := 320.0
const JUMP_VELOCITY := -540.0
const BASE_GRAVITY := 1500.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.10

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _facing_dir: float = 1.0
var _is_dead: bool = false

# Gravity direction: 1.0 = normal (down), -1.0 = inverted (up)
var gravity_direction: float = 1.0

# Visual squash & stretch
var _scale_tween: Tween

@onready var visual: Node2D = $Visual

func _ready() -> void:
	add_to_group("player")

func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	# Gravity & Ground Check
	var effective_gravity := BASE_GRAVITY * gravity_direction
	var on_ground := is_on_floor()

	if on_ground:
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer -= delta
		velocity.y += effective_gravity * delta

	_jump_buffer_timer -= delta

	# Jump input
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = JUMP_VELOCITY * gravity_direction
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		GameManager.play_sound("jump")
		_apply_squash_stretch(Vector2(0.8, 1.35))

	# Variable jump height cut
	if Input.is_action_just_released("jump"):
		if (gravity_direction > 0.0 and velocity.y < 0.0) or (gravity_direction < 0.0 and velocity.y > 0.0):
			velocity.y *= 0.5

	# Horizontal movement
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		velocity.x = dir * SPEED
		_facing_dir = 1.0 if dir > 0.0 else -1.0
		visual.scale.x = abs(visual.scale.x) * _facing_dir
	else:
		velocity.x = 0.0

	up_direction = Vector2.UP if gravity_direction > 0.0 else Vector2.DOWN
	move_and_slide()

	# Void bounds check
	if position.y > 760.0 or position.y < -80.0:
		die("FELL INTO THE MUNICIPAL VOID")

	# Oath Stamp input
	if Input.is_action_just_pressed("oath_seal"):
		fire_oath_stamp()

func fire_oath_stamp() -> void:
	GameManager.play_sound("seal")
	_apply_squash_stretch(Vector2(1.35, 0.75))
	_trigger_screen_shake(5.0)

	# Check for stampable targets in front or nearby
	var targets := get_tree().get_nodes_in_group("stampable")
	var hit := false
	for t in targets:
		if is_instance_valid(t) and t is Node2D:
			var dist := global_position.distance_to(t.global_position)
			if dist < 220.0: # Close range tactile stamp!
				if t.has_method("on_stamped"):
					t.on_stamped(self)
					hit = true

	# Also trigger any legacy traps in range
	var traps := get_tree().get_nodes_in_group("traps")
	for tr in traps:
		if is_instance_valid(tr) and tr is Node2D and not tr.get("is_sealed"):
			var d := global_position.distance_to(tr.global_position)
			if d < 350.0:
				if tr.has_method("apply_seal"):
					tr.apply_seal(self)
					hit = true

	# Spawn visual stamp effect in front of player
	_spawn_stamp_vfx(global_position + Vector2(_facing_dir * 30, 0))

func invert_gravity() -> void:
	gravity_direction *= -1.0
	velocity.y = -220.0 * gravity_direction
	visual.scale.y = -visual.scale.y
	GameManager.play_sound("bounce")
	_trigger_screen_shake(8.0)

func _trigger_screen_shake(strength: float = 6.0) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		var orig := cam.offset
		var t := create_tween()
		t.tween_property(cam, "offset", Vector2(randf_range(-strength, strength), randf_range(-strength, strength)), 0.04)
		t.tween_property(cam, "offset", orig, 0.04)

func _spawn_stamp_vfx(target_pos: Vector2) -> void:
	var vfx := Node2D.new()
	vfx.global_position = target_pos
	get_parent().add_child(vfx)

	var ring := ColorRect.new()
	ring.size = Vector2(30, 30)
	ring.position = Vector2(-15, -15)
	ring.color = Color(1.0, 0.85, 0.2, 0.8)
	vfx.add_child(ring)

	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(vfx, "scale", Vector2(1.8, 1.8), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(vfx, "modulate:a", 0.0, 0.15)
	t.chain().tween_callback(vfx.queue_free)

func _apply_squash_stretch(s: Vector2) -> void:
	if visual:
		visual.scale = Vector2(s.x * _facing_dir, s.y * (1.0 if gravity_direction > 0.0 else -1.0))
		if _scale_tween:
			_scale_tween.kill()
		_scale_tween = create_tween()
		var target_scale := Vector2(_facing_dir, 1.0 if gravity_direction > 0.0 else -1.0)
		_scale_tween.tween_property(visual, "scale", target_scale, 0.14)

func die(reason: String = "BREACH OF CONTRACT") -> void:
	if _is_dead:
		return
	_is_dead = true
	set_physics_process(false)
	visible = false

	_spawn_splat_particles()
	GameManager.trigger_death(reason)

func _spawn_splat_particles() -> void:
	var container := Node2D.new()
	container.global_position = global_position
	get_parent().add_child(container)

	for i in range(14):
		var drop := ColorRect.new()
		drop.size = Vector2(7, 7)
		drop.color = Color(0.1, 0.1, 0.12, 1.0)
		drop.position = Vector2(-3.5, -3.5)
		container.add_child(drop)

		var angle: float = randf() * TAU
		var spd: float = randf_range(90.0, 280.0)
		var dest := Vector2(cos(angle), sin(angle)) * spd

		var t := create_tween()
		t.set_parallel(true)
		t.tween_property(drop, "position", dest, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(drop, "modulate:a", 0.0, 0.4).set_delay(0.08)

	var timer := create_tween()
	timer.tween_interval(0.5)
	timer.tween_callback(container.queue_free)
