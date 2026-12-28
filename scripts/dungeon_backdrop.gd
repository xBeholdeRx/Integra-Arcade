class_name DungeonBackdrop
extends Node2D

## Рисует бесшовную кирпичную кладку подземелья на ВСЮ площадь экрана (включая 20:9 / 21:9 без чёрных полос),
## тёплые отблески факелов по углам и медленно парящие золотые угольки.

const EMBER_COUNT: int = 30

var _brick_tex: Texture2D
var _embers: Array[Dictionary] = []
var _time: float = 0.0
var _view_size: Vector2 = Vector2(640.0, 360.0)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_brick_tex = load("res://assets/sprites/bg_brick.png") as Texture2D
	_refresh_view_size()
	get_viewport().size_changed.connect(_refresh_view_size)

	for _i: int in range(EMBER_COUNT):
		_embers.append({
			"x": _rng.randf_range(0.0, _view_size.x),
			"y": _rng.randf_range(0.0, _view_size.y),
			"speed": _rng.randf_range(8.0, 22.0),
			"phase": _rng.randf_range(0.0, TAU),
			"sway": _rng.randf_range(6.0, 16.0),
			"size": 1.0 if _rng.randf() < 0.65 else 2.0,
			"alpha": _rng.randf_range(0.18, 0.55),
		})


func _refresh_view_size() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x > 0.0 and vp.y > 0.0:
		_view_size = vp


func _process(delta: float) -> void:
	_time += delta
	_refresh_view_size()
	for ember: Dictionary in _embers:
		var y: float = float(ember["y"]) - float(ember["speed"]) * delta
		if y < -4.0:
			y = _view_size.y + 4.0
			ember["x"] = _rng.randf_range(0.0, _view_size.x)
		ember["y"] = y
	queue_redraw()


func _draw() -> void:
	var vw: int = ceili(_view_size.x)
	var vh: int = ceili(_view_size.y)

	# 1. Бесшовная каменная кладка подземелья на весь экран (без чёрных бортиков!)
	if _brick_tex != null:
		for y: int in range(0, vh + 32, 32):
			for x: int in range(0, vw + 32, 32):
				draw_texture(_brick_tex, Vector2(float(x), float(y)))
	else:
		draw_rect(Rect2(0.0, 0.0, _view_size.x, _view_size.y), Color(0.055, 0.047, 0.078), true)

	# 2. Мягкое мерцающее тёплое освещение от факелов по углам
	var flicker: float = 0.88 + 0.12 * sin(_time * 7.3) * cos(_time * 3.1)
	var warm_outer: Color = Color(0.95, 0.45, 0.15, 0.035 * flicker)
	var warm_inner: Color = Color(1.0, 0.68, 0.25, 0.045 * flicker)

	draw_circle(Vector2(28.0, 28.0), 120.0, warm_outer)
	draw_circle(Vector2(28.0, 28.0), 58.0, warm_inner)
	draw_circle(Vector2(_view_size.x - 28.0, 28.0), 115.0, warm_outer)
	draw_circle(Vector2(_view_size.x - 28.0, 28.0), 54.0, warm_inner)

	# Тёмная виньетка по верхнему и нижнему краю для глубины
	draw_rect(Rect2(0.0, 0.0, _view_size.x, 10.0), Color(0.02, 0.015, 0.04, 0.55), true)
	draw_rect(Rect2(0.0, _view_size.y - 10.0, _view_size.x, 10.0), Color(0.02, 0.015, 0.04, 0.65), true)

	# 3. Медленно парящие тёплые угольки в воздухе подземелья
	for ember: Dictionary in _embers:
		var ex: float = float(ember["x"]) + sin(_time * 1.4 + float(ember["phase"])) * float(ember["sway"])
		var ey: float = float(ember["y"])
		var sz: float = float(ember["size"])
		var a: float = float(ember["alpha"]) * (0.7 + 0.3 * sin(_time * 5.0 + float(ember["phase"])))
		var col: Color = Color(1.0, 0.72, 0.28, a)
		draw_rect(Rect2(roundf(ex), roundf(ey), sz, sz), col, true)
