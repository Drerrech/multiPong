extends FallingObject
# One more shared life. Colored like a ball, and only that player can touch it.
# Has to be bounced a few times before it can be caught.

# set on spawn, synced
@export var color_id: int = 0
# synced
@export var bounces_left: int = Config.HEART_BOUNCES

var velocity = Vector2.ZERO

func _process(_delta: float) -> void:
	$Sprite.modulate = Config.player_color(color_id)
	queue_redraw()

# one dot for every bounce that is still needed
func _draw() -> void:
	for i in bounces_left:
		var x = (i - (bounces_left - 1) / 2.0) * 10
		draw_rect(Rect2(x - 3, -25, 6, 6), Config.player_color(color_id))

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server(): return
	velocity.y = min(velocity.y + Config.HEART_GRAVITY * delta, Config.HEART_SPEED)
	position += velocity * delta

	if position.x < half_width:
		velocity.x = abs(velocity.x)
	elif position.x > Config.ARENA.x - half_width:
		velocity.x = -abs(velocity.x)

	if position.y > Config.ARENA.y + 30:
		queue_free()
	elif velocity.y > 0 and position.y + 12 >= Config.PADDLE_TOP and position.y <= Config.PADDLE_Y + Config.PADDLE_HEIGHT / 2:
		_check_paddles()

func _check_paddles() -> void:
	var paddles = Main.game.paddles_touching(position.x, half_width + Config.PADDLE_FORGIVENESS).filter(
		func(p): return p.color_id == color_id)
	if paddles.is_empty(): return

	if bounces_left > 0:
		bounces_left -= 1
		Main.sounds.play("heart_bounce", paddles)
		velocity = Main.game.deflect_direction(paddles, position.x) * Config.HEART_SPEED
	else:
		Main.game.lives = min(Main.game.lives + 1, Config.LIVES)
		Main.sounds.play("heart_catch")
		queue_free()
