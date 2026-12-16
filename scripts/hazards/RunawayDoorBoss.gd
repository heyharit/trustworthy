class_name RunawayDoorBoss
extends CharacterBody2D
## RunawayDoorBoss — The iconic fleeing municipal exit door.
## Tosses rolling document boxes, charges like a bull, crashes into walls,
## gets stunned, and can be stamped to unlock!

enum State {
	IDLE,
	FLEEING,
	CHARGING,
	STUNNED,
	UNLOCKED
}

var current_state: State = State.IDLE
var _toss_timer: float = 0.0
var _stun_timer: float = 0.0
var _facing_dir: float = 1.0

@onready var exit_door: Area2D = $ExitDoor
@onready var hit_box: Area2D = $HitBox

func _ready() -> void:
	add_to_group("stampable")
	if hit_box:
		hit_box.body_entered.connect(_on_hit_box_entered)
	if exit_door:
		exit_door.monitoring = false
		exit_door.visible = false

func _physics_process(delta: float) -> void:
	match current_state:
		State.IDLE:
			var player := get_tree().get_first_node_in_group("player") as Node2D
			if player and global_position.distance_to(player.global_position) < 260.0:
				current_state = State.FLEEING
				GameManager.play_sound("troll")

		State.FLEEING:
			velocity.x = 280.0
			_facing_dir = 1.0
			move_and_slide()

			# Toss rolling file boxes behind!
			_toss_timer += delta
			if _toss_timer > 0.75:
				_toss_timer = 0.0
				_spawn_rolling_box()

			# Reach right barrier
			if position.x > 1060.0:
				position.x = 1060.0
				_start_charging()

		State.CHARGING:
			velocity.x = -420.0 # Fast bull rush left!
			_facing_dir = -1.0
			move_and_slide()

			# Crashes into left wall
			if position.x < 180.0:
				position.x = 180.0
				_crash_and_stun()

		State.STUNNED:
			velocity = Vector2.ZERO
			_stun_timer -= delta
			if _stun_timer <= 0.0:
				# Recovers and charges again if not stamped!
				current_state = State.FLEEING

		State.UNLOCKED:
			velocity = Vector2.ZERO

	queue_redraw()

func _start_charging() -> void:
	current_state = State.CHARGING
	GameManager.play_sound("troll")

func _crash_and_stun() -> void:
	current_state = State.STUNNED
	_stun_timer = 4.0
	GameManager.play_sound("seal")
	var cam := get_viewport().get_camera_2d()
	if cam:
		var orig := cam.offset
		var t := create_tween()
		t.tween_property(cam, "offset", Vector2(randf_range(-8, 8), randf_range(-8, 8)), 0.05)
		t.tween_property(cam, "offset", orig, 0.05)

func _spawn_rolling_box() -> void:
	var box_scene := load("res://scenes/hazards/RollingBox.tscn")
	if box_scene:
		var box = box_scene.instantiate() as Node2D
		box.global_position = global_position + Vector2(-30, -10)
		get_parent().add_child(box)

func _on_hit_box_entered(body: Node2D) -> void:
	if current_state in [State.FLEEING, State.CHARGING]:
		if body.is_in_group("player") and body.has_method("die"):
			body.die("TRAMPLED BY ESCAPING DOORWAY")

func on_stamped(player: Node2D) -> void:
	if current_state == State.STUNNED or current_state == State.IDLE:
		current_state = State.UNLOCKED
		GameManager.play_sound("win")
		if exit_door:
			exit_door.monitoring = true
			exit_door.visible = true

func _draw() -> void:
	var rect := Rect2(-22, -68, 44, 68)
	var col := Color(0.78, 0.62, 0.22, 1.0) if current_state == State.UNLOCKED else Color(0.88, 0.35, 0.20, 1.0)
	draw_rect(rect, col)
	draw_rect(Rect2(-17, -63, 34, 58), Color(0.14, 0.12, 0.10, 1.0))
	draw_circle(Vector2(12 * _facing_dir, -34), 3.5, Color(1.0, 0.9, 0.4, 1.0))

	if current_state in [State.FLEEING, State.CHARGING]:
		# Fast running cartoon stick legs
		var leg_offset: float = sin(Time.get_ticks_msec() * 0.04) * 10.0
		draw_line(Vector2(-10, 0), Vector2(-15 + leg_offset, 14), Color.BLACK, 4.0)
		draw_line(Vector2(10, 0), Vector2(15 - leg_offset, 14), Color.BLACK, 4.0)
		# Panicked cartoon eyes
		draw_circle(Vector2(-6 * _facing_dir, -45), 5.0, Color.WHITE)
		draw_circle(Vector2(6 * _facing_dir, -45), 5.0, Color.WHITE)
		draw_circle(Vector2(-4 * _facing_dir, -45), 2.5, Color.BLACK)
		draw_circle(Vector2(8 * _facing_dir, -45), 2.5, Color.BLACK)
	elif current_state == State.STUNNED:
		# Dizzy stars spinning overhead
		for i in range(3):
			var a: float = Time.get_ticks_msec() * 0.005 + (i * TAU / 3.0)
			var sx: float = cos(a) * 20.0
			var sy: float = -80.0 + sin(a) * 6.0
			draw_circle(Vector2(sx, sy), 3.5, Color(1.0, 0.9, 0.2, 1.0))
	elif current_state == State.UNLOCKED:
		# Glowing radiant exit archway
		draw_rect(Rect2(-14, -60, 28, 60), Color(0.3, 0.85, 1.0, 0.8))
