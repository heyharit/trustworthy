extends Node
## AudioManager — Music buses, Auditor proximity DSP, hazard voice SFX.
## Implements "Bureaucratic Concrète" audio philosophy from the GDD.
## All music transitions are reactive to world state, not triggered manually.

signal auditor_proximity_changed(proximity: float)  ## 0.0 = far, 1.0 = imminent

# ─── Audio Bus Indices (configure in Godot AudioServer) ──────────────────────
## Bus layout expected:
## 0: Master
## 1: Music       → children: District motif players
## 2: Hazards     → all hazard SFX
## 3: UI          → oath sealing, ledger sounds
## 4: Vera        → footsteps, breath, grunts
## 5: Auditor     → paper, stamps, auditor voice
## 6: Ambience    → district-specific background drone

# ─── Auditor Proximity DSP ───────────────────────────────────────────────────
## As Auditor gets closer (0.0 → 1.0):
##   - Music bus: analog tape saturation increases (PitchShift effect)
##   - Music bus: wow/flutter pitch warping (AudioEffectPitchShift)
##   - Music bus: 120Hz brickwall low-pass activates (AudioEffectLowPassFilter)
##   - At 1.0 proximity: 15-second Stasis Bell audio cut

var _auditor_proximity: float = 0.0  ## 0.0 = safe, 1.0 = caught

## District motif players — one per district
var _district_players: Array[AudioStreamPlayer] = []
var _current_district: int = 1
var _ambience_player: AudioStreamPlayer = null

func _ready() -> void:
	_setup_audio_buses()

func _setup_audio_buses() -> void:
	## Programmatically add DSP effects to the Music bus.
	## Actual audio effect configuration happens in the Godot editor,
	## but this registers our dynamic controllers.
	pass  ## Effects applied via set_bus_effect_enabled in update_auditor_proximity()

# ─── Auditor Proximity ───────────────────────────────────────────────────────
func update_auditor_proximity(proximity: float) -> void:
	## Call from Auditor node every frame with normalized proximity value.
	_auditor_proximity = clampf(proximity, 0.0, 1.0)
	auditor_proximity_changed.emit(_auditor_proximity)
	_apply_proximity_dsp(_auditor_proximity)

func _apply_proximity_dsp(proximity: float) -> void:
	## Modulate music bus effects based on proximity.
	## Bus effect indices must match Godot AudioServer bus setup.
	var music_bus_idx: int = AudioServer.get_bus_index("Music")
	if music_bus_idx < 0:
		return

	## Pitch instability — increases with proximity
	## Effect index 0 = AudioEffectPitchShift on Music bus
	if AudioServer.get_bus_effect_count(music_bus_idx) > 0:
		var pitch_effect = AudioServer.get_bus_effect(music_bus_idx, 0)
		if pitch_effect is AudioEffectPitchShift:
			## Subtle detuning: max ±0.08 semitones at full proximity
			pitch_effect.pitch_scale = 1.0 + (randf_range(-0.04, 0.04) * proximity)

	## Low-pass filter — brickwall at high proximity
	## Effect index 1 = AudioEffectLowPassFilter on Music bus
	if AudioServer.get_bus_effect_count(music_bus_idx) > 1:
		var lpf_effect = AudioServer.get_bus_effect(music_bus_idx, 1)
		if lpf_effect is AudioEffectLowPassFilter:
			## Cutoff drops from 20000Hz to 200Hz as auditor closes in
			lpf_effect.cutoff_hz = lerpf(20000.0, 200.0, proximity * proximity)

# ─── District Music ──────────────────────────────────────────────────────────
func transition_to_district(district_id: int) -> void:
	## Crossfade between district motifs.
	_current_district = district_id
	## Actual stream assignment handled when audio assets exist.
	## Placeholder: log the transition.
	print("AudioManager: Transitioning to District %d motif" % district_id)

func play_sound(sfx_path: String, bus: String = "Hazards") -> void:
	## Fire-and-forget SFX playback.
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.bus = bus
	## Stream loaded when asset exists:
	## player.stream = load(sfx_path)
	player.play()
	player.finished.connect(player.queue_free)

# ─── Oath Audio Events ───────────────────────────────────────────────────────
func play_oath_seal_sound() -> void:
	## Three-layer: brass stamp thud + ink sizzle + golden tuning fork triad.
	## Wired to OathEngine.oath_sealed signal in scene setup.
	print("AudioManager: Oath seal sound")

func play_contract_fracture_sound() -> void:
	## Piano wire snap + 105dB impact + grinding metal.
	print("AudioManager: Contract Fracture sound")

func play_negotiation_start_sound() -> void:
	## Ambient sound collapses to dry close-miked scratching pen.
	print("AudioManager: Negotiation start — ambient collapse")

func play_negotiation_end_sound(was_sealed: bool) -> void:
	if was_sealed:
		play_oath_seal_sound()
	else:
		print("AudioManager: Negotiation cancelled — ambient restore")

# ─── Connect to Engine Signals ───────────────────────────────────────────────
func _connect_signals() -> void:
	OathEngine.oath_sealed.connect(func(_hid, _clauses, _data): play_oath_seal_sound())
	OathEngine.contract_fracture.connect(func(_hid, _clauses): play_contract_fracture_sound())
	OathEngine.negotiation_started.connect(func(_hazard): play_negotiation_start_sound())
	OathEngine.negotiation_ended.connect(func(_hazard, sealed): play_negotiation_end_sound(sealed))
