extends MultiplayerSpawner
# Spawns everything under World. To add an entity: make a scene, add it here.
# Data needs "type" and "pos". All other keys are set as properties on the entity.

const SCENES = {
	"player": preload("res://player/player.tscn"),

	"ball_normal": preload("res://balls/normal_ball.tscn"),
	"ball_white": preload("res://balls/white_ball.tscn"),

	"block_plain": preload("res://blocks/plain_block.tscn"),
	"block_ball": preload("res://blocks/ball_block.tscn"),
	"block_tnt": preload("res://blocks/tnt_block.tscn"),
	"block_brick": preload("res://blocks/brick_block.tscn"),
	"block_life": preload("res://blocks/life_block.tscn"),
	"block_wide": preload("res://blocks/wide_block.tscn"),

	"falling_brick": preload("res://falling/falling_brick.tscn"),
	"falling_life": preload("res://falling/extra_life.tscn"),
	"falling_wide": preload("res://falling/wide_paddle.tscn"),
}

func _ready() -> void:
	spawn_function = _spawn_function

func _spawn_function(data: Dictionary) -> Node:
	var entity: Node = SCENES[data["type"]].instantiate()
	entity.position = data["pos"]
	for key in data:
		if key != "type" and key != "pos":
			entity.set(key, data[key])

	if data["type"] == "player":
		entity.name = str(data["id"])
		# the player owns its movement, the server owns the rest of its state
		entity.set_multiplayer_authority(data["id"])
		entity.get_node("StateSync").set_multiplayer_authority(1)

	return entity

# Only the server calls this for now, but clients can too: rpc_spawn.rpc_id(1, {...})
@rpc("any_peer", "call_local", "reliable")
func rpc_spawn(data: Dictionary):
	if not multiplayer.is_server(): return
	spawn(data)
