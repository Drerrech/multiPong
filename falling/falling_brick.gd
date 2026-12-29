extends FallingObject
# Slows down every paddle it hits.

func on_caught(paddles: Array) -> void:
	for p in paddles:
		p.make_slow()
	Main.sounds.play("brick_hit", paddles)
	Main.effects.rpc_burst.rpc(position, Color("8a7f76"))
