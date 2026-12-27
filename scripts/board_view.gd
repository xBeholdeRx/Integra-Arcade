class_name BoardView
extends Node2D

## Отвечает за отрисовку динамической доски (7x7 .. 10x10), каменных стен,
## цветных монет, опасных зон с таймером, вспышек ударов, всплывающих очков,
## баннера расширения арены и фигуры игрока.

signal cell_clicked(cell: Vector2i)

const BOARD_AREA_SIZE: float = 308.0
const BASE_TILE_SIZE: float = 44.0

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
const COLOR_BANNER_BG: Color = Color(0.07, 0.09, 0.14, 0.88)
const COLOR_BANNER_ACCENT: Color = Color(1.0, 0.84, 0.28, 1.0)

var _board_size: int = ChessRules.DEFAULT_BOARD_SIZE
var _tile_size: float = BOARD_AREA_SIZE / float(ChessRules.DEFAULT_BOARD_SIZE)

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
var _piece_scale: float = 1.0
var _bounce_tween: Tween
var _strike_alpha: float = 0.0
var _strike_tween: Tween
var _popups: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []

var _base_position: Vector2 = Vector2.ZERO
var _shake_time: float = 0.0
var _shake_duration: float = 0.0
var _shake_intensity: float = 0.0
var _shake_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _banner_title: String = ""
var _banner_subtitle: String = ""
var _banner_time: float = 0.0
var _banner_duration: float = 1.5


func _ready() -> void:
	_base_position = position
	_shake_rng.randomize()
	_player_visual_pos = grid_to_local_center(_player_cell)
	queue_redraw()


func _process(delta: float) -> void:
	var needs_redraw: bool = false

	if _shake_time > 0.0:
		_shake_time = maxf(_shake_time - delta, 0.0)
		if _shake_time <= 0.0:
			position = _base_position
		else:
			var ratio: float = _shake_time / maxf(_shake_duration, 0.001)
			var mag: float = _shake_intensity * ratio
			position = _base_position + Vector2(
				roundf(_shake_rng.randf_range(-mag, mag)),
				roundf(_shake_rng.randf_range(-mag, mag))
			)

	if not _sparks.is_empty():
		var si: int = _sparks.size() - 1
		while si >= 0:
			var sp: Dictionary = _sparks[si]
			sp["life"] = float(sp["life"]) - delta
			var vel: Vector2 = sp["vel"] as Vector2
			vel.y += 140.0 * delta
			sp["vel"] = vel
			sp["pos"] = (sp["pos"] as Vector2) + vel * delta
			if float(sp["life"]) <= 0.0:
				_sparks.remove_at(si)
			si -= 1
		needs_redraw = true

	if not _popups.is_empty():
		var i: int = _popups.size() - 1
		while i >= 0:
			var popup: Dictionary = _popups[i]
			popup["life"] = float(popup["life"]) - delta
			popup["pos"] = (popup["pos"] as Vector2) + Vector2(0.0, -30.0 * delta)
			if float(popup["life"]) <= 0.0:
				_popups.remove_at(i)
			i -= 1
		needs_redraw = true

	if _banner_time > 0.0:
		_banner_time = maxf(_banner_time - delta, 0.0)
		needs_redraw = true

	if needs_redraw:
		queue_redraw()


func set_board_state(
	board_size: int,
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
	var resized: bool = board_size != _board_size
	var moved: bool = player_cell != _player_cell

	_board_size = board_size
	_tile_size = BOARD_AREA_SIZE / float(_board_size)
	_player_cell = player_cell
	_player_piece = player_piece
	_valid_moves = valid_moves.duplicate()
	_wall_cells = wall_cells.duplicate()
	_coins = coins.duplicate()
	_warning_cells = warning_cells.duplicate()
	_warning_progress = clampf(warning_progress, 0.0, 1.0)
	_is_game_over = is_game_over

	var target_pos: Vector2 = grid_to_local_center(_player_cell)
	if resized or not animate_move:
		if _move_tween != null and _move_tween.is_running():
			_move_tween.kill()
		_player_visual_pos = target_pos
	elif moved:
		if _move_tween != null and _move_tween.is_running():
			_move_tween.kill()
		_move_tween = create_tween()
		_move_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_move_tween.tween_method(_set_player_visual_pos, _player_visual_pos, target_pos, 0.10)
	elif _move_tween == null or not _move_tween.is_running():
		_player_visual_pos = target_pos

	queue_redraw()


func set_warning_progress(progress: float) -> void:
	_warning_progress = clampf(progress, 0.0, 1.0)
	queue_redraw()


func show_arena_banner(title: String, subtitle: String) -> void:
	_banner_title = title
	_banner_subtitle = subtitle
	_banner_duration = 1.5
	_banner_time = _banner_duration
	queue_redraw()


func clear_banner() -> void:
	_banner_time = 0.0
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
	_sparks.clear()
	_shake_time = 0.0
	position = _base_position
	queue_redraw()


func trigger_shake(intensity: float, duration: float) -> void:
	_shake_intensity = intensity
	_shake_duration = duration
	_shake_time = duration


func trigger_transform_bounce() -> void:
	if _bounce_tween != null and _bounce_tween.is_running():
		_bounce_tween.kill()
	_piece_scale = 1.28
	queue_redraw()
	_bounce_tween = create_tween()
	_bounce_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_method(_set_piece_scale, 1.28, 1.0, 0.14)


func spawn_sparks(cell: Vector2i, color: Color, count: int = 12) -> void:
	var origin: Vector2 = grid_to_local_center(cell)
	for _i: int in range(count):
		var angle: float = _shake_rng.randf_range(0.0, TAU)
		var speed: float = _shake_rng.randf_range(35.0, 105.0)
		var life: float = _shake_rng.randf_range(0.24, 0.48)
		var spark_col: Color = color.lightened(_shake_rng.randf_range(0.0, 0.35))
		_sparks.append({
			"pos": origin,
			"vel": Vector2(cos(angle) * speed, sin(angle) * speed - 22.0),
			"color": spark_col,
			"size": _shake_rng.randf_range(2.0, 4.0),
			"life": life,
			"max_life": life,
		})
	queue_redraw()


func _set_piece_scale(val: float) -> void:
	_piece_scale = val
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
		(float(cell.x) + 0.5) * _tile_size,
		(float(cell.y) + 0.5) * _tile_size
	)


func local_to_grid(local_pos: Vector2) -> Vector2i:
	if local_pos.x < 0.0 or local_pos.y < 0.0:
		return Vector2i(-1, -1)
	if local_pos.x >= BOARD_AREA_SIZE or local_pos.y >= BOARD_AREA_SIZE:
		return Vector2i(-1, -1)
	var gx: int = clampi(floori(local_pos.x / _tile_size), 0, _board_size - 1)
	var gy: int = clampi(floori(local_pos.y / _tile_size), 0, _board_size - 1)
	return Vector2i(gx, gy)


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
			if ChessRules.is_inside_board(clicked, _board_size):
				cell_clicked.emit(clicked)


func _draw() -> void:
	var scale_factor: float = _tile_size / BASE_TILE_SIZE

	# Рамка вокруг доски
	draw_rect(Rect2(-4.0, -4.0, BOARD_AREA_SIZE + 8.0, BOARD_AREA_SIZE + 8.0), COLOR_BORDER, true)

	# Клетки шахматной доски
	for y: int in range(_board_size):
		for x: int in range(_board_size):
			var tile_rect: Rect2 = Rect2(
				float(x) * _tile_size,
				float(y) * _tile_size,
				_tile_size,
				_tile_size
			)
			var tile_color: Color = COLOR_TILE_LIGHT if (x + y) % 2 == 0 else COLOR_TILE_DARK
			draw_rect(tile_rect, tile_color, true)

	# Каменные блоки (стены)
	for wall_cell: Vector2i in _wall_cells:
		_draw_wall(wall_cell, scale_factor)

	# Опасные клетки с визуальной «зарядкой» из центра к краям
	var border_width: float = 2.0 if _warning_progress < 0.75 else 3.0
	var pad: float = 2.0 * scale_factor
	var inner_max: float = _tile_size - pad * 2.0
	var charge_size: float = lerpf(5.0 * scale_factor, inner_max, _warning_progress)

	for warn_cell: Vector2i in _warning_cells:
		var warn_rect: Rect2 = Rect2(
			float(warn_cell.x) * _tile_size + pad,
			float(warn_cell.y) * _tile_size + pad,
			_tile_size - pad * 2.0,
			_tile_size - pad * 2.0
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
				float(move_cell.x) * _tile_size + pad,
				float(move_cell.y) * _tile_size + pad,
				_tile_size - pad * 2.0,
				_tile_size - pad * 2.0
			)
			var has_matching_coin: bool = _has_matching_coin_at(move_cell)
			var is_warning: bool = _warning_cells.has(move_cell)
			if not is_warning:
				draw_rect(move_rect, COLOR_COIN_TARGET if has_matching_coin else COLOR_MOVE_FILL, true)
			if not has_matching_coin:
				var dot_color: Color = COLOR_MOVE_DANGER_DOT if is_warning else COLOR_MOVE_DOT
				draw_circle(grid_to_local_center(move_cell), maxf(3.0, 4.0 * scale_factor), dot_color)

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
		var core_pad: float = 9.0 * scale_factor
		for strike_cell: Vector2i in _strike_cells:
			var outer_rect: Rect2 = Rect2(
				float(strike_cell.x) * _tile_size + 1.0,
				float(strike_cell.y) * _tile_size + 1.0,
				_tile_size - 2.0,
				_tile_size - 2.0
			)
			var inner_rect: Rect2 = Rect2(
				float(strike_cell.x) * _tile_size + core_pad,
				float(strike_cell.y) * _tile_size + core_pad,
				_tile_size - core_pad * 2.0,
				_tile_size - core_pad * 2.0
			)
			draw_rect(outer_rect, strike_fill, true)
			draw_rect(inner_rect, strike_core, true)

	# Подсветка клетки под курсором
	if not _is_game_over and ChessRules.is_inside_board(_hovered_cell, _board_size) and not _wall_cells.has(_hovered_cell):
		var hover_rect: Rect2 = Rect2(
			float(_hovered_cell.x) * _tile_size + 1.0,
			float(_hovered_cell.y) * _tile_size + 1.0,
			_tile_size - 2.0,
			_tile_size - 2.0
		)
		draw_rect(hover_rect, COLOR_HOVER_BORDER, false, 2.0)

	# Цветные монеты
	for coin: CoinData in _coins:
		_draw_coin(coin, scale_factor)

	# Фигура игрока
	_draw_player_piece(_player_visual_pos, _player_piece, scale_factor * _piece_scale)

	# Пиксельные искры-частицы
	for sp: Dictionary in _sparks:
		var sp_ratio: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var sp_col: Color = sp["color"] as Color
		var draw_col: Color = Color(sp_col.r, sp_col.g, sp_col.b, sp_ratio)
		var sp_pos: Vector2 = sp["pos"] as Vector2
		var sp_size: float = float(sp["size"])
		draw_rect(Rect2(sp_pos.x - sp_size * 0.5, sp_pos.y - sp_size * 0.5, sp_size, sp_size), draw_col, true)

	# Всплывающие очки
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

	# Баннер расширения арены (8x8 / 9x9 / 10x10)
	if _banner_time > 0.0:
		var alpha: float = clampf(_banner_time / 0.45, 0.0, 1.0)
		var bg_col: Color = Color(COLOR_BANNER_BG.r, COLOR_BANNER_BG.g, COLOR_BANNER_BG.b, COLOR_BANNER_BG.a * alpha)
		var accent_col: Color = Color(COLOR_BANNER_ACCENT.r, COLOR_BANNER_ACCENT.g, COLOR_BANNER_ACCENT.b, alpha)
		var sub_col: Color = Color(0.92, 0.95, 1.0, alpha)
		var banner_rect: Rect2 = Rect2(18.0, BOARD_AREA_SIZE * 0.5 - 32.0, BOARD_AREA_SIZE - 36.0, 64.0)
		draw_rect(banner_rect, bg_col, true)
		draw_rect(banner_rect, accent_col, false, 2.0)
		draw_string(
			font,
			Vector2(banner_rect.position.x, banner_rect.position.y + 27.0),
			_banner_title,
			HORIZONTAL_ALIGNMENT_CENTER,
			banner_rect.size.x,
			18,
			accent_col
		)
		draw_string(
			font,
			Vector2(banner_rect.position.x, banner_rect.position.y + 49.0),
			_banner_subtitle,
			HORIZONTAL_ALIGNMENT_CENTER,
			banner_rect.size.x,
			12,
			sub_col
		)


func _draw_wall(cell: Vector2i, s: float) -> void:
	var x: float = float(cell.x) * _tile_size
	var y: float = float(cell.y) * _tile_size
	draw_rect(Rect2(x + 2.0 * s, y + 2.0 * s, _tile_size - 4.0 * s, _tile_size - 4.0 * s), COLOR_WALL_BASE, true)
	draw_rect(Rect2(x + 4.0 * s, y + 4.0 * s, _tile_size - 8.0 * s, _tile_size - 8.0 * s), COLOR_WALL_BODY, true)
	draw_rect(Rect2(x + 6.0 * s, y + 5.0 * s, _tile_size - 12.0 * s, _tile_size - 16.0 * s), COLOR_WALL_TOP, true)
	draw_line(
		Vector2(x + 6.0 * s, y + 5.0 * s),
		Vector2(x + _tile_size - 6.0 * s, y + 5.0 * s),
		COLOR_WALL_EDGE,
		maxf(1.5, 2.0 * s)
	)
	draw_line(
		Vector2(x + 8.0 * s, y + 20.0 * s),
		Vector2(x + _tile_size - 8.0 * s, y + 20.0 * s),
		COLOR_WALL_BASE,
		maxf(1.0, 1.5 * s)
	)


func _draw_coin(coin: CoinData, s: float) -> void:
	var center: Vector2 = grid_to_local_center(coin.cell)
	var piece_color: Color = ChessRules.get_piece_color(coin.target_piece)

	if coin.target_piece == _player_piece and not _is_game_over:
		var halo: Color = Color(piece_color.r, piece_color.g, piece_color.b, 0.35)
		draw_rect(Rect2(center.x - 13.0 * s, center.y - 13.0 * s, 26.0 * s, 26.0 * s), halo, true)

	draw_rect(Rect2(center.x - 10.0 * s, center.y - 10.0 * s, 20.0 * s, 20.0 * s), piece_color, true)
	draw_rect(Rect2(center.x - 7.0 * s, center.y - 7.0 * s, 14.0 * s, 14.0 * s), COLOR_COIN_CORE, true)

	match coin.target_piece:
		ChessRules.PieceType.ROOK:
			draw_rect(Rect2(center.x - 5.0 * s, center.y - 1.5 * s, 10.0 * s, 3.0 * s), piece_color, true)
			draw_rect(Rect2(center.x - 1.5 * s, center.y - 5.0 * s, 3.0 * s, 10.0 * s), piece_color, true)
		ChessRules.PieceType.BISHOP:
			draw_line(center + Vector2(-4.0 * s, -4.0 * s), center + Vector2(4.0 * s, 4.0 * s), piece_color, maxf(1.5, 2.2 * s))
			draw_line(center + Vector2(4.0 * s, -4.0 * s), center + Vector2(-4.0 * s, 4.0 * s), piece_color, maxf(1.5, 2.2 * s))
		ChessRules.PieceType.KNIGHT:
			draw_rect(Rect2(center.x - 4.0 * s, center.y - 5.0 * s, 3.0 * s, 10.0 * s), piece_color, true)
			draw_rect(Rect2(center.x - 4.0 * s, center.y - 5.0 * s, 8.0 * s, 3.0 * s), piece_color, true)


func _draw_player_piece(center: Vector2, piece: ChessRules.PieceType, s: float) -> void:
	var outline_color: Color = COLOR_PLAYER_DEAD if _is_game_over else ChessRules.get_piece_color(piece)

	draw_rect(Rect2(center.x - 13.0 * s, center.y + 8.0 * s, 26.0 * s, 6.0 * s), outline_color, true)
	draw_rect(Rect2(center.x - 11.0 * s, center.y + 9.0 * s, 22.0 * s, 4.0 * s), COLOR_PLAYER_BASE, true)

	match piece:
		ChessRules.PieceType.ROOK:
			draw_rect(Rect2(center.x - 10.0 * s, center.y - 10.0 * s, 20.0 * s, 19.0 * s), outline_color, true)
			draw_rect(Rect2(center.x - 8.0 * s, center.y - 8.0 * s, 16.0 * s, 16.0 * s), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x - 10.0 * s, center.y - 14.0 * s, 5.0 * s, 6.0 * s), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x - 2.5 * s, center.y - 14.0 * s, 5.0 * s, 6.0 * s), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x + 5.0 * s, center.y - 14.0 * s, 5.0 * s, 6.0 * s), COLOR_PLAYER_BASE, true)
		ChessRules.PieceType.BISHOP:
			var outer_poly: PackedVector2Array = PackedVector2Array([
				Vector2(center.x, center.y - 15.0 * s),
				Vector2(center.x + 11.0 * s, center.y - 1.0 * s),
				Vector2(center.x + 8.0 * s, center.y + 9.0 * s),
				Vector2(center.x - 8.0 * s, center.y + 9.0 * s),
				Vector2(center.x - 11.0 * s, center.y - 1.0 * s),
			])
			var inner_poly: PackedVector2Array = PackedVector2Array([
				Vector2(center.x, center.y - 12.0 * s),
				Vector2(center.x + 8.0 * s, center.y - 1.0 * s),
				Vector2(center.x + 6.0 * s, center.y + 7.0 * s),
				Vector2(center.x - 6.0 * s, center.y + 7.0 * s),
				Vector2(center.x - 8.0 * s, center.y - 1.0 * s),
			])
			draw_polygon(outer_poly, PackedColorArray([outline_color]))
			draw_polygon(inner_poly, PackedColorArray([COLOR_PLAYER_BASE]))
			draw_line(
				Vector2(center.x - 3.0 * s, center.y - 4.0 * s),
				Vector2(center.x + 4.0 * s, center.y + 2.0 * s),
				outline_color,
				maxf(1.5, 2.0 * s)
			)
		ChessRules.PieceType.KNIGHT:
			var outer_poly: PackedVector2Array = PackedVector2Array([
				Vector2(center.x - 7.0 * s, center.y + 9.0 * s),
				Vector2(center.x - 9.0 * s, center.y - 6.0 * s),
				Vector2(center.x - 3.0 * s, center.y - 14.0 * s),
				Vector2(center.x + 11.0 * s, center.y - 9.0 * s),
				Vector2(center.x + 10.0 * s, center.y - 2.0 * s),
				Vector2(center.x + 2.0 * s, center.y - 2.0 * s),
				Vector2(center.x + 8.0 * s, center.y + 9.0 * s),
			])
			draw_polygon(outer_poly, PackedColorArray([outline_color]))
			draw_rect(Rect2(center.x - 5.0 * s, center.y - 10.0 * s, 10.0 * s, 17.0 * s), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x + 1.0 * s, center.y - 10.0 * s, 8.0 * s, 6.0 * s), COLOR_PLAYER_BASE, true)
			draw_rect(Rect2(center.x + 2.0 * s, center.y - 8.0 * s, 2.0 * s, 2.0 * s), outline_color, true)
