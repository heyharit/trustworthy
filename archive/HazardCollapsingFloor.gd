class_name HazardCollapsingFloor
extends "res://scripts/hazards/HazardBase.gd"
## HazardCollapsingFloor — The Sinking Tile.
## District I hazard. The foundational hazard that teaches Oath Physics.
##
## Behavior:
##   DORMANT:  Appears as a normal floor tile with a faint seam.
##   ALERT:    Trembles slightly when Vera steps on it.
##   ACTIVE:   Begins countdown to collapse (collapses after COLLAPSE_DELAY seconds).
##   BOUND:    Holds firm, grows load-bearing ribs (visual). Safe to stand on.
##   GRUDGE:   Collapses faster; may feign stability (Tier 3+ only).
##
## Desire: "I fall because nobody acknowledges my weight."
## Oath options: hold / carry / until_i_leave

# ─── Constants ───────────────────────────────────────────────────────────────
const COLLAPSE_DELAY_BASE := 2.0    ## Seconds before collapsing when stepped on
const RESPAWN_DELAY := 4.0          ## Seconds before tile respawns after falling
const SHAKE_MAGNITUDE := 2.0        ## px — visual tremble before collapse
const COLLAPSE_SPEED := 400.0       ## px/s downward velocity when falling

# ─── Node References ─────────────────────────────────────────────────────────
@onready var collapse_timer: Timer = $CollapseTimer
@onready var respawn_timer: Timer = $RespawnTimer
@onready var shake_tween: Tween = null
@onready var load_bearing_ribs: Node2D = get_node_or_null("LoadBearingRibs")
@onready var seam_sprite: Sprite2D = get_node_or_null("SeamSprite")

# ─── State ───────────────────────────────────────────────────────────────────
var _is_vera_standing: bool = false
var _has_collapsed: bool = false
var _original_position: Vector2 = Vector2.ZERO
var _collapse_delay: float = COLLAPSE_DELAY_BASE

func _ready() -> void:
	if hazard_id == "hazard_undefined" or hazard_id.is_empty():
		hazard_id = "collapsing_floor_d1"
	hazard_display_name = "Sinking Tile"
	district_id = 1
	rarity = "common"
	desire_text = "I fall because nobody acknowledges my weight."
	desire_symbol = "⬛"
	contact_damage = 0.0  ## Floor itself doesn't damage — the fall does

	personality_aggression = 0.3
	personality_memory = 0.2
	personality_sociability = 0.4
	personality_desire_intensity = 0.7

	_original_position = position

	super._ready()

	## Timer setup
	collapse_timer.wait_time = COLLAPSE_DELAY_BASE
	collapse_timer.one_shot = true
	collapse_timer.timeout.connect(_execute_collapse)

	respawn_timer.wait_time = RESPAWN_DELAY
	respawn_timer.one_shot = true
	respawn_timer.timeout.connect(_respawn)

	## Visual init
	if load_bearing_ribs:
		load_bearing_ribs.visible = false
	if seam_sprite:
		seam_sprite.modulate.a = 0.3  ## Subtle hint

# ─── State Overrides ─────────────────────────────────────────────────────────
func _on_enter_dormant() -> void:
	_has_collapsed = false
	position = _original_position
	set_physics_process(false)
	if load_bearing_ribs:
		load_bearing_ribs.visible = false

func _on_enter_alert() -> void:
	## Tremble begins when Vera steps on it
	_start_shake()

func _on_enter_active() -> void:
	## Start collapse countdown
	var grudge: int = GrudgeMap.get_grudge_tier(hazard_id)
	## Grudge Tier 3: feign stability (delay longer, then collapse suddenly)
	if grudge >= 3:
		_collapse_delay = COLLAPSE_DELAY_BASE + 1.5  ## Lull player into false security
	else:
		_collapse_delay = COLLAPSE_DELAY_BASE * (1.0 - grudge * 0.15)  ## Collapse faster
	collapse_timer.wait_time = _collapse_delay
	collapse_timer.start()

func _on_enter_bound() -> void:
	super._on_enter_bound()
	collapse_timer.stop()
	_stop_shake()
	## Visual: load-bearing ribs appear, seam seals
	if load_bearing_ribs:
		load_bearing_ribs.visible = true
	if seam_sprite:
		seam_sprite.modulate.a = 0.0  ## Seam hidden — floor is trustworthy

func _on_enter_grudge() -> void:
	_collapse_delay = COLLAPSE_DELAY_BASE * 0.4  ## Much faster collapse
	## In Grudge Tier 3+, the floor will fake a seam disappearing before collapsing
	if _grudge_tier >= 3:
		_perform_deceptive_display()

# ─── Process ─────────────────────────────────────────────────────────────────
func _process_dormant(_delta: float) -> void:
	pass  ## Waiting for Vera to step on

func _process_active(delta: float) -> void:
	## Continue shake while collapsing
	pass  ## Handled by tween

func _on_detection_area_body_entered(body: Node) -> void:
	super._on_detection_area_body_entered(body)
	if body.is_in_group("vera"):
		_on_vera_stood_on()

func _on_detection_area_body_exited(body: Node) -> void:
	super._on_detection_area_body_exited(body)
	if body.is_in_group("vera"):
		_on_vera_left()

func _on_vera_stood_on() -> void:
	## Called when Vera's character body overlaps this tile from above
	if _has_collapsed:
		return
	_is_vera_standing = true
	if current_state == HazardState.DORMANT:
		_enter_state(HazardState.ALERT)
	elif current_state == HazardState.ALERT:
		_enter_state(HazardState.ACTIVE)

func _on_vera_left() -> void:
	_is_vera_standing = false
	if current_state == HazardState.BOUND:
		## Check departure clause
		var clauses: Array = active_oath.get("clause_ids", [])
		if "limit_departure" in clauses or "until_i_leave" in clauses:
			complete_oath_naturally()

# ─── Collapse Mechanics ───────────────────────────────────────────────────────
func _execute_collapse() -> void:
	if current_state == HazardState.BOUND:
		return  ## Oath prevents collapse
	_has_collapsed = true
	_stop_shake()
	## Play collapse animation and fall off screen
	if sprite:
		sprite.play("collapse")
	set_physics_process(true)
	velocity = Vector2(0, COLLAPSE_SPEED)
	## Damage Vera if she's still on it
	if _is_vera_standing:
		var vera: Node = get_tree().get_first_node_in_group("vera")
		if vera:
			vera.take_damage(30.0, hazard_id)
	respawn_timer.start()

func _physics_process(delta: float) -> void:
	if _has_collapsed and not (current_state == HazardState.BOUND):
		velocity.y += 980.0 * delta  ## Gravity while falling
		move_and_slide()

func _respawn() -> void:
	position = _original_position
	velocity = Vector2.ZERO
	_enter_state(HazardState.DORMANT)
	if sprite:
		sprite.play("idle")

# ─── Visual Effects ───────────────────────────────────────────────────────────
func _start_shake() -> void:
	_stop_shake()
	shake_tween = create_tween()
	shake_tween.set_loops()
	shake_tween.tween_property(self, "position:x",
		_original_position.x + SHAKE_MAGNITUDE, 0.05)
	shake_tween.tween_property(self, "position:x",
		_original_position.x - SHAKE_MAGNITUDE, 0.05)

func _stop_shake() -> void:
	if shake_tween:
		shake_tween.kill()
	position.x = _original_position.x

func _perform_deceptive_display() -> void:
	## Grudge Tier 3: Briefly makes seam disappear (looks stable), then collapses anyway.
	if seam_sprite:
		var tween := create_tween()
		tween.tween_property(seam_sprite, "modulate:a", 0.0, 0.5)
		tween.tween_interval(0.8)
		tween.tween_property(seam_sprite, "modulate:a", 0.8, 0.2)
		## Collapse happens via the timer anyway — tween is purely cosmetic deception

# ─── Oath Application ─────────────────────────────────────────────────────────
func _apply_oath_effects(oath_data: Dictionary) -> void:
	super._apply_oath_effects(oath_data)
	## When bound with "hold": floor becomes absolutely stable
	## When bound with "carry": floor will move Vera (handled in _process_bound)
	var clauses: Array = oath_data.get("clause_ids", [])
	if "effect_carry" in clauses or "carry" in clauses:
		## This tile will now move Vera — activate carry behavior
		set_process(true)

func _process_bound(delta: float) -> void:
	## If "carry" clause active, move as a platform
	var clauses: Array = active_oath.get("clause_ids", [])
	if "effect_carry" in clauses or "carry" in clauses:
		## Simple horizontal movement as a carry platform
		## Subclass CollapsingFloor instances can define carry path
		pass
