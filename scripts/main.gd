extends Node2D

## Главный контроллер игры (дирижёр).
## Режимы: «Классика», «Блиц» и «Сетевая Дуэль» (чистое выживание через Render.com WebSocket relay).

const START_CELL_CLASSIC: Vector2i = Vector2i(3, 3)
const START_CELL_BLITZ: Vector2i = Vector2i(3, 4)
const TARGET_COIN_COUNT: int = 2
const POINTS_BASE: int = 10
const POINTS_COMBO_2X: int = 15
const POINTS_COMBO_3X: int = 20
const POINTS_COMBO_4X_PLUS: int = 30
const COMBO_MAX_MOVES: int = 3
const MAX_MOVES_WITHOUT_COIN: int = 5
const MAX_MOVES_WITHOUT_COIN_RUNNER: int = 7
const GUARANTEED_COIN_REACH_MOVES: int = 4
const HAZARD_COOLDOWN_DURATION: float = 0.45
const BOSS_HAZARD_COOLDOWN_DURATION: float = 1.15
const EXPANSION_BREATHER_DURATION: float = 1.2
const ECHO_SECOND_STRIKE_DURATION: float = 0.65
const PHANTOM_UNLOCK_SCORE: int = 550
const PHANTOM_RESPAWN_COOLDOWN: float = 6.5
const KING_SCORE_STEP: int = 1000
const FIRE_CURSE_DURATION: float = 10.0
const FIRE_CURSE_SPEED_MULT: float = 1.2

const FIRST_ARTIFACT_COIN: int = 6
const ARTIFACT_EVERY_COINS: int = 8
const ARTIFACT_TTL_MOVES: int = 6
const SLOW_DURATION_SECONDS: float = 10.0
const SLOW_MAX_REDUCTION: float = 0.25
const SHIELD_DURATION_SECONDS: float = 30.0
const TELEPORT_SLOW_DURATION: float = 1.0
const TELEPORT_SLOW_MAX_REDUCTION: float = 0.25
const QUEEN_DURATION_SECONDS: float = 5.0
const DUEL_SYNC_INTERVAL: float = 0.12
const PVP_SYNC_INTERVAL: float = 0.05
const BASE_VIEWPORT_SIZE: Vector2 = Vector2(640.0, 360.0)

enum AppState {
	MAIN_MENU,
	PLAYING,
	PAUSED,
	DUEL_SPECTATING,
	GAME_OVER,
}

enum HazardPhase {
	WAITING_FIRST_MOVE,
	COOLDOWN,
	WARNING,
	WAVE_TELEGRAPH,
	WAVE_ROLLING,
}

@onready var dungeon_backdrop: DungeonBackdrop = $DungeonBackdrop
@onready var board_view: BoardView = $BoardView
@onready var opponent_board_view: BoardView = $OpponentBoardView
@onready var hud: Control = $HUD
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

@onready var duel_hud: Control = $DuelHUD
@onready var duel_room_label: Label = $DuelHUD/DuelInfoPanel/Margin/VBox/DuelRoomLabel
@onready var duel_self_label: Label = $DuelHUD/DuelInfoPanel/Margin/VBox/DuelSelfLabel
@onready var duel_moves_label: Label = $DuelHUD/DuelInfoPanel/Margin/VBox/DuelMovesLabel
@onready var duel_buff_label: Label = $DuelHUD/DuelInfoPanel/Margin/VBox/DuelBuffLabel
@onready var duel_opp_label: Label = $DuelHUD/DuelInfoPanel/Margin/VBox/DuelOppLabel
@onready var duel_opp_status_label: Label = $DuelHUD/DuelInfoPanel/Margin/VBox/DuelOppStatusLabel
@onready var duel_leave_btn: Button = $DuelHUD/DuelInfoPanel/Margin/VBox/DuelLeaveBtn
@onready var duel_form_label: Label = $DuelHUD/DuelFormsPanel/Margin/VBox/FormHeaderRow/DuelFormLabel
@onready var duel_timer_label: Label = $DuelHUD/DuelFormsPanel/Margin/VBox/FormHeaderRow/DuelTimerLabel
@onready var duel_danger_bar: ProgressBar = $DuelHUD/DuelFormsPanel/Margin/VBox/DuelDangerBar
@onready var duel_rook_btn: Button = $DuelHUD/DuelFormsPanel/Margin/VBox/DuelRookBtn
@onready var duel_bishop_btn: Button = $DuelHUD/DuelFormsPanel/Margin/VBox/DuelBishopBtn
@onready var duel_knight_btn: Button = $DuelHUD/DuelFormsPanel/Margin/VBox/DuelKnightBtn
@onready var duel_spectate_overlay: Control = $DuelHUD/DuelSpectateOverlay
@onready var spectate_score_label: Label = $DuelHUD/DuelSpectateOverlay/Center/Panel/Margin/VBox/SpectateScoreLabel
@onready var spectate_hint_label: Label = $DuelHUD/DuelSpectateOverlay/Center/Panel/Margin/VBox/SpectateHintLabel

@onready var game_over_overlay: Control = $GameOverOverlay
@onready var game_over_reason_label: Label = $GameOverOverlay/Center/VBox/GameOverReasonLabel
@onready var game_over_score_label: Label = $GameOverOverlay/Center/VBox/GameOverScoreLabel
@onready var game_over_stats_label: Label = $GameOverOverlay/Center/VBox/GameOverStatsLabel
@onready var new_record_label: Label = $GameOverOverlay/Center/VBox/NewRecordLabel
@onready var game_over_near_miss_label: Label = $GameOverOverlay/Center/VBox/GameOverNearMissLabel
@onready var play_again_button: Button = $GameOverOverlay/Center/VBox/PlayAgainButton
@onready var game_over_menu_button: Button = $GameOverOverlay/Center/VBox/GameOverMenuButton

@onready var duel_result_overlay: Control = $DuelResultOverlay
@onready var duel_result_title: Label = $DuelResultOverlay/Center/Panel/Margin/VBox/DuelResultTitle
@onready var duel_result_reason: Label = $DuelResultOverlay/Center/Panel/Margin/VBox/DuelResultReason
@onready var duel_result_score: Label = $DuelResultOverlay/Center/Panel/Margin/VBox/DuelResultScore
@onready var duel_rematch_status: Label = $DuelResultOverlay/Center/Panel/Margin/VBox/DuelRematchStatus
@onready var duel_rematch_button: Button = $DuelResultOverlay/Center/Panel/Margin/VBox/BtnRow/DuelRematchButton
@onready var duel_menu_button: Button = $DuelResultOverlay/Center/Panel/Margin/VBox/BtnRow/DuelMenuButton

@onready var duel_lobby_overlay: Control = $DuelLobbyOverlay
@onready var duel_mode_classic_btn: Button = $DuelLobbyOverlay/Center/Panel/Margin/VBox/ModeRow/ModeClassicBtn
@onready var duel_mode_blitz_btn: Button = $DuelLobbyOverlay/Center/Panel/Margin/VBox/ModeRow/ModeBlitzBtn
@onready var duel_mode_runner_btn: Button = $DuelLobbyOverlay/Center/Panel/Margin/VBox/ModeRow/ModeRunnerBtn
@onready var duel_mode_pvp_btn: Button = $DuelLobbyOverlay/Center/Panel/Margin/VBox/ModeRow/ModePvpBtn
@onready var pvp_bot_btn: Button = $DuelLobbyOverlay/Center/Panel/Margin/VBox/PvpBotBtn
@onready var duel_curses_toggle_btn: Button = $DuelLobbyOverlay/Center/Panel/Margin/VBox/CursesRow/CursesToggleBtn
@onready var duel_rules_hint_label: Label = $DuelLobbyOverlay/Center/Panel/Margin/VBox/CursesRow/DuelRulesHint
@onready var create_room_btn: Button = $DuelLobbyOverlay/Center/Panel/Margin/VBox/HostRow/CreateRoomBtn
@onready var room_code_display: Label = $DuelLobbyOverlay/Center/Panel/Margin/VBox/HostRow/RoomCodeDisplay
@onready var found_host_btn: Button = $DuelLobbyOverlay/Center/Panel/Margin/VBox/FoundHostBtn
@onready var join_code_edit: LineEdit = $DuelLobbyOverlay/Center/Panel/Margin/VBox/JoinRow/JoinCodeEdit
@onready var join_room_btn: Button = $DuelLobbyOverlay/Center/Panel/Margin/VBox/JoinRow/JoinRoomBtn
@onready var duel_lobby_status: Label = $DuelLobbyOverlay/Center/Panel/Margin/VBox/DuelLobbyStatus
@onready var duel_lobby_back_btn: Button = $DuelLobbyOverlay/Center/Panel/Margin/VBox/DuelLobbyBackBtn

@onready var main_menu_overlay: Control = $MainMenuOverlay
@onready var menu_left_statue: TextureRect = $MainMenuOverlay/Center/Panel/Margin/VBox/CrestRow/LeftStatue
@onready var menu_crest_icon: TextureRect = $MainMenuOverlay/Center/Panel/Margin/VBox/CrestRow/CrestIcon
@onready var menu_right_statue: TextureRect = $MainMenuOverlay/Center/Panel/Margin/VBox/CrestRow/RightStatue
@onready var menu_best_label: Label = $MainMenuOverlay/Center/Panel/Margin/VBox/MenuBestLabel
@onready var menu_controls_label: Label = $MainMenuOverlay/Center/Panel/Margin/VBox/MenuControlsLabel
@onready var menu_play_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/PlayRow/MenuPlayButton
@onready var menu_blitz_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/PlayRow/MenuBlitzButton
@onready var menu_runner_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/PlayRow2/MenuRunnerButton
@onready var menu_duel_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/PlayRow2/MenuDuelButton
@onready var menu_daily_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/MenuDailyButton
@onready var menu_lang_button: Button = $MainMenuOverlay/MenuLangBtn
@onready var menu_records_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/InfoButtonsRow/MenuRecordsButton
@onready var menu_achievements_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/InfoButtonsRow/MenuAchievementsButton
@onready var menu_how_to_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/InfoButtonsRow/MenuHowToButton
@onready var menu_settings_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/SysButtonsRow/MenuSettingsButton
@onready var menu_quit_button: Button = $MainMenuOverlay/Center/Panel/Margin/VBox/SysButtonsRow/MenuQuitButton

@onready var leaderboard_overlay: Control = $LeaderboardOverlay
@onready var leaderboard_list_box: VBoxContainer = $LeaderboardOverlay/Center/Panel/Margin/VBox/EntriesBox
@onready var leaderboard_back_button: Button = $LeaderboardOverlay/Center/Panel/Margin/VBox/LeaderboardBackButton

@onready var how_to_overlay: Control = $HowToPlayOverlay
@onready var how_to_title_label: Label = $HowToPlayOverlay/Center/Panel/Margin/VBox/HowToTitle
@onready var how_to_subtitle_label: Label = $HowToPlayOverlay/Center/Panel/Margin/VBox/HowToPageSubtitle
@onready var how_to_image: TextureRect = $HowToPlayOverlay/Center/Panel/Margin/VBox/ImageCenter/HowToImage
@onready var how_to_body_label: Label = $HowToPlayOverlay/Center/Panel/Margin/VBox/HowToBodyLabel
@onready var how_to_prev_btn: Button = $HowToPlayOverlay/Center/Panel/Margin/VBox/NavRow/HowToPrevBtn
@onready var how_to_dots_label: Label = $HowToPlayOverlay/Center/Panel/Margin/VBox/NavRow/HowToDotsLabel
@onready var how_to_next_btn: Button = $HowToPlayOverlay/Center/Panel/Margin/VBox/NavRow/HowToNextBtn
@onready var how_to_back_button: Button = $HowToPlayOverlay/Center/Panel/Margin/VBox/HowToBackButton

@onready var pause_overlay: Control = $PauseOverlay
@onready var pause_resume_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/PauseResumeButton
@onready var pause_restart_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/PauseRestartButton
@onready var pause_settings_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/PauseSettingsButton
@onready var pause_menu_button: Button = $PauseOverlay/Center/Panel/Margin/VBox/PauseMenuButton

@onready var settings_overlay: Control = $SettingsOverlay
@onready var lang_toggle_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/LangRow/LangToggleButton
@onready var volume_label: Label = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/VolumeLabel
@onready var volume_slider: HSlider = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/VolumeSlider
@onready var music_label: Label = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/MusicLabel
@onready var music_slider: HSlider = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/MusicSlider
@onready var mute_check: CheckBox = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/MuteCheck
@onready var shake_check: CheckBox = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/ShakeCheck
@onready var vibration_check: CheckBox = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/VibrationCheck
@onready var fullscreen_check: CheckBox = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/FullscreenCheck
@onready var settings_right_col: Control = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol
@onready var bind_rook_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/RookBindRow/BindRookButton
@onready var bind_bishop_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/BishopBindRow/BindBishopButton
@onready var bind_knight_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/KnightBindRow/BindKnightButton
@onready var bind_restart_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/RestartBindRow/BindRestartButton
@onready var rebind_hint_label: Label = $SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/RebindHintLabel
@onready var settings_reset_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/BottomRow/ResetSettingsButton
@onready var settings_back_button: Button = $SettingsOverlay/Center/Panel/Margin/VBox/BottomRow/BackSettingsButton

@onready var restart_confirm_overlay: Control = $RestartConfirmOverlay
@onready var restart_confirm_yes_btn: Button = $RestartConfirmOverlay/Center/Panel/Margin/VBox/BtnRow/RestartConfirmYesBtn
@onready var restart_confirm_no_btn: Button = $RestartConfirmOverlay/Center/Panel/Margin/VBox/BtnRow/RestartConfirmNoBtn

@onready var achievements_overlay: Control = $AchievementsOverlay
@onready var achievements_title_label: Label = $AchievementsOverlay/Center/Panel/Margin/VBox/AchievementsTitle
@onready var ach_tab_pieces_btn: Button = $AchievementsOverlay/Center/Panel/Margin/VBox/TabRow/TabPiecesBtn
@onready var ach_tab_boards_btn: Button = $AchievementsOverlay/Center/Panel/Margin/VBox/TabRow/TabBoardsBtn
@onready var ach_list_box: VBoxContainer = $AchievementsOverlay/Center/Panel/Margin/VBox/Columns/AchCol/AchListBox
@onready var skins_header_label: Label = $AchievementsOverlay/Center/Panel/Margin/VBox/Columns/SkinsCol/SkinsHeader
@onready var skins_list_box: VBoxContainer = $AchievementsOverlay/Center/Panel/Margin/VBox/Columns/SkinsCol/SkinsListBox
@onready var skin_fx_label: Label = $AchievementsOverlay/Center/Panel/Margin/VBox/SkinFxLabel
@onready var achievements_back_button: Button = $AchievementsOverlay/Center/Panel/Margin/VBox/AchievementsBackButton

var _settings: SettingsManager = SettingsManager.new()
var _sfx: SfxPlayer
var _duel: DuelClient
var _is_mobile: bool = false
var _app_state: AppState = AppState.MAIN_MENU
var _settings_open: bool = false
var _how_to_open: bool = false
var _how_to_page: int = 0
var _guide_textures: Array[Texture2D] = []
var _records_open: bool = false
var _achievements_open: bool = false
var _achievements_tab: int = 0 # 0 = Облики фигур, 1 = Темы доски
var _duel_lobby_open: bool = false
var _restart_confirm_open: bool = false
var _rebinding_action: String = ""

var _is_blitz: bool = false
var _is_runner: bool = false
var _is_daily: bool = false
var _is_duel: bool = false
var _is_pvp_arena: bool = false
var _is_pvp_bot: bool = false
var _pvp: PvPArenaModel = null
var _pvp_guest_state: Dictionary = {}
var _pvp_sync_accum: float = 0.0
var _selected_duel_mode: String = DuelClient.MODE_CLASSIC
var _selected_duel_curses: bool = true
var _active_duel_mode: String = DuelClient.MODE_CLASSIC
var _active_duel_curses: bool = true
var _duel_is_host: bool = false
var _duel_room_code: String = ""
var _discovered_host_ip: String = ""
var _discovered_host_mode: String = DuelClient.MODE_CLASSIC
var _duel_sync_accum: float = 0.0
var _opponent_score: int = 0
var _opponent_combo: int = 1
var _self_alive: bool = true
var _opponent_alive: bool = true
var _self_death_reason: String = ""
var _opponent_death_reason: String = ""
var _duel_rematch_sent: bool = false
var _duel_opponent_connected: bool = false
var _fire_curse_timer: float = 0.0
var _duel_shared_rune_id: int = 0
var _duel_shared_rune_active: bool = false
var _duel_rune_spawn_timer: float = 9.0
var _duel_enemy_owner: String = ""
var _duel_enemy_spawn_timer: float = 7.5
var _duel_curse_flip: bool = false
var _next_king_score: int = KING_SCORE_STEP

var _arena_stage: int = 0
var _board_size: int = ChessRules.DEFAULT_BOARD_SIZE
var _player_cell: Vector2i = START_CELL_CLASSIC
var _current_piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
var _valid_moves: Array[Vector2i] = []
var _wall_cells: Array[Vector2i] = []
var _pit_cells: Array[Vector2i] = []
var _runner_next_walls: Array[Vector2i] = []
var _runner_next_pits: Array[Vector2i] = []
var _runner_rows_traveled: int = 0
var _runner_world_scroll: int = 0
var _runner_highest_world_y: int = 0
var _runner_scroll_accum: float = 0.0
var _runner_next_rune_row: int = 14
var _runner_next_enemy_row: int = RunnerDirector.ENEMIES_UNLOCK_ROW
var _coins: Array[CoinData] = []
var _warning_cells: Array[Vector2i] = []
var _echo_cells: Array[Vector2i] = []
var _phantom: PhantomEnemy
var _phantom_respawn_timer: float = 4.0
var _king_wave_steps: Array[Vector2i] = []
var _king_wave_idx: int = -1
var _king_wave_timer: float = 0.0
var _score: int = 0
var _is_new_record: bool = false
var _moves_count: int = 0
var _moves_since_last_coin: int = 0
var _moves_left_for_coin: int = MAX_MOVES_WITHOUT_COIN
var _combo: int = 0
var _max_combo: int = 0
var _coins_collected: int = 0
var _run_artifacts_collected: int = 0
var _run_queens_killed: int = 0
var _run_kings_killed: int = 0

var _artifact: ArtifactData
var _next_artifact_coin: int = FIRST_ARTIFACT_COIN
var _has_shield: bool = false
var _shield_timer: float = 0.0
var _slow_timer: float = 0.0
var _teleport_slow_timer: float = 0.0
var _teleport_targeting: bool = false
var _queen_timer: float = 0.0
var _hitstop_timer: float = 0.0
var _saved_piece_before_queen: ChessRules.PieceType = ChessRules.PieceType.ROOK
var _stage_offset: Vector2 = Vector2.ZERO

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

	_duel = DuelClient.new()
	add_child(_duel)

	_style_form_buttons()
	_load_guide_pages()
	_connect_signals()

	_is_mobile = SettingsManager.is_mobile_device()
	if OS.has_feature("web") or _is_mobile:
		menu_quit_button.visible = false
	if _is_mobile:
		fullscreen_check.visible = false
		settings_right_col.visible = false
	else:
		vibration_check.visible = false

	_apply_equipped_skin()
	_apply_equipped_board_theme()
	_apply_localization()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_on_viewport_size_changed()
	_prepare_board_for_new_run(false)
	_enter_main_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_android_back()


func _handle_android_back() -> void:
	if _restart_confirm_open:
		_close_restart_confirm()
	elif _settings_open:
		_close_settings()
	elif _achievements_open:
		_close_achievements()
	elif _records_open:
		_close_records()
	elif _how_to_open:
		_close_how_to()
	elif _duel_lobby_open:
		_close_duel_lobby()
	elif _app_state == AppState.PLAYING:
		if _is_duel:
			_enter_main_menu()
		else:
			_toggle_pause()
	elif _app_state == AppState.DUEL_SPECTATING:
		_enter_main_menu()
	elif _app_state == AppState.PAUSED:
		_resume_game()
	elif _app_state == AppState.GAME_OVER:
		_enter_main_menu()
	else:
		get_tree().quit()


func _vibrate(duration_ms: int) -> void:
	if _is_mobile and _settings.vibration:
		Input.vibrate_handheld(duration_ms)


func _connect_signals() -> void:
	board_view.cell_clicked.connect(_on_board_cell_clicked)
	rook_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.ROOK))
	bishop_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.BISHOP))
	knight_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.KNIGHT))
	restart_button.pressed.connect(_open_restart_confirm)
	pause_hud_button.pressed.connect(_toggle_pause)

	duel_rook_btn.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.ROOK))
	duel_bishop_btn.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.BISHOP))
	duel_knight_btn.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.KNIGHT))
	duel_leave_btn.pressed.connect(_enter_main_menu)

	play_again_button.pressed.connect(func() -> void: _start_new_run(_is_blitz, _is_runner, _is_daily))
	game_over_menu_button.pressed.connect(_enter_main_menu)
	duel_rematch_button.pressed.connect(_on_duel_rematch_pressed)
	duel_menu_button.pressed.connect(_enter_main_menu)

	menu_play_button.pressed.connect(func() -> void: _start_new_run(false, false, false))
	menu_blitz_button.pressed.connect(func() -> void: _start_new_run(true, false, false))
	menu_runner_button.pressed.connect(func() -> void: _start_new_run(false, true, false))
	menu_daily_button.pressed.connect(func() -> void: _start_new_run(false, false, true))
	menu_lang_button.pressed.connect(_on_language_toggled)
	menu_duel_button.pressed.connect(_open_duel_lobby)
	menu_records_button.pressed.connect(_open_records)
	menu_achievements_button.pressed.connect(_open_achievements)
	menu_how_to_button.pressed.connect(_open_how_to)
	menu_settings_button.pressed.connect(_open_settings)
	menu_quit_button.pressed.connect(func() -> void: get_tree().quit())
	leaderboard_back_button.pressed.connect(_close_records)
	ach_tab_pieces_btn.pressed.connect(func() -> void: _switch_achievements_tab(0))
	ach_tab_boards_btn.pressed.connect(func() -> void: _switch_achievements_tab(1))
	achievements_back_button.pressed.connect(_close_achievements)
	how_to_prev_btn.pressed.connect(func() -> void: _step_how_to_page(-1))
	how_to_next_btn.pressed.connect(func() -> void: _step_how_to_page(1))
	how_to_back_button.pressed.connect(_close_how_to)

	duel_mode_classic_btn.pressed.connect(func() -> void: _select_duel_mode(DuelClient.MODE_CLASSIC))
	duel_mode_blitz_btn.pressed.connect(func() -> void: _select_duel_mode(DuelClient.MODE_BLITZ))
	duel_mode_runner_btn.pressed.connect(func() -> void: _select_duel_mode(DuelClient.MODE_RUNNER))
	duel_mode_pvp_btn.pressed.connect(func() -> void: _select_duel_mode(DuelClient.MODE_PVP_ARENA))
	pvp_bot_btn.pressed.connect(_start_pvp_bot_match)
	duel_curses_toggle_btn.pressed.connect(_toggle_duel_curses)
	create_room_btn.pressed.connect(_on_create_room_pressed)
	found_host_btn.pressed.connect(_on_found_host_pressed)
	join_room_btn.pressed.connect(_on_join_room_pressed)
	duel_lobby_back_btn.pressed.connect(_close_duel_lobby)

	_duel.host_started.connect(_on_duel_host_started)
	_duel.lan_host_found.connect(_on_lan_host_found)
	_duel.duel_started.connect(_on_duel_started)
	_duel.opponent_state_received.connect(_on_opponent_state_received)
	_duel.opponent_died.connect(_on_opponent_died)
	_duel.opponent_rematch_ready.connect(_on_opponent_rematch_ready)
	_duel.opponent_left.connect(_on_opponent_left)
	_duel.duel_event_received.connect(_on_duel_event_received)
	_duel.error_occurred.connect(_on_duel_error)

	pause_resume_button.pressed.connect(_resume_game)
	pause_restart_button.pressed.connect(_open_restart_confirm)
	pause_settings_button.pressed.connect(_open_settings)
	pause_menu_button.pressed.connect(_enter_main_menu)

	restart_confirm_yes_btn.pressed.connect(_confirm_restart_run)
	restart_confirm_no_btn.pressed.connect(_close_restart_confirm)

	lang_toggle_button.pressed.connect(_on_language_toggled)
	volume_slider.value_changed.connect(_on_volume_changed)
	music_slider.value_changed.connect(_on_music_changed)
	mute_check.toggled.connect(_on_mute_toggled)
	shake_check.toggled.connect(_on_shake_toggled)
	vibration_check.toggled.connect(_on_vibration_toggled)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)

	bind_rook_button.pressed.connect(func() -> void: _begin_rebind("rook"))
	bind_bishop_button.pressed.connect(func() -> void: _begin_rebind("bishop"))
	bind_knight_button.pressed.connect(func() -> void: _begin_rebind("knight"))
	bind_restart_button.pressed.connect(func() -> void: _begin_rebind("restart"))
	settings_reset_button.pressed.connect(_on_reset_settings_pressed)
	settings_back_button.pressed.connect(_close_settings)


func _is_modal_open() -> bool:
	return _settings_open or _how_to_open or _records_open or _achievements_open or _duel_lobby_open or _restart_confirm_open


func _on_viewport_size_changed() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	_stage_offset = Vector2(
		floorf((vp.x - BASE_VIEWPORT_SIZE.x) * 0.5),
		floorf((vp.y - BASE_VIEWPORT_SIZE.y) * 0.5)
	)
	for overlay: Control in [
		main_menu_overlay,
		pause_overlay,
		game_over_overlay,
		leaderboard_overlay,
		achievements_overlay,
		how_to_overlay,
		settings_overlay,
		duel_lobby_overlay,
		duel_result_overlay,
		restart_confirm_overlay,
	]:
		overlay.position = Vector2.ZERO
		overlay.size = vp

	if _is_duel and not _is_pvp_arena:
		_apply_duel_layout()
	else:
		_apply_singleplayer_layout()


func _apply_singleplayer_layout() -> void:
	board_view.set_layout(_stage_offset + Vector2(20.0, 20.0), 1.0, true)
	hud.position = _stage_offset + Vector2(356.0, 20.0)
	opponent_board_view.visible = false
	hud.visible = (_app_state != AppState.MAIN_MENU)
	pause_hud_button.visible = not (_is_pvp_arena and _is_duel)
	duel_hud.visible = false
	duel_spectate_overlay.visible = false


func _apply_duel_layout() -> void:
	board_view.set_layout(_stage_offset + Vector2(20.0, 20.0), 1.0, true)
	opponent_board_view.visible = true
	opponent_board_view.set_layout(_stage_offset + Vector2(476.0, 18.0), 0.46, false)
	duel_hud.position = _stage_offset
	hud.visible = false
	duel_hud.visible = true
	duel_spectate_overlay.visible = false


func _process(delta: float) -> void:
	if _app_state != AppState.PLAYING or _is_modal_open():
		return

	if _is_pvp_arena:
		_process_pvp_arena(delta)
		return

	if _hitstop_timer > 0.0:
		# Короткий хитстоп-удар (0.055с) при срубании врага — даёт сочный вес удара!
		_hitstop_timer = maxf(_hitstop_timer - delta, 0.0)
		return

	if _teleport_targeting:
		# Время полностью остановлено, пока игрок выбирает точку телепортации!
		if _is_duel:
			_duel_sync_accum += delta
			if _duel_sync_accum >= DUEL_SYNC_INTERVAL:
				_duel_sync_accum = 0.0
				_send_duel_snapshot()
		return

	var buff_hud_dirty: bool = false

	if _shield_timer > 0.0:
		_shield_timer = maxf(_shield_timer - delta, 0.0)
		buff_hud_dirty = true
		if _shield_timer <= 0.0:
			_has_shield = false
			board_view.spawn_score_popup(_player_cell, Loc.tr_pair("ЩИТ ИСТЁК", "SHIELD EXPIRED"), Color(0.55, 0.80, 0.92, 1.0))
		board_view.set_artifact_and_buffs(_artifact, _has_shield, (_slow_timer > 0.0) or (_teleport_slow_timer > 0.0), false, _shield_timer)

	if _slow_timer > 0.0:
		_slow_timer = maxf(_slow_timer - delta, 0.0)
		buff_hud_dirty = true
		if _slow_timer <= 0.0 and _teleport_slow_timer <= 0.0:
			board_view.set_artifact_and_buffs(_artifact, _has_shield, false, false, _shield_timer)

	if _teleport_slow_timer > 0.0:
		_teleport_slow_timer = maxf(_teleport_slow_timer - delta, 0.0)
		buff_hud_dirty = true
		if _teleport_slow_timer <= 0.0 and _slow_timer <= 0.0:
			board_view.set_artifact_and_buffs(_artifact, _has_shield, false, false, _shield_timer)

	if _fire_curse_timer > 0.0:
		_fire_curse_timer = maxf(_fire_curse_timer - delta, 0.0)
		buff_hud_dirty = true
		if _fire_curse_timer <= 0.0:
			board_view.set_fire_curse_active(false)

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
			form_label.text = Loc.tr_pair("Ферзь: %.1fс", "Queen: %.1fs") % _queen_timer
		if _is_duel:
			_update_duel_top_bar()

	var hazard_delta: float = delta * _get_hazard_time_scale()

	match _hazard_phase:
		HazardPhase.WAITING_FIRST_MOVE:
			pass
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
				if _is_duel:
					duel_danger_bar.value = progress
				_update_timer_label()
		HazardPhase.WAVE_TELEGRAPH:
			_hazard_timer -= hazard_delta
			if _hazard_timer <= 0.0:
				_hazard_phase = HazardPhase.WAVE_ROLLING
				_advance_rolling_wave()
			else:
				var wave_prog: float = _get_warning_progress()
				danger_bar.value = wave_prog
				if _is_duel:
					duel_danger_bar.value = wave_prog
				_update_timer_label()
		HazardPhase.WAVE_ROLLING:
			_hazard_timer -= hazard_delta
			if _hazard_timer <= 0.0:
				_advance_rolling_wave()

	# Ударная волна приземления Чёрного Короля (идёт по соседним клеткам независимо от основной волны)
	if _app_state == AppState.PLAYING and not _king_wave_steps.is_empty():
		_king_wave_timer -= hazard_delta
		if _king_wave_timer <= 0.0:
			_advance_king_landing_wave()

	# Призрачная вражеская фигура (максимум 1 на доске; в Дуэли управляется пинг-понгом Хоста)
	if _app_state == AppState.PLAYING and _hazard_phase != HazardPhase.WAITING_FIRST_MOVE:
		if _phantom != null:
			if _phantom.enemy_type == PhantomEnemy.EnemyType.KING and _phantom.king_phase == PhantomEnemy.KingPhase.NORMAL:
				_phantom.king_special_cooldown = maxf(_phantom.king_special_cooldown - hazard_delta, 0.0)
			_phantom.attack_timer -= hazard_delta
			if _phantom.attack_timer <= 0.0:
				_resolve_phantom_turn()
			else:
				_sync_phantom_visuals()
		elif not _is_duel and not _is_runner and (_is_blitz or _score >= PHANTOM_UNLOCK_SCORE):
			_phantom_respawn_timer -= hazard_delta
			if _phantom_respawn_timer <= 0.0:
				_try_spawn_phantom()

	# В Дуэли Хост координирует общую Руну (одну на двоих) и случайного Врага (пинг-понг)
	if _is_duel and _duel_is_host and _app_state == AppState.PLAYING and _hazard_phase != HazardPhase.WAITING_FIRST_MOVE:
		if not _duel_shared_rune_active and _artifact == null:
			_duel_rune_spawn_timer -= delta
			if _duel_rune_spawn_timer <= 0.0:
				_host_spawn_shared_duel_rune()
				_duel_rune_spawn_timer = 11.5
		if _duel_enemy_owner.is_empty():
			_duel_enemy_spawn_timer -= delta
			if _duel_enemy_spawn_timer <= 0.0:
				_host_assign_duel_enemy()
				_duel_enemy_spawn_timer = 6.5 if _is_blitz else 8.5

	# Плавное непрерывное движение бесконечной дороги в режиме «Забег» (1.0x → 1.5x,
	# с мягким ускорением камеры 2.6x если игрок рванул в верхние ряды y <= 2 — никаких резких рывков!)
	if _is_runner and _app_state == AppState.PLAYING and _hazard_phase != HazardPhase.WAITING_FIRST_MOVE:
		var row_interval: float = RunnerDirector.get_row_interval(_runner_rows_traveled)
		var catchup_mult: float = 2.6 if _player_cell.y <= 2 else 1.0
		_runner_scroll_accum += hazard_delta * catchup_mult
		while _runner_scroll_accum >= row_interval and _app_state == AppState.PLAYING:
			_runner_scroll_accum -= row_interval
			_advance_runner_row()
			row_interval = RunnerDirector.get_row_interval(_runner_rows_traveled)
		if _app_state == AppState.PLAYING:
			var cliff_prog: float = clampf(_runner_scroll_accum / maxf(row_interval, 0.05), 0.0, 1.0)
			board_view.set_runner_state(true, _pit_cells, cliff_prog, _runner_world_scroll, _runner_next_walls, _runner_next_pits)
			if _hazard_phase == HazardPhase.COOLDOWN:
				danger_bar.value = cliff_prog
				if _is_duel:
					duel_danger_bar.value = cliff_prog

	if _is_duel:
		_duel_sync_accum += delta
		if _duel_sync_accum >= DUEL_SYNC_INTERVAL:
			_duel_sync_accum = 0.0
			_send_duel_snapshot()


func _get_hazard_time_scale() -> float:
	var max_red: float = 0.0
	if _slow_timer > 0.0:
		var ratio: float = clampf(_slow_timer / SLOW_DURATION_SECONDS, 0.0, 1.0)
		max_red = maxf(max_red, SLOW_MAX_REDUCTION * ratio)
	if _teleport_slow_timer > 0.0:
		var tp_ratio: float = clampf(_teleport_slow_timer / TELEPORT_SLOW_DURATION, 0.0, 1.0)
		max_red = maxf(max_red, TELEPORT_SLOW_MAX_REDUCTION * tp_ratio)
	var scale_val: float = 1.0 - max_red
	if _fire_curse_timer > 0.0:
		scale_val *= FIRE_CURSE_SPEED_MULT
	return scale_val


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

	if key_event.keycode == KEY_ESCAPE or (key_event.keycode == KEY_P and not _is_modal_open() and not _is_duel and (_app_state == AppState.PLAYING or _app_state == AppState.PAUSED)):
		get_viewport().set_input_as_handled()
		if _restart_confirm_open:
			_close_restart_confirm()
		elif _settings_open:
			_close_settings()
		elif _achievements_open:
			_close_achievements()
		elif _how_to_open:
			_close_how_to()
		elif _records_open:
			_close_records()
		elif _duel_lobby_open:
			_close_duel_lobby()
		elif _is_duel and (_app_state == AppState.PLAYING or _app_state == AppState.DUEL_SPECTATING or _app_state == AppState.GAME_OVER):
			_enter_main_menu()
		elif _app_state == AppState.PLAYING or _app_state == AppState.PAUSED:
			_toggle_pause()
		return

	if _is_modal_open():
		if _how_to_open:
			if key_event.keycode == KEY_LEFT or key_event.keycode == KEY_A:
				get_viewport().set_input_as_handled()
				_step_how_to_page(-1)
			elif key_event.keycode == KEY_RIGHT or key_event.keycode == KEY_D:
				get_viewport().set_input_as_handled()
				_step_how_to_page(1)
		return

	if _app_state == AppState.GAME_OVER:
		if _is_pvp_arena and _is_pvp_bot and (key_event.keycode == _settings.key_restart or key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER):
			get_viewport().set_input_as_handled()
			_start_pvp_bot_match()
			return
		if not _is_duel and not _is_pvp_arena and (key_event.keycode == _settings.key_restart or key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER):
			get_viewport().set_input_as_handled()
			_start_new_run(_is_blitz, _is_runner, _is_daily)
		return

	if _app_state != AppState.PLAYING:
		return

	if key_event.keycode == _settings.key_rook:
		_switch_piece(ChessRules.PieceType.ROOK)
	elif key_event.keycode == _settings.key_bishop:
		_switch_piece(ChessRules.PieceType.BISHOP)
	elif key_event.keycode == _settings.key_knight:
		_switch_piece(ChessRules.PieceType.KNIGHT)
	elif not _is_duel and key_event.keycode == _settings.key_restart:
		_open_restart_confirm()


func _style_form_buttons() -> void:
	_style_form_button(rook_button, ChessRules.PieceType.ROOK)
	_style_form_button(bishop_button, ChessRules.PieceType.BISHOP)
	_style_form_button(knight_button, ChessRules.PieceType.KNIGHT)
	_style_form_button(duel_rook_btn, ChessRules.PieceType.ROOK)
	_style_form_button(duel_bishop_btn, ChessRules.PieceType.BISHOP)
	_style_form_button(duel_knight_btn, ChessRules.PieceType.KNIGHT)


func _style_form_button(btn: Button, piece: ChessRules.PieceType) -> void:
	var col: Color = ChessRules.get_piece_color(piece)
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", col.lightened(0.2))
	btn.add_theme_color_override("font_disabled_color", col.lightened(0.35))


func _enter_main_menu() -> void:
	_duel.disconnect_from_server()
	_is_duel = false
	_is_pvp_arena = false
	_is_pvp_bot = false
	_pvp = null
	_pvp_guest_state.clear()
	_is_runner = false
	_is_daily = false
	_pit_cells.clear()
	board_view.set_runner_state(false, [], 0.0)
	board_view.set_pvp_rival(false, Vector2i(-1, -1), ChessRules.PieceType.ROOK)
	board_view.set_pvp_top_status("")
	opponent_board_view.set_runner_state(false, [], 0.0)
	_duel_opponent_connected = false
	_app_state = AppState.MAIN_MENU
	_settings_open = false
	_how_to_open = false
	_records_open = false
	_achievements_open = false
	_duel_lobby_open = false
	_restart_confirm_open = false
	_rebinding_action = ""
	_fire_curse_timer = 0.0
	board_view.set_fire_curse_active(false)
	_apply_singleplayer_layout()
	_sfx.set_low_moves_heartbeat(false)
	_sfx.set_music_mode("menu")
	dungeon_backdrop.set_depth_level(0.1)
	_update_overlays()
	_update_main_menu_ui()
	_refresh_state(false)


func _start_new_run(blitz: bool, runner: bool = false, daily: bool = false) -> void:
	_duel.disconnect_from_server()
	_is_duel = false
	_is_pvp_arena = false
	_is_pvp_bot = false
	_pvp = null
	_pvp_guest_state.clear()
	board_view.set_pvp_rival(false, Vector2i(-1, -1), ChessRules.PieceType.ROOK)
	board_view.set_pvp_top_status("")
	_is_daily = daily and (not blitz) and (not runner)
	_duel_opponent_connected = false
	_sfx.play_ui_click()
	_settings_open = false
	_how_to_open = false
	_records_open = false
	_achievements_open = false
	_duel_lobby_open = false
	_restart_confirm_open = false
	_rebinding_action = ""
	_app_state = AppState.PLAYING
	_apply_singleplayer_layout()
	var run_seed: int = SettingsManager.get_today_seed() if _is_daily else -1
	_prepare_board_for_new_run(blitz, run_seed, runner)
	_sfx.set_battle_intensity(1.04 if _is_blitz else 1.0)
	_sfx.set_music_mode("fast" if (_is_blitz or _is_runner) else "classic")
	_update_atmosphere()
	_update_overlays()
	_refresh_state(false)


func _prepare_board_for_new_run(blitz: bool, fixed_seed: int = -1, runner: bool = false) -> void:
	if fixed_seed > 0:
		_rng.seed = fixed_seed
	else:
		_rng.randomize()

	_is_runner = runner
	_is_blitz = blitz and (not _is_runner)
	_arena_stage = 2 if _is_runner else (1 if _is_blitz else 0)
	_board_size = RunnerDirector.RUNNER_BOARD_SIZE if _is_runner else ArenaPatterns.get_board_size(_arena_stage)
	_player_cell = Vector2i(4, _board_size - 3) if _is_runner else (START_CELL_BLITZ if _is_blitz else START_CELL_CLASSIC)
	_current_piece = ChessRules.PieceType.ROOK
	_score = 0
	_is_new_record = false
	_moves_count = 0
	_moves_since_last_coin = 0
	_moves_left_for_coin = _get_max_moves_without_coin()
	_combo = 0
	_max_combo = 0
	_coins_collected = 0
	_run_artifacts_collected = 0
	_run_queens_killed = 0
	_run_kings_killed = 0
	_pit_cells.clear()
	_runner_next_walls.clear()
	_runner_next_pits.clear()
	_runner_rows_traveled = 0
	_runner_world_scroll = 0
	_runner_highest_world_y = _board_size - 1 - _player_cell.y
	_runner_scroll_accum = 0.0
	_runner_next_rune_row = 14
	_runner_next_enemy_row = RunnerDirector.ENEMIES_UNLOCK_ROW

	_artifact = null
	_next_artifact_coin = FIRST_ARTIFACT_COIN
	_has_shield = false
	_shield_timer = 0.0
	_slow_timer = 0.0
	_teleport_slow_timer = 0.0
	_fire_curse_timer = 0.0
	_teleport_targeting = false
	_hitstop_timer = 0.0
	_queen_timer = 0.0
	_saved_piece_before_queen = ChessRules.PieceType.ROOK
	_next_king_score = KING_SCORE_STEP
	board_view.set_fire_curse_active(false)

	_hazard_phase = HazardPhase.WAITING_FIRST_MOVE
	_hazard_timer = 0.0
	_current_warning_duration = RunnerDirector.get_warning_duration(0) if _is_runner else HazardDirector.get_warning_duration(0, _is_blitz)
	_active_wave = null
	_wave_step_index = -1
	_wave_burning_cells.clear()
	_coins.clear()
	_warning_cells.clear()
	_echo_cells.clear()
	_phantom = null
	_phantom_respawn_timer = 3.5 if _is_blitz else 4.5
	_clear_king_landing_wave()

	board_view.clear_strike()
	board_view.clear_wave_visuals()
	board_view.set_echo_preview([])
	board_view.set_phantom_visuals(false, Vector2i(-1, -1), PhantomEnemy.EnemyType.ROOK, [], 0.0)
	board_view.set_king_special_visuals(0, [], Vector2i(-1, -1), [])
	board_view.set_runner_state(_is_runner, _pit_cells, 0.0)
	board_view.clear_popups()
	board_view.clear_banner()

	if _is_runner:
		_wall_cells.clear()
		# Начальная дорога впереди игрока (ряды 0..4), оставляя старт чистым
		for ry: int in range(0, 5):
			var cnt: int = 1 if ry >= 3 else 2
			for _k: int in range(cnt):
				var wx: int = _rng.randi_range(0, _board_size - 1)
				if ry >= 3 and absi(wx - _player_cell.x) <= 1:
					continue
				var wc: Vector2i = Vector2i(wx, ry)
				if not _wall_cells.has(wc):
					_wall_cells.append(wc)
		_ensure_runner_coins(false, GUARANTEED_COIN_REACH_MOVES)
		_generate_runner_lookahead_row()
		board_view.set_runner_state(true, _pit_cells, 0.0, _runner_world_scroll, _runner_next_walls, _runner_next_pits)
		if _is_duel:
			board_view.show_arena_banner(
				Loc.tr_pair("ДУЭЛЬ: ЗАБЕГ!", "DUEL: RUNNER!"),
				Loc.tr_pair("Беги вверх и набери больше соперника!", "Climb up and outscore your rival!")
			)
		else:
			board_view.show_arena_banner(
				Loc.tr_pair("РЕЖИМ ЗАБЕГ!", "RUNNER MODE!"),
				Loc.tr_pair("Беги вверх! Дорога ускоряется до 1.5x!", "Climb up! Road speeds up to 1.5x!")
			)
	else:
		_wall_cells = ArenaPatterns.generate_walls(_arena_stage, _board_size, _player_cell, _rng)
		for _i: int in range(TARGET_COIN_COUNT):
			_spawn_coin()
		if _is_duel:
			var mode_title: String = DuelClient.get_mode_title(_active_duel_mode).to_upper()
			board_view.show_arena_banner(
				Loc.tr_pair("ДУЭЛЬ: %s!", "DUEL: %s!") % mode_title,
				Loc.tr_pair("Набери больше соперника!", "Outscore your opponent!")
			)
		elif _is_blitz:
			board_view.show_arena_banner(
				Loc.tr_pair("РЕЖИМ БЛИЦ!", "BLITZ MODE!"),
				Loc.tr_pair("Макс. скорость атак!", "Max attack speed!")
			)
		elif _is_daily:
			var d_lbl: String = SettingsManager.get_today_short_label()
			board_view.show_arena_banner(
				Loc.tr_pair("ЗАБЕГ ДНЯ %s!", "DAILY RUN %s!") % d_lbl,
				Loc.tr_pair("Единая доска для всех сегодня!", "Same seeded dungeon for everyone today!")
			)


# ==================== ЛОКАЛЬНАЯ ДУЭЛЬ ПО WI-FI / ТОЧКЕ ДОСТУПА ====================

func _select_duel_mode(mode: String) -> void:
	_sfx.play_ui_click()
	_selected_duel_mode = DuelClient.sanitize_mode(mode)
	_sync_duel_mode_buttons()
	_duel.set_host_mode(_selected_duel_mode)


func _toggle_duel_curses() -> void:
	_sfx.play_ui_click()
	_selected_duel_curses = duel_curses_toggle_btn.button_pressed
	_sync_duel_curses_button()
	_duel.set_host_curses(_selected_duel_curses)


func _sync_duel_curses_button() -> void:
	duel_curses_toggle_btn.set_pressed_no_signal(_selected_duel_curses)
	if _selected_duel_curses:
		duel_curses_toggle_btn.text = Loc.tr_pair("Проклятия (x4+): ВКЛ", "Curses (x4+): ON")
		duel_curses_toggle_btn.add_theme_color_override("font_color", Color(1.0, 0.48, 0.28, 1.0))
	else:
		duel_curses_toggle_btn.text = Loc.tr_pair("Проклятия (x4+): ВЫКЛ", "Curses (x4+): OFF")
		duel_curses_toggle_btn.add_theme_color_override("font_color", Color(0.68, 0.68, 0.78, 1.0))


func _sync_duel_mode_buttons() -> void:
	duel_mode_classic_btn.set_pressed_no_signal(_selected_duel_mode == DuelClient.MODE_CLASSIC)
	duel_mode_blitz_btn.set_pressed_no_signal(_selected_duel_mode == DuelClient.MODE_BLITZ)
	duel_mode_runner_btn.set_pressed_no_signal(_selected_duel_mode == DuelClient.MODE_RUNNER)
	duel_mode_pvp_btn.set_pressed_no_signal(_selected_duel_mode == DuelClient.MODE_PVP_ARENA)
	var is_pvp_sel: bool = (_selected_duel_mode == DuelClient.MODE_PVP_ARENA)
	duel_curses_toggle_btn.visible = not is_pvp_sel
	if is_pvp_sel:
		duel_rules_hint_label.text = Loc.tr_pair(
			"12×12 • 1 доска • до 2 побед • КД 0.3с • PvP-руны",
			"12×12 • Shared board • Best of 3 • 0.3s CD • PvP Runes"
		)
	else:
		duel_rules_hint_label.text = Loc.tr_pair(
			"Общие руны • Руна Огня • Пинг-понг врага",
			"Shared Runes • Fire Rune • Enemy Ping-Pong"
		)


func _open_duel_lobby() -> void:
	_sfx.play_ui_click()
	_duel.disconnect_from_server()
	_duel_lobby_open = true
	_discovered_host_ip = ""
	_discovered_host_mode = DuelClient.MODE_CLASSIC
	found_host_btn.visible = false
	_sync_duel_mode_buttons()
	_sync_duel_curses_button()
	var ip_disp: String = DuelClient.get_lobby_ip_display()
	room_code_display.text = ip_disp
	room_code_display.add_theme_font_size_override("font_size", 11 if ip_disp.contains("\n") else 14)
	join_code_edit.text = _settings.duel_last_ip

	if OS.has_feature("web"):
		create_room_btn.disabled = true
		join_room_btn.disabled = true
		duel_lobby_status.text = Loc.tr_pair(
			"В браузере жми «ПвП Арена 12×12 против ИИ-бота» выше!\nЛокальный Wi-Fi 1v1 доступен в Windows и Android версиях на itch.io.",
			"In your browser, play «PvP Arena 12×12 vs AI Bot» above!\nLocal Wi-Fi 1v1 is available in the Windows & Android downloads on itch.io."
		)
	else:
		create_room_btn.disabled = false
		join_room_btn.disabled = false
		duel_lobby_status.text = Loc.tr_pair(
			"Выбери режим и создай игру, либо подключись к другу по Wi-Fi.",
			"Pick a mode and host a match, or join a friend on Wi-Fi."
		)
		_duel.start_lan_discovery()

	_update_overlays()


func _close_duel_lobby() -> void:
	_sfx.play_ui_click()
	_duel.stop_lan_discovery()
	_duel.disconnect_from_server()
	_duel_lobby_open = false
	_update_overlays()


func _on_create_room_pressed() -> void:
	_sfx.play_ui_click()
	found_host_btn.visible = false
	room_code_display.text = "IP: ..."
	duel_lobby_status.text = Loc.tr_pair("Открываю комнату (%s)...", "Opening room (%s)...") % DuelClient.get_mode_title(_selected_duel_mode)
	_duel.host_lan_game(_selected_duel_mode, _selected_duel_curses)


func _on_found_host_pressed() -> void:
	if _discovered_host_ip.is_empty():
		return
	join_code_edit.text = _discovered_host_ip
	_on_join_room_pressed()


func _on_join_room_pressed() -> void:
	_sfx.play_ui_click()
	var ip_str: String = join_code_edit.text.strip_edges()
	if ip_str.is_empty():
		duel_lobby_status.text = Loc.tr_pair(
			"Введи IP-адрес с экрана хоста (или дождись автопоиска)!",
			"Enter the host IP (or wait for auto-discovery)!"
		)
		return
	_settings.duel_last_ip = ip_str
	_settings.save_all()
	duel_lobby_status.text = Loc.tr_pair("Подключение к %s...", "Connecting to %s...") % ip_str
	_duel.join_lan_game(ip_str)


func _on_duel_host_started(local_ip: String, _port: int) -> void:
	_sfx.play_powerup()
	var ip_disp: String = DuelClient.get_lobby_ip_display()
	var ts_ip: String = DuelClient.get_vpn_ip()
	room_code_display.text = ip_disp
	room_code_display.add_theme_font_size_override("font_size", 11 if ip_disp.contains("\n") else 14)
	var share_hint: String = ("%s / VPN: %s" % [local_ip, ts_ip]) if (not ts_ip.is_empty() and ts_ip != local_ip) else local_ip
	duel_lobby_status.text = Loc.tr_pair(
		"Ждём друга (%s)! %s",
		"Waiting for rival (%s)! %s"
	) % [
		DuelClient.get_mode_title(_selected_duel_mode),
		share_hint,
	]


func _on_lan_host_found(host_ip: String, _port: int, mode: String, curses: bool) -> void:
	if not _duel_lobby_open:
		return
	var is_new: bool = (_discovered_host_ip != host_ip) or (_discovered_host_mode != mode)
	_discovered_host_ip = host_ip
	_discovered_host_mode = mode
	var mode_title: String = DuelClient.get_mode_title(mode)
	var c_tag: String = Loc.tr_pair("Прокл.ВКЛ", "Curses:ON") if curses else Loc.tr_pair("Без прокл.", "No Curses")
	found_host_btn.text = Loc.tr_pair("Найдена игра [%s • %s]: %s — ВОЙТИ!", "Found [%s • %s]: %s — JOIN!") % [mode_title, c_tag, host_ip]
	found_host_btn.visible = true
	if join_code_edit.text.strip_edges().is_empty():
		join_code_edit.text = host_ip
	if is_new:
		_sfx.play_powerup()
		duel_lobby_status.text = Loc.tr_pair(
			"Найдена комната [%s] в Wi-Fi (%s)! Нажми зелёную кнопку выше.",
			"Found [%s] room on Wi-Fi (%s)! Tap the green button above."
		) % [mode_title, host_ip]


func _on_duel_error(message: String) -> void:
	duel_lobby_status.text = Loc.tr_pair("Ошибка: %s", "Error: %s") % message
	if _duel_lobby_open and not OS.has_feature("web"):
		_duel.start_lan_discovery()


func _on_duel_started(match_seed: int, is_host: bool, code: String, mode: String, curses: bool) -> void:
	_sfx.play_expand()
	_is_duel = true
	_duel_is_host = is_host
	_active_duel_mode = DuelClient.sanitize_mode(mode)
	_active_duel_curses = curses
	_duel_room_code = code
	_duel_lobby_open = false
	_duel_opponent_connected = true
	_duel_rematch_sent = false
	_duel_sync_accum = 0.0
	_opponent_score = 0
	_opponent_combo = 1
	_self_alive = true
	_opponent_alive = true
	_self_death_reason = ""
	_opponent_death_reason = ""
	_fire_curse_timer = 0.0
	_duel_shared_rune_id = 0
	_duel_shared_rune_active = false
	_duel_rune_spawn_timer = 7.5
	_duel_enemy_owner = ""
	_duel_enemy_spawn_timer = 5.5 if _active_duel_mode == DuelClient.MODE_BLITZ else 8.0
	_duel_curse_flip = false
	_app_state = AppState.PLAYING

	var start_blitz: bool = (_active_duel_mode == DuelClient.MODE_BLITZ)
	var start_runner: bool = (_active_duel_mode == DuelClient.MODE_RUNNER)

	if _active_duel_mode == DuelClient.MODE_PVP_ARENA:
		_start_pvp_arena_session(match_seed, false, is_host)
		return

	_is_pvp_arena = false
	_is_pvp_bot = false
	_pvp = null
	_pvp_guest_state.clear()
	board_view.set_pvp_rival(false, Vector2i(-1, -1), ChessRules.PieceType.ROOK)
	board_view.set_pvp_top_status("")
	_apply_duel_layout()
	_prepare_board_for_new_run(start_blitz, match_seed, start_runner)
	_sfx.set_battle_intensity(1.04 if start_blitz else 1.0)
	_sfx.set_music_mode("fast" if (start_blitz or start_runner) else "classic")
	_update_atmosphere()

	# Сбрасываем визуал доски соперника в синхронный старт
	opponent_board_view.clear_strike()
	opponent_board_view.clear_wave_visuals()
	opponent_board_view.set_echo_preview([])
	opponent_board_view.set_phantom_visuals(false, Vector2i(-1, -1), PhantomEnemy.EnemyType.ROOK, [], 0.0)
	opponent_board_view.set_runner_state(start_runner, _pit_cells, 0.0, _runner_world_scroll, _runner_next_walls, _runner_next_pits)
	opponent_board_view.clear_popups()
	opponent_board_view.clear_banner()
	opponent_board_view.set_artifact_and_buffs(null, false, false)
	opponent_board_view.set_board_state(
		_board_size,
		_player_cell,
		_current_piece,
		[],
		_wall_cells,
		_coins,
		[],
		0.0,
		false,
		false
	)

	_update_overlays()
	_refresh_state(false)
	_send_duel_snapshot()


func _on_duel_event_received(event_type: String, payload: Dictionary) -> void:
	if not _is_duel:
		return

	if _is_pvp_arena:
		_handle_pvp_duel_event(event_type, payload)
		return

	match event_type:
		"shared_rune_spawn":
			var rid: int = int(payload.get("id", 0))
			var rtype: ArtifactData.ArtifactType = int(payload.get("type", 0)) as ArtifactData.ArtifactType
			var rttl: int = clampi(int(payload.get("ttl", 10)), 4, 16)
			if _app_state == AppState.PLAYING:
				_spawn_local_shared_rune(rid, rtype, rttl)
		"shared_rune_claim":
			var claimed_id: int = int(payload.get("id", -1))
			if _duel_is_host:
				_duel_shared_rune_active = false
				_duel_rune_spawn_timer = 11.0
			if _artifact != null and _artifact.shared_id == claimed_id:
				var gone_cell: Vector2i = _artifact.cell
				_artifact = null
				board_view.spawn_sparks(gone_cell, Color(0.65, 0.65, 0.72, 1.0), 10)
				board_view.spawn_score_popup(gone_cell, Loc.tr_pair("ВРАГ ЗАБРАЛ!", "RIVAL TOOK!"), Color(1.0, 0.56, 0.36, 1.0))
				_refresh_state(false)
		"fire_curse":
			if _app_state == AppState.PLAYING:
				var dur: float = float(payload.get("duration", FIRE_CURSE_DURATION))
				_fire_curse_timer = maxf(_fire_curse_timer, dur)
				board_view.set_fire_curse_active(true)
				_sfx.play_enemy_spawn()
				_vibrate(65)
				if _settings.screen_shake:
					board_view.trigger_shake(5.5, 0.22)
				board_view.spawn_sparks(_player_cell, Color(1.0, 0.34, 0.16, 1.0), 18)
				board_view.show_arena_banner(
					Loc.tr_pair("ПРОКЛЯТИЕ ОГНЯ!", "FIRE CURSE!"),
					Loc.tr_pair("Атаки быстрее в 1.2x на %.0fс!", "Hazards 1.2x faster for %.0fs!") % dur
				)
				_update_duel_top_bar()
		"curse_attack":
			if _app_state == AppState.PLAYING and _active_duel_curses:
				var kind: String = String(payload.get("kind", "wave"))
				_apply_incoming_duel_curse(kind)
		"enemy_spawn_assign":
			if _app_state == AppState.PLAYING:
				var etype: PhantomEnemy.EnemyType = _sanitize_duel_enemy_type(int(payload.get("enemy_type", 0)))
				_spawn_specific_phantom(etype, Loc.tr_pair("ВРАГ!", "ENEMY!"))
		"enemy_transfer":
			if _duel_is_host:
				_duel_enemy_owner = "host"
			if _app_state == AppState.PLAYING:
				var etype2: PhantomEnemy.EnemyType = _sanitize_duel_enemy_type(int(payload.get("enemy_type", 0)))
				_spawn_specific_phantom(etype2, Loc.tr_pair("ОТ СОПЕРНИКА!", "FROM RIVAL!"))
				board_view.show_arena_banner(
					Loc.tr_pair("ВРАГ ОТ СОПЕРНИКА!", "RIVAL SENT ENEMY!"),
					Loc.tr_pair("Сруби и отправь обратно!", "Capture to send it back!")
				)
		"enemy_cleared":
			if _duel_is_host:
				_duel_enemy_owner = ""
				_duel_enemy_spawn_timer = 6.5


func _sanitize_duel_enemy_type(raw_type: int) -> PhantomEnemy.EnemyType:
	var allowed: Array[PhantomEnemy.EnemyType] = PhantomEnemy.get_non_king_spawn_types()
	var t: PhantomEnemy.EnemyType = raw_type as PhantomEnemy.EnemyType
	if allowed.has(t):
		return t
	return allowed[_rng.randi_range(0, allowed.size() - 1)]


func _host_spawn_shared_duel_rune() -> void:
	var pool: Array[ArtifactData.ArtifactType] = []
	for t: ArtifactData.ArtifactType in ArtifactData.DUEL_TYPES:
		if t == ArtifactData.ArtifactType.SHIELD and _has_shield:
			continue
		pool.append(t)
	if pool.is_empty():
		pool.append(ArtifactData.ArtifactType.FIRE_CURSE)
	var chosen_type: ArtifactData.ArtifactType = pool[_rng.randi_range(0, pool.size() - 1)]
	_duel_shared_rune_id += 1
	_duel_shared_rune_active = true
	var ttl: int = 12 if _is_runner else 9
	_spawn_local_shared_rune(_duel_shared_rune_id, chosen_type, ttl)
	_duel.send_duel_event("shared_rune_spawn", {
		"id": _duel_shared_rune_id,
		"type": int(chosen_type),
		"ttl": ttl,
	})


func _spawn_local_shared_rune(shared_id: int, rtype: ArtifactData.ArtifactType, ttl: int) -> void:
	var blocked: Array[Vector2i] = _get_blocked_cells()
	var free_cells: Array[Vector2i] = []
	for y: int in range(_board_size):
		for x: int in range(_board_size):
			var c: Vector2i = Vector2i(x, y)
			if c == _player_cell or blocked.has(c) or _find_coin_index(c) != -1:
				continue
			if _phantom != null and _phantom.cell == c:
				continue
			free_cells.append(c)
	if free_cells.is_empty():
		return
	var cell: Vector2i = free_cells[_rng.randi_range(0, free_cells.size() - 1)]
	_artifact = ArtifactData.new(cell, rtype, ttl, shared_id)
	board_view.spawn_sparks(cell, ArtifactData.get_artifact_color(rtype), 12)
	board_view.spawn_score_popup(cell, ArtifactData.get_artifact_name(rtype), ArtifactData.get_artifact_color(rtype))
	_refresh_state(false)


func _host_assign_duel_enemy() -> void:
	var types: Array[PhantomEnemy.EnemyType] = PhantomEnemy.get_non_king_spawn_types()
	var chosen_type: PhantomEnemy.EnemyType = types[_rng.randi_range(0, types.size() - 1)]
	var target_host: bool = true
	if _self_alive and _opponent_alive:
		target_host = (_rng.randf() < 0.5)
	elif not _self_alive and _opponent_alive:
		target_host = false
	if target_host:
		_duel_enemy_owner = "host"
		_spawn_specific_phantom(chosen_type, Loc.tr_pair("ВРАГ!", "ENEMY!"))
	else:
		_duel_enemy_owner = "guest"
		_duel.send_duel_event("enemy_spawn_assign", {"enemy_type": int(chosen_type)})


func _apply_incoming_duel_curse(kind: String) -> void:
	if _teleport_targeting:
		return
	_sfx.play_enemy_spawn()
	if kind == "pawn" and _phantom == null:
		_spawn_specific_phantom(PhantomEnemy.EnemyType.PAWN, Loc.tr_pair("ПРОКЛЯТИЕ!", "CURSED!"))
		board_view.show_arena_banner(
			Loc.tr_pair("ПРОКЛЯТИЕ СОПЕРНИКА!", "RIVAL'S CURSE!"),
			Loc.tr_pair("Призвана Чёрная Пешка!", "A Black Pawn approaches!")
		)
		return
	if _hazard_phase == HazardPhase.COOLDOWN or _hazard_phase == HazardPhase.WARNING:
		_spawn_rolling_wave()
		board_view.show_arena_banner(
			Loc.tr_pair("ПРОКЛЯТИЕ СОПЕРНИКА!", "RIVAL'S CURSE!"),
			Loc.tr_pair("Огненная волна на подходе!", "Incoming flame wave!")
		)


func _on_duel_rematch_pressed() -> void:
	if _is_pvp_arena and _is_pvp_bot:
		_start_pvp_bot_match()
		return
	if _duel_rematch_sent or not _duel_opponent_connected:
		return
	_sfx.play_ui_click()
	_duel_rematch_sent = true
	duel_rematch_button.disabled = true
	duel_rematch_status.text = Loc.tr_pair("Ждём подтверждения реванша от соперника...", "Waiting for rival to accept rematch...")
	_duel.send_rematch()


func _on_opponent_rematch_ready() -> void:
	if _app_state == AppState.GAME_OVER and _is_duel:
		duel_rematch_status.text = Loc.tr_pair("Соперник готов к реваншу! Нажми «Реванш».", "Rival is ready! Press Rematch.")


func _on_opponent_died(opp_score: int, reason: String) -> void:
	if not _is_duel:
		return
	if _app_state != AppState.PLAYING and _app_state != AppState.DUEL_SPECTATING:
		return

	_opponent_alive = false
	_opponent_score = opp_score
	_opponent_death_reason = reason

	if _self_alive:
		# Соперник выбыл первым — продолжаем играть, чтобы набрать максимум очков!
		_sfx.play_powerup()
		_vibrate(40)
		if _score > _opponent_score:
			board_view.show_arena_banner(
				Loc.tr_pair("СОПЕРНИК ВЫБЫЛ!", "RIVAL IS OUT!"),
				Loc.tr_pair("Ты ведёшь! (%d > %d)", "You lead! (%d > %d)") % [_score, _opponent_score]
			)
		else:
			board_view.show_arena_banner(
				Loc.tr_pair("СОПЕРНИК ВЫБЫЛ!", "RIVAL IS OUT!"),
				Loc.tr_pair("Его счёт: %d — побей его!", "Their score: %d — beat it!") % _opponent_score
			)
		_update_duel_top_bar()
	else:
		# Мы уже выбыли и ждали соперника — оба завершили, сравниваем очки!
		_finalize_duel_result()


func _on_opponent_left() -> void:
	_duel_opponent_connected = false
	if not _is_duel:
		if _duel_lobby_open:
			duel_lobby_status.text = Loc.tr_pair("Соединение прервано.", "Connection lost.")
		return

	if _app_state == AppState.PLAYING or _app_state == AppState.DUEL_SPECTATING:
		_opponent_alive = false
		_app_state = AppState.GAME_OVER
		duel_spectate_overlay.visible = false
		_sfx.set_music_ducked(true)
		_show_duel_result(1, Loc.tr_pair("Соперник покинул дуэль", "Opponent left the duel"))
	else:
		duel_rematch_button.disabled = true
		duel_rematch_status.text = Loc.tr_pair("Соперник отключился.", "Opponent disconnected.")


func _finalize_duel_result() -> void:
	_app_state = AppState.GAME_OVER
	duel_spectate_overlay.visible = false
	_sfx.set_music_ducked(true)
	if _score > _opponent_score:
		_sfx.play_expand()
		if (_score - _opponent_score) >= 500:
			_settings.duel_big_wins += 1
			_settings.save_all()
			if _settings.duel_big_wins >= 3:
				_try_unlock_achievement("duel_champ")
		_show_duel_result(1, Loc.tr_pair("Ты набрал больше очков! (%d > %d)", "You scored higher! (%d > %d)") % [_score, _opponent_score])
	elif _score < _opponent_score:
		_show_duel_result(-1, Loc.tr_pair("Соперник набрал больше очков (%d < %d)", "Rival scored higher (%d < %d)") % [_score, _opponent_score])
	else:
		_sfx.play_powerup()
		_show_duel_result(0, Loc.tr_pair("Ничья! Одинаковый счёт: %d : %d", "Draw! Equal score: %d : %d") % [_score, _opponent_score])


func _show_duel_result(outcome: int, reason: String) -> void:
	# outcome: 1 = победа, -1 = поражение, 0 = ничья
	_refresh_state(false)
	if outcome > 0:
		duel_result_title.text = Loc.tr_pair("ПОБЕДА!", "VICTORY!")
		duel_result_title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28, 1.0))
	elif outcome < 0:
		duel_result_title.text = Loc.tr_pair("ПОРАЖЕНИЕ", "DEFEAT")
		duel_result_title.add_theme_color_override("font_color", Color(1.0, 0.34, 0.34, 1.0))
	else:
		duel_result_title.text = Loc.tr_pair("НИЧЬЯ!", "DRAW!")
		duel_result_title.add_theme_color_override("font_color", Color(0.42, 0.88, 1.0, 1.0))

	duel_result_reason.text = reason
	duel_result_score.text = Loc.tr_pair("%s | Ты: %d очк. | Соперник: %d очк.", "%s | You: %d pts | Rival: %d pts") % [
		DuelClient.get_mode_title(_active_duel_mode),
		_score,
		_opponent_score,
	]
	duel_rematch_button.disabled = not _duel_opponent_connected
	duel_rematch_status.text = "" if _duel_opponent_connected else Loc.tr_pair("Соперник отключился.", "Opponent disconnected.")
	_update_overlays()


func _pack_cells(cells: Array[Vector2i]) -> Array:
	var out: Array = []
	for c: Vector2i in cells:
		out.append([c.x, c.y])
	return out


func _unpack_cells(raw: Variant) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not (raw is Array):
		return out
	for item: Variant in (raw as Array):
		if item is Array and (item as Array).size() >= 2:
			var arr: Array = item as Array
			out.append(Vector2i(int(arr[0]), int(arr[1])))
	return out


func _send_duel_snapshot() -> void:
	if not _is_duel or not _duel_opponent_connected:
		return

	var coins_packed: Array = []
	for coin: CoinData in _coins:
		coins_packed.append([coin.cell.x, coin.cell.y, int(coin.target_piece)])

	var art_packed: Array = []
	if _artifact != null:
		art_packed = [_artifact.cell.x, _artifact.cell.y, int(_artifact.artifact_type), _artifact.moves_left]

	var wave_packed: Dictionary = {}
	if _active_wave != null and (_hazard_phase == HazardPhase.WAVE_TELEGRAPH or _hazard_phase == HazardPhase.WAVE_ROLLING):
		if _hazard_phase == HazardPhase.WAVE_TELEGRAPH:
			wave_packed = {
				"p": _pack_cells(_active_wave.get_upcoming_cells(1)),
				"n": _pack_cells(_active_wave.get_step_cells(0)),
				"b": [],
				"t": [],
				"dx": _active_wave.direction.x,
				"dy": _active_wave.direction.y,
			}
		else:
			wave_packed = {
				"p": _pack_cells(_active_wave.get_upcoming_cells(_wave_step_index + 2)),
				"n": _pack_cells(_active_wave.get_step_cells(_wave_step_index + 1)),
				"b": _pack_cells(_active_wave.get_step_cells(_wave_step_index)),
				"t": _pack_cells(_active_wave.get_step_cells(_wave_step_index - 1)),
				"dx": _active_wave.direction.x,
				"dy": _active_wave.direction.y,
			}

	var ph_packed: Array = []
	if _phantom != null:
		ph_packed = [
			_phantom.cell.x,
			_phantom.cell.y,
			int(_phantom.enemy_type),
			_phantom.get_progress(),
			_pack_cells(_phantom.attack_cells),
			_phantom.hp,
			_phantom.max_hp,
		]

	var cliff_prog: float = 0.0
	if _is_runner:
		cliff_prog = clampf(_runner_scroll_accum / maxf(RunnerDirector.get_row_interval(_runner_rows_traveled), 0.05), 0.0, 1.0)

	var snapshot: Dictionary = {
		"bs": _board_size,
		"px": _player_cell.x,
		"py": _player_cell.y,
		"pp": int(_current_piece),
		"sh": _has_shield,
		"sl": (_slow_timer > 0.0) or (_teleport_slow_timer > 0.0),
		"fc": _fire_curse_timer > 0.0,
		"sk": _settings.equipped_skin,
		"bt": _settings.equipped_board_theme,
		"sc": _score,
		"cb": maxi(_combo, 1),
		"ml": _moves_left_for_coin,
		"ws": _pack_cells(_wall_cells),
		"pt": _pack_cells(_pit_cells),
		"rn": _is_runner,
		"cp": cliff_prog,
		"rs": _runner_world_scroll,
		"nw": _pack_cells(_runner_next_walls),
		"np": _pack_cells(_runner_next_pits),
		"cs": coins_packed,
		"ar": art_packed,
		"wn": _pack_cells(_warning_cells),
		"ec": _pack_cells(_echo_cells),
		"ph": ph_packed,
		"wp": _get_warning_progress(),
		"wv": wave_packed,
	}
	_duel.send_state(snapshot)


func _on_opponent_state_received(data: Dictionary) -> void:
	if _is_pvp_arena and not _duel_is_host:
		_on_pvp_guest_state_received(data)
		return
	if not _is_duel or not _opponent_alive:
		return

	var opp_bs: int = clampi(int(data.get("bs", 7)), 7, 10)
	var opp_cell: Vector2i = Vector2i(int(data.get("px", 3)), int(data.get("py", 3)))
	var opp_piece: ChessRules.PieceType = int(data.get("pp", 0)) as ChessRules.PieceType
	var opp_shield: bool = bool(data.get("sh", false))
	var opp_slow: bool = bool(data.get("sl", false))
	_opponent_score = int(data.get("sc", 0))
	_opponent_combo = int(data.get("cb", 1))

	var opp_walls: Array[Vector2i] = _unpack_cells(data.get("ws", []))
	var opp_pits: Array[Vector2i] = _unpack_cells(data.get("pt", []))
	var opp_runner: bool = bool(data.get("rn", false))
	var opp_cliff: float = float(data.get("cp", 0.0))
	var opp_scroll: int = int(data.get("rs", 0))
	var opp_nw: Array[Vector2i] = _unpack_cells(data.get("nw", []))
	var opp_np: Array[Vector2i] = _unpack_cells(data.get("np", []))
	opponent_board_view.set_runner_state(opp_runner, opp_pits, opp_cliff, opp_scroll, opp_nw, opp_np)
	var opp_coins: Array[CoinData] = []
	var raw_coins: Variant = data.get("cs", [])
	if raw_coins is Array:
		for item: Variant in (raw_coins as Array):
			if item is Array and (item as Array).size() >= 3:
				var arr: Array = item as Array
				opp_coins.append(CoinData.new(Vector2i(int(arr[0]), int(arr[1])), int(arr[2]) as ChessRules.PieceType))

	var opp_art: ArtifactData = null
	var raw_art: Variant = data.get("ar", [])
	if raw_art is Array and (raw_art as Array).size() >= 4:
		var a: Array = raw_art as Array
		opp_art = ArtifactData.new(
			Vector2i(int(a[0]), int(a[1])),
			int(a[2]) as ArtifactData.ArtifactType,
			int(a[3])
		)

	var opp_warn: Array[Vector2i] = _unpack_cells(data.get("wn", []))
	var opp_wp: float = float(data.get("wp", 0.0))
	opponent_board_view.set_echo_preview(_unpack_cells(data.get("ec", [])))

	var raw_ph: Variant = data.get("ph", [])
	if raw_ph is Array and (raw_ph as Array).size() >= 5:
		var ph_arr: Array = raw_ph as Array
		var ph_hp: int = int(ph_arr[5]) if ph_arr.size() >= 7 else 1
		var ph_max_hp: int = int(ph_arr[6]) if ph_arr.size() >= 7 else 1
		opponent_board_view.set_phantom_visuals(
			true,
			Vector2i(int(ph_arr[0]), int(ph_arr[1])),
			int(ph_arr[2]) as PhantomEnemy.EnemyType,
			_unpack_cells(ph_arr[4]),
			float(ph_arr[3]),
			ph_hp,
			ph_max_hp
		)
	else:
		opponent_board_view.set_phantom_visuals(false, Vector2i(-1, -1), PhantomEnemy.EnemyType.ROOK, [], 0.0)

	opponent_board_view.set_fire_curse_active(bool(data.get("fc", false)))
	var opp_skin: String = String(data.get("sk", "classic"))
	if opponent_board_view._current_skin != opp_skin:
		opponent_board_view.set_player_skin(opp_skin)
	var opp_board: String = String(data.get("bt", "dungeon"))
	if opponent_board_view._current_board_theme != opp_board:
		opponent_board_view.set_board_theme(opp_board)

	var raw_wv: Variant = data.get("wv", {})
	if raw_wv is Dictionary and not (raw_wv as Dictionary).is_empty():
		var wv: Dictionary = raw_wv as Dictionary
		opponent_board_view.set_wave_visuals(
			_unpack_cells(wv.get("p", [])),
			_unpack_cells(wv.get("n", [])),
			_unpack_cells(wv.get("b", [])),
			_unpack_cells(wv.get("t", [])),
			Vector2i(int(wv.get("dx", 0)), int(wv.get("dy", 0)))
		)
	else:
		opponent_board_view.clear_wave_visuals()

	opponent_board_view.set_artifact_and_buffs(opp_art, opp_shield, opp_slow)
	opponent_board_view.set_board_state(
		opp_bs,
		opp_cell,
		opp_piece,
		[],
		opp_walls,
		opp_coins,
		opp_warn,
		opp_wp,
		not _opponent_alive,
		true
	)
	_update_duel_top_bar()


# ==================== МЕНЮ, ПАУЗА, РЕКОРДЫ, НАСТРОЙКИ ====================

func _toggle_pause() -> void:
	if _is_duel:
		return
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
	_duel_lobby_open = false
	_restart_confirm_open = false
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


func _open_achievements() -> void:
	_sfx.play_ui_click()
	_achievements_open = true
	_populate_achievements_ui()
	_update_overlays()


func _close_achievements() -> void:
	_sfx.play_ui_click()
	_achievements_open = false
	_update_overlays()


func _switch_achievements_tab(tab_idx: int) -> void:
	_sfx.play_ui_click()
	_achievements_tab = clampi(tab_idx, 0, 1)
	_populate_achievements_ui()


func _populate_achievements_ui() -> void:
	for child: Node in ach_list_box.get_children():
		child.queue_free()
	for child: Node in skins_list_box.get_children():
		child.queue_free()

	var total_cnt: int = _settings.get_total_unlocked_count()
	var pieces_cnt: int = _settings.get_unlocked_count()
	var boards_cnt: int = _settings.get_board_unlocked_count()
	achievements_title_label.text = Loc.tr_pair(
		"ТРОФЕИ И КАСТОМИЗАЦИЯ (%d / 10)",
		"TROPHIES & CUSTOMIZATION (%d / 10)"
	) % total_cnt

	ach_tab_pieces_btn.set_pressed_no_signal(_achievements_tab == 0)
	ach_tab_boards_btn.set_pressed_no_signal(_achievements_tab == 1)
	ach_tab_pieces_btn.text = Loc.tr_pair("Облики фигур (%d/5)", "Piece Skins (%d/5)") % pieces_cnt
	ach_tab_boards_btn.text = Loc.tr_pair("Темы доски (%d/5)", "Board Themes (%d/5)") % boards_cnt
	ach_tab_pieces_btn.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36, 1.0) if _achievements_tab == 0 else Color(0.75, 0.76, 0.85, 1.0))
	ach_tab_boards_btn.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36, 1.0) if _achievements_tab == 1 else Color(0.75, 0.76, 0.85, 1.0))

	if _achievements_tab == 0:
		skins_header_label.text = Loc.tr_pair("ОБЛИКИ БЕЛЫХ ФИГУР", "WHITE PIECE SKINS")
		for meta: Dictionary in SettingsManager.get_achievements_meta():
			var aid: String = String(meta.get("id", ""))
			var done: bool = _settings.has_achievement(aid)
			var title: String = String(meta.get("en_title" if Loc.is_en() else "ru_title", ""))
			var desc: String = String(meta.get("en_desc" if Loc.is_en() else "ru_desc", ""))
			var skin_meta: Dictionary = SettingsManager.get_skin_meta(String(meta.get("skin", "")))
			var skin_name: String = String(skin_meta.get("en_name" if Loc.is_en() else "ru_name", ""))

			var lbl: Label = Label.new()
			var mark: String = "[✓]" if done else "[ ]"
			lbl.text = "%s %s\n     %s → %s" % [mark, title, desc, skin_name]
			lbl.add_theme_font_size_override("font_size", 10)
			lbl.add_theme_color_override(
				"font_color",
				Color(0.98, 0.84, 0.34, 1.0) if done else Color(0.68, 0.68, 0.78, 1.0)
			)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ach_list_box.add_child(lbl)

		for smeta: Dictionary in SettingsManager.get_skins_meta():
			var sid: String = String(smeta.get("id", "classic"))
			var unlocked: bool = _settings.is_skin_unlocked(sid)
			var equipped: bool = (_settings.equipped_skin == sid)
			var sname: String = String(smeta.get("en_name" if Loc.is_en() else "ru_name", sid))

			var btn: Button = Button.new()
			btn.focus_mode = Control.FOCUS_NONE
			btn.custom_minimum_size = Vector2(0, 24)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.expand_icon = true
			btn.add_theme_font_size_override("font_size", 10)

			var preview_path: String = "res://assets/sprites/piece_rook.png" if sid == "classic" else "res://assets/sprites/skins/%s/piece_rook.png" % sid
			if ResourceLoader.exists(preview_path):
				btn.icon = load(preview_path) as Texture2D

			if equipped:
				btn.text = "%s  [%s]" % [sname, Loc.tr_pair("АКТИВЕН", "ACTIVE")]
				btn.add_theme_color_override("font_color", Color(0.45, 0.96, 0.64, 1.0))
				btn.disabled = true
			elif unlocked:
				btn.text = sname
				btn.add_theme_color_override("font_color", Color(0.94, 0.93, 0.96, 1.0))
				btn.pressed.connect(func() -> void: _select_skin(sid))
			else:
				btn.text = "%s  [%s]" % [sname, Loc.tr_pair("ЗАКРЫТ", "LOCKED")]
				btn.add_theme_color_override("font_color", Color(0.55, 0.54, 0.64, 0.72))
				btn.add_theme_stylebox_override("disabled", btn.get_theme_stylebox("normal"))
				btn.disabled = true
				btn.modulate = Color(0.66, 0.66, 0.74, 0.68)

			skins_list_box.add_child(btn)

		var active_meta: Dictionary = SettingsManager.get_skin_meta(_settings.equipped_skin)
		var fx_desc: String = String(active_meta.get("en_fx" if Loc.is_en() else "ru_fx", ""))
		skin_fx_label.text = Loc.tr_pair("Эффект: %s", "Skin FX: %s") % fx_desc
		skin_fx_label.add_theme_color_override("font_color", board_view.get_skin_fx_color(Color(0.84, 0.88, 0.96, 1.0)))
	else:
		skins_header_label.text = Loc.tr_pair("ТЕМЫ ШАХМАТНОЙ ДОСКИ", "BOARD THEMES")
		for meta: Dictionary in SettingsManager.get_board_achievements_meta():
			var aid: String = String(meta.get("id", ""))
			var done: bool = _settings.has_achievement(aid)
			var title: String = String(meta.get("en_title" if Loc.is_en() else "ru_title", ""))
			var desc: String = String(meta.get("en_desc" if Loc.is_en() else "ru_desc", ""))
			if aid == "duel_champ" and not done and _settings.duel_big_wins > 0:
				desc += " (%d/3)" % mini(_settings.duel_big_wins, 3)
			var bmeta: Dictionary = SettingsManager.get_board_theme_meta(String(meta.get("board", "")))
			var bname: String = String(bmeta.get("en_name" if Loc.is_en() else "ru_name", ""))

			var lbl: Label = Label.new()
			var mark: String = "[✓]" if done else "[ ]"
			lbl.text = "%s %s\n     %s → %s" % [mark, title, desc, bname]
			lbl.add_theme_font_size_override("font_size", 10)
			lbl.add_theme_color_override(
				"font_color",
				Color(0.98, 0.84, 0.34, 1.0) if done else Color(0.68, 0.68, 0.78, 1.0)
			)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ach_list_box.add_child(lbl)

		for bmeta: Dictionary in SettingsManager.get_board_themes_meta():
			var tid: String = String(bmeta.get("id", "dungeon"))
			var unlocked: bool = _settings.is_board_theme_unlocked(tid)
			var equipped: bool = (_settings.equipped_board_theme == tid)
			var bname: String = String(bmeta.get("en_name" if Loc.is_en() else "ru_name", tid))

			var btn: Button = Button.new()
			btn.focus_mode = Control.FOCUS_NONE
			btn.custom_minimum_size = Vector2(0, 24)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.expand_icon = true
			btn.add_theme_font_size_override("font_size", 10)

			var preview_path: String = "res://assets/sprites/boards/%s/preview.png" % tid
			if ResourceLoader.exists(preview_path):
				btn.icon = load(preview_path) as Texture2D

			if equipped:
				btn.text = "%s  [%s]" % [bname, Loc.tr_pair("АКТИВНА", "ACTIVE")]
				btn.add_theme_color_override("font_color", Color(0.45, 0.96, 0.64, 1.0))
				btn.disabled = true
			elif unlocked:
				btn.text = bname
				btn.add_theme_color_override("font_color", Color(0.94, 0.93, 0.96, 1.0))
				btn.pressed.connect(func() -> void: _select_board_theme(tid))
			else:
				btn.text = "%s  [%s]" % [bname, Loc.tr_pair("ЗАКРЫТА", "LOCKED")]
				btn.add_theme_color_override("font_color", Color(0.55, 0.54, 0.64, 0.72))
				btn.add_theme_stylebox_override("disabled", btn.get_theme_stylebox("normal"))
				btn.disabled = true
				btn.modulate = Color(0.66, 0.66, 0.74, 0.68)

			skins_list_box.add_child(btn)

		var active_b: Dictionary = SettingsManager.get_board_theme_meta(_settings.equipped_board_theme)
		var b_fx: String = String(active_b.get("en_fx" if Loc.is_en() else "ru_fx", ""))
		var b_col: Color = active_b.get("color", Color(0.84, 0.88, 0.96, 1.0)) as Color
		skin_fx_label.text = Loc.tr_pair("Тема: %s", "Theme: %s") % b_fx
		skin_fx_label.add_theme_color_override("font_color", b_col)


func _select_skin(skin_id: String) -> void:
	if not _settings.equip_skin(skin_id):
		return
	_sfx.play_powerup()
	_apply_equipped_skin()
	_populate_achievements_ui()


func _select_board_theme(theme_id: String) -> void:
	if not _settings.equip_board_theme(theme_id):
		return
	_sfx.play_powerup()
	_apply_equipped_board_theme()
	_populate_achievements_ui()


func _apply_equipped_board_theme() -> void:
	board_view.set_board_theme(_settings.equipped_board_theme)


func _apply_equipped_skin() -> void:
	var sid: String = _settings.equipped_skin
	board_view.set_player_skin(sid)
	var base: String = "res://assets/sprites/" if sid == "classic" else "res://assets/sprites/skins/%s/" % sid
	var t_rook: Texture2D = load(base + "piece_rook.png") as Texture2D if ResourceLoader.exists(base + "piece_rook.png") else load("res://assets/sprites/piece_rook.png") as Texture2D
	var t_bishop: Texture2D = load(base + "piece_bishop.png") as Texture2D if ResourceLoader.exists(base + "piece_bishop.png") else load("res://assets/sprites/piece_bishop.png") as Texture2D
	var t_knight: Texture2D = load(base + "piece_knight.png") as Texture2D if ResourceLoader.exists(base + "piece_knight.png") else load("res://assets/sprites/piece_knight.png") as Texture2D
	var t_crest: Texture2D = load(base + "menu_crest.png") as Texture2D if ResourceLoader.exists(base + "menu_crest.png") else load("res://assets/sprites/menu_crest.png") as Texture2D
	if t_rook != null:
		rook_button.icon = t_rook
		duel_rook_btn.icon = t_rook
		menu_left_statue.texture = t_rook
	if t_bishop != null:
		bishop_button.icon = t_bishop
		duel_bishop_btn.icon = t_bishop
	if t_crest != null and menu_crest_icon != null:
		menu_crest_icon.texture = t_crest
	if t_knight != null:
		knight_button.icon = t_knight
		duel_knight_btn.icon = t_knight
		menu_right_statue.texture = t_knight


func _try_unlock_achievement(aid: String) -> void:
	if not _settings.unlock_achievement(aid):
		return
	_sfx.play_achievement()
	_vibrate(70)
	var meta: Dictionary = SettingsManager.get_achievement_meta(aid)
	var title: String = String(meta.get("en_title" if Loc.is_en() else "ru_title", aid))
	var sub_text: String = ""
	if meta.has("board"):
		var bmeta: Dictionary = SettingsManager.get_board_theme_meta(String(meta.get("board", "")))
		var bname: String = String(bmeta.get("en_name" if Loc.is_en() else "ru_name", ""))
		sub_text = Loc.tr_pair("Открыта доска: %s", "Board unlocked: %s") % bname
	else:
		var smeta: Dictionary = SettingsManager.get_skin_meta(String(meta.get("skin", "")))
		var sname: String = String(smeta.get("en_name" if Loc.is_en() else "ru_name", ""))
		sub_text = Loc.tr_pair("Открыт облик: %s", "Skin unlocked: %s") % sname
	board_view.spawn_sparks(_player_cell, Color(1.0, 0.86, 0.28, 1.0), 22)
	board_view.show_arena_banner(
		Loc.tr_pair("ДОСТИЖЕНИЕ: %s!", "ACHIEVEMENT: %s!") % title,
		sub_text
	)


func _check_score_based_board_achievements() -> void:
	if _is_blitz and _score >= 1500:
		_try_unlock_achievement("blitz_1500")
	if _run_artifacts_collected == 0:
		if not _is_blitz and not _is_runner and _score >= 1500:
			_try_unlock_achievement("untouchable")
		elif _is_runner and _score >= 3000:
			_try_unlock_achievement("untouchable")
	if _score >= 3000 and _run_kings_killed >= 3:
		_try_unlock_achievement("abyss_gm")


func _update_atmosphere() -> void:
	if _app_state == AppState.MAIN_MENU:
		dungeon_backdrop.set_depth_level(0.1)
		return
	var depth: float = clampf(float(_runner_rows_traveled) / 250.0, 0.0, 1.0) if _is_runner else clampf(float(_score) / 1500.0, 0.0, 1.0)
	dungeon_backdrop.set_depth_level(depth)


func _populate_leaderboard_ui() -> void:
	for child: Node in leaderboard_list_box.get_children():
		child.queue_free()

	if _settings.leaderboard.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = Loc.tr_pair("Пока нет завершённых забегов.", "No completed runs yet.")
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 12)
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
		var mode_str: String = Loc.mode_name(String(entry.get("mode", "Классика")))
		var max_c: int = int(entry.get("max_combo", 1))
		var b_size: int = int(entry.get("board_size", 7))
		var coins_val: int = int(entry.get("coins", 0))

		var row: Label = Label.new()
		row.text = Loc.tr_pair(
			"#%d  %4d очк. | %-8s | x%d | %dx%d | %dм.",
			"#%d  %4d pts | %-8s | x%d | %dx%d | %dc."
		) % [
			i + 1,
			score_val,
			mode_str,
			max_c,
			b_size,
			b_size,
			coins_val,
		]
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_theme_font_size_override("font_size", 12)
		row.add_theme_color_override("font_color", rank_colors[mini(i, rank_colors.size() - 1)])
		leaderboard_list_box.add_child(row)


func _load_guide_pages() -> void:
	_guide_textures.clear()
	for i: int in range(1, 7):
		var path: String = "res://assets/ui/guide_page_%d.png" % i
		if ResourceLoader.exists(path):
			_guide_textures.append(load(path) as Texture2D)
		else:
			_guide_textures.append(null)


func _open_how_to() -> void:
	_sfx.play_ui_click()
	_how_to_open = true
	_how_to_page = 0
	_update_how_to_page()
	_update_overlays()


func _close_how_to() -> void:
	_sfx.play_ui_click()
	_how_to_open = false
	_update_overlays()


func _step_how_to_page(delta_page: int) -> void:
	var next_page: int = clampi(_how_to_page + delta_page, 0, 5)
	if next_page == _how_to_page:
		return
	_how_to_page = next_page
	_sfx.play_page_turn()
	_update_how_to_page()


func _update_how_to_page() -> void:
	var subtitles_ru: Array[String] = [
		"ФИГУРЫ И ПРЕВРАЩЕНИЯ",
		"МОНЕТЫ, ХОДЫ И КОМБО",
		"ЛОВУШКИ, ВОЛНЫ И ЭХО",
		"ЧЁРНЫЕ ВРАГИ И БОСС",
		"РУННЫЕ АРТЕФАКТЫ",
		"РЕЖИМЫ ИГРЫ И ТРОФЕИ",
	]
	var subtitles_en: Array[String] = [
		"PIECES & SHAPESHIFTING",
		"COINS, MOVES & COMBOS",
		"TRAPS, WAVES & ECHO",
		"BLACK ENEMIES & BOSS",
		"RUNIC ARTIFACTS",
		"GAME MODES & TROPHIES",
	]
	var sub_colors: Array[Color] = [
		Color(0.42, 0.84, 1.0, 1.0),
		Color(0.98, 0.82, 0.34, 1.0),
		Color(1.0, 0.44, 0.34, 1.0),
		Color(1.0, 0.34, 0.54, 1.0),
		Color(0.76, 0.52, 1.0, 1.0),
		Color(0.36, 0.92, 0.64, 1.0),
	]
	var k_r: String = SettingsManager.get_key_label(_settings.key_rook)
	var k_b: String = SettingsManager.get_key_label(_settings.key_bishop)
	var k_k: String = SettingsManager.get_key_label(_settings.key_knight)
	var bodies: Array[String]
	if Loc.is_en():
		var ctrl_en: String = "Switch forms with the buttons on the right." if _is_mobile else "Switch forms: %s / %s / %s or the side buttons." % [k_r, k_b, k_k]
		bodies = [
			"You play as the WHITE piece and can shapeshift freely:\nRook (+) moves straight, Bishop (×) moves diagonally,\nKnight (L) leaps over stone walls & pits! " + ctrl_en,
			"At most 2 coins appear at once — collect each with its MATCHING piece!\nYou have 5 moves per coin (7 in Runner). Collect within 1–3 moves\nto build combos: x2 = +15, x3 = +20, x4+ = +30 (resets on move 4).",
			"Red runes strike in 2.2s (speeding up to 1.5s). At 250+ pts Flame Waves\nroll tile-by-tile, at 400+ Echo Strikes (II) hit adjacent tiles 0.65s later,\nand at 250 / 750 / 1500 the arena grows up to 10×10!",
			"From 550+ pts BLACK enemies spawn — capture them for +25/+40 pts & +2 moves!\nA Pawn reaching the top becomes a Queen (0.8s). Every 1000 pts the 3-HP BLACK KING\nboss enters (0.65s steps + 8s enhanced Rook/Bishop/Knight strike + 1s open window)!",
			"Shield — 30s translucent dome that blocks 1 hit (warps to safety in PvP!). Hourglass — -25% slow (10s).\nQueen's Crown — Queen for 5s (any coin, free moves). Teleport — freeze time (5s, radius 3 in PvP).\nFire Rune — accelerates rival hazards (Duel) or calls a targeted blast on rival (PvP 12×12)!",
			"Classic (7×7→10×10), Blitz, Runner, Daily Run & NEW PvP Arena 12×12 (Best of 3 vs Bot or Wi-Fi)!\nWi-Fi Duel (PC/APK): shared runes, enemy ping-pong & x4+ curses!\nComplete 10 Trophies to unlock 5 White Piece skins & 5 custom Board Themes!",
		]
	else:
		var ctrl_ru: String = "Переключай фигуры кнопками справа." if _is_mobile else "Смена фигур: %s / %s / %s или кнопки справа." % [k_r, k_b, k_k]
		bodies = [
			"Ты играешь за БЕЛУЮ фигуру и можешь свободно превращаться:\nЛадья (+) бьёт по прямым, Слон (×) — по диагоналям,\nКонь (Г) перепрыгивает каменные стены и ямы! " + ctrl_ru,
			"На поле всегда не больше 2 монет — бери монету ТОЛЬКО её фигурой!\nНа сбор даётся 5 ходов (7 в «Забеге»). Успеешь за 1–3 хода —\nкопишь комбо: x2 = +15, x3 = +20, x4+ = +30 (на 4-м ходе сброс).",
			"Красные руны бьют через 2.2с (ускоряясь до 1.5с). С 250+ очков идут\nОгненные волны (по 1 клетке), с 400+ — Эхо-удары (II через 0.65с рядом),\nа на 250 / 750 / 1500 арена растёт вплоть до 10×10!",
			"С 550+ очк. выходят ЧЁРНЫЕ враги — сруби их за +25/+40 очк. и +2 хода!\nПешка у верхнего края станет Ферзём (0.8с). Каждые 1000 очк. выходит ЧЁРНЫЙ КОРОЛЬ\n(3 HP, шаг 0.65с, раз в 8с усиленный удар с волной и 1с передышки для атаки)!",
			"Щит — защитный купол на 30с: спасает от взрыва и врага (в ПвП телепортирует в безопасное место).\nЧасы — замедление -25% (10с). Корона — Ферзь 5с. Телепорт — стоп времени (в ПвП 5с, радиус 3).\nРуна Огня — ускоряет атаки врага (Дуэль) или бьёт руной по сопернику (ПвП 12×12)!",
			"Классика (7×7→10×10), Блиц, Забег, Забег дня и НОВАЯ ПвП Арена 12×12 (до 2 побед: Бот или Wi-Fi)!\nДуэль Wi-Fi (PC/APK): общие руны, пинг-понг врага и проклятия x4+!\nВыполняй 10 трофеев, чтобы открыть 5 обликов фигур и 5 уникальных тем доски!",
		]

	var subs: Array[String] = subtitles_en if Loc.is_en() else subtitles_ru
	how_to_title_label.text = Loc.tr_pair("КАК ИГРАТЬ  •  %d / 6", "HOW TO PLAY  •  %d / 6") % (_how_to_page + 1)
	how_to_subtitle_label.text = subs[_how_to_page]
	how_to_subtitle_label.add_theme_color_override("font_color", sub_colors[_how_to_page])
	how_to_body_label.text = bodies[_how_to_page]
	if _how_to_page < _guide_textures.size():
		how_to_image.texture = _guide_textures[_how_to_page]

	var dots: PackedStringArray = PackedStringArray()
	for i: int in range(6):
		dots.append("[%d]" % (i + 1) if i == _how_to_page else "·")
	how_to_dots_label.text = "   ".join(dots)
	how_to_prev_btn.disabled = (_how_to_page <= 0)
	how_to_next_btn.disabled = (_how_to_page >= 5)
	how_to_prev_btn.modulate = Color(0.55, 0.56, 0.64, 0.45) if how_to_prev_btn.disabled else Color.WHITE
	how_to_next_btn.modulate = Color(0.55, 0.56, 0.64, 0.45) if how_to_next_btn.disabled else Color.WHITE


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


func _open_restart_confirm() -> void:
	if _is_pvp_arena and _is_duel:
		_enter_main_menu()
		return
	if _is_duel or _app_state == AppState.MAIN_MENU or _app_state == AppState.GAME_OVER:
		return
	_sfx.play_ui_click()
	_restart_confirm_open = true
	_update_overlays()
	_refresh_state(false)


func _close_restart_confirm() -> void:
	_sfx.play_ui_click()
	_restart_confirm_open = false
	_update_overlays()
	_refresh_state(false)


func _confirm_restart_run() -> void:
	_restart_confirm_open = false
	if _is_pvp_arena and _is_pvp_bot:
		_start_pvp_bot_match()
		return
	_start_new_run(_is_blitz, _is_runner, _is_daily)


func _update_overlays() -> void:
	var modal_open: bool = _is_modal_open()
	main_menu_overlay.visible = (_app_state == AppState.MAIN_MENU) and not modal_open
	pause_overlay.visible = (_app_state == AppState.PAUSED) and not modal_open
	game_over_overlay.visible = (_app_state == AppState.GAME_OVER) and (not _is_duel) and (not _is_pvp_arena) and not modal_open
	duel_result_overlay.visible = (_app_state == AppState.GAME_OVER) and (_is_duel or _is_pvp_arena) and not modal_open
	leaderboard_overlay.visible = _records_open
	achievements_overlay.visible = _achievements_open
	how_to_overlay.visible = _how_to_open
	duel_lobby_overlay.visible = _duel_lobby_open
	settings_overlay.visible = _settings_open
	restart_confirm_overlay.visible = _restart_confirm_open


func _on_language_toggled() -> void:
	_sfx.play_ui_click()
	_settings.language = "en" if _settings.language == "ru" else "ru"
	Loc.set_language(_settings.language)
	_settings.save_all()
	_apply_localization()


func _apply_localization() -> void:
	var en: bool = Loc.is_en()
	var esc_sfx: String = "" if _is_mobile else " (Esc)"

	# Главное меню
	($MainMenuOverlay/Center/Panel/Margin/VBox/MenuSubtitle as Label).text = "Dark Dungeon Survival Chess" if en else "Подземные шахматы на выживание"
	menu_lang_button.text = "EN" if en else "RU"
	menu_play_button.text = "Classic" if en else "Классика"
	menu_blitz_button.text = "Blitz" if en else "Блиц"
	menu_runner_button.text = "Runner" if en else "Забег"
	if OS.has_feature("web"):
		menu_duel_button.text = "PvP Arena (Bot)" if en else "ПвП Арена (Бот)"
	else:
		menu_duel_button.text = "PvP / Wi-Fi Duel" if en else "ПвП / Дуэль Wi-Fi"
	menu_records_button.text = "Records" if en else "Рекорды"
	menu_achievements_button.text = "Trophies" if en else "Трофеи"
	menu_how_to_button.text = "Guide" if en else "Правила"
	menu_settings_button.text = "Settings" if en else "Настройки"
	menu_quit_button.text = "Quit" if en else "Выход"

	# HUD и Дуэль HUD
	pause_hud_button.text = ("Pause" if _is_mobile else "[Esc] Pause") if en else ("Пауза" if _is_mobile else "[Esc] Пауза")
	duel_leave_btn.text = "Leave" if en else "Выйти"
	($DuelHUD/DuelSpectateOverlay/Center/Panel/Margin/VBox/SpectateTitle as Label).text = "YOU ARE OUT!" if en else "ТЫ ВЫБЫЛ!"

	# Экран Game Over
	($GameOverOverlay/Center/VBox/GameOverTitle as Label).text = "GAME OVER" if en else "ИГРА ОКОНЧЕНА"
	new_record_label.text = "NEW RECORD!" if en else "НОВЫЙ РЕКОРД!"
	game_over_menu_button.text = "Main Menu" if en else "Главное меню"

	# Рекорды
	($LeaderboardOverlay/Center/Panel/Margin/VBox/LeaderboardTitle as Label).text = "TOP-5 RECORDS" if en else "ТОП-5 РЕКОРДОВ"
	leaderboard_back_button.text = ("Back" if en else "Назад") + esc_sfx

	# Как играть
	how_to_prev_btn.text = "◄ Prev" if en else "◄ Назад"
	how_to_next_btn.text = "Next ►" if en else "Далее ►"
	how_to_back_button.text = ("Got it!" if _is_mobile else "Got it (Esc)") if en else ("Понятно!" if _is_mobile else "Понятно (Esc)")

	# Пауза
	($PauseOverlay/Center/Panel/Margin/VBox/PauseTitle as Label).text = "PAUSED" if en else "ПАУЗА"
	pause_resume_button.text = ("Resume" if en else "Продолжить") + esc_sfx
	pause_restart_button.text = "Restart" if en else "Начать заново"
	pause_settings_button.text = "Settings" if en else "Настройки"
	pause_menu_button.text = "Main Menu" if en else "Главное меню"

	# Настройки
	($SettingsOverlay/Center/Panel/Margin/VBox/SettingsTitle as Label).text = "SETTINGS" if en else "НАСТРОЙКИ"
	($SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/LeftHeader as Label).text = "GENERAL & AUDIO" if en else "ОБЩИЕ И ЗВУК"
	($SettingsOverlay/Center/Panel/Margin/VBox/Columns/LeftCol/LangRow/LangLabel as Label).text = "Language:" if en else "Язык:"
	lang_toggle_button.text = "English" if en else "Русский"
	mute_check.text = "Mute audio" if en else "Без звука"
	shake_check.text = "Screen shake" if en else "Тряска экрана"
	vibration_check.text = "Vibration" if en else "Вибрация"
	fullscreen_check.text = "Fullscreen" if en else "Полный экран"
	($SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/RightHeader as Label).text = "CONTROLS" if en else "КЛАВИШИ"
	($SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/RookBindRow/Label as Label).text = "Rook (+)" if en else "Ладья (+)"
	($SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/BishopBindRow/Label as Label).text = "Bishop (×)" if en else "Слон (×)"
	($SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/KnightBindRow/Label as Label).text = "Knight (L)" if en else "Конь (Г)"
	($SettingsOverlay/Center/Panel/Margin/VBox/Columns/RightCol/RestartBindRow/Label as Label).text = "Restart" if en else "Рестарт"
	settings_reset_button.text = "Reset all" if en else "Сбросить всё"
	settings_back_button.text = ("Back" if en else "Назад") + esc_sfx

	# Лобби и итоги дуэли
	($DuelLobbyOverlay/Center/Panel/Margin/VBox/DuelLobbyTitle as Label).text = "PVP ARENA & WI-FI DUEL" if en else "ПВП АРЕНА И ДУЭЛЬ ПО WI-FI"
	($DuelLobbyOverlay/Center/Panel/Margin/VBox/ModeRow/ModeLbl as Label).text = "Mode:" if en else "Режим:"
	duel_mode_classic_btn.text = "Classic" if en else "Классика"
	duel_mode_blitz_btn.text = "Blitz" if en else "Блиц"
	duel_mode_runner_btn.text = "Runner" if en else "Забег"
	duel_mode_pvp_btn.text = "PvP 12×12" if en else "ПвП 12×12"
	pvp_bot_btn.text = "Play PvP Arena 12×12 vs AI Bot (Best of 3)" if en else "ПвП Арена 12×12 против ИИ-бота (до 2 побед)"
	_sync_duel_mode_buttons()
	_sync_duel_curses_button()
	create_room_btn.text = "Host Game" if en else "Создать игру (Хост)"
	($DuelLobbyOverlay/Center/Panel/Margin/VBox/JoinRow/JoinLbl as Label).text = "Host IP:" if en else "IP хоста:"
	join_room_btn.text = "Connect" if en else "Подключиться"
	duel_lobby_back_btn.text = ("Back" if en else "Назад") + esc_sfx
	duel_rematch_button.text = "Rematch" if en else "Реванш"
	duel_menu_button.text = "Main Menu" if en else "Главное меню"

	# Достижения и облики
	($AchievementsOverlay/Center/Panel/Margin/VBox/Columns/AchCol/AchHeader as Label).text = "ACHIEVEMENTS" if en else "ДОСТИЖЕНИЯ"
	($AchievementsOverlay/Center/Panel/Margin/VBox/Columns/SkinsCol/SkinsHeader as Label).text = "WHITE PIECE SKINS" if en else "ОБЛИКИ БЕЛЫХ ФИГУР"
	achievements_back_button.text = ("Back" if en else "Назад") + esc_sfx

	# Подтверждение рестарта
	($RestartConfirmOverlay/Center/Panel/Margin/VBox/RestartConfirmTitle as Label).text = "RESTART RUN?" if en else "НАЧАТЬ ЗАНОВО?"
	($RestartConfirmOverlay/Center/Panel/Margin/VBox/RestartConfirmBody as Label).text = "Current run progress will be lost." if en else "Текущий прогресс забега будет потерян."
	restart_confirm_yes_btn.text = "Yes, restart" if en else "Да, заново"
	restart_confirm_no_btn.text = "Cancel" if en else "Отмена"

	_sync_settings_ui()
	_update_main_menu_ui()
	_update_hud()
	if _is_duel:
		_update_duel_top_bar()
	if _how_to_open:
		_update_how_to_page()
	if _records_open:
		_populate_leaderboard_ui()
	if _achievements_open:
		_populate_achievements_ui()


func _update_main_menu_ui() -> void:
	menu_best_label.text = Loc.tr_pair("Лучший рекорд: %d", "Best Score: %d") % _settings.best_score
	var d_short: String = SettingsManager.get_today_short_label()
	var d_best: int = _settings.get_today_best_score()
	var d_streak: int = _settings.get_active_daily_streak()
	if Loc.is_en():
		if d_streak > 0:
			menu_daily_button.text = "Daily Run (%s) • Best: %d • Streak: %dd" % [d_short, d_best, d_streak]
		else:
			menu_daily_button.text = "Daily Run (%s) • Best: %d" % [d_short, d_best]
	else:
		if d_streak > 0:
			menu_daily_button.text = "Забег дня (%s) • Рекорд: %d • Серия: %dд" % [d_short, d_best, d_streak]
		else:
			menu_daily_button.text = "Забег дня (%s) • Рекорд: %d" % [d_short, d_best]
	if _is_mobile:
		menu_controls_label.text = Loc.tr_pair(
			"Тапай по клеткам доски и кнопкам фигур справа",
			"Tap board tiles and piece buttons on the right"
		)
	else:
		menu_controls_label.text = Loc.tr_pair(
			"Фигуры: %s/%s/%s | Рестарт: %s | Пауза: Esc",
			"Pieces: %s/%s/%s | Restart: %s | Pause: Esc"
		) % [
			SettingsManager.get_key_label(_settings.key_rook),
			SettingsManager.get_key_label(_settings.key_bishop),
			SettingsManager.get_key_label(_settings.key_knight),
			SettingsManager.get_key_label(_settings.key_restart),
		]


func _sync_settings_ui() -> void:
	volume_slider.set_value_no_signal(_settings.sfx_volume * 100.0)
	volume_label.text = Loc.tr_pair("Звук SFX: %d%%", "SFX Volume: %d%%") % roundi(_settings.sfx_volume * 100.0)
	music_slider.set_value_no_signal(_settings.music_volume * 100.0)
	music_label.text = Loc.tr_pair("Музыка: %d%%", "Music: %d%%") % roundi(_settings.music_volume * 100.0)
	mute_check.set_pressed_no_signal(_settings.sfx_muted)
	shake_check.set_pressed_no_signal(_settings.screen_shake)
	vibration_check.set_pressed_no_signal(_settings.vibration)
	fullscreen_check.set_pressed_no_signal(_settings.fullscreen)
	lang_toggle_button.text = "English" if Loc.is_en() else "Русский"

	bind_rook_button.text = "..." if _rebinding_action == "rook" else SettingsManager.get_key_label(_settings.key_rook)
	bind_bishop_button.text = "..." if _rebinding_action == "bishop" else SettingsManager.get_key_label(_settings.key_bishop)
	bind_knight_button.text = "..." if _rebinding_action == "knight" else SettingsManager.get_key_label(_settings.key_knight)
	bind_restart_button.text = "..." if _rebinding_action == "restart" else SettingsManager.get_key_label(_settings.key_restart)

	if _rebinding_action.is_empty():
		rebind_hint_label.text = Loc.tr_pair("Нажми кнопку для смены.", "Click a key to rebind.")
	else:
		rebind_hint_label.text = Loc.tr_pair("Нажми клавишу (Esc — отмена)", "Press any key (Esc to cancel)")


func _begin_rebind(action_name: String) -> void:
	_sfx.play_ui_click()
	_rebinding_action = action_name
	_sync_settings_ui()


func _on_volume_changed(val: float) -> void:
	_settings.sfx_volume = clampf(val / 100.0, 0.0, 1.0)
	volume_label.text = Loc.tr_pair("Звук SFX: %d%%", "SFX Volume: %d%%") % roundi(val)
	_sfx.apply_settings(_settings)
	_sfx.play_ui_click()
	_settings.save_all()


func _on_music_changed(val: float) -> void:
	_settings.music_volume = clampf(val / 100.0, 0.0, 1.0)
	music_label.text = Loc.tr_pair("Музыка: %d%%", "Music: %d%%") % roundi(val)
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


func _on_vibration_toggled(toggled_on: bool) -> void:
	_settings.vibration = toggled_on
	_sfx.play_ui_click()
	_vibrate(25)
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
	_apply_localization()


# ==================== ИГРОВОЙ ПРОЦЕСС ====================

func _switch_piece(new_piece: ChessRules.PieceType) -> void:
	if _app_state != AppState.PLAYING or _is_modal_open():
		return
	if _is_pvp_arena:
		_pvp_local_switch_piece(new_piece)
		return
	if _queen_timer > 0.0:
		return
	if _current_piece == new_piece:
		return

	_current_piece = new_piece
	_sfx.play_shift(_current_piece)
	_vibrate(14)
	board_view.trigger_transform_bounce()
	board_view.spawn_sparks(_player_cell, board_view.get_skin_fx_color(ChessRules.get_piece_color(_current_piece)), 10)
	_refresh_state(false)
	_send_duel_snapshot()


func _on_board_cell_clicked(target_cell: Vector2i) -> void:
	if _app_state != AppState.PLAYING or _is_modal_open():
		return
	if _is_pvp_arena:
		_pvp_local_cell_clicked(target_cell)
		return
	if not _valid_moves.has(target_cell):
		return

	if _teleport_targeting:
		_execute_teleport(target_cell)
		return

	var is_queen_free_move: bool = _queen_timer > 0.0

	_player_cell = target_cell
	_moves_count += 1
	if not is_queen_free_move:
		_moves_since_last_coin += 1

	if _hazard_phase == HazardPhase.WAVE_ROLLING and _wave_burning_cells.has(_player_cell):
		if _try_consume_shield(Loc.tr_pair("ЩИТ!", "SHIELD!")):
			_clear_active_wave()
			_hazard_phase = HazardPhase.COOLDOWN
			_hazard_timer = 0.65
		else:
			_trigger_game_over(_wave_burning_cells, Loc.tr_pair("Шагнул в огненную волну!", "Stepped into a flame wave!"))
			return

	if _king_wave_idx >= 0 and _king_wave_idx < _king_wave_steps.size() and _king_wave_steps[_king_wave_idx] == _player_cell:
		if _try_consume_shield(Loc.tr_pair("ЩИТ!", "SHIELD!")):
			_clear_king_landing_wave()
		else:
			_trigger_game_over([_player_cell], Loc.tr_pair("Накрыло волной Чёрного Короля!", "Hit by the Black King's shockwave!"))
			return

	var killed_phantom: bool = _try_kill_phantom_at_player()
	var picked_artifact: bool = _try_collect_artifact_at_player()
	if not picked_artifact and _artifact != null:
		_artifact.moves_left -= 1
		if _artifact.moves_left <= 0:
			_artifact = null

	if _teleport_targeting:
		# Подобрали руну телепортации — сразу останавливаем время и ждём выбора точки!
		_refresh_state(true)
		_send_duel_snapshot()
		return

	if _queen_timer > 0.0:
		is_queen_free_move = true

	var expanded: bool = false
	if killed_phantom and not _is_runner:
		expanded = _check_arena_expansion()

	if _try_collect_coin_at_player():
		_moves_since_last_coin = 0
		_moves_left_for_coin = _get_max_moves_without_coin()
		if not expanded and not _is_runner:
			expanded = _check_arena_expansion()
		if not _is_runner:
			_maybe_spawn_artifact()
	else:
		if not picked_artifact and not killed_phantom:
			_sfx.play_move(_current_piece)
		if killed_phantom and not is_queen_free_move:
			_moves_since_last_coin = maxi(_moves_since_last_coin - 1, 0)
		elif not is_queen_free_move:
			if _moves_since_last_coin > COMBO_MAX_MOVES:
				_combo = 0
			_moves_left_for_coin -= 1
			if _moves_left_for_coin <= 0:
				var max_m: int = _get_max_moves_without_coin()
				if _try_consume_shield(Loc.tr_pair("ЩИТ! +%dх", "SHIELD! +%dm") % max_m):
					_moves_left_for_coin = max_m
					_moves_since_last_coin = 0
				else:
					_warning_cells.clear()
					_clear_active_wave()
					_trigger_game_over([], Loc.tr_pair("Не взял монету за %d ходов!", "No coin collected in %d moves!") % max_m)
					return

	if _is_runner:
		_on_runner_player_stepped()
		if _app_state != AppState.PLAYING:
			return
		if _hazard_phase == HazardPhase.WAITING_FIRST_MOVE:
			_hazard_phase = HazardPhase.COOLDOWN
			_hazard_timer = 1.1
		_refresh_state(true)
		_send_duel_snapshot()
		return

	if expanded:
		_refresh_state(false)
		_send_duel_snapshot()
		return

	if _hazard_phase == HazardPhase.WAITING_FIRST_MOVE:
		_spawn_next_hazard()
		_send_duel_snapshot()
		return

	_refresh_state(true)
	_send_duel_snapshot()


func _try_consume_shield(popup_text: String = "ЩИТ!") -> bool:
	if not _has_shield or _shield_timer <= 0.0:
		_has_shield = false
		_shield_timer = 0.0
		return false

	_has_shield = false
	_shield_timer = 0.0
	_sfx.play_shield_break()
	_vibrate(55)
	if _settings.screen_shake:
		board_view.trigger_shake(6.0, 0.22)
	board_view.spawn_sparks(_player_cell, Color(0.32, 0.86, 1.0, 1.0), 20)
	board_view.spawn_score_popup(_player_cell, popup_text, Color(0.45, 0.90, 1.0, 1.0))
	return true


func _try_collect_artifact_at_player() -> bool:
	if _artifact == null or _artifact.cell != _player_cell:
		return false

	var collected_type: ArtifactData.ArtifactType = _artifact.artifact_type
	var collected_shared_id: int = _artifact.shared_id
	var col: Color = ArtifactData.get_artifact_color(collected_type)
	_artifact = null
	_run_artifacts_collected += 1
	_sfx.play_powerup()
	_vibrate(45)
	board_view.spawn_sparks(_player_cell, col, 18)
	if _run_artifacts_collected >= 10:
		_try_unlock_achievement("duel_champ")

	if _is_duel and collected_shared_id >= 0:
		if _duel_is_host:
			_duel_shared_rune_active = false
			_duel_rune_spawn_timer = 11.0
		_duel.send_duel_event("shared_rune_claim", {"id": collected_shared_id})

	match collected_type:
		ArtifactData.ArtifactType.SHIELD:
			_has_shield = true
			_shield_timer = SHIELD_DURATION_SECONDS
			board_view.spawn_score_popup(_player_cell, Loc.tr_pair("ЩИТ 30с!", "SHIELD 30s!"), col)
		ArtifactData.ArtifactType.HOURGLASS:
			_slow_timer = SLOW_DURATION_SECONDS
			board_view.spawn_score_popup(_player_cell, Loc.tr_pair("-25% 10с!", "-25% 10s!"), col)
		ArtifactData.ArtifactType.QUEEN_CROWN:
			if _current_piece != ChessRules.PieceType.QUEEN:
				_saved_piece_before_queen = _current_piece
			_current_piece = ChessRules.PieceType.QUEEN
			_queen_timer = QUEEN_DURATION_SECONDS
			board_view.trigger_transform_bounce()
			board_view.spawn_score_popup(_player_cell, Loc.tr_pair("ФЕРЗЬ 5с!", "QUEEN 5s!"), col)
		ArtifactData.ArtifactType.TELEPORT:
			_teleport_targeting = true
			board_view.spawn_score_popup(_player_cell, Loc.tr_pair("ТЕЛЕПОРТ!", "TELEPORT!"), col)
			board_view.show_arena_banner(
				Loc.tr_pair("ТЕЛЕПОРТ!", "TELEPORT!"),
				Loc.tr_pair("Время на паузе — выбери клетку!", "Time frozen — pick any tile!")
			)
		ArtifactData.ArtifactType.FIRE_CURSE:
			if _is_duel:
				_duel.send_duel_event("fire_curse", {"duration": FIRE_CURSE_DURATION})
			board_view.spawn_score_popup(_player_cell, Loc.tr_pair("ОГОНЬ 1.2x →!", "FIRE 1.2x →!"), col)

	return true


func _execute_teleport(target_cell: Vector2i) -> void:
	var old_cell: Vector2i = _player_cell
	var tp_col: Color = ArtifactData.get_artifact_color(ArtifactData.ArtifactType.TELEPORT)

	_teleport_targeting = false
	_player_cell = target_cell
	_teleport_slow_timer = TELEPORT_SLOW_DURATION

	board_view.clear_banner()
	board_view.spawn_sparks(old_cell, tp_col, 16)
	board_view.spawn_sparks(target_cell, tp_col, 20)
	board_view.trigger_transform_bounce()
	board_view.spawn_score_popup(target_cell, Loc.tr_pair("-25% 1с!", "-25% 1s!"), tp_col)
	_sfx.play_powerup()
	_vibrate(35)

	var expanded: bool = false
	if _try_kill_phantom_at_player() and not _is_runner:
		expanded = _check_arena_expansion()
	if _try_collect_coin_at_player():
		_moves_since_last_coin = 0
		_moves_left_for_coin = _get_max_moves_without_coin()
		if not expanded and not _is_runner:
			expanded = _check_arena_expansion()
		if not _is_runner:
			_maybe_spawn_artifact()

	if _is_runner:
		_on_runner_player_stepped()
		if _app_state != AppState.PLAYING:
			return
		if _hazard_phase == HazardPhase.WAITING_FIRST_MOVE:
			_hazard_phase = HazardPhase.COOLDOWN
			_hazard_timer = 1.1
		_refresh_state(false)
		_send_duel_snapshot()
		return

	if expanded:
		_refresh_state(false)
		_send_duel_snapshot()
		return

	if _hazard_phase == HazardPhase.WAITING_FIRST_MOVE:
		_spawn_next_hazard()
		_send_duel_snapshot()
		return

	_refresh_state(false)
	_send_duel_snapshot()


func _get_teleport_target_cells() -> Array[Vector2i]:
	var blocked: Array[Vector2i] = _get_blocked_cells()
	var cells: Array[Vector2i] = []
	for y: int in range(_board_size):
		for x: int in range(_board_size):
			var c: Vector2i = Vector2i(x, y)
			if c == _player_cell or blocked.has(c):
				continue
			if _hazard_phase == HazardPhase.WAVE_ROLLING and _wave_burning_cells.has(c):
				continue
			cells.append(c)
	return cells


func _get_max_moves_without_coin() -> int:
	return MAX_MOVES_WITHOUT_COIN_RUNNER if _is_runner else MAX_MOVES_WITHOUT_COIN


func _get_blocked_cells() -> Array[Vector2i]:
	if _pit_cells.is_empty():
		return _wall_cells
	var combined: Array[Vector2i] = _wall_cells.duplicate()
	for p: Vector2i in _pit_cells:
		combined.append(p)
	return combined


func _maybe_spawn_artifact() -> void:
	if _is_duel:
		return
	if _artifact != null or _coins_collected < _next_artifact_coin:
		return

	if _spawn_guaranteed_artifact():
		_next_artifact_coin += ARTIFACT_EVERY_COINS


func _spawn_guaranteed_artifact() -> bool:
	var blocked: Array[Vector2i] = _get_blocked_cells()
	var free_cells: Array[Vector2i] = []
	for y: int in range(_board_size):
		for x: int in range(_board_size):
			var cell: Vector2i = Vector2i(x, y)
			if cell == _player_cell or blocked.has(cell) or _find_coin_index(cell) != -1:
				continue
			if _phantom != null and _phantom.cell == cell:
				continue
			free_cells.append(cell)

	if free_cells.is_empty():
		return false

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
	return true


func _get_points_for_combo(combo_value: int) -> int:
	if combo_value >= 4:
		return POINTS_COMBO_4X_PLUS
	if combo_value == 3:
		return POINTS_COMBO_3X
	if combo_value == 2:
		return POINTS_COMBO_2X
	return POINTS_BASE


func _show_wrong_coin_feedback(required_piece: ChessRules.PieceType) -> void:
	var req_col: Color = ChessRules.get_piece_color(required_piece).lightened(0.22)
	var key_str: String = ""
	if not _is_mobile:
		match required_piece:
			ChessRules.PieceType.ROOK:
				key_str = " [%s]" % SettingsManager.get_key_label(_settings.key_rook)
			ChessRules.PieceType.BISHOP:
				key_str = " [%s]" % SettingsManager.get_key_label(_settings.key_bishop)
			ChessRules.PieceType.KNIGHT:
				key_str = " [%s]" % SettingsManager.get_key_label(_settings.key_knight)
	var hint_text: String = ""
	if Loc.is_en():
		hint_text = "Need %s%s!" % [ChessRules.get_piece_name(required_piece), key_str]
	else:
		var verb: String = "Нужна" if required_piece == ChessRules.PieceType.ROOK else "Нужен"
		hint_text = "%s %s%s!" % [verb, ChessRules.get_piece_name(required_piece), key_str]
	board_view.spawn_score_popup(_player_cell, hint_text, req_col)
	_sfx.play_ui_click()
	_pulse_required_piece_button(required_piece)


func _pulse_required_piece_button(required_piece: ChessRules.PieceType) -> void:
	var btn: Button = null
	match required_piece:
		ChessRules.PieceType.ROOK:
			btn = duel_rook_btn if _is_duel else rook_button
		ChessRules.PieceType.BISHOP:
			btn = duel_bishop_btn if _is_duel else bishop_button
		ChessRules.PieceType.KNIGHT:
			btn = duel_knight_btn if _is_duel else knight_button
	if btn == null or not is_inside_tree():
		return
	var flash_col: Color = ChessRules.get_piece_color(required_piece).lightened(0.55)
	var tw: Tween = create_tween()
	tw.tween_property(btn, "modulate", flash_col, 0.08)
	tw.tween_property(btn, "modulate", Color.WHITE, 0.10)
	tw.tween_property(btn, "modulate", flash_col, 0.08)
	tw.tween_property(btn, "modulate", Color.WHITE, 0.14)


func _try_collect_coin_at_player() -> bool:
	var coin_index: int = _find_coin_index(_player_cell)
	if coin_index == -1:
		return false

	var coin: CoinData = _coins[coin_index]
	var is_queen: bool = (_current_piece == ChessRules.PieceType.QUEEN)
	if not is_queen and coin.target_piece != _current_piece:
		_show_wrong_coin_feedback(coin.target_piece)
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
	if _max_combo > _settings.max_combo_ever:
		_settings.max_combo_ever = _max_combo
	if _combo >= 10:
		_try_unlock_achievement("combo_10")
	_vibrate(35 if _combo >= 3 else 20)

	var coin_color: Color = Color(1.0, 0.84, 0.28, 1.0) if is_queen else ChessRules.get_piece_color(coin.target_piece)
	var popup_text: String = "+%d x%d" % [gained, _combo] if _combo >= 2 else "+%d" % gained
	_sfx.play_coin(maxi(_combo, 1))
	board_view.spawn_sparks(_player_cell, coin_color, 14 if _combo < 2 else 18)
	board_view.spawn_score_popup(_player_cell, popup_text, coin_color)

	if _is_duel and _active_duel_curses and _combo >= 4 and _opponent_alive:
		_duel_curse_flip = not _duel_curse_flip
		_duel.send_duel_event("curse_attack", {"kind": "wave" if _duel_curse_flip else "pawn"})
		board_view.spawn_score_popup(_player_cell + Vector2i(0, -1), Loc.tr_pair("ПРОКЛЯТИЕ →!", "CURSE →!"), Color(1.0, 0.36, 0.22, 1.0))

	_check_and_save_best_score()
	_check_score_based_board_achievements()
	_update_atmosphere()
	if not _is_runner:
		_check_king_boss_spawn()
	if _is_runner:
		_ensure_runner_coins(true, GUARANTEED_COIN_REACH_MOVES)
	else:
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
	_echo_cells.clear()
	board_view.set_echo_preview([])
	_phantom = null
	_phantom_respawn_timer = 3.5
	_clear_king_landing_wave()
	_sync_phantom_visuals()
	_clear_active_wave()
	board_view.clear_strike()
	_hazard_phase = HazardPhase.COOLDOWN
	_hazard_timer = EXPANSION_BREATHER_DURATION

	_sfx.play_expand()
	if _settings.screen_shake:
		board_view.trigger_shake(4.0, 0.22)
	_update_atmosphere()
	board_view.show_arena_banner(
		Loc.tr_pair("АРЕНА %dx%d!", "ARENA %dx%d!") % [_board_size, _board_size],
		ArenaPatterns.get_stage_name(_arena_stage)
	)
	_refresh_state(false)
	board_view.trigger_wall_drop_anim()
	if _board_size >= 10:
		_try_unlock_achievement("arena_10")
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
	if _is_runner:
		_spawn_runner_hazard()
		return
	if HazardDirector.should_spawn_wave_attack(_rng, _score, _is_blitz, _is_king_active()):
		_spawn_rolling_wave()
	else:
		_spawn_warning_wave()


func _spawn_runner_hazard() -> void:
	if _runner_rows_traveled < RunnerDirector.HAZARDS_UNLOCK_ROW:
		_hazard_phase = HazardPhase.COOLDOWN
		_hazard_timer = 1.0
		return

	var blocked: Array[Vector2i] = _get_blocked_cells()
	if _runner_rows_traveled >= RunnerDirector.WAVES_UNLOCK_ROW and _rng.randf() < 0.40:
		_warning_cells.clear()
		_echo_cells.clear()
		board_view.set_echo_preview([])
		_active_wave = RunnerDirector.generate_simple_wave(_rng, _player_cell, blocked, _board_size)
		if not _active_wave.is_empty():
			_wave_step_index = -1
			_wave_burning_cells.clear()
			_hazard_phase = HazardPhase.WAVE_TELEGRAPH
			var runner_telegraph: float = maxf(_active_wave.telegraph_duration, WaveAttack.MIN_TELEGRAPH_DURATION)
			_current_warning_duration = runner_telegraph
			_hazard_timer = runner_telegraph
			board_view.set_wave_visuals(
				_active_wave.get_upcoming_cells(1),
				_active_wave.get_step_cells(0),
				[],
				[],
				_active_wave.direction
			)
			_refresh_state(true)
			_send_duel_snapshot()
			return

	_clear_active_wave()
	_echo_cells.clear()
	board_view.set_echo_preview([])
	var runner_budget: int = mini(GUARANTEED_COIN_REACH_MOVES, maxi(_moves_left_for_coin, 1))
	_warning_cells = RunnerDirector.generate_simple_warning(
		_rng,
		_player_cell,
		blocked,
		_board_size,
		_coins,
		runner_budget,
		_get_phantom_danger_cells()
	)
	if _warning_cells.is_empty():
		_hazard_phase = HazardPhase.COOLDOWN
		_hazard_timer = RunnerDirector.RUNNER_HAZARD_COOLDOWN
		return
	_current_warning_duration = RunnerDirector.get_warning_duration(_runner_rows_traveled)
	_hazard_phase = HazardPhase.WARNING
	_hazard_timer = _current_warning_duration
	_refresh_state(true)
	_send_duel_snapshot()


# ==================== РЕЖИМ «ЗАБЕГ» (БЕСКОНЕЧНАЯ ДОРОГА) ====================

func _on_runner_player_stepped() -> void:
	var world_y: int = _runner_world_scroll + (_board_size - 1 - _player_cell.y)
	if world_y > _runner_highest_world_y:
		var gained_rows: int = world_y - _runner_highest_world_y
		_runner_highest_world_y = world_y
		_score += gained_rows * 5
		_check_and_save_best_score()
		_check_score_based_board_achievements()


func _generate_runner_lookahead_row() -> void:
	var shifted_walls: Array[Vector2i] = _shift_cells_down(_wall_cells)
	var shifted_pits: Array[Vector2i] = _shift_cells_down(_pit_cells)
	var row_data: Dictionary = RunnerDirector.generate_top_row(
		_rng,
		_runner_rows_traveled + 1,
		shifted_walls,
		shifted_pits,
		_board_size
	)
	_runner_next_walls = row_data["walls"] as Array[Vector2i]
	_runner_next_pits = row_data["pits"] as Array[Vector2i]


func _advance_runner_row() -> void:
	_runner_world_scroll += 1
	_runner_rows_traveled += 1

	_player_cell.y += 1
	_wall_cells = _shift_cells_down(_wall_cells)
	_pit_cells = _shift_cells_down(_pit_cells)
	_warning_cells = _shift_cells_down(_warning_cells)
	_echo_cells = _shift_cells_down(_echo_cells)
	board_view.set_echo_preview(_echo_cells)

	var ci: int = _coins.size() - 1
	while ci >= 0:
		_coins[ci].cell.y += 1
		if _coins[ci].cell.y >= _board_size:
			_coins.remove_at(ci)
		ci -= 1

	if _artifact != null:
		_artifact.cell.y += 1
		if _artifact.cell.y >= _board_size:
			_artifact = null

	if _phantom != null:
		_phantom.cell.y += 1
		if _phantom.cell.y >= _board_size:
			_phantom = null
			if _is_duel:
				if _duel_is_host:
					_duel_enemy_owner = ""
					_duel_enemy_spawn_timer = 6.5
				else:
					_duel.send_duel_event("enemy_cleared", {})
		else:
			_phantom.compute_attack_cells(_get_blocked_cells(), _board_size)

	if _active_wave != null:
		var shifted_steps: Array = []
		for step_arr: Variant in _active_wave.steps:
			var s_cells: Array[Vector2i] = _shift_cells_down(step_arr as Array[Vector2i])
			if not s_cells.is_empty():
				shifted_steps.append(s_cells)
		_active_wave.steps = shifted_steps
		_wave_burning_cells = _shift_cells_down(_wave_burning_cells)
		if _active_wave.is_empty() or _wave_step_index >= _active_wave.step_count():
			_clear_active_wave()
			if _hazard_phase == HazardPhase.WAVE_TELEGRAPH or _hazard_phase == HazardPhase.WAVE_ROLLING:
				_hazard_phase = HazardPhase.COOLDOWN
				_hazard_timer = RunnerDirector.RUNNER_HAZARD_COOLDOWN

	# Вдвигаем предзагруженный верхний ряд (y = -1 → y = 0) без визуального скачка!
	if _runner_next_walls.is_empty() and _runner_next_pits.is_empty():
		var row_data: Dictionary = RunnerDirector.generate_top_row(_rng, _runner_rows_traveled, _wall_cells, _pit_cells, _board_size)
		for w: Vector2i in (row_data["walls"] as Array[Vector2i]):
			_wall_cells.append(w)
		for p: Vector2i in (row_data["pits"] as Array[Vector2i]):
			_pit_cells.append(p)
	else:
		for w: Vector2i in _runner_next_walls:
			_wall_cells.append(w)
		for p: Vector2i in _runner_next_pits:
			_pit_cells.append(p)

	_generate_runner_lookahead_row()

	# Проверка падения с обрыва снизу (до спавна монет, чтобы BFS считался от живой позиции игрока!)
	if _player_cell.y >= _board_size:
		if _try_consume_shield(Loc.tr_pair("ЩИТ! +2р", "SHIELD! +2r")):
			var rescue_y: int = _board_size - 3
			var rescue_cell: Vector2i = _find_nearest_safe_runner_cell(_player_cell.x, rescue_y)
			_player_cell = rescue_cell
		else:
			_player_cell.y = _board_size - 1
			_sync_phantom_visuals()
			board_view.set_runner_state(true, _pit_cells, 1.0, _runner_world_scroll, _runner_next_walls, _runner_next_pits)
			_trigger_game_over([], Loc.tr_pair("Упал с обрыва! Пройдено: %dм", "Fell off the cliff! Distance: %dm") % _runner_rows_traveled)
			return

	_ensure_runner_coins(true, mini(GUARANTEED_COIN_REACH_MOVES, maxi(_moves_left_for_coin, 1)))

	if _runner_rows_traveled > _settings.max_runner_meters:
		_settings.max_runner_meters = _runner_rows_traveled
	if _runner_rows_traveled >= 500:
		_try_unlock_achievement("runner_500")
	_update_atmosphere()

	if not _is_duel and _artifact == null and _runner_rows_traveled >= _runner_next_rune_row:
		_spawn_runner_artifact_in_row(0)
		_runner_next_rune_row = _runner_rows_traveled + 16

	if not _is_duel and _phantom == null and _runner_rows_traveled >= _runner_next_enemy_row:
		_spawn_runner_enemy_in_row(0)
		_runner_next_enemy_row = _runner_rows_traveled + 18

	var post_prog: float = clampf(_runner_scroll_accum / maxf(RunnerDirector.get_row_interval(_runner_rows_traveled), 0.05), 0.0, 1.0)
	_sfx.set_battle_intensity(lerpf(1.0, 1.06, clampf(float(_runner_rows_traveled) / 100.0, 0.0, 1.0)))
	_sync_phantom_visuals()
	board_view.set_runner_state(true, _pit_cells, post_prog, _runner_world_scroll, _runner_next_walls, _runner_next_pits)
	_refresh_state(false)
	_send_duel_snapshot()


func _shift_cells_down(cells: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in cells:
		var nc: Vector2i = Vector2i(c.x, c.y + 1)
		if nc.y < _board_size:
			out.append(nc)
	return out


func _find_nearest_safe_runner_cell(pref_x: int, target_y: int) -> Vector2i:
	var blocked: Array[Vector2i] = _get_blocked_cells()
	var best_cell: Vector2i = Vector2i(clampi(pref_x, 0, _board_size - 1), target_y)
	var best_dist: int = 999
	for x: int in range(_board_size):
		var c: Vector2i = Vector2i(x, target_y)
		if not blocked.has(c) and (_phantom == null or _phantom.cell != c):
			var d: int = absi(x - pref_x)
			if d < best_dist:
				best_dist = d
				best_cell = c
	if best_dist == 999:
		# Расчищаем точку спасения на крайний случай
		_wall_cells.erase(best_cell)
		_pit_cells.erase(best_cell)
	return best_cell


func _get_open_cells_in_row(y: int) -> Array[Vector2i]:
	var blocked: Array[Vector2i] = _get_blocked_cells()
	var open: Array[Vector2i] = []
	for x: int in range(_board_size):
		var c: Vector2i = Vector2i(x, y)
		if c == _player_cell or blocked.has(c) or _find_coin_index(c) != -1:
			continue
		if _artifact != null and _artifact.cell == c:
			continue
		if _phantom != null and _phantom.cell == c:
			continue
		open.append(c)
	return open


func _has_reachable_coin(max_moves: int, blocked: Array[Vector2i]) -> bool:
	if _coins.is_empty():
		return false
	var dist_from_player: Dictionary = ChessRules.build_distance_map(
		{_player_cell: 0},
		blocked,
		_board_size,
		maxi(max_moves - 1, 0)
	)
	for coin: CoinData in _coins:
		if ChessRules.can_collect_within_moves(
			dist_from_player,
			coin.cell,
			coin.target_piece,
			blocked,
			_board_size,
			max_moves
		):
			return true
	return false


func _ensure_runner_coins(prefer_top: bool, target_budget: int) -> void:
	while _coins.size() > TARGET_COIN_COUNT:
		_coins.pop_back()

	var reach_budget: int = clampi(target_budget, 1, MAX_MOVES_WITHOUT_COIN_RUNNER)
	var blocked: Array[Vector2i] = _get_blocked_cells()

	# Убираем монеты, которые после сдвига дороги стали полностью недостижимы даже за 7 ходов.
	var dist_max: Dictionary = ChessRules.build_distance_map(
		{_player_cell: 0},
		blocked,
		_board_size,
		MAX_MOVES_WITHOUT_COIN_RUNNER - 1
	)
	var ci: int = _coins.size() - 1
	while ci >= 0:
		var coin: CoinData = _coins[ci]
		if not ChessRules.can_collect_within_moves(
			dist_max,
			coin.cell,
			coin.target_piece,
			blocked,
			_board_size,
			MAX_MOVES_WITHOUT_COIN_RUNNER
		):
			_coins.remove_at(ci)
		ci -= 1

	# Если на экране всё ещё 2 монеты, но ни до одной нет маршрута за гарантированные 4 хода —
	# убираем самую нижнюю, чтобы заменить её гарантированно достижимой.
	if _coins.size() >= TARGET_COIN_COUNT and not _has_reachable_coin(GUARANTEED_COIN_REACH_MOVES, blocked):
		var lowest_idx: int = 0
		for i: int in range(1, _coins.size()):
			if _coins[i].cell.y > _coins[lowest_idx].cell.y:
				lowest_idx = i
		_coins.remove_at(lowest_idx)

	# Строго не более TARGET_COIN_COUNT (2) монет, с гарантией хотя бы одного пути сбора.
	while _coins.size() < TARGET_COIN_COUNT:
		var spawned: bool = _spawn_reachable_runner_coin(prefer_top, reach_budget, blocked)
		if not spawned and reach_budget < GUARANTEED_COIN_REACH_MOVES:
			spawned = _spawn_reachable_runner_coin(false, GUARANTEED_COIN_REACH_MOVES, blocked)
		if not spawned and GUARANTEED_COIN_REACH_MOVES < MAX_MOVES_WITHOUT_COIN_RUNNER:
			spawned = _spawn_reachable_runner_coin(false, MAX_MOVES_WITHOUT_COIN_RUNNER, blocked)
		if not spawned:
			break


func _spawn_reachable_runner_coin(
	prefer_top: bool,
	max_moves: int,
	blocked: Array[Vector2i]
) -> bool:
	if _coins.size() >= TARGET_COIN_COUNT:
		return false

	var dist_from_player: Dictionary = ChessRules.build_distance_map(
		{_player_cell: 0},
		blocked,
		_board_size,
		maxi(max_moves - 1, 0)
	)

	var piece_order: Array[ChessRules.PieceType] = [_pick_coin_piece()]
	for p: ChessRules.PieceType in ChessRules.ALL_PIECES:
		if not piece_order.has(p):
			piece_order.append(p)

	var row_tiers: Array = []
	if prefer_top:
		var t0: Array[int] = [0]
		var t1: Array[int] = [1, 2]
		var t2: Array[int] = []
		for y: int in range(3, _board_size - 1):
			t2.append(y)
		var t3: Array[int] = [_board_size - 1]
		row_tiers = [t0, t1, t2, t3]
	else:
		var t0: Array[int] = [1, 2, 3, 4]
		var t1: Array[int] = [0]
		for y: int in range(5, _board_size - 1):
			t1.append(y)
		var t2: Array[int] = [_board_size - 1]
		row_tiers = [t0, t1, t2]

	for tier_variant: Variant in row_tiers:
		var rows: Array[int] = tier_variant as Array[int]
		for piece: ChessRules.PieceType in piece_order:
			var valid_cells: Array[Vector2i] = []
			for y: int in rows:
				if y < 0 or y >= _board_size:
					continue
				for c: Vector2i in _get_open_cells_in_row(y):
					if ChessRules.can_collect_within_moves(
						dist_from_player,
						c,
						piece,
						blocked,
						_board_size,
						max_moves
					):
						valid_cells.append(c)
			if not valid_cells.is_empty():
				var chosen: Vector2i = valid_cells[_rng.randi_range(0, valid_cells.size() - 1)]
				_coins.append(CoinData.new(chosen, piece))
				return true

	return false


func _spawn_runner_artifact_in_row(y: int) -> void:
	var open: Array[Vector2i] = _get_open_cells_in_row(y)
	if open.is_empty():
		return
	var pool: Array[ArtifactData.ArtifactType] = []
	for t: ArtifactData.ArtifactType in ArtifactData.ALL_TYPES:
		if t == ArtifactData.ArtifactType.SHIELD and _has_shield:
			continue
		pool.append(t)
	if pool.is_empty():
		pool.append(ArtifactData.ArtifactType.TELEPORT)
	var chosen: Vector2i = open[_rng.randi_range(0, open.size() - 1)]
	var chosen_type: ArtifactData.ArtifactType = pool[_rng.randi_range(0, pool.size() - 1)]
	_artifact = ArtifactData.new(chosen, chosen_type, 12)


func _spawn_runner_enemy_in_row(y: int) -> void:
	var open: Array[Vector2i] = _get_open_cells_in_row(y)
	if open.is_empty():
		return
	var chosen: Vector2i = open[_rng.randi_range(0, open.size() - 1)]
	var types: Array[PhantomEnemy.EnemyType] = [
		PhantomEnemy.EnemyType.ROOK,
		PhantomEnemy.EnemyType.BISHOP,
		PhantomEnemy.EnemyType.KNIGHT,
	]
	var chosen_type: PhantomEnemy.EnemyType = types[_rng.randi_range(0, types.size() - 1)]
	var dur: float = RunnerDirector.get_warning_duration(_runner_rows_traveled)
	_phantom = PhantomEnemy.new(chosen, chosen_type, dur)
	_phantom.compute_attack_cells(_get_blocked_cells(), _board_size)
	_sync_phantom_visuals()
	board_view.spawn_sparks(chosen, PhantomEnemy.get_enemy_color(chosen_type), 14)
	board_view.spawn_score_popup(chosen, Loc.tr_pair("СТРАЖ!", "GUARD!"), PhantomEnemy.get_enemy_color(chosen_type))
	_sfx.play_enemy_spawn()


func _spawn_rolling_wave() -> void:
	_warning_cells.clear()
	_echo_cells.clear()
	board_view.set_echo_preview([])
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
	var wave_telegraph: float = maxf(_active_wave.telegraph_duration, WaveAttack.MIN_TELEGRAPH_DURATION)
	_current_warning_duration = wave_telegraph
	_hazard_timer = wave_telegraph
	board_view.set_wave_visuals(
		_active_wave.get_upcoming_cells(1),
		_active_wave.get_step_cells(0),
		[],
		[],
		_active_wave.direction
	)
	_refresh_state(true)
	_send_duel_snapshot()


func _advance_rolling_wave() -> void:
	if _active_wave == null:
		_hazard_phase = HazardPhase.COOLDOWN
		_hazard_timer = HAZARD_COOLDOWN_DURATION
		return

	_wave_step_index += 1
	if _wave_step_index >= _active_wave.step_count():
		_clear_active_wave()
		_hazard_phase = HazardPhase.COOLDOWN
		_hazard_timer = RunnerDirector.RUNNER_HAZARD_COOLDOWN if _is_runner else (BOSS_HAZARD_COOLDOWN_DURATION if _is_king_active() else HAZARD_COOLDOWN_DURATION)
		_refresh_state(false)
		_send_duel_snapshot()
		return

	var burning: Array[Vector2i] = _active_wave.get_step_cells(_wave_step_index)
	var next_step: Array[Vector2i] = _active_wave.get_step_cells(_wave_step_index + 1)
	var trail: Array[Vector2i] = _active_wave.get_step_cells(_wave_step_index - 1)
	var upcoming: Array[Vector2i] = _active_wave.get_upcoming_cells(_wave_step_index + 2)

	_wave_burning_cells = burning
	board_view.set_wave_visuals(upcoming, next_step, burning, trail, _active_wave.direction)

	if burning.has(_player_cell):
		if _try_consume_shield(Loc.tr_pair("ЩИТ!", "SHIELD!")):
			_clear_active_wave()
			_hazard_phase = HazardPhase.COOLDOWN
			_hazard_timer = 0.65
			_refresh_state(false)
			_send_duel_snapshot()
			return
		_trigger_game_over(burning, Loc.tr_pair("Накрыло волновой атакой!", "Hit by a flame wave!"))
		return

	_sfx.play_wave_tick(_wave_step_index)
	if _settings.screen_shake and _wave_step_index == 0:
		board_view.trigger_shake(2.5, 0.12)

	_hazard_timer = maxf(_active_wave.step_interval, WaveAttack.MIN_STEP_INTERVAL)
	danger_bar.value = float(_wave_step_index + 1) / float(maxi(_active_wave.step_count(), 1))
	_update_timer_label()
	_send_duel_snapshot()


func _spawn_warning_wave() -> void:
	_clear_active_wave()
	_echo_cells.clear()
	var moves_budget: int = mini(GUARANTEED_COIN_REACH_MOVES, _moves_left_for_coin)
	var boss_active: bool = _is_king_active()
	var extra_danger: Array[Vector2i] = _get_phantom_danger_cells()
	_warning_cells = HazardDirector.generate_warnings(
		_rng,
		_player_cell,
		_current_piece,
		_wall_cells,
		_coins,
		moves_budget,
		_score,
		_board_size,
		_is_blitz,
		extra_danger,
		boss_active
	)
	if HazardDirector.should_attach_echo(_rng, _score, _is_blitz, boss_active):
		_echo_cells = HazardDirector.build_echo_cells(_rng, _warning_cells, _wall_cells, _board_size)
	board_view.set_echo_preview(_echo_cells)
	_current_warning_duration = HazardDirector.get_warning_duration(_score, _is_blitz)
	_hazard_phase = HazardPhase.WARNING
	_hazard_timer = _current_warning_duration
	_refresh_state(true)
	_send_duel_snapshot()


func _resolve_hazard_strike() -> void:
	var strike_cells: Array[Vector2i] = _warning_cells.duplicate()
	_warning_cells.clear()

	if strike_cells.has(_player_cell):
		if _try_consume_shield(Loc.tr_pair("ЩИТ!", "SHIELD!")):
			board_view.flash_strike(strike_cells, false)
			_echo_cells.clear()
			board_view.set_echo_preview([])
			_hazard_phase = HazardPhase.COOLDOWN
			_hazard_timer = 0.65
			_refresh_state(false)
			_send_duel_snapshot()
			return
		_echo_cells.clear()
		board_view.set_echo_preview([])
		_trigger_game_over(strike_cells, Loc.tr_pair("Попал под красный удар!", "Struck by a crimson trap!"))
		return

	_sfx.play_strike()
	if _settings.screen_shake:
		board_view.trigger_shake(4.5, 0.18)
	board_view.flash_strike(strike_cells, false)

	if not _echo_cells.is_empty():
		# Эхо-удар: вторая волна через 0.65с на смещённых клетках!
		_warning_cells = _echo_cells.duplicate()
		_echo_cells.clear()
		board_view.set_echo_preview([])
		_current_warning_duration = ECHO_SECOND_STRIKE_DURATION
		_hazard_phase = HazardPhase.WARNING
		_hazard_timer = ECHO_SECOND_STRIKE_DURATION
		_refresh_state(false)
		_send_duel_snapshot()
		return

	_hazard_phase = HazardPhase.COOLDOWN
	_hazard_timer = RunnerDirector.RUNNER_HAZARD_COOLDOWN if _is_runner else (BOSS_HAZARD_COOLDOWN_DURATION if _is_king_active() else HAZARD_COOLDOWN_DURATION)
	_refresh_state(false)
	_send_duel_snapshot()


# ==================== ПРИЗРАЧНЫЕ ВРАЖЕСКИЕ ФИГУРЫ И БОСС «ЧЁРНЫЙ КОРОЛЬ» ====================

func _is_king_active() -> bool:
	return _phantom != null and _phantom.enemy_type == PhantomEnemy.EnemyType.KING


func _get_phantom_danger_cells() -> Array[Vector2i]:
	var danger: Array[Vector2i] = []
	if _phantom != null:
		danger = _phantom.get_all_danger_cells()
	if not _king_wave_steps.is_empty():
		var start_i: int = maxi(_king_wave_idx, 0)
		for i: int in range(start_i, _king_wave_steps.size()):
			var kc: Vector2i = _king_wave_steps[i]
			if not danger.has(kc):
				danger.append(kc)
	return danger


func _start_king_landing_wave(neighbors: Array[Vector2i]) -> void:
	_king_wave_steps = neighbors.duplicate()
	_king_wave_idx = -1
	_king_wave_timer = 0.0
	if _king_wave_steps.is_empty():
		board_view.set_king_wave_visuals([], [], [])
		return
	_advance_king_landing_wave()


func _advance_king_landing_wave() -> void:
	_king_wave_idx += 1
	if _king_wave_idx >= _king_wave_steps.size():
		_clear_king_landing_wave()
		return

	var burning: Array[Vector2i] = [_king_wave_steps[_king_wave_idx]]
	var next_c: Array[Vector2i] = []
	if _king_wave_idx + 1 < _king_wave_steps.size():
		next_c.append(_king_wave_steps[_king_wave_idx + 1])
	var trail_c: Array[Vector2i] = []
	if _king_wave_idx - 1 >= 0:
		trail_c.append(_king_wave_steps[_king_wave_idx - 1])
	board_view.set_king_wave_visuals(burning, next_c, trail_c)

	if burning.has(_player_cell):
		if _try_consume_shield(Loc.tr_pair("ЩИТ!", "SHIELD!")):
			_clear_king_landing_wave()
			_refresh_state(false)
			return
		_trigger_game_over(burning, Loc.tr_pair("Накрыло волной Чёрного Короля!", "Hit by the Black King's shockwave!"))
		return

	_sfx.play_wave_tick(_king_wave_idx)
	_king_wave_timer = PhantomEnemy.KING_WAVE_STEP_INTERVAL


func _clear_king_landing_wave() -> void:
	_king_wave_steps.clear()
	_king_wave_idx = -1
	_king_wave_timer = 0.0
	board_view.set_king_wave_visuals([], [], [])


func _sync_phantom_visuals() -> void:
	if _phantom == null:
		board_view.set_phantom_visuals(false, Vector2i(-1, -1), PhantomEnemy.EnemyType.ROOK, [], 0.0, 1, 1)
		board_view.set_king_special_visuals(0, [], Vector2i(-1, -1), [])
	else:
		board_view.set_phantom_visuals(
			true,
			_phantom.cell,
			_phantom.enemy_type,
			_phantom.attack_cells,
			_phantom.get_progress(),
			_phantom.hp,
			_phantom.max_hp
		)
		if _phantom.enemy_type == PhantomEnemy.EnemyType.KING:
			board_view.set_king_special_visuals(
				int(_phantom.king_phase),
				_phantom.king_special_cells,
				_phantom.king_special_landing,
				_phantom.king_landing_neighbors
			)
		else:
			board_view.set_king_special_visuals(0, [], Vector2i(-1, -1), [])


func _check_king_boss_spawn() -> void:
	if _is_runner or _is_duel:
		return
	if _score < _next_king_score:
		return
	_next_king_score += KING_SCORE_STEP
	_spawn_black_king()


func _spawn_black_king() -> void:
	var candidates: Array[Vector2i] = []
	var fallback: Array[Vector2i] = []
	for y: int in range(_board_size):
		for x: int in range(_board_size):
			var c: Vector2i = Vector2i(x, y)
			if c == _player_cell or _wall_cells.has(c) or _find_coin_index(c) != -1:
				continue
			if _artifact != null and _artifact.cell == c:
				continue
			var d: int = absi(c.x - _player_cell.x) + absi(c.y - _player_cell.y)
			if d >= 3:
				candidates.append(c)
			elif d >= 2:
				fallback.append(c)

	var pool: Array[Vector2i] = candidates if not candidates.is_empty() else fallback
	if pool.is_empty():
		return

	var chosen_cell: Vector2i = pool[_rng.randi_range(0, pool.size() - 1)]
	_phantom = PhantomEnemy.new(chosen_cell, PhantomEnemy.EnemyType.KING, PhantomEnemy.KING_STEP_INTERVAL)
	_phantom.compute_attack_cells(_get_blocked_cells(), _board_size)
	_sync_phantom_visuals()
	_sfx.play_enemy_spawn()
	if _settings.screen_shake:
		board_view.trigger_shake(5.0, 0.24)
	board_view.spawn_sparks(chosen_cell, PhantomEnemy.get_enemy_color(PhantomEnemy.EnemyType.KING), 24)
	board_view.show_arena_banner(
		Loc.tr_pair("ЧЁРНЫЙ КОРОЛЬ!", "BLACK KING!"),
		Loc.tr_pair("Босс 3 HP • 0.65с • Усиленный удар раз в 8с!", "3 HP Boss • 0.65s • Enhanced strike every 8s!")
	)


func _try_kill_phantom_at_player() -> bool:
	if _phantom == null or _phantom.cell != _player_cell:
		return false

	# Мини-босс Чёрный Король (3 HP): при 1-м и 2-м ударе телепортируется + вспышка +2 хода!
	if _phantom.enemy_type == PhantomEnemy.EnemyType.KING and _phantom.hp > 1:
		_phantom.hp -= 1
		_phantom.reset_king_special_on_hit()
		_clear_king_landing_wave()
		_moves_left_for_coin = mini(_moves_left_for_coin + 2, _get_max_moves_without_coin())
		_hitstop_timer = 0.055
		_sfx.play_king_hit()
		_vibrate(48)
		if _settings.screen_shake:
			board_view.trigger_shake(5.5, 0.18)
		var old_burst: Array[Vector2i] = _phantom.attack_cells.duplicate()
		board_view.flash_strike(old_burst, false)
		board_view.spawn_obsidian_shards(_player_cell, 14)
		board_view.spawn_sparks(_player_cell, Color(1.0, 0.78, 0.24, 1.0), 14)
		board_view.spawn_score_popup(
			_player_cell,
			Loc.tr_pair("HP %d/%d +2х!", "HP %d/%d +2m!") % [_phantom.hp, _phantom.max_hp],
			Color(1.0, 0.78, 0.24, 1.0)
		)
		# Телепортация Короля на безопасную дальнюю клетку
		var tp_far: Array[Vector2i] = []
		var tp_any: Array[Vector2i] = []
		var blocked: Array[Vector2i] = _get_blocked_cells()
		for y: int in range(_board_size):
			for x: int in range(_board_size):
				var c: Vector2i = Vector2i(x, y)
				if c == _player_cell or blocked.has(c) or _find_coin_index(c) != -1:
					continue
				if _artifact != null and _artifact.cell == c:
					continue
				tp_any.append(c)
				if absi(c.x - _player_cell.x) + absi(c.y - _player_cell.y) >= 3:
					tp_far.append(c)
		var tp_pool: Array[Vector2i] = tp_far if not tp_far.is_empty() else tp_any
		if not tp_pool.is_empty():
			_phantom.cell = tp_pool[_rng.randi_range(0, tp_pool.size() - 1)]
		_phantom.attack_duration = PhantomEnemy.KING_STEP_INTERVAL
		_phantom.attack_timer = PhantomEnemy.KING_STEP_INTERVAL
		_phantom.compute_attack_cells(blocked, _board_size)
		_sync_phantom_visuals()
		return true

	var killed_type: PhantomEnemy.EnemyType = _phantom.enemy_type
	var reward: int = _phantom.get_kill_reward()
	var col: Color = Color(1.0, 0.84, 0.28, 1.0)
	_score += reward
	_moves_left_for_coin = mini(_moves_left_for_coin + 2, _get_max_moves_without_coin())
	_check_and_save_best_score()
	_check_score_based_board_achievements()
	_update_atmosphere()

	_phantom = null
	_phantom_respawn_timer = PHANTOM_RESPAWN_COOLDOWN
	_clear_king_landing_wave()
	_sync_phantom_visuals()

	_hitstop_timer = 0.055
	_sfx.play_enemy_kill()
	_vibrate(50)
	if _settings.screen_shake:
		board_view.trigger_shake(6.2 if killed_type == PhantomEnemy.EnemyType.KING else 4.8, 0.20)
	board_view.spawn_obsidian_shards(_player_cell, 24 if killed_type == PhantomEnemy.EnemyType.KING else 18)
	board_view.spawn_sparks(_player_cell, col, 16 if killed_type == PhantomEnemy.EnemyType.KING else 10)
	board_view.spawn_score_popup(_player_cell, Loc.tr_pair("+%d +2х!", "+%d +2m!") % reward, col)

	if killed_type == PhantomEnemy.EnemyType.QUEEN:
		_run_queens_killed += 1
		_try_unlock_achievement("kill_queen")
		if _run_queens_killed >= 3:
			_try_unlock_achievement("shadow_hunter")
	elif killed_type == PhantomEnemy.EnemyType.KING:
		_run_kings_killed += 1
		_sfx.play_expand()
		_spawn_guaranteed_artifact()
		board_view.show_arena_banner(
			Loc.tr_pair("КОРОЛЬ ПОВЕРЖЕН!", "KING SLAIN!"),
			Loc.tr_pair("+100 очк. + Руна в награду!", "+100 pts + Bonus Rune!")
		)
		_try_unlock_achievement("kill_king")
	_check_score_based_board_achievements()

	# Дуэль: Пинг-понг врагов! При убийстве враг (случайного типа, кроме Короля) спавнится у соперника!
	if _is_duel and _opponent_alive:
		var non_king: Array[PhantomEnemy.EnemyType] = PhantomEnemy.get_non_king_spawn_types()
		var next_type: PhantomEnemy.EnemyType = non_king[_rng.randi_range(0, non_king.size() - 1)]
		if _duel_is_host:
			_duel_enemy_owner = "guest"
		_duel.send_duel_event("enemy_transfer", {"enemy_type": int(next_type)})
		board_view.spawn_score_popup(_player_cell + Vector2i(0, -1), Loc.tr_pair("ВРАГ → СОПЕРНИКУ!", "SENT TO RIVAL!"), Color(1.0, 0.42, 0.36, 1.0))

	if not _is_runner:
		_check_king_boss_spawn()
	return true


func _try_spawn_phantom() -> void:
	if _phantom != null:
		return
	var types: Array[PhantomEnemy.EnemyType] = PhantomEnemy.get_non_king_spawn_types()
	var chosen_type: PhantomEnemy.EnemyType = types[_rng.randi_range(0, types.size() - 1)]
	_spawn_specific_phantom(chosen_type, Loc.tr_pair("ВРАГ!", "ENEMY!"))


func _spawn_specific_phantom(chosen_type: PhantomEnemy.EnemyType, popup_text: String) -> void:
	var blocked: Array[Vector2i] = _get_blocked_cells()
	if chosen_type == PhantomEnemy.EnemyType.PAWN:
		var clear_cols: Array[int] = _find_clear_pawn_columns()
		if not clear_cols.is_empty():
			var col_x: int = clear_cols[_rng.randi_range(0, clear_cols.size() - 1)]
			var spawn_cell: Vector2i = Vector2i(col_x, _board_size - 1)
			_phantom = PhantomEnemy.new(spawn_cell, PhantomEnemy.EnemyType.PAWN, PhantomEnemy.PAWN_STEP_INTERVAL)
			_phantom.compute_attack_cells(blocked, _board_size)
			_sync_phantom_visuals()
			board_view.spawn_sparks(spawn_cell, PhantomEnemy.get_enemy_color(PhantomEnemy.EnemyType.PAWN), 14)
			board_view.spawn_score_popup(spawn_cell, Loc.tr_pair("ПЕШКА!", "PAWN!"), PhantomEnemy.get_enemy_color(PhantomEnemy.EnemyType.PAWN))
			_sfx.play_enemy_spawn()
			_send_duel_snapshot()
			return
		var alt: Array[PhantomEnemy.EnemyType] = [
			PhantomEnemy.EnemyType.ROOK,
			PhantomEnemy.EnemyType.BISHOP,
			PhantomEnemy.EnemyType.KNIGHT,
		]
		chosen_type = alt[_rng.randi_range(0, alt.size() - 1)]

	var candidates: Array[Vector2i] = []
	for y: int in range(_board_size):
		for x: int in range(_board_size):
			var c: Vector2i = Vector2i(x, y)
			if c == _player_cell or blocked.has(c) or _find_coin_index(c) != -1:
				continue
			if _artifact != null and _artifact.cell == c:
				continue
			if absi(c.x - _player_cell.x) + absi(c.y - _player_cell.y) < 3:
				continue
			candidates.append(c)

	if candidates.is_empty():
		_phantom_respawn_timer = 2.0
		return

	var chosen_cell: Vector2i = candidates[_rng.randi_range(0, candidates.size() - 1)]
	var dur: float = RunnerDirector.get_warning_duration(_runner_rows_traveled) if _is_runner else HazardDirector.get_warning_duration(_score, _is_blitz)
	_phantom = PhantomEnemy.new(chosen_cell, chosen_type, dur)
	_phantom.compute_attack_cells(blocked, _board_size)
	_sync_phantom_visuals()
	board_view.spawn_sparks(chosen_cell, PhantomEnemy.get_enemy_color(chosen_type), 16)
	board_view.spawn_score_popup(chosen_cell, popup_text, PhantomEnemy.get_enemy_color(chosen_type))
	_sfx.play_enemy_spawn()
	_send_duel_snapshot()


func _find_clear_pawn_columns() -> Array[int]:
	var cols: Array[int] = []
	for x: int in range(_board_size):
		var has_wall: bool = false
		for y: int in range(_board_size):
			if _wall_cells.has(Vector2i(x, y)):
				has_wall = true
				break
		if has_wall:
			continue
		var bottom: Vector2i = Vector2i(x, _board_size - 1)
		if bottom == _player_cell or _find_coin_index(bottom) != -1:
			continue
		if _artifact != null and _artifact.cell == bottom:
			continue
		cols.append(x)
	return cols


func _resolve_phantom_turn() -> void:
	if _phantom == null:
		return

	# Особая машина состояний Чёрного Короля (Усиленная атака раз в 8с: подготовка 1.3с -> удар + волна -> отдых 1.0с)
	if _phantom.enemy_type == PhantomEnemy.EnemyType.KING:
		if _phantom.king_phase == PhantomEnemy.KingPhase.SPECIAL_WINDUP:
			var sp_cells: Array[Vector2i] = _phantom.king_special_cells.duplicate()
			var landing: Vector2i = _phantom.king_special_landing
			var wave_nb: Array[Vector2i] = _phantom.king_landing_neighbors.duplicate()
			if sp_cells.has(_player_cell):
				if _try_consume_shield(Loc.tr_pair("ЩИТ!", "SHIELD!")):
					board_view.flash_strike(sp_cells, false)
					_phantom.enter_king_recovery()
					_sync_phantom_visuals()
					_refresh_state(false)
					return
				_trigger_game_over(sp_cells, Loc.tr_pair("Сражён усиленным ударом Короля!", "Struck by the King's special attack!"))
				return
			_sfx.play_strike()
			board_view.flash_strike(sp_cells, false)
			if _settings.screen_shake:
				board_view.trigger_shake(5.2, 0.20)
			if ChessRules.is_inside_board(landing, _board_size):
				_phantom.cell = landing
			_phantom.enter_king_recovery()
			_start_king_landing_wave(wave_nb)
			if _app_state != AppState.PLAYING:
				return
			board_view.spawn_score_popup(_phantom.cell, Loc.tr_pair("УЯЗВИМ 1с!", "OPEN 1s!"), Color(0.45, 0.94, 1.0, 1.0))
			_sync_phantom_visuals()
			_refresh_state(false)
			return

		if _phantom.king_phase == PhantomEnemy.KingPhase.SPECIAL_RECOVERY:
			_phantom.exit_king_recovery(_get_blocked_cells(), _board_size)
			_sync_phantom_visuals()
			_refresh_state(false)
			return

		if _phantom.king_special_cooldown <= 0.0:
			var blocked_sp: Array[Vector2i] = []
			for coin: CoinData in _coins:
				blocked_sp.append(coin.cell)
			if _artifact != null:
				blocked_sp.append(_artifact.cell)
			var ext_danger: Array[Vector2i] = _warning_cells.duplicate()
			for wc: Vector2i in _wave_burning_cells:
				if not ext_danger.has(wc):
					ext_danger.append(wc)
			if _active_wave != null and _hazard_phase == HazardPhase.WAVE_ROLLING:
				for nc: Vector2i in _active_wave.get_step_cells(_wave_step_index + 1):
					if not ext_danger.has(nc):
						ext_danger.append(nc)
			if _phantom.begin_king_special(_get_blocked_cells(), blocked_sp, _player_cell, _board_size, ext_danger, _rng):
				_sfx.play_enemy_spawn()
				board_view.spawn_sparks(_phantom.cell, Color(1.0, 0.72, 0.20, 1.0), 18)
				var form_lbl: String = ""
				match _phantom.king_special_piece:
					ChessRules.PieceType.ROOK:
						form_lbl = Loc.tr_pair("УДАР ЛАДЬИ!", "ROOK STRIKE!")
					ChessRules.PieceType.BISHOP:
						form_lbl = Loc.tr_pair("УДАР СЛОНА!", "BISHOP STRIKE!")
					_:
						form_lbl = Loc.tr_pair("УДАР КОНЯ!", "KNIGHT LEAP!")
				board_view.spawn_score_popup(_phantom.cell, form_lbl, Color(1.0, 0.84, 0.28, 1.0))
				_sync_phantom_visuals()
				_refresh_state(false)
				return

	# Настоящий шахматный ход и взятие: если игрок стоит под боем — фигура ПЕРЕХОДИТ на клетку игрока и рубит его!
	if _phantom.can_capture_cell(_player_cell):
		if _try_consume_shield(Loc.tr_pair("ЩИТ!", "SHIELD!")):
			_reset_phantom_timer()
			_sync_phantom_visuals()
			_refresh_state(false)
			_send_duel_snapshot()
			return
		var capture_cell: Vector2i = _player_cell
		_phantom.cell = capture_cell
		_phantom.attack_cells.clear()
		_sync_phantom_visuals()
		var cap_cells: Array[Vector2i] = [capture_cell]
		_trigger_game_over(cap_cells, Loc.tr_pair("Срублен: %s!", "Captured by: %s!") % PhantomEnemy.get_enemy_name(_phantom.enemy_type))
		return

	var blocked: Array[Vector2i] = []
	for coin: CoinData in _coins:
		blocked.append(coin.cell)
	if _artifact != null:
		blocked.append(_artifact.cell)

	var prev_cell: Vector2i = _phantom.cell
	var next_cell: Vector2i = _phantom.pick_next_move_cell(_get_blocked_cells(), blocked, _player_cell, _board_size, _rng)
	_phantom.cell = next_cell

	if next_cell != prev_cell:
		match _phantom.enemy_type:
			PhantomEnemy.EnemyType.KNIGHT:
				_sfx.play_move(ChessRules.PieceType.KNIGHT)
			PhantomEnemy.EnemyType.BISHOP:
				_sfx.play_move(ChessRules.PieceType.BISHOP)
			PhantomEnemy.EnemyType.PAWN:
				_sfx.play_wave_tick(1)
			_:
				_sfx.play_move(ChessRules.PieceType.ROOK)

	if _phantom.enemy_type == PhantomEnemy.EnemyType.PAWN and _phantom.cell.y == 0:
		# Превращение Пешки в Чёрного Ферзя на верхней грани!
		_phantom.enemy_type = PhantomEnemy.EnemyType.QUEEN
		_phantom.attack_duration = PhantomEnemy.QUEEN_ATTACK_INTERVAL
		_phantom.attack_timer = PhantomEnemy.QUEEN_ATTACK_INTERVAL
		_sfx.play_pawn_promote()
		_vibrate(50)
		board_view.spawn_sparks(_phantom.cell, Color(1.0, 0.24, 0.56, 1.0), 22)
		board_view.show_arena_banner(
			Loc.tr_pair("ПЕШКА → ФЕРЗЬ!", "PAWN → QUEEN!"),
			Loc.tr_pair("Ходит каждые 0.8с — сруби её!", "Moves every 0.8s — capture it!")
		)
	else:
		_reset_phantom_timer()

	_phantom.compute_attack_cells(_get_blocked_cells(), _board_size)
	_sync_phantom_visuals()
	_refresh_state(false)
	_send_duel_snapshot()


func _reset_phantom_timer() -> void:
	if _phantom == null:
		return
	var next_dur: float = RunnerDirector.get_warning_duration(_runner_rows_traveled) if _is_runner else HazardDirector.get_warning_duration(_score, _is_blitz)
	if _phantom.enemy_type == PhantomEnemy.EnemyType.PAWN:
		next_dur = PhantomEnemy.PAWN_STEP_INTERVAL
	elif _phantom.enemy_type == PhantomEnemy.EnemyType.QUEEN:
		next_dur = PhantomEnemy.QUEEN_ATTACK_INTERVAL
	elif _phantom.enemy_type == PhantomEnemy.EnemyType.KING:
		next_dur = PhantomEnemy.KING_STEP_INTERVAL
	_phantom.attack_duration = next_dur
	_phantom.attack_timer = next_dur


func _trigger_game_over(lethal_cells: Array[Vector2i], reason: String) -> void:
	_app_state = AppState.GAME_OVER
	_sfx.set_low_moves_heartbeat(false)
	_check_and_save_best_score()
	var new_daily_record: bool = false
	var mode_tag: String = "Забег" if _is_runner else ("Блиц" if _is_blitz else ("День" if _is_daily else "Классика"))
	if not _is_duel:
		if _is_daily:
			new_daily_record = _settings.record_daily_run(_score)
		_settings.record_run(_score, mode_tag, _max_combo, _board_size, _coins_collected)
	_sfx.play_game_over()
	_vibrate(110)
	_sfx.set_music_ducked(true)
	if _settings.screen_shake:
		board_view.trigger_shake(8.5, 0.30)
	board_view.spawn_sparks(_player_cell, Color(1.0, 0.32, 0.28, 1.0), 18)
	if not lethal_cells.is_empty():
		board_view.flash_strike(lethal_cells, true)

	if _is_duel:
		_self_alive = false
		_self_death_reason = reason
		_send_duel_snapshot()
		_duel.send_dead(_score, reason)
		if _opponent_alive:
			# Соперник ещё играет — переходим в режим ожидания и смотрим его окно!
			_app_state = AppState.DUEL_SPECTATING
			spectate_score_label.text = Loc.tr_pair("Твой счёт: %d", "Your score: %d") % _score
			spectate_hint_label.text = Loc.tr_pair(
				"%s\n\nЖдём финала соперника...\n(окно справа сверху)",
				"%s\n\nWaiting for rival to finish...\n(top-right preview)"
			) % reason
			duel_spectate_overlay.visible = true
			_refresh_state(false)
			_update_overlays()
		else:
			_finalize_duel_result()
		return

	_refresh_state(false)
	game_over_reason_label.text = reason
	if _is_daily:
		game_over_score_label.text = Loc.tr_pair(
			"Счёт: %d | День: %d | Серия: %dд",
			"Score: %d | Daily: %d | Streak: %dd"
		) % [_score, _settings.get_today_best_score(), _settings.get_active_daily_streak()]
	else:
		game_over_score_label.text = Loc.tr_pair("Счёт: %d | Рекорд: %d", "Score: %d | Best: %d") % [_score, _settings.best_score]
	var max_combo_text: String = "x%d" % _max_combo if _max_combo >= 2 else "x1"
	if _is_runner:
		game_over_stats_label.text = Loc.tr_pair(
			"Забег | Дистанция: %dм (%.2fx)\nМонет: %d | Комбо: %s | Ходов: %d",
			"Runner | Distance: %dm (%.2fx)\nCoins: %d | Combo: %s | Moves: %d"
		) % [
			_runner_rows_traveled,
			RunnerDirector.get_speed_multiplier(_runner_rows_traveled),
			_coins_collected,
			max_combo_text,
			_moves_count,
		]
	else:
		game_over_stats_label.text = Loc.tr_pair(
			"%s | Монет: %d | Комбо: %s\nАрена: %dx%d | Ходов: %d",
			"%s | Coins: %d | Combo: %s\nArena: %dx%d | Moves: %d"
		) % [
			Loc.mode_name(mode_tag),
			_coins_collected,
			max_combo_text,
			_board_size,
			_board_size,
			_moves_count,
		]
	new_record_label.visible = _is_new_record or new_daily_record
	var near_miss_text: String = _build_near_miss_hint()
	game_over_near_miss_label.text = near_miss_text
	game_over_near_miss_label.visible = not near_miss_text.is_empty()
	play_again_button.text = Loc.tr_pair("Играть снова", "Play Again") if _is_mobile else (
		Loc.tr_pair("[%s / Space] Играть снова", "[%s / Space] Play Again") % SettingsManager.get_key_label(_settings.key_restart)
	)
	_update_overlays()


func _build_near_miss_hint() -> String:
	if _is_runner:
		if not _settings.has_achievement("runner_500") and _runner_rows_traveled < 500 and (500 - _runner_rows_traveled) <= 150:
			return Loc.tr_pair("Чуть-чуть! До трофея 500м: ещё %dм", "So close! To 500m trophy: %dm left") % (500 - _runner_rows_traveled)
		if not _is_new_record and _settings.best_score > _score and (_settings.best_score - _score) <= 180:
			return Loc.tr_pair("Почти рекорд! Не хватило %d очк.", "Almost a record! Only %d pts short") % (_settings.best_score - _score)
		var next_m: int = ((_runner_rows_traveled / 100) + 1) * 100
		return Loc.tr_pair("Следующая цель: %dм (осталось %dм)", "Next milestone: %dm (%dm to go)") % [next_m, next_m - _runner_rows_traveled]

	# Классика и Блиц: находим ближайшую значимую цель!
	if not _is_new_record and _settings.best_score > _score and (_settings.best_score - _score) <= 200:
		return Loc.tr_pair("Почти рекорд! Не хватило всего %d очк.", "Almost a record! Just %d pts short") % (_settings.best_score - _score)

	var next_arena: int = ArenaPatterns.get_next_threshold(_arena_stage)
	var next_king: int = ((_score / KING_SCORE_STEP) + 1) * KING_SCORE_STEP
	var diff_arena: int = (next_arena - _score) if (next_arena > _score) else 999999
	var diff_king: int = next_king - _score

	if not _settings.has_achievement("combo_10") and _max_combo >= 7 and _max_combo < 10:
		return Loc.tr_pair("Чуть-чуть до трофея комбо x10 (было x%d)!", "So close to x10 combo trophy (reached x%d)!") % _max_combo

	if diff_arena <= diff_king and next_arena > 0:
		var next_sz: int = ArenaPatterns.get_board_size(_arena_stage + 1)
		return Loc.tr_pair("До арены %dx%d осталось %d очк.", "%d pts away from %dx%d arena") % (
			[diff_arena, next_sz, next_sz] if Loc.is_en() else [next_sz, next_sz, diff_arena]
		)

	return Loc.tr_pair("До Чёрного Короля (%d): ещё %d очк.", "Next Black King (%d): %d pts away") % [next_king, diff_king]


func _spawn_coin() -> void:
	if _coins.size() >= TARGET_COIN_COUNT:
		return

	var chosen_piece: ChessRules.PieceType = _pick_coin_piece()
	var valid_cells: Array[Vector2i] = _get_spawnable_cells_for_piece(chosen_piece, GUARANTEED_COIN_REACH_MOVES)

	if valid_cells.is_empty():
		for fallback_piece: ChessRules.PieceType in ChessRules.ALL_PIECES:
			valid_cells = _get_spawnable_cells_for_piece(fallback_piece, GUARANTEED_COIN_REACH_MOVES)
			if not valid_cells.is_empty():
				chosen_piece = fallback_piece
				break

	if valid_cells.is_empty():
		for fallback_piece: ChessRules.PieceType in ChessRules.ALL_PIECES:
			valid_cells = _get_spawnable_cells_for_piece(fallback_piece, MAX_MOVES_WITHOUT_COIN)
			if not valid_cells.is_empty():
				chosen_piece = fallback_piece
				break

	if valid_cells.is_empty():
		return

	var chosen_cell: Vector2i = valid_cells[_rng.randi_range(0, valid_cells.size() - 1)]
	_coins.append(CoinData.new(chosen_cell, chosen_piece))


func _get_spawnable_cells_for_piece(
	piece: ChessRules.PieceType,
	max_moves: int = GUARANTEED_COIN_REACH_MOVES
) -> Array[Vector2i]:
	var dist_from_player: Dictionary = ChessRules.build_distance_map(
		{_player_cell: 0},
		_wall_cells,
		_board_size,
		maxi(max_moves - 1, 0)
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
				max_moves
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
	if _is_pvp_arena:
		if _pvp != null:
			_render_pvp_from_model(animate_move)
		elif not _pvp_guest_state.is_empty():
			_render_pvp_from_guest(animate_move)
		return
	if _teleport_targeting:
		_valid_moves = _get_teleport_target_cells()
	else:
		_valid_moves = ChessRules.get_valid_moves(_player_cell, _current_piece, _get_blocked_cells(), _board_size)
	var board_locked: bool = (_app_state != AppState.PLAYING) or _is_modal_open()
	var slow_visual: bool = (_slow_timer > 0.0) or (_teleport_slow_timer > 0.0)
	board_view.set_artifact_and_buffs(_artifact, _has_shield, slow_visual, _teleport_targeting, _shield_timer)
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
	if _is_duel:
		_update_duel_top_bar()
	var edge_danger: bool = _is_runner and (_player_cell.y == _board_size - 1)
	var move_danger: bool = (_moves_left_for_coin <= 1)
	var in_active_play: bool = (_app_state == AppState.PLAYING) and not _is_modal_open()
	dungeon_backdrop.set_low_moves_danger(in_active_play and (edge_danger or move_danger))
	_sfx.set_low_moves_heartbeat(in_active_play and move_danger)
	board_view.set_fire_curse_active(_fire_curse_timer > 0.0)


func _update_duel_top_bar() -> void:
	var combo_s: String = "x%d" % maxi(_combo, 1)
	if _active_duel_mode == DuelClient.MODE_RUNNER:
		duel_room_label.text = Loc.tr_pair("ЗАБЕГ %dм", "RUNNER %dm") % _runner_rows_traveled
	elif _active_duel_mode == DuelClient.MODE_BLITZ:
		duel_room_label.text = Loc.tr_pair("ДУЭЛЬ • БЛИЦ", "DUEL • BLITZ")
	else:
		duel_room_label.text = Loc.tr_pair("ДУЭЛЬ WI-FI", "WI-FI DUEL")
	duel_self_label.text = Loc.tr_pair("ТЫ: %d (%s)", "YOU: %d (%s)") % [_score, combo_s]
	duel_moves_label.text = Loc.tr_pair("Ходы: %d/%d", "Moves: %d/%d") % [_moves_left_for_coin, _get_max_moves_without_coin()]
	if _moves_left_for_coin <= 1:
		duel_moves_label.add_theme_color_override("font_color", Color(1.0, 0.30, 0.30, 1.0))
	elif _moves_left_for_coin == 2:
		duel_moves_label.add_theme_color_override("font_color", Color(1.0, 0.65, 0.22, 1.0))
	else:
		duel_moves_label.add_theme_color_override("font_color", Color(0.96, 0.80, 0.28, 1.0))

	var buff_parts: Array[String] = []
	if _fire_curse_timer > 0.0:
		buff_parts.append(Loc.tr_pair("ОГОНЬ:%.0fс", "FIRE:%.0fs") % _fire_curse_timer)
	if _teleport_targeting:
		buff_parts.append(Loc.tr_pair("ТЕЛЕПОРТ", "TELEPORT"))
	if _has_shield:
		buff_parts.append(Loc.tr_pair("ЩИТ:%.0fс", "SHD:%.0fs") % _shield_timer)
	if _queen_timer > 0.0:
		buff_parts.append(Loc.tr_pair("Ф:%.1fс", "Q:%.1fs") % _queen_timer)
	if _slow_timer > 0.0 or _teleport_slow_timer > 0.0:
		buff_parts.append("-%d%%" % roundi((1.0 - (_get_hazard_time_scale() / (FIRE_CURSE_SPEED_MULT if _fire_curse_timer > 0.0 else 1.0))) * 100.0))
	duel_buff_label.text = Loc.tr_pair("Бафф: ", "Buff: ") + (" ".join(buff_parts) if not buff_parts.is_empty() else "—")
	duel_buff_label.add_theme_color_override(
		"font_color",
		Color(1.0, 0.38, 0.20, 1.0) if _fire_curse_timer > 0.0 else Color(0.42, 0.9, 0.96, 1.0)
	)

	duel_opp_label.text = Loc.tr_pair("ВРАГ: %d", "RIVAL: %d") % _opponent_score
	duel_opp_status_label.text = (
		Loc.tr_pair("ЖИВ (x%d)", "ALIVE (x%d)") % _opponent_combo
		if _opponent_alive
		else Loc.tr_pair("ВЫБЫЛ!", "OUT!")
	)
	duel_opp_status_label.add_theme_color_override(
		"font_color",
		Color(0.35, 0.92, 0.55, 1.0) if _opponent_alive else Color(1.0, 0.35, 0.35, 1.0)
	)

	duel_danger_bar.value = _get_warning_progress()
	if _queen_timer > 0.0:
		duel_form_label.text = Loc.tr_pair("Ферзь: %.1fс", "Queen: %.1fs") % _queen_timer
	else:
		duel_form_label.text = Loc.tr_pair("Форма: %s", "Form: %s") % ChessRules.get_piece_name(_current_piece)
	duel_form_label.add_theme_color_override("font_color", ChessRules.get_piece_color(_current_piece))

	var can_act: bool = (_app_state == AppState.PLAYING) and not _is_modal_open() and _queen_timer <= 0.0
	if _is_mobile:
		duel_rook_btn.text = Loc.tr_pair("Ладья (+) прямые", "Rook (+) straight")
		duel_bishop_btn.text = Loc.tr_pair("Слон (×) диаг.", "Bishop (×) diag.")
		duel_knight_btn.text = Loc.tr_pair("Конь (Г) прыжок", "Knight (L) leap")
	else:
		duel_rook_btn.text = Loc.tr_pair("[%s] Ладья (+) прямые", "[%s] Rook (+) straight") % SettingsManager.get_key_label(_settings.key_rook)
		duel_bishop_btn.text = Loc.tr_pair("[%s] Слон (×) диаг.", "[%s] Bishop (×) diag.") % SettingsManager.get_key_label(_settings.key_bishop)
		duel_knight_btn.text = Loc.tr_pair("[%s] Конь (Г) прыжок", "[%s] Knight (L) leap") % SettingsManager.get_key_label(_settings.key_knight)
	duel_rook_btn.disabled = (not can_act) or _current_piece == ChessRules.PieceType.ROOK
	duel_bishop_btn.disabled = (not can_act) or _current_piece == ChessRules.PieceType.BISHOP
	duel_knight_btn.disabled = (not can_act) or _current_piece == ChessRules.PieceType.KNIGHT


func _update_hud() -> void:
	if _is_runner:
		title_label.text = Loc.tr_pair("ЗАБЕГ %dм | %.2fx", "RUNNER %dm | %.2fx") % [
			_runner_rows_traveled,
			RunnerDirector.get_speed_multiplier(_runner_rows_traveled),
		]
	else:
		var next_goal: int = ArenaPatterns.get_next_threshold(_arena_stage)
		var mode_prefix: String = (
			Loc.tr_pair("ДЕНЬ %s", "DAILY %s") % SettingsManager.get_today_short_label()
			if _is_daily
			else (Loc.tr_pair("БЛИЦ", "BLITZ") if _is_blitz else "INTEGRA")
		)
		if next_goal > 0:
			title_label.text = "%s %dx%d →%d" % [mode_prefix, _board_size, _board_size, next_goal]
		else:
			title_label.text = "%s %dx%d MAX" % [mode_prefix, _board_size, _board_size]

	score_label.text = Loc.tr_pair("Очки: %d", "Score: %d") % _score
	best_label.text = Loc.tr_pair("Рекорд: %d", "Best: %d") % _settings.best_score
	pip_row.visible = true
	coin_moves_label.text = Loc.tr_pair("Ходы:", "Moves:")
	_update_coin_pips()
	danger_bar.value = _get_warning_progress()

	if _queen_timer > 0.0:
		form_label.text = Loc.tr_pair("Ферзь: %.1fс", "Queen: %.1fs") % _queen_timer
	else:
		form_label.text = Loc.tr_pair("Форма: %s", "Form: %s") % ChessRules.get_piece_name(_current_piece)
	form_label.add_theme_color_override("font_color", ChessRules.get_piece_color(_current_piece))

	var combo_word: String = Loc.tr_pair("Комбо", "Combo")
	if _combo >= 4:
		combo_label.text = "%s: x%d!" % [combo_word, _combo]
		combo_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.28, 1.0))
	elif _combo == 3:
		combo_label.text = "%s: x3" % combo_word
		combo_label.add_theme_color_override("font_color", Color(0.45, 0.95, 0.58, 1.0))
	elif _combo == 2:
		combo_label.text = "%s: x2" % combo_word
		combo_label.add_theme_color_override("font_color", Color(0.45, 0.82, 1.0, 1.0))
	else:
		combo_label.text = "%s: x1" % combo_word
		combo_label.add_theme_color_override("font_color", Color(0.68, 0.65, 0.78, 1.0))

	_update_timer_label()
	_update_buff_hint()

	if _is_mobile:
		rook_button.text = Loc.tr_pair("Ладья (+) прямые", "Rook (+) straight")
		bishop_button.text = Loc.tr_pair("Слон (×) диаг.", "Bishop (×) diag.")
		knight_button.text = Loc.tr_pair("Конь (Г) прыжок", "Knight (L) leap")
		restart_button.text = Loc.tr_pair("Заново", "Restart")
	else:
		rook_button.text = Loc.tr_pair("[%s] Ладья (+) прямые", "[%s] Rook (+) straight") % SettingsManager.get_key_label(_settings.key_rook)
		bishop_button.text = Loc.tr_pair("[%s] Слон (×) диаг.", "[%s] Bishop (×) diag.") % SettingsManager.get_key_label(_settings.key_bishop)
		knight_button.text = Loc.tr_pair("[%s] Конь (Г) прыжок", "[%s] Knight (L) leap") % SettingsManager.get_key_label(_settings.key_knight)
		restart_button.text = Loc.tr_pair("[%s] Заново", "[%s] Restart") % SettingsManager.get_key_label(_settings.key_restart)

	var can_act: bool = (_app_state == AppState.PLAYING) and not _is_modal_open() and _queen_timer <= 0.0
	rook_button.disabled = (not can_act) or _current_piece == ChessRules.PieceType.ROOK
	bishop_button.disabled = (not can_act) or _current_piece == ChessRules.PieceType.BISHOP
	knight_button.disabled = (not can_act) or _current_piece == ChessRules.PieceType.KNIGHT


func _update_buff_hint() -> void:
	var tags: Array[String] = []
	if _teleport_targeting:
		tags.append(Loc.tr_pair("ТЕЛЕПОРТ: выбери клетку!", "TELEPORT: pick a tile!"))
	if _has_shield:
		tags.append(Loc.tr_pair("ЩИТ:%.0fс", "SHIELD:%.0fs") % _shield_timer)
	if _slow_timer > 0.0 or _teleport_slow_timer > 0.0:
		var pct: int = roundi((1.0 - _get_hazard_time_scale()) * 100.0)
		var rem: float = maxf(_slow_timer, _teleport_slow_timer)
		tags.append(Loc.tr_pair("-%d%%:%.1fс", "-%d%%:%.1fs") % [pct, rem])
	if _queen_timer > 0.0:
		tags.append(Loc.tr_pair("ФЕРЗЬ:%.1fс", "QUEEN:%.1fs") % _queen_timer)

	if not tags.is_empty():
		hint_label.text = Loc.tr_pair("Баффы: ", "Buffs: ") + " | ".join(tags)
		hint_label.add_theme_color_override("font_color", Color(0.42, 0.90, 0.96, 1.0))
	else:
		hint_label.text = Loc.tr_pair("Комбо 1-3х: x2=+15 x3=+20 x4+=+30", "Combo 1-3m: x2=+15 x3=+20 x4+=+30")
		hint_label.add_theme_color_override("font_color", Color(0.68, 0.65, 0.78, 1.0))


func _update_coin_pips() -> void:
	var max_m: int = _get_max_moves_without_coin()
	var active_col: Color = Color(0.96, 0.80, 0.28, 1.0)
	if _moves_left_for_coin <= 1:
		active_col = Color(1.0, 0.30, 0.30, 1.0)
	elif _moves_left_for_coin == 2:
		active_col = Color(1.0, 0.65, 0.22, 1.0)
	var spent_col: Color = Color(0.18, 0.15, 0.24, 1.0)
	var pip_w: float = 8.0 if max_m > 5 else 10.0

	for i: int in range(pip_row.get_child_count()):
		var pip: ColorRect = pip_row.get_child(i) as ColorRect
		if pip != null:
			pip.visible = i < max_m
			pip.custom_minimum_size = Vector2(pip_w, 8.0)
			pip.color = active_col if i < _moves_left_for_coin else spent_col


func _update_timer_label() -> void:
	var txt: String = Loc.tr_pair("Старт: 1 ход", "Start: 1 move")
	if _app_state == AppState.GAME_OVER or _app_state == AppState.DUEL_SPECTATING:
		txt = Loc.tr_pair("Стоп", "Stop")
	elif _app_state == AppState.PAUSED:
		txt = Loc.tr_pair("Пауза", "Paused")
	elif _teleport_targeting:
		txt = Loc.tr_pair("СТОП: точка!", "STOP: target!")
	elif _hazard_phase == HazardPhase.WARNING:
		txt = Loc.tr_pair("Удар: %.1fс", "Strike: %.1fs") % maxf(_hazard_timer, 0.0)
	elif _hazard_phase == HazardPhase.WAVE_TELEGRAPH:
		txt = Loc.tr_pair("Волна: %.1fс", "Wave: %.1fs") % maxf(_hazard_timer, 0.0)
	elif _hazard_phase == HazardPhase.WAVE_ROLLING and _active_wave != null:
		txt = Loc.tr_pair("Волна %d/%d", "Wave %d/%d") % [_wave_step_index + 1, _active_wave.step_count()]
	elif _hazard_phase == HazardPhase.COOLDOWN:
		txt = Loc.tr_pair("Удар: ...", "Strike: ...")
	timer_label.text = txt
	if _is_duel:
		duel_timer_label.text = txt


func _check_and_save_best_score() -> void:
	if _score > _settings.best_score:
		_settings.best_score = _score
		_is_new_record = true
		_settings.save_all()


# ==================== РЕЖИМ «ПВП АРЕНА 12×12» (1 НА 1: WI-FI ИЛИ ИИ-БОТ) ====================

func _start_pvp_bot_match() -> void:
	_duel.disconnect_from_server()
	_is_duel = false
	_duel_opponent_connected = false
	_sfx.play_expand()
	_start_pvp_arena_session(_rng.randi_range(1, 2147483640), true, true)


func _start_pvp_arena_session(match_seed: int, vs_bot: bool, is_host: bool) -> void:
	_is_pvp_arena = true
	_is_pvp_bot = vs_bot
	_duel_is_host = is_host
	_is_blitz = false
	_is_runner = false
	_is_daily = false
	_duel_lobby_open = false
	_settings_open = false
	_how_to_open = false
	_records_open = false
	_achievements_open = false
	_restart_confirm_open = false
	_rebinding_action = ""
	_pvp_sync_accum = 0.0
	_pvp_guest_state.clear()
	_app_state = AppState.PLAYING

	_apply_singleplayer_layout()
	board_view.clear_strike()
	board_view.clear_wave_visuals()
	board_view.set_echo_preview([])
	board_view.set_phantom_visuals(false, Vector2i(-1, -1), PhantomEnemy.EnemyType.ROOK, [], 0.0)
	board_view.set_king_special_visuals(0, [], Vector2i(-1, -1), [])
	board_view.set_runner_state(false, [], 0.0)
	board_view.set_fire_curse_active(false)
	board_view.set_pvp_top_status("")
	board_view.clear_popups()
	board_view.clear_banner()

	_sfx.set_low_moves_heartbeat(false)
	_sfx.set_music_ducked(false)
	_sfx.set_battle_intensity(1.04)
	_sfx.set_music_mode("fast")
	dungeon_backdrop.set_depth_level(0.45)

	if vs_bot or is_host:
		_pvp = PvPArenaModel.new()
		_pvp.start_match(match_seed, vs_bot)
		_consume_pvp_events()
		_render_pvp_from_model(false)
		if _is_duel and is_host:
			_send_pvp_guest_snapshot()
	else:
		_pvp = null
		board_view.show_arena_banner(
			Loc.tr_pair("ПВП АРЕНА 12×12", "PVP ARENA 12×12"),
			Loc.tr_pair("Синхронизация с хостом...", "Syncing with host...")
		)

	_update_overlays()


func _process_pvp_arena(delta: float) -> void:
	if _pvp != null:
		_pvp.tick(delta)
		_consume_pvp_events()
		_render_pvp_from_model(true)
		if _is_duel and _duel_is_host:
			_pvp_sync_accum += delta
			if _pvp_sync_accum >= PVP_SYNC_INTERVAL:
				_pvp_sync_accum = 0.0
				_send_pvp_guest_snapshot()
	elif not _pvp_guest_state.is_empty():
		_render_pvp_from_guest(true)


func _pvp_local_switch_piece(new_piece: ChessRules.PieceType) -> void:
	if _pvp != null:
		if _pvp.switch_piece(0, new_piece):
			_consume_pvp_events()
			_render_pvp_from_model(false)
			if _is_duel and _duel_is_host:
				_send_pvp_guest_snapshot()
	elif _is_duel and not _duel_is_host:
		_duel.send_duel_event("pvp_shift", {"piece": int(new_piece)})


func _pvp_local_cell_clicked(target_cell: Vector2i) -> void:
	if _pvp != null:
		if _pvp.attempt_cell_action(0, target_cell):
			_consume_pvp_events()
			_render_pvp_from_model(true)
			if _is_duel and _duel_is_host:
				_send_pvp_guest_snapshot()
	elif _is_duel and not _duel_is_host:
		var host_cell: Vector2i = PvPArenaModel.mirror_cell(target_cell)
		_duel.send_duel_event("pvp_move", {"x": host_cell.x, "y": host_cell.y})


func _handle_pvp_duel_event(event_type: String, payload: Dictionary) -> void:
	if _duel_is_host and _pvp != null:
		match event_type:
			"pvp_shift":
				var pt: ChessRules.PieceType = int(payload.get("piece", 0)) as ChessRules.PieceType
				if _pvp.switch_piece(1, pt):
					_consume_pvp_events()
					_render_pvp_from_model(false)
					_send_pvp_guest_snapshot()
			"pvp_move":
				var hc: Vector2i = Vector2i(int(payload.get("x", -1)), int(payload.get("y", -1)))
				if _pvp.attempt_cell_action(1, hc):
					_consume_pvp_events()
					_render_pvp_from_model(true)
					_send_pvp_guest_snapshot()
	elif not _duel_is_host and event_type == "pvp_fx":
		_apply_pvp_event_fx(payload, true)


func _send_pvp_guest_snapshot() -> void:
	if not _is_duel or not _duel_is_host or _pvp == null:
		return
	_duel.send_state(_pvp.pack_state_for_guest())


func _on_pvp_guest_state_received(data: Dictionary) -> void:
	if not bool(data.get("pvp", false)):
		return
	_pvp_guest_state = data
	_render_pvp_from_guest(true)
	var ph: int = int(data.get("ph", 0))
	if ph == int(PvPArenaModel.Phase.MATCH_OVER) and _app_state == AppState.PLAYING:
		var mw: int = int(data.get("mw_idx", -1))
		var sw: int = int(data.get("sw", 0))
		var rw: int = int(data.get("rw", 0))
		var cause: String = String(data.get("rcause", ""))
		var fallback: String = String(data.get("rr_en" if Loc.is_en() else "rr_ru", ""))
		var reason: String = _format_pvp_reason(cause, mw, fallback)
		_show_pvp_match_result(mw == 0, sw, rw, reason)


func _consume_pvp_events() -> void:
	if _pvp == null:
		return
	var events: Array[Dictionary] = _pvp.pop_events()
	for ev: Dictionary in events:
		_apply_pvp_event_fx(ev, false)
		if _is_duel and _duel_is_host:
			var mirrored_ev: Dictionary = _mirror_pvp_event_for_guest(ev)
			_duel.send_duel_event("pvp_fx", mirrored_ev)


func _mirror_pvp_event_for_guest(ev: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in ev.keys():
		var val: Variant = ev[k]
		if k == "player" or k == "caster" or k == "winner" or k == "attacker" or k == "victim":
			var iv: int = int(val)
			out[k] = (1 - iv) if (iv == 0 or iv == 1) else iv
		elif k == "cell" or k == "from" or k == "to" or k == "target_cell":
			var mc: Vector2i = PvPArenaModel.mirror_cell(val as Vector2i)
			out[k] = [mc.x, mc.y]
		elif k == "cells":
			var packed: Array = []
			for c: Vector2i in (val as Array[Vector2i]):
				var mc2: Vector2i = PvPArenaModel.mirror_cell(c)
				packed.append([mc2.x, mc2.y])
			out[k] = packed
		elif k == "w0":
			out["w1"] = int(val)
		elif k == "w1":
			out["w0"] = int(val)
		else:
			out[k] = val
	return out


func _unpack_pvp_vec(val: Variant) -> Vector2i:
	if val is Vector2i:
		return val as Vector2i
	if val is Array and (val as Array).size() >= 2:
		var a: Array = val as Array
		return Vector2i(int(a[0]), int(a[1]))
	return Vector2i(-1, -1)


func _apply_pvp_event_fx(ev: Dictionary, is_guest_view: bool) -> void:
	var kind: String = String(ev.get("kind", ""))
	match kind:
		"round_start":
			var rn: int = int(ev.get("round", 1))
			var w0: int = int(ev.get("w0", 0))
			var w1: int = int(ev.get("w1", 0))
			board_view.clear_strike()
			board_view.clear_popups()
			board_view.show_arena_banner(
				Loc.tr_pair("РАУНД %d  (%d : %d)", "ROUND %d  (%d : %d)") % [rn, w0, w1],
				Loc.tr_pair("Приготовься к бою!", "Get ready to duel!")
			)
		"countdown":
			var digit: int = int(ev.get("digit", 3))
			_sfx.play_ui_click()
			board_view.show_arena_banner(
				"%d..." % digit,
				Loc.tr_pair("Смени стартовую фигуру (1/2/3)", "Pick your starting piece (1/2/3)"),
				0.78
			)
		"fight_start":
			_sfx.play_expand()
			board_view.show_arena_banner(
				Loc.tr_pair("В БОЙ!", "FIGHT!"),
				Loc.tr_pair("Сруби соперника на арене 12×12!", "Capture your rival on the 12×12 arena!"),
				0.95
			)
		"shift":
			var who: int = int(ev.get("player", 0))
			if who == 0:
				var pt: ChessRules.PieceType = int(ev.get("piece", 0)) as ChessRules.PieceType
				_sfx.play_shift(pt)
				board_view.trigger_transform_bounce()
				board_view.spawn_sparks(_unpack_pvp_vec(ev.get("cell", Vector2i.ZERO)), board_view.get_skin_fx_color(ChessRules.get_piece_color(pt)), 8)
		"move":
			var who_m: int = int(ev.get("player", 0))
			var pt_m: ChessRules.PieceType = int(ev.get("piece", 0)) as ChessRules.PieceType
			if who_m == 0:
				_sfx.play_move(pt_m)
		"coin":
			var who_c: int = int(ev.get("player", 0))
			var ccell: Vector2i = _unpack_pvp_vec(ev.get("cell", Vector2i.ZERO))
			var cpt: ChessRules.PieceType = int(ev.get("piece", 0)) as ChessRules.PieceType
			if who_c == 0:
				_sfx.play_coin(2)
				board_view.spawn_score_popup(ccell, Loc.tr_pair("+5 ХОДОВ", "+5 MOVES"), ChessRules.get_piece_color(cpt))
			board_view.spawn_sparks(ccell, ChessRules.get_piece_color(cpt), 12)
		"wrong_coin":
			if int(ev.get("player", 0)) == 0:
				var req_p: ChessRules.PieceType = int(ev.get("required", 0)) as ChessRules.PieceType
				_player_cell = _unpack_pvp_vec(ev.get("cell", _player_cell))
				_show_wrong_coin_feedback(req_p)
		"rune_pickup":
			var who_r: int = int(ev.get("player", 0))
			var rcell: Vector2i = _unpack_pvp_vec(ev.get("cell", Vector2i.ZERO))
			var rtype: ArtifactData.ArtifactType = int(ev.get("type", 0)) as ArtifactData.ArtifactType
			var rcol: Color = ArtifactData.get_artifact_color(rtype)
			_sfx.play_powerup()
			board_view.spawn_sparks(rcell, rcol, 16)
			var tag: String = ArtifactData.get_artifact_name(rtype)
			if rtype == ArtifactData.ArtifactType.SHIELD:
				tag = Loc.tr_pair("ЩИТ 30с!", "SHIELD 30s!")
			elif rtype == ArtifactData.ArtifactType.TELEPORT:
				tag = Loc.tr_pair("СТОП 5с!", "FREEZE 5s!")
			elif rtype == ArtifactData.ArtifactType.FIRE_CURSE:
				tag = Loc.tr_pair("РУНА ОГНЯ!", "FIRE BLAST!")
			elif rtype == ArtifactData.ArtifactType.HOURGLASS:
				tag = Loc.tr_pair("ЧАСЫ -25%!", "SLOW -25%!")
			elif rtype == ArtifactData.ArtifactType.QUEEN_CROWN:
				tag = Loc.tr_pair("ФЕРЗЬ 5с!", "QUEEN 5s!")
			if who_r == 1:
				tag = Loc.tr_pair("ВРАГ: ", "RIVAL: ") + tag
			board_view.spawn_score_popup(rcell, tag, rcol)
		"shield_warp":
			var from_c: Vector2i = _unpack_pvp_vec(ev.get("from", Vector2i.ZERO))
			var to_c: Vector2i = _unpack_pvp_vec(ev.get("to", Vector2i.ZERO))
			_sfx.play_shield_break()
			_vibrate(55)
			if _settings.screen_shake:
				board_view.trigger_shake(5.5, 0.22)
			board_view.spawn_sparks(from_c, Color(0.38, 0.90, 1.0, 1.0), 22)
			board_view.spawn_sparks(to_c, Color(0.42, 0.94, 1.0, 1.0), 18)
			board_view.spawn_score_popup(to_c, Loc.tr_pair("ЩИТ → ТЕЛЕПОРТ!", "SHIELD WARP!"), Color(0.48, 0.94, 1.0, 1.0))
		"teleport_done":
			var tf: Vector2i = _unpack_pvp_vec(ev.get("from", Vector2i.ZERO))
			var tt: Vector2i = _unpack_pvp_vec(ev.get("to", Vector2i.ZERO))
			var tp_col: Color = ArtifactData.get_artifact_color(ArtifactData.ArtifactType.TELEPORT)
			_sfx.play_powerup()
			board_view.spawn_sparks(tf, tp_col, 14)
			board_view.spawn_sparks(tt, tp_col, 18)
		"fire_cast":
			_sfx.play_enemy_spawn()
			var tc: Vector2i = _unpack_pvp_vec(ev.get("target_cell", Vector2i.ZERO))
			board_view.spawn_sparks(tc, Color(1.0, 0.34, 0.16, 1.0), 16)
		"strike":
			var raw_cells: Variant = ev.get("cells", [])
			var scells: Array[Vector2i] = _unpack_cells(raw_cells) if is_guest_view else (raw_cells as Array[Vector2i])
			if not scells.is_empty():
				_sfx.play_strike()
				board_view.flash_strike(scells, false)
				if _settings.screen_shake:
					board_view.trigger_shake(4.0, 0.16)
		"capture":
			var atk: int = int(ev.get("attacker", 0))
			var cap_c: Vector2i = _unpack_pvp_vec(ev.get("cell", Vector2i.ZERO))
			if atk == 0:
				board_view.spawn_obsidian_shards(cap_c, 20)
				board_view.spawn_sparks(cap_c, Color(1.0, 0.84, 0.30, 1.0), 16)
				board_view.spawn_score_popup(cap_c, Loc.tr_pair("СРУБЛЕН!", "CAPTURED!"), Color(1.0, 0.86, 0.32, 1.0))
			else:
				board_view.spawn_sparks(cap_c, Color(1.0, 0.32, 0.28, 1.0), 22)
				board_view.spawn_score_popup(cap_c, Loc.tr_pair("ТЕБЯ СРУБИЛИ!", "CAPTURED!"), Color(1.0, 0.34, 0.34, 1.0))
			if _settings.screen_shake:
				board_view.trigger_shake(6.0, 0.22)
			_vibrate(65)
		"round_over":
			var win_idx: int = int(ev.get("winner", -1))
			var w0_r: int = int(ev.get("w0", 0))
			var w1_r: int = int(ev.get("w1", 0))
			var cause_r: String = String(ev.get("cause", ""))
			var fb_r: String = String(ev.get("reason_en" if Loc.is_en() else "reason_ru", ""))
			var r_txt: String = _format_pvp_reason(cause_r, win_idx, fb_r)
			var raw_l: Variant = ev.get("cells", [])
			var lcells: Array[Vector2i] = _unpack_cells(raw_l) if is_guest_view else (raw_l as Array[Vector2i])
			if not lcells.is_empty():
				board_view.flash_strike(lcells, win_idx != 0)
			if win_idx == 0:
				_sfx.play_enemy_kill()
				board_view.show_arena_banner(
					Loc.tr_pair("РАУНД ЗА ТОБОЙ! (%d:%d)", "ROUND WON! (%d:%d)") % [w0_r, w1_r],
					r_txt,
					1.75
				)
			elif win_idx == 1:
				_sfx.play_game_over()
				board_view.show_arena_banner(
					Loc.tr_pair("РАУНД ПРОИГРАН (%d:%d)", "ROUND LOST (%d:%d)") % [w0_r, w1_r],
					r_txt,
					1.75
				)
			else:
				_sfx.play_strike()
				board_view.show_arena_banner(
					Loc.tr_pair("НИЧЬЯ В РАУНДЕ!", "ROUND DRAW!"),
					r_txt,
					1.75
				)
		"match_over":
			var mw: int = int(ev.get("winner", -1))
			var w0_m: int = int(ev.get("w0", 0))
			var w1_m: int = int(ev.get("w1", 0))
			var cause_m: String = String(ev.get("cause", ""))
			var fb_m: String = String(ev.get("reason_en" if Loc.is_en() else "reason_ru", ""))
			var m_txt: String = _format_pvp_reason(cause_m, mw, fb_m)
			var raw_ml: Variant = ev.get("cells", [])
			var mlcells: Array[Vector2i] = _unpack_cells(raw_ml) if is_guest_view else (raw_ml as Array[Vector2i])
			if not mlcells.is_empty():
				board_view.flash_strike(mlcells, mw != 0)
			if not is_guest_view:
				_render_pvp_from_model(true)
				_show_pvp_match_result(mw == 0, w0_m, w1_m, m_txt)


func _format_pvp_reason(cause: String, win_idx: int, fallback: String) -> String:
	match cause:
		"capture":
			if win_idx == 0:
				return Loc.tr_pair("Ты срубил фигуру соперника!", "You captured your rival!")
			return Loc.tr_pair("Тебя срубила фигура соперника!", "Captured by your rival!")
		"moves":
			if win_idx == 0:
				return Loc.tr_pair("У соперника закончились ходы!", "Rival ran out of moves!")
			return Loc.tr_pair("У тебя закончились ходы!", "You ran out of moves!")
		"blast":
			if win_idx == 0:
				return Loc.tr_pair("Соперника накрыло руническим взрывом!", "Rival struck by a runic blast!")
			return Loc.tr_pair("Тебя накрыло руническим взрывом!", "Struck by a runic blast!")
		"draw_blast":
			return Loc.tr_pair("Обоих накрыло взрывом — переигровка!", "Both blasted — round replay!")
	return fallback


func _render_pvp_from_model(animate_move: bool) -> void:
	if _pvp == null:
		return
	var p0: PvPArenaModel.PlayerState = _pvp.players[0]
	var p1: PvPArenaModel.PlayerState = _pvp.players[1]
	var is_tp_caster: bool = (_pvp.phase == PvPArenaModel.Phase.TELEPORT_FREEZE and _pvp.teleport_caster == 0)
	var is_tp_frozen: bool = (_pvp.phase == PvPArenaModel.Phase.TELEPORT_FREEZE and _pvp.teleport_caster == 1)
	var board_locked: bool = (_app_state != AppState.PLAYING) or _is_modal_open() or (_pvp.phase == PvPArenaModel.Phase.ROUND_OVER) or (_pvp.phase == PvPArenaModel.Phase.MATCH_OVER)
	var valid_m: Array[Vector2i] = []
	if not board_locked:
		valid_m = _pvp.get_valid_moves_for(0)

	_player_cell = p0.cell
	_current_piece = p0.piece
	_moves_left_for_coin = p0.moves_left
	_board_size = PvPArenaModel.BOARD_SIZE

	var cd_max: float = PvPArenaModel.QUEEN_MOVE_COOLDOWN if p0.is_queen() else PvPArenaModel.MOVE_COOLDOWN
	var p0_cd_ratio: float = clampf(p0.move_cooldown / maxf(cd_max, 0.01), 0.0, 1.0)
	var r_cd_max: float = PvPArenaModel.QUEEN_MOVE_COOLDOWN if p1.is_queen() else PvPArenaModel.MOVE_COOLDOWN
	var p1_cd_ratio: float = clampf(p1.move_cooldown / maxf(r_cd_max, 0.01), 0.0, 1.0)

	if is_tp_caster:
		board_view.set_pvp_top_status(
			Loc.tr_pair("ТЕЛЕПОРТ (радиус 3): ВЫБЕРИ КЛЕТКУ — %.1fс", "TELEPORT (radius 3): PICK TILE — %.1fs") % maxf(_pvp.teleport_timer, 0.0),
			Color(0.84, 0.46, 1.0, 1.0)
		)
	elif is_tp_frozen:
		board_view.set_pvp_top_status(
			Loc.tr_pair("СТОП ВРЕМЕНИ: ТЕЛЕПОРТ ВРАГА — %.1fс", "TIME FROZEN: RIVAL TELEPORT — %.1fs") % maxf(_pvp.teleport_timer, 0.0),
			Color(1.0, 0.44, 0.34, 1.0)
		)
	else:
		board_view.set_pvp_top_status("")

	board_view.set_artifact_and_buffs(
		_pvp.artifact,
		p0.has_shield(),
		_pvp.slow_timer > 0.0,
		is_tp_caster,
		p0.shield_timer,
		p0_cd_ratio
	)
	board_view.set_pvp_rival(
		true,
		p1.cell,
		p1.piece,
		p1.has_shield(),
		p1.shield_timer,
		p1.is_queen(),
		p1_cd_ratio,
		p1.alive,
		p0.alive
	)
	board_view.set_board_state(
		PvPArenaModel.BOARD_SIZE,
		p0.cell,
		p0.piece,
		valid_m,
		_pvp.wall_cells,
		_pvp.coins,
		_pvp.get_all_warning_cells(),
		_pvp.get_warning_progress(),
		board_locked,
		animate_move
	)
	_update_pvp_hud(
		_pvp.round_num,
		p0.wins,
		p1.wins,
		p0.moves_left,
		p1.moves_left,
		p0.piece,
		p0.move_cooldown,
		p0.shield_timer,
		p0.queen_timer,
		_pvp.slow_timer,
		_pvp.get_warning_progress(),
		_pvp.phase,
		_pvp.teleport_caster,
		_pvp.teleport_timer
	)


func _render_pvp_from_guest(animate_move: bool) -> void:
	if _pvp_guest_state.is_empty():
		return
	var d: Dictionary = _pvp_guest_state
	var ph: PvPArenaModel.Phase = int(d.get("ph", 0)) as PvPArenaModel.Phase
	var s_cell: Vector2i = Vector2i(int(d.get("sx", 5)), int(d.get("sy", 11)))
	var s_piece: ChessRules.PieceType = int(d.get("sp", 0)) as ChessRules.PieceType
	var s_moves: int = int(d.get("sm", 5))
	var s_cd: float = float(d.get("sc", 0.0))
	var s_sh: float = float(d.get("ss", 0.0))
	var s_q: float = float(d.get("sq", 0.0))
	var s_wins: int = int(d.get("sw", 0))
	var s_alive: bool = bool(d.get("sa", true))

	var r_cell: Vector2i = Vector2i(int(d.get("rx", 6)), int(d.get("ry", 0)))
	var r_piece: ChessRules.PieceType = int(d.get("rp", 0)) as ChessRules.PieceType
	var r_moves: int = int(d.get("rm", 5))
	var r_cd: float = float(d.get("rc", 0.0))
	var r_sh: float = float(d.get("rs", 0.0))
	var r_q: float = float(d.get("rq", 0.0))
	var r_wins: int = int(d.get("rw", 0))
	var r_alive: bool = bool(d.get("ra", true))

	var walls: Array[Vector2i] = _unpack_cells(d.get("ws", []))
	var warn: Array[Vector2i] = _unpack_cells(d.get("wn", []))
	var coins_g: Array[CoinData] = []
	var raw_c: Variant = d.get("cs", [])
	if raw_c is Array:
		for item: Variant in (raw_c as Array):
			if item is Array and (item as Array).size() >= 3:
				var ca: Array = item as Array
				coins_g.append(CoinData.new(Vector2i(int(ca[0]), int(ca[1])), int(ca[2]) as ChessRules.PieceType))
	var art_g: ArtifactData = null
	var raw_a: Variant = d.get("ar", [])
	if raw_a is Array and (raw_a as Array).size() >= 4:
		var aa: Array = raw_a as Array
		art_g = ArtifactData.new(Vector2i(int(aa[0]), int(aa[1])), int(aa[2]) as ArtifactData.ArtifactType, int(aa[3]))

	var tp_who: int = int(d.get("tp_who", -1))
	var tp_tm: float = float(d.get("tp_tm", 0.0))
	var sl_tm: float = float(d.get("sl", 0.0))
	var wp: float = float(d.get("wp", 0.0))
	var is_tp_caster: bool = (ph == PvPArenaModel.Phase.TELEPORT_FREEZE and tp_who == 0)
	var is_tp_frozen: bool = (ph == PvPArenaModel.Phase.TELEPORT_FREEZE and tp_who == 1)
	var board_locked: bool = (_app_state != AppState.PLAYING) or _is_modal_open() or (ph == PvPArenaModel.Phase.ROUND_OVER) or (ph == PvPArenaModel.Phase.MATCH_OVER)

	var valid_g: Array[Vector2i] = []
	if not board_locked:
		if is_tp_caster:
			for dy: int in range(-PvPArenaModel.TELEPORT_RADIUS, PvPArenaModel.TELEPORT_RADIUS + 1):
				for dx: int in range(-PvPArenaModel.TELEPORT_RADIUS, PvPArenaModel.TELEPORT_RADIUS + 1):
					if dx == 0 and dy == 0:
						continue
					var tc: Vector2i = s_cell + Vector2i(dx, dy)
					if ChessRules.is_inside_board(tc, PvPArenaModel.BOARD_SIZE) and not walls.has(tc) and tc != r_cell:
						valid_g.append(tc)
		elif ph == PvPArenaModel.Phase.FIGHTING and s_cd <= 0.0:
			valid_g = ChessRules.get_valid_moves(s_cell, s_piece, walls, PvPArenaModel.BOARD_SIZE)

	_player_cell = s_cell
	_current_piece = s_piece
	_moves_left_for_coin = s_moves
	_board_size = PvPArenaModel.BOARD_SIZE

	if is_tp_caster:
		board_view.set_pvp_top_status(
			Loc.tr_pair("ТЕЛЕПОРТ (радиус 3): ВЫБЕРИ КЛЕТКУ — %.1fс", "TELEPORT (radius 3): PICK TILE — %.1fs") % maxf(tp_tm, 0.0),
			Color(0.84, 0.46, 1.0, 1.0)
		)
	elif is_tp_frozen:
		board_view.set_pvp_top_status(
			Loc.tr_pair("СТОП ВРЕМЕНИ: ТЕЛЕПОРТ ВРАГА — %.1fс", "TIME FROZEN: RIVAL TELEPORT — %.1fs") % maxf(tp_tm, 0.0),
			Color(1.0, 0.44, 0.34, 1.0)
		)
	else:
		board_view.set_pvp_top_status("")

	board_view.set_artifact_and_buffs(
		art_g,
		s_sh > 0.0,
		sl_tm > 0.0,
		is_tp_caster,
		s_sh,
		clampf(s_cd / PvPArenaModel.MOVE_COOLDOWN, 0.0, 1.0)
	)
	board_view.set_pvp_rival(
		true,
		r_cell,
		r_piece,
		r_sh > 0.0,
		r_sh,
		r_q > 0.0,
		clampf(r_cd / PvPArenaModel.MOVE_COOLDOWN, 0.0, 1.0),
		r_alive,
		s_alive
	)
	board_view.set_board_state(
		PvPArenaModel.BOARD_SIZE,
		s_cell,
		s_piece,
		valid_g,
		walls,
		coins_g,
		warn,
		wp,
		board_locked,
		animate_move
	)
	_update_pvp_hud(
		int(d.get("rn", 1)),
		s_wins,
		r_wins,
		s_moves,
		r_moves,
		s_piece,
		s_cd,
		s_sh,
		s_q,
		sl_tm,
		wp,
		ph,
		tp_who,
		tp_tm
	)


func _update_pvp_hud(
	rn: int,
	self_wins: int,
	rival_wins: int,
	self_moves: int,
	rival_moves: int,
	self_piece: ChessRules.PieceType,
	self_cd: float,
	self_sh: float,
	self_q: float,
	shared_slow: float,
	warn_prog: float,
	ph: PvPArenaModel.Phase,
	tp_who: int,
	tp_tm: float
) -> void:
	var rival_name: String = Loc.tr_pair("БОТ", "BOT") if _is_pvp_bot else Loc.tr_pair("ВРАГ", "RIVAL")
	title_label.text = Loc.tr_pair("ПВП 12×12 • РАУНД %d", "PVP 12×12 • ROUND %d") % rn
	score_label.text = Loc.tr_pair("ТЫ: %d/2", "YOU: %d/2") % self_wins
	best_label.text = "%s: %d/2" % [rival_name, rival_wins]
	pip_row.visible = true
	coin_moves_label.text = Loc.tr_pair("Ходы:", "Moves:")
	_moves_left_for_coin = self_moves
	_update_coin_pips()
	danger_bar.value = warn_prog

	if ph == PvPArenaModel.Phase.COUNTDOWN:
		timer_label.text = Loc.tr_pair("Отсчёт...", "Countdown...")
	elif ph == PvPArenaModel.Phase.TELEPORT_FREEZE:
		timer_label.text = Loc.tr_pair("СТОП %.1fс", "FREEZE %.1fs") % maxf(tp_tm, 0.0)
	else:
		timer_label.text = "%s: %d/5" % [rival_name, rival_moves]

	if self_q > 0.0:
		form_label.text = Loc.tr_pair("Ферзь: %.1fс", "Queen: %.1fs") % self_q
	else:
		form_label.text = Loc.tr_pair("Форма: %s", "Form: %s") % ChessRules.get_piece_name(self_piece)
	form_label.add_theme_color_override("font_color", ChessRules.get_piece_color(self_piece))

	if self_cd > 0.01:
		combo_label.text = Loc.tr_pair("КД: %.1fс", "CD: %.1fs") % self_cd
		combo_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.28, 1.0))
	else:
		combo_label.text = Loc.tr_pair("Ход готов!", "Ready!")
		combo_label.add_theme_color_override("font_color", Color(0.42, 0.94, 0.62, 1.0))

	var tags: Array[String] = []
	if ph == PvPArenaModel.Phase.TELEPORT_FREEZE:
		tags.append(Loc.tr_pair("ТЕЛЕПОРТ %.1fс", "TELEPORT %.1fs") % maxf(tp_tm, 0.0) if tp_who == 0 else Loc.tr_pair("ЗАМОРОЖЕН!", "FROZEN!"))
	if self_sh > 0.0:
		tags.append(Loc.tr_pair("ЩИТ:%.0fс", "SHIELD:%.0fs") % self_sh)
	if self_q > 0.0:
		tags.append(Loc.tr_pair("ФЕРЗЬ:%.1fс", "QUEEN:%.1fs") % self_q)
	if shared_slow > 0.0:
		tags.append(Loc.tr_pair("ЧАСЫ:%.0fс", "SLOW:%.0fs") % shared_slow)

	if not tags.is_empty():
		hint_label.text = " | ".join(tags)
		hint_label.add_theme_color_override("font_color", Color(0.42, 0.90, 0.96, 1.0))
	else:
		hint_label.text = Loc.tr_pair("Сруби соперника • 3 монеты • До 2 побед", "Capture rival • 3 coins • First to 2 wins")
		hint_label.add_theme_color_override("font_color", Color(0.74, 0.72, 0.84, 1.0))

	if _is_mobile:
		rook_button.text = Loc.tr_pair("Ладья (+) прямые", "Rook (+) straight")
		bishop_button.text = Loc.tr_pair("Слон (×) диаг.", "Bishop (×) diag.")
		knight_button.text = Loc.tr_pair("Конь (Г) прыжок", "Knight (L) leap")
		restart_button.text = Loc.tr_pair("Выйти", "Leave") if _is_duel else Loc.tr_pair("Заново", "Restart")
	else:
		rook_button.text = Loc.tr_pair("[%s] Ладья (+) прямые", "[%s] Rook (+) straight") % SettingsManager.get_key_label(_settings.key_rook)
		bishop_button.text = Loc.tr_pair("[%s] Слон (×) диаг.", "[%s] Bishop (×) diag.") % SettingsManager.get_key_label(_settings.key_bishop)
		knight_button.text = Loc.tr_pair("[%s] Конь (Г) прыжок", "[%s] Knight (L) leap") % SettingsManager.get_key_label(_settings.key_knight)
		restart_button.text = Loc.tr_pair("Выйти", "Leave") if _is_duel else (Loc.tr_pair("[%s] Заново", "[%s] Restart") % SettingsManager.get_key_label(_settings.key_restart))

	var can_act: bool = (_app_state == AppState.PLAYING) and not _is_modal_open() and self_q <= 0.0 and (ph == PvPArenaModel.Phase.FIGHTING or ph == PvPArenaModel.Phase.COUNTDOWN)
	rook_button.disabled = (not can_act) or self_piece == ChessRules.PieceType.ROOK
	bishop_button.disabled = (not can_act) or self_piece == ChessRules.PieceType.BISHOP
	knight_button.disabled = (not can_act) or self_piece == ChessRules.PieceType.KNIGHT
	pause_hud_button.visible = _is_pvp_bot


func _show_pvp_match_result(did_win: bool, self_wins: int, rival_wins: int, reason: String) -> void:
	_app_state = AppState.GAME_OVER
	_sfx.set_music_ducked(true)
	board_view.set_pvp_top_status("")
	if did_win:
		_sfx.play_achievement()
		duel_result_title.text = Loc.tr_pair("ПОБЕДА В МАТЧЕ!", "MATCH VICTORY!")
		duel_result_title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28, 1.0))
	else:
		_sfx.play_game_over()
		duel_result_title.text = Loc.tr_pair("ПОРАЖЕНИЕ В МАТЧЕ", "MATCH DEFEAT")
		duel_result_title.add_theme_color_override("font_color", Color(1.0, 0.34, 0.34, 1.0))

	var opp_lbl: String = Loc.tr_pair("ИИ-Бот", "AI Bot") if _is_pvp_bot else Loc.tr_pair("Соперник", "Rival")
	duel_result_reason.text = reason
	duel_result_score.text = Loc.tr_pair("ПвП 12×12 | Ты: %d — %d :%s", "PvP 12×12 | You: %d — %d :%s") % [self_wins, rival_wins, opp_lbl]
	duel_rematch_button.disabled = (not _is_pvp_bot) and (not _duel_opponent_connected)
	duel_rematch_status.text = "" if (_is_pvp_bot or _duel_opponent_connected) else Loc.tr_pair("Соперник отключился.", "Opponent disconnected.")
	_update_overlays()
