class_name HazardDirector
extends RefCounted

## Генерирует телеграфируемые атаки на доске 7x7 с учётом стен.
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
	score: int
) -> Array[Vector2i]:
	var pattern_count: int = 1
	if score >= 80:
		pattern_count = 2
	if score >= 200:
		pattern_count = 3

	var reachable_cells: Array[Vector2i] = _get_all_reachable_cells(player_cell, wall_cells)

	for _attempt: int in range(16):
		var candidate: Array[Vector2i] = []
		for i: int in range(pattern_count):
			var target_player: bool = (i == 0 and rng.randf() < 0.8)
			var pattern_cells: Array[Vector2i] = _pick_pattern_cells(
				rng,
				player_cell,
				current_piece,
				target_player
			)
			for cell: Vector2i in pattern_cells:
				if not wall_cells.has(cell) and not candidate.has(cell):
					candidate.append(cell)

		if _has_safe_escape(reachable_cells, candidate):
			return candidate

	# Запасной честный вариант
	var fallback: Array[Vector2i] = []
	for cell: Vector2i in _make_row(player_cell.y):
		if not wall_cells.has(cell):
			fallback.append(cell)
	if _has_safe_escape(reachable_cells, fallback):
		return fallback

	return []


static func _get_all_reachable_cells(
	player_cell: Vector2i,
	wall_cells: Array[Vector2i]
) -> Array[Vector2i]:
	var combined: Array[Vector2i] = []
	for piece: ChessRules.PieceType in ChessRules.ALL_PIECES:
		for move_cell: Vector2i in ChessRules.get_valid_moves(player_cell, piece, wall_cells):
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
	target_player: bool
) -> Array[Vector2i]:
	var pattern: PatternType
	# Если игрок стоит в форме Ладьи и атака целится в него — чаще бьём «Крестом»,
	# чтобы заставить сменить форму на Слона или Коня!
	if target_player and current_piece == ChessRules.PieceType.ROOK and rng.randf() < 0.45:
		pattern = PatternType.CROSS
	else:
		pattern = rng.randi_range(0, PatternType.size() - 1) as PatternType

	var anchor: Vector2i = player_cell if target_player else Vector2i(
		rng.randi_range(0, ChessRules.BOARD_SIZE - 1),
		rng.randi_range(0, ChessRules.BOARD_SIZE - 1)
	)

	match pattern:
		PatternType.ROW:
			return _make_row(anchor.y)
		PatternType.COLUMN:
			return _make_column(anchor.x)
		PatternType.DIAGONAL:
			var main_diag: bool = rng.randf() < 0.5
			return _make_diagonal(anchor, main_diag)
		PatternType.BOMB_3X3:
			return _make_bomb_3x3(anchor)
		PatternType.CROSS:
			return _make_cross(anchor)

	return _make_row(anchor.y)


static func _make_row(row_y: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x: int in range(ChessRules.BOARD_SIZE):
		cells.append(Vector2i(x, row_y))
	return cells


static func _make_column(col_x: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(ChessRules.BOARD_SIZE):
		cells.append(Vector2i(col_x, y))
	return cells


static func _make_cross(anchor: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = _make_row(anchor.y)
	for cell: Vector2i in _make_column(anchor.x):
		if not cells.has(cell):
			cells.append(cell)
	return cells


static func _make_diagonal(anchor: Vector2i, main_diag: bool) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var step: Vector2i = Vector2i(1, 1) if main_diag else Vector2i(1, -1)

	for offset: int in range(-ChessRules.BOARD_SIZE, ChessRules.BOARD_SIZE + 1):
		var cell: Vector2i = anchor + step * offset
		if ChessRules.is_inside_board(cell):
			cells.append(cell)
	return cells


static func _make_bomb_3x3(center: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var cell: Vector2i = center + Vector2i(dx, dy)
			if ChessRules.is_inside_board(cell):
				cells.append(cell)
	return cells
