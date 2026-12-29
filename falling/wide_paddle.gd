extends FallingObject
# Makes the paddles that catch it wider for a while.

func on_caught(paddles: Array) -> void:
	for p in paddles:
		p.make_wide()
	Main.sounds.play("wide", paddles)
