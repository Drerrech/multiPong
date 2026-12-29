extends Ball
# Needs several overlapping paddles to deflect, but flies straight through blocks
# and spawns a ball for every player each time it is deflected.

var _pierce_left = Config.WHITE_BALL_PIERCE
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
	_pierce_left = Config.WHITE_BALL_PIERCE
	# the reward for working together: one ball for everybody
	for p in Main.game.get_players():
		Main.game.spawn_ball(p.color_id, position, Vector2.UP.rotated(deg_to_rad(randf_range(-60, 60))))

func on_block_hit(block: Block) -> bool:
	block.destroy()
	if _pierce_left > 0:
		_pierce_left -= 1
		add_collision_exception_with(block) # lit TNT is still there, fly through it
		return false
	return true
