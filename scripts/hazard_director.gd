class_name HazardDirector
extends RefCounted

## Генерирует телеграфируемые атаки на динамической доске (7x7 .. 10x10) с учётом стен.
## - Обычные атаки: 10 паттернов, ускорение с 2.2с до 1.5с (-0.1с каждые 100 очков).
## - Волновые атаки (с 250+ очков): проходят постепенно, клетка за клеткой.

const BASE_WARNING_DURATION: float = 2.2
const MIN_WARNING_DURATION: float = 1.5
const SPEEDUP_STEP_SCORE: int = 100
const SPEEDUP_STEP_SECONDS: float = 0.1
const WAVE_UNLOCK_SCORE: int = 250

enum PatternType {
	ROW,
	COLUMN,
	DIAGONAL,
	CROSS,
	BOMB_3X3,
	X_SLASH,
	KNIGHT_RING,
	DOUBLE_RAILS,
	BORDER_FRAME,
	CHECKER_BURST,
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


static func get_warning_duration(score: int, is_blitz: bool = false) -> float:
	if is_blitz:
		return MIN_WARNING_DURATION
	var steps: int = floori(float(maxi(score, 0)) / float(SPEEDUP_STEP_SCORE))
	return maxf(MIN_WARNING_DURATION, BASE_WARNING_DURATION - float(steps) * SPEEDUP_STEP_SECONDS)


static func should_spawn_wave_attack(rng: RandomNumberGenerator, score: int, is_blitz: bool = false) -> bool:
	if is_blitz:
		return rng.randf() < 0.50
	if score < WAVE_UNLOCK_SCORE:
		return false
	var chance: float = 0.42 if score < 750 else 0.50
	return rng.randf() < chance


static func generate_warnings(
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	current_piece: ChessRules.PieceType,
	wall_cells: Array[Vector2i],
	coins: Array[CoinData],
	moves_budget: int,
	score: int,
	board_size: int = ChessRules.DEFAULT_BOARD_SIZE,
	is_blitz: bool = false
) -> Array[Vector2i]:
	var pattern_count: int = _get_pattern_count(score, is_blitz)
	var pool: Array[PatternType] = TIER_4_PATTERNS if is_blitz else _get_unlocked_patterns(score)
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

	var fallback: Array[Vector2i] = []
	for cell: Vector2i in _make_row(player_cell.y, board_size):
		if not wall_cells.has(cell):
			fallback.append(cell)
	if _has_safe_escape(reachable_cells, fallback):
		return fallback

	return []


## Генерирует волновую атаку (клетка за клеткой), доступную с 250+ очков (в Блице — с 0 на макс. скорости).
static func generate_wave_attack(
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	wall_cells: Array[Vector2i],
	score: int,
	board_size: int = ChessRules.DEFAULT_BOARD_SIZE,
	is_blitz: bool = false
) -> WaveAttack:
	var wave: WaveAttack = WaveAttack.new()
	if is_blitz:
		wave.telegraph_duration = 0.65
		wave.step_interval = 0.15
	else:
		var speed_steps: int = floori(float(maxi(score - WAVE_UNLOCK_SCORE, 0)) / 150.0)
		wave.telegraph_duration = maxf(0.65, 0.85 - float(speed_steps) * 0.03)
		wave.step_interval = maxf(0.15, 0.24 - float(speed_steps) * 0.015)

	var kinds: Array[String] = ["row", "col", "diag"]
	if is_blitz or score >= 500:
		kinds.append("wall_sweep")
	if is_blitz or score >= 750:
		kinds.append("ring")
		kinds.append("double_sweep")

	var chosen: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	match chosen:
		"row":
			_build_row_wave(wave, rng, player_cell, wall_cells, board_size)
		"col":
			_build_col_wave(wave, rng, player_cell, wall_cells, board_size)
		"diag":
			_build_diag_wave(wave, rng, player_cell, wall_cells, board_size)
		"wall_sweep":
			_build_wall_sweep_wave(wave, rng, wall_cells, board_size)
		"ring":
			_build_ring_wave(wave, rng, player_cell, wall_cells, board_size)
		"double_sweep":
			_build_double_sweep_wave(wave, rng, player_cell, wall_cells, board_size)

	return wave


static func _build_row_wave(
	wave: WaveAttack,
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	wall_cells: Array[Vector2i],
	board_size: int
) -> void:
	wave.wave_name = "Огненная волна"
	var from_left: bool = rng.randf() < 0.5
	wave.direction = Vector2i(1, 0) if from_left else Vector2i(-1, 0)

	var rows: Array[int] = [player_cell.y]
	var second_row: int = (player_cell.y + rng.randi_range(2, board_size - 2)) % board_size
	if not rows.has(second_row):
		rows.append(second_row)

	for step_i: int in range(board_size):
		var x: int = step_i if from_left else (board_size - 1 - step_i)
		var step_cells: Array[Vector2i] = []
		for ry: int in rows:
			var cell: Vector2i = Vector2i(x, ry)
			if not wall_cells.has(cell):
				step_cells.append(cell)
		wave.steps.append(step_cells)


static func _build_col_wave(
	wave: WaveAttack,
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	wall_cells: Array[Vector2i],
	board_size: int
) -> void:
	wave.wave_name = "Огненная волна"
	var from_top: bool = rng.randf() < 0.5
	wave.direction = Vector2i(0, 1) if from_top else Vector2i(0, -1)

	var cols: Array[int] = [player_cell.x]
	var second_col: int = (player_cell.x + rng.randi_range(2, board_size - 2)) % board_size
	if not cols.has(second_col):
		cols.append(second_col)

	for step_i: int in range(board_size):
		var y: int = step_i if from_top else (board_size - 1 - step_i)
		var step_cells: Array[Vector2i] = []
		for cx: int in cols:
			var cell: Vector2i = Vector2i(cx, y)
			if not wall_cells.has(cell):
				step_cells.append(cell)
		wave.steps.append(step_cells)


static func _build_diag_wave(
	wave: WaveAttack,
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	wall_cells: Array[Vector2i],
	board_size: int
) -> void:
	wave.wave_name = "Диагональная волна"
	var main_diag: bool = rng.randf() < 0.5
	var reverse: bool = rng.randf() < 0.5
	var step_dir: Vector2i = Vector2i(1, 1) if main_diag else Vector2i(1, -1)
	if reverse:
		step_dir = -step_dir
	wave.direction = step_dir

	var anchors: Array[Vector2i] = [player_cell]
	var shift_x: int = player_cell.x + (2 if player_cell.x + 2 < board_size else -2)
	var shift_anchor: Vector2i = Vector2i(clampi(shift_x, 0, board_size - 1), player_cell.y)
	if shift_anchor != player_cell:
		anchors.append(shift_anchor)

	var lines: Array = []
	var max_len: int = 0
	for anchor: Vector2i in anchors:
		var start: Vector2i = anchor
		while ChessRules.is_inside_board(start - step_dir, board_size):
			start -= step_dir
		var line: Array = []
		var cur: Vector2i = start
		while ChessRules.is_inside_board(cur, board_size):
			line.append(cur)
			cur += step_dir
		lines.append(line)
		max_len = maxi(max_len, line.size())

	for step_i: int in range(max_len):
		var step_cells: Array[Vector2i] = []
		for raw_line: Variant in lines:
			var line: Array = raw_line as Array
			if step_i < line.size():
				var cell: Vector2i = line[step_i] as Vector2i
				if not wall_cells.has(cell) and not step_cells.has(cell):
					step_cells.append(cell)
		wave.steps.append(step_cells)


static func _build_wall_sweep_wave(
	wave: WaveAttack,
	rng: RandomNumberGenerator,
	wall_cells: Array[Vector2i],
	board_size: int
) -> void:
	wave.wave_name = "Широкий вал"
	var horizontal: bool = rng.randf() < 0.5
	var forward: bool = rng.randf() < 0.5

	if horizontal:
		wave.direction = Vector2i(1, 0) if forward else Vector2i(-1, 0)
		for step_i: int in range(board_size):
			var x: int = step_i if forward else (board_size - 1 - step_i)
			var step_cells: Array[Vector2i] = []
			for y: int in range(board_size):
				var cell: Vector2i = Vector2i(x, y)
				if not wall_cells.has(cell):
					step_cells.append(cell)
			wave.steps.append(step_cells)
	else:
		wave.direction = Vector2i(0, 1) if forward else Vector2i(0, -1)
		for step_i: int in range(board_size):
			var y: int = step_i if forward else (board_size - 1 - step_i)
			var step_cells: Array[Vector2i] = []
			for x: int in range(board_size):
				var cell: Vector2i = Vector2i(x, y)
				if not wall_cells.has(cell):
					step_cells.append(cell)
			wave.steps.append(step_cells)


static func _build_ring_wave(
	wave: WaveAttack,
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	wall_cells: Array[Vector2i],
	board_size: int
) -> void:
	wave.wave_name = "Ударное кольцо"
	wave.direction = Vector2i.ZERO
	var center: Vector2i = Vector2i(
		rng.randi_range(1, board_size - 2),
		rng.randi_range(1, board_size - 2)
	)
	if center == player_cell:
		center.x = (center.x + 2) % board_size

	var max_radius: int = board_size - 1
	for radius: int in range(0, max_radius + 1):
		var ring_cells: Array[Vector2i] = []
		for y: int in range(board_size):
			for x: int in range(board_size):
				var dist: int = maxi(absi(x - center.x), absi(y - center.y))
				if dist == radius:
					var cell: Vector2i = Vector2i(x, y)
					if not wall_cells.has(cell):
						ring_cells.append(cell)
		if not ring_cells.is_empty():
			wave.steps.append(ring_cells)


static func _build_double_sweep_wave(
	wave: WaveAttack,
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	wall_cells: Array[Vector2i],
	board_size: int
) -> void:
	wave.wave_name = "Перекрёстная волна"
	var from_left: bool = rng.randf() < 0.5
	var from_top: bool = rng.randf() < 0.5
	wave.direction = Vector2i(1 if from_left else -1, 1 if from_top else -1)

	for step_i: int in range(board_size):
		var x: int = step_i if from_left else (board_size - 1 - step_i)
		var y: int = step_i if from_top else (board_size - 1 - step_i)
		var step_cells: Array[Vector2i] = []
		var row_cell: Vector2i = Vector2i(x, player_cell.y)
		var col_cell: Vector2i = Vector2i(player_cell.x, y)
		if not wall_cells.has(row_cell):
			step_cells.append(row_cell)
		if not wall_cells.has(col_cell) and not step_cells.has(col_cell):
			step_cells.append(col_cell)
		wave.steps.append(step_cells)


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
			if safe_cell == coin.cell:
				var direct_moves: Array[Vector2i] = ChessRules.get_valid_moves(
					player_cell,
					coin.target_piece,
					wall_cells,
					board_size
				)
				if direct_moves.has(coin.cell):
					return true

			var reach_map: Dictionary = coin_maps[i]
			if reach_map.has(safe_cell) and 1 + int(reach_map[safe_cell]) <= moves_budget:
				return true

	return false


static func _get_pattern_count(score: int, is_blitz: bool = false) -> int:
	if is_blitz:
		if score >= 900:
			return 4
		if score >= 300:
			return 3
		return 2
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
