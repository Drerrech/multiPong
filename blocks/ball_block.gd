extends Block
# Spawns one ball per player in random player colors, sometimes plus a white one.

func on_destroyed() -> void:
	var colors = Main.game.get_players().map(func(p): return p.color_id)
	for i in colors.size():
		_spawn_ball("ball_normal", colors.pick_random())
	if randf() < Config.WHITE_BALL_CHANCE:
		_spawn_ball("ball_white", Config.WHITE)

func _spawn_ball(type: String, color_id: int) -> void:
	Main.m_spawner.rpc_spawn.rpc_id(1, {
		"type": type,
		"pos": position,
		"color_id": color_id,
		"velocity": Vector2.from_angle(randf() * TAU) * Main.game.ball_speed(),
	})
