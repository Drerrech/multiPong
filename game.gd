extends Node
# Runs the match: waves, serving balls, lives, game over. Entities handle themselves.

@onready var Main = get_parent()

# server side, synced by StateSync
@export var score: int = 0
@export var lives: int = Config.LIVES
@export var wave: int = 1
@export var message: String = ""

var _running = false
var _restart_left = 0.0 # counts down after a game over

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server(): return

	if _restart_left > 0:
		_restart_left -= delta
		if _restart_left <= 0:
			start_match()
		return

	if not _running: return
	if _alive("blocks").is_empty():
		wave += 1
		_spawn_wave()
	if _alive("balls").is_empty():
		_lose_life()

# --- match flow, server only ---

func start_match() -> void:
	_clear_world()
	score = 0
	lives = Config.LIVES
	wave = 1
	message = ""
	_restart_left = 0.0
	_running = true
	_spawn_wave()
	_serve_everyone()

func stop_match() -> void:
	_clear_world()
	_running = false
	_restart_left = 0.0
	message = "WAITING FOR PLAYERS"

func _lose_life() -> void:
	lives -= 1
	Main.sounds.play("life_lost" if lives > 0 else "game_over")
	if lives > 0:
		_serve_everyone()
		return
	_clear_world()
	_running = false
	_restart_left = Config.RESTART_TIME
	message = "GAME OVER"

func _spawn_wave() -> void:
	Main.sounds.play("wave")
	var rows = Levels.get_wave(wave)
	for y in rows.size():
		var left = (Config.ARENA.x - (rows[y].length() - 1) * Config.BLOCK_STEP.x) / 2
		for x in rows[y].length():
			if not Levels.TYPES.has(rows[y][x]): continue
			Main.m_spawner.rpc_spawn.rpc_id(1, {
				"type": Levels.TYPES[rows[y][x]],
				"pos": Vector2(left + x * Config.BLOCK_STEP.x, Config.BLOCK_TOP + y * Config.BLOCK_STEP.y),
				"row": y,
			})

func _serve_everyone() -> void:
	for p in get_players():
		_serve(p)

func _serve(player: Player) -> void:
	Main.m_spawner.rpc_spawn.rpc_id(1, {
		"type": "ball_normal",
		"pos": Vector2(player.position.x, Config.PADDLE_TOP - Config.BALL_RADIUS),
		"color_id": player.color_id,
		"held_by": player.id,
	})

func _clear_world() -> void:
	for group in ["balls", "blocks", "falling"]:
		for node in get_tree().get_nodes_in_group(group):
			node.queue_free()

# --- players joining and leaving, server only ---

func add_player(id: int) -> void:
	var free_colors = range(Config.PLAYER_COLORS.size())
	for p in get_players():
		free_colors.erase(p.color_id)
	Main.m_spawner.rpc_spawn.rpc_id(1, {
		"type": "player",
		"pos": Vector2(Config.ARENA.x / 2, Config.PADDLE_Y),
		"id": id,
		"color_id": free_colors.pick_random(),
	})
	if _running:
		_serve(get_player(id))
	elif _restart_left <= 0:
		start_match()

func remove_player(id: int) -> void:
	var player = get_player(id)
	if player == null: return
	player.queue_free()

	var others = get_players()
	if others.is_empty():
		stop_match()
		return
	# nobody could deflect these anymore, so give them to someone else
	for node in _alive("balls") + _alive("falling"):
		if "color_id" in node and node.color_id == player.color_id:
			node.color_id = others.pick_random().color_id

# --- spawning flying balls, server only ---

func spawn_ball(color_id: int, pos: Vector2, direction: Vector2) -> void:
	Main.m_spawner.rpc_spawn.rpc_id(1, {
		"type": "ball_white" if color_id == Config.WHITE else "ball_normal",
		"pos": pos,
		"color_id": color_id,
		"velocity": direction * ball_speed(),
	})

# A player color that has no ball on the field, or any color if none is missing.
func pick_missing_color() -> int:
	var all = get_players().map(func(p): return p.color_id)
	var present = _alive("balls").map(func(b): return b.color_id)
	var missing = all.filter(func(c): return not c in present)
	return all.pick_random() if missing.is_empty() else missing.pick_random()

# --- helpers, work on every peer ---

func ball_speed() -> float:
	return min(Config.BALL_SPEED + (wave - 1) * Config.BALL_SPEED_PER_WAVE, Config.BALL_SPEED_MAX)

func get_players() -> Array:
	return _alive("players")

func get_player(id: int) -> Player:
	for p in get_players():
		if p.id == id: return p
	return null

# All paddles that overlap [x - reach, x + reach].
func paddles_touching(x: float, reach: float) -> Array:
	return get_players().filter(func(p): return abs(p.position.x - x) <= p.width / 2.0 + reach)

# Where something flies after hitting these paddles. Averaged over all of them:
# the left edge sends it left, the right edge right, the middle straight up.
func deflect_direction(paddles: Array, x: float) -> Vector2:
	var offset = 0.0
	for p in paddles:
		offset += clamp((x - p.position.x) / (p.width / 2.0), -1.0, 1.0)
	offset /= paddles.size()
	return Vector2.UP.rotated(deg_to_rad(offset * Config.BALL_MAX_ANGLE))

# How many paddles must overlap to deflect a white ball: at least half of the
# players, and at least 2 unless you are alone.
func required_overlap() -> int:
	var count = get_players().size()
	return 1 if count <= 1 else max(2, ceili(count / 2.0))

# The sections where enough paddles overlap, as Vector2(left, right).
func overlap_zones() -> Array[Vector2]:
	var edges = []
	for p in get_players():
		edges.append([p.position.x - p.width / 2.0, 1])
		edges.append([p.position.x + p.width / 2.0, -1])
	edges.sort_custom(func(a, b): return a[0] < b[0])

	var zones: Array[Vector2] = []
	var required = required_overlap()
	var depth = 0
	var start = 0.0
	for edge in edges:
		var was_enough = depth >= required
		depth += edge[1]
		if not was_enough and depth >= required:
			start = edge[0]
		elif was_enough and depth < required and edge[0] > start:
			zones.append(Vector2(start, edge[0]))
	return zones

# The paddles forming the white section that [x - reach, x + reach] touches, if any.
func overlapping_paddles(x: float, reach: float) -> Array:
	for zone in overlap_zones():
		if x + reach >= zone.x and x - reach <= zone.y:
			# those that cover the point of the section closest to x
			return paddles_touching(clamp(x, zone.x, zone.y), 0.0)
	return []

func _alive(group: String) -> Array:
	return get_tree().get_nodes_in_group(group).filter(func(n): return not n.is_queued_for_deletion())
