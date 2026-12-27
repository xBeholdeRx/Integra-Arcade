extends Node2D

## Главный контроллер игры (дирижёр).
## Хранит состояние партии (позиция игрока, текущая фигура, монеты, очки)
## и связывает BoardView с интерфейсом HUD.

const START_CELL: Vector2i = Vector2i(3, 3)
const TARGET_COIN_COUNT: int = 2
const POINTS_PER_COIN: int = 10

@onready var board_view: BoardView = $BoardView
@onready var score_label: Label = $HUD/Panel/Margin/VBox/ScoreLabel
@onready var moves_label: Label = $HUD/Panel/Margin/VBox/MovesLabel
@onready var form_label: Label = $HUD/Panel/Margin/VBox/FormLabel
@onready var rook_button: Button = $HUD/Panel/Margin/VBox/FormButtons/RookButton
@onready var bishop_button: Button = $HUD/Panel/Margin/VBox/FormButtons/BishopButton
@onready var knight_button: Button = $HUD/Panel/Margin/VBox/FormButtons/KnightButton
@onready var restart_button: Button = $HUD/Panel/Margin/VBox/RestartButton

var _player_cell: Vector2i = START_CELL
var _current_piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
var _valid_moves: Array[Vector2i] = []
var _coin_cells: Array[Vector2i] = []
var _score: int = 0
var _moves_count: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()

	board_view.cell_clicked.connect(_on_board_cell_clicked)
	rook_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.ROOK))
	bishop_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.BISHOP))
	knight_button.pressed.connect(func() -> void: _switch_piece(ChessRules.PieceType.KNIGHT))
	restart_button.pressed.connect(_start_new_run)

	_start_new_run()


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
	_moves_count = 0
	_coin_cells.clear()

	for _i: int in range(TARGET_COIN_COUNT):
		_spawn_coin()

	_refresh_state(false)


func _switch_piece(new_piece: ChessRules.PieceType) -> void:
	if _current_piece == new_piece:
		return
	_current_piece = new_piece
	_refresh_state(false)


func _on_board_cell_clicked(target_cell: Vector2i) -> void:
	if not _valid_moves.has(target_cell):
		return

	_player_cell = target_cell
	_moves_count += 1

	var coin_index: int = _coin_cells.find(_player_cell)
	if coin_index != -1:
		_coin_cells.remove_at(coin_index)
		_score += POINTS_PER_COIN
		_spawn_coin()

	_refresh_state(true)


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


func _refresh_state(animate_move: bool) -> void:
	_valid_moves = ChessRules.get_valid_moves(_player_cell, _current_piece)
	board_view.set_board_state(_player_cell, _current_piece, _valid_moves, _coin_cells, animate_move)
	_update_hud()


func _update_hud() -> void:
	score_label.text = "Очки: %d" % _score
	moves_label.text = "Ходы: %d" % _moves_count
	form_label.text = "Форма: %s" % ChessRules.get_piece_name(_current_piece)

	rook_button.disabled = _current_piece == ChessRules.PieceType.ROOK
	bishop_button.disabled = _current_piece == ChessRules.PieceType.BISHOP
	knight_button.disabled = _current_piece == ChessRules.PieceType.KNIGHT
