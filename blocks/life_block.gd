extends Block
# Drops a heart in the color of a random player.

func on_destroyed() -> void:
	Main.m_spawner.rpc_spawn.rpc_id(1, {
		"type": "falling_life",
		"pos": position,
		"color_id": Main.game.get_players().pick_random().color_id,
	})
