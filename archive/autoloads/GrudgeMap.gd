extends Node
## GrudgeMap — Persistent memory of every broken oath, per hazard.
## Grudges NEVER decay without an Oath of Atonement.
## Grudge tiers escalate hazard aggression, intelligence, and behavior.

signal grudge_tier_changed(hazard_id: String, old_tier: int, new_tier: int)
signal contract_fracture_occurred(hazard_id: String, tier: int)

# ─── Grudge Tier Definitions ─────────────────────────────────────────────────
## Tier 0: None      — Clean slate
## Tier 1: Suspicious  — +15% speed, reduced dormancy window
## Tier 2: Spiteful    — Rejects simple oath fragments
## Tier 3: Deceptive   — Feigns timing tells to bait player
## Tier 4: Stalker     — Breaks wall mounts, pursues beyond jurisdiction
## Tier 5: Arch-Rancor — Actively summons the Auditor, accepts ONLY Atonement oaths
const GRUDGE_THRESHOLDS := [0, 1, 2, 4, 6, 9]  ## broken oath counts per tier

# ─── Storage ─────────────────────────────────────────────────────────────────
## Structure per entry:
## { "grudge_tier": int, "broken_count": int, "fracture_clauses": Array[String],
##   "last_fracture_run": int, "is_arch_rancor": bool, "atonement_offered": bool }
var _grudge_map: Dictionary = {}

const SAVE_PATH := "user://grudge_map.tres"

func _ready() -> void:
	_load_grudge_map()

# ─── Public API ──────────────────────────────────────────────────────────────
func record_contract_fracture(hazard_id: String, broken_clause_ids: Array) -> void:
	## Call this when an oath is broken. Triggers a Contract Fracture event.
	_ensure_entry(hazard_id)
	_grudge_map[hazard_id]["broken_count"] += 1
	_grudge_map[hazard_id]["last_fracture_run"] = GameState.run_number
	for clause in broken_clause_ids:
		if clause not in _grudge_map[hazard_id]["fracture_clauses"]:
			_grudge_map[hazard_id]["fracture_clauses"].append(clause)

	var old_tier: int = _grudge_map[hazard_id]["grudge_tier"]
	var new_tier: int = _calculate_tier(_grudge_map[hazard_id]["broken_count"])
	_grudge_map[hazard_id]["grudge_tier"] = new_tier

	if new_tier != old_tier:
		grudge_tier_changed.emit(hazard_id, old_tier, new_tier)
		if new_tier == 5:
			_grudge_map[hazard_id]["is_arch_rancor"] = true

	contract_fracture_occurred.emit(hazard_id, new_tier)
	_save_grudge_map()
	GameState.oaths_broken_this_run += 1
	IntegrityManager.remove_integrity(10.0, "contract_fracture")

func get_grudge_tier(hazard_id: String) -> int:
	if hazard_id not in _grudge_map:
		return 0
	return _grudge_map[hazard_id]["grudge_tier"]

func is_arch_rancor(hazard_id: String) -> bool:
	if hazard_id not in _grudge_map:
		return false
	return _grudge_map[hazard_id].get("is_arch_rancor", false)

func will_reject_oath(hazard_id: String, clause_ids: Array) -> bool:
	## Grudge tier 2+ hazards reject certain oath types.
	var tier: int = get_grudge_tier(hazard_id)
	if tier < 2:
		return false
	## Tier 2: reject simple single-clause oaths
	if tier == 2 and clause_ids.size() <= 1:
		return true
	## Tier 3+: reject all standard oaths; only accepts Atonement clause
	if tier >= 3:
		return not clause_ids.has("atonement")
	return false

func offer_atonement(hazard_id: String) -> bool:
	## Reduces grudge tier by 1 if accepted. Costs Platinum Ink (handled by OathEngine).
	if hazard_id not in _grudge_map:
		return false
	var current_tier: int = _grudge_map[hazard_id]["grudge_tier"]
	if current_tier == 0:
		return false
	var new_tier: int = maxi(0, current_tier - 1)
	_grudge_map[hazard_id]["grudge_tier"] = new_tier
	_grudge_map[hazard_id]["atonement_offered"] = true
	grudge_tier_changed.emit(hazard_id, current_tier, new_tier)
	if new_tier < 5:
		_grudge_map[hazard_id]["is_arch_rancor"] = false
	_save_grudge_map()
	return true

func get_all_entries() -> Dictionary:
	return _grudge_map.duplicate(true)

# ─── Internal ────────────────────────────────────────────────────────────────
func _calculate_tier(broken_count: int) -> int:
	for i in range(GRUDGE_THRESHOLDS.size() - 1, -1, -1):
		if broken_count >= GRUDGE_THRESHOLDS[i]:
			return i
	return 0

func _ensure_entry(hazard_id: String) -> void:
	if hazard_id not in _grudge_map:
		_grudge_map[hazard_id] = {
			"grudge_tier": 0,
			"broken_count": 0,
			"fracture_clauses": [],
			"last_fracture_run": 0,
			"is_arch_rancor": false,
			"atonement_offered": false
		}

func _save_grudge_map() -> void:
	var config := ConfigFile.new()
	for hid in _grudge_map:
		var entry: Dictionary = _grudge_map[hid]
		config.set_value(hid, "grudge_tier", entry["grudge_tier"])
		config.set_value(hid, "broken_count", entry["broken_count"])
		config.set_value(hid, "fracture_clauses", entry["fracture_clauses"])
		config.set_value(hid, "last_fracture_run", entry["last_fracture_run"])
		config.set_value(hid, "is_arch_rancor", entry["is_arch_rancor"])
		config.set_value(hid, "atonement_offered", entry["atonement_offered"])
	config.save(SAVE_PATH)

func _load_grudge_map() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	for hid in config.get_sections():
		_grudge_map[hid] = {
			"grudge_tier": config.get_value(hid, "grudge_tier", 0),
			"broken_count": config.get_value(hid, "broken_count", 0),
			"fracture_clauses": config.get_value(hid, "fracture_clauses", []),
			"last_fracture_run": config.get_value(hid, "last_fracture_run", 0),
			"is_arch_rancor": config.get_value(hid, "is_arch_rancor", false),
			"atonement_offered": config.get_value(hid, "atonement_offered", false)
		}
