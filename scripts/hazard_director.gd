class_name HazardDirector
extends RefCounted

## Генерирует телеграфируемые атаки на динамической доске (7x7 .. 10x10) с учётом стен.
## Постепенно усложняет набор паттернов и ускоряет таймер удара:
## 2.2с на старте, -0.1с за каждые 100 очков, минимум 1.5с (на 700+ очках).
## Всегда гарантирует честный безопасный выход для игрока.

const BASE_WARNING_DURATION: float = 2.2
const MIN_WARNING_DURATION: float = 1.5
const SPEEDUP_STEP_SCORE: int = 100
const SPEEDUP_STEP_SECONDS: float = 0.1

enum PatternType {
	ROW,           # 0+: горизонтальная линия
	COLUMN,        # 0+: вертикальная линия
	DIAGONAL,      # 0+: одна диагональ
	CROSS,         # 80+: «Крест Ладьи» (строка + столбец)
	BOMB_3X3,      # 80+: взрыв 3x3
	X_SLASH,       # 200+: «Крест Слона» (обе диагонали)
	KNIGHT_RING,   # 200+: все 8 клеток хода Коня вокруг цели
	DOUBLE_RAILS,  # 200+: две параллельные линии (коридор)
	BORDER_FRAME,  # 450+: сжатие по внешнему периметру доски
	CHECKER_BURST, # 450+: шахматная вспышка 5x5 одного цвета
}

const TIER_1_PATTERNS: Array[PatternType] = [
	PatternType.ROW,
	PatternType.COLUMN,
	PatternType.DIAGONAL,
]

const TIER_2_PATTERNS: Array[PatternType] = [
	PatternType.ROW,
	PatternType.COLUMN,
	PatternType.DIAGONAL,
	PatternType.CROSS,
	PatternType.BOMB_3X3,
]

const TIER_3_PATTERNS: Array[PatternType] = [
	PatternType.ROW,
	PatternType.COLUMN,
	PatternType.DIAGONAL,
	PatternType.CROSS,
	PatternType.BOMB_3X3,
	PatternType.X_SLASH,
	PatternType.KNIGHT_RING,
	PatternType.DOUBLE_RAILS,
]

const TIER_4_PATTERNS: Array[PatternType] = [
	PatternType.ROW,
	PatternType.COLUMN,
	PatternType.DIAGONAL,
	PatternType.CROSS,
	PatternType.BOMB_3X3,
	PatternType.X_SLASH,
	PatternType.KNIGHT_RING,
	PatternType.DOUBLE_RAILS,
	PatternType.BORDER_FRAME,
	PatternType.CHECKER_BURST,
]


static func get_warning_duration(score: int) -> float:
	var steps: int = floori(float(maxi(score, 0)) / float(SPEEDUP_STEP_SCORE))
	return maxf(MIN_WARNING_DURATION, BASE_WARNING_DURATION - float(steps) * SPEEDUP_STEP_SECONDS)


static func generate_warnings(
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	current_piece: ChessRules.PieceType,
	wall_cells: Array[Vector2i],
	coins: Array[CoinData],
	moves_budget: int,
	score: int,
	board_size: int = ChessRules.DEFAULT_BOARD_SIZE
) -> Array[Vector2i]:
	var pattern_count: int = _get_pattern_count(score)
	var pool: Array[PatternType] = _get_unlocked_patterns(score)
	var reachable_cells: Array[Vector2i] = _get_all_reachable_cells(player_cell, wall_cells, board_size)
	var max_coverage: int = floori(float(board_size * board_size - wall_cells.size()) * 0.65)
	var coin_maps: Array[Dictionary] = _build_coin_maps(coins, wall_cells, board_size, moves_budget)

	var fallback_escape_candidate: Array[Vector2i] = []

	for _attempt: int in range(20):
		var candidate: Array[Vector2i] = []
		for i: int in range(pattern_count):
			var target_player: bool = (i == 0 and rng.randf() < 0.8)
			var pattern_cells: Array[Vector2i] = _pick_pattern_cells(
				rng,
				pool,
				player_cell,
				current_piece,
				target_player,
				board_size
			)
			for cell: Vector2i in pattern_cells:
				if not wall_cells.has(cell) and not candidate.has(cell):
					candidate.append(cell)

		if candidate.size() > max_coverage or not _has_safe_escape(reachable_cells, candidate):
			continue

		if _has_safe_route_to_coin(player_cell, reachable_cells, candidate, coins, coin_maps, wall_cells, board_size, moves_budget):
			return candidate

		if fallback_escape_candidate.is_empty():
			fallback_escape_candidate = candidate

	if not fallback_escape_candidate.is_empty():
		return fallback_escape_candidate

	# Запасной честный вариант
	var fallback: Array[Vector2i] = []
	for cell: Vector2i in _make_row(player_cell.y, board_size):
		if not wall_cells.has(cell):
			fallback.append(cell)
	if _has_safe_escape(reachable_cells, fallback):
		return fallback

	return []


static func _build_coin_maps(
	coins: Array[CoinData],
	wall_cells: Array[Vector2i],
	board_size: int,
	moves_budget: int
) -> Array[Dictionary]:
	var maps: Array[Dictionary] = []
	var rem_limit: int = maxi(moves_budget - 1, 1)
	for coin: CoinData in coins:
		maps.append(
			ChessRules.build_coin_reach_map(coin.cell, coin.target_piece, wall_cells, board_size, rem_limit)
		)
	return maps


static func _has_safe_route_to_coin(
	player_cell: Vector2i,
	reachable_cells: Array[Vector2i],
	warning_cells: Array[Vector2i],
	coins: Array[CoinData],
	coin_maps: Array[Dictionary],
	wall_cells: Array[Vector2i],
	board_size: int,
	moves_budget: int
) -> bool:
	if coins.is_empty():
		return true

	for safe_cell: Vector2i in reachable_cells:
		if warning_cells.has(safe_cell):
			continue

		for i: int in range(coins.size()):
			var coin: CoinData = coins[i]
			# Вариант 1: этим же безопасным ходом сразу забираем монету её фигурой (1 ход)
			if safe_cell == coin.cell:
				var direct_moves: Array[Vector2i] = ChessRules.get_valid_moves(
					player_cell,
					coin.target_piece,
					wall_cells,
					board_size
				)
				if direct_moves.has(coin.cell):
					return true

			# Вариант 2: после безопасного хода остаётся путь до монеты в пределах бюджета (<= 4 ходов)
			var reach_map: Dictionary = coin_maps[i]
			if reach_map.has(safe_cell) and 1 + int(reach_map[safe_cell]) <= moves_budget:
				return true

	return false


static func _get_pattern_count(score: int) -> int:
	if score >= 1500:
		return 4
	if score >= 600:
		return 3
	if score >= 120:
		return 2
	return 1


static func _get_unlocked_patterns(score: int) -> Array[PatternType]:
	if score >= 450:
		return TIER_4_PATTERNS
	if score >= 200:
		return TIER_3_PATTERNS
	if score >= 80:
		return TIER_2_PATTERNS
	return TIER_1_PATTERNS


static func _get_all_reachable_cells(
	player_cell: Vector2i,
	wall_cells: Array[Vector2i],
	board_size: int
) -> Array[Vector2i]:
	var combined: Array[Vector2i] = []
	for piece: ChessRules.PieceType in ChessRules.ALL_PIECES:
		for move_cell: Vector2i in ChessRules.get_valid_moves(player_cell, piece, wall_cells, board_size):
			if not combined.has(move_cell):
				combined.append(move_cell)
	return combined


static func _has_safe_escape(
	reachable_cells: Array[Vector2i],
	warning_cells: Array[Vector2i]
) -> bool:
	for cell: Vector2i in reachable_cells:
		if not warning_cells.has(cell):
			return true
	return false


static func _pick_pattern_cells(
	rng: RandomNumberGenerator,
	pool: Array[PatternType],
	player_cell: Vector2i,
	current_piece: ChessRules.PieceType,
	target_player: bool,
	board_size: int
) -> Array[Vector2i]:
	var pattern: PatternType
	# Умный контр-пик, если нужная атака уже открыта на текущем уровне очков
	if target_player and current_piece == ChessRules.PieceType.ROOK and pool.has(PatternType.CROSS) and rng.randf() < 0.38:
		pattern = PatternType.CROSS
	elif target_player and current_piece == ChessRules.PieceType.BISHOP and pool.has(PatternType.X_SLASH) and rng.randf() < 0.35:
		pattern = PatternType.X_SLASH
	else:
		pattern = pool[rng.randi_range(0, pool.size() - 1)]

	var anchor: Vector2i = player_cell if target_player else Vector2i(
		rng.randi_range(0, board_size - 1),
		rng.randi_range(0, board_size - 1)
	)

	match pattern:
		PatternType.ROW:
			return _make_row(anchor.y, board_size)
		PatternType.COLUMN:
			return _make_column(anchor.x, board_size)
		PatternType.DIAGONAL:
			return _make_diagonal(anchor, rng.randf() < 0.5, board_size)
		PatternType.CROSS:
			return _make_cross(anchor, board_size)
		PatternType.BOMB_3X3:
			return _make_bomb_3x3(anchor, board_size)
		PatternType.X_SLASH:
			return _make_x_slash(anchor, board_size)
		PatternType.KNIGHT_RING:
			return _make_knight_ring(anchor, board_size)
		PatternType.DOUBLE_RAILS:
			return _make_double_rails(anchor, rng.randf() < 0.5, board_size)
		PatternType.BORDER_FRAME:
			return _make_border_frame(board_size)
		PatternType.CHECKER_BURST:
			return _make_checker_burst(anchor, board_size)

	return _make_row(anchor.y, board_size)


static func _make_row(row_y: int, board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x: int in range(board_size):
		cells.append(Vector2i(x, row_y))
	return cells


static func _make_column(col_x: int, board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(board_size):
		cells.append(Vector2i(col_x, y))
	return cells


static func _make_cross(anchor: Vector2i, board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = _make_row(anchor.y, board_size)
	for cell: Vector2i in _make_column(anchor.x, board_size):
		if not cells.has(cell):
			cells.append(cell)
	return cells


static func _make_diagonal(anchor: Vector2i, main_diag: bool, board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var step: Vector2i = Vector2i(1, 1) if main_diag else Vector2i(1, -1)

	for offset: int in range(-board_size, board_size + 1):
		var cell: Vector2i = anchor + step * offset
		if ChessRules.is_inside_board(cell, board_size):
			cells.append(cell)
	return cells


static func _make_x_slash(anchor: Vector2i, board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = _make_diagonal(anchor, true, board_size)
	for cell: Vector2i in _make_diagonal(anchor, false, board_size):
		if not cells.has(cell):
			cells.append(cell)
	return cells


static func _make_bomb_3x3(center: Vector2i, board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var cell: Vector2i = center + Vector2i(dx, dy)
			if ChessRules.is_inside_board(cell, board_size):
				cells.append(cell)
	return cells


static func _make_knight_ring(center: Vector2i, board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for offset: Vector2i in ChessRules.KNIGHT_OFFSETS:
		var cell: Vector2i = center + offset
		if ChessRules.is_inside_board(cell, board_size):
			cells.append(cell)
	return cells


static func _make_double_rails(anchor: Vector2i, horizontal: bool, board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if horizontal:
		var second_y: int = anchor.y + 2 if anchor.y + 2 < board_size else anchor.y - 2
		cells.append_array(_make_row(anchor.y, board_size))
		if second_y >= 0 and second_y < board_size:
			cells.append_array(_make_row(second_y, board_size))
	else:
		var second_x: int = anchor.x + 2 if anchor.x + 2 < board_size else anchor.x - 2
		cells.append_array(_make_column(anchor.x, board_size))
		if second_x >= 0 and second_x < board_size:
			cells.append_array(_make_column(second_x, board_size))
	return cells


static func _make_border_frame(board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(board_size):
		for x: int in range(board_size):
			if x == 0 or y == 0 or x == board_size - 1 or y == board_size - 1:
				cells.append(Vector2i(x, y))
	return cells


static func _make_checker_burst(center: Vector2i, board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var target_parity: int = (center.x + center.y) % 2
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var cell: Vector2i = center + Vector2i(dx, dy)
			if ChessRules.is_inside_board(cell, board_size) and (cell.x + cell.y) % 2 == target_parity:
				cells.append(cell)
	return cells
