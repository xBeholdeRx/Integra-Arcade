class_name DungeonBackdrop
extends Node2D

## Рисует тёплую столешницу из тёмного орехового дерева на ВСЮ площадь экрана (без чёрных бортиков),
## мягкий тёплый студийный свет сверху слева и лёгкие парящие золотистые пылинки.

const DUST_COUNT: int = 24

var _plank_tex: Texture2D
var _motes: Array[Dictionary] = []
var _time: float = 0.0
var _view_size: Vector2 = Vector2(640.0, 360.0)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_plank_tex = load("res://assets/sprites/bg_brick.png") as Texture2D
	_refresh_view_size()
	get_viewport().size_changed.connect(_refresh_view_size)

	for _i: int in range(DUST_COUNT):
		_motes.append({
			"x": _rng.randf_range(0.0, _view_size.x),
			"y": _rng.randf_range(0.0, _view_size.y),
			"speed": _rng.randf_range(5.0, 14.0),
			"phase": _rng.randf_range(0.0, TAU),
			"sway": _rng.randf_range(6.0, 14.0),
			"size": 1.0 if _rng.randf() < 0.7 else 2.0,
			"alpha": _rng.randf_range(0.12, 0.36),
		})


func _refresh_view_size() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x > 0.0 and vp.y > 0.0:
		_view_size = vp


func _process(delta: float) -> void:
	_time += delta
	_refresh_view_size()
	for mote: Dictionary in _motes:
		var y: float = float(mote["y"]) - float(mote["speed"]) * delta
		if y < -4.0:
			y = _view_size.y + 4.0
			mote["x"] = _rng.randf_range(0.0, _view_size.x)
		mote["y"] = y
	queue_redraw()


func _draw() -> void:
	var vw: int = ceili(_view_size.x)
	var vh: int = ceili(_view_size.y)

	# 1. Бесшовная тёплая деревянная столешница на весь экран
	if _plank_tex != null:
		for y: int in range(0, vh + 32, 32):
			for x: int in range(0, vw + 32, 32):
				draw_texture_rect(_plank_tex, Rect2(float(x), float(y), 32.0, 32.0), false)
	else:
		draw_rect(Rect2(0.0, 0.0, _view_size.x, _view_size.y), Color(0.24, 0.155, 0.115), true)

	# 2. Мягкое тёплое освещение настольной лампы сверху слева (в тон воксельному свету референса)
	var pulse: float = 0.94 + 0.06 * sin(_time * 2.2)
	draw_circle(Vector2(140.0, 40.0), 210.0, Color(1.0, 0.90, 0.70, 0.045 * pulse))
	draw_circle(Vector2(140.0, 40.0), 110.0, Color(1.0, 0.94, 0.80, 0.04 * pulse))
	draw_circle(Vector2(_view_size.x - 90.0, _view_size.y - 30.0), 150.0, Color(0.06, 0.03, 0.02, 0.14))

	# Мягкая тёмно-ореховая виньетка по верхнему и нижнему краю
	draw_rect(Rect2(0.0, 0.0, _view_size.x, 8.0), Color(0.08, 0.045, 0.03, 0.42), true)
	draw_rect(Rect2(0.0, _view_size.y - 8.0, _view_size.x, 8.0), Color(0.08, 0.045, 0.03, 0.50), true)

	# 3. Спокойно парящие тёплые золотистые пылинки в свете лампы
	for mote: Dictionary in _motes:
		var ex: float = float(mote["x"]) + sin(_time * 1.1 + float(mote["phase"])) * float(mote["sway"])
		var ey: float = float(mote["y"])
		var sz: float = float(mote["size"])
		var a: float = float(mote["alpha"]) * (0.7 + 0.3 * sin(_time * 3.5 + float(mote["phase"])))
		var col: Color = Color(1.0, 0.90, 0.68, a)
		draw_rect(Rect2(roundf(ex), roundf(ey), sz, sz), col, true)
