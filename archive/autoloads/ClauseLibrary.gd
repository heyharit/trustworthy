extends Node
## ClauseLibrary — All oath fragment definitions.
## Single source of truth for every clause in the game.
## Clauses are loaded at startup; OathEngine queries this for valid combinations.

signal library_loaded

# ─── Clause Types ────────────────────────────────────────────────────────────
enum ClauseType { ANTECEDENT, CONSEQUENT, LIMITATION, SPECIAL }

# ─── Ink Grades ──────────────────────────────────────────────────────────────
enum InkGrade { STANDARD, REFINED, PLATINUM, VOID }

# ─── Clause Data Structure ───────────────────────────────────────────────────
## Each clause is a Dictionary:
## {
##   "id": String,           ## Unique identifier used by OathEngine
##   "display_name": String, ## Shown to player in UI
##   "latin_name": String,   ## Lore-accurate legal term
##   "type": ClauseType,
##   "base_ink_cost": int,   ## Before Integrity and grade modifiers
##   "ink_grade": InkGrade,  ## Minimum ink grade required
##   "description": String,  ## Flavor text shown in Notary Needle UI
##   "effect_key": String,   ## Key used by HazardBase to apply the effect
##   "is_discovered": bool,  ## Player must find Lost Clauses before using
##   "is_combinable": bool,  ## Can this clause participate in Clause Alchemy?
## }

var clauses: Dictionary = {}

func _ready() -> void:
	_register_all_clauses()
	library_loaded.emit()

# ─── Public API ──────────────────────────────────────────────────────────────
func get_clause(clause_id: String) -> Dictionary:
	return clauses.get(clause_id, {})

func get_clauses_of_type(type: ClauseType) -> Array:
	var result: Array = []
	for id in clauses:
		if clauses[id]["type"] == type:
			result.append(clauses[id])
	return result

func get_discovered_clauses() -> Array:
	var result: Array = []
	for id in clauses:
		if clauses[id]["is_discovered"]:
			result.append(clauses[id])
	return result

func discover_clause(clause_id: String) -> void:
	if clause_id in clauses:
		clauses[clause_id]["is_discovered"] = true

func calculate_oath_cost(clause_ids: Array) -> int:
	## Total cost = sum of clause costs × Integrity modifier, minimum 1
	var total: float = 0.0
	for cid in clause_ids:
		if cid in clauses:
			total += clauses[cid]["base_ink_cost"]
	total *= IntegrityManager.get_ink_cost_multiplier()
	return maxi(1, int(ceil(total)))

func try_clause_alchemy(clause_ids: Array) -> String:
	## Returns a special combo clause ID if a valid combination is found, else ""
	var sorted_ids: Array = clause_ids.duplicate()
	sorted_ids.sort()
	var key: String = ",".join(sorted_ids)
	return ALCHEMY_COMBINATIONS.get(key, "")

# ─── Clause Alchemy Lookup ───────────────────────────────────────────────────
## Keys are sorted, comma-joined clause ID strings.
## Values are the resulting combo clause ID.
const ALCHEMY_COMBINATIONS := {
	"hold,only_while_watched": "safe_harbor",
	"carry,freely,once": "reciprocating_ferry",
	"do_not_harm,name_known": "ward_sentinel",
	"hold,rhythmically,timed": "clockwork_stepping_stone",
	"carry,forbidden_zone,through": "contraband_causeway",
	"atonement,witnessed": "witnessed_atonement",
	"permanent,truth": "truth_door",
}

# ─── Clause Registration ─────────────────────────────────────────────────────
func _register_all_clauses() -> void:

	## ── ANTECEDENT CLAUSES (IF / Conditions) ───────────────────────────────
	_add({
		"id": "while_standing",
		"display_name": "While I stand upon you",
		"latin_name": "Dum Stat",
		"type": ClauseType.ANTECEDENT,
		"base_ink_cost": 1,
		"ink_grade": InkGrade.STANDARD,
		"description": "The oath activates while Vera occupies the hazard's surface.",
		"effect_key": "condition_occupancy",
		"is_discovered": true,
		"is_combinable": true,
	})
	_add({
		"id": "while_carrying_weight",
		"display_name": "While I carry weight",
		"latin_name": "Dum Onus Porto",
		"type": ClauseType.ANTECEDENT,
		"base_ink_cost": 1,
		"ink_grade": InkGrade.STANDARD,
		"description": "The oath activates whenever Vera is burdened by an object or NPC.",
		"effect_key": "condition_encumbered",
		"is_discovered": true,
		"is_combinable": true,
	})
	_add({
		"id": "only_while_watched",
		"display_name": "While I am observed",
		"latin_name": "Dum Observatur",
		"type": ClauseType.ANTECEDENT,
		"base_ink_cost": 2,
		"ink_grade": InkGrade.STANDARD,
		"description": "The oath holds only while a light source, NPC, or camera watches.",
		"effect_key": "condition_observed",
		"is_discovered": true,
		"is_combinable": true,
	})
	_add({
		"id": "when_auditor_absent",
		"display_name": "While the Auditor is not present",
		"latin_name": "Absente Censore",
		"type": ClauseType.ANTECEDENT,
		"base_ink_cost": 2,
		"ink_grade": InkGrade.REFINED,
		"description": "The oath is suspended if the Auditor enters the district.",
		"effect_key": "condition_auditor_absent",
		"is_discovered": false,
		"is_combinable": true,
	})
	_add({
		"id": "timed",
		"display_name": "For a count of ten",
		"latin_name": "Ad Tempus",
		"type": ClauseType.ANTECEDENT,
		"base_ink_cost": 1,
		"ink_grade": InkGrade.STANDARD,
		"description": "A temporal oath: active for 10 seconds, then the hazard is freed.",
		"effect_key": "condition_temporal",
		"is_discovered": true,
		"is_combinable": true,
	})
	_add({
		"id": "rhythmically",
		"display_name": "In time with my steps",
		"latin_name": "Ad Rhythmum",
		"type": ClauseType.ANTECEDENT,
		"base_ink_cost": 2,
		"ink_grade": InkGrade.STANDARD,
		"description": "The oath pulses to Vera's movement tempo — part of the Resonance Grid.",
		"effect_key": "condition_rhythmic",
		"is_discovered": false,
		"is_combinable": true,
	})

	## ── CONSEQUENT CLAUSES (THEN / Actions) ────────────────────────────────
	_add({
		"id": "hold",
		"display_name": "You will not move",
		"latin_name": "Stabilis Esto",
		"type": ClauseType.CONSEQUENT,
		"base_ink_cost": 1,
		"ink_grade": InkGrade.STANDARD,
		"description": "The hazard ceases all movement for the duration of the oath.",
		"effect_key": "effect_immobilize",
		"is_discovered": true,
		"is_combinable": true,
	})
	_add({
		"id": "carry",
		"display_name": "You will carry me",
		"latin_name": "Me Feras",
		"type": ClauseType.CONSEQUENT,
		"base_ink_cost": 2,
		"ink_grade": InkGrade.STANDARD,
		"description": "The hazard becomes a moving platform transporting Vera.",
		"effect_key": "effect_carry",
		"is_discovered": true,
		"is_combinable": true,
	})
	_add({
		"id": "do_not_harm",
		"display_name": "You will not harm",
		"latin_name": "Ne Noceas",
		"type": ClauseType.CONSEQUENT,
		"base_ink_cost": 2,
		"ink_grade": InkGrade.STANDARD,
		"description": "The hazard cannot deal damage to Vera for the oath's duration.",
		"effect_key": "effect_harmless",
		"is_discovered": true,
		"is_combinable": true,
	})
	_add({
		"id": "guide",
		"display_name": "You will lead me through",
		"latin_name": "Me Duc",
		"type": ClauseType.CONSEQUENT,
		"base_ink_cost": 3,
		"ink_grade": InkGrade.REFINED,
		"description": "The hazard navigates Vera through its jurisdiction safely.",
		"effect_key": "effect_guide",
		"is_discovered": false,
		"is_combinable": true,
	})
	_add({
		"id": "truth",
		"display_name": "You will answer me honestly",
		"latin_name": "Verum Dic",
		"type": ClauseType.CONSEQUENT,
		"base_ink_cost": 3,
		"ink_grade": InkGrade.REFINED,
		"description": "The hazard must answer one question truthfully — but the answer may be devastating.",
		"effect_key": "effect_truth",
		"is_discovered": false,
		"is_combinable": true,
	})
	_add({
		"id": "name_known",
		"display_name": "You will not harm anyone who speaks your name",
		"latin_name": "Nomen Tutum",
		"type": ClauseType.CONSEQUENT,
		"base_ink_cost": 2,
		"ink_grade": InkGrade.STANDARD,
		"description": "Safe corridor for those who know the hazard's true name. Reveals location to Auditor.",
		"effect_key": "effect_name_ward",
		"is_discovered": false,
		"is_combinable": true,
	})

	## ── LIMITATION CLAUSES (LEST / Constraints) ────────────────────────────
	_add({
		"id": "until_i_leave",
		"display_name": "Until I leave your surface",
		"latin_name": "Donec Discedam",
		"type": ClauseType.LIMITATION,
		"base_ink_cost": 0,
		"ink_grade": InkGrade.STANDARD,
		"description": "The oath expires the moment Vera steps off the hazard.",
		"effect_key": "limit_departure",
		"is_discovered": true,
		"is_combinable": true,
	})
	_add({
		"id": "once",
		"display_name": "Once only — then you are free",
		"latin_name": "Semel Tantum",
		"type": ClauseType.LIMITATION,
		"base_ink_cost": 0,
		"ink_grade": InkGrade.STANDARD,
		"description": "The oath executes exactly once, then permanently dissolves.",
		"effect_key": "limit_once",
		"is_discovered": true,
		"is_combinable": true,
	})
	_add({
		"id": "freely",
		"display_name": "Then be free to roam",
		"latin_name": "Liber Esto",
		"type": ClauseType.LIMITATION,
		"base_ink_cost": 0,
		"ink_grade": InkGrade.STANDARD,
		"description": "After fulfilling the oath, the hazard becomes a roaming ally.",
		"effect_key": "limit_free_after",
		"is_discovered": true,
		"is_combinable": true,
	})
	_add({
		"id": "permanent",
		"display_name": "For as long as you exist",
		"latin_name": "In Perpetuum",
		"type": ClauseType.LIMITATION,
		"base_ink_cost": 3,
		"ink_grade": InkGrade.PLATINUM,
		"description": "A permanent oath. Cannot be rescinded. Breaking it causes maximum Grudge escalation.",
		"effect_key": "limit_permanent",
		"is_discovered": false,
		"is_combinable": true,
	})
	_add({
		"id": "through",
		"display_name": "Through the forbidden zone",
		"latin_name": "Per Interdictum",
		"type": ClauseType.LIMITATION,
		"base_ink_cost": 2,
		"ink_grade": InkGrade.REFINED,
		"description": "The hazard operates within Auditor-restricted areas for the oath's duration.",
		"effect_key": "limit_forbidden_zone",
		"is_discovered": false,
		"is_combinable": true,
	})
	_add({
		"id": "forbidden_zone",
		"display_name": "Past the Auditor's seal",
		"latin_name": "Ultra Sigillum",
		"type": ClauseType.LIMITATION,
		"base_ink_cost": 3,
		"ink_grade": InkGrade.PLATINUM,
		"description": "Smuggles the player past Auditor jurisdiction boundaries.",
		"effect_key": "limit_smuggle",
		"is_discovered": false,
		"is_combinable": true,
	})

	## ── SPECIAL / LOST CLAUSES ─────────────────────────────────────────────
	_add({
		"id": "atonement",
		"display_name": "I acknowledge my wrong",
		"latin_name": "Satisfactio",
		"type": ClauseType.SPECIAL,
		"base_ink_cost": 4,
		"ink_grade": InkGrade.PLATINUM,
		"description": "An Atonement oath. Reduces a Grudge tier by 1 if accepted.",
		"effect_key": "special_atonement",
		"is_discovered": false,
		"is_combinable": true,
	})
	_add({
		"id": "witnessed",
		"display_name": "Before a living witness",
		"latin_name": "Coram Teste",
		"type": ClauseType.SPECIAL,
		"base_ink_cost": 0,
		"ink_grade": InkGrade.STANDARD,
		"description": "A Clerk witnesses the oath. Zero ink cost. Clerk suffers consequence if broken.",
		"effect_key": "special_witnessed",
		"is_discovered": false,
		"is_combinable": true,
	})

	## ── CLAUSE ALCHEMY RESULTS (not selectable individually) ───────────────
	_add({
		"id": "safe_harbor",
		"display_name": "Safe Harbor",
		"latin_name": "Portus Tutus",
		"type": ClauseType.SPECIAL,
		"base_ink_cost": 3,
		"ink_grade": InkGrade.REFINED,
		"description": "Platform holds only while observed. Vanishes in darkness.",
		"effect_key": "combo_safe_harbor",
		"is_discovered": false,
		"is_combinable": false,
	})
	_add({
		"id": "reciprocating_ferry",
		"display_name": "Reciprocating Ferry",
		"latin_name": "Nauta Liberatus",
		"type": ClauseType.SPECIAL,
		"base_ink_cost": 3,
		"ink_grade": InkGrade.STANDARD,
		"description": "Hazard carries Vera across a gap, then becomes a roaming ally.",
		"effect_key": "combo_ferry",
		"is_discovered": false,
		"is_combinable": false,
	})
	_add({
		"id": "ward_sentinel",
		"display_name": "Ward Sentinel",
		"latin_name": "Custos Nominis",
		"type": ClauseType.SPECIAL,
		"base_ink_cost": 4,
		"ink_grade": InkGrade.REFINED,
		"description": "Safe corridor for those who know the hazard's name. Reveals location to Auditor.",
		"effect_key": "combo_ward_sentinel",
		"is_discovered": false,
		"is_combinable": false,
	})
	_add({
		"id": "clockwork_stepping_stone",
		"display_name": "Clockwork Stepping Stone",
		"latin_name": "Gradus Horarius",
		"type": ClauseType.SPECIAL,
		"base_ink_cost": 4,
		"ink_grade": InkGrade.REFINED,
		"description": "Platform pulses on rhythmic beat. Part of the Clause Resonance Grid.",
		"effect_key": "combo_clockwork",
		"is_discovered": false,
		"is_combinable": false,
	})
	_add({
		"id": "contraband_causeway",
		"display_name": "Contraband Causeway",
		"latin_name": "Via Furtiva",
		"type": ClauseType.SPECIAL,
		"base_ink_cost": 6,
		"ink_grade": InkGrade.PLATINUM,
		"description": "Hazard smuggles Vera past Auditor jurisdiction boundaries.",
		"effect_key": "combo_contraband",
		"is_discovered": false,
		"is_combinable": false,
	})

func _add(clause_data: Dictionary) -> void:
	clauses[clause_data["id"]] = clause_data
