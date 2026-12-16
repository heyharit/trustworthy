class_name OathTrap
extends AnimatableBody2D
## OathTrap — The core deceptive entity of TRUSTWORTHY.
## Lies to the player until stamped with a binding reciprocal oath.

enum TrapType {
	SINKING_FLOOR,     # Level 1: Trapdoor gap that becomes floating legal text bridge
	RUNAWAY_DOOR,      # Level 2: Fleeing door that stops for a coffee break
	CRUSHING_ELEVATOR, # Level 3: Crusher that converts into a passenger lift
	GRAVITY_SWITCH,    # Level 4: Bureaucratic decree that inverts gravity
	BOUNCY_SPIKES,     # Level 5: Lethal spikes reclassified as trampolines
	AUDITOR_BOSS       # Level 5: Boss who gets forcefully retired
}

@export var trap_type: TrapType = TrapType.SINKING_FLOOR
@export var trap_name: String = "Lying Floor"

var is_triggered: bool = false
var is_sealed: bool = false
var _origin_pos: Vector2 = Vector2.ZERO

# Elevator state for Level 3
var _elevator_state: int = 0 # 0 = waiting, 1 = descending to floor, 2 = player on board / ascending, 3 = at top
var _player_on_elevator: bool = false

# Runaway door state for Level 2
var _door_velocity_x: float = 0.0

@onready var trigger_area: Area2D = $TriggerArea
@onready var kill_area: Area2D = $KillArea
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("traps")
	_origin_pos = position
	_setup_colliders()

	if trigger_area:
		trigger_area.body_entered.connect(_on_trigger_body_entered)
	if kill_area:
		kill_area.body_entered.connect(_on_kill_body_entered)

func _setup_colliders() -> void:
	match trap_type:
		TrapType.SINKING_FLOOR:
			_set_box_size(collision_shape, Vector2(320, 32), Vector2(0, 0))
			_set_box_size(_get_shape(trigger_area), Vector2(300, 40), Vector2(0, -20))
			if kill_area:
				kill_area.monitoring = false

		TrapType.RUNAWAY_DOOR:
			# Non-solid so player can walk through into ExitDoor
			if collision_shape:
				collision_shape.disabled = true
			_set_box_size(_get_shape(trigger_area), Vector2(300, 120), Vector2(-80, -34))
			if kill_area:
				kill_area.monitoring = false
			var exit := get_node_or_null("ExitDoor") as ExitDoor
			if exit:
				exit.is_locked = true

		TrapType.CRUSHING_ELEVATOR:
			_set_box_size(collision_shape, Vector2(160, 28), Vector2(0, 0))
			# Trigger on top to detect player stepping on elevator
			_set_box_size(_get_shape(trigger_area), Vector2(150, 24), Vector2(0, -20))
			# Lethal spikes on bottom
			_set_box_size(_get_shape(kill_area), Vector2(150, 18), Vector2(0, 18))

		TrapType.GRAVITY_SWITCH:
			_set_box_size(collision_shape, Vector2(60, 50), Vector2(0, -25))
			_set_box_size(_get_shape(trigger_area), Vector2(180, 100), Vector2(0, -25))
			if kill_area:
				kill_area.monitoring = false

		TrapType.BOUNCY_SPIKES:
			_set_box_size(collision_shape, Vector2(160, 16), Vector2(0, 8))
			if trigger_area:
				trigger_area.monitoring = false
			_set_box_size(_get_shape(kill_area), Vector2(156, 24), Vector2(0, -6))

		TrapType.AUDITOR_BOSS:
			_set_box_size(collision_shape, Vector2(40, 70), Vector2(0, -35))
			_set_box_size(_get_shape(trigger_area), Vector2(250, 140), Vector2(0, -35))
			_set_box_size(_get_shape(kill_area), Vector2(50, 70), Vector2(0, -35))

func _get_shape(area: Area2D) -> CollisionShape2D:
	if not area:
		return null
	for child in area.get_children():
		if child is CollisionShape2D:
			return child
	return null

func _set_box_size(col_shape: CollisionShape2D, new_size: Vector2, new_pos: Vector2) -> void:
	if not col_shape:
		return
	var rect := RectangleShape2D.new()
	rect.size = new_size
	col_shape.shape = rect
	col_shape.position = new_pos


func _physics_process(delta: float) -> void:
	if not is_sealed:
		_process_unsealed(delta)
	else:
		_process_sealed(delta)
	queue_redraw()

func _process_unsealed(delta: float) -> void:
	match trap_type:
		TrapType.SINKING_FLOOR:
			if is_triggered:
				# Drops away fast into the pit
				position.y += 600.0 * delta

		TrapType.RUNAWAY_DOOR:
			if is_triggered:
				# Sprints right away from player
				_door_velocity_x = 320.0
				position.x += _door_velocity_x * delta
				# Stop at far barrier x = 1100
				if position.x > 1100.0:
					position.x = 1100.0

		TrapType.CRUSHING_ELEVATOR:
			# Rhythmically slams down to y = 520, then slowly rises to y = 280
			var cycle: float = fmod(Time.get_ticks_msec() * 0.0015, 3.0)
			if cycle < 0.35:
				# Fast slam!
				position.y = move_toward(position.y, 520.0, 900.0 * delta)
			else:
				# Slow reset up
				position.y = move_toward(position.y, 280.0, 140.0 * delta)

		TrapType.BOUNCY_SPIKES:
			# Stay stationary spikes
			pass

		TrapType.AUDITOR_BOSS:
			# Menacing slow patrol
			position.x = _origin_pos.x + sin(Time.get_ticks_msec() * 0.003) * 60.0

func _process_sealed(delta: float) -> void:
	match trap_type:
		TrapType.SINKING_FLOOR:
			# Locks in place as solid floating legal bridge
			position = _origin_pos

		TrapType.RUNAWAY_DOOR:
			# Stopped completely on its coffee break
			pass

		TrapType.CRUSHING_ELEVATOR:
			if _elevator_state == 1:
				# Descending to floor to pick up player at y = 550
				position.y = move_toward(position.y, 550.0, 240.0 * delta)
				if abs(position.y - 550.0) < 4.0:
					_elevator_state = 2 # Ready for player
			elif _elevator_state == 2:
				# Ascending with player to top ledge at y = 262
				if _player_on_elevator:
					position.y = move_toward(position.y, 262.0, 160.0 * delta)
					if abs(position.y - 262.0) < 4.0:
						_elevator_state = 3 # Reached top
						GameManager.play_sound("ding")
				else:
					# Stay waiting at bottom floor for player to step on
					position.y = 550.0

		TrapType.BOUNCY_SPIKES:
			position = _origin_pos

func _on_trigger_body_entered(body: Node2D) -> void:
	if is_sealed:
		if trap_type == TrapType.CRUSHING_ELEVATOR and body.is_in_group("player"):
			_player_on_elevator = true
			GameManager.play_sound("ding")
		return

	if body.is_in_group("player") and not is_triggered:
		is_triggered = true
		GameManager.play_sound("troll")

func _on_kill_body_entered(body: Node2D) -> void:
	if is_sealed:
		# If sealed bouncy spikes, launch player skyward!
		if trap_type == TrapType.BOUNCY_SPIKES and body.is_in_group("player"):
			var p := body as CharacterBody2D
			if p:
				p.velocity.y = -720.0 # High launch
				GameManager.play_sound("bounce")
		return

	if body.is_in_group("player") and body.has_method("die"):
		body.die("BETRAYED BY " + trap_name.to_upper())

# ─── OATH SEAL APPLICATION (RECIPROCAL DEALS) ───────────────────────────────
func apply_seal(player: Node2D) -> void:
	if is_sealed:
		return
	is_sealed = true
	is_triggered = false

	# Disable lethal contact area
	if kill_area and trap_type != TrapType.BOUNCY_SPIKES:
		kill_area.monitoring = false
		kill_area.set_deferred("monitoring", false)

	var stamp_title := ""
	var quote := ""
	var hud_covenant := ""

	var p = player as Player
	var hud := get_tree().root.find_child("MiniHUD", true, false)

	match trap_type:
		TrapType.SINKING_FLOOR:
			position = _origin_pos
			stamp_title = "SECTION 4: UNCONDITIONAL SUBSTRATE"
			quote = "Floor solidified. JUMPING STRICTLY FORBIDDEN."
			hud_covenant = "TERMS: JUMPING FORBIDDEN (WALK ON WORDS!)"
			if p:
				p.forbidden_jump = true

		TrapType.RUNAWAY_DOOR:
			stamp_title = "ARTICLE 12: MANDATORY UNION BREAK"
			quote = "Door halted for coffee. NEVER TURN AWAY."
			hud_covenant = "TERMS: NEVER LOOK AWAY (FACE RIGHT ONLY!)"
			var exit := get_node_or_null("ExitDoor") as ExitDoor
			if exit:
				exit.is_locked = false
			if p:
				p.must_face_dir = 1.0 # Must face toward door

		TrapType.CRUSHING_ELEVATOR:
			_elevator_state = 1 # Start descending to floor
			stamp_title = "AMENDMENT 88: PASSENGER CONVERSION"
			quote = "Elevator online. UNPAID IDLE PROHIBITED."
			hud_covenant = "TERMS: KEEP MOVING (DO NOT STAND STILL!)"
			if p:
				p.max_idle_allowed = 0.50 # Must pace or jump while riding

		TrapType.GRAVITY_SWITCH:
			stamp_title = "RESOLUTION 404: CEILING ANNEXATION"
			quote = "Gravity inverted by municipal order."
			hud_covenant = "TERMS: WALK THE CEILING (GRAVITY FLIPPED!)"
			if p:
				p.invert_gravity()

		TrapType.BOUNCY_SPIKES:
			stamp_title = "REGULATION 7: CUSHION CONVERSION"
			quote = "Spikes reclassified as trampolines."
			hud_covenant = "TERMS: SPIKES BOUNCY (BOUNCE ACROSS!)"

		TrapType.AUDITOR_BOSS:
			stamp_title = "EXPEDITED RETIREMENT FORCED"
			quote = "Auditor cleared of municipal duties."
			hud_covenant = "AUDITOR RETIRED! PATH IS OPEN!"
			_celebrate_boss_defeat()

	if hud and hud.has_method("show_covenant"):
		hud.show_covenant(hud_covenant)

	_spawn_comic_stamp(stamp_title, quote)
	if GameManager:
		GameManager.total_oaths_sworn += 1
		GameManager.oath_stamped.emit(trap_name, stamp_title)

func _celebrate_boss_defeat() -> void:
	var t := create_tween()
	t.tween_property(self, "scale", Vector2.ZERO, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)
	GameManager.play_sound("win")

func _spawn_comic_stamp(title_text: String, quote_text: String) -> void:
	var popup := Node2D.new()
	popup.top_level = true
	popup.global_position = global_position + Vector2(0, -60)
	get_parent().add_child(popup)

	var label := Label.new()
	label.text = "✦ " + title_text + " ✦\n\"" + quote_text + "\""
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.modulate = Color(1.0, 0.90, 0.35, 1.0)
	label.add_theme_font_size_override("font_size", 14)
	label.position = Vector2(-200, -25)
	label.size = Vector2(400, 50)
	popup.add_child(label)

	popup.scale = Vector2(1.6, 1.6)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "position:y", popup.position.y - 45.0, 1.3)
	tween.tween_property(popup, "modulate:a", 0.0, 1.3).set_delay(0.7)
	tween.chain().tween_callback(popup.queue_free)

# ─── PROCEDURAL DRAWING ──────────────────────────────────────────────────────
func _draw() -> void:
	match trap_type:
		TrapType.SINKING_FLOOR:
			_draw_sinking_floor()
		TrapType.RUNAWAY_DOOR:
			_draw_runaway_door()
		TrapType.CRUSHING_ELEVATOR:
			_draw_crushing_elevator()
		TrapType.GRAVITY_SWITCH:
			_draw_gravity_switch()
		TrapType.BOUNCY_SPIKES:
			_draw_bouncy_spikes()
		TrapType.AUDITOR_BOSS:
			_draw_auditor_boss()

func _draw_sinking_floor() -> void:
	# 320x32 bridge section
	var rect := Rect2(-160, -16, 320, 32)
	if not is_sealed:
		# Cracking crumbling floor
		draw_rect(rect, Color(0.24, 0.21, 0.18, 1.0))
		draw_line(Vector2(-160, -16), Vector2(160, -16), Color(0.7, 0.65, 0.55, 1.0), 3.0)
		# Cracks
		var alpha: float = 0.9 if is_triggered else 0.4
		draw_line(Vector2(-80, -16), Vector2(-50, 16), Color(1.0, 0.2, 0.1, alpha), 2.0)
		draw_line(Vector2(40, -16), Vector2(60, 16), Color(1.0, 0.2, 0.1, alpha), 2.0)
	else:
		# Floating Golden Legal Text Bridge
		draw_rect(rect, Color(0.18, 0.16, 0.12, 0.95))
		draw_line(Vector2(-160, -16), Vector2(160, -16), Color(1.0, 0.88, 0.35, 1.0), 3.0)
		draw_line(Vector2(-160, 16), Vector2(160, 16), Color(0.85, 0.75, 0.30, 0.7), 2.0)
		# Engraved legal symbols
		for x in range(-120, 130, 60):
			draw_circle(Vector2(x, 0), 4.0, Color(1.0, 0.88, 0.35, 0.9))
			draw_line(Vector2(x - 14, 0), Vector2(x + 14, 0), Color(1.0, 0.88, 0.35, 0.6), 1.5)

func _draw_runaway_door() -> void:
	# Door body 44x68
	var rect := Rect2(-22, -68, 44, 68)
	var col := Color(0.78, 0.62, 0.22, 1.0) if is_sealed else Color(0.88, 0.42, 0.22, 1.0)
	draw_rect(rect, col)
	draw_rect(Rect2(-17, -63, 34, 58), Color(0.14, 0.12, 0.10, 1.0))
	draw_circle(Vector2(12, -34), 3.5, Color(1.0, 0.9, 0.4, 1.0))

	if is_triggered and not is_sealed:
		# Running stick legs!
		var leg_offset: float = sin(Time.get_ticks_msec() * 0.035) * 8.0
		draw_line(Vector2(-10, 0), Vector2(-15 + leg_offset, 12), Color(0.15, 0.15, 0.15, 1.0), 4.0)
		draw_line(Vector2(10, 0), Vector2(15 - leg_offset, 12), Color(0.15, 0.15, 0.15, 1.0), 4.0)
	elif is_sealed:
		# Coffee cup on tiny stool next to door!
		draw_rect(Rect2(26, -24, 16, 24), Color(0.3, 0.25, 0.2, 1.0))
		draw_rect(Rect2(28, -32, 12, 10), Color(0.95, 0.95, 0.95, 1.0)) # cup
		# Steaming coffee swirls
		var steam_y: float = sin(Time.get_ticks_msec() * 0.008) * 3.0
		draw_line(Vector2(34, -34), Vector2(34, -40 + steam_y), Color(0.8, 0.8, 0.8, 0.6), 2.0)
		# Watching cartoon eye on door
		draw_circle(Vector2(0, -38), 7.0, Color.WHITE)
		draw_circle(Vector2(-2, -38), 3.5, Color(0.1, 0.1, 0.1, 1.0))

func _draw_crushing_elevator() -> void:
	# 160x28 elevator / crusher platform
	var rect := Rect2(-80, -14, 160, 28)
	draw_rect(rect, Color(0.24, 0.22, 0.20, 1.0))
	draw_line(Vector2(-80, -14), Vector2(80, -14), Color(0.85, 0.75, 0.35, 1.0), 3.0)

	if not is_sealed:
		# Lethal crusher spikes pointing down
		for x in range(-65, 75, 22):
			var pts := PackedVector2Array([
				Vector2(x - 9, 14),
				Vector2(x + 9, 14),
				Vector2(x, 32)
			])
			draw_colored_polygon(pts, Color(0.88, 0.22, 0.18, 1.0))
	else:
		# Warm passenger lift lantern
		draw_circle(Vector2(-60, 0), 5.0, Color(0.3, 0.85, 1.0, 1.0))
		draw_circle(Vector2(60, 0), 5.0, Color(0.3, 0.85, 1.0, 1.0))
		# Glowing floor guide arrows
		draw_line(Vector2(-20, 0), Vector2(20, 0), Color(1.0, 0.9, 0.4, 0.8), 2.0)

func _draw_gravity_switch() -> void:
	# Legal Stamp Monolith
	var rect := Rect2(-30, -50, 60, 50)
	draw_rect(rect, Color(0.22, 0.20, 0.18, 1.0))
	draw_line(Vector2(-30, -50), Vector2(30, -50), Color(0.9, 0.8, 0.3, 1.0), 3.0)
	# Gravity rune arrows
	draw_line(Vector2(0, -38), Vector2(0, -12), Color(0.3, 0.85, 1.0, 1.0), 3.0)
	draw_line(Vector2(-8, -30), Vector2(0, -38), Color(0.3, 0.85, 1.0, 1.0), 3.0)
	draw_line(Vector2(8, -30), Vector2(0, -38), Color(0.3, 0.85, 1.0, 1.0), 3.0)

func _draw_bouncy_spikes() -> void:
	if not is_sealed:
		for x in range(-70, 80, 20):
			var pts := PackedVector2Array([
				Vector2(x - 8, 12),
				Vector2(x + 8, 12),
				Vector2(x, -16)
			])
			draw_colored_polygon(pts, Color(0.90, 0.18, 0.18, 1.0))
	else:
		# Glowing yellow bounce pad
		draw_rect(Rect2(-80, -6, 160, 18), Color(0.92, 0.78, 0.25, 1.0))
		draw_line(Vector2(-80, -6), Vector2(80, -6), Color(1.0, 0.98, 0.65, 1.0), 4.0)
		# Trampoline springs
		for x in range(-50, 60, 30):
			draw_circle(Vector2(x, 4), 4.0, Color(0.2, 0.75, 1.0, 1.0))

func _draw_auditor_boss() -> void:
	# Menacing Bureaucrat Silhouette in Powdered Wig
	# Wig
	draw_circle(Vector2(0, -58), 16.0, Color(0.85, 0.85, 0.85, 1.0))
	# Head
	draw_circle(Vector2(0, -50), 12.0, Color(0.92, 0.78, 0.65, 1.0))
	# Spectacles
	draw_line(Vector2(-8, -50), Vector2(-2, -50), Color(0.1, 0.1, 0.1, 1.0), 2.0)
	draw_line(Vector2(2, -50), Vector2(8, -50), Color(0.1, 0.1, 0.1, 1.0), 2.0)
	# Body / Coat
	draw_rect(Rect2(-16, -38, 32, 38), Color(0.15, 0.13, 0.12, 1.0))
	# Oversized Gavel in hand
	draw_line(Vector2(16, -25), Vector2(30, -45), Color(0.45, 0.30, 0.15, 1.0), 5.0)
	draw_rect(Rect2(24, -54, 20, 14), Color(0.35, 0.20, 0.10, 1.0))
