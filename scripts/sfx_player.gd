class_name SfxPlayer
extends Node

## Процедурный мрачный готический саунд-дизайн (без внешних аудиофайлов):
## - Глухие каменные стуки фигур, звон клинка при срубании чёрного врага,
##   соборный колокол удара, хрустальные перезвоны монет и рун.
## - Мрачный зацикленный органно-виолончельный эмбиент в ре миноре.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 8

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

	_streams["move"] = _gen_stone_clack(145.0, 58.0, 0.085, 0.42)
	_streams["shift_rook"] = _gen_stone_lock(180.0, 270.0, 0.11, 0.34)
	_streams["shift_bishop"] = _gen_bell_chime(PackedFloat32Array([440.0, 659.25]), 0.08, 0.24)
	_streams["shift_knight"] = _gen_stone_clack(280.0, 120.0, 0.09, 0.36)
	_streams["coin"] = _gen_bell_chime(PackedFloat32Array([587.33, 880.0]), 0.10, 0.30)
	_streams["enemy_kill"] = _gen_blade_shatter(0.26, 0.48)
	_streams["strike"] = _gen_cathedral_toll(110.0, 0.34, 0.44)
	_streams["wave_tick"] = _gen_ember_whoosh(0.11, 0.26)
	_streams["expand"] = _gen_cathedral_chord(PackedFloat32Array([146.83, 220.0, 293.66, 440.0]), 0.55, 0.36)
	_streams["powerup"] = _gen_bell_chime(PackedFloat32Array([440.0, 587.33, 880.0]), 0.11, 0.32)
	_streams["shield_break"] = _gen_glass_shatter(0.28, 0.42)
	_streams["game_over"] = _gen_cathedral_chord(PackedFloat32Array([146.83, 174.61, 207.65, 110.0]), 0.72, 0.40)
	_streams["ui"] = _gen_stone_clack(340.0, 180.0, 0.045, 0.22)

	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	_music_player.stream = _gen_gothic_ambient_bgm()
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

	var effective: float = music_volume * (0.48 if _music_ducked else 1.0)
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
	var pitch: float = 1.0 + float(clampi(combo - 1, 0, 5)) * 0.06
	_play("coin", pitch)


func play_enemy_kill() -> void:
	_play("enemy_kill")


func play_strike() -> void:
	_play("strike")


func play_wave_tick(step_index: int = 0) -> void:
	var pitch: float = 0.88 + float(clampi(step_index, 0, 10)) * 0.032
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


## Глухой благородный стук каменной шахматной фигуры о плиту
func _gen_stone_clack(start_freq: float, end_freq: float, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 101
	var phase: float = 0.0
	var lp_noise: float = 0.0

	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(start_freq, end_freq, pow(t, 0.5))
		phase += TAU * freq / float(SAMPLE_RATE)
		lp_noise = lp_noise * 0.72 + rng.randf_range(-1.0, 1.0) * 0.28
		var click_env: float = exp(-t * 18.0)
		var body_env: float = exp(-t * 8.5)
		var sig: float = (sin(phase) * 0.65 + sin(phase * 2.13) * 0.22) * body_env + lp_noise * 0.55 * click_env
		var val: int = clampi(int(sig * amp * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, val)
	return _make_wav(data)


## Каменный сдвиг / металлическая защёлка при смене фигуры
func _gen_stone_lock(f1: float, f2: float, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var p1: float = 0.0
	var p2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		p1 += TAU * f1 / float(SAMPLE_RATE)
		p2 += TAU * f2 / float(SAMPLE_RATE)
		var env: float = minf(t * 25.0, 1.0) * exp(-t * 6.5)
		var sig: float = (sin(p1) * 0.55 + sin(p2) * 0.35 + sin(p2 * 1.5) * 0.15) * env
		data.encode_s16(i * 2, clampi(int(sig * amp * 32767.0), -32768, 32767))
	return _make_wav(data)


## Серебряный колокольчик / хрустальный перезвон (монеты, руны, Слон)
func _gen_bell_chime(freqs: PackedFloat32Array, step_dur: float, amp: float) -> AudioStreamWAV:
	var step_samples: int = maxi(1, int(step_dur * float(SAMPLE_RATE)))
	var tail_samples: int = int(0.24 * float(SAMPLE_RATE))
	var total: int = step_samples * freqs.size() + tail_samples
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)

	for i: int in range(total):
		var sum: float = 0.0
		var sec: float = float(i) / float(SAMPLE_RATE)
		for n: int in range(freqs.size()):
			var onset: float = float(n) * step_dur
			if sec >= onset:
				var dt: float = sec - onset
				var env: float = minf(dt * 80.0, 1.0) * exp(-dt * 9.5)
				var f: float = freqs[n]
				sum += (sin(TAU * f * dt) * 0.62 + sin(TAU * f * 2.0 * dt) * 0.24 + sin(TAU * f * 3.01 * dt) * 0.14) * env
		data.encode_s16(i * 2, clampi(int(sum * amp * 32767.0), -32768, 32767))
	return _make_wav(data)


## Стальной звон клинка + раскол обсидиана (срубание чёрного врага!)
func _gen_blade_shatter(duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 404
	var sub_phase: float = 0.0
	var prev_n: float = 0.0

	for i: int in range(count):
		var t: float = float(i) / float(count)
		var sec: float = float(i) / float(SAMPLE_RATE)
		var sub_f: float = lerpf(165.0, 48.0, t)
		sub_phase += TAU * sub_f / float(SAMPLE_RATE)
		var wn: float = rng.randf_range(-1.0, 1.0)
		var hp_n: float = wn - prev_n * 0.82
		prev_n = wn
		# Металлические негармонические обертоны клинка
		var ring: float = (
			sin(TAU * 920.0 * sec) * 0.30
			+ sin(TAU * 1480.0 * sec) * 0.25
			+ sin(TAU * 2310.0 * sec) * 0.18
		) * exp(-t * 8.5)
		var sub: float = sin(sub_phase) * 0.65 * exp(-t * 9.0)
		var crunch: float = hp_n * 0.45 * exp(-t * 14.0)
		var mixed: float = (sub + ring + crunch) * amp
		data.encode_s16(i * 2, clampi(int(mixed * 32767.0), -32768, 32767))
	return _make_wav(data)


## Глубокий готический удар колокола + грохот (красная атака)
func _gen_cathedral_toll(base_freq: float, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 666
	var lp: float = 0.0

	for i: int in range(count):
		var t: float = float(i) / float(count)
		var sec: float = float(i) / float(SAMPLE_RATE)
		lp = lp * 0.86 + rng.randf_range(-1.0, 1.0) * 0.14
		var bell: float = (
			sin(TAU * base_freq * sec) * 0.55
			+ sin(TAU * base_freq * 1.98 * sec) * 0.28
			+ sin(TAU * base_freq * 2.42 * sec) * 0.17
		) * exp(-t * 5.2)
		var rumble: float = lp * 0.60 * exp(-t * 7.5)
		var sig: float = (bell + rumble) * amp
		data.encode_s16(i * 2, clampi(int(sig * 32767.0), -32768, 32767))
	return _make_wav(data)


## Мягкий огненно-каменный шорох шага волны / пешки
func _gen_ember_whoosh(duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 212
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		phase += TAU * lerpf(210.0, 82.0, t) / float(SAMPLE_RATE)
		lp = lp * 0.78 + rng.randf_range(-1.0, 1.0) * 0.22
		var env: float = sin(PI * t) * (1.0 - t * 0.4)
		var sig: float = (sin(phase) * 0.45 + lp * 0.65) * env * amp
		data.encode_s16(i * 2, clampi(int(sig * 32767.0), -32768, 32767))
	return _make_wav(data)


## Звон разбитого хрустального щита
func _gen_glass_shatter(duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 909
	var prev_n: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var sec: float = float(i) / float(SAMPLE_RATE)
		var wn: float = rng.randf_range(-1.0, 1.0)
		var hp: float = wn - prev_n * 0.90
		prev_n = wn
		var shards: float = (
			sin(TAU * 1320.0 * sec) * 0.30
			+ sin(TAU * 1890.0 * sec) * 0.25
			+ sin(TAU * 2740.0 * sec) * 0.20
		) * exp(-t * 9.0)
		var sig: float = (shards + hp * 0.42 * exp(-t * 10.0)) * amp
		data.encode_s16(i * 2, clampi(int(sig * 32767.0), -32768, 32767))
	return _make_wav(data)


## Торжественный мрачный органный аккорд (расширение арены / Game Over)
func _gen_cathedral_chord(freqs: PackedFloat32Array, duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * float(SAMPLE_RATE)))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var sec: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(t * 10.0, 1.0) * pow(1.0 - t, 1.6)
		var sum: float = 0.0
		for f: float in freqs:
			sum += (sin(TAU * f * sec) * 0.65 + sin(TAU * f * 2.0 * sec) * 0.25 + sin(TAU * f * 3.0 * sec) * 0.10)
		sum /= float(maxi(freqs.size(), 1))
		data.encode_s16(i * 2, clampi(int(sum * env * amp * 32767.0), -32768, 32767))
	return _make_wav(data)


## Мрачный готический органно-струнный эмбиент в ре миноре (бесшовный цикл 12.8с)
func _gen_gothic_ambient_bgm() -> AudioStreamWAV:
	var bar_sec: float = 1.6
	var bar_samples: int = int(bar_sec * float(SAMPLE_RATE))
	# 8 мрачных аккордов: Dm -> Bb -> Gm -> A7 -> Dm -> C -> Bb -> A
	var bass_roots: PackedFloat32Array = PackedFloat32Array([
		73.42, 58.27, 98.00, 110.00,
		73.42, 65.41, 58.27, 55.00,
	])
	var pad_thirds: PackedFloat32Array = PackedFloat32Array([
		174.61, 146.83, 233.08, 220.00,
		174.61, 164.81, 146.83, 138.59,
	])
	var pad_fifths: PackedFloat32Array = PackedFloat32Array([
		220.00, 174.61, 293.66, 277.18,
		220.00, 196.00, 174.61, 164.81,
	])
	# Медленная готическая мелодия колокольчика/арфы (по 2 ноты на такт)
	var bell_notes: PackedFloat32Array = PackedFloat32Array([
		293.66, 349.23,  293.66, 233.08,
		293.66, 392.00,  329.63, 277.18,
		440.00, 349.23,  392.00, 329.63,
		349.23, 293.66,  277.18, 220.00,
	])

	var total_samples: int = bass_roots.size() * bar_samples
	var data: PackedByteArray = PackedByteArray()
	data.resize(total_samples * 2)

	var p_bass: float = 0.0
	var p_mid1: float = 0.0
	var p_mid2: float = 0.0
	var p_bell: float = 0.0

	for b: int in range(bass_roots.size()):
		var f_bass: float = bass_roots[b]
		var f_m1: float = pad_thirds[b]
		var f_m2: float = pad_fifths[b]
		var half_bar: int = floori(float(bar_samples) * 0.5)

		for i: int in range(bar_samples):
			var idx: int = b * bar_samples + i
			var bt: float = float(i) / float(bar_samples)
			var sub_idx: int = 0 if i < half_bar else 1
			var f_bell: float = bell_notes[b * 2 + sub_idx]
			var local_i: int = i if i < half_bar else (i - half_bar)
			var bell_t: float = float(local_i) / float(half_bar)

			p_bass += TAU * f_bass / float(SAMPLE_RATE)
			p_mid1 += TAU * f_m1 / float(SAMPLE_RATE)
			p_mid2 += TAU * f_m2 / float(SAMPLE_RATE)
			p_bell += TAU * f_bell / float(SAMPLE_RATE)

			# Тёплый органно-виолончельный перелив с мягким дыханием (0 щелчков)
			var pad_env: float = 0.72 + 0.28 * sin(PI * bt)
			var organ_bass: float = (sin(p_bass) * 0.65 + sin(p_bass * 2.0) * 0.25) * 0.13 * pad_env
			var organ_pad: float = (
				sin(p_mid1) * 0.45 + sin(p_mid1 * 2.0) * 0.14
				+ sin(p_mid2) * 0.40 + sin(p_mid2 * 2.0) * 0.12
			) * 0.075 * pad_env

			# Тихий хрустальный перебор арфы/колокольчика
			var bell_env: float = minf(bell_t * 28.0, 1.0) * exp(-bell_t * 3.8)
			var bell_sig: float = (sin(p_bell) * 0.75 + sin(p_bell * 2.0) * 0.25) * 0.068 * bell_env

			var mixed: float = organ_bass + organ_pad + bell_sig
			data.encode_s16(idx * 2, clampi(int(mixed * 32767.0), -32768, 32767))

	var wav: AudioStreamWAV = _make_wav(data)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	return wav
