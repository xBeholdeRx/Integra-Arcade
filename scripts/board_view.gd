class_name BoardView
extends Node2D

## Отвечает за отрисовку доски 7x7, монет, фигуры игрока и обработку кликов мыши.
## Позже здесь можно легко заменить геометрические фигуры на пиксельные спрайты (.png).

signal cell_clicked(cell: Vector2i)

const TILE_SIZE: int = 44
const BOARD_PIXEL_SIZE: int = ChessRules.BOARD_SIZE * TILE_SIZE

const COLOR_BORDER: Color = Color(0.22, 0.25, 0.33, 1.0)
const COLOR_TILE_LIGHT: Color = Color(0.18, 0.21, 0.28, 1.0)
const COLOR_TILE_DARK: Color = Color(0.13, 0.15, 0.21, 1.0)
const COLOR_MOVE_FILL: Color = Color(0.20, 0.78, 0.65, 0.24)
const COLOR_MOVE_DOT: Color = Color(0.32, 0.92, 0.78, 0.85)
const COLOR_COIN_TARGET: Color = Color(1.0, 0.84, 0.25, 0.42)
const COLOR_HOVER_BORDER: Color = Color(0.95, 0.96, 1.0, 0.65)
const COLOR_COIN_OUTER: Color = Color(0.98, 0.78, 0.18, 1.0)
const COLOR_COIN_INNER: Color = Color(1.0, 0.93, 0.55, 1.0)
const COLOR_PLAYER_BASE: Color = Color(0.95, 0.97, 1.0, 1.0)
const COLOR_PLAYER_OUTLINE: Color = Color(0.15, 0.55, 0.95, 1.0)

var _player_cell: Vector2i = Vector2i(3, 3)
var _player_piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
var _valid_moves: Array[Vector2i] = []
var _coin_cells: Array[Vector2i] = []
var _hovered_cell: Vector2i = Vector2i(-1, -1)

var _player_visual_pos: Vector2 = Vector2.ZERO
var _move_tween: Tween


func _ready() -> void:
	_player_visual_pos = grid_to_local_center(_player_cell)
	queue_redraw()


func set_board_state(
	player_cell: Vector2i,
	player_piece: ChessRules.PieceType,
	valid_moves: Array[Vector2i],
	coin_cells: Array[Vector2i],
	animate_move: bool = true
) -> void:
	var moved: bool = player_cell != _player_cell
	_player_cell = player_cell
	_player_piece = player_piece
	_valid_moves = valid_moves.duplicate()
	_coin_cells = coin_cells.duplicate()

	var target_pos: Vector2 = grid_to_local_center(_player_cell)
	if animate_move and moved:
		if _move_tween != null and _move_tween.is_running():
			_move_tween.kill()
		_move_tween = create_tween()
		_move_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_move_tween.tween_method(_set_player_visual_pos, _player_visual_pos, target_pos, 0.12)
	else:
		_player_visual_pos = target_pos

	queue_redraw()


func grid_to_local_center(cell: Vector2i) -> Vector2:
	return Vector2(
		cell.x * TILE_SIZE + TILE_SIZE * 0.5,
		cell.y * TILE_SIZE + TILE_SIZE * 0.5
	)


func local_to_grid(local_pos: Vector2) -> Vector2i:
	if local_pos.x < 0.0 or local_pos.y < 0.0:
		return Vector2i(-1, -1)
	if local_pos.x >= BOARD_PIXEL_SIZE or local_pos.y >= BOARD_PIXEL_SIZE:
		return Vector2i(-1, -1)
	return Vector2i(
		floori(local_pos.x / float(TILE_SIZE)),
		floori(local_pos.y / float(TILE_SIZE))
	)


func _set_player_visual_pos(pos: Vector2) -> void:
	_player_visual_pos = pos
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var cell: Vector2i = local_to_grid(get_local_mouse_position())
		if cell != _hovered_cell:
			_hovered_cell = cell
			queue_redraw()
	elif event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			var clicked: Vector2i = local_to_grid(get_local_mouse_position())
			if ChessRules.is_inside_board(clicked):
				cell_clicked.emit(clicked)


func _draw() -> void:
	# Рамка вокруг доски
	draw_rect(Rect2(-4, -4, BOARD_PIXEL_SIZE + 8, BOARD_PIXEL_SIZE + 8), COLOR_BORDER, true)

	# Клетки шахматной доски 7x7
	for y: int in range(ChessRules.BOARD_SIZE):
		for x: int in range(ChessRules.BOARD_SIZE):
			var tile_rect: Rect2 = Rect2(x * TILE_SIZE, y * TILE_SIZE, TILE_SIZE, TILE_SIZE)
			var tile_color: Color = COLOR_TILE_LIGHT if (x + y) % 2 == 0 else COLOR_TILE_DARK
			draw_rect(tile_rect, tile_color, true)

	# Подсветка доступных ходов
	for move_cell: Vector2i in _valid_moves:
		var move_rect: Rect2 = Rect2(
			move_cell.x * TILE_SIZE + 2,
			move_cell.y * TILE_SIZE + 2,
			TILE_SIZE - 4,
			TILE_SIZE - 4
		)
		var has_coin: bool = _coin_cells.has(move_cell)
		draw_rect(move_rect, COLOR_COIN_TARGET if has_coin else COLOR_MOVE_FILL, true)
		if not has_coin:
			draw_circle(grid_to_local_center(move_cell), 4.0, COLOR_MOVE_DOT)

	# Подсветка клетки под курсором
	if ChessRules.is_inside_board(_hovered_cell):
		var hover_rect: Rect2 = Rect2(
			_hovered_cell.x * TILE_SIZE + 1,
			_hovered_cell.y * TILE_SIZE + 1,
			TILE_SIZE - 2,
			TILE_SIZE - 2
		)
		draw_rect(hover_rect, COLOR_HOVER_BORDER, false, 2.0)

	# Монеты
	for coin_cell: Vector2i in _coin_cells:
		_draw_coin(grid_to_local_center(coin_cell))

	# Фигура игрока
	_draw_player_piece(_player_visual_pos, _player_piece)


func _draw_coin(center: Vector2) -> void:
	draw_rect(Rect2(center.x - 8, center.y - 8, 16, 16), COLOR_COIN_OUTER, true)
	draw_rect(Rect2(center.x - 5, center.y - 5, 10, 10), COLOR_COIN_INNER, true)
	draw_rect(Rect2(center.x - 2, center.y - 4, 4, 8), COLOR_COIN_OUTER, true)


func _draw_player_piece(center: Vector2, piece: ChessRules.PieceType) -> void:
	# Подставка-основание фигуры
	draw_rect(Rect2(center.x - 13, center.y + 8, 26, 6), COLOR_PLAYER_OUTLINE, true)
	draw_rect(Rect2(center.x - 11, center.y + 9, 22, 4), COLOR_PLAYER_BASE, true)

	match piece:
		ChessRules.PieceType.ROOK:
			# Башня ладьи с зубцами
			draw_rect(Rect2(center.x - 10, center.y - 10, 20, 19), COLOR_PLAYER_OUTLINE, true)
			draw_rect(Rect2(center.x - 8, center.y - 8, 16, 16), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x - 10, center.y - 14, 5, 6), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x - 2.5, center.y - 14, 5, 6), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x + 5, center.y - 14, 5, 6), COLOR_PLAYER_BASE, true)
		ChessRules.PieceType.BISHOP:
			# Заострённая митра слона
			var outer_poly: PackedVector2Array = PackedVector2Array([
				Vector2(center.x, center.y - 15),
				Vector2(center.x + 11, center.y - 1),
				Vector2(center.x + 8, center.y + 9),
				Vector2(center.x - 8, center.y + 9),
				Vector2(center.x - 11, center.y - 1),
			])
			var inner_poly: PackedVector2Array = PackedVector2Array([
				Vector2(center.x, center.y - 12),
				Vector2(center.x + 8, center.y - 1),
				Vector2(center.x + 6, center.y + 7),
				Vector2(center.x - 6, center.y + 7),
				Vector2(center.x - 8, center.y - 1),
			])
			draw_polygon(outer_poly, PackedColorArray([COLOR_PLAYER_OUTLINE]))
			draw_polygon(inner_poly, PackedColorArray([COLOR_PLAYER_BASE]))
			draw_line(
				Vector2(center.x - 3, center.y - 4),
				Vector2(center.x + 4, center.y + 2),
				COLOR_PLAYER_OUTLINE,
				2.0
			)
		ChessRules.PieceType.KNIGHT:
			# Силуэт коня
			var outer_poly: PackedVector2Array = PackedVector2Array([
				Vector2(center.x - 7, center.y + 9),
				Vector2(center.x - 9, center.y - 6),
				Vector2(center.x - 3, center.y - 14),
				Vector2(center.x + 11, center.y - 9),
				Vector2(center.x + 10, center.y - 2),
				Vector2(center.x + 2, center.y - 2),
				Vector2(center.x + 8, center.y + 9),
			])
			draw_polygon(outer_poly, PackedColorArray([COLOR_PLAYER_OUTLINE]))
			draw_rect(Rect2(center.x - 5, center.y - 10, 10, 17), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x + 1, center.y - 10, 8, 6), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x + 2, center.y - 8, 2, 2), COLOR_PLAYER_OUTLINE, true)
