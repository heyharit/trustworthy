class_name MiniHUD
extends CanvasLayer
## MiniHUD — Ultra clean, arcade HUD with Covenant notifications and comic Death Banner.

@onready var stage_label: Label = $TopCenter/StageLabel
@onready var deaths_label: Label = $TopLeft/DeathsLabel
@onready var hint_label: Label = $BottomCenter/HintLabel
@onready var covenant_label: Label = $TopCenter/CovenantLabel
@onready var death_banner: Control = $DeathBanner
@onready var death_reason: Label = $DeathBanner/VBox/Reason

func _ready() -> void:
	layer = 10
	if stage_label:
		stage_label.text = "STAGE %d" % GameManager.current_level
	if deaths_label:
		deaths_label.text = "DEATHS: %d" % GameManager.deaths

	GameManager.player_died.connect(func():
		if deaths_label:
			deaths_label.text = "DEATHS: %d" % GameManager.deaths
	)

func set_level_name(title: String, hint: String = "[A/D] Move   [SPACE] Jump   [E or CLICK] Oath Seal   [R] Retry") -> void:
	if stage_label:
		stage_label.text = "STAGE %d: %s" % [GameManager.current_level, title.to_upper()]
	if hint_label:
		hint_label.text = hint

func show_covenant(covenant_text: String) -> void:
	if covenant_label:
		covenant_label.text = "⚠ " + covenant_text
		covenant_label.visible = true
		covenant_label.modulate = Color(1.0, 0.4, 0.2, 1.0)
		var t := create_tween()
		t.set_loops()
		t.tween_property(covenant_label, "modulate:a", 0.4, 0.35)
		t.tween_property(covenant_label, "modulate:a", 1.0, 0.35)

func show_death_banner(reason: String) -> void:
	if death_banner:
		if death_reason:
			death_reason.text = reason
		death_banner.visible = true
		death_banner.scale = Vector2(1.25, 1.25)
		death_banner.pivot_offset = death_banner.size * 0.5
		var t := create_tween()
		t.tween_property(death_banner, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
