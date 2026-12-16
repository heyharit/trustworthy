class_name CollapsingFloorVisual
extends Node2D
## CollapsingFloorVisual — Procedural aesthetic visual for the Sinking Tile.
## Renders layered limestone, brass corner fittings, glowing fissure seams,
## and dynamic golden covenant script when bound.

@export var floor_node: HazardCollapsingFloor

var _pulse_timer: float = 0.0

func _ready() -> void:
	if floor_node == null and get_parent() is HazardCollapsingFloor:
		floor_node = get_parent()

func _process(delta: float) -> void:
	_pulse_timer += delta * 4.0
	queue_redraw()

func _draw() -> void:
	var is_bound: bool = false
	var is_active: bool = false
	var is_grudge: bool = false
	if floor_node:
		is_bound = (floor_node.current_state == HazardBase.HazardState.BOUND)
		is_active = (floor_node.current_state == HazardBase.HazardState.ACTIVE or floor_node.current_state == HazardBase.HazardState.ALERT)
		is_grudge = (floor_node.current_state == HazardBase.HazardState.GRUDGE)

	# Tile dimensions: 64 wide x 14 thick, centered at (0, 0)
	var rect := Rect2(-32, -7, 64, 14)

	# 1. Base Stone Body
	var stone_color := Color(0.24, 0.22, 0.20, 1.0)
	if is_bound:
		stone_color = Color(0.28, 0.26, 0.22, 1.0) # warmer, covenanted stone
	elif is_grudge:
		stone_color = Color(0.26, 0.18, 0.18, 1.0) # blackened grudge stone
	draw_rect(rect, stone_color)

	# 2. Beveled Top Walkable Edge (High contrast highlight)
	var top_edge_color := Color(0.72, 0.68, 0.60, 1.0) # polished limestone
	if is_bound:
		top_edge_color = Color(0.95, 0.85, 0.50, 1.0) # gilded edge
	draw_line(Vector2(-32, -7), Vector2(32, -7), top_edge_color, 2.0)

	# 3. Bottom Shadow / Depth
	draw_line(Vector2(-32, 7), Vector2(32, 7), Color(0.10, 0.09, 0.08, 1.0), 2.0)

	# 4. Brass Corner Reinforcements
	var brass := Color(0.75, 0.62, 0.25, 1.0)
	# Left bracket
	draw_rect(Rect2(-32, -7, 5, 14), brass)
	draw_circle(Vector2(-29, 0), 1.2, Color(0.2, 0.15, 0.05, 1.0)) # rivet
	# Right bracket
	draw_rect(Rect2(27, -7, 5, 14), brass)
	draw_circle(Vector2(29, 0), 1.2, Color(0.2, 0.15, 0.05, 1.0)) # rivet

	# 5. The Fissure / Seam
	if is_bound:
		# Gilded covenant script sealing the crack
		var gold_glow := Color(1.0, 0.88, 0.3, 0.9)
		draw_line(Vector2(-12, -7), Vector2(14, -7), gold_glow, 2.5)
		# Cursive knot in center
		draw_circle(Vector2(0, 0), 3.0, gold_glow)
		draw_circle(Vector2(0, 0), 6.0, Color(1.0, 0.88, 0.3, 0.25))

		# Underneath load-bearing brass struts deployed
		draw_line(Vector2(-20, 7), Vector2(-12, 16), brass, 3.0)
		draw_line(Vector2(20, 7), Vector2(12, 16), brass, 3.0)
	else:
		# Trembling crack
		var seam_pulse: float = 0.4 + sin(_pulse_timer) * 0.3
		var seam_color := Color(0.9, 0.2, 0.1, seam_pulse if is_active else 0.3)
		if is_grudge:
			seam_color = Color(1.0, 0.05, 0.05, 0.8 + sin(_pulse_timer * 2.0) * 0.2)

		# Jagged crack line through center
		draw_line(Vector2(-2, -7), Vector2(2, 0), seam_color, 2.0)
		draw_line(Vector2(2, 0), Vector2(-3, 7), seam_color, 2.0)
		if is_active:
			# Danger glow around crack
			draw_circle(Vector2(0, 0), 8.0, Color(1.0, 0.2, 0.1, 0.2))
