class_name Player
extends Node2D
# A paddle. Its owner moves it (PositionSync), the server controls the rest (StateSync).

@onready var Main = get_tree().root.get_node("main")

# set on spawn
var id: int
var color_id: int

# server side, synced by StateSync
@export var width: int = Config.PADDLE_WIDTH
@export var speed_factor: float = 1.0

@onready var paddle = $Paddle

var _wide_left = 0.0
var _slow_left = 0.0

func _ready() -> void:
	add_to_group("players")
	paddle.modulate = Config.player_color(color_id)
	if is_multiplayer_authority():
		z_index = 1 # draw your own paddle above the others
		# and thicker, it sticks out below them. Only looks, the top stays the same.
		paddle.size.y = Config.PADDLE_HEIGHT * Config.PADDLE_OWN_THICKNESS / paddle.scale.y

func _physics_process(delta: float) -> void:
	# owner only - synced
	if is_multiplayer_authority():
		position.x += Input.get_axis("left", "right") * Config.PADDLE_SPEED * speed_factor * delta
		position.x = clamp(position.x, width / 2.0, Config.ARENA.x - width / 2.0)

	if multiplayer.is_server():
		server_side_update(delta)

func _process(_delta: float) -> void:
	# the nine-patch is drawn at 3x scale
	paddle.size.x = width / paddle.scale.x
	paddle.position.x = -width / 2.0
	paddle.modulate.a = 0.5 if speed_factor < 1.0 else 0.9

func server_side_update(delta: float) -> void:
	_wide_left = max(0.0, _wide_left - delta)
	_slow_left = max(0.0, _slow_left - delta)
	width = int(Config.PADDLE_WIDTH * (Config.PADDLE_WIDE_FACTOR if _wide_left > 0 else 1.0))
	speed_factor = Config.PADDLE_SLOW_FACTOR if _slow_left > 0 else 1.0

func make_wide() -> void:
	_wide_left = Config.PADDLE_WIDE_TIME

func make_slow() -> void:
	_slow_left = Config.PADDLE_SLOW_TIME
