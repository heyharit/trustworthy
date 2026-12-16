class_name AuditorController
extends Node2D
## AuditorController — Alistair Vane. The Antagonist.
## Phases: Distant Clerk → Process Server → Bailiff → Liquidator
## Does not chase directly at first. Audits districts. Sweeps rooms.
## Responds to Arch-Rancor summons and player's Integrity level.

signal phase_changed(new_phase: int)
signal district_audit_started(district_id: int)
signal district_audit_ended(district_id: int)
signal auditor_proximity_updated(proximity: float)
signal player_caught

# ─── Phases ──────────────────────────────────────────────────────────────────
enum AuditorPhase {
	DISTANT_CLERK  = 0,   ## Environmental haunting only. Red wax seals. No direct presence.
	PROCESS_SERVER = 1,   ## Active stalker. Uses player's broken oaths.
	BAILIFF        = 2,   ## Forensic arenas. Tests Trust Ledger directly.
	LIQUIDATOR     = 3    ## Final confrontation at Central Registry.
}

## Phase unlock triggers (story beats — set by narrative manager)
## Phase 0 → 1: Player enters District III or breaks 3 oaths
## Phase 1 → 2: Player enters District V or breaks 6 oaths
## Phase 2 → 3: Player reaches District VIII

# ─── Movement Constants ───────────────────────────────────────────────────────
const SPEED_GLIDE      := 180.0  ## px/s — Phase 1 incorporeal glide
const SPEED_HUNT       := 290.0  ## px/s — Phase 2 physical hunt
const SPEED_CHARGE     := 460.0  ## px/s — Phase 3 gavel charge
const AUDIT_SWEEP_TIME := 30.0   ## Seconds per district audit
const AMNESTY_DURATION := 90.0   ## Seconds an amnesty zone lasts

# ─── Audio BPM Cues (communicated to AudioManager) ───────────────────────────
## 60 BPM = very distant, quill scratching
## 90 BPM = entering district
## 120 BPM = room incursion
## 150 BPM = active hunt
## 180 BPM = imminent catch
const BPM_THRESHOLDS := {
	"distant": 60,
	"district_entry": 90,
	"room_incursion": 120,
	"active_hunt": 150,
	"catch_imminent": 180
}

# ─── Node References ─────────────────────────────────────────────────────────
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_area: Area2D = $DetectionArea
@onready var audit_cone: Area2D = $AuditCone           ## The Golden Inspection Cone
@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var amnesty_timer: Timer = $AmnestyTimer

# ─── State ───────────────────────────────────────────────────────────────────
var current_phase: AuditorPhase = AuditorPhase.DISTANT_CLERK
var current_target_district: int = 1
var _audit_timer: float = 0.0
var _vera_detected: bool = false
var _summoned_to: Vector2 = Vector2.ZERO
var _was_summoned: bool = false
var _current_speed: float = 0.0
var _vera_node: Node = null
var _amnesty_zones: Array[Vector2] = []   ## Positions of active amnesty zones

func _ready() -> void:
	add_to_group("auditor")
	_current_speed = SPEED_GLIDE
	_vera_node = get_tree().get_first_node_in_group("vera")

	amnesty_timer.one_shot = true
	amnesty_timer.wait_time = AMNESTY_DURATION

	## React to integrity changes
	IntegrityManager.threshold_crossed.connect(_on_integrity_threshold_crossed)
	GrudgeMap.contract_fracture_occurred.connect(_on_contract_fracture_anywhere)

	## Phase 0: haunting only
	if sprite:
		sprite.visible = false

func _physics_process(delta: float) -> void:
	_vera_node = get_tree().get_first_node_in_group("vera")
	_update_proximity()
	_process_phase(delta)

# ─── Phase Processing ─────────────────────────────────────────────────────────
func _process_phase(delta: float) -> void:
	match current_phase:
		AuditorPhase.DISTANT_CLERK:
			_process_distant_clerk(delta)
		AuditorPhase.PROCESS_SERVER:
			_process_process_server(delta)
		AuditorPhase.BAILIFF:
			_process_bailiff(delta)
		AuditorPhase.LIQUIDATOR:
			_process_liquidator(delta)

func _process_distant_clerk(delta: float) -> void:
	## Phase 0: Not physically present. Only environmental effects.
	## Periodically "stamps" safe spots with red wax seals (cosmetic hazard).
	_audit_timer += delta
	if _audit_timer >= 15.0:
		_audit_timer = 0.0
		_stamp_nearest_safe_spot()

func _process_process_server(delta: float) -> void:
	## Phase 1: Active stalker moving through districts.
	if sprite and not sprite.visible:
		sprite.visible = true

	_audit_timer += delta
	if _was_summoned:
		_move_toward(_summoned_to, delta)
		if global_position.distance_to(_summoned_to) < 50.0:
			_was_summoned = false
			_begin_district_audit(current_target_district)
	else:
		## Sweep current district
		_audit_timer += delta
		if _audit_timer >= AUDIT_SWEEP_TIME:
			_audit_timer = 0.0
			_advance_to_next_district()

func _process_bailiff(_delta: float) -> void:
	## Phase 2: Directly hunts player using NavigationAgent
	if not _vera_node:
		return
	_move_toward_vera(_delta)

func _process_liquidator(_delta: float) -> void:
	## Phase 3: Full chase at max speed
	_current_speed = SPEED_CHARGE
	if not _vera_node:
		return
	_move_toward_vera(_delta)

# ─── Movement ────────────────────────────────────────────────────────────────
func _move_toward(target: Vector2, delta: float) -> void:
	var direction: Vector2 = (target - global_position).normalized()
	global_position += direction * _current_speed * delta

func _move_toward_vera(delta: float) -> void:
	if not _vera_node or not navigation_agent:
		return
	navigation_agent.target_position = _vera_node.global_position
	var next_pos: Vector2 = navigation_agent.get_next_path_position()
	var direction: Vector2 = (next_pos - global_position).normalized()
	global_position += direction * _current_speed * delta

# ─── Proximity & Detection ────────────────────────────────────────────────────
func _update_proximity() -> void:
	if not _vera_node:
		AudioManager.update_auditor_proximity(0.0)
		return

	var dist: float = global_position.distance_to(_vera_node.global_position)
	## Max meaningful range: 2000px → proximity 0.0. 0px → proximity 1.0.
	var proximity: float = clampf(1.0 - (dist / 2000.0), 0.0, 1.0)

	## Phase 0: use a virtual proximity based on district
	if current_phase == AuditorPhase.DISTANT_CLERK:
		proximity *= 0.3  ## Reduced presence in haunting phase

	AudioManager.update_auditor_proximity(proximity)
	auditor_proximity_updated.emit(proximity)

	if proximity >= 0.95 and current_phase >= AuditorPhase.PROCESS_SERVER:
		_catch_vera()

# ─── Arch-Rancor Summon ───────────────────────────────────────────────────────
func receive_summon(from_position: Vector2, summoner_id: String) -> void:
	## Called by Tier-5 Grudge hazard. Teleports Auditor toward the breach.
	if current_phase == AuditorPhase.DISTANT_CLERK:
		advance_phase()  ## A summon during Phase 0 triggers Phase 1
	_summoned_to = from_position
	_was_summoned = true
	## "Paper rustling, stamp impacts" audio cue
	print("AUDITOR SUMMONED by %s to %v" % [summoner_id, from_position])

# ─── District Audit ───────────────────────────────────────────────────────────
func _begin_district_audit(district_id: int) -> void:
	current_target_district = district_id
	district_audit_started.emit(district_id)
	## Unbound hazards in district become more aggressive
	_escalate_unbound_hazards_in_district(district_id)

func _advance_to_next_district() -> void:
	district_audit_ended.emit(current_target_district)
	current_target_district = (current_target_district % 8) + 1
	_begin_district_audit(current_target_district)

func _escalate_unbound_hazards_in_district(district_id: int) -> void:
	var hazards: Array = get_tree().get_nodes_in_group("hazard")
	for h in hazards:
		if "district_id" in h and h.district_id == district_id:
			if not OathEngine.has_active_oath(h.get_hazard_id()):
				if h.has_method("receive_rumor"):
					h.receive_rumor("auditor", HazardBase.HazardState.HOSTILE, 1.0)

# ─── Amnesty Zone ─────────────────────────────────────────────────────────────
func enter_amnesty_zone(zone_position: Vector2) -> void:
	## Auditor cannot enter an active amnesty zone.
	_amnesty_zones.append(zone_position)
	amnesty_timer.start()

func _on_amnesty_expired() -> void:
	_amnesty_zones.clear()

func _is_position_in_amnesty(pos: Vector2) -> bool:
	for zone in _amnesty_zones:
		if pos.distance_to(zone) < 200.0:
			return true
	return false

# ─── Phase Advancement ───────────────────────────────────────────────────────
func advance_phase() -> void:
	if current_phase >= AuditorPhase.LIQUIDATOR:
		return
	var old_phase: int = current_phase
	current_phase = current_phase + 1 as AuditorPhase
	match current_phase:
		AuditorPhase.PROCESS_SERVER:
			_current_speed = SPEED_GLIDE
		AuditorPhase.BAILIFF:
			_current_speed = SPEED_HUNT
		AuditorPhase.LIQUIDATOR:
			_current_speed = SPEED_CHARGE
	phase_changed.emit(current_phase)

# ─── Catching Vera ────────────────────────────────────────────────────────────
func _catch_vera() -> void:
	player_caught.emit()
	## Vera suffers REJECTED execution — handled by GameState
	if _vera_node and _vera_node.has_method("take_damage"):
		_vera_node.take_damage(999.0, "auditor_catch")

# ─── Reactions ────────────────────────────────────────────────────────────────
func _on_integrity_threshold_crossed(threshold_name: String, direction: String) -> void:
	if threshold_name == "persona_non_grata" and direction == "down":
		## Persona Non Grata: Auditor enters permanent active hunt
		current_phase = AuditorPhase.BAILIFF
		_current_speed = SPEED_HUNT

func _on_contract_fracture_anywhere(_hazard_id: String, _clauses: Array) -> void:
	## Every Contract Fracture slightly accelerates the Auditor's next audit
	_audit_timer += 3.0

# ─── Environmental Haunting (Phase 0) ─────────────────────────────────────────
func _stamp_nearest_safe_spot() -> void:
	## Places a visual red wax seal on a nearby safe spot, "taxing" it.
	## Implementation: spawn a transient visual node at a random rest point.
	print("AUDITOR: Stamping safe spot with retroactive tax seal")
