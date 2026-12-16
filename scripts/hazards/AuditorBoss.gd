class_name AuditorBoss
extends CharacterBody2D
## AuditorBoss — The grand final encounter of TRUSTWORTHY.
## Attacks with desk shockwaves and gavel slams. Counter-stampable to defeat!

enum State {
	PREPARING,
	SHOCKWAVE_ATTACK,
	GAVEL_WINDUP,
	GAVEL_SLAM,
	DEFEATED
}

var current_state: State = State.PREPARING
var _attack_timer: float = 0.0
var _gavel_angle: float = 0.0

@onready var hit_box: Area2D = $HitBox

func _ready() -> void:
	add_to_group("stampable")
	if hit_box:
		hit_box.body_entered.connect(_on_hit_box_entered)
	var exit := get_parent().get_node_or_null("ExitDoor") as ExitDoor
	if exit:
		exit.is_locked = true

func _physics_process(delta: float) -> void:
	match current_state:
		State.PREPARING:
			_attack_timer += delta
			var player := get_tree().get_first_node_in_group("player") as Node2D
			if player and global_position.distance_to(player.global_position) < 180.0:
				# Player is close -> prepare Gavel Smash!
				current_state = State.GAVEL_WINDUP
				_attack_timer = 0.0
			elif _attack_timer > 2.2:
				# Distance attack -> fire floor shockwave!
				_attack_timer = 0.0
				_fire_shockwave()

		State.GAVEL_WINDUP:
			_attack_timer += delta
			_gavel_angle = lerpf(_gavel_angle, -PI * 0.45, delta * 8.0) # Raise gavel high
			if _attack_timer > 0.65:
				current_state = State.GAVEL_SLAM
				_attack_timer = 0.0
				GameManager.play_sound("troll")

		State.GAVEL_SLAM:
			_attack_timer += delta
			_gavel_angle = lerpf(_gavel_angle, PI * 0.35, delta * 18.0) # Fast downward smash!
			if _attack_timer > 0.5:
				current_state = State.PREPARING
				_attack_timer = 0.0
				_gavel_angle = 0.0

		State.DEFEATED:
			_gavel_angle = PI * 0.5

	queue_redraw()

func _fire_shockwave() -> void:
	GameManager.play_sound("seal")
	var shockwave_scene := load("res://scenes/hazards/InkShockwave.tscn")
	if shockwave_scene:
		var wave = shockwave_scene.instantiate() as Node2D
		wave.global_position = global_position + Vector2(-40, 10)
		get_parent().add_child(wave)

func _on_hit_box_entered(body: Node2D) -> void:
	if current_state != State.DEFEATED:
		if body.is_in_group("player") and body.has_method("die"):
			body.die("STRUCK DOWN BY THE CHIEF AUDITOR'S GAVEL")

func on_stamped(_player: Node2D) -> void:
	if current_state != State.DEFEATED:
		current_state = State.DEFEATED
		GameManager.play_sound("win")
		if hit_box:
			hit_box.monitoring = false
			hit_box.set_deferred("monitoring", false)
		var exit := get_parent().get_node_or_null("ExitDoor") as ExitDoor
		if exit:
			exit.is_locked = false
			exit.visible = true
			exit.monitoring = true

		# Spawn celebratory defeated animation
		var t := create_tween()
		t.tween_property(self, "rotation", 0.35, 0.2)
		t.tween_property(self, "modulate:a", 0.6, 0.4)

func _draw() -> void:
	# Chief Auditor Desk
	draw_rect(Rect2(-50, 0, 70, 24), Color(0.35, 0.22, 0.14, 1.0))
	draw_line(Vector2(-50, 0), Vector2(20, 0), Color(0.7, 0.55, 0.35, 1.0), 3.0)

	# Auditor Figure
	# Wig
	draw_circle(Vector2(0, -56), 18.0, Color(0.9, 0.9, 0.9, 1.0))
	# Head
	draw_circle(Vector2(0, -48), 12.0, Color(0.92, 0.78, 0.65, 1.0))
	# Spectacles
	draw_line(Vector2(-8, -48), Vector2(-2, -48), Color.BLACK, 2.0)
	draw_line(Vector2(2, -48), Vector2(8, -48), Color.BLACK, 2.0)
	# Body / Coat
	draw_rect(Rect2(-16, -36, 32, 36), Color(0.18, 0.15, 0.14, 1.0))

	# Gavel Arm
	var arm_base := Vector2(-12, -26)
	var gavel_len := 38.0
	var arm_end := arm_base + Vector2(cos(_gavel_angle - PI * 0.8), sin(_gavel_angle - PI * 0.8)) * gavel_len
	draw_line(arm_base, arm_end, Color(0.5, 0.35, 0.2, 1.0), 5.0)
	# Gavel Head
	draw_rect(Rect2(arm_end.x - 12, arm_end.y - 8, 24, 16), Color(0.35, 0.2, 0.1, 1.0))

	if current_state == State.DEFEATED:
		# Knocked out cartoon spirals
		draw_circle(Vector2(0, -75), 4.0, Color(1.0, 0.9, 0.2, 1.0))
		draw_circle(Vector2(-12, -80), 3.0, Color(1.0, 0.9, 0.2, 1.0))
		draw_circle(Vector2(12, -80), 3.0, Color(1.0, 0.9, 0.2, 1.0))
