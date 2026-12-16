extends Node
## IntegrityManager — Vera's Integrity score (0.0–100.0).
## Not a morality meter. A world-state variable that governs how the world
## responds to Vera: ink costs, hazard disposition, Auditor aggression, visuals.

signal integrity_changed(new_value: float, delta: float, reason: String)
signal threshold_crossed(threshold_name: String, direction: String)

# ─── Constants ───────────────────────────────────────────────────────────────
const MAX_INTEGRITY := 100.0
const MIN_INTEGRITY := 0.0

# ─── Threshold Names & Values ────────────────────────────────────────────────
## Golden Charter   : >= 80 → ink costs -30%, hazards pre-disposed friendly
## Standard Audit   : 50-79 → normal operation
## Formal Indictment: 30-49 → Auditor accelerates sweep schedule
## Writ of Default  : 10-29 → hazards hostile on sight
## Persona Non Grata: < 10  → Auditor enters permanent active hunt
const THRESHOLDS := {
	"golden_charter": 80.0,
	"formal_indictment": 30.0,
	"writ_of_default": 10.0,
	"persona_non_grata": 0.0   ## effectively < 10
}

# ─── Per-Run Integrity (starts at 50 each run) ───────────────────────────────
var integrity: float = 50.0
var _last_threshold_state: String = "standard_audit"

func _ready() -> void:
	integrity = 50.0
	_last_threshold_state = _get_current_threshold()

# ─── Modification ────────────────────────────────────────────────────────────
func add_integrity(amount: float, reason: String = "") -> void:
	var old_val: float = integrity
	integrity = minf(integrity + amount, MAX_INTEGRITY)
	var delta: float = integrity - old_val
	if delta > 0.0:
		integrity_changed.emit(integrity, delta, reason)
		_check_threshold_cross(old_val, integrity)

func remove_integrity(amount: float, reason: String = "") -> void:
	var old_val: float = integrity
	integrity = maxf(integrity - amount, MIN_INTEGRITY)
	var delta: float = integrity - old_val
	if delta < 0.0:
		integrity_changed.emit(integrity, delta, reason)
		_check_threshold_cross(old_val, integrity)

# ─── Integrity Effects ───────────────────────────────────────────────────────
func get_ink_cost_multiplier() -> float:
	## Returns modifier on ink costs based on current integrity.
	if integrity >= THRESHOLDS["golden_charter"]:
		return 0.7   ## 30% cheaper
	elif integrity >= 50.0:
		return 1.0   ## Normal
	elif integrity >= THRESHOLDS["formal_indictment"]:
		return 1.2   ## 20% more expensive
	elif integrity >= THRESHOLDS["writ_of_default"]:
		return 1.5   ## 50% more expensive
	else:
		return 2.0   ## Double cost — the world distrusts you

func get_hazard_disposition_modifier() -> float:
	## Positive = more friendly, negative = more hostile. Applied to HazardBase.
	if integrity >= THRESHOLDS["golden_charter"]:
		return 0.3
	elif integrity >= 50.0:
		return 0.0
	elif integrity >= THRESHOLDS["formal_indictment"]:
		return -0.2
	elif integrity >= THRESHOLDS["writ_of_default"]:
		return -0.5
	else:
		return -1.0

func get_current_state_name() -> String:
	return _get_current_threshold()

func is_golden_charter() -> bool:
	return integrity >= THRESHOLDS["golden_charter"]

func is_persona_non_grata() -> bool:
	return integrity < 10.0

# ─── Threshold Crossing Detection ────────────────────────────────────────────
func _check_threshold_cross(old_val: float, new_val: float) -> void:
	var new_state: String = _get_current_threshold()
	if new_state != _last_threshold_state:
		var direction: String = "up" if new_val > old_val else "down"
		threshold_crossed.emit(new_state, direction)
		_last_threshold_state = new_state

func _get_current_threshold() -> String:
	if integrity >= THRESHOLDS["golden_charter"]:
		return "golden_charter"
	elif integrity >= 50.0:
		return "standard_audit"
	elif integrity >= THRESHOLDS["formal_indictment"]:
		return "formal_indictment"
	elif integrity >= THRESHOLDS["writ_of_default"]:
		return "writ_of_default"
	else:
		return "persona_non_grata"
