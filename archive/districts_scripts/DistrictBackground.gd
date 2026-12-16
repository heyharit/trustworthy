class_name DistrictBackground
extends Node2D
## DistrictBackground — Procedural architectural background for District I.
## Renders vaulted archways, archive book stacks, classical pillars,
## and atmospheric gas-lantern halos.

@export var district_name: String = "Vestibule of First Petitions"

func _ready() -> void:
	z_index = -10 # strictly background

func _draw() -> void:
	# 1. Deep Wall Background (Gothic Bureaucratic Slate)
	var bg_rect := Rect2(-200, -400, 2000, 1200)
	draw_rect(bg_rect, Color(0.11, 0.10, 0.09, 1.0))

	# 2. Vaulted Archways in Background (Distanced)
	var arch_color := Color(0.16, 0.14, 0.12, 1.0)
	var arch_highlight := Color(0.22, 0.20, 0.17, 1.0)
	for x in range(100, 1600, 240):
		# Draw tall arch
		draw_rect(Rect2(x - 40, -100, 80, 600), arch_color)
		# Arch curve at top
		draw_arc(Vector2(x, -100), 40, PI, 2 * PI, 32, arch_highlight, 3.0)
		# Horizontal cornice band
		draw_line(Vector2(x - 50, -100), Vector2(x + 50, -100), arch_highlight, 4.0)

	# 3. Distant Archive Stacks / Filing Cabinets
	var archive_color := Color(0.14, 0.12, 0.10, 0.8)
	for x in range(160, 1500, 280):
		draw_rect(Rect2(x, 150, 60, 360), archive_color)
		# Horizontal shelf dividers
		for y in range(180, 500, 35):
			draw_line(Vector2(x + 2, y), Vector2(x + 58, y), Color(0.08, 0.07, 0.06, 0.9), 1.5)

	# 4. Classical Pillars (Near-midground)
	var pillar_body := Color(0.19, 0.17, 0.15, 1.0)
	var pillar_fluting := Color(0.25, 0.22, 0.19, 1.0)
	var pillar_x_coords := [180, 520, 860, 1200, 1500]
	for px in pillar_x_coords:
		# Base & Capital
		draw_rect(Rect2(px - 18, 0, 36, 520), pillar_body)
		# Fluting vertical lines
		draw_line(Vector2(px - 8, 0), Vector2(px - 8, 520), pillar_fluting, 1.5)
		draw_line(Vector2(px, 0), Vector2(px, 520), pillar_fluting, 2.0)
		draw_line(Vector2(px + 8, 0), Vector2(px + 8, 520), pillar_fluting, 1.5)
		# Capital block
		draw_rect(Rect2(px - 22, -20, 44, 20), Color(0.3, 0.26, 0.22, 1.0))
		draw_line(Vector2(px - 26, -20), Vector2(px + 26, -20), Color(0.7, 0.6, 0.3, 1.0), 2.0) # brass capital trim

	# 5. Wall Lantern Halos (Warm golden pools of light)
	var lantern_spots := [Vector2(240, 320), Vector2(560, 260), Vector2(920, 200), Vector2(1380, 180)]
	for spot in lantern_spots:
		# Sconce mount
		draw_line(Vector2(spot.x, spot.y + 15), spot, Color(0.5, 0.4, 0.18, 1.0), 3.0)
		# Glowing lamp core
		draw_circle(spot, 5.0, Color(1.0, 0.85, 0.4, 1.0))
		# Radial glow halo
		draw_circle(spot, 40.0, Color(1.0, 0.75, 0.25, 0.12))
		draw_circle(spot, 80.0, Color(1.0, 0.75, 0.25, 0.05))

	# 6. Frieze Motto banner at the top
	draw_line(Vector2(0, 40), Vector2(1600, 40), Color(0.65, 0.52, 0.22, 0.6), 2.0)
