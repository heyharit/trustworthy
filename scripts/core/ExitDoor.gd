class_name ExitDoor
extends Area2D
## ExitDoor — Golden Municipal Portal.
## Touching this advances to the next level instantly.

var _cleared: bool = false
@export var is_locked: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Detect player
	body_entered.connect(_on_body_entered)

func _process(_delta: float) -> void:
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if _cleared or is_locked:
		return
	if body.is_in_group("player"):
		_cleared = true
		_celebrate_win(body)

func _celebrate_win(player: Node2D) -> void:
	if player.has_method("set_physics_process"):
		player.set_physics_process(false)
	var t := create_tween()
	t.tween_property(player, "scale", Vector2.ZERO, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): GameManager.next_level())

func _draw() -> void:
	var arch_col := Color(0.92, 0.78, 0.25, 1.0) if not is_locked else Color(0.5, 0.45, 0.35, 1.0)
	var glow_col := Color(0.3, 0.85, 1.0, 0.65) if not is_locked else Color(0.8, 0.2, 0.1, 0.4)

	# Outer Pillars
	draw_rect(Rect2(-24, -64, 8, 64), arch_col)
	draw_rect(Rect2(16, -64, 8, 64), arch_col)

	# Top Pediment
	draw_rect(Rect2(-28, -76, 56, 12), arch_col)

	# Inner glowing portal
	var pulse: float = 0.5 + sin(Time.get_ticks_msec() * 0.006) * 0.25
	draw_rect(Rect2(-16, -64, 32, 64), Color(glow_col.r, glow_col.g, glow_col.b, pulse))

	# Portal header text / seal
	draw_circle(Vector2(0, -70), 4.0, Color(1.0, 0.95, 0.6, 1.0))
