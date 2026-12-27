extends Node2D

## Главный контроллер игры (дирижёр).
## Реалтайм-аркада с расширением арены (7x7 -> 8x8 -> 9x9 -> 10x10 на 250 / 750 / 1500 очках),
## сменой паттерна стен, строгими цветными монетами, лимитом 5 ходов и ускоряющимся таймером атак (2.2с -> 1.5с).

const START_CELL: Vector2i = Vector2i(3, 3)
const TARGET_COIN_COUNT: int = 2
const POINTS_PER_COIN: int = 10
const MAX_MOVES_WITHOUT_COIN: int = 5
const GUARANTEED_COIN_REACH_MOVES: int = 4
const HAZARD_COOLDOWN_DURATION: float = 0.45
const EXPANSION_BREATHER_DURATION: float = 1.2
const SAVE_PATH: String = "user://save_data.cfg"

enum HazardPhase {
	WAITING_FIRST_MOVE,
	COOLDOWN,
	WARNING,
}

@onready var board_view: BoardView = $BoardView
@onready var title_label: Label = $HUD/Panel/Margin/VBox/TitleLabel
@onready var score_label: Label = $HUD/Panel/Margin/VBox/ScoreRow/ScoreLabel
@onready var best_label: Label = $HUD/Panel/Margin/VBox/ScoreRow/BestLabel
@onready var coin_moves_label: Label = $HUD/Panel/Margin/VBox/InfoRow/CoinMovesLabel
@onready var timer_label: Label = $HUD/Panel/Margin/VBox/InfoRow/TimerLabel
@onready var form_label: Label = $HUD/Panel/Margin/VBox/FormLabel
@onready var rook_button: Button = $HUD/Panel/Margin/VBox/FormButtons/RookButton
@onready var bishop_button: Button = $HUD/Panel/Margin/VBox/FormButtons/BishopButton
@onready var knight_button: Button = $HUD/Panel/Margin/VBox/FormButtons/KnightButton
@onready var restart_button: Button = $HUD/Panel/Margin/VBox/RestartButton

@onready var game_over_overlay: Control = $GameOverOverlay
@onready var game_over_reason_label: Label = $GameOverOverlay/Center/VBox/GameOverReasonLabel
@onready var game_over_score_label: Label = $GameOverOverlay/Center/VBox/GameOverScoreLabel
@onready var new_record_label: Label = $GameOverOverlay/Center/VBox/NewRecordLabel
@onready var play_again_button: Button = $GameOverOverlay/Center/VBox/PlayAgainButton

var _arena_stage: int = 0
var _board_size: int = ChessRules.DEFAULT_BOARD_SIZE
var _player_cell: Vector2i = START_CELL
var _current_piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
var _valid_moves: Array[Vector2i] = []
var _wall_cells: Array[Vector2i] = []
var _coins: Array[CoinData] = []
var _warning_cells: Array[Vector2i] = []
var _score: int = 0
var _best_score: int = 0
var _is_new_record: bool = false
var _moves_count: int = 0
var _moves_left_for_coin: int = MAX_MOVES_WITHOUT_COIN
var _is_game_over: bool = false

var _hazard_phase: HazardPhase = HazardPhase.WAITING_FIRST_MOVE
var _hazard_timer: float = 0.0
var _current_warning_duration: float = HazardDirector.BASE_WARNING_DURATION
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_load_best_score()
	_style_form_buttons()

	board_view.cell_clicked.connect(_on_board_cell_clicked)
	rook_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.ROOK))
	bishop_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.BISHOP))
	knight_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.KNIGHT))
	restart_button.pressed.connect(_start_new_run)
	play_again_button.pressed.connect(_start_new_run)

	_start_new_run()


func _process(delta: float) -> void:
	if _is_game_over:
		return

	match _hazard_phase:
		HazardPhase.WAITING_FIRST_MOVE:
			return
		HazardPhase.COOLDOWN:
			_hazard_timer -= delta
			if _hazard_timer <= 0.0:
				_spawn_warning_wave()
		HazardPhase.WARNING:
			_hazard_timer -= delta
			if _hazard_timer <= 0.0:
				_resolve_hazard_strike()
			else:
				board_view.set_warning_progress(_get_warning_progress())
				_update_timer_label()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		match key_event.keycode:
			KEY_1:
				_switch_piece(ChessRules.PieceType.ROOK)
			KEY_2:
				_switch_piece(ChessRules.PieceType.BISHOP)
			KEY_3:
				_switch_piece(ChessRules.PieceType.KNIGHT)
			KEY_R:
				_start_new_run()


func _style_form_buttons() -> void:
	_style_form_button(rook_button, ChessRules.PieceType.ROOK)
	_style_form_button(bishop_button, ChessRules.PieceType.BISHOP)
	_style_form_button(knight_button, ChessRules.PieceType.KNIGHT)


func _style_form_button(btn: Button, piece: ChessRules.PieceType) -> void:
	var col: Color = ChessRules.get_piece_color(piece)
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", col.lightened(0.2))
	btn.add_theme_color_override("font_disabled_color", col.lightened(0.35))


func _start_new_run() -> void:
	_arena_stage = 0
	_board_size = ArenaPatterns.get_board_size(_arena_stage)
	_player_cell = START_CELL
	_current_piece = ChessRules.PieceType.ROOK
	_score = 0
	_is_new_record = false
	_moves_count = 0
	_moves_left_for_coin = MAX_MOVES_WITHOUT_COIN
	_is_game_over = false
	_hazard_phase = HazardPhase.WAITING_FIRST_MOVE
	_hazard_timer = 0.0
	_current_warning_duration = HazardDirector.BASE_WARNING_DURATION
	_coins.clear()
	_warning_cells.clear()

	board_view.clear_strike()
	board_view.clear_popups()
	board_view.clear_banner()
	game_over_overlay.visible = false

	_wall_cells = ArenaPatterns.generate_walls(_arena_stage, _board_size, _player_cell, _rng)
	for _i: int in range(TARGET_COIN_COUNT):
		_spawn_coin()

	_refresh_state(false)


func _switch_piece(new_piece: ChessRules.PieceType) -> void:
	if _is_game_over:
		return
	if _current_piece == new_piece:
		return

	_current_piece = new_piece
	_refresh_state(false)


func _on_board_cell_clicked(target_cell: Vector2i) -> void:
	if _is_game_over:
		return
	if not _valid_moves.has(target_cell):
		return

	_player_cell = target_cell
	_moves_count += 1

	var expanded: bool = false
	if _try_collect_coin_at_player():
		_moves_left_for_coin = MAX_MOVES_WITHOUT_COIN
		expanded = _check_arena_expansion()
	else:
		_moves_left_for_coin -= 1
		if _moves_left_for_coin <= 0:
			_warning_cells.clear()
			_trigger_game_over([], "Не взял монету за 5 ходов!")
			return

	if expanded:
		_refresh_state(false)
		return

	# Запускаем цикл реалтайм-атак после первого хода игрока
	if _hazard_phase == HazardPhase.WAITING_FIRST_MOVE:
		_spawn_warning_wave()
		return

	_refresh_state(true)


func _try_collect_coin_at_player() -> bool:
	var coin_index: int = _find_coin_index(_player_cell)
	if coin_index == -1:
		return false

	var coin: CoinData = _coins[coin_index]
	if coin.target_piece != _current_piece:
		return false

	_coins.remove_at(coin_index)
	_score += POINTS_PER_COIN
	board_view.spawn_score_popup(
		_player_cell,
		"+%d" % POINTS_PER_COIN,
		ChessRules.get_piece_color(coin.target_piece)
	)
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

	# Убираем монеты, попавшие под новые стены или ставшие дальше 4 ходов, и доспавниваем до нормы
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

	# Даём честную передышку (1.2с) при перестройке арены
	_warning_cells.clear()
	board_view.clear_strike()
	_hazard_phase = HazardPhase.COOLDOWN
	_hazard_timer = EXPANSION_BREATHER_DURATION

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


func _spawn_warning_wave() -> void:
	var moves_budget: int = mini(GUARANTEED_COIN_REACH_MOVES, _moves_left_for_coin)
	_warning_cells = HazardDirector.generate_warnings(
		_rng,
		_player_cell,
		_current_piece,
		_wall_cells,
		_coins,
		moves_budget,
		_score,
		_board_size
	)
	_current_warning_duration = HazardDirector.get_warning_duration(_score)
	_hazard_phase = HazardPhase.WARNING
	_hazard_timer = _current_warning_duration
	_refresh_state(true)


func _resolve_hazard_strike() -> void:
	var strike_cells: Array[Vector2i] = _warning_cells.duplicate()
	_warning_cells.clear()

	if strike_cells.has(_player_cell):
		_trigger_game_over(strike_cells, "Попал под красный удар!")
		return

	board_view.flash_strike(strike_cells, false)
	_hazard_phase = HazardPhase.COOLDOWN
	_hazard_timer = HAZARD_COOLDOWN_DURATION
	_refresh_state(false)


func _trigger_game_over(lethal_cells: Array[Vector2i], reason: String) -> void:
	_is_game_over = true
	_check_and_save_best_score()
	if not lethal_cells.is_empty():
		board_view.flash_strike(lethal_cells, true)
	_refresh_state(false)

	game_over_reason_label.text = reason
	game_over_score_label.text = "Счёт: %d  |  Рекорд: %d" % [_score, _best_score]
	new_record_label.visible = _is_new_record
	game_over_overlay.visible = true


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
			# Гарантируем, что до этой монеты реально дойти и забрать её за <= 4 хода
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
	if _hazard_phase != HazardPhase.WARNING or _current_warning_duration <= 0.0:
		return 0.0
	return clampf(1.0 - (_hazard_timer / _current_warning_duration), 0.0, 1.0)


func _refresh_state(animate_move: bool) -> void:
	_valid_moves = ChessRules.get_valid_moves(_player_cell, _current_piece, _wall_cells, _board_size)
	board_view.set_board_state(
		_board_size,
		_player_cell,
		_current_piece,
		_valid_moves,
		_wall_cells,
		_coins,
		_warning_cells,
		_get_warning_progress(),
		_is_game_over,
		animate_move
	)
	_update_hud()


func _update_hud() -> void:
	var next_goal: int = ArenaPatterns.get_next_threshold(_arena_stage)
	if next_goal > 0:
		title_label.text = "INTEGRA %dx%d  (→%d)" % [_board_size, _board_size, next_goal]
	else:
		title_label.text = "INTEGRA %dx%d  MAX" % [_board_size, _board_size]

	score_label.text = "Очки: %d" % _score
	best_label.text = "Рекорд: %d" % _best_score
	coin_moves_label.text = "До монеты: %d" % _moves_left_for_coin
	if _moves_left_for_coin <= 1:
		coin_moves_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35, 1.0))
	elif _moves_left_for_coin == 2:
		coin_moves_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.28, 1.0))
	else:
		coin_moves_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 1.0))

	form_label.text = "Форма: %s  (ход %d)" % [ChessRules.get_piece_name(_current_piece), _moves_count]
	form_label.add_theme_color_override("font_color", ChessRules.get_piece_color(_current_piece))
	_update_timer_label()

	rook_button.disabled = _is_game_over or _current_piece == ChessRules.PieceType.ROOK
	bishop_button.disabled = _is_game_over or _current_piece == ChessRules.PieceType.BISHOP
	knight_button.disabled = _is_game_over or _current_piece == ChessRules.PieceType.KNIGHT


func _update_timer_label() -> void:
	if _is_game_over:
		timer_label.text = "Стоп"
	elif _hazard_phase == HazardPhase.WARNING:
		timer_label.text = "Удар: %.1fс" % maxf(_hazard_timer, 0.0)
	elif _hazard_phase == HazardPhase.COOLDOWN:
		timer_label.text = "Удар: ..."
	else:
		timer_label.text = "Старт: 1 ход"


func _check_and_save_best_score() -> void:
	if _score > _best_score:
		_best_score = _score
		_is_new_record = true
		var config: ConfigFile = ConfigFile.new()
		config.set_value("progress", "best_score", _best_score)
		config.save(SAVE_PATH)


func _load_best_score() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		_best_score = int(config.get_value("progress", "best_score", 0))
