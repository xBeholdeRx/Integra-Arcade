class_name SettingsManager
extends RefCounted

## Хранит и сохраняет прогресс (рекорд), базовые настройки (SFX, музыка, экран)
## и раскладку клавиш в одном файле user://save_data.cfg.

const SAVE_PATH: String = "user://save_data.cfg"
const MAX_LEADERBOARD_ENTRIES: int = 5

var best_score: int = 0
var leaderboard: Array[Dictionary] = []
var sfx_volume: float = 0.8
var music_volume: float = 0.55
var sfx_muted: bool = false
var screen_shake: bool = true
var vibration: bool = true
var fullscreen: bool = false
var language: String = "ru"

var key_rook: int = KEY_1
var key_bishop: int = KEY_2
var key_knight: int = KEY_3
var key_restart: int = KEY_R
var duel_last_ip: String = ""


func load_all() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return

	best_score = int(config.get_value("progress", "best_score", 0))
	sfx_volume = clampf(float(config.get_value("audio", "sfx_volume", 0.8)), 0.0, 1.0)
	music_volume = clampf(float(config.get_value("audio", "music_volume", 0.55)), 0.0, 1.0)
	sfx_muted = bool(config.get_value("audio", "sfx_muted", false))
	screen_shake = bool(config.get_value("video", "screen_shake", true))
	vibration = bool(config.get_value("video", "vibration", true))
	fullscreen = bool(config.get_value("video", "fullscreen", false))
	language = String(config.get_value("general", "language", "ru"))
	if language != "ru" and language != "en":
		language = "ru"
	Loc.set_language(language)

	key_rook = int(config.get_value("controls", "key_rook", KEY_1))
	key_bishop = int(config.get_value("controls", "key_bishop", KEY_2))
	key_knight = int(config.get_value("controls", "key_knight", KEY_3))
	key_restart = int(config.get_value("controls", "key_restart", KEY_R))
	duel_last_ip = String(config.get_value("network", "duel_last_ip", ""))

	leaderboard.clear()
	var lb_count: int = clampi(int(config.get_value("leaderboard", "count", 0)), 0, MAX_LEADERBOARD_ENTRIES)
	for i: int in range(lb_count):
		var raw_entry: Variant = config.get_value("leaderboard", "entry_%d" % i, {})
		if raw_entry is Dictionary:
			leaderboard.append(raw_entry as Dictionary)


func save_all() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("progress", "best_score", best_score)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_muted", sfx_muted)
	config.set_value("video", "screen_shake", screen_shake)
	config.set_value("video", "vibration", vibration)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("general", "language", language)

	config.set_value("controls", "key_rook", key_rook)
	config.set_value("controls", "key_bishop", key_bishop)
	config.set_value("controls", "key_knight", key_knight)
	config.set_value("controls", "key_restart", key_restart)
	config.set_value("network", "duel_last_ip", duel_last_ip)

	config.set_value("leaderboard", "count", leaderboard.size())
	for i: int in range(leaderboard.size()):
		config.set_value("leaderboard", "entry_%d" % i, leaderboard[i])

	config.save(SAVE_PATH)


func record_run(score: int, mode_label: String, max_combo: int, board_size: int, coins: int) -> void:
	if score <= 0:
		return

	leaderboard.append({
		"score": score,
		"mode": mode_label,
		"max_combo": maxi(max_combo, 1),
		"board_size": board_size,
		"coins": coins,
	})
	leaderboard.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("score", 0)) > int(b.get("score", 0))
	)
	if leaderboard.size() > MAX_LEADERBOARD_ENTRIES:
		leaderboard.resize(MAX_LEADERBOARD_ENTRIES)
	if score > best_score:
		best_score = score
	save_all()


func apply_display_settings() -> void:
	if is_mobile_device():
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
		return
	var target_mode: DisplayServer.WindowMode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen
		else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)


static func is_mobile_device() -> bool:
	return (
		OS.has_feature("android")
		or OS.has_feature("ios")
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
	)


func reset_settings_to_defaults() -> void:
	sfx_volume = 0.8
	music_volume = 0.55
	sfx_muted = false
	screen_shake = true
	vibration = true
	fullscreen = false
	language = "ru"
	Loc.set_language(language)
	key_rook = KEY_1
	key_bishop = KEY_2
	key_knight = KEY_3
	key_restart = KEY_R
	apply_display_settings()
	save_all()


func set_action_key(action_name: String, new_key: int) -> void:
	var old_key: int = get_action_key(action_name)
	if old_key == new_key:
		return

	for other: String in ["rook", "bishop", "knight", "restart"]:
		if other != action_name and get_action_key(other) == new_key:
			_assign_key_raw(other, old_key)
			break

	_assign_key_raw(action_name, new_key)
	save_all()


func get_action_key(action_name: String) -> int:
	match action_name:
		"rook":
			return key_rook
		"bishop":
			return key_bishop
		"knight":
			return key_knight
		"restart":
			return key_restart
	return KEY_NONE


func _assign_key_raw(action_name: String, keycode: int) -> void:
	match action_name:
		"rook":
			key_rook = keycode
		"bishop":
			key_bishop = keycode
		"knight":
			key_knight = keycode
		"restart":
			key_restart = keycode


static func get_key_label(keycode: int) -> String:
	var label: String = OS.get_keycode_string(keycode as Key)
	if label.is_empty():
		return "?"
	return label
