extends Node
## DistrictManager — Tracks district states and civic restoration.
## District states: FERAL → CONTESTED → STABILIZING → RESTORED → SANCTIFIED

signal district_state_changed(district_id: int, old_state: int, new_state: int)
signal civic_service_unlocked(district_id: int, service_name: String)
signal district_collapsed(district_id: int)

enum DistrictState {
	FERAL       = 0,  ## Hostile, no services, hazards maximally aggressive
	CONTESTED   = 1,  ## Some oaths sworn; hazards mixed
	STABILIZING = 2,  ## Majority of hazards bound; Auditor sweeps slower
	RESTORED    = 3,  ## All major hazards bound; civic services online
	SANCTIFIED  = 4   ## Elder Hazard oath challenge complete; permanent protection
}

## Civic services unlocked per district at RESTORED state
const DISTRICT_CIVIC_SERVICES := {
	1: ["notary_station", "pneumatic_map_tube"],
	2: ["ink_fountain", "testimony_archive"],
	3: ["pressure_elevator", "safe_alcove"],
	4: ["moratorium_bell", "clause_library_extension"],
	5: ["equivalence_scale", "vault_shortcut"],
	6: ["buoyancy_platform", "acid_neutralizer"],
	7: ["overtime_clock", "gear_lift"],
	8: ["registry_antechamber", "void_ink_font"],
}

## Trust score thresholds to progress district state (0.0–1.0)
const STATE_THRESHOLDS := {
	DistrictState.CONTESTED:   0.2,
	DistrictState.STABILIZING: 0.5,
	DistrictState.RESTORED:    0.8,
	DistrictState.SANCTIFIED:  1.0  ## Only reached via Elder Hazard oath challenge
}

var _districts: Dictionary = {}  ## district_id → { state, hazard_ids, services_active }

func _ready() -> void:
	_initialize_districts()

func _initialize_districts() -> void:
	for i in range(1, 9):
		_districts[i] = {
			"state": DistrictState.FERAL,
			"hazard_ids": [],
			"services_active": [],
		}

# ─── Public API ──────────────────────────────────────────────────────────────
func register_hazard(district_id: int, hazard_id: String) -> void:
	if district_id in _districts:
		if hazard_id not in _districts[district_id]["hazard_ids"]:
			_districts[district_id]["hazard_ids"].append(hazard_id)

func evaluate_district(district_id: int) -> void:
	## Recalculate district state based on current Trust Ledger data.
	if district_id not in _districts:
		return
	var hids: Array = _districts[district_id]["hazard_ids"]
	var trust_score: float = TrustLedger.get_district_trust_score(hids)
	var old_state: int = _districts[district_id]["state"]
	var new_state: int = _score_to_state(trust_score)

	if new_state > old_state:
		_districts[district_id]["state"] = new_state
		district_state_changed.emit(district_id, old_state, new_state)
		if new_state == DistrictState.RESTORED:
			_unlock_civic_services(district_id)

func sanctify_district(district_id: int) -> void:
	## Called after completing Elder Hazard oath challenge.
	if district_id not in _districts:
		return
	var old_state: int = _districts[district_id]["state"]
	_districts[district_id]["state"] = DistrictState.SANCTIFIED
	district_state_changed.emit(district_id, old_state, DistrictState.SANCTIFIED)
	IntegrityManager.add_integrity(10.0, "district_sanctified")

func trigger_collapse(district_id: int) -> void:
	## 3 rapid fractures → district collapses back one state.
	if district_id not in _districts:
		return
	var current: int = _districts[district_id]["state"]
	if current > DistrictState.FERAL:
		_districts[district_id]["state"] = current - 1
		district_collapsed.emit(district_id)
		district_state_changed.emit(district_id, current, current - 1)

func get_district_state(district_id: int) -> int:
	return _districts.get(district_id, {}).get("state", DistrictState.FERAL)

func is_service_active(district_id: int, service_name: String) -> bool:
	if district_id not in _districts:
		return false
	return service_name in _districts[district_id]["services_active"]

# ─── Internal ────────────────────────────────────────────────────────────────
func _score_to_state(score: float) -> int:
	if score >= STATE_THRESHOLDS[DistrictState.SANCTIFIED]:
		return DistrictState.SANCTIFIED
	elif score >= STATE_THRESHOLDS[DistrictState.RESTORED]:
		return DistrictState.RESTORED
	elif score >= STATE_THRESHOLDS[DistrictState.STABILIZING]:
		return DistrictState.STABILIZING
	elif score >= STATE_THRESHOLDS[DistrictState.CONTESTED]:
		return DistrictState.CONTESTED
	return DistrictState.FERAL

func _unlock_civic_services(district_id: int) -> void:
	var services: Array = DISTRICT_CIVIC_SERVICES.get(district_id, [])
	for service in services:
		if service not in _districts[district_id]["services_active"]:
			_districts[district_id]["services_active"].append(service)
			civic_service_unlocked.emit(district_id, service)
