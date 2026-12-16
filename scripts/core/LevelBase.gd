class_name LevelBase
extends Node2D
## LevelBase — Base controller for all TRUSTWORTHY micro-levels.

@export var level_title: String = "The Lying Floor"
@export var level_index: int = 1
@export var level_hint: String = "[A/D] Move   [SPACE] Jump   [E or CLICK] Oath Seal   [R] Retry"

func _ready() -> void:
	GameManager.current_level = level_index
	var hud := get_node_or_null("MiniHUD")
	if hud and hud.has_method("set_level_name"):
		hud.set_level_name(level_title, level_hint)

func _draw() -> void:
	# Deep atmospheric papercraft room background
	var bg_rect := Rect2(0, 0, 1280, 720)
	draw_rect(bg_rect, Color(0.12, 0.11, 0.10, 1.0))

	# Architectural classical arches in background
	for x in range(160, 1200, 240):
		draw_rect(Rect2(x - 35, 100, 70, 480), Color(0.16, 0.14, 0.12, 1.0))
		draw_arc(Vector2(x, 100), 35, PI, 2 * PI, 32, Color(0.22, 0.20, 0.17, 1.0), 3.0)

	# Frieze border line at top
	draw_line(Vector2(0, 80), Vector2(1280, 80), Color(0.40, 0.35, 0.20, 0.6), 2.0)
	# Archive floor wainscoting line
	draw_line(Vector2(0, 590), Vector2(1280, 590), Color(0.20, 0.18, 0.15, 0.8), 2.0)
