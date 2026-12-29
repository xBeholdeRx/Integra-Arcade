class_name DungeonBackdrop
extends Node2D

## Рисует мрачный готический каменный пол на ВСЮ площадь экрана (без чёрных бортиков),
## холодный лунный свет сверху и медленно оседающие частицы пепла.

const ASH_COUNT: int = 28

var _stone_tex: Texture2D
var _ash: Array[Dictionary] = []
var _time: float = 0.0
var _view_size: Vector2 = Vector2(640.0, 360.0)
var _low_moves_danger: bool = false
var _danger_alpha: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_stone_tex = load("res://assets/sprites/bg_brick.png") as Texture2D
	_refresh_view_size()
	get_viewport().size_changed.connect(_refresh_view_size)

	for _i: int in range(ASH_COUNT):
		_ash.append({
			"x": _rng.randf_range(0.0, _view_size.x),
			"y": _rng.randf_range(0.0, _view_size.y),
			"speed": _rng.randf_range(5.0, 15.0),
			"phase": _rng.randf_range(0.0, TAU),
			"sway": _rng.randf_range(8.0, 18.0),
			"size": 1.0 if _rng.randf() < 0.72 else 2.0,
			"alpha": _rng.randf_range(0.10, 0.30),
		})


func _refresh_view_size() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x > 0.0 and vp.y > 0.0:
		_view_size = vp


func set_low_moves_danger(active: bool) -> void:
	_low_moves_danger = active


func _process(delta: float) -> void:
	_time += delta
	_refresh_view_size()
	var target_a: float = 1.0 if _low_moves_danger else 0.0
	_danger_alpha = move_toward(_danger_alpha, target_a, delta * 3.5)
	for mote: Dictionary in _ash:
		var y: float = float(mote["y"]) + float(mote["speed"]) * delta
		if y > _view_size.y + 4.0:
			y = -4.0
			mote["x"] = _rng.randf_range(0.0, _view_size.x)
		mote["y"] = y
	queue_redraw()


func _draw() -> void:
	var vw: int = ceili(_view_size.x)
	var vh: int = ceili(_view_size.y)

	# 1. Бесшовная пиксельная кирпичная кладка подземелья на весь экран (1:1 texel density)
	if _stone_tex != null:
		for y: int in range(0, vh + 64, 64):
			for x: int in range(0, vw + 64, 64):
				draw_texture_rect(_stone_tex, Rect2(float(x), float(y), 64.0, 64.0), false)
	else:
		draw_rect(Rect2(0.0, 0.0, _view_size.x, _view_size.y), Color(0.055, 0.062, 0.082), true)

	# 1б. Архитектурные вертикальные каменные пилястры и глубокие ниши на заднем плане
	var rib_step: int = 128
	for rx: int in range(0, vw + rib_step, rib_step):
		draw_rect(Rect2(float(rx), 0.0, 8.0, _view_size.y), Color(0.02, 0.024, 0.036, 0.36), true)
		draw_rect(Rect2(float(rx) + 8.0, 0.0, 2.0, _view_size.y), Color(0.32, 0.36, 0.45, 0.10), true)

	# 2. Атмосферный свет подземелья: холодный лунный просвет сверху + мягкое тепло жаровен у арены
	var moon: float = 0.94 + 0.06 * sin(_time * 1.5)
	var torch: float = 0.92 + 0.08 * sin(_time * 7.2)
	draw_circle(Vector2(_view_size.x * 0.28, 10.0), 220.0, Color(0.62, 0.72, 0.92, 0.045 * moon))
	draw_circle(Vector2(_view_size.x * 0.28, _view_size.y * 0.50), 210.0, Color(0.95, 0.54, 0.20, 0.032 * torch))
	draw_circle(Vector2(_view_size.x * 0.80, _view_size.y * 0.85), 170.0, Color(0.24, 0.42, 0.28, 0.028))

	# Мягкая глубокая виньетка по краям подземелья
	draw_rect(Rect2(0.0, 0.0, _view_size.x, 18.0), Color(0.015, 0.018, 0.028, 0.56), true)
	draw_rect(Rect2(0.0, 0.0, _view_size.x, 7.0), Color(0.01, 0.012, 0.02, 0.65), true)
	draw_rect(Rect2(0.0, _view_size.y - 18.0, _view_size.x, 18.0), Color(0.015, 0.018, 0.028, 0.64), true)
	draw_rect(Rect2(0.0, _view_size.y - 7.0, _view_size.x, 7.0), Color(0.01, 0.012, 0.02, 0.75), true)
	draw_rect(Rect2(0.0, 0.0, 14.0, _view_size.y), Color(0.015, 0.018, 0.028, 0.44), true)
	draw_rect(Rect2(_view_size.x - 14.0, 0.0, 14.0, _view_size.y), Color(0.015, 0.018, 0.028, 0.44), true)

	# 3. Медленно оседающая каменная пыль, споры и редкие тёплые искры жаровен
	for i: int in range(_ash.size()):
		var mote: Dictionary = _ash[i]
		var ex: float = float(mote["x"]) + sin(_time * 0.9 + float(mote["phase"])) * float(mote["sway"])
		var ey: float = float(mote["y"])
		var sz: float = float(mote["size"])
		var a: float = float(mote["alpha"]) * (0.7 + 0.3 * sin(_time * 2.8 + float(mote["phase"])))
		var col: Color = Color(1.0, 0.66, 0.28, a * 1.15) if (i % 6 == 0) else Color(0.74, 0.78, 0.86, a)
		draw_rect(Rect2(roundf(ex), roundf(ey), sz, sz), col, true)

	# 4. Тревожная пульсирующая кровавая виньетка по краям экрана, когда остался 1 ход!
	if _danger_alpha > 0.01:
		var pulse: float = (0.55 + 0.45 * sin(_time * 7.5)) * _danger_alpha
		var bands: Array[Vector2] = [
			Vector2(24.0, 0.14 * pulse),
			Vector2(12.0, 0.22 * pulse),
			Vector2(4.0, 0.36 * pulse),
		]
		for b: Vector2 in bands:
			var w: float = b.x
			var c: Color = Color(0.86, 0.08, 0.14, b.y)
			draw_rect(Rect2(0.0, 0.0, _view_size.x, w), c, true)
			draw_rect(Rect2(0.0, _view_size.y - w, _view_size.x, w), c, true)
			draw_rect(Rect2(0.0, w, w, _view_size.y - w * 2.0), c, true)
			draw_rect(Rect2(_view_size.x - w, w, w, _view_size.y - w * 2.0), c, true)
