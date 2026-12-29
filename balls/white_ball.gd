extends Ball
# Needs several overlapping paddles to deflect, and only once. After that it flies
# through every block, sometimes spawning a ball for each player, until it comes back down.

var _powered = false # server only, true once it was deflected
var _trail: Array[Vector2] = [] # past positions, oldest first

# looks only, every peer builds the trail from the positions it sees
func _process(delta: float) -> void:
	super(delta)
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
	_powered = true

func on_block_hit(block: Block) -> bool:
	if not _powered:
		return super(block)
	block.destroy()
	add_collision_exception_with(block) # lit TNT is still there, fly through it
	if block.is_destroyed() and randf() < Config.WHITE_SPAWN_CHANCE:
		for p in Main.game.get_players():
			Main.game.spawn_ball(p.color_id, position, Vector2.from_angle(randf() * TAU))
	return false

func _check_paddles() -> void:
	if not _powered:
		super()
	elif velocity.y > 0 and position.y + Config.BALL_RADIUS >= Config.PADDLE_TOP:
		# only one deflection, it is used up when it comes back
		Main.effects.rpc_burst.rpc(position, Color.WHITE)
		queue_free()
