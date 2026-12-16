extends Node
## OathEngine — The heart of TRUSTWORTHY.
## Mediates all oath negotiations between Vera and hazards.
## Handles time dilation, clause validation, oath sealing, and Contract Fracture.

signal negotiation_started(hazard: Node)
signal negotiation_ended(hazard: Node, was_sealed: bool)
signal oath_sealed(hazard_id: String, clause_ids: Array, oath_data: Dictionary)
signal contract_fracture(hazard_id: String, clause_ids: Array)
signal oath_rejected(hazard_id: String, reason: String)
signal time_dilation_changed(scale: float)

# ─── Constants ───────────────────────────────────────────────────────────────
const OATH_TIME_SCALE := 0.15          ## Engine.time_scale during negotiation
const NEEDLE_CONE_RADIUS := 180.0      ## px — max negotiation range
const NEGOTIATION_BUDGET := 4.0        ## real-time seconds to complete negotiation
const SEAL_SWEET_SPOT_DEGREES := 8.0   ## ±8° tolerance on alignment wheel
const FRACTURE_DAMAGE_HP := 1.0
const FRACTURE_DAMAGE_INTEGRITY := 5.0
const FRACTURE_SHOCKWAVE_RADIUS := 160.0  ## px

# ─── State ───────────────────────────────────────────────────────────────────
var is_negotiating: bool = false
var current_hazard: Node = null         ## The hazard being negotiated with
var current_hazard_id: String = ""
var selected_clauses: Array[String] = []
var _negotiation_timer: float = 0.0
var _active_oaths: Dictionary = {}      ## hazard_id → oath_data (active bindings)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if is_negotiating:
		_negotiation_timer += delta  ## Real-time delta (unscaled)
		if _negotiation_timer >= NEGOTIATION_BUDGET:
			cancel_negotiation()

# ─── Negotiation Flow ────────────────────────────────────────────────────────
func begin_negotiation(hazard: Node) -> bool:
	## Returns false if negotiation cannot start (too far, already negotiating, etc.)
	if is_negotiating:
		return false
	if not _is_in_range(hazard):
		return false
	if not hazard.has_method("get_hazard_id"):
		push_error("OathEngine: Hazard missing get_hazard_id()")
		return false

	var hid: String = hazard.get_hazard_id()

	## Grudge check — tier 3+ rejects negotiation unless Atonement clause selected
	if GrudgeMap.get_grudge_tier(hid) >= 3:
		if not selected_clauses.has("atonement"):
			oath_rejected.emit(hid, "grudge_too_high")
			return false

	is_negotiating = true
	current_hazard = hazard
	current_hazard_id = hid
	selected_clauses.clear()
	_negotiation_timer = 0.0

	Engine.time_scale = OATH_TIME_SCALE
	time_dilation_changed.emit(OATH_TIME_SCALE)
	negotiation_started.emit(hazard)
	return true

func cancel_negotiation() -> void:
	if not is_negotiating:
		return
	_restore_time()
	is_negotiating = false
	negotiation_ended.emit(current_hazard, false)
	current_hazard = null
	current_hazard_id = ""
	selected_clauses.clear()

func add_clause(clause_id: String) -> bool:
	## Add a clause to the current negotiation. Returns false if invalid.
	if not is_negotiating:
		return false
	var clause: Dictionary = ClauseLibrary.get_clause(clause_id)
	if clause.is_empty():
		return false
	if not clause["is_discovered"]:
		return false
	if clause_id in selected_clauses:
		return false  ## No duplicate clauses
	selected_clauses.append(clause_id)
	return true

func remove_clause(clause_id: String) -> void:
	selected_clauses.erase(clause_id)

func attempt_seal() -> bool:
	## Attempt to finalize the oath. Returns true if sealed successfully.
	if not is_negotiating:
		return false
	if selected_clauses.is_empty():
		return false

	## Check if Grudge Map rejects this oath combination
	if GrudgeMap.will_reject_oath(current_hazard_id, selected_clauses):
		oath_rejected.emit(current_hazard_id, "grudge_rejection")
		cancel_negotiation()
		return false

	## Check for Clause Alchemy combo
	var combo_id: String = ClauseLibrary.try_clause_alchemy(selected_clauses)
	var final_clauses: Array[String] = selected_clauses.duplicate()
	if not combo_id.is_empty():
		final_clauses = [combo_id]

	## Calculate and pay ink cost
	var cost: int = ClauseLibrary.calculate_oath_cost(final_clauses)
	if not GameState.spend_ink(cost):
		oath_rejected.emit(current_hazard_id, "insufficient_ink")
		cancel_negotiation()
		return false

	## Build oath data
	var oath_data: Dictionary = {
		"hazard_id": current_hazard_id,
		"clause_ids": final_clauses,
		"sealed_on_run": GameState.run_number,
		"is_witnessed": final_clauses.has("witnessed"),
		"is_permanent": final_clauses.has("permanent") or final_clauses.has("limit_permanent"),
		"duration": _calculate_duration(final_clauses),
		"is_active": true,
	}

	## Register oath
	_active_oaths[current_hazard_id] = oath_data
	TrustLedger.record_honored_oath(current_hazard_id, final_clauses)

	## Apply oath to hazard
	if current_hazard.has_method("apply_oath"):
		current_hazard.apply_oath(oath_data)

	_restore_time()
	oath_sealed.emit(current_hazard_id, final_clauses, oath_data)
	negotiation_ended.emit(current_hazard, true)

	is_negotiating = false
	current_hazard = null
	current_hazard_id = ""
	selected_clauses.clear()
	return true

func trigger_contract_fracture(hazard_id: String) -> void:
	## Called by HazardBase when a player violates an active oath.
	if hazard_id not in _active_oaths:
		return

	var oath_data: Dictionary = _active_oaths[hazard_id]
	var clause_ids: Array = oath_data["clause_ids"]

	## Witnessed oath — Clerk suffers consequence
	if oath_data["is_witnessed"]:
		_apply_witness_consequence(hazard_id)

	## Remove oath
	_active_oaths.erase(hazard_id)

	## Record in grudge map
	GrudgeMap.record_contract_fracture(hazard_id, clause_ids)

	## Apply damage
	GameState.damage_vera(FRACTURE_DAMAGE_HP, "contract_fracture")
	IntegrityManager.remove_integrity(FRACTURE_DAMAGE_INTEGRITY, "contract_fracture")

	## Emit for VFX/SFX and hazard behavior update
	contract_fracture.emit(hazard_id, clause_ids)

func get_active_oath(hazard_id: String) -> Dictionary:
	return _active_oaths.get(hazard_id, {})

func has_active_oath(hazard_id: String) -> bool:
	return hazard_id in _active_oaths and _active_oaths[hazard_id]["is_active"]

func expire_oath(hazard_id: String) -> void:
	## Called when a temporal or conditional oath expires naturally (no fracture).
	if hazard_id in _active_oaths:
		_active_oaths.erase(hazard_id)

# ─── Internal ────────────────────────────────────────────────────────────────
func _is_in_range(hazard: Node) -> bool:
	var vera: Node = get_tree().get_first_node_in_group("vera")
	if vera == null:
		return false
	var dist: float = vera.global_position.distance_to(hazard.global_position)
	return dist <= NEEDLE_CONE_RADIUS

func _restore_time() -> void:
	Engine.time_scale = 1.0
	time_dilation_changed.emit(1.0)

func _calculate_duration(clause_ids: Array) -> float:
	## Returns -1.0 for permanent, positive float for timed, 0.0 for conditional.
	if "permanent" in clause_ids or "limit_permanent" in clause_ids:
		return -1.0
	if "timed" in clause_ids:
		return 10.0  ## GDD spec: timed oath = 10 seconds
	return 0.0  ## Conditional — expires on departure or condition break

func _apply_witness_consequence(hazard_id: String) -> void:
	## Notify the active Clerk witness that the oath was broken.
	var clerks: Array = get_tree().get_nodes_in_group("clerks")
	for clerk in clerks:
		if clerk.has_method("get_witnessed_oath_hazard_id"):
			if clerk.get_witnessed_oath_hazard_id() == hazard_id:
				if clerk.has_method("suffer_witness_consequence"):
					clerk.suffer_witness_consequence()
				break
