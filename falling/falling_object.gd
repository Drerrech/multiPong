class_name FallingObject
extends Node2D
# Base for everything that falls towards the paddles, good or bad.
# For a new one, override on_caught().

@onready var Main = get_tree().root.get_node("main")

@export var speed: float = 220.0
@export var half_width: float = 16.0

func _ready() -> void:
	add_to_group("falling")

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server(): return
	position.y += speed * delta

	if position.y > Config.ARENA.y + 30:
		queue_free()
	elif position.y >= Config.PADDLE_TOP and position.y <= Config.PADDLE_Y + Config.PADDLE_HEIGHT:
		var paddles = Main.game.paddles_touching(position.x, half_width)
		if not paddles.is_empty():
			on_caught(paddles)
			queue_free()

# server only, gets every paddle it touched
func on_caught(_paddles: Array) -> void:
	pass
