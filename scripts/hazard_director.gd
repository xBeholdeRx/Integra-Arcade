class_name HazardDirector
extends RefCounted

## Генерирует телеграфируемые атаки на динамической доске (7x7 .. 10x10) с учётом стен.
## Включает атаку «Крест Ладьи», вынуждающую переключаться на Слона или Коня.
## Гарантирует честность: у игрока всегда есть хотя бы один безопасный ход.

enum PatternType {
	ROW,
	COLUMN,
	DIAGONAL,
	BOMB_3X3,
	CROSS,
}


static func generate_warnings(
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	current_piece: ChessRules.PieceType,
	wall_cells: Array[Vector2i],
	score: int,
	board_size: int = ChessRules.DEFAULT_BOARD_SIZE
) -> Array[Vector2i]:
	var pattern_count: int = 1
	if score >= 50:
		pattern_count = 2
	if score >= 120:
		pattern_count = 3
	if score >= 750:
		pattern_count = 4

	var reachable_cells: Array[Vector2i] = _get_all_reachable_cells(player_cell, wall_cells, board_size)

	for _attempt: int in range(16):
		var candidate: Array[Vector2i] = []
		for i: int in range(pattern_count):
			var target_player: bool = (i == 0 and rng.randf() < 0.8)
			var pattern_cells: Array[Vector2i] = _pick_pattern_cells(
				rng,
				player_cell,
				current_piece,
				target_player,
				board_size
			)
			for cell: Vector2i in pattern_cells:
				if not wall_cells.has(cell) and not candidate.has(cell):
					candidate.append(cell)

		if _has_safe_escape(reachable_cells, candidate):
			return candidate

	# Запасной честный вариант
	var fallback: Array[Vector2i] = []
	for cell: Vector2i in _make_row(player_cell.y, board_size):
		if not wall_cells.has(cell):
			fallback.append(cell)
	if _has_safe_escape(reachable_cells, fallback):
		return fallback

	return []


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
	player_cell: Vector2i,
	current_piece: ChessRules.PieceType,
	target_player: bool,
	board_size: int
) -> Array[Vector2i]:
	var pattern: PatternType
	if target_player and current_piece == ChessRules.PieceType.ROOK and rng.randf() < 0.45:
		pattern = PatternType.CROSS
	else:
		pattern = rng.randi_range(0, PatternType.size() - 1) as PatternType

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
			var main_diag: bool = rng.randf() < 0.5
			return _make_diagonal(anchor, main_diag, board_size)
		PatternType.BOMB_3X3:
			return _make_bomb_3x3(anchor, board_size)
		PatternType.CROSS:
			return _make_cross(anchor, board_size)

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


static func _make_bomb_3x3(center: Vector2i, board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var cell: Vector2i = center + Vector2i(dx, dy)
			if ChessRules.is_inside_board(cell, board_size):
				cells.append(cell)
	return cells
