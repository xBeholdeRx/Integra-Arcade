class_name RunnerDirector
extends RefCounted

## Генератор бесконечной беговой шахматной доски для режима «Забег» (движение снизу вверх).
## Управляет:
## - плавным ускорением дороги от 1.0x до максимума 1.5x;
## - процедурной генерацией новых рядов (каменные стены + дыры в полу) с BFS-гарантией проходимости;
## - упрощёнными атаками красной зоной и простыми волнами.

const RUNNER_BOARD_SIZE: int = 9
const BASE_ROW_INTERVAL: float = 1.70
const MAX_SPEED_MULT: float = 1.5
const ROWS_TO_MAX_SPEED: float = 100.0

const PITS_UNLOCK_ROW: int = 12
const HAZARDS_UNLOCK_ROW: int = 8
const WAVES_UNLOCK_ROW: int = 24
const ENEMIES_UNLOCK_ROW: int = 32
const RUNNER_HAZARD_COOLDOWN: float = 1.55


static func get_speed_multiplier(rows_traveled: int) -> float:
	var progress: float = clampf(float(maxi(rows_traveled, 0)) / ROWS_TO_MAX_SPEED, 0.0, 1.0)
	return lerpf(1.0, MAX_SPEED_MULT, progress)


static func get_row_interval(rows_traveled: int) -> float:
	return BASE_ROW_INTERVAL / get_speed_multiplier(rows_traveled)


static func get_warning_duration(rows_traveled: int) -> float:
	var progress: float = clampf(float(maxi(rows_traveled, 0)) / ROWS_TO_MAX_SPEED, 0.0, 1.0)
	return lerpf(2.2, 1.75, progress)


## Генерирует новый верхний ряд (y = 0) с каменными стенами и дырами в полу,
## гарантируя, что к ряду существует проход с нижележащих клеток (Ладьёй, Слоном или прыжком Коня).
static func generate_top_row(
	rng: RandomNumberGenerator,
	rows_traveled: int,
	existing_walls: Array[Vector2i],
	existing_pits: Array[Vector2i],
	board_size: int = RUNNER_BOARD_SIZE
) -> Dictionary:
	var difficulty: float = clampf(float(rows_traveled) / 90.0, 0.0, 1.0)
	var target_obstacles: int = clampi(int(roundf(lerpf(1.5, 4.2, difficulty))), 1, board_size - 3)
	var allow_pits: bool = rows_traveled >= PITS_UNLOCK_ROW

	var prev_blocked: Array[Vector2i] = []
	for w: Vector2i in existing_walls:
		prev_blocked.append(w)
	for p: Vector2i in existing_pits:
		prev_blocked.append(p)

	for _attempt: int in range(18):
		var new_walls: Array[Vector2i] = []
		var new_pits: Array[Vector2i] = []

		# Иногда создаём выразительную баррикаду с 1-2 проходами (стимулирует Коня/Слона!)
		if rows_traveled >= 18 and rng.randf() < 0.28:
			var gap1: int = rng.randi_range(1, board_size - 2)
			var gap2: int = rng.randi_range(0, board_size - 1)
			for x: int in range(board_size):
				if x == gap1 or x == gap2 or absi(x - gap1) == 1:
					continue
				if rng.randf() < 0.72:
					if allow_pits and rng.randf() < 0.45:
						new_pits.append(Vector2i(x, 0))
					else:
						new_walls.append(Vector2i(x, 0))
		else:
			var xs: Array[int] = []
			for x: int in range(board_size):
				xs.append(x)
			for _i: int in range(target_obstacles):
				if xs.is_empty():
					break
				var pick_idx: int = rng.randi_range(0, xs.size() - 1)
				var chosen_x: int = xs[pick_idx]
				xs.remove_at(pick_idx)
				if allow_pits and rng.randf() < lerpf(0.28, 0.50, difficulty):
					new_pits.append(Vector2i(chosen_x, 0))
				else:
					new_walls.append(Vector2i(chosen_x, 0))

		if _is_new_row_passable(new_walls, new_pits, prev_blocked, board_size):
			return {"walls": new_walls, "pits": new_pits}

	# Запасной 100% проходимый ряд (1 стена по краю)
	var safe_x: int = rng.randi_range(0, board_size - 1)
	return {"walls": [Vector2i(safe_x, 0)], "pits": []}


static func _is_new_row_passable(
	new_walls: Array[Vector2i],
	new_pits: Array[Vector2i],
	existing_blocked: Array[Vector2i],
	board_size: int
) -> bool:
	var open_top: Array[Vector2i] = []
	for x: int in range(board_size):
		var c: Vector2i = Vector2i(x, 0)
		if not new_walls.has(c) and not new_pits.has(c):
			open_top.append(c)

	if open_top.size() < 3:
		return false

	# Проверяем, что минимум к 2 свободным клеткам ряда y=0 можно добраться за 1 ход
	# из открытых клеток рядов y=1..2 (Ладьёй, Слоном или прыжком Коня!)
	var combined_blocked: Array[Vector2i] = existing_blocked.duplicate()
	for w: Vector2i in new_walls:
		combined_blocked.append(w)
	for p: Vector2i in new_pits:
		combined_blocked.append(p)

	var reachable_top_count: int = 0
	for target: Vector2i in open_top:
		var can_reach: bool = false
		for sy: int in range(1, mini(4, board_size)):
			for sx: int in range(board_size):
				var src: Vector2i = Vector2i(sx, sy)
				if combined_blocked.has(src):
					continue
				# Прямой шаг вверх / диагональ / прыжок Коня
				if _can_step_directly(src, target, combined_blocked, board_size):
					can_reach = true
					break
			if can_reach:
				break
		if can_reach:
			reachable_top_count += 1
			if reachable_top_count >= 2:
				return true

	return false


static func _can_step_directly(
	src: Vector2i,
	target: Vector2i,
	blocked: Array[Vector2i],
	board_size: int
) -> bool:
	var dx: int = absi(target.x - src.x)
	var dy: int = absi(target.y - src.y)
	# Конь перепрыгивает любые стены и дыры!
	if (dx == 1 and dy == 2) or (dx == 2 and dy == 1):
		return true
	# Ладья или Слон по чистой линии
	if dx == 0 or dy == 0 or dx == dy:
		var step: Vector2i = Vector2i(signi(target.x - src.x), signi(target.y - src.y))
		var cur: Vector2i = src + step
		while ChessRules.is_inside_board(cur, board_size):
			if cur == target:
				return true
			if blocked.has(cur):
				return false
			cur += step
	return false


## Упрощённая красная атака для «Забега»: 1 чёткая полоса (строка, столбец или короткая диагональ),
## без перегруза экрана, всегда оставляющая безопасный отход и путь хотя бы к одной монете.
static func generate_simple_warning(
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	blocked_cells: Array[Vector2i],
	board_size: int = RUNNER_BOARD_SIZE,
	coins: Array[CoinData] = [],
	moves_budget: int = 4,
	extra_danger_cells: Array[Vector2i] = []
) -> Array[Vector2i]:
	var reachable_cells: Array[Vector2i] = _get_player_one_step_cells(player_cell, blocked_cells, board_size)
	var coin_maps: Array[Dictionary] = []
	var rem_limit: int = maxi(moves_budget - 1, 1)
	for coin: CoinData in coins:
		coin_maps.append(
			ChessRules.build_coin_reach_map(coin.cell, coin.target_piece, blocked_cells, board_size, rem_limit)
		)

	var fallback_safe: Array[Vector2i] = []

	for _attempt: int in range(16):
		var candidate: Array[Vector2i] = _build_simple_warning_candidate(rng, player_cell, blocked_cells, board_size)
		if candidate.is_empty():
			continue
		var combined: Array[Vector2i] = candidate.duplicate()
		for ed: Vector2i in extra_danger_cells:
			if not combined.has(ed):
				combined.append(ed)
		if not _has_safe_escape(reachable_cells, combined):
			continue
		if _has_safe_route_to_coin(player_cell, reachable_cells, combined, coins, coin_maps, blocked_cells, board_size, moves_budget):
			return candidate
		if fallback_safe.is_empty():
			fallback_safe = candidate

	return fallback_safe


static func _build_simple_warning_candidate(
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	blocked_cells: Array[Vector2i],
	board_size: int
) -> Array[Vector2i]:
	var kind: int = rng.randi_range(0, 2)
	var cells: Array[Vector2i] = []

	if kind == 0:
		# Одна горизонтальная строка (часто чуть впереди игрока, чтобы подгонять темп!)
		var target_y: int = clampi(player_cell.y - rng.randi_range(0, 2), 1, board_size - 2)
		for x: int in range(board_size):
			var c: Vector2i = Vector2i(x, target_y)
			if not blocked_cells.has(c):
				cells.append(c)
	elif kind == 1:
		# Один вертикальный столбец (в сторону игрока)
		var target_x: int = clampi(player_cell.x + rng.randi_range(-1, 1), 0, board_size - 1)
		for y: int in range(board_size - 1):
			var c: Vector2i = Vector2i(target_x, y)
			if not blocked_cells.has(c):
				cells.append(c)
	else:
		# Одна диагональ через район игрока
		var dir_x: int = 1 if rng.randf() < 0.5 else -1
		for d: int in range(-board_size, board_size + 1):
			var c: Vector2i = Vector2i(player_cell.x + d * dir_x, player_cell.y + d)
			if ChessRules.is_inside_board(c, board_size) and c.y < board_size - 1 and not blocked_cells.has(c):
				cells.append(c)

	return cells


static func _get_player_one_step_cells(
	player_cell: Vector2i,
	blocked_cells: Array[Vector2i],
	board_size: int
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for piece: ChessRules.PieceType in ChessRules.ALL_PIECES:
		for move_cell: Vector2i in ChessRules.get_valid_moves(player_cell, piece, blocked_cells, board_size):
			if not cells.has(move_cell):
				cells.append(move_cell)
	return cells


static func _has_safe_escape(reachable_cells: Array[Vector2i], warning_cells: Array[Vector2i]) -> bool:
	for cell: Vector2i in reachable_cells:
		if not warning_cells.has(cell):
			return true
	return false


static func _has_safe_route_to_coin(
	player_cell: Vector2i,
	reachable_cells: Array[Vector2i],
	warning_cells: Array[Vector2i],
	coins: Array[CoinData],
	coin_maps: Array[Dictionary],
	blocked_cells: Array[Vector2i],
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
				var direct: Array[Vector2i] = ChessRules.get_valid_moves(player_cell, coin.target_piece, blocked_cells, board_size)
				if direct.has(coin.cell):
					return true
			var reach_map: Dictionary = coin_maps[i]
			if reach_map.has(safe_cell) and 1 + int(reach_map[safe_cell]) <= moves_budget:
				return true

	return false


## Упрощённая одиночная волна (строго по 1 клетке за шаг вдоль 1 строки или 1 столбца).
static func generate_simple_wave(
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	blocked_cells: Array[Vector2i],
	board_size: int = RUNNER_BOARD_SIZE
) -> WaveAttack:
	var wave: WaveAttack = WaveAttack.new()
	wave.telegraph_duration = maxf(WaveAttack.MIN_TELEGRAPH_DURATION, 1.15)
	wave.step_interval = maxf(WaveAttack.MIN_STEP_INTERVAL, 0.42)

	var horizontal: bool = rng.randf() < 0.65
	if horizontal:
		var y: int = clampi(player_cell.y - rng.randi_range(0, 2), 1, board_size - 2)
		var left_to_right: bool = rng.randf() < 0.5
		wave.direction = Vector2i(1, 0) if left_to_right else Vector2i(-1, 0)
		for i: int in range(board_size):
			var x: int = i if left_to_right else (board_size - 1 - i)
			var c: Vector2i = Vector2i(x, y)
			if not blocked_cells.has(c):
				var step_cells: Array[Vector2i] = [c]
				wave.steps.append(step_cells)
	else:
		var x: int = clampi(player_cell.x + rng.randi_range(-1, 1), 0, board_size - 1)
		wave.direction = Vector2i(0, 1)
		for y: int in range(board_size - 1):
			var c: Vector2i = Vector2i(x, y)
			if not blocked_cells.has(c):
				var step_cells: Array[Vector2i] = [c]
				wave.steps.append(step_cells)

	return wave
