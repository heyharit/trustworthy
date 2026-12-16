extends Node
## TrustLedger — Persistent memory of every honored oath, per hazard.
## Survives across runs. Trust tiers unlock cooperative hazard behaviors.
## Serialized to disk as a dictionary keyed by hazard_id.

signal trust_tier_changed(hazard_id: String, old_tier: int, new_tier: int)
signal ledger_updated(hazard_id: String)

# ─── Trust Tier Definitions ──────────────────────────────────────────────────
## Tier 0: Unknown  — No prior contact
## Tier 1: Familiar — Slight hesitation before triggering
## Tier 2: Attuned  — Pauses before activating, slightly negotiable
## Tier 3: Guardian — Warns player of nearby hazards via audio/visual cue
## Tier 4: Devoted  — Escorts player through its jurisdiction
## Tier 5: Sanctified Civic Monument — Permanent passive route guardian
const TRUST_THRESHOLDS := [0, 1, 3, 6, 10, 16]  ## honored oath counts per tier

# ─── Storage ─────────────────────────────────────────────────────────────────
## Structure per entry:
## { "trust_tier": int, "honored_count": int, "clauses_used": Array[String],
##   "last_oath_run": int, "is_sanctified": bool }
var _ledger: Dictionary = {}

const SAVE_PATH := "user://trust_ledger.tres"

func _ready() -> void:
	_load_ledger()

# ─── Public API ──────────────────────────────────────────────────────────────
func record_honored_oath(hazard_id: String, clause_ids: Array) -> void:
	## Call this when a player successfully completes an oath with a hazard.
	_ensure_entry(hazard_id)
	_ledger[hazard_id]["honored_count"] += 1
	_ledger[hazard_id]["last_oath_run"] = GameState.run_number
	for clause in clause_ids:
		if clause not in _ledger[hazard_id]["clauses_used"]:
			_ledger[hazard_id]["clauses_used"].append(clause)

	var old_tier: int = _ledger[hazard_id]["trust_tier"]
	var new_tier: int = _calculate_tier(_ledger[hazard_id]["honored_count"])
	_ledger[hazard_id]["trust_tier"] = new_tier

	if new_tier != old_tier:
		trust_tier_changed.emit(hazard_id, old_tier, new_tier)
		if new_tier == 5:
			_ledger[hazard_id]["is_sanctified"] = true

	ledger_updated.emit(hazard_id)
	_save_ledger()
	GameState.oaths_honored_this_run += 1
	IntegrityManager.add_integrity(5.0, "honored_oath")

func get_trust_tier(hazard_id: String) -> int:
	if hazard_id not in _ledger:
		return 0
	return _ledger[hazard_id]["trust_tier"]

func get_honored_count(hazard_id: String) -> int:
	if hazard_id not in _ledger:
		return 0
	return _ledger[hazard_id]["honored_count"]

func is_sanctified(hazard_id: String) -> bool:
	if hazard_id not in _ledger:
		return false
	return _ledger[hazard_id].get("is_sanctified", false)

func get_all_entries() -> Dictionary:
	return _ledger.duplicate(true)

func get_district_trust_score(hazard_ids: Array) -> float:
	## Returns 0.0–1.0 representing aggregate trust across a district's hazards.
	if hazard_ids.is_empty():
		return 0.0
	var total: float = 0.0
	for hid in hazard_ids:
		total += get_trust_tier(hid)
	return total / (hazard_ids.size() * 5.0)

# ─── Internal ────────────────────────────────────────────────────────────────
func _calculate_tier(honored_count: int) -> int:
	for i in range(TRUST_THRESHOLDS.size() - 1, -1, -1):
		if honored_count >= TRUST_THRESHOLDS[i]:
			return i
	return 0

func _ensure_entry(hazard_id: String) -> void:
	if hazard_id not in _ledger:
		_ledger[hazard_id] = {
			"trust_tier": 0,
			"honored_count": 0,
			"clauses_used": [],
			"last_oath_run": 0,
			"is_sanctified": false
		}

func _save_ledger() -> void:
	var config := ConfigFile.new()
	for hid in _ledger:
		var entry: Dictionary = _ledger[hid]
		config.set_value(hid, "trust_tier", entry["trust_tier"])
		config.set_value(hid, "honored_count", entry["honored_count"])
		config.set_value(hid, "clauses_used", entry["clauses_used"])
		config.set_value(hid, "last_oath_run", entry["last_oath_run"])
		config.set_value(hid, "is_sanctified", entry["is_sanctified"])
	config.save(SAVE_PATH)

func _load_ledger() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return  ## No save file yet — fresh start
	for hid in config.get_sections():
		_ledger[hid] = {
			"trust_tier": config.get_value(hid, "trust_tier", 0),
			"honored_count": config.get_value(hid, "honored_count", 0),
			"clauses_used": config.get_value(hid, "clauses_used", []),
			"last_oath_run": config.get_value(hid, "last_oath_run", 0),
			"is_sanctified": config.get_value(hid, "is_sanctified", false)
		}
