extends Node
## GameState — Global run state and scene management autoload.
## Tracks current run, Vera's position, ink, and manages scene transitions.
## All run-volatile data lives here. Persistent data lives in TrustLedger/GrudgeMap.

signal run_started
signal run_ended(cause: String)
signal scene_changed(new_scene: String)
signal ink_changed(new_amount: int, max_amount: int)
signal vera_died(death_cause: String)

# ─── Constants ───────────────────────────────────────────────────────────────
const SAVE_PATH := "user://trustworthy_save.tres"
const INK_BASE_CAPACITY := 10
const INK_MAX_CAPACITY := 30

# ─── Run State ────────────────────────────────────────────────────────────────
var current_district: int = 1
var current_checkpoint: String = ""
var run_number: int = 0

# ─── Ink of Binding ──────────────────────────────────────────────────────────
var ink_current: int = INK_BASE_CAPACITY
var ink_capacity: int = INK_BASE_CAPACITY  ## Expands via Civic Seals

# ─── Vera State ──────────────────────────────────────────────────────────────
var vera_hp: float = 100.0
var vera_max_hp: float = 100.0
var vera_spawn_position: Vector2 = Vector2.ZERO

# ─── Session Tracking ────────────────────────────────────────────────────────
var oaths_honored_this_run: int = 0
var oaths_broken_this_run: int = 0
var deaths_this_run: int = 0
var is_paused: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

# ─── Ink Management ──────────────────────────────────────────────────────────
func spend_ink(amount: int) -> bool:
	## Returns true if ink was successfully spent, false if insufficient.
	if ink_current < amount:
		return false
	ink_current -= amount
	ink_changed.emit(ink_current, ink_capacity)
	return true

func gain_ink(amount: int) -> void:
	ink_current = mini(ink_current + amount, ink_capacity)
	ink_changed.emit(ink_current, ink_capacity)

func expand_ink_capacity(amount: int) -> void:
	ink_capacity = mini(ink_capacity + amount, INK_MAX_CAPACITY)
	ink_changed.emit(ink_current, ink_capacity)

func has_ink(amount: int = 1) -> bool:
	return ink_current >= amount

# ─── Vera Health ─────────────────────────────────────────────────────────────
func damage_vera(amount: float, cause: String = "hazard") -> void:
	vera_hp = maxf(0.0, vera_hp - amount)
	if vera_hp <= 0.0:
		_trigger_death(cause)

func heal_vera(amount: float) -> void:
	vera_hp = minf(vera_hp + amount, vera_max_hp)

func _trigger_death(cause: String) -> void:
	deaths_this_run += 1
	vera_died.emit(cause)
	run_ended.emit(cause)

# ─── Checkpoint System ───────────────────────────────────────────────────────
func set_checkpoint(checkpoint_id: String, position: Vector2) -> void:
	current_checkpoint = checkpoint_id
	vera_spawn_position = position

func respawn() -> void:
	## Reset run-volatile state, keep persistent ledger data.
	vera_hp = vera_max_hp
	ink_current = INK_BASE_CAPACITY
	oaths_honored_this_run = 0
	oaths_broken_this_run = 0
	run_number += 1
	run_started.emit()

# ─── Scene Transition ────────────────────────────────────────────────────────
func change_scene(scene_path: String) -> void:
	scene_changed.emit(scene_path)
	get_tree().change_scene_to_file(scene_path)

# ─── Pause ───────────────────────────────────────────────────────────────────
func toggle_pause() -> void:
	is_paused = !is_paused
	get_tree().paused = is_paused
