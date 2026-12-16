class_name TrapdoorPlate
extends AnimatableBody2D
## TrapdoorPlate — Collapsible municipal floor plate.
## Drops after 0.4s when stepped on, unless stamped into a solid launchpad.

@export var drop_delay: float = 0.4
@export var width: float = 120.0
@export var is_ceiling_crusher: bool = false

var _is_triggered: bool = false
var _is_sealed: bool = false
var _origin_pos: Vector2 = Vector2.ZERO
var _drop_timer: float = 0.0

@onready var trigger_area: Area2D = $TriggerArea
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var kill_area: Area2D = $KillArea

func _ready() -> void:
	add_to_group("stampable")
	_origin_pos = position

	# Set up box collision shape
	var box := RectangleShape2D.new()
	box.size = Vector2(width, 24.0)
	collision_shape.shape = box

	if trigger_area:
		trigger_area.body_entered.connect(_on_trigger_body_entered)
		var trig_box := RectangleShape2D.new()
		trig_box.size = Vector2(width - 10.0, 30.0)
		var trig_col := trigger_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if trig_col:
			trig_col.shape = trig_box
			trig_col.position = Vector2(0, -18.0) if not is_ceiling_crusher else Vector2(0, 18.0)

	if kill_area:
		kill_area.body_entered.connect(_on_kill_body_entered)
		var kbox := RectangleShape2D.new()
		kbox.size = Vector2(width - 8.0, 16.0)
		var kcol := kill_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if kcol:
			kcol.shape = kbox

func _physics_process(delta: float) -> void:
	if _is_sealed:
		position = _origin_pos
		queue_redraw()
		return

	if _is_triggered:
		_drop_timer += delta
		if _drop_timer < drop_delay:
			# Visual shake warning
			position.x = _origin_pos.x + randf_range(-3, 3)
		else:
			# Drop into abyss or slam down if ceiling crusher
			if is_ceiling_crusher:
				position.y = move_toward(position.y, _origin_pos.y + 240.0, 750.0 * delta)
			else:
				position.y += 620.0 * delta

	queue_redraw()

func _on_trigger_body_entered(body: Node2D) -> void:
	if _is_sealed:
		return
	if body.is_in_group("player") and not _is_triggered:
		_is_triggered = true
		GameManager.play_sound("troll")

func _on_kill_body_entered(body: Node2D) -> void:
	if _is_sealed:
		return
	if is_ceiling_crusher and body.is_in_group("player") and body.has_method("die"):
		body.die("SQUASHED BY MUNICIPAL ARCHIVE CEILING")

func on_stamped(player: Node2D) -> void:
	if _is_sealed:
		return
	_is_sealed = true
	_is_triggered = false
	position = _origin_pos
	GameManager.play_sound("seal")

	# If player is on top, launch them high!
	if player and not is_ceiling_crusher:
		var p := player as CharacterBody2D
		if p and p.global_position.y < global_position.y:
			p.velocity.y = -640.0
			GameManager.play_sound("bounce")

func _draw() -> void:
	var rect := Rect2(-width * 0.5, -12, width, 24)
	if not _is_sealed:
		var col := Color(0.24, 0.22, 0.20, 1.0)
		if _is_triggered:
			col = Color(0.40, 0.18, 0.15, 1.0)
		draw_rect(rect, col)
		draw_line(Vector2(-width * 0.5, -12), Vector2(width * 0.5, -12), Color(0.75, 0.70, 0.60, 1.0), 2.0)
		if _is_triggered:
			# Cracks
			draw_line(Vector2(-15, -12), Vector2(10, 12), Color(1.0, 0.2, 0.1, 0.9), 2.0)
	else:
		# Golden Sealed Pad
		draw_rect(rect, Color(0.85, 0.72, 0.20, 1.0))
		draw_line(Vector2(-width * 0.5, -12), Vector2(width * 0.5, -12), Color(1.0, 0.95, 0.65, 1.0), 3.0)
		draw_circle(Vector2(0, 0), 4.0, Color(0.2, 0.7, 1.0, 1.0))
