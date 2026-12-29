extends Ball
# Needs several overlapping paddles to deflect. Before the first hit it is a normal
# ball. After that it is charged: it has a trail, flies through every block and spawns
# a ball for each player from every block it destroys, until it is used up.

var _spawned = 0
var _trail: Array[Vector2] = [] # past positions, oldest first

# looks only, every peer builds the trail from the positions it sees
func _process(delta: float) -> void:
	super(delta)
	$Glow.visible = true # always glows, the trail shows that it is charged
	if not charged: return
	if _trail.is_empty():
		_trail.append(position)
	# fill in evenly, so the trail looks the same at any frame rate or ping
	while _trail.back().distance_to(position) >= Config.WHITE_TRAIL_SPACING:
		_trail.append(_trail.back().move_toward(position, Config.WHITE_TRAIL_SPACING))
	while _trail.size() > Config.WHITE_TRAIL_LENGTH:
		_trail.pop_front()
	queue_redraw()

func _draw() -> void:
	var size = Vector2.ONE * Config.BALL_RADIUS * 2
	for i in _trail.size():
		# same width everywhere, it only fades out
		var strength = (i + 1.0) / (_trail.size() + 1.0) # 0 = oldest, 1 = newest
		draw_texture_rect($Sprite.texture, Rect2(_trail[i] - position - size / 2, size),
			false, Color(1, 1, 1, 0.2 * strength))

func can_deflect() -> Array:
	return Main.game.overlapping_paddles(position.x, Config.BALL_RADIUS + Config.PADDLE_FORGIVENESS)

func on_deflected(paddles: Array) -> void:
	Main.sounds.play("white", paddles)
	charged = true

func on_block_hit(block: Block) -> bool:
	if not charged:
		return super(block)
	block.destroy()
	add_collision_exception_with(block) # lit TNT is still there, fly through it
	if block.is_destroyed():
		_spawn_balls()
	return false

func _spawn_balls() -> void:
	for p in Main.game.get_players():
		Main.game.spawn_ball(p.color_id, position, Vector2.from_angle(randf() * TAU))
		_spawned += 1
	if _spawned >= Config.WHITE_SPAWN_TOTAL:
		Main.effects.rpc_burst.rpc(position, Color.WHITE)
		queue_free()
