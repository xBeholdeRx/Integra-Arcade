class_name SfxPlayer
extends Node

## Процедурный 8-битный синтезатор звуков и лёгкой фоновой музыки подземелья
## (AudioStreamWAV в памяти, без внешних аудиофайлов).

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 6

var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _next_player: int = 0
var _streams: Dictionary = {}

var volume: float = 0.8
var music_volume: float = 0.55
var muted: bool = false
var _music_ducked: bool = false


func _ready() -> void:
	for _i: int in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)

	_streams["move"] = _gen_sweep(190.0, 105.0, 0.065, "square", 0.28)
	_streams["shift_rook"] = _gen_notes(PackedFloat32Array([240.0, 360.0]), 0.045, "square", 0.24)
	_streams["shift_bishop"] = _gen_notes(PackedFloat32Array([310.0, 465.0]), 0.045, "square", 0.24)
	_streams["shift_knight"] = _gen_notes(PackedFloat32Array([380.0, 570.0]), 0.045, "square", 0.24)
	_streams["coin"] = _gen_notes(PackedFloat32Array([659.25, 987.77]), 0.065, "square", 0.30)
	_streams["strike"] = _gen_strike(0.18, 0.34)
	_streams["wave_tick"] = _gen_strike(0.085, 0.22)
	_streams["expand"] = _gen_notes(PackedFloat32Array([392.0, 493.88, 587.33, 783.99]), 0.075, "square", 0.30)
	_streams["powerup"] = _gen_notes(PackedFloat32Array([523.25, 659.25, 1046.5]), 0.06, "square", 0.28)
	_streams["shield_break"] = _gen_notes(PackedFloat32Array([784.0, 523.25, 293.66]), 0.055, "square", 0.32)
	_streams["game_over"] = _gen_notes(PackedFloat32Array([329.63, 277.18, 220.0, 146.83]), 0.105, "square", 0.30)
	_streams["ui"] = _gen_sweep(520.0, 410.0, 0.035, "square", 0.18)

	# Лёгкая зацикленная 8-битная мелодия тёмного подземелья (ре минор)
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	_music_player.stream = _gen_dungeon_bgm()
	_update_music_state()


func apply_settings(settings: SettingsManager) -> void:
	volume = settings.sfx_volume
	music_volume = settings.music_volume
	muted = settings.sfx_muted
	_update_music_state()


func set_music_ducked(ducked: bool) -> void:
	if _music_ducked == ducked:
		return
	_music_ducked = ducked
	_update_music_state()


func _update_music_state() -> void:
	if _music_player == null:
		return

	if muted or music_volume <= 0.001:
		if _music_player.playing:
			_music_player.stop()
		return

	var effective: float = music_volume * (0.55 if _music_ducked else 1.0)
	_music_player.volume_db = linear_to_db(maxf(effective, 0.001))
	if not _music_player.playing:
		_music_player.play()


func play_move() -> void:
	_play("move")


func play_shift(piece: ChessRules.PieceType) -> void:
	match piece:
		ChessRules.PieceType.ROOK:
			_play("shift_rook")
		ChessRules.PieceType.BISHOP:
			_play("shift_bishop")
		ChessRules.PieceType.KNIGHT:
			_play("shift_knight")


func play_coin(combo: int = 1) -> void:
	var pitch: float = 1.0 + float(clampi(combo - 1, 0, 5)) * 0.07
	_play("coin", pitch)


func play_strike() -> void:
	_play("strike")


func play_wave_tick(step_index: int = 0) -> void:
	var pitch: float = 0.92 + float(clampi(step_index, 0, 10)) * 0.035
	_play("wave_tick", pitch)


func play_expand() -> void:
	_play("expand")


func play_powerup() -> void:
	_play("powerup")


func play_shield_break() -> void:
	_play("shield_break")


func play_game_over() -> void:
	_play("game_over")


func play_ui_click() -> void:
	_play("ui")


func _play(sound_key: String, pitch_scale: float = 1.0) -> void:
	if muted or volume <= 0.001:
		return
	if not _streams.has(sound_key) or _players.is_empty():
		return

	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = _streams[sound_key] as AudioStreamWAV
	player.pitch_scale = pitch_scale
	player.volume_db = linear_to_db(volume)
	player.play()


func _make_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
	return wav


func _triangle(phase: float) -> float:
	var t: float = fposmod(phase / TAU, 1.0)
	return 4.0 * absf(t - 0.5) - 1.0


func _gen_dungeon_bgm() -> AudioStreamWAV:
	# Спокойная 8-тактовая мелодия в ре миноре (Dm -> Bb -> Gm -> A -> Dm -> C -> Bb -> A)
	# Мягкие треугольные волны (без резкого писка) + тёплый низкий бас.
	var step_sec: float = 0.24
	var samples_per_step: int = int(step_sec * float(SAMPLE_RATE))

	# 32 шага (~7.68 сек плавного цикла)
	var melody: PackedFloat32Array = PackedFloat32Array([
		293.66, 349.23, 440.00, 349.23,   # Dm: D4 F4 A4 F4
		233.08, 293.66, 349.23, 293.66,   # Bb: Bb3 D4 F4 D4
		196.00, 293.66, 392.00, 349.23,   # Gm: G3 D4 G4 F4
		220.00, 277.18, 329.63, 277.18,   # A : A3 C#4 E4 C#4
		293.66, 440.00, 523.25, 440.00,   # Dm: D4 A4 C5 A4
		261.63, 329.63, 392.00, 329.63,   # C : C4 E4 G4 E4
		233.08, 349.23, 440.00, 349.23,   # Bb: Bb3 F4 A4 F4
		220.00, 329.63, 277.18, 220.00,   # A : A3 E4 C#4 A3
	])

	var bass: PackedFloat32Array = PackedFloat32Array([
		146.83, 146.83, 116.54, 116.54,
		98.00,  98.00,  110.00, 110.00,
		146.83, 146.83, 130.81, 130.81,
		116.54, 116.54, 110.00, 110.00,
	])

	var total_samples: int = melody.size() * samples_per_step
	var data: PackedByteArray = PackedByteArray()
	data.resize(total_samples * 2)

	var lead_phase: float = 0.0
	var bass_phase: float = 0.0
	var pulse_phase: float = 0.0

	for s: int in range(melody.size()):
		var lead_freq: float = melody[s]
		var bass_freq: float = bass[floori(float(s) / 2.0)]
		var shimmer_freq: float = lead_freq * 2.0

		for i: int in range(samples_per_step):
			var idx: int = s * samples_per_step + i
			var local_t: float = float(i) / float(samples_per_step)

			lead_phase += TAU * lead_freq / float(SAMPLE_RATE)
			bass_phase += TAU * bass_freq / float(SAMPLE_RATE)
			pulse_phase += TAU * shimmer_freq / float(SAMPLE_RATE)

			# Плавная огибающая ноты (без щелчков)
			var attack: float = minf(local_t * 14.0, 1.0)
			var release: float = minf((1.0 - local_t) * 8.0, 1.0)
			var lead_env: float = attack * (0.45 + 0.55 * (1.0 - local_t)) * release
			var bass_env: float = 0.65 + 0.35 * (1.0 - local_t)

			var lead_sig: float = _triangle(lead_phase) * 0.11 * lead_env
			var bass_sig: float = _triangle(bass_phase) * 0.095 * bass_env
			# Очень тихий 8-битный «перелив» на октаву выше в начале каждой 4-й ноты
			var shimmer_sig: float = 0.0
			if s % 4 == 0:
				var sq: float = 1.0 if sin(pulse_phase) >= 0.0 else -1.0
				shimmer_sig = sq * 0.018 * (1.0 - local_t) * (1.0 - local_t)

			var mixed: float = lead_sig + bass_sig + shimmer_sig
			var val: int = clampi(int(mixed * 32767.0), -32768, 32767)
			data.encode_s16(idx * 2, val)

	var wav: AudioStreamWAV = _make_wav(data)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	return wav


func _gen_sweep(
	start_freq: float,
	end_freq: float,
	duration: float,
	wave: String,
	amp: float
) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)

	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(start_freq, end_freq, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = (1.0 - t) * (1.0 - t)
		var raw: float = (1.0 if sin(phase) >= 0.0 else -1.0) if wave == "square" else sin(phase)
		var val: int = clampi(int(raw * env * amp * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, val)

	return _make_wav(data)


func _gen_notes(
	freqs: PackedFloat32Array,
	note_duration: float,
	wave: String,
	amp: float
) -> AudioStreamWAV:
	var per_note: int = maxi(1, int(note_duration * float(SAMPLE_RATE)))
	var total: int = per_note * freqs.size()
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)

	var phase: float = 0.0
	for n: int in range(freqs.size()):
		var freq: float = freqs[n]
		for i: int in range(per_note):
			var idx: int = n * per_note + i
			var local_t: float = float(i) / float(per_note)
			phase += TAU * freq / float(SAMPLE_RATE)
			var env: float = minf(local_t * 12.0, 1.0) * (1.0 - local_t * 0.75)
			var raw: float = (1.0 if sin(phase) >= 0.0 else -1.0) if wave == "square" else sin(phase)
			var val: int = clampi(int(raw * env * amp * 32767.0), -32768, 32767)
			data.encode_s16(idx * 2, val)

	return _make_wav(data)


func _gen_strike(duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 777
	var phase: float = 0.0
	var held_noise: float = 0.0

	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(150.0, 48.0, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		if i % 4 == 0:
			held_noise = rng.randf_range(-1.0, 1.0)
		var tone: float = 1.0 if sin(phase) >= 0.0 else -1.0
		var env: float = pow(1.0 - t, 1.7)
		var mixed: float = (tone * 0.55 + held_noise * 0.45) * env * amp
		var val: int = clampi(int(mixed * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, val)

	return _make_wav(data)
