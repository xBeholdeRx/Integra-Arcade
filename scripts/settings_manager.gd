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
var equipped_board_theme: String = "dungeon"
var max_runner_meters: int = 0
var max_combo_ever: int = 0
var duel_big_wins: int = 0
var daily_last_date: String = ""
var daily_best_date: String = ""
var daily_best_score: int = 0
var daily_streak: int = 0


static func detect_default_language() -> String:
	var sys_lang: String = OS.get_locale_language().to_lower()
	if sys_lang == "ru" or sys_lang == "be" or sys_lang == "uk" or sys_lang == "kk":
		return "ru"
	return "en"


static func get_today_date_str() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.get("year", 2026)), int(d.get("month", 1)), int(d.get("day", 1))]


static func get_today_short_label() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	var day: int = int(d.get("day", 1))
	var month: int = int(d.get("month", 1))
	return ("%02d/%02d" % [month, day]) if Loc.is_en() else ("%02d.%02d" % [day, month])


static func get_today_seed() -> int:
	var date_str: String = get_today_date_str()
	var h: int = 216613626
	for i: int in range(date_str.length()):
		h = int(((h ^ date_str.unicode_at(i)) * 16777619) & 0x7fffffff)
	return maxi(h, 1)


static func _date_to_days(date_str: String) -> int:
	var parts: PackedStringArray = date_str.split("-")
	if parts.size() != 3:
		return -1
	var y: int = int(parts[0])
	var m: int = int(parts[1])
	var d: int = int(parts[2])
	# Civil-to-days (Howard Hinnant algorithm) — exact leap-year calendar day index
	if m <= 2:
		y -= 1
	var era: int = (y if y >= 0 else y - 399) / 400
	var yoe: int = y - era * 400
	var doy: int = (153 * (m + (-3 if m > 2 else 9)) + 2) / 5 + d - 1
	var doe: int = yoe * 365 + yoe / 4 - yoe / 100 + doy
	return era * 146097 + doe


func get_today_best_score() -> int:
	if daily_best_date != get_today_date_str():
		return 0
	return daily_best_score


func get_active_daily_streak() -> int:
	if daily_last_date.is_empty():
		return 0
	var diff: int = _date_to_days(get_today_date_str()) - _date_to_days(daily_last_date)
	if diff == 0 or diff == 1:
		return daily_streak
	return 0


func record_daily_run(score: int) -> bool:
	var today: String = get_today_date_str()
	var is_new_daily_best: bool = false
	if daily_best_date != today:
		daily_best_date = today
		daily_best_score = 0

	if daily_last_date != today:
		var diff: int = _date_to_days(today) - _date_to_days(daily_last_date)
		if diff == 1 and daily_streak > 0:
			daily_streak += 1
		else:
			daily_streak = 1
		daily_last_date = today

	if score > daily_best_score:
		daily_best_score = score
		is_new_daily_best = true

	save_all()
	return is_new_daily_best


func load_all() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		language = detect_default_language()
		Loc.set_language(language)
		return

	best_score = int(config.get_value("progress", "best_score", 0))
	max_runner_meters = int(config.get_value("progress", "max_runner_meters", 0))
	max_combo_ever = int(config.get_value("progress", "max_combo_ever", 0))
	duel_big_wins = int(config.get_value("progress", "duel_big_wins", 0))
	daily_last_date = String(config.get_value("daily", "last_date", ""))
	daily_best_date = String(config.get_value("daily", "best_date", ""))
	daily_best_score = int(config.get_value("daily", "best_score", 0))
	daily_streak = int(config.get_value("daily", "streak", 0))
	sfx_volume = clampf(float(config.get_value("audio", "sfx_volume", 0.8)), 0.0, 1.0)
	music_volume = clampf(float(config.get_value("audio", "music_volume", 0.55)), 0.0, 1.0)
	sfx_muted = bool(config.get_value("audio", "sfx_muted", false))
	screen_shake = bool(config.get_value("video", "screen_shake", true))
	vibration = bool(config.get_value("video", "vibration", true))
	fullscreen = bool(config.get_value("video", "fullscreen", false))
	var default_lang: String = detect_default_language()
	language = String(config.get_value("general", "language", default_lang))
	if language != "ru" and language != "en":
		language = default_lang
	Loc.set_language(language)

	key_rook = int(config.get_value("controls", "key_rook", KEY_1))
	key_bishop = int(config.get_value("controls", "key_bishop", KEY_2))
	key_knight = int(config.get_value("controls", "key_knight", KEY_3))
	key_restart = int(config.get_value("controls", "key_restart", KEY_R))
	duel_last_ip = String(config.get_value("network", "duel_last_ip", ""))

	unlocked_achievements.clear()
	for meta: Dictionary in get_all_achievements_meta():
		var aid: String = String(meta.get("id", ""))
		if bool(config.get_value("achievements", aid, false)):
			unlocked_achievements[aid] = true

	var saved_skin: String = String(config.get_value("skins", "equipped", "classic"))
	equipped_skin = saved_skin if is_skin_unlocked(saved_skin) else "classic"
	var saved_board: String = String(config.get_value("skins", "equipped_board", "dungeon"))
	equipped_board_theme = saved_board if is_board_theme_unlocked(saved_board) else "dungeon"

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
	config.set_value("progress", "duel_big_wins", duel_big_wins)
	config.set_value("daily", "last_date", daily_last_date)
	config.set_value("daily", "best_date", daily_best_date)
	config.set_value("daily", "best_score", daily_best_score)
	config.set_value("daily", "streak", daily_streak)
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

	for meta: Dictionary in get_all_achievements_meta():
		var aid: String = String(meta.get("id", ""))
		config.set_value("achievements", aid, has_achievement(aid))
	config.set_value("skins", "equipped", equipped_skin)
	config.set_value("skins", "equipped_board", equipped_board_theme)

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


static func get_board_achievements_meta() -> Array[Dictionary]:
	return [
		{
			"id": "blitz_1500",
			"board": "obsidian",
			"ru_title": "Мастер Блица",
			"en_title": "Blitz Master",
			"ru_desc": "Набрать 1500 очк. в Блице",
			"en_desc": "Reach 1500 pts in Blitz",
		},
		{
			"id": "untouchable",
			"board": "frost",
			"ru_title": "Неприкасаемый",
			"en_title": "Untouchable",
			"ru_desc": "1500 Классика / 3000 Забег без баффов",
			"en_desc": "1500 Classic / 3000 Runner no buffs",
		},
		{
			"id": "shadow_hunter",
			"board": "temple",
			"ru_title": "Охотник на Теней",
			"en_title": "Shadow Hunter",
			"ru_desc": "Срубить 3 Чёрных Ферзей за забег",
			"en_desc": "Capture 3 Black Queens in 1 run",
		},
		{
			"id": "abyss_gm",
			"board": "astral",
			"ru_title": "Гроссмейстер Бездны",
			"en_title": "Abyss Grandmaster",
			"ru_desc": "3000 очк. и 3 Чёрных Короля за забег",
			"en_desc": "3000 pts & 3 Black Kings in 1 run",
		},
		{
			"id": "duel_champ",
			"board": "catacombs",
			"ru_title": "Чемпион Дуэли",
			"en_title": "Duel Champion",
			"ru_desc": "3 победы (отрыв 500+) или 10 баффов",
			"en_desc": "3 Duel wins by 500+ or 10 buffs/run",
		},
	]


static func get_all_achievements_meta() -> Array[Dictionary]:
	var all: Array[Dictionary] = get_achievements_meta()
	all.append_array(get_board_achievements_meta())
	return all


static func get_board_themes_meta() -> Array[Dictionary]:
	return [
		{
			"id": "dungeon",
			"achievement": "",
			"ru_name": "Каменный Склеп",
			"en_name": "Stone Crypt",
			"ru_fx": "Классический серый кирпич, мох и тёплые жаровни",
			"en_fx": "Classic gray dungeon brick, moss & warm braziers",
			"color": Color(0.84, 0.88, 0.96, 1.0),
		},
		{
			"id": "obsidian",
			"achievement": "blitz_1500",
			"ru_name": "Обсидиановая Кузня",
			"en_name": "Obsidian Forge",
			"ru_fx": "Вулканический базальт, трещины магмы и багровый огонь",
			"en_fx": "Volcanic basalt, glowing magma fissures & crimson fire",
			"color": Color(1.0, 0.44, 0.24, 1.0),
		},
		{
			"id": "frost",
			"achievement": "untouchable",
			"ru_name": "Ледяной Склеп",
			"en_name": "Frost Crypt",
			"ru_fx": "Морозный гранит, иней на колоннах и синее пламя",
			"en_fx": "Arctic granite, frosted pillars & glacial blue flames",
			"color": Color(0.45, 0.88, 1.0, 1.0),
		},
		{
			"id": "temple",
			"achievement": "shadow_hunter",
			"ru_name": "Забытый Храм",
			"en_name": "Forgotten Temple",
			"ru_fx": "Античный песчаник, золотой фриз, лианы и золотой огонь",
			"en_fx": "Ancient sandstone, gilded frieze, vines & solar fire",
			"color": Color(1.0, 0.84, 0.32, 1.0),
		},
		{
			"id": "astral",
			"achievement": "abyss_gm",
			"ru_name": "Астральный Алтарь",
			"en_name": "Astral Altar",
			"ru_fx": "Аспидный камень, звёздные руны и аметистовое пламя",
			"en_fx": "Indigo slate, starlit runes & amethyst braziers",
			"color": Color(0.82, 0.48, 1.0, 1.0),
		},
		{
			"id": "catacombs",
			"achievement": "duel_champ",
			"ru_name": "Затопленные Катакомбы",
			"en_name": "Sunken Catacombs",
			"ru_fx": "Изумрудный сланец, светящийся мох и бирюзовые огни",
			"en_fx": "Emerald slate, luminous moss & turquoise marsh flames",
			"color": Color(0.32, 0.94, 0.72, 1.0),
		},
	]


static func get_achievement_meta(id: String) -> Dictionary:
	for meta: Dictionary in get_all_achievements_meta():
		if String(meta.get("id", "")) == id:
			return meta
	return {}


static func get_skin_meta(skin_id: String) -> Dictionary:
	for meta: Dictionary in get_skins_meta():
		if String(meta.get("id", "")) == skin_id:
			return meta
	return {}


static func get_board_theme_meta(theme_id: String) -> Dictionary:
	for meta: Dictionary in get_board_themes_meta():
		if String(meta.get("id", "")) == theme_id:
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


func get_board_unlocked_count() -> int:
	var count: int = 0
	for meta: Dictionary in get_board_achievements_meta():
		if has_achievement(String(meta.get("id", ""))):
			count += 1
	return count


func get_total_unlocked_count() -> int:
	return get_unlocked_count() + get_board_unlocked_count()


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


func is_board_theme_unlocked(theme_id: String) -> bool:
	if theme_id == "dungeon":
		return true
	var meta: Dictionary = get_board_theme_meta(theme_id)
	if meta.is_empty():
		return false
	var req_ach: String = String(meta.get("achievement", ""))
	if req_ach.is_empty():
		return true
	return has_achievement(req_ach)


func equip_board_theme(theme_id: String) -> bool:
	if not is_board_theme_unlocked(theme_id):
		return false
	equipped_board_theme = theme_id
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
