class_name RollingBox
extends CharacterBody2D
## RollingBox — Rolling municipal filing cabinet thrown by fleeing door.

func _ready() -> void:
	velocity.x = -240.0
	$KillArea.body_entered.connect(_on_kill_body_entered)

func _physics_process(delta: float) -> void:
	velocity.y += 1200.0 * delta
	move_and_slide()

	if position.x < 40.0:
		queue_free()

	queue_redraw()

func _on_kill_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("die"):
		body.die("STRUCK BY FLYING MUNICIPAL FILING CABINET")

func _draw() -> void:
	draw_rect(Rect2(-12, -24, 24, 24), Color(0.42, 0.32, 0.20, 1.0))
	draw_line(Vector2(-12, -24), Vector2(12, -24), Color(0.85, 0.75, 0.45, 1.0), 2.0)
	draw_rect(Rect2(-8, -18, 16, 6), Color(0.9, 0.9, 0.85, 1.0)) # Paper label
