class_name VeraVisual
extends Node2D
## VeraVisual — Procedural, stylized 2D graphic and animator for Vera Osei.
## Gives Vera immediate personality, weight, squash/stretch, and visual juice:
##   - Deep indigo surveyor trenchcoat with brass buttons
##   - White notary scarf that flows dynamically with velocity
##   - Brass Notary Needle held at the ready with a luminous tip
##   - Dynamic squash & stretch on jump, land, and slide

@export var controller: CharacterBody2D

var _trail_offset: float = 0.0
var _bob_timer: float = 0.0
var _current_scale: Vector2 = Vector2.ONE
var _facing_dir: float = 1.0

func _ready() -> void:
	if controller == null and get_parent() is CharacterBody2D:
		controller = get_parent()

func _process(delta: float) -> void:
	if controller == null:
		return

	var vel: Vector2 = controller.velocity
	var is_grounded: bool = controller.is_on_floor()

	# Facing direction
	if abs(vel.x) > 5.0:
		_facing_dir = 1.0 if vel.x > 0 else -1.0

	# Squash & stretch logic
	var target_scale := Vector2.ONE
	if controller.move_state == controller.MoveState.SLIDING:
		target_scale = Vector2(1.4, 0.5)
	elif not is_grounded:
		if vel.y < -50.0:
			# Jumping upward - stretch tall
			target_scale = Vector2(0.85, 1.25)
		elif vel.y > 100.0:
			# Falling fast - elongate slightly
			target_scale = Vector2(0.9, 1.15)
	else:
		# Running bob
		if abs(vel.x) > 10.0:
			_bob_timer += delta * 14.0
			var bob: float = sin(_bob_timer) * 0.06
			target_scale = Vector2(1.0 + bob, 1.0 - bob)
		else:
			# Idle breathe
			_bob_timer += delta * 2.5
			var breathe: float = sin(_bob_timer) * 0.03
			target_scale = Vector2(1.0 - breathe, 1.0 + breathe)

	_current_scale = _current_scale.lerp(target_scale, delta * 15.0)
	scale = Vector2(_current_scale.x * _facing_dir, _current_scale.y)

	# Scarf trailing physics
	_trail_offset = lerpf(_trail_offset, -vel.x * 0.04, delta * 10.0)

	queue_redraw()

func _draw() -> void:
	# Drawing centered at (0, 0) relative to character center

	# 1. Shadow beneath feet
	draw_ellipse(Vector2(0, 26), 14, 4, Color(0.05, 0.04, 0.03, 0.5))

	# 2. Flowing Surveyor Scarf (Behind body)
	var scarf_color := Color(0.92, 0.9, 0.85, 0.95)
	var scarf_pts := PackedVector2Array([
		Vector2(-4, -14),
		Vector2(-12 + _trail_offset, -12),
		Vector2(-18 + _trail_offset * 1.5, -6),
		Vector2(-14 + _trail_offset * 1.2, -4),
		Vector2(-4, -10)
	])
	draw_colored_polygon(scarf_pts, scarf_color)

	# 3. Legs / Boots (Deep charcoal with brass buckles)
	var boot_color := Color(0.12, 0.1, 0.1, 1.0)
	var brass_gold := Color(0.85, 0.72, 0.25, 1.0)
	# Left leg
	draw_rect(Rect2(-8, 12, 6, 14), boot_color)
	draw_line(Vector2(-8, 20), Vector2(-2, 20), brass_gold, 2.0)
	# Right leg
	draw_rect(Rect2(2, 12, 6, 14), boot_color)
	draw_line(Vector2(2, 20), Vector2(8, 20), brass_gold, 2.0)

	# 4. Trenchcoat Body (Deep Indigo / Imperial Bureau Navy)
	var coat_color := Color(0.14, 0.18, 0.28, 1.0)
	var coat_trim := Color(0.2, 0.25, 0.38, 1.0)
	var coat_pts := PackedVector2Array([
		Vector2(-9, -12),
		Vector2(9, -12),
		Vector2(12, 12),
		Vector2(-12, 12)
	])
	draw_colored_polygon(coat_pts, coat_color)
	draw_polyline(coat_pts, coat_trim, 1.5)

	# Brass buttons down coat
	for y in [-6, 0, 6]:
		draw_circle(Vector2(0, y), 1.5, brass_gold)

	# Satchel / Notary Ledger Bag across chest
	draw_line(Vector2(-8, -10), Vector2(7, 8), Color(0.35, 0.25, 0.15, 1.0), 3.0)
	draw_rect(Rect2(4, 4, 8, 8), Color(0.4, 0.28, 0.16, 1.0))
	draw_circle(Vector2(8, 8), 1.5, brass_gold)

	# 5. Head & Mask/Surveyor Hood
	var hood_color := Color(0.18, 0.22, 0.34, 1.0)
	draw_circle(Vector2(0, -18), 9.0, hood_color)

	# Face shadow & sharp eye visor
	draw_rect(Rect2(-5, -20, 10, 6), Color(0.08, 0.08, 0.12, 0.95))
	# Glowing surveyor lens (amber / gold)
	draw_circle(Vector2(3, -17), 2.0, Color(1.0, 0.85, 0.3, 1.0))
	draw_circle(Vector2(3, -17), 4.0, Color(1.0, 0.85, 0.3, 0.25)) # soft glow

	# 6. Brass Notary Needle held in right hand
	# Stylus body
	var needle_hand := Vector2(8, -2)
	var needle_tip := Vector2(18, -6)
	draw_line(needle_hand, needle_tip, brass_gold, 2.5)
	# Needle handle
	draw_circle(needle_hand, 2.5, Color(0.3, 0.2, 0.1, 1.0))
	# Luminous carbide tip (cyan/indigo ink glow)
	var ink_glow := Color(0.3, 0.8, 1.0, 0.9)
	draw_circle(needle_tip, 2.0, ink_glow)
	draw_circle(needle_tip, 5.0, Color(0.3, 0.8, 1.0, 0.3))
