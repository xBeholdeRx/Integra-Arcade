class_name Loc
extends RefCounted

## Централизованная локализация Integra Arcade (Русский / English).
## Переключение языка обновляет весь интерфейс мгновенно без перезапуска.

static var lang: String = "ru"


static func set_language(code: String) -> void:
	lang = "en" if code == "en" else "ru"


static func is_en() -> bool:
	return lang == "en"


static func tr_pair(ru_text: String, en_text: String) -> String:
	return en_text if lang == "en" else ru_text


static func mode_name(mode_key: String) -> String:
	match mode_key:
		"classic", "Классика", "Classic":
			return "Classic" if lang == "en" else "Классика"
		"blitz", "Блиц", "Blitz":
			return "Blitz" if lang == "en" else "Блиц"
		"runner", "Забег", "Runner":
			return "Runner" if lang == "en" else "Забег"
		"daily", "День", "Daily":
			return "Daily" if lang == "en" else "День"
	return mode_key
