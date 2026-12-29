class_name Block
extends StaticBody2D
# Base for all blocks. For a new kind of block, override on_destroyed().

@onready var Main = get_tree().root.get_node("main")

@export var hp: int = 1

# set on spawn
var row: int = 0

var _settled = false
var _destroyed = false
var _slide_left = Config.BLOCK_SLIDE_TIME

func _ready() -> void:
	add_to_group("blocks")
	collision_layer = 0 # not solid until it has settled
	$Sprite.modulate = color()

	# every peer plays the slide on its own, the real position never changes
	$Sprite.position.y = -Config.ARENA.y / 2
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property($Sprite, "position:y", 0.0, Config.BLOCK_SLIDE_TIME)

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or _settled: return
	_slide_left -= delta
	if _slide_left > 0 or _ball_inside(): return
	_settled = true
	collision_layer = 1

func color() -> Color:
	return Config.BLOCK_COLORS[row % Config.BLOCK_COLORS.size()]

# server only
func hit() -> void:
	hp -= 1
	if hp <= 0:
		destroy()

# server only
func destroy() -> void:
	if _destroyed: return
	_destroyed = true
	collision_layer = 0 # works immediately, queue_free only at the end of the frame
	Main.game.score += Config.BLOCK_SCORE
	Main.effects.rpc_burst.rpc(position, color())
	Main.sounds.play("block")
	on_destroyed()
	queue_free()

func is_destroyed() -> bool:
	return _destroyed

func on_destroyed() -> void:
	pass

# becoming solid around a ball would trap it
func _ball_inside() -> bool:
	var reach = Config.BLOCK_STEP / 2 + Vector2.ONE * Config.BALL_RADIUS
	for ball in get_tree().get_nodes_in_group("balls"):
		var d = (ball.position - position).abs()
		if d.x < reach.x and d.y < reach.y: return true
	return false
