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
var _runner_world_scroll: int = 0
var _runner_next_walls: Array[Vector2i] = []
var _runner_next_pits: Array[Vector2i] = []
var _coins: Array[CoinData] = []
var _artifact: ArtifactData
var _has_shield: bool = false
var _shield_timer: float = 0.0
var _slow_active: bool = false
var _teleport_targeting: bool = false
var _fire_curse_active: bool = false
var _player_cooldown_ratio: float = 0.0

var _pvp_rival_active: bool = false
var _pvp_rival_alive: bool = true
var _pvp_player_alive: bool = true
var _pvp_rival_cell: Vector2i = Vector2i(-1, -1)
var _pvp_rival_piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
var _pvp_rival_shield: bool = false
var _pvp_rival_shield_timer: float = 0.0
var _pvp_rival_queen: bool = false
var _pvp_rival_cooldown_ratio: float = 0.0
var _pvp_rival_dash_offset: Vector2 = Vector2.ZERO
var _pvp_rival_tween: Tween
var _pvp_top_status_text: String = ""
var _pvp_top_status_color: Color = Color(0.78, 0.44, 1.0, 1.0)
var _base_view_scale: float = 1.0
var _current_skin: String = "classic"
var _current_board_theme: String = "dungeon"
var _warning_cells: Array[Vector2i] = []
var _warning_progress: float = 0.0
var _echo_preview_cells: Array[Vector2i] = []
var _phantom_active: bool = false
var _phantom_cell: Vector2i = Vector2i(-1, -1)
var _phantom_type: PhantomEnemy.EnemyType = PhantomEnemy.EnemyType.ROOK
var _phantom_attack_cells: Array[Vector2i] = []
var _phantom_progress: float = 0.0
var _phantom_hp: int = 1
var _phantom_max_hp: int = 1
var _king_phase: int = 0
var _king_special_cells: Array[Vector2i] = []
var _king_landing_cell: Vector2i = Vector2i(-1, -1)
var _king_landing_neighbors: Array[Vector2i] = []
var _king_wave_burning: Array[Vector2i] = []
var _king_wave_next: Array[Vector2i] = []
var _king_wave_trail: Array[Vector2i] = []
var _phantom_dash_offset: Vector2 = Vector2.ZERO
var _phantom_tween: Tween
var _phantom_afterimages: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _crumbs: Array[Dictionary] = []
var _crumb_accum: float = 0.0
var _wall_drop_timer: float = 0.0
const WALL_DROP_DURATION: float = 0.34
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

var _player_dash_offset: Vector2 = Vector2.ZERO
var _move_tween: Tween
var _piece_scale: float = 1.0
var _bounce_tween: Tween
var _strike_alpha: float = 0.0
var _strike_tween: Tween
var _popups: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _afterimages: Array[Dictionary] = []

var _clip_box: Control
var _world_drawer: Node2D
var _overlay_drawer: Node2D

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
	_setup_render_layers()
	_recompute_board_metrics()
	_redraw_all()


func _setup_render_layers() -> void:
	_clip_box = Control.new()
	_clip_box.name = "BoardClipBox"
	_clip_box.clip_contents = true
	_clip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip_box)

	_world_drawer = Node2D.new()
	_world_drawer.name = "WorldDrawer"
	_clip_box.add_child(_world_drawer)
	_world_drawer.draw.connect(_on_world_drawer_draw)

	_overlay_drawer = Node2D.new()
	_overlay_drawer.name = "OverlayDrawer"
	add_child(_overlay_drawer)
	_overlay_drawer.draw.connect(_on_overlay_drawer_draw)


func _redraw_all() -> void:
	if _world_drawer != null:
		_world_drawer.position = Vector2(0.0, _get_runner_scroll_px())
		_world_drawer.queue_redraw()
	if _overlay_drawer != null:
		_overlay_drawer.queue_redraw()
	queue_redraw()


func _get_runner_scroll_px() -> float:
	if not _is_runner:
		return 0.0
	return _runner_cliff_progress * float(TILE_SIZE)


func _cell_to_board_pos(cell: Vector2i) -> Vector2:
	return Vector2(float(cell.x * TILE_SIZE), float(cell.y * TILE_SIZE))


func _cell_to_board_center(cell: Vector2i) -> Vector2:
	return _cell_to_board_pos(cell) + Vector2(TILE_SIZE * 0.5, TILE_SIZE * 0.5)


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
	if ResourceLoader.exists("res://assets/sprites/artifact_fire.png"):
		_tex_artifacts[ArtifactData.ArtifactType.FIRE_CURSE] = load("res://assets/sprites/artifact_fire.png") as Texture2D

	_tex_enemies[PhantomEnemy.EnemyType.ROOK] = load("res://assets/sprites/enemy_rook.png") as Texture2D
	_tex_enemies[PhantomEnemy.EnemyType.BISHOP] = load("res://assets/sprites/enemy_bishop.png") as Texture2D
	_tex_enemies[PhantomEnemy.EnemyType.KNIGHT] = load("res://assets/sprites/enemy_knight.png") as Texture2D
	_tex_enemies[PhantomEnemy.EnemyType.PAWN] = load("res://assets/sprites/enemy_pawn.png") as Texture2D
	_tex_enemies[PhantomEnemy.EnemyType.QUEEN] = load("res://assets/sprites/enemy_queen.png") as Texture2D
	if ResourceLoader.exists("res://assets/sprites/enemy_king.png"):
		_tex_enemies[PhantomEnemy.EnemyType.KING] = load("res://assets/sprites/enemy_king.png") as Texture2D


func set_player_skin(skin_id: String) -> void:
	_current_skin = skin_id
	var piece_files: Dictionary = {
		ChessRules.PieceType.ROOK: "piece_rook.png",
		ChessRules.PieceType.BISHOP: "piece_bishop.png",
		ChessRules.PieceType.KNIGHT: "piece_knight.png",
		ChessRules.PieceType.QUEEN: "piece_queen.png",
	}
	for pt: ChessRules.PieceType in piece_files.keys():
		var fname: String = String(piece_files[pt])
		var path: String = "res://assets/sprites/" + fname if skin_id == "classic" else "res://assets/sprites/skins/%s/%s" % [skin_id, fname]
		if ResourceLoader.exists(path):
			_tex_pieces[pt] = load(path) as Texture2D
		else:
			_tex_pieces[pt] = load("res://assets/sprites/" + fname) as Texture2D
	_redraw_all()


func set_fire_curse_active(active: bool) -> void:
	_fire_curse_active = active
	_redraw_all()


func set_board_theme(theme_id: String) -> void:
	_current_board_theme = theme_id
	var base: String = "res://assets/sprites/" if theme_id == "dungeon" else "res://assets/sprites/boards/%s/" % theme_id
	_tex_tiles_light.clear()
	_tex_tiles_dark.clear()
	_tex_walls.clear()
	for v: int in range(3):
		var pl: String = base + ("tile_light_%d.png" % v)
		var pd: String = base + ("tile_dark_%d.png" % v)
		var tl: Texture2D = load(pl) as Texture2D if ResourceLoader.exists(pl) else load("res://assets/sprites/tile_light_%d.png" % v) as Texture2D
		var td: Texture2D = load(pd) as Texture2D if ResourceLoader.exists(pd) else load("res://assets/sprites/tile_dark_%d.png" % v) as Texture2D
		if tl != null:
			_tex_tiles_light.append(tl)
		if td != null:
			_tex_tiles_dark.append(td)
	for wv: int in range(2):
		var pw: String = base + ("wall_pillar_%d.png" % wv)
		var wt: Texture2D = load(pw) as Texture2D if ResourceLoader.exists(pw) else load("res://assets/sprites/wall_pillar_%d.png" % wv) as Texture2D
		if wt != null:
			_tex_walls.append(wt)
	_redraw_all()


func trigger_wall_drop_anim() -> void:
	_wall_drop_timer = WALL_DROP_DURATION
	for wc: Vector2i in _wall_cells:
		spawn_sparks(wc, Color(0.58, 0.62, 0.72, 1.0), 4)
	_redraw_all()

	if ResourceLoader.exists("res://assets/fonts/PixCyrillic.ttf"):
		_pixel_font = load("res://assets/fonts/PixCyrillic.ttf") as Font
	elif ResourceLoader.exists("res://assets/fonts/Philosopher-Bold.ttf"):
		_pixel_font = load("res://assets/fonts/Philosopher-Bold.ttf") as Font
	elif ResourceLoader.exists("res://assets/fonts/PressStart2P-Regular.ttf"):
		_pixel_font = load("res://assets/fonts/PressStart2P-Regular.ttf") as Font


func _recompute_board_metrics() -> void:
	_board_pixel_size = _board_size * TILE_SIZE
	var fit_scale: float = minf(1.0, float(MAX_ARENA_PIXELS) / float(maxi(_board_pixel_size, 1)))
	scale = Vector2(_base_view_scale * fit_scale, _base_view_scale * fit_scale)
	var pad: float = maxf(0.0, float(MAX_ARENA_PIXELS - _board_pixel_size) * 0.5)
	_board_offset = Vector2(floorf(pad), floorf(pad))
	if _clip_box != null:
		_clip_box.position = _board_offset
		_clip_box.size = Vector2(float(_board_pixel_size), float(_board_pixel_size))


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

	if _wall_drop_timer > 0.0:
		_wall_drop_timer = maxf(_wall_drop_timer - delta, 0.0)

	if _is_runner and not _is_game_over:
		var rate: float = lerpf(6.0, 22.0, _runner_cliff_progress)
		_crumb_accum += delta * rate
		while _crumb_accum >= 1.0:
			_crumb_accum -= 1.0
			var rx: float = _board_offset.x + _shake_rng.randf_range(3.0, float(_board_pixel_size) - 3.0)
			var ry: float = _board_offset.y + float(_board_pixel_size) - _shake_rng.randf_range(1.0, 6.0)
			var life: float = _shake_rng.randf_range(0.35, 0.72)
			var is_ember: bool = _shake_rng.randf() < 0.22
			_crumbs.append({
				"pos": Vector2(rx, ry),
				"vel": Vector2(_shake_rng.randf_range(-16.0, 16.0), _shake_rng.randf_range(12.0, 34.0)),
				"size": 2.0 if _shake_rng.randf() < 0.65 else 3.0,
				"color": Color(0.88, 0.28, 0.22, 1.0) if is_ember else Color(0.32, 0.36, 0.44, 1.0),
				"life": life,
				"max_life": life,
			})

	if not _crumbs.is_empty():
		var ci: int = _crumbs.size() - 1
		while ci >= 0:
			var cr: Dictionary = _crumbs[ci]
			cr["life"] = float(cr["life"]) - delta
			var cvel: Vector2 = cr["vel"] as Vector2
			cvel.y += 125.0 * delta
			cr["vel"] = cvel
			cr["pos"] = (cr["pos"] as Vector2) + cvel * delta
			if float(cr["life"]) <= 0.0:
				_crumbs.remove_at(ci)
			ci -= 1

	# На ПК при плавном скролле «Забега» обновляем подсветку клетки под неподвижным курсором
	if _is_runner and _is_interactive and not _is_game_over and (Time.get_ticks_msec() - _last_touch_ms >= 500):
		var m_cell: Vector2i = local_to_grid(get_local_mouse_position())
		if m_cell != _hovered_cell:
			_hovered_cell = m_cell

	# Перерисовываем каждый кадр ради плавного скролла, покачивания монет и бликов
	_redraw_all()


func set_layout(pos: Vector2, view_scale: float, interactive: bool) -> void:
	_base_position = pos
	_base_view_scale = view_scale
	position = pos
	_recompute_board_metrics()
	_is_interactive = interactive
	if not _is_interactive:
		_hovered_cell = Vector2i(-1, -1)
	_redraw_all()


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
	var prev_visual: Vector2 = _cell_to_board_center(_player_cell) + _player_dash_offset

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

	var target_center: Vector2 = _cell_to_board_center(_player_cell)
	if resized or not animate_move:
		if not (_is_runner and moved and not resized and _move_tween != null and _move_tween.is_running()):
			if _move_tween != null and _move_tween.is_running():
				_move_tween.kill()
			_player_dash_offset = Vector2.ZERO
	elif moved:
		_spawn_dash_afterimages(prev_visual, target_center, _player_piece)
		if _move_tween != null and _move_tween.is_running():
			_move_tween.kill()
		_player_dash_offset = prev_visual - target_center
		_move_tween = create_tween()
		_move_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_move_tween.tween_method(_set_player_dash_offset, _player_dash_offset, Vector2.ZERO, 0.10)
	elif _move_tween == null or not _move_tween.is_running():
		_player_dash_offset = Vector2.ZERO

	_redraw_all()


func _spawn_dash_afterimages(from_pos: Vector2, to_pos: Vector2, piece: ChessRules.PieceType) -> void:
	var piece_col: Color = ChessRules.get_piece_color(piece)
	var steps: int = 3
	var trail_col: Color = piece_col
	var base_life: float = 0.14
	var trail_style: String = _current_skin

	match _current_skin:
		"bone":
			steps = 3
			trail_col = Color(0.86, 0.74, 0.52, 1.0)
			base_life = 0.17
		"gilded":
			steps = 4
			trail_col = Color(1.0, 0.84, 0.28, 1.0)
			base_life = 0.20
		"moonstone":
			steps = 5
			trail_col = Color(0.45, 0.90, 1.0, 1.0)
			base_life = 0.24
		"silver":
			steps = 4
			trail_col = Color(0.68, 0.90, 1.0, 1.0)
			base_life = 0.16
		"alabaster":
			steps = 4
			trail_col = Color(0.84, 0.42, 1.0, 1.0)
			base_life = 0.22

	for step: int in range(steps):
		var t: float = float(step) / float(maxi(steps, 1))
		var pos: Vector2 = from_pos.lerp(to_pos, t)
		var life: float = base_life + t * 0.08
		_afterimages.append({
			"pos": pos,
			"piece": piece,
			"color": trail_col,
			"style": trail_style,
			"life": life,
			"max_life": life,
		})

	# Уникальные частицы остаточного следа и приземления для каждого скина!
	if _current_skin != "classic":
		_spawn_skin_trail_particles(from_pos, to_pos)


func _spawn_skin_trail_particles(from_pos: Vector2, to_pos: Vector2) -> void:
	var segs: int = 5 if _current_skin == "moonstone" or _current_skin == "alabaster" else 4
	for i: int in range(1, segs + 1):
		var t: float = float(i) / float(segs + 1)
		var p: Vector2 = from_pos.lerp(to_pos, t) + Vector2(_shake_rng.randf_range(-5.0, 5.0), _shake_rng.randf_range(-5.0, 5.0))
		var col: Color = Color.WHITE
		var vel: Vector2 = Vector2(_shake_rng.randf_range(-18.0, 18.0), _shake_rng.randf_range(-28.0, -6.0))
		var sz: float = 2.0
		var life: float = _shake_rng.randf_range(0.24, 0.44)
		match _current_skin:
			"bone":
				col = Color(0.38, 0.62, 0.32, 1.0) if (i % 2 == 0) else Color(0.84, 0.74, 0.54, 1.0)
				vel = Vector2(_shake_rng.randf_range(-16.0, 16.0), _shake_rng.randf_range(-12.0, 12.0))
			"gilded":
				col = Color(1.0, 0.90, 0.42, 1.0) if (i % 3 != 0) else Color(0.98, 0.24, 0.42, 1.0)
				sz = 2.0 if i % 2 == 0 else 3.0
			"moonstone":
				col = Color(0.75, 0.97, 1.0, 1.0) if (i % 2 == 0) else Color(0.32, 0.82, 1.0, 1.0)
				vel = Vector2(_shake_rng.randf_range(-12.0, 12.0), _shake_rng.randf_range(-34.0, -14.0))
				life = _shake_rng.randf_range(0.30, 0.54)
			"silver":
				col = Color(0.95, 0.98, 1.0, 1.0) if (i % 2 == 0) else Color(0.28, 0.78, 1.0, 1.0)
				vel = (to_pos - from_pos).normalized() * _shake_rng.randf_range(24.0, 56.0)
				life = _shake_rng.randf_range(0.16, 0.30)
			"alabaster":
				col = Color(0.92, 0.52, 1.0, 1.0) if (i % 2 == 0) else Color(0.68, 0.32, 0.98, 1.0)
				vel = Vector2(_shake_rng.randf_range(-16.0, 16.0), _shake_rng.randf_range(-32.0, -12.0))
				life = _shake_rng.randf_range(0.32, 0.52)
		_sparks.append({
			"pos": p,
			"vel": vel,
			"color": col,
			"size": sz,
			"life": life,
			"max_life": life,
		})


func get_skin_fx_color(fallback: Color) -> Color:
	match _current_skin:
		"bone":
			return Color(0.86, 0.76, 0.54, 1.0)
		"gilded":
			return Color(1.0, 0.84, 0.30, 1.0)
		"moonstone":
			return Color(0.48, 0.92, 1.0, 1.0)
		"silver":
			return Color(0.55, 0.86, 1.0, 1.0)
		"alabaster":
			return Color(0.86, 0.44, 1.0, 1.0)
	return fallback


func set_warning_progress(progress: float) -> void:
	_warning_progress = clampf(progress, 0.0, 1.0)
	_redraw_all()


func set_artifact_and_buffs(
	artifact: ArtifactData,
	has_shield: bool,
	slow_active: bool,
	teleport_targeting: bool = false,
	shield_timer: float = 0.0,
	player_cooldown_ratio: float = 0.0
) -> void:
	_artifact = artifact
	_has_shield = has_shield
	_shield_timer = shield_timer
	_slow_active = slow_active
	_teleport_targeting = teleport_targeting
	_player_cooldown_ratio = clampf(player_cooldown_ratio, 0.0, 1.0)
	_redraw_all()


func set_pvp_top_status(text: String, accent_color: Color = Color(0.78, 0.44, 1.0, 1.0)) -> void:
	_pvp_top_status_text = text
	_pvp_top_status_color = accent_color
	_redraw_all()


func set_pvp_rival(
	active: bool,
	cell: Vector2i,
	piece: ChessRules.PieceType,
	has_shield: bool = false,
	shield_timer: float = 0.0,
	queen_active: bool = false,
	cooldown_ratio: float = 0.0,
	rival_alive: bool = true,
	self_alive: bool = true
) -> void:
	var was_active: bool = _pvp_rival_active and _pvp_rival_alive
	var prev_cell: Vector2i = _pvp_rival_cell
	var prev_visual: Vector2 = _cell_to_board_center(_pvp_rival_cell) + _pvp_rival_dash_offset

	_pvp_rival_active = active
	_pvp_rival_alive = rival_alive if active else true
	_pvp_player_alive = self_alive if active else true
	_pvp_rival_cell = cell
	_pvp_rival_piece = piece
	_pvp_rival_shield = has_shield
	_pvp_rival_shield_timer = shield_timer
	_pvp_rival_queen = queen_active
	_pvp_rival_cooldown_ratio = clampf(cooldown_ratio, 0.0, 1.0)

	if not active or not _pvp_rival_alive:
		if _pvp_rival_tween != null and _pvp_rival_tween.is_running():
			_pvp_rival_tween.kill()
		_pvp_rival_dash_offset = Vector2.ZERO
		_redraw_all()
		return

	var target_center: Vector2 = _cell_to_board_center(_pvp_rival_cell)
	if not was_active:
		if _pvp_rival_tween != null and _pvp_rival_tween.is_running():
			_pvp_rival_tween.kill()
		_pvp_rival_dash_offset = Vector2.ZERO
	elif cell != prev_cell:
		var etype: PhantomEnemy.EnemyType = _piece_to_enemy_type(piece)
		_spawn_phantom_afterimages(prev_visual, target_center, etype)
		if _pvp_rival_tween != null and _pvp_rival_tween.is_running():
			_pvp_rival_tween.kill()
		_pvp_rival_dash_offset = prev_visual - target_center
		_pvp_rival_tween = create_tween()
		_pvp_rival_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_pvp_rival_tween.tween_method(_set_pvp_rival_dash_offset, _pvp_rival_dash_offset, Vector2.ZERO, 0.11)
	elif _pvp_rival_tween == null or not _pvp_rival_tween.is_running():
		_pvp_rival_dash_offset = Vector2.ZERO
	_redraw_all()


func _set_pvp_rival_dash_offset(offset: Vector2) -> void:
	_pvp_rival_dash_offset = offset
	_redraw_all()


static func _piece_to_enemy_type(piece: ChessRules.PieceType) -> PhantomEnemy.EnemyType:
	match piece:
		ChessRules.PieceType.BISHOP:
			return PhantomEnemy.EnemyType.BISHOP
		ChessRules.PieceType.KNIGHT:
			return PhantomEnemy.EnemyType.KNIGHT
		ChessRules.PieceType.QUEEN:
			return PhantomEnemy.EnemyType.QUEEN
	return PhantomEnemy.EnemyType.ROOK


func set_echo_preview(cells: Array[Vector2i]) -> void:
	_echo_preview_cells = cells.duplicate()
	_redraw_all()


func set_runner_state(
	is_runner: bool,
	pit_cells: Array[Vector2i],
	cliff_progress: float,
	world_scroll: int = -1,
	next_walls: Array[Vector2i] = [],
	next_pits: Array[Vector2i] = []
) -> void:
	var prev_scroll: int = _runner_world_scroll
	_is_runner = is_runner
	_pit_cells = pit_cells.duplicate()
	_runner_cliff_progress = clampf(cliff_progress, 0.0, 1.0)
	if not is_runner:
		_runner_world_scroll = 0
		_runner_next_walls.clear()
		_runner_next_pits.clear()
	else:
		if world_scroll >= 0:
			var delta_rows: int = world_scroll - prev_scroll
			_runner_world_scroll = world_scroll
			if delta_rows > 0 and delta_rows <= 4:
				_shift_world_fx_down(float(delta_rows * TILE_SIZE))
		_runner_next_walls = next_walls.duplicate()
		_runner_next_pits = next_pits.duplicate()
	_redraw_all()


func _shift_world_fx_down(dy: float) -> void:
	for sp: Dictionary in _sparks:
		sp["pos"] = (sp["pos"] as Vector2) + Vector2(0.0, dy)
	for sh: Dictionary in _shards:
		sh["pos"] = (sh["pos"] as Vector2) + Vector2(0.0, dy)
	for g: Dictionary in _afterimages:
		g["pos"] = (g["pos"] as Vector2) + Vector2(0.0, dy)
	for pg: Dictionary in _phantom_afterimages:
		pg["pos"] = (pg["pos"] as Vector2) + Vector2(0.0, dy)


func set_phantom_visuals(
	active: bool,
	cell: Vector2i,
	enemy_type: PhantomEnemy.EnemyType,
	attack_cells: Array[Vector2i],
	progress: float,
	hp: int = 1,
	max_hp: int = 1
) -> void:
	var was_active: bool = _phantom_active
	var prev_cell: Vector2i = _phantom_cell
	var prev_visual: Vector2 = _cell_to_board_center(_phantom_cell) + _phantom_dash_offset

	_phantom_active = active
	_phantom_cell = cell
	_phantom_type = enemy_type
	_phantom_attack_cells = attack_cells.duplicate()
	_phantom_progress = clampf(progress, 0.0, 1.0)
	_phantom_hp = hp
	_phantom_max_hp = maxi(max_hp, 1)

	if not active:
		if _phantom_tween != null and _phantom_tween.is_running():
			_phantom_tween.kill()
		_phantom_dash_offset = Vector2.ZERO
		_redraw_all()
		return

	var target_center: Vector2 = _cell_to_board_center(_phantom_cell)
	var is_runner_scroll_step: bool = _is_runner and was_active and (cell == prev_cell + Vector2i(0, 1))
	if not was_active:
		if _phantom_tween != null and _phantom_tween.is_running():
			_phantom_tween.kill()
		_phantom_dash_offset = Vector2.ZERO
	elif is_runner_scroll_step:
		# Плавный скролл дороги вниз — враг едет вместе с клеткой без ложного рывка!
		pass
	elif cell != prev_cell:
		_spawn_phantom_afterimages(prev_visual, target_center, _phantom_type)
		if _phantom_tween != null and _phantom_tween.is_running():
			_phantom_tween.kill()
		_phantom_dash_offset = prev_visual - target_center
		_phantom_tween = create_tween()
		_phantom_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_phantom_tween.tween_method(_set_phantom_dash_offset, _phantom_dash_offset, Vector2.ZERO, 0.14)
	elif _phantom_tween == null or not _phantom_tween.is_running():
		_phantom_dash_offset = Vector2.ZERO
	_redraw_all()


func _set_phantom_dash_offset(offset: Vector2) -> void:
	_phantom_dash_offset = offset
	_redraw_all()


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
	var origin: Vector2 = _cell_to_board_center(cell)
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
	_redraw_all()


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
	_redraw_all()


func clear_wave_visuals() -> void:
	_wave_path_cells.clear()
	_wave_next_cells.clear()
	_wave_burning_cells.clear()
	_wave_trail_cells.clear()
	_wave_direction = Vector2i.ZERO
	_redraw_all()


func set_king_special_visuals(
	phase: int,
	special_cells: Array[Vector2i],
	landing_cell: Vector2i,
	landing_neighbors: Array[Vector2i]
) -> void:
	_king_phase = phase
	_king_special_cells = special_cells.duplicate()
	_king_landing_cell = landing_cell
	_king_landing_neighbors = landing_neighbors.duplicate()
	_redraw_all()


func set_king_wave_visuals(
	burning: Array[Vector2i],
	next_cells: Array[Vector2i],
	trail: Array[Vector2i]
) -> void:
	_king_wave_burning = burning.duplicate()
	_king_wave_next = next_cells.duplicate()
	_king_wave_trail = trail.duplicate()
	for bc: Vector2i in _king_wave_burning:
		if _shake_rng.randf() < 0.65:
			spawn_sparks(bc, Color(1.0, 0.72, 0.22, 1.0), 3)
	_redraw_all()


func show_arena_banner(title: String, subtitle: String, duration: float = 1.5) -> void:
	_banner_title = title
	_banner_subtitle = subtitle
	_banner_duration = maxf(duration, 0.35)
	_banner_time = _banner_duration
	_redraw_all()


func clear_banner() -> void:
	_banner_time = 0.0
	_redraw_all()


func spawn_score_popup(cell: Vector2i, text: String, color: Color) -> void:
	_popups.append({
		"pos": grid_to_local_center(cell) + Vector2(0.0, -10.0),
		"text": text,
		"color": color,
		"life": 0.65,
		"max_life": 0.65,
	})
	_redraw_all()


func clear_popups() -> void:
	_popups.clear()
	_sparks.clear()
	_shards.clear()
	_crumbs.clear()
	_afterimages.clear()
	_phantom_afterimages.clear()
	_shake_time = 0.0
	position = _base_position
	_redraw_all()


func trigger_shake(intensity: float, duration: float) -> void:
	_shake_intensity = intensity
	_shake_duration = duration
	_shake_time = duration


func trigger_transform_bounce() -> void:
	if _bounce_tween != null and _bounce_tween.is_running():
		_bounce_tween.kill()
	_piece_scale = 1.25
	_redraw_all()
	_bounce_tween = create_tween()
	_bounce_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_method(_set_piece_scale, 1.25, 1.0, 0.14)


func spawn_sparks(cell: Vector2i, color: Color, count: int = 12) -> void:
	var origin: Vector2 = _cell_to_board_center(cell)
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
	_redraw_all()


func flash_strike(cells: Array[Vector2i], keep_visible: bool = false) -> void:
	_strike_cells = cells.duplicate()
	if _strike_tween != null and _strike_tween.is_running():
		_strike_tween.kill()

	if _strike_cells.is_empty():
		_strike_alpha = 0.0
		_redraw_all()
		return

	_strike_alpha = 1.0
	for sc: Vector2i in _strike_cells:
		if _shake_rng.randf() < 0.35:
			spawn_sparks(sc, Color(1.0, 0.42, 0.22, 1.0), 3)
	_redraw_all()

	if not keep_visible:
		_strike_tween = create_tween()
		_strike_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_strike_tween.tween_method(_set_strike_alpha, 1.0, 0.0, 0.26)


func clear_strike() -> void:
	if _strike_tween != null and _strike_tween.is_running():
		_strike_tween.kill()
	_strike_cells.clear()
	_strike_alpha = 0.0
	_redraw_all()


func grid_to_local_pos(cell: Vector2i) -> Vector2:
	return _board_offset + Vector2(float(cell.x * TILE_SIZE), float(cell.y * TILE_SIZE) + _get_runner_scroll_px())


func grid_to_local_center(cell: Vector2i) -> Vector2:
	return grid_to_local_pos(cell) + Vector2(TILE_SIZE * 0.5, TILE_SIZE * 0.5)


func local_to_grid(local_pos: Vector2) -> Vector2i:
	var rel: Vector2 = local_pos - _board_offset
	if rel.x < 0.0 or rel.y < 0.0:
		return Vector2i(-1, -1)
	if rel.x >= float(_board_pixel_size) or rel.y >= float(_board_pixel_size):
		return Vector2i(-1, -1)
	var gx: int = clampi(floori(rel.x / float(TILE_SIZE)), 0, _board_size - 1)
	var gy: int = floori((rel.y - _get_runner_scroll_px()) / float(TILE_SIZE))
	if gy < 0 or gy >= _board_size:
		return Vector2i(-1, -1)
	return Vector2i(gx, gy)


func _has_matching_coin_at(cell: Vector2i) -> bool:
	for coin: CoinData in _coins:
		if coin.cell == cell and (_player_piece == ChessRules.PieceType.QUEEN or coin.target_piece == _player_piece):
			return true
	return false


func _set_player_dash_offset(offset: Vector2) -> void:
	_player_dash_offset = offset
	_redraw_all()


func _set_piece_scale(val: float) -> void:
	_piece_scale = val
	_redraw_all()


func _set_strike_alpha(alpha: float) -> void:
	_strike_alpha = alpha
	if _strike_alpha <= 0.01:
		_strike_cells.clear()
	_redraw_all()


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

	# 1. Глубокая падающая тень каменного алтаря + резной бордюр из серых кирпичных блоков со мхом
	draw_rect(Rect2(bx - 8.0, by - 7.0, bs + 21.0, bs + 21.0), Color(0.012, 0.014, 0.022, 0.86), true)
	draw_rect(Rect2(bx - 10.0, by - 10.0, bs + 20.0, bs + 20.0), Color("#0d0f15"), true)

	_draw_stone_border_frame(bx, by, bs)

	# Внутренняя тонкая руническая окантовка (меняет цвет при Проклятии Огня / Замедлении / Телепорте или под тему доски)
	var trim_col: Color = _get_theme_trim_color()
	if _teleport_targeting:
		trim_col = Color(0.78, 0.42, 1.0, 1.0)
	elif _fire_curse_active:
		var fp: float = 0.72 + 0.28 * sin(_anim_time * 16.0)
		trim_col = Color(1.0, 0.34 * fp, 0.14, 1.0)
	elif _slow_active:
		trim_col = Color(0.28, 0.90, 0.84, 1.0)
	draw_rect(Rect2(bx - 3.0, by - 3.0, bs + 6.0, bs + 6.0), Color("#101218"), true)
	draw_rect(Rect2(bx - 2.0, by - 2.0, bs + 4.0, bs + 4.0), trim_col, false, 1.0)
	draw_rect(Rect2(bx - 1.0, by - 1.0, bs + 2.0, bs + 2.0), Color("#0b0d12"), true)

	# Полоса прогресса обрыва под нижней гранью арены в «Забеге»
	if _is_runner:
		var cliff_bar_y: float = by + bs + 3.0
		draw_rect(Rect2(bx, cliff_bar_y, bs, 3.0), Color(0.05, 0.055, 0.08, 0.96), true)
		draw_rect(Rect2(bx, cliff_bar_y, roundf(bs * _runner_cliff_progress), 3.0), Color(0.92, 0.18, 0.24, 0.96), true)


func _get_theme_trim_color() -> Color:
	match _current_board_theme:
		"obsidian": return Color("#a84624")
		"frost": return Color("#5ba6cc")
		"temple": return Color("#c79d42")
		"astral": return Color("#8f5cc7")
		"catacombs": return Color("#389c7f")
	return Color("#7a725c")


func _draw_stone_border_frame(bx: float, by: float, bs: float) -> void:
	var c_mortar: Color = Color("#101218")
	var c_shadow: Color = Color("#20242e")
	var c_mid: Color = Color("#343a47")
	var c_worn: Color = Color("#464e5e")
	var c_hi: Color = Color("#656e82")
	var c_moss_d: Color = Color("#1e331f")
	var c_moss_m: Color = Color("#365930")
	var c_moss_l: Color = Color("#548041")
	match _current_board_theme:
		"obsidian":
			c_mortar = Color("#0c090d")
			c_shadow = Color("#1c171e")
			c_mid = Color("#2d252e")
			c_worn = Color("#3f343d")
			c_hi = Color("#5c4d54")
			c_moss_d = Color("#6b160c")
			c_moss_m = Color("#cc3814")
			c_moss_l = Color("#ff7626")
		"frost":
			c_mortar = Color("#0a121c")
			c_shadow = Color("#19293b")
			c_mid = Color("#2c4661")
			c_worn = Color("#3f6282")
			c_hi = Color("#74a5cc")
			c_moss_d = Color("#2d6f9e")
			c_moss_m = Color("#5ec4eb")
			c_moss_l = Color("#dcf8ff")
		"temple":
			c_mortar = Color("#17110b")
			c_shadow = Color("#362819")
			c_mid = Color("#57432a")
			c_worn = Color("#755b3a")
			c_hi = Color("#a88959")
			c_moss_d = Color("#7a5414")
			c_moss_m = Color("#c99932")
			c_moss_l = Color("#ffe67a")
		"astral":
			c_mortar = Color("#0c0917")
			c_shadow = Color("#1b1430")
			c_mid = Color("#2e244f")
			c_worn = Color("#453773")
			c_hi = Color("#725ea8")
			c_moss_d = Color("#521e80")
			c_moss_m = Color("#a24be0")
			c_moss_l = Color("#edb5ff")
		"catacombs":
			c_mortar = Color("#081211")
			c_shadow = Color("#132624")
			c_mid = Color("#21403b")
			c_worn = Color("#305c54")
			c_hi = Color("#51877b")
			c_moss_d = Color("#134f3f")
			c_moss_m = Color("#26a882")
			c_moss_l = Color("#63ffd0")

	var seg_count: int = maxi(_board_size, 7)
	var seg_len: float = bs / float(seg_count)

	# Верхняя и нижняя каменные балки из сегментов
	for i: int in range(seg_count):
		var sx: float = bx + float(i) * seg_len
		var sw: float = seg_len
		# Верхний камень (y: by-9 .. by-3)
		var top_tone: Color = c_worn if (i % 3 == 0) else c_mid
		draw_rect(Rect2(sx + 1.0, by - 9.0, sw - 1.0, 6.0), top_tone, true)
		draw_rect(Rect2(sx + 1.0, by - 9.0, sw - 1.0, 1.0), c_hi, true)
		draw_rect(Rect2(sx + 1.0, by - 4.0, sw - 1.0, 1.0), c_shadow, true)
		draw_rect(Rect2(sx, by - 9.0, 1.0, 6.0), c_mortar, true)
		# Нижний камень (y: by+bs+3 .. by+bs+9)
		var bot_tone: Color = c_mid if (i % 2 == 0) else c_shadow.lerp(c_mid, 0.65)
		draw_rect(Rect2(sx + 1.0, by + bs + 3.0, sw - 1.0, 6.0), bot_tone, true)
		draw_rect(Rect2(sx + 1.0, by + bs + 3.0, sw - 1.0, 1.0), c_worn, true)
		draw_rect(Rect2(sx + 1.0, by + bs + 8.0, sw - 1.0, 1.0), c_shadow, true)
		draw_rect(Rect2(sx, by + bs + 3.0, 1.0, 6.0), c_mortar, true)

		# Небольшие трещины и пучки мха на отдельных камнях рамки
		if i == 1 or i == seg_count - 2:
			draw_rect(Rect2(sx + 3.0, by - 9.0, 4.0, 2.0), c_moss_m, true)
			draw_rect(Rect2(sx + 4.0, by - 9.0, 2.0, 1.0), c_moss_l, true)
			draw_rect(Rect2(sx + 2.0, by - 7.0, 2.0, 1.0), c_moss_d, true)
		if i == 2 or i == seg_count - 3:
			draw_rect(Rect2(sx + sw - 7.0, by + bs + 7.0, 4.0, 2.0), c_moss_m, true)
			draw_rect(Rect2(sx + sw - 6.0, by + bs + 7.0, 2.0, 1.0), c_moss_l, true)
		if i == 3:
			draw_line(Vector2(sx + 12.0, by - 9.0), Vector2(sx + 15.0, by - 5.0), c_mortar, 1.0)

	# Левая и правая каменные балки
	for i: int in range(seg_count):
		var sy: float = by + float(i) * seg_len
		var sh: float = seg_len
		# Левый камень (x: bx-9 .. bx-3)
		var l_tone: Color = c_worn if (i % 2 == 1) else c_mid
		draw_rect(Rect2(bx - 9.0, sy + 1.0, 6.0, sh - 1.0), l_tone, true)
		draw_rect(Rect2(bx - 9.0, sy + 1.0, 1.0, sh - 1.0), c_hi, true)
		draw_rect(Rect2(bx - 4.0, sy + 1.0, 1.0, sh - 1.0), c_shadow, true)
		draw_rect(Rect2(bx - 9.0, sy, 6.0, 1.0), c_mortar, true)
		# Правый камень (x: bx+bs+3 .. bx+bs+9)
		var r_tone: Color = c_mid if (i % 3 != 0) else c_shadow.lerp(c_mid, 0.7)
		draw_rect(Rect2(bx + bs + 3.0, sy + 1.0, 6.0, sh - 1.0), r_tone, true)
		draw_rect(Rect2(bx + bs + 3.0, sy + 1.0, 1.0, sh - 1.0), c_worn, true)
		draw_rect(Rect2(bx + bs + 8.0, sy + 1.0, 1.0, sh - 1.0), c_shadow, true)
		draw_rect(Rect2(bx + bs + 3.0, sy, 6.0, 1.0), c_mortar, true)

		if i == 2 or i == seg_count - 2:
			draw_rect(Rect2(bx - 9.0, sy + 5.0, 2.0, 4.0), c_moss_m, true)
			draw_rect(Rect2(bx - 9.0, sy + 6.0, 1.0, 2.0), c_moss_l, true)
		if i == 1 or i == seg_count - 3:
			draw_rect(Rect2(bx + bs + 7.0, sy + sh - 8.0, 2.0, 4.0), c_moss_m, true)
			draw_rect(Rect2(bx + bs + 6.0, sy + sh - 7.0, 1.0, 2.0), c_moss_d, true)

	# Угловые опорные камни (10x10)
	for corner: Vector2 in [
		Vector2(bx - 9.0, by - 9.0),
		Vector2(bx + bs + 3.0, by - 9.0),
		Vector2(bx - 9.0, by + bs + 3.0),
		Vector2(bx + bs + 3.0, by + bs + 3.0),
	]:
		draw_rect(Rect2(corner.x, corner.y, 6.0, 6.0), c_worn, true)
		draw_rect(Rect2(corner.x, corner.y, 6.0, 1.0), c_hi, true)
		draw_rect(Rect2(corner.x, corner.y, 1.0, 6.0), c_hi, true)
		draw_rect(Rect2(corner.x, corner.y + 5.0, 6.0, 1.0), c_shadow, true)
		draw_rect(Rect2(corner.x + 5.0, corner.y, 1.0, 6.0), c_shadow, true)


func _on_world_drawer_draw() -> void:
	var d: Node2D = _world_drawer
	if d == null:
		return
	var bs: float = float(_board_pixel_size)
	var world_scroll_offset: int = _runner_world_scroll if _is_runner else 0

	# 2. Вариативные каменные плиты (+ предзагруженный верхний ряд y = -1 для бесшовного въезда!)
	var start_y: int = -1 if _is_runner else 0
	for y: int in range(start_y, _board_size):
		for x: int in range(_board_size):
			var cell: Vector2i = Vector2i(x, y)
			var pos: Vector2 = _cell_to_board_pos(cell)
			var is_lookahead: bool = (y == -1)
			var is_pit: bool = _runner_next_pits.has(Vector2i(x, 0)) if is_lookahead else _pit_cells.has(cell)

			if is_pit:
				# Детализированный провал в подземелье: слоистая кирпичная стенка, сколы и свисающий мох!
				var p_wy: int = y - world_scroll_offset
				d.draw_rect(Rect2(pos.x, pos.y, float(TILE_SIZE), float(TILE_SIZE)), Color("#05060a"), true)
				# Верхний срез кладки, уходящий в темноту провала (2 курса кирпича)
				d.draw_rect(Rect2(pos.x, pos.y, float(TILE_SIZE), 5.0), Color("#252a35"), true)
				d.draw_rect(Rect2(pos.x, pos.y, float(TILE_SIZE), 1.0), Color("#464e5e"), true)
				d.draw_rect(Rect2(pos.x, pos.y + 4.0, float(TILE_SIZE), 1.0), Color("#0d0f15"), true)
				d.draw_rect(Rect2(pos.x + 10.0, pos.y + 1.0, 1.0, 4.0), Color("#0d0f15"), true)
				d.draw_rect(Rect2(pos.x + 22.0, pos.y + 1.0, 1.0, 4.0), Color("#0d0f15"), true)
				d.draw_rect(Rect2(pos.x, pos.y + 5.0, float(TILE_SIZE), 4.0), Color("#14171f"), true)
				d.draw_rect(Rect2(pos.x + 15.0, pos.y + 5.0, 1.0, 4.0), Color("#08090d"), true)
				d.draw_rect(Rect2(pos.x, pos.y + 9.0, float(TILE_SIZE), 3.0), Color("#0a0c11"), true)
				# Боковые обломки стен провала
				d.draw_rect(Rect2(pos.x, pos.y, 2.0, float(TILE_SIZE)), Color("#11141c"), true)
				d.draw_rect(Rect2(pos.x + 30.0, pos.y, 2.0, float(TILE_SIZE)), Color("#0d0f16"), true)
				d.draw_rect(Rect2(pos.x, pos.y + 30.0, float(TILE_SIZE), 2.0), Color("#0a0c12"), true)
				# Свисающая прядь мха в провал на части ям
				if posmod(x * 7 + p_wy * 11, 3) == 0:
					d.draw_rect(Rect2(pos.x + 6.0, pos.y + 2.0, 3.0, 5.0), Color("#2c4a2a"), true)
					d.draw_rect(Rect2(pos.x + 7.0, pos.y + 7.0, 2.0, 3.0), Color("#1e331f"), true)
					d.draw_rect(Rect2(pos.x + 7.0, pos.y + 2.0, 1.0, 2.0), Color("#4c783d"), true)
				continue

			var draw_pos: Vector2 = pos
			var is_crumbling_row: bool = _is_runner and (y == _board_size - 1)
			if is_crumbling_row and _runner_cliff_progress > 0.55:
				var j: float = (_runner_cliff_progress - 0.55) * 2.2
				draw_pos.x += sin(_anim_time * 36.0 + float(x) * 1.7) * j

			var wy: int = y - world_scroll_offset
			var variant: int = posmod(x * 7 + wy * 13 + x * wy, 3)
			var is_light: bool = posmod(x + wy, 2) == 0
			var tex_list: Array[Texture2D] = _tex_tiles_light if is_light else _tex_tiles_dark
			if not tex_list.is_empty():
				d.draw_texture_rect(tex_list[variant % tex_list.size()], Rect2(draw_pos.x, draw_pos.y, float(TILE_SIZE), float(TILE_SIZE)), false)

			if is_crumbling_row:
				var cliff_a: float = 0.14 + 0.40 * _runner_cliff_progress
				d.draw_rect(Rect2(draw_pos.x, draw_pos.y, float(TILE_SIZE), float(TILE_SIZE)), Color(0.84, 0.12, 0.18, cliff_a), true)
				d.draw_rect(Rect2(draw_pos.x, draw_pos.y + float(TILE_SIZE - 4), float(TILE_SIZE), 4.0), Color(0.02, 0.02, 0.035, 0.92), true)
				d.draw_line(draw_pos + Vector2(4.0, 22.0), draw_pos + Vector2(16.0, 28.0), Color(0.03, 0.03, 0.05, 0.85), 2.0)
				d.draw_line(draw_pos + Vector2(26.0, 18.0), draw_pos + Vector2(18.0, 29.0), Color(0.03, 0.03, 0.05, 0.85), 2.0)

	# 3. Падающие тени от каменных колонн на пол (+ предзагруженный ряд y = -1)
	if _is_runner:
		for nw: Vector2i in _runner_next_walls:
			var nw_pos: Vector2 = _cell_to_board_pos(Vector2i(nw.x, -1))
			d.draw_rect(Rect2(nw_pos.x + 5.0, nw_pos.y + 27.0, 26.0, 7.0), COLOR_CAST_SHADOW, true)
	for wall_cell: Vector2i in _wall_cells:
		var wpos: Vector2 = _cell_to_board_pos(wall_cell)
		d.draw_rect(Rect2(wpos.x + 5.0, wpos.y + 27.0, 26.0, 7.0), COLOR_CAST_SHADOW, true)

	# 4. Каменные колонны (стабильная вариация по world_y — без мерцания при скролле!)
	if not _tex_walls.is_empty():
		if _is_runner:
			for nw: Vector2i in _runner_next_walls:
				var nw_pos: Vector2 = _cell_to_board_pos(Vector2i(nw.x, -1))
				var n_wy: int = -1 - world_scroll_offset
				var nw_var: int = posmod(nw.x * 5 + n_wy * 11, _tex_walls.size())
				d.draw_texture_rect(_tex_walls[nw_var], Rect2(nw_pos.x, nw_pos.y, float(TILE_SIZE), float(TILE_SIZE)), false)
		for wall_cell: Vector2i in _wall_cells:
			var wpos: Vector2 = _cell_to_board_pos(wall_cell)
			var w_wy: int = wall_cell.y - world_scroll_offset
			var w_var: int = posmod(wall_cell.x * 5 + w_wy * 11, _tex_walls.size())
			var drop_y: float = 0.0
			if _wall_drop_timer > 0.0:
				var stagger: float = float((wall_cell.x + wall_cell.y) % 5) * 0.03
				var local_t: float = clampf(1.0 - ((_wall_drop_timer - stagger) / maxf(WALL_DROP_DURATION - stagger, 0.05)), 0.0, 1.0)
				drop_y = -24.0 * pow(1.0 - local_t, 2.0)
			d.draw_texture_rect(_tex_walls[w_var], Rect2(wpos.x, wpos.y + drop_y, float(TILE_SIZE), float(TILE_SIZE)), false)

	# 5. Красные рунные ловушки (пиксельный сигил + зарядка + пульсация перед ударом)
	var inner_max: float = float(TILE_SIZE - 6)
	var charge_size: float = roundf(lerpf(4.0, inner_max, _warning_progress))
	var urgent_pulse: float = 1.0 if _warning_progress < 0.7 else (0.75 + 0.25 * sin(_anim_time * 24.0))

	for warn_cell: Vector2i in _warning_cells:
		var wpos: Vector2 = _cell_to_board_pos(warn_cell)
		var center: Vector2 = _cell_to_board_center(warn_cell)
		d.draw_rect(Rect2(wpos.x + 1.0, wpos.y + 1.0, float(TILE_SIZE - 2), float(TILE_SIZE - 2)), COLOR_WARNING_BG, true)
		var charge_col: Color = Color(
			COLOR_WARNING_CHARGE.r,
			COLOR_WARNING_CHARGE.g,
			COLOR_WARNING_CHARGE.b,
			COLOR_WARNING_CHARGE.a * (0.45 + 0.55 * _warning_progress) * urgent_pulse
		)
		d.draw_rect(
			Rect2(roundf(center.x - charge_size * 0.5), roundf(center.y - charge_size * 0.5), charge_size, charge_size),
			charge_col,
			true
		)
		if _tex_hazard_rune != null:
			var sigil_tint: Color = Color(1.0, 0.85 + 0.15 * _warning_progress, 0.85, (0.55 + 0.45 * _warning_progress) * urgent_pulse)
			d.draw_texture_rect(_tex_hazard_rune, Rect2(wpos.x, wpos.y, float(TILE_SIZE), float(TILE_SIZE)), false, sigil_tint)

	# 5а. Предпросмотр Эхо-удара (вторая волна со сдвигом на 1 клетку — янтарные уголки + "II")
	if not _echo_preview_cells.is_empty():
		var echo_a: float = 0.62 + 0.25 * sin(_anim_time * 8.0)
		var echo_col: Color = Color(0.92, 0.44, 0.08, echo_a)
		var echo_font: Font = _pixel_font if _pixel_font != null else ThemeDB.fallback_font
		for ecell: Vector2i in _echo_preview_cells:
			var epos: Vector2 = _cell_to_board_pos(ecell)
			d.draw_rect(Rect2(epos.x + 2.0, epos.y + 2.0, 28.0, 28.0), Color(0.92, 0.48, 0.10, 0.18), true)
			_draw_corner_brackets(d, epos, 3.0, 5.0, echo_col)
			d.draw_string(echo_font, epos + Vector2(21.0, 12.0), "II", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.18, 0.08, 0.04, echo_a))
			d.draw_string(echo_font, epos + Vector2(20.0, 11.0), "II", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.88, 0.45, echo_a))

	# 5а2. Зона атаки Призрачной фигуры (багрово-пурпурная зарядка; для усиленной атаки Короля — атакующие руны + метка приземления!)
	if _phantom_active and _phantom_type == PhantomEnemy.EnemyType.KING and _king_phase == 1:
		var ks_urgent: float = 1.0 if _phantom_progress < 0.65 else (0.72 + 0.28 * sin(_anim_time * 26.0))
		var ks_charge: float = roundf(lerpf(6.0, float(TILE_SIZE - 6), _phantom_progress))
		for kcell: Vector2i in _king_special_cells:
			var kpos: Vector2 = _cell_to_board_pos(kcell)
			var kcenter: Vector2 = _cell_to_board_center(kcell)
			d.draw_rect(Rect2(kpos.x + 1.0, kpos.y + 1.0, 30.0, 30.0), Color(0.86, 0.14, 0.18, 0.26), true)
			d.draw_rect(
				Rect2(roundf(kcenter.x - ks_charge * 0.5), roundf(kcenter.y - ks_charge * 0.5), ks_charge, ks_charge),
				Color(1.0, 0.28, 0.16, (0.28 + 0.36 * _phantom_progress) * ks_urgent),
				true
			)
			if _tex_hazard_rune != null:
				d.draw_texture_rect(
					_tex_hazard_rune,
					Rect2(kpos.x, kpos.y, float(TILE_SIZE), float(TILE_SIZE)),
					false,
					Color(1.0, 0.84, 0.42, (0.65 + 0.35 * _phantom_progress) * ks_urgent)
				)
			d.draw_rect(Rect2(kpos.x + 1.0, kpos.y + 1.0, 30.0, 30.0), Color(1.0, 0.66, 0.22, 0.90 * ks_urgent), false, 1.0)

		# Предпросмотр волновой атаки по соседним клеткам от точки приземления Короля!
		var wave_prev_a: float = 0.62 + 0.32 * sin(_anim_time * 16.0)
		for ncell: Vector2i in _king_landing_neighbors:
			var npos: Vector2 = _cell_to_board_pos(ncell)
			var dir_v: Vector2i = ncell - _king_landing_cell
			d.draw_rect(Rect2(npos.x + 2.0, npos.y + 2.0, 28.0, 28.0), Color(1.0, 0.52, 0.14, 0.22 * wave_prev_a), true)
			_draw_corner_brackets(d, npos, 3.0, 5.0, Color(1.0, 0.78, 0.24, wave_prev_a))
			_draw_wave_chevron(d, _cell_to_board_center(ncell), dir_v, Color(1.0, 0.92, 0.52, wave_prev_a))

		# Яркий золотой прицел-метка точки приземления Чёрного Короля!
		if ChessRules.is_inside_board(_king_landing_cell, _board_size):
			var lpos: Vector2 = _cell_to_board_pos(_king_landing_cell)
			var lc: Vector2 = _cell_to_board_center(_king_landing_cell)
			var lp: float = 0.75 + 0.25 * sin(_anim_time * 20.0)
			d.draw_rect(Rect2(lpos.x + 2.0, lpos.y + 2.0, 28.0, 28.0), Color(1.0, 0.84, 0.24, 0.30 * lp), true)
			_draw_corner_brackets(d, lpos, 1.0, 7.0, Color(1.0, 0.92, 0.42, lp))
			d.draw_rect(Rect2(lc.x - 5.0, lc.y - 1.0, 10.0, 2.0), Color(1.0, 0.96, 0.65, lp), true)
			d.draw_rect(Rect2(lc.x - 1.0, lc.y - 5.0, 2.0, 10.0), Color(1.0, 0.96, 0.65, lp), true)
	elif _phantom_active:
		# Настоящие шахматные угрозы (без «лазерных лучей»):
		# - Контролируемые клетки отмечены аккуратными тактическими уголками угрозы.
		# - Если игрок стоит под боем ("ШАХ"), на клетке игрока мигает прицел взятия + пунктирная линия атаки!
		var player_in_check: bool = (not _is_game_over) and _phantom_attack_cells.has(_player_cell)
		var check_pulse: float = 0.65 + 0.35 * sin(_anim_time * (18.0 if _phantom_progress > 0.6 else 10.0))

		if _phantom_type == PhantomEnemy.EnemyType.PAWN and not _is_game_over:
			var march_cell: Vector2i = _phantom_cell + Vector2i(0, -1)
			if ChessRules.is_inside_board(march_cell, _board_size) and not _wall_cells.has(march_cell) and march_cell != _player_cell:
				_draw_wave_chevron(d, _cell_to_board_center(march_cell), Vector2i(0, -1), Color(1.0, 0.78, 0.42, 0.72))

		for pcell: Vector2i in _phantom_attack_cells:
			var ppos: Vector2 = _cell_to_board_pos(pcell)
			if pcell == _player_cell and player_in_check:
				var danger_a: float = (0.28 + 0.34 * _phantom_progress) * check_pulse
				d.draw_rect(Rect2(ppos.x + 1.0, ppos.y + 1.0, 30.0, 30.0), Color(0.96, 0.12, 0.24, danger_a), true)
				d.draw_rect(Rect2(ppos.x + 1.0, ppos.y + 1.0, 30.0, 30.0), Color(1.0, 0.28, 0.34, 0.96 * check_pulse), false, 2.0)
				_draw_corner_brackets(d, ppos, 3.0, 6.0, Color(1.0, 0.84, 0.36, 0.95 * check_pulse))
			else:
				d.draw_rect(Rect2(ppos.x + 2.0, ppos.y + 2.0, 28.0, 28.0), Color(0.76, 0.12, 0.26, 0.10), true)
				var pip_col: Color = Color(0.96, 0.30, 0.42, 0.46 + 0.22 * _phantom_progress)
				d.draw_rect(Rect2(ppos.x + 3.0, ppos.y + 3.0, 2.0, 2.0), pip_col, true)
				d.draw_rect(Rect2(ppos.x + 27.0, ppos.y + 3.0, 2.0, 2.0), pip_col, true)
				d.draw_rect(Rect2(ppos.x + 3.0, ppos.y + 27.0, 2.0, 2.0), pip_col, true)
				d.draw_rect(Rect2(ppos.x + 27.0, ppos.y + 27.0, 2.0, 2.0), pip_col, true)

		if player_in_check:
			var from_pt: Vector2 = _cell_to_board_center(_phantom_cell) + _phantom_dash_offset
			var to_pt: Vector2 = _cell_to_board_center(_player_cell)
			var dist_px: float = from_pt.distance_to(to_pt)
			var dot_count: int = clampi(int(dist_px / 9.0), 3, 24)
			var line_col: Color = Color(1.0, 0.32, 0.36, (0.55 + 0.40 * _phantom_progress) * check_pulse)
			for di: int in range(1, dot_count):
				var t: float = float(di) / float(dot_count)
				var pt: Vector2 = from_pt.lerp(to_pt, t)
				d.draw_rect(Rect2(roundf(pt.x - 1.5), roundf(pt.y - 1.5), 3.0, 3.0), line_col, true)

	# 5а3. Ударная волна приземления Чёрного Короля по соседним клеткам
	for kt: Vector2i in _king_wave_trail:
		var ktpos: Vector2 = _cell_to_board_pos(kt)
		d.draw_rect(Rect2(ktpos.x + 3.0, ktpos.y + 3.0, 26.0, 26.0), Color(1.0, 0.48, 0.16, 0.24), true)
	for kn: Vector2i in _king_wave_next:
		var knpos: Vector2 = _cell_to_board_pos(kn)
		d.draw_rect(Rect2(knpos.x + 2.0, knpos.y + 2.0, 28.0, 28.0), Color(1.0, 0.62, 0.18, 0.36), true)
		d.draw_rect(Rect2(knpos.x + 2.0, knpos.y + 2.0, 28.0, 28.0), Color(1.0, 0.84, 0.32, 0.92), false, 2.0)
	for kb: Vector2i in _king_wave_burning:
		var kbpos: Vector2 = _cell_to_board_pos(kb)
		d.draw_rect(Rect2(kbpos.x + 1.0, kbpos.y + 1.0, 30.0, 30.0), Color(0.98, 0.26, 0.14, 0.90), true)
		d.draw_rect(Rect2(kbpos.x + 5.0, kbpos.y + 5.0, 22.0, 22.0), Color(1.0, 0.68, 0.20, 0.94), true)
		d.draw_rect(Rect2(kbpos.x + 10.0, kbpos.y + 10.0, 12.0, 12.0), Color(1.0, 0.96, 0.72, 0.96), true)

	# 5б. Волновая атака (путь волны -> остывающий след -> надвигающийся фронт -> горящая волна)
	for pcell: Vector2i in _wave_path_cells:
		var ppos: Vector2 = _cell_to_board_pos(pcell)
		d.draw_rect(Rect2(ppos.x + 2.0, ppos.y + 2.0, 28.0, 28.0), Color(0.95, 0.36, 0.14, 0.14), true)
		d.draw_rect(Rect2(ppos.x + 2.0, ppos.y + 2.0, 28.0, 28.0), Color(1.0, 0.48, 0.20, 0.38), false, 1.0)
		_draw_wave_chevron(d, _cell_to_board_center(pcell), _wave_direction, Color(1.0, 0.62, 0.25, 0.58))

	for tcell: Vector2i in _wave_trail_cells:
		var tpos: Vector2 = _cell_to_board_pos(tcell)
		d.draw_rect(Rect2(tpos.x + 3.0, tpos.y + 3.0, 26.0, 26.0), Color(0.95, 0.32, 0.12, 0.22), true)

	var wave_pulse: float = 0.72 + 0.28 * sin(_anim_time * 18.0)
	for ncell: Vector2i in _wave_next_cells:
		var npos: Vector2 = _cell_to_board_pos(ncell)
		d.draw_rect(Rect2(npos.x + 1.0, npos.y + 1.0, 30.0, 30.0), Color(0.96, 0.22, 0.16, 0.36 * wave_pulse), true)
		d.draw_rect(Rect2(npos.x + 1.0, npos.y + 1.0, 30.0, 30.0), Color(1.0, 0.58, 0.22, 0.92 * wave_pulse), false, 2.0)
		_draw_wave_chevron(d, _cell_to_board_center(ncell), _wave_direction, Color(1.0, 0.88, 0.45, 0.95))

	for bcell: Vector2i in _wave_burning_cells:
		var bpos: Vector2 = _cell_to_board_pos(bcell)
		d.draw_rect(Rect2(bpos.x + 1.0, bpos.y + 1.0, 30.0, 30.0), Color(0.98, 0.22, 0.16, 0.88), true)
		d.draw_rect(Rect2(bpos.x + 4.0, bpos.y + 4.0, 24.0, 24.0), Color(1.0, 0.56, 0.18, 0.92), true)
		d.draw_rect(Rect2(bpos.x + 9.0, bpos.y + 9.0, 14.0, 14.0), Color(1.0, 0.94, 0.68, 0.95), true)

	# 6. Тактические маркеры доступных ходов
	if not _is_game_over:
		var pulse_px: float = 0.0 if sin(_anim_time * 5.0) < 0.0 else 1.0
		if _teleport_targeting:
			d.draw_rect(Rect2(0.0, -float(TILE_SIZE), bs, bs + float(TILE_SIZE) * 2.0), Color(0.32, 0.12, 0.56, 0.14), true)
		for move_cell: Vector2i in _valid_moves:
			var mpos: Vector2 = _cell_to_board_pos(move_cell)
			var has_matching_coin: bool = _has_matching_coin_at(move_cell)
			var has_artifact: bool = (_artifact != null and _artifact.cell == move_cell)
			var has_phantom: bool = (_phantom_active and _phantom_cell == move_cell) or (_pvp_rival_active and _pvp_rival_alive and _pvp_rival_cell == move_cell)
			var is_danger: bool = (
				_warning_cells.has(move_cell)
				or _wave_next_cells.has(move_cell)
				or _wave_burning_cells.has(move_cell)
				or _king_wave_burning.has(move_cell)
				or _king_wave_next.has(move_cell)
				or (_phantom_active and _phantom_attack_cells.has(move_cell))
				or (_phantom_active and _king_phase == 1 and _king_landing_neighbors.has(move_cell))
			)

			if _teleport_targeting:
				var tp_fill: Color = Color(0.76, 0.36, 1.0, 0.22) if (has_matching_coin or has_phantom) else Color(0.68, 0.32, 0.96, 0.11)
				var tp_brk: Color = COLOR_COIN_TARGET_BRACKET if (has_matching_coin or has_phantom) else (COLOR_MOVE_DANGER if is_danger else Color(0.84, 0.52, 1.0, 0.86))
				if not is_danger:
					d.draw_rect(Rect2(mpos.x + 2.0, mpos.y + 2.0, 28.0, 28.0), tp_fill, true)
				_draw_corner_brackets(d, mpos, 3.0 + (pulse_px if (has_matching_coin or has_phantom) else 0.0), 5.0, tp_brk)
			elif has_phantom:
				d.draw_rect(Rect2(mpos.x + 2.0, mpos.y + 2.0, 28.0, 28.0), Color(1.0, 0.82, 0.24, 0.24), true)
				_draw_corner_brackets(d, mpos, 1.0 + pulse_px, 7.0, Color(1.0, 0.88, 0.30, 0.98))
			elif has_matching_coin or has_artifact:
				if not is_danger:
					d.draw_rect(Rect2(mpos.x + 2.0, mpos.y + 2.0, 28.0, 28.0), COLOR_COIN_TARGET_FILL, true)
				var target_col: Color = ArtifactData.get_artifact_color(_artifact.artifact_type) if has_artifact else COLOR_COIN_TARGET_BRACKET
				_draw_corner_brackets(d, mpos, 2.0 + pulse_px, 6.0, target_col)
			else:
				if not is_danger:
					d.draw_rect(Rect2(mpos.x + 3.0, mpos.y + 3.0, 26.0, 26.0), COLOR_MOVE_FILL, true)
				var col: Color = COLOR_MOVE_DANGER if is_danger else COLOR_MOVE_BRACKET
				_draw_corner_brackets(d, mpos, 4.0, 4.0, col)
				var c: Vector2 = _cell_to_board_center(move_cell)
				d.draw_rect(Rect2(c.x - 2.0, c.y - 2.0, 4.0, 4.0), col, true)

	# 7. Вспышка сработавшего огненно-рунного удара
	if _strike_alpha > 0.01:
		var s_outer: Color = Color(COLOR_STRIKE_FILL.r, COLOR_STRIKE_FILL.g, COLOR_STRIKE_FILL.b, COLOR_STRIKE_FILL.a * _strike_alpha)
		var s_mid: Color = Color(COLOR_STRIKE_MID.r, COLOR_STRIKE_MID.g, COLOR_STRIKE_MID.b, COLOR_STRIKE_MID.a * _strike_alpha)
		var s_core: Color = Color(COLOR_STRIKE_CORE.r, COLOR_STRIKE_CORE.g, COLOR_STRIKE_CORE.b, COLOR_STRIKE_CORE.a * _strike_alpha)
		for strike_cell: Vector2i in _strike_cells:
			var spos: Vector2 = _cell_to_board_pos(strike_cell)
			d.draw_rect(Rect2(spos.x + 1.0, spos.y + 1.0, 30.0, 30.0), s_outer, true)
			d.draw_rect(Rect2(spos.x + 5.0, spos.y + 5.0, 22.0, 22.0), s_mid, true)
			d.draw_rect(Rect2(spos.x + 10.0, spos.y + 10.0, 12.0, 12.0), s_core, true)

	# 8. Золотая тактическая рамка под курсором
	if not _is_game_over and ChessRules.is_inside_board(_hovered_cell, _board_size) and not _wall_cells.has(_hovered_cell) and not _pit_cells.has(_hovered_cell):
		var hpos: Vector2 = _cell_to_board_pos(_hovered_cell)
		d.draw_rect(Rect2(hpos.x + 1.0, hpos.y + 1.0, 30.0, 30.0), COLOR_HOVER_BORDER, false, 2.0)

	# 9. Рунные монеты с контактной тенью, аурой совпадения и живым бликом
	for coin: CoinData in _coins:
		var cpos: Vector2 = _cell_to_board_pos(coin.cell)
		var c_wy: int = coin.cell.y - world_scroll_offset
		var phase_offset: float = float(coin.cell.x * 3 + c_wy * 5)
		var bob: float = sin(_anim_time * 4.2 + phase_offset) * 1.5
		var piece_color: Color = ChessRules.get_piece_color(coin.target_piece)

		var sh_w: float = 14.0 - bob
		d.draw_rect(Rect2(cpos.x + 16.0 - sh_w * 0.5, cpos.y + 24.0, sh_w, 4.0), COLOR_CAST_SHADOW, true)

		var can_pick: bool = (_player_piece == ChessRules.PieceType.QUEEN) or (coin.target_piece == _player_piece)
		if can_pick and not _is_game_over:
			var glow_col: Color = Color(1.0, 0.84, 0.28, 1.0) if _player_piece == ChessRules.PieceType.QUEEN else piece_color
			var glow_a: float = 0.22 + 0.12 * sin(_anim_time * 6.0)
			d.draw_rect(Rect2(cpos.x + 5.0, cpos.y + 5.0 + bob, 22.0, 22.0), Color(glow_col.r, glow_col.g, glow_col.b, glow_a), true)

		var coin_tex: Texture2D = _tex_coins.get(coin.target_piece) as Texture2D
		if coin_tex != null:
			d.draw_texture_rect(coin_tex, Rect2(cpos.x, cpos.y + bob, float(TILE_SIZE), float(TILE_SIZE)), false)

		var glint_t: float = fposmod(_anim_time + phase_offset * 0.4, 2.4)
		if glint_t < 0.24:
			var gx: float = cpos.x + 9.0 + (glint_t / 0.24) * 12.0
			var gy: float = cpos.y + 9.0 + bob + (glint_t / 0.24) * 10.0
			d.draw_rect(Rect2(gx, gy, 2.0, 2.0), Color(1.0, 1.0, 0.92, 0.85), true)

	# 9б. Редкий рунный артефакт (Щит / Песочные часы / Корона Ферзя / Телепорт)
	if _artifact != null:
		var apos: Vector2 = _cell_to_board_pos(_artifact.cell)
		var abob: float = sin(_anim_time * 5.2) * 2.0
		var acol: Color = ArtifactData.get_artifact_color(_artifact.artifact_type)
		var ash_w: float = 16.0 - abob
		d.draw_rect(Rect2(apos.x + 16.0 - ash_w * 0.5, apos.y + 25.0, ash_w, 4.0), COLOR_CAST_SHADOW, true)
		var aglow: float = 0.24 + 0.14 * sin(_anim_time * 7.0)
		d.draw_rect(Rect2(apos.x + 3.0, apos.y + 3.0 + abob, 26.0, 26.0), Color(acol.r, acol.g, acol.b, aglow), true)
		var atex: Texture2D = _tex_artifacts.get(_artifact.artifact_type) as Texture2D
		if atex != null:
			d.draw_texture_rect(atex, Rect2(apos.x, apos.y + abob, float(TILE_SIZE), float(TILE_SIZE)), false)
		var badge_font: Font = _pixel_font if _pixel_font != null else ThemeDB.fallback_font
		d.draw_rect(Rect2(apos.x + 20.0, apos.y + 19.0, 11.0, 12.0), Color(0.06, 0.06, 0.09, 0.92), true)
		d.draw_string(badge_font, apos + Vector2(23.0, 29.0), "%d" % _artifact.moves_left, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, acol)

	# 9в. Дымный шлейф рывка и сама Чёрная вражеская фигура (плавное движение!)
	for pghost: Dictionary in _phantom_afterimages:
		var pg_ratio: float = clampf(float(pghost["life"]) / float(pghost["max_life"]), 0.0, 1.0)
		var pg_tex: Texture2D = _tex_enemies.get(pghost["enemy_type"]) as Texture2D
		if pg_tex != null:
			var pg_pos: Vector2 = pghost["pos"] as Vector2
			d.draw_texture_rect(
				pg_tex,
				Rect2(pg_pos.x - 16.0, pg_pos.y - 16.0, float(TILE_SIZE), float(TILE_SIZE)),
				false,
				Color(0.18, 0.06, 0.12, pg_ratio * 0.45)
			)

	if _phantom_active and ChessRules.is_inside_board(_phantom_cell, _board_size):
		var ph_visual: Vector2 = _cell_to_board_center(_phantom_cell) + _phantom_dash_offset
		var ph_top_left: Vector2 = Vector2(ph_visual.x - 16.0, ph_visual.y - 16.0)
		var ph_bob: float = sin(_anim_time * 5.2) * 1.2
		var ph_col: Color = PhantomEnemy.get_enemy_color(_phantom_type)
		var aura_a: float = 0.22 + 0.14 * sin(_anim_time * 8.5)
		if _phantom_type == PhantomEnemy.EnemyType.KING:
			if _king_phase == 2:
				# Король отдыхает 1 секунду после усиленного удара — окно уязвимости!
				var rec_a: float = 0.55 + 0.35 * sin(_anim_time * 12.0)
				d.draw_rect(Rect2(ph_top_left.x + 1.0, ph_top_left.y + 1.0, 30.0, 30.0), Color(0.28, 0.84, 1.0, 0.22), true)
				_draw_corner_brackets(d, ph_top_left, 1.0, 6.0, Color(0.45, 0.94, 1.0, rec_a))
			else:
				d.draw_rect(Rect2(ph_top_left.x + 1.0, ph_top_left.y + 1.0, 30.0, 30.0), Color(0.92, 0.14, 0.24, aura_a * 1.25), true)
				d.draw_rect(Rect2(ph_top_left.x + 1.0, ph_top_left.y + 1.0, 30.0, 30.0), Color(1.0, 0.78, 0.24, 0.75), false, 1.0)
		else:
			d.draw_rect(Rect2(ph_top_left.x + 3.0, ph_top_left.y + 3.0, 26.0, 26.0), Color(ph_col.r, ph_col.g, ph_col.b, aura_a), true)
		var ph_tex: Texture2D = _tex_enemies.get(_phantom_type) as Texture2D
		if ph_tex != null:
			d.draw_texture_rect(ph_tex, Rect2(ph_top_left.x, ph_top_left.y + ph_bob - 1.0, float(TILE_SIZE), float(TILE_SIZE)), false)
		# Чёрный Король: 3 полоски-сегмента HP над головой
		if _phantom_type == PhantomEnemy.EnemyType.KING and _phantom_max_hp > 1:
			var pip_w: float = 6.0
			var pip_gap: float = 2.0
			var total_w: float = float(_phantom_max_hp) * pip_w + float(_phantom_max_hp - 1) * pip_gap
			var start_x: float = ph_visual.x - total_w * 0.5
			var py: float = ph_top_left.y - 6.0
			d.draw_rect(Rect2(start_x - 2.0, py - 1.0, total_w + 4.0, 5.0), Color(0.05, 0.04, 0.08, 0.94), true)
			for idx: int in range(_phantom_max_hp):
				var px: float = start_x + float(idx) * (pip_w + pip_gap)
				var filled: bool = idx < _phantom_hp
				var pcol: Color = Color(1.0, 0.28, 0.26, 1.0) if filled else Color(0.24, 0.20, 0.26, 0.85)
				d.draw_rect(Rect2(px, py, pip_w, 3.0), pcol, true)
				if filled:
					d.draw_rect(Rect2(px, py, pip_w, 1.0), Color(1.0, 0.82, 0.42, 0.92), true)
		# Чёрная Пешка в 1 шаге от превращения в Ферзя: мигающая золотая мини-корона!
		if _phantom_type == PhantomEnemy.EnemyType.PAWN and _phantom_cell.y == 1:
			var blink: float = 0.55 + 0.45 * sin(_anim_time * 18.0)
			var cx: float = ph_visual.x
			var cy: float = ph_top_left.y - 2.0 + sin(_anim_time * 10.0) * 1.2
			var crown_c: Color = Color(1.0, 0.84, 0.22, blink)
			d.draw_rect(Rect2(cx - 5.0, cy - 3.0, 10.0, 5.0), Color(0.08, 0.04, 0.08, 0.82 * blink), true)
			d.draw_rect(Rect2(cx - 4.0, cy, 8.0, 2.0), crown_c, true)
			d.draw_rect(Rect2(cx - 4.0, cy - 2.0, 2.0, 2.0), crown_c, true)
			d.draw_rect(Rect2(cx - 1.0, cy - 3.0, 2.0, 3.0), Color(1.0, 0.96, 0.65, blink), true)
			d.draw_rect(Rect2(cx + 2.0, cy - 2.0, 2.0, 2.0), crown_c, true)
		d.draw_rect(Rect2(ph_top_left.x + 4.0, ph_top_left.y + 27.0, 24.0, 3.0), Color(0.06, 0.05, 0.08, 0.92), true)
		var bar_col: Color = Color(0.36, 0.92, 1.0, 1.0) if (_phantom_type == PhantomEnemy.EnemyType.KING and _king_phase == 2) else ph_col
		var bar_ratio: float = (1.0 - _phantom_progress) if (_phantom_type == PhantomEnemy.EnemyType.KING and _king_phase == 2) else _phantom_progress
		d.draw_rect(Rect2(ph_top_left.x + 4.0, ph_top_left.y + 27.0, roundf(24.0 * bar_ratio), 3.0), bar_col, true)

	# 9г. Соперник в режиме ПвП Арена 12×12 (рисуется только пока жив — при взятии мгновенно исчезает в осколках!)
	if _pvp_rival_active and _pvp_rival_alive and ChessRules.is_inside_board(_pvp_rival_cell, _board_size):
		var rv_visual: Vector2 = _cell_to_board_center(_pvp_rival_cell) + _pvp_rival_dash_offset
		var rv_tl: Vector2 = Vector2(rv_visual.x - 16.0, rv_visual.y - 16.0)
		var rv_bob: float = sin(_anim_time * 4.8 + 1.5) * 1.1
		d.draw_rect(
			Rect2(roundf(rv_visual.x - 11.0), roundf(rv_visual.y + 11.0), 22.0, 4.0),
			Color(0.01, 0.01, 0.025, 0.56),
			true
		)
		if _pvp_rival_queen:
			var rqg: float = 0.24 + 0.12 * sin(_anim_time * 8.0)
			d.draw_rect(Rect2(roundf(rv_visual.x - 15.0), roundf(rv_visual.y - 15.0), 30.0, 30.0), Color(1.0, 0.78, 0.24, rqg), true)
		else:
			var r_aura: float = 0.18 + 0.10 * sin(_anim_time * 7.0)
			d.draw_rect(Rect2(rv_tl.x + 3.0, rv_tl.y + 3.0, 26.0, 26.0), Color(0.95, 0.20, 0.26, r_aura), true)
		var rv_tex: Texture2D = _tex_enemies.get(_piece_to_enemy_type(_pvp_rival_piece)) as Texture2D
		if rv_tex != null:
			d.draw_texture_rect(rv_tex, Rect2(rv_tl.x, rv_tl.y + rv_bob - 1.0, float(TILE_SIZE), float(TILE_SIZE)), false)
		if _pvp_rival_shield:
			_draw_shield_dome(d, rv_visual + Vector2(0.0, rv_bob * 0.4), _pvp_rival_shield_timer)
		if _pvp_rival_cooldown_ratio > 0.02:
			d.draw_rect(Rect2(rv_tl.x + 5.0, rv_tl.y + 27.0, 22.0, 3.0), Color(0.05, 0.04, 0.08, 0.90), true)
			d.draw_rect(Rect2(rv_tl.x + 5.0, rv_tl.y + 27.0, roundf(22.0 * (1.0 - _pvp_rival_cooldown_ratio)), 3.0), Color(1.0, 0.36, 0.36, 0.95), true)

	# 10. Призрачный шлейф рывка игрока (уникальный остаточный след для каждого скина!)
	for ghost: Dictionary in _afterimages:
		var g_ratio: float = clampf(float(ghost["life"]) / float(ghost["max_life"]), 0.0, 1.0)
		var g_tex: Texture2D = _tex_pieces.get(ghost["piece"]) as Texture2D
		if g_tex != null:
			var g_pos: Vector2 = ghost["pos"] as Vector2
			var g_col: Color = ghost["color"] as Color
			var g_style: String = String(ghost.get("style", "classic"))
			var alpha_mult: float = 0.56 if (g_style == "moonstone" or g_style == "alabaster" or g_style == "gilded") else 0.44
			var tint: Color = Color(g_col.r, g_col.g, g_col.b, g_ratio * alpha_mult)
			d.draw_texture_rect(g_tex, Rect2(g_pos.x - 16.0, g_pos.y - 16.0, float(TILE_SIZE), float(TILE_SIZE)), false, tint)
			if g_style == "silver":
				# Резкие горизонтальные хромовые штрихи скорости у Серебра Паладина
				d.draw_rect(Rect2(g_pos.x - 11.0, g_pos.y - 3.0, 22.0, 1.0), Color(0.95, 0.99, 1.0, g_ratio * 0.72), true)
				d.draw_rect(Rect2(g_pos.x - 8.0, g_pos.y + 4.0, 16.0, 1.0), Color(0.40, 0.85, 1.0, g_ratio * 0.65), true)
			elif g_style == "gilded":
				d.draw_rect(Rect2(g_pos.x - 1.0, g_pos.y - 1.0, 2.0, 2.0), Color(1.0, 0.96, 0.68, g_ratio * 0.85), true)
			elif g_style == "alabaster":
				d.draw_rect(Rect2(g_pos.x - 3.0, g_pos.y, 6.0, 1.0), Color(0.95, 0.60, 1.0, g_ratio * 0.65), true)
				d.draw_rect(Rect2(g_pos.x, g_pos.y - 3.0, 1.0, 6.0), Color(0.95, 0.60, 1.0, g_ratio * 0.65), true)

	# 11. Контактная тень + аура скина + фигура игрока + живые блики/орбиты скина!
	# В ПвП скрываем белую фигуру ТОЛЬКО если игрок реально выбыл (его срубили), а не когда он сам срубил соперника!
	var captured_by_enemy: bool = (_is_game_over and _phantom_active and _phantom_cell == _player_cell) or (_pvp_rival_active and not _pvp_player_alive)
	var show_dead_tint: bool = _is_game_over and (not _pvp_rival_active or not _pvp_player_alive)
	var player_visual: Vector2 = _cell_to_board_center(_player_cell) + _player_dash_offset
	var idle_bob: float = 0.0 if _is_game_over else (0.0 if sin(_anim_time * 3.4) < 0.35 else -1.0)
	if not captured_by_enemy:
		d.draw_rect(
			Rect2(roundf(player_visual.x - 11.0), roundf(player_visual.y + 11.0), 22.0, 4.0),
			Color(0.01, 0.01, 0.025, 0.58),
			true
		)
		d.draw_rect(
			Rect2(roundf(player_visual.x - 9.0), roundf(player_visual.y + 12.0), 18.0, 3.0),
			Color(0.0, 0.0, 0.015, 0.42),
			true
		)
		if not show_dead_tint:
			_draw_skin_under_fx(d, player_visual)
		if _player_piece == ChessRules.PieceType.QUEEN and not show_dead_tint:
			var qglow: float = 0.24 + 0.12 * sin(_anim_time * 8.0)
			d.draw_rect(
				Rect2(roundf(player_visual.x - 15.0), roundf(player_visual.y - 15.0), 30.0, 30.0),
				Color(1.0, 0.84, 0.28, qglow),
				true
			)
		var piece_tex: Texture2D = _tex_pieces.get(_player_piece) as Texture2D
		if piece_tex != null:
			var draw_size: float = float(TILE_SIZE) * _piece_scale
			var top_left: Vector2 = Vector2(
				roundf(player_visual.x - draw_size * 0.5),
				roundf(player_visual.y - draw_size * 0.5 + idle_bob)
			)
			var tint: Color = Color(1.0, 0.32, 0.32, 1.0) if show_dead_tint else Color.WHITE
			d.draw_texture_rect(piece_tex, Rect2(top_left.x, top_left.y, draw_size, draw_size), false, tint)
		if not show_dead_tint:
			_draw_skin_over_fx(d, player_visual, idle_bob)
		if _has_shield and not show_dead_tint:
			_draw_shield_dome(d, player_visual + Vector2(0.0, idle_bob * 0.4), _shield_timer)
		if _player_cooldown_ratio > 0.02 and not _is_game_over:
			d.draw_rect(Rect2(roundf(player_visual.x - 11.0), roundf(player_visual.y + 11.0), 22.0, 3.0), Color(0.05, 0.05, 0.09, 0.90), true)
			d.draw_rect(Rect2(roundf(player_visual.x - 11.0), roundf(player_visual.y + 11.0), roundf(22.0 * (1.0 - _player_cooldown_ratio)), 3.0), Color(0.38, 0.92, 0.84, 0.96), true)

	# 13. Искры-частицы и обсидиановые осколки срубленных врагов
	for sp: Dictionary in _sparks:
		var sp_ratio: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var sp_col: Color = sp["color"] as Color
		var draw_col: Color = Color(sp_col.r, sp_col.g, sp_col.b, sp_ratio)
		var sp_pos: Vector2 = sp["pos"] as Vector2
		var sp_size: float = float(sp["size"])
		d.draw_rect(Rect2(sp_pos.x - sp_size * 0.5, sp_pos.y - sp_size * 0.5, sp_size, sp_size), draw_col, true)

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
		d.draw_colored_polygon(pts, Color(fill_c.r, fill_c.g, fill_c.b, sh_ratio))
		d.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(rim_c.r, rim_c.g, rim_c.b, sh_ratio * 0.85), 1.0)


func _on_overlay_drawer_draw() -> void:
	var ov: Node2D = _overlay_drawer
	if ov == null:
		return
	var bx: float = _board_offset.x
	var by: float = _board_offset.y
	var bs: float = float(_board_pixel_size)

	# Мягкая внутренняя тень (ambient occlusion) от каменной рамки на пол подземелья
	ov.draw_rect(Rect2(bx, by, bs, 3.0), Color(0.01, 0.012, 0.02, 0.34), true)
	ov.draw_rect(Rect2(bx, by, 3.0, bs), Color(0.01, 0.012, 0.02, 0.26), true)
	ov.draw_rect(Rect2(bx, by + bs - 2.0, bs, 2.0), Color(0.01, 0.012, 0.02, 0.22), true)

	# 12. 4 живых кованых подземельных жаровни с мерцающим огнём на углах каменного алтаря!
	_draw_corner_brazier(ov, Vector2(bx - 6.0, by - 6.0), 0.0)
	_draw_corner_brazier(ov, Vector2(bx + bs + 6.0, by - 6.0), 1.7)
	_draw_corner_brazier(ov, Vector2(bx - 6.0, by + bs + 6.0), 3.1)
	_draw_corner_brazier(ov, Vector2(bx + bs + 6.0, by + bs + 6.0), 4.6)

	# 12б. Сыплющиеся каменные крошки с разрушающегося нижнего края «Забега»
	for cr: Dictionary in _crumbs:
		var cr_ratio: float = clampf(float(cr["life"]) / float(cr["max_life"]), 0.0, 1.0)
		var cr_pos: Vector2 = cr["pos"] as Vector2
		var cr_sz: float = float(cr["size"])
		var cr_col: Color = cr["color"] as Color
		ov.draw_rect(Rect2(cr_pos.x, cr_pos.y, cr_sz, cr_sz), Color(cr_col.r, cr_col.g, cr_col.b, cr_ratio), true)

	# 14. Всплывающие очки
	var font: Font = _pixel_font if _pixel_font != null else ThemeDB.fallback_font
	var popup_font_size: int = 12 if _pixel_font != null else 13
	for popup: Dictionary in _popups:
		var life_ratio: float = clampf(float(popup["life"]) / float(popup["max_life"]), 0.0, 1.0)
		var base_color: Color = popup["color"] as Color
		var text_color: Color = Color(base_color.r, base_color.g, base_color.b, life_ratio)
		var shadow_color: Color = Color(0.0, 0.0, 0.0, life_ratio * 0.92)
		var pos: Vector2 = popup["pos"] as Vector2
		var label_text: String = String(popup["text"])
		var box_w: float = maxf(96.0, font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, popup_font_size).x + 12.0)
		var draw_x: float = clampf(pos.x - box_w * 0.5, bx - 6.0, bx + bs + 6.0 - box_w)
		ov.draw_string(font, Vector2(draw_x + 1.0, pos.y + 1.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, box_w, popup_font_size, shadow_color)
		ov.draw_string(font, Vector2(draw_x, pos.y), label_text, HORIZONTAL_ALIGNMENT_CENTER, box_w, popup_font_size, text_color)

	# 14б. Верхний индикатор стопа времени / телепорта в PvP 12×12
	if not _pvp_top_status_text.is_empty():
		var bar_w: float = bs - 12.0
		var bar_rect: Rect2 = Rect2(bx + 6.0, by + 6.0, bar_w, 24.0)
		var bar_pulse: float = 0.82 + 0.18 * sin(_anim_time * 12.0)
		ov.draw_rect(bar_rect, Color(0.06, 0.04, 0.12, 0.92), true)
		ov.draw_rect(bar_rect, Color(_pvp_top_status_color.r, _pvp_top_status_color.g, _pvp_top_status_color.b, bar_pulse), false, 2.0)
		ov.draw_string(
			font,
			Vector2(bar_rect.position.x, bar_rect.position.y + 16.0),
			_pvp_top_status_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			bar_rect.size.x,
			13,
			_pvp_top_status_color.lightened(0.22)
		)

	# 15. Баннер расширения арены / отсчёта раунда
	if _banner_time > 0.0:
		var alpha: float = clampf(_banner_time / 0.45, 0.0, 1.0)
		var bg_col: Color = Color(COLOR_BANNER_BG.r, COLOR_BANNER_BG.g, COLOR_BANNER_BG.b, COLOR_BANNER_BG.a * alpha)
		var accent_col: Color = Color(COLOR_BANNER_ACCENT.r, COLOR_BANNER_ACCENT.g, COLOR_BANNER_ACCENT.b, alpha)
		var sub_col: Color = Color(0.92, 0.90, 0.98, alpha)
		var arena_span: float = maxf(float(MAX_ARENA_PIXELS), bs)
		var banner_rect: Rect2 = Rect2(14.0, arena_span * 0.5 - 32.0, arena_span - 28.0, 64.0)
		ov.draw_rect(banner_rect, bg_col, true)
		ov.draw_rect(banner_rect, accent_col, false, 2.0)
		ov.draw_string(
			font,
			Vector2(banner_rect.position.x, banner_rect.position.y + 28.0),
			_banner_title,
			HORIZONTAL_ALIGNMENT_CENTER,
			banner_rect.size.x,
			18 if _pixel_font != null else 18,
			accent_col
		)
		ov.draw_string(
			font,
			Vector2(banner_rect.position.x, banner_rect.position.y + 50.0),
			_banner_subtitle,
			HORIZONTAL_ALIGNMENT_CENTER,
			banner_rect.size.x,
			12 if _pixel_font != null else 12,
			sub_col
		)


func _draw_shield_dome(canvas: CanvasItem, center: Vector2, remaining_sec: float) -> void:
	# Еле видимый полупрозрачный сферический купол защиты (мигает мягко в последние 5 сек!)
	var pulse_speed: float = 13.0 if (remaining_sec > 0.0 and remaining_sec <= 5.0) else 3.4
	var pulse: float = 0.72 + 0.28 * sin(_anim_time * pulse_speed)
	var radius: float = 14.5
	# Едва заметная стеклянно-голубая сфера
	canvas.draw_circle(center, radius, Color(0.36, 0.86, 1.0, 0.11 * pulse))
	canvas.draw_circle(center + Vector2(-2.0, -2.0), radius * 0.65, Color(0.68, 0.96, 1.0, 0.06 * pulse))
	# Тонкая сферическая кромка купола
	canvas.draw_arc(center, radius, 0.0, TAU, 24, Color(0.55, 0.92, 1.0, 0.44 * pulse), 1.2)
	# Мягкий верхний блик на стекле купола
	canvas.draw_arc(center, radius - 2.0, -PI * 0.82, -PI * 0.34, 10, Color(0.92, 0.99, 1.0, 0.42 * pulse), 1.2)


func _draw_skin_under_fx(canvas: CanvasItem, center: Vector2) -> void:
	match _current_skin:
		"bone":
			# Тёплое мягкое пыльное свечение у цоколя
			var ba: float = 0.14 + 0.06 * sin(_anim_time * 3.0)
			canvas.draw_rect(Rect2(roundf(center.x - 11.0), roundf(center.y + 8.0), 22.0, 6.0), Color(0.55, 0.72, 0.40, ba), true)
		"gilded":
			# Королевское золотое сияние на плите
			var ga: float = 0.16 + 0.08 * sin(_anim_time * 4.5)
			canvas.draw_rect(Rect2(roundf(center.x - 13.0), roundf(center.y - 13.0), 26.0, 26.0), Color(1.0, 0.84, 0.28, ga), true)
		"moonstone":
			# Ледяная сапфирово-голубая кристальная аура под фигурой
			var ma: float = 0.20 + 0.10 * sin(_anim_time * 5.2)
			canvas.draw_rect(Rect2(roundf(center.x - 14.0), roundf(center.y - 14.0), 28.0, 28.0), Color(0.28, 0.84, 1.0, ma), true)
			canvas.draw_rect(Rect2(roundf(center.x - 13.0), roundf(center.y - 13.0), 26.0, 26.0), Color(0.68, 0.96, 1.0, ma * 1.4), false, 1.0)
		"silver":
			# Холодный лазурно-стальной отблеск под ногами
			var sa: float = 0.15 + 0.07 * sin(_anim_time * 5.5)
			canvas.draw_rect(Rect2(roundf(center.x - 12.0), roundf(center.y + 7.0), 24.0, 7.0), Color(0.45, 0.84, 1.0, sa), true)
		"alabaster":
			# Пульсирующие фиолетовые рунические уголки на плите под фигурой
			var aa: float = 0.45 + 0.30 * sin(_anim_time * 6.0)
			canvas.draw_rect(Rect2(roundf(center.x - 13.0), roundf(center.y - 13.0), 26.0, 26.0), Color(0.76, 0.30, 1.0, 0.14), true)
			_draw_corner_brackets(canvas, Vector2(roundf(center.x - 16.0), roundf(center.y - 16.0)), 2.0, 4.0, Color(0.88, 0.48, 1.0, aa))


func _draw_skin_over_fx(canvas: CanvasItem, center: Vector2, idle_bob: float) -> void:
	match _current_skin:
		"bone":
			# Медленно поднимающиеся пылинки/споры мха у основания
			for i: int in range(2):
				var t: float = fposmod(_anim_time * 0.65 + float(i) * 0.5, 1.0)
				var px: float = roundf(center.x + (-9.0 if i == 0 else 8.0) + sin(_anim_time * 2.5 + float(i) * 2.0) * 2.0)
				var py: float = roundf(center.y + 11.0 - t * 14.0)
				var col: Color = Color(0.45, 0.75, 0.38, (1.0 - t) * 0.85) if i == 0 else Color(0.92, 0.84, 0.65, (1.0 - t) * 0.75)
				canvas.draw_rect(Rect2(px, py, 2.0, 2.0), col, true)
		"gilded":
			# Периодический 4-лучевой золотой звёздный блик на короне/рубине!
			var cycle: float = fposmod(_anim_time * 0.9, 1.6)
			if cycle < 0.55:
				var gl: float = sin((cycle / 0.55) * PI)
				var sx: float = roundf(center.x - 4.0)
				var sy: float = roundf(center.y - 7.0 + idle_bob)
				canvas.draw_rect(Rect2(sx - 2.0, sy, 5.0, 1.0), Color(1.0, 0.96, 0.72, gl * 0.95), true)
				canvas.draw_rect(Rect2(sx, sy - 2.0, 1.0, 5.0), Color(1.0, 0.96, 0.72, gl * 0.95), true)
				canvas.draw_rect(Rect2(sx, sy, 1.0, 1.0), Color(1.0, 1.0, 1.0, gl), true)
		"moonstone":
			# 3 орбитирующих ледяных кристаллика вокруг фигуры
			for i: int in range(3):
				var ang: float = _anim_time * 2.4 + float(i) * (TAU / 3.0)
				var mx: float = roundf(center.x + cos(ang) * 12.0)
				var my: float = roundf(center.y + sin(ang) * 7.0 + idle_bob)
				var col: Color = Color(0.95, 1.0, 1.0, 0.92) if i == 0 else Color(0.42, 0.92, 1.0, 0.85)
				canvas.draw_rect(Rect2(mx, my, 2.0, 2.0), col, true)
		"silver":
			# Пробегающий по диагонали металлический блик-полоска
			var sweep: float = fposmod(_anim_time * 0.85, 2.2)
			if sweep < 0.36:
				var st: float = sweep / 0.36
				var sx: float = roundf(center.x - 8.0 + st * 15.0)
				var sy: float = roundf(center.y - 9.0 + st * 14.0 + idle_bob)
				canvas.draw_rect(Rect2(sx, sy, 3.0, 2.0), Color(1.0, 1.0, 1.0, 0.92), true)
				canvas.draw_rect(Rect2(sx - 2.0, sy + 2.0, 2.0, 2.0), Color(0.55, 0.92, 1.0, 0.72), true)
		"alabaster":
			# 2 орбитирующих светящихся фиолетово-маджентовых рунических огня!
			for i: int in range(2):
				var ang: float = _anim_time * 3.1 + float(i) * PI
				var ax: float = roundf(center.x + cos(ang) * 11.5)
				var ay: float = roundf(center.y + sin(ang) * 8.0 - 1.0 + idle_bob)
				canvas.draw_rect(Rect2(ax - 1.0, ay - 1.0, 4.0, 4.0), Color(0.82, 0.28, 1.0, 0.38), true)
				canvas.draw_rect(Rect2(ax, ay, 2.0, 2.0), Color(1.0, 0.78, 1.0, 0.98), true)


func _draw_corner_brackets(canvas: CanvasItem, tile_pos: Vector2, inset: float, length: float, color: Color) -> void:
	var x0: float = tile_pos.x + inset
	var y0: float = tile_pos.y + inset
	var x1: float = tile_pos.x + float(TILE_SIZE) - inset
	var y1: float = tile_pos.y + float(TILE_SIZE) - inset
	var t: float = 2.0
	canvas.draw_rect(Rect2(x0, y0, length, t), color, true)
	canvas.draw_rect(Rect2(x0, y0, t, length), color, true)
	canvas.draw_rect(Rect2(x1 - length, y0, length, t), color, true)
	canvas.draw_rect(Rect2(x1 - t, y0, t, length), color, true)
	canvas.draw_rect(Rect2(x0, y1 - t, length, t), color, true)
	canvas.draw_rect(Rect2(x0, y1 - length, t, length), color, true)
	canvas.draw_rect(Rect2(x1 - length, y1 - t, length, t), color, true)
	canvas.draw_rect(Rect2(x1 - t, y1 - length, t, length), color, true)


func _draw_corner_brazier(canvas: CanvasItem, center: Vector2, seed_offset: float) -> void:
	var flicker: float = 0.88 + 0.12 * sin(_anim_time * 11.0 + seed_offset) + 0.06 * sin(_anim_time * 23.0 + seed_offset * 2.1)
	var sway_x: float = roundf(sin(_anim_time * 9.0 + seed_offset) * 0.8)
	var f_glow: Color = Color(1.0, 0.54, 0.16, 1.0)
	var f_outer: Color = Color(0.86, 0.24, 0.10, 0.92)
	var f_mid: Color = Color(1.0, 0.56, 0.14, 0.96)
	var f_top: Color = Color(1.0, 0.88, 0.42, 0.98)
	var f_core: Color = Color(1.0, 0.96, 0.78, 1.0)
	match _current_board_theme:
		"obsidian":
			f_glow = Color(1.0, 0.24, 0.14, 1.0)
			f_outer = Color(0.76, 0.10, 0.12, 0.95)
			f_mid = Color(0.98, 0.28, 0.14, 0.96)
			f_top = Color(1.0, 0.66, 0.24, 0.98)
			f_core = Color(1.0, 0.92, 0.66, 1.0)
		"frost":
			f_glow = Color(0.28, 0.78, 1.0, 1.0)
			f_outer = Color(0.14, 0.44, 0.86, 0.92)
			f_mid = Color(0.28, 0.78, 1.0, 0.96)
			f_top = Color(0.68, 0.95, 1.0, 0.98)
			f_core = Color(0.95, 1.0, 1.0, 1.0)
		"temple":
			f_glow = Color(1.0, 0.80, 0.24, 1.0)
			f_outer = Color(0.84, 0.52, 0.10, 0.92)
			f_mid = Color(1.0, 0.80, 0.20, 0.96)
			f_top = Color(1.0, 0.94, 0.56, 0.98)
			f_core = Color(1.0, 0.99, 0.86, 1.0)
		"astral":
			f_glow = Color(0.76, 0.32, 1.0, 1.0)
			f_outer = Color(0.46, 0.14, 0.78, 0.94)
			f_mid = Color(0.78, 0.34, 1.0, 0.96)
			f_top = Color(0.94, 0.68, 1.0, 0.98)
			f_core = Color(1.0, 0.92, 1.0, 1.0)
		"catacombs":
			f_glow = Color(0.22, 0.92, 0.68, 1.0)
			f_outer = Color(0.10, 0.54, 0.44, 0.92)
			f_mid = Color(0.22, 0.88, 0.68, 0.96)
			f_top = Color(0.58, 1.0, 0.86, 0.98)
			f_core = Color(0.90, 1.0, 0.96, 1.0)
	# Мягкое многослойное факельное свечение на каменные углы доски (без резкого кольца)
	canvas.draw_circle(center, 28.0 * flicker, Color(f_glow.r, f_glow.g, f_glow.b, 0.024 * flicker))
	canvas.draw_circle(center, 20.0 * flicker, Color(f_glow.r, f_glow.g, f_glow.b, 0.036 * flicker))
	canvas.draw_circle(center, 13.0 * flicker, Color(f_glow.r, f_glow.g, f_glow.b, 0.056 * flicker))
	canvas.draw_circle(center, 8.0 * flicker, Color(f_glow.r, f_glow.g, f_glow.b, 0.080 * flicker))
	# Кованая железная чаша жаровни
	canvas.draw_rect(Rect2(center.x - 5.0, center.y - 4.0, 10.0, 9.0), Color("#0c0e14"), true)
	canvas.draw_rect(Rect2(center.x - 4.0, center.y - 3.0, 8.0, 7.0), Color("#2c313d"), true)
	canvas.draw_rect(Rect2(center.x - 4.0, center.y - 3.0, 8.0, 1.0), Color("#596275"), true)
	canvas.draw_rect(Rect2(center.x - 3.0, center.y - 2.0, 6.0, 5.0), Color("#151821"), true)
	# Живое пиксельное пламя (3 слоя под цвет темы доски!)
	canvas.draw_rect(Rect2(center.x - 3.0, center.y - 2.0, 6.0, 4.0), f_outer, true)
	canvas.draw_rect(Rect2(center.x - 2.0 + sway_x, center.y - 4.0, 4.0, 4.0), f_mid, true)
	canvas.draw_rect(Rect2(center.x - 1.0 + sway_x, center.y - 5.0, 2.0, 3.0), f_top, true)
	canvas.draw_rect(Rect2(center.x - 1.0, center.y - 1.0, 2.0, 2.0), f_core, true)


func _draw_wave_chevron(canvas: CanvasItem, center: Vector2, dir: Vector2i, col: Color) -> void:
	if dir == Vector2i(1, 0):
		canvas.draw_rect(Rect2(center.x - 2.0, center.y - 4.0, 2.0, 2.0), col, true)
		canvas.draw_rect(Rect2(center.x, center.y - 2.0, 2.0, 4.0), col, true)
		canvas.draw_rect(Rect2(center.x - 2.0, center.y + 2.0, 2.0, 2.0), col, true)
	elif dir == Vector2i(-1, 0):
		canvas.draw_rect(Rect2(center.x, center.y - 4.0, 2.0, 2.0), col, true)
		canvas.draw_rect(Rect2(center.x - 2.0, center.y - 2.0, 2.0, 4.0), col, true)
		canvas.draw_rect(Rect2(center.x, center.y + 2.0, 2.0, 2.0), col, true)
	elif dir == Vector2i(0, 1):
		canvas.draw_rect(Rect2(center.x - 4.0, center.y - 2.0, 2.0, 2.0), col, true)
		canvas.draw_rect(Rect2(center.x - 2.0, center.y, 4.0, 2.0), col, true)
		canvas.draw_rect(Rect2(center.x + 2.0, center.y - 2.0, 2.0, 2.0), col, true)
	elif dir == Vector2i(0, -1):
		canvas.draw_rect(Rect2(center.x - 4.0, center.y, 2.0, 2.0), col, true)
		canvas.draw_rect(Rect2(center.x - 2.0, center.y - 2.0, 4.0, 2.0), col, true)
		canvas.draw_rect(Rect2(center.x + 2.0, center.y, 2.0, 2.0), col, true)
	else:
		canvas.draw_rect(Rect2(center.x - 1.0, center.y - 3.0, 2.0, 6.0), col, true)
		canvas.draw_rect(Rect2(center.x - 3.0, center.y - 1.0, 6.0, 2.0), col, true)
