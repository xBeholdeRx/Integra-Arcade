class_name ArenaPatterns
extends RefCounted

## Стадии расширения арены и паттерны каменных препятствий.
## Отметки очков: 0 -> 7x7, 250 -> 8x8, 750 -> 9x9, 1500 -> 10x10.

const STAGE_THRESHOLDS: Array[int] = [0, 250, 750, 1500]
const STAGE_SIZES: Array[int] = [7, 8, 9, 10]
const STAGE_NAMES_RU: Array[String] = [
	"Колонны",
	"Кольцо Ворот",
	"Бастионы",
	"Собор",
]
const STAGE_NAMES_EN: Array[String] = [
	"Pillars",
	"Gate Ring",
	"Bastions",
	"Cathedral",
]

const STAGE_0_WALL_COUNT: int = 6

# Паттерн 8x8: симметричное «Кольцо Ворот» (8 колонн, ни одна не касается другой)
const PATTERN_8X8: Array[Vector2i] = [
	Vector2i(2, 1), Vector2i(5, 1),
	Vector2i(1, 3), Vector2i(6, 3),
	Vector2i(1, 5), Vector2i(6, 5),
	Vector2i(3, 6), Vector2i(4, 3),
]

# Паттерн 9x9: «Бастионы» (4 внутренних бастиона + 4 стража по краям + центральный монолит)
const PATTERN_9X9: Array[Vector2i] = [
	Vector2i(2, 2), Vector2i(6, 2),
	Vector2i(2, 6), Vector2i(6, 6),
	Vector2i(4, 1), Vector2i(4, 7),
	Vector2i(1, 4), Vector2i(7, 4),
	Vector2i(4, 4),
]

# Паттерн 10x10: «Собор» (12 симметричных колонн, все углы открыты, 0 соприкосновений)
const PATTERN_10X10: Array[Vector2i] = [
	Vector2i(2, 1), Vector2i(7, 1),
	Vector2i(2, 8), Vector2i(7, 8),
	Vector2i(1, 3), Vector2i(8, 3),
	Vector2i(1, 6), Vector2i(8, 6),
	Vector2i(3, 3), Vector2i(6, 3),
	Vector2i(3, 6), Vector2i(6, 6),
]


static func get_stage_for_score(score: int) -> int:
	var stage: int = 0
	for i: int in range(STAGE_THRESHOLDS.size()):
		if score >= STAGE_THRESHOLDS[i]:
			stage = i
	return stage


static func get_board_size(stage: int) -> int:
	var clamped: int = clampi(stage, 0, STAGE_SIZES.size() - 1)
	return STAGE_SIZES[clamped]


static func get_stage_name(stage: int) -> String:
	var names: Array[String] = STAGE_NAMES_EN if Loc.is_en() else STAGE_NAMES_RU
	var clamped: int = clampi(stage, 0, names.size() - 1)
	return names[clamped]


static func get_next_threshold(stage: int) -> int:
	var next_index: int = stage + 1
	if next_index >= STAGE_THRESHOLDS.size():
		return -1
	return STAGE_THRESHOLDS[next_index]


static func generate_walls(
	stage: int,
	board_size: int,
	player_cell: Vector2i,
	rng: RandomNumberGenerator
) -> Array[Vector2i]:
	match stage:
		0:
			return _generate_random_pillars(board_size, STAGE_0_WALL_COUNT, player_cell, rng)
		1:
			return _filter_pattern(PATTERN_8X8, board_size, player_cell)
		2:
			return _filter_pattern(PATTERN_9X9, board_size, player_cell)
		_:
			return _filter_pattern(PATTERN_10X10, board_size, player_cell)


static func _filter_pattern(
	pattern: Array[Vector2i],
	board_size: int,
	player_cell: Vector2i
) -> Array[Vector2i]:
	var walls: Array[Vector2i] = []
	for cell: Vector2i in pattern:
		if cell == player_cell:
			continue
		if ChessRules.is_inside_board(cell, board_size):
			walls.append(cell)
	return walls


static func _generate_random_pillars(
	board_size: int,
	count: int,
	player_cell: Vector2i,
	rng: RandomNumberGenerator
) -> Array[Vector2i]:
	var candidates: Array[Vector2i] = []
	for y: int in range(board_size):
		for x: int in range(board_size):
			var cell: Vector2i = Vector2i(x, y)
			if cell != player_cell:
				candidates.append(cell)

	for i: int in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp

	var walls: Array[Vector2i] = []
	for cell: Vector2i in candidates:
		if walls.size() >= count:
			break
		if _is_spaced_from_walls(cell, walls):
			walls.append(cell)
	return walls


static func _is_spaced_from_walls(candidate: Vector2i, walls: Array[Vector2i]) -> bool:
	for existing: Vector2i in walls:
		if absi(candidate.x - existing.x) <= 1 and absi(candidate.y - existing.y) <= 1:
			return false
	return true
