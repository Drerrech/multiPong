class_name Config
# Every tunable number and color in one place.

const PORT = 8998
const MAX_PLAYERS = 8 # one per entry in PLAYER_COLORS

# arena
const ARENA = Vector2(1280, 720)
const HUD_HEIGHT = 48.0

# paddle
const PADDLE_Y = 680.0 # center of the paddle
const PADDLE_HEIGHT = 15.0
const PADDLE_TOP = PADDLE_Y - PADDLE_HEIGHT / 2
const PADDLE_WIDTH = 140
const PADDLE_OWN_THICKNESS = 2.0 # your own paddle looks this much thicker
const PADDLE_SPEED = 500.0
const PADDLE_WIDE_FACTOR = 1.5
const PADDLE_WIDE_TIME = 10.0
const PADDLE_SLOW_FACTOR = 0.2
const PADDLE_SLOW_TIME = 1.0
const PADDLE_FORGIVENESS = 6.0 # invisible extra reach on both sides, helps against latency

# balls
const BALL_RADIUS = 15.0
const BALL_SPEED = 430.0
const BALL_SPEED_PER_WAVE = 20.0
const BALL_SPEED_MAX = 650.0
const BALL_HOLD_TIME = 1.0 # how long a new ball sits on the paddle
const BALL_MAX_ANGLE = 60.0 # degrees from straight up when hitting the paddle edge
const WHITE_BALL_CHANCE = 0.25
const WHITE_SPAWN_CHANCE = 0.2 # per block destroyed after it was hit, one ball for each player
const CHARGED_SPAWN_CHANCE = 0.2 # per block hit by a charged ball
const WHITE_TRAIL_LENGTH = 16 # number of ghosts
const WHITE_TRAIL_SPACING = 9.0 # pixels between them

# blocks
const BLOCK_STEP = Vector2(90, 48)
const BLOCK_TOP = 172.0 # center of the first row
const BLOCK_SLIDE_TIME = 0.8
const BLOCK_SCORE = 10
const TNT_FUSE_TIME = 1.5 # a second hit explodes it right away

# extra life
const HEART_BOUNCES = 3 # needed before it can be caught
const HEART_GRAVITY = 500.0
const HEART_SPEED = 425.0 # bounces about 180 pixels high, stays below the blocks

# sound, in decibels
const SOUND_VOLUME_DB = -4.0
const SOUND_OTHERS_DB = -10.0 # added when it was another player's paddle

# match
const LIVES = 3
const RESTART_TIME = 4.0

const WHITE = -1 # color_id of white balls

const PLAYER_COLORS: Array[Color] = [
	Color("e0605a"), # red
	Color("6a92e8"), # blue
	Color("6fc278"), # green
	Color("e6c65c"), # yellow
	Color("a97be0"), # purple
	Color("e89350"), # orange
	Color("5cc8cc"), # cyan
	Color("e385bd"), # pink
]

# darker than the players, so blocks and balls do not get mixed up
const BLOCK_COLORS: Array[Color] = [
	Color("465a8c"), # blue
	Color("85423f"), # red
	Color("94803f"), # yellow
	Color("43694a"), # green
]

static func player_color(color_id: int) -> Color:
	return Color.WHITE if color_id == WHITE else PLAYER_COLORS[color_id]
