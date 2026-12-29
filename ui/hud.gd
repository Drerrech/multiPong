extends CanvasLayer

@onready var Main = get_parent()

func _process(_delta: float) -> void:
	$Score.text = "SCORE %06d" % Main.game.score
	$Wave.text = "WAVE %d" % Main.game.wave
	$Message.text = Main.game.message
	for i in $Lives.get_child_count():
		$Lives.get_child(i).modulate = Color("c9605c") if i < Main.game.lives else Color("35323d")
