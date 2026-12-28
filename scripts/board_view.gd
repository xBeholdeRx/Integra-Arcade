class_name BoardView
extends Node2D

## Отвечает за 1:1 пиксель-арт отрисовку арены (32x32 на клетку: 224 -> 256 -> 288 -> 320 px),
## вариативных каменных плит, теней, угловых жаровен, рунных ловушек, шлейфов движения и фигур.

signal cell_clicked(cell: Vector2i)

const MAX_ARENA_PIXELS: int = 320
const TILE_SIZE: int = 32

const COLOR_VOID_BG: Color = Color(0.06, 0.065, 0.09, 0.92)
const COLOR_ALTAR_SHADOW: Color = Color(0.015, 0.018, 0.028, 0.82)
const COLOR_ALTAR_OUTER: Color = Color(0.11, 0.12, 0.16, 1.0)
const COLOR_ALTAR_BEVEL: Color = Color(0.35, 0.38, 0.46, 1.0)
const COLOR_ALTAR_GOLD: Color = Color(0.74, 0.70, 0.58, 1.0)
const COLOR_ALTAR_INNER: Color = Color(0.045, 0.05, 0.07, 1.0)

const COLOR_MOVE_BRACKET: Color = Color(0.36, 0.90, 0.80, 0.95)
const COLOR_MOVE_FILL: Color = Color(0.24, 0.78, 0.68, 0.16)
const COLOR_MOVE_DANGER: Color = Color(1.0, 0.52, 0.24, 0.98)
const COLOR_COIN_TARGET_BRACKET: Color = Color(0.98, 0.84, 0.34, 1.0)
const COLOR_COIN_TARGET_FILL: Color = Color(0.98, 0.82, 0.28, 0.22)

const COLOR_WARNING_BG: Color = Color(0.84, 0.10, 0.16, 0.26)
const COLOR_WARNING_CHARGE: Color = Color(0.94, 0.14, 0.20, 0.46)
const COLOR_WARNING_BORDER: Color = Color(1.0, 0.28, 0.32, 0.98)
const COLOR_STRIKE_FILL: Color = Color(0.96, 0.18, 0.22, 0.88)
const COLOR_STRIKE_MID: Color = Color(1.0, 0.50, 0.24, 0.90)
const COLOR_STRIKE_CORE: Color = Color(1.0, 0.94, 0.86, 0.96)
const COLOR_HOVER_BORDER: Color = Color(0.92, 0.86, 0.66, 0.95)
const COLOR_CAST_SHADOW: Color = Color(0.02, 0.022, 0.035, 0.46)
const COLOR_BANNER_BG: Color = Color(0.07, 0.078, 0.105, 0.96)
const COLOR_BANNER_ACCENT: Color = Color(0.92, 0.84, 0.62, 1.0)

var _tex_tiles_light: Array[Texture2D] = []
var _tex_tiles_dark: Array[Texture2D] = []
var _tex_walls: Array[Texture2D] = []
var _tex_hazard_rune: Texture2D
var _tex_pieces: Dictionary = {}
var _tex_coins: Dictionary = {}
var _tex_artifacts: Dictionary = {}
var _tex_enemies: Dictionary = {}
var _pixel_font: Font

var _board_size: int = ChessRules.DEFAULT_BOARD_SIZE
var _board_pixel_size: int = ChessRules.DEFAULT_BOARD_SIZE * TILE_SIZE
var _board_offset: Vector2 = Vector2.ZERO

var _player_cell: Vector2i = Vector2i(3, 3)
var _player_piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
var _valid_moves: Array[Vector2i] = []
var _wall_cells: Array[Vector2i] = []
var _pit_cells: Array[Vector2i] = []
var _is_runner: bool = false
var _runner_cliff_progress: float = 0.0
var _coins: Array[CoinData] = []
var _artifact: ArtifactData
var _has_shield: bool = false
var _slow_active: bool = false
var _teleport_targeting: bool = false
var _warning_cells: Array[Vector2i] = []
var _warning_progress: float = 0.0
var _echo_preview_cells: Array[Vector2i] = []
var _phantom_active: bool = false
var _phantom_cell: Vector2i = Vector2i(-1, -1)
var _phantom_type: PhantomEnemy.EnemyType = PhantomEnemy.EnemyType.ROOK
var _phantom_attack_cells: Array[Vector2i] = []
var _phantom_progress: float = 0.0
var _phantom_visual_pos: Vector2 = Vector2.ZERO
var _phantom_tween: Tween
var _phantom_afterimages: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _wave_path_cells: Array[Vector2i] = []
var _wave_next_cells: Array[Vector2i] = []
var _wave_burning_cells: Array[Vector2i] = []
var _wave_trail_cells: Array[Vector2i] = []
var _wave_direction: Vector2i = Vector2i.ZERO
var _strike_cells: Array[Vector2i] = []
var _is_game_over: bool = false
var _is_interactive: bool = true
var _hovered_cell: Vector2i = Vector2i(-1, -1)
var _last_touch_ms: int = -1000

var _player_visual_pos: Vector2 = Vector2.ZERO
var _move_tween: Tween
var _piece_scale: float = 1.0
var _bounce_tween: Tween
var _strike_alpha: float = 0.0
var _strike_tween: Tween
var _popups: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _afterimages: Array[Dictionary] = []

var _base_position: Vector2 = Vector2.ZERO
var _shake_time: float = 0.0
var _shake_duration: float = 0.0
var _shake_intensity: float = 0.0
var _shake_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _banner_title: String = ""
var _banner_subtitle: String = ""
var _banner_time: float = 0.0
var _banner_duration: float = 1.5
var _anim_time: float = 0.0


func _ready() -> void:
	_base_position = position
	_shake_rng.randomize()
	_load_assets()
	_recompute_board_metrics()
	_player_visual_pos = grid_to_local_center(_player_cell)
	queue_redraw()


func _load_assets() -> void:
	for v: int in range(3):
		var tl: Texture2D = load("res://assets/sprites/tile_light_%d.png" % v) as Texture2D
		var td: Texture2D = load("res://assets/sprites/tile_dark_%d.png" % v) as Texture2D
		if tl != null:
			_tex_tiles_light.append(tl)
		if td != null:
			_tex_tiles_dark.append(td)

	for wv: int in range(2):
		var wt: Texture2D = load("res://assets/sprites/wall_pillar_%d.png" % wv) as Texture2D
		if wt != null:
			_tex_walls.append(wt)

	_tex_hazard_rune = load("res://assets/sprites/hazard_rune.png") as Texture2D

	_tex_pieces[ChessRules.PieceType.ROOK] = load("res://assets/sprites/piece_rook.png") as Texture2D
	_tex_pieces[ChessRules.PieceType.BISHOP] = load("res://assets/sprites/piece_bishop.png") as Texture2D
	_tex_pieces[ChessRules.PieceType.KNIGHT] = load("res://assets/sprites/piece_knight.png") as Texture2D
	_tex_pieces[ChessRules.PieceType.QUEEN] = load("res://assets/sprites/piece_queen.png") as Texture2D

	_tex_coins[ChessRules.PieceType.ROOK] = load("res://assets/sprites/coin_rook.png") as Texture2D
	_tex_coins[ChessRules.PieceType.BISHOP] = load("res://assets/sprites/coin_bishop.png") as Texture2D
	_tex_coins[ChessRules.PieceType.KNIGHT] = load("res://assets/sprites/coin_knight.png") as Texture2D

	_tex_artifacts[ArtifactData.ArtifactType.SHIELD] = load("res://assets/sprites/artifact_shield.png") as Texture2D
	_tex_artifacts[ArtifactData.ArtifactType.HOURGLASS] = load("res://assets/sprites/artifact_hourglass.png") as Texture2D
	_tex_artifacts[ArtifactData.ArtifactType.QUEEN_CROWN] = load("res://assets/sprites/artifact_crown.png") as Texture2D
	_tex_artifacts[ArtifactData.ArtifactType.TELEPORT] = load("res://assets/sprites/artifact_teleport.png") as Texture2D

	_tex_enemies[PhantomEnemy.EnemyType.ROOK] = load("res://assets/sprites/enemy_rook.png") as Texture2D
	_tex_enemies[PhantomEnemy.EnemyType.BISHOP] = load("res://assets/sprites/enemy_bishop.png") as Texture2D
	_tex_enemies[PhantomEnemy.EnemyType.KNIGHT] = load("res://assets/sprites/enemy_knight.png") as Texture2D
	_tex_enemies[PhantomEnemy.EnemyType.PAWN] = load("res://assets/sprites/enemy_pawn.png") as Texture2D
	_tex_enemies[PhantomEnemy.EnemyType.QUEEN] = load("res://assets/sprites/enemy_queen.png") as Texture2D

	if ResourceLoader.exists("res://assets/fonts/Philosopher-Bold.ttf"):
		_pixel_font = load("res://assets/fonts/Philosopher-Bold.ttf") as Font
	elif ResourceLoader.exists("res://assets/fonts/PressStart2P-Regular.ttf"):
		_pixel_font = load("res://assets/fonts/PressStart2P-Regular.ttf") as Font


func _recompute_board_metrics() -> void:
	_board_pixel_size = _board_size * TILE_SIZE
	var pad: float = float(MAX_ARENA_PIXELS - _board_pixel_size) * 0.5
	_board_offset = Vector2(floorf(pad), floorf(pad))


func _process(delta: float) -> void:
	_anim_time += delta

	if _shake_time > 0.0:
		_shake_time = maxf(_shake_time - delta, 0.0)
		if _shake_time <= 0.0:
			position = _base_position
		else:
			var ratio: float = _shake_time / maxf(_shake_duration, 0.001)
			var mag: float = _shake_intensity * ratio
			position = _base_position + Vector2(
				roundf(_shake_rng.randf_range(-mag, mag)),
				roundf(_shake_rng.randf_range(-mag, mag))
			)

	if not _afterimages.is_empty():
		var ai: int = _afterimages.size() - 1
		while ai >= 0:
			var ghost: Dictionary = _afterimages[ai]
			ghost["life"] = float(ghost["life"]) - delta
			if float(ghost["life"]) <= 0.0:
				_afterimages.remove_at(ai)
			ai -= 1

	if not _phantom_afterimages.is_empty():
		var pi: int = _phantom_afterimages.size() - 1
		while pi >= 0:
			var pghost: Dictionary = _phantom_afterimages[pi]
			pghost["life"] = float(pghost["life"]) - delta
			if float(pghost["life"]) <= 0.0:
				_phantom_afterimages.remove_at(pi)
			pi -= 1

	if not _shards.is_empty():
		var shi: int = _shards.size() - 1
		while shi >= 0:
			var sh: Dictionary = _shards[shi]
			sh["life"] = float(sh["life"]) - delta
			var svel: Vector2 = sh["vel"] as Vector2
			svel.y += 220.0 * delta
			sh["vel"] = svel
			sh["pos"] = (sh["pos"] as Vector2) + svel * delta
			sh["rot"] = float(sh["rot"]) + float(sh["rot_speed"]) * delta
			if float(sh["life"]) <= 0.0:
				_shards.remove_at(shi)
			shi -= 1

	if not _sparks.is_empty():
		var si: int = _sparks.size() - 1
		while si >= 0:
			var sp: Dictionary = _sparks[si]
			sp["life"] = float(sp["life"]) - delta
			var vel: Vector2 = sp["vel"] as Vector2
			vel.y += 145.0 * delta
			sp["vel"] = vel
			sp["pos"] = (sp["pos"] as Vector2) + vel * delta
			if float(sp["life"]) <= 0.0:
				_sparks.remove_at(si)
			si -= 1

	if not _popups.is_empty():
		var i: int = _popups.size() - 1
		while i >= 0:
			var popup: Dictionary = _popups[i]
			popup["life"] = float(popup["life"]) - delta
			popup["pos"] = (popup["pos"] as Vector2) + Vector2(0.0, -28.0 * delta)
			if float(popup["life"]) <= 0.0:
				_popups.remove_at(i)
			i -= 1

	if _banner_time > 0.0:
		_banner_time = maxf(_banner_time - delta, 0.0)

	# Перерисовываем каждый кадр ради живых угловых факелов, покачивания монет и бликов
	queue_redraw()


func set_layout(pos: Vector2, view_scale: float, interactive: bool) -> void:
	_base_position = pos
	position = pos
	scale = Vector2(view_scale, view_scale)
	_is_interactive = interactive
	if not _is_interactive:
		_hovered_cell = Vector2i(-1, -1)
	queue_redraw()


func set_board_state(
	board_size: int,
	player_cell: Vector2i,
	player_piece: ChessRules.PieceType,
	valid_moves: Array[Vector2i],
	wall_cells: Array[Vector2i],
	coins: Array[CoinData],
	warning_cells: Array[Vector2i],
	warning_progress: float,
	is_game_over: bool,
	animate_move: bool = true
) -> void:
	var resized: bool = board_size != _board_size
	var moved: bool = player_cell != _player_cell
	var prev_pos: Vector2 = _player_visual_pos

	_board_size = board_size
	_recompute_board_metrics()
	_player_cell = player_cell
	_player_piece = player_piece
	_valid_moves = valid_moves.duplicate()
	_wall_cells = wall_cells.duplicate()
	_coins = coins.duplicate()
	_warning_cells = warning_cells.duplicate()
	_warning_progress = clampf(warning_progress, 0.0, 1.0)
	_is_game_over = is_game_over

	var target_pos: Vector2 = grid_to_local_center(_player_cell)
	if resized or not animate_move:
		if _move_tween != null and _move_tween.is_running():
			_move_tween.kill()
		_player_visual_pos = target_pos
	elif moved:
		_spawn_dash_afterimages(prev_pos, target_pos, _player_piece)
		if _move_tween != null and _move_tween.is_running():
			_move_tween.kill()
		_move_tween = create_tween()
		_move_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_move_tween.tween_method(_set_player_visual_pos, _player_visual_pos, target_pos, 0.10)
	elif _move_tween == null or not _move_tween.is_running():
		_player_visual_pos = target_pos

	queue_redraw()


func _spawn_dash_afterimages(from_pos: Vector2, to_pos: Vector2, piece: ChessRules.PieceType) -> void:
	var piece_col: Color = ChessRules.get_piece_color(piece)
	for step: int in range(3):
		var t: float = float(step) / 3.0
		var pos: Vector2 = from_pos.lerp(to_pos, t)
		var life: float = 0.12 + t * 0.06
		_afterimages.append({
			"pos": pos,
			"piece": piece,
			"color": piece_col,
			"life": life,
			"max_life": life,
		})


func set_warning_progress(progress: float) -> void:
	_warning_progress = clampf(progress, 0.0, 1.0)
	queue_redraw()


func set_artifact_and_buffs(artifact: ArtifactData, has_shield: bool, slow_active: bool, teleport_targeting: bool = false) -> void:
	_artifact = artifact
	_has_shield = has_shield
	_slow_active = slow_active
	_teleport_targeting = teleport_targeting
	queue_redraw()


func set_echo_preview(cells: Array[Vector2i]) -> void:
	_echo_preview_cells = cells.duplicate()
	queue_redraw()


func set_runner_state(is_runner: bool, pit_cells: Array[Vector2i], cliff_progress: float) -> void:
	_is_runner = is_runner
	_pit_cells = pit_cells.duplicate()
	_runner_cliff_progress = clampf(cliff_progress, 0.0, 1.0)
	queue_redraw()


func set_phantom_visuals(
	active: bool,
	cell: Vector2i,
	enemy_type: PhantomEnemy.EnemyType,
	attack_cells: Array[Vector2i],
	progress: float
) -> void:
	var was_active: bool = _phantom_active
	var prev_cell: Vector2i = _phantom_cell
	var prev_pos: Vector2 = _phantom_visual_pos

	_phantom_active = active
	_phantom_cell = cell
	_phantom_type = enemy_type
	_phantom_attack_cells = attack_cells.duplicate()
	_phantom_progress = clampf(progress, 0.0, 1.0)

	if not active:
		if _phantom_tween != null and _phantom_tween.is_running():
			_phantom_tween.kill()
		queue_redraw()
		return

	var target_pos: Vector2 = grid_to_local_center(_phantom_cell)
	if not was_active:
		if _phantom_tween != null and _phantom_tween.is_running():
			_phantom_tween.kill()
		_phantom_visual_pos = target_pos
	elif cell != prev_cell:
		_spawn_phantom_afterimages(prev_pos, target_pos, _phantom_type)
		if _phantom_tween != null and _phantom_tween.is_running():
			_phantom_tween.kill()
		_phantom_tween = create_tween()
		_phantom_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_phantom_tween.tween_method(_set_phantom_visual_pos, _phantom_visual_pos, target_pos, 0.14)
	elif _phantom_tween == null or not _phantom_tween.is_running():
		_phantom_visual_pos = target_pos
	queue_redraw()


func _set_phantom_visual_pos(pos: Vector2) -> void:
	_phantom_visual_pos = pos
	queue_redraw()


func _spawn_phantom_afterimages(from_pos: Vector2, to_pos: Vector2, enemy_type: PhantomEnemy.EnemyType) -> void:
	for step: int in range(3):
		var t: float = float(step) / 3.0
		var pos: Vector2 = from_pos.lerp(to_pos, t)
		var life: float = 0.16 + t * 0.06
		_phantom_afterimages.append({
			"pos": pos,
			"enemy_type": enemy_type,
			"life": life,
			"max_life": life,
		})


func spawn_obsidian_shards(cell: Vector2i, count: int = 18) -> void:
	var origin: Vector2 = grid_to_local_center(cell)
	for _i: int in range(count):
		var angle: float = _shake_rng.randf_range(0.0, TAU)
		var speed: float = _shake_rng.randf_range(45.0, 135.0)
		var life: float = _shake_rng.randf_range(0.32, 0.60)
		var is_crimson: bool = _shake_rng.randf() < 0.28
		var col: Color = Color(0.92, 0.18, 0.28, 1.0) if is_crimson else Color(0.14, 0.15, 0.20, 1.0)
		var rim: Color = Color(1.0, 0.60, 0.65, 1.0) if is_crimson else Color(0.55, 0.60, 0.72, 1.0)
		_shards.append({
			"pos": origin + Vector2(_shake_rng.randf_range(-6.0, 6.0), _shake_rng.randf_range(-6.0, 6.0)),
			"vel": Vector2(cos(angle) * speed, sin(angle) * speed - 48.0),
			"rot": _shake_rng.randf_range(0.0, TAU),
			"rot_speed": _shake_rng.randf_range(-10.0, 10.0),
			"size": _shake_rng.randf_range(2.6, 5.2),
			"color": col,
			"rim": rim,
			"life": life,
			"max_life": life,
		})
	queue_redraw()


func set_wave_visuals(
	path_cells: Array[Vector2i],
	next_cells: Array[Vector2i],
	burning_cells: Array[Vector2i],
	trail_cells: Array[Vector2i],
	direction: Vector2i
) -> void:
	_wave_path_cells = path_cells.duplicate()
	_wave_next_cells = next_cells.duplicate()
	_wave_burning_cells = burning_cells.duplicate()
	_wave_trail_cells = trail_cells.duplicate()
	_wave_direction = direction
	for bc: Vector2i in _wave_burning_cells:
		if _shake_rng.randf() < 0.45:
			spawn_sparks(bc, Color(1.0, 0.55, 0.20, 1.0), 2)
	queue_redraw()


func clear_wave_visuals() -> void:
	_wave_path_cells.clear()
	_wave_next_cells.clear()
	_wave_burning_cells.clear()
	_wave_trail_cells.clear()
	_wave_direction = Vector2i.ZERO
	queue_redraw()


func show_arena_banner(title: String, subtitle: String) -> void:
	_banner_title = title
	_banner_subtitle = subtitle
	_banner_duration = 1.5
	_banner_time = _banner_duration
	queue_redraw()


func clear_banner() -> void:
	_banner_time = 0.0
	queue_redraw()


func spawn_score_popup(cell: Vector2i, text: String, color: Color) -> void:
	_popups.append({
		"pos": grid_to_local_center(cell) + Vector2(0.0, -10.0),
		"text": text,
		"color": color,
		"life": 0.65,
		"max_life": 0.65,
	})
	queue_redraw()


func clear_popups() -> void:
	_popups.clear()
	_sparks.clear()
	_shards.clear()
	_afterimages.clear()
	_phantom_afterimages.clear()
	_shake_time = 0.0
	position = _base_position
	queue_redraw()


func trigger_shake(intensity: float, duration: float) -> void:
	_shake_intensity = intensity
	_shake_duration = duration
	_shake_time = duration


func trigger_transform_bounce() -> void:
	if _bounce_tween != null and _bounce_tween.is_running():
		_bounce_tween.kill()
	_piece_scale = 1.25
	queue_redraw()
	_bounce_tween = create_tween()
	_bounce_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_method(_set_piece_scale, 1.25, 1.0, 0.14)


func spawn_sparks(cell: Vector2i, color: Color, count: int = 12) -> void:
	var origin: Vector2 = grid_to_local_center(cell)
	for _i: int in range(count):
		var angle: float = _shake_rng.randf_range(0.0, TAU)
		var speed: float = _shake_rng.randf_range(35.0, 105.0)
		var life: float = _shake_rng.randf_range(0.24, 0.46)
		var spark_col: Color = color.lightened(_shake_rng.randf_range(0.0, 0.38))
		_sparks.append({
			"pos": origin,
			"vel": Vector2(cos(angle) * speed, sin(angle) * speed - 22.0),
			"color": spark_col,
			"size": 2.0 if _shake_rng.randf() < 0.6 else 3.0,
			"life": life,
			"max_life": life,
		})
	queue_redraw()


func flash_strike(cells: Array[Vector2i], keep_visible: bool = false) -> void:
	_strike_cells = cells.duplicate()
	if _strike_tween != null and _strike_tween.is_running():
		_strike_tween.kill()

	if _strike_cells.is_empty():
		_strike_alpha = 0.0
		queue_redraw()
		return

	_strike_alpha = 1.0
	for sc: Vector2i in _strike_cells:
		if _shake_rng.randf() < 0.35:
			spawn_sparks(sc, Color(1.0, 0.42, 0.22, 1.0), 3)
	queue_redraw()

	if not keep_visible:
		_strike_tween = create_tween()
		_strike_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_strike_tween.tween_method(_set_strike_alpha, 1.0, 0.0, 0.26)


func clear_strike() -> void:
	if _strike_tween != null and _strike_tween.is_running():
		_strike_tween.kill()
	_strike_cells.clear()
	_strike_alpha = 0.0
	queue_redraw()


func grid_to_local_pos(cell: Vector2i) -> Vector2:
	return _board_offset + Vector2(float(cell.x * TILE_SIZE), float(cell.y * TILE_SIZE))


func grid_to_local_center(cell: Vector2i) -> Vector2:
	return grid_to_local_pos(cell) + Vector2(TILE_SIZE * 0.5, TILE_SIZE * 0.5)


func local_to_grid(local_pos: Vector2) -> Vector2i:
	var rel: Vector2 = local_pos - _board_offset
	if rel.x < 0.0 or rel.y < 0.0:
		return Vector2i(-1, -1)
	if rel.x >= float(_board_pixel_size) or rel.y >= float(_board_pixel_size):
		return Vector2i(-1, -1)
	var gx: int = clampi(floori(rel.x / float(TILE_SIZE)), 0, _board_size - 1)
	var gy: int = clampi(floori(rel.y / float(TILE_SIZE)), 0, _board_size - 1)
	return Vector2i(gx, gy)


func _has_matching_coin_at(cell: Vector2i) -> bool:
	for coin: CoinData in _coins:
		if coin.cell == cell and (_player_piece == ChessRules.PieceType.QUEEN or coin.target_piece == _player_piece):
			return true
	return false


func _set_player_visual_pos(pos: Vector2) -> void:
	_player_visual_pos = pos
	queue_redraw()


func _set_piece_scale(val: float) -> void:
	_piece_scale = val
	queue_redraw()


func _set_strike_alpha(alpha: float) -> void:
	_strike_alpha = alpha
	if _strike_alpha <= 0.01:
		_strike_cells.clear()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _is_game_over or not _is_interactive:
		return

	if event is InputEventScreenTouch:
		var touch_event: InputEventScreenTouch = event as InputEventScreenTouch
		if touch_event.pressed:
			_last_touch_ms = Time.get_ticks_msec()
			if _hovered_cell != Vector2i(-1, -1):
				_hovered_cell = Vector2i(-1, -1)
				queue_redraw()
			var world_pos: Vector2 = get_canvas_transform().affine_inverse() * touch_event.position
			var tapped: Vector2i = local_to_grid(to_local(world_pos))
			if ChessRules.is_inside_board(tapped, _board_size):
				cell_clicked.emit(tapped)
				get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion:
		if Time.get_ticks_msec() - _last_touch_ms < 500:
			return
		var cell: Vector2i = local_to_grid(get_local_mouse_position())
		if cell != _hovered_cell:
			_hovered_cell = cell
			queue_redraw()
	elif event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if Time.get_ticks_msec() - _last_touch_ms < 120:
				return
			var clicked: Vector2i = local_to_grid(get_local_mouse_position())
			if ChessRules.is_inside_board(clicked, _board_size):
				cell_clicked.emit(clicked)


func _draw() -> void:
	var bx: float = _board_offset.x
	var by: float = _board_offset.y
	var bs: float = float(_board_pixel_size)

	# 1. Глубокая тень каменного алтаря + резная рамка с бронзовой окантовкой
	draw_rect(Rect2(bx - 5.0, by - 4.0, bs + 14.0, bs + 14.0), COLOR_ALTAR_SHADOW, true)
	draw_rect(Rect2(bx - 7.0, by - 7.0, bs + 14.0, bs + 14.0), COLOR_ALTAR_OUTER, true)
	draw_rect(Rect2(bx - 6.0, by - 6.0, bs + 12.0, bs + 12.0), COLOR_ALTAR_BEVEL, false, 2.0)
	var trim_col: Color = Color(0.78, 0.42, 1.0, 1.0) if _teleport_targeting else (Color(0.26, 0.88, 0.84, 1.0) if _slow_active else COLOR_ALTAR_GOLD)
	draw_rect(Rect2(bx - 4.0, by - 4.0, bs + 8.0, bs + 8.0), trim_col, false, 1.0)
	draw_rect(Rect2(bx - 2.0, by - 2.0, bs + 4.0, bs + 4.0), COLOR_ALTAR_INNER, true)

	# 2. Вариативные каменные плиты подземелья (+ дыры в полу и обрывающийся тыл в режиме «Забег»)
	for y: int in range(_board_size):
		for x: int in range(_board_size):
			var cell: Vector2i = Vector2i(x, y)
			var pos: Vector2 = grid_to_local_pos(cell)
			if _pit_cells.has(cell):
				# Бездна / провал в полу (перепрыгивает только Конь или Телепорт!)
				draw_rect(Rect2(pos.x, pos.y, float(TILE_SIZE), float(TILE_SIZE)), Color(0.025, 0.028, 0.042, 1.0), true)
				draw_rect(Rect2(pos.x, pos.y, float(TILE_SIZE), 5.0), Color(0.14, 0.16, 0.21, 1.0), true)
				draw_rect(Rect2(pos.x + 1.0, pos.y + 5.0, float(TILE_SIZE - 2), 3.0), Color(0.07, 0.08, 0.11, 1.0), true)
				draw_rect(Rect2(pos.x + 1.0, pos.y + 1.0, float(TILE_SIZE - 2), float(TILE_SIZE - 2)), Color(0.01, 0.01, 0.02, 0.9), false, 2.0)
				draw_line(pos + Vector2(6.0, 14.0), pos + Vector2(14.0, 22.0), Color(0.08, 0.09, 0.13, 0.7), 1.5)
				draw_line(pos + Vector2(24.0, 12.0), pos + Vector2(18.0, 24.0), Color(0.08, 0.09, 0.13, 0.7), 1.5)
				continue

			var draw_pos: Vector2 = pos
			var is_crumbling_row: bool = _is_runner and (y == _board_size - 1)
			if is_crumbling_row and _runner_cliff_progress > 0.50:
				var j: float = (_runner_cliff_progress - 0.50) * 3.0
				draw_pos.y += roundf(sin(_anim_time * 38.0 + float(x) * 1.7) * j)

			var variant: int = (x * 7 + y * 13 + x * y) % 3
			var is_light: bool = (x + y) % 2 == 0
			var tex_list: Array[Texture2D] = _tex_tiles_light if is_light else _tex_tiles_dark
			if not tex_list.is_empty():
				draw_texture_rect(tex_list[variant % tex_list.size()], Rect2(draw_pos.x, draw_pos.y, float(TILE_SIZE), float(TILE_SIZE)), false)

			if is_crumbling_row:
				var cliff_a: float = 0.12 + 0.38 * _runner_cliff_progress
				draw_rect(Rect2(draw_pos.x, draw_pos.y, float(TILE_SIZE), float(TILE_SIZE)), Color(0.84, 0.12, 0.18, cliff_a), true)
				draw_rect(Rect2(draw_pos.x, draw_pos.y + float(TILE_SIZE - 4), float(TILE_SIZE), 4.0), Color(0.02, 0.02, 0.035, 0.92), true)
				draw_line(draw_pos + Vector2(4.0, 22.0), draw_pos + Vector2(16.0, 28.0), Color(0.03, 0.03, 0.05, 0.85), 2.0)
				draw_line(draw_pos + Vector2(26.0, 18.0), draw_pos + Vector2(18.0, 29.0), Color(0.03, 0.03, 0.05, 0.85), 2.0)

	# 2б. Полоса прогресса обрыва под нижней гранью арены в «Забеге»
	if _is_runner:
		var cliff_bar_y: float = by + bs + 1.0
		draw_rect(Rect2(bx, cliff_bar_y, bs, 3.0), Color(0.06, 0.06, 0.09, 0.95), true)
		draw_rect(Rect2(bx, cliff_bar_y, roundf(bs * _runner_cliff_progress), 3.0), Color(0.92, 0.18, 0.24, 0.95), true)

	# 3. Падающие тени от каменных колонн на пол
	for wall_cell: Vector2i in _wall_cells:
		var wpos: Vector2 = grid_to_local_pos(wall_cell)
		draw_rect(Rect2(wpos.x + 5.0, wpos.y + 27.0, 26.0, 7.0), COLOR_CAST_SHADOW, true)

	# 4. Каменные колонны (2 варианта: с золотой руной и треснувший со мхом)
	for wall_cell: Vector2i in _wall_cells:
		var wpos: Vector2 = grid_to_local_pos(wall_cell)
		if not _tex_walls.is_empty():
			var w_var: int = (wall_cell.x * 5 + wall_cell.y * 11) % _tex_walls.size()
			draw_texture_rect(_tex_walls[w_var], Rect2(wpos.x, wpos.y, float(TILE_SIZE), float(TILE_SIZE)), false)

	# 5. Красные рунные ловушки (пиксельный сигил + зарядка + пульсация перед ударом)
	var inner_max: float = float(TILE_SIZE - 6)
	var charge_size: float = roundf(lerpf(4.0, inner_max, _warning_progress))
	var urgent_pulse: float = 1.0 if _warning_progress < 0.7 else (0.75 + 0.25 * sin(_anim_time * 24.0))

	for warn_cell: Vector2i in _warning_cells:
		var wpos: Vector2 = grid_to_local_pos(warn_cell)
		var center: Vector2 = grid_to_local_center(warn_cell)
		draw_rect(Rect2(wpos.x + 1.0, wpos.y + 1.0, float(TILE_SIZE - 2), float(TILE_SIZE - 2)), COLOR_WARNING_BG, true)
		var charge_col: Color = Color(
			COLOR_WARNING_CHARGE.r,
			COLOR_WARNING_CHARGE.g,
			COLOR_WARNING_CHARGE.b,
			COLOR_WARNING_CHARGE.a * (0.45 + 0.55 * _warning_progress) * urgent_pulse
		)
		draw_rect(
			Rect2(roundf(center.x - charge_size * 0.5), roundf(center.y - charge_size * 0.5), charge_size, charge_size),
			charge_col,
			true
		)
		if _tex_hazard_rune != null:
			var sigil_tint: Color = Color(1.0, 0.85 + 0.15 * _warning_progress, 0.85, (0.55 + 0.45 * _warning_progress) * urgent_pulse)
			draw_texture_rect(_tex_hazard_rune, Rect2(wpos.x, wpos.y, float(TILE_SIZE), float(TILE_SIZE)), false, sigil_tint)

	# 5а. Предпросмотр Эхо-удара (вторая волна со сдвигом на 1 клетку — янтарные уголки + "II")
	if not _echo_preview_cells.is_empty():
		var echo_a: float = 0.62 + 0.25 * sin(_anim_time * 8.0)
		var echo_col: Color = Color(0.92, 0.44, 0.08, echo_a)
		var echo_font: Font = _pixel_font if _pixel_font != null else ThemeDB.fallback_font
		for ecell: Vector2i in _echo_preview_cells:
			var epos: Vector2 = grid_to_local_pos(ecell)
			draw_rect(Rect2(epos.x + 2.0, epos.y + 2.0, 28.0, 28.0), Color(0.92, 0.48, 0.10, 0.18), true)
			_draw_corner_brackets(epos, 3.0, 5.0, echo_col)
			draw_string(echo_font, epos + Vector2(21.0, 12.0), "II", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.18, 0.08, 0.04, echo_a))
			draw_string(echo_font, epos + Vector2(20.0, 11.0), "II", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.88, 0.45, echo_a))

	# 5а2. Зона атаки Призрачной фигуры (багрово-пурпурная зарядка; блокируется стенами!)
	if _phantom_active and not _phantom_attack_cells.is_empty():
		var p_urgent: float = 1.0 if _phantom_progress < 0.7 else (0.72 + 0.28 * sin(_anim_time * 26.0))
		var p_charge: float = roundf(lerpf(4.0, float(TILE_SIZE - 8), _phantom_progress))
		var p_col_bg: Color = Color(0.76, 0.08, 0.34, 0.18)
		var p_col_fill: Color = Color(0.95, 0.16, 0.44, (0.22 + 0.34 * _phantom_progress) * p_urgent)
		var p_col_border: Color = Color(1.0, 0.32, 0.56, (0.50 + 0.45 * _phantom_progress) * p_urgent)
		for pcell: Vector2i in _phantom_attack_cells:
			var ppos: Vector2 = grid_to_local_pos(pcell)
			var pcenter: Vector2 = grid_to_local_center(pcell)
			draw_rect(Rect2(ppos.x + 1.0, ppos.y + 1.0, 30.0, 30.0), p_col_bg, true)
			draw_rect(
				Rect2(roundf(pcenter.x - p_charge * 0.5), roundf(pcenter.y - p_charge * 0.5), p_charge, p_charge),
				p_col_fill,
				true
			)
			draw_rect(Rect2(ppos.x + 2.0, ppos.y + 2.0, 28.0, 28.0), p_col_border, false, 1.0)
			if _phantom_type == PhantomEnemy.EnemyType.PAWN and pcell == _phantom_cell + Vector2i(0, -1):
				_draw_wave_chevron(pcenter, Vector2i(0, -1), Color(1.0, 0.80, 0.45, 0.95))

	# 5б. Волновая атака (путь волны -> остывающий след -> надвигающийся фронт -> горящая волна)
	for pcell: Vector2i in _wave_path_cells:
		var ppos: Vector2 = grid_to_local_pos(pcell)
		draw_rect(Rect2(ppos.x + 2.0, ppos.y + 2.0, 28.0, 28.0), Color(0.95, 0.36, 0.14, 0.14), true)
		draw_rect(Rect2(ppos.x + 2.0, ppos.y + 2.0, 28.0, 28.0), Color(1.0, 0.48, 0.20, 0.38), false, 1.0)
		_draw_wave_chevron(grid_to_local_center(pcell), _wave_direction, Color(1.0, 0.62, 0.25, 0.58))

	for tcell: Vector2i in _wave_trail_cells:
		var tpos: Vector2 = grid_to_local_pos(tcell)
		draw_rect(Rect2(tpos.x + 3.0, tpos.y + 3.0, 26.0, 26.0), Color(0.95, 0.32, 0.12, 0.22), true)

	var wave_pulse: float = 0.72 + 0.28 * sin(_anim_time * 18.0)
	for ncell: Vector2i in _wave_next_cells:
		var npos: Vector2 = grid_to_local_pos(ncell)
		draw_rect(Rect2(npos.x + 1.0, npos.y + 1.0, 30.0, 30.0), Color(0.96, 0.22, 0.16, 0.36 * wave_pulse), true)
		draw_rect(Rect2(npos.x + 1.0, npos.y + 1.0, 30.0, 30.0), Color(1.0, 0.58, 0.22, 0.92 * wave_pulse), false, 2.0)
		_draw_wave_chevron(grid_to_local_center(ncell), _wave_direction, Color(1.0, 0.88, 0.45, 0.95))

	for bcell: Vector2i in _wave_burning_cells:
		var bpos: Vector2 = grid_to_local_pos(bcell)
		draw_rect(Rect2(bpos.x + 1.0, bpos.y + 1.0, 30.0, 30.0), Color(0.98, 0.22, 0.16, 0.88), true)
		draw_rect(Rect2(bpos.x + 4.0, bpos.y + 4.0, 24.0, 24.0), Color(1.0, 0.56, 0.18, 0.92), true)
		draw_rect(Rect2(bpos.x + 9.0, bpos.y + 9.0, 14.0, 14.0), Color(1.0, 0.94, 0.68, 0.95), true)

	# 6. Тактические маркеры доступных ходов (пиксельные уголки в духе Into the Breach)
	if not _is_game_over:
		var pulse_px: float = 0.0 if sin(_anim_time * 5.0) < 0.0 else 1.0
		if _teleport_targeting:
			# Лёгкая фиолетовая вуаль остановленного времени
			draw_rect(Rect2(bx, by, bs, bs), Color(0.32, 0.12, 0.56, 0.14), true)
		for move_cell: Vector2i in _valid_moves:
			var mpos: Vector2 = grid_to_local_pos(move_cell)
			var has_matching_coin: bool = _has_matching_coin_at(move_cell)
			var has_artifact: bool = (_artifact != null and _artifact.cell == move_cell)
			var has_phantom: bool = (_phantom_active and _phantom_cell == move_cell)
			var is_danger: bool = _warning_cells.has(move_cell) or _wave_next_cells.has(move_cell) or _wave_burning_cells.has(move_cell) or (_phantom_active and _phantom_attack_cells.has(move_cell))

			if _teleport_targeting:
				var tp_fill: Color = Color(0.76, 0.36, 1.0, 0.22) if (has_matching_coin or has_phantom) else Color(0.68, 0.32, 0.96, 0.11)
				var tp_brk: Color = COLOR_COIN_TARGET_BRACKET if (has_matching_coin or has_phantom) else (COLOR_MOVE_DANGER if is_danger else Color(0.84, 0.52, 1.0, 0.86))
				if not is_danger:
					draw_rect(Rect2(mpos.x + 2.0, mpos.y + 2.0, 28.0, 28.0), tp_fill, true)
				_draw_corner_brackets(mpos, 3.0 + (pulse_px if (has_matching_coin or has_phantom) else 0.0), 5.0, tp_brk)
			elif has_phantom:
				# Призрака можно срубить этим ходом — яркая золотисто-алая цель!
				draw_rect(Rect2(mpos.x + 2.0, mpos.y + 2.0, 28.0, 28.0), Color(1.0, 0.82, 0.24, 0.24), true)
				_draw_corner_brackets(mpos, 1.0 + pulse_px, 7.0, Color(1.0, 0.88, 0.30, 0.98))
			elif has_matching_coin or has_artifact:
				if not is_danger:
					draw_rect(Rect2(mpos.x + 2.0, mpos.y + 2.0, 28.0, 28.0), COLOR_COIN_TARGET_FILL, true)
				var target_col: Color = ArtifactData.get_artifact_color(_artifact.artifact_type) if has_artifact else COLOR_COIN_TARGET_BRACKET
				_draw_corner_brackets(mpos, 2.0 + pulse_px, 6.0, target_col)
			else:
				if not is_danger:
					draw_rect(Rect2(mpos.x + 3.0, mpos.y + 3.0, 26.0, 26.0), COLOR_MOVE_FILL, true)
				var col: Color = COLOR_MOVE_DANGER if is_danger else COLOR_MOVE_BRACKET
				_draw_corner_brackets(mpos, 4.0, 4.0, col)
				var c: Vector2 = grid_to_local_center(move_cell)
				draw_rect(Rect2(c.x - 2.0, c.y - 2.0, 4.0, 4.0), col, true)

	# 7. Вспышка сработавшего огненно-рунного удара
	if _strike_alpha > 0.01:
		var s_outer: Color = Color(COLOR_STRIKE_FILL.r, COLOR_STRIKE_FILL.g, COLOR_STRIKE_FILL.b, COLOR_STRIKE_FILL.a * _strike_alpha)
		var s_mid: Color = Color(COLOR_STRIKE_MID.r, COLOR_STRIKE_MID.g, COLOR_STRIKE_MID.b, COLOR_STRIKE_MID.a * _strike_alpha)
		var s_core: Color = Color(COLOR_STRIKE_CORE.r, COLOR_STRIKE_CORE.g, COLOR_STRIKE_CORE.b, COLOR_STRIKE_CORE.a * _strike_alpha)
		for strike_cell: Vector2i in _strike_cells:
			var spos: Vector2 = grid_to_local_pos(strike_cell)
			draw_rect(Rect2(spos.x + 1.0, spos.y + 1.0, 30.0, 30.0), s_outer, true)
			draw_rect(Rect2(spos.x + 5.0, spos.y + 5.0, 22.0, 22.0), s_mid, true)
			draw_rect(Rect2(spos.x + 10.0, spos.y + 10.0, 12.0, 12.0), s_core, true)

	# 8. Золотая тактическая рамка под курсором
	if not _is_game_over and ChessRules.is_inside_board(_hovered_cell, _board_size) and not _wall_cells.has(_hovered_cell) and not _pit_cells.has(_hovered_cell):
		var hpos: Vector2 = grid_to_local_pos(_hovered_cell)
		draw_rect(Rect2(hpos.x + 1.0, hpos.y + 1.0, 30.0, 30.0), COLOR_HOVER_BORDER, false, 2.0)

	# 9. Рунные монеты с контактной тенью, аурой совпадения и живым бликом
	for coin: CoinData in _coins:
		var cpos: Vector2 = grid_to_local_pos(coin.cell)
		var phase_offset: float = float(coin.cell.x * 3 + coin.cell.y * 5)
		var bob: float = roundf(sin(_anim_time * 4.2 + phase_offset) * 1.5)
		var piece_color: Color = ChessRules.get_piece_color(coin.target_piece)

		# Контактная тень на полу под монетой
		var sh_w: float = 14.0 - bob
		draw_rect(Rect2(roundf(cpos.x + 16.0 - sh_w * 0.5), cpos.y + 24.0, sh_w, 4.0), COLOR_CAST_SHADOW, true)

		# Свечение, если текущая фигура может забрать эту монету (Ферзь забирает любые!)
		var can_pick: bool = (_player_piece == ChessRules.PieceType.QUEEN) or (coin.target_piece == _player_piece)
		if can_pick and not _is_game_over:
			var glow_col: Color = Color(1.0, 0.84, 0.28, 1.0) if _player_piece == ChessRules.PieceType.QUEEN else piece_color
			var glow_a: float = 0.22 + 0.12 * sin(_anim_time * 6.0)
			draw_rect(Rect2(cpos.x + 5.0, cpos.y + 5.0 + bob, 22.0, 22.0), Color(glow_col.r, glow_col.g, glow_col.b, glow_a), true)

		var coin_tex: Texture2D = _tex_coins.get(coin.target_piece) as Texture2D
		if coin_tex != null:
			draw_texture_rect(coin_tex, Rect2(cpos.x, cpos.y + bob, float(TILE_SIZE), float(TILE_SIZE)), false)

		# Пиксельный блик, пробегающий по медальону раз в ~2.4 сек
		var glint_t: float = fposmod(_anim_time + phase_offset * 0.4, 2.4)
		if glint_t < 0.24:
			var gx: float = cpos.x + 9.0 + roundf((glint_t / 0.24) * 12.0)
			var gy: float = cpos.y + 9.0 + bob + roundf((glint_t / 0.24) * 10.0)
			draw_rect(Rect2(gx, gy, 2.0, 2.0), Color(1.0, 1.0, 0.92, 0.85), true)

	# 9б. Редкий рунный артефакт (Щит / Песочные часы / Корона Ферзя)
	if _artifact != null:
		var apos: Vector2 = grid_to_local_pos(_artifact.cell)
		var abob: float = roundf(sin(_anim_time * 5.2) * 2.0)
		var acol: Color = ArtifactData.get_artifact_color(_artifact.artifact_type)
		var ash_w: float = 16.0 - abob
		draw_rect(Rect2(roundf(apos.x + 16.0 - ash_w * 0.5), apos.y + 25.0, ash_w, 4.0), COLOR_CAST_SHADOW, true)
		var aglow: float = 0.24 + 0.14 * sin(_anim_time * 7.0)
		draw_rect(Rect2(apos.x + 3.0, apos.y + 3.0 + abob, 26.0, 26.0), Color(acol.r, acol.g, acol.b, aglow), true)
		var atex: Texture2D = _tex_artifacts.get(_artifact.artifact_type) as Texture2D
		if atex != null:
			draw_texture_rect(atex, Rect2(apos.x, apos.y + abob, float(TILE_SIZE), float(TILE_SIZE)), false)
		var badge_font: Font = _pixel_font if _pixel_font != null else ThemeDB.fallback_font
		draw_rect(Rect2(apos.x + 20.0, apos.y + 19.0, 11.0, 12.0), Color(0.06, 0.06, 0.09, 0.92), true)
		draw_string(badge_font, apos + Vector2(23.0, 29.0), "%d" % _artifact.moves_left, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, acol)

	# 9в. Дымный шлейф рывка и сама Чёрная вражеская фигура (плавное движение!)
	for pghost: Dictionary in _phantom_afterimages:
		var pg_ratio: float = clampf(float(pghost["life"]) / float(pghost["max_life"]), 0.0, 1.0)
		var pg_tex: Texture2D = _tex_enemies.get(pghost["enemy_type"]) as Texture2D
		if pg_tex != null:
			var pg_pos: Vector2 = pghost["pos"] as Vector2
			draw_texture_rect(
				pg_tex,
				Rect2(roundf(pg_pos.x - 16.0), roundf(pg_pos.y - 16.0), float(TILE_SIZE), float(TILE_SIZE)),
				false,
				Color(0.18, 0.06, 0.12, pg_ratio * 0.45)
			)

	if _phantom_active and ChessRules.is_inside_board(_phantom_cell, _board_size):
		var ph_top_left: Vector2 = Vector2(roundf(_phantom_visual_pos.x - 16.0), roundf(_phantom_visual_pos.y - 16.0))
		var ph_bob: float = roundf(sin(_anim_time * 5.2) * 1.2)
		var ph_col: Color = PhantomEnemy.get_enemy_color(_phantom_type)
		var aura_a: float = 0.22 + 0.14 * sin(_anim_time * 8.5)
		draw_rect(Rect2(ph_top_left.x + 3.0, ph_top_left.y + 3.0, 26.0, 26.0), Color(ph_col.r, ph_col.g, ph_col.b, aura_a), true)
		var ph_tex: Texture2D = _tex_enemies.get(_phantom_type) as Texture2D
		if ph_tex != null:
			draw_texture_rect(ph_tex, Rect2(ph_top_left.x, ph_top_left.y + ph_bob - 1.0, float(TILE_SIZE), float(TILE_SIZE)), false)
		draw_rect(Rect2(ph_top_left.x + 4.0, ph_top_left.y + 27.0, 24.0, 3.0), Color(0.06, 0.05, 0.08, 0.92), true)
		draw_rect(Rect2(ph_top_left.x + 4.0, ph_top_left.y + 27.0, roundf(24.0 * _phantom_progress), 3.0), ph_col, true)

	# 10. Призрачный шлейф рывка игрока (afterimage)
	for ghost: Dictionary in _afterimages:
		var g_ratio: float = clampf(float(ghost["life"]) / float(ghost["max_life"]), 0.0, 1.0)
		var g_tex: Texture2D = _tex_pieces.get(ghost["piece"]) as Texture2D
		if g_tex != null:
			var g_pos: Vector2 = ghost["pos"] as Vector2
			var g_col: Color = ghost["color"] as Color
			var tint: Color = Color(g_col.r, g_col.g, g_col.b, g_ratio * 0.42)
			draw_texture_rect(g_tex, Rect2(roundf(g_pos.x - 16.0), roundf(g_pos.y - 16.0), float(TILE_SIZE), float(TILE_SIZE)), false, tint)

	# 11. Контактная тень + Аура баффов + Фигура игрока (с лёгким «дыханием» и отскоком)
	var idle_bob: float = 0.0 if _is_game_over else (0.0 if sin(_anim_time * 3.5) < 0.4 else -1.0)
	draw_rect(
		Rect2(roundf(_player_visual_pos.x - 10.0), roundf(_player_visual_pos.y + 11.0), 20.0, 4.0),
		Color(0.01, 0.01, 0.03, 0.48),
		true
	)
	if _player_piece == ChessRules.PieceType.QUEEN and not _is_game_over:
		var qglow: float = 0.25 + 0.14 * sin(_anim_time * 8.0)
		draw_rect(
			Rect2(roundf(_player_visual_pos.x - 15.0), roundf(_player_visual_pos.y - 15.0), 30.0, 30.0),
			Color(1.0, 0.84, 0.28, qglow),
			true
		)
	var piece_tex: Texture2D = _tex_pieces.get(_player_piece) as Texture2D
	if piece_tex != null:
		var draw_size: float = float(TILE_SIZE) * _piece_scale
		var top_left: Vector2 = Vector2(
			roundf(_player_visual_pos.x - draw_size * 0.5),
			roundf(_player_visual_pos.y - draw_size * 0.5 + idle_bob)
		)
		var tint: Color = Color(1.0, 0.32, 0.32, 1.0) if _is_game_over else Color.WHITE
		draw_texture_rect(piece_tex, Rect2(top_left.x, top_left.y, draw_size, draw_size), false, tint)
	if _has_shield and not _is_game_over:
		var sa: float = 0.72 + 0.25 * sin(_anim_time * 6.5)
		var scol: Color = Color(0.32, 0.86, 1.0, sa)
		_draw_corner_brackets(
			Vector2(roundf(_player_visual_pos.x - 16.0), roundf(_player_visual_pos.y - 16.0)),
			1.0,
			5.0,
			scol
		)

	# 12. 4 живые угловые жаровни на каменной оправе арены
	_draw_corner_brazier(Vector2(bx - 5.0, by - 5.0), 0.0)
	_draw_corner_brazier(Vector2(bx + bs + 5.0, by - 5.0), 1.7)
	_draw_corner_brazier(Vector2(bx - 5.0, by + bs + 5.0), 3.1)
	_draw_corner_brazier(Vector2(bx + bs + 5.0, by + bs + 5.0), 4.6)

	# 13. Искры-частицы и обсидиановые осколки срубленных врагов
	for sp: Dictionary in _sparks:
		var sp_ratio: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var sp_col: Color = sp["color"] as Color
		var draw_col: Color = Color(sp_col.r, sp_col.g, sp_col.b, sp_ratio)
		var sp_pos: Vector2 = sp["pos"] as Vector2
		var sp_size: float = float(sp["size"])
		draw_rect(Rect2(roundf(sp_pos.x - sp_size * 0.5), roundf(sp_pos.y - sp_size * 0.5), sp_size, sp_size), draw_col, true)

	for sh: Dictionary in _shards:
		var sh_ratio: float = clampf(float(sh["life"]) / float(sh["max_life"]), 0.0, 1.0)
		var pos_s: Vector2 = sh["pos"] as Vector2
		var sz_s: float = float(sh["size"])
		var ang: float = float(sh["rot"])
		var fill_c: Color = sh["color"] as Color
		var rim_c: Color = sh["rim"] as Color
		var pts: PackedVector2Array = PackedVector2Array([
			pos_s + Vector2(cos(ang) * sz_s, sin(ang) * sz_s),
			pos_s + Vector2(cos(ang + 2.1) * sz_s * 0.85, sin(ang + 2.1) * sz_s * 0.85),
			pos_s + Vector2(cos(ang + 4.2) * sz_s * 0.70, sin(ang + 4.2) * sz_s * 0.70),
		])
		draw_colored_polygon(pts, Color(fill_c.r, fill_c.g, fill_c.b, sh_ratio))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(rim_c.r, rim_c.g, rim_c.b, sh_ratio * 0.85), 1.0)

	# 14. Всплывающие очки
	var font: Font = _pixel_font if _pixel_font != null else ThemeDB.fallback_font
	var popup_font_size: int = 12 if _pixel_font != null else 13
	for popup: Dictionary in _popups:
		var life_ratio: float = clampf(float(popup["life"]) / float(popup["max_life"]), 0.0, 1.0)
		var base_color: Color = popup["color"] as Color
		var text_color: Color = Color(base_color.r, base_color.g, base_color.b, life_ratio)
		var shadow_color: Color = Color(0.0, 0.0, 0.0, life_ratio * 0.9)
		var pos: Vector2 = popup["pos"] as Vector2
		var label_text: String = String(popup["text"])
		draw_string(font, pos + Vector2(-43.0, 1.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, 88.0, popup_font_size, shadow_color)
		draw_string(font, pos + Vector2(-44.0, 0.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, 88.0, popup_font_size, text_color)

	# 15. Баннер расширения арены
	if _banner_time > 0.0:
		var alpha: float = clampf(_banner_time / 0.45, 0.0, 1.0)
		var bg_col: Color = Color(COLOR_BANNER_BG.r, COLOR_BANNER_BG.g, COLOR_BANNER_BG.b, COLOR_BANNER_BG.a * alpha)
		var accent_col: Color = Color(COLOR_BANNER_ACCENT.r, COLOR_BANNER_ACCENT.g, COLOR_BANNER_ACCENT.b, alpha)
		var sub_col: Color = Color(0.92, 0.90, 0.98, alpha)
		var banner_rect: Rect2 = Rect2(14.0, float(MAX_ARENA_PIXELS) * 0.5 - 32.0, float(MAX_ARENA_PIXELS) - 28.0, 64.0)
		draw_rect(banner_rect, bg_col, true)
		draw_rect(banner_rect, accent_col, false, 2.0)
		draw_string(
			font,
			Vector2(banner_rect.position.x, banner_rect.position.y + 28.0),
			_banner_title,
			HORIZONTAL_ALIGNMENT_CENTER,
			banner_rect.size.x,
			18 if _pixel_font != null else 18,
			accent_col
		)
		draw_string(
			font,
			Vector2(banner_rect.position.x, banner_rect.position.y + 50.0),
			_banner_subtitle,
			HORIZONTAL_ALIGNMENT_CENTER,
			banner_rect.size.x,
			12 if _pixel_font != null else 12,
			sub_col
		)


func _draw_corner_brackets(tile_pos: Vector2, inset: float, length: float, color: Color) -> void:
	var x0: float = tile_pos.x + inset
	var y0: float = tile_pos.y + inset
	var x1: float = tile_pos.x + float(TILE_SIZE) - inset
	var y1: float = tile_pos.y + float(TILE_SIZE) - inset
	var t: float = 2.0
	# Top-left
	draw_rect(Rect2(x0, y0, length, t), color, true)
	draw_rect(Rect2(x0, y0, t, length), color, true)
	# Top-right
	draw_rect(Rect2(x1 - length, y0, length, t), color, true)
	draw_rect(Rect2(x1 - t, y0, t, length), color, true)
	# Bottom-left
	draw_rect(Rect2(x0, y1 - t, length, t), color, true)
	draw_rect(Rect2(x0, y1 - length, t, length), color, true)
	# Bottom-right
	draw_rect(Rect2(x1 - length, y1 - t, length, t), color, true)
	draw_rect(Rect2(x1 - t, y1 - length, t, length), color, true)


func _draw_corner_brazier(center: Vector2, _seed_offset: float) -> void:
	# Кованые стальные уголки-заклепки мрачной каменной доски
	draw_rect(Rect2(center.x - 4.0, center.y - 4.0, 8.0, 8.0), Color(0.04, 0.045, 0.065, 1.0), true)
	draw_rect(Rect2(center.x - 3.0, center.y - 3.0, 6.0, 6.0), Color(0.32, 0.35, 0.43, 1.0), true)
	draw_rect(Rect2(center.x - 2.0, center.y - 2.0, 4.0, 4.0), Color(0.56, 0.60, 0.70, 1.0), true)
	draw_rect(Rect2(center.x - 1.0, center.y - 1.0, 2.0, 2.0), Color(0.84, 0.86, 0.92, 1.0), true)


func _draw_wave_chevron(center: Vector2, dir: Vector2i, col: Color) -> void:
	if dir == Vector2i(1, 0):
		draw_rect(Rect2(center.x - 2.0, center.y - 4.0, 2.0, 2.0), col, true)
		draw_rect(Rect2(center.x, center.y - 2.0, 2.0, 4.0), col, true)
		draw_rect(Rect2(center.x - 2.0, center.y + 2.0, 2.0, 2.0), col, true)
	elif dir == Vector2i(-1, 0):
		draw_rect(Rect2(center.x, center.y - 4.0, 2.0, 2.0), col, true)
		draw_rect(Rect2(center.x - 2.0, center.y - 2.0, 2.0, 4.0), col, true)
		draw_rect(Rect2(center.x, center.y + 2.0, 2.0, 2.0), col, true)
	elif dir == Vector2i(0, 1):
		draw_rect(Rect2(center.x - 4.0, center.y - 2.0, 2.0, 2.0), col, true)
		draw_rect(Rect2(center.x - 2.0, center.y, 4.0, 2.0), col, true)
		draw_rect(Rect2(center.x + 2.0, center.y - 2.0, 2.0, 2.0), col, true)
	elif dir == Vector2i(0, -1):
		draw_rect(Rect2(center.x - 4.0, center.y, 2.0, 2.0), col, true)
		draw_rect(Rect2(center.x - 2.0, center.y - 2.0, 4.0, 2.0), col, true)
		draw_rect(Rect2(center.x + 2.0, center.y, 2.0, 2.0), col, true)
	else:
		# Для диагональной и кольцевой волны — аккуратный ромб
		draw_rect(Rect2(center.x - 1.0, center.y - 3.0, 2.0, 6.0), col, true)
		draw_rect(Rect2(center.x - 3.0, center.y - 1.0, 6.0, 2.0), col, true)
