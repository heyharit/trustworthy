extends Node2D
## Main.gd — Root scene controller.
## Manages scene transitions, connects global signals to world effects,
## and bootstraps the game world on startup.

@onready var district_container: Node2D = $World/DistrictContainer
@onready var entities: Node2D = $World/Entities

var _current_district_scene: Node = null
var _vera: Node = null

func _ready() -> void:
	_connect_global_signals()
	_load_district(GameState.current_district)

func _connect_global_signals() -> void:
	GameState.vera_died.connect(_on_vera_died)
	GameState.run_started.connect(_on_run_started)
	OathEngine.contract_fracture.connect(_on_contract_fracture)
	IntegrityManager.threshold_crossed.connect(_on_threshold_crossed)
	DistrictManager.district_state_changed.connect(_on_district_state_changed)
	AudioManager._connect_signals()

func _load_district(district_id: int) -> void:
	## Clear existing district
	if _current_district_scene:
		_current_district_scene.queue_free()

	var district_path: String = "res://scenes/districts/district_%02d/District%02d.tscn" % [district_id, district_id]
	if not ResourceLoader.exists(district_path):
		district_path = "res://scenes/districts/district_01/District01_Prototype.tscn"

	_current_district_scene = load(district_path).instantiate()
	district_container.add_child(_current_district_scene)
	GameState.current_district = district_id
	AudioManager.transition_to_district(district_id)

	## ALWAYS spawn Vera at the district spawn marker
	var spawn: Marker2D = _current_district_scene.get_node_or_null("VeraSpawn")
	var spawn_pos: Vector2 = Vector2(120.0, 340.0)
	if spawn:
		spawn_pos = spawn.global_position
	GameState.vera_spawn_position = spawn_pos
	_spawn_vera(spawn_pos)

func _load_prototype_district() -> void:
	## Phase 0: always load District01_Prototype
	var proto_path := "res://scenes/districts/district_01/District01_Prototype.tscn"
	if ResourceLoader.exists(proto_path):
		_current_district_scene = load(proto_path).instantiate()
		district_container.add_child(_current_district_scene)
		## Spawn Vera at the district's spawn marker
		var spawn: Marker2D = _current_district_scene.get_node_or_null("VeraSpawn")
		var spawn_pos: Vector2 = Vector2(120.0, 340.0)
		if spawn:
			spawn_pos = spawn.global_position
		GameState.vera_spawn_position = spawn_pos
		_spawn_vera(spawn_pos)
	else:
		push_warning("Main: District01_Prototype.tscn not found at: " + proto_path)

func _spawn_vera(spawn_pos: Vector2) -> void:
	if is_instance_valid(_vera):
		_vera.queue_free()
	var vera_scene := load("res://scenes/entities/vera/Vera.tscn")
	if vera_scene:
		_vera = vera_scene.instantiate()
		entities.add_child(_vera)
		_vera.global_position = spawn_pos

## ── Event Handlers ────────────────────────────────────────────────────────────
func _on_vera_died(cause: String) -> void:
	## Show death screen ("Writ of Summary Injunction")
	await get_tree().create_timer(1.5).timeout
	_show_death_screen(cause)

func _show_death_screen(cause: String) -> void:
	## Load death UI scene (placeholder until scene is built)
	print("DEATH SCREEN — Cause: %s | Run: %d | Oaths Honored: %d | Oaths Broken: %d" % [
		cause,
		GameState.run_number,
		GameState.oaths_honored_this_run,
		GameState.oaths_broken_this_run
	])
	await get_tree().create_timer(2.0).timeout
	GameState.respawn()
	_load_district(GameState.current_district)

func _on_run_started() -> void:
	## Reload district on respawn
	pass  ## Handled by _on_vera_died → _show_death_screen → _load_district

func _on_contract_fracture(hazard_id: String, _clauses: Array) -> void:
	## Apply camera shake on Contract Fracture
	apply_camera_shake(12.0, 0.4)

func _on_threshold_crossed(threshold_name: String, direction: String) -> void:
	## World visual state changes with integrity
	match threshold_name:
		"golden_charter":
			print("Main: GOLDEN CHARTER — world brightens, warm gold light")
		"formal_indictment":
			print("Main: FORMAL INDICTMENT — world desaturates slightly")
		"writ_of_default":
			print("Main: WRIT OF DEFAULT — world darkens, hazards glow red")
		"persona_non_grata":
			print("Main: PERSONA NON GRATA — critical visual state")

func _on_district_state_changed(district_id: int, _old_state: int, new_state: int) -> void:
	print("Main: District %d → state %d" % [district_id, new_state])

## ── Camera Shake ──────────────────────────────────────────────────────────────
func apply_camera_shake(magnitude: float, duration: float) -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	if not cam:
		return
	var original_offset: Vector2 = cam.offset
	var tween := create_tween()
	var steps := int(duration / 0.05)
	for i in range(steps):
		var shake_amount: float = magnitude * (1.0 - float(i) / steps)
		tween.tween_property(cam, "offset",
			Vector2(randf_range(-shake_amount, shake_amount),
					randf_range(-shake_amount, shake_amount)), 0.05)
	tween.tween_property(cam, "offset", original_offset, 0.05)
