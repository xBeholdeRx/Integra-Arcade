class_name HazardDirector
extends RefCounted

## Генерирует телеграфируемые (предупреждающие) атаки на доске 7x7.
## Гарантирует честность: у игрока всегда остаётся хотя бы один безопасный ход.

enum PatternType {
	ROW,
	COLUMN,
	DIAGONAL,
	BOMB_3X3,
}


static func generate_warnings(
	rng: RandomNumberGenerator,
	player_cell: Vector2i,
	current_piece: ChessRules.PieceType,
	can_shift: bool,
	score: int
) -> Array[Vector2i]:
	var pattern_count: int = 1
	if score >= 50:
		pattern_count = 2
	if score >= 140:
		pattern_count = 3

	var reachable_cells: Array[Vector2i] = _get_all_reachable_cells(player_cell, current_piece, can_shift)

	# Пробуем несколько раз сгенерировать честный набор угроз
	for _attempt: int in range(12):
		var candidate: Array[Vector2i] = []
		for i: int in range(pattern_count):
			var target_player: bool = (i == 0 and rng.randf() < 0.7)
			var pattern_cells: Array[Vector2i] = _pick_pattern_cells(rng, player_cell, target_player)
			for cell: Vector2i in pattern_cells:
				if not candidate.has(cell):
					candidate.append(cell)

		if _has_safe_escape(reachable_cells, candidate):
			return candidate

	# Запасной безопасный вариант: простая линия через строку игрока с гарантированным выходом
	var fallback: Array[Vector2i] = _make_row(player_cell.y)
	if _has_safe_escape(reachable_cells, fallback):
		return fallback

	return []


const ALL_PIECES: Array[ChessRules.PieceType] = [
	ChessRules.PieceType.ROOK,
	ChessRules.PieceType.BISHOP,
	ChessRules.PieceType.KNIGHT,
]


static func _get_all_reachable_cells(
	player_cell: Vector2i,
	current_piece: ChessRules.PieceType,
	can_shift: bool
) -> Array[Vector2i]:
	if not can_shift:
		return ChessRules.get_valid_moves(player_cell, current_piece)

	var combined: Array[Vector2i] = []
	for piece: ChessRules.PieceType in ALL_PIECES:
		for move_cell: Vector2i in ChessRules.get_valid_moves(player_cell, piece):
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
	target_player: bool
) -> Array[Vector2i]:
	var pattern: PatternType = rng.randi_range(0, PatternType.size() - 1) as PatternType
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
