class_name PhantomEnemy
extends RefCounted

## Модель призрачной вражеской шахматной фигуры на доске.
## На доске одновременно может быть не более одной вражеской фигуры.
## Игрок может срубить призрака, наступив на его клетку.
## Пешка появляется внизу свободного столбца, шагает вверх каждые 0.8с и на верхнем краю превращается в Ферзя (0.8с)!

enum EnemyType {
	ROOK,
	BISHOP,
	KNIGHT,
	PAWN,
	QUEEN,
}

const PAWN_STEP_INTERVAL: float = 0.8
const QUEEN_ATTACK_INTERVAL: float = 0.8
const KILL_REWARD_NORMAL: int = 25
const KILL_REWARD_QUEEN: int = 40

var cell: Vector2i
var enemy_type: EnemyType
var attack_timer: float = 2.2
var attack_duration: float = 2.2
var attack_cells: Array[Vector2i] = []


func _init(p_cell: Vector2i, p_type: EnemyType, p_duration: float) -> void:
	cell = p_cell
	enemy_type = p_type
	attack_duration = p_duration
	attack_timer = p_duration


func get_progress() -> float:
	if attack_duration <= 0.0:
		return 0.0
	return clampf(1.0 - (attack_timer / attack_duration), 0.0, 1.0)


func get_kill_reward() -> int:
	return KILL_REWARD_QUEEN if enemy_type == EnemyType.QUEEN else KILL_REWARD_NORMAL


func compute_attack_cells(wall_cells: Array[Vector2i], board_size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	match enemy_type:
		EnemyType.ROOK:
			cells = ChessRules.get_valid_moves(cell, ChessRules.PieceType.ROOK, wall_cells, board_size)
		EnemyType.BISHOP:
			cells = ChessRules.get_valid_moves(cell, ChessRules.PieceType.BISHOP, wall_cells, board_size)
		EnemyType.KNIGHT:
			cells = ChessRules.get_valid_moves(cell, ChessRules.PieceType.KNIGHT, wall_cells, board_size)
		EnemyType.QUEEN:
			cells = ChessRules.get_valid_moves(cell, ChessRules.PieceType.QUEEN, wall_cells, board_size)
		EnemyType.PAWN:
			# Пешка бьёт по диагонали вперёд (вверх) и наступает на клетку прямо перед собой
			var forward: Vector2i = cell + Vector2i(0, -1)
			if ChessRules.is_inside_board(forward, board_size) and not wall_cells.has(forward):
				cells.append(forward)
			for dx: int in [-1, 1]:
				var diag: Vector2i = cell + Vector2i(dx, -1)
				if ChessRules.is_inside_board(diag, board_size) and not wall_cells.has(diag):
					cells.append(diag)
	attack_cells = cells
	return attack_cells


func pick_next_move_cell(
	wall_cells: Array[Vector2i],
	blocked_cells: Array[Vector2i],
	player_cell: Vector2i,
	board_size: int,
	rng: RandomNumberGenerator
) -> Vector2i:
	if enemy_type == EnemyType.PAWN:
		var up: Vector2i = cell + Vector2i(0, -1)
		if ChessRules.is_inside_board(up, board_size) and not wall_cells.has(up):
			return up
		return cell

	var piece_type: ChessRules.PieceType = ChessRules.PieceType.ROOK
	match enemy_type:
		EnemyType.ROOK:
			piece_type = ChessRules.PieceType.ROOK
		EnemyType.BISHOP:
			piece_type = ChessRules.PieceType.BISHOP
		EnemyType.KNIGHT:
			piece_type = ChessRules.PieceType.KNIGHT
		EnemyType.QUEEN:
			piece_type = ChessRules.PieceType.QUEEN

	var candidates: Array[Vector2i] = ChessRules.get_valid_moves(cell, piece_type, wall_cells, board_size)
	var clean: Array[Vector2i] = []
	for c: Vector2i in candidates:
		if c == player_cell or blocked_cells.has(c):
			continue
		clean.append(c)

	if clean.is_empty():
		return cell

	# Предпочитаем клетки на комфортной дистанции (2..4 клетки от игрока), чтобы призрак активно преследовал, но не прыгал вплотную без шансов
	var preferred: Array[Vector2i] = []
	for c: Vector2i in clean:
		var dist: int = absi(c.x - player_cell.x) + absi(c.y - player_cell.y)
		if dist >= 2 and dist <= 5:
			preferred.append(c)

	if not preferred.is_empty():
		return preferred[rng.randi_range(0, preferred.size() - 1)]
	return clean[rng.randi_range(0, clean.size() - 1)]


static func get_enemy_name(t: EnemyType) -> String:
	match t:
		EnemyType.ROOK:
			return Loc.tr_pair("Чёрная Ладья", "Black Rook")
		EnemyType.BISHOP:
			return Loc.tr_pair("Чёрный Слон", "Black Bishop")
		EnemyType.KNIGHT:
			return Loc.tr_pair("Чёрный Конь", "Black Knight")
		EnemyType.PAWN:
			return Loc.tr_pair("Чёрная Пешка", "Black Pawn")
		EnemyType.QUEEN:
			return Loc.tr_pair("Чёрный Ферзь", "Black Queen")
	return Loc.tr_pair("Чёрный Враг", "Black Enemy")


static func get_enemy_color(t: EnemyType) -> Color:
	if t == EnemyType.QUEEN:
		return Color(1.0, 0.24, 0.56, 1.0)
	return Color(1.0, 0.28, 0.34, 1.0)
