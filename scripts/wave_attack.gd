class_name WaveAttack
extends RefCounted

## Модель волновой атаки, проходящей по арене постепенно — шаг за шагом (клетка за клеткой).
## steps — массив шагов, где каждый шаг хранит Array[Vector2i] клеток, загорающихся одновременно.

const MIN_TELEGRAPH_DURATION: float = 1.0
const MIN_STEP_INTERVAL: float = 0.25

var wave_name: String = "Волна"
var steps: Array = []
var direction: Vector2i = Vector2i.ZERO
var telegraph_duration: float = 1.2
var step_interval: float = 0.30


func is_empty() -> bool:
	return steps.is_empty()


func step_count() -> int:
	return steps.size()


func get_step_cells(index: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if index < 0 or index >= steps.size():
		return result
	var raw_step: Array = steps[index] as Array
	for item: Variant in raw_step:
		result.append(item as Vector2i)
	return result


func get_upcoming_cells(from_index: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for idx: int in range(maxi(from_index, 0), steps.size()):
		for cell: Vector2i in get_step_cells(idx):
			if not result.has(cell):
				result.append(cell)
	return result
