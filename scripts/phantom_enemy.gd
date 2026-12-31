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
	KING,
}

const PAWN_STEP_INTERVAL: float = 0.8
const QUEEN_ATTACK_INTERVAL: float = 0.8
const KING_STEP_INTERVAL: float = 0.65
const KING_SPECIAL_COOLDOWN: float = 8.0
const KING_SPECIAL_WINDUP: float = 1.3
const KING_SPECIAL_RECOVERY: float = 1.0
const KING_WAVE_STEP_INTERVAL: float = 0.12
const KING_MAX_HP: int = 3
const KILL_REWARD_NORMAL: int = 25
const KILL_REWARD_QUEEN: int = 40
const KILL_REWARD_KING: int = 100

enum KingPhase {
	NORMAL,
	SPECIAL_WINDUP,
	SPECIAL_RECOVERY,
}

const KING_OFFSETS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0),                   Vector2i(1, 0),
	Vector2i(-1, 1),  Vector2i(0, 1),  Vector2i(1, 1),
]

const KING_ORTHO_OFFSETS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
]

var cell: Vector2i
var enemy_type: EnemyType
var attack_timer: float = 2.2
var attack_duration: float = 2.2
var attack_cells: Array[Vector2i] = []
var hp: int = 1
var max_hp: int = 1

var king_phase: KingPhase = KingPhase.NORMAL
var king_special_cooldown: float = KING_SPECIAL_COOLDOWN
var king_special_piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
var king_special_cells: Array[Vector2i] = []
var king_special_landing: Vector2i = Vector2i(-1, -1)
var king_landing_neighbors: Array[Vector2i] = []


func _init(p_cell: Vector2i, p_type: EnemyType, p_duration: float) -> void:
	cell = p_cell
	enemy_type = p_type
	attack_duration = p_duration
	attack_timer = p_duration
	if p_type == EnemyType.KING:
		max_hp = KING_MAX_HP
		hp = KING_MAX_HP
		king_phase = KingPhase.NORMAL
		king_special_cooldown = KING_SPECIAL_COOLDOWN
	else:
		max_hp = 1
		hp = 1


func get_progress() -> float:
	if attack_duration <= 0.0:
		return 0.0
	return clampf(1.0 - (attack_timer / attack_duration), 0.0, 1.0)


func get_kill_reward() -> int:
	if enemy_type == EnemyType.KING:
		return KILL_REWARD_KING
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
		EnemyType.KING:
			for offset: Vector2i in KING_OFFSETS:
				var nb: Vector2i = cell + offset
				if ChessRules.is_inside_board(nb, board_size) and not wall_cells.has(nb):
					cells.append(nb)
		EnemyType.PAWN:
			# Как в настоящих шахматах: Пешка бьёт строго по диагонали вперёд (вверх),
			# а ходит прямо на 1 клетку вперёд (если путь свободен).
			for dx: int in [-1, 1]:
				var diag: Vector2i = cell + Vector2i(dx, -1)
				if ChessRules.is_inside_board(diag, board_size) and not wall_cells.has(diag):
					cells.append(diag)
	attack_cells = cells
	return attack_cells


func can_capture_cell(target_cell: Vector2i) -> bool:
	return attack_cells.has(target_cell)


func pick_next_move_cell(
	wall_cells: Array[Vector2i],
	blocked_cells: Array[Vector2i],
	player_cell: Vector2i,
	board_size: int,
	rng: RandomNumberGenerator
) -> Vector2i:
	if enemy_type == EnemyType.PAWN:
		var up: Vector2i = cell + Vector2i(0, -1)
		if ChessRules.is_inside_board(up, board_size) and not wall_cells.has(up) and up != player_cell:
			return up
		return cell

	if enemy_type == EnemyType.KING:
		var king_clean: Array[Vector2i] = []
		for offset: Vector2i in KING_OFFSETS:
			var nb: Vector2i = cell + offset
			if not ChessRules.is_inside_board(nb, board_size):
				continue
			if wall_cells.has(nb) or blocked_cells.has(nb) or nb == player_cell:
				continue
			king_clean.append(nb)
		if king_clean.is_empty():
			return cell
		var cur_dist: int = absi(cell.x - player_cell.x) + absi(cell.y - player_cell.y)
		var chasing: Array[Vector2i] = []
		for c: Vector2i in king_clean:
			var d: int = absi(c.x - player_cell.x) + absi(c.y - player_cell.y)
			if d < cur_dist:
				chasing.append(c)
		if not chasing.is_empty() and rng.randf() < 0.78:
			return chasing[rng.randi_range(0, chasing.size() - 1)]
		return king_clean[rng.randi_range(0, king_clean.size() - 1)]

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

	# Шахматная охота: предпочитаем ход, который ставит игрока под удар ("шах") с дистанции >= 2,
	# либо сокращает дистанцию до комфортных 2..4 клеток!
	var threatening: Array[Vector2i] = []
	var preferred: Array[Vector2i] = []
	for c: Vector2i in clean:
		var dist: int = absi(c.x - player_cell.x) + absi(c.y - player_cell.y)
		if dist >= 2:
			var next_attacks: Array[Vector2i] = ChessRules.get_valid_moves(c, piece_type, wall_cells, board_size)
			if next_attacks.has(player_cell):
				threatening.append(c)
		if dist >= 2 and dist <= 4:
			preferred.append(c)

	if not threatening.is_empty() and rng.randf() < 0.68:
		return threatening[rng.randi_range(0, threatening.size() - 1)]
	if not preferred.is_empty():
		return preferred[rng.randi_range(0, preferred.size() - 1)]
	return clean[rng.randi_range(0, clean.size() - 1)]


static func get_non_king_spawn_types() -> Array[EnemyType]:
	return [EnemyType.ROOK, EnemyType.BISHOP, EnemyType.KNIGHT, EnemyType.PAWN]


func get_all_danger_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = attack_cells.duplicate()
	if enemy_type == EnemyType.KING and king_phase == KingPhase.SPECIAL_WINDUP:
		if king_special_landing != Vector2i(-1, -1) and not out.has(king_special_landing):
			out.append(king_special_landing)
		for nc: Vector2i in king_landing_neighbors:
			if not out.has(nc):
				out.append(nc)
	return out


func begin_king_special(
	wall_cells: Array[Vector2i],
	blocked_cells: Array[Vector2i],
	player_cell: Vector2i,
	board_size: int,
	external_danger_cells: Array[Vector2i],
	rng: RandomNumberGenerator
) -> bool:
	if enemy_type != EnemyType.KING:
		return false

	var forms: Array[ChessRules.PieceType] = [
		ChessRules.PieceType.ROOK,
		ChessRules.PieceType.BISHOP,
		ChessRules.PieceType.KNIGHT,
	]
	for i: int in range(forms.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: ChessRules.PieceType = forms[i]
		forms[i] = forms[j]
		forms[j] = tmp

	# Клетки, куда игрок может уйти за 1 ход любой из 3 базовых фигур
	var player_escapes: Array[Vector2i] = []
	for p: ChessRules.PieceType in ChessRules.ALL_PIECES:
		for m: Vector2i in ChessRules.get_valid_moves(player_cell, p, wall_cells, board_size):
			if not player_escapes.has(m):
				player_escapes.append(m)

	for form: ChessRules.PieceType in forms:
		var atk_cells: Array[Vector2i] = ChessRules.get_valid_moves(cell, form, wall_cells, board_size)
		if atk_cells.is_empty():
			continue

		var landing_candidates: Array[Vector2i] = []
		for c: Vector2i in atk_cells:
			if c == player_cell or wall_cells.has(c) or blocked_cells.has(c):
				continue
			landing_candidates.append(c)
		if landing_candidates.is_empty():
			continue

		# Сортируем кандидаты: предпочитаем клетки на дистанции 2..4 от игрока (динамично, но честно)
		var preferred: Array[Vector2i] = []
		var others: Array[Vector2i] = []
		for lc: Vector2i in landing_candidates:
			var d: int = absi(lc.x - player_cell.x) + absi(lc.y - player_cell.y)
			if d >= 2 and d <= 4:
				preferred.append(lc)
			else:
				others.append(lc)
		for list_variant: Variant in [preferred, others]:
			var pool: Array[Vector2i] = (list_variant as Array[Vector2i]).duplicate()
			while not pool.is_empty():
				var idx: int = rng.randi_range(0, pool.size() - 1)
				var chosen_landing: Vector2i = pool[idx]
				pool.remove_at(idx)

				var neighbors: Array[Vector2i] = _get_landing_wave_neighbors(chosen_landing, wall_cells, board_size)
				# Проверяем, что у игрока гарантированно остаётся безопасный путь отхода!
				var has_safe: bool = false
				for esc: Vector2i in player_escapes:
					if not atk_cells.has(esc) and not neighbors.has(esc) and not external_danger_cells.has(esc):
						has_safe = true
						break
				if not has_safe:
					continue

				king_phase = KingPhase.SPECIAL_WINDUP
				king_special_piece = form
				king_special_cells = atk_cells
				king_special_landing = chosen_landing
				king_landing_neighbors = neighbors
				attack_cells = atk_cells.duplicate()
				attack_duration = KING_SPECIAL_WINDUP
				attack_timer = KING_SPECIAL_WINDUP
				return true

	return false


func enter_king_recovery() -> void:
	king_phase = KingPhase.SPECIAL_RECOVERY
	attack_cells.clear()
	king_special_cells.clear()
	king_special_landing = Vector2i(-1, -1)
	king_landing_neighbors.clear()
	attack_duration = KING_SPECIAL_RECOVERY
	attack_timer = KING_SPECIAL_RECOVERY
	king_special_cooldown = KING_SPECIAL_COOLDOWN


func exit_king_recovery(wall_cells: Array[Vector2i], board_size: int) -> void:
	king_phase = KingPhase.NORMAL
	king_special_cells.clear()
	king_special_landing = Vector2i(-1, -1)
	king_landing_neighbors.clear()
	attack_duration = KING_STEP_INTERVAL
	attack_timer = KING_STEP_INTERVAL
	compute_attack_cells(wall_cells, board_size)


func reset_king_special_on_hit() -> void:
	king_phase = KingPhase.NORMAL
	king_special_cells.clear()
	king_special_landing = Vector2i(-1, -1)
	king_landing_neighbors.clear()
	king_special_cooldown = maxf(king_special_cooldown, 4.0)


static func _get_landing_wave_neighbors(landing: Vector2i, wall_cells: Array[Vector2i], board_size: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for offset: Vector2i in KING_ORTHO_OFFSETS:
		var nb: Vector2i = landing + offset
		if ChessRules.is_inside_board(nb, board_size) and not wall_cells.has(nb):
			out.append(nb)
	return out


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
		EnemyType.KING:
			return Loc.tr_pair("Чёрный Король", "Black King")
	return Loc.tr_pair("Чёрный Враг", "Black Enemy")


static func get_enemy_color(t: EnemyType) -> Color:
	if t == EnemyType.KING:
		return Color(1.0, 0.72, 0.22, 1.0)
	if t == EnemyType.QUEEN:
		return Color(1.0, 0.24, 0.56, 1.0)
	return Color(1.0, 0.28, 0.34, 1.0)
