class_name DungeonBackdrop
extends Node2D

## Рисует бесшовную кирпичную кладку подземелья на весь экран (640x360),
## тёплые отблески факелов по углам и медленно парящие золотые угольки.

const VIEW_W: int = 640
const VIEW_H: int = 360
const EMBER_COUNT: int = 24

var _brick_tex: Texture2D
var _embers: Array[Dictionary] = []
var _time: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_brick_tex = load("res://assets/sprites/bg_brick.png") as Texture2D

	for _i: int in range(EMBER_COUNT):
		_embers.append({
			"x": _rng.randf_range(0.0, float(VIEW_W)),
			"y": _rng.randf_range(0.0, float(VIEW_H)),
			"speed": _rng.randf_range(8.0, 22.0),
			"phase": _rng.randf_range(0.0, TAU),
			"sway": _rng.randf_range(6.0, 16.0),
			"size": 1.0 if _rng.randf() < 0.65 else 2.0,
			"alpha": _rng.randf_range(0.18, 0.55),
		})


func _process(delta: float) -> void:
	_time += delta
	for ember: Dictionary in _embers:
		var y: float = float(ember["y"]) - float(ember["speed"]) * delta
		if y < -4.0:
			y = float(VIEW_H) + 4.0
			ember["x"] = _rng.randf_range(0.0, float(VIEW_W))
		ember["y"] = y
	queue_redraw()


func _draw() -> void:
	# 1. Бесшовная каменная кладка подземелья
	if _brick_tex != null:
		for y: int in range(0, VIEW_H, 32):
			for x: int in range(0, VIEW_W, 32):
				draw_texture(_brick_tex, Vector2(float(x), float(y)))
	else:
		draw_rect(Rect2(0.0, 0.0, float(VIEW_W), float(VIEW_H)), Color(0.055, 0.047, 0.078), true)

	# 2. Мягкое мерцающее тёплое освещение от факелов по краям
	var flicker: float = 0.88 + 0.12 * sin(_time * 7.3) * cos(_time * 3.1)
	var warm_outer: Color = Color(0.95, 0.45, 0.15, 0.035 * flicker)
	var warm_inner: Color = Color(1.0, 0.68, 0.25, 0.045 * flicker)

	# Два верхних тёплых факельных пятна (слева над ареной и справа над HUD)
	draw_circle(Vector2(24.0, 24.0), 110.0, warm_outer)
	draw_circle(Vector2(24.0, 24.0), 54.0, warm_inner)
	draw_circle(Vector2(616.0, 24.0), 100.0, warm_outer)
	draw_circle(Vector2(616.0, 24.0), 48.0, warm_inner)

	# Тёмная виньетка по верхнему и нижнему краю для глубины
	draw_rect(Rect2(0.0, 0.0, float(VIEW_W), 10.0), Color(0.02, 0.015, 0.04, 0.55), true)
	draw_rect(Rect2(0.0, float(VIEW_H - 10), float(VIEW_W), 10.0), Color(0.02, 0.015, 0.04, 0.65), true)

	# 3. Медленно парящие тёплые угольки в воздухе подземелья
	for ember: Dictionary in _embers:
		var ex: float = float(ember["x"]) + sin(_time * 1.4 + float(ember["phase"])) * float(ember["sway"])
		var ey: float = float(ember["y"])
		var sz: float = float(ember["size"])
		var a: float = float(ember["alpha"]) * (0.7 + 0.3 * sin(_time * 5.0 + float(ember["phase"])))
		var col: Color = Color(1.0, 0.72, 0.28, a)
		draw_rect(Rect2(roundf(ex), roundf(ey), sz, sz), col, true)
