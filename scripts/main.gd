extends Node2D

## Главный контроллер игры (дирижёр).
## Режимы «Классика» и «Блиц» (макс. скорость атак с 0), артефакты (Щит, Песочные часы, Корона Ферзя),
## расширение арены (7x7 -> 10x10), комбо (<=3 ходов), лимит 5 ходов, волны и ТОП-5 рекордов.

const START_CELL_CLASSIC: Vector2i = Vector2i(3, 3)
const START_CELL_BLITZ: Vector2i = Vector2i(3, 4)
const TARGET_COIN_COUNT: int = 2
const POINTS_BASE: int = 10
const POINTS_COMBO_2X: int = 15
const POINTS_COMBO_3X: int = 20
const POINTS_COMBO_4X_PLUS: int = 30
const COMBO_MAX_MOVES: int = 3
const MAX_MOVES_WITHOUT_COIN: int = 5
const GUARANTEED_COIN_REACH_MOVES: int = 4
const HAZARD_COOLDOWN_DURATION: float = 0.45
const EXPANSION_BREATHER_DURATION: float = 1.2

const FIRST_ARTIFACT_COIN: int = 6
const ARTIFACT_EVERY_COINS: int = 8
const ARTIFACT_TTL_MOVES: int = 6
const SLOW_DURATION_SECONDS: float = 10.0
const SLOW_MAX_REDUCTION: float = 0.25
const QUEEN_DURATION_SECONDS: float = 5.0

enum AppState {
	MAIN_MENU,
	PLAYING,
	PAUSED,
	GAME_OVER,
}

enum HazardPhase {
	WAITING_FIRST_MOVE,
	COOLDOWN,
	WARNING,
	WAVE_TELEGRAPH,
	WAVE_ROLLING,
}

@onready var board_view: BoardView = $BoardView
@onready var title_label: Label = $HUD/Panel/Margin/VBox/TitleLabel
@onready var score_label: Label = $HUD/Panel/Margin/VBox/ScoreRow/ScoreLabel
@onready var best_label: Label = $HUD/Panel/Margin/VBox/ScoreRow/BestLabel
@onready var coin_moves_label: Label = $HUD/Panel/Margin/VBox/InfoRow/CoinMovesLabel
@onready var pip_row: HBoxContainer = $HUD/Panel/Margin/VBox/InfoRow/PipRow
@onready var timer_label: Label = $HUD/Panel/Margin/VBox/InfoRow/TimerLabel
@onready var danger_bar: ProgressBar = $HUD/Panel/Margin/VBox/DangerBar
@onready var form_label: Label = $HUD/Panel/Margin/VBox/FormRow/FormLabel
@onready var combo_label: Label = $HUD/Panel/Margin/VBox/FormRow/ComboLabel
@onready var rook_button: Button = $HUD/Panel/Margin/VBox/FormButtons/RookButton
@onready var bishop_button: Button = $HUD/Panel/Margin/VBox/FormButtons/BishopButton
@onready var knight_button: Button = $HUD/Panel/Margin/VBox/FormButtons/KnightButton
@onready var restart_button: Button = $HUD/Panel/Margin/VBox/ActionRow/RestartButton
@onready var pause_hud_button: Button = $HUD/Panel/Margin/VBox/ActionRow/PauseButton
@onready var hint_label: Label = $HUD/Panel/Margin/VBox/HintLabel

@onready var game_over_overlay: Control = $GameOverOverlay
@onready var game_over_reason_label: Label = $GameOverOverlay/Center/VBox/GameOverReasonLabel
@onready var game_over_score_label: Label = $GameOverOverlay/Center/VBox/GameOverScoreLabel
@onready var game_over_stats_label: Label = $GameOverOverlay/Center/VBox/GameOverStatsLabel
@onready var new_record_label: Label = $GameOverOverlay/Center/VBox/NewRecordLabel
@onready var play_again_button: Button = $GameOverOverlay/Center/VBox/PlayAgainButton
@onready var game_over_menu_button: Button = $GameOverOverlay/Center/VBox/GameOverMenuButton

@onready var main_menu_overlay: Control = $MainMenuOverlay
@onready var menu_best_label: Label = $MainMenuOverlay/Center/Panel/Margin/VBox/MenuBestLabel
@onready var menu_controls_label: Label = $MainMenuOverlay/Center/Panel/Margin/VBox/MenuControlsLabel
@onready var menu_play_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/PlayRow/MenuPlayButton
@onready var menu_blitz_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/PlayRow/MenuBlitzButton
@onready var menu_records_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/InfoButtonsRow/MenuRecordsButton
@onready var menu_how_to_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/InfoButtonsRow/MenuHowToButton
@onready var menu_settings_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/SysButtonsRow/MenuSettingsButton
@onready var menu_quit_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/SysButtonsRow/MenuQuitButton

@onready var leaderboard_overlay: Control = $LeaderboardOverlay
@onready var leaderboard_list_box: VBoxContainer = $LeaderboardOverlay/Center/Panel/Margin/VBox/EntriesBox
@onready var leaderboard_back_button: Button = $LeaderboardOverlay/Center/Panel/Margin/VBox/LeaderboardBackButton

@onready var how_to_overlay: Control = $HowToPlayOverlay
@onready var how_to_back_button: Button = $HowToPlayOverlay/Center/Panel/Margin/VBox/HowToBackButton

@onready var pause_overlay: Control = $PauseOverlay
@onready var pause_resume_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/PauseResumeButton
@onready var pause_restart_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/PauseRestartButton
@onready var pause_settings_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/PauseSettingsButton
@onready var pause_menu_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/PauseMenuButton

@onready var settings_overlay: Control = $SettingsOverlay
@onready var volume_label: Label = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/VolumeLabel
@onready var volume_slider: HSlider = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/VolumeSlider
@onready var music_label: Label = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/MusicLabel
@onready var music_slider: HSlider = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/MusicSlider
@onready var mute_check: CheckBox = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/MuteCheck
@onready var shake_check: CheckBox = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/ShakeCheck
@onready var fullscreen_check: CheckBox = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/FullscreenCheck
@onready var bind_rook_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/RookBindRow/BindRookButton
@onready var bind_bishop_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/BishopBindRow/BindBishopButton
@onready var bind_knight_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/KnightBindRow/BindKnightButton
@onready var bind_restart_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/RestartBindRow/BindRestartButton
@onready var rebind_hint_label: Label = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/RebindHintLabel
@onready var settings_reset_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/BottomRow/ResetSettingsButton
@onready var settings_back_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/BottomRow/BackSettingsButton

var _settings: SettingsManager = SettingsManager.new()
var _sfx: SfxPlayer
var _app_state: AppState = AppState.MAIN_MENU
var _settings_open: bool = false
var _how_to_open: bool = false
var _records_open: bool = false
var _rebinding_action: String = ""

var _is_blitz: bool = false
var _arena_stage: int = 0
var _board_size: int = ChessRules.DEFAULT_BOARD_SIZE
var _player_cell: Vector2i = START_CELL_CLASSIC
var _current_piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
var _valid_moves: Array[Vector2i] = []
var _wall_cells: Array[Vector2i] = []
var _coins: Array[CoinData] = []
var _warning_cells: Array[Vector2i] = []
var _score: int = 0
var _is_new_record: bool = false
var _moves_count: int = 0
var _moves_since_last_coin: int = 0
var _moves_left_for_coin: int = MAX_MOVES_WITHOUT_COIN
var _combo: int = 0
var _max_combo: int = 0
var _coins_collected: int = 0

# Артефакты и активные баффы
var _artifact: ArtifactData
var _next_artifact_coin: int = FIRST_ARTIFACT_COIN
var _has_shield: bool = false
var _slow_timer: float = 0.0
var _queen_timer: float = 0.0
var _saved_piece_before_queen: ChessRules.PieceType = ChessRules.PieceType.ROOK

var _hazard_phase: HazardPhase = HazardPhase.WAITING_FIRST_MOVE
var _hazard_timer: float = 0.0
var _current_warning_duration: float = HazardDirector.BASE_WARNING_DURATION
var _active_wave: WaveAttack
var _wave_step_index: int = -1
var _wave_burning_cells: Array[Vector2i] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_settings.load_all()
	_settings.apply_display_settings()

	_sfx = SfxPlayer.new()
	add_child(_sfx)
	_sfx.apply_settings(_settings)

	_style_form_buttons()
	_connect_signals()

	if OS.has_feature("web"):
		menu_quit_button.visible = false

	_prepare_board_for_new_run(false)
	_enter_main_menu()


func _connect_signals() -> void:
	board_view.cell_clicked.connect(_on_board_cell_clicked)
	rook_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.ROOK))
	bishop_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.BISHOP))
	knight_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.KNIGHT))
	restart_button.pressed.connect(func() -> void: _start_new_run(_is_blitz))
	pause_hud_button.pressed.connect(_toggle_pause)

	play_again_button.pressed.connect(func() -> void: _start_new_run(_is_blitz))
	game_over_menu_button.pressed.connect(_enter_main_menu)

	menu_play_button.pressed.connect(func() -> void: _start_new_run(false))
	menu_blitz_button.pressed.connect(func() -> void: _start_new_run(true))
	menu_records_button.pressed.connect(_open_records)
	menu_how_to_button.pressed.connect(_open_how_to)
	menu_settings_button.pressed.connect(_open_settings)
	menu_quit_button.pressed.connect(func() -> void: get_tree().quit())
	leaderboard_back_button.pressed.connect(_close_records)
	how_to_back_button.pressed.connect(_close_how_to)

	pause_resume_button.pressed.connect(_resume_game)
	pause_restart_button.pressed.connect(func() -> void: _start_new_run(_is_blitz))
	pause_settings_button.pressed.connect(_open_settings)
	pause_menu_button.pressed.connect(_enter_main_menu)

	volume_slider.value_changed.connect(_on_volume_changed)
	music_slider.value_changed.connect(_on_music_changed)
	mute_check.toggled.connect(_on_mute_toggled)
	shake_check.toggled.connect(_on_shake_toggled)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)

	bind_rook_button.pressed.connect(func() -> void: _begin_rebind("rook"))
	bind_bishop_button.pressed.connect(func() -> void: _begin_rebind("bishop"))
	bind_knight_button.pressed.connect(func() -> void: _begin_rebind("knight"))
	bind_restart_button.pressed.connect(func() -> void: _begin_rebind("restart"))
	settings_reset_button.pressed.connect(_on_reset_settings_pressed)
	settings_back_button.pressed.connect(_close_settings)


func _is_modal_open() -> bool:
	return _settings_open or _how_to_open or _records_open


func _process(delta: float) -> void:
	if _app_state != AppState.PLAYING or _is_modal_open():
		return

	var buff_hud_dirty: bool = false

	# Таймер руны замедления (10 сек: от -25% скорости, восстановление по 10% каждую секунду)
	if _slow_timer > 0.0:
		_slow_timer = maxf(_slow_timer - delta, 0.0)
		buff_hud_dirty = true
		if _slow_timer <= 0.0:
			board_view.set_artifact_and_buffs(_artifact, _has_shield, false)

	# Таймер Короны Ферзя (5 сек беспрепятственного движения без траты зарядов ходов)
	if _queen_timer > 0.0:
		_queen_timer = maxf(_queen_timer - delta, 0.0)
		buff_hud_dirty = true
		if _queen_timer <= 0.0:
			_current_piece = _saved_piece_before_queen
			board_view.trigger_transform_bounce()
			board_view.spawn_sparks(_player_cell, ChessRules.get_piece_color(_current_piece), 8)
			_refresh_state(false)
			buff_hud_dirty = false

	if buff_hud_dirty:
		_update_buff_hint()
		if _queen_timer > 0.0:
			form_label.text = "Ферзь: %.1fс" % _queen_timer

	var hazard_delta: float = delta * _get_hazard_time_scale()

	match _hazard_phase:
		HazardPhase.WAITING_FIRST_MOVE:
			return
		HazardPhase.COOLDOWN:
			_hazard_timer -= delta
			if _hazard_timer <= 0.0:
				_spawn_next_hazard()
		HazardPhase.WARNING:
			_hazard_timer -= hazard_delta
			if _hazard_timer <= 0.0:
				_resolve_hazard_strike()
			else:
				var progress: float = _get_warning_progress()
				board_view.set_warning_progress(progress)
				danger_bar.value = progress
				_update_timer_label()
		HazardPhase.WAVE_TELEGRAPH:
			_hazard_timer -= hazard_delta
			if _hazard_timer <= 0.0:
				_hazard_phase = HazardPhase.WAVE_ROLLING
				_advance_rolling_wave()
			else:
				danger_bar.value = _get_warning_progress()
				_update_timer_label()
		HazardPhase.WAVE_ROLLING:
			_hazard_timer -= hazard_delta
			if _hazard_timer <= 0.0:
				_advance_rolling_wave()


func _get_hazard_time_scale() -> float:
	if _slow_timer <= 0.0:
		return 1.0
	var remaining_ratio: float = clampf(_slow_timer / SLOW_DURATION_SECONDS, 0.0, 1.0)
	return 1.0 - SLOW_MAX_REDUCTION * remaining_ratio


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return

	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	if _settings_open and not _rebinding_action.is_empty():
		get_viewport().set_input_as_handled()
		if key_event.keycode == KEY_ESCAPE:
			_rebinding_action = ""
			_sync_settings_ui()
			return
		if key_event.keycode != KEY_NONE:
			_settings.set_action_key(_rebinding_action, key_event.keycode)
			_rebinding_action = ""
			_sfx.play_ui_click()
			_sync_settings_ui()
			_update_hud()
			_update_main_menu_ui()
		return

	if key_event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _settings_open:
			_close_settings()
		elif _how_to_open:
			_close_how_to()
		elif _records_open:
			_close_records()
		elif _app_state == AppState.PLAYING or _app_state == AppState.PAUSED:
			_toggle_pause()
		return

	if _is_modal_open():
		return

	if _app_state == AppState.GAME_OVER:
		if key_event.keycode == _settings.key_restart:
			get_viewport().set_input_as_handled()
			_start_new_run(_is_blitz)
		return

	if _app_state != AppState.PLAYING:
		return

	if key_event.keycode == _settings.key_rook:
		_switch_piece(ChessRules.PieceType.ROOK)
	elif key_event.keycode == _settings.key_bishop:
		_switch_piece(ChessRules.PieceType.BISHOP)
	elif key_event.keycode == _settings.key_knight:
		_switch_piece(ChessRules.PieceType.KNIGHT)
	elif key_event.keycode == _settings.key_restart:
		_start_new_run(_is_blitz)


func _style_form_buttons() -> void:
	_style_form_button(rook_button, ChessRules.PieceType.ROOK)
	_style_form_button(bishop_button, ChessRules.PieceType.BISHOP)
	_style_form_button(knight_button, ChessRules.PieceType.KNIGHT)


func _style_form_button(btn: Button, piece: ChessRules.PieceType) -> void:
	var col: Color = ChessRules.get_piece_color(piece)
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", col.lightened(0.2))
	btn.add_theme_color_override("font_disabled_color", col.lightened(0.35))


func _enter_main_menu() -> void:
	_app_state = AppState.MAIN_MENU
	_settings_open = false
	_how_to_open = false
	_records_open = false
	_rebinding_action = ""
	_sfx.set_music_ducked(true)
	_update_overlays()
	_update_main_menu_ui()
	_refresh_state(false)


func _start_new_run(blitz: bool) -> void:
	_sfx.play_ui_click()
	_settings_open = false
	_how_to_open = false
	_records_open = false
	_rebinding_action = ""
	_app_state = AppState.PLAYING
	_sfx.set_music_ducked(false)
	_prepare_board_for_new_run(blitz)
	_update_overlays()
	_refresh_state(false)


func _prepare_board_for_new_run(blitz: bool) -> void:
	_is_blitz = blitz
	_arena_stage = 1 if _is_blitz else 0
	_board_size = ArenaPatterns.get_board_size(_arena_stage)
	_player_cell = START_CELL_BLITZ if _is_blitz else START_CELL_CLASSIC
	_current_piece = ChessRules.PieceType.ROOK
	_score = 0
	_is_new_record = false
	_moves_count = 0
	_moves_since_last_coin = 0
	_moves_left_for_coin = MAX_MOVES_WITHOUT_COIN
	_combo = 0
	_max_combo = 0
	_coins_collected = 0

	_artifact = null
	_next_artifact_coin = FIRST_ARTIFACT_COIN
	_has_shield = false
	_slow_timer = 0.0
	_queen_timer = 0.0
	_saved_piece_before_queen = ChessRules.PieceType.ROOK

	_hazard_phase = HazardPhase.WAITING_FIRST_MOVE
	_hazard_timer = 0.0
	_current_warning_duration = HazardDirector.get_warning_duration(0, _is_blitz)
	_active_wave = null
	_wave_step_index = -1
	_wave_burning_cells.clear()
	_coins.clear()
	_warning_cells.clear()

	board_view.clear_strike()
	board_view.clear_wave_visuals()
	board_view.clear_popups()
	board_view.clear_banner()

	_wall_cells = ArenaPatterns.generate_walls(_arena_stage, _board_size, _player_cell, _rng)
	for _i: int in range(TARGET_COIN_COUNT):
		_spawn_coin()

	if _is_blitz:
		board_view.show_arena_banner("РЕЖИМ БЛИЦ!", "Макс. скорость атак!")


func _toggle_pause() -> void:
	_sfx.play_ui_click()
	if _app_state == AppState.PLAYING:
		_app_state = AppState.PAUSED
		_sfx.set_music_ducked(true)
		_update_overlays()
		_refresh_state(false)
	elif _app_state == AppState.PAUSED:
		_resume_game()


func _resume_game() -> void:
	if _app_state != AppState.PAUSED:
		return
	_app_state = AppState.PLAYING
	_settings_open = false
	_how_to_open = false
	_records_open = false
	_rebinding_action = ""
	_sfx.set_music_ducked(false)
	_update_overlays()
	_refresh_state(false)


func _open_records() -> void:
	_sfx.play_ui_click()
	_records_open = true
	_populate_leaderboard_ui()
	_update_overlays()


func _close_records() -> void:
	_sfx.play_ui_click()
	_records_open = false
	_update_overlays()


func _populate_leaderboard_ui() -> void:
	for child: Node in leaderboard_list_box.get_children():
		child.queue_free()

	if _settings.leaderboard.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Пока нет завершённых забегов."
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 8)
		empty_lbl.add_theme_color_override("font_color", Color(0.68, 0.65, 0.78, 1.0))
		leaderboard_list_box.add_child(empty_lbl)
		return

	var rank_colors: Array[Color] = [
		Color(1.0, 0.84, 0.28, 1.0),
		Color(0.84, 0.86, 0.94, 1.0),
		Color(0.88, 0.60, 0.36, 1.0),
		Color(0.75, 0.73, 0.85, 1.0),
		Color(0.66, 0.64, 0.76, 1.0),
	]

	for i: int in range(_settings.leaderboard.size()):
		var entry: Dictionary = _settings.leaderboard[i]
		var score_val: int = int(entry.get("score", 0))
		var mode_str: String = String(entry.get("mode", "Классика"))
		var max_c: int = int(entry.get("max_combo", 1))
		var b_size: int = int(entry.get("board_size", 7))
		var coins_val: int = int(entry.get("coins", 0))

		var row: Label = Label.new()
		row.text = "#%d  %4d очк. | %-8s | x%d | %dx%d | %dм." % [
			i + 1,
			score_val,
			mode_str,
			max_c,
			b_size,
			b_size,
			coins_val,
		]
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_theme_font_size_override("font_size", 8)
		row.add_theme_color_override("font_color", rank_colors[mini(i, rank_colors.size() - 1)])
		leaderboard_list_box.add_child(row)


func _open_how_to() -> void:
	_sfx.play_ui_click()
	_how_to_open = true
	_update_overlays()


func _close_how_to() -> void:
	_sfx.play_ui_click()
	_how_to_open = false
	_update_overlays()


func _open_settings() -> void:
	_sfx.play_ui_click()
	_settings_open = true
	_rebinding_action = ""
	_sync_settings_ui()
	_update_overlays()


func _close_settings() -> void:
	_sfx.play_ui_click()
	_settings_open = false
	_rebinding_action = ""
	_settings.save_all()
	_sfx.apply_settings(_settings)
	_update_overlays()
	_update_main_menu_ui()
	_update_hud()


func _update_overlays() -> void:
	var modal_open: bool = _is_modal_open()
	main_menu_overlay.visible = (_app_state == AppState.MAIN_MENU) and not modal_open
	pause_overlay.visible = (_app_state == AppState.PAUSED) and not modal_open
	game_over_overlay.visible = (_app_state == AppState.GAME_OVER) and not modal_open
	leaderboard_overlay.visible = _records_open
	how_to_overlay.visible = _how_to_open
	settings_overlay.visible = _settings_open


func _update_main_menu_ui() -> void:
	menu_best_label.text = "Лучший рекорд: %d" % _settings.best_score
	menu_controls_label.text = "Фигуры: %s/%s/%s | Рестарт: %s | Пауза: Esc" % [
		SettingsManager.get_key_label(_settings.key_rook),
		SettingsManager.get_key_label(_settings.key_bishop),
		SettingsManager.get_key_label(_settings.key_knight),
		SettingsManager.get_key_label(_settings.key_restart),
	]


func _sync_settings_ui() -> void:
	volume_slider.set_value_no_signal(_settings.sfx_volume * 100.0)
	volume_label.text = "Звук SFX: %d%%" % roundi(_settings.sfx_volume * 100.0)
	music_slider.set_value_no_signal(_settings.music_volume * 100.0)
	music_label.text = "Музыка: %d%%" % roundi(_settings.music_volume * 100.0)
	mute_check.set_pressed_no_signal(_settings.sfx_muted)
	shake_check.set_pressed_no_signal(_settings.screen_shake)
	fullscreen_check.set_pressed_no_signal(_settings.fullscreen)

	bind_rook_button.text = "..." if _rebinding_action == "rook" else SettingsManager.get_key_label(_settings.key_rook)
	bind_bishop_button.text = "..." if _rebinding_action == "bishop" else SettingsManager.get_key_label(_settings.key_bishop)
	bind_knight_button.text = "..." if _rebinding_action == "knight" else SettingsManager.get_key_label(_settings.key_knight)
	bind_restart_button.text = "..." if _rebinding_action == "restart" else SettingsManager.get_key_label(_settings.key_restart)

	if _rebinding_action.is_empty():
		rebind_hint_label.text = "Нажми кнопку для смены."
	else:
		rebind_hint_label.text = "Нажми клавишу (Esc — отмена)"


func _begin_rebind(action_name: String) -> void:
	_sfx.play_ui_click()
	_rebinding_action = action_name
	_sync_settings_ui()


func _on_volume_changed(val: float) -> void:
	_settings.sfx_volume = clampf(val / 100.0, 0.0, 1.0)
	volume_label.text = "Звук SFX: %d%%" % roundi(val)
	_sfx.apply_settings(_settings)
	_sfx.play_ui_click()
	_settings.save_all()


func _on_music_changed(val: float) -> void:
	_settings.music_volume = clampf(val / 100.0, 0.0, 1.0)
	music_label.text = "Музыка: %d%%" % roundi(val)
	_sfx.apply_settings(_settings)
	_settings.save_all()


func _on_mute_toggled(toggled_on: bool) -> void:
	_settings.sfx_muted = toggled_on
	_sfx.apply_settings(_settings)
	_sfx.play_ui_click()
	_settings.save_all()


func _on_shake_toggled(toggled_on: bool) -> void:
	_settings.screen_shake = toggled_on
	_sfx.play_ui_click()
	_settings.save_all()


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	_settings.fullscreen = toggled_on
	_settings.apply_display_settings()
	_sfx.play_ui_click()
	_settings.save_all()


func _on_reset_settings_pressed() -> void:
	_rebinding_action = ""
	_settings.reset_settings_to_defaults()
	_sfx.apply_settings(_settings)
	_sfx.play_ui_click()
	_sync_settings_ui()
	_update_hud()
	_update_main_menu_ui()


func _switch_piece(new_piece: ChessRules.PieceType) -> void:
	if _app_state != AppState.PLAYING or _is_modal_open():
		return
	# Во время действия Короны Ферзя форма закреплена за Ферзём
	if _queen_timer > 0.0:
		return
	if _current_piece == new_piece:
		return

	_current_piece = new_piece
	_sfx.play_shift(_current_piece)
	board_view.trigger_transform_bounce()
	board_view.spawn_sparks(_player_cell, ChessRules.get_piece_color(_current_piece), 8)
	_refresh_state(false)


func _on_board_cell_clicked(target_cell: Vector2i) -> void:
	if _app_state != AppState.PLAYING or _is_modal_open():
		return
	if not _valid_moves.has(target_cell):
		return

	var is_queen_free_move: bool = _queen_timer > 0.0

	_player_cell = target_cell
	_moves_count += 1
	if not is_queen_free_move:
		_moves_since_last_coin += 1

	# Если игрок сам шагнул прямо в горящий фронт идущей волны
	if _hazard_phase == HazardPhase.WAVE_ROLLING and _wave_burning_cells.has(_player_cell):
		if _try_consume_shield("ЩИТ!"):
			_clear_active_wave()
			_hazard_phase = HazardPhase.COOLDOWN
			_hazard_timer = 0.65
		else:
			_trigger_game_over(_wave_burning_cells, "Шагнул в огненную волну!")
			return

	# Проверяем подбор артефакта на клетке (подбирается любой фигурой)
	var picked_artifact: bool = _try_collect_artifact_at_player()
	if not picked_artifact and _artifact != null:
		_artifact.moves_left -= 1
		if _artifact.moves_left <= 0:
			_artifact = null

	# Если только что подобрали Корону Ферзя — этот ход тоже не тратит заряд
	if _queen_timer > 0.0:
		is_queen_free_move = true

	var expanded: bool = false
	if _try_collect_coin_at_player():
		_moves_since_last_coin = 0
		_moves_left_for_coin = MAX_MOVES_WITHOUT_COIN
		expanded = _check_arena_expansion()
		_maybe_spawn_artifact()
	else:
		if not picked_artifact:
			_sfx.play_move()
		if not is_queen_free_move:
			if _moves_since_last_coin > COMBO_MAX_MOVES:
				_combo = 0
			_moves_left_for_coin -= 1
			if _moves_left_for_coin <= 0:
				# Руна щита спасает 1 раз даже при превышении лимита 5 ходов!
				if _try_consume_shield("ЩИТ! +5х"):
					_moves_left_for_coin = MAX_MOVES_WITHOUT_COIN
					_moves_since_last_coin = 0
				else:
					_warning_cells.clear()
					_clear_active_wave()
					_trigger_game_over([], "Не взял монету за 5 ходов!")
					return

	if expanded:
		_refresh_state(false)
		return

	if _hazard_phase == HazardPhase.WAITING_FIRST_MOVE:
		_spawn_next_hazard()
		return

	_refresh_state(true)


func _try_consume_shield(popup_text: String = "ЩИТ!") -> bool:
	if not _has_shield:
		return false

	_has_shield = false
	_sfx.play_shield_break()
	if _settings.screen_shake:
		board_view.trigger_shake(6.0, 0.22)
	board_view.spawn_sparks(_player_cell, Color(0.32, 0.86, 1.0, 1.0), 20)
	board_view.spawn_score_popup(_player_cell, popup_text, Color(0.45, 0.90, 1.0, 1.0))
	return true


func _try_collect_artifact_at_player() -> bool:
	if _artifact == null or _artifact.cell != _player_cell:
		return false

	var collected_type: ArtifactData.ArtifactType = _artifact.artifact_type
	var col: Color = ArtifactData.get_artifact_color(collected_type)
	_artifact = null
	_sfx.play_powerup()
	board_view.spawn_sparks(_player_cell, col, 18)

	match collected_type:
		ArtifactData.ArtifactType.SHIELD:
			_has_shield = true
			board_view.spawn_score_popup(_player_cell, "ЩИТ!", col)
		ArtifactData.ArtifactType.HOURGLASS:
			_slow_timer = SLOW_DURATION_SECONDS
			board_view.spawn_score_popup(_player_cell, "-25% 10с!", col)
		ArtifactData.ArtifactType.QUEEN_CROWN:
			if _current_piece != ChessRules.PieceType.QUEEN:
				_saved_piece_before_queen = _current_piece
			_current_piece = ChessRules.PieceType.QUEEN
			_queen_timer = QUEEN_DURATION_SECONDS
			board_view.trigger_transform_bounce()
			board_view.spawn_score_popup(_player_cell, "ФЕРЗЬ 5с!", col)

	return true


func _maybe_spawn_artifact() -> void:
	if _artifact != null or _coins_collected < _next_artifact_coin:
		return

	var free_cells: Array[Vector2i] = []
	for y: int in range(_board_size):
		for x: int in range(_board_size):
			var cell: Vector2i = Vector2i(x, y)
			if cell == _player_cell or _wall_cells.has(cell) or _find_coin_index(cell) != -1:
				continue
			free_cells.append(cell)

	if free_cells.is_empty():
		return

	var pool: Array[ArtifactData.ArtifactType] = []
	for t: ArtifactData.ArtifactType in ArtifactData.ALL_TYPES:
		if t == ArtifactData.ArtifactType.SHIELD and _has_shield:
			continue
		pool.append(t)
	if pool.is_empty():
		pool.append(ArtifactData.ArtifactType.QUEEN_CROWN)

	var chosen_cell: Vector2i = free_cells[_rng.randi_range(0, free_cells.size() - 1)]
	var chosen_type: ArtifactData.ArtifactType = pool[_rng.randi_range(0, pool.size() - 1)]
	_artifact = ArtifactData.new(chosen_cell, chosen_type, ARTIFACT_TTL_MOVES)
	_next_artifact_coin += ARTIFACT_EVERY_COINS


func _get_points_for_combo(combo_value: int) -> int:
	if combo_value >= 4:
		return POINTS_COMBO_4X_PLUS
	if combo_value == 3:
		return POINTS_COMBO_3X
	if combo_value == 2:
		return POINTS_COMBO_2X
	return POINTS_BASE


func _try_collect_coin_at_player() -> bool:
	var coin_index: int = _find_coin_index(_player_cell)
	if coin_index == -1:
		return false

	var coin: CoinData = _coins[coin_index]
	var is_queen: bool = (_current_piece == ChessRules.PieceType.QUEEN)
	if not is_queen and coin.target_piece != _current_piece:
		return false

	_coins.remove_at(coin_index)
	_coins_collected += 1

	if _moves_since_last_coin <= COMBO_MAX_MOVES:
		_combo += 1
	else:
		_combo = 0

	var gained: int = _get_points_for_combo(_combo)
	_score += gained
	_max_combo = maxi(_max_combo, maxi(_combo, 1))

	var coin_color: Color = Color(1.0, 0.84, 0.28, 1.0) if is_queen else ChessRules.get_piece_color(coin.target_piece)
	var popup_text: String = "+%d x%d" % [gained, _combo] if _combo >= 2 else "+%d" % gained
	_sfx.play_coin(maxi(_combo, 1))
	board_view.spawn_sparks(_player_cell, coin_color, 14 if _combo < 2 else 18)
	board_view.spawn_score_popup(_player_cell, popup_text, coin_color)

	_check_and_save_best_score()
	_spawn_coin()
	return true


func _check_arena_expansion() -> bool:
	var target_stage: int = ArenaPatterns.get_stage_for_score(_score)
	if target_stage <= _arena_stage:
		return false

	_arena_stage = target_stage
	_board_size = ArenaPatterns.get_board_size(_arena_stage)
	_wall_cells = ArenaPatterns.generate_walls(_arena_stage, _board_size, _player_cell, _rng)

	if _artifact != null and _wall_cells.has(_artifact.cell):
		_artifact = null

	var dist_from_player: Dictionary = ChessRules.build_distance_map(
		{_player_cell: 0},
		_wall_cells,
		_board_size,
		GUARANTEED_COIN_REACH_MOVES - 1
	)
	var i: int = _coins.size() - 1
	while i >= 0:
		var coin: CoinData = _coins[i]
		var invalid_wall: bool = _wall_cells.has(coin.cell)
		var reachable_in_time: bool = ChessRules.can_collect_within_moves(
			dist_from_player,
			coin.cell,
			coin.target_piece,
			_wall_cells,
			_board_size,
			GUARANTEED_COIN_REACH_MOVES
		)
		if invalid_wall or not reachable_in_time:
			_coins.remove_at(i)
		i -= 1

	while _coins.size() < TARGET_COIN_COUNT:
		_spawn_coin()

	_warning_cells.clear()
	_clear_active_wave()
	board_view.clear_strike()
	_hazard_phase = HazardPhase.COOLDOWN
	_hazard_timer = EXPANSION_BREATHER_DURATION

	_sfx.play_expand()
	if _settings.screen_shake:
		board_view.trigger_shake(4.0, 0.22)
	board_view.show_arena_banner(
		"АРЕНА %dx%d!" % [_board_size, _board_size],
		ArenaPatterns.get_stage_name(_arena_stage)
	)
	return true


func _find_coin_index(cell: Vector2i) -> int:
	for i: int in range(_coins.size()):
		if _coins[i].cell == cell:
			return i
	return -1


func _clear_active_wave() -> void:
	_active_wave = null
	_wave_step_index = -1
	_wave_burning_cells.clear()
	board_view.clear_wave_visuals()


func _spawn_next_hazard() -> void:
	if HazardDirector.should_spawn_wave_attack(_rng, _score, _is_blitz):
		_spawn_rolling_wave()
	else:
		_spawn_warning_wave()


func _spawn_rolling_wave() -> void:
	_warning_cells.clear()
	_active_wave = HazardDirector.generate_wave_attack(
		_rng,
		_player_cell,
		_wall_cells,
		_score,
		_board_size,
		_is_blitz
	)
	if _active_wave.is_empty():
		_spawn_warning_wave()
		return

	_wave_step_index = -1
	_wave_burning_cells.clear()
	_hazard_phase = HazardPhase.WAVE_TELEGRAPH
	_current_warning_duration = _active_wave.telegraph_duration
	_hazard_timer = _active_wave.telegraph_duration
	board_view.set_wave_visuals(
		_active_wave.get_upcoming_cells(1),
		_active_wave.get_step_cells(0),
		[],
		[],
		_active_wave.direction
	)
	_refresh_state(true)


func _advance_rolling_wave() -> void:
	if _active_wave == null:
		_hazard_phase = HazardPhase.COOLDOWN
		_hazard_timer = HAZARD_COOLDOWN_DURATION
		return

	_wave_step_index += 1
	if _wave_step_index >= _active_wave.step_count():
		_clear_active_wave()
		_hazard_phase = HazardPhase.COOLDOWN
		_hazard_timer = HAZARD_COOLDOWN_DURATION
		_refresh_state(false)
		return

	var burning: Array[Vector2i] = _active_wave.get_step_cells(_wave_step_index)
	var next_step: Array[Vector2i] = _active_wave.get_step_cells(_wave_step_index + 1)
	var trail: Array[Vector2i] = _active_wave.get_step_cells(_wave_step_index - 1)
	var upcoming: Array[Vector2i] = _active_wave.get_upcoming_cells(_wave_step_index + 2)

	_wave_burning_cells = burning
	board_view.set_wave_visuals(upcoming, next_step, burning, trail, _active_wave.direction)

	if burning.has(_player_cell):
		if _try_consume_shield():
			_clear_active_wave()
			_hazard_phase = HazardPhase.COOLDOWN
			_hazard_timer = 0.65
			_refresh_state(false)
			return
		_trigger_game_over(burning, "Накрыло волновой атакой!")
		return

	_sfx.play_wave_tick(_wave_step_index)
	if _settings.screen_shake and _wave_step_index == 0:
		board_view.trigger_shake(2.5, 0.12)

	_hazard_timer = _active_wave.step_interval
	danger_bar.value = float(_wave_step_index + 1) / float(maxi(_active_wave.step_count(), 1))
	_update_timer_label()


func _spawn_warning_wave() -> void:
	_clear_active_wave()
	var moves_budget: int = mini(GUARANTEED_COIN_REACH_MOVES, _moves_left_for_coin)
	_warning_cells = HazardDirector.generate_warnings(
		_rng,
		_player_cell,
		_current_piece,
		_wall_cells,
		_coins,
		moves_budget,
		_score,
		_board_size,
		_is_blitz
	)
	_current_warning_duration = HazardDirector.get_warning_duration(_score, _is_blitz)
	_hazard_phase = HazardPhase.WARNING
	_hazard_timer = _current_warning_duration
	_refresh_state(true)


func _resolve_hazard_strike() -> void:
	var strike_cells: Array[Vector2i] = _warning_cells.duplicate()
	_warning_cells.clear()

	if strike_cells.has(_player_cell):
		if _try_consume_shield("ЩИТ!"):
			board_view.flash_strike(strike_cells, false)
			_hazard_phase = HazardPhase.COOLDOWN
			_hazard_timer = 0.65
			_refresh_state(false)
			return
		_trigger_game_over(strike_cells, "Попал под красный удар!")
		return

	_sfx.play_strike()
	if _settings.screen_shake:
		board_view.trigger_shake(4.5, 0.18)
	board_view.flash_strike(strike_cells, false)
	_hazard_phase = HazardPhase.COOLDOWN
	_hazard_timer = HAZARD_COOLDOWN_DURATION
	_refresh_state(false)


func _trigger_game_over(lethal_cells: Array[Vector2i], reason: String) -> void:
	_app_state = AppState.GAME_OVER
	_check_and_save_best_score()
	_settings.record_run(_score, _is_blitz, _max_combo, _board_size, _coins_collected)
	_sfx.play_game_over()
	_sfx.set_music_ducked(true)
	if _settings.screen_shake:
		board_view.trigger_shake(8.5, 0.30)
	board_view.spawn_sparks(_player_cell, Color(1.0, 0.32, 0.28, 1.0), 18)
	if not lethal_cells.is_empty():
		board_view.flash_strike(lethal_cells, true)
	_refresh_state(false)

	var mode_tag: String = "Блиц" if _is_blitz else "Классика"
	game_over_reason_label.text = reason
	game_over_score_label.text = "Счёт: %d | Рекорд: %d" % [_score, _settings.best_score]
	var max_combo_text: String = "x%d" % _max_combo if _max_combo >= 2 else "x1"
	game_over_stats_label.text = "%s | Монет: %d | Комбо: %s\nАрена: %dx%d | Ходов: %d" % [
		mode_tag,
		_coins_collected,
		max_combo_text,
		_board_size,
		_board_size,
		_moves_count,
	]
	new_record_label.visible = _is_new_record
	play_again_button.text = "[%s] Играть снова" % SettingsManager.get_key_label(_settings.key_restart)
	_update_overlays()


func _spawn_coin() -> void:
	var chosen_piece: ChessRules.PieceType = _pick_coin_piece()
	var valid_cells: Array[Vector2i] = _get_spawnable_cells_for_piece(chosen_piece)

	if valid_cells.is_empty():
		for fallback_piece: ChessRules.PieceType in ChessRules.ALL_PIECES:
			valid_cells = _get_spawnable_cells_for_piece(fallback_piece)
			if not valid_cells.is_empty():
				chosen_piece = fallback_piece
				break

	if valid_cells.is_empty():
		return

	var chosen_cell: Vector2i = valid_cells[_rng.randi_range(0, valid_cells.size() - 1)]
	_coins.append(CoinData.new(chosen_cell, chosen_piece))


func _get_spawnable_cells_for_piece(piece: ChessRules.PieceType) -> Array[Vector2i]:
	var dist_from_player: Dictionary = ChessRules.build_distance_map(
		{_player_cell: 0},
		_wall_cells,
		_board_size,
		GUARANTEED_COIN_REACH_MOVES - 1
	)
	var cells: Array[Vector2i] = []
	for y: int in range(_board_size):
		for x: int in range(_board_size):
			var cell: Vector2i = Vector2i(x, y)
			if cell == _player_cell or _wall_cells.has(cell) or _find_coin_index(cell) != -1:
				continue
			if _artifact != null and _artifact.cell == cell:
				continue
			if not ChessRules.can_collect_within_moves(
				dist_from_player,
				cell,
				piece,
				_wall_cells,
				_board_size,
				GUARANTEED_COIN_REACH_MOVES
			):
				continue
			cells.append(cell)
	return cells


func _pick_coin_piece() -> ChessRules.PieceType:
	var available: Array[ChessRules.PieceType] = []
	for piece: ChessRules.PieceType in ChessRules.ALL_PIECES:
		var already_present: bool = false
		for coin: CoinData in _coins:
			if coin.target_piece == piece:
				already_present = true
				break
		if not already_present:
			available.append(piece)

	if not available.is_empty():
		return available[_rng.randi_range(0, available.size() - 1)]

	return ChessRules.ALL_PIECES[_rng.randi_range(0, ChessRules.ALL_PIECES.size() - 1)]


func _get_warning_progress() -> float:
	if _hazard_phase == HazardPhase.WARNING or _hazard_phase == HazardPhase.WAVE_TELEGRAPH:
		if _current_warning_duration <= 0.0:
			return 0.0
		return clampf(1.0 - (_hazard_timer / _current_warning_duration), 0.0, 1.0)
	if _hazard_phase == HazardPhase.WAVE_ROLLING and _active_wave != null:
		return clampf(float(_wave_step_index + 1) / float(maxi(_active_wave.step_count(), 1)), 0.0, 1.0)
	return 0.0


func _refresh_state(animate_move: bool) -> void:
	_valid_moves = ChessRules.get_valid_moves(_player_cell, _current_piece, _wall_cells, _board_size)
	var board_locked: bool = (_app_state != AppState.PLAYING) or _is_modal_open()
	board_view.set_artifact_and_buffs(_artifact, _has_shield, _slow_timer > 0.0)
	board_view.set_board_state(
		_board_size,
		_player_cell,
		_current_piece,
		_valid_moves,
		_wall_cells,
		_coins,
		_warning_cells,
		_get_warning_progress(),
		board_locked,
		animate_move
	)
	_update_hud()


func _update_hud() -> void:
	var next_goal: int = ArenaPatterns.get_next_threshold(_arena_stage)
	var mode_prefix: String = "БЛИЦ" if _is_blitz else "INTEGRA"
	if next_goal > 0:
		title_label.text = "%s %dx%d →%d" % [mode_prefix, _board_size, _board_size, next_goal]
	else:
		title_label.text = "%s %dx%d MAX" % [mode_prefix, _board_size, _board_size]

	score_label.text = "Очки: %d" % _score
	best_label.text = "Рекорд: %d" % _settings.best_score
	coin_moves_label.text = "Ходы:"
	_update_coin_pips()
	danger_bar.value = _get_warning_progress()

	if _queen_timer > 0.0:
		form_label.text = "Ферзь: %.1fс" % _queen_timer
	else:
		form_label.text = "Форма: %s" % ChessRules.get_piece_name(_current_piece)
	form_label.add_theme_color_override("font_color", ChessRules.get_piece_color(_current_piece))

	if _combo >= 4:
		combo_label.text = "Комбо: x%d!" % _combo
		combo_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.28, 1.0))
	elif _combo == 3:
		combo_label.text = "Комбо: x3"
		combo_label.add_theme_color_override("font_color", Color(0.45, 0.95, 0.58, 1.0))
	elif _combo == 2:
		combo_label.text = "Комбо: x2"
		combo_label.add_theme_color_override("font_color", Color(0.45, 0.82, 1.0, 1.0))
	else:
		combo_label.text = "Комбо: x1"
		combo_label.add_theme_color_override("font_color", Color(0.68, 0.65, 0.78, 1.0))

	_update_timer_label()
	_update_buff_hint()

	rook_button.text = "[%s] Ладья (+) прямые" % SettingsManager.get_key_label(_settings.key_rook)
	bishop_button.text = "[%s] Слон (×) диаг." % SettingsManager.get_key_label(_settings.key_bishop)
	knight_button.text = "[%s] Конь (Г) прыжок" % SettingsManager.get_key_label(_settings.key_knight)
	restart_button.text = "[%s] Заново" % SettingsManager.get_key_label(_settings.key_restart)

	var can_act: bool = (_app_state == AppState.PLAYING) and not _is_modal_open() and _queen_timer <= 0.0
	rook_button.disabled = (not can_act) or _current_piece == ChessRules.PieceType.ROOK
	bishop_button.disabled = (not can_act) or _current_piece == ChessRules.PieceType.BISHOP
	knight_button.disabled = (not can_act) or _current_piece == ChessRules.PieceType.KNIGHT


func _update_buff_hint() -> void:
	var tags: Array[String] = []
	if _has_shield:
		tags.append("ЩИТ")
	if _slow_timer > 0.0:
		var pct: int = roundi((1.0 - _get_hazard_time_scale()) * 100.0)
		tags.append("-%d%%:%.0fс" % [pct, ceilf(_slow_timer)])
	if _queen_timer > 0.0:
		tags.append("ФЕРЗЬ:%.1fс" % _queen_timer)

	if not tags.is_empty():
		hint_label.text = "Баффы: " + " | ".join(tags)
		hint_label.add_theme_color_override("font_color", Color(0.42, 0.90, 0.96, 1.0))
	else:
		hint_label.text = "Комбо 1-3х: x2=+15 x3=+20 x4+=+30"
		hint_label.add_theme_color_override("font_color", Color(0.68, 0.65, 0.78, 1.0))


func _update_coin_pips() -> void:
	var active_col: Color = Color(0.96, 0.80, 0.28, 1.0)
	if _moves_left_for_coin <= 1:
		active_col = Color(1.0, 0.30, 0.30, 1.0)
	elif _moves_left_for_coin == 2:
		active_col = Color(1.0, 0.65, 0.22, 1.0)
	var spent_col: Color = Color(0.18, 0.15, 0.24, 1.0)

	for i: int in range(pip_row.get_child_count()):
		var pip: ColorRect = pip_row.get_child(i) as ColorRect
		if pip != null:
			pip.color = active_col if i < _moves_left_for_coin else spent_col


func _update_timer_label() -> void:
	if _app_state == AppState.GAME_OVER:
		timer_label.text = "Стоп"
	elif _app_state == AppState.PAUSED:
		timer_label.text = "Пауза"
	elif _hazard_phase == HazardPhase.WARNING:
		timer_label.text = "Удар: %.1fс" % maxf(_hazard_timer, 0.0)
	elif _hazard_phase == HazardPhase.WAVE_TELEGRAPH:
		timer_label.text = "Волна: %.1fс" % maxf(_hazard_timer, 0.0)
	elif _hazard_phase == HazardPhase.WAVE_ROLLING and _active_wave != null:
		timer_label.text = "Волна %d/%d" % [_wave_step_index + 1, _active_wave.step_count()]
	elif _hazard_phase == HazardPhase.COOLDOWN:
		timer_label.text = "Удар: ..."
	else:
		timer_label.text = "Старт: 1 ход"


func _check_and_save_best_score() -> void:
	if _score > _settings.best_score:
		_settings.best_score = _score
		_is_new_record = true
		_settings.save_all()
