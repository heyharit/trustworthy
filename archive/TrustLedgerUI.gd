class_name TrustLedgerUI
extends CanvasLayer
## TrustLedgerUI — The in-game calfskin folio showing Vera's legal standing.
## Displays:
##   - Overall Integrity score & world state
##   - Ink reservoir status
##   - Trust Ledger: Honored contracts, trust tiers
##   - Grudge Map: Broken oaths, scars, Arch-Rancors
##   - District Trust Score

@onready var root_panel: PanelContainer = $RootPanel
@onready var integrity_val: Label = $RootPanel/Margin/VBox/Header/IntegrityVal
@onready var state_val: Label = $RootPanel/Margin/VBox/Header/StateVal
@onready var ink_val: Label = $RootPanel/Margin/VBox/Header/InkVal
@onready var entries_tree: Tree = $RootPanel/Margin/VBox/Scroll/EntriesTree
@onready var close_hint: Label = $RootPanel/Margin/VBox/CloseHint

var is_open: bool = false

func _ready() -> void:
	root_panel.visible = false
	layer = 20

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_ledger"):
		toggle_ledger()
	elif is_open and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		close_ledger()

func toggle_ledger() -> void:
	if is_open:
		close_ledger()
	else:
		open_ledger()

func open_ledger() -> void:
	is_open = true
	_refresh_display()
	root_panel.visible = true
	## Gentle pause or slow time
	get_tree().paused = true

func close_ledger() -> void:
	is_open = false
	root_panel.visible = false
	get_tree().paused = false

func _refresh_display() -> void:
	if integrity_val:
		integrity_val.text = "%.1f / 100.0" % IntegrityManager.integrity
	if state_val:
		var state_str: String = IntegrityManager.get_current_state_name().replace("_", " ").to_upper()
		state_val.text = state_str
		if IntegrityManager.is_golden_charter():
			state_val.modulate = Color.GOLD
		elif IntegrityManager.is_persona_non_grata():
			state_val.modulate = Color.RED
		else:
			state_val.modulate = Color(0.8, 0.75, 0.6)
	if ink_val:
		ink_val.text = "%d / %d Drops" % [GameState.ink_current, GameState.ink_capacity]

	if not entries_tree:
		return

	entries_tree.clear()
	var root: TreeItem = entries_tree.create_item()
	entries_tree.hide_root = true

	## Trust Section
	var trust_header: TreeItem = entries_tree.create_item(root)
	trust_header.set_text(0, "── TRUST LEDGER (Honored Covenants) ──")
	trust_header.set_custom_color(0, Color(0.85, 0.75, 0.2))

	var trust_entries: Dictionary = TrustLedger.get_all_entries()
	if trust_entries.is_empty():
		var empty_item: TreeItem = entries_tree.create_item(trust_header)
		empty_item.set_text(0, "No covenanted hazards recorded.")
	else:
		for hid in trust_entries:
			var entry: Dictionary = trust_entries[hid]
			var item: TreeItem = entries_tree.create_item(trust_header)
			item.set_text(0, "• [%s] Trust Tier %d (%d oaths honored)" % [
				hid, entry.get("trust_tier", 0), entry.get("honored_count", 0)
			])

	## Grudge Section
	var grudge_header: TreeItem = entries_tree.create_item(root)
	grudge_header.set_text(0, "── GRUDGE MAP (Contract Fractures) ──")
	grudge_header.set_custom_color(0, Color(0.9, 0.25, 0.2))

	var grudge_entries: Dictionary = GrudgeMap.get_all_entries()
	var has_grudges: bool = false
	for hid in grudge_entries:
		var gentry: Dictionary = grudge_entries[hid]
		var tier: int = gentry.get("grudge_tier", 0)
		if tier > 0:
			has_grudges = true
			var gitem: TreeItem = entries_tree.create_item(grudge_header)
			var rancor_tag: String = " [ARCH-RANCOR]" if gentry.get("is_arch_rancor", false) else ""
			gitem.set_text(0, "✖ [%s] Grudge Tier %d%s (%d breaches)" % [
				hid, tier, rancor_tag, gentry.get("broken_count", 0)
			])
			gitem.set_custom_color(0, Color.RED)

	if not has_grudges:
		var no_grudge: TreeItem = entries_tree.create_item(grudge_header)
		no_grudge.set_text(0, "The Bedrock holds no active grievances.")
