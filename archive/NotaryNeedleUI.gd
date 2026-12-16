class_name NotaryNeedleUI
extends CanvasLayer
## NotaryNeedleUI — The diegetic oath negotiation interface.
## Appears only during Oath Physics time-dilation sequences.
## Implements: Radial Tri-Ring Carousel, Desire Reveal, Alignment Wheel,
##             Oath cost display, Contract Fracture VFX.

# ─── Node References ─────────────────────────────────────────────────────────
@onready var root_container: Control = $RootContainer
@onready var desire_panel: Control = $RootContainer/DesirePanel
@onready var desire_label: RichTextLabel = $RootContainer/DesirePanel/VBox/DesireLabel
@onready var desire_symbol: Label = $RootContainer/DesirePanel/VBox/DesireSymbol
@onready var hazard_name_label: Label = $RootContainer/DesirePanel/VBox/HazardNameLabel

## Tri-Ring Carousel (3 rings: Antecedent / Consequent / Limitation)
@onready var ring_antecedent: Control = $RootContainer/ClauseCarousel/RingAntecedent
@onready var ring_consequent: Control = $RootContainer/ClauseCarousel/RingConsequent
@onready var ring_limitation: Control = $RootContainer/ClauseCarousel/RingLimitation

## Selected clause display
@onready var selected_display: Control = $RootContainer/SelectedClauses
@onready var ink_cost_label: Label = $RootContainer/SelectedClauses/InkCostLabel
@onready var combo_hint_label: Label = $RootContainer/SelectedClauses/ComboHintLabel

## Alignment wheel (seal mechanic)
@onready var alignment_wheel: Control = $RootContainer/AlignmentWheel
@onready var wheel_needle: Control = $RootContainer/AlignmentWheel/Needle
@onready var seal_button_hint: Label = $RootContainer/AlignmentWheel/SealHint

## Time budget bar
@onready var time_budget_bar: ProgressBar = $RootContainer/TimeBudgetBar

## Fracture overlay
@onready var fracture_overlay: Control = $FractureOverlay
@onready var fracture_flash: ColorRect = $FractureOverlay/ChromaticFlash
@onready var fracture_text: Label = $FractureOverlay/FractureText

## Oath seal confirmation
@onready var seal_overlay: Control = $SealOverlay
@onready var seal_flash: ColorRect = $SealOverlay/GoldenFlash

# ─── State ───────────────────────────────────────────────────────────────────
var _current_hazard: Node = null
var _selected_clauses: Array[String] = []
var _wheel_angle: float = 0.0
var _wheel_rotation_speed: float = 90.0   ## Degrees per second
var _seal_window_min: float = -8.0         ## ±8° sweet spot (GDD spec)
var _seal_window_max: float = 8.0
var _time_elapsed: float = 0.0
var _is_active: bool = false

const NEGOTIATION_BUDGET := 4.0

func _ready() -> void:
	## Start hidden
	root_container.visible = false
	fracture_overlay.visible = false
	seal_overlay.visible = false
	layer = 10  ## Above game world, below system UI

	## Connect to OathEngine
	OathEngine.negotiation_started.connect(_on_negotiation_started)
	OathEngine.negotiation_ended.connect(_on_negotiation_ended)
	OathEngine.oath_sealed.connect(_on_oath_sealed)
	OathEngine.contract_fracture.connect(_on_contract_fracture)
	OathEngine.oath_rejected.connect(_on_oath_rejected)

func _process(delta: float) -> void:
	if not _is_active:
		return

	## Update time budget bar (uses real-time delta since Engine.time_scale = 0.15)
	_time_elapsed += delta / Engine.time_scale  ## Unscale to get real time
	var remaining: float = 1.0 - (_time_elapsed / NEGOTIATION_BUDGET)
	if time_budget_bar:
		time_budget_bar.value = remaining * 100.0

	## Rotate alignment wheel
	_wheel_angle = fmod(_wheel_angle + _wheel_rotation_speed * delta, 360.0)
	if wheel_needle:
		wheel_needle.rotation_degrees = _wheel_angle

func _unhandled_input(event: InputEvent) -> void:
	if not _is_active:
		return

	## Seal attempt on confirm
	if event.is_action_pressed("ui_confirm"):
		_attempt_seal_at_current_angle()

	## Cancel negotiation
	if event.is_action_pressed("ui_cancel"):
		OathEngine.cancel_negotiation()

# ─── Negotiation Lifecycle ───────────────────────────────────────────────────
func _on_negotiation_started(hazard: Node) -> void:
	_current_hazard = hazard
	_selected_clauses.clear()
	_time_elapsed = 0.0
	_is_active = true
	_wheel_angle = 0.0

	## Populate UI with hazard's desire and available clauses
	_display_desire(hazard)
	_populate_clause_rings()
	_update_selected_display()

	## Reveal UI with animation
	root_container.visible = true
	_animate_in()

func _on_negotiation_ended(hazard: Node, was_sealed: bool) -> void:
	_is_active = false
	_animate_out()

func _on_oath_sealed(hazard_id: String, clause_ids: Array, _oath_data: Dictionary) -> void:
	## Golden flash effect
	if seal_overlay:
		seal_overlay.visible = true
		var tween := create_tween()
		tween.tween_property(seal_overlay, "modulate:a", 0.0, 0.5)
		tween.tween_callback(func(): seal_overlay.visible = false)

func _on_contract_fracture(hazard_id: String, _clause_ids: Array) -> void:
	## Inverted chromatic flash, fracture text (GDD spec)
	_play_fracture_effect()

func _on_oath_rejected(hazard_id: String, reason: String) -> void:
	## Show rejection feedback
	if ink_cost_label:
		var msg: String = "INSUFFICIENT INK" if reason == "insufficient_ink" else "REJECTED"
		ink_cost_label.text = msg
		ink_cost_label.add_theme_color_override("font_color", Color.RED)
		var tween := create_tween()
		tween.tween_interval(1.0)
		tween.tween_callback(_update_selected_display)

# ─── Desire Display ──────────────────────────────────────────────────────────
func _display_desire(hazard: Node) -> void:
	if not hazard.has_method("get_desire"):
		return

	var desire: String = hazard.get_desire()
	var name_text: String = hazard.hazard_display_name if "hazard_display_name" in hazard else "???"
	var symbol: String = hazard.desire_symbol if "desire_symbol" in hazard else "◈"

	if desire_label:
		## Handwritten cursive effect — reveal character by character
		desire_label.text = ""
		desire_label.bbcode_enabled = true
		_type_out_text(desire_label, "[i]" + desire + "[/i]")

	if hazard_name_label:
		hazard_name_label.text = name_text.to_upper()

	if desire_symbol:
		desire_symbol.text = symbol

func _type_out_text(label: RichTextLabel, text: String) -> void:
	## Animate text appearing character by character (typewriter effect)
	label.visible_ratio = 0.0
	label.text = text
	var tween := create_tween()
	tween.tween_property(label, "visible_ratio", 1.0, text.length() * 0.04)

# ─── Clause Ring Population ───────────────────────────────────────────────────
func _populate_clause_rings() -> void:
	## Clear existing clause buttons
	for ring in [ring_antecedent, ring_consequent, ring_limitation]:
		if ring:
			for child in ring.get_children():
				child.queue_free()

	## Get discovered clauses by type
	var antecedents: Array = ClauseLibrary.get_clauses_of_type(ClauseLibrary.ClauseType.ANTECEDENT)
	var consequents: Array = ClauseLibrary.get_clauses_of_type(ClauseLibrary.ClauseType.CONSEQUENT)
	var limitations: Array = ClauseLibrary.get_clauses_of_type(ClauseLibrary.ClauseType.LIMITATION)

	_populate_ring(ring_antecedent, antecedents.filter(func(c): return c["is_discovered"]))
	_populate_ring(ring_consequent, consequents.filter(func(c): return c["is_discovered"]))
	_populate_ring(ring_limitation, limitations.filter(func(c): return c["is_discovered"]))

func _populate_ring(ring: Control, clauses: Array) -> void:
	if not ring:
		return
	for clause_data in clauses:
		var btn := Button.new()
		btn.text = clause_data["display_name"]
		btn.tooltip_text = clause_data["description"]
		btn.name = clause_data["id"]
		btn.pressed.connect(func(): _on_clause_toggled(clause_data["id"]))
		ring.add_child(btn)

# ─── Clause Selection ─────────────────────────────────────────────────────────
func _on_clause_toggled(clause_id: String) -> void:
	if clause_id in _selected_clauses:
		_selected_clauses.erase(clause_id)
		OathEngine.remove_clause(clause_id)
	else:
		if OathEngine.add_clause(clause_id):
			_selected_clauses.append(clause_id)
	_update_selected_display()

func _update_selected_display() -> void:
	if not ink_cost_label:
		return

	var cost: int = ClauseLibrary.calculate_oath_cost(_selected_clauses)
	var current_ink: int = GameState.ink_current
	ink_cost_label.text = "INK COST: %d / %d" % [cost, current_ink]
	ink_cost_label.add_theme_color_override("font_color",
		Color.GOLD if current_ink >= cost else Color.RED)

	## Check for Clause Alchemy combo hint
	var combo_id: String = ClauseLibrary.try_clause_alchemy(_selected_clauses)
	if combo_hint_label:
		if not combo_id.is_empty():
			var combo_clause: Dictionary = ClauseLibrary.get_clause(combo_id)
			combo_hint_label.text = "✦ ALCHEMY: " + combo_clause.get("display_name", "???")
			combo_hint_label.visible = true
		else:
			combo_hint_label.visible = false

# ─── Alignment Wheel Seal ────────────────────────────────────────────────────
func _attempt_seal_at_current_angle() -> void:
	## Check if needle is within ±8° sweet spot
	var normalized_angle: float = fmod(_wheel_angle + 180.0, 360.0) - 180.0
	if abs(normalized_angle) <= 8.0:
		## In the window — seal the oath
		OathEngine.attempt_seal()
	else:
		## Missed — show visual feedback
		if wheel_needle:
			var tween := create_tween()
			tween.tween_property(wheel_needle, "modulate", Color.RED, 0.1)
			tween.tween_property(wheel_needle, "modulate", Color.WHITE, 0.1)

# ─── Contract Fracture VFX ───────────────────────────────────────────────────
func _play_fracture_effect() -> void:
	if not fracture_overlay:
		return
	fracture_overlay.visible = true
	if fracture_text:
		fracture_text.text = "CONTRACT FRACTURE"

	## Inverted chromatic flash (GDD spec: inverted color flash)
	if fracture_flash:
		fracture_flash.color = Color(1, 0.1, 0.1, 0.8)
		var tween := create_tween()
		tween.tween_property(fracture_flash, "color:a", 0.0, 0.3)
		tween.parallel().tween_property(fracture_flash, "color:r", 0.0, 0.3)

	var fade_tween := create_tween()
	fade_tween.tween_interval(0.8)
	fade_tween.tween_callback(func():
		fracture_overlay.visible = false
		if fracture_text:
			fracture_text.text = ""
	)

	## Camera shake via signal
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera and camera.has_method("apply_shake"):
		camera.apply_shake(12.0, 0.4)

# ─── Animations ──────────────────────────────────────────────────────────────
func _animate_in() -> void:
	root_container.modulate.a = 0.0
	root_container.scale = Vector2(0.9, 0.9)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(root_container, "modulate:a", 1.0, 0.2)
	tween.tween_property(root_container, "scale", Vector2.ONE, 0.2)

func _animate_out() -> void:
	var tween := create_tween()
	tween.tween_property(root_container, "modulate:a", 0.0, 0.15)
	tween.tween_callback(func(): root_container.visible = false)
