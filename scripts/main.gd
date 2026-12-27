extends Node2D

## Главный контроллер игры (дирижёр).
## Реалтайм-аркада: свободное переключение фигур, красные зоны бьют по таймеру 1.5 сек,
## сбор монет, экран Game Over и сохранение рекорда.

const START_CELL: Vector2i = Vector2i(3, 3)
const TARGET_COIN_COUNT: int = 2
const POINTS_PER_COIN: int = 10
const HAZARD_WARNING_DURATION: float = 1.5
const HAZARD_COOLDOWN_DURATION: float = 0.45
const SAVE_PATH: String = "user://save_data.cfg"

enum HazardPhase {
	WAITING_FIRST_MOVE,
	COOLDOWN,
	WARNING,
}

@onready var board_view: BoardView = $BoardView
@onready var score_label: Label = $HUD/Panel/Margin/VBox/ScoreRow/ScoreLabel
@onready var best_label: Label = $HUD/Panel/Margin/VBox/ScoreRow/BestLabel
@onready var moves_label: Label = $HUD/Panel/Margin/VBox/InfoRow/MovesLabel
@onready var timer_label: Label = $HUD/Panel/Margin/VBox/InfoRow/TimerLabel
@onready var form_label: Label = $HUD/Panel/Margin/VBox/FormLabel
@onready var rook_button: Button = $HUD/Panel/Margin/VBox/FormButtons/RookButton
@onready var bishop_button: Button = $HUD/Panel/Margin/VBox/FormButtons/BishopButton
@onready var knight_button: Button = $HUD/Panel/Margin/VBox/FormButtons/KnightButton
@onready var restart_button: Button = $HUD/Panel/Margin/VBox/RestartButton

@onready var game_over_overlay: Control = $GameOverOverlay
@onready var game_over_score_label: Label = $GameOverOverlay/Center/VBox/GameOverScoreLabel
@onready var new_record_label: Label = $GameOverOverlay/Center/VBox/NewRecordLabel
@onready var play_again_button: Button = $GameOverOverlay/Center/VBox/PlayAgainButton

var _player_cell: Vector2i = START_CELL
var _current_piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
var _valid_moves: Array[Vector2i] = []
var _coin_cells: Array[Vector2i] = []
var _warning_cells: Array[Vector2i] = []
var _score: int = 0
var _best_score: int = 0
var _is_new_record: bool = false
var _moves_count: int = 0
var _is_game_over: bool = false

var _hazard_phase: HazardPhase = HazardPhase.WAITING_FIRST_MOVE
var _hazard_timer: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_load_best_score()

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
				var progress: float = 1.0 - (_hazard_timer / HAZARD_WARNING_DURATION)
				board_view.set_warning_progress(progress)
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


func _start_new_run() -> void:
	_player_cell = START_CELL
	_current_piece = ChessRules.PieceType.ROOK
	_score = 0
	_is_new_record = false
	_moves_count = 0
	_is_game_over = false
	_hazard_phase = HazardPhase.WAITING_FIRST_MOVE
	_hazard_timer = 0.0
	_coin_cells.clear()
	_warning_cells.clear()

	board_view.clear_strike()
	game_over_overlay.visible = false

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

	# Подбор монеты
	var coin_index: int = _coin_cells.find(_player_cell)
	if coin_index != -1:
		_coin_cells.remove_at(coin_index)
		_score += POINTS_PER_COIN
		_check_and_save_best_score()
		_spawn_coin()

	# Запускаем цикл реалтайм-атак после первого хода игрока
	if _hazard_phase == HazardPhase.WAITING_FIRST_MOVE:
		_spawn_warning_wave()
		return

	_refresh_state(true)


func _spawn_warning_wave() -> void:
	_warning_cells = HazardDirector.generate_warnings(_rng, _player_cell, _score)
	_hazard_phase = HazardPhase.WARNING
	_hazard_timer = HAZARD_WARNING_DURATION
	_refresh_state(true)


func _resolve_hazard_strike() -> void:
	var strike_cells: Array[Vector2i] = _warning_cells.duplicate()
	_warning_cells.clear()

	if strike_cells.has(_player_cell):
		_trigger_game_over(strike_cells)
		return

	board_view.flash_strike(strike_cells, false)
	_hazard_phase = HazardPhase.COOLDOWN
	_hazard_timer = HAZARD_COOLDOWN_DURATION
	_refresh_state(false)


func _trigger_game_over(lethal_cells: Array[Vector2i]) -> void:
	_is_game_over = true
	_check_and_save_best_score()
	board_view.flash_strike(lethal_cells, true)
	_refresh_state(false)

	game_over_score_label.text = "Счёт: %d  |  Рекорд: %d" % [_score, _best_score]
	new_record_label.visible = _is_new_record
	game_over_overlay.visible = true


func _spawn_coin() -> void:
	var free_cells: Array[Vector2i] = []
	for y: int in range(ChessRules.BOARD_SIZE):
		for x: int in range(ChessRules.BOARD_SIZE):
			var cell: Vector2i = Vector2i(x, y)
			if cell == _player_cell or _coin_cells.has(cell):
				continue
			free_cells.append(cell)

	if free_cells.is_empty():
		return

	var chosen_index: int = _rng.randi_range(0, free_cells.size() - 1)
	_coin_cells.append(free_cells[chosen_index])


func _get_warning_progress() -> float:
	if _hazard_phase != HazardPhase.WARNING:
		return 0.0
	return clampf(1.0 - (_hazard_timer / HAZARD_WARNING_DURATION), 0.0, 1.0)


func _refresh_state(animate_move: bool) -> void:
	_valid_moves = ChessRules.get_valid_moves(_player_cell, _current_piece)
	board_view.set_board_state(
		_player_cell,
		_current_piece,
		_valid_moves,
		_coin_cells,
		_warning_cells,
		_get_warning_progress(),
		_is_game_over,
		animate_move
	)
	_update_hud()


func _update_hud() -> void:
	score_label.text = "Очки: %d" % _score
	best_label.text = "Рекорд: %d" % _best_score
	moves_label.text = "Ходы: %d" % _moves_count
	form_label.text = "Форма: %s" % ChessRules.get_piece_name(_current_piece)
	_update_timer_label()

	rook_button.disabled = _is_game_over or _current_piece == ChessRules.PieceType.ROOK
	bishop_button.disabled = _is_game_over or _current_piece == ChessRules.PieceType.BISHOP
	knight_button.disabled = _is_game_over or _current_piece == ChessRules.PieceType.KNIGHT


func _update_timer_label() -> void:
	if _is_game_over:
		timer_label.text = "Удар!"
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
