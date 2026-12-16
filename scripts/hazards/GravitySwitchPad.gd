class_name GravitySwitchPad
extends Area2D
## GravitySwitchPad — Reverses gravity when touched or stamped.

var _cooldown: float = 0.0

func _ready() -> void:
	add_to_group("stampable")
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if _cooldown <= 0.0 and body.is_in_group("player") and body.has_method("invert_gravity"):
		_cooldown = 0.4
		body.invert_gravity()

func on_stamped(player: Node2D) -> void:
	if _cooldown <= 0.0 and player and player.has_method("invert_gravity"):
		_cooldown = 0.4
		player.invert_gravity()

func _draw() -> void:
	var rect := Rect2(-30, -20, 60, 20)
	draw_rect(rect, Color(0.22, 0.20, 0.18, 1.0))
	draw_line(Vector2(-30, -20), Vector2(30, -20), Color(0.9, 0.8, 0.3, 1.0), 3.0)
	# Glowing arrows
	var pulse: float = 0.6 + sin(Time.get_ticks_msec() * 0.008) * 0.3
	draw_line(Vector2(0, -15), Vector2(0, -5), Color(0.3, 0.85, 1.0, pulse), 3.0)
