extends Block
# Drops a falling object, which one is set in the scene.

@export var drop_type: String

func on_destroyed() -> void:
	Main.m_spawner.rpc_spawn.rpc_id(1, {"type": drop_type, "pos": position})
