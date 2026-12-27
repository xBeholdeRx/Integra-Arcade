class_name BoardView
extends Node2D

## Отвечает за отрисовку доски 7x7, каменных стен, цветных монет,
## опасных зон с таймером, вспышек ударов, всплывающих очков и фигуры игрока.

signal cell_clicked(cell: Vector2i)

const TILE_SIZE: int = 44
const BOARD_PIXEL_SIZE: int = ChessRules.BOARD_SIZE * TILE_SIZE

const COLOR_BORDER: Color = Color(0.22, 0.25, 0.33, 1.0)
const COLOR_TILE_LIGHT: Color = Color(0.18, 0.21, 0.28, 1.0)
const COLOR_TILE_DARK: Color = Color(0.13, 0.15, 0.21, 1.0)
const COLOR_WALL_BASE: Color = Color(0.08, 0.09, 0.13, 1.0)
const COLOR_WALL_BODY: Color = Color(0.30, 0.34, 0.43, 1.0)
const COLOR_WALL_TOP: Color = Color(0.42, 0.47, 0.58, 1.0)
const COLOR_WALL_EDGE: Color = Color(0.56, 0.62, 0.74, 1.0)
const COLOR_MOVE_FILL: Color = Color(0.20, 0.78, 0.65, 0.22)
const COLOR_MOVE_DOT: Color = Color(0.32, 0.92, 0.78, 0.85)
const COLOR_MOVE_DANGER_DOT: Color = Color(1.0, 0.62, 0.35, 0.95)
const COLOR_COIN_TARGET: Color = Color(1.0, 0.88, 0.35, 0.36)
const COLOR_WARNING_BG: Color = Color(0.95, 0.18, 0.22, 0.18)
const COLOR_WARNING_CHARGE: Color = Color(0.98, 0.24, 0.24, 0.48)
const COLOR_WARNING_BORDER: Color = Color(1.0, 0.34, 0.32, 0.92)
const COLOR_STRIKE_FILL: Color = Color(1.0, 0.28, 0.22, 0.80)
const COLOR_STRIKE_CORE: Color = Color(1.0, 0.88, 0.75, 0.88)
const COLOR_HOVER_BORDER: Color = Color(0.95, 0.96, 1.0, 0.65)
const COLOR_COIN_CORE: Color = Color(1.0, 0.96, 0.72, 1.0)
const COLOR_PLAYER_BASE: Color = Color(0.95, 0.97, 1.0, 1.0)
const COLOR_PLAYER_DEAD: Color = Color(1.0, 0.35, 0.35, 1.0)

var _player_cell: Vector2i = Vector2i(3, 3)
var _player_piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
var _valid_moves: Array[Vector2i] = []
var _wall_cells: Array[Vector2i] = []
var _coins: Array[CoinData] = []
var _warning_cells: Array[Vector2i] = []
var _warning_progress: float = 0.0
var _strike_cells: Array[Vector2i] = []
var _is_game_over: bool = false
var _hovered_cell: Vector2i = Vector2i(-1, -1)

var _player_visual_pos: Vector2 = Vector2.ZERO
var _move_tween: Tween
var _strike_alpha: float = 0.0
var _strike_tween: Tween
var _popups: Array[Dictionary] = []


func _ready() -> void:
	_player_visual_pos = grid_to_local_center(_player_cell)
	queue_redraw()


func _process(delta: float) -> void:
	if _popups.is_empty():
		return

	var i: int = _popups.size() - 1
	while i >= 0:
		var popup: Dictionary = _popups[i]
		popup["life"] = float(popup["life"]) - delta
		popup["pos"] = (popup["pos"] as Vector2) + Vector2(0.0, -30.0 * delta)
		if float(popup["life"]) <= 0.0:
			_popups.remove_at(i)
		i -= 1

	queue_redraw()


func set_board_state(
	player_cell: Vector2i,
	player_piece: ChessRules.PieceType,
	valid_moves: Array[Vector2i],
	wall_cells: Array[Vector2i],
	coins: Array[CoinData],
	warning_cells: Array[Vector2i],
	warning_progress: float,
	is_game_over: bool,
	animate_move: bool = true
) -> void:
	var moved: bool = player_cell != _player_cell
	_player_cell = player_cell
	_player_piece = player_piece
	_valid_moves = valid_moves.duplicate()
	_wall_cells = wall_cells.duplicate()
	_coins = coins.duplicate()
	_warning_cells = warning_cells.duplicate()
	_warning_progress = clampf(warning_progress, 0.0, 1.0)
	_is_game_over = is_game_over

	var target_pos: Vector2 = grid_to_local_center(_player_cell)
	if animate_move and moved:
		if _move_tween != null and _move_tween.is_running():
			_move_tween.kill()
		_move_tween = create_tween()
		_move_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_move_tween.tween_method(_set_player_visual_pos, _player_visual_pos, target_pos, 0.10)
	elif not animate_move:
		if _move_tween != null and _move_tween.is_running():
			_move_tween.kill()
		_player_visual_pos = target_pos
	elif _move_tween == null or not _move_tween.is_running():
		_player_visual_pos = target_pos

	queue_redraw()


func set_warning_progress(progress: float) -> void:
	_warning_progress = clampf(progress, 0.0, 1.0)
	queue_redraw()


func spawn_score_popup(cell: Vector2i, text: String, color: Color) -> void:
	_popups.append({
		"pos": grid_to_local_center(cell) + Vector2(0.0, -10.0),
		"text": text,
		"color": color,
		"life": 0.65,
		"max_life": 0.65,
	})
	queue_redraw()


func clear_popups() -> void:
	_popups.clear()
	queue_redraw()


func flash_strike(cells: Array[Vector2i], keep_visible: bool = false) -> void:
	_strike_cells = cells.duplicate()
	if _strike_tween != null and _strike_tween.is_running():
		_strike_tween.kill()

	if _strike_cells.is_empty():
		_strike_alpha = 0.0
		queue_redraw()
		return

	_strike_alpha = 1.0
	queue_redraw()

	if not keep_visible:
		_strike_tween = create_tween()
		_strike_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_strike_tween.tween_method(_set_strike_alpha, 1.0, 0.0, 0.24)


func clear_strike() -> void:
	if _strike_tween != null and _strike_tween.is_running():
		_strike_tween.kill()
	_strike_cells.clear()
	_strike_alpha = 0.0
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


func _has_matching_coin_at(cell: Vector2i) -> bool:
	for coin: CoinData in _coins:
		if coin.cell == cell and coin.target_piece == _player_piece:
			return true
	return false


func _set_player_visual_pos(pos: Vector2) -> void:
	_player_visual_pos = pos
	queue_redraw()


func _set_strike_alpha(alpha: float) -> void:
	_strike_alpha = alpha
	if _strike_alpha <= 0.01:
		_strike_cells.clear()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _is_game_over:
		return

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

	# Каменные блоки (стены)
	for wall_cell: Vector2i in _wall_cells:
		_draw_wall(wall_cell)

	# Опасные клетки с визуальной «зарядкой» из центра к краям (0.0 -> 1.0 за 1.5 сек)
	var border_width: float = 2.0 if _warning_progress < 0.75 else 3.0
	var inner_max: float = float(TILE_SIZE - 4)
	var charge_size: float = lerpf(6.0, inner_max, _warning_progress)

	for warn_cell: Vector2i in _warning_cells:
		var warn_rect: Rect2 = Rect2(
			warn_cell.x * TILE_SIZE + 2,
			warn_cell.y * TILE_SIZE + 2,
			TILE_SIZE - 4,
			TILE_SIZE - 4
		)
		draw_rect(warn_rect, COLOR_WARNING_BG, true)

		var center: Vector2 = grid_to_local_center(warn_cell)
		var charge_rect: Rect2 = Rect2(
			center.x - charge_size * 0.5,
			center.y - charge_size * 0.5,
			charge_size,
			charge_size
		)
		draw_rect(charge_rect, COLOR_WARNING_CHARGE, true)
		draw_rect(warn_rect, COLOR_WARNING_BORDER, false, border_width)

	# Подсветка доступных ходов
	if not _is_game_over:
		for move_cell: Vector2i in _valid_moves:
			var move_rect: Rect2 = Rect2(
				move_cell.x * TILE_SIZE + 2,
				move_cell.y * TILE_SIZE + 2,
				TILE_SIZE - 4,
				TILE_SIZE - 4
			)
			var has_matching_coin: bool = _has_matching_coin_at(move_cell)
			var is_warning: bool = _warning_cells.has(move_cell)
			if not is_warning:
				draw_rect(move_rect, COLOR_COIN_TARGET if has_matching_coin else COLOR_MOVE_FILL, true)
			if not has_matching_coin:
				var dot_color: Color = COLOR_MOVE_DANGER_DOT if is_warning else COLOR_MOVE_DOT
				draw_circle(grid_to_local_center(move_cell), 4.0, dot_color)

	# Вспышка сработавшего удара
	if _strike_alpha > 0.01:
		var strike_fill: Color = Color(
			COLOR_STRIKE_FILL.r,
			COLOR_STRIKE_FILL.g,
			COLOR_STRIKE_FILL.b,
			COLOR_STRIKE_FILL.a * _strike_alpha
		)
		var strike_core: Color = Color(
			COLOR_STRIKE_CORE.r,
			COLOR_STRIKE_CORE.g,
			COLOR_STRIKE_CORE.b,
			COLOR_STRIKE_CORE.a * _strike_alpha
		)
		for strike_cell: Vector2i in _strike_cells:
			var outer_rect: Rect2 = Rect2(
				strike_cell.x * TILE_SIZE + 1,
				strike_cell.y * TILE_SIZE + 1,
				TILE_SIZE - 2,
				TILE_SIZE - 2
			)
			var inner_rect: Rect2 = Rect2(
				strike_cell.x * TILE_SIZE + 9,
				strike_cell.y * TILE_SIZE + 9,
				TILE_SIZE - 18,
				TILE_SIZE - 18
			)
			draw_rect(outer_rect, strike_fill, true)
			draw_rect(inner_rect, strike_core, true)

	# Подсветка клетки под курсором (если не стена)
	if not _is_game_over and ChessRules.is_inside_board(_hovered_cell) and not _wall_cells.has(_hovered_cell):
		var hover_rect: Rect2 = Rect2(
			_hovered_cell.x * TILE_SIZE + 1,
			_hovered_cell.y * TILE_SIZE + 1,
			TILE_SIZE - 2,
			TILE_SIZE - 2
		)
		draw_rect(hover_rect, COLOR_HOVER_BORDER, false, 2.0)

	# Цветные бонусные монеты
	for coin: CoinData in _coins:
		_draw_coin(coin)

	# Фигура игрока
	_draw_player_piece(_player_visual_pos, _player_piece)

	# Всплывающие очки (+10 / +30!)
	var font: Font = ThemeDB.fallback_font
	for popup: Dictionary in _popups:
		var life_ratio: float = clampf(float(popup["life"]) / float(popup["max_life"]), 0.0, 1.0)
		var base_color: Color = popup["color"] as Color
		var text_color: Color = Color(base_color.r, base_color.g, base_color.b, life_ratio)
		var shadow_color: Color = Color(0.0, 0.0, 0.0, life_ratio * 0.8)
		var pos: Vector2 = popup["pos"] as Vector2
		var label_text: String = String(popup["text"])
		draw_string(font, pos + Vector2(-18.0, 1.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 13, shadow_color)
		draw_string(font, pos + Vector2(-19.0, 0.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 13, text_color)


func _draw_wall(cell: Vector2i) -> void:
	var x: float = float(cell.x * TILE_SIZE)
	var y: float = float(cell.y * TILE_SIZE)
	draw_rect(Rect2(x + 2.0, y + 2.0, TILE_SIZE - 4.0, TILE_SIZE - 4.0), COLOR_WALL_BASE, true)
	draw_rect(Rect2(x + 4.0, y + 4.0, TILE_SIZE - 8.0, TILE_SIZE - 8.0), COLOR_WALL_BODY, true)
	draw_rect(Rect2(x + 6.0, y + 5.0, TILE_SIZE - 12.0, TILE_SIZE - 16.0), COLOR_WALL_TOP, true)
	draw_line(
		Vector2(x + 6.0, y + 5.0),
		Vector2(x + TILE_SIZE - 6.0, y + 5.0),
		COLOR_WALL_EDGE,
		2.0
	)
	# Декоративная линия каменной кладки
	draw_line(
		Vector2(x + 8.0, y + 20.0),
		Vector2(x + TILE_SIZE - 8.0, y + 20.0),
		COLOR_WALL_BASE,
		1.5
	)


func _draw_coin(coin: CoinData) -> void:
	var center: Vector2 = grid_to_local_center(coin.cell)
	var piece_color: Color = ChessRules.get_piece_color(coin.target_piece)

	# Лёгкое сияние, если игрок уже в подходящей форме (+30!)
	if coin.target_piece == _player_piece and not _is_game_over:
		var halo: Color = Color(piece_color.r, piece_color.g, piece_color.b, 0.35)
		draw_rect(Rect2(center.x - 13.0, center.y - 13.0, 26.0, 26.0), halo, true)

	draw_rect(Rect2(center.x - 10.0, center.y - 10.0, 20.0, 20.0), piece_color, true)
	draw_rect(Rect2(center.x - 7.0, center.y - 7.0, 14.0, 14.0), COLOR_COIN_CORE, true)

	# Мини-значок фигуры внутри монеты для мгновенного чтения
	match coin.target_piece:
		ChessRules.PieceType.ROOK:
			# Плюсик (прямые линии Ладьи)
			draw_rect(Rect2(center.x - 5.0, center.y - 1.5, 10.0, 3.0), piece_color, true)
			draw_rect(Rect2(center.x - 1.5, center.y - 5.0, 3.0, 10.0), piece_color, true)
		ChessRules.PieceType.BISHOP:
			# Диагональный крест X (линии Слона)
			draw_line(center + Vector2(-4.0, -4.0), center + Vector2(4.0, 4.0), piece_color, 2.2)
			draw_line(center + Vector2(4.0, -4.0), center + Vector2(-4.0, 4.0), piece_color, 2.2)
		ChessRules.PieceType.KNIGHT:
			# Буква «Г» (прыжок Коня)
			draw_rect(Rect2(center.x - 4.0, center.y - 5.0, 3.0, 10.0), piece_color, true)
			draw_rect(Rect2(center.x - 4.0, center.y - 5.0, 8.0, 3.0), piece_color, true)


func _draw_player_piece(center: Vector2, piece: ChessRules.PieceType) -> void:
	var outline_color: Color = COLOR_PLAYER_DEAD if _is_game_over else ChessRules.get_piece_color(piece)

	# Подставка-основание фигуры
	draw_rect(Rect2(center.x - 13, center.y + 8, 26, 6), outline_color, true)
	draw_rect(Rect2(center.x - 11, center.y + 9, 22, 4), COLOR_PLAYER_BASE, true)

	match piece:
		ChessRules.PieceType.ROOK:
			draw_rect(Rect2(center.x - 10, center.y - 10, 20, 19), outline_color, true)
			draw_rect(Rect2(center.x - 8, center.y - 8, 16, 16), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x - 10, center.y - 14, 5, 6), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x - 2.5, center.y - 14, 5, 6), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x + 5, center.y - 14, 5, 6), COLOR_PLAYER_BASE, true)
		ChessRules.PieceType.BISHOP:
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
			draw_polygon(outer_poly, PackedColorArray([outline_color]))
			draw_polygon(inner_poly, PackedColorArray([COLOR_PLAYER_BASE]))
			draw_line(
				Vector2(center.x - 3, center.y - 4),
				Vector2(center.x + 4, center.y + 2),
				outline_color,
				2.0
			)
		ChessRules.PieceType.KNIGHT:
			var outer_poly: PackedVector2Array = PackedVector2Array([
				Vector2(center.x - 7, center.y + 9),
				Vector2(center.x - 9, center.y - 6),
				Vector2(center.x - 3, center.y - 14),
				Vector2(center.x + 11, center.y - 9),
				Vector2(center.x + 10, center.y - 2),
				Vector2(center.x + 2, center.y - 2),
				Vector2(center.x + 8, center.y + 9),
			])
			draw_polygon(outer_poly, PackedColorArray([outline_color]))
			draw_rect(Rect2(center.x - 5, center.y - 10, 10, 17), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x + 1, center.y - 10, 8, 6), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x + 2, center.y - 8, 2, 2), outline_color, true)
