class_name MovingPiston
extends AnimatableBody2D
## MovingPiston — Hydraulic elevator piston that can be frozen with Emergency Brake.

@export var y_min: float = 240.0
@export var y_max: float = 520.0
@export var cycle_speed: float = 180.0
@export var start_offset: float = 0.0

var _is_braked: bool = false
var _going_down: bool = true

@onready var kill_area: Area2D = $KillArea

func _ready() -> void:
	add_to_group("stampable")
	position.y = lerpf(y_min, y_max, start_offset)
	if kill_area:
		kill_area.body_entered.connect(_on_kill_body_entered)

func _physics_process(delta: float) -> void:
	if not _is_braked:
		if _going_down:
			position.y = move_toward(position.y, y_max, cycle_speed * delta)
			if abs(position.y - y_max) < 3.0:
				_going_down = false
		else:
			position.y = move_toward(position.y, y_min, cycle_speed * delta)
			if abs(position.y - y_min) < 3.0:
				_going_down = true

	queue_redraw()

func on_stamped(_player: Node2D) -> void:
	if _is_braked:
		# Toggle brake
		_is_braked = false
		GameManager.play_sound("bounce")
	else:
		_is_braked = true
		GameManager.play_sound("seal")

func _on_kill_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("die"):
		body.die("CRUSHED BY HYDRAULIC ELEVATOR PISTON")

func _draw() -> void:
	var rect := Rect2(-70, -14, 140, 28)
	var col := Color(0.25, 0.22, 0.20, 1.0)
	if _is_braked:
		col = Color(0.85, 0.72, 0.22, 1.0)
	draw_rect(rect, col)
	draw_line(Vector2(-70, -14), Vector2(70, -14), Color(0.95, 0.90, 0.65, 1.0), 3.0)

	if not _is_braked:
		# Spikes on bottom
		for x in range(-55, 65, 22):
			var pts := PackedVector2Array([
				Vector2(x - 8, 14),
				Vector2(x + 8, 14),
				Vector2(x, 28)
			])
			draw_colored_polygon(pts, Color(0.88, 0.22, 0.18, 1.0))
	else:
		# Emergency brake chain lock
		draw_circle(Vector2(0, 0), 6.0, Color(0.2, 0.75, 1.0, 1.0))
