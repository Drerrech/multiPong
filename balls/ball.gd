class_name Ball
extends CharacterBody2D
# Base for all balls. The server simulates it, clients only receive the position.
# For a new kind of ball, override can_deflect() and/or on_block_hit().

@onready var Main = get_tree().root.get_node("main")

# set on spawn, synced
@export var color_id: int = 0
@export var held_by: int = 0 # id of the player whose paddle it sits on, 0 = flying
# synced, true after it was hit with the white overlap section
@export var charged: bool = false

var _hold_left = Config.BALL_HOLD_TIME

func _ready() -> void:
	add_to_group("balls")

func _process(_delta: float) -> void:
	var pulse = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0)
	$Sprite.modulate = Config.player_color(color_id).lightened(0.2 * pulse if charged else 0.0)
	$Glow.visible = charged
	$Glow.modulate = Color(Config.player_color(color_id), 0.55 + 0.25 * pulse)
	_follow_holder() # also on clients, so it does not lag behind your own paddle

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server(): return

	if held_by != 0:
		_hold_left -= delta
		if not _follow_holder() or _hold_left <= 0:
			launch()
		return

	_move(velocity * delta)
	_check_paddles()
	if position.y > Config.ARENA.y + Config.BALL_RADIUS:
		queue_free() # lost, game.gd notices when none are left

func launch() -> void:
	held_by = 0
	velocity = Vector2.UP.rotated(deg_to_rad(randf_range(-30, 30))) * Main.game.ball_speed()

func _follow_holder() -> bool:
	if held_by == 0: return false
	var player = Main.game.get_player(held_by)
	if player == null: return false
	position = Vector2(player.position.x, Config.PADDLE_TOP - Config.BALL_RADIUS)
	return true

func _move(motion: Vector2) -> void:
	# a few steps per frame, so no distance is lost when bouncing
	for i in 6:
		var col = move_and_collide(motion)
		if col == null: break
		motion = col.get_remainder()
		var bounce = true
		if col.get_collider() is Block:
			bounce = on_block_hit(col.get_collider())
		else:
			Main.sounds.play("wall")
		if is_queued_for_deletion(): return
		if bounce:
			velocity = velocity.bounce(col.get_normal())
			motion = motion.bounce(col.get_normal())
	# never fly almost horizontally, that takes forever to come back
	var min_y = velocity.length() * 0.25
	if abs(velocity.y) < min_y:
		var speed = velocity.length()
		velocity.y = min_y if velocity.y >= 0 else -min_y
		velocity = velocity.normalized() * speed

func _check_paddles() -> void:
	if velocity.y <= 0: return
	if position.y + Config.BALL_RADIUS < Config.PADDLE_TOP: return
	if position.y > Config.PADDLE_Y + Config.PADDLE_HEIGHT / 2: return

	var paddles = can_deflect()
	if paddles.is_empty(): return

	velocity = Main.game.deflect_direction(paddles, position.x) * Main.game.ball_speed()
	on_deflected(paddles)

# --- override these for special balls ---

# The paddles that deflect the ball right now, empty if it falls through.
func can_deflect() -> Array:
	var reach = Config.BALL_RADIUS + Config.PADDLE_FORGIVENESS
	return Main.game.paddles_touching(position.x, reach).filter(
		func(p): return p.color_id == color_id)

func on_deflected(paddles: Array) -> void:
	# stays charged until its player hits it alone again
	charged = Main.game.required_overlap() > 1 and Main.game.overlapping_paddles(
		position.x, Config.BALL_RADIUS).any(func(p): return p.color_id == color_id)
	Main.sounds.play("white" if charged else "paddle", paddles)

# Returns true if the ball should bounce off the block.
func on_block_hit(block: Block) -> bool:
	block.hit()
	if charged and randf() < Config.CHARGED_SPAWN_CHANCE:
		Main.game.spawn_ball(Main.game.pick_missing_color(), position, Vector2.from_angle(randf() * TAU))
	return true
