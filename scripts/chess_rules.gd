class_name ChessRules
extends RefCounted

## Правила шахматных фигур на квадратной доске (7x7 .. 10x10).
## Этот скрипт отвечает ТОЛЬКО за математику ходов, BFS-маршруты и метаданные фигур.

const DEFAULT_BOARD_SIZE: int = 7

enum PieceType {
	ROOK,
	BISHOP,
	KNIGHT,
	QUEEN,
}

const ALL_PIECES: Array[PieceType] = [
	PieceType.ROOK,
	PieceType.BISHOP,
	PieceType.KNIGHT,
]

const ROOK_DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]

const BISHOP_DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 1),
	Vector2i(-1, 1),
	Vector2i(1, -1),
	Vector2i(-1, -1),
]

const KNIGHT_OFFSETS: Array[Vector2i] = [
	Vector2i(1, 2),
	Vector2i(2, 1),
	Vector2i(2, -1),
	Vector2i(1, -2),
	Vector2i(-1, -2),
	Vector2i(-2, -1),
	Vector2i(-2, 1),
	Vector2i(-1, 2),
]


static func is_inside_board(cell: Vector2i, board_size: int = DEFAULT_BOARD_SIZE) -> bool:
	return cell.x >= 0 and cell.x < board_size and cell.y >= 0 and cell.y < board_size


static func get_piece_name(piece: PieceType) -> String:
	match piece:
		PieceType.ROOK:
			return "Ладья"
		PieceType.BISHOP:
			return "Слон"
		PieceType.KNIGHT:
			return "Конь"
		PieceType.QUEEN:
			return "Ферзь"
	return "Фигура"


static func get_piece_color(piece: PieceType) -> Color:
	match piece:
		PieceType.ROOK:
			return Color(0.24, 0.72, 1.0, 1.0)
		PieceType.BISHOP:
			return Color(0.28, 0.90, 0.50, 1.0)
		PieceType.KNIGHT:
			return Color(0.84, 0.42, 1.0, 1.0)
		PieceType.QUEEN:
			return Color(1.0, 0.84, 0.28, 1.0)
	return Color.WHITE


static func get_valid_moves(
	origin: Vector2i,
	piece: PieceType,
	blocked_cells: Array[Vector2i] = [],
	board_size: int = DEFAULT_BOARD_SIZE
) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []

	match piece:
		PieceType.ROOK:
			moves.append_array(_collect_ray_moves(origin, ROOK_DIRECTIONS, blocked_cells, board_size))
		PieceType.BISHOP:
			moves.append_array(_collect_ray_moves(origin, BISHOP_DIRECTIONS, blocked_cells, board_size))
		PieceType.KNIGHT:
			for offset: Vector2i in KNIGHT_OFFSETS:
				var target: Vector2i = origin + offset
				if is_inside_board(target, board_size) and not blocked_cells.has(target):
					moves.append(target)
		PieceType.QUEEN:
			# Корона Ферзя даёт беспрепятственное движение по всем 8 направлениям (проходит сквозь стены)
			moves.append_array(_collect_unobstructed_ray_moves(origin, ROOK_DIRECTIONS, blocked_cells, board_size))
			moves.append_array(_collect_unobstructed_ray_moves(origin, BISHOP_DIRECTIONS, blocked_cells, board_size))

	return moves


static func _collect_ray_moves(
	origin: Vector2i,
	directions: Array[Vector2i],
	blocked_cells: Array[Vector2i],
	board_size: int
) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []

	for dir: Vector2i in directions:
		var current: Vector2i = origin + dir
		while is_inside_board(current, board_size):
			if blocked_cells.has(current):
				break
			moves.append(current)
			current += dir

	return moves


static func _collect_unobstructed_ray_moves(
	origin: Vector2i,
	directions: Array[Vector2i],
	blocked_cells: Array[Vector2i],
	board_size: int
) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []

	for dir: Vector2i in directions:
		var current: Vector2i = origin + dir
		while is_inside_board(current, board_size):
			if not blocked_cells.has(current):
				moves.append(current)
			current += dir

	return moves


## Строит карту кратчайших расстояний (BFS) от заданных стартовых клеток
## с учётом свободной смены всех трёх фигур (до глубины max_depth).
static func build_distance_map(
	sources: Dictionary,
	blocked_cells: Array[Vector2i],
	board_size: int = DEFAULT_BOARD_SIZE,
	max_depth: int = 4
) -> Dictionary:
	var dists: Dictionary = {}
	var queue: Array[Vector2i] = []

	for cell_variant: Variant in sources.keys():
		var cell: Vector2i = cell_variant as Vector2i
		var start_dist: int = int(sources[cell])
		if start_dist <= max_depth:
			dists[cell] = start_dist
			queue.append(cell)

	var head: int = 0
	while head < queue.size():
		var current: Vector2i = queue[head]
		head += 1
		var current_dist: int = int(dists[current])
		if current_dist >= max_depth:
			continue

		var next_dist: int = current_dist + 1
		for piece: PieceType in ALL_PIECES:
			for neighbor: Vector2i in get_valid_moves(current, piece, blocked_cells, board_size):
				if not dists.has(neighbor) or next_dist < int(dists[neighbor]):
					dists[neighbor] = next_dist
					queue.append(neighbor)

	return dists


## Карта «сколько ходов нужно от каждой клетки, чтобы забрать эту монету её фигурой».
static func build_coin_reach_map(
	coin_cell: Vector2i,
	target_piece: PieceType,
	blocked_cells: Array[Vector2i],
	board_size: int = DEFAULT_BOARD_SIZE,
	max_moves: int = 4
) -> Dictionary:
	var preds: Array[Vector2i] = get_valid_moves(coin_cell, target_piece, blocked_cells, board_size)
	var sources: Dictionary = {}
	for pred: Vector2i in preds:
		sources[pred] = 1
	return build_distance_map(sources, blocked_cells, board_size, max_moves)


## Проверяет, достижима ли клетка монеты не более чем за max_moves ходов
## по заранее посчитанной карте расстояний от позиции игрока.
static func can_collect_within_moves(
	dist_from_player: Dictionary,
	coin_cell: Vector2i,
	target_piece: PieceType,
	blocked_cells: Array[Vector2i],
	board_size: int = DEFAULT_BOARD_SIZE,
	max_moves: int = 4
) -> bool:
	var preds: Array[Vector2i] = get_valid_moves(coin_cell, target_piece, blocked_cells, board_size)
	for pred: Vector2i in preds:
		if dist_from_player.has(pred) and int(dist_from_player[pred]) + 1 <= max_moves:
			return true
	return false
