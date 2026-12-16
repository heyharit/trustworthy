class_name GameHUD
extends CanvasLayer
## GameHUD — Polished in-game heads-up display.
## Provides clear, beautiful telemetry without screen clutter:
##   - Top-Left: Municipal District title badge
##   - Top-Right: Glass Ink Reservoir & Civic Integrity meter
##   - Bottom-Center: Context action prompt pill

@onready var district_title: Label = $TopLeft/VBox/DistrictTitle
@onready var district_sub: Label = $TopLeft/VBox/DistrictSub
@onready var integrity_bar: ProgressBar = $TopRight/VBox/IntegrityContainer/IntegrityBar
@onready var integrity_label: Label = $TopRight/VBox/IntegrityContainer/IntegrityLabel
@onready var state_badge: Label = $TopRight/VBox/StateBadge
@onready var ink_label: Label = $TopRight/VBox/InkContainer/InkLabel
@onready var ink_bar: ProgressBar = $TopRight/VBox/InkContainer/InkBar
@onready var prompt_pill: PanelContainer = $BottomCenter/PromptPill
@onready var prompt_label: Label = $BottomCenter/PromptPill/PromptLabel

var _prompt_timer: float = 0.0

func _ready() -> void:
	layer = 8
	GameState.ink_changed.connect(_on_ink_changed)
	IntegrityManager.integrity_changed.connect(_on_integrity_changed)
	IntegrityManager.threshold_crossed.connect(_on_threshold_crossed)

	_update_all()

func _process(delta: float) -> void:
	_prompt_timer += delta

	# Check what Vera is near to show context prompt
	var vera = get_tree().get_first_node_in_group("vera")
	if is_instance_valid(vera):
		var nearest_hazard = vera._find_nearest_negotiable_hazard() if vera.has_method("_find_nearest_negotiable_hazard") else null
		if nearest_hazard:
			var h_name: String = nearest_hazard.hazard_display_name if "hazard_display_name" in nearest_hazard else "Hazard"
			set_prompt("[ E ]  HOLD NOTARY NEEDLE  →  %s" % h_name, Color(1.0, 0.85, 0.25))
		elif vera.move_state == vera.MoveState.WALL_CLINGING:
			set_prompt("[ SPACE ]  WALL JUMP", Color(0.9, 0.9, 0.9))
		else:
			set_prompt("[ A / D ] Move   [ SPACE ] Jump   [ S ] Slide   [ T ] Ledger", Color(0.7, 0.65, 0.55))

func set_prompt(text: String, color: Color = Color.WHITE) -> void:
	if prompt_label:
		prompt_label.text = text
		prompt_label.modulate = color

func _update_all() -> void:
	_on_ink_changed(GameState.ink_current, GameState.ink_capacity)
	_on_integrity_changed(IntegrityManager.integrity, 0.0, "")

func _on_ink_changed(current: int, capacity: int) -> void:
	if ink_bar:
		ink_bar.max_value = capacity
		ink_bar.value = current
	if ink_label:
		ink_label.text = "INK: %d / %d" % [current, capacity]

func _on_integrity_changed(val: float, _delta: float, _reason: String) -> void:
	if integrity_bar:
		integrity_bar.value = val
	if integrity_label:
		integrity_label.text = "INTEGRITY: %.0f%%" % val
	if state_badge:
		var state_str: String = IntegrityManager.get_current_state_name().replace("_", " ").to_upper()
		state_badge.text = "[ %s ]" % state_str
		if IntegrityManager.is_golden_charter():
			state_badge.modulate = Color.GOLD
		elif IntegrityManager.is_persona_non_grata():
			state_badge.modulate = Color.RED
		else:
			state_badge.modulate = Color(0.85, 0.75, 0.55)

func _on_threshold_crossed(_name: String, _dir: String) -> void:
	_on_integrity_changed(IntegrityManager.integrity, 0.0, "")
