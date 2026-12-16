class_name PlayerVisual
extends Node2D
## PlayerVisual — High-contrast, clean 2D vector graphic for Vera Osei.

var _trail_offset: float = 0.0

func _process(delta: float) -> void:
	var p := get_parent() as CharacterBody2D
	if p:
		_trail_offset = lerpf(_trail_offset, -p.velocity.x * 0.05, delta * 12.0)
	queue_redraw()

func _draw() -> void:
	# 1. Shadow underneath
	draw_rect(Rect2(-10, 22, 20, 4), Color(0.05, 0.04, 0.03, 0.35))

	# 2. Surveyor Scarf (flowing behind)
	var scarf_color := Color(0.95, 0.92, 0.85, 1.0)
	var pts := PackedVector2Array([
		Vector2(-4, -12),
		Vector2(-14 + _trail_offset, -10),
		Vector2(-20 + _trail_offset * 1.4, -4),
		Vector2(-14 + _trail_offset * 1.1, -2),
		Vector2(-4, -8)
	])
	draw_colored_polygon(pts, scarf_color)

	# 3. Boots & Legs
	var boot_color := Color(0.12, 0.11, 0.1, 1.0)
	var brass_gold := Color(0.9, 0.75, 0.25, 1.0)
	draw_rect(Rect2(-8, 12, 6, 12), boot_color)
	draw_rect(Rect2(2, 12, 6, 12), boot_color)
	draw_line(Vector2(-8, 18), Vector2(-2, 18), brass_gold, 2.0)
	draw_line(Vector2(2, 18), Vector2(8, 18), brass_gold, 2.0)

	# 4. Trenchcoat Body (Deep Indigo)
	var coat_pts := PackedVector2Array([
		Vector2(-9, -12),
		Vector2(9, -12),
		Vector2(11, 12),
		Vector2(-11, 12)
	])
	draw_colored_polygon(coat_pts, Color(0.16, 0.22, 0.35, 1.0))
	draw_polyline(coat_pts, Color(0.24, 0.3, 0.45, 1.0), 1.5)

	# Gold Buttons down center
	for y in [-6, 0, 6]:
		draw_circle(Vector2(0, y), 1.5, brass_gold)

	# 5. Head & Mask Hood
	draw_circle(Vector2(0, -18), 9.0, Color(0.2, 0.26, 0.4, 1.0))
	draw_rect(Rect2(-5, -20, 10, 5), Color(0.08, 0.08, 0.12, 0.95))
	# Glowing Surveyor Eye (Amber)
	draw_circle(Vector2(3, -17), 2.5, Color(1.0, 0.85, 0.2, 1.0))

	# 6. Brass Notary Needle Stylus in Hand
	draw_line(Vector2(7, -2), Vector2(18, -4), brass_gold, 2.5)
	# Luminous Ink Tip
	draw_circle(Vector2(18, -4), 2.5, Color(0.3, 0.85, 1.0, 1.0))
	draw_circle(Vector2(18, -4), 5.5, Color(0.3, 0.85, 1.0, 0.3))
