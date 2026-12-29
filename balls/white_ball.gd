extends Ball
# Needs several overlapping paddles to deflect, but flies straight through blocks.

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
	var reach = Config.BALL_RADIUS + Config.PADDLE_FORGIVENESS
	for zone in Main.game.overlap_zones():
		if position.x + reach >= zone.x and position.x - reach <= zone.y:
			# the paddles that form the zone at the point closest to the ball
			return Main.game.paddles_touching(clamp(position.x, zone.x, zone.y), 0.0)
	return []

func on_deflected(paddles: Array) -> void:
	Main.sounds.play("white", paddles)
	_pierce_left = Config.WHITE_BALL_PIERCE

func on_block_hit(block: Block) -> bool:
	block.destroy()
	if _pierce_left > 0:
		_pierce_left -= 1
		add_collision_exception_with(block) # lit TNT is still there, fly through it
		return false
	return true
