class_name HazardSpindleStitcher
extends "res://scripts/hazards/HazardBase.gd"
## HazardSpindleStitcher — Rotating brass spool with needle-stitch mechanics.
## District I & II hazard.
## Patrols back and forth on horizontal tracks, spinning rapidly.
## When sworn with 'hold' or 'carry', its rotating gear becomes a climbable / rideable spool!

@export var patrol_distance: float = 180.0
@export var needle_fire_rate: float = 2.5

@onready var spindle_wheel: ColorRect = $SpindleWheel
@onready var needle_timer: Timer = $NeedleTimer
@onready var platform_surface: StaticBody2D = $BoundPlatformSurface

var _start_x: float = 0.0
var _moving_right: bool = true
var _needle_cooldown: float = 0.0

func _ready() -> void:
	if hazard_id == "hazard_undefined" or hazard_id.is_empty():
		hazard_id = "spindle_stitcher_01"
	hazard_display_name = "Spindle-Stitcher"
	district_id = 1
	rarity = "common"
	desire_text = "I stitch because nobody keeps the seam."
	desire_symbol = "☍"
	contact_damage = 25.0
	base_speed = 75.0

	personality_aggression = 0.6
	personality_memory = 0.4
	personality_sociability = 0.5
	personality_desire_intensity = 0.8

	_start_x = position.x
	super._ready()

	if platform_surface:
		platform_surface.set_collision_layer_value(1, false)

func _process_active(delta: float) -> void:
	## Patrol horizontally
	var move_delta: float = _current_speed * delta * (1.0 if _moving_right else -1.0)
	position.x += move_delta
	if abs(position.x - _start_x) >= patrol_distance:
		_moving_right = !_moving_right

	## Spin visual
	if spindle_wheel:
		spindle_wheel.rotation_degrees += 180.0 * delta

func _process_bound(delta: float) -> void:
	var clauses: Array = active_oath.get("clause_ids", [])
	if "effect_carry" in clauses or "carry" in clauses:
		## Slow gentle transport back and forth
		var carry_speed: float = 50.0
		var move_delta: float = carry_speed * delta * (1.0 if _moving_right else -1.0)
		position.x += move_delta
		if abs(position.x - _start_x) >= patrol_distance:
			_moving_right = !_moving_right
	elif "effect_immobilize" in clauses or "hold" in clauses:
		## Frozen firm as an anchor point
		pass

func _on_enter_bound() -> void:
	super._on_enter_bound()
	## Enable top platform surface so player can jump and ride
	if platform_surface:
		platform_surface.set_collision_layer_value(1, true)
	if damage_area:
		damage_area.monitoring = false

func _on_enter_grudge() -> void:
	_current_speed = base_speed * 1.5
	if platform_surface:
		platform_surface.set_collision_layer_value(1, false)
	if damage_area:
		damage_area.monitoring = true
