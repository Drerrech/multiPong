extends Block
# The first hit lights the fuse, a second hit explodes it right away.
# Takes all neighbours with it, including diagonal ones. Other TNT gets lit instead.

@export var lit: bool = false # synced

var _fuse_left = Config.TNT_FUSE_TIME

func _process(_delta: float) -> void:
	if not lit: return
	var blink = int(Time.get_ticks_msec() / 100.0) % 2 == 0
	$Sprite.modulate = Color("e8d9a0") if blink else color()

func _physics_process(delta: float) -> void:
	super(delta)
	if not multiplayer.is_server() or not lit: return
	_fuse_left -= delta
	if _fuse_left <= 0:
		destroy()

func destroy() -> void:
	if lit:
		super()
	else:
		lit = true
		Main.sounds.play("fuse")

func on_destroyed() -> void:
	Main.sounds.play("explosion")
	for block in get_tree().get_nodes_in_group("blocks"):
		if block == self: continue
		var d = ((block.position - position) / Config.BLOCK_STEP).abs()
		if d.x < 1.5 and d.y < 1.5:
			block.destroy()
