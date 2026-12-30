class_name SfxPlayer
extends Node

## Атмосферный мрачно-подземельный аудиоменеджер Integra Arcade:
## - Три бесшовных саундтрека в ре миноре (склеп для меню / тактический бой / динамичный темп для Блица и Забега) с плавным кроссфейдом;
## - Вариативные каменные звуки передвижения (+ особый цокот Коня);
## - Уникальные звуки смены фигур, комбо-монет, убийства врага, удара по Королю, рога спавна, тревоги Пешки, сердцебиения и достижений.

const POOL_SIZE: int = 12

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _streams: Dictionary = {}
var _move_streams: Array[AudioStreamWAV] = []

var _bgm_menu_player: AudioStreamPlayer
var _bgm_battle_player: AudioStreamPlayer
var _bgm_fast_player: AudioStreamPlayer
var _music_mode: String = "menu" # "menu" | "classic" | "fast"
var _active_battle_mode: String = "classic"
var _w_menu: float = 1.0
var _w_battle: float = 0.0
var _w_fast: float = 0.0
var _bgm_battle_pitch: float = 1.0

var volume: float = 0.8
var music_volume: float = 0.55
var muted: bool = false
var _music_ducked: bool = true
var _heartbeat_active: bool = false
var _heartbeat_timer: float = 0.0
var _web_audio_unlocked: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for _i: int in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)

	# Загружаем подготовленные подземельные SFX
	for i: int in range(3):
		var mv: AudioStreamWAV = load("res://assets/audio/sfx_move_%d.wav" % i) as AudioStreamWAV
		if mv != null:
			_move_streams.append(mv)

	_load_sfx("move_knight", "res://assets/audio/sfx_move_knight.wav")
	_load_sfx("shift_rook", "res://assets/audio/sfx_shift_rook.wav")
	_load_sfx("shift_bishop", "res://assets/audio/sfx_shift_bishop.wav")
	_load_sfx("shift_knight", "res://assets/audio/sfx_shift_knight.wav")
	_load_sfx("coin", "res://assets/audio/sfx_coin.wav")
	_load_sfx("coin_combo", "res://assets/audio/sfx_coin_combo.wav")
	_load_sfx("enemy_kill", "res://assets/audio/sfx_enemy_kill.wav")
	_load_sfx("expand", "res://assets/audio/sfx_arena_expand.wav")
	_load_sfx("strike", "res://assets/audio/sfx_strike.wav")
	_load_sfx("wave_tick", "res://assets/audio/sfx_wave_tick.wav")
	_load_sfx("powerup", "res://assets/audio/sfx_powerup.wav")
	_load_sfx("shield_break", "res://assets/audio/sfx_shield_break.wav")
	_load_sfx("game_over", "res://assets/audio/sfx_game_over.wav")
	_load_sfx("ui", "res://assets/audio/sfx_ui_click.wav")
	_load_sfx("page_turn", "res://assets/audio/sfx_page_turn.wav")
	_load_sfx("heartbeat", "res://assets/audio/sfx_heartbeat.wav")
	_load_sfx("enemy_spawn", "res://assets/audio/sfx_enemy_spawn.wav")
	_load_sfx("pawn_promote", "res://assets/audio/sfx_pawn_promote.wav")
	_load_sfx("king_hit", "res://assets/audio/sfx_king_hit.wav")
	_load_sfx("achievement", "res://assets/audio/sfx_achievement.wav")

	# Три бесшовных саундтрека с плавным кроссфейдом
	_bgm_menu_player = AudioStreamPlayer.new()
	add_child(_bgm_menu_player)
	_bgm_menu_player.stream = _load_looped_bgm("res://assets/audio/bgm_menu.wav")

	_bgm_battle_player = AudioStreamPlayer.new()
	add_child(_bgm_battle_player)
	_bgm_battle_player.stream = _load_looped_bgm("res://assets/audio/bgm_gameplay.wav")

	_bgm_fast_player = AudioStreamPlayer.new()
	add_child(_bgm_fast_player)
	_bgm_fast_player.stream = _load_looped_bgm("res://assets/audio/bgm_fast.wav")

	_update_music_state(true)


func _load_sfx(key: String, path: String) -> void:
	var s: AudioStreamWAV = load(path) as AudioStreamWAV
	if s != null:
		_streams[key] = s


func _load_looped_bgm(path: String) -> AudioStreamWAV:
	var raw: AudioStreamWAV = load(path) as AudioStreamWAV
	if raw == null:
		return null
	var dup: AudioStreamWAV = raw.duplicate() as AudioStreamWAV
	dup.loop_mode = AudioStreamWAV.LOOP_FORWARD
	dup.loop_begin = 0
	var bytes_per_sample: int = 2 if dup.format == AudioStreamWAV.FORMAT_16_BITS else 1
	var channels: int = 2 if dup.stereo else 1
	if dup.data.size() > 0:
		dup.loop_end = dup.data.size() / (bytes_per_sample * channels)
	return dup


func _input(event: InputEvent) -> void:
	if _web_audio_unlocked or not OS.has_feature("web"):
		return
	if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
		or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) \
		or (event is InputEventKey and (event as InputEventKey).pressed):
		_web_audio_unlocked = true
		_update_music_state(false)


func _process(delta: float) -> void:
	if _bgm_menu_player != null and _bgm_battle_player != null and _bgm_fast_player != null:
		var effective_mode: String = "menu" if _music_ducked else _music_mode
		var t_menu: float = 1.0 if effective_mode == "menu" else 0.0
		var t_battle: float = 1.0 if effective_mode == "classic" else 0.0
		var t_fast: float = 1.0 if effective_mode == "fast" else 0.0
		var changed: bool = (
			absf(_w_menu - t_menu) > 0.002
			or absf(_w_battle - t_battle) > 0.002
			or absf(_w_fast - t_fast) > 0.002
		)
		if changed:
			var step: float = delta * 1.45
			_w_menu = move_toward(_w_menu, t_menu, step)
			_w_battle = move_toward(_w_battle, t_battle, step)
			_w_fast = move_toward(_w_fast, t_fast, step)
			_apply_bgm_volumes()

	if _heartbeat_active:
		_heartbeat_timer -= delta
		if _heartbeat_timer <= 0.0:
			_heartbeat_timer = 0.92
			play_heartbeat()


func apply_settings(settings: SettingsManager) -> void:
	volume = settings.sfx_volume
	music_volume = settings.music_volume
	muted = settings.sfx_muted
	_update_music_state(false)


func set_music_mode(mode: String) -> void:
	if mode == "fast":
		_active_battle_mode = "fast"
		_music_mode = "fast"
		_music_ducked = false
	elif mode == "classic":
		_active_battle_mode = "classic"
		_music_mode = "classic"
		_music_ducked = false
	else:
		_music_mode = "menu"
		_music_ducked = true
	_update_music_state(false)


func set_music_ducked(ducked: bool) -> void:
	if _music_ducked == ducked:
		return
	_music_ducked = ducked
	if not ducked and _music_mode == "menu":
		_music_mode = _active_battle_mode
	_update_music_state(false)


func set_low_moves_heartbeat(active: bool) -> void:
	if _heartbeat_active == active:
		return
	_heartbeat_active = active
	_heartbeat_timer = 0.12 if active else 0.0


func set_battle_intensity(pitch: float) -> void:
	_bgm_battle_pitch = clampf(pitch, 0.96, 1.08)
	if _bgm_battle_player != null:
		_bgm_battle_player.pitch_scale = _bgm_battle_pitch
	if _bgm_fast_player != null:
		_bgm_fast_player.pitch_scale = clampf(0.98 + (_bgm_battle_pitch - 1.0) * 0.75, 0.96, 1.06)


func _update_music_state(snap: bool) -> void:
	if _bgm_menu_player == null or _bgm_battle_player == null or _bgm_fast_player == null:
		return

	if muted or music_volume <= 0.001:
		if _bgm_menu_player.playing:
			_bgm_menu_player.stop()
		if _bgm_battle_player.playing:
			_bgm_battle_player.stop()
		if _bgm_fast_player.playing:
			_bgm_fast_player.stop()
		return

	if snap:
		var effective_mode: String = "menu" if _music_ducked else _music_mode
		_w_menu = 1.0 if effective_mode == "menu" else 0.0
		_w_battle = 1.0 if effective_mode == "classic" else 0.0
		_w_fast = 1.0 if effective_mode == "fast" else 0.0

	if not _bgm_menu_player.playing and _bgm_menu_player.stream != null:
		_bgm_menu_player.play()
	if not _bgm_battle_player.playing and _bgm_battle_player.stream != null:
		_bgm_battle_player.pitch_scale = _bgm_battle_pitch
		_bgm_battle_player.play()
	if not _bgm_fast_player.playing and _bgm_fast_player.stream != null:
		_bgm_fast_player.pitch_scale = 1.0
		_bgm_fast_player.play()
	_apply_bgm_volumes()


func _apply_bgm_volumes() -> void:
	if muted or music_volume <= 0.001:
		return
	var menu_gain: float = music_volume * _w_menu * 0.72
	var battle_gain: float = music_volume * _w_battle * 0.92
	var fast_gain: float = music_volume * _w_fast * 0.90
	_bgm_menu_player.volume_db = linear_to_db(maxf(menu_gain, 0.0001)) if menu_gain > 0.002 else -80.0
	_bgm_battle_player.volume_db = linear_to_db(maxf(battle_gain, 0.0001)) if battle_gain > 0.002 else -80.0
	_bgm_fast_player.volume_db = linear_to_db(maxf(fast_gain, 0.0001)) if fast_gain > 0.002 else -80.0


func play_move(piece: ChessRules.PieceType = ChessRules.PieceType.ROOK) -> void:
	if muted or volume <= 0.001:
		return
	if piece == ChessRules.PieceType.KNIGHT and _streams.has("move_knight"):
		_play("move_knight", _rng.randf_range(0.96, 1.05))
		return
	if not _move_streams.is_empty():
		var s: AudioStreamWAV = _move_streams[_rng.randi_range(0, _move_streams.size() - 1)]
		_play_stream(s, _rng.randf_range(0.95, 1.05))


func play_shift(piece: ChessRules.PieceType) -> void:
	match piece:
		ChessRules.PieceType.ROOK:
			_play("shift_rook", _rng.randf_range(0.98, 1.02))
		ChessRules.PieceType.BISHOP:
			_play("shift_bishop", _rng.randf_range(0.98, 1.03))
		ChessRules.PieceType.KNIGHT:
			_play("shift_knight", _rng.randf_range(0.97, 1.04))


func play_coin(combo: int = 1) -> void:
	var pitch: float = 1.0 + float(clampi(combo - 1, 0, 5)) * 0.055
	if combo >= 3 and _streams.has("coin_combo"):
		_play("coin_combo", pitch)
	else:
		_play("coin", pitch)


func play_enemy_kill() -> void:
	_play("enemy_kill", _rng.randf_range(0.97, 1.04))


func play_enemy_spawn() -> void:
	_play("enemy_spawn", _rng.randf_range(0.97, 1.03))


func play_pawn_promote() -> void:
	_play("pawn_promote", 1.0)


func play_king_hit() -> void:
	_play("king_hit", _rng.randf_range(0.96, 1.04))


func play_achievement() -> void:
	_play("achievement", 1.0)


func play_heartbeat() -> void:
	if muted or volume <= 0.001:
		return
	if not _streams.has("heartbeat"):
		return
	_play_stream(_streams["heartbeat"] as AudioStreamWAV, 1.0, 0.58)


func play_strike() -> void:
	_play("strike", _rng.randf_range(0.95, 1.04))


func play_wave_tick(step_index: int = 0) -> void:
	var pitch: float = 0.88 + float(clampi(step_index, 0, 10)) * 0.032
	_play("wave_tick", pitch)


func play_expand() -> void:
	_play("expand", 1.0)


func play_powerup() -> void:
	_play("powerup", 1.0)


func play_shield_break() -> void:
	_play("shield_break", 1.0)


func play_game_over() -> void:
	_play("game_over", 1.0)


func play_ui_click() -> void:
	_play("ui", _rng.randf_range(0.97, 1.04))


func play_page_turn() -> void:
	_play("page_turn", _rng.randf_range(0.96, 1.05))


func _play(sound_key: String, pitch_scale: float = 1.0, gain_mult: float = 1.0) -> void:
	if muted or volume <= 0.001:
		return
	if not _streams.has(sound_key):
		return
	_play_stream(_streams[sound_key] as AudioStreamWAV, pitch_scale, gain_mult)


func _play_stream(stream: AudioStreamWAV, pitch_scale: float, gain_mult: float = 1.0) -> void:
	if stream == null or _players.is_empty():
		return
	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.pitch_scale = pitch_scale
	player.volume_db = linear_to_db(maxf(volume * gain_mult, 0.0001))
	player.play()
