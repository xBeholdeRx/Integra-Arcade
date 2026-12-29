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

var unlocked_achievements: Dictionary = {}
var equipped_skin: String = "classic"
var max_runner_meters: int = 0
var max_combo_ever: int = 0


func load_all() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return

	best_score = int(config.get_value("progress", "best_score", 0))
	max_runner_meters = int(config.get_value("progress", "max_runner_meters", 0))
	max_combo_ever = int(config.get_value("progress", "max_combo_ever", 0))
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

	unlocked_achievements.clear()
	for meta: Dictionary in get_achievements_meta():
		var aid: String = String(meta.get("id", ""))
		if bool(config.get_value("achievements", aid, false)):
			unlocked_achievements[aid] = true

	var saved_skin: String = String(config.get_value("skins", "equipped", "classic"))
	equipped_skin = saved_skin if is_skin_unlocked(saved_skin) else "classic"

	leaderboard.clear()
	var lb_count: int = clampi(int(config.get_value("leaderboard", "count", 0)), 0, MAX_LEADERBOARD_ENTRIES)
	for i: int in range(lb_count):
		var raw_entry: Variant = config.get_value("leaderboard", "entry_%d" % i, {})
		if raw_entry is Dictionary:
			leaderboard.append(raw_entry as Dictionary)


func save_all() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("progress", "best_score", best_score)
	config.set_value("progress", "max_runner_meters", max_runner_meters)
	config.set_value("progress", "max_combo_ever", max_combo_ever)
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

	for meta: Dictionary in get_achievements_meta():
		var aid: String = String(meta.get("id", ""))
		config.set_value("achievements", aid, has_achievement(aid))
	config.set_value("skins", "equipped", equipped_skin)

	config.set_value("leaderboard", "count", leaderboard.size())
	for i: int in range(leaderboard.size()):
		config.set_value("leaderboard", "entry_%d" % i, leaderboard[i])

	config.save(SAVE_PATH)


static func get_achievements_meta() -> Array[Dictionary]:
	return [
		{
			"id": "kill_queen",
			"skin": "bone",
			"ru_title": "Регицид Ферзя",
			"en_title": "Queen Slayer",
			"ru_desc": "Срубить Чёрного Ферзя",
			"en_desc": "Capture a Black Queen",
		},
		{
			"id": "kill_king",
			"skin": "gilded",
			"ru_title": "Свержение Короля",
			"en_title": "Kingslayer",
			"ru_desc": "Срубить Чёрного Короля",
			"en_desc": "Slay the Black King",
		},
		{
			"id": "runner_500",
			"skin": "moonstone",
			"ru_title": "Марафонец склепа",
			"en_title": "Crypt Runner",
			"ru_desc": "Пройти 500м в Забеге",
			"en_desc": "Reach 500m in Runner",
		},
		{
			"id": "combo_10",
			"skin": "silver",
			"ru_title": "Безупречная серия",
			"en_title": "Flawless Streak",
			"ru_desc": "Взять комбо x10",
			"en_desc": "Reach a x10 combo",
		},
		{
			"id": "arena_10",
			"skin": "alabaster",
			"ru_title": "Повелитель зала",
			"en_title": "Hall Master",
			"ru_desc": "Открыть арену 10x10",
			"en_desc": "Unlock the 10x10 arena",
		},
	]


static func get_skins_meta() -> Array[Dictionary]:
	return [
		{
			"id": "classic",
			"achievement": "",
			"ru_name": "Белый Мрамор",
			"en_name": "White Marble",
			"ru_fx": "Классический мраморный облик без модификаторов",
			"en_fx": "Classic clean white marble silhouette",
		},
		{
			"id": "bone",
			"achievement": "kill_queen",
			"ru_name": "Древняя Кость",
			"en_name": "Ancient Bone",
			"ru_fx": "Трещины, мох у цоколя, споры и пыльный шлейф",
			"en_fx": "Cracks, plinth moss, spores & dusty dash trail",
		},
		{
			"id": "gilded",
			"achievement": "kill_king",
			"ru_name": "Позолоченный Мрамор",
			"en_name": "Gilded Marble",
			"ru_fx": "Золотая кайма, рубин, золотой след и звёздные блики",
			"en_fx": "Gold trim, ruby inlay, golden trail & star glints",
		},
		{
			"id": "moonstone",
			"achievement": "runner_500",
			"ru_name": "Лунный Хрусталь",
			"en_name": "Moonstone",
			"ru_fx": "Сапфировый контур, ледяная аура, кристаллы и длинный след",
			"en_fx": "Sapphire rim, frost aura, orbiting crystals & long trail",
		},
		{
			"id": "silver",
			"achievement": "combo_10",
			"ru_name": "Серебро Паладина",
			"en_name": "Paladin Silver",
			"ru_fx": "Кованая сталь, лазурный крест, хромовый блик и штрихи скорости",
			"en_fx": "Forged steel, azure cross, chrome glint & speed streaks",
		},
		{
			"id": "alabaster",
			"achievement": "arena_10",
			"ru_name": "Рунический Алебастр",
			"en_name": "Runic Alabaster",
			"ru_fx": "Аметистовые руны, орбиты искр и магический шлейф",
			"en_fx": "Glowing amethyst runes, orbiting embers & arcane trail",
		},
	]


static func get_achievement_meta(id: String) -> Dictionary:
	for meta: Dictionary in get_achievements_meta():
		if String(meta.get("id", "")) == id:
			return meta
	return {}


static func get_skin_meta(skin_id: String) -> Dictionary:
	for meta: Dictionary in get_skins_meta():
		if String(meta.get("id", "")) == skin_id:
			return meta
	return {}


func has_achievement(id: String) -> bool:
	return bool(unlocked_achievements.get(id, false))


func unlock_achievement(id: String) -> bool:
	if has_achievement(id):
		return false
	if get_achievement_meta(id).is_empty():
		return false
	unlocked_achievements[id] = true
	save_all()
	return true


func get_unlocked_count() -> int:
	var count: int = 0
	for meta: Dictionary in get_achievements_meta():
		if has_achievement(String(meta.get("id", ""))):
			count += 1
	return count


func is_skin_unlocked(skin_id: String) -> bool:
	if skin_id == "classic":
		return true
	var meta: Dictionary = get_skin_meta(skin_id)
	if meta.is_empty():
		return false
	var req_ach: String = String(meta.get("achievement", ""))
	if req_ach.is_empty():
		return true
	return has_achievement(req_ach)


func equip_skin(skin_id: String) -> bool:
	if not is_skin_unlocked(skin_id):
		return false
	equipped_skin = skin_id
	save_all()
	return true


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
