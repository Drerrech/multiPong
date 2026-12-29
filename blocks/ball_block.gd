extends Block
# Spawns one ball for every player, sometimes plus a white one.

func on_destroyed() -> void:
	for p in Main.game.get_players():
		_spawn_ball(p.color_id)
	if randf() < Config.WHITE_BALL_CHANCE:
		_spawn_ball(Config.WHITE)

func _spawn_ball(color_id: int) -> void:
	Main.game.spawn_ball(color_id, position, Vector2.from_angle(randf() * TAU))
