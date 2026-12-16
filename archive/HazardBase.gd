class_name HazardBase
extends CharacterBody2D
## HazardBase — Parent class for all TRUSTWORTHY hazards.
## Every hazard in the game extends this class.
## Implements: Personality Matrix, State Machine, Oath response, Grudge behavior,
##             Rumor Network communication, Desire reveal system.

# ─── Hazard State Machine ─────────────────────────────────────────────────────
enum HazardState {
	DORMANT,       ## Inactive, safe to approach for negotiation
	ALERT,         ## Player detected, preparing to activate
	ACTIVE,        ## Executing hostile behavior
	HOSTILE,       ## Aggression escalated (Grudge or integrity low)
	BOUND,         ## Oath active — cooperative mode
	ALLY,          ## Post-oath freed state — roaming cooperatively
	GRUDGE         ## Oath broken — persistent adversarial escalation
}

# ─── Personality Matrix Axes (0.0–1.0) ───────────────────────────────────────
## Aggression:      How quickly it escalates from Alert to Active
## Memory:          How strongly it tracks the player across jurisdictions
## Sociability:     How likely it is to communicate state to nearby hazards (Rumor Network)
## DesireIntensity: How strongly its desire influences negotiation options

# ─── Export Variables (set per-hazard in Godot Inspector) ────────────────────
@export var hazard_id: String = "hazard_undefined"
@export var hazard_display_name: String = "Unnamed Hazard"
@export var district_id: int = 1
@export var rarity: String = "common"  ## common / uncommon / rare / elder

## Personality matrix (set per hazard in Inspector)
@export var personality_aggression: float = 0.5
@export var personality_memory: float = 0.5
@export var personality_sociability: float = 0.5
@export var personality_desire_intensity: float = 0.5

## Desire — what this hazard wants (shown during negotiation)
@export_multiline var desire_text: String = "I want something."
@export var desire_symbol: String = "◈"   ## Unicode symbol shown in UI

## Speed modifiers
@export var base_speed: float = 60.0
@export var detection_radius: float = 200.0   ## px

## Damage dealt on contact
@export var contact_damage: float = 20.0

# ─── Node References ─────────────────────────────────────────────────────────
@onready var detection_area: Area2D = get_node_or_null("DetectionArea")
@onready var damage_area: Area2D = get_node_or_null("DamageArea")
@onready var sprite: Node = get_node_or_null("AnimatedSprite2D")
@onready var oath_visual: Node2D = get_node_or_null("OathVisual")        ## Golden script + wax ribbon
@onready var jurisdiction_marker: Node2D = get_node_or_null("JurisdictionMarker")

# ─── State ───────────────────────────────────────────────────────────────────
var current_state: HazardState = HazardState.DORMANT
var active_oath: Dictionary = {}
var _grudge_tier: int = 0
var _trust_tier: int = 0
var _vera_in_range: bool = false
var _current_speed: float = 0.0
var _witnessed_oath_clerk: Node = null

# ─── Rumor Network ────────────────────────────────────────────────────────────
## Hazards broadcast state changes to nearby hazards via the Rumor Network.
## Range: 1200px (structural iron pipe acoustic transmission, per GDD)
const RUMOR_NETWORK_RANGE := 1200.0
var _rumor_cooldown: float = 0.0
const RUMOR_COOLDOWN_DURATION := 5.0

func _ready() -> void:
	add_to_group("hazard")
	_grudge_tier = GrudgeMap.get_grudge_tier(hazard_id)
	_trust_tier = TrustLedger.get_trust_tier(hazard_id)
	_current_speed = base_speed

	## Apply grudge speed modifier (Tier 1 = +15%)
	if _grudge_tier >= 1:
		_current_speed *= 1.0 + (_grudge_tier * 0.15)

	DistrictManager.register_hazard(district_id, hazard_id)

	_connect_signals()
	_enter_state(HazardState.DORMANT)

func _connect_signals() -> void:
	if detection_area:
		detection_area.body_entered.connect(_on_detection_area_body_entered)
		detection_area.body_exited.connect(_on_detection_area_body_exited)
	if damage_area:
		damage_area.body_entered.connect(_on_damage_area_body_entered)

	GrudgeMap.grudge_tier_changed.connect(_on_grudge_tier_changed)
	TrustLedger.trust_tier_changed.connect(_on_trust_tier_changed)
	OathEngine.contract_fracture.connect(_on_contract_fracture_globally)

# ─── State Machine ────────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	_rumor_cooldown = maxf(0.0, _rumor_cooldown - delta)
	_process_state(delta)

func _enter_state(new_state: HazardState) -> void:
	var old_state: HazardState = current_state
	current_state = new_state

	## Notify nearby hazards via Rumor Network
	if old_state != new_state and personality_sociability > 0.3:
		_broadcast_rumor(new_state)

	match new_state:
		HazardState.DORMANT:
			_on_enter_dormant()
		HazardState.ALERT:
			_on_enter_alert()
		HazardState.ACTIVE:
			_on_enter_active()
		HazardState.HOSTILE:
			_on_enter_hostile()
		HazardState.BOUND:
			_on_enter_bound()
		HazardState.ALLY:
			_on_enter_ally()
		HazardState.GRUDGE:
			_on_enter_grudge()

func _process_state(delta: float) -> void:
	match current_state:
		HazardState.DORMANT:   _process_dormant(delta)
		HazardState.ALERT:     _process_alert(delta)
		HazardState.ACTIVE:    _process_active(delta)
		HazardState.HOSTILE:   _process_hostile(delta)
		HazardState.BOUND:     _process_bound(delta)
		HazardState.ALLY:      _process_ally(delta)
		HazardState.GRUDGE:    _process_grudge(delta)

## ── Override these in subclasses ─────────────────────────────────────────────
func _on_enter_dormant() -> void: pass
func _on_enter_alert() -> void: pass
func _on_enter_active() -> void: pass
func _on_enter_hostile() -> void: pass
func _on_enter_bound() -> void:
	if oath_visual:
		oath_visual.visible = true

func _on_enter_ally() -> void: pass
func _on_enter_grudge() -> void: pass

func _process_dormant(_delta: float) -> void: pass
func _process_alert(_delta: float) -> void:
	## Default: escalate to active based on aggression personality
	if _vera_in_range:
		_enter_state(HazardState.ACTIVE)

func _process_active(_delta: float) -> void: pass
func _process_hostile(_delta: float) -> void: pass
func _process_bound(_delta: float) -> void:
	## Check if oath conditions are still met
	_check_oath_conditions()

func _process_ally(_delta: float) -> void: pass
func _process_grudge(_delta: float) -> void: pass

# ─── Oath System Integration ──────────────────────────────────────────────────
func get_hazard_id() -> String:
	return hazard_id

func get_desire() -> String:
	## Returns the desire text shown during Notary Needle negotiation.
	return desire_text

func apply_oath(oath_data: Dictionary) -> void:
	## Called by OathEngine when an oath is sealed with this hazard.
	active_oath = oath_data
	_grudge_tier = GrudgeMap.get_grudge_tier(hazard_id)
	_trust_tier = TrustLedger.get_trust_tier(hazard_id)
	_enter_state(HazardState.BOUND)
	_apply_oath_effects(oath_data)

func _apply_oath_effects(oath_data: Dictionary) -> void:
	## Apply visual and behavioral changes based on oath clauses.
	## Subclasses extend this to implement specific bound behaviors.
	var clauses: Array = oath_data.get("clause_ids", [])
	for clause_id in clauses:
		match clause_id:
			"effect_immobilize":
				set_physics_process(false)
			"effect_harmless":
				if damage_area:
					damage_area.monitoring = false
			"limit_permanent":
				pass  ## Permanent oaths never expire
			"limit_once":
				## Will expire after first use — tracked in _process_bound
				pass
			"limit_free_after":
				## Will transition to ALLY state after fulfilling
				pass

func _check_oath_conditions() -> void:
	## Verify that oath conditions are still valid. Trigger fracture if not.
	if active_oath.is_empty():
		return
	## Temporal oath expiry handled by OathEngine timer
	## Departure condition handled by collision exit

func violate_oath() -> void:
	## Called when Vera violates the terms of an active oath.
	if active_oath.is_empty():
		return
	OathEngine.trigger_contract_fracture(hazard_id)
	active_oath = {}
	_enter_state(HazardState.GRUDGE)

func complete_oath_naturally() -> void:
	## Called when a "once" or "temporal" oath is fulfilled honorably.
	var clauses: Array = active_oath.get("clause_ids", [])
	TrustLedger.record_honored_oath(hazard_id, clauses)
	OathEngine.expire_oath(hazard_id)
	active_oath = {}

	## Check "freely" clause — transition to ALLY instead of ACTIVE
	if "limit_free_after" in clauses or "freely" in clauses:
		_enter_state(HazardState.ALLY)
	else:
		_enter_state(HazardState.DORMANT)

	if oath_visual:
		oath_visual.visible = false

# ─── Witness Economy ──────────────────────────────────────────────────────────
func get_witnessed_oath_hazard_id() -> String:
	if active_oath.get("is_witnessed", false):
		return hazard_id
	return ""

# ─── Damage & Collision ───────────────────────────────────────────────────────
func _on_damage_area_body_entered(body: Node) -> void:
	if body.is_in_group("vera"):
		if current_state not in [HazardState.BOUND, HazardState.ALLY]:
			body.take_damage(contact_damage, hazard_id)

func _on_detection_area_body_entered(body: Node) -> void:
	if body.is_in_group("vera"):
		_vera_in_range = true
		if current_state == HazardState.DORMANT:
			_enter_state(HazardState.ALERT)

func _on_detection_area_body_exited(body: Node) -> void:
	if body.is_in_group("vera"):
		_vera_in_range = false
		## Departure-condition oaths: check if "until_i_leave" is active
		if current_state == HazardState.BOUND:
			var clauses: Array = active_oath.get("clause_ids", [])
			if "limit_departure" in clauses or "until_i_leave" in clauses:
				complete_oath_naturally()

# ─── Grudge & Trust Reactions ─────────────────────────────────────────────────
func _on_grudge_tier_changed(changed_hazard_id: String, _old: int, new_tier: int) -> void:
	if changed_hazard_id != hazard_id:
		return
	_grudge_tier = new_tier
	_current_speed = base_speed * (1.0 + (new_tier * 0.15))

	if new_tier >= 3 and current_state not in [HazardState.BOUND, HazardState.ALLY]:
		_enter_state(HazardState.GRUDGE)
	if new_tier == 5:
		## Arch-Rancor: attempt Auditor summon
		_summon_auditor()

func _on_trust_tier_changed(changed_hazard_id: String, _old: int, new_tier: int) -> void:
	if changed_hazard_id != hazard_id:
		return
	_trust_tier = new_tier

func _on_contract_fracture_globally(fractured_hazard_id: String, _clauses: Array) -> void:
	## React if the fracture happened to a nearby hazard (Rumor Network)
	if fractured_hazard_id == hazard_id:
		return
	## If sociable, escalate slightly if nearby
	if personality_sociability > 0.5 and _is_near_hazard(fractured_hazard_id):
		if current_state == HazardState.DORMANT:
			_enter_state(HazardState.ALERT)

# ─── Rumor Network ────────────────────────────────────────────────────────────
func _broadcast_rumor(new_state: HazardState) -> void:
	if _rumor_cooldown > 0.0:
		return
	_rumor_cooldown = RUMOR_COOLDOWN_DURATION
	var nearby_hazards: Array = get_tree().get_nodes_in_group("hazard")
	for h in nearby_hazards:
		if h == self:
			continue
		if h.global_position.distance_to(global_position) <= RUMOR_NETWORK_RANGE:
			if h.has_method("receive_rumor"):
				h.receive_rumor(hazard_id, new_state, personality_sociability)

func receive_rumor(source_id: String, source_state: HazardState, source_sociability: float) -> void:
	## React to rumors from other hazards. Subclasses can override for flavor.
	if source_state == HazardState.GRUDGE and personality_sociability > 0.4:
		## Become more alert if a neighbor is in grudge state
		if current_state == HazardState.DORMANT:
			_enter_state(HazardState.ALERT)

# ─── Auditor Summon ───────────────────────────────────────────────────────────
func _summon_auditor() -> void:
	var auditor: Node = get_tree().get_first_node_in_group("auditor")
	if auditor and auditor.has_method("receive_summon"):
		auditor.receive_summon(global_position, hazard_id)

# ─── Utility ─────────────────────────────────────────────────────────────────
func _is_near_hazard(other_hazard_id: String) -> bool:
	var hazards: Array = get_tree().get_nodes_in_group("hazard")
	for h in hazards:
		if h.get_hazard_id() == other_hazard_id:
			return global_position.distance_to(h.global_position) <= RUMOR_NETWORK_RANGE
	return false
