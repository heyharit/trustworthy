class_name InkShockwave
extends Area2D
## InkShockwave — Red municipal shockwave fired along the floor by Chief Auditor.

func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	position.x -= 280.0 * delta
	if position.x < 40.0:
		queue_free()
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("die"):
		body.die("BLASTED BY MUNICIPAL RED-TAPE SHOCKWAVE")

func _draw() -> void:
	var pts := PackedVector2Array([
		Vector2(12, 0),
		Vector2(0, -28),
		Vector2(-12, 0)
	])
	draw_colored_polygon(pts, Color(0.9, 0.2, 0.15, 0.95))
	draw_line(Vector2(12, 0), Vector2(0, -28), Color(1.0, 0.9, 0.4, 1.0), 2.0)
	draw_line(Vector2(-12, 0), Vector2(0, -28), Color(1.0, 0.9, 0.4, 1.0), 2.0)
