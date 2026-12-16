class_name ClerkBase
extends Area2D
## ClerkBase — Base class for all survivor Clerk NPCs in TRUSTWORTHY.
## Clerks reside in reinforced safe alcoves with brass mail slots.
## They provide:
##   1. Dialogue and Testimony Records
##   2. Map cartridges and Lost Clauses
##   3. Ink replenishment
##   4. The Witnessed Oath service (0 ink, Auditor-immune, Clerk pays on fracture)
##   5. Betrayal cord if player Integrity reaches Persona Non Grata

signal clerk_interacted(clerk: Node)
signal witnessed_oath_taken(hazard_id: String)
signal witness_consequence_suffered(injury_desc: String)
signal clerk_betrayed_player

@export var clerk_id: String = "clerk_undefined"
@export var clerk_name: String = "Unknown Clerk"
@export var district_id: int = 1
@export var title: String = "Municipal Clerk"
@export_multiline var greeting_text: String = "Identity required. State your petition."
@export_multiline var dilemma_text: String = "I have records... but I am so hungry."
@export var ink_gift_amount: int = 2
@export var has_witnessed_active_oath: bool = false
@export var witnessed_hazard_id: String = ""

# ─── Witness Consequence Stages (0 to 3) ─────────────────────────────────────
var injury_stage: int = 0
const INJURY_DESCRIPTIONS := [
	"Healthy, though trembling.",
	"First Fracture: Right arm petrified into porous limestone.",
	"Second Fracture: Vocal cords calcified into lead foil.",
	"Third Fracture: Fully transmuted into municipal salt pillar."
]

var _player_in_range: bool = false
var _has_given_gift: bool = false

@onready var interaction_prompt: Label = $InteractionPrompt
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("clerks")
	collision_layer = 32  ## Layer 6: clerk
	collision_mask = 2   ## Layer 2: vera

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if interaction_prompt:
		interaction_prompt.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range and event.is_action_pressed("interact"):
		interact()

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("vera"):
		_player_in_range = true
		if interaction_prompt:
			interaction_prompt.visible = true
			interaction_prompt.text = "[ F ] Speak with %s" % clerk_name

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("vera"):
		_player_in_range = false
		if interaction_prompt:
			interaction_prompt.visible = false

func interact() -> void:
	## Check if integrity is at rock bottom — clerk triggers panic alarm
	if IntegrityManager.is_persona_non_grata():
		_trigger_panic_betrayal()
		return

	clerk_interacted.emit(self)
	print("CLERK [%s]: \"%s\"" % [clerk_name, greeting_text])

	## Offer one-time ink subsidy if player is dry
	if not _has_given_gift and GameState.ink_current <= 2:
		_has_given_gift = true
		GameState.gain_ink(ink_gift_amount)
		print("CLERK [%s]: Provided %d drops of binding ink." % [clerk_name, ink_gift_amount])

func offer_witness(hazard_id: String) -> bool:
	## Swears the Clerk as legal witness to an oath
	if injury_stage >= 3:
		print("CLERK [%s]: Cannot witness. Transmuted to stone." % clerk_name)
		return false
	has_witnessed_active_oath = true
	witnessed_hazard_id = hazard_id
	witnessed_oath_taken.emit(hazard_id)
	print("CLERK [%s]: Witnessing oath with [%s]. Zero ink cost." % [clerk_name, hazard_id])
	return true

func get_witnessed_oath_hazard_id() -> String:
	return witnessed_hazard_id if has_witnessed_active_oath else ""

func suffer_witness_consequence() -> void:
	## Called by OathEngine when a witnessed oath fractures
	has_witnessed_active_oath = false
	witnessed_hazard_id = ""
	injury_stage = mini(3, injury_stage + 1)
	var desc: String = INJURY_DESCRIPTIONS[injury_stage]
	witness_consequence_suffered.emit(desc)
	print("CLERK [%s] SUFFERS CONTRACT FRACTURE: %s" % [clerk_name, desc])

	## Visual damage feedback on clerk sprite
	if sprite:
		var tween := create_tween()
		tween.tween_property(sprite, "modulate", Color(0.5, 0.5, 0.5, 1.0), 0.3)

func _trigger_panic_betrayal() -> void:
	print("CLERK [%s]: Terrorized by low integrity! Pulling emergency Auditor cord!" % clerk_name)
	clerk_betrayed_player.emit()
	var auditor: Node = get_tree().get_first_node_in_group("auditor")
	if auditor and auditor.has_method("receive_summon"):
		auditor.receive_summon(global_position, clerk_id)
