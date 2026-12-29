class_name Levels
# One string per row, 12 columns.
#   . empty   # plain   O ball   T tnt   B falling brick   L extra life   W wide paddle

const TYPES = {
	"#": "block_plain",
	"O": "block_ball",
	"T": "block_tnt",
	"B": "block_brick",
	"L": "block_life",
	"W": "block_wide",
}

const WAVES = [
	[
		"##B##O###B##",
		"############",
		"##T##LW##T##",
		"#O########O#",
	],
	[
		"#.#.#BB#.#.#",
		".#O#.##.#O#.",
		"#T###BB###T#",
		".###.LW.###.",
		"#.O.#..#.O.#",
	],
	[
		"BBBB#O##BBBB",
		"#T##....##T#",
		"##O#.L..#O##",
		"#W##....##W#",
		"###T#O##T###",
	],
	[
		".....OO.....",
		"....#TT#....",
		"..#B#LW#B#..",
		"##O##TT##O##",
		"..#B####B#..",
		"....####....",
	],
]

# waves loop once they run out
static func get_wave(wave: int) -> Array:
	return WAVES[(wave - 1) % WAVES.size()]
