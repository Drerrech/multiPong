extends Node
# The server decides when something makes a sound, only clients play it.
# To add one: put the file in sounds/, add it here, call Main.sounds.play("name").

const SOUNDS = {
	"paddle": preload("res://sounds/paddle.wav"),
	"wall": preload("res://sounds/wall.wav"),
	"block": preload("res://sounds/block.wav"),
	"white": preload("res://sounds/white.wav"),
	"fuse": preload("res://sounds/fuse.wav"),
	"explosion": preload("res://sounds/explosion.wav"),
	"heart_bounce": preload("res://sounds/heart_bounce.wav"),
	"heart_catch": preload("res://sounds/heart_catch.wav"),
	"wide": preload("res://sounds/wide.wav"),
	"brick_hit": preload("res://sounds/brick_hit.wav"),
	"wave": preload("res://sounds/wave.wav"),
	"life_lost": preload("res://sounds/life_lost.wav"),
	"game_over": preload("res://sounds/game_over.wav"),
}

# these repeat a lot, so the pitch varies slightly
const VARIED = ["paddle", "wall", "block"]
const PITCH_VARIATION = 0.07

const MIN_GAP_MS = 45 # the same sound does not restart faster than this
const VOICES = 16

var _voices: Array[AudioStreamPlayer] = []
var _next_voice = 0
var _last_played = {}

func _ready() -> void:
	for i in VOICES:
		var voice = AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)

# Server only. With paddles given, it is quieter for everybody else.
func play(sound: String, paddles: Array = []) -> void:
	rpc_play.rpc(sound, paddles.map(func(p): return p.id))

@rpc("authority", "call_remote", "unreliable")
func rpc_play(sound: String, player_ids: Array) -> void:
	var now = Time.get_ticks_msec()
	if now - _last_played.get(sound, -MIN_GAP_MS) < MIN_GAP_MS: return
	_last_played[sound] = now

	var voice = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = SOUNDS[sound]
	voice.pitch_scale = 1.0 + randf_range(-PITCH_VARIATION, PITCH_VARIATION) if sound in VARIED else 1.0
	voice.volume_db = Config.SOUND_VOLUME_DB
	if not player_ids.is_empty() and not multiplayer.get_unique_id() in player_ids:
		voice.volume_db += Config.SOUND_OTHERS_DB
	voice.play()
