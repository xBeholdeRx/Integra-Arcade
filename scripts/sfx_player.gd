class_name SfxPlayer
extends Node

## Процедурный 8-битный синтезатор звуков (AudioStreamWAV в памяти).
## Работает без внешних звуковых файлов и сразу уважает громкость / Mute из SettingsManager.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 6

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _streams: Dictionary = {}

var volume: float = 0.8
var muted: bool = false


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
	_streams["expand"] = _gen_notes(PackedFloat32Array([392.0, 493.88, 587.33, 783.99]), 0.075, "square", 0.30)
	_streams["game_over"] = _gen_notes(PackedFloat32Array([329.63, 277.18, 220.0, 146.83]), 0.105, "square", 0.30)
	_streams["ui"] = _gen_sweep(520.0, 410.0, 0.035, "square", 0.18)


func apply_settings(settings: SettingsManager) -> void:
	volume = settings.sfx_volume
	muted = settings.sfx_muted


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


func play_coin() -> void:
	_play("coin")


func play_strike() -> void:
	_play("strike")


func play_expand() -> void:
	_play("expand")


func play_game_over() -> void:
	_play("game_over")


func play_ui_click() -> void:
	_play("ui")


func _play(sound_key: String) -> void:
	if muted or volume <= 0.001:
		return
	if not _streams.has(sound_key) or _players.is_empty():
		return

	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = _streams[sound_key] as AudioStreamWAV
	player.volume_db = linear_to_db(volume)
	player.play()


func _make_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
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
		# Низкий 8-битный импульс + ретро-шум (sample-and-hold)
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
