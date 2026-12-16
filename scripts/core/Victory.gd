class_name VictoryScreen
extends Control
## VictoryScreen — Triumphant endgame certificate.

@onready var deaths_label: Label = $VBox/DeathsLabel

func _ready() -> void:
	if deaths_label:
		deaths_label.text = "CIVIC CASUALTIES: %d DEATHS   |   OATHS RATIFIED: %d" % [
			GameManager.deaths,
			GameManager.total_oaths_sworn
		]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump") or event.is_action_pressed("ui_accept") or event.is_action_pressed("restart"):
		GameManager.deaths = 0
		GameManager.total_oaths_sworn = 0
		GameManager.load_level(1)
