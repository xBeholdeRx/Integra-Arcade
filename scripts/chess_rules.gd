class_name ChessRules
extends RefCounted

## Правила шахматных фигур на квадратной доске (7x7 .. 10x10).
## Этот скрипт отвечает ТОЛЬКО за математику ходов и метаданные фигур.

const DEFAULT_BOARD_SIZE: int = 7

enum PieceType {
	ROOK,
	BISHOP,
	KNIGHT,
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
	return "Фигура"


static func get_piece_color(piece: PieceType) -> Color:
	match piece:
		PieceType.ROOK:
			return Color(0.24, 0.72, 1.0, 1.0)
		PieceType.BISHOP:
			return Color(0.28, 0.90, 0.50, 1.0)
		PieceType.KNIGHT:
			return Color(0.84, 0.42, 1.0, 1.0)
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
