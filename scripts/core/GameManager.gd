extends Node
## GameManager — Core runtime controller for TRUSTWORTHY.
## Autoload singleton: GameManager
## Handles:
##   - Fast, instant level transitions (Level 1 to 5)
##   - 0.48s comic death delay with reason banner
##   - Procedural audio synthesis (jump, seal, death, win, ding, bounce)
##   - Global metrics

signal level_changed(level_idx: int)
signal player_died
signal oath_stamped(trap_name: String, promise_text: String)

var current_level: int = 1
const MAX_LEVELS: int = 5
var deaths: int = 0
var total_oaths_sworn: int = 0

var _audio_players: Dictionary = {}
var _is_respawning: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_init_procedural_sounds()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		quick_restart()

func play_sound(sfx_name: String) -> void:
	_play_sfx(sfx_name)

func trigger_death(reason: String) -> void:
	_handle_death(reason)

func quick_restart() -> void:
	deaths += 1
	_is_respawning = false
	get_tree().call_deferred("reload_current_scene")

func _handle_death(reason: String) -> void:
	if _is_respawning:
		return
	_is_respawning = true
	deaths += 1
	player_died.emit()
	_play_sfx("death")

	# Show death reason banner in HUD
	var hud := get_tree().root.find_child("MiniHUD", true, false)
	if hud and hud.has_method("show_death_banner"):
		hud.show_death_banner(reason)

	# Brief comic pause so player sees why they died, then instant reload
	await get_tree().create_timer(0.48).timeout
	_is_respawning = false
	get_tree().call_deferred("reload_current_scene")

func next_level() -> void:
	_play_sfx("win")
	current_level += 1
	var target := "res://scenes/levels/Victory.tscn" if current_level > MAX_LEVELS else "res://scenes/levels/Level%02d.tscn" % current_level
	get_tree().call_deferred("change_scene_to_file", target)

func load_level(idx: int) -> void:
	current_level = clamp(idx, 1, MAX_LEVELS)
	get_tree().call_deferred("change_scene_to_file", "res://scenes/levels/Level%02d.tscn" % current_level)

# ─── PROCEDURAL AUDIO SYNTHESIZER ──────────────────────────────────────────
func _init_procedural_sounds() -> void:
	_audio_players["jump"] = _create_player(_generate_jump_wav())
	_audio_players["seal"] = _create_player(_generate_clang_wav())
	_audio_players["death"] = _create_player(_generate_splat_wav())
	_audio_players["win"] = _create_player(_generate_win_wav())
	_audio_players["troll"] = _create_player(_generate_troll_wav())
	_audio_players["ding"] = _create_player(_generate_ding_wav())
	_audio_players["bounce"] = _create_player(_generate_bounce_wav())

func _play_sfx(sfx_name: String) -> void:
	if sfx_name in _audio_players:
		var p: AudioStreamPlayer = _audio_players[sfx_name]
		if p:
			p.play()

func _create_player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	return p

func _generate_jump_wav() -> AudioStreamWAV:
	var rate := 22050
	var samples := int(rate * 0.11)
	var data := PackedByteArray()
	data.resize(samples)
	for i in range(samples):
		var t: float = float(i) / rate
		var freq: float = 240.0 + (t / 0.11) * 320.0
		var val: float = sin(t * freq * TAU)
		var env: float = 1.0 - (float(i) / samples)
		var byte_val: int = int(clamp((val * env * 0.6 + 0.5) * 255.0, 0.0, 255.0))
		data[i] = byte_val
	return _make_wav(data, rate)

func _generate_clang_wav() -> AudioStreamWAV:
	var rate := 22050
	var samples := int(rate * 0.28)
	var data := PackedByteArray()
	data.resize(samples)
	for i in range(samples):
		var t: float = float(i) / rate
		var val: float = (
			sin(t * 520.0 * TAU) * 0.4 +
			sin(t * 880.0 * TAU) * 0.3 +
			sin(t * 1320.0 * TAU) * 0.2 +
			((randf() * 2.0 - 1.0) * 0.15)
		)
		var env: float = exp(-t * 10.0)
		var byte_val: int = int(clamp((val * env * 0.8 + 0.5) * 255.0, 0.0, 255.0))
		data[i] = byte_val
	return _make_wav(data, rate)

func _generate_splat_wav() -> AudioStreamWAV:
	var rate := 22050
	var samples := int(rate * 0.22)
	var data := PackedByteArray()
	data.resize(samples)
	for i in range(samples):
		var t: float = float(i) / rate
		var noise: float = (randf() * 2.0 - 1.0)
		var freq: float = 220.0 * exp(-t * 14.0)
		var val: float = sin(t * freq * TAU) * 0.5 + noise * 0.5
		var env: float = 1.0 - (float(i) / samples)
		var byte_val: int = int(clamp((val * env * 0.7 + 0.5) * 255.0, 0.0, 255.0))
		data[i] = byte_val
	return _make_wav(data, rate)

func _generate_win_wav() -> AudioStreamWAV:
	var rate := 22050
	var samples := int(rate * 0.45)
	var data := PackedByteArray()
	data.resize(samples)
	var notes := [523.25, 659.25, 783.99, 1046.50]
	for i in range(samples):
		var t: float = float(i) / rate
		var note_idx: int = mini(int(t / 0.11), 3)
		var freq: float = notes[note_idx]
		var val: float = sin(t * freq * TAU) * 0.7
		var env: float = 1.0 - (float(i) / samples) * 0.5
		var byte_val: int = int(clamp((val * env * 0.7 + 0.5) * 255.0, 0.0, 255.0))
		data[i] = byte_val
	return _make_wav(data, rate)

func _generate_troll_wav() -> AudioStreamWAV:
	var rate := 22050
	var samples := int(rate * 0.20)
	var data := PackedByteArray()
	data.resize(samples)
	for i in range(samples):
		var t: float = float(i) / rate
		var freq: float = 580.0 - (t / 0.20) * 340.0
		var val: float = sin(t * freq * TAU)
		var env: float = 1.0 - (float(i) / samples)
		var byte_val: int = int(clamp((val * env * 0.5 + 0.5) * 255.0, 0.0, 255.0))
		data[i] = byte_val
	return _make_wav(data, rate)

func _generate_ding_wav() -> AudioStreamWAV:
	var rate := 22050
	var samples := int(rate * 0.4)
	var data := PackedByteArray()
	data.resize(samples)
	for i in range(samples):
		var t: float = float(i) / rate
		var val: float = sin(t * 1174.66 * TAU) * 0.6 + sin(t * 2349.32 * TAU) * 0.3
		var env: float = exp(-t * 6.0)
		var byte_val: int = int(clamp((val * env * 0.7 + 0.5) * 255.0, 0.0, 255.0))
		data[i] = byte_val
	return _make_wav(data, rate)

func _generate_bounce_wav() -> AudioStreamWAV:
	var rate := 22050
	var samples := int(rate * 0.18)
	var data := PackedByteArray()
	data.resize(samples)
	for i in range(samples):
		var t: float = float(i) / rate
		var freq: float = 160.0 + (t / 0.18) * 440.0
		var val: float = sin(t * freq * TAU)
		var env: float = 1.0 - (float(i) / samples)
		var byte_val: int = int(clamp((val * env * 0.6 + 0.5) * 255.0, 0.0, 255.0))
		data[i] = byte_val
	return _make_wav(data, rate)

func _make_wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
