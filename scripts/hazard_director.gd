class_name HazardDirector
extends RefCounted

## Генерирует телеграфируемые атаки на динамической доске (7x7 .. 10x10) с учётом стен.
## - Обычные атаки: 10 паттернов, ускорение с 2.2с до 1.5с (-0.1с каждые 100 очков).
## - Волновые атаки (с 250+ очков): проходят постепенно, клетка за клеткой.

const BASE_WARNING_DURATION: float = 2.2
const MIN_WARNING_DURATION: float = 1.5
const SPEEDUP_STEP_SCORE: int = 100
const SPEEDUP_STEP_SECONDS: float = 0.1
const ECHO_UNLOCK_SCORE: int = 400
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


static func should_spawn_wave_attack(
	rng: RandomNumberGenerator,
	score: int,
	is_blitz: bool = false,
	is_boss_active: bool = false
) -> bool:
	if is_boss_active:
		return rng.randf() < 0.25
	if is_blitz:
		return rng.randf() < 0.45
	if score < WAVE_UNLOCK_SCORE:
		return false
	var chance: float = 0.42 if score < 750 else 0.50
	return rng.randf() < chance


static func should_attach_echo(
	rng: RandomNumberGenerator,
	score: int,
	is_blitz: bool = false,
	is_boss_active: bool = false
) -> bool:
	if is_boss_active:
		return false
	if is_blitz:
		return rng.randf() < 0.36
	if score < ECHO_UNLOCK_SCORE:
		return false
	return rng.randf() < 0.34


## Строит клетки 2-й волны (Эхо-удар): сдвиг основной атаки на 1 клетку в сторону,
## исключая клетки 1-го удара (чтобы место 1-го удара было безопасным окном для "шахматного танца").
static func build_echo_cells(
	rng: RandomNumberGenerator,
	primary_cells: Array[Vector2i],
	wall_cells: Array[Vector2i],
	board_size: int
) -> Array[Vector2i]:
	if primary_cells.is_empty():
		return []

	var dirs: Array[Vector2i] = [
		Vector2i(1, 0),
		Vector2i(-1, 0),
		Vector2i(0, 1),
		Vector2i(0, -1),
	]
	var max_cells: int = floori(float(board_size * board_size - wall_cells.size()) * 0.55)
	var best: Array[Vector2i] = []

	for _i: int in range(dirs.size()):
		var idx: int = rng.randi_range(0, dirs.size() - 1)
		var shift: Vector2i = dirs[idx]
		dirs.remove_at(idx)

		var shifted: Array[Vector2i] = []
		for c: Vector2i in primary_cells:
			var nc: Vector2i = c + shift
			if not ChessRules.is_inside_board(nc, board_size):
				continue
			if wall_cells.has(nc) or primary_cells.has(nc) or shifted.has(nc):
				continue
			shifted.append(nc)

		if shifted.size() >= 2 and shifted.size() <= max_cells:
			return shifted
		if shifted.size() > best.size() and shifted.size() <= max_cells:
			best = shifted

	return best


static func generate_warnings(
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	current_piece: ChessRules.PieceType,
	wall_cells: Array[Vector2i],
	coins: Array[CoinData],
	moves_budget: int,
	score: int,
	board_size: int = ChessRules.DEFAULT_BOARD_SIZE,
	is_blitz: bool = false,
	extra_danger_cells: Array[Vector2i] = [],
	is_boss_active: bool = false
) -> Array[Vector2i]:
	var pattern_count: int = _get_pattern_count(score, is_blitz, is_boss_active)
	var pool: Array[PatternType] = TIER_4_PATTERNS if is_blitz else _get_unlocked_patterns(score)
	var reachable_cells: Array[Vector2i] = _get_all_reachable_cells(player_cell, wall_cells, board_size)
	var max_cov_ratio: float = 0.40 if is_boss_active else 0.54
	var max_coverage: int = floori(float(board_size * board_size - wall_cells.size()) * max_cov_ratio)
	var coin_maps: Array[Dictionary] = _build_coin_maps(coins, wall_cells, board_size, moves_budget)

	var fallback_escape_candidate: Array[Vector2i] = []

	for _attempt: int in range(24):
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

		if candidate.size() > max_coverage:
			continue

		var combined_danger: Array[Vector2i] = _merge_danger_cells(candidate, extra_danger_cells)
		if not _has_safe_escape(reachable_cells, combined_danger):
			continue

		if _has_safe_route_to_coin(player_cell, reachable_cells, combined_danger, coins, coin_maps, wall_cells, board_size, moves_budget):
			return candidate

		if fallback_escape_candidate.is_empty():
			fallback_escape_candidate = candidate

	if not fallback_escape_candidate.is_empty():
		return fallback_escape_candidate

	var fallback: Array[Vector2i] = []
	for cell: Vector2i in _make_row(player_cell.y, board_size):
		if not wall_cells.has(cell):
			fallback.append(cell)
	if _has_safe_escape(reachable_cells, _merge_danger_cells(fallback, extra_danger_cells)):
		return fallback

	return []


static func _merge_danger_cells(a: Array[Vector2i], b: Array[Vector2i]) -> Array[Vector2i]:
	if b.is_empty():
		return a
	var merged: Array[Vector2i] = a.duplicate()
	for c: Vector2i in b:
		if not merged.has(c):
			merged.append(c)
	return merged


## Генерирует волновую атаку (строго по 1 клетке за шаг), доступную с 250+ очков (в Блице — с 0 на макс. скорости).
## Минимальная задержка перед выпуском волны: 1.0с; минимальный шаг взрывов: 0.25с.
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
		wave.telegraph_duration = WaveAttack.MIN_TELEGRAPH_DURATION
		wave.step_interval = WaveAttack.MIN_STEP_INTERVAL
	else:
		var speed_steps: int = floori(float(maxi(score - WAVE_UNLOCK_SCORE, 0)) / 150.0)
		wave.telegraph_duration = maxf(WaveAttack.MIN_TELEGRAPH_DURATION, 1.35 - float(speed_steps) * 0.05)
		wave.step_interval = maxf(WaveAttack.MIN_STEP_INTERVAL, 0.38 - float(speed_steps) * 0.02)

	var kinds: Array[String] = ["row", "col", "diag"]
	if is_blitz or score >= 500:
		kinds.append("snake")
	if is_blitz or score >= 750:
		kinds.append("spiral")

	var chosen: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	match chosen:
		"row":
			_build_row_wave(wave, rng, player_cell, wall_cells, board_size)
		"col":
			_build_col_wave(wave, rng, player_cell, wall_cells, board_size)
		"diag":
			_build_diag_wave(wave, rng, player_cell, wall_cells, board_size)
		"snake":
			_build_snake_wave(wave, rng, player_cell, wall_cells, board_size)
		"spiral":
			_build_spiral_wave(wave, rng, wall_cells, board_size)

	return wave


static func _append_single_tile_step(wave: WaveAttack, cell: Vector2i, wall_cells: Array[Vector2i]) -> void:
	if wall_cells.has(cell):
		return
	var step_cells: Array[Vector2i] = [cell]
	wave.steps.append(step_cells)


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

	for step_i: int in range(board_size):
		var x: int = step_i if from_left else (board_size - 1 - step_i)
		_append_single_tile_step(wave, Vector2i(x, player_cell.y), wall_cells)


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

	for step_i: int in range(board_size):
		var y: int = step_i if from_top else (board_size - 1 - step_i)
		_append_single_tile_step(wave, Vector2i(player_cell.x, y), wall_cells)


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

	var start: Vector2i = player_cell
	while ChessRules.is_inside_board(start - step_dir, board_size):
		start -= step_dir

	var cur: Vector2i = start
	while ChessRules.is_inside_board(cur, board_size):
		_append_single_tile_step(wave, cur, wall_cells)
		cur += step_dir


static func _build_snake_wave(
	wave: WaveAttack,
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	wall_cells: Array[Vector2i],
	board_size: int
) -> void:
	wave.wave_name = "Огненная змейка"
	var horizontal: bool = rng.randf() < 0.5
	var forward: bool = rng.randf() < 0.5
	wave.direction = Vector2i.ZERO

	if horizontal:
		var row1: int = player_cell.y
		var row2: int = row1 + 1 if row1 + 1 < board_size else row1 - 1
		for i: int in range(board_size):
			var x1: int = i if forward else (board_size - 1 - i)
			_append_single_tile_step(wave, Vector2i(x1, row1), wall_cells)
		for i: int in range(board_size):
			var x2: int = (board_size - 1 - i) if forward else i
			_append_single_tile_step(wave, Vector2i(x2, row2), wall_cells)
	else:
		var col1: int = player_cell.x
		var col2: int = col1 + 1 if col1 + 1 < board_size else col1 - 1
		for i: int in range(board_size):
			var y1: int = i if forward else (board_size - 1 - i)
			_append_single_tile_step(wave, Vector2i(col1, y1), wall_cells)
		for i: int in range(board_size):
			var y2: int = (board_size - 1 - i) if forward else i
			_append_single_tile_step(wave, Vector2i(col2, y2), wall_cells)


static func _build_spiral_wave(
	wave: WaveAttack,
	rng: RandomNumberGenerator,
	wall_cells: Array[Vector2i],
	board_size: int
) -> void:
	wave.wave_name = "Огненный контур"
	wave.direction = Vector2i.ZERO
	# Обход внутреннего кольца (отступ 1 от края) по 1 клетке за шаг
	var lo: int = 1
	var hi: int = board_size - 2
	var path: Array[Vector2i] = []
	for x: int in range(lo, hi + 1):
		path.append(Vector2i(x, lo))
	for y: int in range(lo + 1, hi + 1):
		path.append(Vector2i(hi, y))
	for x: int in range(hi - 1, lo - 1, -1):
		path.append(Vector2i(x, hi))
	for y: int in range(hi - 1, lo, -1):
		path.append(Vector2i(lo, y))

	if rng.randf() < 0.5:
		path.reverse()

	var max_steps: int = mini(path.size(), board_size * 2)
	for i: int in range(max_steps):
		_append_single_tile_step(wave, path[i], wall_cells)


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


static func _get_pattern_count(score: int, is_blitz: bool = false, is_boss_active: bool = false) -> int:
	var count: int = 1
	if is_blitz:
		if score >= 1200:
			count = 4
		elif score >= 600:
			count = 3
		else:
			count = 2
	else:
		if score >= 1500:
			count = 4
		elif score >= 750:
			count = 3
		elif score >= 150:
			count = 2
		else:
			count = 1
	if is_boss_active:
		count = maxi(count - 1, 1)
	return count


static func _get_unlocked_patterns(score: int) -> Array[PatternType]:
	if score >= 1500:
		return TIER_4_PATTERNS
	if score >= 750:
		return TIER_3_PATTERNS
	if score >= 150:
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
