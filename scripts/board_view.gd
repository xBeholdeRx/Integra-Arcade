class_name BoardView
extends Node2D

## Отвечает за 1:1 пиксель-арт отрисовку доски (32x32 на клетку: 224 -> 256 -> 288 -> 320 px),
## каменных стен, рунных монет, опасных зон, вспышек ударов, искр, баннера и фигур.

signal cell_clicked(cell: Vector2i)

const MAX_ARENA_PIXELS: int = 320
const TILE_SIZE: int = 32

const COLOR_VOID_BG: Color = Color(0.06, 0.05, 0.085, 1.0)
const COLOR_ALTAR_OUTER: Color = Color(0.11, 0.095, 0.15, 1.0)
const COLOR_ALTAR_TRIM: Color = Color(0.36, 0.32, 0.46, 1.0)
const COLOR_ALTAR_INNER: Color = Color(0.07, 0.06, 0.10, 1.0)
const COLOR_MOVE_FILL: Color = Color(0.24, 0.80, 0.66, 0.20)
const COLOR_MOVE_DOT: Color = Color(0.42, 0.94, 0.80, 0.88)
const COLOR_MOVE_DANGER_DOT: Color = Color(1.0, 0.62, 0.35, 0.95)
const COLOR_COIN_TARGET: Color = Color(1.0, 0.86, 0.30, 0.34)
const COLOR_WARNING_BG: Color = Color(0.88, 0.14, 0.20, 0.22)
const COLOR_WARNING_CHARGE: Color = Color(0.96, 0.20, 0.22, 0.52)
const COLOR_WARNING_BORDER: Color = Color(1.0, 0.34, 0.32, 0.95)
const COLOR_STRIKE_FILL: Color = Color(1.0, 0.26, 0.20, 0.82)
const COLOR_STRIKE_CORE: Color = Color(1.0, 0.90, 0.72, 0.90)
const COLOR_HOVER_BORDER: Color = Color(0.96, 0.86, 0.45, 0.78)
const COLOR_BANNER_BG: Color = Color(0.08, 0.065, 0.12, 0.92)
const COLOR_BANNER_ACCENT: Color = Color(0.96, 0.78, 0.28, 1.0)

var _tex_tile_light: Texture2D
var _tex_tile_dark: Texture2D
var _tex_wall: Texture2D
var _tex_pieces: Dictionary = {}
var _tex_coins: Dictionary = {}
var _pixel_font: Font

var _board_size: int = ChessRules.DEFAULT_BOARD_SIZE
var _board_pixel_size: int = ChessRules.DEFAULT_BOARD_SIZE * TILE_SIZE
var _board_offset: Vector2 = Vector2.ZERO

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
var _anim_time: float = 0.0


func _ready() -> void:
	_base_position = position
	_shake_rng.randomize()
	_load_assets()
	_recompute_board_metrics()
	_player_visual_pos = grid_to_local_center(_player_cell)
	queue_redraw()


func _load_assets() -> void:
	_tex_tile_light = load("res://assets/sprites/tile_light.png") as Texture2D
	_tex_tile_dark = load("res://assets/sprites/tile_dark.png") as Texture2D
	_tex_wall = load("res://assets/sprites/wall_pillar.png") as Texture2D

	_tex_pieces[ChessRules.PieceType.ROOK] = load("res://assets/sprites/piece_rook.png") as Texture2D
	_tex_pieces[ChessRules.PieceType.BISHOP] = load("res://assets/sprites/piece_bishop.png") as Texture2D
	_tex_pieces[ChessRules.PieceType.KNIGHT] = load("res://assets/sprites/piece_knight.png") as Texture2D

	_tex_coins[ChessRules.PieceType.ROOK] = load("res://assets/sprites/coin_rook.png") as Texture2D
	_tex_coins[ChessRules.PieceType.BISHOP] = load("res://assets/sprites/coin_bishop.png") as Texture2D
	_tex_coins[ChessRules.PieceType.KNIGHT] = load("res://assets/sprites/coin_knight.png") as Texture2D

	if ResourceLoader.exists("res://assets/fonts/PressStart2P-Regular.ttf"):
		_pixel_font = load("res://assets/fonts/PressStart2P-Regular.ttf") as Font


func _recompute_board_metrics() -> void:
	_board_pixel_size = _board_size * TILE_SIZE
	var pad: float = float(MAX_ARENA_PIXELS - _board_pixel_size) * 0.5
	_board_offset = Vector2(floorf(pad), floorf(pad))


func _process(delta: float) -> void:
	_anim_time += delta
	var needs_redraw: bool = not _coins.is_empty()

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
			popup["pos"] = (popup["pos"] as Vector2) + Vector2(0.0, -28.0 * delta)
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
	_recompute_board_metrics()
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
	_piece_scale = 1.25
	queue_redraw()
	_bounce_tween = create_tween()
	_bounce_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_method(_set_piece_scale, 1.25, 1.0, 0.14)


func spawn_sparks(cell: Vector2i, color: Color, count: int = 12) -> void:
	var origin: Vector2 = grid_to_local_center(cell)
	for _i: int in range(count):
		var angle: float = _shake_rng.randf_range(0.0, TAU)
		var speed: float = _shake_rng.randf_range(35.0, 100.0)
		var life: float = _shake_rng.randf_range(0.24, 0.46)
		var spark_col: Color = color.lightened(_shake_rng.randf_range(0.0, 0.35))
		_sparks.append({
			"pos": origin,
			"vel": Vector2(cos(angle) * speed, sin(angle) * speed - 20.0),
			"color": spark_col,
			"size": 2.0 if _shake_rng.randf() < 0.6 else 3.0,
			"life": life,
			"max_life": life,
		})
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


func grid_to_local_pos(cell: Vector2i) -> Vector2:
	return _board_offset + Vector2(float(cell.x * TILE_SIZE), float(cell.y * TILE_SIZE))


func grid_to_local_center(cell: Vector2i) -> Vector2:
	return grid_to_local_pos(cell) + Vector2(TILE_SIZE * 0.5, TILE_SIZE * 0.5)


func local_to_grid(local_pos: Vector2) -> Vector2i:
	var rel: Vector2 = local_pos - _board_offset
	if rel.x < 0.0 or rel.y < 0.0:
		return Vector2i(-1, -1)
	if rel.x >= float(_board_pixel_size) or rel.y >= float(_board_pixel_size):
		return Vector2i(-1, -1)
	var gx: int = clampi(floori(rel.x / float(TILE_SIZE)), 0, _board_size - 1)
	var gy: int = clampi(floori(rel.y / float(TILE_SIZE)), 0, _board_size - 1)
	return Vector2i(gx, gy)


func _has_matching_coin_at(cell: Vector2i) -> bool:
	for coin: CoinData in _coins:
		if coin.cell == cell and coin.target_piece == _player_piece:
			return true
	return false


func _set_player_visual_pos(pos: Vector2) -> void:
	_player_visual_pos = pos
	queue_redraw()


func _set_piece_scale(val: float) -> void:
	_piece_scale = val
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
	# Тёмный фон подземелья под областью 320x320 (виден, пока доска меньше 10x10)
	draw_rect(Rect2(0.0, 0.0, float(MAX_ARENA_PIXELS), float(MAX_ARENA_PIXELS)), COLOR_VOID_BG, true)
	draw_rect(Rect2(0.0, 0.0, float(MAX_ARENA_PIXELS), float(MAX_ARENA_PIXELS)), COLOR_ALTAR_OUTER, false, 2.0)

	# Каменная оправа вокруг текущей арены (растёт физически 224 -> 256 -> 288 -> 320)
	var bx: float = _board_offset.x
	var by: float = _board_offset.y
	var bs: float = float(_board_pixel_size)
	draw_rect(Rect2(bx - 6.0, by - 6.0, bs + 12.0, bs + 12.0), COLOR_ALTAR_OUTER, true)
	draw_rect(Rect2(bx - 5.0, by - 5.0, bs + 10.0, bs + 10.0), COLOR_ALTAR_TRIM, false, 2.0)
	draw_rect(Rect2(bx - 2.0, by - 2.0, bs + 4.0, bs + 4.0), COLOR_ALTAR_INNER, true)

	# Плитки пола подземелья (точные 32x32)
	for y: int in range(_board_size):
		for x: int in range(_board_size):
			var pos: Vector2 = grid_to_local_pos(Vector2i(x, y))
			var tex: Texture2D = _tex_tile_light if (x + y) % 2 == 0 else _tex_tile_dark
			if tex != null:
				draw_texture(tex, pos)
			else:
				draw_rect(Rect2(pos.x, pos.y, float(TILE_SIZE), float(TILE_SIZE)), Color(0.18, 0.16, 0.24), true)

	# Каменные колонны (точные 32x32)
	for wall_cell: Vector2i in _wall_cells:
		var wpos: Vector2 = grid_to_local_pos(wall_cell)
		if _tex_wall != null:
			draw_texture(_tex_wall, wpos)
		else:
			draw_rect(Rect2(wpos.x + 2.0, wpos.y + 2.0, float(TILE_SIZE - 4), float(TILE_SIZE - 4)), Color(0.4, 0.4, 0.5), true)

	# Красные рунные ловушки с зарядкой от центра к краям
	var border_width: float = 2.0 if _warning_progress < 0.75 else 3.0
	var inner_max: float = float(TILE_SIZE - 4)
	var charge_size: float = roundf(lerpf(4.0, inner_max, _warning_progress))

	for warn_cell: Vector2i in _warning_cells:
		var wpos: Vector2 = grid_to_local_pos(warn_cell)
		var warn_rect: Rect2 = Rect2(wpos.x + 2.0, wpos.y + 2.0, float(TILE_SIZE - 4), float(TILE_SIZE - 4))
		draw_rect(warn_rect, COLOR_WARNING_BG, true)

		var center: Vector2 = grid_to_local_center(warn_cell)
		var charge_rect: Rect2 = Rect2(
			roundf(center.x - charge_size * 0.5),
			roundf(center.y - charge_size * 0.5),
			charge_size,
			charge_size
		)
		draw_rect(charge_rect, COLOR_WARNING_CHARGE, true)
		draw_rect(warn_rect, COLOR_WARNING_BORDER, false, border_width)

	# Подсветка доступных ходов
	if not _is_game_over:
		for move_cell: Vector2i in _valid_moves:
			var mpos: Vector2 = grid_to_local_pos(move_cell)
			var move_rect: Rect2 = Rect2(mpos.x + 2.0, mpos.y + 2.0, float(TILE_SIZE - 4), float(TILE_SIZE - 4))
			var has_matching_coin: bool = _has_matching_coin_at(move_cell)
			var is_warning: bool = _warning_cells.has(move_cell)
			if not is_warning:
				draw_rect(move_rect, COLOR_COIN_TARGET if has_matching_coin else COLOR_MOVE_FILL, true)
			if not has_matching_coin:
				var dot_color: Color = COLOR_MOVE_DANGER_DOT if is_warning else COLOR_MOVE_DOT
				var c: Vector2 = grid_to_local_center(move_cell)
				draw_rect(Rect2(c.x - 3.0, c.y - 3.0, 6.0, 6.0), dot_color, true)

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
			var spos: Vector2 = grid_to_local_pos(strike_cell)
			draw_rect(Rect2(spos.x + 1.0, spos.y + 1.0, float(TILE_SIZE - 2), float(TILE_SIZE - 2)), strike_fill, true)
			draw_rect(Rect2(spos.x + 7.0, spos.y + 7.0, float(TILE_SIZE - 14), float(TILE_SIZE - 14)), strike_core, true)

	# Золотая рамка клетки под курсором
	if not _is_game_over and ChessRules.is_inside_board(_hovered_cell, _board_size) and not _wall_cells.has(_hovered_cell):
		var hpos: Vector2 = grid_to_local_pos(_hovered_cell)
		draw_rect(Rect2(hpos.x + 1.0, hpos.y + 1.0, float(TILE_SIZE - 2), float(TILE_SIZE - 2)), COLOR_HOVER_BORDER, false, 2.0)

	# Рунные монеты (32x32 спрайты с лёгким покачиванием)
	var bob: float = roundf(sin(_anim_time * 4.5) * 1.5)
	for coin: CoinData in _coins:
		var cpos: Vector2 = grid_to_local_pos(coin.cell)
		var piece_color: Color = ChessRules.get_piece_color(coin.target_piece)
		if coin.target_piece == _player_piece and not _is_game_over:
			var halo: Color = Color(piece_color.r, piece_color.g, piece_color.b, 0.28)
			draw_rect(Rect2(cpos.x + 3.0, cpos.y + 3.0, float(TILE_SIZE - 6), float(TILE_SIZE - 6)), halo, true)
		var coin_tex: Texture2D = _tex_coins.get(coin.target_piece) as Texture2D
		if coin_tex != null:
			draw_texture(coin_tex, cpos + Vector2(0.0, bob))

	# Фигура игрока (32x32 спрайт + отскок при превращении)
	var piece_tex: Texture2D = _tex_pieces.get(_player_piece) as Texture2D
	if piece_tex != null:
		var draw_size: float = float(TILE_SIZE) * _piece_scale
		var top_left: Vector2 = Vector2(
			roundf(_player_visual_pos.x - draw_size * 0.5),
			roundf(_player_visual_pos.y - draw_size * 0.5)
		)
		var tint: Color = Color(1.0, 0.35, 0.35, 1.0) if _is_game_over else Color.WHITE
		draw_texture_rect(piece_tex, Rect2(top_left.x, top_left.y, draw_size, draw_size), false, tint)

	# Пиксельные искры-частицы
	for sp: Dictionary in _sparks:
		var sp_ratio: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var sp_col: Color = sp["color"] as Color
		var draw_col: Color = Color(sp_col.r, sp_col.g, sp_col.b, sp_ratio)
		var sp_pos: Vector2 = sp["pos"] as Vector2
		var sp_size: float = float(sp["size"])
		draw_rect(Rect2(roundf(sp_pos.x - sp_size * 0.5), roundf(sp_pos.y - sp_size * 0.5), sp_size, sp_size), draw_col, true)

	# Всплывающие очки
	var font: Font = _pixel_font if _pixel_font != null else ThemeDB.fallback_font
	var popup_font_size: int = 8 if _pixel_font != null else 13
	for popup: Dictionary in _popups:
		var life_ratio: float = clampf(float(popup["life"]) / float(popup["max_life"]), 0.0, 1.0)
		var base_color: Color = popup["color"] as Color
		var text_color: Color = Color(base_color.r, base_color.g, base_color.b, life_ratio)
		var shadow_color: Color = Color(0.0, 0.0, 0.0, life_ratio * 0.85)
		var pos: Vector2 = popup["pos"] as Vector2
		var label_text: String = String(popup["text"])
		draw_string(font, pos + Vector2(-35.0, 1.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, 72.0, popup_font_size, shadow_color)
		draw_string(font, pos + Vector2(-36.0, 0.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, 72.0, popup_font_size, text_color)

	# Баннер расширения арены
	if _banner_time > 0.0:
		var alpha: float = clampf(_banner_time / 0.45, 0.0, 1.0)
		var bg_col: Color = Color(COLOR_BANNER_BG.r, COLOR_BANNER_BG.g, COLOR_BANNER_BG.b, COLOR_BANNER_BG.a * alpha)
		var accent_col: Color = Color(COLOR_BANNER_ACCENT.r, COLOR_BANNER_ACCENT.g, COLOR_BANNER_ACCENT.b, alpha)
		var sub_col: Color = Color(0.92, 0.90, 0.98, alpha)
		var banner_rect: Rect2 = Rect2(14.0, float(MAX_ARENA_PIXELS) * 0.5 - 32.0, float(MAX_ARENA_PIXELS) - 28.0, 64.0)
		draw_rect(banner_rect, bg_col, true)
		draw_rect(banner_rect, accent_col, false, 2.0)
		draw_string(
			font,
			Vector2(banner_rect.position.x, banner_rect.position.y + 28.0),
			_banner_title,
			HORIZONTAL_ALIGNMENT_CENTER,
			banner_rect.size.x,
			12 if _pixel_font != null else 18,
			accent_col
		)
		draw_string(
			font,
			Vector2(banner_rect.position.x, banner_rect.position.y + 49.0),
			_banner_subtitle,
			HORIZONTAL_ALIGNMENT_CENTER,
			banner_rect.size.x,
			8 if _pixel_font != null else 12,
			sub_col
		)
