extends Node2D
# Looks only, nothing here affects the game.

@onready var Main = get_parent()

func _process(_delta: float) -> void:
	queue_redraw()

# the glowing section that can deflect white balls
func _draw() -> void:
	if Main.game.required_overlap() < 2: return
	var pulse = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 120.0)
	for zone in Main.game.overlap_zones():
		var rect = Rect2(zone.x, Config.PADDLE_TOP, zone.y - zone.x, Config.PADDLE_HEIGHT)
		for i in [3, 2, 1]:
			draw_rect(rect.grow(i * 4), Color(1, 1, 1, 0.12 * pulse))
		draw_rect(rect, Color.WHITE)

@rpc("authority", "call_local", "unreliable")
func rpc_burst(pos: Vector2, color: Color) -> void:
	if DisplayServer.get_name() == "headless": return
	var p = CPUParticles2D.new()
	p.position = pos
	p.color = color.lightened(0.15)
	p.amount = 14
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(36, 16)
	p.spread = 180.0
	p.gravity = Vector2(0, 500)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 160.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true
