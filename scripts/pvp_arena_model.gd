class_name PvPArenaModel
extends RefCounted

## Авторитетная модель режима «ПвП Арена 12×12» (1 на 1 на одной общей доске, до 2 побед).
## Работает как в локальной Wi-Fi дуэли (Хост симулирует, Гость шлёт действия и получает зеркальный вид),
## так и в одиночном спарринге против умного ИИ-бота (включая Web-версию на itch.io).

const BOARD_SIZE: int = 12
const WINS_TO_MATCH: int = 2
const MAX_MOVES: int = 5
const TARGET_COINS: int = 3
const MOVE_COOLDOWN: float = 0.30
const QUEEN_MOVE_COOLDOWN: float = 0.24
const SHIELD_DURATION: float = 30.0
const QUEEN_DURATION: float = 5.0
const TELEPORT_FREEZE_DURATION: float = 5.0
const TELEPORT_RADIUS: int = 3
const SLOW_DURATION: float = 10.0
const SLOW_MAX_REDUCTION: float = 0.25

const AREA_HAZARD_COOLDOWN: float = 4.6
const AREA_HAZARD_WARNING: float = 2.0
const FIRE_STRIKE_WARNING: float = 1.7
const RUNE_SPAWN_INTERVAL: float = 9.5
const RUNE_TTL_SECONDS: float = 18.0
const COUNTDOWN_DURATION: float = 2.4
const ROUND_OVER_DELAY: float = 1.9

enum Phase {
	COUNTDOWN,
	FIGHTING,
	TELEPORT_FREEZE,
	ROUND_OVER,
	MATCH_OVER,
}

const PVP_RUNE_POOL: Array[ArtifactData.ArtifactType] = [
	ArtifactData.ArtifactType.TELEPORT,
	ArtifactData.ArtifactType.FIRE_CURSE,
	ArtifactData.ArtifactType.SHIELD,
	ArtifactData.ArtifactType.QUEEN_CROWN,
	ArtifactData.ArtifactType.HOURGLASS,
]


class PlayerState extends RefCounted:
	var cell: Vector2i = Vector2i(5, 11)
	var piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
	var saved_piece: ChessRules.PieceType = ChessRules.PieceType.ROOK
	var moves_left: int = MAX_MOVES
	var move_cooldown: float = 0.0
	var shield_timer: float = 0.0
	var queen_timer: float = 0.0
	var wins: int = 0
	var alive: bool = true

	func has_shield() -> bool:
		return shield_timer > 0.0

	func is_queen() -> bool:
		return queen_timer > 0.0


var players: Array[PlayerState] = []
var phase: Phase = Phase.COUNTDOWN
var round_num: int = 1
var phase_timer: float = COUNTDOWN_DURATION
var last_countdown_digit: int = 4
var round_winner: int = -1
var round_cause: String = ""
var round_reason_ru: String = ""
var round_reason_en: String = ""
var match_winner: int = -1

var teleport_caster: int = -1
var teleport_timer: float = 0.0
var slow_timer: float = 0.0

var wall_cells: Array[Vector2i] = []
var coins: Array[CoinData] = []
var artifact: ArtifactData = null
var artifact_ttl_timer: float = 0.0
var rune_spawn_timer: float = 6.5

var area_warning_cells: Array[Vector2i] = []
var area_active: bool = false
var area_timer: float = AREA_HAZARD_COOLDOWN
var area_duration: float = AREA_HAZARD_WARNING

var fire_attacks: Array[Dictionary] = []

var is_vs_bot: bool = false
var _bot_think_timer: float = 0.75
var _bot_teleport_wait: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var pending_events: Array[Dictionary] = []


func _init() -> void:
	players = [PlayerState.new(), PlayerState.new()]


static func mirror_cell(c: Vector2i) -> Vector2i:
	return Vector2i(BOARD_SIZE - 1 - c.x, BOARD_SIZE - 1 - c.y)


static func mirror_cells(cells: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in cells:
		out.append(mirror_cell(c))
	return out


func start_match(match_seed: int, vs_bot: bool) -> void:
	if match_seed > 0:
		_rng.seed = match_seed
	else:
		_rng.randomize()
	is_vs_bot = vs_bot
	players[0].wins = 0
	players[1].wins = 0
	round_num = 1
	match_winner = -1
	pending_events.clear()
	_start_round()


func _start_round() -> void:
	for i: int in range(2):
		var p: PlayerState = players[i]
		p.cell = Vector2i(5, BOARD_SIZE - 1) if i == 0 else Vector2i(6, 0)
		p.piece = ChessRules.PieceType.ROOK
		p.saved_piece = ChessRules.PieceType.ROOK
		p.moves_left = MAX_MOVES
		p.move_cooldown = 0.0
		p.shield_timer = 0.0
		p.queen_timer = 0.0
		p.alive = true

	phase = Phase.COUNTDOWN
	phase_timer = COUNTDOWN_DURATION
	last_countdown_digit = 4
	round_winner = -1
	round_cause = ""
	round_reason_ru = ""
	round_reason_en = ""
	teleport_caster = -1
	teleport_timer = 0.0
	slow_timer = 0.0
	artifact = null
	artifact_ttl_timer = 0.0
	rune_spawn_timer = 6.0

	area_warning_cells.clear()
	area_active = false
	area_timer = AREA_HAZARD_COOLDOWN
	area_duration = AREA_HAZARD_WARNING
	fire_attacks.clear()
	_bot_think_timer = 0.72
	_bot_teleport_wait = 0.0

	_generate_symmetric_walls()
	coins.clear()
	for _c: int in range(TARGET_COINS):
		_spawn_coin()

	_push_event("round_start", {"round": round_num, "w0": players[0].wins, "w1": players[1].wins})


func _generate_symmetric_walls() -> void:
	wall_cells.clear()
	# Симметричные каменные колонны (180° зеркало) — абсолютно равные условия для обоих игроков!
	var pairs_target: int = 6
	var attempts: int = 0
	while wall_cells.size() < pairs_target * 2 and attempts < 80:
		attempts += 1
		var x: int = _rng.randi_range(1, BOARD_SIZE - 2)
		var y: int = _rng.randi_range(2, (BOARD_SIZE / 2) - 1)
		var c1: Vector2i = Vector2i(x, y)
		var c2: Vector2i = mirror_cell(c1)
		if c1 == c2 or wall_cells.has(c1) or wall_cells.has(c2):
			continue
		if c1 == players[0].cell or c1 == players[1].cell or c2 == players[0].cell or c2 == players[1].cell:
			continue
		# Не лепим плотные кластеры 2x2
		var crowded: bool = false
		for w: Vector2i in wall_cells:
			if absi(w.x - c1.x) <= 1 and absi(w.y - c1.y) <= 1:
				crowded = true
				break
		if crowded:
			continue
		wall_cells.append(c1)
		wall_cells.append(c2)


func pop_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = pending_events.duplicate()
	pending_events.clear()
	return out


func _push_event(kind: String, data: Dictionary = {}) -> void:
	var ev: Dictionary = data.duplicate()
	ev["kind"] = kind
	pending_events.append(ev)


func get_area_time_scale() -> float:
	if slow_timer <= 0.0:
		return 1.0
	var ratio: float = clampf(slow_timer / SLOW_DURATION, 0.0, 1.0)
	return 1.0 - SLOW_MAX_REDUCTION * ratio


func get_all_warning_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if area_active:
		for c: Vector2i in area_warning_cells:
			if not out.has(c):
				out.append(c)
	for fa: Dictionary in fire_attacks:
		var cells: Array[Vector2i] = fa["cells"] as Array[Vector2i]
		for c: Vector2i in cells:
			if not out.has(c):
				out.append(c)
	return out


func get_warning_progress() -> float:
	var best: float = 0.0
	if area_active and area_duration > 0.0:
		best = maxf(best, clampf(1.0 - (area_timer / area_duration), 0.0, 1.0))
	for fa: Dictionary in fire_attacks:
		var dur: float = float(fa.get("duration", FIRE_STRIKE_WARNING))
		var tm: float = float(fa.get("timer", 0.0))
		if dur > 0.0:
			best = maxf(best, clampf(1.0 - (tm / dur), 0.0, 1.0))
	return best


func get_valid_moves_for(p_idx: int) -> Array[Vector2i]:
	if p_idx < 0 or p_idx > 1:
		return []
	if phase == Phase.TELEPORT_FREEZE:
		if p_idx == teleport_caster:
			return get_teleport_targets_for(p_idx)
		return []
	if phase != Phase.FIGHTING:
		return []
	var p: PlayerState = players[p_idx]
	if p.move_cooldown > 0.0:
		return []
	return ChessRules.get_valid_moves(p.cell, p.piece, wall_cells, BOARD_SIZE)


func get_teleport_targets_for(p_idx: int) -> Array[Vector2i]:
	var p: PlayerState = players[p_idx]
	var rival: PlayerState = players[1 - p_idx]
	var out: Array[Vector2i] = []
	for dy: int in range(-TELEPORT_RADIUS, TELEPORT_RADIUS + 1):
		for dx: int in range(-TELEPORT_RADIUS, TELEPORT_RADIUS + 1):
			if dx == 0 and dy == 0:
				continue
			var c: Vector2i = p.cell + Vector2i(dx, dy)
			if not ChessRules.is_inside_board(c, BOARD_SIZE):
				continue
			# Телепорт только на свободную от стен и соперника клетку!
			if wall_cells.has(c) or c == rival.cell:
				continue
			out.append(c)
	return out


func switch_piece(p_idx: int, new_piece: ChessRules.PieceType) -> bool:
	if p_idx < 0 or p_idx > 1:
		return false
	if phase != Phase.FIGHTING and phase != Phase.COUNTDOWN:
		return false
	if new_piece == ChessRules.PieceType.QUEEN:
		return false
	var p: PlayerState = players[p_idx]
	if p.is_queen() or p.piece == new_piece:
		return false
	p.piece = new_piece
	_push_event("shift", {"player": p_idx, "piece": int(new_piece), "cell": p.cell})
	return true


func attempt_cell_action(p_idx: int, target_cell: Vector2i) -> bool:
	if p_idx < 0 or p_idx > 1:
		return false
	if phase == Phase.TELEPORT_FREEZE:
		if p_idx != teleport_caster:
			return false
		var targets: Array[Vector2i] = get_teleport_targets_for(p_idx)
		if not targets.has(target_cell):
			return false
		_complete_teleport(p_idx, target_cell)
		return true

	if phase != Phase.FIGHTING:
		return false
	var p: PlayerState = players[p_idx]
	if p.move_cooldown > 0.0:
		return false
	var valid: Array[Vector2i] = ChessRules.get_valid_moves(p.cell, p.piece, wall_cells, BOARD_SIZE)
	if not valid.has(target_cell):
		return false

	var rival_idx: int = 1 - p_idx
	var rival: PlayerState = players[rival_idx]
	var was_queen: bool = p.is_queen()
	var old_cell: Vector2i = p.cell
	p.cell = target_cell
	p.move_cooldown = QUEEN_MOVE_COOLDOWN if was_queen else MOVE_COOLDOWN

	_push_event("move", {"player": p_idx, "from": old_cell, "to": target_cell, "piece": int(p.piece)})

	# 1. Взятие вражеской фигуры!
	if target_cell == rival.cell:
		if rival.has_shield():
			_trigger_shield_warp(rival_idx, p_idx)
		else:
			rival.alive = false
			_push_event("capture", {"attacker": p_idx, "victim": rival_idx, "cell": target_cell})
			_finish_round(
				p_idx,
				"capture",
				"Срублен фигурой соперника!",
				"Captured by rival's piece!",
				[target_cell]
			)
			return true

	# 2. Подбор PvP-руны
	var picked_rune: bool = _try_pickup_artifact(p_idx)
	if phase != Phase.FIGHTING:
		return true

	# 3. Подбор общей монеты (сбрасывает счётчик ходов в 5!)
	var coin_result: int = _try_pickup_coin(p_idx)
	if coin_result == 1:
		p.moves_left = MAX_MOVES
	else:
		if not was_queen:
			p.moves_left -= 1
			if p.moves_left <= 0:
				if p.has_shield():
					p.moves_left = MAX_MOVES
					_trigger_shield_warp(p_idx, rival_idx)
				else:
					p.alive = false
					_finish_round(
						rival_idx,
						"moves",
						"Закончились ходы без монеты!",
						"Ran out of moves without a coin!",
						[]
					)
					return true

	if picked_rune:
		return true
	return true


func _try_pickup_coin(p_idx: int) -> int:
	# 1 = собрал, -1 = чужая монета, 0 = нет монеты
	var p: PlayerState = players[p_idx]
	for i: int in range(coins.size()):
		if coins[i].cell == p.cell:
			var coin: CoinData = coins[i]
			if p.is_queen() or coin.target_piece == p.piece:
				coins.remove_at(i)
				_push_event("coin", {"player": p_idx, "cell": p.cell, "piece": int(coin.target_piece)})
				_spawn_coin()
				return 1
			else:
				_push_event("wrong_coin", {"player": p_idx, "cell": p.cell, "required": int(coin.target_piece)})
				return -1
	return 0


func _try_pickup_artifact(p_idx: int) -> bool:
	var p: PlayerState = players[p_idx]
	if artifact == null or artifact.cell != p.cell:
		return false
	var rtype: ArtifactData.ArtifactType = artifact.artifact_type
	artifact = null
	artifact_ttl_timer = 0.0
	rune_spawn_timer = RUNE_SPAWN_INTERVAL
	_push_event("rune_pickup", {"player": p_idx, "cell": p.cell, "type": int(rtype)})

	match rtype:
		ArtifactData.ArtifactType.SHIELD:
			p.shield_timer = SHIELD_DURATION
		ArtifactData.ArtifactType.HOURGLASS:
			slow_timer = SLOW_DURATION
		ArtifactData.ArtifactType.QUEEN_CROWN:
			if p.piece != ChessRules.PieceType.QUEEN:
				p.saved_piece = p.piece
			p.piece = ChessRules.PieceType.QUEEN
			p.queen_timer = QUEEN_DURATION
		ArtifactData.ArtifactType.TELEPORT:
			phase = Phase.TELEPORT_FREEZE
			teleport_caster = p_idx
			teleport_timer = TELEPORT_FREEZE_DURATION
			_bot_teleport_wait = 0.85
		ArtifactData.ArtifactType.FIRE_CURSE:
			_spawn_fire_rune_attack(p_idx)
	return true


func _complete_teleport(p_idx: int, target_cell: Vector2i) -> void:
	var p: PlayerState = players[p_idx]
	var old_cell: Vector2i = p.cell
	p.cell = target_cell
	p.move_cooldown = MOVE_COOLDOWN
	phase = Phase.FIGHTING
	teleport_caster = -1
	teleport_timer = 0.0
	_push_event("teleport_done", {"player": p_idx, "from": old_cell, "to": target_cell})
	# Если телепортировались на монету нужной фигуры — сразу засчитаем сбор!
	if _try_pickup_coin(p_idx) == 1:
		p.moves_left = MAX_MOVES


func _trigger_shield_warp(victim_idx: int, attacker_idx: int) -> void:
	var victim: PlayerState = players[victim_idx]
	var attacker: PlayerState = players[attacker_idx]
	var old_cell: Vector2i = victim.cell
	victim.shield_timer = 0.0
	var safe_cell: Vector2i = _find_safe_warp_cell(victim.cell, attacker.cell)
	victim.cell = safe_cell
	victim.move_cooldown = 0.15
	_push_event("shield_warp", {"player": victim_idx, "from": old_cell, "to": safe_cell})


func _find_safe_warp_cell(from_cell: Vector2i, rival_cell: Vector2i) -> Vector2i:
	var danger: Array[Vector2i] = get_all_warning_cells()
	var best_far: Array[Vector2i] = []
	var fallback: Array[Vector2i] = []
	for y: int in range(BOARD_SIZE):
		for x: int in range(BOARD_SIZE):
			var c: Vector2i = Vector2i(x, y)
			if c == from_cell or c == rival_cell or wall_cells.has(c):
				continue
			if danger.has(c):
				continue
			var dist_r: int = absi(c.x - rival_cell.x) + absi(c.y - rival_cell.y)
			if dist_r >= 5:
				best_far.append(c)
			elif dist_r >= 2:
				fallback.append(c)
	var pool: Array[Vector2i] = best_far if not best_far.is_empty() else fallback
	if pool.is_empty():
		return from_cell
	return pool[_rng.randi_range(0, pool.size() - 1)]


func _spawn_fire_rune_attack(caster_idx: int) -> void:
	var target: PlayerState = players[1 - caster_idx]
	var cells: Array[Vector2i] = []
	# Прицельная руническая атака по врагу: 3x3 или крест радиуса 2 вокруг цели!
	if _rng.randf() < 0.55:
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var c: Vector2i = target.cell + Vector2i(dx, dy)
				if ChessRules.is_inside_board(c, BOARD_SIZE) and not wall_cells.has(c):
					cells.append(c)
	else:
		for d: int in range(-3, 4):
			var h: Vector2i = target.cell + Vector2i(d, 0)
			if ChessRules.is_inside_board(h, BOARD_SIZE) and not wall_cells.has(h) and not cells.has(h):
				cells.append(h)
			var v: Vector2i = target.cell + Vector2i(0, d)
			if ChessRules.is_inside_board(v, BOARD_SIZE) and not wall_cells.has(v) and not cells.has(v):
				cells.append(v)

	if not cells.is_empty():
		fire_attacks.append({
			"cells": cells,
			"timer": FIRE_STRIKE_WARNING,
			"duration": FIRE_STRIKE_WARNING,
			"owner": caster_idx,
		})
		_push_event("fire_cast", {"caster": caster_idx, "target_cell": target.cell})


func _spawn_area_hazard() -> void:
	var cells: Array[Vector2i] = []
	var kind: int = _rng.randi_range(0, 3)
	if kind == 0:
		# Одна строка в центральной части арены
		var ry: int = _rng.randi_range(2, BOARD_SIZE - 3)
		for x: int in range(BOARD_SIZE):
			var c: Vector2i = Vector2i(x, ry)
			if not wall_cells.has(c):
				cells.append(c)
	elif kind == 1:
		# Один столбец
		var rx: int = _rng.randi_range(1, BOARD_SIZE - 2)
		for y: int in range(BOARD_SIZE):
			var c: Vector2i = Vector2i(rx, y)
			if not wall_cells.has(c):
				cells.append(c)
	elif kind == 2:
		# Одна диагональ через центр
		var main_d: bool = _rng.randf() < 0.5
		var off: int = _rng.randi_range(-2, 2)
		for i: int in range(BOARD_SIZE):
			var c: Vector2i = Vector2i(i, i + off) if main_d else Vector2i(i, BOARD_SIZE - 1 - i + off)
			if ChessRules.is_inside_board(c, BOARD_SIZE) and not wall_cells.has(c):
				cells.append(c)
	else:
		# 2 локальные бомбы 3x3 симметрично
		var cx: int = _rng.randi_range(2, BOARD_SIZE - 3)
		var cy: int = _rng.randi_range(2, (BOARD_SIZE / 2) - 1)
		for center: Vector2i in [Vector2i(cx, cy), mirror_cell(Vector2i(cx, cy))]:
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var c: Vector2i = center + Vector2i(dx, dy)
					if ChessRules.is_inside_board(c, BOARD_SIZE) and not wall_cells.has(c) and not cells.has(c):
						cells.append(c)

	if not cells.is_empty():
		area_warning_cells = cells
		area_active = true
		area_duration = AREA_HAZARD_WARNING
		area_timer = AREA_HAZARD_WARNING


func _spawn_coin() -> void:
	if coins.size() >= TARGET_COINS:
		return
	# Выбираем тип фигуры, которого ещё нет среди монет (для баланса 3 монет)
	var missing: Array[ChessRules.PieceType] = []
	for pt: ChessRules.PieceType in ChessRules.ALL_PIECES:
		var found: bool = false
		for c: CoinData in coins:
			if c.target_piece == pt:
				found = true
				break
		if not found:
			missing.append(pt)
	var chosen_piece: ChessRules.PieceType = (
		missing[_rng.randi_range(0, missing.size() - 1)]
		if not missing.is_empty()
		else ChessRules.ALL_PIECES[_rng.randi_range(0, ChessRules.ALL_PIECES.size() - 1)]
	)

	var free: Array[Vector2i] = []
	for y: int in range(1, BOARD_SIZE - 1):
		for x: int in range(1, BOARD_SIZE - 1):
			var c: Vector2i = Vector2i(x, y)
			if wall_cells.has(c) or c == players[0].cell or c == players[1].cell:
				continue
			if artifact != null and artifact.cell == c:
				continue
			var occupied: bool = false
			for existing: CoinData in coins:
				if existing.cell == c:
					occupied = true
					break
			if not occupied:
				free.append(c)
	if free.is_empty():
		return
	var chosen_cell: Vector2i = free[_rng.randi_range(0, free.size() - 1)]
	coins.append(CoinData.new(chosen_cell, chosen_piece))


func _spawn_pvp_rune() -> void:
	if artifact != null:
		return
	var free: Array[Vector2i] = []
	for y: int in range(2, BOARD_SIZE - 2):
		for x: int in range(2, BOARD_SIZE - 2):
			var c: Vector2i = Vector2i(x, y)
			if wall_cells.has(c) or c == players[0].cell or c == players[1].cell:
				continue
			var has_coin: bool = false
			for coin: CoinData in coins:
				if coin.cell == c:
					has_coin = true
					break
			if not has_coin:
				free.append(c)
	if free.is_empty():
		return
	var chosen_cell: Vector2i = free[_rng.randi_range(0, free.size() - 1)]
	var chosen_type: ArtifactData.ArtifactType = PVP_RUNE_POOL[_rng.randi_range(0, PVP_RUNE_POOL.size() - 1)]
	artifact = ArtifactData.new(chosen_cell, chosen_type, 18)
	artifact_ttl_timer = RUNE_TTL_SECONDS
	_push_event("rune_spawn", {"cell": chosen_cell, "type": int(chosen_type)})


func _resolve_strike_cells(strike_cells: Array[Vector2i], fire_owner: int = -1) -> void:
	_push_event("strike", {"cells": strike_cells.duplicate()})
	var hit0: bool = strike_cells.has(players[0].cell)
	var hit1: bool = strike_cells.has(players[1].cell)

	if hit0 and players[0].has_shield():
		_trigger_shield_warp(0, 1)
		hit0 = false
	if hit1 and players[1].has_shield():
		_trigger_shield_warp(1, 0)
		hit1 = false

	if hit0 and hit1:
		players[0].alive = false
		players[1].alive = false
		# Обоих накрыло одновременно — переигровка / ничья раунда (или приоритет владельцу Руны Огня)
		if fire_owner == 0 or fire_owner == 1:
			_finish_round(fire_owner, "blast", "Накрыло рунической атакой!", "Hit by a runic blast!", strike_cells)
		else:
			_finish_round(-1, "draw_blast", "Обоих накрыло взрывом — переигровка!", "Both blasted — round replay!", strike_cells)
	elif hit0:
		players[0].alive = false
		_finish_round(1, "blast", "Накрыло руническим взрывом!", "Struck by a runic blast!", strike_cells)
	elif hit1:
		players[1].alive = false
		_finish_round(0, "blast", "Соперника накрыло руническим взрывом!", "Rival struck by a runic blast!", strike_cells)


func _finish_round(winner_idx: int, cause: String, reason_ru: String, reason_en: String, lethal_cells: Array[Vector2i]) -> void:
	round_winner = winner_idx
	round_cause = cause
	round_reason_ru = reason_ru
	round_reason_en = reason_en
	if winner_idx == 0 or winner_idx == 1:
		players[winner_idx].wins += 1

	if players[0].wins >= WINS_TO_MATCH or players[1].wins >= WINS_TO_MATCH:
		phase = Phase.MATCH_OVER
		match_winner = 0 if players[0].wins >= WINS_TO_MATCH else 1
		phase_timer = 0.0
		_push_event("match_over", {
			"winner": match_winner,
			"cause": cause,
			"w0": players[0].wins,
			"w1": players[1].wins,
			"reason_ru": reason_ru,
			"reason_en": reason_en,
			"cells": lethal_cells,
		})
	else:
		phase = Phase.ROUND_OVER
		phase_timer = ROUND_OVER_DELAY
		_push_event("round_over", {
			"winner": winner_idx,
			"cause": cause,
			"w0": players[0].wins,
			"w1": players[1].wins,
			"reason_ru": reason_ru,
			"reason_en": reason_en,
			"cells": lethal_cells,
		})


func tick(delta: float) -> void:
	if phase == Phase.MATCH_OVER:
		return

	if phase == Phase.COUNTDOWN:
		phase_timer -= delta
		var digit: int = int(ceilf(phase_timer / 0.8))
		if digit != last_countdown_digit and digit >= 1 and digit <= 3:
			last_countdown_digit = digit
			_push_event("countdown", {"digit": digit})
		if phase_timer <= 0.0:
			phase = Phase.FIGHTING
			phase_timer = 0.0
			_push_event("fight_start", {"round": round_num})
		return

	if phase == Phase.ROUND_OVER:
		phase_timer -= delta
		if phase_timer <= 0.0:
			if round_winner != -1:
				round_num += 1
			_start_round()
		return

	if phase == Phase.TELEPORT_FREEZE:
		teleport_timer -= delta
		if is_vs_bot and teleport_caster == 1:
			_bot_teleport_wait -= delta
			if _bot_teleport_wait <= 0.0:
				_bot_choose_teleport()
				return
		if teleport_timer <= 0.0:
			# Время на выбор телепорта вышло — просто размораживаем игру
			phase = Phase.FIGHTING
			teleport_caster = -1
			teleport_timer = 0.0
			_push_event("teleport_timeout", {})
		return

	# Фаза FIGHTING: таймеры игроков, замедление, руны, редкие рунические взрывы и Руны Огня
	for i: int in range(2):
		var p: PlayerState = players[i]
		if p.move_cooldown > 0.0:
			p.move_cooldown = maxf(p.move_cooldown - delta, 0.0)
		if p.shield_timer > 0.0:
			p.shield_timer = maxf(p.shield_timer - delta, 0.0)
		if p.queen_timer > 0.0:
			p.queen_timer = maxf(p.queen_timer - delta, 0.0)
			if p.queen_timer <= 0.0 and p.piece == ChessRules.PieceType.QUEEN:
				p.piece = p.saved_piece
				_push_event("queen_end", {"player": i})

	if slow_timer > 0.0:
		slow_timer = maxf(slow_timer - delta, 0.0)

	var h_scale: float = get_area_time_scale()

	# Общие руны арены
	if artifact != null:
		artifact_ttl_timer -= delta
		artifact.moves_left = maxi(int(ceilf(artifact_ttl_timer)), 1)
		if artifact_ttl_timer <= 0.0:
			artifact = null
			rune_spawn_timer = RUNE_SPAWN_INTERVAL
	else:
		rune_spawn_timer -= delta
		if rune_spawn_timer <= 0.0:
			_spawn_pvp_rune()

	# Редкие рунические атаки по области (замедляются Часами для ОБОИХ!)
	if area_active:
		area_timer -= delta * h_scale
		if area_timer <= 0.0:
			var sc: Array[Vector2i] = area_warning_cells.duplicate()
			area_warning_cells.clear()
			area_active = false
			area_timer = AREA_HAZARD_COOLDOWN
			_resolve_strike_cells(sc, -1)
			if phase != Phase.FIGHTING:
				return
	else:
		area_timer -= delta * h_scale
		if area_timer <= 0.0:
			_spawn_area_hazard()

	# Прицельные атаки от Руны Огня
	var fi: int = fire_attacks.size() - 1
	while fi >= 0:
		var fa: Dictionary = fire_attacks[fi]
		fa["timer"] = float(fa["timer"]) - delta * h_scale
		if float(fa["timer"]) <= 0.0:
			var fcells: Array[Vector2i] = fa["cells"] as Array[Vector2i]
			var owner_i: int = int(fa.get("owner", -1))
			fire_attacks.remove_at(fi)
			_resolve_strike_cells(fcells, owner_i)
			if phase != Phase.FIGHTING:
				return
		fi -= 1

	# Ход ИИ-бота (если спарринг с ботом)
	if is_vs_bot and phase == Phase.FIGHTING:
		_tick_bot_ai(delta)


# ==================== УМНЫЙ ИИ-БОТ ДЛЯ 12×12 АРЕНЫ ====================

func _tick_bot_ai(delta: float) -> void:
	var bot: PlayerState = players[1]
	if bot.move_cooldown > 0.0:
		return
	_bot_think_timer -= delta
	if _bot_think_timer > 0.0:
		return

	var human: PlayerState = players[0]
	var danger: Array[Vector2i] = get_all_warning_cells()
	var human_threats: Array[Vector2i] = ChessRules.get_valid_moves(human.cell, human.piece, wall_cells, BOARD_SIZE)

	var piece_options: Array[ChessRules.PieceType] = []
	if bot.is_queen():
		piece_options.append(ChessRules.PieceType.QUEEN)
	else:
		piece_options.append(ChessRules.PieceType.ROOK)
		piece_options.append(ChessRules.PieceType.BISHOP)
		piece_options.append(ChessRules.PieceType.KNIGHT)

	var best_score: float = -99999.0
	var best_piece: ChessRules.PieceType = bot.piece
	var best_cell: Vector2i = Vector2i(-1, -1)
	var in_danger_now: bool = danger.has(bot.cell) or (human_threats.has(bot.cell) and not bot.has_shield())

	for pt: ChessRules.PieceType in piece_options:
		var moves: Array[Vector2i] = ChessRules.get_valid_moves(bot.cell, pt, wall_cells, BOARD_SIZE)
		for m: Vector2i in moves:
			var sc: float = _rng.randf_range(-6.0, 6.0)
			# 1. Мгновенное взятие игрока!
			if m == human.cell:
				sc += 1100.0
			# 2. Уход из красной зоны / из-под боя
			if danger.has(m):
				sc -= 650.0
			elif in_danger_now:
				sc += 420.0
			if human_threats.has(m) and m != human.cell and not bot.has_shield():
				sc -= 360.0
			# 3. Подбор монеты (критично при <= 2 ходах!)
			for coin: CoinData in coins:
				if coin.cell == m and (pt == ChessRules.PieceType.QUEEN or coin.target_piece == pt):
					sc += 520.0 if bot.moves_left <= 2 else 210.0
					break
			# 4. Борьба за PvP-руну
			if artifact != null and artifact.cell == m:
				sc += 280.0
			# 5. Тактическое сближение и постановка «шаха» игроку
			var dist_h: int = absi(m.x - human.cell.x) + absi(m.y - human.cell.y)
			if dist_h >= 2 and dist_h <= 5:
				sc += 55.0
			if dist_h >= 2:
				var next_atk: Array[Vector2i] = ChessRules.get_valid_moves(m, pt, wall_cells, BOARD_SIZE)
				if next_atk.has(human.cell):
					sc += 130.0
			# При <= 2 ходах — приближаемся к ближайшей монете
			if bot.moves_left <= 2 and not coins.is_empty():
				var min_cd: int = 99
				for coin: CoinData in coins:
					min_cd = mini(min_cd, absi(m.x - coin.cell.x) + absi(m.y - coin.cell.y))
				sc += float(14 - min_cd) * 18.0

			if sc > best_score:
				best_score = sc
				best_piece = pt
				best_cell = m

	if best_cell != Vector2i(-1, -1):
		if not bot.is_queen() and best_piece != bot.piece:
			switch_piece(1, best_piece)
		attempt_cell_action(1, best_cell)

	# Естественный темп реакции бота (быстрее в критической опасности)
	_bot_think_timer = _rng.randf_range(0.58, 0.92) if not in_danger_now else _rng.randf_range(0.45, 0.68)


func _bot_choose_teleport() -> void:
	var targets: Array[Vector2i] = get_teleport_targets_for(1)
	if targets.is_empty():
		phase = Phase.FIGHTING
		teleport_caster = -1
		teleport_timer = 0.0
		return
	var human: PlayerState = players[0]
	var danger: Array[Vector2i] = get_all_warning_cells()
	var best_sc: float = -9999.0
	var best_c: Vector2i = targets[0]
	for c: Vector2i in targets:
		var sc: float = _rng.randf_range(-5.0, 5.0)
		if danger.has(c):
			sc -= 500.0
		var d: int = absi(c.x - human.cell.x) + absi(c.y - human.cell.y)
		if d >= 2 and d <= 4:
			sc += 95.0
		for coin: CoinData in coins:
			if coin.cell == c:
				sc += 180.0
		if sc > best_sc:
			best_sc = sc
			best_c = c
	attempt_cell_action(1, best_c)


# ==================== СНИМОК СОСТОЯНИЯ ДЛЯ WI-FI (С ЗЕРКАЛОМ ДЛЯ ГОСТЯ) ====================

func pack_state_for_guest() -> Dictionary:
	# Возвращает данные в КООРДИНАТАХ ГОСТЯ (180° поворот), чтобы Гость видел себя внизу белым!
	var coins_arr: Array = []
	for c: CoinData in coins:
		var mc: Vector2i = mirror_cell(c.cell)
		coins_arr.append([mc.x, mc.y, int(c.target_piece)])
	var art_arr: Array = []
	if artifact != null:
		var ma: Vector2i = mirror_cell(artifact.cell)
		art_arr = [ma.x, ma.y, int(artifact.artifact_type), artifact.moves_left]
	var p0_m: Vector2i = mirror_cell(players[0].cell)
	var p1_m: Vector2i = mirror_cell(players[1].cell)
	var walls_m: Array = []
	for w: Vector2i in wall_cells:
		var mw: Vector2i = mirror_cell(w)
		walls_m.append([mw.x, mw.y])
	var warn_m: Array = []
	for wc: Vector2i in get_all_warning_cells():
		var mwc: Vector2i = mirror_cell(wc)
		warn_m.append([mwc.x, mwc.y])

	var tp_self: int = -1
	if teleport_caster == 1:
		tp_self = 0 # для гостя сам гость — это "ты"
	elif teleport_caster == 0:
		tp_self = 1 # для гостя хост — это "враг"

	return {
		"pvp": true,
		"ph": int(phase),
		"rn": round_num,
		"pt": phase_timer,
		"tp_who": tp_self,
		"tp_tm": teleport_timer,
		"sl": slow_timer,
		"wp": get_warning_progress(),
		# self (Гость = p1)
		"sx": p1_m.x,
		"sy": p1_m.y,
		"sp": int(players[1].piece),
		"sm": players[1].moves_left,
		"sc": players[1].move_cooldown,
		"ss": players[1].shield_timer,
		"sq": players[1].queen_timer,
		"sw": players[1].wins,
		"sa": players[1].alive,
		# rival (Хост = p0)
		"rx": p0_m.x,
		"ry": p0_m.y,
		"rp": int(players[0].piece),
		"rm": players[0].moves_left,
		"rc": players[0].move_cooldown,
		"rs": players[0].shield_timer,
		"rq": players[0].queen_timer,
		"rw": players[0].wins,
		"ra": players[0].alive,
		"ws": walls_m,
		"cs": coins_arr,
		"ar": art_arr,
		"wn": warn_m,
		"rcause": round_cause,
		"rr_ru": round_reason_ru,
		"rr_en": round_reason_en,
		"rw_idx": (0 if round_winner == 1 else (1 if round_winner == 0 else -1)),
		"mw_idx": (0 if match_winner == 1 else (1 if match_winner == 0 else -1)),
	}
