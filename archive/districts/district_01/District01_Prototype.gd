extends Node2D
## District01_Prototype.gd — Phase 0 test room.
## Layout:
##   Left platform  → Vera spawns here
##   Three collapsing floor tiles bridge a gap to PlatformC
##   PlatformC      → jump to ExitPlatform
##   ExitPlatform   → [ REGISTRY ] — the "win" marker
##
## The three collapsing tiles are the oath challenge.
## Without an oath: they collapse before you can cross.
## With a bound oath (hold / until_i_leave): they hold.
## Break an oath mid-cross: Contract Fracture.
##
## Controls:
##   A/D or Arrow Keys  — Move
##   Space or Up Arrow  — Jump
##   S or Down Arrow    — Slide
##   E                  — Notary Needle (approach collapsing tile first)
##   T                  — Open Trust Ledger (placeholder)
##   Escape             — Pause

@onready var vera_spawn: Marker2D = $VeraSpawn
@onready var ink_label: Label = get_node_or_null("DebugHUD/InkLabel")

var _debug_update_timer: float = 0.0

func _ready() -> void:
	## Register all hazards in this scene with DistrictManager
	for hazard in $Hazards.get_children():
		if hazard.has_method("get_hazard_id"):
			DistrictManager.register_hazard(1, hazard.get_hazard_id())

	## Connect signals for debug HUD
	GameState.ink_changed.connect(_on_ink_changed)
	IntegrityManager.integrity_changed.connect(_on_integrity_changed)
	OathEngine.oath_sealed.connect(_on_oath_sealed)
	OathEngine.contract_fracture.connect(_on_contract_fracture)

	_update_ink_label()

	print("═══════════════════════════════════════════════════════")
	print("  TRUSTWORTHY — Phase 0 Prototype                      ")
	print("  District I: Vestibule of First Petitions             ")
	print("─────────────────────────────────────────────────────── ")
	print("  Three collapsing tiles bridge the gap to the exit.   ")
	print("  Press E near a tile to negotiate with it.            ")
	print("  Select IF + THEN + LEST clauses, align wheel, ENTER. ")
	print("  Break a promise → Contract Fracture.                  ")
	print("═══════════════════════════════════════════════════════")

func _process(delta: float) -> void:
	## Periodic debug label refresh
	_debug_update_timer += delta
	if _debug_update_timer >= 0.25:
		_debug_update_timer = 0.0
		_update_ink_label()

func _update_ink_label() -> void:
	if ink_label:
		ink_label.text = (
			"Ink: %d / %d   |   Integrity: %.0f   |   Run: %d\n" +
			"Oaths Honored: %d   |   Oaths Broken: %d"
		) % [
			GameState.ink_current,
			GameState.ink_capacity,
			IntegrityManager.integrity,
			GameState.run_number,
			GameState.oaths_honored_this_run,
			GameState.oaths_broken_this_run
		]

func _on_ink_changed(_new: int, _max: int) -> void:
	_update_ink_label()

func _on_integrity_changed(_val: float, _delta: float, _reason: String) -> void:
	_update_ink_label()

func _on_oath_sealed(hazard_id: String, clause_ids: Array, _oath_data: Dictionary) -> void:
	print("✦ OATH SEALED with [%s] — Clauses: %s" % [hazard_id, str(clause_ids)])

func _on_contract_fracture(hazard_id: String, _clauses: Array) -> void:
	print("✖ CONTRACT FRACTURE — [%s] holds a grudge." % hazard_id)
