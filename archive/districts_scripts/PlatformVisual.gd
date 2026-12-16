class_name PlatformVisual
extends Node2D
## PlatformVisual — Procedural masonry platform graphic.
## Draws carved stone blocks, crisp walkable limestone lip, and brass corner rivets.

@export var platform_size: Vector2 = Vector2(160, 20)

func _draw() -> void:
	var w: float = platform_size.x
	var h: float = platform_size.y
	var half_w: float = w * 0.5
	var half_h: float = h * 0.5

	var body_rect := Rect2(-half_w, -half_h, w, h)

	# 1. Main stone body
	draw_rect(body_rect, Color(0.22, 0.20, 0.18, 1.0))

	# 2. Carved block seam lines (gives texture)
	var step: float = 40.0
	var cur_x: float = -half_w + step
	while cur_x < half_w - 5.0:
		draw_line(Vector2(cur_x, -half_h + 3), Vector2(cur_x, half_h - 2), Color(0.14, 0.12, 0.10, 0.8), 1.5)
		cur_x += step

	# 3. Polished Walkable Top Lip (High visibility ivory limestone)
	draw_line(Vector2(-half_w, -half_h), Vector2(half_w, -half_h), Color(0.82, 0.78, 0.70, 1.0), 3.0)

	# 4. Under-lip shadow
	draw_line(Vector2(-half_w, -half_h + 2.5), Vector2(half_w, -half_h + 2.5), Color(0.10, 0.08, 0.07, 0.9), 1.5)

	# 5. Bottom Dark Edge
	draw_line(Vector2(-half_w, half_h), Vector2(half_w, half_h), Color(0.08, 0.07, 0.06, 1.0), 2.0)

	# 6. Brass Corner Bracket Pins
	var brass := Color(0.8, 0.68, 0.28, 1.0)
	draw_circle(Vector2(-half_w + 5, 0), 2.0, brass)
	draw_circle(Vector2(half_w - 5, 0), 2.0, brass)
